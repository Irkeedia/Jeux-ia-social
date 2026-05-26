import 'package:flutter_test/flutter_test.dart';
import 'package:phantom_social/main.dart';

void main() {
  testWidgets('App opens on social shell', (tester) async {
    await tester.pumpWidget(const PhantomSocialApp());
    expect(find.text('PulseSocial'), findsOneWidget);
  });
}
