#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE BEFORE FIRST USE
# ═════════════════════════════════════════════

AUTONOTE_FOLDER="$HOME/Documents/obsidian/Main/011-autonote/autonotes"
AUTONOTE_INDEX="$HOME/Documents/obsidian/Main/011-autonote/autonote.md"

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
#  SANITY CHECKS
# ═════════════════════════════════════════════
if [[ -z "$AUTONOTE_FOLDER" ]]; then
  error "AUTONOTE_FOLDER is not set. Open newnote.sh and fill it in."
  exit 1
fi

if [[ -z "$AUTONOTE_INDEX" ]]; then
  error "AUTONOTE_INDEX is not set. Open newnote.sh and fill it in."
  exit 1
fi

# ── Auto-create autonote.md if it doesn't exist ──
if [[ ! -f "$AUTONOTE_INDEX" ]]; then
  INDEX_DIR="$(dirname "$AUTONOTE_INDEX")"
  if [[ ! -d "$INDEX_DIR" ]]; then
    error "Directory not found for AUTONOTE_INDEX: $INDEX_DIR"
    exit 1
  fi
  cat > "$AUTONOTE_INDEX" << 'TMPL'
---
title: AutoNote Index
---

# ✦ AutoNote Index

> Automatically maintained by the newnote script.

---

## Log

TMPL
  success "Created autonote.md at: $AUTONOTE_INDEX"
fi

# ═════════════════════════════════════════════
#  DATE / PATH SETUP
# ═════════════════════════════════════════════
TIMESTAMP=$(date +"%Y-%m-%d %H:%M")
DATE_ONLY=$(date +"%Y-%m-%d")
TIME_ONLY=$(date +"%H:%M")
YEAR=$(date +"%Y")
MONTH=$(date +"%m")

TITLE="${DATE_ONLY}-AutoNote"
FILENAME="${TITLE}.md"

TARGET_DIR="$AUTONOTE_FOLDER/$YEAR/$MONTH"
mkdir -p "$TARGET_DIR" || { error "Could not create directory: $TARGET_DIR"; exit 1; }

FILEPATH="$TARGET_DIR/$FILENAME"

# ═════════════════════════════════════════════
#  HELPERS
# ═════════════════════════════════════════════

# Read a numeric value — writes result into named variable, prompts via /dev/tty
# so it works even when called inside $(...) subshells.
# Usage: read_number VARNAME "Mood" 1 10
read_number() {
  local -n _ref="$1"; local label="$2" min="$3" max="$4" val
  while true; do
    echo -ne "  \033[0;36m·\033[0m  $label ($min-$max): " >/dev/tty
    read -r val </dev/tty
    if [[ "$val" =~ ^[0-9]+$ ]] && (( val >= min && val <= max )); then
      _ref="$val"; return
    fi
    echo -e "  \033[1;33m◈\033[0m  Please enter a number between $min and $max." >/dev/tty
  done
}

# Read a non-empty string — writes result into named variable, prompts via /dev/tty.
# Usage: read_required VARNAME "Current focus"
read_required() {
  local -n _ref="$1"; local label="$2" val
  while true; do
    echo -ne "  \033[0;36m·\033[0m  $label: " >/dev/tty
    read -r val </dev/tty
    if [[ -n "$val" ]]; then _ref="$val"; return; fi
    echo -e "  \033[1;33m◈\033[0m  This field cannot be empty." >/dev/tty
  done
}

# ═════════════════════════════════════════════
#  HEADER
# ═════════════════════════════════════════════
echo ""
echo -e "  ${MAGENTA}${BOLD}✦ AutoNote${RESET}  ${DIM}$TIMESTAMP${RESET}"
echo -e "  ${DIM}────────────────────────────────────${RESET}"
echo ""

# ═════════════════════════════════════════════
#  MAX 1 NOTE PER DAY — append if already exists
# ═════════════════════════════════════════════
if [[ -f "$FILEPATH" ]]; then
  warn "A note already exists for today."
  info "Backing up before appending..."

  BAK_DIR="$TARGET_DIR/.bak"
  mkdir -p "$BAK_DIR"
  BAK_FILE="$BAK_DIR/${TITLE}_${TIME_ONLY//:/-}.bak"
  cp "$FILEPATH" "$BAK_FILE"
  success "Backup saved: ${DIM}$BAK_FILE${RESET}"
  echo ""

  info "Adding section at ${BOLD}${TIME_ONLY}${RESET}"
  echo ""

  read_number MOOD "Mood" 1 10
  read_number ENERGY "Energy" 1 5
  read_required FOCUS "Current focus"
  prompt "Plans:"; read -r PLANS

  # Safe append via printf — handles special chars in FOCUS/PLANS
  {
    printf '\n---\n\n'
    printf '### ◈ %s\n\n' "$TIME_ONLY"
    printf '| | |\n|---|---|\n'
    printf '| **Mood** | %s / 10 |\n' "$MOOD"
    printf '| **Energy** | %s / 5 |\n' "$ENERGY"
    printf '| **Focus** | %s |\n' "$FOCUS"
    printf '| **Plans** | %s |\n\n' "$PLANS"
  } >> "$FILEPATH"

  echo ""
  success "Appended to today's note."

else
  read_number MOOD "Mood" 1 10
  read_number ENERGY "Energy" 1 5
  read_required FOCUS "Current focus"
  prompt "Plans:"; read -r PLANS

  # Safe write via printf — no heredoc variable expansion issues
  {
    printf -- '---\ntitle: "%s"\ndate: %s\nmood: %s\nenergy: %s\nfocus: "%s"\nplans: "%s"\n---\n\n' \
      "$TITLE" "$TIMESTAMP" "$MOOD" "$ENERGY" "$FOCUS" "$PLANS"
    printf '# ✦ %s\n\n> [[autonote]]\n\n---\n\n' "$TITLE"
    printf '## · Focus\n%s\n\n## · Plans\n%s\n\n---\n\n## · Notes\n\n## · Links\n\n' \
      "$FOCUS" "$PLANS"
  } > "$FILEPATH"

  echo ""
  success "Note created: ${DIM}$FILEPATH${RESET}"
fi

# ═════════════════════════════════════════════
#  UPDATE autonote.md INDEX
# ═════════════════════════════════════════════
echo "- $TIMESTAMP ·· [[$TITLE]]" >> "$AUTONOTE_INDEX"

TOTAL=$(grep -c "^- " "$AUTONOTE_INDEX" 2>/dev/null || echo 0)

# Update running total via awk (safer than sed -i with special path chars)
if grep -q "^Total notes:" "$AUTONOTE_INDEX"; then
  TMPFILE="$(mktemp)"
  awk -v total="$TOTAL" \
    '/^Total notes:/ { print "Total notes: " total; next } { print }' \
    "$AUTONOTE_INDEX" > "$TMPFILE" && mv "$TMPFILE" "$AUTONOTE_INDEX"
else
  printf '\nTotal notes: %s\n' "$TOTAL" >> "$AUTONOTE_INDEX"
fi

echo ""
echo -e "  ${DIM}────────────────────────────────────${RESET}"
echo -e "  ${MAGENTA}✦${RESET}  Total notes: ${BOLD}$TOTAL${RESET}"
echo ""
