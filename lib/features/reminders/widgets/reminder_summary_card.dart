import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';
import '../bloc/reminders_bloc.dart';

/// "วันนี้มี 4 เตือนความจำ" + วงความคืบหน้า
class ReminderSummaryCard extends StatelessWidget {
  const ReminderSummaryCard({super.key, required this.state});

  final RemindersState state;

  @override
  Widget build(BuildContext context) {
    final total = state.totalCount;
    final done = state.doneCount;
    final left = total - done;
    final dayLabel = ThaiDate.relativeDay(state.selectedDay, now: state.now);

    final title = total == 0
        ? '$dayLabelไม่มีเตือนความจำ'
        : '$dayLabelมี $total เตือนความจำ';
    final subtitle = total == 0
        ? 'แตะ "เพิ่มการเตือนความจำใหม่" เพื่อเริ่มวางแผน'
        : left == 0
        ? 'ทำสำเร็จครบทุกรายการแล้ว 🎉'
        : 'ทำสำเร็จแล้ว $done รายการ (เหลือ $left งาน)';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE6E8FF), Color(0xFFF1F2FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1B4B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 46,
            height: 46,
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: state.progress),
                  duration: const Duration(milliseconds: 400),
                  builder: (_, v, _) => CircularProgressIndicator(
                    value: v,
                    strokeWidth: 4,
                    backgroundColor: Colors.white,
                    color: AppColors.primary,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Center(
                  child: Text(
                    '${(state.progress * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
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
