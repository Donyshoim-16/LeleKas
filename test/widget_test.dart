import 'package:flutter_test/flutter_test.dart';
import 'package:lelekas/main.dart';

void main() {
  testWidgets('LeleKas app berhasil ditampilkan', (WidgetTester tester) async {
    await tester.pumpWidget(const LeleKasApp());

    expect(find.text('LeleKas'), findsOneWidget);
    expect(
      find.text('Kelola warung pecel lele lebih mudah.'),
      findsOneWidget,
    );
    expect(find.text('Selamat Datang! 👋'), findsOneWidget);
  });
}