// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Persis Times';

  @override
  String get home => 'Home';

  @override
  String get settings => 'Settings';

  @override
  String get prayerTimes => 'Prayer Times';

  @override
  String get qibla => 'Qibla';

  @override
  String get qiblaDirection => 'Qibla Direction';

  @override
  String get eclipse => 'Eclipse';

  @override
  String get calendar => 'Almanac';

  @override
  String get ephemeris => 'Ephemeris';

  @override
  String get others => 'Others';

  @override
  String get subuh => 'Fajr';

  @override
  String get syuruq => 'Sunrise';

  @override
  String get duha => 'Dhuha';

  @override
  String get zuhur => 'Dhuhr';

  @override
  String get asar => 'Asr';

  @override
  String get magrib => 'Maghrib';

  @override
  String get isya => 'Isha';

  @override
  String get akhirIsya => 'End of Isha';

  @override
  String get subuhAngle => 'Fajr Angle (°)';

  @override
  String get isyaAngle => 'Isha Angle (°)';

  @override
  String get angleRange => 'Range: -30.0° to 0.0° (negative = below horizon)';

  @override
  String get ihtiyathSettings => 'Prayer Time Ihtiyath';

  @override
  String countdown(String name) {
    return 'Approaching $name time';
  }

  @override
  String get monday => 'Monday';

  @override
  String get tuesday => 'Tuesday';

  @override
  String get wednesday => 'Wednesday';

  @override
  String get thursday => 'Thursday';

  @override
  String get friday => 'Friday';

  @override
  String get saturday => 'Saturday';

  @override
  String get sunday => 'Sunday';

  @override
  String get mon => 'Mon';

  @override
  String get tue => 'Tue';

  @override
  String get wed => 'Wed';

  @override
  String get thu => 'Thu';

  @override
  String get fri => 'Fri';

  @override
  String get sat => 'Sat';

  @override
  String get sun => 'Sun';

  @override
  String get january => 'January';

  @override
  String get february => 'February';

  @override
  String get march => 'March';

  @override
  String get april => 'April';

  @override
  String get may => 'May';

  @override
  String get june => 'June';

  @override
  String get july => 'July';

  @override
  String get august => 'August';

  @override
  String get september => 'September';

  @override
  String get october => 'October';

  @override
  String get november => 'November';

  @override
  String get december => 'December';

  @override
  String get muharram => 'Muharram';

  @override
  String get safar => 'Safar';

  @override
  String get rabiulAwal => 'Rabi\' al-Awwal';

  @override
  String get rabiulAkhir => 'Rabi\' al-Thani';

  @override
  String get jumadilAwal => 'Jumada al-Awwal';

  @override
  String get jumadilAkhir => 'Jumada al-Thani';

  @override
  String get rajab => 'Rajab';

  @override
  String get syaaban => 'Sha\'ban';

  @override
  String get ramadhan => 'Ramadan';

  @override
  String get syawwal => 'Shawwal';

  @override
  String get dzulqaidah => 'Dhu al-Qi\'dah';

  @override
  String get dzulhijjah => 'Dhu al-Hijjah';

  @override
  String get hijriYearSuffix => 'AH';

  @override
  String get yearAbbrev => 'CE';

  @override
  String get locationSettings => 'Location Settings';

  @override
  String get useAutoLocation => 'Use Auto Location';

  @override
  String get useListLocation => 'Use Location List';

  @override
  String get save => 'Save Settings';

  @override
  String get savedSuccessfully => 'Settings saved successfully';

  @override
  String get locationUpdated => 'Location updated';

  @override
  String get locationChanged => 'Location changed';

  @override
  String get mapInstruction => '💡 Pinch to zoom, tap/drag to change location';

  @override
  String get aboutApp => 'About Application';

  @override
  String get accuracySettings => 'Calculation Accuracy';

  @override
  String get accuracyMedium => 'Medium Accuracy';

  @override
  String get accuracyHigh => 'High Accuracy';

  @override
  String get languageSettings => 'Language Settings';

  @override
  String get indonesian => 'Indonesian';

  @override
  String get arabic => 'Arabic';

  @override
  String get english => 'English';

  @override
  String get prayerMethodSettings => 'Fajr & Isha Calculation Method';

  @override
  String get elevationCorrection => 'Elevation Correction';

  @override
  String get dst => 'Daylight Saving Time (DST)';

  @override
  String get notification => 'Prayer Notification';

  @override
  String get calendarSettings => 'Hijri Calendar Settings';

  @override
  String get qiblaSettings => 'Qibla Direction Settings';

  @override
  String get todayInfo => 'Today\'s Information';

  @override
  String get qiblaShadow1 => 'Qibla Shadow 1';

  @override
  String get qiblaShadow2 => 'Qibla Shadow 2';

  @override
  String get hijriDate => 'Hijri Date';

  @override
  String get waitingLocation => 'Waiting for location...';

  @override
  String get gettingGPS => 'Getting GPS location...';

  @override
  String get cityNotFound => 'City not found';

  @override
  String get searchCity => 'Search city...';

  @override
  String get selectCity => 'Select City';

  @override
  String get searchLocation => 'Search location (city, place, address)';

  @override
  String get stopAdzan => 'Stop Adzan';

  @override
  String get calculate => 'Calculate';

  @override
  String get calculating => 'Calculating...';

  @override
  String get close => 'Close';

  @override
  String get mdpl => 'masl';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get elevation => 'Elevation';

  @override
  String get timezone => 'Time Zone';

  @override
  String get irMabims => 'IR MABIMS/PERSIS';

  @override
  String get irTurki => 'IR Turkey/KHGT';

  @override
  String get wujudulHilal => 'Wujudul Hilal';

  @override
  String get ummulQura => 'Umm al-Qura Saudi';

  @override
  String get aboutDescription => 'PERSIS TIMES is an Islamic astronomy application developed by the Hisab and Rukyat Council of PP Persatuan Islam to provide accurate, modern, and user-friendly hisab-rukyat information and services to the public.\nThe app is designed to deliver a comprehensive range of Islamic astronomy information within a single integrated platform, with a focus on calculation accuracy and ease of use. PERSIS TIMES combines reliable astronomical calculation methods with a simple and informative interface.';

  @override
  String get mainFeatures => 'MAIN FEATURES';

  @override
  String get hijriCalendar => 'Hijri Almanac';

  @override
  String get lunarSolarEclipse => 'Lunar & Solar Eclipse';

  @override
  String get programmer => 'PROGRAMMER';

  @override
  String get leadDeveloper => 'Lead Developer & System Architect';

  @override
  String get donation => 'SUPPORT DEVELOPMENT';

  @override
  String get donationDescription => 'Support the development of this application through donations to the following accounts:';

  @override
  String get onBehalfOf => 'a.n. Utsman';

  @override
  String get copyright => '©2026 Persis Times';
}
