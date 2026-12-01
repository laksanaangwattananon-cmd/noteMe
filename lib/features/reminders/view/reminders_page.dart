import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/widgets/home_header.dart';
import '../bloc/reminders_bloc.dart';
import '../widgets/create_reminder_sheet.dart';
import '../widgets/reminder_filter_bar.dart';
import '../widgets/reminder_summary_card.dart';
import '../widgets/reminder_timeline_card.dart';
import '../widgets/week_calendar.dart';

/// หน้ากำหนดการเตือนความจำ (RemindersBloc ถูก provide จาก MainShell)
class RemindersView extends StatelessWidget {
  const RemindersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeTopBar(subtitle: 'Reminders'),
            Expanded(
              child: ColoredBox(
                color: AppColors.background,
                child: BlocBuilder<RemindersBloc, RemindersState>(
                  builder: (context, state) => switch (state.status) {
                    RemindersStatus.initial || RemindersStatus.loading =>
                      const Center(child: CircularProgressIndicator()),
                    RemindersStatus.failure => Center(
                      child: Text(state.errorMessage ?? 'เกิดข้อผิดพลาด'),
                    ),
                    RemindersStatus.success => _RemindersContent(state: state),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton.icon(
            onPressed: () => CreateReminderSheet.show(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: const StadiumBorder(),
              elevation: 6,
              shadowColor: AppColors.primary.withValues(alpha: 0.5),
            ),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text(
              'เพิ่มการเตือนความจำใหม่',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    );
  }
}

class _RemindersContent extends StatelessWidget {
  const _RemindersContent({required this.state});

  final RemindersState state;

  @override
  Widget build(BuildContext context) {
    final items = state.visibleOccurrences;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverList.list(
            children: [
              WeekCalendar(state: state),
              const SizedBox(height: 14),
              ReminderSummaryCard(state: state),
              const SizedBox(height: 14),
            ],
          ),
        ),
        SliverToBoxAdapter(child: ReminderFilterBar(state: state)),
        const SliverToBoxAdapter(child: SizedBox(height: 14)),
        if (items.isEmpty)
          SliverToBoxAdapter(child: _EmptyState(filter: state.filter))
        else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) =>
                  ReminderTimelineCard(occurrence: items[i], now: state.now),
            ),
          ),
          const SliverToBoxAdapter(child: _SwipeHint()),
        ],
        // เว้นที่ให้ปุ่ม "เพิ่มการเตือนความจำใหม่" ที่ลอยอยู่
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.swipe_outlined, size: 16, color: AppColors.primary),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'ปัดการ์ดไปทางซ้ายเพื่อเลื่อนเวลา หรือปัดขวาเพื่อลบ',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filter});

  final ReminderFilter filter;

  @override
  Widget build(BuildContext context) {
    final message = filter == ReminderFilter.all
        ? 'ไม่มีเตือนความจำในวันนี้'
        : 'ไม่มีรายการ "${filter.label}"';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 32,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'เลือกวันอื่นจากแถบปฏิทิน หรือเพิ่มการเตือนใหม่',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
