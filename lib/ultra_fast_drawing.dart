import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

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
  
  @override
  void initState() {
    super.initState();
    
    // SIMPLE PAINT: Clean, fast drawing
    _fastPaint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;
  }
  
  @override
  void dispose() {
    super.dispose();
  }
  
  void _addDirectPoint(Offset newPoint) {
    // SIMPLE: Add point immediately
    currentStroke.add(newPoint);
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
          final position = event.localPosition;
          _startDrawing(position);
        },
        onPointerMove: (PointerMoveEvent event) {
          if (_isDrawing) {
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
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "debug",
            mini: true,
            onPressed: () {
              print('=== SIMPLE DRAWING DEBUG ===');
              print('Completed strokes: ${strokes.length}');
              print('Current stroke points: ${currentStroke.length}');
              print('Is drawing: $_isDrawing');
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
  
  // Simple touch handling
  void _startDrawing(Offset position) {
    _isDrawing = true;
    currentStroke = [position];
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
    // Draw completed strokes
    for (final stroke in strokes) {
      if (stroke.isNotEmpty) {
        _drawStroke(canvas, stroke);
      }
    }

    // Draw current stroke
    if (currentStroke.isNotEmpty) {
      _drawStroke(canvas, currentStroke);
    }
  }
  
  void _drawStroke(Canvas canvas, List<Offset> stroke) {
    final length = stroke.length;
    if (length == 0) return;
    
    if (length == 1) {
      // Single point
      canvas.drawCircle(stroke[0], fastPaint.strokeWidth * 0.5, 
        Paint()..color = fastPaint.color..style = PaintingStyle.fill);
    } else {
      // Multiple points
      final path = Path();
      path.moveTo(stroke[0].dx, stroke[0].dy);
      
      for (int i = 1; i < length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      
      canvas.drawPath(path, fastPaint);
    }
  }

  @override
  bool shouldRepaint(FastPainter oldDelegate) {
    return true;
  }
}
