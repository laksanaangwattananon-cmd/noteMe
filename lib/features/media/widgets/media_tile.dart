import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/media_item.dart';
import '../../editor/view/note_editor_page.dart';
import 'media_image.dart';

/// ช่องรูปใน Media Grid: แตะเพื่อเปิดโน้ตต้นทางที่รูปนี้
class MediaTile extends StatelessWidget {
  const MediaTile({super.key, required this.item});

  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    final kind = item.kind;
    return Semantics(
      button: true,
      label: 'รูป ${item.caption} จากโน้ต ${item.note.title}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            MediaImage(path: item.path, kind: kind, iconSize: 34),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(0, 0.1),
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xB3000000)],
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  color: Color(0xE6FFFFFF),
                  shape: BoxShape.circle,
                ),
                child: Icon(kind.icon, size: 15, color: AppColors.primary),
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Row(
                children: [
                  const Icon(Icons.link, size: 14, color: Colors.white),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      item.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => NoteEditorPage.open(
                    context,
                    note: item.note,
                    initialImage: item.index,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
