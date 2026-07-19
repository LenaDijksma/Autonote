#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE
# ═════════════════════════════════════════════
VAULT="$HOME/Documents/obsidian/Main"

# Folders to exclude from stats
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
header()  { echo -e "  ${MAGENTA}${BOLD}$1${RESET}"; }
divider() { echo -e "  ${DIM}────────────────────────────────────${RESET}"; }
stat()    { echo -e "  ${CYAN}·${RESET}  $1"; }

# ═════════════════════════════════════════════
#  CHECKS
# ═════════════════════════════════════════════
if [[ ! -d "$VAULT" ]]; then
  echo -e "  ${RED}✗${RESET}  Vault not found at: $VAULT"
  exit 1
fi

# ═════════════════════════════════════════════
#  HEADER
# ═════════════════════════════════════════════
TIMESTAMP=$(date +"%Y-%m-%d %H:%M")

echo ""
echo -e "  ${MAGENTA}${BOLD}✦ VaultStats${RESET}  ${DIM}$TIMESTAMP${RESET}"
divider
echo ""
info "Scanning vault..."
echo ""

# ═════════════════════════════════════════════
#  BUILD SKIP PATTERN
# ═════════════════════════════════════════════
FIND_ARGS=()
for DIR in "${SKIP_DIRS[@]}"; do
  FIND_ARGS+=(-not -path "$VAULT/$DIR/*")
done

# ═════════════════════════════════════════════
#  COLLECT NOTES
# ═════════════════════════════════════════════
mapfile -t ALL_NOTES < <(find "$VAULT" -name "*.md" "${FIND_ARGS[@]}")

TOTAL_NOTES=${#ALL_NOTES[@]}
TOTAL_WORDS=0
TOTAL_CHARS=0
NEWEST_FILE=""
NEWEST_TIME=0

for F in "${ALL_NOTES[@]}"; do
  WORDS=$(wc -w < "$F")
  CHARS=$(wc -c < "$F")
  TOTAL_WORDS=$((TOTAL_WORDS + WORDS))
  TOTAL_CHARS=$((TOTAL_CHARS + CHARS))

  MOD_TIME=$(stat -c "%Y" "$F")
  if [[ $MOD_TIME -gt $NEWEST_TIME ]]; then
    NEWEST_TIME=$MOD_TIME
    NEWEST_FILE="${F#$VAULT/}"
  fi
done

TOTAL_KB=$(awk 'BEGIN {printf "%.1f", CHARS/1024}' CHARS=$TOTAL_CHARS)
AVG_WORDS=$((TOTAL_WORDS / (TOTAL_NOTES > 0 ? TOTAL_NOTES : 1)))

# ═════════════════════════════════════════════
#  NOTES PER FOLDER
# ═════════════════════════════════════════════
declare -A FOLDER_COUNTS
declare -A FOLDER_WORDS

for F in "${ALL_NOTES[@]}"; do
  REL="${F#$VAULT/}"
  FOLDER=$(echo "$REL" | cut -d'/' -f1)
  WORDS=$(wc -w < "$F")
  FOLDER_COUNTS[$FOLDER]=$((${FOLDER_COUNTS[$FOLDER]:-0} + 1))
  FOLDER_WORDS[$FOLDER]=$((${FOLDER_WORDS[$FOLDER]:-0} + WORDS))
done

# ═════════════════════════════════════════════
#  LARGEST NOTE
# ═════════════════════════════════════════════
LARGEST_FILE=""
LARGEST_WORDS=0

for F in "${ALL_NOTES[@]}"; do
  W=$(wc -w < "$F")
  if [[ $W -gt $LARGEST_WORDS ]]; then
    LARGEST_WORDS=$W
    LARGEST_FILE="${F#$VAULT/}"
  fi
done

# ═════════════════════════════════════════════
#  COUNT ATTACHMENTS
# ═════════════════════════════════════════════
ATTACHMENT_COUNT=$(find "$VAULT/101-attachments" \( -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" -o -name "*.gif" -o -name "*.webp" \) 2>/dev/null | wc -l)

# ═════════════════════════════════════════════
#  OUTPUT
# ═════════════════════════════════════════════
header "· General"
echo ""
stat "Total notes:       ${BOLD}$TOTAL_NOTES${RESET}"
stat "Total words:       ${BOLD}$TOTAL_WORDS${RESET}"
stat "Avg words/note:    ${BOLD}$AVG_WORDS${RESET}"
stat "Total size:        ${BOLD}$TOTAL_KB KB${RESET}"
stat "Attachments:       ${BOLD}$ATTACHMENT_COUNT${RESET}"
echo ""

header "· Notes by folder"
echo ""
MAX_BAR=20
MAX_COUNT=0
for FOLDER in "${!FOLDER_COUNTS[@]}"; do
  [[ ${FOLDER_COUNTS[$FOLDER]} -gt $MAX_COUNT ]] && MAX_COUNT=${FOLDER_COUNTS[$FOLDER]}
done

for FOLDER in $(echo "${!FOLDER_COUNTS[@]}" | tr ' ' '\n' | sort); do
  COUNT=${FOLDER_COUNTS[$FOLDER]}
  FWORDS=${FOLDER_WORDS[$FOLDER]}
  BAR_LEN=$(( MAX_COUNT > 0 ? COUNT * MAX_BAR / MAX_COUNT : 0 ))
  [[ $BAR_LEN -lt 1 && $COUNT -gt 0 ]] && BAR_LEN=1
  BAR=$(printf '█%.0s' $(seq 1 $BAR_LEN))
  printf "  ${DIM}%-28s${RESET} ${CYAN}%-22s${RESET} ${DIM}%s notes · %s words${RESET}\n" "$FOLDER" "$BAR" "$COUNT" "$FWORDS"
done
echo ""

header "· Highlights"
echo ""
stat "Largest note:      ${BOLD}$LARGEST_FILE${RESET} ${DIM}($LARGEST_WORDS words)${RESET}"
stat "Last modified:     ${BOLD}$NEWEST_FILE${RESET}"
echo ""

divider
echo ""
