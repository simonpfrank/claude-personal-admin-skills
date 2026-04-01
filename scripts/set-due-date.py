#!/usr/bin/env python3
# set-due-date.py — sets or clears the due date on a reminder by name fragment
# Usage:
#   python3 set-due-date.py "Book dentist" "2026-04-15"
#   python3 set-due-date.py "Book dentist" "2026-04-15 09:00"
#   python3 set-due-date.py "Book dentist" clear

import sys
import time
import EventKit
import Foundation
from datetime import datetime

FREQUENCIES = {
    "daily": EventKit.EKRecurrenceFrequencyDaily,
    "weekly": EventKit.EKRecurrenceFrequencyWeekly,
    "monthly": EventKit.EKRecurrenceFrequencyMonthly,
    "yearly": EventKit.EKRecurrenceFrequencyYearly,
}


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


def set_due_date(search_term: str, due_str: str, recurrence: str | None = None) -> None:
    """Find a reminder by name fragment and set or clear its due date and recurrence.

    Args:
        search_term: Fragment to match against reminder titles (case-insensitive).
        due_str: Date string (YYYY-MM-DD or YYYY-MM-DD HH:MM) or 'clear'.
        recurrence: Optional recurrence frequency (daily/weekly/monthly/yearly).

    Raises:
        SystemExit: If no matching reminder is found or date is invalid.
    """
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(EventKit.EKEntityTypeReminder, lambda g, e: None)
    time.sleep(0.5)

    calendars = [c for c in store.calendarsForEntityType_(EventKit.EKEntityTypeReminder)
                 if c.source().title() == "iCloud"]

    clearing = due_str.lower() == "clear"
    dt, has_time = (None, False) if clearing else parse_date(due_str)

    if not clearing and dt is None:
        print(f"ERROR: Invalid date '{due_str}'. Use YYYY-MM-DD or YYYY-MM-DD HH:MM or 'clear'.")
        sys.exit(1)

    recurrence_rule = None
    if recurrence:
        freq = FREQUENCIES.get(recurrence.lower())
        if freq is None:
            print(f"ERROR: Unknown recurrence '{recurrence}'. Use: daily, weekly, monthly, yearly.")
            sys.exit(1)
        recurrence_rule = EventKit.EKRecurrenceRule.alloc().initRecurrenceWithFrequency_interval_end_(
            freq, 1, None
        )

    for cal in calendars:
        predicate = store.predicateForIncompleteRemindersWithDueDateStarting_ending_calendars_(
            None, None, [cal]
        )
        reminders = store.remindersMatchingPredicate_(predicate)
        if not reminders:
            continue
        for r in reminders:
            if search_term.lower() in r.title().lower():
                if clearing:
                    r.setDueDateComponents_(None)
                    r.setAlarms_(None)
                    r.setRecurrenceRules_(None)
                    store.saveReminder_commit_error_(r, True, None)
                    print(f"Cleared due date on '{r.title()}'")
                else:
                    comps = Foundation.NSDateComponents.alloc().init()
                    comps.setYear_(dt.year)
                    comps.setMonth_(dt.month)
                    comps.setDay_(dt.day)
                    if has_time:
                        comps.setHour_(dt.hour)
                        comps.setMinute_(dt.minute)
                    r.setDueDateComponents_(comps)
                    if recurrence_rule:
                        r.setRecurrenceRules_(None)
                        r.addRecurrenceRule_(recurrence_rule)
                    store.saveReminder_commit_error_(r, True, None)
                    recur_info = f" [{recurrence}]" if recurrence else ""
                    print(f"Set due date on '{r.title()}' → {due_str}{recur_info}")
                return

    print(f"ERROR: Not found: {search_term}")
    sys.exit(1)


if __name__ == "__main__":
    args = sys.argv[1:]
    if len(args) < 2:
        print("Usage: set-due-date.py <name fragment> <YYYY-MM-DD | YYYY-MM-DD HH:MM | clear> [--recurrence daily|weekly|monthly|yearly]")
        sys.exit(1)

    recurrence = None
    if "--recurrence" in args:
        idx = args.index("--recurrence")
        if idx + 1 < len(args):
            recurrence = args[idx + 1]
            args = args[:idx] + args[idx + 2:]
        else:
            print("ERROR: --recurrence requires a value (daily/weekly/monthly/yearly)")
            sys.exit(1)

    set_due_date(args[0], args[1], recurrence)
