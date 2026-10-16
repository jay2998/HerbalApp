import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_mark.dart';
import '../data/auth_api.dart';

class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Center(child: BrandMark(iconSize: 48, textSize: 23)),
        const SizedBox(height: 28),
        Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(subtitle, style: const TextStyle(color: AppTheme.secondaryColor)),
      ],
    );
  }
}

class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({super.key, required this.api});

  final AuthApi api;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        OutlinedButton.icon(
          onPressed: () => launchUrl(api.googleAuthorizationUri, mode: LaunchMode.externalApplication),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.secondaryColor,
            side: const BorderSide(color: Color(0xFFD5E5E1)),
          ),
          icon: const Text('G', style: TextStyle(color: Color(0xFF4285F4), fontSize: 19, fontWeight: FontWeight.w700)),
          label: const Text('Continue with Google'),
        ),
        const SizedBox(height: 6),
        const Text('Google sign-in opens in your browser.', style: TextStyle(color: AppTheme.secondaryColor, fontSize: 11)),
      ],
    );
  }
}

class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key});

  @override
  Widget build(BuildContext context) => const Row(children: [
        Expanded(child: Divider()),
        Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('or')),
        Expanded(child: Divider()),
      ]);
}

bool isValidEmail(String? value) => value != null && RegExp(r'^\S+@\S+\.\S+$').hasMatch(value.trim());

String authErrorMessage(Object error, String fallback) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) return data['message'].toString();
  }
  if (error is FormatException) return error.message;
  return fallback;
}