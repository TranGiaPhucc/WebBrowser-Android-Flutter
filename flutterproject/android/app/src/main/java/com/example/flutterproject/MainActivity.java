package com.example.flutterproject;

import android.net.TrafficStats;
import android.os.SystemClock;

import androidx.annotation.NonNull;

import java.util.HashMap;
import java.util.Map;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "speed_channel";

    private long lastRx = 0;
    private long lastTx = 0;
    private long lastTime = 0;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        // Initialize values
        lastRx = TrafficStats.getTotalRxBytes();
        lastTx = TrafficStats.getTotalTxBytes();
        lastTime = SystemClock.elapsedRealtime();

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> {

                    if (call.method.equals("getSpeed")) {

                        long nowRx = TrafficStats.getTotalRxBytes();
                        long nowTx = TrafficStats.getTotalTxBytes();
                        long nowTime = SystemClock.elapsedRealtime();

                        double timeDiff = (nowTime - lastTime) / 1000.0;

                        int downloadSpeed = 0;
                        int uploadSpeed = 0;

                        if (timeDiff > 0) {
                            downloadSpeed = (int) ((nowRx - lastRx) / timeDiff);
                            uploadSpeed = (int) ((nowTx - lastTx) / timeDiff);
                        }

                        // Update last values
                        lastRx = nowRx;
                        lastTx = nowTx;
                        lastTime = nowTime;

                        Map<String, Integer> speedMap = new HashMap<>();
                        speedMap.put("download", downloadSpeed);
                        speedMap.put("upload", uploadSpeed);

                        result.success(speedMap);
                    } else {
                        result.notImplemented();
                    }
                });
    }

}
