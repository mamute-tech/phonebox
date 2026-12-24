# PhoneBox pages and tools

**English** | [Français](README.fr.md)

Community pages and tools for [PhoneBox](https://github.com/ersinkoc/phonebox), the open source application that turns an old Android phone or tablet into a dashboard for your computer. This is not the PhoneBox application itself, and it is not affiliated with it.

![Three Proxmox nodes on a tablet](phonebox-proxmox/docs/normal.png)

| Folder | Content |
|---|---|
| [phonebox-proxmox/](phonebox-proxmox/) | A page that monitors Proxmox VE servers, with a guided setup and read-only tokens |
| [skill/](skill/) | A Claude skill that creates, checks and previews PhoneBox pages |
| [docs/creating-pages.md](docs/creating-pages.md) | Notes: how to create your own pages, and the traps to avoid |

## Status

Tested with PhoneBox 0.13.0, Proxmox VE 9.3 and Windows 11.

- **Tested:** reading three standalone servers, sending the data to PhoneBox, and the errors (wrong token, wrong certificate, server not answering).
- **Tested on a real tablet:** the display, on Android 9 at 1280 × 800 with three nodes, using the near-identical private version this page comes from.
- **Not tested yet:** the guided setup from start to finish, and a real Proxmox cluster.

The pictures come from a desktop browser, with made-up data.

Reports are welcome in the issues. Never paste a token there.

## License

[MIT](LICENSE)
