class Address {
  const Address({
    required this.label,
    required this.recipient,
    required this.phone,
    required this.line1,
    required this.city,
    required this.state,
    required this.postcode,
    this.id,
    this.line2 = '',
    this.isDefault = false,
  });

  factory Address.fromJson(Map<String, Object?> json) => Address(
    id: json['id'] as int?,
    label: json['label']! as String,
    recipient: json['recipient']! as String,
    phone: json['phone']! as String,
    line1: json['line1']! as String,
    line2: json['line2'] as String? ?? '',
    city: json['city']! as String,
    state: json['state']! as String,
    postcode: json['postcode']! as String,
    isDefault: json['isDefault'] == true || json['isDefault'] == 1,
  );

  /// Null until the address has been saved.
  final int? id;
  final String label;
  final String recipient;
  final String phone;
  final String line1;
  final String line2;
  final String city;
  final String state;
  final String postcode;
  final bool isDefault;

  String get singleLine =>
      [line1, if (line2.isNotEmpty) line2, '$postcode $city', state].join(', ');

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'recipient': recipient,
    'phone': phone,
    'line1': line1,
    'line2': line2,
    'city': city,
    'state': state,
    'postcode': postcode,
    'isDefault': isDefault,
  };
}
