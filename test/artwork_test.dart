import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/lume_mark.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('made-up art', () {
    test('the same album always gets the same tint', () {
      final seed = albumArtSeed('Harmattan', 'Ama Owusu');
      expect(ArtTint.of(seed), ArtTint.of(seed));
      expect(
        stableHash(seed),
        stableHash(albumArtSeed('Harmattan', 'Ama Owusu')),
      );
    });

    test('different albums get varied tints, so lists are not uniform', () {
      final tints = {
        for (var i = 1; i <= 12; i++)
          ArtTint.of(albumArtSeed('Tape Archive Vol. $i', 'Tape Archive')),
      };
      expect(tints.length, greaterThanOrEqualTo(6));
      expect(tints.map((t) => t.hue).toSet().length, greaterThanOrEqualTo(4));
    });

    test('unknown albums and artists get the quiet grey tint', () {
      expect(
        ArtTint.of(albumArtSeed(unknownAlbum, unknownArtist)).neutral,
        isTrue,
      );
      expect(ArtTint.of(unknownArtist).neutral, isTrue);
      expect(ArtTint.of('').neutral, isTrue);
      expect(ArtTint.of('Ama Owusu').neutral, isFalse);
      // An album that is really called "Unknown Album Vol. 2" is still a name.
      expect(
        ArtTint.of(albumArtSeed('Unknown Album Vol. 2', 'Ada')).neutral,
        isFalse,
      );
    });

    test('artist initials take the first and last words', () {
      expect(initialsOf('Ama Owusu'), 'AO');
      expect(initialsOf('Akos'), 'A');
      expect(initialsOf('Kofi  Mensah Jr'), 'KJ');
      expect(initialsOf('Ólafur Arnalds'), 'ÓA');
      expect(initialsOf('— !!'), '');
      expect(initialsOf('2 Chainz'), '2C');
    });
  });

  group('unknown tags', () {
    test('are recognised exactly', () {
      expect(isUnknownTag(unknownArtist), isTrue);
      expect(isUnknownTag(unknownAlbum), isTrue);
      expect(isUnknownTag('Unknown Pleasures'), isFalse);
    });

    test('are drawn one step quieter', () {
      expect(
        tagColor(unknownArtist, LumeColors.textSecondary),
        LumeColors.textTertiary,
      );
      expect(
        tagColor(unknownAlbum, LumeColors.textPrimary),
        LumeColors.textSecondary,
      );
      expect(
        tagColor('Ama Owusu', LumeColors.textSecondary),
        LumeColors.textSecondary,
      );
    });
  });

  test('the branding SVGs carry the same shapes the app draws', () {
    const g = LumeMarkGeometry.slot;
    for (final name in [
      'lume-mark.svg',
      'lume-mark-glyph.svg',
      'lume-wordmark.svg',
      'lume-wordmark-dark.svg',
    ]) {
      final svg = File('assets/branding/$name').readAsStringSync();
      if (name.startsWith('lume-mark')) {
        expect(
          svg,
          contains(
            'd="${LumeMarkGeometry.beamPath} ${LumeMarkGeometry.notchPath}"',
          ),
          reason: name,
        );
      }
      expect(
        svg,
        contains(
          '<rect x="${g.left.toInt()}" y="${g.top.toInt()}" '
          'width="${g.width.toInt()}" height="${g.height.toInt()}" '
          'rx="${LumeMarkGeometry.slotRadius.toInt()}"',
        ),
        reason: name,
      );
    }
    final tiled = File('assets/branding/lume-mark.svg').readAsStringSync();
    expect(tiled, contains('rx="${LumeMarkGeometry.tileRadius.toInt()}"'));
  });

  testWidgets('the wordmark reads as Lume and lights its slot', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: LumeWordmark()),
      ),
    );
    expect(find.text('ume'), findsOneWidget);
    expect(find.byKey(const Key('wordmark-slot')), findsOneWidget);
    expect(find.bySemanticsLabel('Lume'), findsOneWidget);
  });

  testWidgets('the mark keeps the size it is given', (tester) async {
    await tester.pumpWidget(const Center(child: LumeMark.glyph(size: 64)));
    expect(tester.getSize(find.byType(LumeMark)), const Size.square(64));
  });
}
