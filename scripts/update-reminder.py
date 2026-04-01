#!/usr/bin/env python3
# update-reminder.py — finds a reminder by name fragment and updates title/notes
# Usage:
#   python3 update-reminder.py "tax return" --title "New title"
#   python3 update-reminder.py "tax return" --notes "Updated notes"
#   python3 update-reminder.py "tax return" --title "New title" --notes "New notes"
#   python3 update-reminder.py "tax return" --append-notes "Additional info"

import sys
import time
import argparse
import EventKit

def update_reminder(search_term: str, new_title: str | None = None,
                    new_notes: str | None = None, append_notes: str | None = None) -> None:
    """Find a reminder by name fragment and update its title or notes.

    Args:
        search_term: Fragment to match against reminder titles (case-insensitive).
        new_title: Replacement title, if any.
        new_notes: Replacement notes, if any.
        append_notes: Text to append to existing notes, if any.

    Raises:
        SystemExit: If no matching reminder is found.
    """
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(EventKit.EKEntityTypeReminder, lambda g, e: None)
    time.sleep(0.5)

    calendars = [c for c in store.calendarsForEntityType_(EventKit.EKEntityTypeReminder)
                 if c.source().title() == "iCloud"]

    for cal in calendars:
        predicate = store.predicateForIncompleteRemindersWithDueDateStarting_ending_calendars_(
            None, None, [cal]
        )
        reminders = store.remindersMatchingPredicate_(predicate)
        if not reminders:
            continue
        for r in reminders:
            if search_term.lower() in r.title().lower():
                old_title = r.title()
                if new_title:
                    r.setTitle_(new_title)
                if new_notes:
                    r.setNotes_(new_notes)
                if append_notes:
                    existing = r.notes() or ""
                    if existing:
                        r.setNotes_(existing + "\n" + append_notes)
                    else:
                        r.setNotes_(append_notes)
                store.saveReminder_commit_error_(r, True, None)
                title_info = f" → {r.title()}" if new_title else ""
                print(f"Updated: {old_title}{title_info} ({cal.title()})")
                return

    print(f"Not found: {search_term}")
    sys.exit(1)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("search", help="Name fragment to find")
    parser.add_argument("--title", help="New title")
    parser.add_argument("--notes", help="Replace notes")
    parser.add_argument("--append-notes", help="Append to existing notes")
    args = parser.parse_args()
    update_reminder(args.search, args.title, args.notes, args.append_notes)
