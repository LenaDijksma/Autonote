#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE
# ═════════════════════════════════════════════
VAULT="$HOME/Documents/obsidian/Main"

# Folders to skip
SKIP_DIRS=("101-attachments" "003-extra/drawings" ".obsidian")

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
echo -e "  ${MAGENTA}${BOLD}✦ FrontmatterFix${RESET}  ${DIM}$TIMESTAMP${RESET}"
echo -e "  ${DIM}────────────────────────────────────${RESET}"
echo ""
info "Scanning vault for notes with missing or incomplete frontmatter..."
echo ""

# ═════════════════════════════════════════════
#  BUILD FIND ARGS SAFELY — no eval
# ═════════════════════════════════════════════
FIND_ARGS=()
for DIR in "${SKIP_DIRS[@]}"; do
  FIND_ARGS+=(-not -path "$VAULT/$DIR/*")
done

# ═════════════════════════════════════════════
#  FIND NOTES WITH MISSING FRONTMATTER
# ═════════════════════════════════════════════
FLAGGED=()

while IFS= read -r FILE; do
  FIRST_LINE=$(head -n 1 "$FILE")
  if [[ "$FIRST_LINE" != "---" ]]; then
    FLAGGED+=("$FILE")
  else
    # Has opening ---, check it also has a closing ---
    CLOSE=$(tail -n +2 "$FILE" | grep -m1 "^---$")
    if [[ -z "$CLOSE" ]]; then
      FLAGGED+=("$FILE")
    fi
  fi
done < <(find "$VAULT" -name "*.md" "${FIND_ARGS[@]}" | sort)

if [[ ${#FLAGGED[@]} -eq 0 ]]; then
  success "All notes have frontmatter. Nothing to fix."
  echo ""
  exit 0
fi

warn "Found ${BOLD}${#FLAGGED[@]}${RESET} note$([ ${#FLAGGED[@]} -ne 1 ] && echo 's') with missing or incomplete frontmatter."
echo ""

# ═════════════════════════════════════════════
#  PROCESS EACH NOTE
# ═════════════════════════════════════════════
FIXED=0
SKIPPED=0

for FILE in "${FLAGGED[@]}"; do
  REL="${FILE#"$VAULT"/}"
  NOTE_NAME="$(basename "$FILE" .md)"

  echo -e "  ${BOLD}◈ $REL${RESET}"
  echo ""

  prompt "title (default: \"$NOTE_NAME\"):"; read -r FM_TITLE
  [[ -z "$FM_TITLE" ]] && FM_TITLE="$NOTE_NAME"

  prompt "tags (space separated, optional):"; read -r FM_TAGS
  prompt "Add to this note? (y/N):"; read -r FM_CONFIRM

  if [[ "$FM_CONFIRM" != "y" && "$FM_CONFIRM" != "Y" ]]; then
    warn "Skipped: $REL"
    ((SKIPPED++))
    echo ""
    continue
  fi

  # Build tags yaml
  TAGS_YAML=""
  if [[ -n "$FM_TAGS" ]]; then
    TAGS_YAML="tags:"
    for TAG in $FM_TAGS; do
      TAGS_YAML="$TAGS_YAML"$'\n'"  - $TAG"
    done
    TAGS_YAML="$TAGS_YAML"$'\n'
  fi

  DATE_NOW=$(date +"%Y-%m-%d %H:%M")

  # ── Backup before modifying ───────────────
  BAK_DIR="$(dirname "$FILE")/.bak"
  mkdir -p "$BAK_DIR"
  BAK_FILE="$BAK_DIR/$(basename "$FILE" .md)_$(date +"%Y%m%d-%H%M%S").bak"
  cp "$FILE" "$BAK_FILE"

  # Prepend frontmatter via temp file (avoids shell expansion issues)
  TMPFILE="$(mktemp)"
  {
    printf -- '---\ntitle: "%s"\ndate: %s\n%s---\n\n' "$FM_TITLE" "$DATE_NOW" "$TAGS_YAML"
    cat "$FILE"
  } > "$TMPFILE" && mv "$TMPFILE" "$FILE"

  success "Fixed: ${BOLD}$REL${RESET}  ${DIM}(backup: .bak/)${RESET}"
  ((FIXED++))
  echo ""
done

echo -e "  ${DIM}────────────────────────────────────${RESET}"
success "${BOLD}$FIXED${RESET} note$([ $FIXED -ne 1 ] && echo 's') fixed, ${BOLD}$SKIPPED${RESET} skipped."
echo ""
