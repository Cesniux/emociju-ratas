// All short interface text in one place (Lithuanian, "tu").

abstract final class S {
  static const appName = 'Emocijų ratas';

  // Home
  static const prompt = 'Kaip dabar jautiesi?';
  static const howToUse = 'Kaip naudotis';
  static const changeWheel = 'Keisti ratą';
  static const settings = 'Nustatymai';
  static const back = 'Grįžti';
  static const copy = 'Kopijuoti';
  static const copied = 'Nukopijuota';
  static const pinchTitle = 'Priartink ratą dviem pirštais';
  static const pinchBody =
      'Išskėsk pirštus, kad žodžiai padidėtų. Suglausk, kad vėl matytum '
      'visą ratą.';

  // Word form
  static const formMasculine = 'pavargęs';
  static const formFeminine = 'pavargusi';
  static const formBoth = 'pavargęs(-usi)';
  static const formBothNote = 'Abi formos kartu, jei netinka nė viena.';

  // Wheel menu
  static const wheelMenuTitle = 'Pasirink emocijų ratą';
  static const wordFormTitle = 'Kaip apie save kalbi?';
  static const selectedWheel = 'Naudojamas dabar';
  static const themeTitle = 'Spalvos';
  static const themeLight = 'Šviesios';
  static const themeDark = 'Tamsios';
  static const themeSystem = 'Kaip telefone';

  // Reading pages
  static const sources = 'Šaltiniai';
  static const sourcesLead = 'Kuo remiasi kiekviena šių puslapių mintis.';
  static const whyTitle = 'Kodėl emocijų ratas gali būti naudingas?';
  static const whyLead = 'Šeši trumpi skyreliai apie tai, ką rodo tyrimai.';
  static const whyHowToRead = 'Skaityk iš eilės arba rinkis, kas įdomu.';
  static const contactEmail = 'domantas.cesna@gmail.com';
  static const authorsNote =
      'Jei čia naudojami lietuviški žodžiai, vertimai ar tekstai yra jūsų ar '
      'jūsų organizacijos ir nesutinkate, kad jie čia būtų, parašykite. '
      'Mielai atsakysiu ir viską sutvarkysiu.';
  static const readingNote =
      'Tekstas paremtas tyrimais, bet nepakeičia specialisto pagalbos.';
  static const openSite = 'Atidaryti svetainę';
  static const linkFailed = 'Nepavyko atidaryti nuorodos:';
}

/// Lithuanian plural: 1 žodis, 2 žodžiai, 10 žodžių, 21 žodis.
String ltPlural(int n, String one, String few, String many) {
  final mod10 = n % 10;
  final mod100 = n % 100;
  if (mod10 == 1 && mod100 != 11) return one;
  if (mod10 >= 2 && mod10 <= 9 && (mod100 < 11 || mod100 > 19)) return few;
  return many;
}
