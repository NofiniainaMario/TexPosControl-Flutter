import 'package:TexPosControl/l10n/app_localizations.dart';
import 'package:TexPosControl/widgets/app_bars.dart';
import 'package:flutter/material.dart';

class Apropos extends StatefulWidget {
  const Apropos({super.key});

  @override
  State<Apropos> createState() => AproposState();
}

class AproposState extends State<Apropos> {
  @override
  Widget build(BuildContext context) {

    final t = AppLocalizations.of(context)!;
    final List<Map<String, String>> apropos = [
      // --- Identité de l'app ---
      {'titre': t.appName , 'valeur': 'TexPosControl'},
      {'titre': t.version, 'valeur': '1.0.0+1'},

      // --- Technique ---
      {'titre': t.compatibility, 'valeur': 'Android 8.0+'},
      {'titre': t.communication, 'valeur': 'Bluetooth'},

      // --- Fonction ---
      {'titre': t.usage, 'valeur': t.usageValue},

      // --- Légal ---
      {'titre': t.license, 'valeur': t.licenseValue},
      {'titre': t.copyright, 'valeur': '© 2026 Nofiniaina Mario'},
      {'titre': t.contact, 'valeur': 'nofiniainamario@gmail.com'},
    ];

    return Scaffold(
      appBar: AppBars.apropos(context), // Appeler la variable d'apropos
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: apropos.length,
              itemBuilder: (context, index) {
                final item = apropos[index];
                return ListTile(
                  title: Text(
                    item['titre']!,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xff000000),
                    ),
                  ),
                  subtitle: SelectableText(
                    item['valeur']!,
                    style: const TextStyle(color: Color(0xff616161)),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
