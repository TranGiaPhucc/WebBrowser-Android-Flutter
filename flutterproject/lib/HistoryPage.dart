import 'package:flutter/material.dart';
import 'database.dart';
import 'HistoryItem.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<HistoryItem> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final data = await DB.instance.getAllHistory();
    setState(() {
      _history = data;
    });
  }

  Future<void> _deleteItem(int id) async {
    await DB.instance.deleteHistory(id);
    _loadHistory();
  }

  Future<void> _clearAll() async {
    await DB.instance.clearHistory();
    _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _clearAll,
          ),
        ],
      ),
      body: _history.isEmpty
          ? const Center(child: Text('No history yet'))
          : ListView.builder(
        itemCount: _history.length,
        itemBuilder: (context, index) {
          final item = _history[index];

          return ListTile(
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
            trailing: IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                if (item.id != null) {
                  _deleteItem(item.id!);
                }
              },
            ),
            onTap: () {
              Navigator.pop(context, item.url);
            },
          );
        },
      ),
    );
  }
}