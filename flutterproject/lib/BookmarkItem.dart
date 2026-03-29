class BookmarkItem {
  final int? id;
  final String title;
  final String url;

  BookmarkItem({
    this.id,
    required this.title,
    required this.url,
  });

  // 🔁 Convert from DB (Map → Object)
  factory BookmarkItem.fromMap(Map<String, dynamic> map) {
    return BookmarkItem(
      id: map['id'],
      title: map['title'] ?? '',
      url: map['url'] ?? '',
    );
  }

  // 🔁 Convert to DB (Object → Map)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
    };
  }
}