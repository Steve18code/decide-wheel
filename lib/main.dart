import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const DecideWheelApp());
}

class DecideWheelApp extends StatelessWidget {
  const DecideWheelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DecideWheel',

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const DecideWheelHomePage(),
    );
  }
}

class DecideWheelHomePage extends StatefulWidget {
  const DecideWheelHomePage({super.key});

  @override
  State<DecideWheelHomePage> createState() => _DecideWheelHomePageState();
}

class _DecideWheelHomePageState extends State<DecideWheelHomePage>
    with SingleTickerProviderStateMixin {
  List<String> _options = [];
  double _angle = 0;
  double _current = 0;
  late AnimationController _controller;
  late Animation<double> _animation;
  final TextEditingController _textController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadOptions();
    _controller = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutQuart,
    );
    _animation = Tween<double>(begin: 0, end: 0).animate(curved)
      ..addListener(() {
        setState(() {
          _angle = _animation.value;
        });
      });
  }

  Future<void> _loadOptions() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _options = prefs.getStringList('options') ?? ['Yes', 'No', 'Maybe'];
    });
  }

  Future<void> _saveOptions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('options', _options);
  }

  void _addOption(String option) {
    if (option.isEmpty) return;
    setState(() {
      _options.add(option);
      _saveOptions();
    });
    _textController.clear();
  }

  void _removeOption(int index) {
    setState(() {
      _options.removeAt(index);
      _saveOptions();
    });
  }

  void _spinWheel() {
    if (_options.isEmpty) return;
    final random = Random();
    final spins = random.nextInt(6) + 5;
    final selected = random.nextDouble() * (2 * pi / _options.length);
    final end = 2 * pi * spins + selected;
    _animation =
        Tween<double>(begin: _current, end: _current + end).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart),
        )..addListener(() {
          setState(() {
            _angle = _animation.value;
          });
        });
    _controller.forward(from: 0).whenComplete(() {
      _current = _animation.value;
      final index =
          _options.length -
          ((_current % (2 * pi)) / (2 * pi / _options.length)).floor() -
          1;
      final result = _options[index % _options.length];
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Result'),
          content: Text(result),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DecideWheel'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shuffle),
            onPressed: () {
              setState(() {
                _options.shuffle();
                _saveOptions();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: _angle,
                    child: CustomPaint(
                      size: const Size(300, 300),
                      painter: WheelPainter(_options),
                    ),
                  ),
                  const Positioned(
                    top: 40,
                    child: Icon(
                      Icons.arrow_drop_down,
                      size: 50,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: const InputDecoration(labelText: 'Add option'),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _addOption(_textController.text),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _options.length,
              itemBuilder: (ctx, i) => ListTile(
                title: Text(_options[i]),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => _removeOption(i),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _spinWheel,
        icon: const Icon(Icons.casino),
        label: const Text('Spin'),
      ),
    );
  }
}

class WheelPainter extends CustomPainter {
  final List<String> options;
  WheelPainter(this.options);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 2;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2;
    final sweep = 2 * pi / options.length;

    for (int i = 0; i < options.length; i++) {
      paint.color = Colors.primaries[i % Colors.primaries.length];
      final start = i * sweep;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        true,
        paint,
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: options[i],
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout(maxWidth: radius);
      final angle = start + sweep / 2;
      final offset = Offset(
        center.dx + cos(angle) * radius / 2 - textPainter.width / 2,
        center.dy + sin(angle) * radius / 2 - textPainter.height / 2,
      );
      textPainter.paint(canvas, offset);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
