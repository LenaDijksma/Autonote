#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE
# ═════════════════════════════════════════════
VAULT="$HOME/Documents/obsidian/Main"

# Folders to skip
SKIP_DIRS=("101-attachments" ".obsidian" "011-autonote")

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
divider() { echo -e "  ${DIM}────────────────────────────────────${RESET}"; }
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
echo -e "  ${MAGENTA}${BOLD}✦ LinkCheck${RESET}  ${DIM}$TIMESTAMP${RESET}"
divider
echo ""
info "Scanning vault for orphaned notes..."
echo ""

# ═════════════════════════════════════════════
#  BUILD FIND ARGS SAFELY
# ═════════════════════════════════════════════
FIND_ARGS=()
for DIR in "${SKIP_DIRS[@]}"; do
  FIND_ARGS+=(-not -path "$VAULT/$DIR/*")
done

# ═════════════════════════════════════════════
#  COLLECT ALL NOTES
# ═════════════════════════════════════════════
mapfile -t ALL_NOTES < <(find "$VAULT" -name "*.md" "${FIND_ARGS[@]}" | sort)
TOTAL_NOTES=${#ALL_NOTES[@]}

if [[ $TOTAL_NOTES -eq 0 ]]; then
  warn "No notes found in vault."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  BUILD SET OF ALL NOTE NAMES (for backlink lookup)
# ═════════════════════════════════════════════
declare -A NOTE_NAME_TO_PATH
for F in "${ALL_NOTES[@]}"; do
  NAME="$(basename "$F" .md)"
  NOTE_NAME_TO_PATH["$NAME"]="$F"
done

# ═════════════════════════════════════════════
#  FIND ORPHANS
#  A note is an orphan if:
#    - it has no outgoing [[links]] in its body
#    - AND no other note links to it
# ═════════════════════════════════════════════
ORPHANS=()

for F in "${ALL_NOTES[@]}"; do
  NAME="$(basename "$F" .md)"

  # ── Check outgoing links ──────────────────
  # Strip frontmatter then grep for [[...]] in the body.
  # Using awk to skip the opening --- block avoids false positives
  # from links embedded in YAML values.
  HAS_OUT=0
  if awk '
    /^---/ { if (fm==0) { fm=1; next } else { fm=0; next } }
    fm==0 && /\[\[.+\]\]/ { found=1; exit }
    END { exit !found }
  ' "$F" 2>/dev/null; then
    HAS_OUT=1
  fi

  # ── Check incoming links ──────────────────
  HAS_IN=0
  if grep -rlqF "[[${NAME}]]" "$VAULT" --include="*.md" 2>/dev/null | grep -qv "$F"; then
    HAS_IN=1
  fi

  # ── Orphan = no links in AND no links out ─
  if [[ $HAS_OUT -eq 0 && $HAS_IN -eq 0 ]]; then
    ORPHANS+=("$F")
  fi
done

ORPHAN_COUNT=${#ORPHANS[@]}

if [[ $ORPHAN_COUNT -eq 0 ]]; then
  success "No orphaned notes found. Everything is linked."
  echo ""
  exit 0
fi

warn "Found ${BOLD}$ORPHAN_COUNT${RESET} orphaned note$([ $ORPHAN_COUNT -ne 1 ] && echo 's') (no links in or out)."
echo ""
divider
echo ""

# ═════════════════════════════════════════════
#  PROCESS EACH ORPHAN
# ═════════════════════════════════════════════
FIXED=0
SKIPPED=0

for F in "${ORPHANS[@]}"; do
  REL="${F#"$VAULT"/}"
  NOTE_NAME="$(basename "$F" .md)"

  echo -e "  ${BOLD}◈ $REL${RESET}"
  echo ""
  prompt "Add links to this note? (y/N/q):"; read -r CONFIRM

  if [[ "$CONFIRM" == "q" || "$CONFIRM" == "Q" ]]; then
    echo ""
    warn "Stopped early. ${BOLD}$FIXED${RESET} note$([ $FIXED -ne 1 ] && echo 's') updated, ${BOLD}$SKIPPED${RESET} skipped."
    echo ""
    exit 0
  fi

  if [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]]; then
    ((SKIPPED++))
    echo ""
    continue
  fi

  # ── Collect links from user ───────────────
  echo ""
  info "Enter note names to link (without [[ ]]). Leave blank to finish."
  echo ""

  LINKS=()
  LINK_NUM=1
  while true; do
    prompt "Link $LINK_NUM:"; read -r LINK_INPUT
    [[ -z "$LINK_INPUT" ]] && break
    # Strip [[ ]] if user included them anyway
    LINK_INPUT="${LINK_INPUT//\[\[/}"
    LINK_INPUT="${LINK_INPUT//\]\]/}"
    LINK_INPUT="$(echo "$LINK_INPUT" | xargs)"
    [[ -n "$LINK_INPUT" ]] && LINKS+=("$LINK_INPUT")
    ((LINK_NUM++))
  done

  if [[ ${#LINKS[@]} -eq 0 ]]; then
    warn "No links entered. Skipping."
    ((SKIPPED++))
    echo ""
    continue
  fi

  # ── Backup ───────────────────────────────
  BAK_DIR="$(dirname "$F")/.bak"
  mkdir -p "$BAK_DIR"
  BAK_FILE="$BAK_DIR/${NOTE_NAME}_$(date +"%Y%m%d-%H%M%S").bak"
  cp "$F" "$BAK_FILE"

  # ── Check if ## · Links section exists ───
  if grep -qE "^## (· )?Links" "$F"; then
    # Append each link after the existing Links heading
    for LINK in "${LINKS[@]}"; do
      TMPFILE="$(mktemp)"
      LINK_LINE="- [[${LINK}]]"
      awk -v link="$LINK_LINE" \
        '/^## (· )?Links/ { print; print link; next } { print }' \
        "$F" > "$TMPFILE" && mv "$TMPFILE" "$F"
    done
  else
    # No Links section — append divider + section + links at end of file
    {
      printf '\n---\n\n## · Links\n\n'
      for LINK in "${LINKS[@]}"; do
        echo "- [[${LINK}]]"
      done
      echo ""
    } >> "$F"
  fi

  echo ""
  LINK_WORD=$([ ${#LINKS[@]} -ne 1 ] && echo 'links' || echo 'link')
  success "${BOLD}${#LINKS[@]}${RESET} $LINK_WORD added to ${BOLD}$NOTE_NAME${RESET}  ${DIM}(backup: .bak/)${RESET}"
  ((FIXED++))
  echo ""
done

# ═════════════════════════════════════════════
#  SUMMARY
# ═════════════════════════════════════════════
divider
echo ""
echo -e "  ${MAGENTA}✦${RESET}  ${BOLD}$ORPHAN_COUNT${RESET} orphan$([ $ORPHAN_COUNT -ne 1 ] && echo 's') found  ·  ${BOLD}$FIXED${RESET} updated  ·  ${BOLD}$SKIPPED${RESET} skipped"
echo ""
