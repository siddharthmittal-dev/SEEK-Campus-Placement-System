param([string]$MySqlWorkspace = 'C:\Users\Asus\Documents\Codex\2026-11-03\mak\work')
$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
if (-not (Test-Path (Join-Path $project 'backend\.env'))) { throw 'Follow docs/setup.md to configure backend/.env first.' }
if (-not (Test-Path (Join-Path $project 'backend\dist\server.js'))) { throw 'Run npm.cmd ci and npm.cmd run build in this folder first.' }
$logs = Join-Path $project 'logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
# The prepared database belongs to this computer. Other computers start their own MySQL.
if (-not (Get-NetTCPConnection -LocalPort 3307 -State Listen -ErrorAction SilentlyContinue)) {
  $base = Join-Path $MySqlWorkspace 'mysql-8.4.13-winx64'
  $data = Join-Path $MySqlWorkspace 'mysql-data'
  if ((Test-Path (Join-Path $base 'bin\mysqld.exe')) -and (Test-Path $data)) {
    Start-Process -FilePath (Join-Path $base 'bin\mysqld.exe') -ArgumentList @('--no-defaults','--console',"--basedir=`"$base`"","--datadir=`"$data`"",'--port=3307','--bind-address=127.0.0.1','--mysqlx=OFF','--local-infile=OFF') -WindowStyle Hidden -RedirectStandardOutput (Join-Path $logs 'mysql.log') -RedirectStandardError (Join-Path $logs 'mysql-error.log') | Out-Null
    for ($i=0; $i -lt 40; $i++) { if (Get-NetTCPConnection -LocalPort 3307 -State Listen -ErrorAction SilentlyContinue) { break }; Start-Sleep -Milliseconds 500 }
  }
}
if (-not (Get-NetTCPConnection -LocalPort 3001 -State Listen -ErrorAction SilentlyContinue)) {
  Start-Process -FilePath (Get-Command node.exe).Source -ArgumentList 'backend/dist/server.js' -WorkingDirectory $project -WindowStyle Hidden -RedirectStandardOutput (Join-Path $logs 'app.log') -RedirectStandardError (Join-Path $logs 'app-error.log') | Out-Null
}
for ($i=0; $i -lt 30; $i++) {
  try { $health=Invoke-RestMethod 'http://127.0.0.1:3001/api/health'; if ($health.ok -and $health.database -eq 'MySQL') { Write-Host 'SEEK is ready at http://127.0.0.1:3001'; exit 0 } } catch {}
  Start-Sleep -Milliseconds 500
}
throw "Startup failed. Check $logs and docs/setup.md. Start the MySQL server configured in backend/.env."
