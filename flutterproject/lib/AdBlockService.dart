import 'package:flutter/services.dart';

class AdBlockService {
  static final List<String> _blockedHosts = [];

  static Future<void> load() async {
    final data = await rootBundle.loadString('assets/host.txt');

    final lines = data.split('\n');

    for (var line in lines) {
      line = line.trim();

      // ❌ skip comments & rules
      if (line.isEmpty || line.startsWith('#') || line.contains('##') || line.contains('@@')) {
        continue;
      }

      // ✅ keep only domain-like lines
      if (line.contains('.')) {
        _blockedHosts.add(line);
      }
    }

    print("Loaded ${_blockedHosts.length} blocked domains");
  }

  static bool isBlocked(String url) {
    for (var host in _blockedHosts) {
      if (url.contains(host)) {
        return true;
      }
    }
    return false;
  }
}