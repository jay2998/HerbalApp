// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medishop/app_shell.dart';
import 'package:medishop/features/auth/presentation/login_screen.dart';
import 'package:medishop/features/auth/presentation/signup_screen.dart';
import 'package:medishop/features/contact/presentation/contact_screen.dart';

void main() {
  testWidgets('MediShop app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const MedishopApp());

    expect(find.text('MEDISHOP'), findsOneWidget);
    expect(find.text('Wellness essentials'), findsNothing);
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('Login screen offers email and Google sign-in', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('Signup screen starts with account details and email verification flow', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignupScreen()));

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('First name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('Contact page shows official contact details and message form', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ContactScreen()));

    expect(find.text("Let's start a conversation"), findsOneWidget);
    expect(find.text('support@zeescents.com'), findsOneWidget);
    expect(find.text('Lahore, Pakistan'), findsOneWidget);
    expect(find.text('Send us a message'), findsOneWidget);
    expect(find.text('Send message'), findsOneWidget);
  });
}
