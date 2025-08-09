import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;

class UltraFastDrawing extends StatefulWidget {
  const UltraFastDrawing({super.key});

  @override
  State<UltraFastDrawing> createState() => _UltraFastDrawingState();
}

class _UltraFastDrawingState extends State<UltraFastDrawing> {
  // Store points for each stroke
  List<List<Offset>> strokes = [];
  List<Offset> currentStroke = [];
  
  Color strokeColor = Colors.white;
  double strokeWidth = 7.0;
  
  // Pre-allocated paint object for maximum speed
  late Paint _fastPaint;
  
  // Simple drawing state
  bool _isDrawing = false;
  
  // Raw pointer tracking for true position
  Offset? _lastRawPosition;
  
  // ULTRA MINIMAL palm rejection for low-end devices
  int? _drawingPointer; // Only track active drawing pointer
  
  // EXTREME OPTIMIZATIONS for ultra low-end devices
  static const double _palmSizeThreshold = 35.0; // Higher threshold
  static const int _frameSkipCount = 5; // VERY aggressive frame skipping
  static const double _pointSkipDistance = 0.0; // Skip points too close together
  static const bool _enableCurveSmoothing = false; // Enable Bézier smoothing
  int _frameCounter = 0;
  Offset? _lastAddedPoint; // Track last added point for distance check
  
  // REAL-TIME SMOOTHING for bump reduction
  List<Offset> _smoothingBuffer = []; // Buffer for real-time smoothing
  static const int _smoothingBufferSize = 3; // Small buffer for immediate smoothing
  
  @override
  void initState() {
    super.initState();
    
    // EXTREME FAST PAINT: Absolute minimum settings
    _fastPaint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square // Faster than round
      ..strokeJoin = StrokeJoin.miter // Faster than round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false // Disabled for performance
      ..filterQuality = FilterQuality.none; // Fastest rendering
      
    // Request maximum performance
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  
  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }
  
  void _addDirectPoint(Offset newPoint) {
    // EXTREME OPTIMIZATION: Skip points that are too close
    if (_lastAddedPoint != null) {
      final distance = (newPoint - _lastAddedPoint!).distance;
      if (distance < _pointSkipDistance) {
        return; // Skip this point - too close to last one
      }
    }
    
    // REAL-TIME SMOOTHING: Add to buffer and smooth immediately
    _smoothingBuffer.add(newPoint);
    if (_smoothingBuffer.length > _smoothingBufferSize) {
      _smoothingBuffer.removeAt(0);
    }
    
    // Apply real-time smoothing to reduce bumps
    final smoothedPoint = _applyRealTimeSmoothing();
    
    // ULTRA DIRECT: Track raw position and add smoothed point
    _lastRawPosition = smoothedPoint;
    _lastAddedPoint = smoothedPoint;
    
    // Add smoothed point without any limits - keep all drawing data
    currentStroke.add(smoothedPoint);
    
    // EXTREME FRAME SKIPPING: Only update every 5th frame
    _frameCounter++;
    if (_frameCounter >= _frameSkipCount) {
      _frameCounter = 0;
      if (mounted) {
        setState(() {});
      }
    }
  }

  void changeColor(Color color) {
    strokeColor = color;
    _fastPaint.color = color;
  }

  void changeStrokeWidth(double width) {
    strokeWidth = width;
    _fastPaint.strokeWidth = width;
  }

  void undo() {
    if (strokes.isNotEmpty) {
      setState(() {
        strokes.removeLast();
      });
    }
  }

  void clearBoard() {
    setState(() {
      strokes.clear();
      currentStroke.clear();
      _isDrawing = false;
      _drawingPointer = null;
      _lastAddedPoint = null;
      _frameCounter = 0;
      _smoothingBuffer.clear(); // Clear smoothing buffer
    });
  }

  // MINIMAL palm rejection - only size check for performance
  bool _isPalmTouch(PointerEvent event) {
    // Simple size-based palm detection only
    return event.size > _palmSizeThreshold;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (PointerDownEvent event) {
          // MINIMAL PALM REJECTION - Just size check
          if (_isPalmTouch(event)) {
            return; // Block large touches
          }
          
          // Simple single-touch logic
          if (_drawingPointer == null) {
            _drawingPointer = event.pointer;
            final position = event.localPosition;
            _startDrawing(position);
          }
        },
        onPointerMove: (PointerMoveEvent event) {
          // MINIMAL PALM REJECTION - Just size check
          if (_isPalmTouch(event)) {
            return; // Block large touches
          }
          
          // SIMPLE DRAWING LOGIC - Only active pointer
          if (_isDrawing && event.pointer == _drawingPointer) {
            final position = event.localPosition;
            _updateDrawing(position);
          }
        },
        onPointerUp: (PointerUpEvent event) {
          // End drawing only if this was the drawing pointer
          if (event.pointer == _drawingPointer) {
            _endDrawing();
            _drawingPointer = null;
          }
        },
        onPointerCancel: (PointerCancelEvent event) {
          // End drawing only if this was the drawing pointer
          if (event.pointer == _drawingPointer) {
            _endDrawing();
            _drawingPointer = null;
          }
        },
        child: Container(
          width: double.infinity,
          height: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: FastPainter(
                strokes: strokes,
                currentStroke: currentStroke,
                fastPaint: _fastPaint,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "debug",
            mini: true,
            onPressed: () {
              print('=== OPTIMIZED TRACKING DEBUG ===');
              print('Completed strokes: ${strokes.length}');
              print('Current stroke points: ${currentStroke.length}');
              print('Is drawing: $_isDrawing');
              print('Drawing pointer: $_drawingPointer');
            },
            child: const Icon(Icons.info),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: "clear",
            onPressed: clearBoard,
            child: const Icon(Icons.clear),
          ),
        ],
      ),
    );
  }
  
  // EXTREME drawing methods for ultra low-end devices
  void _startDrawing(Offset position) {
    _isDrawing = true;
    _lastRawPosition = position;
    _lastAddedPoint = position;
    currentStroke = [position];
    _frameCounter = 0; // Reset frame counter
    _smoothingBuffer.clear(); // Clear smoothing buffer for new stroke
    _smoothingBuffer.add(position); // Add initial point
    
    // IMMEDIATE RENDER: Force update
    if (mounted) {
      setState(() {});
    }
  }
  
  void _updateDrawing(Offset position) {
    if (_isDrawing) {
      _addDirectPoint(position);
    }
  }
  
  void _endDrawing() {
    _isDrawing = false;
    
    if (currentStroke.isNotEmpty) {
      // Keep all strokes - no limits, preserve all drawing data
      final simplifiedStroke = _extremeSimplifyStroke(currentStroke);
      strokes.add(simplifiedStroke);
      
      // Final render to ensure stroke is complete
      if (mounted) {
        setState(() {});
      }
    }
    
    currentStroke.clear();
    _lastRawPosition = null;
    _lastAddedPoint = null;
    _smoothingBuffer.clear(); // Clear smoothing buffer
  }
  
  // REAL-TIME SMOOTHING: Simple averaging to reduce bumps immediately
  Offset _applyRealTimeSmoothing() {
    if (_smoothingBuffer.length == 1) {
      return _smoothingBuffer.first;
    }
    
    // Simple weighted average for immediate smoothing
    double totalX = 0.0;
    double totalY = 0.0;
    double totalWeight = 0.0;
    
    // Give more weight to recent points
    for (int i = 0; i < _smoothingBuffer.length; i++) {
      final weight = (i + 1).toDouble(); // More weight to recent points
      totalX += _smoothingBuffer[i].dx * weight;
      totalY += _smoothingBuffer[i].dy * weight;
      totalWeight += weight;
    }
    
    return Offset(totalX / totalWeight, totalY / totalWeight);
  }
  
  // EXTREME PERFORMANCE: Minimal stroke processing with curve smoothing
  List<Offset> _extremeSimplifyStroke(List<Offset> stroke) {
    if (stroke.length <= 2) return List.from(stroke);
    
    if (!_enableCurveSmoothing) {
      // Original simplification without curves
      final simplified = <Offset>[stroke.first];
      const tolerance = 5.0;
      
      for (int i = 2; i < stroke.length; i += 2) {
        final prev = simplified.last;
        final current = stroke[i];
        
        final distance = (current - prev).distance;
        if (distance > tolerance) {
          simplified.add(current);
        }
      }
      
      if (simplified.last != stroke.last) {
        simplified.add(stroke.last);
      }
      
      return simplified;
    }
    
    // LIGHTWEIGHT Bézier curve smoothing
    return _createSmoothCurve(stroke);
  }
  
  // FAST Bézier curve generation
  List<Offset> _createSmoothCurve(List<Offset> points) {
    if (points.length < 3) return List.from(points);
    
    final smoothed = <Offset>[points.first];
    
    // Generate control points and create smooth curves
    for (int i = 1; i < points.length - 1; i++) {
      final p0 = points[i - 1];
      final p1 = points[i];
      final p2 = i + 1 < points.length ? points[i + 1] : points[i];
      
      // Calculate control points for smooth curve
      final cp1 = Offset(
        p0.dx + (p1.dx - p0.dx) * 0.5,
        p0.dy + (p1.dy - p0.dy) * 0.5,
      );
      final cp2 = Offset(
        p1.dx + (p2.dx - p1.dx) * 0.5,
        p1.dy + (p2.dy - p1.dy) * 0.5,
      );
      
      // Generate curve points (lightweight - only 3 points per segment)
      smoothed.addAll(_generateQuadraticBezier(p0, cp1, p1, 3));
    }
    
    smoothed.add(points.last);
    return smoothed;
  }
  
  // ULTRA FAST quadratic Bézier curve generation
  List<Offset> _generateQuadraticBezier(Offset p0, Offset p1, Offset p2, int segments) {
    final curve = <Offset>[];
    
    for (int i = 1; i <= segments; i++) {
      final t = i / segments;
      final oneMinusT = 1.0 - t;
      
      // Quadratic Bézier formula: (1-t)²P₀ + 2(1-t)tP₁ + t²P₂
      final x = oneMinusT * oneMinusT * p0.dx + 
                2 * oneMinusT * t * p1.dx + 
                t * t * p2.dx;
      final y = oneMinusT * oneMinusT * p0.dy + 
                2 * oneMinusT * t * p1.dy + 
                t * t * p2.dy;
      
      curve.add(Offset(x, y));
    }
    
    return curve;
  }
}

// EXTREME LIGHTWEIGHT Painter for ultra low-end devices
class FastPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final Paint fastPaint;

  FastPainter({
    required this.strokes,
    required this.currentStroke,
    required this.fastPaint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // EXTREME LIGHTWEIGHT: Minimal drawing operations
    
    // Draw current stroke FIRST (highest priority for responsiveness)
    if (currentStroke.isNotEmpty) {
      _drawStrokeExtremeFast(canvas, currentStroke);
    }
    
    // Draw ALL completed strokes - no limits
    for (int i = 0; i < strokes.length; i++) {
      _drawStrokeExtremeFast(canvas, strokes[i]);
    }
  }
  
  // EXTREME FASTEST possible stroke rendering with smooth curves
  void _drawStrokeExtremeFast(Canvas canvas, List<Offset> stroke) {
    final length = stroke.length;
    if (length == 0) return;
    
    if (length == 1) {
      // Single point - just a pixel
      canvas.drawPoints(ui.PointMode.points, stroke, fastPaint);
      return;
    }
    
    if (length == 2) {
      // Two points - single line
      canvas.drawLine(stroke[0], stroke[1], fastPaint);
      return;
    }
    
    // PERFORMANCE: For current stroke, draw direct lines for real-time feedback
    if (stroke == currentStroke) {
      // Real-time drawing - use direct lines for speed
      final step = length > 20 ? 2 : 1;
      for (int i = 0; i < length - step; i += step) {
        canvas.drawLine(stroke[i], stroke[i + step], fastPaint);
      }
      if (step > 1 && length > 2) {
        canvas.drawLine(stroke[length - step], stroke[length - 1], fastPaint);
      }
    } else {
      // Completed strokes - already smoothed, draw all segments
      for (int i = 0; i < length - 1; i++) {
        canvas.drawLine(stroke[i], stroke[i + 1], fastPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true; // Always repaint for real-time drawing
  }
}