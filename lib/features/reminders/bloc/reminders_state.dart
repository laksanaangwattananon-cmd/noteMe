part of 'reminders_bloc.dart';

enum RemindersStatus { initial, loading, success, failure }

enum ReminderFilter {
  all('ทั้งหมด'),
  upcoming('ที่ใกล้ถึง'),
  repeating('เตือนซ้ำทุกวัน/สัปดาห์'),
  overdue('เลยกำหนด'),
  done('เสร็จแล้ว');

  const ReminderFilter(this.label);
  final String label;

  bool matches(ReminderOccurrence o, DateTime now) => switch (this) {
    all => true,
    upcoming => o.isUpcoming(now),
    repeating => o.note.repeat != ReminderRepeat.none,
    overdue => o.isOverdue(now),
    done => o.isDone,
  };
}

/// สถานะของจุดใต้วันที่ในแถบปฏิทิน
enum DayMarker { overdue, pending, done }

final class RemindersState extends Equatable {
  const RemindersState({
    required this.selectedDay,
    required this.now,
    this.status = RemindersStatus.initial,
    this.notes = const [],
    this.filter = ReminderFilter.all,
    this.errorMessage,
  });

  factory RemindersState.initial(DateTime now) =>
      RemindersState(selectedDay: dateOnly(now), now: now);

  final RemindersStatus status;
  final List<Note> notes;

  /// วันที่เลือกในแถบปฏิทิน (เวลา 00:00)
  final DateTime selectedDay;

  /// นาฬิกาปัจจุบัน (อัปเดตทุกนาทีจาก bloc)
  final DateTime now;
  final ReminderFilter filter;
  final String? errorMessage;

  // ---------- derived data ----------

  bool get isTodaySelected => isSameDay(selectedDay, now);

  /// ทุกรอบเตือนของวันที่เลือก
  List<ReminderOccurrence> get dayOccurrences =>
      ReminderSchedule.forDay(notes, selectedDay);

  int countFor(ReminderFilter f) =>
      dayOccurrences.where((o) => f.matches(o, now)).length;

  /// Timeline ของวันที่เลือก: ยังไม่เสร็จเรียงตามเวลา แล้วตามด้วยที่เสร็จแล้ว
  List<ReminderOccurrence> get visibleOccurrences {
    final items = dayOccurrences.where((o) => filter.matches(o, now)).toList();
    return [...items.where((o) => !o.isDone), ...items.where((o) => o.isDone)];
  }

  int get totalCount => dayOccurrences.length;

  int get doneCount => dayOccurrences.where((o) => o.isDone).length;

  double get progress => totalCount == 0 ? 0 : doneCount / totalCount;

  /// 7 วัน (จันทร์–อาทิตย์) ของสัปดาห์ที่มีวันที่เลือก
  List<DateTime> get weekDays {
    final monday = selectedDay.subtract(
      Duration(days: selectedDay.weekday - 1),
    );
    return [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
  }

  bool get isCurrentWeek => weekDays.any((d) => isSameDay(d, now));

  /// จุดสถานะใต้วันที่ (ไม่เกิน 1 จุดต่อประเภท)
  List<DayMarker> markersFor(DateTime day) {
    final items = ReminderSchedule.forDay(notes, day);
    return [
      if (items.any((o) => o.isOverdue(now))) DayMarker.overdue,
      if (items.any((o) => o.isUpcoming(now))) DayMarker.pending,
      if (items.any((o) => o.isDone)) DayMarker.done,
    ];
  }

  RemindersState copyWith({
    RemindersStatus? status,
    List<Note>? notes,
    DateTime? selectedDay,
    DateTime? now,
    ReminderFilter? filter,
    String? errorMessage,
  }) {
    return RemindersState(
      status: status ?? this.status,
      notes: notes ?? this.notes,
      selectedDay: selectedDay ?? this.selectedDay,
      now: now ?? this.now,
      filter: filter ?? this.filter,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    notes,
    selectedDay,
    now,
    filter,
    errorMessage,
  ];
}
