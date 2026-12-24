# PhoneBox skill for Claude

**English** | [Français](README.fr.md)

Lets Claude Code create PhoneBox pages: it looks for a built-in widget first, writes a custom one if needed, checks the page and makes a preview. It never changes PhoneBox: you import the page yourself.

**Install:** copy `SKILL.md` and `scripts/` into `~/.claude/skills/phonebox/`. Python 3.10 or later is needed, and Edge or Chrome for previews.

**Use:** ask, for example, "create a PhoneBox page for my 3D printers". The skill's instructions are written in French; you can ask in English.

The script also works alone: `python scripts/phonebox.py --help`.
