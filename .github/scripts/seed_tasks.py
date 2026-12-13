#!/usr/bin/env python3
"""Print a tasks.json holding sample tasks, for simulator screenshots.

Usage: seed_tasks.py en|ar

The output matches what FileTaskStore reads: an envelope with a schema
version, priorities as 0/1/2, and dates as seconds since 2001-01-01 UTC
(Foundation's reference date). Due dates sit at local midnight, as the app
stores them.
"""
import json
import sys
import uuid
from datetime import datetime, timedelta

REFERENCE_EPOCH = 978_307_200  # 2001-01-01T00:00:00Z as a Unix timestamp
LOW, MEDIUM, HIGH = 0, 1, 2

# (title, notes, priority, due in days or None, completed hours ago or None)
SAMPLES = {
    "en": [
        ("Prepare the quarterly report", "Send the draft to the team before the meeting", HIGH, 0, None),
        ("Renew the car registration", "", HIGH, -2, None),
        ("Book flights to Riyadh", "", MEDIUM, 3, None),
        ("Call the bank", "Ask about the new card", MEDIUM, None, None),
        ("Read 20 pages", "", LOW, None, None),
        ("Buy groceries", "", MEDIUM, None, 2),
        ("Morning workout", "", LOW, None, 5),
        ("Pay the electricity bill", "", HIGH, -1, 26),
    ],
    "ar": [
        ("إعداد التقرير الربعي", "إرسال المسودة للفريق قبل الاجتماع", HIGH, 0, None),
        ("تجديد استمارة السيارة", "", HIGH, -2, None),
        ("حجز تذاكر السفر إلى الرياض", "", MEDIUM, 3, None),
        ("الاتصال بالبنك", "الاستفسار عن البطاقة الجديدة", MEDIUM, None, None),
        ("قراءة ٢٠ صفحة", "", LOW, None, None),
        ("شراء مستلزمات البيت", "", MEDIUM, None, 2),
        ("تمرين الصباح", "", LOW, None, 5),
        ("سداد فاتورة الكهرباء", "", HIGH, -1, 26),
    ],
}


def reference_seconds(moment):
    return moment.timestamp() - REFERENCE_EPOCH


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in SAMPLES:
        sys.exit("usage: seed_tasks.py en|ar")

    now = datetime.now().astimezone()
    today = now.replace(hour=0, minute=0, second=0, microsecond=0)

    tasks = []
    for index, (title, notes, priority, due_in_days, done_hours_ago) in enumerate(SAMPLES[sys.argv[1]]):
        task = {
            "id": str(uuid.uuid4()).upper(),
            "title": title,
            "notes": notes,
            "priority": priority,
            "createdAt": reference_seconds(now - timedelta(days=3, minutes=index)),
        }
        if due_in_days is not None:
            task["dueDate"] = reference_seconds(today + timedelta(days=due_in_days))
        if done_hours_ago is not None:
            task["completedAt"] = reference_seconds(now - timedelta(hours=done_hours_ago))
        tasks.append(task)

    sys.stdout.reconfigure(encoding="utf-8")
    json.dump({"version": 1, "tasks": tasks}, sys.stdout, ensure_ascii=False, indent=2)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
