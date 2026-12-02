import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_mg.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('fr'),
    Locale('mg'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'TextPosControl'**
  String get appTitle;

  /// No description provided for @bluetooth.
  ///
  /// In fr, this message translates to:
  /// **'Bluetooth'**
  String get bluetooth;

  /// No description provided for @connect.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get connect;

  /// No description provided for @control.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle'**
  String get control;

  /// No description provided for @list.
  ///
  /// In fr, this message translates to:
  /// **'Liste'**
  String get list;

  /// No description provided for @about.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get about;

  /// No description provided for @up.
  ///
  /// In fr, this message translates to:
  /// **'Monter'**
  String get up;

  /// No description provided for @down.
  ///
  /// In fr, this message translates to:
  /// **'Descendre'**
  String get down;

  /// No description provided for @left.
  ///
  /// In fr, this message translates to:
  /// **'Gauche'**
  String get left;

  /// No description provided for @right.
  ///
  /// In fr, this message translates to:
  /// **'Droite'**
  String get right;

  /// No description provided for @typeTissu.
  ///
  /// In fr, this message translates to:
  /// **'Type de Tissu'**
  String get typeTissu;

  /// No description provided for @nombrePliages.
  ///
  /// In fr, this message translates to:
  /// **'Nombre Pliages'**
  String get nombrePliages;

  /// No description provided for @positionX.
  ///
  /// In fr, this message translates to:
  /// **'Position X'**
  String get positionX;

  /// No description provided for @positionY.
  ///
  /// In fr, this message translates to:
  /// **'Position Y'**
  String get positionY;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @fix.
  ///
  /// In fr, this message translates to:
  /// **'Fixer'**
  String get fix;

  /// No description provided for @unfix.
  ///
  /// In fr, this message translates to:
  /// **'Défixer'**
  String get unfix;

  /// No description provided for @speed.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse'**
  String get speed;

  /// No description provided for @backToZero.
  ///
  /// In fr, this message translates to:
  /// **'Retour 0'**
  String get backToZero;

  /// No description provided for @update.
  ///
  /// In fr, this message translates to:
  /// **'Mis à jour'**
  String get update;

  /// No description provided for @disconnect.
  ///
  /// In fr, this message translates to:
  /// **'Déconnecter'**
  String get disconnect;

  /// No description provided for @connected.
  ///
  /// In fr, this message translates to:
  /// **'est activé'**
  String get connected;

  /// No description provided for @connectionError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur de connexion'**
  String get connectionError;

  /// No description provided for @connectionInProgress.
  ///
  /// In fr, this message translates to:
  /// **'Connexion en cours...'**
  String get connectionInProgress;

  /// No description provided for @connectionFailed.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la connexion au HC-06'**
  String get connectionFailed;

  /// No description provided for @motorStopped.
  ///
  /// In fr, this message translates to:
  /// **'Arrêté'**
  String get motorStopped;

  /// No description provided for @motorStoppedConnected.
  ///
  /// In fr, this message translates to:
  /// **'Connecté - Moteur arrêté'**
  String get motorStoppedConnected;

  /// No description provided for @goingUp.
  ///
  /// In fr, this message translates to:
  /// **'Montée'**
  String get goingUp;

  /// No description provided for @goingDown.
  ///
  /// In fr, this message translates to:
  /// **'Descente'**
  String get goingDown;

  /// No description provided for @goingRight.
  ///
  /// In fr, this message translates to:
  /// **'Droite'**
  String get goingRight;

  /// No description provided for @goingLeft.
  ///
  /// In fr, this message translates to:
  /// **'Gauche'**
  String get goingLeft;

  /// No description provided for @bluetoothNotConnected.
  ///
  /// In fr, this message translates to:
  /// **'Bluetooth non connecté'**
  String get bluetoothNotConnected;

  /// No description provided for @positionReached.
  ///
  /// In fr, this message translates to:
  /// **'Position déjà atteinte'**
  String get positionReached;

  /// No description provided for @positionAlreadyZero.
  ///
  /// In fr, this message translates to:
  /// **'Position déjà 0'**
  String get positionAlreadyZero;

  /// No description provided for @returningToZero.
  ///
  /// In fr, this message translates to:
  /// **'Retour vers 0...'**
  String get returningToZero;

  /// No description provided for @returnToZeroDone.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la position 0 terminé.'**
  String get returnToZeroDone;

  /// No description provided for @positionZero.
  ///
  /// In fr, this message translates to:
  /// **'Position 0'**
  String get positionZero;

  /// No description provided for @positionFixed.
  ///
  /// In fr, this message translates to:
  /// **'Position fixée'**
  String get positionFixed;

  /// No description provided for @positionUnfixed.
  ///
  /// In fr, this message translates to:
  /// **'Position défixée'**
  String get positionUnfixed;

  /// No description provided for @chooseSpeed.
  ///
  /// In fr, this message translates to:
  /// **'Choisir la vitesse'**
  String get chooseSpeed;

  /// No description provided for @filesTPC.
  ///
  /// In fr, this message translates to:
  /// **'Fichiers TPC'**
  String get filesTPC;

  /// No description provided for @searchFile.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un fichier...'**
  String get searchFile;

  /// No description provided for @noFilesFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun fichier TPC'**
  String get noFilesFound;

  /// No description provided for @noDeviceFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil trouvé'**
  String get noDeviceFound;

  /// No description provided for @scan.
  ///
  /// In fr, this message translates to:
  /// **'Scanner'**
  String get scan;

  /// No description provided for @scanHint.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur \"Scanner\" pour chercher\nHC-05 ou HC-06'**
  String get scanHint;

  /// No description provided for @refresh.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get refresh;

  /// No description provided for @searching.
  ///
  /// In fr, this message translates to:
  /// **'Recherche...'**
  String get searching;

  /// No description provided for @motorBluetooth.
  ///
  /// In fr, this message translates to:
  /// **'Bluetooth Moteur'**
  String get motorBluetooth;

  /// No description provided for @notCompatible.
  ///
  /// In fr, this message translates to:
  /// **'Appareil non compatible moteur'**
  String get notCompatible;

  /// No description provided for @bluetoothDevice.
  ///
  /// In fr, this message translates to:
  /// **'Appareil Bluetooth'**
  String get bluetoothDevice;

  /// No description provided for @fileSaved.
  ///
  /// In fr, this message translates to:
  /// **'Fichier enregistré avec succès'**
  String get fileSaved;

  /// No description provided for @fileUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Fichier mis à jour avec succès'**
  String get fileUpdated;

  /// No description provided for @updateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la mise à jour'**
  String get updateFailed;

  /// No description provided for @fillAllFields.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez remplir tous les champs'**
  String get fillAllFields;

  /// No description provided for @noReusedFile.
  ///
  /// In fr, this message translates to:
  /// **'Aucun fichier réutilisé à mettre à jour'**
  String get noReusedFile;

  /// No description provided for @reuse.
  ///
  /// In fr, this message translates to:
  /// **'Réutiliser'**
  String get reuse;

  /// No description provided for @delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get delete;

  /// No description provided for @fileLocation.
  ///
  /// In fr, this message translates to:
  /// **'Emplacement du fichier'**
  String get fileLocation;

  /// No description provided for @fileDetails.
  ///
  /// In fr, this message translates to:
  /// **'Détails du fichier'**
  String get fileDetails;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @replace.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer'**
  String get replace;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @saveFile.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le fichier'**
  String get saveFile;

  /// No description provided for @saveInApp.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous enregistrer dans le dossier de l\'application ?'**
  String get saveInApp;

  /// No description provided for @custom.
  ///
  /// In fr, this message translates to:
  /// **'Personnalisé'**
  String get custom;

  /// No description provided for @yes.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get no;

  /// No description provided for @error.
  ///
  /// In fr, this message translates to:
  /// **'Erreur'**
  String get error;

  /// No description provided for @enableBluetooth.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez activer le Bluetooth'**
  String get enableBluetooth;

  /// No description provided for @locationPermissionRequired.
  ///
  /// In fr, this message translates to:
  /// **'Permission de localisation requise'**
  String get locationPermissionRequired;

  /// No description provided for @noBluetoothDeviceFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil Bluetooth trouvé'**
  String get noBluetoothDeviceFound;

  /// No description provided for @fileImported.
  ///
  /// In fr, this message translates to:
  /// **'Fichier importé avec succès'**
  String get fileImported;

  /// No description provided for @fileDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Fichier supprimé'**
  String get fileDeleted;

  /// No description provided for @fileInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Fichier invalide ou corrompu'**
  String get fileInvalid;

  /// No description provided for @fileExists.
  ///
  /// In fr, this message translates to:
  /// **'Fichier existant'**
  String get fileExists;

  /// No description provided for @fileExistsMessage.
  ///
  /// In fr, this message translates to:
  /// **'Un fichier existe déjà. Voulez-vous le remplacer ?'**
  String get fileExistsMessage;

  /// No description provided for @loadingError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur de chargement'**
  String get loadingError;

  /// No description provided for @importError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur d\'import'**
  String get importError;

  /// No description provided for @changeLangue.
  ///
  /// In fr, this message translates to:
  /// **'Changer la langue'**
  String get changeLangue;

  /// No description provided for @resetSave.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde annulée'**
  String get resetSave;

  /// No description provided for @errorWrite.
  ///
  /// In fr, this message translates to:
  /// **'Écriture impossible'**
  String get errorWrite;

  /// No description provided for @auto.
  ///
  /// In fr, this message translates to:
  /// **'Auto'**
  String get auto;

  /// No description provided for @ajanona.
  ///
  /// In fr, this message translates to:
  /// **'Arrêté'**
  String get ajanona;

  /// No description provided for @encours.
  ///
  /// In fr, this message translates to:
  /// **'En cours...'**
  String get encours;

  /// No description provided for @position.
  ///
  /// In fr, this message translates to:
  /// **'Position'**
  String get position;

  /// No description provided for @deja.
  ///
  /// In fr, this message translates to:
  /// **'déjà'**
  String get deja;

  /// No description provided for @atteinte.
  ///
  /// In fr, this message translates to:
  /// **'atteinte'**
  String get atteinte;

  /// No description provided for @connectemoteurarrete.
  ///
  /// In fr, this message translates to:
  /// **'Connecté - Moteur arrêté'**
  String get connectemoteurarrete;

  /// No description provided for @angleMinus.
  ///
  /// In fr, this message translates to:
  /// **'ANGLE -'**
  String get angleMinus;

  /// No description provided for @anglePlus.
  ///
  /// In fr, this message translates to:
  /// **'ANGLE +'**
  String get anglePlus;

  /// No description provided for @appName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l\'application'**
  String get appName;

  /// No description provided for @version.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @compatibility.
  ///
  /// In fr, this message translates to:
  /// **'Compatibilité'**
  String get compatibility;

  /// No description provided for @communication.
  ///
  /// In fr, this message translates to:
  /// **'Communication'**
  String get communication;

  /// No description provided for @usage.
  ///
  /// In fr, this message translates to:
  /// **'Utilisation'**
  String get usage;

  /// No description provided for @license.
  ///
  /// In fr, this message translates to:
  /// **'Licence'**
  String get license;

  /// No description provided for @copyright.
  ///
  /// In fr, this message translates to:
  /// **'Copyright'**
  String get copyright;

  /// No description provided for @contact.
  ///
  /// In fr, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @usageValue.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle moteur via Bluetooth'**
  String get usageValue;

  /// No description provided for @licenseValue.
  ///
  /// In fr, this message translates to:
  /// **'Usage privé'**
  String get licenseValue;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'fr', 'mg'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'mg':
      return AppLocalizationsMg();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
