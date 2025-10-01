import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PreSleepScreen extends StatelessWidget {
  const PreSleepScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pre-Sleep Mode'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: const Center(
        child: Text('Pre-Sleep Feature - Coming Soon'),
      ),
    );
  }
}
