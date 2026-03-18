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

Wait for the result. TSE returns: `task_scale`, `subtasks` (decomposition only, no agent assignments), `parallel_groups`.

### Step 2.5: Route subtasks to agents

For non-trivial tasks, call the Task tool:

```yaml
Task:
  subagent_type: task-router
  description: "Route subtasks to agents"
  prompt: |
    Route the following subtasks to appropriate agents and plan teammate allocation.

    ## TSE Output
    [INSERT the complete evaluation output from task-scale-evaluator]
```

Wait for the result. task-router returns: subtasks with agent/skills assignments + teammates list.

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

For each subtask from TSE output, create a TaskCreate with:
- subject derived from subtask description
- description including the subtask details + relevant acceptance criteria

Set up dependencies using TaskUpdate(addBlockedBy) based on TSE's subtask dependencies.

```yaml
# For each subtask in evaluation.subtasks:
TaskCreate:
  subject: "[subtask.description]"
  description: "[full context + acceptance criteria relevant to this subtask]"
  # Then: TaskUpdate(taskId, addBlockedBy: [mapped dependency task IDs])
```

Then spawn teammates as specified by task-router's teammates list.
For each entry in routing.teammates, spawn one Task:

```yaml
Task:
  subagent_type: "<teammate.agent>"
  team_name: "dev-workflow"
  name: "<teammate.name>"
  description: "<role description>"
  prompt: "You are assigned subtasks [teammate.subtask_ids]. Check TaskList for your assigned tasks and implement them."
```

Spawn all teammates in a single response for parallelism.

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
