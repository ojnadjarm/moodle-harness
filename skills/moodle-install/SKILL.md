---
name: moodle-install
description: Create a Moodle 4.1-5.3 Docker dev env in ~/moodle-envs/<ver>. Use for install, create or spin up a Moodle X.Y env. /moodle-install <version> [pgsql|mysql].
---

# moodle-install

```bash
~/.claude/skills/moodle-install/install.sh $ARGUMENTS     # without arguments it prints its options
```

Give him the summary it prints: address, admin login, ports. It refuses an env that exists, continues a half-made one with the
same command, and never touches the work project.

- `--name <x>`: a second env of the same version. `--phpunit`, `--behat`: ready for tests.
- `--host <tailnet name> --https`: an address he can open on his phone.
- Site `http://moodle<MM>.localhost`. Direct ports: web 80MM, database 54MM (pgsql) or 33MM (mysql), this machine only.
- Plugins go in `www/` up to 5.0 and in `www/public/` from 5.1.
- Stop: `docker compose -f ~/moodle-envs/<ver>/docker-compose.yml down`. Start: the same with `up -d`.
- Remove, with its data: the same with `down -v`, then delete `~/moodle-envs/<ver>`. Only an env you made, or on his word.
