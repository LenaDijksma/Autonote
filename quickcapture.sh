#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE BEFORE FIRST USE
# ═════════════════════════════════════════════

INBOX_FILE="$HOME/Documents/obsidian/Main/004-projects/tasks/inbox.md"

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

success() { echo -e "  ${GREEN}✦${RESET}  $1"; }
warn()    { echo -e "  ${YELLOW}◈${RESET}  $1"; }
error()   { echo -e "  ${RED}✗${RESET}  $1"; }
prompt()  { echo -ne "  ${CYAN}·${RESET}  $1 "; }

# ═════════════════════════════════════════════
#  AUTO-CREATE inbox.md IF MISSING
# ═════════════════════════════════════════════
if [[ ! -f "$INBOX_FILE" ]]; then
  INBOX_DIR="$(dirname "$INBOX_FILE")"
  if [[ ! -d "$INBOX_DIR" ]]; then
    error "Directory not found: $INBOX_DIR"
    exit 1
  fi
  cat > "$INBOX_FILE" <<EOF
---
title: Inbox
---

# ✦ Inbox

> Captures from quickcapture. Process regularly.

---

EOF
  success "Created inbox.md at: $INBOX_FILE"
fi

# ═════════════════════════════════════════════
#  GET CAPTURE TEXT
#  Use argument if provided, otherwise prompt
# ═════════════════════════════════════════════
if [[ $# -gt 0 ]]; then
  CAPTURE="$*"
else
  echo ""
  echo -e "  ${MAGENTA}${BOLD}✦ QuickCapture${RESET}"
  echo -e "  ${DIM}────────────────────────────────────${RESET}"
  echo ""
  prompt "Capture:"; read -r CAPTURE
  echo ""
fi

if [[ -z "$CAPTURE" ]]; then
  warn "Nothing entered. Exiting."
  exit 0
fi

# ═════════════════════════════════════════════
#  APPEND TO INBOX
# ═════════════════════════════════════════════
TIMESTAMP=$(date +"%Y-%m-%d %H:%M")

echo "- [ ] $CAPTURE · *$TIMESTAMP*" >> "$INBOX_FILE"

# ═════════════════════════════════════════════
#  DONE
# ═════════════════════════════════════════════
TOTAL=$(grep -c "^- " "$INBOX_FILE" 2>/dev/null || echo 0)

success "${DIM}$CAPTURE${RESET}"
echo -e "  ${DIM}→ inbox · $TOTAL item$([ "$TOTAL" -ne 1 ] && echo 's') pending${RESET}"
