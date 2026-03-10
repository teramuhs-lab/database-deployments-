<#
.SYNOPSIS
    Executes a SQL Server migration script using sqlcmd.

.DESCRIPTION
    This script runs a SQL migration file against a target SQL Server database.
    It's called by the GitLab CI/CD pipeline during the deploy stages.

    Think of it as a wrapper around sqlcmd that adds:
    - Parameter validation
    - Error handling (so the pipeline knows if it passed or failed)
    - Logging (so you can see what happened in the GitLab job output)
    - Dry-run mode (parse without executing)

.PARAMETER Server
    The SQL Server hostname (e.g., dev-sql01.internal)

.PARAMETER Database
    The target database name (e.g., AppDB_Dev)

.PARAMETER Username
    SQL login username for authentication

.PARAMETER Password
    SQL login password for authentication

.PARAMETER ScriptPath
    Path to the .sql file to execute (e.g., migrations/V001__create_customers_table.sql)

.PARAMETER DryRun
    If specified, parse the SQL without executing it (like Ctrl+F5 in SSMS)

.EXAMPLE
    # Execute a migration
    .\Run-Migration.ps1 -Server "dev-sql01" -Database "AppDB_Dev" -Username "deploy_svc" -Password "secret" -ScriptPath "migrations/V001__create_customers_table.sql"

.EXAMPLE
    # Parse only (dry run)
    .\Run-Migration.ps1 -Server "dev-sql01" -Database "AppDB_Dev" -Username "deploy_svc" -Password "secret" -ScriptPath "migrations/V001__create_customers_table.sql" -DryRun
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$Server,

    [Parameter(Mandatory = $true)]
    [string]$Database,

    [Parameter(Mandatory = $true)]
    [string]$Username,

    [Parameter(Mandatory = $true)]
    [string]$Password,

    [Parameter(Mandatory = $true)]
    [string]$ScriptPath,

    [Parameter(Mandatory = $false)]
    [switch]$DryRun
)

# ---------------------------------------------------------------------------
# STEP 1: Validate that the SQL file exists
# ---------------------------------------------------------------------------
if (-not (Test-Path $ScriptPath)) {
    Write-Error "Migration file not found: $ScriptPath"
    exit 1  # Exit code 1 = failure. GitLab sees this and marks the job as failed.
}

Write-Host "============================================"
Write-Host "SQL Server Migration Runner"
Write-Host "============================================"
Write-Host "Server:     $Server"
Write-Host "Database:   $Database"
Write-Host "Username:   $Username"
Write-Host "Script:     $ScriptPath"
Write-Host "Mode:       $(if ($DryRun) { 'DRY RUN (parse only)' } else { 'EXECUTE' })"
Write-Host "Timestamp:  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "============================================"

# ---------------------------------------------------------------------------
# STEP 2: Build the sqlcmd command
# ---------------------------------------------------------------------------
# sqlcmd is the command-line tool for SQL Server (like SSMS but in the terminal)
# Key flags:
#   -S = Server name
#   -d = Database name
#   -U = Username
#   -P = Password
#   -i = Input file (the SQL script)
#   -p = Parse only (don't execute) — used for dry runs
#   -b = On error, set ERRORLEVEL (so we can detect failures)

$sqlcmdArgs = @(
    "-S", $Server,
    "-d", $Database,
    "-U", $Username,
    "-P", $Password,
    "-i", $ScriptPath,
    "-b"  # Return non-zero exit code on SQL errors
)

# In dry-run mode, add the parse-only flag
if ($DryRun) {
    $sqlcmdArgs += "-p"
    Write-Host "`nParsing SQL (dry run)..."
} else {
    Write-Host "`nExecuting migration..."
}

# ---------------------------------------------------------------------------
# STEP 3: Run sqlcmd and capture the result
# ---------------------------------------------------------------------------
try {
    # Start-Process alternative: use & (call operator) for simpler output capture
    $output = & sqlcmd @sqlcmdArgs 2>&1

    # Display the output from sqlcmd
    if ($output) {
        Write-Host "`n--- sqlcmd output ---"
        $output | ForEach-Object { Write-Host $_ }
        Write-Host "--- end output ---"
    }

    # Check if sqlcmd returned an error
    if ($LASTEXITCODE -ne 0) {
        Write-Error "sqlcmd failed with exit code $LASTEXITCODE"
        exit $LASTEXITCODE
    }

    if ($DryRun) {
        Write-Host "`nDry run completed successfully. SQL is valid."
    } else {
        Write-Host "`nMigration completed successfully."
    }

    exit 0  # Exit code 0 = success. GitLab marks the job as passed.

} catch {
    # If something unexpected happens (e.g., sqlcmd not installed)
    Write-Error "Migration failed: $_"
    exit 1
}
