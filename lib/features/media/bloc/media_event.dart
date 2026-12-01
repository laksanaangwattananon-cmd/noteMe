part of 'media_bloc.dart';

sealed class MediaEvent extends Equatable {
  const MediaEvent();

  @override
  List<Object?> get props => [];
}

final class MediaStarted extends MediaEvent {
  const MediaStarted();
}

final class _MediaNotesUpdated extends MediaEvent {
  const _MediaNotesUpdated(this.notes);
  final List<Note> notes;

  @override
  List<Object?> get props => [notes];
}

/// ค้นหาด่วนตามคีย์เวิร์ด (ใส่ #แท็ก เพื่อค้นตามแท็ก)
final class MediaQueryChanged extends MediaEvent {
  const MediaQueryChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

/// กรองช่วงวันที่ (null ทั้งคู่ = ไม่กรอง)
final class MediaDateRangeChanged extends MediaEvent {
  const MediaDateRangeChanged(this.from, this.to);
  final DateTime? from;
  final DateTime? to;

  @override
  List<Object?> get props => [from, to];
}

final class MediaCategoryChanged extends MediaEvent {
  const MediaCategoryChanged(this.category);
  final MediaCategory category;

  @override
  List<Object?> get props => [category];
}

final class MediaModeChanged extends MediaEvent {
  const MediaModeChanged(this.mode);
  final MediaMode mode;

  @override
  List<Object?> get props => [mode];
}
