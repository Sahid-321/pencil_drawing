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
  List<DrawnLine> lines = [];
  DrawnLine? currentLine;
  Color selectedColor = Colors.black;
  double strokeWidth = 3.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (details) {
        setState(() {
          currentLine = DrawnLine([details.localPosition], selectedColor, strokeWidth);
        });
      },
      onPanUpdate: (details) {
        setState(() {
          currentLine?.points.add(details.localPosition);
        });
      },
      onPanEnd: (details) {
        setState(() {
          if (currentLine != null) {
            lines.add(currentLine!);
            currentLine = null;
          }
        });
      },
      child: CustomPaint(
        painter: _DrawingPainter(lines: [...lines, if (currentLine != null) currentLine!]),
        child: Container(),
      ),
    );
  }

  // 🧽 बोर्ड साफ़ करने का फ़ंक्शन
  void clearBoard() {
    setState(() {
      lines.clear();
    });
  }

  // ↩️ Undo का फ़ंक्शन
  void undo() {
    setState(() {
      if (lines.isNotEmpty) lines.removeLast();
    });
  }

  // 🖍️ रंग सेट करना
  void changeColor(Color color) {
    setState(() {
      selectedColor = color;
    });
  }

  // 📏 ब्रश का साइज़ बदलना
  void changeStrokeWidth(double width) {
    setState(() {
      strokeWidth = width;
    });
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

      for (int i = 0; i < line.points.length - 1; i++) {
        canvas.drawLine(line.points[i], line.points[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
