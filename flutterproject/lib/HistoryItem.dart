class HistoryItem {
  final int? id;
  final String title;
  final String url;
  final String visitedAt;

  HistoryItem({
    this.id,
    required this.title,
    required this.url,
    required this.visitedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'visited_at': visitedAt,
    };
  }

  factory HistoryItem.fromMap(Map<String, dynamic> map) {
    return HistoryItem(
      id: map['id'],
      title: map['title'] ?? '',
      url: map['url'] ?? '',
      visitedAt: map['visited_at'] ?? '',
    );
  }
}