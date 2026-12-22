# Moodle: what is not obvious here

Scripts (one line each in ~/.claude/moodle-quickref.md, `--help` on each): `S=~/.claude/skills/moodle-ci/scripts`

## Checking a change
- Run the test file of what you touched (`$S/mtest phpunit <file>`) and `$S/phpcs-delta`, which shows only what
  your lines added. `$S/mfix` repairs style; fix the code rather than silence the checker. The whole plugin
  (`$S/mci full`) is for a release, or when he asks.
- JavaScript or a template: lint it, then look at the page in the browser (/moodle-web).
- Behat steps come from `$S/msteps <words>`: an invented step fails.
- An unfamiliar API: `python3 ~/.claude/skills/moodle-docs/search.py "<terms>"`, offline; core code of another
  branch: `$S/msrc 4.5`.
- A strange symptom: ~/.claude/moodle-tips.md first. One that cost you real time goes in there.
- Failures and deprecations from other plugins are noise: one line in the report.
- Behaviour that needs a component not every Moodle has: the test looks for it and calls `markTestSkipped()`.

## Code
- Style: ~/.claude/moodle-coding-style.md. Type hints and return types in new code; `#[\Override]` on overridden methods.
- No ticket numbers or client names in code, comments or test names: git history says why.
- version.php goes up when something needs an upgrade or a cache purge (db/, lang, templates, AMD).
- The site here may be newer than the customer's: `requires` is the target version, and the code runs on both.
- Events: `get_description()` is plain English, by core convention.
- Dialogs: core modals, a title and one question, neutral colours.
- Core APIs in new code; working code is not rewritten to use them.
- A subplugin on an unmerged parent keeps the strict dependency; its pipeline stays red until the parent merges.

## This machine
- Sites: ~/moodle-envs/<version>, port 80<MM>; proxy and mail in ~/moodle-envs/shared. `docker ps` first; say
  which one is down rather than guess. `$S/mfixture status <env>` says if another agent is using it.
- From 5.1 the plugin code lives under public/, the tools one level above. `$S/mgrunt` builds AMD; ship src and build.
- The mobile app has its own page: ~/.claude/moodleapp-instructions.md.

## Something for him to click
He tries features by hand, and filling a site is the slow part. A new feature he will use ships an untracked
script that fills a real site through the normal APIs, safe to run twice, and prints the links to open (/moodle-pluginskel has a starter). Look at
a similar record already on the site first, and at what the page checks before it shows the feature. A small fix
does not need one; written testing instructions only when he asks.
