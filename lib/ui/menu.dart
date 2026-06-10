import 'dart:io';
import '../services/pharmacy_service.dart';
import '../services/logger_service.dart';
import '../models/medicine.dart';
import '../models/exceptions.dart';

class Menu {
  final PharmacyService _service;
  final LoggerService _logger;

  Menu(this._service, this._logger);

  Future<void> runLoop() async {
    while (true) {
      _printStatusBar();
      print('\n=== ОСНОВНОЕ МЕНЮАПТЕКИ ===');
      print('1. Добавить лекарство');
      print('2. Удалить лекарство (по ID)');
      print('3. Редактировать лекарство');
      print('4. Поиск лекарств');
      print('5. Показать все (с сортировкой по цене)');
      print('6. Статистика');
      print('7. Показать логи (последние 10 строк)');
      print('8. Асинхронный отчёт (изолят)');
      print('0. Выход');
      stdout.write('Выберите действие: ');

      final input = stdin.readLineSync()?.trim();

      try {
        switch (input) {
          case '1':
            await _handleAdd();
            break;
          case '2':
            await _handleDelete();
            break;
          case '3':
            await _handleEdit();
            break;
          case '4':
            _handleSearch();
            break;
          case '5':
            _handleList();
            break;
          case '6':
            print('\n${_service.getStatistics()}');
            break;
          case '7':
            await _handleViewLogs();
            break;
          case '8':
            await _handleReport();
            break;
          case '0':
            _logger.log('EXIT', 'Приложение завершено пользователем');
            print('Выход из программы. До свидания!');
            return;
          default:
            print('Неверный пункт меню, попробуйте еще раз.');
        }
      } on AppModuleException catch (e) {
        print('\n[ОШИБКА] Операция отклонена: $e');
        _logger.log('ERROR', e.toString());
      } catch (e) {
        print('\n[КРИТИЧЕСКАЯ ОШИБКА]: $e');
        _logger.log('ERROR', 'Непредвиденная ошибка: $e');
      }
    }
  }

  void _printStatusBar() {
    print('------------------------------------------------------------');
    print('  [Статус] Лекарств в базе: ${_service.getCount()} | ID последнего: ${_service.getLastId()}');
    print('------------------------------------------------------------');
  }

  Future<void> _handleAdd() async {
    print('\n--- Добавление нового лекарства ---');
    stdout.write('Название: ');
    final name = stdin.readLineSync() ?? '';

    stdout.write('Цена: ');
    final price = double.tryParse(stdin.readLineSync() ?? '') ?? -1.0;

    stdout.write('Нужен рецепт? (y/n): ');
    final isRecipe = (stdin.readLineSync()?.toLowerCase() ?? '') == 'y';

    print('Категории: 0) Антибиотики, 1) Анальгетики, 2) Витамины, 3) Противовирусные');
    stdout.write('Выберите индекс категории: ');
    final catIdx = int.tryParse(stdin.readLineSync() ?? '') ?? 0;
    final category = MedicineCategory.values[catIdx >= 0 && catIdx < 4 ? catIdx : 0];

    stdout.write('Год окончания срока годности (нажмите Enter, если бессрочно): ');
    final expStr = stdin.readLineSync()?.trim();
    final expYear = (expStr != null && expStr.isNotEmpty) ? int.tryParse(expStr) : null;

    await _service.addMedicine(name, price, isRecipe, category, expYear);
    print(' Лекарство успешно добавлено!');
  }

  Future<void> _handleDelete() async {
    stdout.write('\nВведите ID удаляемого лекарства: ');
    final id = int.tryParse(stdin.readLineSync() ?? '') ?? -1;
    await _service.deleteMedicine(id);
    print(' Лекарство удалено.');
  }

  Future<void> _handleEdit() async {
    stdout.write('\nВведите ID лекарства для редактирования: ');
    final id = int.tryParse(stdin.readLineSync() ?? '') ?? -1;

    print('Введите новые данные:');
    stdout.write('Название: ');
    final name = stdin.readLineSync() ?? '';

    stdout.write('Цена: ');
    final price = double.tryParse(stdin.readLineSync() ?? '') ?? -1.0;

    stdout.write('Нужен рецепт? (y/n): ');
    final isRecipe = (stdin.readLineSync()?.toLowerCase() ?? '') == 'y';

    print('Категории: 0) Антибиотики, 1) Analgesics, 2) Витамины, 3) Противовирусные');
    stdout.write('Индекс категории: ');
    final catIdx = int.tryParse(stdin.readLineSync() ?? '') ?? 0;
    final category = MedicineCategory.values[catIdx >= 0 && catIdx < 4 ? catIdx : 0];

    stdout.write('Год годности (Enter если бессрочно): ');
    final expStr = stdin.readLineSync()?.trim();
    final expYear = (expStr != null && expStr.isNotEmpty) ? int.tryParse(expStr) : null;

    await _service.updateMedicine(id, name, price, isRecipe, category, expYear);
    print(' Данные успешно обновлены!');
  }

  void _handleSearch() {
    stdout.write('\nВведите поисковый запрос (часть названия): ');
    final query = stdin.readLineSync() ?? '';
    final results = _service.searchMedicines(query);

    if (results.isEmpty) {
      print('Ничего не найдено.');
    } else {
      print('\nРезультаты поиска:');
      for (var m in results) {
        print(m);
      }
    }
  }

  void _handleList() {
    stdout.write('\nСортировать по цене? (y/n): ');
    final sort = (stdin.readLineSync()?.toLowerCase() ?? '') == 'y';
    final list = _service.getAllMedicines(sortByPrice: sort);

    if (list.isEmpty) {
      print('Коллекция пуста.');
    } else {
      print('\nСписок всех лекарств:');
      for (var m in list) {
        print(m);
      }
    }
  }

  Future<void> _handleViewLogs() async {
    print('\n--- ПОСЛЕДНИЕ ЛОГИ ИЗ ФАЙЛА ---');
    final lines = await _logger.getLastLines(10);
    if (lines.isEmpty) {
      print('Логи пусты или файл еще не создан.');
    } else {
      for (var line in lines) {
        print(line);
      }
    }
  }

  Future<void> _handleReport() async {
    print('\nОтчет генерируется во втором изоляте...');
    // Основной поток не зависает, так как мы ждем Future
    final reportResult = await _service.runAsynchronousReport();
    print('\n$reportResult');
  }
} 