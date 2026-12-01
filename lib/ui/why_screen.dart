import 'package:flutter/material.dart';

import '../copy/strings.dart';
import '../data/science.dart';
import '../theme/tokens.dart';
import 'reading.dart';

/// "Kodėl emocijų ratas gali būti naudingas?": six small numbered chapters.
///
/// The page opens as a list of titles, each with its first sentence. A
/// touch unfolds a chapter and closes the one that was open, and the opened
/// chapter's title moves to the top. A chapter's source numbers go back to
/// "Kaip naudotis", where the sources live (the page closes with `true`).
class WhyScreen extends StatefulWidget {
  const WhyScreen({super.key});

  @override
  State<WhyScreen> createState() => _WhyScreenState();
}

class _WhyScreenState extends State<WhyScreen> with FoldsState {
  final List<GuideCard> _tour = tourCards;

  @override
  int get foldCount => _tour.length;

  @override
  Widget build(BuildContext context) {
    void sources() => Navigator.of(context).pop(true);
    return ReadingPage(
      title: S.whyTitle,
      lead: '${S.whyLead} ${S.whyHowToRead}',
      children: [
        for (var i = 0; i < _tour.length; i++) ...[
          FoldCard(
            key: foldKeys[i],
            number: i + 1,
            title: _tour[i].title,
            lead: firstSentence(_tour[i].paragraphs.first),
            open: openFold == i,
            onToggle: () => toggleFold(i),
            onOpened: () => revealFold(i),
            body: cardBody(context, _tour[i], onSources: sources),
          ),
          const SizedBox(height: Space.s),
        ],
        const SizedBox(height: Space.m),
        const ReadingNote(),
      ],
    );
  }
}
