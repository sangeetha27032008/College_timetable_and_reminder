import 'package:flutter_test/flutter_test.dart';
import 'package:campusmate/main.dart';

void main() {
  testWidgets('Campus Mate app loads successfully',
          (WidgetTester tester) async {

        await tester.pumpWidget(const CampusMateApp());

        expect(find.text('CAMPUS MATE'), findsOneWidget);
        expect(find.text('Login'), findsOneWidget);
        expect(find.text('Register'), findsOneWidget);
      });
}