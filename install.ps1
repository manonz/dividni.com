$ErrorActionPreference = "Stop"

$InstallDir = Join-Path $env:USERPROFILE "Dividni"
$ZipUrl     = "https://dividni.com/latest"
$TempZip    = Join-Path $env:TEMP "Dividni_latest.zip"
$TempStage  = Join-Path $env:TEMP "Dividni_stage"

Write-Host "Downloading latest Dividni..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $ZipUrl -OutFile $TempZip

Write-Host "Extracting to $InstallDir..." -ForegroundColor Cyan
if (Test-Path $TempStage) { Remove-Item $TempStage -Recurse -Force }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory($TempZip, $TempStage)

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
Copy-Item -Path "$TempStage\*" -Destination $InstallDir -Recurse -Force

Remove-Item $TempZip -Force
Remove-Item $TempStage -Recurse -Force

# Add %USERPROFILE%\Dividni to User PATH if not already present
$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($UserPath -notlike "*$InstallDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$UserPath;$InstallDir", "User")
    $env:Path += ";$InstallDir"
    Write-Host "Added $InstallDir to your User PATH." -ForegroundColor Green
}

Write-Host "`nDividni installed successfully! You can now run commands like McqTestGen or CwGen from any terminal." -ForegroundColor Green
