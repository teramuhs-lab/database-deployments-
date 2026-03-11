#!/bin/bash
# =============================================================================
# SQL Migration Linter (Bash version)
# =============================================================================
# This is the bash equivalent of Test-SqlSyntax.ps1
# It runs on GitLab's default Linux runners.
#
# What it checks:
#   1. File naming: Must follow V###__description.sql pattern
#   2. No USE statements: The pipeline controls which database to target
#   3. No hardcoded server names: Environments are handled by CI/CD variables
#   4. Files are not empty
#   5. Script ends with GO
#   6. Matching rollback file exists (V001 → R001)
# =============================================================================

MIGRATIONS_PATH="${1:-.}"

echo "============================================"
echo "SQL Migration Linter"
echo "============================================"
echo "Scanning: $MIGRATIONS_PATH"
echo "============================================"
echo ""

has_errors=false
files_checked=0

# Get all .sql files
sql_files=$(find "$MIGRATIONS_PATH" -name "*.sql" -type f 2>/dev/null)

if [ -z "$sql_files" ]; then
    echo "WARNING: No .sql files found in $MIGRATIONS_PATH"
    echo "Nothing to lint. Exiting."
    exit 0
fi

file_count=$(echo "$sql_files" | wc -l | tr -d ' ')
echo "Found $file_count SQL file(s) to check."
echo ""

for file in $sql_files; do
    files_checked=$((files_checked + 1))
    filename=$(basename "$file")
    echo "--- Checking: $filename ---"

    # CHECK 1: File naming convention (V###__description.sql)
    if echo "$filename" | grep -qE '^V[0-9]{3}__[a-z][a-z0-9_]+\.sql$'; then
        echo "  PASS: File naming convention"
    else
        echo "  FAIL: File name doesn't match convention V###__description.sql"
        echo "  Expected: V001__short_description_here.sql"
        has_errors=true
    fi

    # CHECK 2: File is not empty
    if [ ! -s "$file" ]; then
        echo "  FAIL: File is empty"
        has_errors=true
        echo ""
        continue
    else
        echo "  PASS: File is not empty"
    fi

    # CHECK 3: No USE statements
    if grep -qiE '^\s*USE\s+\[?[a-zA-Z]' "$file"; then
        echo "  FAIL: Found USE statement"
        echo "  Remove USE statements — the pipeline controls the target database."
        has_errors=true
    else
        echo "  PASS: No USE statements found"
    fi

    # CHECK 4: No hardcoded server names
    if grep -qiE '(localhost|127\.0\.0\.1|\\\\[a-zA-Z]|\.internal|\.local)' "$file"; then
        echo "  WARN: Possible hardcoded server reference found"
    else
        echo "  PASS: No hardcoded server names"
    fi

    # CHECK 5: Script ends with GO
    last_line=$(tail -1 "$file" | tr -d '[:space:]')
    if echo "$last_line" | grep -qiE '^GO$'; then
        echo "  PASS: Script ends with GO"
    else
        echo "  WARN: Script may not end with GO"
    fi

    # CHECK 6: Matching rollback file exists
    # V001__create_customers_table.sql → R001__drop_customers_table.sql (any R001 file)
    version_num=$(echo "$filename" | grep -oE '^V[0-9]{3}' | sed 's/V/R/')
    if [ -n "$version_num" ]; then
        rollback_match=$(find "rollback/" -name "${version_num}__*.sql" -type f 2>/dev/null)
        if [ -n "$rollback_match" ]; then
            echo "  PASS: Matching rollback file found ($(basename $rollback_match))"
        else
            echo "  FAIL: No matching rollback file for $filename"
            echo "  Expected: rollback/${version_num}__description.sql"
            has_errors=true
        fi
    fi

    echo ""
done

echo "============================================"
echo "Lint Summary"
echo "============================================"
echo "Files checked: $files_checked"

if [ "$has_errors" = true ]; then
    echo "FAILED — fix the errors above before deploying."
    exit 1
else
    echo "All checks passed!"
    exit 0
fi
