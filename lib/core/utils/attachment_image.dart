import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// แปลง path ของรูปแนบเป็น ImageProvider
/// - มือถือ/เดสก์ท็อป: path ไฟล์ในเครื่อง
/// - เว็บ: data URI (`data:image/jpeg;base64,...`) เพราะเว็บไม่มีระบบไฟล์
/// คืน null ถ้าไม่มีรูปจริง (ข้อมูลตัวอย่าง) → ให้แสดง placeholder
abstract final class AttachmentImage {
  static bool isDataUri(String path) => path.startsWith('data:');

  /// cache bytes ที่ถอดรหัสแล้ว ไม่งั้นทุกครั้งที่ rebuild จะได้ MemoryImage ใหม่ (กระพริบ + ถอดรหัสซ้ำ)
  static final _bytes = <String, Uint8List>{};
  static const _maxCached = 40;

  static ImageProvider? provider(String path) {
    if (isDataUri(path)) {
      final cached = _bytes.remove(path);
      final bytes = cached ?? UriData.parse(path).contentAsBytes();
      _bytes[path] = bytes; // ย้ายไปท้าย = ใช้ล่าสุด
      if (_bytes.length > _maxCached) _bytes.remove(_bytes.keys.first);
      return MemoryImage(bytes);
    }
    if (!kIsWeb && path.contains('/') && File(path).existsSync()) {
      return FileImage(File(path));
    }
    return null;
  }

  static String toDataUri(Uint8List bytes, {String mime = 'image/jpeg'}) =>
      'data:$mime;base64,${base64Encode(bytes)}';
}
