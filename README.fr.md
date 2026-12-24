# Pages et outils pour PhoneBox

[English](README.md) | **Français**

Pages et outils pour [PhoneBox](https://github.com/ersinkoc/phonebox), l'application open source qui transforme un vieux téléphone ou une vieille tablette Android en tableau de bord pour votre ordinateur. Ce dépôt n'est pas l'application PhoneBox et n'a pas de lien officiel avec elle.

![Trois nœuds Proxmox, dont un en panne](phonebox-proxmox/docs/alerte.fr.png)

| Dossier | Contenu |
|---|---|
| [phonebox-proxmox/](phonebox-proxmox/README.fr.md) | Une page de supervision de serveurs Proxmox VE, avec installation guidée et jetons en lecture seule |
| [skill/](skill/README.fr.md) | Un skill Claude qui crée, vérifie et prévisualise des pages PhoneBox |
| [docs/creer-des-pages.md](docs/creer-des-pages.md) | Notes : créer ses propres pages, et les pièges à éviter |

## État

Testé avec PhoneBox 0.13.0, Proxmox VE 9.3 et Windows 11.

- **Testé :** la lecture de trois serveurs indépendants, l'envoi des données à PhoneBox et les erreurs (mauvais jeton, mauvais certificat, serveur qui ne répond pas).
- **Testé sur une vraie tablette :** l'affichage, sous Android 9 en 1280 × 800 avec trois nœuds, avec la version privée presque identique dont cette page est issue.
- **Pas encore testé :** l'installation guidée du début à la fin et un vrai cluster Proxmox.

Les captures viennent d'un navigateur de bureau, avec des données fictives.

Vos retours sont bienvenus dans les tickets (*issues*). N'y collez jamais un jeton.

## Licence

[MIT](LICENSE)
