enum DeliveryMethod {
  standard('Standard', '3 to 5 working days', 800),
  express('Express', 'Next working day', 1800);

  const DeliveryMethod(this.label, this.estimate, this.feeSen);

  final String label;
  final String estimate;
  final int feeSen;
}
