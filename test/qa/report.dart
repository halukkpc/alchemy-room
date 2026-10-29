import 'dart:io';

/// QA çıktıları (qa/*.md, qa/combinations.csv) yalnızca istenince yazılır:
/// `flutter test test/qa --dart-define=QA_REPORT=true`. Süreler ve bellek her
/// çalıştırmada biraz değişir; her test çalıştırmasında yazılsalar çalışma
/// ağacı anlamsız farklarla kirlenirdi.
const qaReport = bool.fromEnvironment('QA_REPORT');

void writeReport(String path, String text) {
  if (!qaReport) return;
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(text);
}
