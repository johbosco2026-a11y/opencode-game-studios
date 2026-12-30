---
description: 'Localization pipeline — find hardcoded strings, extract string tables, cultural review, VO, RTL, enforce string freeze. Usage: /localize "[scan|extract|validate|status|brief|cultural-review|vo-pipeline|rtl-check|freeze|qa]"'
---
Run the **localize** workflow.

1. Call the `skill` tool with name `localize` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.