#Requires -Version 7.0
# Removes the task, the settings and the tokens stored on this computer. The Proxmox accounts and the PhoneBox page stay.
. "$PSScriptRoot\lib.ps1"
if (Get-ScheduledTask $TaskName -ErrorAction SilentlyContinue) { Stop-ScheduledTask $TaskName; Unregister-ScheduledTask $TaskName -Confirm:$false }
foreach ($f in 'settings.xml', 'lib.ps1', 'collector.ps1') { Remove-Item (Join-Path $AppDir $f) -ErrorAction SilentlyContinue }
if ((Test-Path $AppDir) -and -not (Get-ChildItem $AppDir -Force)) { Remove-Item $AppDir }
'Done. On each Proxmox server, "pveum user delete phonebox@pve" removes the account and its token.'
