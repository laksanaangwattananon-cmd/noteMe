import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/media_item.dart';
import '../../../data/models/note.dart';
import '../../../data/repositories/note_repository.dart';

part 'media_event.dart';
part 'media_state.dart';

class MediaBloc extends Bloc<MediaEvent, MediaState> {
  MediaBloc({required this._repository, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(MediaState(now: (clock ?? DateTime.now)())) {
    on<MediaStarted>(_onStarted);
    on<_MediaNotesUpdated>(
      (e, emit) => emit(
        state.copyWith(
          status: MediaStatus.success,
          notes: e.notes,
          now: _clock(),
        ),
      ),
    );
    on<MediaQueryChanged>((e, emit) => emit(state.copyWith(query: e.query)));
    on<MediaDateRangeChanged>(
      (e, emit) => emit(state.copyWith(from: () => e.from, to: () => e.to)),
    );
    on<MediaCategoryChanged>(
      (e, emit) => emit(state.copyWith(category: e.category)),
    );
    on<MediaModeChanged>((e, emit) => emit(state.copyWith(mode: e.mode)));
  }

  final NoteRepository _repository;
  final DateTime Function() _clock;
  StreamSubscription<List<Note>>? _subscription;

  Future<void> _onStarted(MediaStarted event, Emitter<MediaState> emit) async {
    emit(state.copyWith(status: MediaStatus.loading));
    try {
      emit(
        state.copyWith(
          status: MediaStatus.success,
          notes: _repository.getNotes(),
          now: _clock(),
        ),
      );
      await _subscription?.cancel();
      _subscription = _repository.watchNotes().listen(
        (notes) => add(_MediaNotesUpdated(notes)),
      );
    } catch (e) {
      emit(state.copyWith(status: MediaStatus.failure, errorMessage: '$e'));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
