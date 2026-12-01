part of 'home_bloc.dart';

enum HomeStatus { initial, loading, success, failure }

enum NoteViewMode { grid, list }

/// ตัวกรองชิปด้านบนรายการโน้ต
sealed class NoteFilter extends Equatable {
  const NoteFilter();

  bool matches(Note note);

  @override
  List<Object?> get props => [];
}

final class AllNotesFilter extends NoteFilter {
  const AllNotesFilter();
  @override
  bool matches(Note note) => true;
}

final class ImportantNotesFilter extends NoteFilter {
  const ImportantNotesFilter();
  @override
  bool matches(Note note) => note.isPinned || note.isImportant;
}

final class TagNotesFilter extends NoteFilter {
  const TagNotesFilter(this.tag);
  final String tag;

  @override
  bool matches(Note note) => note.tag == tag;

  @override
  List<Object?> get props => [tag];
}

final class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.initial,
    this.notes = const [],
    this.query = '',
    this.filter = const AllNotesFilter(),
    this.viewMode = NoteViewMode.grid,
    this.errorMessage,
  });

  final HomeStatus status;
  final List<Note> notes;
  final String query;
  final NoteFilter filter;
  final NoteViewMode viewMode;
  final String? errorMessage;

  // ---------- derived data ----------

  /// โน้ตที่ผ่าน filter + search เรียง: ปักหมุดก่อน แล้วตามเวลาแก้ไขล่าสุด
  List<Note> get visibleNotes {
    final q = query.trim().toLowerCase();
    final result =
        notes.where(filter.matches).where((n) {
          if (q.isEmpty) return true;
          return n.title.toLowerCase().contains(q) ||
              n.content.toLowerCase().contains(q) ||
              (n.tag?.toLowerCase().contains(q.replaceFirst('#', '')) ??
                  false) ||
              n.checklist.any((c) => c.text.toLowerCase().contains(q));
        }).toList()..sort((a, b) {
          if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
          return b.updatedAt.compareTo(a.updatedAt);
        });
    return result;
  }

  /// เตือนความจำของวันนี้ที่ยังไม่เสร็จ (รวมรอบของเตือนซ้ำ)
  List<Note> get todayReminders => [
    for (final o in ReminderSchedule.forDay(notes, DateTime.now()))
      if (!o.isDone) o.note,
  ];

  /// จำนวนเตือนความจำวันนี้ที่ยังค้าง (ใช้ badge ที่ bottom nav)
  int get pendingReminderCount => todayReminders.length;

  int get importantCount =>
      notes.where(const ImportantNotesFilter().matches).length;

  /// แท็กทั้งหมด + จำนวน เรียงจากมากไปน้อย
  List<MapEntry<String, int>> get tagCounts {
    final map = <String, int>{};
    for (final n in notes) {
      if (n.tag != null && n.tag!.isNotEmpty) {
        map[n.tag!] = (map[n.tag!] ?? 0) + 1;
      }
    }
    return map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  HomeState copyWith({
    HomeStatus? status,
    List<Note>? notes,
    String? query,
    NoteFilter? filter,
    NoteViewMode? viewMode,
    String? errorMessage,
  }) {
    return HomeState(
      status: status ?? this.status,
      notes: notes ?? this.notes,
      query: query ?? this.query,
      filter: filter ?? this.filter,
      viewMode: viewMode ?? this.viewMode,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    notes,
    query,
    filter,
    viewMode,
    errorMessage,
  ];
}
