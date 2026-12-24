# Skill PhoneBox pour Claude

[English](README.md) | **Français**

Permet à Claude Code de créer des pages PhoneBox : il cherche d'abord un widget intégré, en écrit un si besoin, vérifie la page et produit un aperçu. Il ne modifie jamais PhoneBox : vous importez la page vous-même.

**Installation :** copiez `SKILL.md` et `scripts/` dans `~/.claude/skills/phonebox/`. Il faut Python 3.10 ou plus récent, et Edge ou Chrome pour les aperçus.

**Utilisation :** demandez par exemple « crée une page PhoneBox pour mes imprimantes 3D ».

Le script fonctionne aussi seul : `python scripts/phonebox.py --help`.
