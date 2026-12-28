# SLTCARE HMS — Automated PostgreSQL Backup Script (Windows PowerShell)
# Usage:
#   $env:DATABASE_URL="postgres://..."; .\backup.ps1 -Mode daily
#   $env:DATABASE_URL="postgres://..."; .\backup.ps1 -Mode weekly

param(
    [ValidateSet("daily", "weekly")]
    [string]$Mode = "daily",
    [string]$BackupDir = ".\backups"
)

$ErrorActionPreference = "Stop"

if (-not $env:DATABASE_URL) {
    Write-Error "DATABASE_URL environment variable is required."
    exit 1
}

if (-not (Get-Command pg_dump -ErrorAction SilentlyContinue)) {
    Write-Error "pg_dump is not installed or not on PATH. Install PostgreSQL client tools."
    exit 1
}

New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$outFile = Join-Path $BackupDir "sltcare_${Mode}_${timestamp}.sql"

Write-Host "[$(Get-Date -Format o)] Starting $Mode backup -> $outFile"
pg_dump --no-owner --no-acl --clean --if-exists $env:DATABASE_URL -f $outFile

$keep = if ($Mode -eq "daily") { 7 } else { 4 }
Get-ChildItem -Path $BackupDir -Filter "sltcare_${Mode}_*.sql" |
    Sort-Object LastWriteTime -Descending |
    Select-Object -Skip $keep |
    Remove-Item -Force

Write-Host "[$(Get-Date -Format o)] Backup completed successfully: $outFile"
