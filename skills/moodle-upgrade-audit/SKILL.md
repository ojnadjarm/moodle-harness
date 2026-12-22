---
name: moodle-upgrade-audit
description: Audit a Moodle site's add-on plugins on moodle.org for an upgrade. Use for plugin audit, upgrade audit, which plugins support 5.3, keep replace remove, step 1 of the upgrade offer.
---

# moodle-upgrade-audit

```bash
A=~/.claude/skills/moodle-upgrade-audit/audit.py; D=~/drop/money/samples; mkdir -p $D
python3 $A --container moodle52-app-1 --label "Moodle 5.2 demo site" --md $D/audit.md --html $D/audit.html
python3 $A --plugins site.json --target 5.3 --html out.html   # a customer's list
```

- Never point `--container` at the work project's env: customer code.
- `--json-site FILE` saves the plugin list, so a customer's site is read once and audited again offline.

## Why a plugin gets its verdict (first match wins)
1. Remove: the code is missing from disk, or the plugin is disabled.
2. Keep: not in the directory. It is custom code; test it on a copy.
3. Keep: a version supports the target; the note says which one to install.
4. Replace: nothing for the target and no release for over 365 days.
5. Keep: nothing for the target yet, but released within 365 days; look again before the upgrade. Many authors are simply late:
   952 of 3,114 plugins named 5.3 on 2026-10-19.
