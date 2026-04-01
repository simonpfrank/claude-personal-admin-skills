#!/usr/bin/env python3
# get-reminders.py
# Returns incomplete reminders from iCloud lists
# Usage:
#   All lists:        python3 get-reminders.py
#   Specific list:    python3 get-reminders.py Money
#   With due dates:   python3 get-reminders.py --due-only

import sys
import time
import EventKit
from datetime import datetime

def get_reminders(list_filter: str | None = None, due_only: bool = False) -> None:
    """Print incomplete reminders from iCloud lists.

    Args:
        list_filter: If given, only show reminders from this list.
        due_only: If True, only show reminders with a due date set.
    """
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(EventKit.EKEntityTypeReminder, lambda g, e: None)
    time.sleep(0.5)

    calendars = store.calendarsForEntityType_(EventKit.EKEntityTypeReminder)
    icloud_lists = [c for c in calendars if c.source().title() == "iCloud"]

    if list_filter:
        icloud_lists = [c for c in icloud_lists if c.title().lower() == list_filter.lower()]
        if not icloud_lists:
            print(f"List '{list_filter}' not found")
            sys.exit(1)

    output = []
    for cal in icloud_lists:
        predicate = store.predicateForIncompleteRemindersWithDueDateStarting_ending_calendars_(
            None, None, [cal]
        )
        reminders = store.remindersMatchingPredicate_(predicate)
        if not reminders:
            continue

        items = []
        for r in reminders:
            dc = r.dueDateComponents()
            due_str = None
            if dc:
                try:
                    year = dc.year()
                    month = dc.month()
                    day = dc.day()
                    hour = dc.hour()
                    minute = dc.minute()
                    NS_UNSET = 9223372036854775807
                    if year and year != NS_UNSET and month and month != NS_UNSET and day and day != NS_UNSET:
                        if hour and hour != NS_UNSET and minute and minute != NS_UNSET:
                            due_str = f"{year}-{month:02d}-{day:02d} {hour:02d}:{minute:02d}"
                        else:
                            due_str = f"{year}-{month:02d}-{day:02d}"
                except (ValueError, TypeError, AttributeError):
                    pass

            if due_only and not due_str:
                continue

            line = r.title()
            if due_str:
                line += f" | due: {due_str}"
            items.append(line)

        if items:
            output.append(f"### {cal.title()}")
            output.extend(items)
            output.append("")

    print("\n".join(output))

if __name__ == "__main__":
    args = sys.argv[1:]
    due_only = "--due-only" in args
    args = [a for a in args if not a.startswith("--")]
    list_filter = args[0] if args else None
    get_reminders(list_filter, due_only)
