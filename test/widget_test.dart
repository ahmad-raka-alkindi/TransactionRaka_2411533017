import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:transactionraka_2411533017/main.dart';

void main() {
  testWidgets('login page displays fields and validates required input', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Selamat datang\nkembali'), findsOneWidget);
    expect(find.byKey(const Key('emailField')), findsOneWidget);
    expect(find.byKey(const Key('passwordField')), findsOneWidget);

    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });

  testWidgets('password visibility can be toggled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    final editablePassword = find.descendant(
      of: find.byKey(const Key('passwordField')),
      matching: find.byType(EditableText),
    );
    var passwordField = tester.widget<EditableText>(editablePassword);
    expect(passwordField.obscureText, isTrue);

    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();

    passwordField = tester.widget<EditableText>(editablePassword);
    expect(passwordField.obscureText, isFalse);
  });
}
