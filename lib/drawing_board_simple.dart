import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DrawingBoardSimple extends StatefulWidget {
  const DrawingBoardSimple({super.key});

  @override
  State<DrawingBoardSimple> createState() => _DrawingBoardSimpleState();
}

class _DrawingBoardSimpleState extends State<DrawingBoardSimple> {
  List<Path> allPaths = [];
  List<Paint> allPaints = [];
  Path currentPath = Path();
  Paint currentPaint = Paint()
    ..color = Colors.white
    ..strokeWidth = 3.0
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke
    ..isAntiAlias = false;

  // Key for direct painter updates
  final GlobalKey<_LivePainterState> painterKey = GlobalKey<_LivePainterState>();

  void changeColor(Color color) {
    setState(() {
      currentPaint = Paint()
        ..color = color
        ..strokeWidth = currentPaint.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..isAntiAlias = false;
    });
  }

  void changeStrokeWidth(double width) {
    setState(() {
      currentPaint = Paint()
        ..color = currentPaint.color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..isAntiAlias = false;
    });
  }

  void undo() {
    if (allPaths.isNotEmpty) {
      setState(() {
        allPaths.removeLast();
        allPaints.removeLast();
      });
    }
  }

  void clearBoard() {
    setState(() {
      allPaths.clear();
      allPaints.clear();
      currentPath = Path();
    });
  }

  void _updatePainter() {
    painterKey.currentState?.updateCanvas();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onPanStart: (details) {
          currentPath = Path();
          currentPath.moveTo(details.localPosition.dx, details.localPosition.dy);
          _updatePainter();
          print('Started new path');
        },
        onPanUpdate: (details) {
          currentPath.lineTo(details.localPosition.dx, details.localPosition.dy);
          _updatePainter(); // Direct update without setState
        },
        onPanEnd: (details) {
          // Save the completed path
          allPaths.add(Path.from(currentPath));
          allPaints.add(Paint()
            ..color = currentPaint.color
            ..strokeWidth = currentPaint.strokeWidth
            ..strokeCap = currentPaint.strokeCap
            ..strokeJoin = currentPaint.strokeJoin
            ..style = currentPaint.style
            ..isAntiAlias = false);
          
          currentPath = Path(); // Reset current path
          setState(() {}); // Only setState when stroke is complete
          print('Completed path. Total paths: ${allPaths.length}');
        },
        child: LivePainter(
          key: painterKey,
          allPaths: allPaths,
          allPaints: allPaints,
          currentPath: currentPath,
          currentPaint: currentPaint,
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "debug",
            mini: true,
            onPressed: () {
              print('=== SIMPLE DEBUG ===');
              print('Total saved paths: ${allPaths.length}');
              print('Current path has moves: ${currentPath.toString().contains('moveTo')}');
            },
            child: const Icon(Icons.info),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: "clear",
            onPressed: () {
              setState(() {
                allPaths.clear();
                allPaints.clear();
                currentPath = Path();
              });
            },
            child: const Icon(Icons.clear),
          ),
        ],
      ),
    );
  }
}

// Live updating painter that doesn't require setState for current stroke
class LivePainter extends StatefulWidget {
  final List<Path> allPaths;
  final List<Paint> allPaints;
  final Path currentPath;
  final Paint currentPaint;

  const LivePainter({
    Key? key,
    required this.allPaths,
    required this.allPaints,
    required this.currentPath,
    required this.currentPaint,
  }) : super(key: key);

  @override
  _LivePainterState createState() => _LivePainterState();
}

class _LivePainterState extends State<LivePainter> {
  void updateCanvas() {
    if (mounted) {
      setState(() {}); // Only update current stroke
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: SimplePainter(
        allPaths: widget.allPaths,
        allPaints: widget.allPaints,
        currentPath: widget.currentPath,
        currentPaint: widget.currentPaint,
      ),
      size: Size.infinite,
      willChange: true,
    );
  }
}

class SimplePainter extends CustomPainter {
  final List<Path> allPaths;
  final List<Paint> allPaints;
  final Path currentPath;
  final Paint currentPaint;

  SimplePainter({
    required this.allPaths,
    required this.allPaints,
    required this.currentPath,
    required this.currentPaint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw all completed paths FIRST (these should always be visible)
    for (int i = 0; i < allPaths.length; i++) {
      canvas.drawPath(allPaths[i], allPaints[i]);
    }

    // Draw current path being drawn
    if (currentPath.toString().contains('moveTo')) {
      canvas.drawPath(currentPath, currentPaint);
    }
  }

  @override
  bool shouldRepaint(SimplePainter oldDelegate) {
    return true; // Always repaint for live drawing
  }
}
