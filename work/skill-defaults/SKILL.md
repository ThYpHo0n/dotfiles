---
name: skill-defaults
description: Personal defaults that override other skills. Always read this together with the `council` skill, before acting on it.
---

# Skill defaults

These replace the defaults in the text of the skills named below. What the user
names in the request wins over both.

## council

Run exactly these three delegates, even though two share a provider:

- `claudeAgent/claude-opus-5-6`, effort high
- `claudeAgent/claude-fable-5-2`, effort high
- `codex/gpt-6.3-astra`, effort high

Each entry is `<T3 Code provider instance>/<model>`. If one is unavailable, say
so and run the others. Do not substitute another model.
