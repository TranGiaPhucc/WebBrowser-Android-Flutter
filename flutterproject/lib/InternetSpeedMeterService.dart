import 'dart:async';
import 'package:flutter/services.dart';

class SpeedService {
  static const platform = MethodChannel('speed_channel');

  final _controller = StreamController<Map<String, int>>.broadcast();

  Stream<Map<String, int>> get speedStream => _controller.stream;

  void start() {
    Timer.periodic(const Duration(seconds: 1), (_) async {
      try {
        final result = await platform.invokeMethod('getSpeed');

        _controller.add({
          "download": result["download"],
          "upload": result["upload"],
        });
      } catch (e) {
        _controller.add({"download": 0, "upload": 0});
      }
    });
  }

  void dispose() {
    _controller.close();
  }
}