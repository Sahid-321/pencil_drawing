import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/gestures.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'dart:math' as math;

class UltraFastDrawing extends StatefulWidget {
  const UltraFastDrawing({super.key});

  @override
  State<UltraFastDrawing> createState() => _UltraFastDrawingState();
}

class _UltraFastDrawingState extends State<UltraFastDrawing> 
    with SingleTickerProviderStateMixin {
  // Store points for each stroke
  List<List<Offset>> strokes = [];
  List<Offset> currentStroke = [];
  
  Color strokeColor = Colors.white;
  double strokeWidth = 3.0;
  
  // Direct render box reference for immediate painting
  final GlobalKey _paintKey = GlobalKey();
  late Ticker _frameTicker;
  
  // Pre-allocated paint object for maximum speed
  late Paint _fastPaint;
  
  // Performance tracking
  bool _isDrawing = false;
  
  // Simple prediction system - just basic ahead positioning
  Offset? _lastPosition;
  Offset? _predictedPosition;
  int _lastEventTime = 0;
  
  // Simple smoothing - no complex AI
  List<Offset> _recentPositions = [];
  static const int _maxRecentPositions = 3; // Keep it simple
  
  @override
  void initState() {
    super.initState();
    
    // Pre-allocate paint object for zero allocation during drawing
    _fastPaint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.medium;
    
    // Create ticker for smooth frame rate
    _frameTicker = createTicker(_onTick);
    _frameTicker.start();
    
    // Enable pointer event tracking
    GestureBinding.instance.pointerRouter.addGlobalRoute(_handlePointerEvent);
  }
  
  @override
  void dispose() {
    _frameTicker.dispose();
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_handlePointerEvent);
    super.dispose();
  }
  
  void _handlePointerEvent(PointerEvent event) {
    // Simple pointer tracking for smooth drawing
    if (event is PointerMoveEvent && _isDrawing) {
      final renderBox = _paintKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox != null) {
        final localPosition = renderBox.globalToLocal(event.position);
        
        // Simple ahead positioning - no complex AI
        final drawPosition = _getSimpleAheadPosition(localPosition);
        
        // Add point with basic smoothing
        _addSimplePoint(drawPosition);
        
        _lastPosition = localPosition;
        _lastEventTime = DateTime.now().millisecondsSinceEpoch;
        
        // Force immediate repaint
        _forceRepaint();
      }
    }
  }
  
  Offset _getSimpleAheadPosition(Offset currentPosition) {
    // Simple ahead positioning - just move a little bit ahead based on velocity
    _recentPositions.add(currentPosition);
    if (_recentPositions.length > _maxRecentPositions) {
      _recentPositions.removeAt(0);
    }
    
    if (_recentPositions.length >= 2) {
      // Simple velocity calculation
      final current = _recentPositions.last;
      final previous = _recentPositions[_recentPositions.length - 2];
      final velocity = current - previous;
      
      // Move just a little bit ahead - no complex prediction
      final aheadPosition = currentPosition + (velocity * 0.8);
      
      return aheadPosition;
    }
    
    return currentPosition;
  }
  
  void _addSimplePoint(Offset newPoint) {
    // Simple point addition with basic distance control
    if (currentStroke.isEmpty) {
      currentStroke.add(newPoint);
      return;
    }
    
    final lastPoint = currentStroke.last;
    final distance = (newPoint - lastPoint).distance;
    
    // Simple distance control for smooth lines
    if (distance > 2.0) { // Only add if moved enough
      currentStroke.add(newPoint);
    }
  }
  
  void _onTick(Duration elapsed) {
    // Simple ticker for smooth performance
    if (_isDrawing) {
      SchedulerBinding.instance.scheduleFrame();
    }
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
      _lastPosition = null;
      _predictedPosition = null;
      _recentPositions.clear();
    });
    _forceRepaint();
  }
  
  void _forceRepaint() {
    // Simple repaint strategy
    final renderObject = _paintKey.currentContext?.findRenderObject();
    if (renderObject is RenderRepaintBoundary) {
      renderObject.markNeedsPaint();
      SchedulerBinding.instance.ensureVisualUpdate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          _isDrawing = true;
          final actualPosition = event.localPosition;
          
          // Start with exact finger position
          currentStroke = [actualPosition];
          _lastPosition = actualPosition;
          _predictedPosition = null;
          _recentPositions = [actualPosition];
          _lastEventTime = DateTime.now().millisecondsSinceEpoch;
          
          setState(() {});
          _forceRepaint();
          print('Starting stroke at: $actualPosition');
        },
        onPointerMove: (event) {
          if (_isDrawing) {
            final actualPosition = event.localPosition;
            
            // Get simple ahead position
            final drawPosition = _getSimpleAheadPosition(actualPosition);
            
            // Add point with simple smoothing
            _addSimplePoint(drawPosition);
            
            _lastPosition = actualPosition;
            
            setState(() {});
            _forceRepaint();
          }
        },
        onPointerUp: (event) {
          if (currentStroke.isNotEmpty) {
            strokes.add(List.from(currentStroke));
            currentStroke.clear();
            _isDrawing = false;
            _lastPosition = null;
            _predictedPosition = null;
            _recentPositions.clear();
            
            _forceRepaint();
            print('Completed stroke ${strokes.length}');
          }
        },
        child: Container(
          width: double.infinity,
          height: double.infinity,
          child: RepaintBoundary(
            key: _paintKey,
            child: CustomPaint(
              painter: SimplePainter(
                strokes: strokes,
                currentStroke: currentStroke,
                fastPaint: _fastPaint,
              ),
              size: Size.infinite,
              willChange: true,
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
              print('=== SIMPLE DRAWING DEBUG ===');
              print('Completed strokes: ${strokes.length}');
              print('Current stroke points: ${currentStroke.length}');
              print('Recent positions: ${_recentPositions.length}');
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
}

class SimplePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final Paint fastPaint;

  SimplePainter({
    required this.strokes,
    required this.currentStroke,
    required this.fastPaint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw completed strokes
    for (final stroke in strokes) {
      if (stroke.isNotEmpty) {
        _drawSmooth(canvas, stroke);
      }
    }

    // Draw current stroke
    if (currentStroke.isNotEmpty) {
      _drawSmooth(canvas, currentStroke);
    }
  }
  
  void _drawSmooth(Canvas canvas, List<Offset> stroke) {
    final length = stroke.length;
    if (length == 0) return;
    
    if (length == 1) {
      // Single point
      canvas.drawCircle(stroke[0], fastPaint.strokeWidth * 0.5, 
        fastPaint..style = PaintingStyle.fill);
      fastPaint.style = PaintingStyle.stroke;
    } else if (length == 2) {
      // Two points - simple line
      canvas.drawLine(stroke[0], stroke[1], fastPaint);
    } else {
      // Multiple points - smooth path
      final path = Path();
      path.moveTo(stroke[0].dx, stroke[0].dy);
      
      // Simple smooth curves
      for (int i = 1; i < length - 1; i++) {
        final current = stroke[i];
        final next = stroke[i + 1];
        final midX = (current.dx + next.dx) / 2;
        final midY = (current.dy + next.dy) / 2;
        
        path.quadraticBezierTo(current.dx, current.dy, midX, midY);
      }
      
      // Connect to last point
      if (length > 2) {
        path.lineTo(stroke[length - 1].dx, stroke[length - 1].dy);
      }
      
      canvas.drawPath(path, fastPaint);
    }
  }

  @override
  bool shouldRepaint(SimplePainter oldDelegate) {
    return true; // Always repaint for responsiveness
  }
}
