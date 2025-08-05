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
        onPointerDown: (PointerDownEvent event) {
          // IMMEDIATE RESPONSE: Start drawing instantly
          final position = event.localPosition;
          _startDrawing(position);
        },
        onPointerMove: (PointerMoveEvent event) {
          if (_isDrawing) {
            // ZERO-DELAY TRACKING: Update immediately on every move
            final position = event.localPosition;
            _updateDrawing(position);
          }
        },
        onPointerUp: (PointerUpEvent event) {
          _endDrawing();
        },
        onPointerCancel: (PointerCancelEvent event) {
          _endDrawing();
        },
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
              print('=== INSTANT DRAWING DEBUG ===');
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
  bool shouldRepaint(InstantDrawPainter oldDelegate) {
    // Always repaint for instant visibility
    return true;
  }
}
