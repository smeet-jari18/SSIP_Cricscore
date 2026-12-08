<#
.SYNOPSIS
  Bumps version in pubspec.yaml and app_constants.dart
.PARAMETER Type
  major, minor, patch, or build
#>
param (
    [Parameter(Mandatory = $false)]
    [ValidateSet("major", "minor", "patch", "build")]
    [string]$Type = "patch"
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir

$pubspecPath = "$projectRoot\pubspec.yaml"
$appConstantsPath = "$projectRoot\lib\core\constants\app_constants.dart"

if (-not (Test-Path $pubspecPath)) {
    Write-Error "pubspec.yaml not found at $pubspecPath"
    exit 1
}

$content = Get-Content $pubspecPath -Raw
if ($content -match "version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)") {
    $major = [int]$matches[1]
    $minor = [int]$matches[2]
    $patch = [int]$matches[3]
    $build = [int]$matches[4]

    switch ($Type) {
        "major" {
            $major++
            $minor = 0
            $patch = 0
            $build++
        }
        "minor" {
            $minor++
            $patch = 0
            $build++
        }
        "patch" {
            $patch++
            $build++
        }
        "build" {
            $build++
        }
    }

    $newVersionName = "$major.$minor.$patch"
    $newFullVersion = "$newVersionName+$build"

    $newPubspec = $content -replace "version:\s*\d+\.\d+\.\d+\+\d+", "version: $newFullVersion"
    Set-Content -Path $pubspecPath -Value $newPubspec -NoNewline

    if (Test-Path $appConstantsPath) {
        $constantsContent = Get-Content $appConstantsPath -Raw
        $newConstants = $constantsContent -replace "appVersion\s*=\s*'[^']+'", "appVersion = '$newVersionName'"
        Set-Content -Path $appConstantsPath -Value $newConstants -NoNewline
    }

    Write-Host "Successfully bumped version to $newFullVersion (Version Name: $newVersionName, Build Code: $build)" -ForegroundColor Green
} else {
    Write-Error "Could not parse version in pubspec.yaml"
    exit 1
}

