<#
.SYNOPSIS
  Safely deploy Firestore rules and indexes for CricScore.
.PARAMETER Env
  Target environment: 'dev' or 'prod'
.PARAMETER Force
  Skip interactive confirmation when deploying to prod
#>
param (
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "prod")]
    [string]$Env,

    [switch]$Force
)

$ErrorActionPreference = "Stop"

# Ensure we run from cricscore_flutter root
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir

if (-not (Test-Path "$projectRoot\firebase.json")) {
    Write-Error "Error: firebase.json not found in project root ($projectRoot)."
    exit 1
}

Set-Location $projectRoot

# Refuse if another firebase CLI deploy process is currently active
$runningFirebase = Get-Process -Name "firebase" -ErrorAction SilentlyContinue
if ($runningFirebase) {
    Write-Error "Error: Another Firebase process is already running. Aborting deploy."
    exit 1
}

# Safeguard: Prod deployment requires explicit confirmation
if ($Env -eq "prod" -and -not $Force) {
    Write-Warning "=================================================="
    Write-Warning " CAUTION: You are about to deploy to PRODUCTION!"
    Write-Warning " Target project: crickscore-prod"
    Write-Warning "=================================================="
    $confirmation = Read-Host "Type 'DEPLOY-PROD' to proceed"
    if ($confirmation -ne "DEPLOY-PROD") {
        Write-Host "Deployment aborted by user." -ForegroundColor Yellow
        exit 0
    }
}

Write-Host "Checking rules syntax and deploying to $Env..." -ForegroundColor Cyan

# Execute targeted deploy for rules and indexes only
firebase deploy --project $Env --only firestore:rules,firestore:indexes

if ($LASTEXITCODE -eq 0) {
    Write-Host "Successfully deployed Firestore rules & indexes to $Env!" -ForegroundColor Green
} else {
    Write-Error "Firebase deploy failed with exit code $LASTEXITCODE"
    exit $LASTEXITCODE
}

