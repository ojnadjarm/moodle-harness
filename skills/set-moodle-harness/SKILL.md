---
name: set-moodle-harness
description: Provision this machine for the Moodle harness (plugin-ci, hooks). Use for setting up the harness on a new machine, after syncing ~/.claude, repair or verify a harness install.
---

# set-moodle-harness

Every step can be repeated. Needs `php`, `composer`, `python3` and `git`; `docker` only for PHPUnit and Behat.

```bash
~/moodle-harness/install.sh                                          # guidelines, hooks and skills into ~/.claude
[ -x ~/agents/adapters/claude/install ] && ~/agents/adapters/claude/install   # a fleet machine: its hooks first
python3 ~/.claude/skills/set-moodle-harness/wire-hooks.py            # the two Moodle hooks into settings.json
[ -x ~/.moodle-plugin-ci/bin/moodle-plugin-ci ] || composer create-project moodlehq/moodle-plugin-ci ~/.moodle-plugin-ci '^4' --no-interaction
bash ~/.claude/skills/moodle-docs/sync.sh                            # the offline docs
```

`install.sh` copies the repo over `~/.claude`: on this machine `~/.claude` is the newer side, and `sync.sh` goes the other way.

Check: `echo '{}' | ~/.claude/hooks/moodle-session-start.sh` prints JSON, and from a plugin folder `phpcs-delta` of `/moodle-ci` runs.
The hooks take effect in a new session.
