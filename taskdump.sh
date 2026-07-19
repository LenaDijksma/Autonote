#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE BEFORE FIRST USE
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
#  AUTO-CREATE tasks.md IF MISSING
# ═════════════════════════════════════════════
if [[ ! -f "$TASKS_FILE" ]]; then
  TASKS_DIR="$(dirname "$TASKS_FILE")"
  if [[ ! -d "$TASKS_DIR" ]]; then
    error "Directory not found: $TASKS_DIR"
    exit 1
  fi
  cat > "$TASKS_FILE" <<EOF
---
title: Tasks
---

# ✦ Tasks

> Maintained by taskdump.

---

### ◈ Work

### ◈ School

### ◈ Homelab

### ◈ Life

EOF
  success "Created tasks.md at: $TASKS_FILE"
fi

# ═════════════════════════════════════════════
#  DATE / HEADER
# ═════════════════════════════════════════════
TIMESTAMP=$(date +"%Y-%m-%d %H:%M")
DATE_ONLY=$(date +"%Y-%m-%d")

echo ""
echo -e "  ${MAGENTA}${BOLD}✦ TaskDump${RESET}  ${DIM}$TIMESTAMP${RESET}"
echo -e "  ${DIM}────────────────────────────────────${RESET}"
echo ""

# ═════════════════════════════════════════════
#  SELECT TYPE
# ═════════════════════════════════════════════
echo -e "  ${CYAN}·${RESET}  Type:"
echo -e "      ${BOLD}1${RESET}  Work"
echo -e "      ${BOLD}2${RESET}  School"
echo -e "      ${BOLD}3${RESET}  Homelab"
echo -e "      ${BOLD}4${RESET}  Life"
echo ""
prompt "Choose (1/2/3/4):"; read -r TYPE_CHOICE

case "$TYPE_CHOICE" in
  1) TYPE="Work" ;;
  2) TYPE="School" ;;
  3) TYPE="Homelab" ;;
  4) TYPE="Life" ;;
  *) warn "Invalid choice, defaulting to Work."; TYPE="Work" ;;
esac

echo ""
info "Type: ${BOLD}$TYPE${RESET}  ·  Enter tasks one by one. Leave blank to finish."
echo ""

# ═════════════════════════════════════════════
#  COLLECT TASKS
# ═════════════════════════════════════════════
TASKS=()
TASK_NUM=1

while true; do
  prompt "Task $TASK_NUM:"; read -r TASK_INPUT
  [[ -z "$TASK_INPUT" ]] && break
  TASKS+=("$TASK_INPUT")
  ((TASK_NUM++))
done

if [[ ${#TASKS[@]} -eq 0 ]]; then
  warn "No tasks entered. Nothing saved."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  INSERT TASKS UNDER MATCHING SECTION
# ═════════════════════════════════════════════
SECTION_HEADING="### ◈ $TYPE"

if ! grep -qF "$SECTION_HEADING" "$TASKS_FILE"; then
  # Section doesn't exist — append it at the end
  {
    echo ""
    echo "$SECTION_HEADING"
    echo ""
    for TASK in "${TASKS[@]}"; do
      echo "- [ ] $TASK #$DATE_ONLY"
    done
    echo ""
  } >> "$TASKS_FILE"
else
  # Insert tasks on the line immediately after the section heading
  TASK_BLOCK=""
  for TASK in "${TASKS[@]}"; do
    TASK_BLOCK="${TASK_BLOCK}- [ ] $TASK #$DATE_ONLY\n"
  done

  # Use awk to insert after the matching heading line
  awk -v heading="$SECTION_HEADING" -v block="$TASK_BLOCK" '
    {
      print
      if ($0 == heading) {
        printf "%s", block
      }
    }
  ' "$TASKS_FILE" > "$TASKS_FILE.tmp" && mv "$TASKS_FILE.tmp" "$TASKS_FILE"
fi

# ═════════════════════════════════════════════
#  DONE
# ═════════════════════════════════════════════
TOTAL=${#TASKS[@]}

echo ""
echo -e "  ${DIM}────────────────────────────────────${RESET}"
success "${BOLD}$TOTAL${RESET} task$([ $TOTAL -ne 1 ] && echo 's') added under ${BOLD}$TYPE${RESET}."
echo -e "  ${MAGENTA}✦${RESET}  ${DIM}$TASKS_FILE${RESET}"
echo ""
