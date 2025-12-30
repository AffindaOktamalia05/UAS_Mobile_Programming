import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apotek_app/main.dart';

void main() {
  testWidgets('App loads and shows splash screen', (WidgetTester tester) async {
    // Build our app and trigger a frame
    await tester.pumpWidget(const MyApp());

    // Verify splash screen appears
    expect(find.text('APOTEK DIGITAL'), findsOneWidget);
    expect(find.byIcon(Icons.local_pharmacy), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Login screen appears after splash', (WidgetTester tester) async {
    // Build our app
    await tester.pumpWidget(const MyApp());

    // Wait for splash screen to finish (1 second + animations)
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Verify login screen is displayed
    expect(find.text('APOTEK DIGITAL'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });

  testWidgets('Login form validation works', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Try to login without entering credentials
    await tester.tap(find.text('LOGIN'));
    await tester.pumpAndSettle();

    // Verify validation messages appear
    expect(find.text('Username wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('Password visibility toggle works', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Find password field by looking for TextField (not TextFormField)
    final passwordField = find.ancestor(
      of: find.text('Password'),
      matching: find.byType(TextField),
    );
    expect(passwordField, findsOneWidget);

    // Get the password widget and check initially obscured
    var passwordWidget = tester.widget<TextField>(passwordField);
    expect(passwordWidget.obscureText, isTrue);

    // Tap visibility toggle button
    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pumpAndSettle();

    // Get updated widget and check it's now visible
    passwordWidget = tester.widget<TextField>(passwordField);
    expect(passwordWidget.obscureText, isFalse);

    // Tap again to hide
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pumpAndSettle();

    // Get updated widget and check it's obscured again
    passwordWidget = tester.widget<TextField>(passwordField);
    expect(passwordWidget.obscureText, isTrue);
  });

  testWidgets('Username and password fields accept input', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Enter username
    final usernameField = find.widgetWithText(TextFormField, 'Username');
    await tester.enterText(usernameField, 'admin');
    expect(find.text('admin'), findsOneWidget);

    // Enter password
    final passwordField = find.widgetWithText(TextFormField, 'Password');
    await tester.enterText(passwordField, 'admin123');
    
    // Verify password was entered by checking controller
    final passwordWidget = tester.widget<TextFormField>(passwordField);
    expect(passwordWidget.controller?.text, 'admin123');
  });

  testWidgets('Login button shows loading indicator when pressed', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Enter valid credentials
    await tester.enterText(find.widgetWithText(TextFormField, 'Username'), 'admin');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'admin123');

    // Tap login button
    await tester.tap(find.text('LOGIN'));
    await tester.pump();

    // Verify loading indicator appears
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });

  testWidgets('App shows login info text', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Verify default login info is shown
    expect(find.text('Default Login:\nadmin/admin123 atau kasir/kasir123'), findsOneWidget);
  });
}