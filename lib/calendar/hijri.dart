import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';

/// A day of the Hijri calendar.
class HijriDay {
  final int year;
  final int month; // 1..12
  final int day;
  const HijriDay(this.year, this.month, this.day);

  @override
  bool operator ==(Object other) => other is HijriDay && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

/// A day the calendar marks.
class IslamicEvent {
  final int month;
  final int day;
  final String nameAr;
  final String nameEn;
  const IslamicEvent(this.month, this.day, this.nameAr, this.nameEn);

  String name(AppLanguage lang) => lang == AppLanguage.arabic ? nameAr : nameEn;
}

const islamicEvents = [
  IslamicEvent(1, 1, 'رأس السنة الهجرية', 'Islamic New Year'),
  IslamicEvent(1, 10, 'يوم عاشوراء', 'Day of Ashura'),
  IslamicEvent(9, 1, 'بداية رمضان', 'Ramadan begins'),
  IslamicEvent(9, 27, 'ليلة القدر (المرجّحة)', 'Laylat al-Qadr (likely)'),
  IslamicEvent(10, 1, 'عيد الفطر', 'Eid al-Fitr'),
  IslamicEvent(12, 9, 'يوم عرفة', 'Day of Arafah'),
  IslamicEvent(12, 10, 'عيد الأضحى', 'Eid al-Adha'),
];

const _monthsAr = [
  'محرّم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوّال',
  'ذو القعدة',
  'ذو الحجة',
];
const _monthsEn = [
  'Muharram',
  'Safar',
  'Rabi al-Awwal',
  'Rabi al-Thani',
  'Jumada al-Ula',
  'Jumada al-Akhirah',
  'Rajab',
  'Shaban',
  'Ramadan',
  'Shawwal',
  'Dhul Qadah',
  'Dhul Hijjah',
];

/// Converts between Gregorian and Hijri (Umm al-Qura tables). Moon sighting
/// differs by country, so the user can shift every date by a day or two.
class Hijri {
  static const _offsetKey = 'hijri_offset';

  /// Days added to the Umm al-Qura date, -2..2.
  static int offset = 0;

  static Future<void> loadOffset() async {
    final prefs = await SharedPreferences.getInstance();
    offset = prefs.getInt(_offsetKey) ?? 0;
  }

  static Future<void> setOffset(int value) async {
    offset = value.clamp(-2, 2);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_offsetKey, offset);
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static HijriDay fromDate(DateTime date) {
    final h = HijriCalendar.fromDate(_dateOnly(date).add(Duration(days: offset)));
    return HijriDay(h.hYear, h.hMonth, h.hDay);
  }

  static HijriDay today() => fromDate(DateTime.now());

  /// The Gregorian date of a Hijri day.
  static DateTime toDate(int year, int month, int day) {
    final g = HijriCalendar().hijriToGregorian(year, month, day);
    return _dateOnly(g).subtract(Duration(days: offset));
  }

  static int daysInMonth(int year, int month) => HijriCalendar().getDaysInMonth(year, month);

  static String monthName(int month, AppLanguage lang) =>
      (lang == AppLanguage.arabic ? _monthsAr : _monthsEn)[month - 1];

  static String format(HijriDay d, AppLanguage lang) => lang == AppLanguage.arabic
      ? '${d.day} ${monthName(d.month, lang)} ${d.year} هـ'
      : '${d.day} ${monthName(d.month, lang)} ${d.year} AH';

  static IslamicEvent? eventOn(int month, int day) {
    for (final e in islamicEvents) {
      if (e.month == month && e.day == day) return e;
    }
    return null;
  }

  /// The marked days from today on, soonest first.
  static List<(IslamicEvent, DateTime)> upcoming({int count = 6}) {
    final now = today();
    final today0 = _dateOnly(DateTime.now());
    final out = <(IslamicEvent, DateTime)>[];
    for (final year in [now.year, now.year + 1]) {
      for (final e in islamicEvents) {
        final date = toDate(year, e.month, e.day);
        if (!date.isBefore(today0)) out.add((e, date));
      }
    }
    out.sort((a, b) => a.$2.compareTo(b.$2));
    return out.take(count).toList();
  }
}
