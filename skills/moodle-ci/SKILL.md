---
name: moodle-ci
description: Check a Moodle plugin change, from one test to the full CI before a release. Use for PHPUnit, Behat, phpcs, mustache, grunt, privacy, lang strings, upgrade steps, web services, SQL on a dev env.
---

# moodle-ci

Test what you changed, not the plugin and never the whole Moodle. The night run covers the rest.

- While you work: the test of the class you touched.
- Before you hand over: `mci`. It looks only at what changed since the branch started and picks the steps for it. A file without
  a test is named, and you decide whether it needs one. Leave older findings alone.
- Before a release, or when he asks: `mci full`, the same steps as the pipeline.

`S=~/.claude/skills/moodle-ci/scripts`. The scripts find the plugin and its container from the current folder, so never write
`docker exec`. Each answers `--help`.

| For | Script |
|---|---|
| one test class or method | `mtest phpunit <file_test.php> [--filter name]` (run by hand, a single file misses its base class) |
| the tests of your change | `mtest phpunit --changed [base]` |
| one Behat feature | `mtest behat <file.feature>`; existing steps: `msteps <words>` |
| code style of your change | `phpcs-delta`; `mfix` repairs what it can |
| his own rules on ticket ids, suppressions, Reflection | `mrules` |
| language strings, privacy, app support | `mlang`, `mprivacy`, `mmobile` |
| code that must run on an older Moodle or PHP | `mapicompat`, `mphpcompat` |
| JavaScript build | `mgrunt` |
| version number and upgrade step | `mversion bump`, then `mupgrade` |
| look at data, call a web service, run PHP | `mdb "<sql>"`, `mws <function> [key=value]`, `mphp '<code>'`, `mexec <script>` |
| a throwaway plugin in a dev env | `mfixture with <env> <plugin> -- <cmd>` |
| core code of a version, read only | `msrc <X.Y>` |
| before a release | `mci full`; every running version: `mmatrix`; pipeline file: `mci-workflow` |

- A broken test database: `mtest phpunit --reset`. The test site reinstalls itself when a branch switch or a changed `db/` or `settings.php` comes with a new version: 1 to 2 minutes. A version bump alone takes seconds.
- No container answers: say which env is down; the style checks still run.
- `testchanges` lists the existing tests a change edits and what each edit weakens: read the list.
- The scripts that change a site refuse the work project's, and so should you.
- Writing a feature: `reference/behat.md`.
