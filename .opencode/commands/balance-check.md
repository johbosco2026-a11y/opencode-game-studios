---
description: 'Find balance outliers, broken progressions, degenerate strategies, economy imbalances in formulas and data. ''Check game balance''. Usage: /balance-check "[system-name|path-to-data-file]"'
---
Run the **balance-check** workflow.

1. Call the `skill` tool with name `balance-check` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.