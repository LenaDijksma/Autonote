#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE
# ═════════════════════════════════════════════
VAULT="$HOME/Documents/obsidian/Main"

# Folders to skip
SKIP_DIRS=("101-attachments" ".obsidian")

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
header()  { echo -e "  ${MAGENTA}${BOLD}$1${RESET}"; }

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
echo -e "  ${MAGENTA}${BOLD}✦ TagMap${RESET}  ${DIM}$TIMESTAMP${RESET}"
divider
echo ""
info "Scanning vault tags..."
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
mapfile -t ALL_NOTES < <(find "$VAULT" -name "*.md" "${FIND_ARGS[@]}")

TOTAL_NOTES=${#ALL_NOTES[@]}
TAGGED_NOTES=0

# ═════════════════════════════════════════════
#  PARSE TAGS FROM FRONTMATTER
#  Handles both block style:
#    tags:
#      - foo
#      - bar
#  And inline style:
#    tags: [foo, bar]
# ═════════════════════════════════════════════
declare -A TAG_COUNTS

for FILE in "${ALL_NOTES[@]}"; do
  # Only read up to the closing --- of frontmatter
  IN_FM=0
  FM_DONE=0
  LINE_NUM=0
  FILE_TAGS=()

  while IFS= read -r LINE; do
    ((LINE_NUM++))
    # First line must be ---
    if [[ $LINE_NUM -eq 1 ]]; then
      [[ "$LINE" == "---" ]] && IN_FM=1 || break
      continue
    fi
    # Closing ---
    if [[ $IN_FM -eq 1 && "$LINE" == "---" ]]; then
      FM_DONE=1; break
    fi
    if [[ $IN_FM -eq 1 ]]; then
      # Inline: tags: [foo, bar]
      if [[ "$LINE" =~ ^tags:[[:space:]]*\[(.+)\] ]]; then
        IFS=',' read -ra PARTS <<< "${BASH_REMATCH[1]}"
        for PART in "${PARTS[@]}"; do
          TAG=$(echo "$PART" | tr -d ' "')
          [[ -n "$TAG" ]] && FILE_TAGS+=("$TAG")
        done
      # Block list item:   - tagname
      elif [[ "$LINE" =~ ^[[:space:]]+-[[:space:]]+(.+) ]]; then
        TAG=$(echo "${BASH_REMATCH[1]}" | tr -d '"' | xargs)
        [[ -n "$TAG" ]] && FILE_TAGS+=("$TAG")
      fi
    fi
  done < "$FILE"

  if [[ ${#FILE_TAGS[@]} -gt 0 ]]; then
    ((TAGGED_NOTES++))
    for TAG in "${FILE_TAGS[@]}"; do
      TAG_COUNTS[$TAG]=$(( ${TAG_COUNTS[$TAG]:-0} + 1 ))
    done
  fi
done

TOTAL_TAGS=${#TAG_COUNTS[@]}

if [[ $TOTAL_TAGS -eq 0 ]]; then
  warn "No tags found in vault."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  SORT BY COUNT (descending)
# ═════════════════════════════════════════════
# Dump to temp file for sorting
TMPFILE="$(mktemp)"
for TAG in "${!TAG_COUNTS[@]}"; do
  echo "${TAG_COUNTS[$TAG]} $TAG"
done | sort -rn > "$TMPFILE"

# ── Find max count for bar scaling ───────────
MAX_COUNT=$(head -1 "$TMPFILE" | awk '{print $1}')
MAX_BAR=32

# ═════════════════════════════════════════════
#  OPTIONAL FILTER — pass a search term as arg
#  e.g. tagmap homelab
# ═════════════════════════════════════════════
FILTER="${1:-}"

# ═════════════════════════════════════════════
#  OUTPUT
# ═════════════════════════════════════════════
header "· Tag frequency"
echo ""

SHOWN=0
while read -r COUNT TAG; do
  # Apply filter if provided
  if [[ -n "$FILTER" && "${TAG,,}" != *"${FILTER,,}"* ]]; then
    continue
  fi

  BAR_LEN=$(( MAX_COUNT > 0 ? COUNT * MAX_BAR / MAX_COUNT : 0 ))
  [[ $BAR_LEN -lt 1 ]] && BAR_LEN=1
  BAR=$(printf '█%.0s' $(seq 1 $BAR_LEN))
  PAD=$(printf '%*s' $(( MAX_BAR - BAR_LEN )) "")

  printf "  ${DIM}%-24s${RESET} ${CYAN}%s${RESET}%s ${DIM}%3s${RESET}\n" \
    "$TAG" "$BAR" "$PAD" "$COUNT"
  ((SHOWN++))
done < "$TMPFILE"

rm -f "$TMPFILE"

echo ""
divider

if [[ -n "$FILTER" ]]; then
  success "Showing ${BOLD}$SHOWN${RESET} tag$([ $SHOWN -ne 1 ] && echo 's') matching ${BOLD}$FILTER${RESET}."
else
  echo -e "  ${MAGENTA}✦${RESET}  ${BOLD}$TOTAL_TAGS${RESET} unique tags across ${BOLD}$TAGGED_NOTES${RESET} / ${BOLD}$TOTAL_NOTES${RESET} notes"
fi
echo ""
