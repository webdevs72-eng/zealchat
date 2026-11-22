import 'package:flutter/material.dart';

/// Test screen to verify Material Icons are loading correctly
class TestIconsScreen extends StatelessWidget {
  const TestIconsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Icon Test - Material Icons'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'If you see X marks below, Material Icons are NOT loading.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              
              // Test various icons
              _IconTest(icon: Icons.home, name: 'home'),
              _IconTest(icon: Icons.search, name: 'search'),
              _IconTest(icon: Icons.person, name: 'person'),
              _IconTest(icon: Icons.settings, name: 'settings'),
              _IconTest(icon: Icons.message, name: 'message'),
              _IconTest(icon: Icons.call, name: 'call'),
              _IconTest(icon: Icons.favorite, name: 'favorite'),
              _IconTest(icon: Icons.shopping_cart, name: 'shopping_cart'),
              
              const SizedBox(height: 32),
              const Text(
                'Default Flutter Font Test:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('ABCDEFGabcdefg123456789'),
              const Text('The quick brown fox jumps over the lazy dog'),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconTest extends StatelessWidget {
  final IconData icon;
  final String name;
  
  const _IconTest({required this.icon, required this.name});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Icon(icon, size: 32),
          const SizedBox(width: 16),
          Text(name, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
