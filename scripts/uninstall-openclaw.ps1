param(
  [switch]$Yes,
  [switch]$DryRun,
  [switch]$RemoveWorkspace,
  [switch]$NoAllProfiles
)

function Run-Cmd([string]$cmd) {
  if ($DryRun) {
    Write-Host "[dry-run] $cmd"
  } else {
    Invoke-Expression "$cmd"
  }
}

if (-not $Yes) {
  $ok = Read-Host "WARNING: This removes OpenClaw services/state/CLI. Continue? [y/N]"
  if ($ok -notmatch '^[yY]$') { Write-Host "Aborted."; exit 1 }
}

Write-Host "[step] Built-in uninstall (if available)"
Run-Cmd "openclaw uninstall --all --yes --non-interactive"
Run-Cmd "openclaw gateway stop"
Run-Cmd "openclaw gateway uninstall"

Write-Host "[step] Scheduled task cleanup"
Run-Cmd "schtasks /Delete /F /TN 'OpenClaw Gateway'"
if (-not $NoAllProfiles) {
  # Best effort for profile tasks:
  Run-Cmd "for /f \"tokens=*\" %i in ('schtasks /Query /FO LIST ^| findstr /B /C:\"TaskName:\" ^| findstr /I \"OpenClaw Gateway (\"') do schtasks /Delete /F /TN \"%i\""
}

Write-Host "[step] Remove state"
Run-Cmd "Remove-Item -Recurse -Force $env:USERPROFILE\.openclaw"
if (-not $NoAllProfiles) {
  Get-ChildItem -Path $env:USERPROFILE -Directory -Filter ".openclaw-*" -ErrorAction SilentlyContinue | ForEach-Object {
    if ($DryRun) { Write-Host "[dry-run] Remove-Item -Recurse -Force $($_.FullName)" }
    else { Remove-Item -Recurse -Force $_.FullName -ErrorAction SilentlyContinue }
  }
}

Write-Host "[step] Remove CLI package"
Run-Cmd "npm rm -g openclaw"
Run-Cmd "pnpm remove -g openclaw"
Run-Cmd "bun remove -g openclaw"

if ($RemoveWorkspace) {
  Run-Cmd "Remove-Item -Recurse -Force $env:USERPROFILE\.openclaw\workspace"
}

Write-Host "[done] Uninstall flow complete."
