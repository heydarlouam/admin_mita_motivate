// ignore_for_file: deprecated_member_use
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:admin_mita_motivate/main.dart';

void main() {
  testWidgets('admin login screen renders', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    expect(find.text('ورود به پنل مدیریت'), findsOneWidget);
    expect(find.text('ورود امن'), findsOneWidget);
    expect(find.text('ایمیل'), findsOneWidget);
    expect(find.text('رمز عبور'), findsOneWidget);
  });
}
