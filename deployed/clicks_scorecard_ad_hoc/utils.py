'''
Utility functions for the Clicks Scorecard
'''
try:
    import streamlit as st
    import pandas as pd
    import config
    from typing import Tuple, List
    from snowflake.snowpark import Session
    from snowflake.snowpark.context import get_active_session
    from datetime import datetime, timedelta

    from openpyxl import Workbook
    from openpyxl.utils.dataframe import dataframe_to_rows
    from openpyxl import load_workbook
    from io import BytesIO
    from openpyxl.styles import Font
except ImportError as e:
    print(f"Error importing module: {str(e)}")

def get_snowflake_session():
    """
    Get the active Snowflake session, or create one if it doesn't exist.
    """
    try:
        active_session = get_active_session()
        return active_session
    except Exception: # pylint: disable=broad-except
        # If no active session, create a new one
        connection_parameters = {
            "account": config.SNOWFLAKE_ACCOUNT,
            "user": config.SNOWFLAKE_USER,
            "password": config.SNOWFLAKE_PASSWORD,
            "role": config.SNOWFLAKE_ROLE,
            "warehouse": config.SNOWFLAKE_WAREHOUSE,
            "database": config.SNOWFLAKE_DATABASE,
            "schema": config.SNOWFLAKE_SCHEMA,
        }

        session = Session.builder.configs(connection_parameters).create()
        return session



def get_fiscal_py_dates(session, start_date, end_date):
    """Query dim_date_retail to get fiscal-aligned PY dates for each current date."""
    query = f"""
    WITH current_dates AS (
        SELECT calendar_date, fiscal_year, week_of_fiscal_year, day_of_week
        FROM marts.common.dim_date_retail
        WHERE calendar_date BETWEEN TO_DATE('{start_date}') AND TO_DATE('{end_date}')
    )
    SELECT
        MIN(d_ly.calendar_date) AS ly_start_date,
        MAX(d_ly.calendar_date) AS ly_end_date
    FROM current_dates c
    JOIN marts.common.dim_date_retail d_ly
        ON d_ly.week_of_fiscal_year = c.week_of_fiscal_year
        AND d_ly.day_of_week = c.day_of_week
        AND d_ly.fiscal_year =
            (CAST(SPLIT_PART(c.fiscal_year, '-', 1) AS INT) - 1) || '-' ||
            (CAST(SPLIT_PART(c.fiscal_year, '-', 2) AS INT) - 1)
    """
    result = session.sql(query).collect()
    if result:
        return result[0]['LY_START_DATE'], result[0]['LY_END_DATE']
    return None, None


def date_range_selection(session=None) -> Tuple[pd.Timestamp, pd.Timestamp, pd.Timestamp, pd.Timestamp, bool]:
    """Allow the user to select the date range for the data with defaults set to yesterday and a week ago."""
    
    yesterday = datetime.today().date() - timedelta(days=1)
    week_ago = yesterday - timedelta(days=7)

    # Default PY dates (calendar-based fallback)
    yesterday_py = yesterday - timedelta(days=365)
    week_ago_py = week_ago - timedelta(days=365)

    # Try to get fiscal-aligned PY dates
    if session is not None:
        try:
            ly_start, ly_end = get_fiscal_py_dates(session, week_ago, yesterday)
            if ly_start and ly_end:
                week_ago_py = ly_start
                yesterday_py = ly_end
        except Exception:
            pass  # Fall back to calendar-based defaults
    
    col1, col2, col3, col4, col5 = st.columns(5)
    
    with col1:
        start_date = st.date_input(
            "Start Date",
            value=week_ago,
            min_value=None,
            max_value=None
        )
    
    with col2:
        end_date = st.date_input(
            "End Date",
            value=yesterday,
            min_value=None,
            max_value=None
        )

    with col3:
        start_date_py = st.date_input(
            "Start Date PY",
            value=week_ago_py,
            min_value=None,
            max_value=None
        )
    
    with col4:
        end_date_py = st.date_input(
            "End Date PY",
            value=yesterday_py,
            min_value=None,
            max_value=None
        )

    with col5:
        like_for_like = 1 if st.checkbox("Like-for-Like?", value=True) else 0

    start_date = pd.Timestamp(start_date)
    end_date = pd.Timestamp(end_date)
    start_date_py = pd.Timestamp(start_date_py)
    end_date_py = pd.Timestamp(end_date_py)
    
    return start_date, end_date, start_date_py, end_date_py, like_for_like

def read_sql_query(file_path: str) -> str:
    """Read the SQL query from the provided file path."""
    try:
        with open(file_path, "r", encoding="utf-8") as file:
            return file.read()
    except FileNotFoundError:
        st.error("SQL file not found. Please ensure the file path is correct.")
        return ""


@st.cache_data
def load_data(_session, query):
    """Load and process data, with caching to avoid re-execution on each run."""
    result = _session.sql(query).collect()
    df = pd.DataFrame(result)
    return df

def custom_formatter(x):
    '''
    Format the data for display.
    '''
    if isinstance(x, (int, float)):
        return f"{x:,.0f}"
    else:
        return x

def combine_dataframes_with_empty_rows(dataframes, subheaders, empty_rows=2):
    wb = Workbook()
    ws = wb.active
    ws.title = "Combined Data"

    current_row = 1

    for df, subheader in zip(dataframes, subheaders):
        # Write the subheader above each table
        header_cell = ws.cell(row=current_row, column=1, value=subheader)
        header_cell.font = Font(bold=True)
        current_row += 1

        # Ensure df is a plain DataFrame, not a Styler object
        if isinstance(df, pd.io.formats.style.Styler):
            df = df.data  # Get the underlying DataFrame

        # Write DataFrame headers and data to the Excel sheet
        for r_idx, row in enumerate(
            dataframe_to_rows(df, index=False, header=True), start=current_row
        ):
            for c_idx, value in enumerate(row, start=1):
                ws.cell(row=r_idx, column=c_idx, value=value)
        
        # Update the current row to add empty rows after each table
        current_row = r_idx + 1 + empty_rows

    # Save the workbook to a BytesIO stream
    excel_stream = BytesIO()
    wb.save(excel_stream)
    excel_stream.seek(0)  # Reset stream position for reading
    return excel_stream


def generate_combined_dataframe(all_dataframes: List[pd.DataFrame], subheaders: List[str]) -> pd.DataFrame:
    """
    Generates a combined DataFrame listing all DataFrames, their subheaders, columns, and data types.
    
    Parameters:
        all_dataframes (List[pd.DataFrame]): List of DataFrames to include.
        subheaders (List[str]): List of subheader strings corresponding to each DataFrame.
    
    Returns:
        pd.DataFrame: Combined DataFrame with columns ['Subheader', 'Column Name', 'Data Type', 'Desired Format'].
    """
    combined_data = []
    for df, subheader in zip(all_dataframes, subheaders):
        for col in df.columns:
            data_type = str(df[col].dtype)
            combined_data.append({
                "Subheader": subheader,
                "Column Name": col,
                "Data Type": data_type,
                "Desired Format": ""  # To be filled by the user
            })
    combined_df = pd.DataFrame(combined_data)
    return combined_df

def format_column_name(column_name: str) -> str:
    """Converts a column name in the format SECTION-METRIC to 'Section Metric'."""
    parts = column_name.split('-')
    formatted_parts = [' '.join(word.capitalize() for word in part.split('_')) for part in parts]
    return ' - '.join(formatted_parts)


def rename_columns_with_spaces(df: pd.DataFrame) -> pd.DataFrame:
    """
    Renames columns in the dataframe by converting CAPS_SNAKE_CASE to Capitalized with spaces.
    """
    # Define a function to format each column name
    def format_column_name(column_name) -> str:
        # Convert column name to string and split by underscores
        return ' '.join(str(word).capitalize() for word in str(column_name).split('_'))
    
    # Apply the formatting function to all column names
    df.columns = [format_column_name(col) for col in df.columns]
    
    return df