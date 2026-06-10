import 'dart:io';
import 'dart:isolate';
import 'dart:convert';
import '../models/exceptions.dart';

class LoggerService {
  final File _logFile = File('logs.txt');
  SendPort? _isolateSendPort;
  Isolate? _isolate;

  Future<void> init() async {
    try {
      final receivePort = ReceivePort();
      _isolate = await Isolate.spawn(_loggerIsolateEntry, receivePort.sendPort);
      _isolateSendPort = await receivePort.first as SendPort;
    } catch (e) {
      throw LogFileException('Не удалось запустить изолят логирования: $e');
    }
  }

  void log(String action, String message) {
    if (_isolateSendPort == null) return;
    
    final timestamp = DateTime.now().toString().split('.').first;
    final logLine = '[$timestamp] [$action] $message';
    _isolateSendPort!.send(logLine);
  }

  // Построчное чтение логов через Stream
  Future<List<String>> getLastLines(int n) async {
    if (!_logFile.existsSync()) return [];
    try {
      final lines = await _logFile
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .toList();

      if (lines.length <= n) return lines;
      return lines.sublist(lines.length - n);
    } catch (e) {
      throw LogFileException('Ошибка чтения логов: $e');
    }
  }

  void dispose() {
    _isolate?.kill(priority: Isolate.immediate);
  }

  // Точка входа для изолята
  static void _loggerIsolateEntry(SendPort mainSendPort) async {
    final isolateReceivePort = ReceivePort();
    mainSendPort.send(isolateReceivePort.sendPort);

    final file = File('logs.txt');

    await for (final message in isolateReceivePort) {
      if (message is String) {
        try {
          file.writeAsStringSync('$message\n', mode: FileMode.append, flush: true);
        } catch (e) {
          print('Ошибка записи в файл внутри изолята: $e');
        }
      }
    }
  }
}