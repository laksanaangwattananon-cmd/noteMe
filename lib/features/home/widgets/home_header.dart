import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/thai_date.dart';

/// แถบบนสุด: โลโก้ MemoSnap + กระดิ่ง + avatar
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({super.key, this.subtitle = 'Notes'});

  /// ข้อความใต้โลโก้ เช่น "Notes" / "Reminders"
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF4338CA)],
              ),
            ),
            child: const Icon(
              Icons.bubble_chart,
              size: 14,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MemoSnap',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 4),
          const CircleAvatar(
            radius: 17,
            backgroundColor: Color(0xFFE0E7FF),
            child: Icon(Icons.person, color: AppColors.primary, size: 20),
          ),
        ],
      ),
    );
  }
}

/// คำทักทาย + จำนวนเตือนความจำวันนี้
class GreetingSection extends StatelessWidget {
  const GreetingSection({super.key, required this.todayCount});

  final int todayCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.wb_sunny_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                ThaiDate.greeting(),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (todayCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.urgentSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 7, color: AppColors.urgent),
                      SizedBox(width: 5),
                      Text(
                        'ด่วนวันนี้',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.urgent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 13.5),
              children: todayCount == 0
                  ? const [
                      TextSpan(text: 'วันนี้ไม่มีโน้ตเตือนความจำที่ต้องจัดการ'),
                    ]
                  : [
                      const TextSpan(text: 'คุณมีโน้ตเตือนความจำ '),
                      TextSpan(
                        text: '$todayCount รายการ',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const TextSpan(text: ' ที่ต้องจัดการวันนี้'),
                    ],
            ),
          ),
        ],
      ),
    );
  }
}
