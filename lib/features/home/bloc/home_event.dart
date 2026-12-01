part of 'home_bloc.dart';

sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

/// โหลดข้อมูลจาก Hive + subscribe การเปลี่ยนแปลง
final class HomeStarted extends HomeEvent {
  const HomeStarted();
}

/// Hive แจ้งว่าข้อมูลเปลี่ยน (internal)
final class _HomeNotesUpdated extends HomeEvent {
  const _HomeNotesUpdated(this.notes);
  final List<Note> notes;

  @override
  List<Object?> get props => [notes];
}

final class HomeSearchChanged extends HomeEvent {
  const HomeSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class HomeFilterChanged extends HomeEvent {
  const HomeFilterChanged(this.filter);
  final NoteFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class HomeViewModeChanged extends HomeEvent {
  const HomeViewModeChanged(this.viewMode);
  final NoteViewMode viewMode;

  @override
  List<Object?> get props => [viewMode];
}

final class HomeNotePinToggled extends HomeEvent {
  const HomeNotePinToggled(this.noteId);
  final String noteId;

  @override
  List<Object?> get props => [noteId];
}

final class HomeChecklistItemToggled extends HomeEvent {
  const HomeChecklistItemToggled(this.noteId, this.index);
  final String noteId;
  final int index;

  @override
  List<Object?> get props => [noteId, index];
}

final class HomeReminderCompleted extends HomeEvent {
  const HomeReminderCompleted(this.noteId);
  final String noteId;

  @override
  List<Object?> get props => [noteId];
}

final class HomeNoteCreated extends HomeEvent {
  const HomeNoteCreated({
    required this.title,
    this.content = '',
    this.tag,
    this.checklist = const [],
    this.reminderAt,
  });

  final String title;
  final String content;
  final String? tag;
  final List<String> checklist;
  final DateTime? reminderAt;

  @override
  List<Object?> get props => [title, content, tag, checklist, reminderAt];
}

final class HomeNoteDeleted extends HomeEvent {
  const HomeNoteDeleted(this.noteId);
  final String noteId;

  @override
  List<Object?> get props => [noteId];
}
