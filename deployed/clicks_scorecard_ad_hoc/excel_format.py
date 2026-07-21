# excel_format.py

import pandas as pd
import io
import openpyxl
from openpyxl.utils import get_column_letter
from openpyxl.styles import Font, Alignment, PatternFill, Border, Side
from typing import List, Tuple, Dict
from datetime import datetime
import os
import config
from ops_kpi import combine_ops_kpi_dataframes

def load_template(template_path: str) -> Tuple[openpyxl.Workbook, openpyxl.worksheet.worksheet.Worksheet]:
    if not os.path.exists(template_path):
        raise FileNotFoundError(f"The template file was not found at: {template_path}")
    wb = openpyxl.load_workbook(template_path)
    ws = wb.active  # Modify if you want a specific sheet
    return wb, ws

def write_metadata(ws, start_date: str, end_date: str, execution_time: str, cell: str = "A2"):
    metadata_text = f"For {start_date} to {end_date}    Report Execution Time: {execution_time}"
    ws[cell] = metadata_text
    ws[cell].font = Font(bold=True)
    ws[cell].alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)

def create_black_border():
    black_side = Side(border_style="thin", color="000000")
    return Border(
        left=black_side,
        right=black_side,
        top=black_side,
        bottom=black_side
    )

def write_headers(ws, row: int, columns: List[str], exception_subheaders: List[str], current_subheader: str):
    # Check if current subheader is in the list of exceptions
    is_exception = current_subheader in exception_subheaders

    # Apply black fill to both "Metric" and "Type" columns for "Loyalty KPI"
    is_loyalty_kpi = current_subheader == "Loyalty KPI"

    # Write column headers starting from the first column
    for col_num, column_title in enumerate(columns, start=1):
        # Skip formatting for separator columns
        if isinstance(column_title, str) and column_title.startswith('separator_'):
            header_cell = ws.cell(row=row, column=col_num, value="")
            header_cell.border = None  # Remove borders
            header_cell.fill = PatternFill(start_color="FFFFFF", end_color="FFFFFF", fill_type="solid")
            continue
            
        header_cell = ws.cell(row=row, column=col_num, value=column_title)
        
        # Apply black fill for "Metric" and "Type" columns if this is "Loyalty KPI"
        if (col_num == 1 or (col_num == 2 and is_loyalty_kpi)) and not is_exception:
            header_cell.fill = PatternFill(start_color="000000", end_color="000000", fill_type="solid")  # Black fill
        else:
            header_cell.fill = PatternFill(start_color="0070C0", end_color="0070C0", fill_type="solid")  # Standard fill
        
        header_cell.font = Font(bold=True, color="FFFFFF")
        header_cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        header_cell.border = create_black_border()  # Apply black border to header cells

def write_data(ws, row: int, df: pd.DataFrame, percentage_columns: List[str], two_decimal_columns: List[str],
               merge_columns: List[str] = None, per_row_formatting: Dict[str, Dict[str, Dict[str, str]]] = None,
               exception_metric_types: List[Tuple[str, str]] = None) -> int:
    # If merge_columns is provided, keep track of merge ranges
    merge_ranges = {col: {'start_row': row, 'value': None} for col in merge_columns} if merge_columns else {}

    for idx, data_row in df.iterrows():
        # Get the metric name and clean it by removing indentation and extra spaces
        metric_name = str(data_row.get('Metric_Type' if 'Metric_Type' in df.columns else 'Metric')).strip()
        clean_metric_name = ' '.join(metric_name.split())  # This removes extra spaces and indentation

        # Check if this is the "Birthday discount cost % of sales" row with type "Current"
        is_birthday_cost_current = (
            data_row.get('Metric') == 'Birthday discount cost % of sales' and 
            data_row.get('Type') == 'Current'
        )

        for col_num, (column_title, value) in enumerate(data_row.items(), 1):
            cell = ws.cell(row=row, column=col_num)
            cell.value = value
            cell.border = create_black_border()  # Apply black border to data cells

            # Bold formatting for "Metric" column in "Loyalty KPI" section
            if column_title == "Metric":
                cell.font = Font(bold=True)

            if merge_columns and column_title in merge_columns:
                # Handle merge tracking but don't apply formatting yet
                continue

            # Apply metric-based formatting for data columns
            if clean_metric_name in config.OPS_METRIC_FORMAT_MAPPING and column_title not in ['Metric_Type', 'Metric', 'Type']:
                cell.number_format = config.OPS_METRIC_FORMAT_MAPPING[clean_metric_name]
                cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
            else:
                # Rest of your formatting logic remains the same
                if column_title in ['Metric_Type', 'Metric', 'Type']:
                    cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)
                else:
                    cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)

                    # Special handling for Birthday discount cost % of sales row
                    if is_birthday_cost_current and column_title not in ['Metric', 'Type']:
                        cell.number_format = '0.0%'
                        continue

                # Apply per-row formatting if provided
                if per_row_formatting:
                    fmt_applied = False
                    for key_col, format_dict in per_row_formatting.items():
                        key_value = data_row.get(key_col)
                        if key_value in format_dict:
                            fmt = format_dict[key_value]
                            if column_title not in merge_columns:
                                if 'number_format' in fmt:
                                    if exception_metric_types and \
                                       any(data_row.get('Metric') == exc_metric and data_row.get('Type') == exc_type for exc_metric, exc_type in exception_metric_types):
                                        current_metric = data_row.get('Metric')
                                        if current_metric == 'Frequency Spend (Rolling 12 months)':
                                            cell.number_format = '#,##0.00'
                                        elif current_metric in ['Loyalty Cost % of Sales', 'Birthday discount cost % of sales']:
                                            cell.number_format = '0.0%'
                                        else:
                                            cell.number_format = fmt['number_format']
                                    else:
                                        cell.number_format = fmt['number_format']
                                if 'font_bold' in fmt and fmt['font_bold']:
                                    cell.font = Font(bold=True)
                            fmt_applied = True
                            break
                    if not fmt_applied:
                        apply_default_formatting(cell, column_title, value, percentage_columns, two_decimal_columns)
                else:
                    apply_default_formatting(cell, column_title, value, percentage_columns, two_decimal_columns)

        # Handle merging cells
        if merge_columns:
            for col in merge_columns:
                col_index = df.columns.get_loc(col) + 1
                cell_value = data_row[col]
                merge_info = merge_ranges[col]
                
                if merge_info['value'] == cell_value:
                    # Value is same as previous, extend the merge range
                    merge_info['end_row'] = row
                else:
                    # New value, finalize previous merge if needed
                    if merge_info['value'] is not None and merge_info['start_row'] != row - 1:
                        ws.merge_cells(start_row=merge_info['start_row'], start_column=col_index,
                                     end_row=row - 1, end_column=col_index)
                        merged_cell = ws.cell(row=merge_info['start_row'], column=col_index)
                        merged_cell.alignment = Alignment(horizontal='left', vertical='top', wrap_text=True)
                        merged_cell.font = Font(bold=True)
                        merged_cell.border = create_black_border()
                    # Start new merge range
                    merge_info['value'] = cell_value
                    merge_info['start_row'] = row
                    
        row += 1

    # Finalize any pending merges
    if merge_columns:
        for col in merge_columns:
            merge_info = merge_ranges[col]
            col_index = df.columns.get_loc(col) + 1
            if merge_info['value'] is not None and merge_info['start_row'] != row - 1:
                ws.merge_cells(start_row=merge_info['start_row'], start_column=col_index,
                             end_row=row - 1, end_column=col_index)
                merged_cell = ws.cell(row=merge_info['start_row'], column=col_index)
                merged_cell.alignment = Alignment(horizontal='left', vertical='top', wrap_text=True)
                merged_cell.font = Font(bold=True)
                merged_cell.border = create_black_border()

    return row

def write_ops_kpi_data(ws, row: int, df: pd.DataFrame, merge_columns: List[str] = None) -> int:
    merge_ranges = {0: {'start_row': row, 'value': None}} if merge_columns else {}

    for idx, data_row in df.iterrows():
        metric_name = str(data_row.iloc[0]).strip()
        clean_metric_name = ' '.join(metric_name.split())

        for col_num, (column_title, value) in enumerate(data_row.items(), 1):
            cell = ws.cell(row=row, column=col_num)
            
            # Identify separator columns and initially set to white fill
            if isinstance(column_title, str) and column_title.startswith('separator_'):
                cell.value = ""
                cell.border = None
                cell.fill = PatternFill(start_color="FFFFFF", end_color="FFFFFF", fill_type="solid")
                continue
            
            cell.value = value
            cell.border = create_black_border()


           

            # Handle metric column alignment
            if col_num == 1:
                cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)
                continue

            # Convert and format data values if applicable
            if isinstance(value, str) and col_num != 1:
                try:
                    is_percentage = clean_metric_name in config.OPS_METRIC_FORMAT_MAPPING and \
                                  config.OPS_METRIC_FORMAT_MAPPING[clean_metric_name].endswith('%')
                    
                    clean_value = value.replace(',', '').replace('%', '')
                    clean_value = float(clean_value)
                    
                    if is_percentage:
                        clean_value = clean_value / 100
                        
                    cell.value = clean_value
                except (ValueError, AttributeError):
                    pass

            if clean_metric_name in config.OPS_METRIC_FORMAT_MAPPING and col_num != 1:
                cell.number_format = config.OPS_METRIC_FORMAT_MAPPING[clean_metric_name]
                cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
            else:
                cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)

                
            if clean_metric_name in ["Average Basket Size", "Retail Basket Size", "Service Basket Size"] and col_num != 1:
                if isinstance(cell.value, (int, float)):
                    cell.number_format = "#,##0"  # No decimals
                cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)


        # Handle merging cells
        if merge_ranges:
            cell_value = data_row.iloc[0]
            merge_info = merge_ranges[0]
            
            if merge_info['value'] == cell_value:
                merge_info['end_row'] = row
            else:
                if merge_info['value'] is not None and merge_info['start_row'] != row - 1:
                    ws.merge_cells(start_row=merge_info['start_row'], start_column=1,
                                 end_row=row - 1, end_column=1)
                    merged_cell = ws.cell(row=merge_info['start_row'], column=1)
                    merged_cell.alignment = Alignment(horizontal='left', vertical='top', wrap_text=True)
                    merged_cell.font = Font(bold=True)
                    merged_cell.border = create_black_border()
                merge_info['value'] = cell_value
                merge_info['start_row'] = row
        
        row += 1

    # Finalize merges
    if merge_ranges:
        merge_info = merge_ranges[0]
        if merge_info['value'] is not None and merge_info['start_row'] != row - 1:
            ws.merge_cells(start_row=merge_info['start_row'], start_column=1,
                         end_row=row - 1, end_column=1)
            merged_cell = ws.cell(row=merge_info['start_row'], column=1)
            merged_cell.alignment = Alignment(horizontal='left', vertical='top', wrap_text=True)
            merged_cell.font = Font(bold=True)
            merged_cell.border = create_black_border()

    # Apply a final white fill to separator columns after all other formatting
    for row_idx in range(row - len(df), row):
        for col_num, column_title in enumerate(df.columns, 1):
            if isinstance(column_title, str) and column_title.startswith('separator_'):
                cell = ws.cell(row=row_idx, column=col_num)
                cell.fill = PatternFill(start_color="FFFFFF", end_color="FFFFFF", fill_type="solid")


    return row

def write_clicks_loyalty_data(ws, row: int, df: pd.DataFrame, merge_columns: List[str] = None) -> int:
    merge_ranges = {0: {'start_row': row, 'value': None}} if merge_columns else {}

    # Define the exact section headers that should be grey
    section_headers = {
        'Sales',             # Only the main section header "Sales"
        'Transactions',      # Only the main section header "Transactions"
        'Guests',           # Only the main section header "Guest Count"
        'Basket size'        # Only the main section header "Basket Size"
    }

    for idx, data_row in df.iterrows():
        # Get the metric name from the first column
        metric_name = str(data_row.iloc[0]).strip()
        # Remove any leading/trailing whitespace and special characters
        clean_metric_name = ' '.join(metric_name.split())

        # Check if this row should be grey (exact match for section headers only)
        is_section_header = clean_metric_name in section_headers

        for col_num, (column_title, value) in enumerate(data_row.items(), 1):
            cell = ws.cell(row=row, column=col_num)
            cell.value = value
            cell.border = create_black_border()

            # Apply grey background for section headers
            if is_section_header:
                cell.fill = PatternFill(start_color="D3D3D3", end_color="D3D3D3", fill_type="solid")
                cell.font = Font(bold=True)

            # Handle the metric column (first column)
            if col_num == 1:
                cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)
                continue

            # Check if this is the Growth column
            is_growth_column = column_title == 'Growth'

            # Convert string values to numbers if possible
            if isinstance(value, str) and col_num != 1:
                try:
                    # Check if the metric requires percentage formatting
                    is_percentage = is_growth_column or (
                        clean_metric_name in config.CLICKS_LOYALTY_FORMAT_MAPPING and 
                        config.CLICKS_LOYALTY_FORMAT_MAPPING[clean_metric_name].endswith('%')
                    )
                    
                    # Remove commas and '%' signs, then convert to float
                    clean_value = value.replace(',', '').replace('%', '')
                    clean_value = float(clean_value)
                    
                    # If it's a percentage, divide by 100
                    if is_percentage:
                        clean_value = clean_value / 100
                        
                    cell.value = clean_value
                except (ValueError, AttributeError):
                    pass

            # Apply specific formatting based on column and metric name
            if is_growth_column:
                cell.number_format = '0.0%'
                cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
            elif clean_metric_name in config.CLICKS_LOYALTY_FORMAT_MAPPING and col_num != 1:
                cell.number_format = config.CLICKS_LOYALTY_FORMAT_MAPPING[clean_metric_name]
                cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
            else:
                cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
                # Apply default number format if it's a number
                if isinstance(cell.value, (int, float)):
                    cell.number_format = '#,##0'

        # Handle merging cells
        if merge_ranges:
            cell_value = data_row.iloc[0]
            merge_info = merge_ranges[0]
            
            if merge_info['value'] == cell_value:
                merge_info['end_row'] = row
            else:
                if merge_info['value'] is not None and merge_info['start_row'] != row - 1:
                    ws.merge_cells(start_row=merge_info['start_row'], start_column=1,
                                 end_row=row - 1, end_column=1)
                    merged_cell = ws.cell(row=merge_info['start_row'], column=1)
                    merged_cell.alignment = Alignment(horizontal='left', vertical='top', wrap_text=True)
                    merged_cell.font = Font(bold=True)
                    merged_cell.border = create_black_border()
                merge_info['value'] = cell_value
                merge_info['start_row'] = row
        
        row += 1

    # Finalize any pending merges
    if merge_ranges:
        merge_info = merge_ranges[0]
        if merge_info['value'] is not None and merge_info['start_row'] != row - 1:
            ws.merge_cells(start_row=merge_info['start_row'], start_column=1,
                         end_row=row - 1, end_column=1)
            merged_cell = ws.cell(row=merge_info['start_row'], column=1)
            merged_cell.alignment = Alignment(horizontal='left', vertical='top', wrap_text=True)
            merged_cell.font = Font(bold=True)
            merged_cell.border = create_black_border()

    return row
def apply_default_formatting(cell, column_title, value, percentage_columns, two_decimal_columns):
    # Apply default formatting
    if column_title in percentage_columns:
        cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
        cell.number_format = "0.0%"  # Apply percentage format with 1 decimal place
    elif isinstance(value, (int, float)):
        if column_title in two_decimal_columns:
            cell.number_format = '#,##0.00'
        else:
            cell.number_format = '#,##0'  # Zero decimal places
        cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
    else:
        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)

def bold_total_rows(ws, df: pd.DataFrame, start_row: int,
                    percentage_columns: List[str], two_decimal_columns: List[str],
                    first_column: int = 1, current_subheader: str = None):
    # Apply special category highlighting for all Ops KPI sections
    if current_subheader and current_subheader.startswith("Ops KPI"):
        highlight_categories = {'Sales', 'Transactions and Basket Size', 'Other KPIs'}
        
        # Iterate over rows using DataFrame index to avoid attribute access errors
        for i, row_data in enumerate(df.itertuples(index=False), start=start_row):
            metric_type = str(row_data[first_column - 1]).strip()

            if metric_type in highlight_categories:
                for col_num in range(1, len(df.columns) + 1):
                    column_title = df.columns[col_num - 1]
                    cell = ws.cell(row=i, column=col_num)
                    
                    # Check if this is a separator column
                    if isinstance(column_title, str) and column_title.startswith('separator_'):
                        # Ensure separator columns remain white
                        cell.fill = PatternFill(start_color="FFFFFF", end_color="FFFFFF", fill_type="solid")
                    else:
                        # Apply gray fill
                        cell.fill = PatternFill(start_color="D3D3D3", end_color="D3D3D3", fill_type="solid")
                    
                    if column_title in percentage_columns:
                        cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
                        cell.number_format = "0.0%"
                    elif isinstance(cell.value, (int, float)):
                        if column_title in two_decimal_columns:
                            cell.number_format = '#,##0.00'
                        else:
                            cell.number_format = '#,##0'
                        cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
                    else:
                        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)
    else:
        # Original total/group logic for other sections
        total_keywords = {'total', 'group'}
        
        for i, row_data in enumerate(df.itertuples(index=False), start=start_row):
            cell_value = str(row_data[first_column - 1]).strip().lower()

            if cell_value in total_keywords:
                for col_num in range(1, len(df.columns) + 1):
                    column_title = df.columns[col_num - 1]
                    cell = ws.cell(row=i, column=col_num)
                    
                    # Check if this is a separator column
                    if isinstance(column_title, str) and column_title.startswith('separator_'):
                        # Ensure separator columns remain white
                        cell.fill = PatternFill(start_color="FFFFFF", end_color="FFFFFF", fill_type="solid")
                    else:
                        # Apply gray fill
                        cell.font = Font(bold=True)
                        cell.fill = PatternFill(start_color="D3D3D3", end_color="D3D3D3", fill_type="solid")
                    
                    if column_title in percentage_columns:
                        cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
                        cell.number_format = "0.0%"
                    elif isinstance(cell.value, (int, float)):
                        if column_title in two_decimal_columns:
                            cell.number_format = '#,##0.00'
                        else:
                            cell.number_format = '#,##0'
                        cell.alignment = Alignment(horizontal="right", vertical="center", wrap_text=True)
                    else:
                        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)

def export_combined_excel_from_template(
    all_dataframes: List[pd.DataFrame],
    subheaders: List[str],
    start_date: str,
    end_date: str,
    template_path: str = "clicks_scorecard_template.xlsx",
    columns_with_two_decimals: Dict[str, List[str]] = None
) -> bytes:
    # Pre-process Ops KPI dataframes
    all_dataframes, subheaders = combine_ops_kpi_dataframes(all_dataframes, subheaders)

    script_dir = os.path.dirname(os.path.abspath(__file__))
    template_full_path = os.path.join(script_dir, template_path)

    wb, ws = load_template(template_full_path)

    execution_time = datetime.now().strftime("%m/%d/%Y %I:%M:%S %p")
    write_metadata(ws, start_date, end_date, execution_time, cell="A2")

    exception_subheaders = ["Total Lines Service", "Total Lines Retail"]

    current_row = 4

    for df, subheader in zip(all_dataframes, subheaders):
        if not isinstance(df, pd.DataFrame) or df.empty:
            continue

        # Identify percentage columns
        percentage_columns = [col for col in df.columns if '%' in col]

        # Process percentage columns to ensure they are numeric and values are between -1 and 1
        for col in percentage_columns:
            # Remove any '%' signs from the data
            df[col] = df[col].replace('%', '', regex=True)
            # Convert to float
            df[col] = pd.to_numeric(df[col], errors='coerce').fillna(0)
            # If absolute values are >=1, divide by 100 to convert to fractions
            df[col] = df[col] / 100

        # Get list of columns that need two decimal places for this subheader
        if columns_with_two_decimals and subheader in columns_with_two_decimals:
            two_decimal_columns = columns_with_two_decimals[subheader]
        else:
            two_decimal_columns = []

        # Write subheader as a bold title
        ws.cell(row=current_row, column=1, value=subheader)
        ws.cell(row=current_row, column=1).font = Font(bold=True, size=12)
        current_row += 1

        write_headers(ws, current_row, df.columns.tolist(),
                      exception_subheaders, subheader)
        current_row += 1

        data_start_row = current_row

        # Choose appropriate write function based on section
        if subheader.startswith("Ops KPI"):
            current_row = write_ops_kpi_data(ws, current_row, df, merge_columns=[0])
        elif subheader == "Clicks Loyalty KPI":
            current_row = write_clicks_loyalty_data(ws, current_row, df, merge_columns=[0])
        else:
            # Original handling for Loyalty KPI and other sections
            if subheader == "Loyalty KPI":
                merge_columns = ['Metric']
                per_row_formatting = {
                    'Type': {
                        'Current': {'number_format': '#,##0'},
                        'Growth period on period': {'number_format': '0.0%'},
                        'Contribution to total': {'number_format': '0.0%'},
                    }
                }
                exception_metric_types = [
                    ('Frequency Spend (Rolling 12 months)', 'Current'),
                    ('Loyalty Cost % of Sales', 'Current'),
                    ('Birthday discount cost % of sales', 'Current'),
                ]

                if 'Frequency Spend (Rolling 12 months)' in df['Metric'].values:
                    two_decimal_columns += [col for col in df.columns if col not in ['Metric', 'Type']]

                if 'Loyalty Cost % of Sales' in df['Metric'].values or 'Birthday discount cost % of sales' in df['Metric'].values:
                    percentage_columns += [col for col in df.columns if col not in ['Metric', 'Type']]
            else:
                merge_columns = None
                per_row_formatting = None
                exception_metric_types = None

            current_row = write_data(ws, current_row, df, percentage_columns, two_decimal_columns,
                                   merge_columns=merge_columns, per_row_formatting=per_row_formatting,
                                   exception_metric_types=exception_metric_types)

        data_end_row = current_row - 1

        # Adjust column widths
        for col_num, column_title in enumerate(df.columns, 1):
            col_letter = get_column_letter(col_num)
            max_length = max(
                len(str(cell.value)) if cell.value is not None else 0
                for cell in ws[col_letter]
                if cell.row >= data_start_row - 2
            )
            adjusted_width = (max_length + 2)
            ws.column_dimensions[col_letter].width = adjusted_width

        # Pass percentage_columns and two_decimal_columns to bold_total_rows
        bold_total_rows(ws, df, data_start_row,
                       percentage_columns, two_decimal_columns,
                       first_column=1, current_subheader=subheader)

        current_row += 1

    # Set the first column width to 25
    ws.column_dimensions['A'].width = 35
    fixed_width = 15.00
    for col in ws.columns:
        col_letter = get_column_letter(col[0].column)
        if col_letter != 'A':
            ws.column_dimensions[col_letter].width = fixed_width

    output = io.BytesIO()
    wb.save(output)
    output.seek(0)

    return output.read()