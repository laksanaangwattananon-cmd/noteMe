/// helper แปลงวันที่/เวลาเป็นข้อความภาษาไทย (ไม่ต้อง init locale ของ intl)
abstract final class ThaiDate {
  static const _shortMonths = [
    'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', //
    'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
  ];

  static const _fullMonths = [
    'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน', //
    'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม',
  ];

  /// index 0 = จันทร์ (ตรงกับ DateTime.weekday - 1)
  static const weekdayShort = ['จ.', 'อ.', 'พ.', 'พฤ.', 'ศ.', 'ส.', 'อา.'];

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// พฤษภาคม 2024
  static String monthYear(DateTime d) =>
      '${_fullMonths[d.month - 1]} ${d.year}';

  /// วันนี้ / พรุ่งนี้ / เมื่อวาน / 15 พ.ค.
  static String relativeDay(DateTime d, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final diff = DateTime(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime(n.year, n.month, n.day)).inDays;
    return switch (diff) {
      0 => 'วันนี้',
      1 => 'พรุ่งนี้',
      -1 => 'เมื่อวาน',
      _ => dayMonth(d),
    };
  }

  /// 15 นาที / 1 ชม. / 1 ชม. 30 นาที / 2 วัน
  static String span(Duration d) {
    final m = d.inMinutes.abs();
    if (m < 1) return 'ไม่กี่วินาที';
    if (m < 60) return '$m นาที';
    if (m < 60 * 24) {
      final h = m ~/ 60, rest = m % 60;
      return rest == 0 ? '$h ชม.' : '$h ชม. $rest นาที';
    }
    return '${m ~/ (60 * 24)} วัน';
  }

  /// 14:00 น.
  static String time(DateTime d) => '${_two(d.hour)}:${_two(d.minute)} น.';

  /// 15 พ.ค.
  static String dayMonth(DateTime d) => '${d.day} ${_shortMonths[d.month - 1]}';

  /// วันนี้ 10:00 น. / พรุ่งนี้ 10:00 น. / 15 พ.ค. 10:00 น.
  static String relativeDayTime(DateTime d, {DateTime? now}) =>
      '${relativeDay(d, now: now)} ${time(d)}';

  /// 1 ชม. ที่แล้ว / 3 วันที่แล้ว
  static String ago(DateTime d, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(d);
    if (diff.inMinutes < 1) return 'เมื่อสักครู่';
    if (diff.inHours < 1) return '${diff.inMinutes} นาทีที่แล้ว';
    if (diff.inDays < 1) return '${diff.inHours} ชม. ที่แล้ว';
    if (diff.inDays < 30) return '${diff.inDays} วันที่แล้ว';
    return dayMonth(d);
  }

  /// 01:24
  static String duration(int seconds) =>
      '${_two(seconds ~/ 60)}:${_two(seconds % 60)}';

  static String greeting({DateTime? now}) {
    final h = (now ?? DateTime.now()).hour;
    if (h < 12) return 'สวัสดีตอนเช้า';
    if (h < 17) return 'สวัสดีตอนบ่าย';
    return 'สวัสดีตอนเย็น';
  }
}
