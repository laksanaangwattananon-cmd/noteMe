import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/note.dart';
import '../../../data/models/reminder_occurrence.dart';
import '../../../data/repositories/note_repository.dart';

part 'home_event.dart';
part 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({required this._repository}) : super(const HomeState()) {
    on<HomeStarted>(_onStarted);
    on<_HomeNotesUpdated>(_onNotesUpdated);
    on<HomeSearchChanged>(_onSearchChanged);
    on<HomeFilterChanged>(_onFilterChanged);
    on<HomeViewModeChanged>(_onViewModeChanged);
    on<HomeNotePinToggled>(_onPinToggled);
    on<HomeChecklistItemToggled>(_onChecklistToggled);
    on<HomeReminderCompleted>(_onReminderCompleted);
    on<HomeNoteCreated>(_onNoteCreated);
    on<HomeNoteDeleted>(_onNoteDeleted);
  }

  final NoteRepository _repository;
  StreamSubscription<List<Note>>? _subscription;

  Future<void> _onStarted(HomeStarted event, Emitter<HomeState> emit) async {
    emit(state.copyWith(status: HomeStatus.loading));
    try {
      await _repository.seedIfNeeded();
      emit(
        state.copyWith(
          status: HomeStatus.success,
          notes: _repository.getNotes(),
        ),
      );
      await _subscription?.cancel();
      _subscription = _repository.watchNotes().listen(
        (notes) => add(_HomeNotesUpdated(notes)),
      );
    } catch (e) {
      emit(state.copyWith(status: HomeStatus.failure, errorMessage: '$e'));
    }
  }

  void _onNotesUpdated(_HomeNotesUpdated event, Emitter<HomeState> emit) {
    emit(state.copyWith(status: HomeStatus.success, notes: event.notes));
  }

  void _onSearchChanged(HomeSearchChanged event, Emitter<HomeState> emit) {
    emit(state.copyWith(query: event.query));
  }

  void _onFilterChanged(HomeFilterChanged event, Emitter<HomeState> emit) {
    emit(state.copyWith(filter: event.filter));
  }

  void _onViewModeChanged(HomeViewModeChanged event, Emitter<HomeState> emit) {
    emit(state.copyWith(viewMode: event.viewMode));
  }

  Note? _find(String id) {
    for (final n in state.notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  Future<void> _onPinToggled(
    HomeNotePinToggled event,
    Emitter<HomeState> emit,
  ) async {
    final note = _find(event.noteId);
    if (note == null) return;
    await _repository.saveNote(note.copyWith(isPinned: !note.isPinned));
  }

  Future<void> _onChecklistToggled(
    HomeChecklistItemToggled event,
    Emitter<HomeState> emit,
  ) async {
    final note = _find(event.noteId);
    if (note == null || event.index >= note.checklist.length) return;
    final items = [...note.checklist];
    items[event.index] = items[event.index].copyWith(
      isDone: !items[event.index].isDone,
    );
    await _repository.saveNote(note.copyWith(checklist: items));
  }

  Future<void> _onReminderCompleted(
    HomeReminderCompleted event,
    Emitter<HomeState> emit,
  ) async {
    final note = _find(event.noteId);
    if (note == null) return;
    final now = DateTime.now();
    await _repository.saveNote(ReminderSchedule.markDone(note, now, now));
  }

  Future<void> _onNoteCreated(
    HomeNoteCreated event,
    Emitter<HomeState> emit,
  ) async {
    await _repository.createNote(
      title: event.title,
      content: event.content,
      tag: event.tag,
      checklist: event.checklist,
      reminderAt: event.reminderAt,
    );
  }

  Future<void> _onNoteDeleted(
    HomeNoteDeleted event,
    Emitter<HomeState> emit,
  ) async {
    await _repository.deleteNote(event.noteId);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
