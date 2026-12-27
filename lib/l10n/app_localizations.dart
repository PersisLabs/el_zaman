import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('id')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Persis Times'**
  String get appTitle;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @prayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer Times'**
  String get prayerTimes;

  /// No description provided for @qibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get qibla;

  /// No description provided for @qiblaDirection.
  ///
  /// In en, this message translates to:
  /// **'Qibla Direction'**
  String get qiblaDirection;

  /// No description provided for @eclipse.
  ///
  /// In en, this message translates to:
  /// **'Eclipse'**
  String get eclipse;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Almanac'**
  String get calendar;

  /// No description provided for @ephemeris.
  ///
  /// In en, this message translates to:
  /// **'Ephemeris'**
  String get ephemeris;

  /// No description provided for @others.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get others;

  /// No description provided for @subuh.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get subuh;

  /// No description provided for @syuruq.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get syuruq;

  /// No description provided for @duha.
  ///
  /// In en, this message translates to:
  /// **'Dhuha'**
  String get duha;

  /// No description provided for @zuhur.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get zuhur;

  /// No description provided for @asar.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get asar;

  /// No description provided for @magrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get magrib;

  /// No description provided for @isya.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get isya;

  /// No description provided for @akhirIsya.
  ///
  /// In en, this message translates to:
  /// **'End of Isha'**
  String get akhirIsya;

  /// No description provided for @subuhAngle.
  ///
  /// In en, this message translates to:
  /// **'Fajr Angle (°)'**
  String get subuhAngle;

  /// No description provided for @isyaAngle.
  ///
  /// In en, this message translates to:
  /// **'Isha Angle (°)'**
  String get isyaAngle;

  /// No description provided for @angleRange.
  ///
  /// In en, this message translates to:
  /// **'Range: -30.0° to 0.0° (negative = below horizon)'**
  String get angleRange;

  /// No description provided for @ihtiyathSettings.
  ///
  /// In en, this message translates to:
  /// **'Prayer Time Ihtiyath'**
  String get ihtiyathSettings;

  /// No description provided for @countdown.
  ///
  /// In en, this message translates to:
  /// **'Approaching {name} time'**
  String countdown(String name);

  /// No description provided for @monday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// No description provided for @tuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// No description provided for @wednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// No description provided for @thursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// No description provided for @friday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// No description provided for @sunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// No description provided for @mon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get mon;

  /// No description provided for @tue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get tue;

  /// No description provided for @wed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get wed;

  /// No description provided for @thu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get thu;

  /// No description provided for @fri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get fri;

  /// No description provided for @sat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get sat;

  /// No description provided for @sun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get sun;

  /// No description provided for @january.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get january;

  /// No description provided for @february.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get february;

  /// No description provided for @march.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get march;

  /// No description provided for @april.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get april;

  /// No description provided for @may.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get may;

  /// No description provided for @june.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get june;

  /// No description provided for @july.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get july;

  /// No description provided for @august.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get august;

  /// No description provided for @september.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get september;

  /// No description provided for @october.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get october;

  /// No description provided for @november.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get november;

  /// No description provided for @december.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get december;

  /// No description provided for @muharram.
  ///
  /// In en, this message translates to:
  /// **'Muharram'**
  String get muharram;

  /// No description provided for @safar.
  ///
  /// In en, this message translates to:
  /// **'Safar'**
  String get safar;

  /// No description provided for @rabiulAwal.
  ///
  /// In en, this message translates to:
  /// **'Rabi\' al-Awwal'**
  String get rabiulAwal;

  /// No description provided for @rabiulAkhir.
  ///
  /// In en, this message translates to:
  /// **'Rabi\' al-Thani'**
  String get rabiulAkhir;

  /// No description provided for @jumadilAwal.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Awwal'**
  String get jumadilAwal;

  /// No description provided for @jumadilAkhir.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Thani'**
  String get jumadilAkhir;

  /// No description provided for @rajab.
  ///
  /// In en, this message translates to:
  /// **'Rajab'**
  String get rajab;

  /// No description provided for @syaaban.
  ///
  /// In en, this message translates to:
  /// **'Sha\'ban'**
  String get syaaban;

  /// No description provided for @ramadhan.
  ///
  /// In en, this message translates to:
  /// **'Ramadan'**
  String get ramadhan;

  /// No description provided for @syawwal.
  ///
  /// In en, this message translates to:
  /// **'Shawwal'**
  String get syawwal;

  /// No description provided for @dzulqaidah.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Qi\'dah'**
  String get dzulqaidah;

  /// No description provided for @dzulhijjah.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Hijjah'**
  String get dzulhijjah;

  /// No description provided for @hijriYearSuffix.
  ///
  /// In en, this message translates to:
  /// **'AH'**
  String get hijriYearSuffix;

  /// No description provided for @yearAbbrev.
  ///
  /// In en, this message translates to:
  /// **'CE'**
  String get yearAbbrev;

  /// No description provided for @locationSettings.
  ///
  /// In en, this message translates to:
  /// **'Location Settings'**
  String get locationSettings;

  /// No description provided for @useAutoLocation.
  ///
  /// In en, this message translates to:
  /// **'Use Auto Location'**
  String get useAutoLocation;

  /// No description provided for @useListLocation.
  ///
  /// In en, this message translates to:
  /// **'Use Location List'**
  String get useListLocation;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save Settings'**
  String get save;

  /// No description provided for @savedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get savedSuccessfully;

  /// No description provided for @locationUpdated.
  ///
  /// In en, this message translates to:
  /// **'Location updated'**
  String get locationUpdated;

  /// No description provided for @locationChanged.
  ///
  /// In en, this message translates to:
  /// **'Location changed'**
  String get locationChanged;

  /// No description provided for @mapInstruction.
  ///
  /// In en, this message translates to:
  /// **'💡 Pinch to zoom, tap/drag to change location'**
  String get mapInstruction;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About Application'**
  String get aboutApp;

  /// No description provided for @accuracySettings.
  ///
  /// In en, this message translates to:
  /// **'Calculation Accuracy'**
  String get accuracySettings;

  /// No description provided for @accuracyMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium Accuracy'**
  String get accuracyMedium;

  /// No description provided for @accuracyHigh.
  ///
  /// In en, this message translates to:
  /// **'High Accuracy'**
  String get accuracyHigh;

  /// No description provided for @languageSettings.
  ///
  /// In en, this message translates to:
  /// **'Language Settings'**
  String get languageSettings;

  /// No description provided for @indonesian.
  ///
  /// In en, this message translates to:
  /// **'Indonesian'**
  String get indonesian;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @prayerMethodSettings.
  ///
  /// In en, this message translates to:
  /// **'Fajr & Isha Calculation Method'**
  String get prayerMethodSettings;

  /// No description provided for @elevationCorrection.
  ///
  /// In en, this message translates to:
  /// **'Elevation Correction'**
  String get elevationCorrection;

  /// No description provided for @dst.
  ///
  /// In en, this message translates to:
  /// **'Daylight Saving Time (DST)'**
  String get dst;

  /// No description provided for @notification.
  ///
  /// In en, this message translates to:
  /// **'Prayer Notification'**
  String get notification;

  /// No description provided for @calendarSettings.
  ///
  /// In en, this message translates to:
  /// **'Hijri Calendar Settings'**
  String get calendarSettings;

  /// No description provided for @qiblaSettings.
  ///
  /// In en, this message translates to:
  /// **'Qibla Direction Settings'**
  String get qiblaSettings;

  /// No description provided for @todayInfo.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Information'**
  String get todayInfo;

  /// No description provided for @qiblaShadow1.
  ///
  /// In en, this message translates to:
  /// **'Qibla Shadow 1'**
  String get qiblaShadow1;

  /// No description provided for @qiblaShadow2.
  ///
  /// In en, this message translates to:
  /// **'Qibla Shadow 2'**
  String get qiblaShadow2;

  /// No description provided for @hijriDate.
  ///
  /// In en, this message translates to:
  /// **'Hijri Date'**
  String get hijriDate;

  /// No description provided for @waitingLocation.
  ///
  /// In en, this message translates to:
  /// **'Waiting for location...'**
  String get waitingLocation;

  /// No description provided for @gettingGPS.
  ///
  /// In en, this message translates to:
  /// **'Getting GPS location...'**
  String get gettingGPS;

  /// No description provided for @cityNotFound.
  ///
  /// In en, this message translates to:
  /// **'City not found'**
  String get cityNotFound;

  /// No description provided for @searchCity.
  ///
  /// In en, this message translates to:
  /// **'Search city...'**
  String get searchCity;

  /// No description provided for @selectCity.
  ///
  /// In en, this message translates to:
  /// **'Select City'**
  String get selectCity;

  /// No description provided for @searchLocation.
  ///
  /// In en, this message translates to:
  /// **'Search location (city, place, address)'**
  String get searchLocation;

  /// No description provided for @stopAdzan.
  ///
  /// In en, this message translates to:
  /// **'Stop Adzan'**
  String get stopAdzan;

  /// No description provided for @calculate.
  ///
  /// In en, this message translates to:
  /// **'Calculate'**
  String get calculate;

  /// No description provided for @calculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating...'**
  String get calculating;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @mdpl.
  ///
  /// In en, this message translates to:
  /// **'masl'**
  String get mdpl;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @elevation.
  ///
  /// In en, this message translates to:
  /// **'Elevation'**
  String get elevation;

  /// No description provided for @timezone.
  ///
  /// In en, this message translates to:
  /// **'Time Zone'**
  String get timezone;

  /// No description provided for @irMabims.
  ///
  /// In en, this message translates to:
  /// **'IR MABIMS/PERSIS'**
  String get irMabims;

  /// No description provided for @irTurki.
  ///
  /// In en, this message translates to:
  /// **'IR Turkey/KHGT'**
  String get irTurki;

  /// No description provided for @wujudulHilal.
  ///
  /// In en, this message translates to:
  /// **'Wujudul Hilal'**
  String get wujudulHilal;

  /// No description provided for @ummulQura.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura Saudi'**
  String get ummulQura;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'PERSIS TIMES is an Islamic astronomy application developed by the Hisab and Rukyat Council of PP Persatuan Islam to provide accurate, modern, and user-friendly hisab-rukyat information and services to the public.\nThe app is designed to deliver a comprehensive range of Islamic astronomy information within a single integrated platform, with a focus on calculation accuracy and ease of use. PERSIS TIMES combines reliable astronomical calculation methods with a simple and informative interface.'**
  String get aboutDescription;

  /// No description provided for @mainFeatures.
  ///
  /// In en, this message translates to:
  /// **'MAIN FEATURES'**
  String get mainFeatures;

  /// No description provided for @hijriCalendar.
  ///
  /// In en, this message translates to:
  /// **'Hijri Almanac'**
  String get hijriCalendar;

  /// No description provided for @lunarSolarEclipse.
  ///
  /// In en, this message translates to:
  /// **'Lunar & Solar Eclipse'**
  String get lunarSolarEclipse;

  /// No description provided for @programmer.
  ///
  /// In en, this message translates to:
  /// **'PROGRAMMER'**
  String get programmer;

  /// No description provided for @leadDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Lead Developer & System Architect'**
  String get leadDeveloper;

  /// No description provided for @donation.
  ///
  /// In en, this message translates to:
  /// **'SUPPORT DEVELOPMENT'**
  String get donation;

  /// No description provided for @donationDescription.
  ///
  /// In en, this message translates to:
  /// **'Support the development of this application through donations to the following accounts:'**
  String get donationDescription;

  /// No description provided for @onBehalfOf.
  ///
  /// In en, this message translates to:
  /// **'a.n. Utsman'**
  String get onBehalfOf;

  /// No description provided for @copyright.
  ///
  /// In en, this message translates to:
  /// **'©2026 Persis Times'**
  String get copyright;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return AppLocalizationsAr();
    case 'en': return AppLocalizationsEn();
    case 'id': return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
