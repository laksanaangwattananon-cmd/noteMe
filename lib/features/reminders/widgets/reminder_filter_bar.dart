import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../bloc/reminders_bloc.dart';

class ReminderFilterBar extends StatelessWidget {
  const ReminderFilterBar({super.key, required this.state});

  final RemindersState state;

  @override
  Widget build(BuildContext context) {
    const filters = ReminderFilter.values;
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final f = filters[i];
          final selected = f == state.filter;
          return Material(
            color: selected ? AppColors.primary : const Color(0xFFF1F2F6),
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () =>
                  context.read<RemindersBloc>().add(RemindersFilterChanged(f)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  child: Text(
                    f == ReminderFilter.repeating
                        ? f.label
                        : '${f.label} (${state.countFor(f)})',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
