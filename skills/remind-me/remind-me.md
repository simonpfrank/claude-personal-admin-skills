---
name: remind-me
description: >
  Quick capture to Apple Reminders Inbox. Use when Simon says "remind me to", "add a reminder",
  "note this down", or names a task he wants to save for later.
---

Add an item to Simon's Reminders or Calendar without breaking flow. Fast — one question max.

## Step 0: Read config

Read `~/.claude/admin-skills-config.md`:
- `scripts_dir` — path to scripts
- `reminders.lists` — valid list names (use these when Simon names a list)

## Parse the request

Extract from Simon's words:
- **Title**: the task or thing to remember
- **Type**: reminder or calendar event? If Simon says "calendar entry", "event", "block out", or gives a date range → calendar event. Otherwise → reminder.
- **List** (optional, reminders only): if he names a list, check it against `reminders.lists` from config and use it. Otherwise default to **Inbox**.
- **Due date** (optional): if he gives a date or time, convert to `YYYY-MM-DD` or `YYYY-MM-DD HH:MM`

If the title is obvious, don't ask — just add it. Only ask if genuinely ambiguous.

## Add a reminder

```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/add-reminder.py "[TITLE]" "[LIST]" "[DUE_DATE]"
```
(prefix with `~/.claude/skills-venv/bin/python3`. Omit due date if none given.)

## Add a calendar event

```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/add-calendar-event.py "[TITLE]" "[START]" "[END]"
```

- All-day: `"2026-06-01" "2026-06-05"`
- Timed: `"2026-04-09 14:00" "2026-04-09 15:30"`

## Confirm

One line:
```
Added: [title] → [list][, due: date if set]
```

## Examples

"capture book dentist"
→ `add-reminder.py "Book dentist" "Inbox"`
→ "Added: Book dentist → Inbox"

"remind me to call the garage next Friday"
→ `add-reminder.py "Call the garage" "Inbox" "2026-03-27"`
→ "Added: Call the garage → Inbox, due: 2026-03-27"

"add car MOT to Car list"
→ `add-reminder.py "Car MOT" "Car"`
→ "Added: Car MOT → Car"
