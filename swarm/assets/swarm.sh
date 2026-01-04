#!/bin/bash
# Swarm runner - executes headless claude agents in a loop until completion
# Usage: ./swarm.sh PLAN_FILE.md

set -e

PLAN_FILE="$1"

if [ -z "$PLAN_FILE" ]; then
  echo "Usage: ./swarm.sh PLAN_FILE.md"
  exit 1
fi

if [ ! -f "$PLAN_FILE" ]; then
  echo "Error: Plan file not found: $PLAN_FILE"
  exit 1
fi

PLAN_NAME=$(basename "$PLAN_FILE" .md | tr '[:upper:]' '[:lower:]' | tr ' ' '-')
DONE_FILE=".context/.done-$PLAN_NAME"
MAX_ITERATIONS=${MAX_ITERATIONS:-20}
N=1

mkdir -p .context

echo "Starting swarm for: $PLAN_FILE"
echo "Done file: $DONE_FILE"
echo "Max iterations: $MAX_ITERATIONS"
echo ""

while [ ! -f "$DONE_FILE" ] && [ $N -le $MAX_ITERATIONS ]; do
  echo "════════════════════════════════════════"
  echo "  Iteration $N"
  echo "════════════════════════════════════════"

  claude -p "This is iteration $N of the swarm workflow.

Work on the plan at $PLAN_FILE:
1. Read the plan file to understand the goal and current state
2. Check Phase 0 (pre-flight) — if work is already done, skip to Gatekeeper
3. Based on iteration $N:
   - If $((N % 5)) == 0: Adopt Reviewer role (fresh eyes on progress)
   - If all phases complete: Adopt Gatekeeper role
   - Otherwise: Adopt Worker role
4. Execute next uncompleted steps
5. Update checkboxes as you complete them
6. Append your log entry with iteration number, role, and progress
7. If Gatekeeper and GO decision: create done file immediately

Plan file: $(pwd)/$PLAN_FILE
Done file: $DONE_FILE

IMPORTANT: If you are the Gatekeeper and decide GO, you MUST create the done file:
touch $DONE_FILE"

  if [ -f "$DONE_FILE" ]; then
    echo ""
    echo "✓ Done file created during iteration $N"
    break
  fi

  N=$((N + 1))
  sleep 2
done

echo ""
echo "════════════════════════════════════════"
if [ -f "$DONE_FILE" ]; then
  echo "✓ Swarm completed after $((N)) iterations"
  echo "  Check the Log section in $PLAN_FILE for details"
else
  echo "✗ Max iterations ($MAX_ITERATIONS) reached without completion"
  echo "  Check the Log section in $PLAN_FILE to see what's blocking"
fi
echo "════════════════════════════════════════"
