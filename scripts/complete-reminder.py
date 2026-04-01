#!/usr/bin/env python3
# complete-reminder.py — marks a reminder complete by name fragment
# Usage: python3 complete-reminder.py "tax return"

import sys
import time
import EventKit

def complete(search_term: str) -> None:
    """Mark a reminder as complete by name fragment.

    Args:
        search_term: Fragment to match against reminder titles (case-insensitive).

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
                r.setCompleted_(True)
                store.saveReminder_commit_error_(r, True, None)
                print(f"Completed: {r.title()}")
                return

    print(f"ERROR: Not found: {search_term}")
    sys.exit(1)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: complete-reminder.py <name fragment>")
        sys.exit(1)
    complete(" ".join(sys.argv[1:]))
