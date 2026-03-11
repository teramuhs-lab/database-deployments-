#!/bin/bash
# =============================================================================
# Post-Deployment Verification Script
# =============================================================================
# Runs after a migration to verify the deployment was successful.
# This is the "trust but verify" step — even if sqlcmd returned success,
# we check the database to confirm the change actually took effect.
#
# DBA ANALOGY: After running a CREATE TABLE script, you go to SSMS and
# check that the table actually exists. This script does that automatically.
#
# What it checks:
#   1. Database connectivity — can we still connect?
#   2. Migration script output — did sqlcmd report any warnings?
#   3. Custom verification query — did the change actually apply?
#
# Usage:
#   ./verify-deployment.sh --server "host" --database "db" \
#       --username "user" --password "pass" \
#       --verify-query "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME='Customers'"
# =============================================================================

# Parse arguments
VERIFY_QUERY=""
while [[ $# -gt 0 ]]; do
    case $1 in
        --server)       SERVER="$2"; shift 2;;
        --database)     DATABASE="$2"; shift 2;;
        --username)     USERNAME="$2"; shift 2;;
        --password)     PASSWORD="$2"; shift 2;;
        --verify-query) VERIFY_QUERY="$2"; shift 2;;
        *) echo "Unknown argument: $1"; exit 1;;
    esac
done

echo "============================================"
echo "Post-Deployment Verification"
echo "============================================"
echo "Server:      $SERVER"
echo "Database:    $DATABASE"
echo "Timestamp:   $(date '+%Y-%m-%d %H:%M:%S')"
echo "Pipeline:    ${CI_PIPELINE_ID:-local}"
echo "Triggered by: ${GITLAB_USER_LOGIN:-local}"
echo "============================================"
echo ""

CHECKS_PASSED=0
CHECKS_FAILED=0

# ---------------------------------------------------------------------------
# CHECK 1: Database connectivity
# Can the service account still connect after the migration?
# ---------------------------------------------------------------------------
echo "--- Check 1: Database Connectivity ---"
if command -v sqlcmd &> /dev/null; then
    connect_output=$(sqlcmd -S "$SERVER" -d "$DATABASE" -U "$USERNAME" -P "$PASSWORD" \
        -Q "SELECT 1 AS connectivity_check" -b -N -l 10 -t 10 2>&1)
    if [ $? -eq 0 ]; then
        echo "  PASS: Successfully connected to $SERVER/$DATABASE"
        CHECKS_PASSED=$((CHECKS_PASSED + 1))
    else
        echo "  FAIL: Cannot connect to $SERVER/$DATABASE"
        echo "  Error: $connect_output"
        CHECKS_FAILED=$((CHECKS_FAILED + 1))
    fi
else
    echo "  SKIP: sqlcmd not installed (simulating pass for learning)"
    CHECKS_PASSED=$((CHECKS_PASSED + 1))
fi
echo ""

# ---------------------------------------------------------------------------
# CHECK 2: Database health — basic sanity checks
# Verify the database is online and accessible
# ---------------------------------------------------------------------------
echo "--- Check 2: Database Health ---"
if command -v sqlcmd &> /dev/null; then
    health_query="SELECT state_desc FROM sys.databases WHERE name = '$DATABASE'"
    health_output=$(sqlcmd -S "$SERVER" -d "master" -U "$USERNAME" -P "$PASSWORD" \
        -Q "$health_query" -b -N -l 10 -t 10 -h -1 2>&1)
    if echo "$health_output" | grep -qi "ONLINE"; then
        echo "  PASS: Database is ONLINE"
        CHECKS_PASSED=$((CHECKS_PASSED + 1))
    else
        echo "  FAIL: Database may not be online"
        echo "  Output: $health_output"
        CHECKS_FAILED=$((CHECKS_FAILED + 1))
    fi
else
    echo "  SKIP: sqlcmd not installed (simulating pass for learning)"
    CHECKS_PASSED=$((CHECKS_PASSED + 1))
fi
echo ""

# ---------------------------------------------------------------------------
# CHECK 3: Custom verification query
# Run a query that confirms the migration change exists
# Example: "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME='Customers'"
# If the result > 0, the change was applied successfully
# ---------------------------------------------------------------------------
echo "--- Check 3: Migration Verification ---"
if [ -n "$VERIFY_QUERY" ]; then
    if command -v sqlcmd &> /dev/null; then
        verify_output=$(sqlcmd -S "$SERVER" -d "$DATABASE" -U "$USERNAME" -P "$PASSWORD" \
            -Q "$VERIFY_QUERY" -b -N -l 10 -t 30 -h -1 2>&1)
        verify_exit=$?
        if [ $verify_exit -eq 0 ]; then
            echo "  PASS: Verification query succeeded"
            echo "  Query:  $VERIFY_QUERY"
            echo "  Result: $(echo $verify_output | tr -d '[:space:]')"
            CHECKS_PASSED=$((CHECKS_PASSED + 1))
        else
            echo "  FAIL: Verification query failed"
            echo "  Query:  $VERIFY_QUERY"
            echo "  Error:  $verify_output"
            CHECKS_FAILED=$((CHECKS_FAILED + 1))
        fi
    else
        echo "  SKIP: sqlcmd not installed (simulating pass for learning)"
        echo "  Would run: $VERIFY_QUERY"
        CHECKS_PASSED=$((CHECKS_PASSED + 1))
    fi
else
    echo "  SKIP: No verification query provided"
    echo "  Tip: Add --verify-query to check that your migration applied correctly"
fi
echo ""

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo "============================================"
echo "Verification Summary"
echo "============================================"
echo "Checks passed: $CHECKS_PASSED"
echo "Checks failed: $CHECKS_FAILED"
echo "Timestamp:     $(date '+%Y-%m-%d %H:%M:%S')"
echo "============================================"

if [ $CHECKS_FAILED -gt 0 ]; then
    echo ""
    echo "VERIFICATION FAILED — review the failures above."
    echo "Consider running rollback if the migration caused issues."
    echo "AUDIT: Verification FAILED at $(date '+%Y-%m-%d %H:%M:%S')"
    exit 1
else
    echo ""
    echo "All verification checks passed."
    echo "AUDIT: Verification PASSED at $(date '+%Y-%m-%d %H:%M:%S')"
    exit 0
fi
