# Install the Python environment and shortcuts.
# install.ps1 installs or updates Fresco.
# install.ps1 -Uninstall removes the environment and shortcuts.
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$home_ = Join-Path $env:LOCALAPPDATA 'Fresco'
$venv = Join-Path $home_ 'python'
$links = @(
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'Fresco.lnk'),
    (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Fresco.lnk'))

if ($Uninstall) {
    foreach ($l in $links) { if (Test-Path $l) { Remove-Item $l } }
    if (Test-Path $venv) { Remove-Item $venv -Recurse -Force }
    Write-Host 'Fresco uninstalled.'
    exit 0
}

# Check that the interpreter works before selecting it.
$python = $null
foreach ($c in @(@('py', '-3'), @('python'), @('python3'))) {
    if (-not (Get-Command $c[0] -ErrorAction SilentlyContinue)) { continue }
    $rest = @($c | Select-Object -Skip 1)
    $v = & $c[0] @rest -c 'import sys; print(sys.version_info >= (3, 10))' 2>$null
    if ($v -eq 'True') { $python = $c; break }
}
if (-not $python) {
    Write-Host 'Python 3.10 or later required. Install with winget install Python.Python.3.13'
    exit 1
}
$rest = @($python | Select-Object -Skip 1)
if (-not (Test-Path (Join-Path $venv 'Scripts\python.exe'))) {
    Write-Host 'Preparing Python environment...'
    & $python[0] @rest -m venv $venv
    if ($LASTEXITCODE) { throw 'Could not create Python environment' }
}
Write-Host 'Downloading Qt (about 100 MB)...'
& (Join-Path $venv 'Scripts\python.exe') -m pip install --quiet --disable-pip-version-check -r (Join-Path $PSScriptRoot 'requirements.txt')
if ($LASTEXITCODE) { throw 'Qt installation failed' }

$shell = New-Object -ComObject WScript.Shell
foreach ($l in $links) {
    $s = $shell.CreateShortcut($l)
    $s.TargetPath = Join-Path $venv 'Scripts\pythonw.exe'
    $s.Arguments = '"' + (Join-Path $PSScriptRoot 'fresco.py') + '"'
    $s.WorkingDirectory = $env:USERPROFILE
    $s.IconLocation = Join-Path $PSScriptRoot 'icon.ico'
    $s.Save()
}
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    Write-Host 'Install Claude Code and sign in first.'
}
Write-Host 'Installed. Open Fresco from the Start menu.'
