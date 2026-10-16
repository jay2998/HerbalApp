import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/app_theme.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;
  String? _error;
  bool _sent = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _sending = true; _error = null; _sent = false; });
    try {
      await AppApiClient().dio.post('/contact', data: {
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'subject': _subject.text.trim(),
        'message': _message.text.trim(),
      });
      _name.clear();
      _email.clear();
      _subject.clear();
      _message.clear();
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      final response = error is DioException ? error.response?.data : null;
      if (mounted) {
        setState(() => _error = response is Map && response['message'] != null
            ? response['message'].toString()
            : 'Your message could not be sent. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _launch(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open that link.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contact us')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          Text('MEDISHOP · GET IN TOUCH', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppTheme.primaryColor, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text("Let's start a conversation", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Questions about an order, a wellness product, or a future collection? Our team replies within a day.',
            style: TextStyle(color: AppTheme.secondaryColor, height: 1.5),
          ),
          const SizedBox(height: 18),
          _ContactInfo(icon: Icons.email_outlined, label: 'EMAIL US', value: 'support@zeescents.com', detail: 'We reply within 24 hours', onTap: () => _launch(Uri(scheme: 'mailto', path: 'support@zeescents.com'))),
          const SizedBox(height: 10),
          _ContactInfo(icon: Icons.call_outlined, label: 'CALL US', value: '+92 300 1234567', detail: 'Mon-Fri, 9am to 6pm', onTap: () => _launch(Uri(scheme: 'tel', path: '+923001234567'))),
          const SizedBox(height: 10),
          const _ContactInfo(icon: Icons.location_on_outlined, label: 'VISIT US', value: 'Lahore, Pakistan', detail: 'By appointment only'),
          const SizedBox(height: 28),
          const Text('Send us a message', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Your name', hintText: 'First and last name'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Enter your name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email address', hintText: 'you@example.com'),
                  validator: (value) => value != null && RegExp(r'^\S+@\S+\.\S+$').hasMatch(value.trim()) ? null : 'Enter a valid email address',
                ),
                const SizedBox(height: 12),
                TextFormField(controller: _subject, decoration: const InputDecoration(labelText: 'Subject (optional)', hintText: "What's this about?")),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _message,
                  minLines: 4,
                  maxLines: 6,
                  decoration: const InputDecoration(labelText: 'Message', hintText: 'Tell us more...'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Enter a message' : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                ],
                if (_sent) ...[
                  const SizedBox(height: 12),
                  const Text("Thanks for reaching out — we'll be in touch shortly.", style: TextStyle(color: AppTheme.primaryColor)),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _sending ? null : _submit,
                    icon: _sending ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded, size: 18),
                    label: Text(_sending ? 'Sending...' : 'Send message'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactInfo extends StatelessWidget {
  const _ContactInfo({required this.icon, required this.label, required this.value, required this.detail, this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(color: AppTheme.pageBackground, shape: BoxShape.circle),
                child: Icon(icon, color: AppTheme.primaryColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(color: AppTheme.primaryColor, fontSize: 10, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(detail, style: const TextStyle(color: AppTheme.secondaryColor, fontSize: 12)),
                  ],
                ),
              ),
              if (onTap != null) const Icon(Icons.chevron_right_rounded, color: AppTheme.secondaryColor),
            ],
          ),
        ),
      ),
    );
  }
}