---
description: >
  Sort Reminders Inbox — assign each item to the right list.
  Use when Simon says "sort tasks", "sort my inbox", "clear my inbox",
  "sort my reminders", "what's in my inbox", or "triage".
---

Sort everything in the Reminders Inbox using a fast click-to-assign UI.

## Step 0: Read config and memory (run in parallel)

**Config** — `~/.claude/admin-skills-config.md`:
- `scripts_dir` — path to scripts
- `reminders.lists` — the full list of reminder lists (use these as the sort options)

**Memory** — `~/.claude/admin-skills-memory.md`:
- Extract `Reminders Routing` hints (keyword → list mappings)

## Step 1: Get inbox items

```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/get-reminders.py Inbox
```

If inbox is empty: "Inbox is clear — nothing to sort." Stop.

Otherwise: "You've got [N] items. Let's sort them."

## Step 2: Present each item via AskUserQuestion

For each inbox item, use the **AskUserQuestion** tool:
- **question**: the item title (trimmed if long)
- **options**: the lists from config (excluding Inbox), ordered so the best match is first

**Option ordering:**
1. If the item title matches a `Reminders Routing` hint → put that list first, labelled "(remembered)"
2. Otherwise order by likely fit based on the item content
3. Always include at the end:
   - **Skip** — leave in Inbox
   - **Done** — mark complete

**Process each answer immediately** before presenting the next item.

## Step 3: Process the answer

**Move to a list:**
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/move-reminder.py "[TITLE_FRAGMENT]" "[LIST]"
```

If Simon adds a due date in follow-up (e.g. "by Friday"):
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/move-reminder.py "[TITLE_FRAGMENT]" "[LIST]" "[DUE_DATE]"
```

**Mark complete:**
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/complete-reminder.py "[TITLE_FRAGMENT]"
```

**Skip:** leave in Inbox, but if Simon adds a due date (e.g. "by Friday"):
```bash
~/.claude/skills-venv/bin/python3 [scripts_dir]/set-due-date.py "[TITLE_FRAGMENT]" "[DUE_DATE]"
```

**Update memory:** if an item was routed to a list and a clear keyword pattern exists (e.g. "GP" → Health), add or confirm the hint in `~/.claude/admin-skills-memory.md` under `Reminders Routing`.

## Step 4: Finish

```
Done — [N] sorted, [M] skipped.
```
