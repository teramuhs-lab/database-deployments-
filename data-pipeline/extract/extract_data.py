"""
Extract Data Script
====================
Extracts data from a source (SQL Server or CSV file) and saves it
as a staging file for the transform step.

DBA ANALOGY:
This is like running a SELECT query and saving the results to a file.
In SSIS, this would be your Source component.

WHAT IT DOES:
1. Connects to the data source (SQL Server or CSV)
2. Reads the data
3. Saves it to a staging area (output CSV)
4. Logs what happened (row counts, timestamps)

USAGE:
    # From CSV (for learning):
    python extract_data.py --source csv --input sample-data/customers.csv --output staging/raw_customers.csv

    # From SQL Server (production):
    python extract_data.py --source sqlserver --server "dev-sql01" --database "AppDB" \
        --query "SELECT * FROM dbo.Customers" --output staging/raw_customers.csv
"""

import argparse
import csv
import os
import sys
from datetime import datetime


def log(message):
    """Print a timestamped log message."""
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    print(f"[{timestamp}] {message}")


def extract_from_csv(input_path, output_path):
    """
    Extract data from a CSV file (for learning/testing).
    In production, you'd replace this with a SQL Server connection.
    """
    log(f"Extracting from CSV: {input_path}")

    if not os.path.exists(input_path):
        log(f"ERROR: Source file not found: {input_path}")
        sys.exit(1)

    # Read the source file
    rows = []
    with open(input_path, "r", newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        columns = reader.fieldnames
        for row in reader:
            rows.append(row)

    row_count = len(rows)
    log(f"Read {row_count} rows with {len(columns)} columns")
    log(f"Columns: {', '.join(columns)}")

    # Write to staging area
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=columns)
        writer.writeheader()
        writer.writerows(rows)

    log(f"Saved to staging: {output_path}")
    return row_count


def extract_from_sqlserver(server, database, query, output_path, username=None, password=None):
    """
    Extract data from SQL Server using pyodbc.
    Requires: pip install pyodbc
    """
    log(f"Extracting from SQL Server: {server}/{database}")

    try:
        import pyodbc
    except ImportError:
        log("ERROR: pyodbc not installed. Run: pip install pyodbc")
        log("For learning, use --source csv instead.")
        sys.exit(1)

    # Build connection string
    if username and password:
        conn_str = (
            f"DRIVER={{ODBC Driver 18 for SQL Server}};"
            f"SERVER={server};"
            f"DATABASE={database};"
            f"UID={username};"
            f"PWD={password};"
            f"Encrypt=yes;TrustServerCertificate=yes;"
        )
    else:
        # Windows Authentication
        conn_str = (
            f"DRIVER={{ODBC Driver 18 for SQL Server}};"
            f"SERVER={server};"
            f"DATABASE={database};"
            f"Trusted_Connection=yes;"
            f"Encrypt=yes;TrustServerCertificate=yes;"
        )

    log(f"Running query: {query[:100]}...")

    conn = pyodbc.connect(conn_str)
    cursor = conn.cursor()
    cursor.execute(query)

    columns = [desc[0] for desc in cursor.description]
    rows = cursor.fetchall()

    log(f"Read {len(rows)} rows with {len(columns)} columns")

    # Write to staging area
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(columns)
        writer.writerows(rows)

    cursor.close()
    conn.close()

    log(f"Saved to staging: {output_path}")
    return len(rows)


def main():
    parser = argparse.ArgumentParser(description="Extract data from source to staging")
    parser.add_argument("--source", required=True, choices=["csv", "sqlserver"],
                        help="Data source type")
    parser.add_argument("--input", help="Input CSV file path (for csv source)")
    parser.add_argument("--server", help="SQL Server hostname (for sqlserver source)")
    parser.add_argument("--database", help="Database name (for sqlserver source)")
    parser.add_argument("--query", help="SQL query to execute (for sqlserver source)")
    parser.add_argument("--username", help="SQL login username")
    parser.add_argument("--password", help="SQL login password")
    parser.add_argument("--output", required=True, help="Output staging file path")
    args = parser.parse_args()

    log("=" * 50)
    log("DATA EXTRACTION")
    log("=" * 50)

    if args.source == "csv":
        if not args.input:
            log("ERROR: --input is required for csv source")
            sys.exit(1)
        row_count = extract_from_csv(args.input, args.output)
    elif args.source == "sqlserver":
        if not all([args.server, args.database, args.query]):
            log("ERROR: --server, --database, and --query are required for sqlserver source")
            sys.exit(1)
        row_count = extract_from_sqlserver(
            args.server, args.database, args.query, args.output,
            args.username, args.password
        )

    log("=" * 50)
    log(f"EXTRACTION COMPLETE: {row_count} rows extracted")
    log("=" * 50)


if __name__ == "__main__":
    main()
