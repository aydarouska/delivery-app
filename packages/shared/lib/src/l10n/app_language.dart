import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Languages the apps are available in. English is the default.
enum AppLanguage {
  english('en', 'English'),
  arabic('ar', 'العربية');

  const AppLanguage(this.code, this.nativeName);

  final String code;

  /// The language's own name, so anyone can find it in the picker.
  final String nativeName;

  Locale get locale => Locale(code);

  /// Unknown or missing codes fall back to English.
  static AppLanguage fromCode(String? code) =>
      values.firstWhere((l) => l.code == code, orElse: () => english);
}

/// Holds the current language and remembers the user's choice on the device.
class LanguageController extends ChangeNotifier {
  static const _prefsKey = 'app_language';

  AppLanguage _current = AppLanguage.english;
  AppLanguage get current => _current;

  /// Reads the saved choice. Called once before the first frame.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _current = AppLanguage.fromCode(prefs.getString(_prefsKey));
    } catch (e) {
      // A storage problem must never stop the app from opening.
      debugPrint('Could not read the saved language: $e');
    }
  }

  /// Switches the whole app right away, then saves the choice.
  Future<void> select(AppLanguage language) async {
    if (language == _current) return;
    _current = language;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, language.code);
    } catch (e) {
      debugPrint('Could not save the language: $e');
    }
  }
}

final appLanguage = LanguageController();

/// Returns the text for the current language.
///
/// Both versions sit side by side at the call site, so a string can't be added
/// in one language and forgotten in the other.
String tr(String en, String ar) =>
    appLanguage.current == AppLanguage.arabic ? ar : en;

/// Rebuilds everything below it when the language changes.
///
/// Texts come from [tr], not from an inherited widget, so `const` screens would
/// normally keep their old text. Marking each element dirty refreshes them and
/// keeps navigation, scroll position and typed text as they were.
class LanguageScope extends StatefulWidget {
  const LanguageScope({super.key, required this.child});
  final Widget child;

  @override
  State<LanguageScope> createState() => _LanguageScopeState();
}

class _LanguageScopeState extends State<LanguageScope> {
  @override
  void initState() {
    super.initState();
    appLanguage.addListener(_rebuildAll);
  }

  @override
  void dispose() {
    appLanguage.removeListener(_rebuildAll);
    super.dispose();
  }

  void _rebuildAll() {
    void visit(Element element) {
      element.markNeedsBuild();
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// English / Arabic switch, used on the login, profile and settings screens.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<AppLanguage>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        for (final language in AppLanguage.values)
          ButtonSegment(value: language, label: Text(language.nativeName)),
      ],
      selected: {appLanguage.current},
      onSelectionChanged: (selection) => appLanguage.select(selection.first),
    );
  }
}

/// One-tap button that names the other language, for tight spaces.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final other = appLanguage.current == AppLanguage.english
        ? AppLanguage.arabic
        : AppLanguage.english;
    return TextButton.icon(
      onPressed: () => appLanguage.select(other),
      icon: const Icon(Icons.language, size: 18),
      label: Text(other.nativeName),
    );
  }
}

/// Settings card with the [LanguageSwitch].
class LanguageCard extends StatelessWidget {
  const LanguageCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.language),
        title: Text(tr('Language', 'اللغة')),
        trailing: const LanguageSwitch(),
      ),
    );
  }
}
