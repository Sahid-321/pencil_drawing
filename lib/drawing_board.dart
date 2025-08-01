import 'package:flutter/material.dart';

class DrawingBoard extends StatefulWidget {
  const DrawingBoard({Key? key}) : super(key: key);

  @override
  DrawingBoardState createState() => DrawingBoardState();
}

class DrawingBoardState extends State<DrawingBoard> {
  final ValueNotifier<List<Stroke>> strokesNotifier = ValueNotifier([]);
  Stroke? _currentStroke;

  Color selectedColor = Colors.black;
  double selectedWidth = 3.0;

  void changeColor(Color color) {
    selectedColor = color;
  }

  void changeStrokeWidth(double width) {
    selectedWidth = width;
  }

  void undo() {
    if (strokesNotifier.value.isNotEmpty) {
      strokesNotifier.value = List.from(strokesNotifier.value)..removeLast();
    }
  }

  void clearBoard() {
    strokesNotifier.value = [];
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: GestureDetector(
        onPanStart: (details) {
          _currentStroke = Stroke(
            path: Path()..moveTo(details.localPosition.dx, details.localPosition.dy),
            paint: Paint()
              ..color = selectedColor
              ..strokeWidth = selectedWidth
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..isAntiAlias = true,
          );
        },
        onPanUpdate: (details) {
          _currentStroke?.path.lineTo(details.localPosition.dx, details.localPosition.dy);
          strokesNotifier.notifyListeners();
        },
        onPanEnd: (_) {
          if (_currentStroke != null) {
            strokesNotifier.value = List.from(strokesNotifier.value)..add(_currentStroke!);
            _currentStroke = null;
          }
        },
        child: ValueListenableBuilder<List<Stroke>>(
          valueListenable: strokesNotifier,
          builder: (context, strokes, _) {
            return CustomPaint(
              painter: DrawingPainter(strokes: strokes, currentStroke: _currentStroke),
              child: Container(),
            );
          },
        ),
      ),
    );
  }
}

class Stroke {
  final Path path;
  final Paint paint;

  Stroke({required this.path, required this.paint});
}

class DrawingPainter extends CustomPainter {
  final List<Stroke> strokes;
  final Stroke? currentStroke;

  DrawingPainter({required this.strokes, required this.currentStroke});

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      canvas.drawPath(stroke.path, stroke.paint);
    }
    if (currentStroke != null) {
      canvas.drawPath(currentStroke!.path, currentStroke!.paint);
    }
  }

  @override
  bool shouldRepaint(DrawingPainter oldDelegate) => true;
}
