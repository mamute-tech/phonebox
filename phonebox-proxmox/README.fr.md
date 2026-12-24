# Page Proxmox VE pour PhoneBox

[English](README.md) | **Français**

Affiche vos serveurs **Proxmox VE** sur un vieux téléphone ou une vieille tablette Android avec [PhoneBox](https://github.com/ersinkoc/phonebox), qui n'a pas de widget Proxmox.

![Trois nœuds, dont un en panne](docs/alerte.fr.png)

Une carte par nœud : processeur, mémoire, stockages, VM et conteneurs actifs, dernière sauvegarde. Le bord supérieur passe à l'orange dès 80 % ou après une sauvegarde en échec, au rouge dès 90 % ou si un nœud ou un stockage est hors service.

## Fonctionnement

```
Serveurs Proxmox  <-- HTTPS, jeton en lecture seule --  collecteur (ce PC)  -->  PhoneBox (ce PC)  -->  téléphone ou tablette
```

Le téléphone ne contacte jamais Proxmox et ne reçoit aucun jeton. Il peut rester en USB, sans Wi-Fi.

## Prérequis

- Windows, avec [PhoneBox](https://github.com/ersinkoc/phonebox) installé (testé avec la version 0.13.0)
- PowerShell 7 : `winget install Microsoft.PowerShell`
- Proxmox VE joignable depuis le PC sur le port 8006 (testé avec la version 9.3)

## Installation

1. Téléchargez ce dépôt (**Code > Download ZIP**, puis extrayez-le) et ouvrez PowerShell 7 dans le dossier `phonebox-proxmox`.
2. Lancez l'installation guidée. Elle donne les trois commandes à lancer sur Proxmox, vérifie chaque serveur et propose le démarrage à l'ouverture de session :

   ```powershell
   pwsh -ExecutionPolicy Bypass -File .\setup.ps1
   ```

3. Ouvrez les réglages de PhoneBox (`http://127.0.0.1:8765`), section **Pages**, choisissez l'import et prenez `page-proxmox.json`. PhoneBox pose deux questions :

   | Question | Réponse |
   |---|---|
   | Le fichier contient un widget qui exécute du code | **OK**, sinon la page est importée vide |
   | Remplacer toutes les pages actuelles ? | **Annuler** : la page s'ajoute après les vôtres. **OK supprimerait vos pages actuelles** |

4. **Enregistrez** dans PhoneBox.

**Cluster :** ajoutez un seul serveur, tous les nœuds du cluster apparaissent. Si ce serveur est arrêté, tout le cluster s'affiche comme ne répondant pas.

## Sécurité

- L'installation utilise un compte dédié, `phonebox@pve`, avec le rôle en lecture seule `PVEAuditor`. Elle vous prévient si un jeton permet plus que la lecture.
- Les jetons sont chiffrés par Windows (DPAPI) dans `%LOCALAPPDATA%\PhoneBoxProxmox` : seul votre compte Windows, sur ce PC, peut les lire.
- Les certificats sont toujours vérifiés. Avec celui de Proxmox par défaut, vous confirmez une fois son empreinte SHA-256. S'il change ensuite, la page l'indique et le jeton n'est pas envoyé.
- Les noms de vos VM et conteneurs sont visibles sur l'écran du téléphone.

## Dépannage

Voir les données sans les envoyer :

```powershell
pwsh -File .\collector.ps1 -DryRun
```

| Sur le téléphone | Signification |
|---|---|
| Pas de données | Collecteur arrêté : `Start-ScheduledTask PhoneBox-Proxmox` |
| Ne répond pas | Serveur éteint, ou port 8006 bloqué par un pare-feu |
| Jeton refusé | Jeton supprimé ou faux : relancez `setup.ps1` |
| Certificat modifié | Certificat renouvelé : vérifiez-le, puis relancez `setup.ps1` |
| Pas de ligne « Sauvegarde » | Aucune tâche `vzdump` récente sur ce nœud |

## Limites

- La page affiche 8 nœuds au maximum. À partir de 5, les VM et conteneurs arrêtés sont comptés mais pas listés.
- Le collecteur fonctionne sous Windows seulement.

## Modifier la page

Modifiez `widget.html`, lancez `tools\build-page.ps1`, puis importez de nouveau la page.

## Retrait

```powershell
pwsh -ExecutionPolicy Bypass -File .\uninstall.ps1
```

Supprimez ensuite la page dans PhoneBox, et lancez `pveum user delete phonebox@pve` sur chaque serveur.

## Licence

[MIT](../LICENSE). Projet sans lien avec PhoneBox ni Proxmox.
