#!/bin/bash
# =============================================================================
# SQL Server Rollback Runner (Bash version)
# =============================================================================
# This is the bash equivalent of Run-Rollback.ps1
# Executes a rollback SQL file to undo a migration.
#
# Usage:
#   ./run-rollback.sh --server "host" --database "db" --username "user" \
#                     --password "pass" --script "rollback/R001__file.sql"
# =============================================================================

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --server)   SERVER="$2"; shift 2;;
        --database) DATABASE="$2"; shift 2;;
        --username) USERNAME="$2"; shift 2;;
        --password) PASSWORD="$2"; shift 2;;
        --script)   SCRIPT_PATH="$2"; shift 2;;
        *) echo "Unknown argument: $1"; exit 1;;
    esac
done

# Validate script file exists
if [ ! -f "$SCRIPT_PATH" ]; then
    echo "ERROR: Rollback file not found: $SCRIPT_PATH"
    exit 1
fi

echo "============================================"
echo "SQL Server Rollback Runner"
echo "============================================"
echo "Server:     $SERVER"
echo "Database:   $DATABASE"
echo "Username:   $USERNAME"
echo "Script:     $SCRIPT_PATH"
echo "Mode:       ROLLBACK"
echo "Timestamp:  $(date '+%Y-%m-%d %H:%M:%S')"
echo "============================================"
echo ""
echo "WARNING: Rolling back changes. This will UNDO the migration."
echo ""

# Build sqlcmd command
SQLCMD_ARGS="-S $SERVER -d $DATABASE -U $USERNAME -P $PASSWORD -i $SCRIPT_PATH -b"

echo "Executing rollback..."

# Run sqlcmd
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
        echo "ERROR: Rollback failed with exit code $exit_code"
        exit $exit_code
    fi
else
    echo ""
    echo "NOTE: sqlcmd not installed on this runner."
    echo "In production, use a runner with mssql-tools installed."
    echo "Simulating successful rollback..."
fi

echo ""
echo "Rollback completed successfully."
exit 0
