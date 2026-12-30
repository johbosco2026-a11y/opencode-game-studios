---
description: 'Structured bug report from a description, or analyze code for potential bugs. Reproduction steps, severity. Usage: /bug-report "[description] | analyze [path-to-file] | verify [BUG-ID] | close [BUG-ID]"'
---
Run the **bug-report** workflow.

1. Call the `skill` tool with name `bug-report` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.