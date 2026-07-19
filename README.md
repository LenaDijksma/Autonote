# ✦ AutoNote

A minimal bash script for creating and maintaining daily notes in your [Obsidian](https://obsidian.md) vault from the terminal — one command, a few prompts, done.

---

## What it does

- Creates one note per day in your vault, named `YYYY-MM-DD-AutoNote.md`
- Sorts notes automatically into `AutoNote/YEAR/MONTH/` subfolders
- If you run it again on the same day, it **appends** a new timestamped section instead of creating a duplicate
- Backs up the existing note before appending, so nothing is ever lost
- Logs every entry to a central `autonote.md` index file and keeps a running total count
- Auto-creates `autonote.md` on first run if it doesn't exist yet

Each note includes:
- YAML frontmatter (title, date, mood, energy, focus, plans)
- A `[[autonote]]` backlink to your index
- Pre-built sections for Focus, Plans, Notes, and Links

---

## Files

```
newnote.sh    — the main script
install.sh    — installs newnote to ~/.local/bin so you can run it anywhere
README.md     — this file
```

---

## Installation

**1. Make both scripts executable:**
```bash
chmod +x install.sh newnote.sh
```

**2. Run the installer:**
```bash
./install.sh
```

The installer will:
- Copy `newnote` to `~/.local/bin`
- Check whether `~/.local/bin` is on your PATH and tell you what to do if not
- Print the exact lines you need to add to your shell config if needed

**3. Reload your shell (if PATH was updated):**
```bash
source ~/.bashrc
# or
source ~/.zshrc
```

---

## Configuration

Open the installed script and fill in the two required paths near the top:

```bash
nano ~/.local/bin/newnote
```

| Variable | What it is | Example |
|---|---|---|
| `AUTONOTE_FOLDER` | Folder where notes are saved | `$HOME/Documents/MyVault/AutoNote` |
| `AUTONOTE_INDEX` | Your `autonote.md` index file | `$HOME/Documents/MyVault/autonote.md` |

Notes are saved inside `AUTONOTE_FOLDER` under `YEAR/MONTH/`, e.g.:
```
AutoNote/
  2026/
    03/
      2026-03-10-AutoNote.md
      .bak/
        2026-03-10-AutoNote_14-35.bak
```

---

## Usage

```bash
newnote
```

That's it. The script will prompt you for:

| Prompt | Description |
|---|---|
| Mood | How you're feeling |
| Energy (1-5) | Your energy level |
| Current focus | What you're working on right now |
| Plans | What you intend to do |

**First run of the day** — creates a new note.  
**Any subsequent run that day** — backs up the existing note, then appends a new section timestamped with the current time.

---

## Vault structure

Your `autonote.md` index will look like this over time:

```markdown
# AutoNote Index

## Log

- 2026-03-10 09:14 -- [[2026-03-10-AutoNote]]
- 2026-03-10 14:35 -- [[2026-03-10-AutoNote]]
- 2026-03-11 08:50 -- [[2026-03-11-AutoNote]]

Total notes: 3
```

Each `[[link]]` is a valid Obsidian internal link you can click to jump straight to that note.

---

## Backups

Every time you append to an existing note, a backup is saved at:
```
AutoNote/YEAR/MONTH/.bak/YYYY-MM-DD-AutoNote_HH-MM.bak
```

Multiple appends in one day each get their own timestamped backup. These are hidden folders (prefixed with `.`) so they won't clutter your Obsidian file browser.

---

## Updating the script

To edit or update the script after installation:
```bash
nano ~/.local/bin/newnote
```

To reinstall a new version (after downloading an update):
```bash
./install.sh
```
The installer will overwrite the existing version.

---

## Uninstall

```bash
rm ~/.local/bin/newnote
```

Your notes and `autonote.md` are untouched — the script never deletes vault content.
