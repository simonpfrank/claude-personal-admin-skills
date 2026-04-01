#!/usr/bin/env python3
# move-reminder.py — moves a reminder to a different iCloud list by name fragment
# Usage: python3 move-reminder.py "Book dentist" Health
# Also supports setting a due date: python3 move-reminder.py "Book dentist" Health "2026-04-15"

import sys
import time
import EventKit
from datetime import datetime
import Foundation

def parse_date(date_str: str) -> tuple[datetime | None, bool]:
    """Parse a date string into a datetime and whether it includes a time.

    Args:
        date_str: Date string in YYYY-MM-DD or YYYY-MM-DD HH:MM format.

    Returns:
        Tuple of (datetime or None, has_time bool).
    """
    for fmt in ("%Y-%m-%d %H:%M", "%Y-%m-%d"):
        try:
            return datetime.strptime(date_str, fmt), " " in date_str
        except ValueError:
            pass
    return None, False


def move_reminder(search_term: str, target_list_name: str, due_str: str | None = None) -> None:
    """Move a reminder to a different list, optionally setting a due date.

    Args:
        search_term: Fragment to match against reminder titles (case-insensitive).
        target_list_name: Name of the destination iCloud list.
        due_str: Optional due date (YYYY-MM-DD or YYYY-MM-DD HH:MM).

    Raises:
        SystemExit: If list or reminder not found.
    """
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(EventKit.EKEntityTypeReminder, lambda g, e: None)
    time.sleep(0.5)

    calendars = [c for c in store.calendarsForEntityType_(EventKit.EKEntityTypeReminder)
                 if c.source().title() == "iCloud"]

    target = next((c for c in calendars if c.title().lower() == target_list_name.lower()), None)
    if not target:
        available = [c.title() for c in calendars]
        print(f"List '{target_list_name}' not found. Available: {', '.join(available)}")
        sys.exit(1)

    for cal in calendars:
        predicate = store.predicateForIncompleteRemindersWithDueDateStarting_ending_calendars_(
            None, None, [cal]
        )
        reminders = store.remindersMatchingPredicate_(predicate)
        if not reminders:
            continue
        for r in reminders:
            if search_term.lower() in r.title().lower():
                old_list = r.calendar().title()
                r.setCalendar_(target)

                if due_str:
                    dt, has_time = parse_date(due_str)
                    if dt:
                        comps = Foundation.NSDateComponents.alloc().init()
                        comps.setYear_(dt.year)
                        comps.setMonth_(dt.month)
                        comps.setDay_(dt.day)
                        if has_time:
                            comps.setHour_(dt.hour)
                            comps.setMinute_(dt.minute)
                        r.setDueDateComponents_(comps)

                store.saveReminder_commit_error_(r, True, None)
                due_info = f" (due: {due_str})" if due_str else ""
                print(f"Moved '{r.title()}' from {old_list} → {target_list_name}{due_info}")
                return

    print(f"ERROR: Not found: {search_term}")
    sys.exit(1)

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: move-reminder.py <name fragment> <target list> [due_date]")
        sys.exit(1)
    search = sys.argv[1]
    target = sys.argv[2]
    due = sys.argv[3] if len(sys.argv) > 3 else None
    move_reminder(search, target, due)
