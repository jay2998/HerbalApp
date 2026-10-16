import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';

String formatDate(dynamic value, {String fallback = '—'}) {
  final parsed = value is DateTime ? value : DateTime.tryParse('${value ?? ''}');
  if (parsed == null) return fallback;
  return DateFormat('d MMM yyyy').format(parsed);
}

String formatDateTime(dynamic value, {String fallback = '—'}) {
  final parsed = value is DateTime ? value : DateTime.tryParse('${value ?? ''}');
  if (parsed == null) return fallback;
  return DateFormat('d MMM yyyy, h:mm a').format(parsed);
}

String formatMoney(dynamic value, {String symbol = 'PKR'}) {
  final amount = value is num ? value : num.tryParse('${value ?? ''}');
  if (amount == null) return '$symbol —';
  return '$symbol ${NumberFormat('#,##0.##').format(amount)}';
}

String titleCaseStatus(String value) {
  final clean = value.replaceAll(RegExp(r'[_-]+'), ' ').trim();
  if (clean.isEmpty) return '';
  return clean[0].toUpperCase() + clean.substring(1);
}

Color statusColor(String value) => switch (value.trim().toLowerCase()) {
      'pending' || 'requested' => const Color(0xFFB45309),
      'processing' || 'approved' => const Color(0xFF1D4ED8),
      'shipped' || 'shipped_back' => AppTheme.primaryColor,
      'delivered' || 'received' => const Color(0xFF15803D),
      'awaiting_payout' => const Color(0xFF7C3AED),
      'completed' || 'resolved' => const Color(0xFF15803D),
      'rejected' || 'cancelled' || 'expired' => const Color(0xFF6B7280),
      _ => AppTheme.secondaryColor,
    };

/// Readable text out of a backend error, falling back to a generic message.
String errorMessage(Object error, {String fallback = 'Something went wrong. Please try again.'}) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map) {
      final message = '${data['message'] ?? ''}'.trim();
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }
  return fallback;
}