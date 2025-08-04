import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DrawingBoard extends StatefulWidget {
  const DrawingBoard({super.key});

  @override
  DrawingBoardState createState() => DrawingBoardState();
}

class DrawingBoardState extends State<DrawingBoard> {
  // Ultra-fast storage for all strokes
  List<List<Offset>> allStrokes = [];
  List<Color> strokeColors = [];
  List<double> strokeWidths = [];
  
  // Current active stroke
  List<Offset> currentStroke = [];
  
  // Drawing state
  Color strokeColor = Colors.white;
  double strokeWidth = 3.0;
  
  // Direct repaint key
  final GlobalKey<_DirectPainterState> painterKey = GlobalKey<_DirectPainterState>();

  @override
  void initState() {
    super.initState();
    // Ultra-performance settings
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _immediateRepaint() {
    painterKey.currentState?._forceRepaint();
  }

  void changeColor(Color color) {
    strokeColor = color;
  }

  void changeStrokeWidth(double width) {
    strokeWidth = width;
  }

  void undo() {
    if (allStrokes.isNotEmpty) {
      allStrokes.removeLast();
      strokeColors.removeLast();
      strokeWidths.removeLast();
      _immediateRepaint();
    }
  }

  void clearBoard() {
    allStrokes.clear();
    strokeColors.clear();
    strokeWidths.clear();
    currentStroke.clear();
    _immediateRepaint();
  }

  void _onPointerDown(PointerDownEvent event) {
    currentStroke = [event.localPosition];
    _immediateRepaint();
  }

  void _onPointerMove(PointerMoveEvent event) {
    currentStroke.add(event.localPosition);
    _immediateRepaint();
  }

  void _onPointerUp(PointerUpEvent event) {
    if (currentStroke.isNotEmpty) {
      // Move current stroke to completed strokes
      allStrokes.add(List.from(currentStroke));
      strokeColors.add(strokeColor);
      strokeWidths.add(strokeWidth);
      currentStroke.clear();
      _immediateRepaint();
      
      print('Total strokes: ${allStrokes.length}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        child: DirectPainter(
          key: painterKey,
          allStrokes: allStrokes,
          strokeColors: strokeColors,
          strokeWidths: strokeWidths,
          currentStroke: currentStroke,
          currentColor: strokeColor,
          currentWidth: strokeWidth,
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "debug",
            mini: true,
            onPressed: () {
              print('=== ULTRA DEBUG ===');
              print('All strokes: ${allStrokes.length}');
              print('Current stroke: ${currentStroke.length}');
              for (int i = 0; i < allStrokes.length; i++) {
                print('Stroke $i: ${allStrokes[i].length} points');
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
}

// Ultra-fast direct painter with zero latency
class DirectPainter extends StatefulWidget {
  final List<List<Offset>> allStrokes;
  final List<Color> strokeColors;
  final List<double> strokeWidths;
  final List<Offset> currentStroke;
  final Color currentColor;
  final double currentWidth;

  const DirectPainter({
    Key? key,
    required this.allStrokes,
    required this.strokeColors,
    required this.strokeWidths,
    required this.currentStroke,
    required this.currentColor,
    required this.currentWidth,
  }) : super(key: key);

  @override
  _DirectPainterState createState() => _DirectPainterState();
}

class _DirectPainterState extends State<DirectPainter> {
  void _forceRepaint() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: ZeroLatencyPainter(
        allStrokes: widget.allStrokes,
        strokeColors: widget.strokeColors,
        strokeWidths: widget.strokeWidths,
        currentStroke: widget.currentStroke,
        currentColor: widget.currentColor,
        currentWidth: widget.currentWidth,
      ),
      size: Size.infinite,
      willChange: true,
    );
  }
}

class ZeroLatencyPainter extends CustomPainter {
  final List<List<Offset>> allStrokes;
  final List<Color> strokeColors;
  final List<double> strokeWidths;
  final List<Offset> currentStroke;
  final Color currentColor;
  final double currentWidth;

  ZeroLatencyPainter({
    required this.allStrokes,
    required this.strokeColors,
    required this.strokeWidths,
    required this.currentStroke,
    required this.currentColor,
    required this.currentWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw all completed strokes
    for (int i = 0; i < allStrokes.length; i++) {
      final stroke = allStrokes[i];
      if (stroke.isNotEmpty) {
        final paint = Paint()
          ..color = strokeColors[i]
          ..strokeWidth = strokeWidths[i]
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke
          ..isAntiAlias = false; // Zero latency

        if (stroke.length == 1) {
          // Single point
          canvas.drawCircle(stroke.first, strokeWidths[i] / 2, paint..style = PaintingStyle.fill);
        } else {
          // Draw stroke path
          final path = Path();
          path.moveTo(stroke.first.dx, stroke.first.dy);
          for (int j = 1; j < stroke.length; j++) {
            path.lineTo(stroke[j].dx, stroke[j].dy);
          }
          canvas.drawPath(path, paint);
        }
      }
    }

    // Draw current stroke
    if (currentStroke.isNotEmpty) {
      final paint = Paint()
        ..color = currentColor
        ..strokeWidth = currentWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..isAntiAlias = false; // Zero latency

      if (currentStroke.length == 1) {
        // Single point
        canvas.drawCircle(currentStroke.first, currentWidth / 2, paint..style = PaintingStyle.fill);
      } else {
        // Draw current path
        final path = Path();
        path.moveTo(currentStroke.first.dx, currentStroke.first.dy);
        for (int i = 1; i < currentStroke.length; i++) {
          path.lineTo(currentStroke[i].dx, currentStroke[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(ZeroLatencyPainter oldDelegate) {
    return true; // Always repaint for maximum responsiveness
  }
}
