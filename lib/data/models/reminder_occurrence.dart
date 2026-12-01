import 'package:equatable/equatable.dart';

import 'note.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// เตือนความจำ 1 รอบในวันหนึ่ง ๆ (โน้ตที่เตือนซ้ำจะมีหลายรอบ)
class ReminderOccurrence extends Equatable {
  const ReminderOccurrence({
    required this.note,
    required this.at,
    required this.isDone,
    this.doneAt,
  });

  final Note note;

  /// เวลากำหนดของรอบนี้
  final DateTime at;
  final bool isDone;
  final DateTime? doneAt;

  /// เวลาที่ควรแจ้งเตือนจริง (หักเวลาล่วงหน้า)
  DateTime get alertAt => note.remindBeforeMinutes == null
      ? at
      : at.subtract(Duration(minutes: note.remindBeforeMinutes!));

  bool isOverdue(DateTime now) => !isDone && at.isBefore(now);

  bool isUpcoming(DateTime now) => !isDone && !at.isBefore(now);

  /// ใกล้ถึงภายใน [window] (ใช้ตัดสินว่าจะโชว์ปุ่มลัดบนการ์ดหรือไม่)
  bool isDueSoon(DateTime now, {Duration window = const Duration(hours: 1)}) =>
      isUpcoming(now) && at.difference(now) <= window;

  @override
  List<Object?> get props => [note, at, isDone, doneAt];
}

/// logic ของรอบเตือน / ทำแล้ว / เลื่อนเตือน (pure function, เทสได้ง่าย)
abstract final class ReminderSchedule {
  /// เก็บประวัติ "ทำแล้ว" ของเตือนซ้ำไว้ไม่เกินกี่วัน
  static const _logRetentionDays = 90;

  /// เวลาเตือนของ [note] ในวัน [day] (null = วันนั้นไม่มีเตือน)
  static DateTime? occurrenceOn(Note note, DateTime day) {
    final base = note.reminderAt;
    if (base == null) return null;
    final d = dateOnly(day);
    final startsAfter = d.isBefore(dateOnly(base));
    final at = DateTime(d.year, d.month, d.day, base.hour, base.minute);
    return switch (note.repeat) {
      ReminderRepeat.none => isSameDay(base, d) ? base : null,
      ReminderRepeat.daily => startsAfter ? null : at,
      ReminderRepeat.weekly =>
        !startsAfter && d.weekday == base.weekday ? at : null,
    };
  }

  static ReminderOccurrence? occurrence(Note note, DateTime day) {
    final at = occurrenceOn(note, day);
    if (at == null) return null;

    if (note.repeat == ReminderRepeat.none) {
      return ReminderOccurrence(
        note: note,
        at: at,
        isDone: note.reminderDone,
        doneAt: note.reminderDone && note.reminderDoneLog.isNotEmpty
            ? note.reminderDoneLog.last
            : null,
      );
    }

    DateTime? doneAt;
    for (final t in note.reminderDoneLog) {
      if (isSameDay(t, day)) doneAt = t;
    }
    return ReminderOccurrence(
      note: note,
      at: at,
      isDone: doneAt != null,
      doneAt: doneAt,
    );
  }

  /// ทุกรอบเตือนของวัน [day] เรียงตามเวลา
  static List<ReminderOccurrence> forDay(Iterable<Note> notes, DateTime day) {
    return [for (final n in notes) ?occurrence(n, day)]
      ..sort((a, b) => a.at.compareTo(b.at));
  }

  /// กด "ทำแล้ว" สำหรับรอบของวัน [day]
  static Note markDone(Note note, DateTime day, DateTime now) {
    // ถ้ากดย้อนหลัง (คนละวัน) ให้บันทึกเป็นเวลาของรอบนั้นแทน
    final stamp = isSameDay(now, day)
        ? now
        : occurrenceOn(note, day) ?? dateOnly(day);
    final log = [
      for (final t in note.reminderDoneLog)
        if (!isSameDay(t, day) && now.difference(t).inDays < _logRetentionDays)
          t,
      stamp,
    ];
    return note.copyWith(
      reminderDone: note.repeat == ReminderRepeat.none
          ? true
          : note.reminderDone,
      reminderDoneLog: log,
    );
  }

  /// ยกเลิก "ทำแล้ว" ของรอบวัน [day]
  static Note markUndone(Note note, DateTime day) {
    return note.copyWith(
      reminderDone: note.repeat == ReminderRepeat.none
          ? false
          : note.reminderDone,
      reminderDoneLog: [
        for (final t in note.reminderDoneLog)
          if (!isSameDay(t, day)) t,
      ],
    );
  }

  /// เลื่อนเตือนรอบ [occurrenceAt] ออกไป [by]
  /// ถ้าเลยเวลาแล้วจะนับจาก [now] (เช่น เลยมา 1 ชม. + เลื่อน 1 ชม. = อีก 1 ชม. จากตอนนี้)
  /// สำหรับเตือนซ้ำ จะขยับเวลาของทุกรอบไปด้วย
  static Note snooze(
    Note note,
    DateTime occurrenceAt,
    Duration by,
    DateTime now,
  ) {
    final from = occurrenceAt.isBefore(now) ? now : occurrenceAt;
    final raw = from.add(by);
    final target = DateTime(raw.year, raw.month, raw.day, raw.hour, raw.minute);
    final delta = target.difference(occurrenceAt);
    return markUndone(
      note,
      occurrenceAt,
    ).copyWith(reminderAt: note.reminderAt!.add(delta));
  }
}
