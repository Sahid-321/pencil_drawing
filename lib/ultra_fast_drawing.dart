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
  
  // Palm rejection for 64-point touch panels
  final Set<int> _activePointers = <int>{};
  final Map<int, DateTime> _pointerStartTimes = <int, DateTime>{};
  final Map<int, Offset> _pointerStartPositions = <int, Offset>{};
  final Map<int, double> _pointerSizes = <int, double>{};
  final Set<int> _rejectedPointers = <int>{};
  int? _drawingPointer; // Track which pointer is drawing
  
  // Palm rejection constants for 4K 64-point panels
  static const double _palmSizeThreshold = 25.0; // Reject large touches
  static const int _maxSimultaneousTouches = 1; // Only allow single touch drawing
  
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
    // ULTRA DIRECT: Track raw position and add immediately
    _lastRawPosition = newPoint;
    currentStroke.add(newPoint);
    
    // IMMEDIATE REPAINT: Use setState but minimize work
    if (mounted) {
      setState(() {});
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
      _activePointers.clear();
      _pointerStartTimes.clear();
      _pointerStartPositions.clear();
      _pointerSizes.clear();
      _rejectedPointers.clear();
      _drawingPointer = null;
    });
  }

  // Pure palm rejection logic for 4K 64-point touch panels
  bool _isPalmTouch(PointerEvent event) {
    final pointerId = event.pointer;
    
    // If already rejected, keep rejecting
    if (_rejectedPointers.contains(pointerId)) {
      return true;
    }
    
    // Track new pointers
    if (event is PointerDownEvent) {
      final currentTime = DateTime.now();
      _pointerStartTimes[pointerId] = currentTime;
      _pointerStartPositions[pointerId] = event.localPosition;
      _pointerSizes[pointerId] = event.size;
      _activePointers.add(pointerId);
      
      // REJECT large touches immediately (palm detection)
      if (event.size > _palmSizeThreshold) {
        _rejectedPointers.add(pointerId);
        return true;
      }
      
      // REJECT if already drawing with another pointer (prevent multi-touch)
      if (_drawingPointer != null && _drawingPointer != pointerId) {
        _rejectedPointers.add(pointerId);
        return true;
      }
      
      // REJECT if too many simultaneous touches
      if (_activePointers.length > _maxSimultaneousTouches) {
        _rejectedPointers.add(pointerId);
        return true;
      }
      
      // Allow this touch for drawing
      return false;
    }
    
    // For move events, check if touch size becomes large (palm)
    if (event is PointerMoveEvent) {
      if (event.size > _palmSizeThreshold) {
        _rejectedPointers.add(pointerId);
        return true;
      }
      
      // Only allow movement if this is the drawing pointer
      if (_drawingPointer != null && pointerId != _drawingPointer) {
        return true;
      }
    }
    
    // Allow valid touches
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (PointerDownEvent event) {
          // PURE PALM REJECTION - Block all palm touches completely
          if (_isPalmTouch(event)) {
            return; // Completely ignore palm touches
          }
          
          // Set this as the drawing pointer if none is active
          if (_drawingPointer == null) {
            _drawingPointer = event.pointer;
            
            // Get LOCAL position relative to canvas (ORIGINAL LOGIC)
            final position = event.localPosition;
            _startDrawing(position);
          }
        },
        onPointerMove: (PointerMoveEvent event) {
          // PURE PALM REJECTION - Block all palm movement
          if (_isPalmTouch(event)) {
            return; // Completely ignore palm movement
          }
          
          // ORIGINAL DRAWING LOGIC - Only from the active drawing pointer
          if (_isDrawing && event.pointer == _drawingPointer) {
            // Use LOCAL position for correct coordinates
            final position = event.localPosition;
            _updateDrawing(position);
          }
        },
        onPointerUp: (PointerUpEvent event) {
          final pointerId = event.pointer;
          
          // Clean up tracking data for palm rejection
          _activePointers.remove(pointerId);
          _pointerStartTimes.remove(pointerId);
          _pointerStartPositions.remove(pointerId);
          _pointerSizes.remove(pointerId);
          _rejectedPointers.remove(pointerId);
          
          // End drawing only if this was the drawing pointer
          if (pointerId == _drawingPointer) {
            _endDrawing();
            _drawingPointer = null; // Allow new drawing sessions
          }
        },
        onPointerCancel: (PointerCancelEvent event) {
          final pointerId = event.pointer;
          
          // Clean up tracking data for palm rejection
          _activePointers.remove(pointerId);
          _pointerStartTimes.remove(pointerId);
          _pointerStartPositions.remove(pointerId);
          _pointerSizes.remove(pointerId);
          _rejectedPointers.remove(pointerId);
          
          // End drawing only if this was the drawing pointer
          if (pointerId == _drawingPointer) {
            _endDrawing();
            _drawingPointer = null; // Allow new drawing sessions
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
              print('=== RAW POINTER TRACKING DEBUG ===');
              print('Completed strokes: ${strokes.length}');
              print('Current stroke points: ${currentStroke.length}');
              print('Is drawing: $_isDrawing');
              print('Last raw position: $_lastRawPosition');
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
  
  // Raw pointer touch handling for true hardware position
  void _startDrawing(Offset position) {
    _isDrawing = true;
    _lastRawPosition = position;
    currentStroke = [position];
    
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
      strokes.add(List.from(currentStroke));
      if (mounted) {
        setState(() {});
      }
    }
    
    currentStroke.clear();
    _lastRawPosition = null;
  }
}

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
    // ULTRA FAST RENDERING: Minimal operations
    
    // Draw completed strokes
    for (int i = 0; i < strokes.length; i++) {
      final stroke = strokes[i];
      if (stroke.isNotEmpty) {
        _drawStrokeFast(canvas, stroke);
      }
    }

    // Draw current stroke with highest priority
    if (currentStroke.isNotEmpty) {
      _drawStrokeFast(canvas, currentStroke);
    }
  }
  
  void _drawStrokeFast(Canvas canvas, List<Offset> stroke) {
    final length = stroke.length;
    if (length == 0) return;
    
    if (length == 1) {
      // Single point - use same paint with fill style
      final pointPaint = Paint()
        ..color = fastPaint.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(stroke[0], fastPaint.strokeWidth * 0.5, pointPaint);
    } else if (length == 2) {
      // Two points - direct line
      canvas.drawLine(stroke[0], stroke[1], fastPaint);
    } else {
      // Multiple points - optimized path
      final path = Path();
      path.moveTo(stroke[0].dx, stroke[0].dy);
      
      // Batch line operations for speed
      for (int i = 1; i < length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      
      canvas.drawPath(path, fastPaint);
    }
  }

  @override
  bool shouldRepaint(FastPainter oldDelegate) {
    // Always repaint for maximum responsiveness
    return true;
  }
}
