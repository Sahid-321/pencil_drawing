import 'package:flutter/material.dart';

class DrawingBoard extends StatefulWidget {
  const DrawingBoard({super.key});

  @override
  DrawingBoardState createState() => DrawingBoardState();
}

class DrawingBoardState extends State<DrawingBoard> {
  List<DrawnLine> lines = [];
  DrawnLine? currentLine;

  // Default drawing color changed to white
  Color strokeColor = Colors.white;
  double strokeWidth = 3.0;

  void changeColor(Color color) {
    setState(() => strokeColor = color);
  }

  void changeStrokeWidth(double width) {
    setState(() => strokeWidth = width);
  }

  void undo() {
    if (lines.isNotEmpty) {
      setState(() => lines.removeLast());
    }
  }

  void clearBoard() {
    setState(() {
      lines.clear();
      currentLine = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (details) {
        setState(() {
          final point = details.localPosition;
          currentLine = DrawnLine([point], strokeColor, strokeWidth);
          lines.add(currentLine!);
        });
      },
      onPanUpdate: (details) {
        setState(() {
          final point = details.localPosition;
          currentLine?.points.add(point);
        });
      },
      onPanEnd: (_) {
        currentLine = null;
      },
      child: RepaintBoundary(
        child: Container(
          color: Colors.black, // Black background
          child: CustomPaint(
            painter: DrawingPainter(lines),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class DrawnLine {
  List<Offset> points;
  final Color color;
  final double strokeWidth;

  DrawnLine(this.points, this.color, this.strokeWidth);
}

class DrawingPainter extends CustomPainter {
  final List<DrawnLine> lines;

  DrawingPainter(this.lines);

  @override
  void paint(Canvas canvas, Size size) {
    for (var line in lines) {
      final paint = Paint()
        ..color = line.color
        ..strokeWidth = line.strokeWidth
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;

      for (int i = 0; i < line.points.length - 1; i++) {
        final p1 = line.points[i];
        final p2 = line.points[i + 1];
        canvas.drawLine(p1, p2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
