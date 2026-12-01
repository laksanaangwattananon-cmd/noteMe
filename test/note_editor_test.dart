import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:memosnap/data/datasources/note_local_datasource.dart';
import 'package:memosnap/data/models/checklist_item.dart';
import 'package:memosnap/data/models/media_item.dart';
import 'package:memosnap/data/models/note.dart';
import 'package:memosnap/data/repositories/note_repository.dart';
import 'package:memosnap/features/editor/cubit/note_editor_cubit.dart';

const _short = Duration(milliseconds: 20);
Future<void> _wait([Duration d = const Duration(milliseconds: 60)]) =>
    Future.delayed(d);

void main() {
  late Directory dir;
  late NoteRepository repo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hive_editor_test');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(NoteAdapter());
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ChecklistItemAdapter());
    }
    final box = await Hive.openBox<Note>(NoteLocalDataSource.boxName);
    final meta = await Hive.openBox<dynamic>(NoteLocalDataSource.metaBoxName);
    repo = NoteRepository(NoteLocalDataSource(box, meta));
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  NoteEditorCubit cubit({Note? note}) => NoteEditorCubit(
    repository: repo,
    note: note,
    autosaveDelay: _short,
    typingCommitDelay: _short,
  );

  test('continuous typing is one undo step; redo restores it', () async {
    final c = cubit();
    c.titleChanged('ร');
    c.titleChanged('รา');
    c.titleChanged('ราย');
    await _wait();
    c.titleChanged('รายการ');
    await _wait();

    c.undo();
    expect(c.state.draft.title, 'ราย');
    c.undo();
    expect(c.state.draft.title, '');
    expect(c.state.canUndo, isFalse);
    c.redo();
    c.redo();
    expect(c.state.draft.title, 'รายการ');
    expect(c.state.canRedo, isFalse);
    await c.close();
  });

  test('checklist add / toggle / edit / reorder / remove with undo', () async {
    final c = cubit();
    c.addItem('สั่งเค้ก');
    c.addItem('จองโต๊ะ');
    c.addItem('ซื้อลูกโป่ง');
    c.toggleItem(0);
    expect(c.state.draft.checklistDone, 1);

    c.reorderItems(2, 0); // ซื้อลูกโป่ง ขึ้นบนสุด
    expect(c.state.draft.checklist.map((e) => e.text), [
      'ซื้อลูกโป่ง',
      'สั่งเค้ก',
      'จองโต๊ะ',
    ]);
    c.reorderItems(0, 2);
    expect(c.state.draft.checklist.map((e) => e.text), [
      'สั่งเค้ก',
      'จองโต๊ะ',
      'ซื้อลูกโป่ง',
    ]);

    c.editItem(1, 'จองโต๊ะ 10 ที่');
    c.removeItem(2);
    expect(c.state.draft.checklist.map((e) => e.text), [
      'สั่งเค้ก',
      'จองโต๊ะ 10 ที่',
    ]);
    c.undo();
    expect(c.state.draft.checklist, hasLength(3));
    await c.close();
  });

  test('autosaves a new note, then keeps updating the same note', () async {
    final c = cubit();
    c.titleChanged('ปาร์ตี้วันเกิด');
    c.setTag('#จัดงานเลี้ยง');
    c.setColor(0xFFDB2777);
    c.addImages(['/tmp/cake.jpg']);
    await _wait(const Duration(milliseconds: 120));

    expect(repo.getNotes(), hasLength(1));
    final saved = repo.getNotes().single;
    expect(saved.tag, 'จัดงานเลี้ยง');
    expect(saved.colorValue, 0xFFDB2777);
    expect(saved.imagePaths, ['/tmp/cake.jpg']);
    expect(c.state.saveStatus, SaveStatus.saved);

    c.contentChanged('รับเค้กก่อนบ่าย 3');
    await c.close(); // ปิดหน้าก่อน autosave → ต้องบันทึกให้
    expect(repo.getNotes(), hasLength(1));
    expect(repo.getNotes().single.content, 'รับเค้กก่อนบ่าย 3');
  });

  test('empty new note is never saved', () async {
    final c = cubit();
    c.titleChanged('   ');
    expect(await c.save(), isFalse);
    await c.close();
    expect(repo.getNotes(), isEmpty);
  });

  test(
    'editing keeps untouched fields; changing reminder resets done state',
    () async {
      final at = DateTime(2025, 5, 15, 17);
      final original = Note(
        id: 'n1',
        title: 'เดิม',
        isPinned: true,
        amount: 500,
        reminderAt: at,
        reminderDone: true,
        reminderDoneLog: [at],
        createdAt: DateTime(2025, 5, 1),
        updatedAt: DateTime(2025, 5, 1),
      );
      await repo.saveNote(original);

      final c = cubit(note: original);
      c.titleChanged('ใหม่');
      await c.save();
      var n = repo.findNote('n1')!;
      expect(
        (n.title, n.isPinned, n.amount, n.reminderDone),
        ('ใหม่', true, 500.0, true),
      );
      expect(n.createdAt, DateTime(2025, 5, 1));

      c.setReminder(
        at.add(const Duration(hours: 1)),
        repeat: ReminderRepeat.daily,
        remindBeforeMinutes: 15,
      );
      await c.save();
      n = repo.findNote('n1')!;
      expect(n.reminderDone, isFalse);
      expect(n.reminderDoneLog, isEmpty);
      expect((n.repeat, n.remindBeforeMinutes), (ReminderRepeat.daily, 15));

      c.clearReminder();
      await c.save();
      expect(repo.findNote('n1')!.reminderAt, isNull);
      await c.close();
    },
  );

  test('rename image: undo, remove keeps captions aligned, persists', () async {
    final c = cubit();
    c.titleChanged('ทริป');
    c.addImages(['/tmp/a.jpg', '/tmp/b.jpg']);
    c.renameImage(1, '  ทะเล  ');
    expect(c.state.draft.normalizedCaptions, ['', 'ทะเล']);

    c.undo();
    expect(c.state.draft.normalizedCaptions, ['', '']);
    c.redo();

    c.addImages(['/tmp/c.jpg']);
    c.renameImage(2, 'ภูเขา');
    c.removeImage(0);
    expect(c.state.draft.imagePaths, ['/tmp/b.jpg', '/tmp/c.jpg']);
    expect(c.state.draft.normalizedCaptions, ['ทะเล', 'ภูเขา']);

    c.renameImage(1, ''); // ว่าง = กลับไปใช้ชื่อเริ่มต้น
    expect(await c.save(), isTrue);
    final id = c.state.noteId!;
    await c.close();

    await Hive.box<Note>(NoteLocalDataSource.boxName).close();
    final box = await Hive.openBox<Note>(NoteLocalDataSource.boxName);
    final saved = box.get(id)!;
    expect(saved.imageCaptions, ['ทะเล', '']);
    expect(saved.imageCaptionAt(0), 'ทะเล');
    expect(saved.imageCaptionAt(1), isNull);
    expect(MediaItem(note: saved, index: 0).caption, 'ทะเล');
    expect(MediaItem(note: saved, index: 1).caption, 'c');
  });
}
