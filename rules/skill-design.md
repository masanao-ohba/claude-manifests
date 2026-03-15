# Skill Design

Specification for defining skills in `skills/<category>/<name>/SKILL.md`.

---

## Binding Mechanism

Skills are bound to agents via the `skills:` frontmatter field in agent definitions. Project-specific configuration (testing commands, coding standards, constraints) should be defined in the project's CLAUDE.md.

---

## Auto-Discovery

Skills are auto-discovered from nested directories:

```
skills/
├── generic/                    # Universal skills (all projects)
├── php/                        # PHP skills
├── php-cakephp/                # CakePHP-specific skills
├── typescript/                 # TypeScript skills
├── typescript-nextjs/          # Next.js skills
├── typescript-react/           # React skills
├── typescript-react-query/     # React Query skills
└── typescript-zustand/         # Zustand skills
```

---

## Skill File Structure

```yaml
---
name: skill-name
description: When this skill should be invoked
---

# Skill content

Rules, patterns, and conventions that get injected into the agent context.
```

---

## Frontmatter Fields

| Field | Description |
|-------|-------------|
| `name` | Display name (becomes `/slash-command` if user-invocable) |
| `description` | When Claude should invoke this skill |
| `argument-hint` | Autocomplete hint for user |
| `disable-model-invocation` | `true` = only user can invoke (no auto-trigger) |
| `allowed-tools` | Tools usable without permission prompts |
| `model` | Override model for this skill |
| `context` | `fork` runs in isolated sub-agent context |
| `agent` | Sub-agent type for `context: fork` |
| `hooks` | Lifecycle hooks (same scope as agents) |

---

## Dynamic Context Injection

Skills support `` !`command` `` syntax to execute shell commands and inject live data:

```markdown
## Current Branch
!`git branch --show-current`

## Recent Changes
!`git log --oneline -5`
```

---

## Design Rules

- **Stateless**: Skills inject rules/patterns, they don't maintain state
- **Generic skills** work across all projects
- **Framework skills** contain technology-specific patterns
- Skills can include `hooks` (PreToolUse, PostToolUse, Stop with `type: command` only)
