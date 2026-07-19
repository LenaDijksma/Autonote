#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE
# ═════════════════════════════════════════════
TASKS_FILE="$HOME/Documents/obsidian/Main/004-projects/tasks/tasks.md"
FINISHED_FILE="$HOME/Documents/obsidian/Main/004-projects/tasks/finished.md"
DAYS_OLD=7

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

# ═════════════════════════════════════════════
#  CHECKS
# ═════════════════════════════════════════════
if [[ ! -f "$TASKS_FILE" ]]; then
  error "tasks.md not found at: $TASKS_FILE"
  exit 1
fi

# ── Auto-create finished.md if missing ───────
if [[ ! -f "$FINISHED_FILE" ]]; then
  cat > "$FINISHED_FILE" <<EOF
---
title: Finished Tasks
---

# ✦ Finished Tasks

> Completed tasks archived by taskclean.

---

EOF
  success "Created finished.md at: $FINISHED_FILE"
fi

# ═════════════════════════════════════════════
#  HEADER
# ═════════════════════════════════════════════
TIMESTAMP=$(date +"%Y-%m-%d %H:%M")
CUTOFF=$(date -d "$DAYS_OLD days ago" +"%Y-%m-%d")

echo ""
echo -e "  ${MAGENTA}${BOLD}✦ TaskClean${RESET}  ${DIM}$TIMESTAMP${RESET}"
echo -e "  ${DIM}────────────────────────────────────${RESET}"
echo ""
info "Scanning for tasks finished ${BOLD}$DAYS_OLD+ days ago${RESET} (before $CUTOFF)..."
echo ""

# ═════════════════════════════════════════════
#  SCAN AND SPLIT
#  Looks for: - [x] task text #finished:YYYY-MM-DD
# ═════════════════════════════════════════════
MOVED=0
KEPT=()
ARCHIVE=()

while IFS= read -r LINE; do
  if [[ "$LINE" =~ ^-\ \[x\].*#finished:([0-9]{4}-[0-9]{2}-[0-9]{2}) ]]; then
    FINISH_DATE="${BASH_REMATCH[1]}"
    if [[ "$FINISH_DATE" < "$CUTOFF" ]]; then
      ARCHIVE+=("$LINE")
      ((MOVED++))
    else
      KEPT+=("$LINE")
    fi
  else
    KEPT+=("$LINE")
  fi
done < "$TASKS_FILE"

# ═════════════════════════════════════════════
#  NOTHING TO CLEAN
# ═════════════════════════════════════════════
if [[ $MOVED -eq 0 ]]; then
  warn "No tasks finished $DAYS_OLD+ days ago found."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  PREVIEW
# ═════════════════════════════════════════════
info "Found ${BOLD}$MOVED${RESET} task$([ $MOVED -ne 1 ] && echo 's') to archive:"
echo ""
for T in "${ARCHIVE[@]}"; do
  echo -e "  ${DIM}$T${RESET}"
done
echo ""
echo -ne "  ${CYAN}·${RESET}  Move these to finished.md? (y/N) "
read -r CONFIRM
[[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && warn "Aborted. Nothing changed." && echo "" && exit 0

# ═════════════════════════════════════════════
#  WRITE UPDATED tasks.md
# ═════════════════════════════════════════════
printf '%s\n' "${KEPT[@]}" > "$TASKS_FILE"

# ═════════════════════════════════════════════
#  APPEND TO finished.md
# ═════════════════════════════════════════════
{
  echo ""
  echo "### ◈ Archived $(date +"%Y-%m-%d")"
  echo ""
  for T in "${ARCHIVE[@]}"; do
    echo "$T"
  done
  echo ""
} >> "$FINISHED_FILE"

echo ""
echo -e "  ${DIM}────────────────────────────────────${RESET}"
success "${BOLD}$MOVED${RESET} task$([ $MOVED -ne 1 ] && echo 's') moved to finished.md."
echo -e "  ${MAGENTA}✦${RESET}  ${DIM}$FINISHED_FILE${RESET}"
echo ""
