#!/bin/bash
# Stop hook for task-scale-evaluator: Ensure complete analysis is returned

cat << 'EOF'
┌─────────────────────────────────────────────────────────────────┐
│  TASK-SCALE-EVALUATOR COMPLETION CHECK                          │
├─────────────────────────────────────────────────────────────────┤
│  You have completed the scale evaluation.                       │
│                                                                 │
│  Verify your output includes:                                   │
│  - task_scale classification                                    │
│  - complexity_score                                             │
│  - subtasks with dependencies (for medium/large)                │
│  - parallel_groups (if applicable)                              │
│  - The ENTIRE task object from goal-clarifier (unchanged)       │
│                                                                 │
│  Return your structured analysis to the caller.                 │
└─────────────────────────────────────────────────────────────────┘
EOF

exit 0
