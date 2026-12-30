---
description: 'Critical-path smoke gate before QA hand-off — runs the automated suite. A failed check means the build is not QA-ready. Usage: /smoke-check "[sprint | quick | --platform pc|console|mobile|all]"'
---
Run the **smoke-check** workflow.

1. Call the `skill` tool with name `smoke-check` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.