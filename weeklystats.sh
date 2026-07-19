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
echo -e "  ${MAGENTA}${BOLD}✦ WeeklyStats${RESET}  ${DIM}$TIMESTAMP${RESET}"
divider
echo ""

# ═════════════════════════════════════════════
#  DETERMINE WEEK — default to current, allow offset
#  Usage: weeklystats [weeks_ago]  e.g. weeklystats 1 = last week
# ═════════════════════════════════════════════
WEEKS_AGO=${1:-0}

# Find Monday of the target week robustly:
# 1. Get the day-of-week of today (1=Mon … 7=Sun)
# 2. Subtract (dow-1) to rewind to this week's Monday
# 3. Then subtract WEEKS_AGO*7 to go further back
DOW=$(date +"%u")
DAYS_BACK=$(( (DOW - 1) + (WEEKS_AGO * 7) ))
MONDAY=$(date -d "$DAYS_BACK days ago" +"%Y-%m-%d")

SUNDAY=$(date -d "$MONDAY + 6 days" +"%Y-%m-%d")
YEAR=$(date -d "$MONDAY" +"%Y")
MONTH=$(date -d "$MONDAY" +"%m")
WEEK_NUM=$(date -d "$MONDAY" +"%V")

info "Week ${BOLD}$WEEK_NUM${RESET}  ·  ${BOLD}$MONDAY${RESET} → ${BOLD}$SUNDAY${RESET}"
echo ""

# ═════════════════════════════════════════════
#  COLLECT DATA FOR EACH DAY
# ═════════════════════════════════════════════
DAY_NAMES=("monday" "tuesday" "wednesday" "thursday" "friday" "saturday" "sunday")
MOOD_DATA=()
ENERGY_DATA=()
FOUND_ANY=0

for i in $(seq 0 6); do
  DAY=$(date -d "$MONDAY + $i days" +"%Y-%m-%d")
  DAY_YEAR=$(date -d "$DAY" +"%Y")
  DAY_MONTH=$(date -d "$DAY" +"%m")
  NOTE="$AUTONOTE_DIR/$DAY_YEAR/$DAY_MONTH/$DAY-AutoNote.md"

  if [[ -f "$NOTE" ]]; then
    MOOD=$(grep -m1 "^mood:" "$NOTE" | sed 's/mood: *"\?\([^"]*\)"\?/\1/' | tr -d ' ')
    ENERGY=$(grep -m1 "^energy:" "$NOTE" | sed 's/energy: *//' | tr -d ' ')

    # Default to 0 if not numeric
    [[ "$MOOD" =~ ^[0-9]+$ ]]   || MOOD=0
    [[ "$ENERGY" =~ ^[0-9]+$ ]] || ENERGY=0

    MOOD_DATA+=("$MOOD")
    ENERGY_DATA+=("$ENERGY")
    FOUND_ANY=1
    info "${DAY_NAMES[$i]^}: mood=${BOLD}$MOOD${RESET} energy=${BOLD}$ENERGY${RESET}"
  else
    MOOD_DATA+=(0)
    ENERGY_DATA+=(0)
    info "${DIM}${DAY_NAMES[$i]^}: no note${RESET}"
  fi
done

echo ""

if [[ $FOUND_ANY -eq 0 ]]; then
  warn "No AutoNotes found for this week."
  echo ""
  exit 0
fi

# ═════════════════════════════════════════════
#  CALCULATE AVERAGES (non-zero days only)
# ═════════════════════════════════════════════
MOOD_SUM=0; MOOD_COUNT=0
ENERGY_SUM=0; ENERGY_COUNT=0

for i in $(seq 0 6); do
  M=${MOOD_DATA[$i]}
  E=${ENERGY_DATA[$i]}
  if [[ $M -gt 0 ]]; then MOOD_SUM=$((MOOD_SUM+M)); ((MOOD_COUNT++)); fi
  if [[ $E -gt 0 ]]; then ENERGY_SUM=$((ENERGY_SUM+E)); ((ENERGY_COUNT++)); fi
done

AVG_MOOD=$(awk "BEGIN {printf \"%.1f\", ($MOOD_COUNT > 0 ? $MOOD_SUM/$MOOD_COUNT : 0)}")
AVG_ENERGY=$(awk "BEGIN {printf \"%.1f\", ($ENERGY_COUNT > 0 ? $ENERGY_SUM/$ENERGY_COUNT : 0)}")

# ═════════════════════════════════════════════
#  FORMAT CHART DATA ARRAYS
# ═════════════════════════════════════════════
MOOD_SERIES=$(IFS=', '; echo "${MOOD_DATA[*]}")
ENERGY_SERIES=$(IFS=', '; echo "${ENERGY_DATA[*]}")

# ═════════════════════════════════════════════
#  DETERMINE OUTPUT PATH
# ═════════════════════════════════════════════
OUT_DIR="$AUTONOTE_DIR/$YEAR/$MONTH"
mkdir -p "$OUT_DIR"
OUT_FILE="$OUT_DIR/week-$WEEK_NUM-$YEAR-stats.md"

# ═════════════════════════════════════════════
#  WRITE NOTE
# ═════════════════════════════════════════════
cat > "$OUT_FILE" << EOF
---
title: "Week $WEEK_NUM · $YEAR Stats"
date: $TIMESTAMP
week: $WEEK_NUM
year: $YEAR
avg_mood: $AVG_MOOD
avg_energy: $AVG_ENERGY
---

# ✦ Week $WEEK_NUM · $YEAR

> $MONDAY → $SUNDAY

---

## · Overview

| | Average |
|---|---|
| **Mood** | $AVG_MOOD / 10 |
| **Energy** | $AVG_ENERGY / 5 |

---

## · Chart

\`\`\`chart
type: line
labels: [monday, tuesday, wednesday, thursday, friday, saturday, sunday]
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

## · Daily Notes

EOF

for i in $(seq 0 6); do
  DAY=$(date -d "$MONDAY + $i days" +"%Y-%m-%d")
  DAY_YEAR=$(date -d "$DAY" +"%Y")
  DAY_MONTH=$(date -d "$DAY" +"%m")
  NOTE_TITLE="$DAY-AutoNote"

  if [[ -f "$AUTONOTE_DIR/$DAY_YEAR/$DAY_MONTH/$DAY-AutoNote.md" ]]; then
    echo "- [[$NOTE_TITLE]] · mood: ${MOOD_DATA[$i]} · energy: ${ENERGY_DATA[$i]}" >> "$OUT_FILE"
  else
    echo "- ${DAY_NAMES[$i]^} · *(no note)*" >> "$OUT_FILE"
  fi
done

echo "" >> "$OUT_FILE"

# ═════════════════════════════════════════════
#  DONE
# ═════════════════════════════════════════════
divider
success "Stats note created: ${DIM}$OUT_FILE${RESET}"
echo -e "  ${MAGENTA}✦${RESET}  Avg mood: ${BOLD}$AVG_MOOD${RESET}  ·  Avg energy: ${BOLD}$AVG_ENERGY${RESET}"
echo ""
