---
description: 'Day-one launch patch — focused fix for known issues found after gold master. Mini-sprint with QA gate and rollback. Usage: /day-one-patch "[scope: known-bugs | cert-feedback | all]"'
---
Run the **day-one-patch** workflow.

1. Call the `skill` tool with name `day-one-patch` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.