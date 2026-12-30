---
name: council-defaults
description: Personal model defaults for the `council` skill. Always read together with `council`, before acting on it.
---

# Council defaults

These replace the models that the `council` skill suggests. What the user names in
the request wins over both.

Run exactly these three delegates, even though two share a provider:

- `claudeAgent/claude-opus-5-6`, effort high
- `claudeAgent/claude-fable-5-2`, effort high
- `codex/gpt-6.3-astra`, effort high

Each entry is `<T3 Code provider instance>/<model>`. If one is unavailable, say
so and run the others. Do not substitute another model.
