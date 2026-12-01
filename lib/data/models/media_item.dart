import 'package:equatable/equatable.dart';

import '../../core/utils/thai_date.dart';
import 'note.dart';
import 'reminder_occurrence.dart';

/// ประเภทของรูป (ใช้เลือกไอคอนมุมขวาบน + สีพื้นของ placeholder)
enum MediaKind {
  receipt,
  document,
  card,
  design,
  home,
  food,
  idea,
  travel,
  photo,
}

/// รูป 1 รูปที่แนบอยู่ในโน้ต
class MediaItem extends Equatable {
  const MediaItem({required this.note, required this.index});

  final Note note;

  /// ตำแหน่งรูปใน [Note.imagePaths]
  final int index;

  String get id => '${note.id}#$index';

  String get path => note.imagePaths[index];

  /// ชื่อที่ผู้ใช้ตั้ง > ชื่อไฟล์ (ไม่มีนามสกุล) > ชื่อโน้ต
  String get caption =>
      note.imageCaptionAt(index) ??
      MediaLibrary.captionOf(path, fallback: note.title);

  /// วันที่แนบรูป (ใช้วันที่สร้างโน้ต)
  DateTime get date => note.createdAt;

  MediaKind get kind => MediaLibrary.kindOf(note, caption);

  bool get isDocument => const {
    MediaKind.receipt,
    MediaKind.document,
    MediaKind.card,
  }.contains(kind);

  @override
  List<Object?> get props => [note, index];
}

/// กลุ่มรูปตามช่วงเวลา เช่น "สัปดาห์นี้ (14 เม.ย. - 20 เม.ย.)"
class MediaGroup extends Equatable {
  const MediaGroup({
    required this.title,
    required this.items,
    this.subtitle,
    this.isCurrent = false,
  });

  final String title;
  final String? subtitle;
  final List<MediaItem> items;

  /// กลุ่มล่าสุด (จุดหน้าหัวข้อเป็นสีหลัก)
  final bool isCurrent;

  @override
  List<Object?> get props => [title, subtitle, items, isCurrent];
}

abstract final class MediaLibrary {
  static final _receiptWords = RegExp(
    r'บิล|ใบเสร็จ|ใบแจ้งหนี้|receipt|invoice',
    caseSensitive: false,
  );
  static final _documentWords = RegExp(
    r'ใบสั่งซื้อ|สัญญา|เอกสาร|\bPO\b|ใบรับรอง',
    caseSensitive: false,
  );
  static final _cardWords = RegExp(r'บัตร');

  static const _tagKinds = {
    'การเงิน': MediaKind.receipt,
    'รถยนต์': MediaKind.receipt,
    'ออกแบบ': MediaKind.design,
    'บ้าน': MediaKind.home,
    'สูตรอาหาร': MediaKind.food,
    'ไอเดีย': MediaKind.idea,
    'ท่องเที่ยว': MediaKind.travel,
  };

  static MediaKind kindOf(Note note, String caption) => kindFor(
    caption: caption,
    title: note.title,
    tag: note.tag,
    hasAmount: note.amount != null,
  );

  static MediaKind kindFor({
    required String caption,
    String title = '',
    String? tag,
    bool hasAmount = false,
  }) {
    final text = '$caption $title';
    if (_cardWords.hasMatch(caption)) return MediaKind.card;
    if (_receiptWords.hasMatch(text)) return MediaKind.receipt;
    if (_documentWords.hasMatch(text)) return MediaKind.document;
    return _tagKinds[tag] ?? (hasAmount ? MediaKind.receipt : MediaKind.photo);
  }

  /// ชื่อไฟล์ไม่มีนามสกุล (ถ้าไม่มีชื่อใช้ [fallback])
  static String captionOf(String path, {String fallback = ''}) {
    if (path.startsWith('data:')) return fallback;
    final name = path.split(RegExp(r'[/\\]')).last;
    if (name.isEmpty) return fallback;
    final dot = name.lastIndexOf('.');
    final base = dot > 0 ? name.substring(0, dot) : name;
    // ไฟล์ที่แอปคัดลอกมาเก็บจะตั้งชื่อเป็น uuid → ใช้ชื่อสำรองแทน
    return _uuidName.hasMatch(base) && fallback.isNotEmpty ? fallback : base;
  }

  static final _uuidName = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-');

  /// รูปทั้งหมดจากทุกโน้ต เรียงใหม่ → เก่า
  static List<MediaItem> itemsFrom(Iterable<Note> notes) => [
    for (final n in notes)
      for (var i = 0; i < n.imagePaths.length; i++)
        MediaItem(note: n, index: i),
  ]..sort((a, b) => b.date.compareTo(a.date));

  /// ค้นหาด่วน: ทุกคำต้องเจอ (คำที่ขึ้นต้นด้วย # = ค้นตามแท็ก)
  static bool matchesQuery(
    Note note,
    String query, {
    Iterable<String> captions = const [],
  }) {
    final tokens = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty);
    if (tokens.isEmpty) return true;
    final tag = note.tag?.toLowerCase() ?? '';
    final haystack = [
      note.title,
      note.content,
      tag,
      note.location ?? '',
      ...note.checklist.map((c) => c.text),
      ...captions,
    ].join('\n').toLowerCase();
    return tokens.every(
      (t) => t.startsWith('#')
          ? t.length == 1 || tag.contains(t.substring(1))
          : haystack.contains(t),
    );
  }

  /// อยู่ในช่วงวันที่ (รวมวันเริ่มและวันสุดท้าย)
  static bool inRange(DateTime d, DateTime? from, DateTime? to) {
    final day = dateOnly(d);
    if (from != null && day.isBefore(dateOnly(from))) return false;
    if (to != null && day.isAfter(dateOnly(to))) return false;
    return true;
  }

  /// แบ่งกลุ่ม: สัปดาห์นี้ / สัปดาห์ที่แล้ว / เดือนนี้ / เดือนที่แล้ว / ตามเดือน
  static List<MediaGroup> group(List<MediaItem> items, DateTime now) {
    final today = dateOnly(now);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final lastMonday = monday.subtract(const Duration(days: 7));
    final monthStart = DateTime(now.year, now.month);
    final lastMonthStart = DateTime(now.year, now.month - 1);

    String range(DateTime a) =>
        '(${ThaiDate.dayMonth(a)} - ${ThaiDate.dayMonth(a.add(const Duration(days: 6)))})';

    (String, String?) bucket(DateTime d) {
      final day = dateOnly(d);
      if (!day.isBefore(monday)) return ('สัปดาห์นี้', range(monday));
      if (!day.isBefore(lastMonday)) {
        return ('สัปดาห์ที่แล้ว', range(lastMonday));
      }
      if (!day.isBefore(monthStart)) {
        return ('เดือนนี้', '(${ThaiDate.monthYear(now)})');
      }
      if (!day.isBefore(lastMonthStart)) {
        return ('เดือนที่แล้ว', '(${ThaiDate.monthYear(lastMonthStart)})');
      }
      return (ThaiDate.monthYear(day), null);
    }

    final groups = <(String, String?), List<MediaItem>>{};
    for (final item in items) {
      groups.putIfAbsent(bucket(item.date), () => []).add(item);
    }
    final entries = groups.entries.toList();
    return [
      for (var i = 0; i < entries.length; i++)
        MediaGroup(
          title: entries[i].key.$1,
          subtitle: entries[i].key.$2,
          items: entries[i].value,
          isCurrent: i == 0,
        ),
    ];
  }
}
