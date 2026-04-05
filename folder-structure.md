# Folder Structure — Multi-Machine Setup

This system is designed to work across multiple Macs using iCloud Drive to keep skills in sync. Here's how the pieces fit together.

## What lives where

### This repo (cloned to each machine)

```
~/Documents/dev/skills/admin/
├── skills/                         ← skill source files
│   ├── daily-checkin/daily-checkin.md
│   ├── email-scan/email-scan.md
│   ├── sort-tasks/sort-tasks.md
│   ├── remind-me/remind-me.md
│   ├── nudge/nudge.md
│   ├── priorities/priorities.md
│   ├── help-me/help-me.md
│   ├── messages/messages.md
│   └── admin/admin.md
├── scripts/                        ← Python + AppleScript helpers
│   ├── *.py
│   └── *.applescript
├── admin-skills-config.example.md  ← config template
├── settings.example.json           ← permissions template
├── CLAUDE.md                       ← coding standards
└── README.md
```

### Claude Code config (`~/.claude/` on each machine)

```
~/.claude/
├── skills/                         ← promoted skills (Claude Code reads these)
│   ├── daily-checkin/SKILL.md      ← copied from repo
│   ├── email-scan/SKILL.md
│   ├── sort-tasks/SKILL.md
│   ├── remind-me/SKILL.md
│   ├── nudge/SKILL.md
│   ├── priorities/SKILL.md
│   ├── help-me/SKILL.md
│   ├── messages/SKILL.md
│   └── admin/SKILL.md
├── skills-venv/                    ← Python venv (pyobjc, pdfplumber, python-docx)
├── admin-skills-config.md          ← personal config (not in repo)
├── admin-skills-memory.md          ← learned preferences (not in repo)
└── settings.json                   ← permissions (not in repo — use settings.example.json as template)
```

### Personal data (synced via iCloud)

```
~/Documents/organisation/           ← iCloud Drive (syncs across devices)
├── priorities.md                   ← priority whiteboard
├── .last-email-scan                ← timestamp of last email scan
└── ...

~/Library/Mobile Documents/com~apple~CloudDocs/Documents/
└── Claude-Inbox/                   ← letter photos from iPhone Shortcut
    └── processed/                  ← processed letters (moved here after filing)
```

### Document filing (local)

```
~/Documents/
├── Health/
│   └── Lisa/                       ← e.g. wheelchair-service-appointment-2026-04-23.jpg
├── Car/
├── Money/
├── Tax/
├── House/
└── Personal/
```

## Setting up a new machine

1. **Clone the repo** to `~/Documents/dev/skills/admin/`

2. **Create the venv:**
   ```bash
   python3 -m venv ~/.claude/skills-venv
   ~/.claude/skills-venv/bin/pip install pyobjc-framework-EventKit pyobjc-framework-Contacts pdfplumber python-docx
   ```

3. **Copy config from template:**
   ```bash
   cp admin-skills-config.example.md ~/.claude/admin-skills-config.md
   ```
   Edit it with your paths and account names.

4. **Copy settings from template:**
   ```bash
   cp settings.example.json ~/.claude/settings.json
   ```
   Replace `/path/to/your/skills/admin/scripts/` with your actual repo path, and `YOUR_USERNAME` with your macOS username.

5. **Promote skills:**
   ```bash
   for skill in daily-checkin email-scan sort-tasks remind-me nudge priorities help-me messages admin; do
       mkdir -p ~/.claude/skills/$skill
       cp skills/$skill/*.md ~/.claude/skills/$skill/SKILL.md
   done
   ```

6. **Create Reminders lists** in Apple Reminders (iCloud):
   Inbox, House, Car, Money, Health, Personal, Regular, Maybe, Waiting, Nudges

7. **Test:**
   ```bash
   claude
   > /daily-checkin
   ```

## Keeping machines in sync

- **Skills:** after editing a skill in the repo, re-run the promote step (step 5) on each machine
- **Config:** `admin-skills-config.md` is per-machine (paths differ), but the structure is the same
- **Memory:** `admin-skills-memory.md` is per-machine — learned preferences don't sync automatically. You could symlink it to iCloud Drive if you want shared memory
- **Reminders, Calendar, Contacts:** sync via iCloud automatically
- **Email:** Mail.app syncs via Exchange/IMAP — same view on all machines
- **Nudge agents:** only install on ONE machine (`bash scripts/install-nudge-agents.sh`) to avoid duplicate notifications

## iPhone integration

- **Reminders + Calendar** sync via iCloud — changes made by scripts appear on the phone immediately
- **Letter capture:** iPhone Shortcut "Snap Letter" saves photos to `iCloud Drive/Documents/Claude-Inbox/`, processed by Claude Code on the Mac
- **Siri:** "Hey Siri, remind me to..." adds to the Reminders Inbox, sorted later via `/sort-tasks`
