# Claude Code Agent Orchestration System

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Claude Code](https://img.shields.io/badge/Claude-Code-blueviolet)](https://claude.ai/code)
[![Version](https://img.shields.io/badge/version-4.2.0-blue)](#)
[![GitHub stars](https://img.shields.io/github/stars/masanao-ohba/claude-manifests?style=social)](https://github.com/masanao-ohba/claude-manifests/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/masanao-ohba/claude-manifests?style=social)](https://github.com/masanao-ohba/claude-manifests/network/members)
[![GitHub issues](https://img.shields.io/github/issues/masanao-ohba/claude-manifests)](https://github.com/masanao-ohba/claude-manifests/issues)
[![GitHub pull requests](https://img.shields.io/github/issues-pr/masanao-ohba/claude-manifests)](https://github.com/masanao-ohba/claude-manifests/pulls)
[![Maintained](https://img.shields.io/badge/Maintained%3F-yes-green.svg)](#)
[![macOS](https://img.shields.io/badge/macOS-compatible-brightgreen)](#)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](https://github.com/masanao-ohba/claude-manifests/pulls)
[![Made with Claude](https://img.shields.io/badge/Made%20with-Claude-orange)](https://claude.ai)

A multi-agent orchestration system for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) that enables consistent, reusable AI-assisted development across multiple projects and technology stacks.

## Why This System?

When using Claude Code for complex projects, you may face these challenges:

| Challenge | Without This System | With This System |
|-----------|---------------------|------------------|
| **Inconsistent quality** | AI may skip tests or reviews | Enforced quality gates before completion |
| **Repeated explanations** | Re-explain project rules every session | Rules loaded automatically from config |
| **Complex task handling** | Manual breakdown of large tasks | Automatic routing to specialized agents |
| **Technology switching** | Different prompts for each stack | Skills adapt agents to any technology |

## Table of Contents

- [Quick Start](#quick-start)
- [Key Features](#key-features)
- [Installation](#installation)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [Architecture Overview](#architecture-overview)
- [Reference](#reference)
- [License](#license)

## Quick Start

```bash
# 1. Clone to ~/.claude/
git clone https://github.com/your-repo/claude-orchestration.git ~/.claude

# 2. Create CLAUDE.md for project-specific context
# Add business rules, constraints, test commands, architecture decisions

# 3. Start Claude Code
cd /path/to/your/project
claude
```

That's it! Use `/dev-workflow` when you need the full orchestration system.

## Key Features

| Feature | Description |
|---------|-------------|
| **On-Demand Workflow** | Invoke via `/dev-workflow` command - not always-on |
| **Team Orchestration** | TeamCreate-based parallel execution with task dependencies |
| **Skill-Based Adaptation** | Same agents work with PHP, TypeScript, React, etc. via loadable skills |
| **Quality Gates** | `type: agent` hooks verify deliverables against actual codebase |
| **Acceptance Criteria Bridge** | GC persists criteria via agent memory; DE hook verifies no drift |
| **Project Rules as Config** | Define constraints in CLAUDE.md, enforced automatically |
| **Multi-Project Support** | One system, multiple projects with different tech stacks |

## Installation

### Prerequisites

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) - Anthropic's CLI tool

### Setup

```bash
# Clone this repository to ~/.claude/
git clone https://github.com/your-repo/claude-orchestration.git ~/.claude

# Verify installation
ls ~/.claude/agents/    # Should show agent definitions
ls ~/.claude/skills/    # Should show skill definitions

# Inject orchestration hooks into a project
~/.claude/scripts/inject-settings.sh /path/to/your/project
```

## Getting Started

### 1. Configure your project

Create a **`CLAUDE.md`** in your project root with:
- Business rules and constraints
- Test commands and execution instructions
- Architecture decisions
- Prohibited patterns with explanations

### 2. Start Claude Code

```bash
cd /path/to/project
claude
```

By default, Claude Code operates in direct execution mode. For complex tasks, use:

```
/dev-workflow
Implement user authentication with JWT tokens.

Requirements:
- Login/logout endpoints
- Token refresh mechanism
- Session management
```

The `/dev-workflow` command:
1. Analyzes requirements and defines acceptance criteria
2. Evaluates task scale and decomposes if needed
3. Creates a team with task dependencies for execution
4. Enforces quality gates before completion

## Configuration

Project-specific configuration is defined in your project's `CLAUDE.md`, which Claude Code natively reads at startup.

### What to Put in CLAUDE.md

| Information | Example |
|-------------|---------|
| Architecture constraints | "Controller must not contain business logic." |
| Testing rules | Test commands, prohibited patterns |
| Coding standards | Framework-specific conventions |
| Git policies | Commit format, push policy |

### Example CLAUDE.md

```markdown
## Architecture
- Controller must not contain business logic - delegate to Service or Model.
- No circular dependencies between Models.

## Testing
- Test command: `docker compose run --rm web vendor/bin/phpunit`
- Do not mock production code. Only mock external dependencies.

## Git
- Use conventional commit format
- Do not push without explicit request
```

Agent-skill bindings are declared in agent definition frontmatter (`skills:` field), not in project configuration.

### Inject Orchestration Hooks

Use the provided script to add or merge orchestration hooks into a project:

```bash
# Creates .claude/settings.json if absent, merges if present
~/.claude/scripts/inject-settings.sh /path/to/your/project
```

This injects `SubagentStart` (session-scoped acceptance criteria persistence) and `SubagentStop` (`type: agent` hooks for codebase-aware verification) into the project.

## Architecture Overview

The orchestration system is invoked via the `/dev-workflow` command. The main agent follows the command instructions to coordinate the workflow below.

```mermaid
flowchart TD
    subgraph Analysis["🔍 Analysis Phase"]
        A[User Request] --> B["/dev-workflow"]
        B --> G[goal-clarifier]
        G --> H{Needs<br/>Clarification?}
        H -->|Yes| I[AskUserQuestion]
        I --> G
        H -->|No| J[task-scale-evaluator]
    end

    subgraph Execution["⚙️ Execution Phase"]
        J -->|trivial| D[Direct Task<br/>code-developer]
        J -->|non-trivial| TR[task-router]
        TR --> TC[TeamCreate]
        TC --> TK[TaskCreate with deps]
        TK --> DYN["Dynamic Teammates<br/>(per task-router allocation)"]
        DYN --> O{Tests Pass?}
        O -->|No| P[test-failure-debugger]
        P --> DYN
    end

    subgraph Evaluation["✅ Evaluation Phase"]
        O -->|Yes| R[deliverable-evaluator]
        DYN --> R
        R --> S{Criteria<br/>Met?}
        S -->|No| FIX[Create fix tasks]
        FIX --> DYN
    end

    subgraph Cleanup["📋 Cleanup Phase"]
        S -->|Yes| TD[TeamDelete]
        D --> U[Complete]
        TD --> U
    end

    style Analysis fill:#fff8e1,stroke:#f9a825
    style Execution fill:#e8f5e9,stroke:#388e3c
    style Evaluation fill:#fce4ec,stroke:#c2185b
    style Cleanup fill:#f3e5f5,stroke:#7b1fa2
```

**Data Flow**: `task` object (with `acceptance_criteria`, per-subtask `agent` and `skills`) flows from GC → TSE → task-router → TeamCreate tasks → DE.

### How It Works

When you invoke `/dev-workflow`:

1. **Analysis**: `goal-clarifier` defines `task` with `acceptance_criteria`, then `task-scale-evaluator` classifies scale and decomposes into subtasks
2. **Execution**: For non-trivial tasks, `task-router` assigns agents and skills to each subtask and plans teammate allocation, including multi-instance teammates for large parallel workloads. Then creates a team via `TeamCreate` and spawns teammates per the routing plan
3. **Quality**: `quality-reviewer` checks code, `deliverable-evaluator` verifies `acceptance_criteria`
4. **Cleanup**: On PASS, teammates are shut down and team is deleted. On FAIL, fix tasks are created and the cycle repeats

**Trivial tasks** skip team creation and use direct `Task(code-developer)` delegation.

**Without `/dev-workflow`**: Claude Code operates in direct execution mode with full tool access.

### Key Agents

| Agent | What It Does |
|-------|--------------|
| quick-classifier | Decides if request is simple or complex |
| goal-clarifier | Defines `task` object with `acceptance_criteria`; persists to agent memory |
| code-developer | Writes code following loaded skills (isolated in worktree) |
| test-executor | Runs tests and reports results |
| quality-reviewer | Reviews code for quality and security |
| deliverable-evaluator | Evaluates against `acceptance_criteria`; `type: agent` hook verifies against GC's original |

## Reference

<details>
<summary><strong>Agent Reference (13 agents)</strong></summary>

| Agent | Responsibility | Action |
|-------|----------------|--------|
| quick-classifier | Request classification | Direct execution eligibility |
| goal-clarifier | Requirement analysis | Acceptance criteria definition |
| task-scale-evaluator | Complexity assessment | Scale classification, decomposition |
| task-router | Agent routing | Assign agents/skills, plan teammate allocation |
| design-architect | Architecture design | Technical design and patterns |
| code-developer | Code implementation | Write code following skills |
| test-developer | Test implementation | Write test code |
| test-strategist | Test planning | Test strategy and case design |
| test-executor | Test execution | Run tests and determine pass/fail |
| test-failure-debugger | Failure analysis | Root cause investigation |
| quality-reviewer | Quality review | Code quality and security check |
| deliverable-evaluator | Acceptance verification | Match against criteria |
| doc-updater | Documentation | Update docs and READMEs |

</details>

<details>
<summary><strong>Skill Reference (43 skills)</strong></summary>

### Generic Skills (17)

| Skill | Description |
|-------|-------------|
| acceptance-criteria | Acceptance criteria patterns |
| code-reviewer | Universal code review patterns |
| completion-evaluator | Task completion verification |
| delegation-router | Agent delegation patterns |
| deliverable-validator | Deliverable validation rules |
| design-patterns | SOLID, DRY, KISS patterns |
| evaluation-criteria | Final evaluation standards |
| failure-analysis | Test failure classification and root cause patterns |
| git-operator | Git operation patterns |
| requirement-analyzer | Requirement analysis patterns |
| task-scaler | Task complexity evaluation |
| test-execution | Test execution strategy and result reporting |
| test-patterns | Test code implementation patterns |
| sequential-test-execution | Sequential test execution strategy |
| csv-handler | CSV file read/write operations |
| workflow-patterns | Workflow coordination patterns |

### PHP Skills (3)

| Skill | Description |
|-------|-------------|
| coding-standards | PSR-12 and PHP best practices |
| security-patterns | OWASP, input validation |
| testing-standards | PHPUnit best practices |

### PHP-CakePHP Skills (12)

| Skill | Description |
|-------|-------------|
| code-implementer | CakePHP MVC patterns |
| code-reviewer | CakePHP code review |
| database-designer | Database schema design |
| fixture-generator | Test fixture generation |
| functional-designer | Functional specification |
| migration-checker | Migration validation |
| multi-tenant-db-handler | Multi-tenant patterns |
| refactoring-advisor | Refactoring recommendations |
| requirement-analyzer | CakePHP requirements |
| test-case-designer | Test case design |
| test-validator | Test quality validation |
| controller-early-return | Controller early return patterns |

### TypeScript Skills (10)

| Skill | Description |
|-------|-------------|
| typescript/coding-standards | TypeScript best practices |
| typescript-react/* | React patterns (5 skills) |
| typescript-nextjs/* | Next.js patterns (3 skills) |
| typescript-react-query/patterns | TanStack Query patterns |
| typescript-zustand/patterns | Zustand state patterns |
| typescript-react/structural-integrity | React structural integrity patterns |

</details>

<details>
<summary><strong>Hook Usage Matrix (Advanced)</strong></summary>

### Settings.json Hooks (project-level)

| Event | Hook Type | Purpose |
|-------|-----------|---------|
| SubagentStart (goal-clarifier) | `type: command` | Inject session_id for acceptance criteria persistence |
| SubagentStop (goal-clarifier) | `type: agent` | Verify criteria quality against codebase |
| SubagentStop (task-scale-evaluator) | `type: agent` | Verify scale analysis accuracy |
| SubagentStop (code-developer) | `type: agent` | Verify implementation against codebase |
| SubagentStop (test-executor) | `type: agent` | Verify test results against actual output |
| SubagentStop (quality-reviewer) | `type: agent` | Verify review findings against actual code |
| SubagentStop (deliverable-evaluator) | `type: agent` | Verify verdict against GC's original criteria |

### Agent Stop Hooks (frontmatter)

| Agent | Stop Hook |
|-------|:---------:|
| goal-clarifier | ✅️ |
| task-scale-evaluator | ✅️ |
| code-developer | ✅️ |
| test-executor | ✅️ |
| quality-reviewer | ✅️ |
| deliverable-evaluator | ✅️ |

### Skill Hooks

| Skill | PostToolUse | Purpose |
|-------|:-----------:|---------|
| php/coding-standards | ✅️ | PHP syntax check (`php -l`) |
| typescript/coding-standards | ✅️ | ESLint check |

**Architecture Principle:**
- **`type: agent` hooks**: Spawn verification sub-agents with Read/Grep/Glob/Bash access to inspect actual codebase state
- **Skills**: Provide patterns and conventions; project-specific rules come from CLAUDE.md
- **GC-DE Bridge**: SubagentStart injects session_id → GC persists criteria → DE hook reads and verifies no drift

</details>

<details>
<summary><strong>Skill Usage Matrix (Advanced)</strong></summary>

| Agent | Uses Skills |
|-------|-------------|
| goal-clarifier | requirement-analyzer, acceptance-criteria |
| task-scale-evaluator | task-scaler |
| task-router | delegation-router |
| design-architect | design-patterns |
| code-developer | design-patterns |
| test-developer | test-patterns |
| test-executor | test-execution |
| test-failure-debugger | failure-analysis |
| quality-reviewer | code-reviewer |
| deliverable-evaluator | completion-evaluator, evaluation-criteria, deliverable-validator |

Language/Framework skills (e.g., `php-cakephp/*`) are bound to agents via the `skills:` frontmatter field in agent definitions.

</details>

## License

MIT License - See [LICENSE](LICENSE) file for details.

---

**Version**: 4.2.0
**Last Updated**: 2026-03-18
