---
name: priorities
description: >
  View or update Simon's priority whiteboard (max 5 items). Use when Simon says "priorities",
  "what are my priorities", "update priorities", "add a priority", "remove priority",
  "clear done priorities", or during Sunday reviews.
---

View or update the whiteboard — the 3-5 big-picture items that drive what matters this week.

## Step 0: Read config

Read `~/.claude/admin-skills-config.md`:
- `organisation` path under Filing Paths

File: `[organisation]/priorities.md`

## If no changes requested (just viewing)

Read the file and present it cleanly:

```
Your whiteboard (updated [date]):

1. [item]
2. [item]
3. [item]

Next up:
- [item]
```

If items are stale (completed or updated > 7 days ago), flag it:
```
This hasn't been updated since [date]. Want to refresh it?
```

## If adding/removing/updating

1. Read the current file
2. Make the change:
   - **Add**: slot into This Week (max 5 active items). If full, ask what to remove.
   - **Remove/done**: strike through with `~~` and add ✓ Done [today's date]
   - **Promote from Next Up**: move to This Week, remove from Next Up
   - **Clear done**: remove all struck-through items
3. Update the `*Updated:*` line to today's date and day
4. Write the file back
5. Confirm with the new state

## Format rules

- Max 5 active (non-struck) items in This Week
- Each item: bold title + optional brief context after `—`
- Keep struck-through done items until explicitly cleared or Sunday review
- Next Up section for items waiting in the wings

## Sunday review

If this is a Sunday review, suggest:
1. Clear completed items
2. Review what's still active — still the right priorities?
3. Promote from Next Up or add new items
4. Check reminders for anything that should be elevated to a priority
