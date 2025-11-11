"""
Utility to get fiscal week dates for Last Year based on This Year's fiscal week
"""
import pandas as pd
import config
import database_utils as dut
import utils as ut


def safe_print(*args, **kwargs):
    """
    Safely print with encoding error handling.
    """
    try:
        print(*args, **kwargs)
    except (OSError, UnicodeEncodeError):
        # Silently fail on encoding errors to prevent crashes
        pass


def get_fiscal_week_from_date(session, date_str: str):
    """
    Get fiscal week information for a given date from the retail calendar table.
    
    Args:
        session: Snowflake session
        date_str: Date string in YYYY-MM-DD format
        
    Returns:
        Dict with fiscal_year, week_of_fiscal_year, week_start_date, week_end_date, or None if not found
    """
    try:
        query = """
        SELECT 
            fiscal_year,
            week_of_fiscal_year,
            week_start_date,
            week_end_date
        FROM marts.common.dim_date_retail
        WHERE DATE(calendar_date) = '{date_str}'
        LIMIT 1
        """
        
        params = {"date_str": date_str}
        query = query.format(**params)
        
        result = dut.execute_query(session, query, {})
        
        if not result.empty:
            return {
                'fiscal_year': str(result['FISCAL_YEAR'].iloc[0]),
                'week_of_fiscal_year': int(result['WEEK_OF_FISCAL_YEAR'].iloc[0]),
                'week_start_date': pd.to_datetime(result['WEEK_START_DATE'].iloc[0]),
                'week_end_date': pd.to_datetime(result['WEEK_END_DATE'].iloc[0])
            }
    except Exception as e:
        safe_print(f"DEBUG: Error with dim_date_retail: {e}")
    
    return None


def get_last_year_dates_for_fiscal_week(session, ty_start_date: str, ty_end_date: str):
    """
    Get the Last Year dates for the corresponding fiscal week.
    
    Business Rule:
    - Get fiscal week for This Year (TY) start date
    - Add 1 to get next fiscal week
    - Find that fiscal week in Last Year (same fiscal year string, previous calendar year)
    - Return start and end dates for that week
    
    Args:
        session: Snowflake session
        ty_start_date: This Year start date (YYYY-MM-DD)
        ty_end_date: This Year end date (YYYY-MM-DD)
        
    Returns:
        Tuple of (ly_start_date, ly_end_date) as strings
    """
    # Get fiscal week for the start date of This Year
    fiscal_info = get_fiscal_week_from_date(session, ty_start_date)
    
    if not fiscal_info:
        # Fallback to simple year subtraction
        ty_start = pd.to_datetime(ty_start_date)
        ty_end = pd.to_datetime(ty_end_date)
        ly_start = (ty_start - pd.DateOffset(years=1)).strftime('%Y-%m-%d')
        ly_end = (ty_end - pd.DateOffset(years=1)).strftime('%Y-%m-%d')
        safe_print(f"DEBUG: Using fallback dates - LY: {ly_start} to {ly_end}")
        return ly_start, ly_end
    
    fiscal_year_str = fiscal_info['fiscal_year']  # e.g., "2024-2025"
    week_num = fiscal_info['week_of_fiscal_year']
    
    safe_print(f"DEBUG: TY fiscal_year={fiscal_year_str}, week_of_fiscal_year={week_num}")
    
    # Add 1 to get next fiscal week
    target_week_num = week_num + 1
    
    safe_print(f"DEBUG: Target fiscal week for LY: {target_week_num}")
    
    # Extract the year parts from fiscal year (e.g., "2024-2025" -> 2024, 2025)
    fiscal_year_parts = fiscal_year_str.split('-')
    if len(fiscal_year_parts) == 2:
        # Get last year's fiscal year (e.g., "2023-2024")
        ly_fiscal_year_start = int(fiscal_year_parts[0]) - 1
        ly_fiscal_year_end = int(fiscal_year_parts[1]) - 1
        ly_fiscal_year_str = f"{ly_fiscal_year_start}-{ly_fiscal_year_end}"
    else:
        # Fallback if format is unexpected
        ty_start = pd.to_datetime(ty_start_date)
        ty_end = pd.to_datetime(ty_end_date)
        ly_start = (ty_start - pd.DateOffset(years=1)).strftime('%Y-%m-%d')
        ly_end = (ty_end - pd.DateOffset(years=1)).strftime('%Y-%m-%d')
        return ly_start, ly_end
    
    # Query for the dates in Last Year with the target fiscal week
    try:
        query = f"""
        SELECT 
            week_start_date,
            week_end_date
        FROM marts.common.dim_date_retail
        WHERE fiscal_year = '{ly_fiscal_year_str}'
          AND week_of_fiscal_year = {target_week_num}
        ORDER BY calendar_date
        LIMIT 1
        """
        
        result = dut.execute_query(session, query, {})
        
        if not result.empty:
            ly_start = pd.to_datetime(result['WEEK_START_DATE'].iloc[0]).strftime('%Y-%m-%d')
            ly_end = pd.to_datetime(result['WEEK_END_DATE'].iloc[0]).strftime('%Y-%m-%d')
            
            safe_print(f"DEBUG: Got fiscal week dates - LY: {ly_start} to {ly_end}")
            return ly_start, ly_end
    except Exception as e:
        safe_print(f"DEBUG: Error querying dim_date_retail for LY: {e}")
    
    # Fallback to simple year subtraction
    ty_start = pd.to_datetime(ty_start_date)
    ty_end = pd.to_datetime(ty_end_date)
    ly_start = (ty_start - pd.DateOffset(years=1)).strftime('%Y-%m-%d')
    ly_end = (ty_end - pd.DateOffset(years=1)).strftime('%Y-%m-%d')
    safe_print(f"DEBUG: Using fallback dates - LY: {ly_start} to {ly_end}")
    return ly_start, ly_end

