import 'dart:isolate';
import '../models/medicine.dart';
import '../models/exceptions.dart';
import '../repository/repository.dart';
import '../repository/binary_storage.dart';
import 'logger_service.dart';
import 'dart:io';

class PharmacyService {
  final Repository _repo;
  final BinaryStorage _storage;
  final LoggerService _logger;

  PharmacyService(this._repo, this._storage, this._logger);

  Future<void> loadFromStorage() async {
    final items = await _storage.load();
    _repo.clearAndLoad(items);
  }

  Future<void> addMedicine(String name, double price, bool isRecipe, MedicineCategory cat, int? expYear) async {
    if (name.trim().isEmpty) throw ValidationException('Название не может быть пустым!');
    if (price <= 0) throw ValidationException('Цена должна быть больше нуля!');

    final list = _repo.getAll();
    final newId = list.isEmpty ? 1 : list.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1;

    final medicine = Medicine(
      id: newId,
      name: name,
      price: price,
      isRecipeRequired: isRecipe,
      category: cat,
      expirationYear: expYear,
    );

    _repo.add(medicine);
    await _storage.save(_repo.getAll());
    _logger.log('ADD', 'Добавлено лекарство: ID=$newId, Name=$name');
  }

  Future<void> deleteMedicine(int id) async {
    if (_repo.getById(id) == null) throw NotFoundException('Лекарство с ID $id не найдено.');
    
    _repo.remove(id);
    await _storage.save(_repo.getAll());
    _logger.log('DELETE', 'Удалено лекарство с ID=$id');
  }

  Future<void> updateMedicine(int id, String name, double price, bool isRecipe, MedicineCategory cat, int? expYear) async {
    if (_repo.getById(id) == null) throw NotFoundException('Лекарство с ID $id не найдено.');
    if (name.trim().isEmpty) throw ValidationException('Название не может быть пустым!');
    if (price <= 0) throw ValidationException('Цена должна быть больше нуля!');

    final updated = Medicine(
      id: id,
      name: name,
      price: price,
      isRecipeRequired: isRecipe,
      category: cat,
      expirationYear: expYear,
    );

    _repo.update(updated);
    await _storage.save(_repo.getAll());
    _logger.log('EDIT', 'Изменено лекарство: ID=$id');
  }

  List<Medicine> getAllMedicines({bool sortByPrice = false}) {
    final list = _repo.getAll();
    if (sortByPrice) {
      list.sort((a, b) => a.price.compareTo(b.price));
    } else {
      list.sort((a, b) => a.id.compareTo(b.id));
    }
    _logger.log('LIST', 'Запрошен вывод всех объектов');
    return list;
  }

  List<Medicine> searchMedicines(String query) {
    _logger.log('SEARCH', 'Выполнен поиск по запросу: "$query"');
    return _repo.getAll().where((m) => m.name.toLowerCase().contains(query.toLowerCase())).toList();
  }

  String getStatistics() {
    final list = _repo.getAll();
    if (list.isEmpty) return 'Коллекция пуста.';
    
    final totalCost = list.map((e) => e.price).reduce((a, b) => a + b);
    final avgPrice = totalCost / list.length;
    _logger.log('STATS', 'Просмотрена статистика');
    return 'Всего наименований: ${list.length}\nОбщая стоимость: ${totalCost.toStringAsFixed(2)} руб.\nСредняя цена: ${avgPrice.toStringAsFixed(2)} руб.';
  }

  int getCount() => _repo.getAll().length;
  int getLastId() {
    final list = _repo.getAll();
    if (list.isEmpty) return 0;
    return list.map((e) => e.id).reduce((a, b) => a > b ? a : b);
  }

  // Запуск ВТОРОГО изолята для генерации отчета (тяжелые вычисления)
  Future<String> runAsynchronousReport() async {
    _logger.log('REPORT', 'Запущена генерация асинхронного отчета');
    final receivePort = ReceivePort();
    
    // Передаем копию данных текущей коллекции в изолят
    final currentData = _repo.getAll();
    
    await Isolate.spawn(_reportIsolateEntry, {
      'port': receivePort.sendPort,
      'data': currentData,
    });

    final result = await receivePort.first as String;
    return result;
  }

  static void _reportIsolateEntry(Map<String, dynamic> args) {
    final SendPort sendPort = args['port'];
    final List<Medicine> data = args['data'];

    // Имитируем тяжелые расчеты (задержка на 2 секунды)
    sleep(const Duration(seconds: 2));

    if (data.isEmpty) {
      sendPort.send('Нет данных для аналитики.');
      return;
    }

    // Считаем сложную разбивку по категориям
    final Map<MedicineCategory, double> categoryPrices = {};
    for (var m in data) {
      categoryPrices[m.category] = (categoryPrices[m.category] ?? 0) + m.price;
    }

    final buffer = StringBuffer();
    buffer.writeln('=== АНАЛИТИЧЕСКИЙ ОТЧЕТ ИЗ ИЗОЛЯТА ===');
    categoryPrices.forEach((cat, total) {
      buffer.writeln(' Категория [${cat.name}]: Общая стоимость товаров = ${total.toStringAsFixed(2)} руб.');
    });
    buffer.writeln('======================================');

    sendPort.send(buffer.toString());
  }
}