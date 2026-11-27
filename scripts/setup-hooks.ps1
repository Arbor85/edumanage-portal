# Opt-in: enables the repo's pre-commit secret scan (gitleaks).
# Usage: pwsh scripts/setup-hooks.ps1
# Disable later with: git config --unset core.hooksPath

$ErrorActionPreference = 'Stop'

$Version = '8.30.1'
$RepoRoot = (git rev-parse --show-toplevel).Trim()
$ToolsDir = Join-Path $RepoRoot '.tools/gitleaks'
$BinPath = Join-Path $ToolsDir 'gitleaks.exe'

$arch = if ([Environment]::Is64BitOperatingSystem) {
    if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
} else { 'x32' }

$assetMap = @{
    'x64'   = @{ name = "gitleaks_${Version}_windows_x64.zip";   sha = 'd29144deff3a68aa93ced33dddf84b7fdc26070add4aa0f4513094c8332afc4e' }
    'x32'   = @{ name = "gitleaks_${Version}_windows_x32.zip";   sha = '190ad53db301eec3e90afe3a1a75270768b8ebf89e731345e19421c32c1ae1a1' }
    'arm64' = @{ name = "gitleaks_${Version}_windows_arm64.zip"; sha = 'b95f5e4f5c425cedca7ee203d9afd29597e692c4924a12ed42f970537c72cc0f' }
}
$asset = $assetMap[$arch]
$url = "https://github.com/gitleaks/gitleaks/releases/download/v$Version/$($asset.name)"

New-Item -ItemType Directory -Force -Path $ToolsDir | Out-Null

$needsDownload = $true
if (Test-Path $BinPath) {
    $current = (& $BinPath version 2>$null)
    if ($current -and $current.Trim() -eq $Version) { $needsDownload = $false }
}

if ($needsDownload) {
    Write-Host "Downloading gitleaks v$Version ($arch)..."
    $tmpZip = Join-Path $env:TEMP $asset.name
    Invoke-WebRequest -Uri $url -OutFile $tmpZip -UseBasicParsing

    $actualSha = (Get-FileHash -Algorithm SHA256 $tmpZip).Hash.ToLower()
    if ($actualSha -ne $asset.sha) {
        Remove-Item $tmpZip -Force
        throw "Checksum mismatch. Expected $($asset.sha), got $actualSha"
    }

    Expand-Archive -Path $tmpZip -DestinationPath $ToolsDir -Force
    Remove-Item $tmpZip -Force
    Write-Host "Installed gitleaks to $BinPath"
} else {
    Write-Host "gitleaks v$Version already installed."
}

git config core.hooksPath .githooks
Write-Host "Hook path set to .githooks"
Write-Host ""
Write-Host "Done. Pre-commit secret scan is now active."
Write-Host "To disable: git config --unset core.hooksPath"
Write-Host "To bypass one commit: git commit --no-verify"
