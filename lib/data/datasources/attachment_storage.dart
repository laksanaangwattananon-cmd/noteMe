import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/attachment_image.dart';

/// เก็บรูปที่ถ่าย/เลือกมาให้อยู่ถาวร
/// - มือถือ/เดสก์ท็อป: คัดลอกไปโฟลเดอร์ของแอป (ไฟล์จาก image_picker อยู่ในโฟลเดอร์ชั่วคราว)
/// - เว็บ: ไม่มีระบบไฟล์ และ path ที่ได้เป็น blob: ที่หายเมื่อรีเฟรช → เก็บเป็น data URI ใน Hive แทน
class AttachmentStorage {
  const AttachmentStorage();

  static const _folder = 'attachments';

  Future<List<String>> importAll(List<XFile> files) async {
    if (kIsWeb) {
      return [
        for (final f in files)
          AttachmentImage.toDataUri(
            await f.readAsBytes(),
            mime: f.mimeType ?? 'image/jpeg',
          ),
      ];
    }

    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$_folder');
    await dir.create(recursive: true);
    final paths = <String>[];
    for (final f in files) {
      final dot = f.name.lastIndexOf('.');
      final ext = dot >= 0 ? f.name.substring(dot) : '.jpg';
      final target = '${dir.path}/${const Uuid().v4()}$ext';
      await f.saveTo(target);
      paths.add(target);
    }
    return paths;
  }
}
