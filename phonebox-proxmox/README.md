# Proxmox VE page for PhoneBox

**English** | [Français](README.fr.md)

Shows your **Proxmox VE** servers on an old Android phone or tablet with [PhoneBox](https://github.com/ersinkoc/phonebox), which has no Proxmox widget of its own.

![Three Proxmox nodes on a tablet](docs/normal.png)

One card per node: CPU, memory, storage, running VMs and containers, last backup. The top edge turns orange from 80 % or after a failed backup, red from 90 % or when a node or a storage is down.

## How it works

```
Proxmox servers  <-- HTTPS, read-only token --  collector (this PC)  -->  PhoneBox (this PC)  -->  phone or tablet
```

The phone never contacts Proxmox and never receives a token. It can stay on USB, without Wi-Fi.

## Requirements

- Windows, with [PhoneBox](https://github.com/ersinkoc/phonebox) installed (tested with 0.13.0)
- PowerShell 7: `winget install Microsoft.PowerShell`
- Proxmox VE reachable from the PC on port 8006 (tested with 9.3)

## Install

1. Download this repository (**Code > Download ZIP**, then extract it) and open PowerShell 7 in the `phonebox-proxmox` folder.
2. Start the guided setup. It gives the three commands to run on Proxmox, checks each server and offers to start at logon:

   ```powershell
   pwsh -ExecutionPolicy Bypass -File .\setup.ps1
   ```

3. Open the PhoneBox settings (`http://127.0.0.1:8765`), go to **Pages**, choose **Import** and pick `page-proxmox.json`. PhoneBox asks two questions:

   | Question | Answer |
   |---|---|
   | The file contains a widget that runs code | **OK**, or the page is imported empty |
   | Replace all current pages? | **Cancel**: the page is added after yours. **OK would delete your current pages** |

4. **Save** in PhoneBox.

**Cluster:** add one server only. Every node of the cluster appears. If that server is down, the whole cluster shows as not answering.

## Security

- The setup uses a dedicated account, `phonebox@pve`, with the built-in read-only role `PVEAuditor`. It warns you if a token can do more than read.
- Tokens are encrypted by Windows (DPAPI) in `%LOCALAPPDATA%\PhoneBoxProxmox`: only your Windows account on this PC can read them.
- Certificates are always checked. With Proxmox's default certificate, you confirm its SHA-256 fingerprint once. If it changes later, the page says so and the token is not sent.
- The names of your VMs and containers are visible on the phone's screen.

## Troubleshooting

See the data without sending it:

```powershell
pwsh -File .\collector.ps1 -DryRun
```

| On the phone | Meaning |
|---|---|
| No data | The collector is stopped: `Start-ScheduledTask PhoneBox-Proxmox` |
| No answer | Server off, or port 8006 blocked by a firewall |
| Token refused | Token deleted or wrong: run `setup.ps1` again |
| Certificate changed | Renewed certificate: check it, then run `setup.ps1` again |
| No backup line | No recent `vzdump` task on that node |

## Limits

- Up to 8 nodes fit on the page. From 5 nodes, guests that are off are counted but not listed.
- The collector is for Windows only.

## Change the page

Edit `widget.html`, then run `tools\build-page.ps1` and import the page again.

## Remove

```powershell
pwsh -ExecutionPolicy Bypass -File .\uninstall.ps1
```

Then delete the page in PhoneBox, and run `pveum user delete phonebox@pve` on each server.

## License

[MIT](../LICENSE). Not affiliated with PhoneBox or Proxmox.
