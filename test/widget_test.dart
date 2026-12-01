import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:memosnap/data/datasources/note_local_datasource.dart';
import 'package:memosnap/data/models/checklist_item.dart';
import 'package:memosnap/data/models/note.dart';
import 'package:memosnap/data/repositories/note_repository.dart';
import 'package:memosnap/features/home/bloc/home_bloc.dart';

void main() {
  late Directory dir;
  late NoteRepository repo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hive_test');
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

  test('seeds sample notes and persists them in Hive', () async {
    await repo.seedIfNeeded();
    expect(repo.getNotes(), hasLength(20));

    // เรียกซ้ำต้องไม่ใส่ข้อมูลตัวอย่างซ้ำ
    await repo.seedIfNeeded();
    expect(repo.getNotes(), hasLength(20));

    await Hive.close();
    final box = await Hive.openBox<Note>(NoteLocalDataSource.boxName);
    final reopened = box.values.toList();
    expect(reopened, hasLength(20));
    expect(reopened.any((n) => n.checklist.isNotEmpty), isTrue);
    // field ใหม่ของเตือนความจำต้องอ่านกลับจาก Hive ได้ครบ
    final daily = reopened.firstWhere((n) => n.repeat == ReminderRepeat.daily);
    expect(daily.reminderDoneLog, hasLength(2));
    expect(reopened.any((n) => n.location != null), isTrue);
  });

  test('HomeBloc loads notes, filters by tag and toggles checklist', () async {
    final bloc = HomeBloc(repository: repo)..add(const HomeStarted());
    await bloc.stream.firstWhere((s) => s.status == HomeStatus.success);
    expect(bloc.state.notes, hasLength(20));
    expect(bloc.state.todayReminders, isNotEmpty);
    expect(bloc.state.pendingReminderCount, bloc.state.todayReminders.length);

    bloc.add(const HomeFilterChanged(TagNotesFilter('งาน')));
    await bloc.stream.first;
    expect(bloc.state.visibleNotes.every((n) => n.tag == 'งาน'), isTrue);

    final target = bloc.state.notes.firstWhere((n) => n.checklist.length == 5);
    bloc.add(HomeChecklistItemToggled(target.id, 2));
    final updated = await bloc.stream
        .map((s) => s.notes.firstWhere((n) => n.id == target.id))
        .firstWhere((n) => n.checklist[2].isDone);
    expect(updated.checklistDone, 4);

    await bloc.close();
  });

  test('delete all notes, then undo restores them', () async {
    final bloc = HomeBloc(repository: repo)..add(const HomeStarted());
    await bloc.stream.firstWhere((s) => s.status == HomeStatus.success);
    final backup = [...bloc.state.notes];
    expect(backup, isNotEmpty);

    bloc.add(const HomeAllNotesDeleted());
    await bloc.stream.firstWhere((s) => s.notes.isEmpty);
    expect(repo.getNotes(), isEmpty);

    // ข้อมูลตัวอย่างต้องไม่กลับมาเองหลังลบ
    await repo.seedIfNeeded();
    expect(repo.getNotes(), isEmpty);

    bloc.add(HomeNotesRestored(backup));
    await bloc.stream.firstWhere((s) => s.notes.length == backup.length);
    await bloc.close();
  });
}
