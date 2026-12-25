# Claude Glass'i Windows'a kurar: Python ortami, Baslat menusu ve masaustu kisayolu.
#   kur.ps1            kurar ya da gunceller
#   kur.ps1 -Kaldir    kaldirir (sohbetlere dokunmaz)
param([switch]$Kaldir)
$ErrorActionPreference = 'Stop'
$home_ = Join-Path $env:LOCALAPPDATA 'Claude Glass'
$venv = Join-Path $home_ 'python'
$links = @(
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'Claude Glass.lnk'),
    (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Claude Glass.lnk'))

if ($Kaldir) {
    foreach ($l in $links) { if (Test-Path $l) { Remove-Item $l } }
    if (Test-Path $venv) { Remove-Item $venv -Recurse -Force }
    Write-Host 'Claude Glass kaldirildi.'
    exit 0
}

# Microsoft Store'un sahte python.exe'si surum yazmaz, bu yuzden deneyerek secilir.
$python = $null
foreach ($c in @(@('py', '-3'), @('python'), @('python3'))) {
    if (-not (Get-Command $c[0] -ErrorAction SilentlyContinue)) { continue }
    $rest = @($c | Select-Object -Skip 1)
    $v = & $c[0] @rest -c 'import sys; print(sys.version_info >= (3, 10))' 2>$null
    if ($v -eq 'True') { $python = $c; break }
}
if (-not $python) {
    Write-Host 'Python 3.10 ya da yenisi gerekli. Kurmak icin: winget install Python.Python.3.13'
    exit 1
}
$rest = @($python | Select-Object -Skip 1)
if (-not (Test-Path (Join-Path $venv 'Scripts\python.exe'))) {
    Write-Host 'Python ortami hazirlaniyor...'
    & $python[0] @rest -m venv $venv
    if ($LASTEXITCODE) { throw 'Python ortami kurulamadi' }
}
Write-Host 'Qt indiriliyor (yaklasik 100 MB)...'
& (Join-Path $venv 'Scripts\python.exe') -m pip install --quiet --disable-pip-version-check -r (Join-Path $PSScriptRoot 'gereksinimler.txt')
if ($LASTEXITCODE) { throw 'Qt kurulamadi' }

$shell = New-Object -ComObject WScript.Shell
foreach ($l in $links) {
    $s = $shell.CreateShortcut($l)
    $s.TargetPath = Join-Path $venv 'Scripts\pythonw.exe'
    $s.Arguments = '"' + (Join-Path $PSScriptRoot 'claude_glass.py') + '"'
    $s.WorkingDirectory = $env:USERPROFILE
    $s.IconLocation = Join-Path $PSScriptRoot 'simge.ico'
    $s.Save()
}
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    Write-Host 'Not: claude komutu bulunamadi. Once Claude Code''u kurup bir kere giris yap.'
}
Write-Host 'Kuruldu. Baslat menusunden "Claude Glass" yazip ac.'
