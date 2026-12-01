import 'package:flutter/material.dart';

import '../copy/strings.dart';
import '../data/science.dart';
import '../theme/colors.dart';
import '../theme/tokens.dart';
import 'reading.dart';
import 'why_screen.dart';

/// "Kaip naudotis": how to use the wheel, the door to why it can help, where
/// to find help, and then, folded, "Apie programėlę" and the sources. This
/// is the one place for both; every source number in the app leads here.
class HowToScreen extends StatefulWidget {
  const HowToScreen({super.key});

  @override
  State<HowToScreen> createState() => _HowToScreenState();
}

class _HowToScreenState extends State<HowToScreen> with FoldsState {
  static const _about = 0;
  static const _sources = 1;

  @override
  int get foldCount => 2;

  GuideCard _card(CardKind kind) =>
      guideCards.firstWhere((c) => c.kind == kind);

  void _openSources() => showFold(_sources);

  /// The chapters' source numbers come back here, to the sources.
  Future<void> _openWhy() async {
    final toSources = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const WhyScreen()));
    if (toSources == true && mounted) _openSources();
  }

  Widget _fold(int i, GuideCard? card) {
    return FoldCard(
      key: foldKeys[i],
      title: card?.title ?? S.sources,
      lead: card == null ? S.sourcesLead : firstSentence(card.paragraphs.first),
      open: openFold == i,
      onToggle: () => toggleFold(i),
      onOpened: () => revealFold(i),
      body: card != null
          ? cardBody(context, card, onSources: _openSources)
          : [
              for (var n = 0; n < references.length; n++)
                ReferenceTile(number: n + 1, reference: references[n]),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ReadingPage(
      title: S.howToUse,
      children: [
        OpenCard(card: _card(CardKind.steps), onSources: _openSources),
        const SizedBox(height: Space.l),
        WhyTile(onTap: _openWhy),
        const SizedBox(height: Space.l),
        OpenCard(card: _card(CardKind.helplines), onSources: _openSources),
        const SizedBox(height: Space.l),
        _fold(_about, _card(CardKind.about)),
        const SizedBox(height: Space.s),
        _fold(_sources, null),
        const SizedBox(height: Space.l),
        const ReadingNote(),
      ],
    );
  }
}

/// "Kodėl emocijų ratas gali būti naudingas?": a quiet door to the short
/// reading tour.
class WhyTile extends StatelessWidget {
  const WhyTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '${S.whyTitle} ${S.whyLead}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.cardAll,
          side: BorderSide(color: c.ink, width: 1.5),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: Radii.cardAll),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.l,
              Space.l,
              Space.m,
              Space.l,
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.sunken,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.auto_stories_outlined,
                    color: c.ink,
                    size: 26,
                  ),
                ),
                const SizedBox(width: Space.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.whyTitle, style: text.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        S.whyLead,
                        style: text.bodyMedium?.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                Icon(Icons.chevron_right_rounded, color: c.ink, size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
