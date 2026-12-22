---
name: moodle-ai-setup
description: Set up a Moodle 4.5+ site's AI subsystem idempotently. Use for AI setup, Moodle AI, AI provider, AI placements, AI rate limit, AI policy, who gets AI, days 3-6 of the AI offer.
---

# moodle-ai-setup

Provider, placements, who may use them, hourly limits and the usage policy, in one step that can be repeated.

```bash
A=~/.claude/skills/moodle-ai-setup/ai-setup
$A moodle53 --provider ollama --roles editingteacher --limit 20
$A moodle53 --check          # exit 1 and `drift` lines when a value moved
```

- Never on the work project (it refuses) or on the 5.2 dev site: its aicharts plugin uses his real key and would spend it.
- `policy.en.html` is a draft; the customer approves the text. A cloud key goes in with `--apikey-file`, never printed or stored.
- Ollama cannot make images: that action stays on but does nothing.
