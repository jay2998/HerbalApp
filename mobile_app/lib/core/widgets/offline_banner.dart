import 'package:flutter/material.dart';

/// Shows when the backend is unreachable and the app is displaying offline
/// fallback content, so the shopper understands why some items may be older
/// than expected instead of assuming the page is broken.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C2),
        border: Border(bottom: BorderSide(color: const Color(0xFFD97706).withValues(alpha: 0.5), width: 1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: Color(0xFFB45309), size: 16),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Showing offline items',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFB45309))),
          ),
        ],
      ),
    );
  }
}
