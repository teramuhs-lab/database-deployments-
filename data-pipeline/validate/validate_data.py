"""
Validate Data Script
====================
Runs data quality checks on the transformed data and generates a report.

DBA ANALOGY:
This is like running DBCC CHECKDB or a set of constraint checks before
loading data into a production table. In SSIS, this would be your
error output path + row count validation.

WHAT IT DOES:
1. Reads the cleaned/transformed data
2. Runs a series of quality checks (like database constraints)
3. Generates a pass/fail report
4. Exits with code 0 (pass) or 1 (fail) so the pipeline knows the result

QUALITY CHECKS:
- Row count > 0 (not empty)
- Required columns exist (schema check)
- No rows with critical issues (missing_email + invalid_date = critical)
- Flagged row percentage below threshold (default: 50%)
- No duplicate CustomerIDs

USAGE:
    python validate_data.py --input staging/cleaned_customers.csv --threshold 50

    # Strict mode (fail if ANY rows are flagged):
    python validate_data.py --input staging/cleaned_customers.csv --threshold 0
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


def read_data(input_path):
    """Read the transformed CSV file."""
    if not os.path.exists(input_path):
        log(f"ERROR: Input file not found: {input_path}")
        sys.exit(1)

    rows = []
    with open(input_path, "r", newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        columns = list(reader.fieldnames) if reader.fieldnames else []
        for row in reader:
            rows.append(row)

    return rows, columns


def check_not_empty(rows):
    """Check 1: Data file has at least one row."""
    passed = len(rows) > 0
    return {
        "check": "Row Count",
        "passed": passed,
        "detail": f"{len(rows)} rows" if passed else "File is empty",
    }


def check_required_columns(columns):
    """
    Check 2: All required columns exist.
    Like checking that a table has the expected schema before INSERT.
    """
    required = {"CustomerID", "FirstName", "LastName", "Email", "CreatedDate", "Status", "Revenue"}
    missing = required - set(columns)
    passed = len(missing) == 0
    return {
        "check": "Required Columns",
        "passed": passed,
        "detail": "All present" if passed else f"Missing: {', '.join(missing)}",
    }


def check_no_duplicates(rows):
    """
    Check 3: No duplicate CustomerIDs.
    Like a PRIMARY KEY constraint.
    """
    ids = [row.get("CustomerID", "") for row in rows]
    seen = set()
    duplicates = set()
    for id_val in ids:
        if id_val in seen:
            duplicates.add(id_val)
        seen.add(id_val)

    passed = len(duplicates) == 0
    return {
        "check": "No Duplicate IDs",
        "passed": passed,
        "detail": "All unique" if passed else f"Duplicates: {', '.join(duplicates)}",
    }


def check_flagged_threshold(rows, threshold_pct):
    """
    Check 4: Percentage of flagged rows is below threshold.
    Like a data quality SLA — if more than X% of rows have issues, fail the load.
    """
    if len(rows) == 0:
        return {"check": "Flagged Row %", "passed": True, "detail": "No rows to check"}

    flagged = sum(1 for r in rows if r.get("DataQualityFlags", "") != "clean")
    pct = (flagged / len(rows)) * 100

    passed = pct <= threshold_pct
    return {
        "check": f"Flagged Rows <= {threshold_pct}%",
        "passed": passed,
        "detail": f"{flagged}/{len(rows)} rows flagged ({pct:.1f}%)",
    }


def check_critical_issues(rows):
    """
    Check 5: No rows have CRITICAL issue combinations.
    A row with BOTH missing_email AND invalid_date is considered unrecoverable.
    Like a NOT NULL + CHECK constraint combo.
    """
    critical_rows = []
    for i, row in enumerate(rows, 1):
        flags = row.get("DataQualityFlags", "")
        if "missing_email" in flags and "invalid_date" in flags:
            critical_rows.append(str(i))

    passed = len(critical_rows) == 0
    return {
        "check": "No Critical Combos",
        "passed": passed,
        "detail": "None found" if passed else f"Critical rows: {', '.join(critical_rows)}",
    }


def generate_report(results, rows):
    """
    Print a formatted validation report.
    Like the output of DBCC CHECKDB — a summary of what passed and what failed.
    """
    log("=" * 60)
    log("DATA QUALITY VALIDATION REPORT")
    log("=" * 60)

    all_passed = True
    for result in results:
        status = "PASS" if result["passed"] else "FAIL"
        if not result["passed"]:
            all_passed = False
        log(f"  [{status}] {result['check']}: {result['detail']}")

    log("=" * 60)

    # Show flagged row details
    flagged_rows = [r for r in rows if r.get("DataQualityFlags", "") != "clean"]
    if flagged_rows:
        log("FLAGGED ROW DETAILS:")
        for row in flagged_rows:
            log(f"  CustomerID {row.get('CustomerID', '?')}: {row.get('DataQualityFlags', '')}")

    log("=" * 60)

    if all_passed:
        log("RESULT: ALL CHECKS PASSED - Data is ready for loading")
    else:
        log("RESULT: VALIDATION FAILED - Review flagged items above")

    return all_passed


def main():
    parser = argparse.ArgumentParser(description="Validate transformed data quality")
    parser.add_argument("--input", required=True, help="Input file (from transform step)")
    parser.add_argument("--threshold", type=float, default=50.0,
                        help="Max allowed percentage of flagged rows (default: 50)")
    args = parser.parse_args()

    log("=" * 60)
    log("DATA VALIDATION")
    log("=" * 60)

    rows, columns = read_data(args.input)
    log(f"Loaded {len(rows)} rows with {len(columns)} columns")

    # Run all checks
    results = [
        check_not_empty(rows),
        check_required_columns(columns),
        check_no_duplicates(rows),
        check_flagged_threshold(rows, args.threshold),
        check_critical_issues(rows),
    ]

    all_passed = generate_report(results, rows)

    # Exit code matters for the pipeline!
    # 0 = success (pipeline continues)
    # 1 = failure (pipeline stops)
    sys.exit(0 if all_passed else 1)


if __name__ == "__main__":
    main()
