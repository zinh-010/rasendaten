# Rasendaten: Spieldaten aktualisieren, Dashboard bauen, veroeffentlichen.
#
# Fuer den unbeaufsichtigten Lauf (Aufgabenplanung). Braucht eine angemeldete
# Sitzung, weil der Collector einen echten Chrome fernsteuert.
#
#   powershell -ExecutionPolicy Bypass -File scripts\update.ps1

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
Set-Location $repo

$stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
$log = Join-Path $repo "data\update-$stamp.log"
New-Item -ItemType Directory -Force -Path (Join-Path $repo 'data') | Out-Null

function Write-Log([string]$msg) {
  $line = "$(Get-Date -Format 'HH:mm:ss')  $msg"
  Write-Output $line
  Add-Content -Path $log -Value $line
}

Write-Log 'Update gestartet'

try {
  & node src/cli.js update *>&1 | Tee-Object -FilePath $log -Append | Out-Null
  Write-Log 'Daten geholt'

  & node src/cli.js build *>&1 | Tee-Object -FilePath $log -Append | Out-Null
  Write-Log 'Dashboard gebaut'

  $changes = & git status --porcelain
  if (-not $changes) {
    Write-Log 'Keine Aenderungen - nichts zu veroeffentlichen'
    exit 0
  }

  $neu = (Select-String -Path $log -Pattern 'Telegramme zu lesen' -AllMatches |
    ForEach-Object { [int](($_.Line -split ',')[1] -replace '\D', '') } |
    Measure-Object -Sum).Sum

  & git add -A
  & git commit -m "Spieldaten aktualisiert ($stamp, $neu neue Spielberichte)" | Out-Null
  & git push origin main | Out-Null
  Write-Log "Veroeffentlicht: $neu neue Spielberichte"
} catch {
  Write-Log "FEHLER: $($_.Exception.Message)"
  exit 1
} finally {
  # Aeltere Logs aufraeumen, die letzten zehn behalten.
  Get-ChildItem (Join-Path $repo 'data') -Filter 'update-*.log' |
    Sort-Object LastWriteTime -Descending | Select-Object -Skip 10 |
    Remove-Item -Force -ErrorAction SilentlyContinue
}
