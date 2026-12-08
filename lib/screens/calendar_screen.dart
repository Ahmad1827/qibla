import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../calendar/hijri.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// A Hijri month as a grid, each day with its Gregorian date beneath, and the
/// marked days coming up.
class CalendarScreen extends StatefulWidget {
  final AppLanguage language;
  const CalendarScreen({super.key, required this.language});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late int _year;
  late int _month;

  bool get _ar => widget.language == AppLanguage.arabic;
  String _t(String key) => AppStrings.get(key, widget.language);

  @override
  void initState() {
    super.initState();
    final today = Hijri.today();
    _year = today.year;
    _month = today.month;
  }

  void _shiftMonth(int by) {
    setState(() {
      var m = _month + by;
      var y = _year;
      if (m > 12) {
        m = 1;
        y++;
      } else if (m < 1) {
        m = 12;
        y--;
      }
      // The tables cover 1356–1500 AH.
      if (y < 1357 || y > 1499) return;
      _month = m;
      _year = y;
    });
  }

  void _goToday() {
    final today = Hijri.today();
    setState(() {
      _year = today.year;
      _month = today.month;
    });
  }

  Future<void> _setOffset(int value) async {
    final before = Hijri.today();
    await Hijri.setOffset(value);
    if (!mounted) return;
    final after = Hijri.today();
    setState(() {
      // Keep following today if the shift moved it across a month boundary.
      if (_year == before.year && _month == before.month) {
        _year = after.year;
        _month = after.month;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return PageBackground(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(_t('calendar'), style: displayStyle(22, color: p.green)),
          actions: [
            IconButton(tooltip: _t('today'), icon: const Icon(Icons.today_rounded, size: 20), onPressed: _goToday),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _todayHeader(p),
            const SizedBox(height: 16),
            _monthCard(p),
            const SizedBox(height: 20),
            _sectionTitle(p, _t('upcoming')),
            const SizedBox(height: 8),
            _upcoming(p),
            const SizedBox(height: 20),
            _offsetCard(p),
          ],
        ),
      ),
    );
  }

  Widget _todayHeader(Palette p) {
    final today = Hijri.today();
    final event = Hijri.eventOn(today.month, today.day);
    final greg = _greg(DateTime.now(), weekday: true, year: true);
    return Column(
      children: [
        Text(
          Hijri.format(today, widget.language),
          textAlign: TextAlign.center,
          style: displayStyle(28, color: p.ink, height: 1.3),
        ),
        Text(greg, style: GoogleFonts.plusJakartaSans(color: p.muted, fontSize: 13)),
        if (event != null) ...[const SizedBox(height: 8), _chip(p, event.name(widget.language))],
        const SizedBox(height: 12),
        const Ornament(),
      ],
    );
  }

  Widget _chip(Palette p, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: p.gold.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: p.gold.withValues(alpha: 0.4)),
    ),
    child: Text(
      text,
      style: GoogleFonts.plusJakartaSans(color: p.gold, fontSize: 12.5, fontWeight: FontWeight.w700),
    ),
  );

  Widget _sectionTitle(Palette p, String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Text(
      _ar ? text : text.toUpperCase(),
      style: GoogleFonts.plusJakartaSans(
        color: p.muted,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: _ar ? 0 : 1.4,
      ),
    ),
  );

  // Weeks start on Saturday in Arabic, Monday in English.
  int get _weekStart => _ar ? DateTime.saturday : DateTime.monday;

  List<String> get _weekdayNames => _ar
      ? const ['سبت', 'أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة']
      : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  Widget _monthCard(Palette p) {
    final first = Hijri.toDate(_year, _month, 1);
    final days = Hijri.daysInMonth(_year, _month);
    final lead = (first.weekday - _weekStart + 7) % 7;
    final today = Hijri.today();
    final lastGreg = first.add(Duration(days: days - 1));
    final gregSpan = first.year == lastGreg.year
        ? '${_gregMonth(first)} – ${_gregMonth(lastGreg)} ${lastGreg.year}'
        : '${_gregMonth(first)} ${first.year} – ${_gregMonth(lastGreg)} ${lastGreg.year}';
    // Friday's column, after the shift to the week's first day.
    final fridayCol = (DateTime.friday - _weekStart + 7) % 7;

    return Container(
      decoration: panel(context, radius: 22),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: Icon(_ar ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, color: p.muted),
                onPressed: () => _shiftMonth(-1),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${Hijri.monthName(_month, widget.language)} $_year',
                      style: displayStyle(22, color: p.green, height: 1.2),
                    ),
                    Text(gregSpan, style: GoogleFonts.plusJakartaSans(color: p.faint, fontSize: 12)),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(_ar ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: p.muted),
                onPressed: () => _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      _weekdayLabel(i),
                      style: GoogleFonts.plusJakartaSans(
                        color: i == fridayCol ? p.gold : p.faint,
                        fontSize: _ar ? 10.5 : 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: lead + days,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 0.82,
            ),
            itemBuilder: (context, i) {
              if (i < lead) return const SizedBox.shrink();
              final day = i - lead + 1;
              final greg = first.add(Duration(days: day - 1));
              return _dayCell(
                p,
                day: day,
                greg: greg,
                isToday: today == HijriDay(_year, _month, day),
                isFriday: greg.weekday == DateTime.friday,
                event: Hijri.eventOn(_month, day),
              );
            },
          ),
          ..._monthEvents(p),
        ],
      ),
    );
  }

  static const _gregMonthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  static const _weekdaysAr = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

  String _gregMonth(DateTime d) => _ar ? _gregMonthsAr[d.month - 1] : DateFormat('MMM').format(d);

  /// A Gregorian date in the app's language.
  String _greg(DateTime d, {bool weekday = false, bool year = false}) {
    if (!_ar) {
      return DateFormat('${weekday ? 'EEEE, ' : ''}d ${weekday ? 'MMMM' : 'MMM'}${year ? ' y' : ''}').format(d);
    }
    return '${weekday ? '${_weekdaysAr[d.weekday - 1]}، ' : ''}${d.day} ${_gregMonthsAr[d.month - 1]}${year ? ' ${d.year}' : ''}';
  }

  /// The label for grid column [col], counting from the week's first day.
  String _weekdayLabel(int col) {
    // DateTime weekdays run Monday = 1 .. Sunday = 7.
    final weekday = (_weekStart - 1 + col) % 7 + 1;
    if (_ar) {
      // _weekdayNames (Arabic) starts on Saturday.
      return _weekdayNames[(weekday - DateTime.saturday + 7) % 7];
    }
    return _weekdayNames[weekday - 1];
  }

  Widget _dayCell(
    Palette p, {
    required int day,
    required DateTime greg,
    required bool isToday,
    required bool isFriday,
    IslamicEvent? event,
  }) {
    final Color bg;
    final Color fg;
    final Color sub;
    if (isToday) {
      bg = p.green;
      fg = p.onGreen;
      sub = p.onGreen.withValues(alpha: 0.75);
    } else if (event != null) {
      bg = p.gold.withValues(alpha: 0.14);
      fg = p.ink;
      sub = p.gold;
    } else {
      bg = p.sunk.withValues(alpha: 0.6);
      fg = isFriday ? p.gold : p.ink;
      sub = p.faint;
    }
    return Tooltip(
      message: event?.name(widget.language) ?? '',
      triggerMode: event == null ? TooltipTriggerMode.manual : TooltipTriggerMode.tap,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: event != null && !isToday ? Border.all(color: p.gold.withValues(alpha: 0.5)) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: GoogleFonts.plusJakartaSans(
                color: fg,
                fontSize: 16,
                fontWeight: isToday || event != null ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            Text('${greg.day}', style: GoogleFonts.plusJakartaSans(color: sub, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  List<Widget> _monthEvents(Palette p) {
    final events = islamicEvents.where((e) => e.month == _month).toList();
    if (events.isEmpty) return const [];
    return [
      const SizedBox(height: 12),
      Divider(height: 1, color: p.border),
      const SizedBox(height: 8),
      for (final e in events)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              CustomPaint(size: const Size.square(10), painter: StarPainter(p.gold)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  e.name(widget.language),
                  style: GoogleFonts.plusJakartaSans(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${e.day} ${Hijri.monthName(e.month, widget.language)} · ${_greg(Hijri.toDate(_year, e.month, e.day))}',
                style: GoogleFonts.plusJakartaSans(color: p.muted, fontSize: 12),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _upcoming(Palette p) {
    final today = DateTime.now();
    final today0 = DateTime(today.year, today.month, today.day);
    final items = Hijri.upcoming();
    return Container(
      decoration: panel(context, radius: 20),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: p.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].$1.name(widget.language),
                          style: GoogleFonts.plusJakartaSans(color: p.ink, fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${items[i].$1.day} ${Hijri.monthName(items[i].$1.month, widget.language)} · ${_greg(items[i].$2, year: true)}',
                          style: GoogleFonts.plusJakartaSans(color: p.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  _daysLeft(p, items[i].$2.difference(today0).inDays),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _daysLeft(Palette p, int days) {
    final text = days == 0
        ? _t('today')
        : _ar
        ? 'بعد $days ${days <= 10 && days > 2 ? 'أيام' : 'يوم'}'
        : 'in $days ${days == 1 ? 'day' : 'days'}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: days == 0 ? p.green : p.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(
          color: days == 0 ? p.onGreen : p.green,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _offsetCard(Palette p) {
    return Container(
      decoration: panel(context, radius: 20),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('hijri_adjust'),
                  style: GoogleFonts.plusJakartaSans(color: p.ink, fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(_t('hijri_adjust_hint'), style: GoogleFonts.plusJakartaSans(color: p.muted, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_rounded, size: 20),
            onPressed: Hijri.offset > -2 ? () => _setOffset(Hijri.offset - 1) : null,
          ),
          SizedBox(
            width: 28,
            child: Text(
              Hijri.offset > 0 ? '+${Hijri.offset}' : '${Hijri.offset}',
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: GoogleFonts.plusJakartaSans(color: p.ink, fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded, size: 20),
            onPressed: Hijri.offset < 2 ? () => _setOffset(Hijri.offset + 1) : null,
          ),
        ],
      ),
    );
  }
}
