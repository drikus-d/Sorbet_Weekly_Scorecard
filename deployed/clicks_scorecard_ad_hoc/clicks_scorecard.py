# clicks_scorecard.py

import streamlit as st
import center_pivots as cp
import item_pivots as ip
import loyalty_kpi_pivot as lp
import clicks_loyalty_kpi as clp
import ops_kpi as op
import utils as ut
import pandas as pd
import excel_format as ef
import config  # Importing the configuration file
import rename_columns as rc
import io
import os  # Ensure os is imported

from datetime import datetime

# Configure Streamlit page
st.set_page_config(
    page_title="Clicks Scorecard",
    layout="wide",
    initial_sidebar_state="expanded",
)

# Set pandas display options
pd.set_option("display.float_format", lambda x: f"{x:,.0f}")  # Adjust as needed


def main():
    """
    Main function to run the Clicks Scorecard Streamlit app.
    """
    # Establish Snowflake session (assuming utils.get_snowflake_session is defined and retrieves config internally)
    try:
        session = ut.get_snowflake_session()
    except Exception as e:
        st.error(f"Failed to establish Snowflake session: {e}")
        st.stop()

    # Title of the app
    st.title("📈 Clicks Scorecard - Ad Hoc")

    # Date range selection (assuming utils.date_range_selection is defined)
    start_date, end_date, start_date_py, end_date_py, like_for_like = ut.date_range_selection(session)

    # Initialize session state variables
    if "all_dataframes" not in st.session_state:
        st.session_state.all_dataframes = []
    if "subheaders" not in st.session_state:
        st.session_state.subheaders = []
    if "excel_data" not in st.session_state:
        st.session_state.excel_data = None
    if "formatted_start_date" not in st.session_state:
        st.session_state.formatted_start_date = ""
    if "formatted_end_date" not in st.session_state:
        st.session_state.formatted_end_date = ""

    # Button to generate and display the scorecard
    if st.button("🔍 Generate Scorecard"):
        st.cache_data.clear()
        with st.spinner("Generating scorecard..."):
            # Initialize lists to hold DataFrames and their corresponding subheaders
            all_dataframes = []
            subheaders = []

            # --- CENTER AND CENTER GROUPINGS SECTION ---
            # Get the base pivots
            try:
                df_base = cp.base_group_by_results(session, start_date, end_date, start_date_py, end_date_py, like_for_like)
            except Exception as e:
                st.error(f"Error fetching base group by results: {(e)}")
                st.stop()

            # Retrieve all relevant DataFrames as a dictionary
            try:
                dataframes_center_and_groupings = cp.final_dataframes_dictionary(
                    df_base
                )
            except Exception as e:
                st.error(f"Error processing center and groupings DataFrames: {e}")
                st.stop()

            # Define the sections and their corresponding DataFrame keys
            center_sections_list = [
                ("Group by Brand", "df_by_brand"),
                ("Group by Region", "df_by_region"),
                ("Group by Category", "df_by_category"),
                ("Top 10 Stores - Current Sales", "df_top_10"),
                ("ICU Stores - Current Sales", "df_icu"),
                ("New Stores - Current Sales", "df_new"),
                ("Closed Stores - Current Sales", "df_closed"),
            ]

            # Loop through each center section and collect the DataFrames
            for section in center_sections_list:
                subheader, df_key = section
                df = dataframes_center_and_groupings.get(df_key)
                if df is not None and not df.empty:
                    st.subheader(subheader)
                    st.dataframe(df)
                    all_dataframes.append(df)
                    subheaders.append(subheader)
                else:
                    st.warning(f"No data available for '{subheader}'.")
                    all_dataframes.append(pd.DataFrame())  # Append empty DataFrame
                    subheaders.append(subheader)

            # --- ITEMS SECTION ---
            # Get base DataFrames for items
            try:
                df_service, df_service_include_day_package, df_retail = (
                    ip.get_item_base_dataframes(session, start_date, end_date, start_date_py, end_date_py, like_for_like)
                )
            except Exception as e:
                st.error(f"Error fetching item base DataFrames: {e}")
                st.stop()

            # Retrieve all relevant Item DataFrames
            try:
                dictionary_dataframes = ip.final_item_df_dictionary(
                    df_service_include_day_package, df_retail
                )
            except Exception as e:
                st.error(f"Error processing item DataFrames: {e}")
                st.stop()

            # Get total lines DataFrames
            try:
                df_service_total_lines = ip.get_total_lines_dataframe(
                    df_service, df_service_include_day_package
                )
                df_retail_total_lines = ip.get_total_lines_dataframe(df_retail)
            except Exception as e:
                st.error(f"Error fetching total lines DataFrames: {e}")
                st.stop()

            # Append total lines DataFrames to the dictionary
            dictionary_dataframes["df_service_total_lines"] = df_service_total_lines
            dictionary_dataframes["df_retail_total_lines"] = df_retail_total_lines

            # Define the items sections and their corresponding DataFrame keys
            items_sections_list = [
                ("Top 20 Service Items", "service_top_20"),
                ("Total Lines Service", "df_service_total_lines"),
                ("Bottom 10 Service Items", "service_bottom_10"),
                ("Top 20 Retail Items", "retail_top_20"),
                ("Total Lines Retail", "df_retail_total_lines"),
                ("Bottom 10 Retail Items", "retail_bottom_10"),
            ]

            # Loop through each items section and collect the DataFrames
            for section in items_sections_list:
                subheader, df_key = section
                df = dictionary_dataframes.get(df_key)
                if df is not None and not df.empty:
                    st.subheader(subheader)
                    st.dataframe(df)
                    all_dataframes.append(df)
                    subheaders.append(subheader)
                else:
                    st.warning(f"No data available for '{subheader}'.")
                    all_dataframes.append(pd.DataFrame())
                    subheaders.append(subheader)

            # --- LOYALTY KPI SECTION ---
            try:
                df_loyalty_kpi = lp.loyalty_kpi_main(session, start_date, end_date, start_date_py, end_date_py, like_for_like)
            except Exception as e:
                st.error(f"Error fetching Loyalty KPI: {e}")
                df_loyalty_kpi = pd.DataFrame()

            if df_loyalty_kpi is not None and not df_loyalty_kpi.empty:
                st.subheader("Loyalty KPI")
                st.dataframe(df_loyalty_kpi)
                all_dataframes.append(df_loyalty_kpi)
                subheaders.append("Loyalty KPI")
            else:
                st.warning("No data available for 'Loyalty KPI'.")
                all_dataframes.append(pd.DataFrame())
                subheaders.append("Loyalty KPI")

            # --- OPS KPI SECTION ---
            groupings = [
                ("Ops KPI - Group by Region", "REGION"),
                ("Ops KPI - Group by Category", "CATEGORY"),
                ("Ops KPI - Group by Brand", "REPORTING_BRAND_NAME"),
            ]
            for group in groupings:
                subheader, group_key = group
                try:
                    df_ops_kpi = op.main_ops_kpi(
                        session, start_date, end_date, start_date_py, end_date_py, like_for_like, group=group_key
                    )
                except Exception as e:
                    st.error(f"Error fetching OPS KPI for '{subheader}': {e}")
                    df_ops_kpi = pd.DataFrame()

                if df_ops_kpi is not None and not df_ops_kpi.empty:
                    st.subheader(subheader)
                    st.dataframe(df_ops_kpi)
                    all_dataframes.append(df_ops_kpi)
                    subheaders.append(subheader)
                else:
                    st.warning(f"No data available for '{subheader}'.")
                    all_dataframes.append(pd.DataFrame())
                    subheaders.append(subheader)

            # --- CLICKS LOYALTY KPI SECTION ---
            try:
                df_clicks_loyalty_kpi = clp.loyalty_kpi_main_measures_table(
                    session, start_date, end_date, start_date_py, end_date_py, like_for_like
                )
            except Exception as e:
                st.error(f"Error fetching Clicks Loyalty KPI: {e}")
                df_clicks_loyalty_kpi = pd.DataFrame()

            if df_clicks_loyalty_kpi is not None and not df_clicks_loyalty_kpi.empty:
                st.subheader("Clicks Loyalty KPI")
                st.dataframe(df_clicks_loyalty_kpi)
                all_dataframes.append(df_clicks_loyalty_kpi)
                subheaders.append("Clicks Loyalty KPI")
            else:
                st.warning("No data available for 'Clicks Loyalty KPI'.")
                all_dataframes.append(pd.DataFrame())
                subheaders.append("Clicks Loyalty KPI")

            # --- CLICKS LOYALTY KPI CENTERS SECTION ---
            try:
                df_clicks_loyalty_kpi_centers_top_20 = (
                    clp.loyalty_kpi_centers_main_table(
                        session, start_date, end_date, start_date_py, end_date_py, like_for_like, "head", 20
                    )
                )
            except Exception as e:
                st.error(f"Error fetching Clicks Loyalty KPI Top 20 Centers: {e}")
                df_clicks_loyalty_kpi_centers_top_20 = pd.DataFrame()

            if (
                df_clicks_loyalty_kpi_centers_top_20 is not None
                and not df_clicks_loyalty_kpi_centers_top_20.empty
            ):
                st.subheader("Clicks Loyalty KPI Top 20 Centers")
                st.dataframe(df_clicks_loyalty_kpi_centers_top_20)
                all_dataframes.append(df_clicks_loyalty_kpi_centers_top_20)
                subheaders.append("Clicks Loyalty KPI Top 20 Centers")
            else:
                st.warning("No data available for 'Clicks Loyalty KPI Top 20 Centers'.")
                all_dataframes.append(pd.DataFrame())
                subheaders.append("Clicks Loyalty KPI Top 20 Centers")

            try:
                df_clicks_loyalty_kpi_centers_bottom_20 = (
                    clp.loyalty_kpi_centers_main_table(
                        session, start_date, end_date, start_date_py, end_date_py, like_for_like, "tail", 20
                    )
                )
            except Exception as e:
                st.error(f"Error fetching Clicks Loyalty KPI Bottom 20 Centers: {e}")
                df_clicks_loyalty_kpi_centers_bottom_20 = pd.DataFrame()

            if (
                df_clicks_loyalty_kpi_centers_bottom_20 is not None
                and not df_clicks_loyalty_kpi_centers_bottom_20.empty
            ):
                st.subheader("Clicks Loyalty KPI Bottom 20 Centers")
                st.dataframe(df_clicks_loyalty_kpi_centers_bottom_20)
                all_dataframes.append(df_clicks_loyalty_kpi_centers_bottom_20)
                subheaders.append("Clicks Loyalty KPI Bottom 20 Centers")
            else:
                st.warning(
                    "No data available for 'Clicks Loyalty KPI Bottom 20 Centers'."
                )
                all_dataframes.append(pd.DataFrame())
                subheaders.append("Clicks Loyalty KPI Bottom 20 Centers")
         
            ######## Assuming subheaders and all_dataframes are lists

            section_dict = dict(zip(subheaders, all_dataframes))
            for section, df in section_dict.items():
                # Get the corresponding rename mapping for this section
                rename_mapping = rc.rename_columns.get(section, {})
            
                # Rename the dataframe columns using the mapping
                df.rename(columns=rename_mapping, inplace=True)


            
            ############
            # Update session state
            st.session_state.all_dataframes = all_dataframes
            st.session_state.subheaders = subheaders
            # Generate the Excel file using the template
            try:
                # Format dates as per config.DATE_FORMAT
                formatted_start_date = start_date.strftime(config.DATE_FORMAT)
                formatted_end_date = end_date.strftime(config.DATE_FORMAT)

                # Convert `section_dict` to lists for compatibility
                all_dataframes = list(section_dict.values())  # List of dataframes
                subheaders = list(section_dict.keys())  # List of section headers

                columns_with_two_decimals = {
                    'Loyalty KPI': ['Frequency Spend (Rolling 12 months)'],
                    'Clicks Loyalty KPI': ['Frequency Spend (Rolling 12 months)'],
                }

                # Use the lists in the export function
                combined_excel_data = ef.export_combined_excel_from_template(
                    all_dataframes=all_dataframes,
                    subheaders=subheaders,
                    start_date=formatted_start_date,
                    end_date=formatted_end_date,
                    template_path="clicks_scorecard_template.xlsx",
                   # columns_with_two_decimals=columns_with_two_decimals
                )
                # Debugging: Check if combined_excel_data is not empty
                if combined_excel_data:
                    st.session_state.excel_data = combined_excel_data
                else:
                    st.error("❌ Excel file generation returned empty data.")
            except Exception as e:
                st.error(f"An error occurred while generating the Excel file: {e}")
                st.session_state.excel_data = None

    # After generating, show the download button if Excel data is available
    if "excel_data" in st.session_state and st.session_state.excel_data:
        st.subheader("📤 Export to Formatted Excel")
        st.download_button(
            label="📥 Download Formatted Excel",
            data=st.session_state.excel_data,
            file_name="clicks_scorecard_report.xlsx",
            mime="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        )
        st.success("✅ Formatted Excel file is ready for download!")
    else:
        st.info("🔄 Please generate the scorecard to enable the download button.")


if __name__ == "__main__":
    main()
