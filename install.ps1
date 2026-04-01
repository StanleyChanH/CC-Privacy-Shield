# ============================================================================
# CC-Privacy-Shield - Installer for Windows
# ============================================================================

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$RepoUrl = "https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main"
$InstallDir = Join-Path $env:USERPROFILE "bin"
$ScriptName = "claude-shield.ps1"

Write-Host ""
Write-Host "  CC-Privacy-Shield Installer"
Write-Host "  -------------------------"
Write-Host ""

# Create install directory
New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null

# Download script
Write-Host "  Downloading $ScriptName..."
$scriptUrl = "$RepoUrl/$ScriptName"
$destPath = Join-Path $InstallDir $ScriptName

try {
    Invoke-WebRequest -Uri $scriptUrl -OutFile $destPath -UseBasicParsing
} catch {
    Write-Host "  Error: Failed to download. Please check your network connection."
    Write-Host "  You can manually download from: $scriptUrl"
    exit 1
}

# Check execution policy
$policy = Get-ExecutionPolicy -Scope CurrentUser
if ($policy -eq "Restricted" -or $policy -eq "AllSigned") {
    Write-Host ""
    Write-Host "  Your PowerShell execution policy is '$policy'."
    Write-Host "  To run the script, you may need to set it:"
    Write-Host "    Set-ExecutionPolicy -Scope CurrentUser RemoteSigned"
    Write-Host ""
}

# Check PATH
$pathDirs = $env:PATH -split ";"
if ($pathDirs -notcontains $InstallDir) {
    Write-Host "  Adding $InstallDir to your PATH..."
    $currentPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    [Environment]::SetEnvironmentVariable("PATH", "$currentPath;$InstallDir", "User")
    $env:PATH = "$env:PATH;$InstallDir"
}

Write-Host ""
Write-Host "  Installed! Run with: .\$(Join-Path $InstallDir $ScriptName)"
Write-Host "  Or add '$InstallDir' to your PATH and run: claude-shield"
Write-Host ""
