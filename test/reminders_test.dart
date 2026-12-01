import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:memosnap/data/datasources/note_local_datasource.dart';
import 'package:memosnap/data/models/checklist_item.dart';
import 'package:memosnap/data/models/note.dart';
import 'package:memosnap/data/models/reminder_occurrence.dart';
import 'package:memosnap/data/repositories/note_repository.dart';
import 'package:memosnap/features/reminders/bloc/reminders_bloc.dart';

/// เวลาคงที่: พุธ 15 พ.ค. 2024 11:00 น.
final _now = DateTime(2024, 5, 15, 11);

Note _note(
  String id,
  DateTime at, {
  ReminderRepeat repeat = ReminderRepeat.none,
  bool done = false,
  List<DateTime> log = const [],
}) => Note(
  id: id,
  title: id,
  reminderAt: at,
  repeat: repeat,
  reminderDone: done,
  reminderDoneLog: log,
  createdAt: _now,
  updatedAt: _now,
);

void main() {
  group('ReminderSchedule', () {
    test('one-off reminder appears only on its own day', () {
      final n = _note('a', DateTime(2024, 5, 15, 14));
      expect(
        ReminderSchedule.occurrenceOn(n, DateTime(2024, 5, 15)),
        n.reminderAt,
      );
      expect(ReminderSchedule.occurrenceOn(n, DateTime(2024, 5, 16)), isNull);
    });

    test('daily repeats from start day; weekly only on same weekday', () {
      final daily = _note(
        'd',
        DateTime(2024, 5, 13, 17, 30),
        repeat: ReminderRepeat.daily,
      );
      expect(
        ReminderSchedule.occurrenceOn(daily, DateTime(2024, 5, 12)),
        isNull,
      );
      expect(
        ReminderSchedule.occurrenceOn(daily, DateTime(2024, 5, 20)),
        DateTime(2024, 5, 20, 17, 30),
      );

      final weekly = _note(
        'w',
        DateTime(2024, 5, 13, 9),
        repeat: ReminderRepeat.weekly,
      );
      expect(
        ReminderSchedule.occurrenceOn(weekly, DateTime(2024, 5, 20)),
        DateTime(2024, 5, 20, 9),
      );
      expect(
        ReminderSchedule.occurrenceOn(weekly, DateTime(2024, 5, 21)),
        isNull,
      );
    });

    test('done state of a repeating reminder is per day', () {
      final daily = _note(
        'd',
        DateTime(2024, 5, 13, 17, 30),
        repeat: ReminderRepeat.daily,
      );
      final doneToday = ReminderSchedule.markDone(daily, _now, _now);
      expect(ReminderSchedule.occurrence(doneToday, _now)!.isDone, isTrue);
      expect(
        ReminderSchedule.occurrence(doneToday, DateTime(2024, 5, 16))!.isDone,
        isFalse,
      );

      final undone = ReminderSchedule.markUndone(doneToday, _now);
      expect(ReminderSchedule.occurrence(undone, _now)!.isDone, isFalse);
    });

    test('snoozing an overdue reminder counts from now', () {
      final n = _note('a', DateTime(2024, 5, 15, 10)); // เลยมา 1 ชม.
      final s = ReminderSchedule.snooze(
        n,
        n.reminderAt!,
        const Duration(hours: 1),
        _now,
      );
      expect(s.reminderAt, DateTime(2024, 5, 15, 12));
    });

    test('snoozing an upcoming reminder counts from its own time', () {
      final n = _note('a', DateTime(2024, 5, 15, 14));
      final s = ReminderSchedule.snooze(
        n,
        n.reminderAt!,
        const Duration(minutes: 15),
        _now,
      );
      expect(s.reminderAt, DateTime(2024, 5, 15, 14, 15));
    });
  });

  group('RemindersBloc', () {
    late Directory dir;
    late NoteRepository repo;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('hive_rem_test');
      Hive.init(dir.path);
      if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(NoteAdapter());
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(ChecklistItemAdapter());
      }
      final box = await Hive.openBox<Note>(NoteLocalDataSource.boxName);
      final meta = await Hive.openBox<dynamic>(NoteLocalDataSource.metaBoxName);
      repo = NoteRepository(NoteLocalDataSource(box, meta));
      for (final n in [
        _note('overdue', DateTime(2024, 5, 15, 10)),
        _note('upcoming', DateTime(2024, 5, 15, 14)),
        _note(
          'daily',
          DateTime(2024, 5, 10, 17, 30),
          repeat: ReminderRepeat.daily,
        ),
        _note(
          'done',
          DateTime(2024, 5, 15, 8, 30),
          done: true,
          log: [DateTime(2024, 5, 15, 8, 35)],
        ),
        _note('tomorrow', DateTime(2024, 5, 16, 9)),
      ]) {
        await repo.saveNote(n);
      }
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await dir.delete(recursive: true);
    });

    Future<RemindersBloc> started() async {
      final bloc = RemindersBloc(repository: repo, clock: () => _now)
        ..add(const RemindersStarted());
      await bloc.stream.firstWhere((s) => s.status == RemindersStatus.success);
      return bloc;
    }

    test('builds today timeline, counts and calendar markers', () async {
      final bloc = await started();
      final s = bloc.state;

      expect(s.totalCount, 4);
      expect(s.doneCount, 1);
      expect(s.progress, 0.25);
      expect(s.countFor(ReminderFilter.upcoming), 2);
      expect(s.countFor(ReminderFilter.overdue), 1);
      expect(s.countFor(ReminderFilter.repeating), 1);
      // ยังไม่เสร็จเรียงตามเวลาก่อน แล้วค่อยตามด้วยที่เสร็จแล้ว
      expect(s.visibleOccurrences.map((o) => o.note.id), [
        'overdue',
        'upcoming',
        'daily',
        'done',
      ]);

      expect(s.weekDays.first, DateTime(2024, 5, 13)); // จันทร์
      expect(s.markersFor(DateTime(2024, 5, 15)), [
        DayMarker.overdue,
        DayMarker.pending,
        DayMarker.done,
      ]);
      expect(s.markersFor(DateTime(2024, 5, 16)), [DayMarker.pending]);
      await bloc.close();
    });

    test('mark done, snooze and remove/restore', () async {
      final bloc = await started();
      final day = DateTime(2024, 5, 15);

      bloc.add(ReminderDoneToggled('overdue', day));
      await bloc.stream.firstWhere((s) => s.doneCount == 2);
      expect(
        repo.getNotes().firstWhere((n) => n.id == 'overdue').reminderDone,
        isTrue,
      );

      bloc.add(
        ReminderSnoozed(
          'upcoming',
          DateTime(2024, 5, 15, 14),
          const Duration(hours: 1),
        ),
      );
      await bloc.stream.firstWhere(
        (s) =>
            s.notes.firstWhere((n) => n.id == 'upcoming').reminderAt ==
            DateTime(2024, 5, 15, 15),
      );

      final original = bloc.state.notes.firstWhere((n) => n.id == 'tomorrow');
      bloc.add(const ReminderRemoved('tomorrow'));
      await bloc.stream.firstWhere(
        (s) => s.notes.firstWhere((n) => n.id == 'tomorrow').reminderAt == null,
      );
      bloc.add(ReminderRestored(original));
      await bloc.stream.firstWhere(
        (s) => s.notes.firstWhere((n) => n.id == 'tomorrow').reminderAt != null,
      );
      await bloc.close();
    });

    test('week shift moves selected day by 7 days', () async {
      final bloc = await started();
      bloc.add(const RemindersWeekShifted(1));
      await bloc.stream.firstWhere(
        (s) => s.selectedDay == DateTime(2024, 5, 22),
      );
      expect(bloc.state.isCurrentWeek, isFalse);
      await bloc.close();
    });
  });
}
