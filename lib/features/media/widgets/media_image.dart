import 'package:flutter/material.dart';

import '../../../core/utils/attachment_image.dart';
import '../../../data/models/media_item.dart';

extension MediaKindStyle on MediaKind {
  IconData get icon => switch (this) {
    MediaKind.receipt => Icons.receipt_long_outlined,
    MediaKind.document => Icons.description_outlined,
    MediaKind.card => Icons.badge_outlined,
    MediaKind.design => Icons.palette_outlined,
    MediaKind.home => Icons.chair_outlined,
    MediaKind.food => Icons.local_cafe_outlined,
    MediaKind.idea => Icons.lightbulb_outline,
    MediaKind.travel => Icons.flight_takeoff,
    MediaKind.photo => Icons.image_outlined,
  };

  /// สีไล่ของ placeholder เมื่อยังไม่มีไฟล์รูปจริง
  List<Color> get gradient => switch (this) {
    MediaKind.receipt => const [Color(0xFF3A3F4B), Color(0xFF9AA0AE)],
    MediaKind.document => const [Color(0xFFDCE6F2), Color(0xFF7D93B2)],
    MediaKind.card => const [Color(0xFF2F3440), Color(0xFF6C7A89)],
    MediaKind.design => const [Color(0xFFF1ECE2), Color(0xFFB8AA90)],
    MediaKind.home => const [Color(0xFFEDE7DD), Color(0xFFA89A84)],
    MediaKind.food => const [Color(0xFFE8DCCB), Color(0xFF7A5A3C)],
    MediaKind.idea => const [Color(0xFFF2B880), Color(0xFF8E6FB5)],
    MediaKind.travel => const [Color(0xFF9DC3A5), Color(0xFF3E6E73)],
    MediaKind.photo => const [Color(0xFFE0E7FF), Color(0xFF818CF8)],
  };
}

/// แสดงไฟล์รูปจริงถ้ามี ไม่งั้นเป็น placeholder ตามประเภท
class MediaImage extends StatelessWidget {
  const MediaImage({
    super.key,
    required this.path,
    required this.kind,
    this.iconSize = 40,
  });

  final String path;
  final MediaKind kind;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final image = AttachmentImage.provider(path);
    if (image != null) {
      return Image(
        image: image,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: kind.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          kind.icon,
          size: iconSize,
          color: Colors.white.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}
