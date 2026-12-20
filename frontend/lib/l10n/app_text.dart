import 'package:flutter/widgets.dart';

import 'russian.dart';

/// Makes the saved interface language available to every route and dialog.
class AppLanguageScope extends InheritedWidget {
  final String languageCode;

  const AppLanguageScope({
    super.key,
    required this.languageCode,
    required super.child,
  });

  static String languageOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppLanguageScope>()
          ?.languageCode ??
      'en';

  @override
  bool updateShouldNotify(AppLanguageScope oldWidget) =>
      languageCode != oldWidget.languageCode;
}

/// Translates app-owned English copy. Existing Spanish selection stays at the
/// call site while it is gradually migrated to this shared text catalog.
String translateAppText(
  String text, {
  required String languageCode,
  List<Object?> args = const [],
}) {
  final template =
      languageCode == 'ru' ? russianTranslations[text] ?? text : text;
  return template.replaceAllMapped(RegExp(r'\{(\d+)\}'), (match) {
    final index = int.parse(match[1]!);
    return index < args.length ? '${args[index]}' : match[0]!;
  });
}

extension AppTextContext on BuildContext {
  String tr(String text, {List<Object?> args = const []}) => translateAppText(
        text,
        languageCode: AppLanguageScope.languageOf(this),
        args: args,
      );
}
