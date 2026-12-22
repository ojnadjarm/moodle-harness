---
name: moodle-web
description: Drive a local Moodle env in the browser (Playwright MCP). Use for check it in the Moodle UI, admin login, notifications, purge caches, plugin settings. Not for bulk admin work the CLI does better.
---

# moodle-web

To see what a person would see. Anything else is faster with `mexec`, `mupgrade`, `mphp` or `mdb` of `/moodle-ci`.

1. `moodle-envs` lists the sites of `~/moodle-envs` with their URL and state. One that is down:
   `docker compose -f ~/moodle-envs/<ver>/docker-compose.yml up -d`.
2. `moodle-login-check <ver>`: if that fails it is not a browser problem.
3. Log in at `<URL>/login/index.php` with `/browser`. User `admin`; the password is `MOODLE_ADMIN_PASSWORD` in
   `~/.config/pc-harness/config.env`, or the one `/moodle-install` printed. Never write it down.

- The browser profile stays logged in between sessions, and only one session can use it at a time.
- After a code change that needs an upgrade, run `mupgrade` first: the page shows the old state until then.
