"""
Database Utilities Module
"""

import streamlit as st
import pandas as pd
from typing import Dict, Optional

def execute_query(session, query: str, params: Optional[Dict] = None) -> pd.DataFrame:
    """
    Execute a query and return the result as a DataFrame.
    """
    try:
        # Check if query is empty
        if not query or query.strip() == "":
            st.error("Cannot execute empty query.")
            return pd.DataFrame()
        
        cursor = session.cursor()
        if params:
            modified_query = query.format(**params)
            cursor.execute(modified_query)
        else:
            cursor.execute(query)
        
        # Get column names - check if cursor.description exists
        if cursor.description is None:
            cursor.close()
            st.warning("Query executed but returned no columns. This may indicate an empty result set or an invalid query.")
            return pd.DataFrame()
        
        columns = [desc[0] for desc in cursor.description]
        
        # Fetch all results
        results = cursor.fetchall()
        
        # Create DataFrame
        result = pd.DataFrame(results, columns=columns)
        
        cursor.close()
        return result
    except Exception as e:
        st.error(f"Error executing query: {str(e)}")
        return pd.DataFrame()

def read_sql_query(file_path: str) -> str:
    """
    Read an SQL query from a file and return it as a string.
    """
    try:
        with open(file_path, "r", encoding="utf-8") as file:
            return file.read()
    except FileNotFoundError:
        st.error(f"SQL file not found. Please ensure the file path is correct: {file_path}")
        return ""
