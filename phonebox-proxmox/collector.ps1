#Requires -Version 7.0
# Reads the Proxmox servers and sends their state to PhoneBox, on this computer.
#   pwsh -File collector.ps1 -DryRun   prints the data once and sends nothing
param([switch]$DryRun)
. "$PSScriptRoot\lib.ps1"
if (-not (Test-Path $SettingsPath)) { throw 'No settings yet: run setup.ps1 first.' }
$settings = Import-Clixml $SettingsPath
do {
  $json = Get-Payload $settings
  if ($DryRun) { $json; break }
  # PhoneBox may be closed: try again next time. The value expires by itself, so old data is never shown as current.
  try { Send-Payload $json $settings } catch { }
  Start-Sleep -Seconds $settings.Interval
} while ($true)
