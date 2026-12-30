---
description: 'Audit GDD content counts against what''s implemented — planned vs built. Usage: /content-audit "[system-name | --summary | (no arg = full audit)]"'
---
Run the **content-audit** workflow.

1. Call the `skill` tool with name `content-audit` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.