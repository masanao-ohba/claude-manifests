# Agent Design

Specification for defining agents in `agents/generic/<role>.md`.

---

## Frontmatter Fields

| Field | Required | Description |
|-------|----------|-------------|
| `name` | Yes | Unique identifier (lowercase, hyphens) |
| `description` | Yes | When to delegate to this agent |
| `tools` | No | Allowed tools (default: all). Use minimal set. `Task(agent1, agent2)` restricts spawnable sub-agents |
| `disallowedTools` | No | Tools to deny (denylist approach, alternative to `tools` allowlist) |
| `skills` | No | List of skill names to load. Skills are resolved from `skills/` directories |
| `model` | No | `sonnet`, `opus`, `haiku`, or `inherit` (default). Use `haiku` for fast/simple agents |
| `permissionMode` | No | `default`, `acceptEdits`, `dontAsk`, `bypassPermissions`, `plan`, `delegate` |
| `maxTurns` | No | Maximum agentic turns before stopping |
| `memory` | No | `user`, `project`, or `local` for cross-session persistent memory. Storage: `~/.claude/agent-memory/<name>/` (user), `.claude/agent-memory/<name>/` (project), `.claude/agent-memory-local/<name>/` (local, gitignored) |
| `isolation` | No | `worktree` creates a temporary git worktree for the agent to work in isolation. Prevents conflicts during parallel execution |
| `background` | No | `true` to run agent concurrently with pre-approved permissions. Completion triggers notification |
| `color` | No | UI display color |
| `hooks` | No | Lifecycle hooks (`PreToolUse`, `PostToolUse`, `Stop` only; `type: command` only) |

---

## Agent File Template

```yaml
---
name: agent-name
description: When Claude should delegate to this agent
tools: Tool1, Tool2, Tool3
model: inherit
memory: project              # user | project | local (optional)
isolation: worktree          # worktree (optional, for parallel-safe agents)
color: blue
skills:
  - code-reviewer
hooks:
  PreToolUse:
    - matcher: "Task"
      hooks:
        - type: command
          command: |
            ALLOWED="code-developer test-executor"
            REQUESTED=$(echo "${TOOL_INPUT:-{}}" | jq -r '.subagent_type // empty')
            if ! echo "${ALLOWED}" | grep -qw "${REQUESTED}"; then
              echo "BLOCKED: Cannot call ${REQUESTED}" >&2
              exit 1
            fi
            exit 0
  Stop:
    - hooks:
        - type: command
          command: scripts/hooks/agents/agent-name-stop.sh
---

# Agent Name

System prompt content here. This becomes the agent's instructions.
```

---

## Agent-Skill Assignments

Skills are bound to agents via the `skills:` frontmatter field:

| Agent | Skills |
|-------|--------|
| **goal-clarifier** | requirement-analyzer, acceptance-criteria |
| **task-scale-evaluator** | task-scaler |
| **task-router** | delegation-router |
| **design-architect** | design-patterns |
| **code-developer** | design-patterns |
| **test-developer** | test-patterns |
| **test-executor** | test-execution |
| **test-failure-debugger** | failure-analysis |
| **quality-reviewer** | code-reviewer |
| **deliverable-evaluator** | evaluation-criteria |
| **doc-updater** | (none) |

---

## Design Rules

1. **Single responsibility**: One agent, one job
2. **Minimal tools**: Only grant tools the agent actually needs
3. **Tech-stack agnostic**: Agent prompts never reference specific frameworks — Skills adapt them
4. **Structured output**: Every agent defines its output format in the prompt
5. **No circular calls**: Agent A calls B, B never calls A
