import 'package:flutter/material.dart';

import 'app.dart';
import 'data/datasources/note_local_datasource.dart';
import 'data/repositories/note_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // เปิด Hive box (local storage) ก่อนรันแอป
  final local = await NoteLocalDataSource.init();
  final repository = NoteRepository(local);

  runApp(MemoSnapApp(noteRepository: repository));
}
