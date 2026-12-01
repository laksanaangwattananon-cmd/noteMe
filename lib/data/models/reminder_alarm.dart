import 'package:equatable/equatable.dart';

import '../../core/utils/thai_date.dart';
import 'note.dart';
import 'reminder_occurrence.dart';

/// การแจ้งเตือน 1 ครั้งที่จะตั้งไว้ในระบบของโทรศัพท์
class ReminderAlarm extends Equatable {
  const ReminderAlarm({
    required this.noteId,
    required this.at,
    required this.title,
    required this.body,
  });

  final String noteId;

  /// เวลาที่ให้โทรศัพท์เด้งแจ้งเตือน (หักเวลาล่วงหน้าแล้ว)
  final DateTime at;
  final String title;
  final String body;

  @override
  List<Object?> get props => [noteId, at, title, body];
}

/// คำนวณว่าควรตั้งแจ้งเตือนอะไรไว้ในเครื่องบ้าง (pure function, เทสได้)
///
/// ตั้งเป็นรอบ ๆ ล่วงหน้าแทนการใช้ "เตือนซ้ำ" ของระบบ เพราะต้องข้ามรอบที่กด
/// "ทำแล้ว" และรองรับเวลาเตือนล่วงหน้า แล้วค่อยตั้งใหม่ทุกครั้งที่เปิดแอป/แก้โน้ต
abstract final class ReminderAlarmPlanner {
  /// iOS เก็บแจ้งเตือนที่ตั้งไว้ได้สูงสุด 64 รายการ
  static const maxAlarms = 60;

  /// ตั้งเตือนซ้ำล่วงหน้ากี่วัน
  static const horizonDays = 28;

  static List<ReminderAlarm> plan(Iterable<Note> notes, DateTime now) {
    final alarms = <ReminderAlarm>[];
    final today = dateOnly(now);
    for (final note in notes) {
      final base = note.reminderAt;
      if (base == null) continue;
      final days = note.repeat == ReminderRepeat.none
          ? [base]
          : [
              for (var i = 0; i <= horizonDays; i++)
                DateTime(today.year, today.month, today.day + i),
            ];
      for (final day in days) {
        final occ = ReminderSchedule.occurrence(note, day);
        if (occ == null || occ.isDone) continue;
        final at = occ.alertAt;
        if (!at.isAfter(now)) continue;
        alarms.add(
          ReminderAlarm(
            noteId: note.id,
            at: at,
            title: note.title.trim().isEmpty ? 'เตือนความจำ' : note.title,
            body: _body(note, occ.at),
          ),
        );
      }
    }
    alarms.sort((a, b) => a.at.compareTo(b.at));
    return alarms.length > maxAlarms ? alarms.sublist(0, maxAlarms) : alarms;
  }

  static String _body(Note note, DateTime at) {
    final before = note.remindBeforeMinutes;
    final when = before == null || before == 0
        ? 'ถึงเวลาแล้ว · ${ThaiDate.time(at)}'
        : 'อีก ${ThaiDate.span(Duration(minutes: before))} · ${ThaiDate.time(at)}';
    final location = note.location?.trim();
    return location == null || location.isEmpty ? when : '$when · $location';
  }
}
