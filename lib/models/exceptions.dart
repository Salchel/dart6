abstract class AppModuleException implements Exception {
  final String message;
  AppModuleException(this.message);

  @override
  String toString() => message;
}

class ValidationException extends AppModuleException {
  ValidationException(super.message);
}

class NotFoundException extends AppModuleException {
  NotFoundException(super.message);
}

class StorageException extends AppModuleException {
  StorageException(super.message);
}

class LogFileException extends AppModuleException {
  LogFileException(super.message);
}