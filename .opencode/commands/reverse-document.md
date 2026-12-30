---
description: 'Generate missing design or architecture docs from existing implementation — works backwards from code and prototypes. Usage: /reverse-document "<type> <path> (e.g., ''design src/gameplay/combat'' or ''architecture Assets/Scripts/Core'')"'
---
Run the **reverse-document** workflow.

1. Call the `skill` tool with name `reverse-document` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.