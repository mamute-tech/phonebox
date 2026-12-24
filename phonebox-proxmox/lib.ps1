# Shared functions. Error details are never printed: they could contain a token.
$ErrorActionPreference = 'Stop'
$AppDir = Join-Path $env:LOCALAPPDATA 'PhoneBoxProxmox'
$SettingsPath = Join-Path $AppDir 'settings.xml'
$TaskName = 'PhoneBox-Proxmox'

if (-not ('PhoneBoxProxmox.Api' -as [type])) {
  Add-Type -TypeDefinition @'
using System;
using System.Net.Http;
using System.Net.Security;
using System.Security.Cryptography;
using System.Threading;
namespace PhoneBoxProxmox {
  public sealed class Reply { public int Status; public string Body = ""; public string Fingerprint = ""; public bool Trusted; }
  public static class Api {
    // A certificate is accepted when Windows trusts it, or when its SHA-256 fingerprint is the one saved at setup.
    // With probe = true nothing is sent beyond the TLS handshake: it only reads the certificate.
    public static Reply Get(string url, string token, string pin, int seconds, bool probe) {
      var reply = new Reply();
      using (var handler = new HttpClientHandler { UseProxy = false, AllowAutoRedirect = false }) {
        handler.ServerCertificateCustomValidationCallback = (m, cert, chain, errors) => {
          if (cert != null) reply.Fingerprint = cert.GetCertHashString(HashAlgorithmName.SHA256);
          reply.Trusted = errors == SslPolicyErrors.None;
          if (probe) return false;
          return reply.Trusted || (!string.IsNullOrEmpty(pin) && string.Equals(pin, reply.Fingerprint, StringComparison.OrdinalIgnoreCase));
        };
        using (var client = new HttpClient(handler) { Timeout = TimeSpan.FromSeconds(seconds) })
        using (var request = new HttpRequestMessage(HttpMethod.Get, url)) {
          if (!probe) request.Headers.TryAddWithoutValidation("Authorization", "PVEAPIToken=" + token);
          try {
            using (var response = client.SendAsync(request).GetAwaiter().GetResult()) {
              reply.Status = (int)response.StatusCode;
              reply.Body = response.Content.ReadAsStringAsync().GetAwaiter().GetResult();
            }
          } catch (Exception) { reply.Status = 0; }
        }
      }
      return reply;
    }
  }
}
'@
}

function Get-Certificate([string]$Address) { [PhoneBoxProxmox.Api]::Get("https://$Address/", '', '', 8, $true) }

# $Server: Address (host:port), Label, Pin, Token (PSCredential: token ID + secret)
function Invoke-Pve($Server, [string]$Path) {
  $token = "$($Server.Token.UserName)=$($Server.Token.GetNetworkCredential().Password)"
  $r = [PhoneBoxProxmox.Api]::Get("https://$($Server.Address)/api2/json/$Path", $token, $Server.Pin, 6, $false)
  if ($r.Status -eq 200) { return ($r.Body | ConvertFrom-Json).data }
  if ($r.Status -in 401, 403) { throw 'denied' }
  if ($r.Status -eq 0 -and $r.Fingerprint -and -not $r.Trusted -and $r.Fingerprint -ne $Server.Pin) { throw 'certificate' }
  if ($r.Status -eq 0) { throw 'unreachable' }
  throw "http $($r.Status)"
}

function Get-Percent($Part, $Total) { if ([double]$Total -gt 0) { [int][math]::Round(100 * [double]$Part / [double]$Total) } else { 0 } }

# One entry per node. A server that is part of a cluster returns every node of that cluster.
function Get-ServerNodes($Server) {
  try {
    $all = @(Invoke-Pve $Server 'cluster/resources')
    $tasks = @(Invoke-Pve $Server 'cluster/tasks' | Where-Object { $_.type -eq 'vzdump' -and $_.endtime })
    $nodes = @($all | Where-Object { $_.type -eq 'node' } | Sort-Object node)
    foreach ($n in $nodes) {
      $name = $n.node
      $title = if ($nodes.Count -eq 1 -and $Server.Label) { $Server.Label } else { $name }
      if ($n.status -ne 'online') { @{ name = $title; ok = $false; error = 'offline' }; continue }
      $last = $tasks | Where-Object { $_.node -eq $name } | Sort-Object endtime -Descending | Select-Object -First 1
      @{
        name = $title; ok = $true; days = [int][math]::Floor($n.uptime / 86400)
        cpu = [int][math]::Round(100 * $n.cpu); mem = Get-Percent $n.mem $n.maxmem
        # entries without a name are leftovers of deleted guests
        guests = @($all | Where-Object { $_.type -in 'qemu', 'lxc' -and $_.node -eq $name -and $_.name -and -not $_.template } | Sort-Object vmid |
          ForEach-Object { @{ name = $_.name; type = $(if ($_.type -eq 'lxc') { 'CT' } else { 'VM' }); on = ($_.status -eq 'running') } })
        storage = @($all | Where-Object { $_.type -eq 'storage' -and $_.node -eq $name } | Sort-Object storage |
          ForEach-Object { @{ name = $_.storage; ok = ($_.status -eq 'available'); pct = Get-Percent $_.disk $_.maxdisk } })
        backup = $(if ($last) { @{ ok = ($last.status -eq 'OK'); at = [DateTimeOffset]::FromUnixTimeSeconds($last.endtime).LocalDateTime.ToString('dd/MM HH:mm') } })
      }
    }
  } catch {
    $why = $_.Exception.Message
    @{ name = $(if ($Server.Label) { $Server.Label } else { $Server.Address }); ok = $false
      error = $(if ($why -in 'denied', 'certificate', 'unreachable' -or $why -match '^http \d+$') { $why } else { 'unexpected' }) }
  }
}

function Get-Payload($Settings) {
  $nodes = @($Settings.Servers | ForEach-Object { Get-ServerNodes $_ })
  $up = @($nodes | Where-Object { $_.ok }).Count
  # value, title and level also make the data usable by PhoneBox's own "Pushed value" widget and by rules
  @{ title = 'Proxmox'; value = "$up/$($nodes.Count)"; level = $(if ($up -eq $nodes.Count) { 'ok' } else { 'error' })
    lang = $Settings.Language; time = (Get-Date -Format 'HH:mm:ss'); nodes = $nodes } | ConvertTo-Json -Depth 6 -Compress
}

function Send-Payload([string]$Json, $Settings) {
  $url = "http://127.0.0.1:$($Settings.PhoneBoxPort)/api/push/proxmox?ttl=$(3 * $Settings.Interval + 30)"
  Invoke-RestMethod $url -Method Post -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($Json)) -NoProxy -TimeoutSec 5 | Out-Null
}
