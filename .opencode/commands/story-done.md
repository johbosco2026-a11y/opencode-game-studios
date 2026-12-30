---
description: 'End-of-story completion review — verifies each acceptance criterion, checks GDD/ADR deviations, prompts code review, updates status. Usage: /story-done "[story-file-path] [--review full|lean|solo]"'
---
Run the **story-done** workflow.

1. Call the `skill` tool with name `story-done` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.