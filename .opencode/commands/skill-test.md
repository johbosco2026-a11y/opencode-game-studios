---
description: 'Validate skill files for structural compliance and behavioral correctness. Four modes: static linter, spec, category rubric, audit. Usage: /skill-test "static [skill-name | all] | spec [skill-or-agent-name] | category [skill-or-agent-name | all] | audit"'
---
Run the **skill-test** workflow.

1. Call the `skill` tool with name `skill-test` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.