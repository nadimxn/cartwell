class Review {
  const Review({
    required this.author,
    required this.rating,
    required this.body,
    required this.createdAt,
    this.isMine = false,
  });

  final String author;
  final int rating;
  final String body;
  final DateTime createdAt;
  final bool isMine;
}
