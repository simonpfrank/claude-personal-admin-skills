#!/usr/bin/env python3
# check-staleness.py — returns overdue reminders sorted by days overdue
# Usage: python3 check-staleness.py [list_name ...]
# Default: checks Regular list only
# Output: LIST|TITLE|DAYS_OVERDUE per line, or NONE if nothing overdue

import sys
import time
import EventKit
import Foundation
from datetime import date


def due_date_from_components(dc) -> date | None:
    """Extract a date from EKDateComponents.

    Args:
        dc: EKDateComponents object from a reminder

    Returns:
        date object or None if components are incomplete
    """
    if not dc:
        return None
    try:
        NS_UNSET = 9223372036854775807
        year = dc.year()
        month = dc.month()
        day = dc.day()
        if year and year != NS_UNSET and month and month != NS_UNSET and day and day != NS_UNSET:
            return date(year, month, day)
    except Exception:
        pass
    return None


def check_staleness(list_names: list[str]) -> list[tuple[str, str, int]]:
    """Return overdue incomplete reminders from the given lists.

    Args:
        list_names: Reminder list names to check

    Returns:
        List of (list_name, title, days_overdue) sorted by days_overdue descending
    """
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(
        EventKit.EKEntityTypeReminder, lambda g, e: None
    )
    time.sleep(0.5)

    all_cals = store.calendarsForEntityType_(EventKit.EKEntityTypeReminder)
    target_cals = [c for c in all_cals if c.title() in list_names]

    if not target_cals:
        return []

    pred = store.predicateForIncompleteRemindersWithDueDateStarting_ending_calendars_(
        None, None, target_cals
    )
    reminders = store.remindersMatchingPredicate_(pred)
    if not reminders:
        return []

    today = date.today()
    results = []

    for r in reminders:
        due = due_date_from_components(r.dueDateComponents())
        if not due:
            continue
        days_overdue = (today - due).days
        if days_overdue > 0:
            results.append((r.calendar().title(), r.title(), days_overdue))

    results.sort(key=lambda x: x[2], reverse=True)
    return results


if __name__ == "__main__":
    lists = sys.argv[1:] if len(sys.argv) > 1 else ["Regular"]
    items = check_staleness(lists)
    if not items:
        print("NONE")
    else:
        for list_name, title, days in items:
            print(f"{list_name}|{title}|{days}")
