import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';
import '../../../data/models/reminder_occurrence.dart';
import '../bloc/reminders_bloc.dart';

/// แถบปฏิทินรายสัปดาห์: เลือกเดือน / ปัดซ้ายขวาเปลี่ยนสัปดาห์ / แตะเลือกวัน
class WeekCalendar extends StatelessWidget {
  const WeekCalendar({super.key, required this.state});

  final RemindersState state;

  Future<void> _pickDate(BuildContext context) async {
    final bloc = context.read<RemindersBloc>();
    final picked = await showDatePicker(
      context: context,
      initialDate: state.selectedDay,
      firstDate: DateTime(state.now.year - 2),
      lastDate: DateTime(state.now.year + 3),
    );
    if (picked != null) bloc.add(RemindersDaySelected(picked));
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RemindersBloc>();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: _cardDecoration,
      child: Column(
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _pickDate(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Text(
                        ThaiDate.monthYear(state.selectedDay),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.expand_more, size: 20),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              _ThisWeekPill(
                active: state.isCurrentWeek,
                onTap: () => bloc.add(RemindersDaySelected(state.now)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v.abs() < 200) return;
              bloc.add(RemindersWeekShifted(v < 0 ? 1 : -1));
            },
            child: Row(
              children: [
                for (final day in state.weekDays)
                  Expanded(
                    child: _DayCell(
                      day: day,
                      selected: isSameDay(day, state.selectedDay),
                      isToday: isSameDay(day, state.now),
                      markers: state.markersFor(day),
                      onTap: () => bloc.add(RemindersDaySelected(day)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _cardDecoration = BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.all(Radius.circular(20)),
  boxShadow: [
    BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, 3)),
  ],
);

class _ThisWeekPill extends StatelessWidget {
  const _ThisWeekPill({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.primarySoft : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(color: active ? Colors.transparent : AppColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                active ? Icons.circle : Icons.today_outlined,
                size: active ? 8 : 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                active ? 'สัปดาห์นี้' : 'กลับวันนี้',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.markers,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool isToday;
  final List<DayMarker> markers;
  final VoidCallback onTap;

  static Color _markerColor(DayMarker m, bool onPrimary) => switch (m) {
    DayMarker.overdue => onPrimary ? const Color(0xFFFCA5A5) : AppColors.urgent,
    DayMarker.pending => const Color(0xFFA5B4FC),
    DayMarker.done => const Color(0xFF4ADE80),
  };

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? Colors.white
        : isToday
        ? AppColors.primary
        : AppColors.textPrimary;

    return Semantics(
      selected: selected,
      button: true,
      label: '${ThaiDate.dayMonth(day)} เตือน ${markers.length} สถานะ',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Text(
                ThaiDate.weekdayShort[day.weekday - 1],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Colors.white.withValues(alpha: 0.85)
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final m in markers)
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: _markerColor(m, selected),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
