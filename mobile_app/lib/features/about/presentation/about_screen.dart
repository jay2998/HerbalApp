import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, this.onShopTap, this.onContactTap});

  final VoidCallback? onShopTap;
  final VoidCallback? onContactTap;

  static const _promises = [
    (Icons.local_shipping_outlined, 'Delivery with care', 'Shop from the comfort of home.'),
    (Icons.spa_outlined, 'Everyday wellness', 'Essentials for your daily routine.'),
    (Icons.support_agent_outlined, 'Friendly support', "We're here when you need us."),
    (Icons.lock_outline_rounded, 'Secure checkout', 'Simple, protected payments.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About us')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          Text(
            'ABOUT US',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text('The Medishop Journey', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 1.65,
              child: Image.network(
                'https://images.unsplash.com/photo-1576602976047-174e57a47881?auto=format&fit=crop&w=1200&q=85',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppTheme.primaryColor,
                  child: Center(child: Icon(Icons.spa_outlined, color: Colors.white, size: 52)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Rooted in nature. Made for everyday care.',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          const Text(
            'Herbal wellness and everyday care, brought together with thoughtfully selected essentials and friendly service.',
            style: TextStyle(color: AppTheme.secondaryColor, height: 1.55),
          ),
          const SizedBox(height: 28),
          const Text('The Medishop difference', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (final promise in _promises) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(promise.$1, color: AppTheme.primaryColor, size: 21),
              ),
              title: Text(promise.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(promise.$3, style: const TextStyle(color: AppTheme.secondaryColor)),
            ),
            const Divider(height: 1),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: FilledButton(onPressed: onShopTap, child: const Text('Explore the shop'))),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton(onPressed: onContactTap, child: const Text('Contact us'))),
            ],
          ),
        ],
      ),
    );
  }
}