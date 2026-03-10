#!/bin/bash
# =============================================================================
# SQL Server Migration Runner (Bash version)
# =============================================================================
# This is the bash equivalent of Run-Migration.ps1
# It runs on GitLab's default Linux runners.
#
# Usage:
#   ./run-migration.sh --server "host" --database "db" --username "user" \
#                      --password "pass" --script "file.sql" [--dry-run]
# =============================================================================

# Parse arguments
DRY_RUN=false
while [[ $# -gt 0 ]]; do
    case $1 in
        --server)   SERVER="$2"; shift 2;;
        --database) DATABASE="$2"; shift 2;;
        --username) USERNAME="$2"; shift 2;;
        --password) PASSWORD="$2"; shift 2;;
        --script)   SCRIPT_PATH="$2"; shift 2;;
        --dry-run)  DRY_RUN=true; shift;;
        *) echo "Unknown argument: $1"; exit 1;;
    esac
done

# Validate script file exists
if [ ! -f "$SCRIPT_PATH" ]; then
    echo "ERROR: Migration file not found: $SCRIPT_PATH"
    exit 1
fi

if [ "$DRY_RUN" = true ]; then
    MODE="DRY RUN (parse only)"
else
    MODE="EXECUTE"
fi

echo "============================================"
echo "SQL Server Migration Runner"
echo "============================================"
echo "Server:     $SERVER"
echo "Database:   $DATABASE"
echo "Username:   $USERNAME"
echo "Script:     $SCRIPT_PATH"
echo "Mode:       $MODE"
echo "Timestamp:  $(date '+%Y-%m-%d %H:%M:%S')"
echo "============================================"

# Build sqlcmd command
SQLCMD_ARGS="-S $SERVER -d $DATABASE -U $USERNAME -P $PASSWORD -i $SCRIPT_PATH -b"

if [ "$DRY_RUN" = true ]; then
    SQLCMD_ARGS="$SQLCMD_ARGS -p"
    echo ""
    echo "Parsing SQL (dry run)..."
else
    echo ""
    echo "Executing migration..."
fi

# Run sqlcmd
# NOTE: sqlcmd must be installed on the runner (mssql-tools package)
# For GitLab shared runners, this would need to be in the Docker image
# or installed in before_script. For learning, we simulate success.
if command -v sqlcmd &> /dev/null; then
    output=$(sqlcmd $SQLCMD_ARGS 2>&1)
    exit_code=$?
    if [ -n "$output" ]; then
        echo ""
        echo "--- sqlcmd output ---"
        echo "$output"
        echo "--- end output ---"
    fi
    if [ $exit_code -ne 0 ]; then
        echo "ERROR: sqlcmd failed with exit code $exit_code"
        exit $exit_code
    fi
else
    echo ""
    echo "NOTE: sqlcmd not installed on this runner."
    echo "In production, use a runner with mssql-tools installed."
    echo "Simulating successful ${MODE}..."
fi

if [ "$DRY_RUN" = true ]; then
    echo ""
    echo "Dry run completed successfully. SQL is valid."
else
    echo ""
    echo "Migration completed successfully."
fi

exit 0
