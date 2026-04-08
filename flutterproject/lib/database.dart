import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'HistoryItem.dart';
import 'BookmarkItem.dart';

class DB {
  static final DB instance = DB._init();
  static Database? _database;

  DB._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('database.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        visited_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
          CREATE TABLE bookmarks(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            url TEXT
          )
        ''');
  }

  Future<int> insertHistory(HistoryItem item) async {
    final db = await instance.database;

    final result = await db.query(
      'history',
      orderBy: 'id DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      final lastItem = HistoryItem.fromMap(result.first);
      if (lastItem.url == item.url) {
        return -1;
      }
    }

    return await db.insert('history', item.toMap());
  }

  Future<String?> getLastUrl() async {
    final db = await instance.database;
    final result = await db.query(
      'history',
      columns: ['url'],
      orderBy: 'visited_at DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first['url'] as String;
    }
    return null;
  }

  Future<List<HistoryItem>> getAllHistory() async {
    final db = await instance.database;
    final result = await db.query(
      'history',
      orderBy: 'id DESC',
    );

    return result.map((map) => HistoryItem.fromMap(map)).toList();
  }

  Future<List<HistoryItem>> searchHistory(String keyword) async {
    final db = await instance.database;

    final result = await db.rawQuery(
          '''
        SELECT h1.*
        FROM history h1
        INNER JOIN (
          SELECT url, MAX(id) as max_id
          FROM history
          WHERE url LIKE ? OR title LIKE ?
          GROUP BY url
        ) h2
        ON h1.id = h2.max_id
        ORDER BY h1.id DESC
        LIMIT 8
        ''',
          ['%$keyword%', '%$keyword%'],
    );

    return result.map((map) => HistoryItem.fromMap(map)).toList();
  }

  Future<void> deleteHistory(int id) async {
    final db = await instance.database;
    await db.delete(
      'history',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearHistory() async {
    final db = await instance.database;
    await db.delete('history');
  }

  static Future<void> addBookmark(String title, String url) async {
    final dbClient = await instance.database;

    await dbClient.insert('bookmarks', {
      'title': title,
      'url': url,
    });
  }

  // 📥 Get all bookmarks
  /*Future<List<Map<String, dynamic>>> getAllBookmarks() async {
    final dbClient = await instance.database;
    return dbClient.query('bookmarks', orderBy: 'id DESC');
  }*/

  Future<List<BookmarkItem>> getAllBookmarks() async {
    final db = await instance.database;
    final result = await db.query(
      'bookmarks',
      orderBy: 'id DESC',
    );

    return result.map((map) => BookmarkItem.fromMap(map)).toList();
  }

  // ❌ Delete
  static Future<void> deleteBookmark(int id) async {
    final dbClient = await instance.database;
    await dbClient.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  static Future<bool> existsBookmark(String url) async {
    final dbClient = await instance.database;

    final result = await dbClient.query(
      'bookmarks',
      where: 'url = ?',
      whereArgs: [url],
    );

    return result.isNotEmpty;
  }

  static Future<void> deleteByUrl(String url) async {
    final dbClient = await instance.database;

    await dbClient.delete(
      'bookmarks',
      where: 'url = ?',
      whereArgs: [url],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}