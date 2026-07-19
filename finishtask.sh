#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE
# ═════════════════════════════════════════════
TASKS_FILE="$HOME/Documents/obsidian/Main/004-projects/tasks/tasks.md"

# ═════════════════════════════════════════════
#  COLORS
# ═════════════════════════════════════════════
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

info()    { echo -e "  ${CYAN}→${RESET}  $1"; }
success() { echo -e "  ${GREEN}✦${RESET}  $1"; }
warn()    { echo -e "  ${YELLOW}◈${RESET}  $1"; }
error()   { echo -e "  ${RED}✗${RESET}  $1"; }
prompt()  { echo -ne "  ${CYAN}·${RESET}  $1 "; }

# ═════════════════════════════════════════════
#  CHECKS
# ═════════════════════════════════════════════
if [[ ! -f "$TASKS_FILE" ]]; then
  error "tasks.md not found at: $TASKS_FILE"
  exit 1
fi

# ═════════════════════════════════════════════
#  HEADER
# ═════════════════════════════════════════════
TIMESTAMP=$(date +"%Y-%m-%d %H:%M")
DATE_ONLY=$(date +"%Y-%m-%d")

echo ""
echo -e "  ${MAGENTA}${BOLD}✦ FinishTask${RESET}  ${DIM}$TIMESTAMP${RESET}"
echo -e "  ${DIM}────────────────────────────────────${RESET}"
echo ""

# ═════════════════════════════════════════════
#  COLLECT OPEN TASKS
# ═════════════════════════════════════════════
OPEN_TASKS=()
OPEN_LINES=()
LINE_NUM=0

while IFS= read -r LINE; do
  ((LINE_NUM++))
  if [[ "$LINE" =~ ^-\ \[\ \] ]]; then
    OPEN_TASKS+=("$LINE_NUM:$LINE")
  fi
done < "$TASKS_FILE"

if [[ ${#OPEN_TASKS[@]} -eq 0 ]]; then
  warn "No open tasks found in tasks.md."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  DISPLAY NUMBERED LIST
# ═════════════════════════════════════════════
info "Open tasks:"
echo ""

for i in "${!OPEN_TASKS[@]}"; do
  ENTRY="${OPEN_TASKS[$i]}"
  TASK_TEXT="${ENTRY#*:- [ ] }"
  echo -e "  ${BOLD}$((i+1))${RESET}  $TASK_TEXT"
done

echo ""
info "Enter numbers to mark done (e.g. ${BOLD}1 3${RESET}), or ${BOLD}a${RESET} for all, or ${BOLD}q${RESET} to quit:"
prompt "Choice:"; read -r CHOICE

if [[ "$CHOICE" == "q" || -z "$CHOICE" ]]; then
  warn "Aborted. Nothing changed."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  RESOLVE SELECTION
# ═════════════════════════════════════════════
SELECTED_INDICES=()

if [[ "$CHOICE" == "a" ]]; then
  for i in "${!OPEN_TASKS[@]}"; do
    SELECTED_INDICES+=($i)
  done
else
  for NUM in $CHOICE; do
    IDX=$((NUM-1))
    if [[ $IDX -ge 0 && $IDX -lt ${#OPEN_TASKS[@]} ]]; then
      SELECTED_INDICES+=($IDX)
    else
      warn "Skipping invalid number: $NUM"
    fi
  done
fi

if [[ ${#SELECTED_INDICES[@]} -eq 0 ]]; then
  warn "No valid tasks selected. Nothing changed."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  MARK TASKS AS DONE IN FILE
# ═════════════════════════════════════════════
# Build a list of file line numbers to update
declare -A LINE_MAP
for IDX in "${SELECTED_INDICES[@]}"; do
  ENTRY="${OPEN_TASKS[$IDX]}"
  FILE_LINE="${ENTRY%%:*}"
  LINE_MAP[$FILE_LINE]=1
done

TEMP_FILE="$(mktemp)"
CURRENT_LINE=0
MARKED=0

while IFS= read -r LINE; do
  ((CURRENT_LINE++))
  if [[ -n "${LINE_MAP[$CURRENT_LINE]}" ]]; then
    # Replace [ ] with [x] and append finished date
    UPDATED=$(echo "$LINE" | sed 's/- \[ \]/- [x]/')
    # Remove existing creation date tag if present, append finished date
    UPDATED=$(echo "$UPDATED" | sed 's/ #[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}//')
    UPDATED="$UPDATED #finished:$DATE_ONLY"
    echo "$UPDATED" >> "$TEMP_FILE"
    ((MARKED++))
  else
    echo "$LINE" >> "$TEMP_FILE"
  fi
done < "$TASKS_FILE"

mv "$TEMP_FILE" "$TASKS_FILE"

# ═════════════════════════════════════════════
#  REPORT
# ═════════════════════════════════════════════
echo ""
echo -e "  ${DIM}────────────────────────────────────${RESET}"

for IDX in "${SELECTED_INDICES[@]}"; do
  ENTRY="${OPEN_TASKS[$IDX]}"
  TASK_TEXT="${ENTRY#*:- [ ] }"
  # Strip old date tag for display
  DISPLAY=$(echo "$TASK_TEXT" | sed 's/ #[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}//')
  success "${DIM}$DISPLAY${RESET} ${GREEN}→ done${RESET}"
done

echo ""
success "${BOLD}$MARKED${RESET} task$([ $MARKED -ne 1 ] && echo 's') marked as finished."
echo ""
