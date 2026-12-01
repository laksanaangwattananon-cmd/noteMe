import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/note_repository.dart';
import '../home/bloc/home_bloc.dart';
import '../home/view/home_page.dart';
import '../editor/view/note_editor_page.dart';
import '../home/widgets/home_bottom_nav.dart';
import '../media/bloc/media_bloc.dart';
import '../media/view/media_page.dart';
import '../reminders/bloc/reminders_bloc.dart';
import '../reminders/view/reminders_page.dart';

/// แท็บของ bottom nav (index 1 คือปุ่ม "เขียนโน้ต" ไม่ใช่แท็บ)
abstract final class ShellTab {
  static const notes = 0;
  static const reminders = 2;
  static const search = 3;
}

class ShellTabCubit extends Cubit<int> {
  ShellTabCubit() : super(ShellTab.notes);

  void select(int tab) => emit(tab);
}

/// โครงหลักของแอป: ถือ bloc ที่ใช้ร่วมกันข้ามแท็บ + bottom nav
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.read<NoteRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ShellTabCubit()),
        BlocProvider(
          create: (_) =>
              HomeBloc(repository: repository)..add(const HomeStarted()),
        ),
        BlocProvider(
          create: (_) =>
              RemindersBloc(repository: repository)
                ..add(const RemindersStarted()),
        ),
        BlocProvider(
          create: (_) =>
              MediaBloc(repository: repository)..add(const MediaStarted()),
        ),
      ],
      child: const _ShellView(),
    );
  }
}

class _ShellView extends StatelessWidget {
  const _ShellView();

  @override
  Widget build(BuildContext context) {
    final tab = context.watch<ShellTabCubit>().state;
    return Scaffold(
      body: IndexedStack(
        index: switch (tab) {
          ShellTab.reminders => 1,
          ShellTab.search => 2,
          _ => 0,
        },
        children: const [HomeView(), RemindersView(), MediaView()],
      ),
      bottomNavigationBar: BlocSelector<HomeBloc, HomeState, int>(
        selector: (s) => s.pendingReminderCount,
        builder: (context, badge) => HomeBottomNav(
          currentIndex: tab,
          reminderBadge: badge,
          onTap: context.read<ShellTabCubit>().select,
          onCompose: () => NoteEditorPage.open(context),
        ),
      ),
    );
  }
}
