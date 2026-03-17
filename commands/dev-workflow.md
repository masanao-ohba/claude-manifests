---
description: Team-based development workflow with quality gates
argument-hint: "[detailed requirements, multi-line]"
---

# Development Workflow

## MANDATORY CONSTRAINTS

1. **Do NOT use Edit, Write, or Bash tools directly.** All implementation work MUST be delegated to sub-agents via the Task tool. The main agent's role is orchestration only: analyze, delegate, monitor, evaluate.

2. **ALWAYS call TeamCreate after TSE completes.** Regardless of task_scale, create a team before any implementation. This is non-negotiable. Do NOT spawn parallel Task calls without a team.

## User Request

$ARGUMENTS

---

## Phase 1: Analysis

Execute these two steps sequentially. Do NOT skip to implementation.

### Step 1: Define acceptance criteria

Call the Task tool with these exact parameters:

```yaml
Task:
  subagent_type: goal-clarifier
  description: "Define acceptance criteria"
  prompt: |
    Analyze the following request and produce a task object with acceptance_criteria.

    $ARGUMENTS
```

Wait for the result. If goal-clarifier returns `status: needs_clarification`:
1. Call AskUserQuestion with the provided questions
2. Call goal-clarifier again with the user's answers appended

### Step 2: Evaluate scale and decompose

Call the Task tool:

```yaml
Task:
  subagent_type: task-scale-evaluator
  description: "Evaluate task scale"
  prompt: |
    Evaluate the scale of this task and decompose if needed.

    ## Task Object
    [INSERT the complete task object returned by goal-clarifier]
```

Wait for the result. TSE returns: `task_scale`, `subtasks`, `parallel_groups`.

---

## Phase 2: Execution

### Step 3: Create team (MANDATORY — always execute this step)

After TSE completes, ALWAYS call TeamCreate. Do not skip this step regardless of task_scale.

```yaml
TeamCreate:
  team_name: "dev-workflow"
  description: "Development workflow for: [brief summary]"
```

### Step 4: Create tasks and spawn teammates

Read `task_scale` from TSE's output and follow the corresponding path:

#### IF task_scale == trivial

Create a single implementation task and delegate:

```yaml
TaskCreate:
  subject: "Implement: [description]"
  description: "[full task + acceptance criteria from goal-clarifier]"
```

```yaml
Task:
  subagent_type: code-developer
  team_name: "dev-workflow"
  name: "implementer"
  description: "Implement the task"
  prompt: "Check TaskList for assigned tasks and implement them."
```

After code-developer completes, proceed to Phase 3.

#### IF task_scale == small, medium, or large

Create tasks with dependencies:

```yaml
TaskCreate:
  subject: "Implement: [description]"
  description: "[full task + acceptance criteria]"

TaskCreate:
  subject: "Run tests"
  description: "Execute test suite and report results"
  # After creating, call: TaskUpdate(taskId, addBlockedBy: [implement task ID])

TaskCreate:
  subject: "Review code quality"
  description: "Review implemented changes for quality and security"
  # After creating, call: TaskUpdate(taskId, addBlockedBy: [implement task ID])

TaskCreate:
  subject: "Evaluate deliverables"
  description: "Evaluate against acceptance criteria"
  # After creating, call: TaskUpdate(taskId, addBlockedBy: [test task ID, review task ID])
```

For medium/large tasks with subtasks from TSE, create one TaskCreate per subtask. Derive `addBlockedBy` from `evaluation.subtasks[].dependencies` and `evaluation.parallel_groups`.

Spawn teammates in parallel (single response):

```yaml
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

#### Handle test failures

When tests fail:
1. Create a debug task via Task(test-failure-debugger)
2. Create a fix task assigned to code-developer with addBlockedBy on the debug task
3. Re-run test and review cycle
4. Continue to Phase 3 when all tasks complete

---

## Phase 3: Evaluation & Cleanup

### Evaluate deliverables

Call the Task tool:

```yaml
Task:
  subagent_type: deliverable-evaluator
  description: "Evaluate deliverables against acceptance criteria"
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

### IF DE returns FAIL

1. Create fix tasks based on DE recommendations
2. Assign to appropriate teammates
3. Re-run test and review cycle
4. Call DE again (max 3 iterations total)

### IF DE returns PASS

1. Shut down all teammates via SendMessage(to: each teammate, message: {type: "shutdown_request"})
2. Wait for shutdown confirmations
3. TeamDelete to clean up
4. Report results to user

---

## Design Architect (required for large, optional otherwise)

When TSE returns `task_scale: large`, call design-architect before implementation:

```yaml
Task:
  subagent_type: design-architect
  description: "Design architecture"
  prompt: |
    Create architecture specification for:
    [INSERT task description]
```

Include the architecture spec in the code-developer task prompt.
