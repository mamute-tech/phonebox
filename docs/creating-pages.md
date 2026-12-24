# Creating pages for PhoneBox

**English** | [Français](creer-des-pages.md)

Notes taken while building the Proxmox page, checked against PhoneBox 0.13.0.

## Choose the simplest option

1. **A built-in widget** may already do it. The full list, with sizes and options, is at `http://127.0.0.1:8765/api/catalog` on the computer running PhoneBox.
2. **One value, a gauge or a list:** use the "Pushed value" widget (`push`) and a small script.
3. **Several data laid out your way:** use the "Custom HTML" widget (`html`) and a script.

## Page file

```json
{"phonebox":"pages","version":1,"pages":[{"title":"My page","icon":"📊","widgets":[
  {"type":"clock","x":0,"y":0,"w":6,"h":4},
  {"type":"push","x":6,"y":0,"w":6,"h":4,"options":{"key":"temperature","title":"Office"}}
]}]}
```

The grid has 12 columns and 6 rows. A page can have up to 18 rows, but a phone does not show those below the sixth. Widgets must not overlap, and unknown types are removed on import.

## Import: two questions, two different answers

| Question | Answer |
|---|---|
| The file contains a widget that runs code | **OK** if you trust the file, otherwise the widget arrives empty |
| Replace all current pages? | **Cancel** to add the page. **OK deletes your current pages** |

Then **save**.

## Sending data

```sh
curl -X POST "http://127.0.0.1:8765/api/push/temperature?ttl=90" -H "Content-Type: application/json" -d '{"value":21.5,"unit":"°C","level":"ok"}'
```

- Always set `ttl`, about three times the interval between two sends. If the script stops, the value disappears instead of looking current.
- A value can be up to 64 KB. No key is needed from the same computer.

## Custom HTML widget

```html
<div id="v"></div>
<script>
phonebox.on('push', function (m) {
  var d = m && m.temperature && m.temperature.data;
  document.getElementById('v').textContent = d ? d.value + ' °C' : 'No data';
});
</script>
```

- The widget runs in a sandbox. Let a script on the computer query your services, and use the widget for display only.
- The function also runs when other values change: compare before redrawing.
- Insert text with `textContent`, never `innerHTML`.
- Old devices have an old browser engine: keep the JavaScript simple.

## Traps to avoid

- **Raw error messages can leak a token.** PowerShell copies an invalid `Authorization` header into its error, token included. Print only the HTTP status code.
- **No secret in a page.** Page files are exported and shared. Keep the token on the computer, encrypted, and use a read-only account.
- **Do not turn off certificate checks** for a self-signed certificate: compare its fingerprint.
- **Show failures.** Test a server that is off, missing data and long lists, not only the normal case.
