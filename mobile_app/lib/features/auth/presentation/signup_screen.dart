import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/storage/app_storage.dart';
import 'auth_widgets.dart';
import '../data/auth_api.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final AuthApi _api = AuthApi();
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _code = TextEditingController();
  bool _verificationSent = false;
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _requestCode({bool validateForm = true}) async {
    if (validateForm && !(_formKey.currentState?.validate() ?? false)) return;
    setState(() { _busy = true; _error = null; });
    try {
      await _api.requestSignupCode(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
      if (mounted) setState(() => _verificationSent = true);
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error, 'Could not send the verification code.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyCode() async {
    if (_code.text.trim().length != 6) {
      setState(() => _error = 'Enter the six-digit code from your email.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      final response = await _api.verifySignup(_email.text.trim(), _code.text.trim());
      final token = response['token']?.toString();
      if (token == null || token.isEmpty) throw const FormatException('Account creation did not return a session.');
      await AppStorage.writeToken(token);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error, 'Could not verify your email.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthBrandHeader(
                    title: _verificationSent ? 'Verify your email' : 'Create your account',
                    subtitle: _verificationSent
                        ? 'Enter the six-digit code sent to ${_email.text.trim()}.'
                        : 'Join us for herbal wellness and everyday care.',
                  ),
                  const SizedBox(height: 22),
                  if (_verificationSent) _verificationForm() else _signupForm(),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                  ],
                  const SizedBox(height: 20),
                  const AuthDivider(),
                  const SizedBox(height: 18),
                  GoogleAuthButton(api: _api),
                  const SizedBox(height: 18),
                  TextButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    child: const Text('Already have an account? Sign in'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _signupForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _firstName,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'First name'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Enter your first name' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _lastName,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Last name'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Enter your last name' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email', hintText: 'you@example.com'),
            validator: (value) => isValidEmail(value) ? null : 'Enter a valid email address',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _password,
            obscureText: !_showPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: 'Use at least 8 characters',
              suffixIcon: IconButton(
                tooltip: _showPassword ? 'Hide password' : 'Show password',
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              ),
            ),
            validator: (value) => value == null || value.length < 8 ? 'Password must be at least 8 characters' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmPassword,
            obscureText: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Confirm password'),
            validator: (value) => value != _password.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _requestCode,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: _busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _verificationForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Verification code', counterText: ''),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _verifyCode,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: _busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Verify & create account'),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(onPressed: _busy ? null : () => _requestCode(validateForm: false), child: const Text('Resend code')),
        ),
        TextButton(
          onPressed: _busy ? null : () => setState(() { _verificationSent = false; _error = null; }),
          child: const Text('Edit account details'),
        ),
      ],
    );
  }
}