import 'package:flutter/widgets.dart';

class AppStrings {
  const AppStrings(this.locale);
  final Locale locale;
  bool get tr => locale.languageCode == 'tr';
  String t(String trText, String enText) => tr ? trText : enText;
  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.localeOf(context));
}
