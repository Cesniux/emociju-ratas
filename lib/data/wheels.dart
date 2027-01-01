import 'energija.dart';
import 'jausmu_ratas.dart';
import 'jausmu_seimos.dart';
import 'models.dart';
import 'plutchik.dart';
import 'sources.dart';

/// The wheel in the app. There is one, so nothing has to be chosen or
/// remembered (owner's choice, 2027-01-01; design/RATIONALE.md).
final WheelModel appWheel = jausmuRatas;

/// Finished wheels that rest outside the app. Their words, drawing and tests
/// are kept: Plutchik's flower can step in if the words of [appWheel] may not
/// be used.
final List<WheelModel> restingWheels = [plutchik, energija, jausmuSeimos];

/// Where the words of [appWheel] come from ("Apie programėlę").
List<WordSourceInfo> get appWordSources => [
  for (final id in {for (final f in appWheel.feelings) f.src}) wordSources[id]!,
];
