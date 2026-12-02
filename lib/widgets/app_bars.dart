import 'package:flutter/material.dart';
import 'package:TexPosControl/l10n/app_localizations.dart';

class AppBars {
  // Callback global pour changer la langue (sera injecté depuis main.dart)
  static void Function(Locale)? onChangeLanguage;

  // APPBAR PRINCIPAL (avec logo + menu langue)
  // Utilisé dans le Scaffold de MyWidget
  static AppBar mainAppBar(BuildContext context, {
    String? dynamicTitle,
  }) {
    final currentLang = Localizations.localeOf(context).languageCode;

    return AppBar(
      centerTitle: true,
      actions: [_buildLanguageMenu(context, currentLang)],
    );
  }
  // APPBAR PRINCIPAL (avec logo + menu langue)

  // appBar bluetooth en mode variable
  static AppBar bluetooth(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final currentLang = Localizations.localeOf(context).languageCode;
    return AppBar(
      centerTitle: true,
      backgroundColor: const Color(0xFF2196F3),
      leading: Image.asset(
        'assets/images/textposcontrolapp.png',
        height: 35,
        width: 35,
      ),
      title: Text(
        t.bluetooth,
        style: TextStyle(color: const Color(0xffffffff), fontSize: 18),
      ),
      actions: [_buildLanguageMenu(context, currentLang)],
    );
  }

  // appBar de control Moteur en mode variable
  static AppBar motorControl(
    BuildContext context, {
    required bool isConnected,
    required String deviceName,
  }) {
    final t = AppLocalizations.of(context)!;
    final currentLang = Localizations.localeOf(context).languageCode;
    return AppBar(
      centerTitle: true,
      leading: Image.asset(
        'assets/images/textposcontrolapp.png',
        height: 35,
        width: 35,
      ),
      backgroundColor: const Color(0xff2196f3),
      title: Text(
        isConnected ? '$deviceName ${t.connected}' : t.connectionError,
        style: TextStyle(
          color: isConnected ? Color(0xffffffff) : const Color(0xffff0000),
          fontSize: 18,
        ),
      ),
      actions: [_buildLanguageMenu(context, currentLang)],
    );
  }

  // appBar Liste en mode variable
  static AppBar listePage(BuildContext context, {
    List<Widget>? actions,
  }) {
    final t = AppLocalizations.of(context)!;
    final currentLang = Localizations.localeOf(context).languageCode;
    return AppBar(
      centerTitle: true,
      leading: Image.asset(
        'assets/images/textposcontrolapp.png',
        height: 35,
        width: 35,
      ),
      backgroundColor: const Color(0xff2196f3),
      title: Text(
        t.filesTPC,
        style: const TextStyle(color: Color(0xffffffff), fontSize: 18),
      ),
      actions: [
      ...?actions,                    // ✅ actions de la page
      _buildLanguageMenu(context, currentLang),    // ✅ menu langue toujours présent
    ],
    );
  }

  // appBar d'apropos en mode variable
  static AppBar apropos(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final currentLang = Localizations.localeOf(context).languageCode;
    return AppBar(
      centerTitle: true,
      leading: Image.asset(
        'assets/images/textposcontrolapp.png',
        height: 35,
        width: 35,
      ),
      backgroundColor: const Color(0xff2196f3),
      title: Text(
        t.about,
        style: TextStyle(color: Color(0xffffffff), fontSize: 18),
      ),
      actions: [_buildLanguageMenu(context, currentLang)],
    );
  }

  // Menu de langue (privé)
  static Widget _buildLanguageMenu(
    BuildContext context,
    String currentLang,) {
    final t = AppLocalizations.of(context)!;
    return PopupMenuButton<Locale>(
      icon: const Icon(Icons.language_sharp, color: Color(0xffffffff),),
      tooltip: t.changeLangue,
      onSelected: (locale) {
        onChangeLanguage?.call(locale);
      },
      itemBuilder: (context) => [
        _langItem(const Locale('mg'), '\u{1F1F2}\u{1F1EC} ', 'Malagasy', currentLang),
        _langItem(const Locale('en'), '\u{1F1EC}\u{1F1E7} ', 'English', currentLang),
        _langItem(const Locale('fr'), '\u{1F1EB}\u{1F1F7} ', 'Français', currentLang),
        _langItem(const Locale('de'), '\u{1F1E9}\u{1F1EA}  ', 'Deutsch', currentLang),
      ],
    );
  }

  static PopupMenuItem<Locale> _langItem (
    Locale locale, // appel Locale et 
    String flag, // appel \u{1F1F2}\u{1F1EC}, etc
    String label, // appel Malagasy, etc..
    String currentLang // appel currentLang
  ) {
    return PopupMenuItem(
      value: locale,
      child: Row(
        children: [
          Text(flag),
          Text(label),
          if(currentLang == locale.languageCode)
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(Icons.check, size: 18, color: Colors.green),
          ),
        ]
      )
    );
  }
}