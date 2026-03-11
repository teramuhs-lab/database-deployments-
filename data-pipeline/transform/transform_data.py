"""
Transform Data Script
=====================
Reads raw extracted data from staging and applies cleaning/transformations.

DBA ANALOGY:
This is like an UPDATE query that fixes data issues before loading into
a clean table. In SSIS, this would be your Derived Column + Conditional Split.

WHAT IT DOES:
1. Reads raw data from the staging file (output of extract step)
2. Cleans and standardizes each column
3. Flags rows with issues (doesn't delete them — flags them)
4. Saves cleaned data to a new file for the validate step

TRANSFORMATIONS APPLIED:
- Trim whitespace from all text fields
- Standardize email to lowercase
- Validate date format (YYYY-MM-DD)
- Replace missing names with "UNKNOWN"
- Flag invalid emails
- Flag negative revenue
- Normalize Status to known values (Active/Inactive)

USAGE:
    python transform_data.py --input staging/raw_customers.csv --output staging/cleaned_customers.csv
"""

import argparse
import csv
import os
import re
import sys
from datetime import datetime


def log(message):
    """Print a timestamped log message."""
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    print(f"[{timestamp}] {message}")


def is_valid_email(email):
    """
    Basic email validation.
    Checks for: something@something.something
    """
    if not email:
        return False
    pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
    return bool(re.match(pattern, email))


def is_valid_date(date_str):
    """
    Check if a string is a valid YYYY-MM-DD date.
    """
    try:
        datetime.strptime(date_str, "%Y-%m-%d")
        return True
    except (ValueError, TypeError):
        return False


def transform_row(row):
    """
    Apply all transformations to a single row.
    Returns the cleaned row plus a list of issues found.

    DBA ANALOGY: This is like a CASE statement that checks each column
    and fixes or flags problems.
    """
    issues = []

    # --- Trim all text fields ---
    for key in row:
        if row[key]:
            row[key] = row[key].strip()

    # --- FirstName: replace blank with UNKNOWN ---
    if not row.get("FirstName"):
        row["FirstName"] = "UNKNOWN"
        issues.append("missing_first_name")

    # --- LastName: replace blank with UNKNOWN ---
    if not row.get("LastName"):
        row["LastName"] = "UNKNOWN"
        issues.append("missing_last_name")

    # --- Email: lowercase + validate ---
    email = row.get("Email", "")
    if email:
        row["Email"] = email.lower()
        if not is_valid_email(row["Email"]):
            issues.append("invalid_email")
    else:
        row["Email"] = ""
        issues.append("missing_email")

    # --- CreatedDate: validate format ---
    if not is_valid_date(row.get("CreatedDate", "")):
        issues.append("invalid_date")
        # Keep the original value so the validate step can report it

    # --- Status: normalize to known values ---
    status = row.get("Status", "").strip()
    known_statuses = {"active", "inactive"}
    if status.lower() not in known_statuses:
        issues.append("unknown_status")
        row["Status"] = "Review"  # Flag for manual review
    else:
        row["Status"] = status.capitalize()  # Standardize casing

    # --- Revenue: check for negative values ---
    try:
        revenue = float(row.get("Revenue", 0))
        if revenue < 0:
            issues.append("negative_revenue")
    except (ValueError, TypeError):
        issues.append("invalid_revenue")

    return row, issues


def transform_data(input_path, output_path):
    """
    Read raw data, apply transformations, write cleaned data.
    """
    log(f"Reading raw data from: {input_path}")

    if not os.path.exists(input_path):
        log(f"ERROR: Input file not found: {input_path}")
        sys.exit(1)

    # Read raw data
    rows = []
    with open(input_path, "r", newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        columns = list(reader.fieldnames)
        for row in reader:
            rows.append(row)

    log(f"Read {len(rows)} rows")

    # Add a new column to track data quality issues
    output_columns = columns + ["DataQualityFlags"]

    # Transform each row
    cleaned_rows = []
    total_issues = 0
    issue_summary = {}

    for row in rows:
        cleaned_row, issues = transform_row(row)

        # Store flags as pipe-separated string (easy to parse later)
        cleaned_row["DataQualityFlags"] = "|".join(issues) if issues else "clean"
        cleaned_rows.append(cleaned_row)

        # Track issue counts for the summary
        total_issues += len(issues)
        for issue in issues:
            issue_summary[issue] = issue_summary.get(issue, 0) + 1

    # Write cleaned data
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=output_columns)
        writer.writeheader()
        writer.writerows(cleaned_rows)

    log(f"Saved cleaned data to: {output_path}")

    # Print transformation summary
    clean_count = sum(1 for r in cleaned_rows if r["DataQualityFlags"] == "clean")
    flagged_count = len(cleaned_rows) - clean_count

    log("=" * 50)
    log("TRANSFORMATION SUMMARY")
    log("=" * 50)
    log(f"Total rows:    {len(cleaned_rows)}")
    log(f"Clean rows:    {clean_count}")
    log(f"Flagged rows:  {flagged_count}")

    if issue_summary:
        log("Issues found:")
        for issue, count in sorted(issue_summary.items()):
            log(f"  - {issue}: {count}")

    return len(cleaned_rows), flagged_count


def main():
    parser = argparse.ArgumentParser(description="Transform and clean extracted data")
    parser.add_argument("--input", required=True, help="Input file (from extract step)")
    parser.add_argument("--output", required=True, help="Output file (for validate step)")
    args = parser.parse_args()

    log("=" * 50)
    log("DATA TRANSFORMATION")
    log("=" * 50)

    row_count, flagged_count = transform_data(args.input, args.output)

    log("=" * 50)
    log(f"TRANSFORMATION COMPLETE: {row_count} rows processed, {flagged_count} flagged")
    log("=" * 50)


if __name__ == "__main__":
    main()
