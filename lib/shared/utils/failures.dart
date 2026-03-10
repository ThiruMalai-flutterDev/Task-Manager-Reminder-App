abstract class Failure {
  final String message;
  final StackTrace? stackTrace;

  const Failure(this.message, {this.stackTrace});

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.stackTrace});
}

class ServerFailure extends Failure {
  final int? statusCode;
  const ServerFailure(super.message, {this.statusCode, super.stackTrace});
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message, {super.stackTrace});
}

class ParseFailure extends Failure {
  const ParseFailure(super.message, {super.stackTrace});
}

class UnknownFailure extends Failure {
  const UnknownFailure(super.message, {super.stackTrace});
}
