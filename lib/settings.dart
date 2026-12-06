import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Choices kept on the phone: language, country, welcome screens, recent searches.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs, {required String initialLanguage, required String initialCountry})
    : _language = initialLanguage,
      _country = initialCountry,
      _recent = _prefs.getStringList(_recentKey) ?? [];

  static const _langKey = 'language';
  static const _onboardingKey = 'seen_onboarding';
  static const _recentKey = 'recent_searches';
  static const _countryKey = 'country';
  static const maxRecent = 6;

  final SharedPreferences _prefs;
  String _language;
  String _country;

  /// The country whose marketplace is shown (ISO code like JO or US).
  String get country => _country;
  bool get countryChosen => _prefs.containsKey(_countryKey);

  void setCountry(String code) {
    code = code.toUpperCase();
    final changed = code != _country;
    _country = code;
    _prefs.setString(_countryKey, code);
    if (changed) notifyListeners();
  }

  final List<String> _recent;

  Locale get locale => Locale(_language);
  bool get arabic => _language == 'ar';
  List<String> get recentSearches => List.unmodifiable(_recent);

  bool get seenOnboarding => _prefs.getBool(_onboardingKey) ?? false;
  void markOnboardingSeen() => _prefs.setBool(_onboardingKey, true);

  void setLanguage(String code) {
    if (code == _language) return;
    _language = code;
    _prefs.setString(_langKey, code);
    notifyListeners();
  }

  void toggleLanguage() => setLanguage(arabic ? 'en' : 'ar');

  void addRecentSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _recent
      ..removeWhere((r) => r == q)
      ..insert(0, q);
    if (_recent.length > maxRecent) _recent.removeRange(maxRecent, _recent.length);
    _prefs.setStringList(_recentKey, _recent);
    notifyListeners();
  }

  void clearRecentSearches() {
    _recent.clear();
    _prefs.remove(_recentKey);
    notifyListeners();
  }

  static String? savedLanguage(SharedPreferences prefs) => prefs.getString(_langKey);
  static String? savedCountry(SharedPreferences prefs) => prefs.getString(_countryKey);
}
