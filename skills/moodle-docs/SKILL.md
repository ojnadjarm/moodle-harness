---
name: moodle-docs
description: Offline Moodle developer docs (local moodledev.io mirror). Use for any Moodle developer question, core APIs, subsystems, plugin types, coding guides, release notes, a moodledev.io URL.
---

# moodle-docs

The moodledev.io sources are in `~/.moodle-devdocs`; read them there instead of the website.

```bash
python3 ~/.claude/skills/moodle-docs/search.py "hook listener callback"          # best pages, with line numbers
python3 ~/.claude/skills/moodle-docs/search.py --version 5.1 "file storage"      # a stable version
bash ~/.claude/skills/moodle-docs/sync.sh                                        # only if the folder is missing or stale
```

- Search two to four specific words or a symbol name (`has_capability`). `--releases` for what changed in a version.
- URL to file: `/docs/<X.Y>/...` is `versioned_docs/version-<X.Y>/...`, the newest is `docs/...`, `/general/...` is `general/...`.
- Some old APIs, the Events API for one, were never moved there: search the web for docs.moodle.org/dev.
