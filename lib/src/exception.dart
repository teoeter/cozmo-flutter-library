/// Cozmo exception hierarchy.
library;

class PyCozmoException implements Exception {
  final String message;
  const PyCozmoException([this.message = '']);

  @override
  String toString() => 'PyCozmoException: $message';
}

class PyCozmoConnectionError extends PyCozmoException {
  const PyCozmoConnectionError([super.message]);
  @override
  String toString() => 'PyCozmoConnectionError: $message';
}

class ConnectionTimeout extends PyCozmoConnectionError {
  const ConnectionTimeout([super.message]);
  @override
  String toString() => 'ConnectionTimeout: $message';
}

class CozmoTimeout extends PyCozmoException {
  const CozmoTimeout([super.message]);
  @override
  String toString() => 'CozmoTimeout: $message';
}

class NoSpace extends PyCozmoException {
  const NoSpace([super.message]);
  @override
  String toString() => 'NoSpace: $message';
}

class InvalidOperation extends PyCozmoException {
  const InvalidOperation([super.message]);
  @override
  String toString() => 'InvalidOperation: $message';
}

class ResourcesNotFound extends PyCozmoException {
  const ResourcesNotFound([super.message]);
  @override
  String toString() => 'ResourcesNotFound: $message';
}
