import 'dart:io';
import '../lib/models/exceptions.dart';
import '../lib/repository/repository.dart';
import '../lib/repository/binary_storage.dart';
import '../lib/services/logger_service.dart';
import '../lib/services/pharmacy_service.dart';
import '../lib/ui/menu.dart';

void main() async {
  // Инициализируем логгер
  final logger = LoggerService();
  await logger.init();
  logger.log('START', 'Приложение запущено');

  final repository = Repository();
  final storage = BinaryStorage();
  final service = PharmacyService(repository, storage, logger);

  // Сценарий первого запуска (ТЗ 9.4)
  try {
    await service.loadFromStorage();
  } on StorageException {
    // Если файла data.bin нет, создаем его пустым
    final file = File('data.bin');
    if (!file.existsSync()) {
      file.createSync();
      // Молча пишем событие в лог, не пугая юзера выводом ошибки на экран
      logger.log('START', 'Файл data.bin не найден, создан новый');
    }
  } catch (e) {
    logger.log('ERROR', 'Непредвиденная ошибка инициализации базы данных: $e');
  }

  // Запуск интерфейса меню
  final menu = Menu(service, logger);
  await menu.runLoop();

  // Чистим ресурсы перед закрытием
  logger.dispose();
}