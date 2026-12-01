import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../bloc/home_bloc.dart';
import '../widgets/filter_chips_bar.dart';
import '../widgets/home_header.dart';
import '../widgets/home_search_bar.dart';
import '../widgets/notes_section.dart';
import '../widgets/reminder_section.dart';

/// หน้าโน้ตทั้งหมด (HomeBloc ถูก provide จาก MainShell)
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) {
            switch (state.status) {
              case HomeStatus.initial:
              case HomeStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case HomeStatus.failure:
                return Center(
                  child: Text(state.errorMessage ?? 'เกิดข้อผิดพลาด'),
                );
              case HomeStatus.success:
                return _HomeContent(state: state);
            }
          },
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final reminders = state.todayReminders;
    final notes = state.visibleNotes;

    return Column(
      children: [
        const HomeTopBar(),
        Expanded(
          child: ColoredBox(
            color: AppColors.background,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Container(
                    color: AppColors.surface,
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GreetingSection(todayCount: reminders.length),
                        const SizedBox(height: 16),
                        const HomeSearchBar(),
                        const SizedBox(height: 16),
                        ReminderSection(reminders: reminders),
                        const SizedBox(height: 16),
                        FilterChipsBar(state: state),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
                SliverToBoxAdapter(
                  child: NotesHeader(
                    count: notes.length,
                    totalCount: state.notes.length,
                    viewMode: state.viewMode,
                  ),
                ),
                SliverToBoxAdapter(
                  child: NotesGrid(notes: notes, viewMode: state.viewMode),
                ),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'บันทึกครบทุกรายการแล้ว',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
