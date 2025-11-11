#!/usr/bin/env python3
"""
Setup script for Sorbet Weekly Scorecard Project
Run this script to install dependencies and verify the setup
"""

import subprocess
import sys
import os

def install_requirements():
    """Install required packages from requirements.txt"""
    print("📦 Installing required packages...")
    try:
        subprocess.check_call([sys.executable, "-m", "pip", "install", "-r", "requirements.txt"])
        print("✅ Requirements installed successfully!")
        return True
    except subprocess.CalledProcessError as e:
        print(f"❌ Error installing requirements: {e}")
        return False

def verify_files():
    """Verify that all required files are present"""
    print("🔍 Verifying project files...")
    
    required_files = [
        "Sorbet_Weekly_Scorecard.py",
        "config.py",
        "utils.py",
        "clicks_scorecard_weekly.py",
        "excel_format.py",
        "date_utils.py",
        "database_utils.py",
        "requirements.txt",
        "README.md"
    ]
    
    missing_files = []
    for file in required_files:
        if not os.path.exists(file):
            missing_files.append(file)
    
    if missing_files:
        print(f"❌ Missing files: {', '.join(missing_files)}")
        return False
    else:
        print("✅ All required files present!")
        return True

def verify_sql_files():
    """Verify that SQL files are present"""
    print("🔍 Verifying SQL files...")
    
    sql_dir = "sql"
    if not os.path.exists(sql_dir):
        print("❌ SQL directory not found!")
        return False
    
    sql_files = os.listdir(sql_dir)
    if len(sql_files) < 10:  # Should have many SQL files
        print(f"❌ Expected more SQL files, found only {len(sql_files)}")
        return False
    
    print(f"✅ Found {len(sql_files)} SQL files!")
    return True

def main():
    """Main setup function"""
    print("🚀 Sorbet Weekly Scorecard Project Setup")
    print("=" * 50)
    
    # Verify files
    if not verify_files():
        print("❌ Setup failed: Missing required files")
        return False
    
    if not verify_sql_files():
        print("❌ Setup failed: SQL files issue")
        return False
    
    # Install requirements
    if not install_requirements():
        print("❌ Setup failed: Could not install requirements")
        return False
    
    print("\n🎉 Setup completed successfully!")
    print("\n📋 Next steps:")
    print("1. Update config.py with your Snowflake credentials")
    print("2. Run: streamlit run Sorbet_Weekly_Scorecard.py --server.port 8506")
    print("3. Access: http://localhost:8506")
    print("\n📖 See README.md for detailed instructions")
    
    return True

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)
