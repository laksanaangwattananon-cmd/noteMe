import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/services/reminder_notifications.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/note_repository.dart';
import 'features/editor/view/note_editor_page.dart';
import 'features/shell/main_shell.dart';

class MemoSnapApp extends StatefulWidget {
  const MemoSnapApp({super.key, required this.noteRepository});

  final NoteRepository noteRepository;

  @override
  State<MemoSnapApp> createState() => _MemoSnapAppState();
}

class _MemoSnapAppState extends State<MemoSnapApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _notifications = ReminderNotifications.instance;
  final _subs = <StreamSubscription<Object?>>[];

  NoteRepository get _repo => widget.noteRepository;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // ตั้งแจ้งเตือนในเครื่องใหม่ทุกครั้งที่โน้ตเปลี่ยน
    _subs
      ..add(_repo.watchNotes().listen(_notifications.sync))
      ..add(_notifications.tapped.listen(_openNote));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final launchId = _notifications.takeLaunchNoteId();
      if (launchId != null) _openNote(launchId);
      await _notifications.requestPermissions();
      _syncNow();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // เตือนซ้ำถูกตั้งล่วงหน้าเป็นช่วง ๆ → เปิดแอปกลับมาก็ต่ออายุให้
    if (state == AppLifecycleState.resumed) _syncNow();
  }

  void _syncNow() => _notifications.sync(_repo.getNotes());

  void _openNote(String id) {
    final note = _repo.findNote(id);
    final context = _navigatorKey.currentContext;
    if (note == null || context == null) return;
    NoteEditorPage.open(context, note: note);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: _repo,
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'MemoSnap',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const MainShell(),
      ),
    );
  }
}
