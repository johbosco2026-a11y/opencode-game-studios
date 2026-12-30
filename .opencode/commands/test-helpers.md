---
description: 'Generate engine-specific test helper libraries — assertion utilities, factory functions, mocks in the engine''s test folder. Reduces boilerplate. Usage: /test-helpers "[system-name | all | scaffold]"'
---
Run the **test-helpers** workflow.

1. Call the `skill` tool with name `test-helpers` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.