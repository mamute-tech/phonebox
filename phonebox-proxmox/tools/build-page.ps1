#Requires -Version 7.0
# Rebuilds page-proxmox.json from widget.html. Run it after each change of the widget.
$root = Split-Path $PSScriptRoot
$html = [IO.File]::ReadAllText("$root\widget.html")
$page = [ordered]@{ phonebox = 'pages'; version = 1; pages = @([ordered]@{ title = 'Proxmox'; icon = '🖥️'
  widgets = @([ordered]@{ type = 'html'; x = 0; y = 0; w = 12; h = 6; options = [ordered]@{ html = $html; transparent = $true } }) }) }
[IO.File]::WriteAllText("$root\page-proxmox.json", ($page | ConvertTo-Json -Depth 8) + "`n")
