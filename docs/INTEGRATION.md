# Connecting real services

The app runs in demo mode. To replace a simulated part, implement its interface and change one line in `lib/app/providers.dart`. Screens and business rules stay as they are.

None of the code below ships with the app. It shows where your own code goes.

## Payments

Interface: `PaymentGateway` in `lib/features/checkout/domain/payment.dart`.

1. Create a small server that holds your provider's secret key and creates payments. Never put a secret key in the app.
2. Calculate the amount on the server from product ids and quantities. Do not trust a total sent by the app.
3. Use the provider's own card form, such as Stripe PaymentSheet, instead of `CardForm`. Real card numbers should never pass through your code.
4. Implement the interface. Throw a `PaymentException` with a clear message when a payment is refused.

```dart
class ServerPaymentGateway implements PaymentGateway {
  @override
  Future<PaymentReceipt> charge({
    required int amountSen,
    required PaymentMethod method,
    CardDetails? card,
  }) async {
    // Ask your server for a payment, show the provider's form,
    // then return the reference and a label such as "Visa ending 4242".
  }

  @override
  Future<void> refund(PaymentReceipt receipt) async {
    // Ask your server to refund receipt.reference.
  }
}
```

```dart
final paymentGatewayProvider = Provider<PaymentGateway>(
  (ref) => ServerPaymentGateway(),
);
```

## Accounts

Interface: `AuthRepository` in `lib/features/auth/domain/auth_repository.dart`.

Use an identity provider such as Firebase Authentication or your own server. Return an `AppUser` with the provider's user id and turn its errors into `AuthException`. Keep tokens in secure storage, not in shared preferences.

## Assistant

Interface: `ShoppingAssistant` in `lib/features/assistant/domain/shopping_assistant.dart`.

The app answers on the device with `OnDeviceAssistant`. To use a hosted language model instead:

1. Call the model from your own server. An API key inside an app can be extracted by anyone.
2. Ask the model to return a structured request (keywords, colour, budget), not product names. Then run it through `ProductMatcher`, so it can never invent a product or a price.
3. Fall back to `OnDeviceAssistant` when the connection fails.
4. Change the welcome text in `assistant_screen.dart`. It says that messages stay on the device, which would no longer be true.

```dart
final shoppingAssistantProvider = Provider<ShoppingAssistant>(
  (ref) => ServerAssistant(),
);
```

## Catalogue, cart and orders

Interfaces: `CatalogRepository`, `CartRepository`, `OrderRepository`, `WishlistRepository` and `AddressRepository`.

Your server must own prices, stock and promo codes, because anyone can change the data on their own device. The promo codes are currently a list in `lib/features/cart/domain/promo_code.dart`. The SQLite classes can stay as an offline cache.

## Delivery tracking

`Order.statusAt` and `Order.timelineAt` call `OrderTracking`. For real tracking, store the courier's events with the order and build the list of `TrackingStep` from them.

## Android settings

Network calls need this line in `android/app/src/main/AndroidManifest.xml`. Debug builds already include it, but release builds do not.

```xml
<uses-permission android:name="android.permission.INTERNET" />
```
