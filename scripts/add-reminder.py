#!/usr/bin/env python3
# add-reminder.py — creates a reminder in a specified iCloud list
# Usage:
#   python3 add-reminder.py "Book dentist" [list] [due_date] [--recurrence yearly|monthly|weekly]
#   python3 add-reminder.py "Book dentist"                           → adds to Inbox
#   python3 add-reminder.py "Book dentist" Health                    → adds to Health
#   python3 add-reminder.py "Car service" Car "2026-04-15"           → with due date
#   python3 add-reminder.py "HMRC call" Money "2026-04-15 14:00"     → with time
#   python3 add-reminder.py "Garden waste" House "2027-03-25" --recurrence yearly

import sys
import time
import EventKit
from datetime import datetime
import Foundation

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


def add_reminder(title: str, list_name: str = "Inbox", due_str: str | None = None,
                 notes: str | None = None, recurrence: str | None = None) -> None:
    """Add a reminder to an iCloud list with optional due date and recurrence.

    Args:
        title: Reminder title.
        list_name: iCloud list name (default: Inbox).
        due_str: Due date string (YYYY-MM-DD or YYYY-MM-DD HH:MM).
        notes: Optional notes text.
        recurrence: Recurrence frequency string (daily/weekly/monthly/yearly).

    Raises:
        SystemExit: If list not found, date invalid, or save fails.
    """
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(EventKit.EKEntityTypeReminder, lambda g, e: None)
    time.sleep(0.5)

    calendars = [c for c in store.calendarsForEntityType_(EventKit.EKEntityTypeReminder)
                 if c.source().title() == "iCloud"]

    target = next((c for c in calendars if c.title().lower() == list_name.lower()), None)
    if not target:
        available = [c.title() for c in calendars]
        print(f"List '{list_name}' not found. Available: {', '.join(available)}")
        sys.exit(1)

    reminder = EventKit.EKReminder.reminderWithEventStore_(store)
    reminder.setTitle_(title)
    reminder.setCalendar_(target)

    if notes:
        reminder.setNotes_(notes)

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
            reminder.setDueDateComponents_(comps)

            if has_time:
                ns_date = Foundation.NSDate.dateWithTimeIntervalSinceReferenceDate_(
                    Foundation.NSCalendar.currentCalendar().dateFromComponents_(comps)
                    .timeIntervalSinceReferenceDate()
                )
                alarm = EventKit.EKAlarm.alarmWithAbsoluteDate_(ns_date)
                reminder.addAlarm_(alarm)

    if recurrence:
        freq = FREQUENCIES.get(recurrence.lower())
        if freq is None:
            print(f"ERROR: Unknown recurrence '{recurrence}'. Use: daily, weekly, monthly, yearly.")
            sys.exit(1)
        rule = EventKit.EKRecurrenceRule.alloc().initRecurrenceWithFrequency_interval_end_(
            freq, 1, None
        )
        reminder.addRecurrenceRule_(rule)

    success = store.saveReminder_commit_error_(reminder, True, None)
    if success:
        due_info = f" (due: {due_str})" if due_str else ""
        recur_info = f" [{recurrence}]" if recurrence else ""
        print(f"Added to {list_name}: {title}{due_info}{recur_info}")
    else:
        print("Failed to save reminder")
        sys.exit(1)


if __name__ == "__main__":
    args = sys.argv[1:]
    if not args:
        print("Usage: add-reminder.py <title> [list] [due_date] [--recurrence daily|weekly|monthly|yearly]")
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

    title = args[0]
    list_name = args[1] if len(args) > 1 else "Inbox"
    due_str = args[2] if len(args) > 2 else None
    add_reminder(title, list_name, due_str, recurrence=recurrence)
