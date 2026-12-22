---
name: moodle-pluginskel
description: Generate Moodle plugin code from a YAML recipe. Use for a new plugin, install.xml, upgrade step, backup, web service, Behat, privacy, task, hook, event, capability, settings, form, mobile, cache.
---

# moodle-pluginskel

Generators for Moodle boilerplate: the result passes the code checker and costs no tokens. You fill in the logic afterwards.

`G=~/.claude/skills/moodle-pluginskel`

## A new plugin

Write a small recipe; only `component` is required.

```yaml
component: tool_example          # required, frankenstyle
name: Example tool               # plugin display name (default: plugin name)
name_plural: Example tools       # mod_ only: modulenameplural (default: name + s, or es after s/x/z/ch/sh)
release: "0.1.0"                 # default 0.1.0
requires: "4.5"                  # branch 4.0–5.3 or a raw version number (default 4.5)
maturity: MATURITY_ALPHA         # default
copyright: 2026 onwards, Example Author <author@example.com>   # optional — defaults to git config user.name/email
features:
  settings: true                 # settings.php (page for tool/report/local, fulltree otherwise)
  install: true                  # db/install.php
  upgrade: true                  # db/upgrade.php
  privacy: true                  # default true — null provider + privacy:metadata string
capabilities:                    # -> db/access.php + lang strings
  - name: view
    title: View example
    captype: read                # default
    contextlevel: CONTEXT_SYSTEM # default
    archetypes:                  # default: manager CAP_ALLOW
      - role: manager
        permission: CAP_ALLOW
lang_strings:                    # extra lang strings
  - id: taskname
    text: Scheduled task
phpunit_tests:                   # -> tests/<classname>_test.php stubs
  - classname: example
cli_scripts:                     # -> cli/<filename>.php (known plugin types only)
  - filename: run
tables:                          # -> db/install.xml (a mod_ instance table merges into the default)
  tool_example_entry:
    fields: [userid, name:char:255, intro:text, timemodified]   # name[:type[:length]], type default int
    keys: [userid->user.id]
    indexes: ["unique:userid,name"]
```

```bash
python3 $G/generate.py --list recipe.yaml               # the files it would write
python3 $G/generate.py --target-dir <dir> recipe.yaml   # writes <dir>/<pluginname>; refuses a folder that exists
```

## A part for an existing plugin

`python3 $G/<name>.py <plugin-dir> ...`; each answers `--help`. They write the class, the `db/` entry, the language strings, a test
and the version bump.

| Script | Makes |
|---|---|
| `upgrade` | the `db/upgrade.php` step and savepoint for a changed `install.xml` (`--add-field T.F:TYPE` changes it too) |
| `external` | a web service function |
| `task`, `hook`, `event`, `message`, `cache` | that thing; `event --observe` an observer, `task --purge` a cleanup |
| `table`, `form`, `output`, `settings`, `access` | a report table with its page, a modal form, a renderable with template, admin settings, a capability |
| `privacy`, `backup` | the real provider or backup files, read from `install.xml` |
| `mobile` | a handler for the Moodle app; check it with `mmobile` of `/moodle-ci` |
| `behat` | a feature from real core steps |
| `testdata` | scripts that fill and empty a real site, for him to try the feature by hand |
