import 'dart:io';
import 'dart:typed_data';
import '../models/medicine.dart';
import '../models/exceptions.dart';

class BinaryStorage {
  final File _file = File('data.bin');

  // Асинхронное сохранение всей коллекции в бинарный файл
  Future<void> save(List<Medicine> items) async {
    try {
      final builder = BytesBuilder();
      
      // Записываем сначала общее количество элементов (4 байта)
      final countBytes = ByteData(4)..setInt32(0, items.length, Endian.big);
      builder.add(countBytes.buffer.asUint8List());

      // Поочередно добавляем байты каждого объекта
      for (var item in items) {
        builder.add(item.toBytes());
      }

      await _file.writeAsBytes(builder.takeBytes(), flush: true);
    } catch (e) {
      throw StorageException('Не удалось сохранить данные в бинарный файл: $e');
    }
  }

  // Асинхронная загрузка из бинарного файла
  Future<List<Medicine>> load() async {
    if (!_file.existsSync()) {
      throw StorageException('Файл хранилища не существует.');
    }

    try {
      final bytes = await _file.readAsBytes();
      if (bytes.isEmpty) return [];

      final bdata = ByteData.sublistView(bytes);
      final wrapper = OffsetWrapper(0);

      // Читаем количество записей
      final count = bdata.getInt32(wrapper.offset, Endian.big);
      wrapper.offset += 4;

      final List<Medicine> list = [];
      for (int i = 0; i < count; i++) {
        list.add(Medicine.fromBytes(bytes, wrapper));
      }
      return list;
    } catch (e) {
      throw StorageException('Ошибка десериализации бинарного файла: $e');
    }
  }
}