import 'package:flutter/material.dart';

import 'app.dart';
import 'core/services/reminder_notifications.dart';
import 'data/datasources/note_local_datasource.dart';
import 'data/repositories/note_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // เปิด Hive box (local storage) ก่อนรันแอป
  final local = await NoteLocalDataSource.init();
  final repository = NoteRepository(local);

  // แจ้งเตือนในเครื่อง (Android / iOS / macOS) ให้เด้งแม้ปิดแอป
  await ReminderNotifications.instance.init();

  runApp(MemoSnapApp(noteRepository: repository));
}
