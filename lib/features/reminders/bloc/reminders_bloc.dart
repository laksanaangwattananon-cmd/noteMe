import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/note.dart';
import '../../../data/models/reminder_occurrence.dart';
import '../../../data/repositories/note_repository.dart';

part 'reminders_event.dart';
part 'reminders_state.dart';

class RemindersBloc extends Bloc<RemindersEvent, RemindersState> {
  RemindersBloc({
    required this._repository,
    DateTime Function()? clock,
    this._tickInterval = const Duration(minutes: 1),
  }) : _clock = clock ?? DateTime.now,
       super(RemindersState.initial((clock ?? DateTime.now)())) {
    on<RemindersStarted>(_onStarted);
    on<_RemindersNotesUpdated>(_onNotesUpdated);
    on<_RemindersTicked>(_onTicked);
    on<RemindersDaySelected>(_onDaySelected);
    on<RemindersWeekShifted>(_onWeekShifted);
    on<RemindersFilterChanged>(_onFilterChanged);
    on<ReminderDoneToggled>(_onDoneToggled);
    on<ReminderSnoozed>(_onSnoozed);
    on<ReminderRemoved>(_onRemoved);
    on<ReminderRestored>(_onRestored);
    on<ReminderCreated>(_onCreated);
  }

  final NoteRepository _repository;
  final DateTime Function() _clock;
  final Duration _tickInterval;
  StreamSubscription<List<Note>>? _subscription;
  Timer? _ticker;

  Future<void> _onStarted(
    RemindersStarted event,
    Emitter<RemindersState> emit,
  ) async {
    emit(state.copyWith(status: RemindersStatus.loading));
    try {
      emit(
        state.copyWith(
          status: RemindersStatus.success,
          notes: _repository.getNotes(),
          now: _clock(),
        ),
      );
      await _subscription?.cancel();
      _subscription = _repository.watchNotes().listen(
        (notes) => add(_RemindersNotesUpdated(notes)),
      );
      // อัปเดตสถานะ "เลยเวลา / ใกล้ถึง" ทุกนาที
      _ticker?.cancel();
      _ticker = Timer.periodic(
        _tickInterval,
        (_) => add(const _RemindersTicked()),
      );
    } catch (e) {
      emit(state.copyWith(status: RemindersStatus.failure, errorMessage: '$e'));
    }
  }

  void _onNotesUpdated(
    _RemindersNotesUpdated event,
    Emitter<RemindersState> emit,
  ) {
    emit(state.copyWith(status: RemindersStatus.success, notes: event.notes));
  }

  void _onTicked(_RemindersTicked event, Emitter<RemindersState> emit) {
    final now = _clock();
    // ถ้าข้ามวันขณะเปิดหน้าค้างไว้ที่ "วันนี้" ให้เลื่อนตามไปด้วย
    final followToday = isSameDay(state.selectedDay, state.now);
    emit(
      state.copyWith(now: now, selectedDay: followToday ? dateOnly(now) : null),
    );
  }

  void _onDaySelected(
    RemindersDaySelected event,
    Emitter<RemindersState> emit,
  ) {
    emit(state.copyWith(selectedDay: dateOnly(event.day)));
  }

  void _onWeekShifted(
    RemindersWeekShifted event,
    Emitter<RemindersState> emit,
  ) {
    final d = state.selectedDay;
    emit(
      state.copyWith(
        selectedDay: DateTime(d.year, d.month, d.day + 7 * event.weeks),
      ),
    );
  }

  void _onFilterChanged(
    RemindersFilterChanged event,
    Emitter<RemindersState> emit,
  ) {
    emit(state.copyWith(filter: event.filter));
  }

  Note? _find(String id) {
    for (final n in state.notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// อัปเดต state ทันที (optimistic) แล้วค่อยบันทึกลง Hive
  /// จำเป็นสำหรับ Dismissible ที่ต้องหายจาก tree ในเฟรมถัดไป
  Future<void> _save(Note note, Emitter<RemindersState> emit) async {
    emit(
      state.copyWith(
        notes: [
          for (final n in state.notes) n.id == note.id ? note : n,
          if (!state.notes.any((n) => n.id == note.id)) note,
        ],
      ),
    );
    await _repository.saveNote(note);
  }

  Future<void> _onDoneToggled(
    ReminderDoneToggled event,
    Emitter<RemindersState> emit,
  ) async {
    final note = _find(event.noteId);
    if (note == null) return;
    final current = ReminderSchedule.occurrence(note, event.day);
    if (current == null) return;
    final updated = current.isDone
        ? ReminderSchedule.markUndone(note, event.day)
        : ReminderSchedule.markDone(note, event.day, _clock());
    await _save(updated, emit);
  }

  Future<void> _onSnoozed(
    ReminderSnoozed event,
    Emitter<RemindersState> emit,
  ) async {
    final note = _find(event.noteId);
    if (note == null || note.reminderAt == null) return;
    await _save(
      ReminderSchedule.snooze(note, event.occurrenceAt, event.by, _clock()),
      emit,
    );
  }

  Future<void> _onRemoved(
    ReminderRemoved event,
    Emitter<RemindersState> emit,
  ) async {
    final note = _find(event.noteId);
    if (note == null) return;
    await _save(note.copyWith(clearReminder: true), emit);
  }

  Future<void> _onRestored(
    ReminderRestored event,
    Emitter<RemindersState> emit,
  ) async {
    await _save(event.note, emit);
  }

  Future<void> _onCreated(
    ReminderCreated event,
    Emitter<RemindersState> emit,
  ) async {
    final note = await _repository.createNote(
      title: event.title,
      content: event.content,
      tag: event.tag,
      reminderAt: event.at,
      repeat: event.repeat,
      remindBeforeMinutes: event.remindBeforeMinutes,
      location: event.location,
    );
    emit(
      state.copyWith(
        notes: [...state.notes.where((n) => n.id != note.id), note],
        selectedDay: dateOnly(event.at),
        filter: ReminderFilter.all,
      ),
    );
  }

  @override
  Future<void> close() async {
    _ticker?.cancel();
    await _subscription?.cancel();
    return super.close();
  }
}
