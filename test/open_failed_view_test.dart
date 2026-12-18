import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/presentation/widgets/open_failed_view.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<(List<String>, List<String>)> pump(WidgetTester tester) async {
    final opened = <String>[];
    final back = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: OpenFailedView(
            fileName: 'broken.mkv',
            onOpenAnother: () => opened.add('open'),
            onBack: () => back.add('back'),
          ),
        ),
      ),
    );
    return (opened, back);
  }

  testWidgets('names the file and offers a way out (P8-06)', (tester) async {
    final (opened, back) = await pump(tester);

    expect(find.text("Lume can't play this file"), findsOneWidget);
    expect(find.textContaining('broken.mkv'), findsOneWidget);
    expect(find.textContaining('damaged, cut short'), findsOneWidget);

    // Buttons, not text links (UX-03).
    expect(
      find.widgetWithText(FilledButton, 'Open another file'),
      findsOneWidget,
    );
    expect(find.widgetWithText(OutlinedButton, 'Back to Home'), findsOneWidget);
    await tester.tap(find.text('Open another file'));
    await tester.tap(find.text('Back to Home'));
    expect(opened, ['open']);
    expect(back, ['back']);
  });

  test('failedFileName takes paths and file URIs', () {
    expect(failedFileName('/films/a b.mkv'), 'a b.mkv');
    expect(failedFileName(Uri.file('/films/a b.mkv').toString()), 'a b.mkv');
    expect(failedFileName(null), isNull);
    expect(failedFileName(''), isNull);
  });
}
