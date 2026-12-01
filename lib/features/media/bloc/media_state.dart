part of 'media_bloc.dart';

enum MediaStatus { initial, loading, success, failure }

/// คลังรูปภาพที่แนบ / โน้ตทั้งหมด
enum MediaMode { media, notes }

/// ชิปกรองด้านบน
sealed class MediaCategory extends Equatable {
  const MediaCategory();

  bool matchesItem(MediaItem item);
  bool matchesNote(Note note);

  @override
  List<Object?> get props => [];
}

final class AllMediaCategory extends MediaCategory {
  const AllMediaCategory();
  @override
  bool matchesItem(MediaItem item) => true;
  @override
  bool matchesNote(Note note) => true;
}

/// เอกสาร/ใบเสร็จ
final class DocumentMediaCategory extends MediaCategory {
  const DocumentMediaCategory();
  @override
  bool matchesItem(MediaItem item) => item.isDocument;
  @override
  bool matchesNote(Note note) =>
      note.amount != null ||
      [
        for (var i = 0; i < note.imagePaths.length; i++)
          MediaItem(note: note, index: i),
      ].any((m) => m.isDocument);
}

final class TagMediaCategory extends MediaCategory {
  const TagMediaCategory(this.tag);
  final String tag;
  @override
  bool matchesItem(MediaItem item) => item.note.tag == tag;
  @override
  bool matchesNote(Note note) => note.tag == tag;
  @override
  List<Object?> get props => [tag];
}

final class MediaState extends Equatable {
  const MediaState({
    required this.now,
    this.status = MediaStatus.initial,
    this.notes = const [],
    this.query = '',
    this.from,
    this.to,
    this.category = const AllMediaCategory(),
    this.mode = MediaMode.media,
    this.errorMessage,
  });

  final MediaStatus status;
  final List<Note> notes;
  final String query;
  final DateTime? from;
  final DateTime? to;
  final MediaCategory category;
  final MediaMode mode;
  final DateTime now;
  final String? errorMessage;

  // ---------- derived data ----------

  bool get hasDateRange => from != null || to != null;

  bool get isFiltering =>
      query.trim().isNotEmpty || hasDateRange || category is! AllMediaCategory;

  List<MediaItem> get allItems => MediaLibrary.itemsFrom(notes);

  /// รูปที่ผ่าน "ค้นหา + ช่วงวันที่" (ยังไม่กรองชิป) ใช้นับจำนวนบนชิป
  List<MediaItem> get searchedItems => allItems
      .where(
        (m) =>
            MediaLibrary.inRange(m.date, from, to) &&
            MediaLibrary.matchesQuery(m.note, query, captions: [m.caption]),
      )
      .toList();

  List<MediaItem> get visibleItems =>
      searchedItems.where(category.matchesItem).toList();

  List<MediaGroup> get groups => MediaLibrary.group(visibleItems, now);

  /// โหมด "โน้ตทั้งหมด": โน้ตที่ผ่านค้นหา/ช่วงวันที่/ชิป เรียงตามแก้ไขล่าสุด
  List<Note> get visibleNotes =>
      notes
          .where(
            (n) =>
                MediaLibrary.inRange(n.createdAt, from, to) &&
                category.matchesNote(n) &&
                MediaLibrary.matchesQuery(
                  n,
                  query,
                  captions: [
                    for (var i = 0; i < n.imagePaths.length; i++)
                      MediaItem(note: n, index: i).caption,
                  ],
                ),
          )
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  /// ชิปแท็กของรูป + จำนวน (มากไปน้อย)
  List<MapEntry<String, int>> tagCounts(List<MediaItem> items) {
    final map = <String, int>{};
    for (final m in items) {
      final t = m.note.tag;
      if (t != null && t.isNotEmpty) map[t] = (map[t] ?? 0) + 1;
    }
    return map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  MediaState copyWith({
    MediaStatus? status,
    List<Note>? notes,
    String? query,
    DateTime? Function()? from,
    DateTime? Function()? to,
    MediaCategory? category,
    MediaMode? mode,
    DateTime? now,
    String? errorMessage,
  }) {
    return MediaState(
      status: status ?? this.status,
      notes: notes ?? this.notes,
      query: query ?? this.query,
      from: from != null ? from() : this.from,
      to: to != null ? to() : this.to,
      category: category ?? this.category,
      mode: mode ?? this.mode,
      now: now ?? this.now,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    notes,
    query,
    from,
    to,
    category,
    mode,
    now,
    errorMessage,
  ];
}
