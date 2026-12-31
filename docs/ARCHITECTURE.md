# Architecture

Each feature has three layers, and dependencies point inwards only.

```text
presentation  ->  domain  <-  data
(widgets,         (entities,   (SQLite,
 controllers)      rules,       demo gateway)
                   interfaces)
```

- **domain** is plain Dart. It holds the pricing, stock, tracking and payment rules, so they can be tested without a device.
- **data** implements the domain interfaces.
- **presentation** depends on the interfaces. It never imports SQLite.

`lib/app/providers.dart` is the only place that connects interfaces to implementations.

## Decisions worth knowing

**Money is an integer number of sen.** Doubles cannot represent most decimal amounts exactly. `OrderTotals` is the only class that adds up an order, so the cart, checkout and stored order always agree.

**Placing an order is one transaction.** `SqliteOrderRepository.place` takes stock with `UPDATE ... WHERE stock >= ?`, stores the order and empties the cart. If any item is short, everything rolls back and `PlaceOrder` refunds the payment.

**Orders keep copies.** Names, prices and the address are copied into the order, so later changes never rewrite history.

**Every personal row has an owner.** Guests use the owner id `guest`. Signing in moves guest rows to the account and merges matching cart lines.

**Tracking is a pure function of time.** `OrderTracking` works out the status from when the order was placed. There is no background job, and closing the app changes nothing.

**The assistant is rules and ranking, not a language model.** `RequestParser` turns a message into a `ShopperRequest` with a budget, colour, rating, exclusions and the remaining keywords. `ProductMatcher` ranks products with weighted TF-IDF, a short list of related words and typing-error correction. The answer always repeats what was understood and names any word it left out. The catalogue is indexed on each message, which suits a few hundred products. Keep the index between messages for more.

**One picture covers every colour.** Product SVGs use `currentColor` for their main surfaces. The selected option sets that colour and tints the background.

**Errors have two audiences.** An `AppException` carries a message for the shopper. Anything else is logged and shown as a general message. Automatic provider retries are off, so failures show a "Try again" button.

## Data model

| Table | Holds |
| --- | --- |
| `products`, `reviews` | Catalogue. Ratings are calculated from reviews |
| `cart_items`, `wishlist`, `recently_viewed`, `recent_searches` | Shopping state per owner |
| `orders`, `order_items` | Purchases with copied details |
| `users`, `addresses` | Local accounts |

The schema is version 1, in `lib/core/database/app_database.dart`. To change it after a release, raise `_schemaVersion` and add an `onUpgrade` step.

## Tests

| Folder | Covers | Runs on |
| --- | --- | --- |
| `test/unit` | Pricing, promo codes, validation, tracking, order placement, reading requests | Plain Dart objects |
| `test/data` | Every repository and the assistant's answers, using the real schema and seed files | In-memory SQLite |
| `test/widget` | Buying, declined cards, forms, search, themes, small and large screens | The full app on in-memory fakes |

On Windows the database tests use the SQLite library built into Windows. On Linux, install `libsqlite3-dev` first.
