---
description: Team-based development workflow with quality gates
argument-hint: "[detailed requirements, multi-line]"
---

# Development Workflow

## User Request

$ARGUMENTS

---

## Phase 1: Analysis (delegation mode)

### Step 1: Define acceptance criteria

```yaml
Task:
  subagent_type: goal-clarifier
  description: Define acceptance criteria
  prompt: |
    Analyze the following request and produce a task object with acceptance_criteria.

    $ARGUMENTS
```

If goal-clarifier returns `needs_clarification`:
- Use **AskUserQuestion** with the provided questions
- Call goal-clarifier again with the user's answers appended

### Step 2: Evaluate scale and decompose

```yaml
Task:
  subagent_type: task-scale-evaluator
  description: Evaluate task scale
  prompt: |
    Evaluate the scale of this task and decompose if needed.

    ## Task Object
    [INSERT task object from goal-clarifier]
```

TSE returns: `task_scale`, `subtasks`, `parallel_groups`.

---

## Phase 2: Execution

### Trivial tasks

Direct delegation — no team needed:

```yaml
Task:
  subagent_type: code-developer
  description: Implement trivial task
  prompt: |
    [INSERT task description and acceptance criteria]
```

### Small / Medium / Large tasks

Use team orchestration:

#### 1. Create team

```yaml
TeamCreate:
  team_name: "dev-workflow"
  description: "Development workflow for: [brief summary]"
```

#### 2. Create tasks with dependencies

```yaml
TaskCreate:
  subject: "Implement: [description]"
  description: "[full task + acceptance criteria]"
  # No blockedBy — starts immediately

TaskCreate:
  subject: "Run tests"
  description: "Execute test suite and report results"
  # addBlockedBy: [implement task ID]

TaskCreate:
  subject: "Review code quality"
  description: "Review implemented changes for quality and security"
  # addBlockedBy: [implement task ID]

TaskCreate:
  subject: "Evaluate deliverables"
  description: "Evaluate against acceptance criteria"
  # addBlockedBy: [test task ID, review task ID]
```

For medium/large tasks with subtasks from TSE, create one TaskCreate per subtask with appropriate `blockedBy` dependencies derived from `evaluation.subtasks[].dependencies` and `evaluation.parallel_groups`.

#### 3. Spawn teammates

```yaml
# Spawn in parallel
Task:
  subagent_type: code-developer
  team_name: "dev-workflow"
  name: "implementer"
  description: "Implement the feature"
  prompt: "Check TaskList for assigned tasks and implement them."

Task:
  subagent_type: test-executor
  team_name: "dev-workflow"
  name: "tester"
  description: "Run tests"
  prompt: "Check TaskList for assigned tasks and execute tests."

Task:
  subagent_type: quality-reviewer
  team_name: "dev-workflow"
  name: "reviewer"
  description: "Review code"
  prompt: "Check TaskList for assigned tasks and review code quality."
```

#### 4. Monitor and handle failures

- Watch for test failures via task status and teammate messages
- If tests fail: create a fix task (assigned to code-developer) with `blockedBy` on the debug analysis, then re-run tests
- Use `test-failure-debugger` via Task delegation if root cause analysis is needed

#### 5. Evaluate deliverables

When implementation, testing, and review tasks are all complete:

```yaml
Task:
  subagent_type: deliverable-evaluator
  description: Evaluate deliverables against acceptance criteria
  prompt: |
    Evaluate the implementation against acceptance criteria.

    ## Task Object
    [INSERT complete task object with acceptance_criteria]

    ## Implementation Summary
    [INSERT summary from code-developer]

    ## Test Results
    [INSERT results from test-executor]

    ## Quality Review
    [INSERT review from quality-reviewer]
```

---

## Phase 3: Evaluation & Cleanup

### If DE returns FAIL

1. Create fix tasks based on DE recommendations
2. Assign to appropriate teammates
3. Re-run test and review cycle
4. Call DE again (max 3 iterations)

### If DE returns PASS

1. Shut down teammates via SendMessage (type: shutdown_request)
2. TeamDelete to clean up
3. Report results to user

---

## Design Architect (optional)

For large tasks, call `design-architect` before implementation:

```yaml
Task:
  subagent_type: design-architect
  description: Design architecture
  prompt: |
    Create architecture specification for:
    [INSERT task description]
```

Include the architecture spec in the code-developer task prompt.
