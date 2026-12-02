import 'package:TexPosControl/apropos/apropos_apk.dart';
import 'package:TexPosControl/liste_page_data/list_page.dart';
import 'package:TexPosControl/security/tpc_file_service.dart';
import 'package:flutter/material.dart';
import 'package:TexPosControl/bluetooth/motor_control_page.dart';
import 'package:TexPosControl/models/bluetooth_device.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'bluetooth/bluetooth_page.dart';
import 'bluetooth/bluetooth_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:TexPosControl/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:TexPosControl/widgets/app_bars.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  runApp(const MyApp());
}

class MgMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const MgMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'mg';

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    // Mampiasa fr ho an'ny Material
    return GlobalMaterialLocalizations.delegate.load(const Locale('fr'));
  }

  @override
  bool shouldReload(
    covariant LocalizationsDelegate<MaterialLocalizations> old,
  ) => false;
}

// ✅ Notifier global pour la locale
final ValueNotifier<Locale> localeNotifier = ValueNotifier(const Locale('fr'));

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ Rebuild du MaterialApp quand la locale change
    return ValueListenableBuilder<Locale>(
      valueListenable: localeNotifier,
      builder: (context, locale, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,

          // ✅ Configuration multilingue
          localizationsDelegates: const [
            AppLocalizations.delegate,
            MgMaterialLocalizationsDelegate(), // <-- alohan'ny Global
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('fr'),
            Locale('mg'),
            Locale('en'),
            Locale('de'),
          ],

          // ✅ Locale dynamique
          locale: locale,

          // ✅ Raha 'mg' ny fiteny, dia hampiasa 'fr' ny Material
          localeResolutionCallback: (locale, supportedLocales) {
            if (locale == null) return const Locale('fr');
            return locale;
          },

          // ✅ Manery ny Material hampiasa fiteny tohanana
          localeListResolutionCallback: (locales, supportedLocales) {
            if (locales == null || locales.isEmpty) return const Locale('fr');

            for (final locale in locales) {
              if (locale.languageCode == 'mg') {
                return const Locale('mg');
              }
              if (supportedLocales.contains(locale)) {
                return locale;
              }
            }
            return const Locale('fr');
          },

          home: const MyWidget(),
        );
      },
    );
  }
}

class MyWidget extends StatefulWidget {
  const MyWidget({super.key});

  @override
  State<MyWidget> createState() => _MyWidgetState();
}
class _MyWidgetState extends State<MyWidget> {
  final BluetoothService _bluetoothService = BluetoothService();

  bool isConnected = false;
  BluetoothDevice? connectedDevice;
  TPCFile? _reusedFile;
  int _id = 0;

  static const String _localeKey = 'selected_locale';

  @override
  void initState() {
    super.initState();
    AppBars.onChangeLanguage = _changeLocalLanguage;
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final String? langCode = prefs.getString(_localeKey);
    if (langCode != null && mounted) {
      localeNotifier.value = Locale(langCode);
    }
  }

  Future<void> _saveLocale(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, locale.languageCode);
  }

  void _changeLocalLanguage(Locale locale) {
    localeNotifier.value = locale;
    _saveLocale(locale);
  }

  final GlobalKey<MotorControlPageState> _motorControlKey =
      GlobalKey<MotorControlPageState>();

  List<BottomNavigationBarItem> _item(AppLocalizations t) {
    return [
      BottomNavigationBarItem(
        icon: Icon(isConnected ? Icons.settings_remote : Icons.link),
        label: isConnected ? t.control : t.connect,
      ),
      BottomNavigationBarItem(icon: const Icon(Icons.list), label: t.list),
      BottomNavigationBarItem(icon: const Icon(Icons.info), label: t.about),
    ];
  }

  // ✅ Widget ho an'ny page 0 (Bluetooth na MotorControl)
  Widget _buildMotorPage() {
    if (isConnected && connectedDevice != null) {
      return MotorControlPage(
        key: _motorControlKey,
        device: connectedDevice!,
        bluetoothService: _bluetoothService,
        reusedFile: _reusedFile,
        onDisconnected: () {
          if (!mounted) return;
          setState(() {
            isConnected = false;
            connectedDevice = null;
            _reusedFile = null;
          });
        },
      );
    }

    return BluetoothPage(
      reusedFile: _reusedFile,
      onConnected: (BluetoothDevice device, TPCFile? reusedFile) {
        if (!mounted) return;
        setState(() {
          connectedDevice = device;
          isConnected = true;
          _reusedFile = reusedFile;
        });
      },
    );
  }

  // ✅ Widget ho an'ny page 1 (Liste)
  Widget _buildListPage() {
    return TPCListPage(
      onReuse: (TPCFile file) {
        if (!mounted) return;
        setState(() {
          _reusedFile = file;
          _id = 0;
        });
      },
    );
  }

  // ✅ Widget ho an'ny page 2 (About)
  Widget _buildAboutPage(AppLocalizations t) {
    return Apropos();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      // ✅ ZAVA-DEHIBE: IndexedStack mitazona ny State rehetra
      // Tsy very ny MotorControlPage rehefa mifindra page
      body: IndexedStack(
        index: _id,
        children: [
          _buildMotorPage(),
          _buildListPage(),
          _buildAboutPage(t),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: _item(t),
        currentIndex: _id,
        selectedItemColor: const Color(0xFF2196F3),
        unselectedItemColor: const Color(0xff000000),
        onTap: (int item) {
          setState(() {
            _id = item;
          });
        },
      ),
    );
  }

  @override
  void dispose() {
    _bluetoothService.dispose();
    super.dispose();
  }
}