#!/usr/bin/env python3
"""Outils du skill phonebox. Aucune commande ne modifie PhoneBox.

  widgets [mot]                     liste les widgets, ou ceux qui contiennent le mot
  widget TYPE                       détaille un widget et ses options
  assembler SORTIE --titre T --icone I --html F   page d'un seul widget HTML plein écran
  valider PAGE.json                 vérifie format, grille, tailles, chevauchements et options
  apercu WIDGET.html DONNEES.json SORTIE.png      image du widget, hors de PhoneBox
"""
import argparse, json, os, re, shutil, subprocess, sys, tempfile, urllib.request
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")


def catalogue(port):
    ouvreur = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    try:
        return json.load(ouvreur.open(f"http://127.0.0.1:{port}/api/catalog", timeout=6))
    except OSError:
        sys.exit(f"PhoneBox ne répond pas sur 127.0.0.1:{port}. Le démarrer, ou donner --port.")


def widgets(a):
    mot = (a.mot or "").lower()
    for w in sorted(catalogue(a.port)["widgets"], key=lambda w: (w["category"], w["type"])):
        if mot in json.dumps(w, ensure_ascii=False).lower():
            print(f'{w["category"]} | {w["type"]} | {w["name"]} | défaut {w["w"]}x{w["h"]}, min {w["minW"]}x{w["minH"]} | {w["desc"]}')


def widget(a):
    w = next((w for w in catalogue(a.port)["widgets"] if w["type"] == a.type), None)
    print(json.dumps(w, ensure_ascii=False, indent=1) if w else sys.exit(f"widget inconnu : {a.type}"))


def assembler(a):
    html = Path(a.html).read_text(encoding="utf-8")
    w = {"type": "html", "x": 0, "y": 0, "w": 12, "h": 6, "options": {"html": html, "transparent": True}}
    page = {"phonebox": "pages", "version": 1, "pages": [{"title": a.titre, "icon": a.icone, "widgets": [w]}]}
    Path(a.sortie).write_text(json.dumps(page, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print("écrit :", a.sortie)


def valider(a):
    try:
        d = json.loads(Path(a.page).read_text(encoding="utf-8-sig"))
    except json.JSONDecodeError as e:
        sys.exit(f"ERREUR JSON : {e}")
    cat = catalogue(a.port)
    types = {w["type"]: w for w in cat["widgets"]}
    err, avis = [], []
    pages = d.get("pages") if isinstance(d, dict) else None
    if not isinstance(pages, list) or not pages or d.get("phonebox") != "pages":
        sys.exit('ERREUR : il faut {"phonebox":"pages","version":1,"pages":[...]}')
    for p in pages:
        titre, pris = p.get("title") or "(sans titre)", {}
        if not isinstance(p.get("widgets"), list):
            err.append(f"{titre} : « widgets » doit être une liste"); continue
        for n, w in enumerate(p["widgets"], 1):
            t = w.get("type"); ou = f"{titre}, widget {n} ({t})"
            if t not in types:
                err.append(f"{ou} : type inconnu, il serait retiré à l'import"); continue
            x, y, l, h = (w.get(k) for k in "xywh")
            if not all(type(v) is int for v in (x, y, l, h)):
                err.append(f"{ou} : x, y, w et h doivent être des entiers"); continue
            m = types[t]
            if x < 0 or y < 0 or x + l > cat["cols"] or y + h > cat["maxRows"]:
                err.append(f"{ou} : sort de la grille")
            elif y + h > cat["rows"]:
                avis.append(f"{ou} : sous la ligne {cat['rows']}, invisible sur un téléphone")
            if l < m["minW"] or h < m["minH"]:
                err.append(f"{ou} : trop petit, minimum {m['minW']}x{m['minH']}")
            for c in ((i, j) for i in range(x, x + l) for j in range(y, y + h)):
                if c in pris:
                    err.append(f"{ou} : chevauche le widget {pris[c]}"); break
                pris[c] = n
            connues = {o["key"]: o for o in m.get("options") or []}
            for k, v in (w.get("options") or {}).items():
                o = connues.get(k)
                if not o:
                    avis.append(f"{ou} : option « {k} » absente du catalogue")
                elif o.get("type") == "select" and o.get("choices") and v not in [c[0] if isinstance(c, list) else c for c in o["choices"]]:
                    err.append(f"{ou} : « {k} » n'accepte pas {v!r}")
            if t == "command":
                avis.append(f"{ou} : exécute une commande sur le PC")
    brut = json.dumps(d)
    if re.search(r"(?i)bearer |PVEAPIToken=|[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}", brut):
        avis.append("un secret est peut-être présent dans la page : vérifier")
    for m in avis: print("AVIS   ", m)
    for m in err: print("ERREUR ", m)
    print(f"{len(pages)} page(s), {len(err)} erreur(s), {len(avis)} avis")
    sys.exit(1 if err else 0)


def navigateur():
    for base in ("ProgramFiles(x86)", "ProgramFiles", "LOCALAPPDATA"):
        for suite in (r"Microsoft\Edge\Application\msedge.exe", r"Google\Chrome\Application\chrome.exe"):
            p = Path(os.environ.get(base, "")) / suite
            if p.is_file(): return str(p)
    for n in ("google-chrome", "chromium", "chromium-browser", "microsoft-edge"):
        if shutil.which(n): return shutil.which(n)
    sys.exit("Edge ou Chrome est nécessaire pour l'aperçu.")


def apercu(a):
    # DONNEES.json : {"push": {"cle": {"data": {...}}}, "state": {...}}, comme les reçoit phonebox.on()
    donnees = json.dumps(json.loads(Path(a.donnees).read_text(encoding="utf-8-sig")), ensure_ascii=False).replace("</", "<\\/")
    tete = ('<!doctype html><meta charset="utf-8"><style>:root{color-scheme:dark}html,body{margin:0;height:100%;background:#0b0f14;'
            'color:#eef2f6;font-family:Roboto,"Segoe UI",sans-serif;overflow:hidden}</style><script>(function(){var d=' + donnees +
            ';window.phonebox={data:d,on:function(k,f){if(d[k]!==undefined)f(d[k])},run:function(){},goto:function(){},attention:function(){}}})()</script>')
    sortie = Path(a.sortie).resolve(); sortie.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        f = Path(tmp) / "w.html"
        f.write_text(tete + Path(a.widget).read_text(encoding="utf-8"), encoding="utf-8")
        subprocess.run([navigateur(), "--headless", "--disable-gpu", f"--user-data-dir={tmp}/profil", f"--window-size={a.taille}",
                        "--force-device-scale-factor=1.33", f"--screenshot={sortie}", f.as_uri()], capture_output=True, timeout=60)
    print("écrit :" if sortie.is_file() else sys.exit("aucune image produite"), sortie)


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("--port", type=int, default=8765)
s = p.add_subparsers(required=True)
c = s.add_parser("widgets"); c.add_argument("mot", nargs="?"); c.set_defaults(f=widgets)
c = s.add_parser("widget"); c.add_argument("type"); c.set_defaults(f=widget)
c = s.add_parser("assembler"); c.add_argument("sortie"); c.add_argument("--titre", required=True); c.add_argument("--icone", default="📊"); c.add_argument("--html", required=True); c.set_defaults(f=assembler)
c = s.add_parser("valider"); c.add_argument("page"); c.set_defaults(f=valider)
c = s.add_parser("apercu"); c.add_argument("widget"); c.add_argument("donnees"); c.add_argument("sortie"); c.add_argument("--taille", default="962,560"); c.set_defaults(f=apercu)
a = p.parse_args(); a.f(a)
