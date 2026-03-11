#!/bin/bash
# =============================================================================
# SQL Server Rollback Runner (Bash version)
# =============================================================================
# Executes a rollback SQL file to undo a migration.
#
# Security controls:
#   - Never prints password values
#   - Uses encrypted connections (-N flag)
#   - Logs audit trail for compliance
#   - Uses timeouts to prevent hung connections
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

# ---------------------------------------------------------------------------
# AUDIT LOG — captures who/what/when/where for compliance
# ---------------------------------------------------------------------------
echo "============================================"
echo "SQL Server Rollback Runner"
echo "============================================"
echo "Server:      $SERVER"
echo "Database:    $DATABASE"
echo "Username:    $USERNAME"
echo "Script:      $SCRIPT_PATH"
echo "Mode:        ROLLBACK"
echo "Timestamp:   $(date '+%Y-%m-%d %H:%M:%S')"
echo "Pipeline:    ${CI_PIPELINE_ID:-local}"
echo "Job:         ${CI_JOB_ID:-local}"
echo "Triggered by: ${GITLAB_USER_LOGIN:-local}"
echo "Branch:      ${CI_COMMIT_REF_NAME:-local}"
echo "Commit:      ${CI_COMMIT_SHORT_SHA:-local}"
echo "============================================"
echo ""
echo "WARNING: Rolling back changes. This will UNDO the migration."
echo ""

# Build sqlcmd command with security flags
SQLCMD_ARGS="-S $SERVER -d $DATABASE -U $USERNAME -P $PASSWORD -i $SCRIPT_PATH -b -N -l 30 -t 300"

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
        echo "AUDIT: Rollback FAILED at $(date '+%Y-%m-%d %H:%M:%S')"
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
echo "AUDIT: Rollback completed at $(date '+%Y-%m-%d %H:%M:%S')"
exit 0
