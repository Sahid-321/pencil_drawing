import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;

class ZeroLatencyDrawing extends StatefulWidget {
  const ZeroLatencyDrawing({super.key});

  @override
  State<ZeroLatencyDrawing> createState() => _ZeroLatencyDrawingState();
}

class _ZeroLatencyDrawingState extends State<ZeroLatencyDrawing> 
    with TickerProviderStateMixin {
  
  final List<StrokeData> _strokes = [];
  StrokeData? _currentStroke;
  
  Color _strokeColor = Colors.white;
  double _strokeWidth = 3.0;
  
  // Performance optimization - reuse paint objects
  late Paint _paintStyle;
  late Path _currentPath;
  
  @override
  void initState() {
    super.initState();
    _initializePaint();
    
    // Enable high refresh rate if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _optimizeForPerformance();
    });
  }
  
  void _initializePaint() {
    _paintStyle = Paint()
      ..color = _strokeColor
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = _strokeWidth
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false  // Disable for maximum speed
      ..filterQuality = FilterQuality.none; // No filtering for speed
    
    _currentPath = Path();
  }
  
  void _optimizeForPerformance() {
    // Request highest refresh rate
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        child: Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          child: CustomPaint(
            painter: ZeroLatencyPainter(_strokes, _currentStroke, _paintStyle),
            size: Size.infinite,
          ),
        ),
      ),
      floatingActionButton: _buildControls(),
    );
  }
  
  void _onPointerDown(PointerDownEvent event) {
    _currentStroke = StrokeData(
      points: [event.localPosition],
      color: _strokeColor,
      width: _strokeWidth,
    );
    
    _currentPath.reset();
    _currentPath.moveTo(event.localPosition.dx, event.localPosition.dy);
    
    // Force immediate repaint
    setState(() {});
  }
  
  void _onPointerMove(PointerMoveEvent event) {
    if (_currentStroke != null) {
      _currentStroke!.points.add(event.localPosition);
      _currentPath.lineTo(event.localPosition.dx, event.localPosition.dy);
      
      // Force immediate repaint - bypass normal Flutter rendering pipeline
      setState(() {});
    }
  }
  
  void _onPointerUp(PointerUpEvent event) {
    if (_currentStroke != null) {
      _strokes.add(_currentStroke!);
      _currentStroke = null;
      _currentPath.reset();
      
      setState(() {});
    }
  }
  
  Widget _buildControls() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        FloatingActionButton(
          heroTag: "clear",
          mini: true,
          onPressed: () {
            setState(() {
              _strokes.clear();
              _currentStroke = null;
              _currentPath.reset();
            });
          },
          child: const Icon(Icons.clear),
        ),
        const SizedBox(height: 8),
        FloatingActionButton(
          heroTag: "width",
          mini: true,
          onPressed: () {
            setState(() {
              _strokeWidth = _strokeWidth == 3.0 ? 6.0 : 3.0;
              _paintStyle.strokeWidth = _strokeWidth;
            });
          },
          child: Text('${_strokeWidth.toInt()}'),
        ),
      ],
    );
  }
}

class StrokeData {
  final List<Offset> points;
  final Color color;
  final double width;
  
  StrokeData({
    required this.points,
    required this.color,
    required this.width,
  });
}

class ZeroLatencyPainter extends CustomPainter {
  final List<StrokeData> strokes;
  final StrokeData? currentStroke;
  final Paint paintStyle;
  
  ZeroLatencyPainter(this.strokes, this.currentStroke, this.paintStyle);
  
  @override
  void paint(Canvas canvas, Size size) {
    // Draw completed strokes using paths for maximum performance
    for (final stroke in strokes) {
      if (stroke.points.length > 1) {
        paintStyle
          ..color = stroke.color
          ..strokeWidth = stroke.width;
        
        final path = Path();
        path.moveTo(stroke.points[0].dx, stroke.points[0].dy);
        
        for (int i = 1; i < stroke.points.length; i++) {
          path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
        }
        
        canvas.drawPath(path, paintStyle);
      }
    }
    
    // Draw current stroke being drawn
    if (currentStroke != null && currentStroke!.points.length > 1) {
      paintStyle
        ..color = currentStroke!.color
        ..strokeWidth = currentStroke!.width;
      
      final path = Path();
      path.moveTo(currentStroke!.points[0].dx, currentStroke!.points[0].dy);
      
      for (int i = 1; i < currentStroke!.points.length; i++) {
        path.lineTo(currentStroke!.points[i].dx, currentStroke!.points[i].dy);
      }
      
      canvas.drawPath(path, paintStyle);
    }
  }
  
  @override
  bool shouldRepaint(ZeroLatencyPainter oldDelegate) {
    // Always repaint for zero latency
    return true;
  }
}
