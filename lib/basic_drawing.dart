import 'package:flutter/material.dart';

class BasicDrawing extends StatefulWidget {
  const BasicDrawing({super.key});

  @override
  State<BasicDrawing> createState() => BasicDrawingState();
}

class BasicDrawingState extends State<BasicDrawing> {
  List<Offset?> points = <Offset?>[];
  
  Color strokeColor = Colors.white;
  double strokeWidth = 3.0;

  void changeColor(Color color) {
    setState(() {
      strokeColor = color;
    });
  }

  void changeStrokeWidth(double width) {
    setState(() {
      strokeWidth = width;
    });
  }

  void undo() {
    setState(() {
      if (points.isNotEmpty) {
        // Remove last stroke (find last null and remove from there)
        int lastNull = points.lastIndexOf(null);
        if (lastNull >= 0) {
          points.removeRange(lastNull, points.length);
        } else {
          points.clear();
        }
      }
    });
  }

  void clearBoard() {
    setState(() {
      points.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        child: GestureDetector(
          onPanStart: (details) {
            setState(() {
              RenderBox? renderBox = context.findRenderObject() as RenderBox?;
              if (renderBox != null) {
                points.add(renderBox.globalToLocal(details.globalPosition));
              }
            });
            print('Started drawing at: ${details.localPosition}');
          },
          onPanUpdate: (details) {
            setState(() {
              RenderBox? renderBox = context.findRenderObject() as RenderBox?;
              if (renderBox != null) {
                points.add(renderBox.globalToLocal(details.globalPosition));
              }
            });
            print('Drawing point: ${details.localPosition}');
          },
          onPanEnd: (details) {
            setState(() {
              points.add(null); // Mark end of stroke
            });
            print('Stroke ended. Total points: ${points.length}');
          },
          child: CustomPaint(
            painter: BasicPainter(points, strokeColor, strokeWidth),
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
              print('=== BASIC DEBUG ===');
              print('Total points: ${points.length}');
              print('Stroke count: ${points.where((p) => p == null).length + 1}');
              print('Points: ${points.take(10)}'); // Show first 10 points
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

class BasicPainter extends CustomPainter {
  final List<Offset?> points;
  final Color color;
  final double strokeWidth;

  BasicPainter(this.points, this.color, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false; // For better performance

    // Draw all connected strokes
    if (points.isNotEmpty) {
      Path currentPath = Path();
      bool pathStarted = false;

      for (int i = 0; i < points.length; i++) {
        if (points[i] == null) {
          // End of stroke - draw current path and start new one
          if (pathStarted) {
            canvas.drawPath(currentPath, paint);
            currentPath = Path();
            pathStarted = false;
          }
        } else {
          // Add point to current path
          if (!pathStarted) {
            currentPath.moveTo(points[i]!.dx, points[i]!.dy);
            pathStarted = true;
          } else {
            currentPath.lineTo(points[i]!.dx, points[i]!.dy);
          }
        }
      }

      // Draw the current stroke (even if not finished)
      if (pathStarted) {
        canvas.drawPath(currentPath, paint);
      }
    }
  }

  @override
  bool shouldRepaint(BasicPainter oldDelegate) {
    return true; // Always repaint for live drawing
  }
}
