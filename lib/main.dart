import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'drawing_board.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Digital Board',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const DrawingHomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class DrawingHomePage extends StatefulWidget {
  const DrawingHomePage({super.key});

  @override
  State<DrawingHomePage> createState() => _DrawingHomePageState();
}

class _DrawingHomePageState extends State<DrawingHomePage> {
  final GlobalKey<DrawingBoardState> boardKey = GlobalKey();
  Color selectedColor = Colors.black;
  double strokeWidth = 3.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital Board'),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            tooltip: 'Undo',
            onPressed: () => boardKey.currentState?.undo(),
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Clear',
            onPressed: () => boardKey.currentState?.clearBoard(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: DrawingBoard(
              key: boardKey,
            ),
          ),
          buildToolBar(),
        ],
      ),
    );
  }

  Widget buildToolBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.grey[200],
      child: Row(
        children: [
          const Text("Color:"),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => showColorPicker(),
            child: CircleAvatar(
              backgroundColor: selectedColor,
              radius: 14,
            ),
          ),
          const SizedBox(width: 20),
          const Text("Size:"),
          Expanded(
            child: Slider(
              value: strokeWidth,
              min: 1,
              max: 10,
              divisions: 9,
              label: strokeWidth.round().toString(),
              onChanged: (value) {
                setState(() {
                  strokeWidth = value;
                  boardKey.currentState?.changeStrokeWidth(value);
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  void showColorPicker() {
    showDialog(
      context: context,
      builder: (context) {
        Color tempColor = selectedColor;
        return AlertDialog(
          title: const Text('Pick a color'),
          content: SingleChildScrollView(
            child: BlockPicker(
              pickerColor: selectedColor,
              onColorChanged: (color) {
                tempColor = color;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  selectedColor = tempColor;
                  boardKey.currentState?.changeColor(tempColor);
                });
                Navigator.of(context).pop();
              },
              child: const Text('Select'),
            ),
          ],
        );
      },
    );
  }
}
