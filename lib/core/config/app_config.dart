/// Business rules and demo timings that you may want to change in one place.
abstract final class AppConfig {
  static const appName = 'Cartwell';
  static const currencySymbol = 'RM';

  /// Orders at or above this amount ship free with standard delivery.
  static const freeShippingThresholdSen = 15000;

  /// The most units of one product and colour a cart line can hold.
  static const maxQuantityPerLine = 10;

  /// How long the demo payment gateway pretends to talk to a bank.
  static const demoPaymentDelay = Duration(milliseconds: 1400);

  /// Owner id used for carts, orders and addresses before anyone signs in.
  static const guestOwnerId = 'guest';
}
