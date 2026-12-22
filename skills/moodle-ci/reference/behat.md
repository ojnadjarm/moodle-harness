# Writing a Behat feature

Never invent step text: every line must match a definition of the target env.

```bash
S=~/.claude/skills/moodle-ci/scripts
$S/msteps <words>                          # definitions that contain every word, from the env that holds the current folder
$S/msteps --check tests/behat/x.feature    # lists the lines that match no step; run it before mtest behat
$S/msteps --refresh <words>                # after you add a step in behat_<component>.php
$S/mtest behat tests/behat/x.feature       # prepares the Behat site only when it is stale
```

A first feature for a plugin: `behat.py` of `/moodle-pluginskel` writes it.
