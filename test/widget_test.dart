import 'package:flutter_test/flutter_test.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/features/home/presentation/home_screen.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/features/video_player/presentation/player_screen.dart';

void main() {
  testWidgets('shell renders the rail and navigates between routes', (
    WidgetTester tester,
  ) async {
    final router = createRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(LumeApp(router: router));

    // Home is the initial route and the rail is visible.
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Home'), findsWidgets);

    // Navigate via the rail.
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    expect(find.byType(MusicScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(MusicScreen), findsNothing);

    // The player route renders without the rail.
    router.go('/player');
    await tester.pumpAndSettle();
    expect(find.byType(PlayerScreen), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });
}
