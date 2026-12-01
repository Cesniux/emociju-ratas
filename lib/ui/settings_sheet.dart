import 'package:flutter/material.dart';

import '../copy/strings.dart';
import '../data/models.dart';
import '../state/app_scope.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';

Future<void> showSettings(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    sheetAnimationStyle: Motion.of(context).sheet,
    builder: (_) => const SettingsSheet(),
  );
}

/// A drawer with the two quiet choices: how you speak of yourself (he, she,
/// or both forms together) and the colours. Both are remembered.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SelectionArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Space.l,
            0,
            Space.l,
            Space.xl + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(S.settings, style: text.titleLarge),
              ),
              const SizedBox(height: Space.l),
              Text(S.wordFormTitle, style: text.titleSmall),
              const SizedBox(height: Space.xs),
              // Three plain choices, the joined form for anyone neither form
              // fits.
              RadioGroup<WordForm>(
                groupValue: settings.wordForm,
                onChanged: (form) {
                  if (form != null) settings.setWordForm(form);
                },
                child: Column(
                  children: [
                    for (final (form, label, note) in const [
                      (WordForm.masculine, S.formMasculine, null),
                      (WordForm.feminine, S.formFeminine, null),
                      (WordForm.both, S.formBoth, S.formBothNote),
                    ])
                      RadioListTile<WordForm>(
                        value: form,
                        contentPadding: EdgeInsets.zero,
                        title: Text(label, style: text.bodyLarge),
                        subtitle: note == null ? null : Text(note),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Space.xl),
              Text(S.themeTitle, style: text.titleSmall),
              const SizedBox(height: Space.s),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                // As the phone is set comes first: it is the default.
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(S.themeSystem),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(S.themeLight),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(S.themeDark),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => settings.setThemeMode(s.first),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
