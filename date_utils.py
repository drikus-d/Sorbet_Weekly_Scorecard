"""
Dynamic Date Utilities for Weekly Scorecard Reports

This module provides functions to calculate dynamic dates for weekly reports
based on the current date and business rules.
"""

import pandas as pd
from datetime import datetime, timedelta
from typing import Tuple


def get_reporting_week_dates(current_date: datetime = None) -> Tuple[pd.Timestamp, pd.Timestamp]:
    """
    Calculate the reporting week dates based on the current date.
    
    Business Rule:
    - If current date is within the current week (Monday to Sunday inclusive),
      then report on the PREVIOUS week (Monday to Sunday)
    - If current date is outside the current week, report on the most recent complete week
    
    Args:
        current_date: The current date (defaults to today if None)
        
    Returns:
        Tuple of (week_start_date, week_end_date) for the reporting period
    """
    if current_date is None:
        current_date = datetime.now()
    
    # Convert to pandas Timestamp for consistency
    current_date = pd.Timestamp(current_date)
    
    # Get the current week's Monday (start of current week)
    current_weekday = current_date.weekday()  # Monday = 0, Sunday = 6
    current_week_monday = current_date - pd.Timedelta(days=current_weekday)
    
    # Get the current week's Sunday (end of current week)
    current_week_sunday = current_week_monday + pd.Timedelta(days=6)
    
    # Business Rule: If we're within the current week (inclusive), report on previous week
    if current_date >= current_week_monday and current_date <= current_week_sunday:
        # Report on the previous week
        reporting_week_monday = current_week_monday - pd.Timedelta(days=7)
        reporting_week_sunday = current_week_sunday - pd.Timedelta(days=7)
    else:
        # Report on the most recent complete week
        reporting_week_monday = current_week_monday - pd.Timedelta(days=7)
        reporting_week_sunday = current_week_sunday - pd.Timedelta(days=7)
    
    return reporting_week_monday, reporting_week_sunday


def get_financial_year_dates(reporting_end_date: pd.Timestamp) -> Tuple[pd.Timestamp, pd.Timestamp]:
    """
    Calculate the financial year start and end dates based on reporting end date.
    
    Financial year runs from September 1st to August 31st.
    
    Args:
        reporting_end_date: The end date of the reporting week
        
    Returns:
        Tuple of (financial_year_start, financial_year_end)
    """
    # Determine the financial year
    if reporting_end_date.month > 9 or (reporting_end_date.month == 9 and reporting_end_date.day > 1):
        # We're in the current financial year
        financial_year_start = pd.to_datetime(f"{reporting_end_date.year}-09-01")
        financial_year_end = pd.to_datetime(f"{reporting_end_date.year + 1}-08-31")
    else:
        # We're in the previous financial year
        financial_year_start = pd.to_datetime(f"{reporting_end_date.year - 1}-09-01")
        financial_year_end = pd.to_datetime(f"{reporting_end_date.year}-08-31")
    
    return financial_year_start, financial_year_end


def get_month_to_date_start(reporting_end_date: pd.Timestamp, run_date: pd.Timestamp = None) -> pd.Timestamp:
    """
    Calculate the month-to-date start date using a straightforward calculation.
    
    Business Rule:
    - MTD is from the 1st of the current month until (today - 1 day)
    - If today is the 1st of the month, show the entire previous month
    
    Args:
        reporting_end_date: The end date of the reporting week
        run_date: The date the report is being run (defaults to reporting_end_date if None)
        
    Returns:
        Month-to-date start date
    """
    # Use run_date if provided, otherwise use reporting_end_date
    if run_date is None:
        run_date = reporting_end_date
    
    # Get the current date (today) - this is what determines MTD
    # If run_date is today, use it; otherwise use reporting_end_date as proxy
    current_date = run_date
    
    # Check if today is the 1st of the month
    if current_date.day == 1:
        # Show entire previous month
        if current_date.month == 1:
            # If January 1st, previous month is December of previous year
            previous_month_start = pd.to_datetime(f"{current_date.year - 1}-12-01")
        else:
            # Previous month is last month
            previous_month_start = pd.to_datetime(f"{current_date.year}-{current_date.month - 1:02d}-01")
        return previous_month_start
    else:
        # MTD is from 1st of current month until (today - 1 day)
        # So the start date is the 1st of the current month
        current_month_start = pd.to_datetime(f"{current_date.year}-{current_date.month:02d}-01")
        return current_month_start


def get_year_to_date_start(reporting_end_date: pd.Timestamp) -> pd.Timestamp:
    """
    Calculate the year-to-date start date (financial year start).
    
    Args:
        reporting_end_date: The end date of the reporting week
        
    Returns:
        Year-to-date start date (financial year start as Monday)
    """
    fy_start, _ = get_financial_year_dates(reporting_end_date)
    
    # Ensure it's a Monday
    fy_start_monday = fy_start - pd.Timedelta(days=fy_start.weekday())
    
    return fy_start_monday


def get_year_to_date_end() -> pd.Timestamp:
    """
    Calculate the year-to-date end date.
    
    Business Rule:
    - YTD end date is (today - 1 day)
    - This ensures YTD includes data up to yesterday
    
    Returns:
        Year-to-date end date (today - 1 day)
    """
    # Always use actual "today" (datetime.now()), not a selected run_date
    today = datetime.now()
    today_ts = pd.Timestamp(today.year, today.month, today.day)
    
    # YTD end date is (today - 1 day)
    ytd_end_date = today_ts - pd.Timedelta(days=1)
    
    return ytd_end_date


def format_report_banner(reporting_start_date: pd.Timestamp, reporting_end_date: pd.Timestamp, 
                        current_date: datetime = None) -> str:
    """
    Format the report banner with dynamic dates.
    
    Args:
        reporting_start_date: Start date of the reporting week
        reporting_end_date: End date of the reporting week
        current_date: Current date (defaults to now)
        
    Returns:
        Formatted banner string
    """
    if current_date is None:
        current_date = datetime.now()
    
    # Format dates
    report_generated = current_date.strftime("%A, %B %d, %Y at %I:%M %p")
    week_range = f"{reporting_start_date.strftime('%B %d')} - {reporting_end_date.strftime('%B %d, %Y')}"
    
    # Get month start and financial year start
    month_start = get_month_to_date_start(reporting_end_date)
    fy_start = get_year_to_date_start(reporting_end_date)
    
    month_start_str = month_start.strftime("%B %d, %Y")
    fy_start_str = fy_start.strftime("%B %d, %Y")
    
    return f"Week: {week_range}"


def get_month_to_date_end(run_date: pd.Timestamp) -> pd.Timestamp:
    """
    Calculate the month-to-date end date.
    
    Business Rule:
    - MTD end date is (today - 1 day) if today is not the 1st
    - If today is the 1st, MTD end date is the last day of the previous month
    
    Args:
        run_date: The date the report is being run
        
    Returns:
        Month-to-date end date
    """
    # Normalize to date only (remove time component)
    run_date_normalized = pd.Timestamp(run_date.year, run_date.month, run_date.day)
    
    # Check if today is the 1st of the month
    if run_date_normalized.day == 1:
        # Show entire previous month, so end date is last day of previous month
        if run_date_normalized.month == 1:
            # If January 1st, previous month is December of previous year
            previous_month_end = pd.Timestamp(run_date_normalized.year - 1, 12, 31)
        else:
            # Previous month is last month - get last day of that month
            # Go to first day of current month, then subtract 1 day
            first_of_current = pd.Timestamp(run_date_normalized.year, run_date_normalized.month, 1)
            previous_month_end = first_of_current - pd.Timedelta(days=1)
        return previous_month_end
    else:
        # MTD end date is (today - 1 day)
        mtd_end_date = run_date_normalized - pd.Timedelta(days=1)
        return mtd_end_date


def get_all_report_dates(current_date: datetime = None) -> dict:
    """
    Get all report dates in one function call.
    
    Args:
        current_date: Current date (defaults to now). Used for reporting week calculation.
        For MTD calculation, always uses datetime.now() to get actual "today"
        
    Returns:
        Dictionary with all calculated dates
    """
    if current_date is None:
        current_date = datetime.now()
    
    # Convert to pandas Timestamp and normalize to date only (remove time component)
    current_date_ts = pd.Timestamp(current_date)
    current_date_ts = pd.Timestamp(current_date_ts.year, current_date_ts.month, current_date_ts.day)
    
    # Get reporting week dates (uses current_date/run_date for historical reporting)
    wtd_start_date, end_date = get_reporting_week_dates(current_date)
    
    # For MTD calculation, always use actual "today" (datetime.now()), not the selected run_date
    # This ensures MTD is always calculated from the 1st of the month until (today - 1)
    today = datetime.now()
    today_ts = pd.Timestamp(today.year, today.month, today.day)
    
    # Get other dates - use today_ts for MTD and YTD end date calculation
    mtd_start_date = get_month_to_date_start(end_date, today_ts)
    mtd_end_date = get_month_to_date_end(today_ts)
    ytd_start_date = get_year_to_date_start(end_date)
    ytd_end_date = get_year_to_date_end()  # Always uses today() - 1 day
    
    # Get financial year dates
    fy_start, fy_end = get_financial_year_dates(end_date)
    
    return {
        'current_date': pd.Timestamp(current_date),
        'wtd_start_date': wtd_start_date,
        'end_date': end_date,
        'mtd_start_date': mtd_start_date,
        'mtd_end_date': mtd_end_date,
        'ytd_start_date': ytd_start_date,
        'ytd_end_date': ytd_end_date,
        'financial_year_start': fy_start,
        'financial_year_end': fy_end,
        'report_banner': format_report_banner(wtd_start_date, end_date, current_date)
    }


# Example usage and testing
if __name__ == "__main__":
    # Test with today's date (Monday, September 29, 2025)
    test_date = datetime(2025, 9, 29)  # Monday
    
    print("=== Testing Dynamic Date System ===")
    print(f"Test Date: {test_date.strftime('%A, %B %d, %Y')}")
    print()
    
    # Get all dates
    dates = get_all_report_dates(test_date)
    
    print("Calculated Dates:")
    print(f"Week Start (Monday): {dates['wtd_start_date'].strftime('%A, %B %d, %Y')}")
    print(f"Week End (Sunday): {dates['end_date'].strftime('%A, %B %d, %Y')}")
    print(f"Month Start: {dates['mtd_start_date'].strftime('%A, %B %d, %Y')}")
    print(f"Year Start: {dates['ytd_start_date'].strftime('%A, %B %d, %Y')}")
    print()
    print("Report Banner:")
    print(dates['report_banner'])












