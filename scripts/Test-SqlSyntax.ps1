<#
.SYNOPSIS
    Validates SQL migration files for naming conventions and common issues.

.DESCRIPTION
    This is the "lint" step — it checks your SQL files BEFORE they touch any database.
    Think of it like a spell-checker for your migrations.

    What it checks:
    1. File naming: Must follow V###__description.sql pattern
    2. No USE statements: The pipeline controls which database to target
    3. No hardcoded server names: Environments are handled by CI/CD variables
    4. Files are not empty: Catches accidental empty commits

    This is NOT a full SQL parser. It catches common DBA mistakes that would
    cause deployment failures. For production, you'd use a tool like
    SQL Server Data Tools (SSDT) or SQLFluff.

.PARAMETER Path
    Path to the migrations folder (e.g., "migrations/")

.EXAMPLE
    .\Test-SqlSyntax.ps1 -Path "migrations/"
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$Path
)

Write-Host "============================================"
Write-Host "SQL Migration Linter"
Write-Host "============================================"
Write-Host "Scanning: $Path"
Write-Host "============================================"
Write-Host ""

# Track whether any checks fail
$hasErrors = $false
$filesChecked = 0

# ---------------------------------------------------------------------------
# Get all .sql files in the migrations folder
# ---------------------------------------------------------------------------
$sqlFiles = Get-ChildItem -Path $Path -Filter "*.sql" -ErrorAction SilentlyContinue

if (-not $sqlFiles -or $sqlFiles.Count -eq 0) {
    Write-Warning "No .sql files found in $Path"
    Write-Host "Nothing to lint. Exiting."
    exit 0
}

Write-Host "Found $($sqlFiles.Count) SQL file(s) to check.`n"

foreach ($file in $sqlFiles) {
    $filesChecked++
    $fileName = $file.Name
    $filePath = $file.FullName
    Write-Host "--- Checking: $fileName ---"

    # -----------------------------------------------------------------------
    # CHECK 1: File naming convention
    # Must match: V###__description.sql (e.g., V001__create_customers_table.sql)
    # -----------------------------------------------------------------------
    if ($fileName -notmatch '^V\d{3}__[a-z][a-z0-9_]+\.sql$') {
        Write-Error "  FAIL: File name doesn't match convention V###__description.sql"
        Write-Host "  Expected pattern: V001__short_description_here.sql"
        Write-Host "  - V = Version prefix (always uppercase V)"
        Write-Host "  - ### = Three-digit number (001, 002, etc.)"
        Write-Host "  - __ = Double underscore separator"
        Write-Host "  - description = lowercase with underscores"
        $hasErrors = $true
    } else {
        Write-Host "  PASS: File naming convention"
    }

    # -----------------------------------------------------------------------
    # CHECK 2: File is not empty
    # -----------------------------------------------------------------------
    $content = Get-Content -Path $filePath -Raw -ErrorAction SilentlyContinue
    if ([string]::IsNullOrWhiteSpace($content)) {
        Write-Error "  FAIL: File is empty"
        $hasErrors = $true
        continue  # Skip remaining checks for empty files
    } else {
        Write-Host "  PASS: File is not empty"
    }

    # -----------------------------------------------------------------------
    # CHECK 3: No USE statements
    # The pipeline controls which database to use via the -d flag in sqlcmd.
    # Hardcoding USE in the script would override that and deploy to the
    # wrong database. This is a VERY common DBA mistake in CI/CD.
    # -----------------------------------------------------------------------
    if ($content -match '(?mi)^\s*USE\s+\[?\w+\]?\s*;?\s*$') {
        Write-Error "  FAIL: Found USE statement"
        Write-Host "  Remove USE statements from migrations."
        Write-Host "  The pipeline controls the target database via CI/CD variables."
        Write-Host "  Hardcoding USE can deploy changes to the WRONG database."
        $hasErrors = $true
    } else {
        Write-Host "  PASS: No USE statements found"
    }

    # -----------------------------------------------------------------------
    # CHECK 4: No hardcoded server names
    # Same idea as USE — the pipeline handles server targeting.
    # -----------------------------------------------------------------------
    if ($content -match '(?i)(localhost|127\.0\.0\.1|\\\\\w+\\|\.internal|\.local)') {
        Write-Warning "  WARN: Possible hardcoded server reference found"
        Write-Host "  Server names should come from CI/CD variables, not SQL scripts."
        # This is a warning, not an error — linked servers might be legitimate
    } else {
        Write-Host "  PASS: No hardcoded server names"
    }

    # -----------------------------------------------------------------------
    # CHECK 5: Script ends with GO
    # GO is the batch separator in sqlcmd. Without it, some statements
    # (like CREATE PROCEDURE) won't execute correctly.
    # -----------------------------------------------------------------------
    $trimmedContent = $content.TrimEnd()
    if ($trimmedContent -notmatch 'GO\s*$') {
        Write-Warning "  WARN: Script may not end with GO"
        Write-Host "  Consider adding GO at the end for sqlcmd compatibility."
    } else {
        Write-Host "  PASS: Script ends with GO"
    }

    # -----------------------------------------------------------------------
    # CHECK 6: Matching rollback file exists
    # V001__create_customers_table.sql → R001__*.sql
    # -----------------------------------------------------------------------
    if ($fileName -match '^V(\d{3})__') {
        $versionNum = $Matches[1]
        $rollbackPattern = "rollback/R${versionNum}__*.sql"
        $rollbackFile = Get-ChildItem -Path $rollbackPattern -ErrorAction SilentlyContinue
        if ($rollbackFile) {
            Write-Host "  PASS: Matching rollback file found ($($rollbackFile.Name))"
        } else {
            Write-Error "  FAIL: No matching rollback file for $fileName"
            Write-Host "  Expected: rollback/R${versionNum}__description.sql"
            $hasErrors = $true
        }
    }

    Write-Host ""
}

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
Write-Host "============================================"
Write-Host "Lint Summary"
Write-Host "============================================"
Write-Host "Files checked: $filesChecked"

if ($hasErrors) {
    Write-Error "Linting FAILED — fix the errors above before deploying."
    exit 1  # Pipeline fails
} else {
    Write-Host "All checks passed!"
    exit 0  # Pipeline succeeds
}
