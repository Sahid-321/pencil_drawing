import 'package:flutter/material.dart';
import 'dart:ui' as ui;

// ✅ GlobalKey में access करने के लिए public class बनानी ज़रूरी है
class DrawingBoard extends StatefulWidget {
  const DrawingBoard({super.key});

  @override
  DrawingBoardState createState() => DrawingBoardState();
}

// ⛳ यह अब public class है — GlobalKey इसको पहचान पाएगा
class DrawingBoardState extends State<DrawingBoard> {
  final ValueNotifier<List<DrawnLine>> linesNotifier = ValueNotifier<List<DrawnLine>>([]);
  DrawnLine? currentLine;
  Color selectedColor = Colors.black;
  double strokeWidth = 3.0;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Listener(
        onPointerDown: (event) {
          currentLine = DrawnLine([event.localPosition], selectedColor, strokeWidth);
          linesNotifier.value = [...linesNotifier.value, if (currentLine != null) currentLine!];
        },
        onPointerMove: (event) {
          if (currentLine != null) {
            currentLine!.points.add(event.localPosition);
            // Update only the last line for smoothness
            final updatedLines = List<DrawnLine>.from(linesNotifier.value);
            if (updatedLines.isNotEmpty) {
              updatedLines[updatedLines.length - 1] = currentLine!;
              linesNotifier.value = updatedLines;
            }
          }
        },
        onPointerUp: (event) {
          currentLine = null;
        },
        child: ValueListenableBuilder<List<DrawnLine>>(
          valueListenable: linesNotifier,
          builder: (context, lines, _) {
            return CustomPaint(
              painter: _DrawingPainter(lines: lines),
              child: Container(),
            );
          },
        ),
      ),
    );
  }

  // 🧽 बोर्ड साफ़ करने का फ़ंक्शन
  void clearBoard() {
    linesNotifier.value = [];
  }

  // ↩️ Undo का फ़ंक्शन
  void undo() {
    if (linesNotifier.value.isNotEmpty) {
      final updatedLines = List<DrawnLine>.from(linesNotifier.value);
      updatedLines.removeLast();
      linesNotifier.value = updatedLines;
    }
  }

  // 🖍️ रंग सेट करना
  void changeColor(Color color) {
    selectedColor = color;
  }

  // 📏 ब्रश का साइज़ बदलना
  void changeStrokeWidth(double width) {
    strokeWidth = width;
  }
}

// 🖊️ लाइन क्लास (Point, Color, Width)
class DrawnLine {
  List<Offset> points;
  Color color;
  double width;

  DrawnLine(this.points, this.color, this.width);
}

// 🧑‍🎨 कस्टम पेंटर
class _DrawingPainter extends CustomPainter {
  final List<DrawnLine> lines;

  _DrawingPainter({required this.lines});

  @override
  void paint(Canvas canvas, Size size) {
    for (var line in lines) {
      final paint = Paint()
        ..color = line.color
        ..strokeWidth = line.width
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;

      if (line.points.length > 1) {
        final path = Path()..moveTo(line.points[0].dx, line.points[0].dy);
        // Catmull-Rom spline for smooth interpolation
        for (int i = 1; i < line.points.length - 2; i++) {
          final p0 = line.points[i - 1];
          final p1 = line.points[i];
          final p2 = line.points[i + 1];
          final p3 = line.points[i + 2];
          final controlPoint1 = Offset(
            p1.dx + (p2.dx - p0.dx) / 6,
            p1.dy + (p2.dy - p0.dy) / 6,
          );
          final controlPoint2 = Offset(
            p2.dx - (p3.dx - p1.dx) / 6,
            p2.dy - (p3.dy - p1.dy) / 6,
          );
          path.cubicTo(controlPoint1.dx, controlPoint1.dy, controlPoint2.dx, controlPoint2.dy, p2.dx, p2.dy);
        }
        // Fallback for last segment
        for (int i = line.points.length - 2; i < line.points.length - 1; i++) {
          path.lineTo(line.points[i + 1].dx, line.points[i + 1].dy);
        }
        canvas.drawPath(path, paint);
      } else if (line.points.length == 1) {
        canvas.drawCircle(line.points[0], line.width / 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter oldDelegate) {
    // Only repaint if lines changed
    return oldDelegate.lines != lines;
  }
}
