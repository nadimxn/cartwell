/// Base class for failures that carry a message safe to show to a shopper.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

final class OutOfStockException extends AppException {
  const OutOfStockException(super.message);
}

final class PromoException extends AppException {
  const PromoException(super.message);
}

final class PaymentException extends AppException {
  const PaymentException(super.message);
}

final class AuthException extends AppException {
  const AuthException(super.message);
}

final class OrderException extends AppException {
  const OrderException(super.message);
}

/// Turns any error into text for the interface, without leaking internals.
String describeError(Object error) => error is AppException
    ? error.message
    : 'Something went wrong on this device. Please try again.';
