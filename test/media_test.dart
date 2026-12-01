import 'package:flutter_test/flutter_test.dart';
import 'package:memosnap/data/models/checklist_item.dart';
import 'package:memosnap/data/models/media_item.dart';
import 'package:memosnap/data/models/note.dart';
import 'package:memosnap/features/media/bloc/media_bloc.dart';

/// พุธ 16 เม.ย. 2025 10:00 น. → สัปดาห์นี้ = 14–20 เม.ย.
final _now = DateTime(2025, 4, 16, 10);

Note _note(
  String id,
  String title,
  List<String> images,
  DateTime at, {
  String? tag,
  String content = '',
}) => Note(
  id: id,
  title: title,
  content: content,
  tag: tag,
  imagePaths: images,
  checklist: const [ChecklistItem(text: 'นม')],
  createdAt: at,
  updatedAt: at,
);

final _notes = [
  _note(
    'bill',
    'มื้อค่ำ',
    ['บิลมื้อค่ำ.jpg'],
    DateTime(2025, 4, 15),
    tag: 'การเงิน',
  ),
  _note(
    'logo',
    'คอนเซปต์',
    ['โลโก้ 1.jpg', 'โลโก้ 2.jpg'],
    DateTime(2025, 4, 14),
    tag: 'ออกแบบ',
  ),
  _note('po', 'ใบสั่งซื้อ PO', ['po.jpg'], DateTime(2025, 4, 9), tag: 'งาน'),
  _note(
    'nan',
    'ทริปเที่ยวน่าน',
    ['ดอยเสมอดาว.jpg'],
    DateTime(2025, 3, 20),
    tag: 'ท่องเที่ยว',
    content: 'ทะเลหมอก',
  ),
  _note('text', 'โน้ตไม่มีรูป', const [], DateTime(2025, 4, 16)),
];

MediaState _state({
  String query = '',
  DateTime? from,
  DateTime? to,
  MediaCategory category = const AllMediaCategory(),
}) => MediaState(
  now: _now,
  status: MediaStatus.success,
  notes: _notes,
  query: query,
  from: from,
  to: to,
  category: category,
);

void main() {
  test('collects every attached image, newest first', () {
    final items = _state().allItems;
    expect(items.map((m) => m.caption), [
      'บิลมื้อค่ำ',
      'โลโก้ 1',
      'โลโก้ 2',
      'po',
      'ดอยเสมอดาว',
    ]);
  });

  test('groups by this week / last week / last month', () {
    final groups = _state().groups;
    expect(groups.map((g) => g.title), [
      'สัปดาห์นี้',
      'สัปดาห์ที่แล้ว',
      'เดือนที่แล้ว',
    ]);
    expect(groups.first.subtitle, '(14 เม.ย. - 20 เม.ย.)');
    expect(groups.first.items, hasLength(3));
    expect(groups.first.isCurrent, isTrue);
    expect(groups.last.subtitle, '(มีนาคม 2025)');
  });

  test(
    'keyword search matches captions, content and checklist; all words required',
    () {
      expect(_state(query: 'ดอย').visibleItems.single.note.id, 'nan');
      expect(_state(query: 'ทะเลหมอก').visibleItems.single.note.id, 'nan');
      expect(
        _state(query: 'โลโก้ 2').visibleItems.map((m) => m.note.id).toSet(),
        {'logo'},
      );
      expect(_state(query: 'โลโก้ ทะเลหมอก').visibleItems, isEmpty);
      expect(_state(query: 'นม').visibleNotes, hasLength(5));
    },
  );

  test('#tag search and tag chip', () {
    expect(_state(query: '#การเงิน').visibleItems.single.note.id, 'bill');
    expect(
      _state(category: const TagMediaCategory('ออกแบบ')).visibleItems,
      hasLength(2),
    );
  });

  test('date range is inclusive', () {
    final s = _state(from: DateTime(2025, 4, 9), to: DateTime(2025, 4, 14));
    expect(s.visibleItems.map((m) => m.note.id).toSet(), {'logo', 'po'});
  });

  test('documents/receipts category', () {
    final docs = _state(category: const DocumentMediaCategory()).visibleItems;
    expect(docs.map((m) => m.note.id).toSet(), {'bill', 'po'});
    expect(MediaLibrary.kindOf(_notes[3], 'ดอยเสมอดาว'), MediaKind.travel);
  });
}
