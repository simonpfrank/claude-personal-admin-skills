#!/usr/bin/env python3
# add-calendar-event.py
# Creates a calendar event in iCloud Calendar
# Usage:
#   Timed:    python3 add-calendar-event.py "Meeting" "2026-04-09 14:00" "2026-04-09 15:30"
#   All-day:  python3 add-calendar-event.py "Sailing" "2026-06-01" "2026-06-05"
#   Named:    python3 add-calendar-event.py "Meeting" "2026-04-09 14:00" "2026-04-09 15:30" --calendar "Work"

import sys
import time
import EventKit
from datetime import datetime, timedelta
from Foundation import NSDate


def add_event(title: str, start_str: str, end_str: str,
              calendar_name: str | None = None) -> None:
    """Create a calendar event.

    Args:
        title: Event title.
        start_str: Start date/time (YYYY-MM-DD for all-day, YYYY-MM-DD HH:MM for timed).
        end_str: End date/time (same format as start_str).
        calendar_name: Calendar name to use. Defaults to first iCloud calendar.

    Raises:
        SystemExit: If no matching calendar found or save fails.
    """
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(EventKit.EKEntityTypeEvent, lambda g, e: None)
    time.sleep(0.5)

    all_day = len(start_str) <= 10

    if all_day:
        start_dt = datetime.strptime(start_str, "%Y-%m-%d")
        # All-day end: midnight of the day after (EventKit convention)
        end_dt = datetime.strptime(end_str, "%Y-%m-%d") + timedelta(days=1)
    else:
        start_dt = datetime.strptime(start_str, "%Y-%m-%d %H:%M")
        end_dt = datetime.strptime(end_str, "%Y-%m-%d %H:%M")

    start_ns = NSDate.dateWithTimeIntervalSince1970_(start_dt.timestamp())
    end_ns = NSDate.dateWithTimeIntervalSince1970_(end_dt.timestamp())

    all_cals = store.calendarsForEntityType_(EventKit.EKEntityTypeEvent)
    if calendar_name:
        calendars = [c for c in all_cals if c.title() == calendar_name]
    else:
        calendars = [c for c in all_cals if c.source().title() == "iCloud"]

    if not calendars:
        target = calendar_name or "iCloud"
        print(f"ERROR: No calendar found matching '{target}'")
        sys.exit(1)

    event = EventKit.EKEvent.eventWithEventStore_(store)
    event.setTitle_(title)
    event.setStartDate_(start_ns)
    event.setEndDate_(end_ns)
    event.setAllDay_(all_day)
    event.setCalendar_(calendars[0])

    result = store.saveEvent_span_error_(event, EventKit.EKSpanThisEvent, None)
    if result[0]:
        if all_day:
            print(f"Created: {title} ({start_str} to {end_str}, all day)")
        else:
            print(f"Created: {title} ({start_str} to {end_str})")
    else:
        print(f"ERROR: {result[1]}")
        sys.exit(1)


if __name__ == "__main__":
    args = sys.argv[1:]

    # Extract --calendar "Name"
    calendar_name = None
    if "--calendar" in args:
        idx = args.index("--calendar")
        calendar_name = args[idx + 1]
        args = args[:idx] + args[idx + 2:]

    if len(args) < 3:
        print("Usage: add-calendar-event.py <title> <start> <end> [--calendar <name>]")
        print("  Timed:   add-calendar-event.py 'Meeting' '2026-04-09 14:00' '2026-04-09 15:30'")
        print("  All-day: add-calendar-event.py 'Holiday' '2026-06-01' '2026-06-05'")
        sys.exit(1)

    add_event(args[0], args[1], args[2], calendar_name)
