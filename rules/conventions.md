# Conventions

Development constraints, naming rules, and shared schemas.

---

## Development Constraints

### C1: Verify Before Describing

Always verify actual file/system state before documenting it. Read the file, check the directory, run the command.

### C2: Justify Changes with Concepts

Every change must reference a core concept: "To support Task decomposition, each subtask gets its own acceptance_criteria."

### C3: Minimal Change

Implement only what is requested. No speculative improvements, no unnecessary abstractions.

### C4: Investigation then Action

1. Current state  2. Gap (which concept?)  3. Specific action to close the gap.

---

## File Naming Conventions

| Type | Location | Pattern |
|------|----------|---------|
| Agent | `agents/generic/` | `<role>.md` |
| Generic Skill | `skills/generic/<name>/` | `SKILL.md` |
| Language Skill | `skills/<lang>/<name>/` | `SKILL.md` |
| Framework Skill | `skills/<lang>-<framework>/<name>/` | `SKILL.md` |
| Command | `commands/` | `<command-name>.md` |
| Rule | `rules/` | `<topic>.md` |

---

## Task Object Schema

Every task passed between agents uses this structure. `acceptance_criteria` is mandatory.

```yaml
task:
  description: "What needs to be done"
  goals: [...]
  acceptance_criteria:
    - criterion: "What must be true"
      verification: "How to verify"
      priority: high|medium|low
  assumptions: [...]

evaluation:
  task_scale: trivial|small|medium|large
  subtasks:
    - id: "1"
      description: "..."
      dependencies: []
  parallel_groups:
    - ["1", "3"]              # Execute in parallel
    - ["2"]                   # Execute after group above
```

---

## Architecture Invariants

These hold true regardless of execution model or workflow:

- **No circular dependencies** between agents
- **Skills are stateless** — inject rules only, never maintain state
- **Agents are tech-stack agnostic** — Skills adapt them to specific frameworks
- **Hooks enforce governance** — Prompts are last resort
- **Every task needs acceptance criteria** — No criteria = no completion
- **Agents own their context** — Parent passes all needed info in the prompt
- **Teams own shared state** — TaskList is the source of truth for coordination
