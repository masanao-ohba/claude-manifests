# CLAUDE.md - Agent Team Orchestration System

Team-driven orchestration for Claude Code. Decompose tasks, form teams, execute collaboratively, evaluate results.

---

## 5 Core Concepts

### Agent — Role Definition (class)

A specialized worker with a single responsibility, defined in `agents/generic/<role>.md`. Each agent declares its tools, skills, and constraints via YAML frontmatter. Agents are tech-stack agnostic; Skills inject domain knowledge.

See `rules/agent-design.md` for full specification.

### Skill — Domain Knowledge (capability)

Reusable rules and patterns injected into agent context, defined in `skills/<category>/<name>/SKILL.md`. Skills adapt generic agents to specific frameworks and project conventions. Bound to agents via the `skills:` frontmatter field.

See `rules/skill-design.md` for full specification.

### Task — Work Item (instance)

An atomic unit of work with mandatory acceptance criteria. Tasks are created via `TaskCreate` (team mode) or delegated via `Task` tool (delegation mode). Every task carries a structured contract: description, goals, acceptance_criteria, and evaluation metadata.

See `rules/conventions.md` for task object schema.

### Team — Coordination Group (recommended)

A collaborative group of agents with shared task lists and inter-agent messaging. Teams are the **recommended execution model** for non-trivial work. Created via `TeamCreate`, coordinated via `TaskCreate` + `SendMessage` + `TaskUpdate`.

```
TeamCreate → TaskCreate (with dependencies) → Task (spawn teammates)
→ SendMessage (coordinate) → TaskUpdate (track) → TeamDelete (cleanup)
```

### Rules — Governance (constraints)

Constraints that ensure correctness and consistency. Two enforcement layers:
- **Hooks** (deterministic): Shell scripts, prompts, and agents that gate tool execution
- **Rules files** (advisory): Documentation in `rules/` that guides agent behavior

See `rules/hook-patterns.md` for hook specification.

---

## Execution Model

### Team Mode (recommended)

Use `TeamCreate` for tasks that benefit from parallel workers, inter-agent communication, or shared state.

1. `TeamCreate("feature-team")` — create team and task list
2. `TaskCreate` for each subtask (with dependency graph)
3. `Task` to spawn teammates (with `team_name`)
4. Teammates claim tasks via `TaskUpdate`, coordinate via `SendMessage`
5. `TaskUpdate` to mark completion, `TeamDelete` to cleanup

### Delegation Mode (fallback)

Use `Task` tool directly for simple, independent work that needs no coordination.

- Single `Task` call for atomic work
- Multiple parallel `Task` calls for independent subtasks

### Selection Criteria

| Scenario | Mode |
|----------|------|
| Multi-step feature with tests and review | Team |
| Workers need to share findings | Team |
| Large codebase changes across many files | Team |
| Multiple exploration angles | Team |
| Single atomic task (one file, one concern) | Delegation |
| Quick lookup or classification | Delegation |

---

## Agent Roster

| Agent | Tools | Model | Memory | Isolation | Role |
|-------|-------|-------|--------|-----------|------|
| **goal-clarifier** | Read, Write, Grep, Glob | inherit | project | — | Extract acceptance criteria |
| **quick-classifier** | Read | haiku | — | — | Fast triage (trivial vs non-trivial) |
| **task-scale-evaluator** | Read, Grep, Glob | inherit | project | — | Scale classification, decomposition |
| **task-router** | Read, Grep, Glob | haiku | — | — | Agent routing and teammate allocation |
| **design-architect** | Read, Write, Grep, Glob, WebSearch | inherit | — | — | Architecture specs |
| **code-developer** | Read, Write, Edit, Grep, Glob, Bash | inherit | — | — | Production code |
| **test-developer** | Read, Write, Edit, Grep, Glob, Bash | inherit | — | — | Test code |
| **test-executor** | Read, Bash, Grep | haiku | — | — | Test execution |
| **test-strategist** | Read, Write, Grep, Glob | inherit | — | — | Test planning |
| **test-failure-debugger** | Read, Grep, Glob, Bash, Task | inherit | — | — | Root cause analysis |
| **quality-reviewer** | Read, Grep, Glob, Bash | inherit | — | — | Code quality review |
| **deliverable-evaluator** | Read, Grep, Glob | inherit | — | — | PASS/FAIL verdict |
| **doc-updater** | Read, Write, Edit, Grep, Glob | haiku | — | — | Documentation updates |

---

## Repository Structure

```
~/.dotfiles/claude/.claude/
├── agents/generic/           # 13 agent definitions
├── skills/                   # Skills by category
│   ├── generic/              # Universal skills
│   ├── php/                  # PHP skills
│   ├── php-cakephp/          # CakePHP skills
│   ├── typescript/           # TypeScript skills
│   ├── typescript-nextjs/    # Next.js skills
│   ├── typescript-react/     # React skills
│   ├── typescript-react-query/
│   └── typescript-zustand/
├── rules/                    # Governance documentation
│   ├── conventions.md        # Constraints, naming, schemas
│   ├── agent-design.md       # Agent specification
│   ├── skill-design.md       # Skill specification
│   └── hook-patterns.md      # Hook events, types, patterns
├── commands/                 # Slash commands
├── scripts/                  # Hook & workflow scripts
├── projects/                 # Per-project configurations
└── templates/                # Project setup templates
```

---

## Governance

Detailed rules are maintained in `rules/`:

| File | Contents |
|------|----------|
| `rules/conventions.md` | Development constraints C1-C4, file naming, task schema, invariants |
| `rules/agent-design.md` | Frontmatter spec, agent-skill table, design rules |
| `rules/skill-design.md` | Skill structure, binding, auto-discovery, dynamic context |
| `rules/hook-patterns.md` | Hook events, types, input spec, common patterns |

---

## Architecture Invariants

- **No circular dependencies** between agents
- **Skills are stateless** — inject rules only, never maintain state
- **Agents are tech-stack agnostic** — Skills adapt them
- **Hooks enforce governance** — Prompts are last resort
- **Every task needs acceptance criteria** — No criteria = no completion
- **Agents own their context** — Parent passes all needed info in the prompt
- **Teams own shared state** — TaskList is the source of truth for coordination
