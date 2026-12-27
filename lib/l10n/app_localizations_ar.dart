// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'برسيس تايمز';

  @override
  String get home => 'الرئيسية';

  @override
  String get settings => 'الإعدادات';

  @override
  String get prayerTimes => 'أوقات الصلاة';

  @override
  String get qibla => 'القبلة';

  @override
  String get qiblaDirection => 'اتجاه القبلة';

  @override
  String get eclipse => 'الكسوفين';

  @override
  String get calendar => 'التقويم';

  @override
  String get ephemeris => 'زيج';

  @override
  String get others => 'أخرى';

  @override
  String get subuh => 'الفجر';

  @override
  String get syuruq => 'الشروق';

  @override
  String get duha => 'الضحى';

  @override
  String get zuhur => 'الظهر';

  @override
  String get asar => 'العصر';

  @override
  String get magrib => 'المغرب';

  @override
  String get isya => 'العشاء';

  @override
  String get akhirIsya => 'نهاية العشاء';

  @override
  String get subuhAngle => 'زاوية الفجر (°)';

  @override
  String get isyaAngle => 'زاوية العشاء (°)';

  @override
  String get angleRange => 'النطاق: -30.0° إلى 0.0° (سالب = تحت الأفق)';

  @override
  String get ihtiyathSettings => 'احتياط أوقات الصلاة';

  @override
  String countdown(String name) {
    return 'اقتراب وقت $name';
  }

  @override
  String get monday => 'الاثنين';

  @override
  String get tuesday => 'الثلاثاء';

  @override
  String get wednesday => 'الأربعاء';

  @override
  String get thursday => 'الخميس';

  @override
  String get friday => 'الجمعة';

  @override
  String get saturday => 'السبت';

  @override
  String get sunday => 'الأحد';

  @override
  String get mon => 'اثنين';

  @override
  String get tue => 'ثلاثاء';

  @override
  String get wed => 'أربعاء';

  @override
  String get thu => 'خميس';

  @override
  String get fri => 'جمعة';

  @override
  String get sat => 'سبت';

  @override
  String get sun => 'أحد';

  @override
  String get january => 'يناير';

  @override
  String get february => 'فبراير';

  @override
  String get march => 'مارس';

  @override
  String get april => 'أبريل';

  @override
  String get may => 'مايو';

  @override
  String get june => 'يونيو';

  @override
  String get july => 'يوليو';

  @override
  String get august => 'أغسطس';

  @override
  String get september => 'سبتمبر';

  @override
  String get october => 'أكتوبر';

  @override
  String get november => 'نوفمبر';

  @override
  String get december => 'ديسمبر';

  @override
  String get muharram => 'المحرم';

  @override
  String get safar => 'صفر';

  @override
  String get rabiulAwal => 'ربيع الأول';

  @override
  String get rabiulAkhir => 'ربيع الآخر';

  @override
  String get jumadilAwal => 'جمادى الأولى';

  @override
  String get jumadilAkhir => 'جمادى الآخرة';

  @override
  String get rajab => 'رجب';

  @override
  String get syaaban => 'شعبان';

  @override
  String get ramadhan => 'رمضان';

  @override
  String get syawwal => 'شوال';

  @override
  String get dzulqaidah => 'ذو القعدة';

  @override
  String get dzulhijjah => 'ذو الحجة';

  @override
  String get hijriYearSuffix => 'هـ';

  @override
  String get yearAbbrev => 'م';

  @override
  String get locationSettings => 'إعدادات الموقع';

  @override
  String get useAutoLocation => 'استخدام الموقع التلقائي';

  @override
  String get useListLocation => 'استخدام قائمة المواقع';

  @override
  String get save => 'حفظ الإعدادات';

  @override
  String get savedSuccessfully => 'تم حفظ الإعدادات بنجاح';

  @override
  String get locationUpdated => 'تم تحديث الموقع';

  @override
  String get locationChanged => 'تم تغيير الموقع';

  @override
  String get mapInstruction => '💡 اضغط للتكبير، انقر/اسحب لتغيير الموقع';

  @override
  String get aboutApp => 'عن التطبيق';

  @override
  String get accuracySettings => 'دقة الحساب';

  @override
  String get accuracyMedium => 'دقة متوسطة';

  @override
  String get accuracyHigh => 'دقة عالية';

  @override
  String get languageSettings => 'إعدادات اللغة';

  @override
  String get indonesian => 'الإندونيسية';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'الإنجليزية';

  @override
  String get prayerMethodSettings => 'طريقة حساب الفجر والعشاء';

  @override
  String get elevationCorrection => 'انخفاض الأفق';

  @override
  String get dst => 'التوقيت الصيفي';

  @override
  String get notification => 'إشعار الصلاة';

  @override
  String get calendarSettings => 'إعدادات التقويم الهجري';

  @override
  String get qiblaSettings => 'إعدادات اتجاه القبلة';

  @override
  String get todayInfo => 'معلومات اليوم';

  @override
  String get qiblaShadow1 => 'ظل القبلة 1';

  @override
  String get qiblaShadow2 => 'ظل القبلة 2';

  @override
  String get hijriDate => 'التاريخ الهجري';

  @override
  String get waitingLocation => 'في انتظار الموقع...';

  @override
  String get gettingGPS => 'الحصول على موقع GPS...';

  @override
  String get cityNotFound => 'المدينة غير موجودة';

  @override
  String get searchCity => 'ابحث عن مدينة...';

  @override
  String get selectCity => 'اختر المدينة';

  @override
  String get searchLocation => 'ابحث عن الموقع (مدينة، مكان، عنوان)';

  @override
  String get stopAdzan => 'إيقاف الأذان';

  @override
  String get calculate => 'حساب';

  @override
  String get calculating => 'جاري الحساب...';

  @override
  String get close => 'إغلاق';

  @override
  String get mdpl => 'م';

  @override
  String get latitude => 'عرض البلد';

  @override
  String get longitude => 'طول البلد';

  @override
  String get elevation => 'الارتفاع';

  @override
  String get timezone => 'المنطقة الزمنية';

  @override
  String get irMabims => 'IR MABIMS/PERSIS';

  @override
  String get irTurki => 'IR Turki/KHGT';

  @override
  String get wujudulHilal => 'وجود الهلال';

  @override
  String get ummulQura => 'أم القرى السعودية';

  @override
  String get aboutDescription => 'PERSIS TIMES هو تطبيق فلكي إسلامي طورته ديوان الحساب والرؤية التابع للمركز العام لجمعية الإتحاد الإسلامي، بهدف تقديم معلومات وخدمات دقيقة وحديثة وسهلة الاستخدام في مجال الحساب والرؤية للمجتمع .\nصُمّم هذا التطبيق لتوفير مجموعة شاملة من المعلومات الفلكية الإسلامية في منصة واحدة متكاملة، مع التركيز على دقة الحسابات وسهولة الاستخدام. يجمع PERSIS TIMES بين أساليب الحساب الفلكي الموثوقة وواجهة بسيطة وغنية بالمعلومات.';

  @override
  String get mainFeatures => 'الميزات الرئيسية';

  @override
  String get hijriCalendar => 'التقويم الهجري';

  @override
  String get lunarSolarEclipse => 'كسوف القمر والشمس';

  @override
  String get programmer => 'المبرمج';

  @override
  String get leadDeveloper => 'المطور الرئيسي ومهندس النظام';

  @override
  String get donation => 'دعم التطوير';

  @override
  String get donationDescription => 'ادعم تطوير هذا التطبيق من خلال التبرع إلى الحسابات التالية:';

  @override
  String get onBehalfOf => 'نيابة عن عثمان';

  @override
  String get copyright => '©2026 Persis Times';
}
