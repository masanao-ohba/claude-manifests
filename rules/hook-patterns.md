# Hook Patterns

Hooks enforce governance deterministically. **Hooks are the PRIMARY enforcement mechanism; agent prompts are the last resort.**

---

## Hook Events by Scope

### Agent/Skill `.md` files (type: command only)

| Event | Trigger | Use Case |
|-------|---------|----------|
| `PreToolUse` | Before tool execution | Validate operations, enforce constraints |
| `PostToolUse` | After tool execution | Log progress, update state |
| `Stop` | Before agent termination | Verify completion conditions |

### settings.json (type: command + prompt + agent)

| Event | Trigger | Use Case |
|-------|---------|----------|
| `SessionStart` | Session begins/resumes | Initialize context |
| `SessionEnd` | Session terminates | Cleanup |
| `UserPromptSubmit` | Before prompt processing | Transform/validate input |
| `SubagentStop` | Sub-agent finishes | Verify chain completion |
| `PreCompact` | Before context compaction | Save state |

---

## Hook Types

| Type | Where | Description |
|------|-------|-------------|
| `type: command` | Agent/Skill + settings.json | Shell script. Exit 0 = allow, exit 2 = block (stderr becomes feedback) |
| `type: prompt` | settings.json only | LLM evaluates. Returns `{"ok": true}` or `{"ok": false, "reason": "..."}` |
| `type: agent` | settings.json only | Sub-agent with tool access for complex verification |

---

## Hook Input

Hooks receive JSON on stdin with event-specific data.

| Variable | Available In | Description |
|----------|-------------|-------------|
| `TOOL_NAME` | PreToolUse, PostToolUse | Tool being called |
| `TOOL_INPUT` | PreToolUse, PostToolUse | Tool input (JSON) |
| `TOOL_OUTPUT` | PostToolUse | Tool output (JSON) |
| `CLAUDE_CONVERSATION` | All hooks | Full conversation context |

---

## Pattern: Delegation Guard

Restrict which sub-agents an agent can spawn:

```yaml
# In agent frontmatter
hooks:
  PreToolUse:
    - matcher: "Task"
      hooks:
        - type: command
          command: |
            ALLOWED="code-developer test-executor quality-reviewer"
            REQUESTED=$(echo "${TOOL_INPUT:-{}}" | jq -r '.subagent_type // empty')
            if ! echo "${ALLOWED}" | grep -qw "${REQUESTED}"; then
              echo "BLOCKED: Cannot call ${REQUESTED}" >&2
              exit 1
            fi
            exit 0
```

## Pattern: Completion Verification

Verify mandatory steps before accepting completion:

```json
{
  "hooks": {
    "SubagentStop": [{
      "hooks": [{
        "type": "prompt",
        "once": true,
        "prompt": "Verify the required steps were completed. If any was skipped, respond {\"ok\": false, \"reason\": \"...\"}. Otherwise {\"ok\": true}."
      }]
    }]
  }
}
```
