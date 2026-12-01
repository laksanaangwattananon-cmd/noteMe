import 'package:equatable/equatable.dart';
import 'package:hive/hive.dart';

class ChecklistItem extends Equatable {
  const ChecklistItem({required this.text, this.isDone = false});

  final String text;
  final bool isDone;

  ChecklistItem copyWith({String? text, bool? isDone}) =>
      ChecklistItem(text: text ?? this.text, isDone: isDone ?? this.isDone);

  @override
  List<Object?> get props => [text, isDone];
}

/// Hive adapter (typeId: 1) – เขียนเองแทนการใช้ build_runner
class ChecklistItemAdapter extends TypeAdapter<ChecklistItem> {
  @override
  final int typeId = 1;

  @override
  ChecklistItem read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };
    return ChecklistItem(
      text: fields[0] as String,
      isDone: fields[1] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, ChecklistItem obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.text)
      ..writeByte(1)
      ..write(obj.isDone);
  }
}
