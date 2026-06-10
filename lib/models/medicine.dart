import 'dart:typed_data';
import 'dart:convert';

abstract class Identifiable {
  int getId();
}

enum MedicineCategory {
  antibiotics,
  analgesics,
  vitamins,
  antivirals,
}

enum StorageCondition {
  roomTemperature,
  refrigerated,
  freeze,
}

class Medicine implements Identifiable {
  final int id;
  final String name;
  final double price;
  final bool isRecipeRequired;
  final MedicineCategory category;
  final int? expirationYear; // Nullable-поле

  Medicine({
    required this.id,
    required this.name,
    required this.price,
    required this.isRecipeRequired,
    required this.category,
    this.expirationYear,
  });

  @override
  int getId() => id;

  // Сериализация в байты (Big-Endian)
  Uint8List toBytes() {
    final nameBytes = utf8.encode(name);
    
    // Вычисляем размер записи: id(4) + nameLen(4) + name(N) + price(8) + recipe(1) + category(1) + nullFlag(1)
    int size = 4 + 4 + nameBytes.length + 8 + 1 + 1 + 1;
    if (expirationYear != null) {
      size += 4; // Ещё 4 байта под int32, если значение есть
    }

    final bytes = Uint8List(size);
    final bdata = ByteData.sublistView(bytes);
    int offset = 0;

    bdata.setInt32(offset, id, Endian.big);
    offset += 4;

    bdata.setInt32(offset, nameBytes.length, Endian.big);
    offset += 4;

    bytes.setRange(offset, offset + nameBytes.length, nameBytes);
    offset += nameBytes.length;

    bdata.setFloat64(offset, price, Endian.big);
    offset += 8;

    bdata.setUint8(offset, isRecipeRequired ? 0x01 : 0x00);
    offset += 1;

    bdata.setUint8(offset, category.index);
    offset += 1;

    if (expirationYear == null) {
      bdata.setUint8(offset, 0x00); // 0x00 - null
      offset += 1;
    } else {
      bdata.setUint8(offset, 0x01); // 0x01 - present
      offset += 1;
      bdata.setInt32(offset, expirationYear!, Endian.big);
      offset += 4;
    }

    return bytes;
  }

  // Десериализация из байт-массива
  factory Medicine.fromBytes(Uint8List bytes, OffsetWrapper wrapper) {
    final bdata = ByteData.sublistView(bytes);

    final id = bdata.getInt32(wrapper.offset, Endian.big);
    wrapper.offset += 4;

    final nameLength = bdata.getInt32(wrapper.offset, Endian.big);
    wrapper.offset += 4;

    final nameBytes = bytes.sublist(wrapper.offset, wrapper.offset + nameLength);
    final name = utf8.decode(nameBytes);
    wrapper.offset += nameLength;

    final price = bdata.getFloat64(wrapper.offset, Endian.big);
    wrapper.offset += 8;

    final isRecipeRequired = bdata.getUint8(wrapper.offset) == 0x01;
    wrapper.offset += 1;

    final categoryIndex = bdata.getUint8(wrapper.offset);
    final category = MedicineCategory.values[categoryIndex];
    wrapper.offset += 1;

    final hasExpiration = bdata.getUint8(wrapper.offset) == 0x01;
    wrapper.offset += 1;

    int? expirationYear;
    if (hasExpiration) {
      expirationYear = bdata.getInt32(wrapper.offset, Endian.big);
      wrapper.offset += 4;
    }

    return Medicine(
      id: id,
      name: name,
      price: price,
      isRecipeRequired: isRecipeRequired,
      category: category,
      expirationYear: expirationYear,
    );
  }

  @override
  String toString() {
    final expStr = expirationYear != null ? '$expirationYear г.' : 'Бессрочно';
    return '[ID: $id] $name | Категория: ${category.name} | Цена: ${price.toStringAsFixed(2)} руб. | Рецепт: ${isRecipeRequired ? "Да" : "Нет"} | Срок: $expStr';
  }
}

class OffsetWrapper {
  int offset;
  OffsetWrapper(this.offset);
}