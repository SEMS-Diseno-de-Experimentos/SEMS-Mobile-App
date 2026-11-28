import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/providers/language_provider.dart';
import 'package:flutter_application_1/core/providers/theme_provider.dart';
import 'package:flutter_application_1/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_application_1/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter_application_1/features/auth/presentation/screens/register_screen.dart';

Widget _wrapWithProviders(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('LoginScreen renders email and password fields', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapWithProviders(const LoginScreen()));
    await tester.pump();

    expect(find.byType(TextField), findsAtLeastNWidgets(2));
  });

  testWidgets('RegisterScreen renders registration form', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapWithProviders(const RegisterScreen()));
    await tester.pump();

    expect(find.byType(TextField), findsAtLeastNWidgets(2));
  });

  testWidgets('LoginScreen shows submit button', (WidgetTester tester) async {
    await tester.pumpWidget(_wrapWithProviders(const LoginScreen()));
    await tester.pump();

    expect(find.byType(ElevatedButton), findsAtLeastNWidgets(1));
  });
}
