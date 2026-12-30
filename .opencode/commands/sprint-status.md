---
description: 'Fast, concise sprint snapshot — burndown and emerging risks for situational awareness. ''How is the sprint going?'' Usage: /sprint-status "[sprint-number or blank for current]"'
---
Run the **sprint-status** workflow.

1. Call the `skill` tool with name `sprint-status` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.