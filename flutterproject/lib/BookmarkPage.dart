import 'package:flutter/material.dart';
import 'BookmarkItem.dart';
import 'database.dart';

class BookmarkPage extends StatefulWidget {
  const BookmarkPage({super.key});

  @override
  State<BookmarkPage> createState() => _BookmarkPageState();
}

class _BookmarkPageState extends State<BookmarkPage> {
  List<BookmarkItem> bookmarks = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() async {
    final data = await DB.instance.getAllBookmarks();
    setState(() {
      bookmarks = data;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Bookmarks"),
      ),

      body: bookmarks.isEmpty
          ? const Center(child: Text("No bookmarks yet"))
          : ListView.builder(
        itemCount: bookmarks.length,
        itemBuilder: (context, index) {
          final item = bookmarks[index];

          return ListTile(
            leading: const Icon(Icons.bookmark),

            title: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            subtitle: Text(
              item.url,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            // 🔗 Open bookmark
            onTap: () {
              Navigator.pop(context, item.url);
            },

            // ❌ Delete
            trailing: IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () async {
                if (item.id != null) {
                  await DB.deleteBookmark(item.id!);
                  load();
                }
              },
            ),
          );
        },
      ),
    );
  }
}