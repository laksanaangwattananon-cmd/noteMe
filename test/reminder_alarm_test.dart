import 'package:flutter_test/flutter_test.dart';
import 'package:memosnap/data/models/note.dart';
import 'package:memosnap/data/models/reminder_alarm.dart';

/// พุธ 15 พ.ค. 2024 11:00 น.
final _now = DateTime(2024, 5, 15, 11);

Note _note(
  String id,
  DateTime? at, {
  ReminderRepeat repeat = ReminderRepeat.none,
  bool done = false,
  List<DateTime> log = const [],
  int? before,
  String? location,
}) => Note(
  id: id,
  title: id,
  reminderAt: at,
  repeat: repeat,
  reminderDone: done,
  reminderDoneLog: log,
  remindBeforeMinutes: before,
  location: location,
  createdAt: _now,
  updatedAt: _now,
);

void main() {
  List<ReminderAlarm> plan(List<Note> notes) =>
      ReminderAlarmPlanner.plan(notes, _now);

  test('one-off: future alarm scheduled, past/done/none skipped', () {
    final alarms = plan([
      _note('future', DateTime(2024, 5, 15, 14)),
      _note('past', DateTime(2024, 5, 15, 9)),
      _note('done', DateTime(2024, 5, 16, 9), done: true),
      _note('none', null),
    ]);
    expect(alarms.map((a) => a.noteId), ['future']);
    expect(alarms.single.at, DateTime(2024, 5, 15, 14));
    expect(alarms.single.body, contains('ถึงเวลาแล้ว'));
  });

  test('remind-before shifts alert time and says how long is left', () {
    final a = plan([
      _note('a', DateTime(2024, 5, 15, 14), before: 30, location: 'ห้อง 3'),
    ]).single;
    expect(a.at, DateTime(2024, 5, 15, 13, 30));
    expect(a.body, contains('อีก'));
    expect(a.body, contains('ห้อง 3'));
  });

  test('daily: skips today when already past or marked done', () {
    final past = plan([
      _note('d', DateTime(2024, 5, 1, 8), repeat: ReminderRepeat.daily),
    ]);
    expect(past.first.at, DateTime(2024, 5, 16, 8));
    expect(past.length, ReminderAlarmPlanner.horizonDays);

    final doneToday = plan([
      _note(
        'd',
        DateTime(2024, 5, 1, 20),
        repeat: ReminderRepeat.daily,
        log: [DateTime(2024, 5, 15, 10)],
      ),
    ]);
    expect(doneToday.first.at, DateTime(2024, 5, 16, 20));
  });

  test('weekly: only on the same weekday', () {
    // 13 พ.ค. 2024 = จันทร์
    final alarms = plan([
      _note('w', DateTime(2024, 5, 13, 9), repeat: ReminderRepeat.weekly),
    ]);
    expect(alarms.first.at, DateTime(2024, 5, 20, 9));
    expect(alarms.every((a) => a.at.weekday == DateTime.monday), isTrue);
  });

  test('sorted by time and capped for iOS limit', () {
    final alarms = plan([
      for (var i = 0; i < 5; i++)
        _note('d$i', DateTime(2024, 5, 1, 8 + i), repeat: ReminderRepeat.daily),
    ]);
    expect(alarms.length, ReminderAlarmPlanner.maxAlarms);
    for (var i = 1; i < alarms.length; i++) {
      expect(alarms[i].at.isBefore(alarms[i - 1].at), isFalse);
    }
  });
}
