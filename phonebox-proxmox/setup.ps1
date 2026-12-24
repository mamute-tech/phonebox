#Requires -Version 7.0
# Guided setup: servers, read-only tokens, language, start at logon. Run it again to change anything.
. "$PSScriptRoot\lib.ps1"
if (-not $IsWindows) { throw 'This setup is for Windows.' }

$fr = (Read-Host 'Language / Langue [en/fr]') -match '^\s*f'
function T([string]$En, [string]$French) { if ($fr) { $French } else { $En } }
function Ask-Yes([string]$Question) { (Read-Host "$Question $(T '[y/N]' '[o/N]')") -match '^\s*[yo]' }

$port = Read-Host (T 'PhoneBox port [8765]' 'Port de PhoneBox [8765]')
if (-not $port) { $port = 8765 }
$port = [int]$port
try { Invoke-RestMethod "http://127.0.0.1:$port/api/push" -NoProxy -TimeoutSec 5 | Out-Null }
catch { Write-Warning (T 'PhoneBox does not answer on this port. Setup continues; start PhoneBox later.' 'PhoneBox ne répond pas sur ce port. On continue ; démarrez PhoneBox plus tard.') }

Write-Host ''
Write-Host (T 'Run these three commands once in the shell of each server (once per cluster):' 'Lancez ces trois commandes une fois dans le shell de chaque serveur (une fois par cluster) :') -ForegroundColor Cyan
Write-Host @'
  pveum user add phonebox@pve --comment "PhoneBox, read-only"
  pveum acl modify / --users phonebox@pve --roles PVEAuditor
  pveum user token add phonebox@pve monitor --privsep 0
'@
Write-Host (T 'The last one shows the token secret, only once.' 'La dernière affiche le secret du jeton, une seule fois.')

$servers = @()
while ($true) {
  Write-Host ''
  $address = (Read-Host (T 'Server address, e.g. pve.example.com (empty = done)' 'Adresse du serveur, par ex. pve.example.com (vide = terminé)')).Trim() -replace '^https?://', '' -replace '/.*$', ''
  if (-not $address) { if ($servers) { break } else { continue } }
  if ($address -notmatch ':\d+$') { $address += ':8006' }

  $cert = Get-Certificate $address
  if (-not $cert.Fingerprint) { Write-Warning (T 'No answer from this address.' 'Aucune réponse à cette adresse.'); continue }
  $pin = ''
  if (-not $cert.Trusted) {
    Write-Host (T 'Windows does not trust this certificate (normal with the default Proxmox one). SHA-256 fingerprint:' 'Windows ne reconnaît pas ce certificat (normal avec celui de Proxmox par défaut). Empreinte SHA-256 :') -ForegroundColor Yellow
    Write-Host ('  ' + ($cert.Fingerprint -replace '(..)(?!$)', '$1:'))
    Write-Host (T 'Compare it with the one in Proxmox: node > System > Certificates.' 'Comparez-la avec celle de Proxmox : nœud > Système > Certificats.')
    if (-not (Ask-Yes (T 'Is it the same?' 'Est-ce la même ?'))) { continue }
    $pin = $cert.Fingerprint
  }

  $label = (Read-Host (T 'Name to show (empty = the node name)' 'Nom à afficher (vide = nom du nœud)')).Trim()
  $id = (Read-Host (T 'Token ID [phonebox@pve!monitor]' 'Identifiant du jeton [phonebox@pve!monitor]')).Trim()
  if (-not $id) { $id = 'phonebox@pve!monitor' }
  $secret = Read-Host (T 'Token secret (hidden)' 'Secret du jeton (masqué)') -AsSecureString
  if ($secret.Length -eq 0) { continue }
  $server = [pscustomobject]@{ Address = $address; Label = $label; Pin = $pin; Token = [pscredential]::new($id, $secret) }

  try { $rights = Invoke-Pve $server 'access/permissions' }
  catch { Write-Warning (T "Connection refused ($($_.Exception.Message)). Server not added." "Connexion refusée ($($_.Exception.Message)). Serveur non ajouté."); continue }
  $names = @($rights.PSObject.Properties | ForEach-Object { $_.Value.PSObject.Properties.Name } | Sort-Object -Unique)
  if (-not $names) { Write-Warning (T 'This token has no rights: check the second command. Server not added.' "Ce jeton n'a aucun droit : vérifiez la deuxième commande. Serveur non ajouté."); continue }
  $extra = @($names | Where-Object { $_ -notlike '*.Audit' })
  if ($extra) {
    Write-Warning (T "This token can do more than read: $($extra -join ', ')" "Ce jeton permet plus que la lecture : $($extra -join ', ')")
    if (-not (Ask-Yes (T 'Use it anyway?' "L'utiliser quand même ?"))) { continue }
  }
  $servers += $server
  Write-Host (T 'Server added.' 'Serveur ajouté.') -ForegroundColor Green
}

# Stop the running copy before replacing its files
if (Get-ScheduledTask $TaskName -ErrorAction SilentlyContinue) { Stop-ScheduledTask $TaskName; Unregister-ScheduledTask $TaskName -Confirm:$false }
$me = "$env:USERDOMAIN\$env:USERNAME"
New-Item -ItemType Directory -Force $AppDir | Out-Null
icacls $AppDir /inheritance:r /grant:r "${me}:(OI)(CI)F" '*S-1-5-18:(OI)(CI)F' | Out-Null
Copy-Item "$PSScriptRoot\lib.ps1", "$PSScriptRoot\collector.ps1" $AppDir -Force
# Export-Clixml encrypts the secrets with Windows DPAPI: only this account on this computer can read them
[pscustomobject]@{ Servers = $servers; Language = $(if ($fr) { 'fr' } else { 'en' }); PhoneBoxPort = $port; Interval = 30 } | Export-Clixml $SettingsPath -Depth 4

if (Ask-Yes (T 'Start now and at every logon?' 'Démarrer maintenant et à chaque ouverture de session ?')) {
  $action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\conhost.exe" -Argument "--headless `"$((Get-Command pwsh).Source)`" -NoProfile -ExecutionPolicy Bypass -File `"$AppDir\collector.ps1`""
  $options = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -MultipleInstances IgnoreNew -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
  Register-ScheduledTask $TaskName -Action $action -Trigger (New-ScheduledTaskTrigger -AtLogOn -User $me) -Settings $options `
    -Principal (New-ScheduledTaskPrincipal -UserId $me -LogonType Interactive -RunLevel Limited) | Out-Null
  Start-ScheduledTask $TaskName
}
Write-Host ''
Write-Host (T 'Last step: import page-proxmox.json in PhoneBox, under Pages. See the README for the two questions it asks.' 'Dernière étape : importez page-proxmox.json dans PhoneBox, section Pages. Le README explique les deux questions posées.') -ForegroundColor Cyan
