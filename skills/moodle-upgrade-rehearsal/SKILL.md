---
name: moodle-upgrade-rehearsal
description: Timed Moodle upgrade rehearsal on a throwaway site (default 4.5 to 5.3). Use for upgrade rehearsal, how long does the upgrade take, price the upgrade offer, dry-run upgrade, test rollback.
---

# moodle-upgrade-rehearsal

```bash
S=~/.claude/skills/moodle-upgrade-rehearsal/rehearse.sh
$S all      # up, run, rollback, report (~/drop/money/samples/rehearsal-4.5-to-5.3.md)
$S down     # removes the throwaway site
```

It has its own project (`moodle45r`), port and folder, and refuses the real envs. Do not use `/moodle-install 4.5` for this: it would
recreate the work project's containers.

For an offer: on a tiny site the upgrade window was 110 s (83 s of it `upgrade.php`), the rollback 18 s.

True for a customer's upgrade too:
- The backup is taken in maintenance mode, so a restored site answers 503 until `maintenance.php --disable`.
- `upgrade.php` moves a site on theme Classic to Boost (MDL-88351); 5.3 ships only Boost.
