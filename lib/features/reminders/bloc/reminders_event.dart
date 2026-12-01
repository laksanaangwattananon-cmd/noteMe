part of 'reminders_bloc.dart';

sealed class RemindersEvent extends Equatable {
  const RemindersEvent();

  @override
  List<Object?> get props => [];
}

/// โหลดข้อมูล + subscribe Hive + เริ่มนาฬิกา
final class RemindersStarted extends RemindersEvent {
  const RemindersStarted();
}

final class _RemindersNotesUpdated extends RemindersEvent {
  const _RemindersNotesUpdated(this.notes);
  final List<Note> notes;

  @override
  List<Object?> get props => [notes];
}

final class _RemindersTicked extends RemindersEvent {
  const _RemindersTicked();
}

final class RemindersDaySelected extends RemindersEvent {
  const RemindersDaySelected(this.day);
  final DateTime day;

  @override
  List<Object?> get props => [day];
}

/// เลื่อนแถบปฏิทินไปข้างหน้า (+1) / ย้อนหลัง (-1) ทีละสัปดาห์
final class RemindersWeekShifted extends RemindersEvent {
  const RemindersWeekShifted(this.weeks);
  final int weeks;

  @override
  List<Object?> get props => [weeks];
}

final class RemindersFilterChanged extends RemindersEvent {
  const RemindersFilterChanged(this.filter);
  final ReminderFilter filter;

  @override
  List<Object?> get props => [filter];
}

/// Mark Done / ยกเลิก สำหรับรอบของวัน [day]
final class ReminderDoneToggled extends RemindersEvent {
  const ReminderDoneToggled(this.noteId, this.day);
  final String noteId;
  final DateTime day;

  @override
  List<Object?> get props => [noteId, day];
}

/// Snooze รอบ [occurrenceAt] ออกไป [by]
final class ReminderSnoozed extends RemindersEvent {
  const ReminderSnoozed(this.noteId, this.occurrenceAt, this.by);
  final String noteId;
  final DateTime occurrenceAt;
  final Duration by;

  @override
  List<Object?> get props => [noteId, occurrenceAt, by];
}

/// ลบการเตือนออกจากโน้ต (ตัวโน้ตยังอยู่)
final class ReminderRemoved extends RemindersEvent {
  const ReminderRemoved(this.noteId);
  final String noteId;

  @override
  List<Object?> get props => [noteId];
}

/// เลิกทำ (undo) หลังลบ
final class ReminderRestored extends RemindersEvent {
  const ReminderRestored(this.note);
  final Note note;

  @override
  List<Object?> get props => [note];
}

final class ReminderCreated extends RemindersEvent {
  const ReminderCreated({
    required this.title,
    required this.at,
    this.content = '',
    this.tag,
    this.location,
    this.repeat = ReminderRepeat.none,
    this.remindBeforeMinutes,
  });

  final String title;
  final DateTime at;
  final String content;
  final String? tag;
  final String? location;
  final ReminderRepeat repeat;
  final int? remindBeforeMinutes;

  @override
  List<Object?> get props => [
    title,
    at,
    content,
    tag,
    location,
    repeat,
    remindBeforeMinutes,
  ];
}
