import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/lume_mark.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('drawn covers (D-15)', () {
    test('the same album always gets the same pigment', () {
      final seed = albumArtSeed('Harmattan', 'Ama Owusu');
      expect(pigmentOf(seed), pigmentOf(seed));
      expect(
        stableHash(seed),
        stableHash(albumArtSeed('Harmattan', 'Ama Owusu')),
      );
      expect(LumeDrawnArt.pigments, contains(pigmentOf(seed)));
    });

    test('a run of like-named albums gets varied pigments', () {
      final pigments = {
        for (var i = 1; i <= 12; i++)
          pigmentOf(albumArtSeed('Tape Archive Vol. $i', 'Tape Archive')),
      };
      expect(pigments.length, greaterThanOrEqualTo(6));
      expect(LumeDrawnArt.pigments, hasLength(12));
    });

    test('unknown albums and artists get the quiet grey pigment', () {
      expect(
        pigmentOf(albumArtSeed(unknownAlbum, unknownArtist)),
        LumeDrawnArt.unknown,
      );
      expect(pigmentOf(unknownArtist), LumeDrawnArt.unknown);
      expect(pigmentOf(''), LumeDrawnArt.unknown);
      expect(pigmentOf('Ama Owusu'), isNot(LumeDrawnArt.unknown));
      // An album that is really called "Unknown Album Vol. 2" is a name.
      expect(
        pigmentOf(albumArtSeed('Unknown Album Vol. 2', 'Ada')),
        isNot(LumeDrawnArt.unknown),
      );
    });

    test('the ink reads on every pigment', () {
      double luminance(Color c) => c.computeLuminance();
      for (final pigment in [...LumeDrawnArt.pigments, LumeDrawnArt.unknown]) {
        final ratio =
            (luminance(LumeDrawnArt.ink) + 0.05) / (luminance(pigment) + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: '$pigment');
      }
    });

    testWidgets('a large cover sets title and artist, a small one a letter', (
      tester,
    ) async {
      final seed = albumArtSeed('Harmattan', 'Ama Owusu');
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              PlaceholderArt(seed: seed, size: 160),
              PlaceholderArt(seed: seed),
            ],
          ),
        ),
      );
      final type = tester.widget<CustomPaint>(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is TypeCoverPainter,
        ),
      );
      final painter = type.painter! as TypeCoverPainter;
      expect((painter.title, painter.artist), ('Harmattan', 'Ama Owusu'));
      final letter = tester.widget<CustomPaint>(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is LettersPainter,
        ),
      );
      expect((letter.painter! as LettersPainter).text, 'H');
      expect(find.byType(LumeMark), findsOneWidget);
      // A cover is a picture: its words don't show up as text.
      expect(find.text('Harmattan'), findsNothing);
    });

    testWidgets('a long title shrinks to fit rather than cut a word', (
      tester,
    ) async {
      const width = 200 * (1 - 2 * LumeDrawnArt.inset);
      final short = drawnTitle('Harmattan', 200, width);
      // Tests set type in square glyphs: these three words each need a
      // line a little narrower than the largest size allows.
      final long = drawnTitle('Abcdef Ghijkl Mnopqr', 200, width);
      final endless = drawnTitle('Word ' * 60, 200, width);
      double sizeOf(TextPainter p) => p.text!.style!.fontSize!;
      expect(sizeOf(short), 200 * LumeDrawnArt.title);
      expect(sizeOf(long), lessThan(200 * LumeDrawnArt.title));
      expect(long.didExceedMaxLines, isFalse);
      // Past the smallest size it drops whole words and ends with an
      // ellipsis instead.
      expect(
        sizeOf(endless),
        greaterThanOrEqualTo(200 * LumeDrawnArt.title * 0.6),
      );
      expect(endless.didExceedMaxLines, isFalse);
      expect(endless.plainText, endsWith('Word…'));
      for (final p in [short, long, endless]) {
        p.dispose();
      }
    });

    testWidgets('unknown albums and artists are drawn like the rest', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              PlaceholderArt(
                seed: albumArtSeed(unknownAlbum, unknownArtist),
                size: 160,
              ),
              const PlaceholderArt(
                seed: unknownArtist,
                kind: ArtKind.artist,
                size: 160,
              ),
            ],
          ),
        ),
      );
      final type = tester.widget<CustomPaint>(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is TypeCoverPainter,
        ),
      );
      expect((type.painter! as TypeCoverPainter).title, unknownAlbum);
      final letters = tester.widget<CustomPaint>(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is LettersPainter,
        ),
      );
      expect((letters.painter! as LettersPainter).text, '?');
      expect(find.byType(Icon), findsNothing);
    });

    test('an artist collage uses up to four covers in a steady order', () {
      expect(artistCovers(null), isEmpty);
      expect(artistCovers('c,a,b'), ['a', 'b', 'c']);
      expect(artistCovers('e,d,c,b,a'), ['a', 'b', 'c', 'd']);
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
