#!/bin/bash

# ═════════════════════════════════════════════
#  CONFIGURE
# ═════════════════════════════════════════════
AUTONOTE_DIR="$HOME/Documents/obsidian/Main/011-autonote/autonotes"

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

# ═════════════════════════════════════════════
#  CHECKS
# ═════════════════════════════════════════════
if [[ ! -d "$AUTONOTE_DIR" ]]; then
  error "AutoNote directory not found at: $AUTONOTE_DIR"
  exit 1
fi

# ═════════════════════════════════════════════
#  HEADER
# ═════════════════════════════════════════════
TIMESTAMP=$(date +"%Y-%m-%d %H:%M")

echo ""
echo -e "  ${MAGENTA}${BOLD}✦ MonthlyStats${RESET}  ${DIM}$TIMESTAMP${RESET}"
divider
echo ""

# ═════════════════════════════════════════════
#  DETERMINE MONTH — default current, allow offset
#  Usage: monthlystats [months_ago]  e.g. monthlystats 1 = last month
# ═════════════════════════════════════════════
MONTHS_AGO=${1:-0}

YEAR=$(date -d "$MONTHS_AGO months ago" +"%Y")
MONTH=$(date -d "$MONTHS_AGO months ago" +"%m")
MONTH_NAME=$(date -d "$YEAR-$MONTH-01" +"%B")
DAYS_IN_MONTH=$(date -d "$YEAR-$MONTH-01 + 1 month - 1 day" +"%d")

info "Month: ${BOLD}$MONTH_NAME $YEAR${RESET}"
echo ""

# ═════════════════════════════════════════════
#  COLLECT DATA FOR EACH DAY
# ═════════════════════════════════════════════
MOOD_DATA=()
ENERGY_DATA=()
DAY_LABELS=()
FOUND_ANY=0
NOTE_COUNT=0

for DAY_NUM in $(seq 1 $DAYS_IN_MONTH); do
  DAY=$(printf "%s-%02d-%02d" "$YEAR" "$MONTH" "$DAY_NUM")
  NOTE="$AUTONOTE_DIR/$YEAR/$MONTH/$DAY-AutoNote.md"
  DAY_LABELS+=("$DAY_NUM")

  if [[ -f "$NOTE" ]]; then
    MOOD=$(grep -m1 "^mood:" "$NOTE" | sed 's/mood: *"\?\([^"]*\)"\?/\1/' | tr -d ' ')
    ENERGY=$(grep -m1 "^energy:" "$NOTE" | sed 's/energy: *//' | tr -d ' ')

    [[ "$MOOD" =~ ^[0-9]+$ ]]   || MOOD=0
    [[ "$ENERGY" =~ ^[0-9]+$ ]] || ENERGY=0

    MOOD_DATA+=("$MOOD")
    ENERGY_DATA+=("$ENERGY")
    FOUND_ANY=1
    ((NOTE_COUNT++))
  else
    MOOD_DATA+=(0)
    ENERGY_DATA+=(0)
  fi
done

if [[ $FOUND_ANY -eq 0 ]]; then
  warn "No AutoNotes found for $MONTH_NAME $YEAR."
  echo ""
  exit 0
fi

info "Found ${BOLD}$NOTE_COUNT${RESET} notes in $MONTH_NAME."
echo ""

# ═════════════════════════════════════════════
#  AVERAGES (non-zero days only)
# ═════════════════════════════════════════════
MOOD_SUM=0; MOOD_COUNT=0
ENERGY_SUM=0; ENERGY_COUNT=0

for i in $(seq 0 $((DAYS_IN_MONTH-1))); do
  M=${MOOD_DATA[$i]}
  E=${ENERGY_DATA[$i]}
  if [[ $M -gt 0 ]]; then MOOD_SUM=$((MOOD_SUM+M)); ((MOOD_COUNT++)); fi
  if [[ $E -gt 0 ]]; then ENERGY_SUM=$((ENERGY_SUM+E)); ((ENERGY_COUNT++)); fi
done

AVG_MOOD=$(awk -v s="$MOOD_SUM" -v c="$MOOD_COUNT" 'BEGIN {printf "%.1f", (c > 0 ? s/c : 0)}')
AVG_ENERGY=$(awk -v s="$ENERGY_SUM" -v c="$ENERGY_COUNT" 'BEGIN {printf "%.1f", (c > 0 ? s/c : 0)}')

# ── Best and lowest mood days ─────────────────
# LOW_MOOD_VAL starts at 11 (above the 1-10 scale max) so ANY
# real mood value will beat it — fixes the bug where moods > 6
# were never considered as a "lowest day".
BEST_MOOD_DAY=0; BEST_MOOD_VAL=0
LOW_MOOD_DAY=0;  LOW_MOOD_VAL=11

for i in $(seq 0 $((DAYS_IN_MONTH-1))); do
  M=${MOOD_DATA[$i]}
  if [[ $M -gt $BEST_MOOD_VAL ]]; then BEST_MOOD_VAL=$M; BEST_MOOD_DAY=$((i+1)); fi
  if [[ $M -gt 0 && $M -lt $LOW_MOOD_VAL ]]; then LOW_MOOD_VAL=$M; LOW_MOOD_DAY=$((i+1)); fi
done

# ═════════════════════════════════════════════
#  FORMAT CHART DATA
# ═════════════════════════════════════════════
MOOD_SERIES=$(IFS=', '; echo "${MOOD_DATA[*]}")
ENERGY_SERIES=$(IFS=', '; echo "${ENERGY_DATA[*]}")
LABEL_SERIES=$(IFS=', '; echo "${DAY_LABELS[*]}")

# ═════════════════════════════════════════════
#  OUTPUT PATH
# ═════════════════════════════════════════════
OUT_DIR="$AUTONOTE_DIR/$YEAR/$MONTH"
mkdir -p "$OUT_DIR"
OUT_FILE="$OUT_DIR/$YEAR-$MONTH-stats.md"

# ═════════════════════════════════════════════
#  WRITE NOTE
# ═════════════════════════════════════════════
BEST_DATE=$(printf "%s-%02d-%02d" "$YEAR" "$MONTH" "$BEST_MOOD_DAY")
LOW_DATE=$(printf "%s-%02d-%02d" "$YEAR" "$MONTH" "$LOW_MOOD_DAY")

cat > "$OUT_FILE" << EOF
---
title: "$MONTH_NAME $YEAR Stats"
date: $TIMESTAMP
month: $MONTH
year: $YEAR
notes_logged: $NOTE_COUNT
avg_mood: $AVG_MOOD
avg_energy: $AVG_ENERGY
---

# ✦ $MONTH_NAME $YEAR

---

## · Overview

| | Value |
|---|---|
| **Notes logged** | $NOTE_COUNT / $DAYS_IN_MONTH days |
| **Avg mood** | $AVG_MOOD / 10 |
| **Avg energy** | $AVG_ENERGY / 5 |
| **Best mood day** | $BEST_DATE *(${BEST_MOOD_VAL}/10)* |
| **Lowest mood day** | $LOW_DATE *(${LOW_MOOD_VAL}/10)* |

---

## · Chart

\`\`\`chart
type: line
labels: [$LABEL_SERIES]
series:
  - title: mood
    data: [$MOOD_SERIES]
  - title: energy
    data: [$ENERGY_SERIES]
tension: 0.3
width: 80%
labelColors: false
fill: false
beginAtZero: true
\`\`\`

---

## · Weekly Breakdown

EOF

# Add weekly summary blocks
for WEEK_START in $(seq 1 7 $DAYS_IN_MONTH); do
  WEEK_END=$((WEEK_START + 6))
  [[ $WEEK_END -gt $DAYS_IN_MONTH ]] && WEEK_END=$DAYS_IN_MONTH

  W_MOOD_SUM=0; W_MOOD_COUNT=0
  W_ENERGY_SUM=0; W_ENERGY_COUNT=0

  for D in $(seq $WEEK_START $WEEK_END); do
    IDX=$((D-1))
    M=${MOOD_DATA[$IDX]}
    E=${ENERGY_DATA[$IDX]}
    if [[ $M -gt 0 ]]; then W_MOOD_SUM=$((W_MOOD_SUM+M)); ((W_MOOD_COUNT++)); fi
    if [[ $E -gt 0 ]]; then W_ENERGY_SUM=$((W_ENERGY_SUM+E)); ((W_ENERGY_COUNT++)); fi
  done

  W_AVG_MOOD=$(awk -v s="$W_MOOD_SUM" -v c="$W_MOOD_COUNT" 'BEGIN {printf "%.1f", (c > 0 ? s/c : 0)}')
  W_AVG_ENERGY=$(awk -v s="$W_ENERGY_SUM" -v c="$W_ENERGY_COUNT" 'BEGIN {printf "%.1f", (c > 0 ? s/c : 0)}')

  START_DATE=$(printf "%s-%02d-%02d" "$YEAR" "$MONTH" "$WEEK_START")
  END_DATE=$(printf "%s-%02d-%02d" "$YEAR" "$MONTH" "$WEEK_END")

  echo "### ◈ $START_DATE → $END_DATE" >> "$OUT_FILE"
  echo "" >> "$OUT_FILE"
  echo "| | |" >> "$OUT_FILE"
  echo "|---|---|" >> "$OUT_FILE"
  echo "| **Avg mood** | $W_AVG_MOOD / 10 |" >> "$OUT_FILE"
  echo "| **Avg energy** | $W_AVG_ENERGY / 5 |" >> "$OUT_FILE"
  echo "| **Notes logged** | $W_MOOD_COUNT |" >> "$OUT_FILE"
  echo "" >> "$OUT_FILE"
done

# ═════════════════════════════════════════════
#  DONE
# ═════════════════════════════════════════════
divider
success "Stats note created: ${DIM}$OUT_FILE${RESET}"
echo -e "  ${MAGENTA}✦${RESET}  $MONTH_NAME $YEAR  ·  Avg mood: ${BOLD}$AVG_MOOD${RESET}  ·  Avg energy: ${BOLD}$AVG_ENERGY${RESET}  ·  Notes: ${BOLD}$NOTE_COUNT${RESET}"
echo ""
