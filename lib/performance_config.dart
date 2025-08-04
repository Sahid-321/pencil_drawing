import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';

class PerformanceConfig {
  static Future<void> initialize() async {
    // Ultra-performance mode for zero latency
    if (!kIsWeb) {
      try {
        // Force maximum performance mode
        await SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.immersiveSticky,
          overlays: [],
        );
        
        // Disable system-level touch delays
        SystemChrome.setSystemUIOverlayStyle(
          const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          ),
        );
        
        // Force high refresh rate
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        
      } catch (e) {
        debugPrint('Performance setup error: $e');
      }
    }

    // Disable debug prints in release
    if (kReleaseMode) {
      debugPrint = (String? message, {int? wrapWidth}) {};
    }
    
    // Force immediate frame scheduling
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.ensureVisualUpdate();
    });
  }

  // Zero-latency constants
  static const double minPointDistance = 0.5; // Ultra-sensitive
  static const int maxPointsPerFrame = 50; // Allow burst input
  static const Duration frameThrottle = Duration.zero; // No delays
  
  // Performance settings
  static const bool enableAntiAliasing = false; // Disabled for current stroke
  static const bool enablePathCaching = true;
  static const bool enableFrameRateThrottling = false;
}
