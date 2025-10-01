import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WillUp'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            Text(
              'Train your will. Own your morning.',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            const Text(
              'Features',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  _FeatureCard(
                    icon: Icons.alarm,
                    title: 'Alarm',
                    description: 'Mission-based alarm clock',
                    color: Colors.orange[400]!,
                    onTap: () => context.go('/alarm'),
                  ),
                  const SizedBox(height: 12),
                  _FeatureCard(
                    icon: Icons.task_alt,
                    title: 'Missions',
                    description: 'Wake-up challenges and tasks',
                    color: Colors.teal[200]!,
                    onTap: () => context.go('/missions'),
                  ),
                  const SizedBox(height: 12),
                  _FeatureCard(
                    icon: Icons.nightlight_round,
                    title: 'Pre-Sleep Mode',
                    description: 'Wind down with white noise',
                    color: Colors.purple[200]!,
                    onTap: () => context.go('/pre-sleep'),
                  ),
                  const SizedBox(height: 12),
                  _FeatureCard(
                    icon: Icons.school,
                    title: 'Study Mode',
                    description: 'Focus with app blocking',
                    color: Colors.blue[200]!,
                    onTap: () => context.go('/study-mode'),
                  ),
                  const SizedBox(height: 12),
                  _FeatureCard(
                    icon: Icons.settings,
                    title: 'Settings',
                    description: 'Preferences and configuration',
                    color: Colors.grey[600]!,
                    onTap: () => context.go('/settings'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey[600],
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
