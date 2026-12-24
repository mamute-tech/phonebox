---
name: phonebox
description: Créer, modifier ou vérifier des pages et widgets pour PhoneBox (application qui transforme un téléphone ou une tablette Android en tableau de bord du PC) — choisir les widgets natifs, écrire un widget HTML personnalisé, lui envoyer des données depuis un script, produire un aperçu et un fichier de page à importer. À utiliser dès que l'utilisateur parle de PhoneBox, de la tablette ou du téléphone tableau de bord, d'une page, d'un widget ou d'une supervision à y afficher (Proxmox, serveur, API, domotique…).
---

# Pages PhoneBox

Le résultat est un **fichier de page JSON que l'utilisateur importe lui-même**. Outils : `python <dossier du skill>/scripts/phonebox.py` (`--help`). Aucun ne modifie PhoneBox. Vérifié avec PhoneBox 0.13.0.

## Méthode

1. **Chercher un widget natif** : `phonebox.py widgets mot`, puis `phonebox.py widget TYPE` pour ses options. La liste vient de l'agent installé : ne pas citer de types de mémoire. Les noms et descriptions sont en anglais.
2. **Choisir la solution la plus simple** :
   - un widget natif existe : l'utiliser ;
   - une valeur, une jauge ou une liste à afficher : widget `push`, alimenté par un script ;
   - plusieurs données mises en forme : widget `html`, alimenté par un script.
3. **Écrire la page**, ou l'assembler autour d'un widget HTML plein écran : `phonebox.py assembler page.json --titre T --icone 🖥️ --html widget.html`.
4. **Vérifier** : `phonebox.py valider page.json`. Pour un widget HTML, `phonebox.py apercu widget.html donnees.json sortie.png`, puis **regarder l'image**. Tester aussi une panne, l'absence de données et beaucoup d'éléments.
5. **Remettre le fichier** avec les consignes d'import ci-dessous.

## Format

```json
{"phonebox":"pages","version":1,"pages":[{"title":"Titre","icon":"📊","widgets":[
  {"type":"clock","x":0,"y":0,"w":6,"h":4},
  {"type":"push","x":6,"y":0,"w":6,"h":4,"options":{"key":"temperature","title":"Bureau"}}
]}]}
```

- Grille de **12 colonnes sur 6 lignes**, sans chevauchement. Jusqu'à 18 lignes, mais au-delà de la 6e un téléphone n'affiche rien.
- Respecter `minW` et `minH`. Un type inconnu est retiré à l'import.

## Widget HTML

- Il tourne dans un cadre isolé : **ne pas compter sur un accès réseau**, ni au panneau, ni à l'agent. Tout le CSS et le JavaScript sont dans `options.html`.
- Données : `phonebox.on('push', f)` reçoit toutes les valeurs, `m.cle.data` contient ce que le script a envoyé. Autres sources : `state`, `weather`, `work`, `quotas`.
- Actions : `phonebox.goto('page')`, `phonebox.run('id-raccourci')`.
- `push` se déclenche aussi pour les autres clés : comparer avant de redessiner. Traiter l'absence de la clé (« Pas de données »).
- Insérer les textes avec `textContent`, jamais `innerHTML`.
- Fond transparent sur panneau sombre, texte de 13 px au moins, JavaScript simple : les vieux appareils ont un WebView ancien.

## Envoyer des données

`POST http://127.0.0.1:8765/api/push/<cle>?ttl=<secondes>`, JSON en UTF-8, 64 Ko au plus. Clé : lettres, chiffres, `.`, `_`, `-`.

- **Toujours mettre un `ttl`** d'environ trois fois l'intervalle : si le script s'arrête, la valeur disparaît au lieu de paraître à jour.
- Champs compris par le widget `push` : `value`, `title`, `sub`, `unit`, `icon`, `color`, `level` (`ok`, `warn`, `error`), `progress`, `items`.
- Depuis le PC, aucune clé d'accès n'est nécessaire.

## Règles

- **Aucun secret dans une page ni dans les données envoyées** : le script du PC interroge le service, avec un compte en lecture seule, et garde le secret chiffré (DPAPI sous Windows).
- **Ne jamais afficher un message d'erreur brut d'une requête authentifiée** : PowerShell y recopie l'en-tête `Authorization`, donc le jeton. N'afficher que le code HTTP.
- Ne pas afficher ni modifier `%APPDATA%\PhoneBox\config.json` : il contient des clés. Pour connaître les pages, n'en lire que `pages`, `type` et positions.
- Vérifier les certificats HTTPS ; pour un certificat auto-signé, comparer son empreinte plutôt que désactiver le contrôle.
- Demander avant d'installer une tâche planifiée ou un service.

## Import, à dire à l'utilisateur

Réglages (`http://127.0.0.1:8765`) → **Pages** → importer le fichier. Deux questions :
1. Widget qui exécute du code (widgets `html` et `command`) → **OK**, sinon il arrive vide.
2. Remplacer toutes les pages → **Annuler** pour ajouter la page. **OK efface les pages actuelles.**

Puis **enregistrer**.

## Exemple complet

`phonebox-proxmox` (https://github.com/mamute-tech/phonebox/tree/main/phonebox-proxmox) : collecteur PowerShell, jetons chiffrés, widget bilingue, états de panne.
