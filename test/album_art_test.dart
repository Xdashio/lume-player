import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('lume_art_'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> show(WidgetTester tester, String? hash) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [coverArtDirProvider.overrideWith((ref) async => dir.path)],
        child: MaterialApp(
          home: Center(child: AlbumArt(artHash: hash, size: 96)),
        ),
      ),
    );
    await tester.pump();
  }

  final disc = find.byIcon(LucideIcons.discAlbum);

  testWidgets('an album without a cover shows the placeholder', (tester) async {
    await show(tester, null);

    expect(disc, findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.getSize(find.byType(AlbumArt)), const Size.square(96));
  });

  testWidgets('a cached cover is shown', (tester) async {
    coverFile(
      dir.path,
      'abc',
    ).writeAsBytesSync(img.encodeJpg(img.Image(width: 8, height: 8)));

    await tester.runAsync(() => show(tester, 'abc'));
    final image = find.byType(Image);
    await tester.runAsync(
      () => precacheImage(
        tester.widget<Image>(image).image,
        tester.element(image),
      ),
    );
    await tester.pump();

    expect(image, findsOneWidget);
    expect(disc, findsNothing);
  });

  testWidgets('a cover file that is gone falls back to the placeholder', (
    tester,
  ) async {
    await tester.runAsync(() => show(tester, 'missing'));
    final image = find.byType(Image);
    await tester.runAsync(
      () => precacheImage(
        tester.widget<Image>(image).image,
        tester.element(image),
        onError: (_, _) {},
      ),
    );
    await tester.pump();

    expect(disc, findsOneWidget);
  });
}
