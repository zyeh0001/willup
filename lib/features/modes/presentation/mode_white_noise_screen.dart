import 'package:flutter/material.dart';

class ModeWhiteNoiseScreen extends StatelessWidget {
  const ModeWhiteNoiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('White Noise')),
      body: const Center(
        child: Text(
          'White Noise - Coming Soon',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
