import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../bloc/home_bloc.dart';

class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F2F6),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),
            const Icon(Icons.search, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: (q) =>
                    context.read<HomeBloc>().add(HomeSearchChanged(q)),
                decoration: const InputDecoration(
                  hintText: 'ค้นหาโน้ต, แท็ก, หรือรูปภาพ...',
                  hintStyle: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.document_scanner_outlined,
                color: AppColors.primary,
                size: 22,
              ),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.mic_none_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}
