#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

success() { echo -e "  ${GREEN}✦${RESET}  $1"; }
error()   { echo -e "  ${RED}✗${RESET}  $1"; }
info()    { echo -e "  ${CYAN}→${RESET}  $1"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="$HOME/.local/bin"

echo ""
echo -e "  ${BOLD}✦ Vault Tools Installer${RESET}"
echo -e "  ${DIM}────────────────────────────────────${RESET}"
echo ""

# ── Create ~/.local/bin if needed ────────────
if [[ ! -d "$INSTALL_DIR" ]]; then
  mkdir -p "$INSTALL_DIR"
  success "Created $INSTALL_DIR"
fi

# ── Install each script ───────────────────────
install_script() {
  local SRC="$SCRIPT_DIR/$1"
  local DEST="$INSTALL_DIR/$2"
  if [[ ! -f "$SRC" ]]; then
    error "$1 not found — skipping."
    return
  fi
  cp "$SRC" "$DEST"
  chmod +x "$DEST"
  success "Installed ${BOLD}$2${RESET} → ${DIM}$DEST${RESET}"
}

install_script "quickcapture.sh"    "qc"
install_script "newnote.sh"         "newnote"
install_script "taskdump.sh"        "taskdump"
install_script "taskclean.sh"       "taskclean"
install_script "notelinker.sh"      "notelinker"
install_script "linkcheck.sh"       "linkcheck"
install_script "frontmatterfix.sh"  "frontmatterfix"
install_script "finishtask.sh"      "finishtask"
install_script "vaultstats.sh"      "vaultstats"
install_script "tagmap.sh"          "tagmap"
install_script "weeklystats.sh"     "weeklystats"
install_script "monthlystats.sh"    "monthlystats"

# ── PATH check ───────────────────────────────
echo ""
if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
  info "~/.local/bin is not on your PATH yet."
  echo ""
  echo -e "  ${DIM}For bash:${RESET}"
  echo -e "      ${BOLD}echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc${RESET}"
  echo ""
  echo -e "  ${DIM}For fish:${RESET}"
  echo -e "      ${BOLD}fish_add_path ~/.local/bin${RESET}"
  echo ""
else
  success "~/.local/bin is already on your PATH."
fi

# ── Config reminder ───────────────────────────
echo ""
info "Config reminder — open each script and verify these variables:"
echo ""
echo -e "  ${CYAN}quickcapture${RESET}    INBOX_FILE"
  echo -e "  ${CYAN}newnote${RESET}         AUTONOTE_FOLDER, AUTONOTE_INDEX"
echo -e "  ${CYAN}taskdump${RESET}        TASKS_FILE"
echo -e "  ${CYAN}taskclean${RESET}       TASKS_FILE, FINISHED_FILE, DAYS_OLD"
echo -e "  ${CYAN}finishtask${RESET}      TASKS_FILE"
echo -e "  ${CYAN}notelinker${RESET}      VAULT"
  echo -e "  ${CYAN}linkcheck${RESET}       VAULT, SKIP_DIRS"
echo -e "  ${CYAN}frontmatterfix${RESET}  VAULT, SKIP_DIRS"
echo -e "  ${CYAN}vaultstats${RESET}      VAULT, SKIP_DIRS"
  echo -e "  ${CYAN}tagmap${RESET}          VAULT, SKIP_DIRS"
echo -e "  ${CYAN}weeklystats${RESET}     AUTONOTE_DIR"
echo -e "  ${CYAN}monthlystats${RESET}    AUTONOTE_DIR"
echo ""
success "All done."
echo ""
