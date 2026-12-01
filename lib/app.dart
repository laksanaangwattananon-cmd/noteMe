import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'data/repositories/note_repository.dart';
import 'features/shell/main_shell.dart';

class MemoSnapApp extends StatelessWidget {
  const MemoSnapApp({super.key, required this.noteRepository});

  final NoteRepository noteRepository;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: noteRepository,
      child: MaterialApp(
        title: 'MemoSnap',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const MainShell(),
      ),
    );
  }
}
