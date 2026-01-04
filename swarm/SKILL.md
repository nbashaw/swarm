---
name: swarm
description: "Autonomous multi-agent workflow system for complex coding tasks. Use when the user requests non-trivial changes that would benefit from autonomous execution with built-in review gates. Ideal for refactoring modules, adding major features, migrating codebases, adding comprehensive test coverage, or any multi-step development task that can run autonomously. NOT for simple fixes, typos, or single-file changes."
---

# Swarm: Autonomous Multi-Agent Workflows

Execute complex coding tasks autonomously using multiple agents working from a coordinated plan.

## How It Works

1. **Interview** — Gather requirements and context from user
2. **Plan** — Create structured markdown plan with checkboxes and review gates
3. **Execute** — Spawn autonomous agents to work on the plan
4. **Complete** — Agents signal completion with `.done` files

## Workflow

### Step 1: Interview the User

When this skill is invoked, gather the information needed to create an effective plan:

**Required information:**
- **Goal**: What does "done" look like? (Be specific and measurable)
- **Context**: What files/directories are involved? Key constraints?
- **Test strategy**: What commands verify success? (e.g., `npm test`, `pytest`)
- **Plan location**: Where should the plan file be created?

**Interview questions:**

```
I'll help you set up an autonomous workflow for this task.

To create an effective plan, I need to understand:

1. What's the specific goal? What does "done" look like?
2. What files or directories are involved?
3. What tests or verification commands should agents run?
4. Where should I create the plan file? (e.g., PLAN.md, AUTH_REFACTOR.md)
```

Ask follow-up questions as needed to clarify scope, constraints, or success criteria.

### Step 2: Create the Plan

Use the template at `assets/PLAN_TEMPLATE.md` as a starting point. Customize it based on the user's requirements.

**Plan structure:**
- `## Goal` — One sentence defining completion criteria
- `## Context` — Codebase structure, key files, constraints
- `## Plan` — Phases with checkboxes for each step
- `## Agent Roles` — Review gates (Reviewer, Simplifier, Tester, Gatekeeper)
- `## Rules` — Behavioral constraints for agents
- `## Log` — Communication space for agents across iterations

**Critical components:**

1. **Checkboxes** — Every step must be checkable. Avoid prose.

2. **Review Gates** — Force perspective shifts at intervals:
   - **Reviewer (every 5th iteration)**: Fresh eyes on progress vs goal
   - **Simplifier (before final phase)**: Identify overengineering
   - **Tester (before final phase)**: Write and run tests
   - **Gatekeeper (before .done)**: Mandatory checklist before completion

3. **Gatekeeper Checklist** — Must include:
   - Commands to run with output (`npm test`, `git diff --stat`)
   - Explicit yes/no questions with evidence
   - GO/NO-GO decision with reasoning

4. **Log Section** — Agents append work here. Format:
   ```markdown
   ### Iteration N — YYYY-MM-DD HH:MM
   **Role:** [Worker / Reviewer / Simplifier / Tester / Gatekeeper]
   **What I did:** ...
   **Current state:** ...
   **Next agent should:** ...
   ```

**Write the plan file:**

```markdown
I've created the plan at [FILENAME]. Here's the structure:
- [Summarize the phases]
- [Note key review gates]
- [Highlight gatekeeper checklist]

The agents will work through this autonomously. Ready to start?
```

### Step 3: Execute with Autonomous Agents

Once the plan is written and user approves, spawn agents using headless Claude Code.

**Execution mechanism:** This skill spawns headless `claude` processes in a loop. Each iteration runs `claude -p "prompt"` with the iteration number and plan file path. The plan file serves as shared state between iterations. Agents signal completion by creating a `.done` file.

**Spawning agents:**

Run agents in a loop until `.done` file is created:

```bash
#!/bin/bash
PLAN_FILE="$1"
DONE_FILE=".context/.done-$(basename "$PLAN_FILE" .md)"
MAX_ITERATIONS=20
N=1

while [ ! -f "$DONE_FILE" ] && [ $N -le $MAX_ITERATIONS ]; do
  echo "=== Iteration $N ==="

  claude -p "This is iteration $N of the swarm workflow.

Work on the plan at $PLAN_FILE:
1. Read the plan file to understand the goal and current state
2. Check Phase 0 (pre-flight) — if work is already done, skip to Gatekeeper
3. Based on iteration $N:
   - If $N % 5 == 0: Adopt Reviewer role (fresh eyes on progress)
   - If all phases complete: Adopt Gatekeeper role
   - Otherwise: Adopt Worker role
4. Execute next uncompleted steps
5. Update checkboxes as you complete them
6. Append your log entry with iteration number, role, and progress
7. If Gatekeeper and GO decision: create done file at $DONE_FILE

Plan file: $(pwd)/$PLAN_FILE
Done file: $DONE_FILE"

  N=$((N + 1))
  sleep 2
done

if [ -f "$DONE_FILE" ]; then
  echo "✓ Swarm completed after $((N - 1)) iterations"
else
  echo "✗ Max iterations reached without completion"
fi
```

**Key points:**
- Pass iteration number directly in the prompt (agents don't have to count log entries)
- Reference plan file by path, not stdin
- Loop exits when `.done` file appears
- Max iterations prevent runaway loops

**Parallel agents** (for independent phases):

Run multiple instances targeting different phases:
```bash
claude -p "Work on Phase 1 of $PLAN_FILE. Create .done-phase1 when complete." &
claude -p "Work on Phase 2 of $PLAN_FILE. Create .done-phase2 when complete." &
wait
```

**During execution:**

Tell the user:
```
Agents are now working autonomously on the plan. This may take several
iterations. The plan file at [FILENAME] will be updated with progress
in the Log section.

The agents will:
- Execute steps and check them off
- Log progress after each iteration
- Adopt review roles at appropriate intervals
- Complete the Gatekeeper checklist before finishing
- Create .done when all criteria are met
```

### Step 4: Monitor and Report Completion

**While agents work:**
- Monitor the plan file's Log section for progress
- Watch for `.done` file creation
- If agents get stuck (same step for 3+ iterations), intervene

**When .done is created:**

1. Read the final Log entry to verify Gatekeeper checklist was completed
2. Read the .done file content if present
3. Report to user:

```
The autonomous workflow has completed!

Summary:
- [Number] iterations executed
- [Number] phases completed
- Gatekeeper verification: [Passed/Issues]

Final checks from agents:
- Tests: [status]
- Coverage: [number if applicable]
- Changes: [git diff summary]

The code is ready for your review. Check [FILENAME] for the full execution log.
```

**If agents signal NO-GO:**

```
The agents have identified issues preventing completion:
[List issues from Gatekeeper log]

Would you like me to:
1. Spawn another agent to address these issues
2. Review the code manually and fix specific problems
3. Adjust the plan and restart
```

## Plan Quality Guidelines

### Good Plans Have:

✅ **Specific goal**: "Convert auth/ to async/await, tests pass, >80% coverage"
❌ **Vague goal**: "Improve the auth system"

✅ **Discrete checkboxes**: "- [ ] Convert tokens.js to async/await"
❌ **Prose paragraphs**: "The agent should convert files to async/await..."

✅ **Mandatory review gates**: Reviewer every 5th iteration, Gatekeeper before .done
❌ **No review**: Just implementation steps, agents tunnel-vision

✅ **Explicit Gatekeeper checks**: "Run `npm test` and paste output"
❌ **Fuzzy completion**: "When it works, mark it done"

✅ **Log section**: Agents append progress, communicate across iterations
❌ **No log**: Agents have no memory, repeat work

### Example Plan

See `assets/PLAN_TEMPLATE.md` for a complete template.

## When to Use This Skill

**Use for:**
- Refactoring modules or subsystems
- Adding authentication/authorization
- Migrating from X to Y (callbacks→async, REST→GraphQL)
- Adding comprehensive test coverage
- Multi-file feature implementations
- Codebase modernization tasks

**Don't use for:**
- Single-file changes
- Typo fixes
- Simple CRUD additions
- Exploratory "understand the codebase" tasks
- Tasks that need frequent user input

## Tips

**Start with clear goals.** The more specific the Goal section, the better agents can self-correct.

**Trust the review gates.** They prevent tunnel vision. Don't skip them to save iterations.

**Gatekeeper is critical.** Agents are optimistic and will complete early. Gatekeeper forces verification.

**Watch the Log.** If agents repeat the same work 3+ times, the plan needs clarification.

**Git commits as checkpoints.** Add to Rules: "Commit after each phase." Creates restore points.

## Resources

### assets/PLAN_TEMPLATE.md
Template for creating autonomous workflow plans. Copy and customize based on user requirements.

### assets/swarm.sh
Bash script that runs the iteration loop. Usage:
```bash
./swarm.sh PLAN_FILE.md
```
Set `MAX_ITERATIONS` env var to override default (20).
