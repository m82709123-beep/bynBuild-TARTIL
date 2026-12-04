import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'data/quran_repository.dart';
import 'services/islamic_calculations.dart';
import 'services/local_store.dart';

const Color emerald = Color(0xFF0E5A4A);
const Color gold = Color(0xFFC6A45B);
const Color ivory = Color(0xFFF7F4EA);
const String appName = 'ترتيل';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LocalStore.open();
  final isDark = await store.getBool('dark_mode');
  try {
    final quran = await QuranRepository.load();
    runApp(TartilApp(store: store, quran: quran, initialDarkMode: isDark));
  } catch (error) {
    runApp(StartupErrorApp(message: error.toString()));
  }
}

class TartilApp extends StatefulWidget {
  const TartilApp({super.key, required this.store, required this.quran, required this.initialDarkMode});
  final LocalStore store;
  final QuranRepository quran;
  final bool initialDarkMode;

  @override
  State<TartilApp> createState() => _TartilAppState();
}

class _TartilAppState extends State<TartilApp> {
  late bool _darkMode = widget.initialDarkMode;

  void _setDarkMode(bool value) {
    setState(() => _darkMode = value);
    widget.store.setValue('dark_mode', '$value');
  }

  @override
  Widget build(BuildContext context) {
    final brightness = _darkMode ? Brightness.dark : Brightness.light;
    final theme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(seedColor: emerald, brightness: brightness),
      scaffoldBackgroundColor: _darkMode ? const Color(0xFF101A17) : ivory,
      appBarTheme: AppBarTheme(
        backgroundColor: _darkMode ? const Color(0xFF14231F) : ivory,
        foregroundColor: _darkMode ? Colors.white : const Color(0xFF183A32),
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: _darkMode ? const Color(0xFF1A2A25) : Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _darkMode ? const Color(0xFF14231F) : Colors.white,
        indicatorColor: gold.withValues(alpha: 0.20),
        labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _darkMode ? const Color(0xFF22332D) : const Color(0xFFF1EFE7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: gold, width: 1.4)),
      ),
      dividerColor: _darkMode ? Colors.white12 : Colors.black12,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TARTIL | ترتيل',
      theme: theme,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: MainShell(
        store: widget.store,
        quran: widget.quran,
        darkMode: _darkMode,
        onThemeChanged: _setDarkMode,
      ),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: ivory,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.menu_book_rounded, color: emerald, size: 54),
                const SizedBox(height: 18),
                const Text('تعذّر تحميل المصحف', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                const Text('يجب إنشاء ملف القرآن والتحقق منه قبل بناء التطبيق. شغّل scripts/fetch_quran.py مع اتصال إنترنت أثناء تجهيز المشروع.', textAlign: TextAlign.center),
                const SizedBox(height: 14),
                Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.black54)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.store, required this.quran, required this.darkMode, required this.onThemeChanged});
  final LocalStore store;
  final QuranRepository quran;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _openReader(int surah, [int ayah = 1]) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ReaderPage(store: widget.store, quran: widget.quran, initialSurah: surah, initialAyah: ayah),
    ));
  }

  void _openSettings() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SettingsPage(store: widget.store, darkMode: widget.darkMode, onThemeChanged: widget.onThemeChanged),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(
        store: widget.store,
        quran: widget.quran,
        darkMode: widget.darkMode,
        onThemeChanged: widget.onThemeChanged,
        onNavigate: (index) => setState(() => _index = index),
        onOpenReader: _openReader,
        onOpenSettings: _openSettings,
      ),
      QuranTab(store: widget.store, quran: widget.quran, onOpenReader: _openReader),
      AdhkarTab(store: widget.store, quran: widget.quran),
      MoreTab(
        store: widget.store,
        quran: widget.quran,
        darkMode: widget.darkMode,
        onThemeChanged: widget.onThemeChanged,
        onOpenReader: _openReader,
      ),
    ];

    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'القرآن'),
          NavigationDestination(icon: Icon(Icons.spa_outlined), selectedIcon: Icon(Icons.spa_rounded), label: 'الأذكار'),
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'المزيد'),
        ],
      ),
    );
  }
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.store, required this.quran, required this.darkMode, required this.onThemeChanged, required this.onNavigate, required this.onOpenReader, required this.onOpenSettings});
  final LocalStore store;
  final QuranRepository quran;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<int> onNavigate;
  final void Function(int, [int]) onOpenReader;
  final VoidCallback onOpenSettings;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  double? _latitude;
  double? _longitude;
  int _streak = 0;
  (int, int)? _lastRead;
  DateTime _now = DateTime.now();
  late final int _dailyVerseIndex;

  @override
  void initState() {
    super.initState();
    _dailyVerseIndex = DateTime.now().difference(DateTime(2024, 1, 1)).inDays.abs() % 6236;
    _load();
    Future.delayed(Duration.zero, () {
      if (!mounted) return;
      _refreshTimer();
    });
  }

  void _refreshTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(minutes: 1));
      if (!mounted) return false;
      setState(() => _now = DateTime.now());
      return true;
    });
  }

  Future<void> _load() async {
    final lat = await widget.store.getValue('latitude');
    final lon = await widget.store.getValue('longitude');
    final streak = await widget.store.getStreak();
    final last = await widget.store.getLastRead();
    if (!mounted) return;
    setState(() {
      _latitude = double.tryParse(lat ?? '');
      _longitude = double.tryParse(lon ?? '');
      _streak = streak;
      _lastRead = last;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hijri = IslamicCalculations.hijriEstimate(_now);
    const hijriMonths = ['المحرّم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوّال', 'ذو القعدة', 'ذو الحجة'];
    final verse = widget.quran.allVerses[_dailyVerseIndex];
    final dark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          Row(children: [
            const BrandMark(size: 48),
            const SizedBox(width: 12),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ترتيل', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 0.2)),
              Text('رفيق يومك مع القرآن والذكر', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ])),
            IconButton(onPressed: widget.onOpenSettings, icon: const Icon(Icons.tune_rounded)),
          ]),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: dark ? const [Color(0xFF174A3D), Color(0xFF102D25)] : const [emerald, Color(0xFF174438)], begin: Alignment.topRight, end: Alignment.bottomLeft),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: gold.withValues(alpha: 0.42)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.calendar_month_rounded, color: Color(0xFFE5CD92), size: 18),
                const SizedBox(width: 7),
                Expanded(child: Text('${_now.year}/${_now.month}/${_now.day} م', style: const TextStyle(color: Colors.white70, fontSize: 12))),
                Text('${hijri.day} ${hijriMonths[(hijri.month - 1).clamp(0, 11).toInt()]} ${hijri.year} هـ', style: const TextStyle(color: Color(0xFFEAD8AA), fontWeight: FontWeight.w600, fontSize: 12)),
              ]),
              const SizedBox(height: 18),
              const Text('السلام عليكم ورحمة الله', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              const Text('اجعل لك اليوم نصيبًا من القرآن والذكر', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 16),
              Row(children: [
                const Icon(Icons.local_fire_department_rounded, color: Color(0xFFE4C77F), size: 22),
                const SizedBox(width: 7),
                Text('$_streak ${_streak == 1 ? 'يوم استمرارية' : 'أيام استمرارية'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const Spacer(),
                const Text('الاستمرار عادة جميلة', style: TextStyle(color: Colors.white70, fontSize: 11)),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          _PrayerHomeCard(
            latitude: _latitude,
            longitude: _longitude,
            now: _now,
            onSettings: widget.onOpenSettings,
          ),
          const SizedBox(height: 17),
          Row(children: [
            const Expanded(child: SectionHeading(title: 'آية اليوم', subtitle: 'وقفة قصيرة مع كتاب الله')),
            TextButton(onPressed: () => widget.onOpenReader(verse.surah, verse.number), child: const Text('اقرأ')),
          ]),
          Card(child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(verse.text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, height: 2, fontWeight: FontWeight.w500)),
              const SizedBox(height: 12),
              Text('${widget.quran.byNumber(verse.surah).name} • الآية ${verse.number}', textAlign: TextAlign.center, style: const TextStyle(color: gold, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
          )),
          const SizedBox(height: 17),
          const SectionHeading(title: 'متابعة الورد', subtitle: 'عد إلى موضع قراءتك المحفوظ'),
          const SizedBox(height: 9),
          Card(child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0x1F0E5A4A), child: Icon(Icons.bookmark_added_rounded, color: emerald)),
            title: Text(_lastRead == null ? 'ابدأ رحلتك مع المصحف' : widget.quran.byNumber(_lastRead!.$1).name),
            subtitle: Text(_lastRead == null ? 'لم يتم حفظ موضع قراءة بعد' : 'آخر موضع: الآية ${_lastRead!.$2}'),
            trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 17),
            onTap: () => widget.onOpenReader(_lastRead?.$1 ?? 1, _lastRead?.$2 ?? 1),
          )),
          const SizedBox(height: 18),
          const SectionHeading(title: 'الوصول السريع', subtitle: 'أقسام ترتيل الأساسية'),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: 1.08,
            children: [
              QuickAction(icon: Icons.menu_book_rounded, label: 'القرآن', onTap: () => widget.onNavigate(1)),
              QuickAction(icon: Icons.spa_rounded, label: 'الأذكار', onTap: () => widget.onNavigate(2)),
              QuickAction(icon: Icons.fingerprint_rounded, label: 'المسبحة', onTap: () => _push(context, TasbeehPage(store: widget.store))),
              QuickAction(icon: Icons.explore_rounded, label: 'القبلة', onTap: () => _push(context, QiblaPage(store: widget.store, darkMode: widget.darkMode, onThemeChanged: widget.onThemeChanged))),
              QuickAction(icon: Icons.auto_stories_rounded, label: 'الأحاديث', onTap: () => _push(context, HadithPage())),
              QuickAction(icon: Icons.flag_rounded, label: 'الختمة', onTap: () => _push(context, KhatmaPage(store: widget.store))),
            ],
          ),
          const SizedBox(height: 10),
          const Text('التاريخ الهجري المعروض حسابيّ تقريبي وقد يختلف عن إعلان رؤية الهلال المحلي.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 10)),
        ],
      ),
    );
  }
}

class _PrayerHomeCard extends StatelessWidget {
  const _PrayerHomeCard({required this.latitude, required this.longitude, required this.now, required this.onSettings});
  final double? latitude;
  final double? longitude;
  final DateTime now;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    if (latitude == null || longitude == null) {
      return Card(child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          const Icon(Icons.location_on_outlined, color: gold, size: 30),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مواقيت الصلاة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 4),
            Text('أدخل إحداثيات مدينتك لحساب المواقيت دون إنترنت.', style: TextStyle(color: Colors.grey, fontSize: 11)),
          ])),
          IconButton(onPressed: onSettings, icon: const Icon(Icons.settings_outlined)),
        ]),
      ));
    }
    final schedule = IslamicCalculations.prayerTimes(now, latitude!, longitude!);
    if (schedule.moments.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('تعذر حساب المواقيت لهذا الموقع.')));
    final next = schedule.next;
    final tomorrow = next == null ? IslamicCalculations.prayerTimes(now.add(const Duration(days: 1)), latitude!, longitude!) : null;
    final nextName = next?.name ?? (tomorrow != null && tomorrow.moments.isNotEmpty ? tomorrow.moments.first.name : 'الفجر');
    final nextTime = next?.time ?? (tomorrow != null && tomorrow.moments.isNotEmpty ? tomorrow.moments.first.time : null);
    final remaining = nextTime?.difference(now);
    return Card(child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('مواقيت الصلاة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          TextButton(onPressed: onSettings, child: const Text('تعديل الموقع', style: TextStyle(fontSize: 11))),
        ]),
        if (remaining != null) Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(color: emerald.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            const Icon(Icons.access_time_rounded, color: emerald, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('الصلاة القادمة: $nextName', style: const TextStyle(fontWeight: FontWeight.w700))),
            Text(_formatDuration(remaining), style: const TextStyle(color: emerald, fontWeight: FontWeight.w800)),
          ]),
        ),
        const SizedBox(height: 13),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: schedule.moments.where((p) => p.name != 'الشروق').map((p) {
          final isNext = p.name == nextName;
          return Column(children: [
            Text(p.name, style: TextStyle(fontSize: 10, color: isNext ? gold : Colors.grey, fontWeight: isNext ? FontWeight.bold : FontWeight.normal)),
            const SizedBox(height: 5),
            Text(_time(p.time), style: TextStyle(fontSize: 12, fontWeight: isNext ? FontWeight.w900 : FontWeight.w600)),
          ]);
        }).toList()),
        const SizedBox(height: 9),
        const Text('حساب تقريبي: الفجر 18° والعشاء 17°؛ قد يلزم ضبطه وفق تقويم بلدك.', style: TextStyle(fontSize: 9, color: Colors.grey)),
      ]),
    ));
  }
}

class QuranTab extends StatefulWidget {
  const QuranTab({super.key, required this.store, required this.quran, required this.onOpenReader});
  final LocalStore store;
  final QuranRepository quran;
  final void Function(int, [int]) onOpenReader;

  @override
  State<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends State<QuranTab> {
  final _search = TextEditingController();
  List<QuranVerse>? _results;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _searchQuran(String value) {
    setState(() => _results = value.trim().isEmpty ? null : widget.quran.search(value));
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 15, 18, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('المصحف الشريف', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          const Text('114 سورة • نص عثماني من مصدر Tanzil', style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            onChanged: _searchQuran,
            decoration: InputDecoration(
              hintText: 'ابحث في الآيات أو الكلمات...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isNotEmpty ? IconButton(onPressed: () { _search.clear(); _searchQuran(''); }, icon: const Icon(Icons.close_rounded)) : null,
            ),
          ),
        ]),
      ),
      Expanded(child: _results != null ? _buildResults() : _buildSurahs()),
    ]);
  }

  Widget _buildSurahs() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 15),
      itemCount: widget.quran.surahs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 7),
      itemBuilder: (context, index) {
        final surah = widget.quran.surahs[index];
        return Card(child: ListTile(
          leading: NumberMedallion(number: surah.number),
          title: Text(surah.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${surah.verseCount} آية', style: const TextStyle(fontSize: 11, color: Colors.grey)),
          trailing: const Icon(Icons.chevron_left_rounded),
          onTap: () => widget.onOpenReader(surah.number),
        ));
      },
    );
  }

  Widget _buildResults() {
    final results = _results!;
    if (results.isEmpty) return const Center(child: Text('لا توجد نتائج مطابقة.'));
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final verse = results[index];
        return Card(child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => widget.onOpenReader(verse.surah, verse.number),
          child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(verse.text, style: const TextStyle(fontSize: 19, height: 1.9)),
            const SizedBox(height: 7),
            Text('${widget.quran.byNumber(verse.surah).name} • ${verse.number}', style: const TextStyle(color: gold, fontSize: 11, fontWeight: FontWeight.bold)),
          ])),
        ));
      },
    );
  }
}

class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, required this.store, required this.quran, required this.initialSurah, required this.initialAyah});
  final LocalStore store;
  final QuranRepository quran;
  final int initialSurah;
  final int initialAyah;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late int _surahNumber = widget.initialSurah;
  late int _initialAyah = widget.initialAyah;
  double _fontSize = 27;

  @override
  void initState() {
    super.initState();
    _loadFont();
    widget.store.saveLastRead(_surahNumber, _initialAyah);
    widget.store.recordVerseRead(_surahNumber, _initialAyah);
  }

  Future<void> _loadFont() async {
    final size = await widget.store.getDouble('quran_font_size', fallback: 27);
    if (mounted) setState(() => _fontSize = size.clamp(20, 42).toDouble());
  }

  Future<void> _changeFont(double delta) async {
    final value = (_fontSize + delta).clamp(20, 42).toDouble();
    setState(() => _fontSize = value);
    await widget.store.setValue('quran_font_size', '$value');
  }

  @override
  Widget build(BuildContext context) {
    final surah = widget.quran.byNumber(_surahNumber);
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(surah.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${surah.verseCount} آية', style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ]),
        actions: [
          IconButton(onPressed: () => _changeFont(-1), tooltip: 'تصغير الخط', icon: const Icon(Icons.text_decrease_rounded)),
          IconButton(onPressed: () => _changeFont(1), tooltip: 'تكبير الخط', icon: const Icon(Icons.text_increase_rounded)),
          PopupMenuButton<int>(
            icon: const Icon(Icons.list_rounded),
            onSelected: (value) => setState(() { _surahNumber = value; _initialAyah = 1; widget.store.saveLastRead(value, 1); }),
            itemBuilder: (_) => widget.quran.surahs.map((s) => PopupMenuItem(value: s.number, child: Text('${s.number}. ${s.name}'))).toList(),
          ),
        ],
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(15, 4, 15, 10),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(color: emerald.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
          child: Center(child: Text('${surah.name}  •  ${surah.verseCount} آية', style: const TextStyle(color: emerald, fontWeight: FontWeight.bold))),
        ),
        Expanded(child: ListView.builder(
          key: ValueKey(_surahNumber),
          padding: const EdgeInsets.fromLTRB(15, 0, 15, 20),
          itemCount: surah.verses.length,
          itemBuilder: (context, index) {
            final verse = surah.verses[index];
            return VerseCard(
              verse: verse,
              fontSize: _fontSize,
              store: widget.store,
              onSelect: () async {
                await widget.store.saveLastRead(verse.surah, verse.number);
                await widget.store.recordVerseRead(verse.surah, verse.number);
              },
            );
          },
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: _surahNumber > 1 ? () => setState(() { _surahNumber--; _initialAyah = 1; widget.store.saveLastRead(_surahNumber, 1); }) : null,
              icon: const Icon(Icons.chevron_right_rounded), label: const Text('السورة السابقة'),
            )),
            const SizedBox(width: 9),
            Expanded(child: FilledButton.icon(
              onPressed: _surahNumber < 114 ? () => setState(() { _surahNumber++; _initialAyah = 1; widget.store.saveLastRead(_surahNumber, 1); }) : null,
              icon: const Icon(Icons.chevron_left_rounded), label: const Text('السورة التالية'),
            )),
          ]),
        ),
      ]),
    );
  }
}

class VerseCard extends StatefulWidget {
  const VerseCard({super.key, required this.verse, required this.fontSize, required this.store, required this.onSelect});
  final QuranVerse verse;
  final double fontSize;
  final LocalStore store;
  final VoidCallback onSelect;

  @override
  State<VerseCard> createState() => _VerseCardState();
}

class _VerseCardState extends State<VerseCard> {
  bool _favorite = false;
  bool _bookmark = false;

  @override
  void initState() {
    super.initState();
    _loadMarks();
  }

  Future<void> _loadMarks() async {
    final favorite = await widget.store.hasMark(widget.verse.surah, widget.verse.number, 'favorite');
    final bookmark = await widget.store.hasMark(widget.verse.surah, widget.verse.number, 'bookmark');
    if (mounted) setState(() { _favorite = favorite; _bookmark = bookmark; });
  }

  Future<void> _toggle(String kind) async {
    await widget.store.toggleMark(widget.verse.surah, widget.verse.number, kind);
    await _loadMarks();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: widget.onSelect,
        child: Padding(padding: const EdgeInsets.fromLTRB(15, 14, 15, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            NumberMedallion(number: widget.verse.number, size: 32),
            const Spacer(),
            IconButton(visualDensity: VisualDensity.compact, tooltip: 'إضافة إلى المفضلة', onPressed: () => _toggle('favorite'), icon: Icon(_favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: _favorite ? Colors.redAccent : Colors.grey, size: 19)),
            IconButton(visualDensity: VisualDensity.compact, tooltip: 'علامة مرجعية', onPressed: () => _toggle('bookmark'), icon: Icon(_bookmark ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: _bookmark ? gold : Colors.grey, size: 19)),
          ]),
          const SizedBox(height: 8),
          Text(widget.verse.text, textAlign: TextAlign.center, style: TextStyle(fontSize: widget.fontSize, height: 2.15, fontWeight: FontWeight.w500)),
          const SizedBox(height: 9),
          const Divider(height: 1),
          const SizedBox(height: 4),
          const Align(alignment: Alignment.centerLeft, child: Text('اضغط على الآية لحفظ موضع القراءة', style: TextStyle(fontSize: 9, color: Colors.grey))),
        ])),
      ),
    );
  }
}

class AdhkarTab extends StatelessWidget {
  const AdhkarTab({super.key, required this.store, required this.quran});
  final LocalStore store;
  final QuranRepository quran;

  @override
  Widget build(BuildContext context) {
    final entries = _adhkarEntries;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      children: [
        const Text('الأذكار', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        const Text('مجموعة مختارة من الأذكار الثابتة مع مصادرها', style: TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: gold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
          child: const Row(children: [Icon(Icons.verified_outlined, color: gold), SizedBox(width: 9), Expanded(child: Text('هذه قائمة تأسيسية مختصرة وليست حصرًا لجميع الأذكار الواردة.', style: TextStyle(fontSize: 11, height: 1.5)))]),
        ),
        const SizedBox(height: 14),
        for (final entry in entries) DhikrCard(entry: entry, store: store, quran: quran),
      ],
    );
  }
}

class DhikrEntry {
  const DhikrEntry({required this.id, required this.title, this.text, this.verses = const [], required this.target, required this.source});
  final String id;
  final String title;
  final String? text;
  final List<(int, int)> verses;
  final int target;
  final String source;
}

const _adhkarEntries = <DhikrEntry>[
  DhikrEntry(id: 'kursi', title: 'آية الكرسي', verses: [(2, 255)], target: 1, source: 'القرآن الكريم • البقرة: 255'),
  DhikrEntry(id: 'ikhlas', title: 'سورة الإخلاص', verses: [(112, 1), (112, 2), (112, 3), (112, 4)], target: 3, source: 'القرآن الكريم • سورة الإخلاص؛ التكرار صباحًا ومساءً: أبو داود 5082، والترمذي 3575 (حسن صحيح)'),
  DhikrEntry(id: 'falaq', title: 'سورة الفلق', verses: [(113, 1), (113, 2), (113, 3), (113, 4), (113, 5)], target: 3, source: 'القرآن الكريم • سورة الفلق؛ التكرار صباحًا ومساءً: أبو داود 5082، والترمذي 3575 (حسن صحيح)'),
  DhikrEntry(id: 'nas', title: 'سورة الناس', verses: [(114, 1), (114, 2), (114, 3), (114, 4), (114, 5), (114, 6)], target: 3, source: 'القرآن الكريم • سورة الناس؛ التكرار صباحًا ومساءً: أبو داود 5082، والترمذي 3575 (حسن صحيح)'),
  DhikrEntry(id: 'subhan', title: 'سبحان الله وبحمده', text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', target: 100, source: 'صحيح البخاري • 6405'),
  DhikrEntry(id: 'tahlil', title: 'كلمة التوحيد', text: 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', target: 100, source: 'صحيح البخاري • 3293'),
  DhikrEntry(id: 'sleep', title: 'ذكر النوم', text: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا', target: 1, source: 'صحيح البخاري • 6324'),
  DhikrEntry(id: 'wake', title: 'ذكر الاستيقاظ', text: 'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَمَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ', target: 1, source: 'صحيح البخاري • 6312'),
];

class DhikrCard extends StatefulWidget {
  const DhikrCard({super.key, required this.entry, required this.store, required this.quran});
  final DhikrEntry entry;
  final LocalStore store;
  final QuranRepository quran;

  @override
  State<DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends State<DhikrCard> {
  int _count = 0;
  bool _loaded = false;

  String get _key {
    final now = DateTime.now();
    return 'dhikr_${now.year}-${now.month}-${now.day}_${widget.entry.id}';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await widget.store.getInt(_key);
    if (mounted) setState(() { _count = value.clamp(0, widget.entry.target).toInt(); _loaded = true; });
  }

  Future<void> _increment() async {
    if (_count >= widget.entry.target) return;
    final next = _count + 1;
    setState(() => _count = next);
    await widget.store.setValue(_key, '$next');
  }

  @override
  Widget build(BuildContext context) {
    final verses = widget.entry.verses.map((ref) => widget.quran.verse(ref.$1, ref.$2)!.text).toList();
    final completed = _count >= widget.entry.target;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(widget.entry.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
          if (completed) const Chip(avatar: Icon(Icons.check_circle, size: 15, color: emerald), label: Text('اكتمل', style: TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact),
        ]),
        const SizedBox(height: 8),
        if (widget.entry.text != null) Text(widget.entry.text!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, height: 1.9, fontWeight: FontWeight.w500)),
        if (verses.isNotEmpty) Text(verses.join('\n'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 2, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text(widget.entry.source, style: const TextStyle(fontSize: 10, color: Colors.grey))),
          Text('$_count / ${widget.entry.target}', style: const TextStyle(fontWeight: FontWeight.bold, color: emerald)),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: _loaded ? _count / widget.entry.target : 0, minHeight: 5, borderRadius: BorderRadius.circular(8), color: emerald, backgroundColor: emerald.withValues(alpha: 0.12)),
        const SizedBox(height: 9),
        FilledButton.icon(
          onPressed: _loaded && !completed ? _increment : null,
          icon: Icon(completed ? Icons.check_rounded : Icons.add_rounded),
          label: Text(completed ? 'اكتمل الذكر' : 'تسبيح • ${widget.entry.target - _count} متبقية'),
          style: FilledButton.styleFrom(backgroundColor: emerald, foregroundColor: Colors.white),
        ),
      ])),
    );
  }
}

void _push(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

class MoreTab extends StatelessWidget {
  const MoreTab({super.key, required this.store, required this.quran, required this.darkMode, required this.onThemeChanged, required this.onOpenReader});
  final LocalStore store;
  final QuranRepository quran;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final void Function(int, [int]) onOpenReader;

  @override
  Widget build(BuildContext context) {
    final items = <_MoreItem>[
      _MoreItem('الأحاديث', Icons.auto_stories_rounded, () => _push(context, HadithPage())),
      _MoreItem('المسبحة', Icons.fingerprint_rounded, () => _push(context, TasbeehPage(store: store))),
      _MoreItem('القبلة', Icons.explore_rounded, () => _push(context, QiblaPage(store: store, darkMode: darkMode, onThemeChanged: onThemeChanged))),
      _MoreItem('مواقيت الصلاة', Icons.access_time_rounded, () => _push(context, PrayerPage(store: store, darkMode: darkMode, onThemeChanged: onThemeChanged))),
      _MoreItem('خطط الختمة', Icons.flag_rounded, () => _push(context, KhatmaPage(store: store))),
      _MoreItem('حاسبة الزكاة', Icons.calculate_rounded, () => _push(context, ZakatPage())),
      _MoreItem('إحصائياتي', Icons.insights_rounded, () => _push(context, StatsPage(store: store))),
      _MoreItem('المحفوظات', Icons.bookmarks_rounded, () => _push(context, SavedPage(store: store, quran: quran, onOpenReader: onOpenReader))),
      _MoreItem('الإعدادات', Icons.settings_rounded, () => _push(context, SettingsPage(store: store, darkMode: darkMode, onThemeChanged: onThemeChanged))),
    ];
    return ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 22), children: [
      const Text('المزيد', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      const Text('أدواتك اليومية في مكان واحد', style: TextStyle(color: Colors.grey, fontSize: 12)),
      const SizedBox(height: 17),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.55),
        itemBuilder: (context, index) {
          final item = items[index];
          return Card(child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: item.onTap,
            child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(item.icon, size: 25, color: emerald),
              const SizedBox(height: 9),
              Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 3),
              const Text('افتح القسم', style: TextStyle(fontSize: 10, color: Colors.grey)),
            ])),
          ));
        },
      ),
      const SizedBox(height: 18),
      Card(child: Padding(padding: const EdgeInsets.all(15), child: Row(children: [
        const Icon(Icons.shield_outlined, color: gold, size: 25),
        const SizedBox(width: 10),
        const Expanded(child: Text('تُحفظ العلامات والإعدادات والإحصائيات محليًا على جهازك.', style: TextStyle(fontSize: 11, height: 1.5))),
      ]))),
    ]);
  }
}

class _MoreItem {
  const _MoreItem(this.title, this.icon, this.onTap);
  final String title;
  final IconData icon;
  final VoidCallback onTap;
}

class HadithPage extends StatelessWidget {
  HadithPage({super.key});

  final List<HadithEntry> entries = const [
    HadithEntry('لا يؤمن أحدكم حتى يحب لأخيه ما يحب لنفسه.', 'أنس بن مالك رضي الله عنه', 'صحيح البخاري (13)، وصحيح مسلم (45)', 'متفق عليه'),
    HadithEntry('من كان يؤمن بالله واليوم الآخر فليقل خيرًا أو ليصمت.', 'أبو هريرة رضي الله عنه', 'صحيح البخاري (6018)، وصحيح مسلم (47)', 'متفق عليه'),
    HadithEntry('الكلمة الطيبة صدقة.', 'أبو هريرة رضي الله عنه', 'صحيح البخاري (2989)، وصحيح مسلم (1009)', 'متفق عليه'),
    HadithEntry('أحب الأعمال إلى الله أدومها وإن قل.', 'عائشة رضي الله عنها', 'صحيح البخاري (6464)، وصحيح مسلم (783)', 'متفق عليه'),
    HadithEntry('يسروا ولا تعسروا، وبشروا ولا تنفروا.', 'أنس بن مالك رضي الله عنه', 'صحيح البخاري (69)، وصحيح مسلم (1734)', 'متفق عليه'),
    HadithEntry('الطهور شطر الإيمان.', 'أبو مالك الأشعري رضي الله عنه', 'صحيح مسلم (223)', 'صحيح'),
    HadithEntry('الدين النصيحة. قلنا: لمن؟ قال: لله ولكتابه ولرسوله ولأئمة المسلمين وعامتهم.', 'تميم الداري رضي الله عنه', 'صحيح مسلم (55)', 'صحيح'),
    HadithEntry('من لا يرحم لا يُرحم.', 'أبو هريرة رضي الله عنه', 'صحيح البخاري (5997)، وصحيح مسلم (2318)', 'متفق عليه'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأحاديث النبوية')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: gold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(15)), child: const Text('مختارات قصيرة من الصحيحين وصحيح مسلم. أرقام الأحاديث وفق الترقيم الشائع وقد تختلف باختلاف الطبعات.', style: TextStyle(fontSize: 11, height: 1.6))),
        const SizedBox(height: 12),
        for (var i = 0; i < entries.length; i++) Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [const Icon(Icons.format_quote_rounded, color: gold), const SizedBox(width: 7), Text('حديث ${i + 1}', style: const TextStyle(fontWeight: FontWeight.bold, color: emerald))]),
            const SizedBox(height: 9),
            Text(entries[i].text, style: const TextStyle(fontSize: 20, height: 1.8, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Text('الراوي: ${entries[i].narrator}', style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 4),
            Text('المصدر: ${entries[i].source}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 4),
            Align(alignment: Alignment.centerLeft, child: Chip(label: Text(entries[i].grade, style: const TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact)),
          ])),
        ),
      ]),
    );
  }
}

class HadithEntry {
  const HadithEntry(this.text, this.narrator, this.source, this.grade);
  final String text;
  final String narrator;
  final String source;
  final String grade;
}

class TasbeehPage extends StatefulWidget {
  const TasbeehPage({super.key, required this.store});
  final LocalStore store;

  @override
  State<TasbeehPage> createState() => _TasbeehPageState();
}

class _TasbeehPageState extends State<TasbeehPage> {
  int _count = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await widget.store.getInt('tasbeeh_count');
    if (mounted) setState(() { _count = value; _loaded = true; });
  }

  Future<void> _increment() async {
    setState(() => _count++);
    await widget.store.setValue('tasbeeh_count', '$_count');
  }

  Future<void> _reset() async {
    setState(() => _count = 0);
    await widget.store.setValue('tasbeeh_count', '0');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المسبحة الإلكترونية'), actions: [IconButton(onPressed: _reset, tooltip: 'تصفير العداد', icon: const Icon(Icons.refresh_rounded))]),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        const Text('اضغط للزيادة، ويُحفظ العدد تلقائيًا', style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 32),
        Container(
          width: 210, height: 210,
          decoration: BoxDecoration(shape: BoxShape.circle, color: emerald, border: Border.all(color: gold, width: 5), boxShadow: [BoxShadow(color: emerald.withValues(alpha: 0.20), blurRadius: 25, spreadRadius: 3)]),
          child: Material(color: Colors.transparent, shape: const CircleBorder(), child: InkWell(
            customBorder: const CircleBorder(), onTap: _loaded ? _increment : null,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.fingerprint_rounded, color: Color(0xFFE4D3A7), size: 42),
              const SizedBox(height: 9),
              Text('$_count', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 42)),
              const Text('تسبيحة', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          )),
        ),
        const SizedBox(height: 25),
        OutlinedButton.icon(onPressed: _reset, icon: const Icon(Icons.restart_alt_rounded), label: const Text('إعادة العداد')),
      ]))),
    );
  }
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key, required this.store, required this.darkMode, required this.onThemeChanged});
  final LocalStore store;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  double? _lat;
  double? _lon;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final lat = await widget.store.getValue('latitude');
    final lon = await widget.store.getValue('longitude');
    if (mounted) setState(() { _lat = double.tryParse(lat ?? ''); _lon = double.tryParse(lon ?? ''); });
  }

  @override
  Widget build(BuildContext context) {
    final ready = _lat != null && _lon != null;
    final bearing = ready ? IslamicCalculations.qiblaBearing(_lat!, _lon!) : 0.0;
    return Scaffold(
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: ready ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('اتجاه الكعبة من الشمال الجغرافي', style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 24),
        Container(width: 260, height: 260, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 2), color: emerald.withValues(alpha: 0.06)), child: Stack(alignment: Alignment.center, children: [
          const Positioned(top: 12, child: Text('N', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
          Transform.rotate(angle: bearing * math.pi / 180, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.navigation_rounded, size: 92, color: emerald),
            const SizedBox(height: 3),
            const Icon(Icons.mosque_rounded, size: 25, color: gold),
          ])),
          const Positioned(bottom: 13, child: Text('اتجاه القبلة', style: TextStyle(fontSize: 11, color: Colors.grey))),
        ])),
        const SizedBox(height: 20),
        Text('${bearing.toStringAsFixed(1)}°', style: const TextStyle(fontSize: 35, fontWeight: FontWeight.w900, color: emerald)),
        const Text('زاوية الاتجاه من الشمال', style: TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 19),
        const Text('هذا سهم حسابي ثابت، وليس بوصلة مغناطيسية حيّة. استعمل بوصلة الهاتف/اتجاه الشمال للتحقق ميدانيًا.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, height: 1.6, color: Colors.grey)),
        const SizedBox(height: 12),
        TextButton.icon(onPressed: () => _push(context, SettingsPage(store: widget.store, darkMode: widget.darkMode, onThemeChanged: widget.onThemeChanged)).then((_) => _load()), icon: const Icon(Icons.edit_location_alt_outlined), label: const Text('تعديل الإحداثيات')),
      ]) : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.explore_outlined, size: 65, color: gold),
        const SizedBox(height: 15),
        const Text('أدخل موقعك أولًا', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('يُحسب اتجاه القبلة على الجهاز ولا نطلب إذن الموقع.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 18),
        FilledButton(onPressed: () => _push(context, SettingsPage(store: widget.store, darkMode: widget.darkMode, onThemeChanged: widget.onThemeChanged)).then((_) => _load()), child: const Text('إعداد الموقع')),
      ]))),
    );
  }
}

class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key, required this.store, required this.darkMode, required this.onThemeChanged});
  final LocalStore store;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  double? _lat;
  double? _lon;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lat = await widget.store.getValue('latitude');
    final lon = await widget.store.getValue('longitude');
    if (mounted) setState(() { _lat = double.tryParse(lat ?? ''); _lon = double.tryParse(lon ?? ''); _now = DateTime.now(); });
  }

  @override
  Widget build(BuildContext context) {
    final ready = _lat != null && _lon != null;
    final schedule = ready ? IslamicCalculations.prayerTimes(_now, _lat!, _lon!) : null;
    return Scaffold(
      appBar: AppBar(title: const Text('مواقيت الصلاة')),
      body: !ready ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('لم تُحدّد إحداثيات المدينة بعد.'),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => _push(context, SettingsPage(store: widget.store, darkMode: widget.darkMode, onThemeChanged: widget.onThemeChanged)).then((_) => _load()), child: const Text('إعداد الموقع')),
      ])) : schedule!.moments.isEmpty ? const Center(child: Text('تعذر حساب المواقيت لهذا الموقع الجغرافي.')) : ListView(padding: const EdgeInsets.all(18), children: [
        Card(child: Padding(padding: const EdgeInsets.all(17), child: Column(children: [
          const Icon(Icons.access_time_filled_rounded, color: gold, size: 34),
          const SizedBox(height: 7),
          Text('${_now.year}/${_now.month}/${_now.day}', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 3),
          const Text('الحساب محلي على الجهاز دون اتصال', style: TextStyle(color: Colors.grey, fontSize: 11)),
        ]))),
        const SizedBox(height: 12),
        for (final moment in schedule.moments) Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(backgroundColor: emerald.withValues(alpha: 0.1), child: Icon(_prayerIcon(moment.name), color: emerald, size: 20)),
            title: Text(moment.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: Text(_time(moment.time), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(height: 8),
        const Text('المعادلة المدمجة: الشروق -0.833°، الفجر -18°، العشاء -17°، والعصر ظلّ واحد. قد تختلف النتائج عن التقاويم الرسمية.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 10, height: 1.5)),
        Center(child: TextButton.icon(onPressed: () => _push(context, SettingsPage(store: widget.store, darkMode: widget.darkMode, onThemeChanged: widget.onThemeChanged)).then((_) => _load()), icon: const Icon(Icons.location_on_outlined), label: const Text('تعديل الموقع'))),
      ]),
    );
  }
}

IconData _prayerIcon(String name) => switch (name) {
  'الفجر' => Icons.nightlight_round,
  'الشروق' => Icons.wb_twilight_rounded,
  'الظهر' => Icons.wb_sunny_rounded,
  'العصر' => Icons.wb_sunny_rounded,
  'المغرب' => Icons.wb_twilight_rounded,
  _ => Icons.nights_stay_rounded,
};

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.store, required this.darkMode, required this.onThemeChanged});
  final LocalStore store;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _lat = TextEditingController();
  late final TextEditingController _lon = TextEditingController();
  late bool _dark = widget.darkMode;
  double _fontSize = 27;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lat = await widget.store.getValue('latitude');
    final lon = await widget.store.getValue('longitude');
    final size = await widget.store.getDouble('quran_font_size', fallback: 27);
    if (!mounted) return;
    setState(() {
      _lat.text = lat ?? '';
      _lon.text = lon ?? '';
      _fontSize = size.clamp(20, 42).toDouble();
    });
  }

  @override
  void dispose() {
    _lat.dispose();
    _lon.dispose();
    super.dispose();
  }

  Future<void> _saveCoordinates() async {
    final lat = double.tryParse(_lat.text.trim().replaceAll(',', '.'));
    final lon = double.tryParse(_lon.text.trim().replaceAll(',', '.'));
    if (lat == null || lon == null || lat < -90 || lat > 90 || lon < -180 || lon > 180) {
      setState(() => _message = 'أدخل خط عرض بين -90 و90 وخط طول بين -180 و180.');
      return;
    }
    await widget.store.setValue('latitude', '$lat');
    await widget.store.setValue('longitude', '$lon');
    if (mounted) setState(() => _message = 'تم حفظ الموقع على جهازك.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Card(child: SwitchListTile(
          value: _dark,
          onChanged: (value) { setState(() => _dark = value); widget.store.setValue('dark_mode', '$value'); widget.onThemeChanged(value); },
          secondary: Icon(_dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: gold),
          title: const Text('الوضع الليلي', style: TextStyle(fontWeight: FontWeight.bold)),
          subtitle: const Text('تبديل المظهر الفاتح والداكن', style: TextStyle(fontSize: 11)),
        )),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('موقع المدينة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 5),
          const Text('تُستخدم الإحداثيات لحساب الصلاة والقبلة محليًا. لا يتم إرسالها لأي خادم.', style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.5)),
          const SizedBox(height: 13),
          TextField(controller: _lat, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'خط العرض Latitude', hintText: 'مثال: 15.6')),
          const SizedBox(height: 9),
          TextField(controller: _lon, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'خط الطول Longitude', hintText: 'مثال: 32.5')),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: _saveCoordinates, icon: const Icon(Icons.save_rounded), label: const Text('حفظ الإحداثيات')),
          if (_message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_message!, style: const TextStyle(fontSize: 11, color: emerald))),
        ]))),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('حجم خط المصحف', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Slider(value: _fontSize, min: 20, max: 42, divisions: 22, label: _fontSize.round().toString(), onChanged: (value) { setState(() => _fontSize = value); widget.store.setValue('quran_font_size', '$value'); }),
          Text('معاينة الخط العربي', textAlign: TextAlign.center, style: TextStyle(fontSize: _fontSize, height: 1.7)),
        ]))),
        const SizedBox(height: 12),
        Card(child: const Padding(padding: EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('الخصوصية والمحتوى', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          SizedBox(height: 8),
          Text('لا يحتاج التطبيق إلى إذن الإنترنت أو الموقع. القرآن مضمّن داخل التطبيق، وتُحفظ بياناتك محليًا. مصدر نص المصحف: Tanzil Project، الإصدار العثماني 1.1 (CC BY 3.0). رابط المصدر: https://tanzil.net/ . النسخ الاحتياطي والاستعادة غير متاحين في هذه النسخة.', style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.7)),
        ]))),
        const SizedBox(height: 15),
        const Center(child: Text('TARTIL • ترتيل • الإصدار 1.0.0', style: TextStyle(color: Colors.grey, fontSize: 10))),
      ]),
    );
  }
}

class KhatmaPage extends StatefulWidget {
  const KhatmaPage({super.key, required this.store});
  final LocalStore store;

  @override
  State<KhatmaPage> createState() => _KhatmaPageState();
}

class _KhatmaPageState extends State<KhatmaPage> {
  final _daysController = TextEditingController(text: '30');
  int _pages = 0;
  int _days = 30;
  bool _loaded = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final pages = await widget.store.getInt('khatma_pages');
    final days = await widget.store.getInt('khatma_days', fallback: 30);
    if (mounted) setState(() { _pages = pages.clamp(0, 604).toInt(); _days = days.clamp(1, 365).toInt(); _daysController.text = '$_days'; _loaded = true; });
  }

  Future<void> _saveDays() async {
    final value = int.tryParse(_daysController.text);
    if (value == null || value < 1 || value > 365) return;
    setState(() => _days = value);
    await widget.store.setValue('khatma_days', '$value');
  }

  Future<void> _addPage() async {
    if (_pages >= 604) return;
    setState(() => _pages++);
    await widget.store.setValue('khatma_pages', '$_pages');
  }

  Future<void> _reset() async {
    setState(() => _pages = 0);
    await widget.store.setValue('khatma_pages', '0');
  }

  @override
  void dispose() { _daysController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final perDay = (604 / _days).ceil();
    final progress = _pages / 604;
    return Scaffold(appBar: AppBar(title: const Text('خطة ختم القرآن')), body: ListView(padding: const EdgeInsets.all(18), children: [
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('حدد مدة الختمة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 5),
        const Text('الخطة مبنية على مصحف المدينة ذي 604 صفحات.', style: TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 13),
        Row(children: [
          Expanded(child: TextField(controller: _daysController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الأيام'))),
          const SizedBox(width: 10),
          FilledButton(onPressed: _saveDays, child: const Text('حفظ')),
        ]),
        const SizedBox(height: 12),
        Text('المعدل المقترح: $perDay صفحة يوميًا', style: const TextStyle(color: emerald, fontWeight: FontWeight.bold)),
      ]))),
      const SizedBox(height: 13),
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
        const Text('تقدم الختمة', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        SizedBox(width: 170, height: 170, child: Stack(alignment: Alignment.center, children: [
          SizedBox.expand(child: CircularProgressIndicator(value: _loaded ? progress : 0, strokeWidth: 11, backgroundColor: emerald.withValues(alpha: 0.12), color: emerald)),
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${(progress * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 32)), Text('$_pages / 604 صفحة', style: const TextStyle(color: Colors.grey, fontSize: 11))]),
        ])),
        const SizedBox(height: 17),
        FilledButton.icon(onPressed: _loaded && _pages < 604 ? _addPage : null, icon: const Icon(Icons.add_rounded), label: const Text('سجّل إنجاز صفحة')),
        TextButton(onPressed: _reset, child: const Text('إعادة تعيين التقدم')),
        if (_pages == 604) const Text('أتممت الخطة، تقبّل الله منك.', style: TextStyle(color: emerald, fontWeight: FontWeight.bold)),
      ]))),
      const SizedBox(height: 10),
      const Text('هذا منظم شخصي للقراءة فقط، ولا يقيس قبول العبادة أو قيمتها.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 10)),
    ]));
  }
}

class ZakatPage extends StatefulWidget {
  const ZakatPage({super.key});
  @override
  State<ZakatPage> createState() => _ZakatPageState();
}

class _ZakatPageState extends State<ZakatPage> {
  final _amount = TextEditingController();
  double? _result;

  @override
  void dispose() { _amount.dispose(); super.dispose(); }

  void _calculate() {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    setState(() => _result = amount == null || !amount.isFinite || amount < 0 ? null : amount * 0.025);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('حاسبة الزكاة')), body: ListView(padding: const EdgeInsets.all(18), children: [
      Card(child: Padding(padding: const EdgeInsets.all(17), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('حساب 2.5٪', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 6),
        const Text('أدخل المال الخاضع للزكاة بعد التأكد بنفسك من بلوغ النصاب ومرور الحول.', style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.6)),
        const SizedBox(height: 13),
        TextField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'المبلغ', hintText: 'مثال: 100000')),
        const SizedBox(height: 11),
        FilledButton(onPressed: _calculate, child: const Text('احسب مقدار 2.5٪')),
        if (_result != null) Padding(padding: const EdgeInsets.only(top: 17), child: Container(width: double.infinity, padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: emerald.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(15)), child: Column(children: [const Text('الناتج الحسابي', style: TextStyle(color: Colors.grey, fontSize: 11)), const SizedBox(height: 5), Text(_result!.toStringAsFixed(2), style: const TextStyle(fontSize: 28, color: emerald, fontWeight: FontWeight.w900))]))),
      ]))),
      const SizedBox(height: 12),
      const Text('هذه عملية حسابية فقط؛ لا تحسب النصاب أو خصومات الديون أو اختلاف أنواع الأموال. اسأل جهة علمية موثوقة عن حالتك قبل إخراج الزكاة.', style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.7)),
    ]));
  }
}

class StatsPage extends StatefulWidget {
  const StatsPage({super.key, required this.store});
  final LocalStore store;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  Map<String, int> _week = {};
  Map<String, int> _month = {};
  int _streak = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final week = await widget.store.getRecentActivity(days: 7);
    final month = await widget.store.getRecentActivity(days: 30);
    final streak = await widget.store.getStreak();
    if (mounted) setState(() { _week = week; _month = month; _streak = streak; });
  }

  @override
  Widget build(BuildContext context) {
    final weeklyTotal = _week.values.fold<int>(0, (sum, value) => sum + value);
    final monthlyTotal = _month.values.fold<int>(0, (sum, value) => sum + value);
    return Scaffold(appBar: AppBar(title: const Text('إحصائياتي')), body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(18), children: [
      Row(children: [
        Expanded(child: _StatTile(title: 'أيام الاستمرارية', value: '$_streak', icon: Icons.local_fire_department_rounded)),
        const SizedBox(width: 10),
        Expanded(child: _StatTile(title: 'آيات خلال 7 أيام', value: '$weeklyTotal', icon: Icons.menu_book_rounded)),
      ]),
      const SizedBox(height: 11),
      _StatTile(title: 'آيات خلال 30 يومًا', value: '$monthlyTotal', icon: Icons.auto_graph_rounded),
      const SizedBox(height: 16),
      const Text('آخر 7 أيام', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      const SizedBox(height: 9),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        for (var i = 6; i >= 0; i--) _ActivityBar(date: DateTime.now().subtract(Duration(days: i)), count: _week[_dayString(DateTime.now().subtract(Duration(days: i)))] ?? 0),
      ]))),
      const SizedBox(height: 14),
      const Text('تعكس الأرقام الآيات التي فتحتها أو سجّلتها داخل التطبيق فقط، وليست مقياسًا للعبادة أو قبولها.', style: TextStyle(color: Colors.grey, fontSize: 10, height: 1.6)),
    ])));
  }
}

class _ActivityBar extends StatelessWidget {
  const _ActivityBar({required this.date, required this.count});
  final DateTime date;
  final int count;

  @override
  Widget build(BuildContext context) {
    const days = ['اث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
    final max = 25.0;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
      SizedBox(width: 34, child: Text(days[date.weekday - 1], style: const TextStyle(fontSize: 10, color: Colors.grey))),
      Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: (count / max).clamp(0, 1).toDouble(), minHeight: 9, color: emerald, backgroundColor: emerald.withValues(alpha: 0.10)))),
      const SizedBox(width: 9),
      SizedBox(width: 24, child: Text('$count', textAlign: TextAlign.end, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
    ]));
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.title, required this.value, required this.icon});
  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(child: Padding(padding: const EdgeInsets.all(15), child: Row(children: [
      Icon(icon, color: gold, size: 26),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: emerald)), Text(title, style: const TextStyle(color: Colors.grey, fontSize: 10))])),
    ])));
  }
}

class SavedPage extends StatefulWidget {
  const SavedPage({super.key, required this.store, required this.quran, required this.onOpenReader});
  final LocalStore store;
  final QuranRepository quran;
  final void Function(int, [int]) onOpenReader;

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('المحفوظات'), bottom: TabBar(controller: _tabs, tabs: const [Tab(text: 'العلامات المرجعية'), Tab(text: 'المفضلة')])), body: TabBarView(controller: _tabs, children: [
      _SavedList(store: widget.store, quran: widget.quran, kind: 'bookmark', onOpenReader: widget.onOpenReader),
      _SavedList(store: widget.store, quran: widget.quran, kind: 'favorite', onOpenReader: widget.onOpenReader),
    ]));
  }
}

class _SavedList extends StatelessWidget {
  const _SavedList({required this.store, required this.quran, required this.kind, required this.onOpenReader});
  final LocalStore store;
  final QuranRepository quran;
  final String kind;
  final void Function(int, [int]) onOpenReader;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: store.getMarks(kind),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final rows = snapshot.data!;
        if (rows.isEmpty) return const Center(child: Text('لا توجد عناصر محفوظة بعد.'));
        return ListView.separated(padding: const EdgeInsets.all(16), itemCount: rows.length, separatorBuilder: (_, __) => const SizedBox(height: 7), itemBuilder: (context, index) {
          final row = rows[index];
          final s = row['surah'] as int;
          final a = row['ayah'] as int;
          final verse = quran.verse(s, a)!;
          return Card(child: ListTile(
            title: Text('${quran.byNumber(s).name} • الآية $a', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text(verse.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.6)),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: () => onOpenReader(s, a),
          ));
        });
      },
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 10)),
    ]);
  }
}

class QuickAction extends StatelessWidget {
  const QuickAction({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: emerald, size: 25),
      const SizedBox(height: 7),
      Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
    ])));
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 45});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(color: emerald, borderRadius: BorderRadius.circular(size * 0.32), border: Border.all(color: gold, width: 1.5)),
      child: Icon(Icons.menu_book_rounded, color: const Color(0xFFE9D8AF), size: size * 0.56),
    );
  }
}

class NumberMedallion extends StatelessWidget {
  const NumberMedallion({super.key, required this.number, this.size = 40});
  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(width: size, height: size, decoration: BoxDecoration(color: emerald.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(size * 0.3), border: Border.all(color: gold.withValues(alpha: 0.8))), child: Center(child: Text('$number', style: TextStyle(color: emerald, fontSize: size * 0.32, fontWeight: FontWeight.w900))));
  }
}

String _time(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _formatDuration(Duration duration) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final hours = safe.inHours.toString().padLeft(2, '0');
  final minutes = (safe.inMinutes % 60).toString().padLeft(2, '0');
  return '$hours:$minutes';
}

String _dayString(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
