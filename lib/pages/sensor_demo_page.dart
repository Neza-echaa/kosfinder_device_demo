
import 'dart:async';


import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorDemoPage extends StatefulWidget {
  const SensorDemoPage({super.key});

  @override
  State<SensorDemoPage> createState() => _SensorDemoPageState();
}

class _SensorDemoPageState extends State<SensorDemoPage> {
  StreamSubscription<UserAccelerometerEvent>? _subscription;

  double _x = 0;
  double _y = 0;
  double _z = 0;

  final List<List<double>> _history = [];

  String _status = 'Gerakkan ponsel secara perlahan.';

  @override
  void initState() {
    super.initState();

    _subscription = userAccelerometerEventStream().listen(
      (event) {
        if (!mounted) return;

        setState(() {
          _x = event.x;
          _y = event.y;
          _z = event.z;

          _history.add([_x, _y, _z]);

          // Simpan maksimal 60 pembacaan terakhir.
          if (_history.length > 60) {
            _history.removeAt(0);
          }

          _status = 'Sensor aktif';
        });
      },
      onError: (Object error) {
        if (mounted) {
          setState(() {
            _status = 'Sensor tidak tersedia: $error';
          });
        }
      },
      cancelOnError: true,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Widget _sensorValue(String label, double value, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value.toStringAsFixed(2),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text('m/s²'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Demo Accelerometer'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _status,
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              _sensorValue('X', _x, Colors.red),
              _sensorValue('Y', _y, Colors.green),
              _sensorValue('Z', _z, Colors.blue),
            ],
          ),

          const SizedBox(height: 20),

          const Text(
            'Grafik Accelerometer',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Perubahan nilai X, Y, dan Z selama ponsel bergerak.',
          ),

          const SizedBox(height: 12),

          Container(
            height: 280,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).dividerColor,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: CustomPaint(
              painter: AccelerometerChartPainter(
                history: _history,
                gridColor: Theme.of(context).dividerColor,
              ),
              child: const SizedBox.expand(),
            ),
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _Legend(color: Colors.red, label: 'X'),
              _Legend(color: Colors.green, label: 'Y'),
              _Legend(color: Colors.blue, label: 'Z'),
            ],
          ),

          const SizedBox(height: 16),

          const Text(
            'Coba gerakkan atau miringkan ponsel secara perlahan '
            'untuk melihat perubahan grafik.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 4,
          color: color,
        ),
        const SizedBox(width: 5),
        Text(label),
      ],
    );
  }
}

class AccelerometerChartPainter extends CustomPainter {
  final List<List<double>> history;
  final Color gridColor;

  AccelerometerChartPainter({
    required this.history,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 35.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 22.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    const minValue = -15.0;
    const maxValue = 15.0;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.7;

    final textStyle = TextStyle(
      color: gridColor.computeLuminance() > 0.5
          ? Colors.black54
          : Colors.white70,
      fontSize: 10,
    );

    // Garis horizontal dan label nilai.
    for (int i = 0; i <= 6; i++) {
      final y = top + chartHeight * i / 6;
      final value = 15 - i * 5;

      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: '$value',
          style: textStyle,
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(0, y - 6),
      );
    }

    if (history.length < 2) {
      final painter = TextPainter(
        text: TextSpan(
          text: 'Menunggu data sensor...',
          style: textStyle.copyWith(fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      );

      painter.layout();
      painter.paint(
        canvas,
        Offset(
          left + 10,
          top + chartHeight / 2,
        ),
      );

      return;
    }

    final colors = [
      Colors.red,
      Colors.green,
      Colors.blue,
    ];

    // Gambar tiga garis untuk X, Y, dan Z.
    for (int axis = 0; axis < 3; axis++) {
      final path = Path();

      for (int i = 0; i < history.length; i++) {
        final x = left +
            chartWidth * i / (history.length - 1);

        final value = history[i][axis].clamp(
          minValue,
          maxValue,
        );

        final y = top +
            (maxValue - value) /
                (maxValue - minValue) *
                chartHeight;

        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      final linePaint = Paint()
        ..color = colors[axis]
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(path, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant AccelerometerChartPainter oldDelegate) {
    return true;
  }
}
