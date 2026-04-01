#!/usr/bin/env python3
# nudge.py — creates a nudge reminder and cleans up old ones
# Usage:
#   python3 nudge.py "explicit message"   — nudge with that message
#   python3 nudge.py                      — smart mode: picks most overdue stale item

import sys
import os
import time
import subprocess
import EventKit
import Foundation


def _log(msg: str) -> None:
    os.makedirs("/tmp/admin-skills", exist_ok=True)
    with open("/tmp/admin-skills/nudge.log", "a") as f:
        f.write(msg + "\n")
    print(msg, file=sys.stderr, flush=True)

def nudge(message: str) -> None:
    """Create a nudge reminder with an immediate alarm, cleaning up old nudges first.

    Args:
        message: The nudge message to display.

    Raises:
        SystemExit: If Nudges list not found or save fails.
    """
    _log(f"[nudge] START message={message[:40]}")
    store = EventKit.EKEventStore.alloc().init()
    store.requestAccessToEntityType_completion_(EventKit.EKEntityTypeReminder, lambda g, e: None)
    time.sleep(0.5)

    calendars = [c for c in store.calendarsForEntityType_(EventKit.EKEntityTypeReminder)
                 if c.source().title() == "iCloud"]

    nudges_list = next((c for c in calendars if c.title() == "Nudges"), None)
    if not nudges_list:
        print("Nudges list not found in iCloud Reminders")
        sys.exit(1)

    # Clean up completed and overdue nudges
    all_pred = store.predicateForRemindersInCalendars_([nudges_list])
    all_reminders = store.remindersMatchingPredicate_(all_pred)
    now = Foundation.NSDate.date()

    if all_reminders:
        for r in all_reminders:
            should_remove = False
            if r.isCompleted():
                should_remove = True
            else:
                # Remove overdue incomplete nudges (older than 2 hours)
                alarms = r.alarms()
                if alarms:
                    for alarm in alarms:
                        alarm_date = alarm.absoluteDate()
                        if alarm_date and now.timeIntervalSinceDate_(alarm_date) > 7200:
                            should_remove = True
            if should_remove:
                store.removeReminder_commit_error_(r, True, None)

    # Create new nudge with alarm firing now
    reminder = EventKit.EKReminder.reminderWithEventStore_(store)
    reminder.setTitle_(message)
    reminder.setCalendar_(nudges_list)

    alarm = EventKit.EKAlarm.alarmWithAbsoluteDate_(now)
    reminder.addAlarm_(alarm)

    success = store.saveReminder_commit_error_(reminder, True, None)
    if success:
        _log(f"[nudge] DONE saved OK")
        print(f"Nudge created: {message}")
    else:
        _log(f"[nudge] ERROR save failed")
        print("Failed to create nudge")
        sys.exit(1)

def smart_message(staleness_lists: list[str] | None = None) -> str:
    """Pick a nudge message from the most overdue stale reminder.

    Args:
        staleness_lists: List names to check. Defaults to Regular, House, Car, Money.

    Returns:
        Warm nudge message string.
    """
    if not staleness_lists:
        staleness_lists = ["Regular", "House", "Car", "Money"]
    script = __file__.replace("nudge.py", "check-staleness.py")
    _log("[nudge] smart_message: calling check-staleness")
    try:
        result = subprocess.run(
            [sys.executable, script] + staleness_lists,
            capture_output=True,
            text=True,
            timeout=30
        )
    except subprocess.TimeoutExpired:
        _log("[nudge] smart_message: check-staleness timed out")
        return "Time for your check-in"
    _log(f"[nudge] smart_message: check-staleness done")
    first_line = result.stdout.strip().splitlines()[0] if result.stdout.strip() else "NONE"

    if first_line == "NONE":
        return "Time for your check-in"

    parts = first_line.split("|")
    if len(parts) < 3:
        return "Time for your check-in"

    title = parts[1]
    days = int(parts[2])

    if days == 1:
        return f"{title} — due yesterday. Just this one thing."
    elif days <= 7:
        return f"{title} — {days} days overdue. Go on, let's just start it."
    else:
        weeks = days // 7
        return f"{title} — {weeks} week{'s' if weeks > 1 else ''} overdue. Let's just do the first step."


if __name__ == "__main__":
    if len(sys.argv) > 1:
        nudge(sys.argv[1])
    else:
        nudge(smart_message())
