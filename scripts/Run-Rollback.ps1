<#
.SYNOPSIS
    Executes a SQL Server rollback script using sqlcmd.

.DESCRIPTION
    This script runs a rollback SQL file to undo a migration.
    Use this when a deployment goes wrong and you need to revert.

    Structure is identical to Run-Migration.ps1 — kept separate so that:
    1. Pipeline jobs can call the right script by name (clarity over cleverness)
    2. You can add rollback-specific logic later (e.g., backup before rollback)

.PARAMETER Server
    The SQL Server hostname

.PARAMETER Database
    The target database name

.PARAMETER Username
    SQL login username

.PARAMETER Password
    SQL login password

.PARAMETER ScriptPath
    Path to the rollback .sql file (e.g., rollback/R001__drop_customers_table.sql)

.EXAMPLE
    .\Run-Rollback.ps1 -Server "dev-sql01" -Database "AppDB_Dev" -Username "deploy_svc" -Password "secret" -ScriptPath "rollback/R001__drop_customers_table.sql"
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
    [string]$ScriptPath
)

# ---------------------------------------------------------------------------
# STEP 1: Validate that the rollback file exists
# ---------------------------------------------------------------------------
if (-not (Test-Path $ScriptPath)) {
    Write-Error "Rollback file not found: $ScriptPath"
    exit 1
}

Write-Host "============================================"
Write-Host "SQL Server Rollback Runner"
Write-Host "============================================"
Write-Host "Server:     $Server"
Write-Host "Database:   $Database"
Write-Host "Username:   $Username"
Write-Host "Script:     $ScriptPath"
Write-Host "Mode:       ROLLBACK"
Write-Host "Timestamp:  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "============================================"
Write-Host ""
Write-Warning "Rolling back changes. This will UNDO the migration."
Write-Host ""

# ---------------------------------------------------------------------------
# STEP 2: Run the rollback via sqlcmd
# ---------------------------------------------------------------------------
$sqlcmdArgs = @(
    "-S", $Server,
    "-d", $Database,
    "-U", $Username,
    "-P", $Password,
    "-i", $ScriptPath,
    "-b"
)

try {
    Write-Host "Executing rollback..."
    $output = & sqlcmd @sqlcmdArgs 2>&1

    if ($output) {
        Write-Host "`n--- sqlcmd output ---"
        $output | ForEach-Object { Write-Host $_ }
        Write-Host "--- end output ---"
    }

    if ($LASTEXITCODE -ne 0) {
        Write-Error "Rollback failed with exit code $LASTEXITCODE"
        exit $LASTEXITCODE
    }

    Write-Host "`nRollback completed successfully."
    exit 0

} catch {
    Write-Error "Rollback failed: $_"
    exit 1
}
