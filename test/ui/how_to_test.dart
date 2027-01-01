import 'package:emociju_ratas/copy/strings.dart';
import 'package:emociju_ratas/data/science.dart';
import 'package:emociju_ratas/data/sources.dart';
import 'package:emociju_ratas/ui/how_to_screen.dart';
import 'package:emociju_ratas/ui/reading.dart';
import 'package:emociju_ratas/ui/why_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  // A very tall screen: each page is built and visible at once, nothing to
  // scroll.
  Future<void> openHowTo(WidgetTester tester) async {
    await pumpApp(tester, size: const Size(402, 9000), pixelRatio: 1);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kaip naudotis'));
    await tester.pumpAndSettle();
  }

  Future<void> openWhy(WidgetTester tester) async {
    await openHowTo(tester);
    await tester.tap(find.text(S.whyTitle));
    await tester.pumpAndSettle();
  }

  /// Whether the text can be seen and touched (a folded card keeps its
  /// words in the tree, hidden).
  bool shown(Finder text) => text.hitTestable().evaluate().isNotEmpty;

  Finder tourTitle(int i) => find.text(tourCards[i].title);
  final aboutCard = guideCards.firstWhere((c) => c.kind == CardKind.about);
  bool chapterOpen(int i) => shown(find.text(tourCards[i].paragraphs.last));

  test('a folded card shows its first sentence', () {
    expect(
      firstSentence('Jausmai keičiasi. Nuostaba, baimė ar susierzinimas.'),
      'Jausmai keičiasi.',
    );
    expect(
      firstSentence('Galima jausti ir džiaugsmą, ir liūdesį kartu.'),
      'Galima jausti ir džiaugsmą, ir liūdesį kartu.',
    );
  });

  test('the tour has the six chapters its lead promises', () {
    expect(tourCards, hasLength(6));
    expect(S.whyLead, startsWith('Šeši'));
  });

  test('the last chapter names everyone behind the wheel', () {
    final text = tourCards.last.paragraphs.join(' ');
    for (final name in ['Pokalbių gidas', 'Roberts', 'Willcox']) {
      expect(text, contains(name));
    }
  });

  testWidgets('"Kaip naudotis": how to use, then the tile to "why", then '
      'help, open; "Apie programėlę" and the sources folded below', (
    tester,
  ) async {
    await openHowTo(tester);
    final steps = guideCards.firstWhere((c) => c.kind == CardKind.steps);
    expect(shown(find.text(steps.paragraphs.first)), isTrue);
    expect(shown(find.text(steps.paragraphs.last)), isTrue);
    expect(shown(find.text('Vilties linija')), isTrue);

    final stepsBottom = tester.getBottomLeft(find.text(steps.paragraphs.last));
    final tile = tester.getRect(find.byType(WhyTile));
    final help = tester.getTopLeft(find.text('Jei labai sunku'));
    final about = tester.getTopLeft(find.text(aboutCard.title));
    final sources = tester.getTopLeft(find.text(S.sources));
    expect(stepsBottom.dy, lessThan(tile.top), reason: 'below how to use');
    expect(tile.bottom, lessThan(help.dy), reason: 'above help');
    expect(help.dy, lessThan(about.dy), reason: 'about under help');
    expect(about.dy, lessThan(sources.dy), reason: 'sources last');
    expect(shown(find.text(S.whyLead)), isTrue);

    expect(find.byType(FoldCard), findsNWidgets(2));
    expect(shown(find.text(S.authorsNote)), isFalse, reason: 'folded');
    expect(shown(find.textContaining('Zaccaro', findRichText: true)), isFalse);
  });

  testWidgets('the tile opens six folded chapters: a title and a first '
      'sentence each, no buttons inside', (tester) async {
    await openWhy(tester);
    expect(find.byType(WhyScreen), findsOneWidget);
    for (var i = 0; i < tourCards.length; i++) {
      expect(chapterOpen(i), isFalse, reason: tourCards[i].id);
      final lead = firstSentence(tourCards[i].paragraphs.first);
      expect(shown(find.text(lead)), isTrue, reason: tourCards[i].id);
    }
    expect(shown(find.text('1')), isTrue, reason: 'numbered');
    expect(find.textContaining('Toliau'), findsNothing);
  });

  testWidgets('opening one chapter closes the one that was open', (
    tester,
  ) async {
    await openWhy(tester);
    await tester.tap(tourTitle(0));
    await tester.pumpAndSettle();
    expect(chapterOpen(0), isTrue);

    await tester.tap(tourTitle(2));
    await tester.pumpAndSettle();
    expect(chapterOpen(2), isTrue);
    expect(chapterOpen(0), isFalse);

    await tester.tap(tourTitle(2));
    await tester.pumpAndSettle();
    expect(chapterOpen(2), isFalse);
  });

  testWidgets('"Apie programėlę" and the sources live in one place: not on '
      'the chapters page', (tester) async {
    await openWhy(tester);
    expect(find.text(aboutCard.title), findsNothing);
    expect(find.text(S.sources), findsNothing);
    expect(find.byType(ReferenceTile), findsNothing);
  });

  testWidgets('"Apie programėlę" says the app is free, whose words these are, '
      'and how authors can reach its maker', (tester) async {
    await openHowTo(tester);
    await tester.tap(find.text(aboutCard.title));
    await tester.pumpAndSettle();
    expect(shown(find.textContaining('nemokama')), isTrue);
    for (final source in wordSources.values) {
      expect(
        shown(find.textContaining('${source.name}. ')),
        source.id == 'pokalbiu-gidas',
        reason: source.id,
      );
    }
    expect(shown(find.text(S.authorsNote)), isTrue);
    expect(shown(find.text(S.contactEmail)), isTrue);
  });

  testWidgets('the source numbers under "how to use" open the sources on '
      'the same page', (tester) async {
    await openHowTo(tester);
    await tester.tap(find.text('${S.sources}: 1, 2, 3, 4'));
    await tester.pumpAndSettle();
    expect(find.byType(WhyScreen), findsNothing);
    expect(shown(find.textContaining('Zaccaro', findRichText: true)), isTrue);
  });

  testWidgets("a chapter's source numbers lead back to the sources", (
    tester,
  ) async {
    await openWhy(tester);
    await tester.tap(tourTitle(0));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('${S.sources}: ').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(WhyScreen), findsNothing);
    expect(find.byType(HowToScreen), findsOneWidget);
    expect(shown(find.textContaining('Zaccaro', findRichText: true)), isTrue);
  });

  group('copying reading text', () {
    late List<String> copied;
    setUp(() => copied = []);

    Future<void> openFirstChapter(WidgetTester tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openWhy(tester);
      await tester.tap(tourTitle(0));
      await tester.pumpAndSettle();
    }

    RenderParagraph paragraph(WidgetTester tester, String text) =>
        tester.renderObject(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        );

    testWidgets('a long press on an open chapter marks the word under the '
        'finger, with handles and "Kopijuoti"', (tester) async {
      await openFirstChapter(tester);
      // The first line, where the folded card's hidden first sentence lies
      // underneath.
      final body = paragraph(tester, tourCards[0].paragraphs.first);
      final word = body
          .getBoxesForSelection(
            const TextSelection(baseOffset: 12, extentOffset: 13),
          )
          .first;
      final gesture = await tester.startGesture(
        body.localToGlobal(word.toRect().center),
      );
      addTearDown(gesture.removePointer);
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(body.selections, hasLength(1));
      expect(body.selections.single.isCollapsed, isFalse);
      expect(find.text('Kopijuoti'), findsOneWidget);
    });

    testWidgets('select all copies only the words that can be seen, never the '
        'hidden half of a fold', (tester) async {
      await openFirstChapter(tester);
      final region = tester.state<SelectableRegionState>(
        find.byType(SelectableRegion),
      );
      // What "Pasirinkti viską" does (on a narrow screen it waits in the
      // menu's overflow).
      region.selectAll(SelectionChangedCause.toolbar);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kopijuoti'));
      await tester.pumpAndSettle();
      expect(copied, hasLength(1));
      final text = copied.single;
      // The open chapter, whole and once.
      expect(text, contains(tourCards[0].paragraphs.last));
      final lead = firstSentence(tourCards[0].paragraphs.first);
      expect(lead.allMatches(text), hasLength(1), reason: 'no hidden lead');
      // A folded chapter: its first sentence, not its hidden rest.
      expect(text, contains(firstSentence(tourCards[1].paragraphs.first)));
      expect(text, isNot(contains(tourCards[1].paragraphs.last)));
    });
  });

  testWidgets('a folded chapter is one button that says it is folded', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openWhy(tester);
    final node = tester.getSemantics(tourTitle(4));
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.label, contains(firstSentence(tourCards[4].paragraphs.first)));
    expect(node.hint, isNotEmpty);
    semantics.dispose();
  });

  testWidgets('on a phone, an opened chapter scrolls its title to the top', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kaip naudotis'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(WhyTile));
    await tester.tap(find.byType(WhyTile));
    await tester.pumpAndSettle();
    await tester.tap(tourTitle(0));
    await tester.pumpAndSettle();
    await tester.ensureVisible(tourTitle(3));
    await tester.pumpAndSettle();
    await tester.tap(tourTitle(3));
    await tester.pumpAndSettle();
    expect(chapterOpen(3), isTrue);
    // Up to the top, or as far as the end of the page lets it go.
    final top = tester.getTopLeft(tourTitle(3)).dy;
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    expect(
      top < 140 || scroll.pixels >= scroll.maxScrollExtent - 0.5,
      isTrue,
      reason: 'title brought up, got $top',
    );
  });
}
