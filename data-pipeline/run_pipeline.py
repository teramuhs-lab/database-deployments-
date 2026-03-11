"""
Data Pipeline Orchestrator
==========================
Runs the full Extract → Transform → Validate pipeline in sequence.

DBA ANALOGY:
This is like a SQL Agent job with multiple steps. If Step 1 fails,
Step 2 doesn't run. Each step logs what it did, and the job reports
overall success or failure.

In SSIS, this would be your Control Flow connecting Data Flow tasks.

WHAT IT DOES:
1. Extract: Pull data from source (CSV or SQL Server) → staging/raw_*.csv
2. Transform: Clean and flag data quality issues → staging/cleaned_*.csv
3. Validate: Run quality checks → pass/fail exit code

If any step fails, the pipeline stops and reports the failure.

USAGE:
    # Full pipeline from CSV source:
    python run_pipeline.py --source csv --input sample-data/customers.csv --name customers

    # Full pipeline from SQL Server:
    python run_pipeline.py --source sqlserver --server "dev-sql01" --database "AppDB" \
        --query "SELECT * FROM dbo.Customers" --name customers

    # With strict validation (fail if any rows are flagged):
    python run_pipeline.py --source csv --input sample-data/customers.csv --name customers --threshold 0
"""

import argparse
import subprocess
import sys
import os
from datetime import datetime


def log(message):
    """Print a timestamped log message."""
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    print(f"[{timestamp}] {message}")


def run_step(step_name, command):
    """
    Run a pipeline step and check if it succeeded.
    Like a SQL Agent job step — if it fails, we stop.
    """
    log(f"--- STEP: {step_name} ---")
    log(f"Running: {' '.join(command)}")

    result = subprocess.run(command, capture_output=False)

    if result.returncode != 0:
        log(f"FAILED: {step_name} exited with code {result.returncode}")
        return False

    log(f"PASSED: {step_name}")
    return True


def main():
    parser = argparse.ArgumentParser(description="Run the full data pipeline")
    parser.add_argument("--source", required=True, choices=["csv", "sqlserver"],
                        help="Data source type")
    parser.add_argument("--name", required=True,
                        help="Pipeline name (used for file naming, e.g. 'customers')")

    # CSV source options
    parser.add_argument("--input", help="Input CSV file path (for csv source)")

    # SQL Server source options
    parser.add_argument("--server", help="SQL Server hostname")
    parser.add_argument("--database", help="Database name")
    parser.add_argument("--query", help="SQL query to execute")
    parser.add_argument("--username", help="SQL login username")
    parser.add_argument("--password", help="SQL login password")

    # Validation options
    parser.add_argument("--threshold", type=float, default=50.0,
                        help="Max allowed percentage of flagged rows (default: 50)")

    args = parser.parse_args()

    # Determine the base directory (where this script lives)
    base_dir = os.path.dirname(os.path.abspath(__file__))
    staging_dir = os.path.join(base_dir, "staging")

    # File paths for each stage
    raw_file = os.path.join(staging_dir, f"raw_{args.name}.csv")
    cleaned_file = os.path.join(staging_dir, f"cleaned_{args.name}.csv")

    log("=" * 60)
    log(f"DATA PIPELINE: {args.name}")
    log(f"Source: {args.source}")
    log(f"Threshold: {args.threshold}%")
    log("=" * 60)

    # ---- STEP 1: EXTRACT ----
    extract_cmd = [
        sys.executable,
        os.path.join(base_dir, "extract", "extract_data.py"),
        "--source", args.source,
        "--output", raw_file,
    ]

    if args.source == "csv":
        if not args.input:
            log("ERROR: --input is required for csv source")
            sys.exit(1)
        extract_cmd.extend(["--input", args.input])
    elif args.source == "sqlserver":
        if not all([args.server, args.database, args.query]):
            log("ERROR: --server, --database, and --query are required for sqlserver source")
            sys.exit(1)
        extract_cmd.extend(["--server", args.server])
        extract_cmd.extend(["--database", args.database])
        extract_cmd.extend(["--query", args.query])
        if args.username:
            extract_cmd.extend(["--username", args.username])
        if args.password:
            extract_cmd.extend(["--password", args.password])

    if not run_step("EXTRACT", extract_cmd):
        log("PIPELINE FAILED at EXTRACT step")
        sys.exit(1)

    # ---- STEP 2: TRANSFORM ----
    transform_cmd = [
        sys.executable,
        os.path.join(base_dir, "transform", "transform_data.py"),
        "--input", raw_file,
        "--output", cleaned_file,
    ]

    if not run_step("TRANSFORM", transform_cmd):
        log("PIPELINE FAILED at TRANSFORM step")
        sys.exit(1)

    # ---- STEP 3: VALIDATE ----
    validate_cmd = [
        sys.executable,
        os.path.join(base_dir, "validate", "validate_data.py"),
        "--input", cleaned_file,
        "--threshold", str(args.threshold),
    ]

    if not run_step("VALIDATE", validate_cmd):
        log("PIPELINE FAILED at VALIDATE step")
        sys.exit(1)

    # ---- ALL DONE ----
    log("=" * 60)
    log("PIPELINE COMPLETE: All steps passed")
    log(f"  Raw data:     {raw_file}")
    log(f"  Cleaned data: {cleaned_file}")
    log("=" * 60)


if __name__ == "__main__":
    main()
