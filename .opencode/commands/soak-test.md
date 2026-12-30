---
description: 'Soak test protocol for extended play — what to observe and log for slow leaks, fatigue, late-appearing edge cases. Usage: /soak-test "[duration: 30m | 1h | 2h | 4h] [focus: memory | stability | balance | all]"'
---
Run the **soak-test** workflow.

1. Call the `skill` tool with name `soak-test` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.