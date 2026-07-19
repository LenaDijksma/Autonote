#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE
# ═════════════════════════════════════════════
VAULT="$HOME/Documents/obsidian/Main"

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
if [[ ! -d "$VAULT" ]]; then
  error "Vault not found at: $VAULT"
  exit 1
fi

# ═════════════════════════════════════════════
#  HEADER
# ═════════════════════════════════════════════
TIMESTAMP=$(date +"%Y-%m-%d %H:%M")

echo ""
echo -e "  ${MAGENTA}${BOLD}✦ NoteLinker${RESET}  ${DIM}$TIMESTAMP${RESET}"
echo -e "  ${DIM}────────────────────────────────────${RESET}"
echo ""

# ═════════════════════════════════════════════
#  PICK SOURCE NOTE
# ═════════════════════════════════════════════
info "Finding all notes in vault..."
mapfile -t ALL_NOTES < <(find "$VAULT" -name "*.md" | sed "s|$VAULT/||" | sort)

echo ""
info "Enter part of the source note name to search:"
prompt "Search:"; read -r SEARCH_TERM

if [[ -z "$SEARCH_TERM" ]]; then
  warn "No search term entered. Exiting."
  echo ""
  exit 0
fi

mapfile -t MATCHES < <(printf '%s\n' "${ALL_NOTES[@]}" | grep -i "$SEARCH_TERM")

if [[ ${#MATCHES[@]} -eq 0 ]]; then
  warn "No notes found matching: $SEARCH_TERM"
  echo ""
  exit 0
fi

echo ""
info "Matching notes:"
echo ""
for i in "${!MATCHES[@]}"; do
  echo -e "  ${BOLD}$((i+1))${RESET}  ${MATCHES[$i]}"
done

echo ""
prompt "Pick source note (number):"; read -r SRC_CHOICE
SRC_IDX=$((SRC_CHOICE-1))

if [[ $SRC_IDX -lt 0 || $SRC_IDX -ge ${#MATCHES[@]} ]]; then
  error "Invalid choice."
  exit 1
fi

SOURCE_REL="${MATCHES[$SRC_IDX]}"
SOURCE_PATH="$VAULT/$SOURCE_REL"
SOURCE_NAME="$(basename "$SOURCE_PATH" .md)"

echo ""
info "Source note: ${BOLD}$SOURCE_NAME${RESET}"

# ═════════════════════════════════════════════
#  ENTER KEYWORD
# ═════════════════════════════════════════════
echo ""
prompt "Keyword to find related notes:"; read -r KEYWORD

if [[ -z "$KEYWORD" ]]; then
  warn "No keyword entered. Exiting."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  FIND RELATED NOTES
# ═════════════════════════════════════════════
info "Scanning vault for notes containing: ${BOLD}$KEYWORD${RESET}"
echo ""

mapfile -t RELATED < <(grep -ril "$KEYWORD" "$VAULT" --include="*.md" | grep -v "$SOURCE_PATH" | sed "s|$VAULT/||" | sort)

if [[ ${#RELATED[@]} -eq 0 ]]; then
  warn "No related notes found containing '$KEYWORD'."
  echo ""
  exit 0
fi

# ── Filter out notes already linked ──────────
ALREADY_LINKED=()
TO_LINK=()

for NOTE in "${RELATED[@]}"; do
  NOTE_NAME="$(basename "$NOTE" .md)"
  if grep -qF "[[${NOTE_NAME}]]" "$SOURCE_PATH"; then
    ALREADY_LINKED+=("$NOTE")
  else
    TO_LINK+=("$NOTE")
  fi
done

if [[ ${#ALREADY_LINKED[@]} -gt 0 ]]; then
  info "Already linked (skipping):"
  for N in "${ALREADY_LINKED[@]}"; do
    echo -e "  ${DIM}· $N${RESET}"
  done
  echo ""
fi

if [[ ${#TO_LINK[@]} -eq 0 ]]; then
  success "All related notes are already linked in ${BOLD}$SOURCE_NAME${RESET}."
  echo ""
  exit 0
fi

info "Found ${BOLD}${#TO_LINK[@]}${RESET} unlinked related note$([ ${#TO_LINK[@]} -ne 1 ] && echo 's'):"
echo ""

for i in "${!TO_LINK[@]}"; do
  echo -e "  ${BOLD}$((i+1))${RESET}  ${TO_LINK[$i]}"
done

# ═════════════════════════════════════════════
#  SELECT WHICH TO LINK
# ═════════════════════════════════════════════
echo ""
info "Enter numbers to link (e.g. 1 3 4), or ${BOLD}a${RESET} for all, or ${BOLD}q${RESET} to quit:"
prompt "Choice:"; read -r LINK_CHOICE

if [[ "$LINK_CHOICE" == "q" ]]; then
  warn "Aborted. Nothing changed."
  echo ""
  exit 0
fi

SELECTED=()
if [[ "$LINK_CHOICE" == "a" ]]; then
  SELECTED=("${TO_LINK[@]}")
else
  for NUM in $LINK_CHOICE; do
    IDX=$((NUM-1))
    if [[ $IDX -ge 0 && $IDX -lt ${#TO_LINK[@]} ]]; then
      SELECTED+=("${TO_LINK[$IDX]}")
    else
      warn "Skipping invalid number: $NUM"
    fi
  done
fi

if [[ ${#SELECTED[@]} -eq 0 ]]; then
  warn "No valid notes selected. Nothing changed."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  INSERT LINKS — safe append via Python-free
#  method: read file, find Links heading, write
#  back with new link inserted. Avoids sed
#  special-character issues with / and & in names.
# ═════════════════════════════════════════════
INSERTED=0

for NOTE in "${SELECTED[@]}"; do
  NOTE_NAME="$(basename "$NOTE" .md)"
  LINK="- [[${NOTE_NAME}]]"

  # Check if a Links section exists
  if grep -qE "^## (· )?Links" "$SOURCE_PATH"; then
    # Safe insert: use awk to append after the Links heading line
    TMPFILE="$(mktemp)"
    awk -v link="$LINK" '
      /^## (· )?Links/ { print; print link; next }
      { print }
    ' "$SOURCE_PATH" > "$TMPFILE" && mv "$TMPFILE" "$SOURCE_PATH"
  else
    # No Links section — append at end of file
    printf '\n## · Links\n%s\n' "$LINK" >> "$SOURCE_PATH"
  fi

  success "Linked: ${BOLD}$NOTE_NAME${RESET}"
  ((INSERTED++))
done

echo ""
echo -e "  ${DIM}────────────────────────────────────${RESET}"
success "${BOLD}$INSERTED${RESET} link$([ $INSERTED -ne 1 ] && echo 's') inserted into ${BOLD}$SOURCE_NAME${RESET}."
echo ""
