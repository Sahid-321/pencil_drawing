import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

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
  double strokeWidth = 3.0;
  
  // Pre-allocated paint object for maximum speed
  late Paint _fastPaint;
  
  // Simple drawing state
  bool _isDrawing = false;
  
  // Raw pointer tracking for true position
  Offset? _lastRawPosition;
  
  // PALM REJECTION: Track multiple pointers for 64-point panels
  Map<int, TouchInfo> _activePointers = {};
  int? _drawingPointer;
  
  @override
  void initState() {
    super.initState();
    
    // ULTRA FAST PAINT: Zero delays
    _fastPaint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;
      
    // Request maximum performance
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  
  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }
  
  void _addDirectPoint(Offset newPoint) {
    // IMMEDIATE POINT ADDITION: Add and render instantly
    _lastRawPosition = newPoint;
    currentStroke.add(newPoint);
    
    // FORCE IMMEDIATE UPDATE: setState with immediate effect
    setState(() {});
  }
  
  // PALM REJECTION: Detect palm touches on 64-point panels
  bool _isPalmTouch(PointerEvent event) {
    // Large contact area indicates palm
    if (event.size > 20.0) {
      print('PALM REJECTED: Large size=${event.size}');
      return true;
    }
    
    // High pressure with large size is likely palm
    if (event.pressure > 0.7 && event.size > 15.0) {
      print('PALM REJECTED: High pressure=${event.pressure}, size=${event.size}');
      return true;
    }
    
    // Multiple simultaneous large touches indicate palm + stylus/finger
    int largeTouches = 0;
    for (var touch in _activePointers.values) {
      if (touch.size > 12.0) largeTouches++;
    }
    if (largeTouches > 0 && event.size > 10.0) {
      print('PALM REJECTED: Multiple large touches detected');
      return true;
    }
    
    // Very wide contact pattern (palm resting)
    if (event.size > 18.0 && event.pressure < 0.3) {
      print('PALM REJECTED: Wide contact with low pressure');
      return true;
    }
    
    return false;
  }
  
  // ENHANCED POINTER HANDLERS with palm rejection
  void _handlePointerDown(PointerDownEvent event) {
    // Store touch information
    _activePointers[event.pointer] = TouchInfo(
      pointer: event.pointer,
      position: event.localPosition,
      size: event.size,
      pressure: event.pressure,
      startTime: DateTime.now().millisecondsSinceEpoch,
    );
    
    // Check for palm rejection
    if (_isPalmTouch(event)) {
      return; // Ignore palm touches completely
    }
    
    // If no drawing pointer is active, start drawing with this one
    if (_drawingPointer == null && !_isDrawing) {
      _drawingPointer = event.pointer;
      final position = event.localPosition;
      _startDrawing(position);
    }
  }
  
  void _handlePointerMove(PointerMoveEvent event) {
    // Update touch information
    if (_activePointers.containsKey(event.pointer)) {
      _activePointers[event.pointer] = _activePointers[event.pointer]!.copyWith(
        position: event.localPosition,
        size: event.size,
        pressure: event.pressure,
      );
    }
    
    // Only draw with the designated drawing pointer
    if (_isDrawing && event.pointer == _drawingPointer) {
      // Double-check for palm rejection during movement
      if (_isPalmTouch(event)) {
        print('PALM DETECTED during drawing - stopping');
        _endDrawing();
        return;
      }
      
      final position = event.localPosition;
      _updateDrawing(position);
    }
  }
  
  void _handlePointerUp(PointerUpEvent event) {
    // Remove from active pointers
    _activePointers.remove(event.pointer);
    
    // If this was the drawing pointer, end drawing
    if (event.pointer == _drawingPointer) {
      _endDrawing();
      _drawingPointer = null;
    }
  }
  
  void _handlePointerCancel(PointerCancelEvent event) {
    _activePointers.remove(event.pointer);
    if (event.pointer == _drawingPointer) {
      _endDrawing();
      _drawingPointer = null;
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
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _handlePointerDown,
        onPointerMove: _handlePointerMove,
        onPointerUp: _handlePointerUp,
        onPointerCancel: _handlePointerCancel,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            child: CustomPaint(
              painter: InstantDrawPainter(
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
              print('=== PALM REJECTION DRAWING DEBUG ===');
              print('Completed strokes: ${strokes.length}');
              print('Current stroke points: ${currentStroke.length}');
              print('Is drawing: $_isDrawing');
              print('Drawing pointer: $_drawingPointer');
              print('Active pointers: ${_activePointers.length}');
              print('Last raw position: $_lastRawPosition');
              for (var touch in _activePointers.values) {
                print('Pointer ${touch.pointer}: size=${touch.size}, pressure=${touch.pressure}');
              }
              for (int i = 0; i < strokes.length; i++) {
                print('Stroke $i has ${strokes[i].length} points');
              }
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
  
  // INSTANT VISIBLE touch handling
  void _startDrawing(Offset position) {
    _isDrawing = true;
    _lastRawPosition = position;
    currentStroke = [position];
    
    // IMMEDIATE VISIBLE UPDATE: Show line instantly
    setState(() {});
  }
  
  void _updateDrawing(Offset position) {
    if (_isDrawing) {
      _addDirectPoint(position);
    }
  }
  
  void _endDrawing() {
    _isDrawing = false;
    
    if (currentStroke.isNotEmpty) {
      strokes.add(List.from(currentStroke));
      setState(() {});
    }
    
    currentStroke.clear();
    _lastRawPosition = null;
  }
}

// INSTANT DRAW PAINTER: Shows line immediately while drawing
class InstantDrawPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final Paint fastPaint;

  InstantDrawPainter({
    required this.strokes,
    required this.currentStroke,
    required this.fastPaint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw completed strokes first
    for (final stroke in strokes) {
      if (stroke.isNotEmpty) {
        _drawStrokeInstant(canvas, stroke);
      }
    }

    // Draw current stroke IMMEDIATELY while drawing
    if (currentStroke.isNotEmpty) {
      _drawStrokeInstant(canvas, currentStroke);
    }
  }
  
  // INSTANT STROKE DRAWING: Visible immediately
  void _drawStrokeInstant(Canvas canvas, List<Offset> stroke) {
    final length = stroke.length;
    if (length == 0) return;
    
    if (length == 1) {
      // Single point - show dot immediately
      canvas.drawCircle(stroke[0], fastPaint.strokeWidth * 0.5, 
        Paint()..color = fastPaint.color..style = PaintingStyle.fill);
    } else {
      // Multiple points - show line immediately
      final path = Path();
      path.moveTo(stroke[0].dx, stroke[0].dy);
      
      for (int i = 1; i < length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      
      canvas.drawPath(path, fastPaint);
    }
  }

  @override
  bool shouldRepaint(ShadowEffectPainter oldDelegate) {
    // Always repaint for shadow effect
    return true;
  }
}

// TOUCH INFO: Store touch data for palm rejection
class TouchInfo {
  final int pointer;
  final Offset position;
  final double size;
  final double pressure;
  final int startTime;

  TouchInfo({
    required this.pointer,
    required this.position,
    required this.size,
    required this.pressure,
    required this.startTime,
  });

  TouchInfo copyWith({
    Offset? position,
    double? size,
    double? pressure,
  }) {
    return TouchInfo(
      pointer: this.pointer,
      position: position ?? this.position,
      size: size ?? this.size,
      pressure: pressure ?? this.pressure,
      startTime: this.startTime,
    );
  }
}
