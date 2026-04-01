#!/usr/bin/env python3
# get-calendar.py
# Returns today's events from iCloud Calendar
# Usage:
#   Today:          python3 get-calendar.py
#   Specific date:  python3 get-calendar.py 2026-04-09
#   Tomorrow:       python3 get-calendar.py tomorrow
#   Next N days:    python3 get-calendar.py --days 3
#   Named calendar: python3 get-calendar.py --calendar "Work"

import sys
import time
import EventKit
from datetime import datetime, timedelta
from Foundation import NSDate


def get_events(target_date: datetime | None = None, days: int = 1,
               calendar_name: str | None = None) -> None:
    """Print calendar events for the given date range.

    Args:
        target_date: Start date (defaults to today at midnight).
        days: Number of days to show.
        calendar_name: If given, only show events from this calendar.
            If None, shows all iCloud calendars.
    """
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(EventKit.EKEntityTypeEvent, lambda g, e: None)
    time.sleep(0.5)

    if target_date is None:
        target_date = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)

    end_date = target_date.replace(hour=23, minute=59) + timedelta(days=days - 1)

    start_ns = NSDate.dateWithTimeIntervalSince1970_(target_date.timestamp())
    end_ns = NSDate.dateWithTimeIntervalSince1970_(end_date.timestamp())

    all_cals = store.calendarsForEntityType_(EventKit.EKEntityTypeEvent)
    if calendar_name:
        calendars = [c for c in all_cals if c.title() == calendar_name]
    else:
        calendars = [c for c in all_cals if c.source().title() == "iCloud"]

    predicate = store.predicateForEventsWithStartDate_endDate_calendars_(start_ns, end_ns, calendars)
    events = store.eventsMatchingPredicate_(predicate)

    if not events:
        print("No events")
        return

    for ev in sorted(events, key=lambda x: x.startDate().timeIntervalSince1970()):
        if ev.isAllDay():
            print(f"All day — {ev.title()}")
        else:
            ts = ev.startDate().timeIntervalSince1970()
            dt = datetime.fromtimestamp(ts)
            print(f"{dt.strftime('%H:%M')} — {ev.title()}")


if __name__ == "__main__":
    args = sys.argv[1:]
    days = 1
    target = None
    calendar_name = None

    # Extract --days N
    if "--days" in args:
        idx = args.index("--days")
        days = int(args[idx + 1])
        args = args[:idx] + args[idx + 2:]

    # Extract --calendar "Name"
    if "--calendar" in args:
        idx = args.index("--calendar")
        calendar_name = args[idx + 1]
        args = args[:idx] + args[idx + 2:]

    if args:
        if args[0].lower() == "tomorrow":
            target = (datetime.now() + timedelta(days=1)).replace(hour=0, minute=0, second=0, microsecond=0)
        else:
            target = datetime.strptime(args[0], "%Y-%m-%d")

    get_events(target, days, calendar_name)
