// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:typed_data';
import 'package:audio_meta/audio_meta.dart';
import 'package:hertzhound/hertzhound.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const projectUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://uayydykiiwydqecussvf.supabase.co');
const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: 'sb_publishable_aAQiHiSCvCNXB17TVTPQZQ_od8IR39b');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: projectUrl, publishableKey: publishableKey);
  runApp(const MitaAdminApp());
}

class MitaAdminApp extends StatelessWidget {
  const MitaAdminApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mita Admin',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6657D9)),
      scaffoldBackgroundColor: const Color(0xFFF6F7FB),
      cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE9EAF1)))),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xFFF8F9FC), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
    ),
    builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox.shrink()),
    home: const AuthGate(),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}
class _AuthGateState extends State<AuthGate> {
  final db = Supabase.instance.client;
  StreamSubscription<AuthState>? subscription;
  Session? session;
  Future<bool>? adminCheck;
  @override
  void initState() {
    super.initState();
    session = db.auth.currentSession;
    if (session != null) adminCheck = _check();
    subscription = db.auth.onAuthStateChange.listen((event) {
      if (!mounted) return;
      setState(() {
        session = event.session;
        adminCheck = event.session == null ? null : _check();
      });
    });
  }
  Future<bool> _check() async => await db.rpc('admin_is_current_user') == true;
  @override
  void dispose() { subscription?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (session == null) return const LoginPage();
    return FutureBuilder<bool>(
      future: adminCheck,
      builder: (context, state) {
        if (state.connectionState != ConnectionState.done) return const _WaitPage();
        if (state.hasError) return const _DeniedPage(message: 'تابع بررسی نقش مدیر وجود ندارد یا قابل اجرا نیست. migration دسترسی پنل را اجرا کنید.');
        if (state.data != true) return const _DeniedPage(message: 'این حساب نقش مدیر Mita را ندارد.');
        return const AdminShell();
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool obscure = true;
  String? error;
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) { setState(() => error = 'ایمیل و رمز عبور را وارد کنید.'); return; }
    setState(() { loading = true; error = null; });
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: email.text.trim().toLowerCase(), password: password.text);
    } on AuthException catch (e) {
      final value = e.message.toLowerCase();
      setState(() => error = value.contains('invalid login') ? 'ایمیل یا رمز عبور اشتباه است.' : value.contains('email not confirmed') ? 'ایمیل حساب تأیید نشده است.' : 'ورود انجام نشد. اطلاعات حساب را بررسی کنید.');
    } catch (_) { setState(() => error = 'ارتباط با سرور برقرار نشد.'); }
    finally { if (mounted) setState(() => loading = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 430),
      child: Card(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _Brand(),
        const SizedBox(height: 24),
        Text('ورود به پنل مدیریت', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        const Text('با حساب مدیر Mita وارد شوید.', style: TextStyle(color: Color(0xFF7C8192))),
        const SizedBox(height: 22),
        TextField(controller: email, textDirection: TextDirection.ltr, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'ایمیل', prefixIcon: Icon(Icons.email_outlined))),
        const SizedBox(height: 12),
        TextField(controller: password, textDirection: TextDirection.ltr, obscureText: obscure, onSubmitted: (_) => login(), decoration: InputDecoration(labelText: 'رمز عبور', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.red))),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: loading ? null : login, icon: loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.login), label: const Text('ورود امن')),
      ]))),
    )),
  );
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 46, height: 46, decoration: BoxDecoration(color: const Color(0xFF6657D9), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.spa_rounded, color: Colors.white, size: 27)),
    const SizedBox(width: 12),
    const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('MITA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)), Text('ADMIN CONSOLE', style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: Color(0xFF7C8192)))]),
  ]);
}
class _WaitPage extends StatelessWidget {
  const _WaitPage();
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 14), Text('در حال بررسی دسترسی مدیریتی...')])));
}
class _DeniedPage extends StatelessWidget {
  const _DeniedPage({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Card(child: SizedBox(width: 440, child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.admin_panel_settings_outlined, size: 48, color: Color(0xFF6657D9)),
    const SizedBox(height: 14), Text('دسترسی محدود است', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10), Text(message, textAlign: TextAlign.center),
    const SizedBox(height: 20), FilledButton.tonal(onPressed: () => Supabase.instance.client.auth.signOut(), child: const Text('خروج از حساب')),
  ]))))));
}

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}
class _AdminShellState extends State<AdminShell> {
  int index = 0;
  final titles = const ['نمای کلی', 'گزارش تعاملات', 'مدیریت محتوا', 'کاربران', 'سفارش‌ها', 'خریدهای Myket'];
  final icons = const [Icons.dashboard_outlined, Icons.analytics_outlined, Icons.library_books_outlined, Icons.people_alt_outlined, Icons.receipt_long_outlined, Icons.shopping_bag_outlined];
  final pages = const [OverviewPage(), EngagementAnalyticsPage(), CatalogPage(), UsersPage(), OrdersPage(), PurchasesPage()];
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final menu = ListView(padding: const EdgeInsets.all(14), children: [
      const Padding(padding: EdgeInsets.all(8), child: _Brand()),
      const SizedBox(height: 24),
      for (var i = 0; i < titles.length; i++)
        ListTile(selected: index == i, selectedTileColor: const Color(0xFFEDEBFF), selectedColor: const Color(0xFF5949C6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), leading: Icon(icons[i]), title: Text(titles[i], style: const TextStyle(fontWeight: FontWeight.w600)), onTap: () => setState(() => index = i)),
      const Divider(height: 30),
      ListTile(leading: const Icon(Icons.logout), title: const Text('خروج'), onTap: () => Supabase.instance.client.auth.signOut()),
    ]);
    return Scaffold(
      drawer: wide ? null : Drawer(child: SafeArea(child: menu)),
      body: Row(children: [
        if (wide) Container(width: 255, decoration: const BoxDecoration(color: Colors.white, border: Border(left: BorderSide(color: Color(0xFFE9EAF1)))), child: SafeArea(child: menu)),
        Expanded(child: Column(children: [
          Container(height: 72, padding: const EdgeInsets.symmetric(horizontal: 20), decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Color(0xFFE9EAF1)))), child: Row(children: [
            if (!wide) Builder(builder: (c) => IconButton(onPressed: () => Scaffold.of(c).openDrawer(), icon: const Icon(Icons.menu))),
            Expanded(child: Text(titles[index], style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
            const Icon(Icons.circle, size: 8, color: Color(0xFF219A61)), const SizedBox(width: 7), const Text('اتصال امن', style: TextStyle(fontSize: 12, color: Color(0xFF18794E))),
          ])),
          Expanded(child: IndexedStack(index: index, children: pages)),
        ])),
      ]),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(padding: const EdgeInsets.all(22), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1450), child: child)));
}
class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(10), child: child));
}
class _Field extends StatelessWidget {
  const _Field(this.controller, this.label, {this.ltr = false, this.lines = 1, this.keyboard});
  final TextEditingController controller;
  final String label;
  final bool ltr;
  final int lines;
  final TextInputType? keyboard;
  @override
  Widget build(BuildContext context) => TextField(controller: controller, textDirection: ltr ? TextDirection.ltr : TextDirection.rtl, maxLines: lines, keyboardType: keyboard, decoration: InputDecoration(labelText: label));
}
class _RowItem extends StatelessWidget {
  const _RowItem({required this.title, required this.subtitle, required this.status, this.edit, this.delete});
  final String title, subtitle, status;
  final VoidCallback? edit, delete;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), child: Row(children: [
    Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFEDEBFF), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.article_outlined, color: Color(0xFF6657D9), size: 19)),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 3), Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF858A99)), maxLines: 2, overflow: TextOverflow.ellipsis)])),
    const SizedBox(width: 8),
    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFF0F1F6), borderRadius: BorderRadius.circular(20)), child: Text(status, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700))),
    if (edit != null) IconButton(onPressed: edit, tooltip: 'ویرایش / جزئیات', icon: const Icon(Icons.edit_outlined, size: 18)),
    if (delete != null) IconButton(onPressed: delete, tooltip: 'حذف', icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18)),
  ]));
}
class _Error extends StatelessWidget {
  const _Error(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(message)));
}
String _error(Object? e) {
  if (e is PostgrestException) {
    if (e.code == '42501') return 'مجوز لازم وجود ندارد؛ نقش مدیر و RLS را بررسی کنید.';
    if (e.code == '23505') return 'این شناسه قبلاً ثبت شده است.';
    if (e.code == '23503') return 'این مورد به اطلاعات دیگری متصل است و قابل حذف نیست.';
    return 'خطای دیتابیس: ' + e.message;
  }
  if (e is StorageException) return 'خطای فایل: ' + e.message;
  return 'عملیات انجام نشد. اتصال یا مجوز دسترسی را بررسی کنید.';
}
String _date(dynamic value) {
  final d = DateTime.tryParse(value?.toString() ?? '');
  if (d == null) return '—';
  return d.year.toString() + '/' + d.month.toString().padLeft(2, '0') + '/' + d.day.toString().padLeft(2, '0');
}
String _type(dynamic value) {
  switch (value?.toString()) {
    case 'quote': return 'متن انگیزشی';
    case 'mantra': return 'مانترا';
    case 'audio': return 'صوت';
    case 'meditation': return 'مدیتیشن';
    default: return 'محتوا';
  }
}

const Map<String, IconData> _catalogIcons = {
  'self_improvement': Icons.self_improvement,
  'spa': Icons.spa,
  'favorite': Icons.favorite,
  'favorite_border': Icons.favorite_border,
  'psychology': Icons.psychology,
  'lightbulb': Icons.lightbulb,
  'wb_sunny': Icons.wb_sunny,
  'nightlight': Icons.nightlight,
  'dark_mode': Icons.dark_mode,
  'bolt': Icons.bolt,
  'auto_awesome': Icons.auto_awesome,
  'stars': Icons.stars,
  'flag': Icons.flag,
  'emoji_events': Icons.emoji_events,
  'fitness_center': Icons.fitness_center,
  'menu_book': Icons.menu_book,
  'headphones': Icons.headphones,
  'music_note': Icons.music_note,
  'graphic_eq': Icons.graphic_eq,
  'volunteer_activism': Icons.volunteer_activism,
  'groups': Icons.groups,
  'person': Icons.person,
  'school': Icons.school,
  'work': Icons.work,
  'self_care': Icons.health_and_safety,
  'water_drop': Icons.water_drop,
  'local_florist': Icons.local_florist,
  'air': Icons.air,
  'check_circle': Icons.check_circle,
  'schedule': Icons.schedule,
};

Future<String?> _chooseCatalogIcon(BuildContext context, String? current) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('انتخاب آیکون'),
      content: SizedBox(
        width: 440,
        height: 370,
        child: GridView.count(
          crossAxisCount: 4,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: _catalogIcons.entries.map((entry) {
            final selected = entry.key == current;
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.pop(dialogContext, entry.key),
              child: Container(
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFEDEBFF) : const Color(0xFFF7F7FA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? const Color(0xFF6657D9) : const Color(0xFFE9EAF1)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(entry.value, size: 27, color: const Color(0xFF6657D9)),
                    const SizedBox(height: 5),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Text(entry.key, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9)),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, '__clear__'), child: const Text('حذف انتخاب')),
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن')),
      ],
    ),
  ).then((value) => value);
}

Widget _catalogIconField(String? value, VoidCallback onPressed) => OutlinedButton.icon(
  onPressed: onPressed,
  icon: Icon(_catalogIcons[value] ?? Icons.category_outlined),
  label: Text(value == null || value.isEmpty ? 'انتخاب آیکون' : 'آیکون: $value'),
);

class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});
  @override
  State<OverviewPage> createState() => _OverviewPageState();
}
class _OverviewPageState extends State<OverviewPage> {
  late Future<List<int>> future;
  @override
  void initState() { super.initState(); future = load(); }
  Future<List<int>> load() async {
    final db = Supabase.instance.client;
    final r = await Future.wait([
      db.from('profiles').select('id'),
      db.from('categories').select('id'),
      db.from('subcategories').select('id'),
      db.from('content_items').select('id'),
      db.from('orders').select('id'),
      db.from('purchases').select('id'),
    ]);
    return r.map((x) => (x as List).length).toList();
  }
  @override
  Widget build(BuildContext context) => _Frame(child: FutureBuilder<List<int>>(future: future, builder: (context, state) {
    if (state.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (state.hasError) return _Error(_error(state.error));
    final v = state.data!;
    final cards = [
      ('کاربران ثبت‌شده', v[0], Icons.people_alt_outlined, const Color(0xFF6657D9)),
      ('دسته‌ها', v[1], Icons.category_outlined, const Color(0xFF4387D8)),
      ('موضوع‌ها', v[2], Icons.account_tree_outlined, const Color(0xFF68758C)),
      ('محتوا', v[3], Icons.library_books_outlined, const Color(0xFF1E9B83)),
      ('سفارش‌ها', v[4], Icons.receipt_long_outlined, const Color(0xFFE69A35)),
      ('خریدهای ثبت‌شده', v[5], Icons.shopping_bag_outlined, const Color(0xFFB05AC7)),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('سلام، مدیر Mita 👋', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
      const SizedBox(height: 7), const Text('وضعیت محتوا، کاربران و فروش را از اینجا مدیریت کن.', style: TextStyle(color: Color(0xFF777D8E))),
      const SizedBox(height: 22),
      LayoutBuilder(builder: (context, c) {
        final n = c.maxWidth > 1100 ? 4 : c.maxWidth > 650 ? 2 : 1;
        return GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: n, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: n == 1 ? 4.2 : 2.4, children: cards.map((x) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: x.$4.withValues(alpha: .1), borderRadius: BorderRadius.circular(13)), child: Icon(x.$3, color: x.$4)),
          const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(x.$1, style: const TextStyle(color: Color(0xFF777D8E), fontSize: 12)), Text(x.$2.toString(), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900))])),
        ])))).toList());
      }),
      const SizedBox(height: 18),
      const _Card(child: Padding(padding: EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ماژول‌های مدیریتی', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
        ListTile(leading: Icon(Icons.library_books_outlined), title: Text('کتابخانه محتوا'), subtitle: Text('دسته‌بندی، موضوع، متن، مانترا و فایل صوتی')),
        ListTile(leading: Icon(Icons.account_tree_outlined), title: Text('موضوع‌ها و دسترسی'), subtitle: Text('تعیین رایگان یا پولی بودن موضوع و شناسه فروش Myket')),
        ListTile(leading: Icon(Icons.receipt_long_outlined), title: Text('سفارش‌ها و خریدها'), subtitle: Text('مشاهده وضعیت سفارش و تأیید خرید Myket')),
      ]))),
    ]);
  }));
}


class EngagementAnalyticsPage extends StatelessWidget {
  const EngagementAnalyticsPage({super.key});
  @override
  Widget build(BuildContext context) => _Frame(child: _Card(child: Padding(
    padding: const EdgeInsets.all(22),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [
        Icon(Icons.analytics_outlined, color: Color(0xFF6657D9), size: 28),
        SizedBox(width: 10),
        Expanded(child: Text('گزارش تعاملات کاربران', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
      ]),
      const SizedBox(height: 14),
      const Text(
        'در ساختار فعلی دیتابیس، رویدادهای خام ابری بازنشسته شده‌اند و جدول‌های تجمیعی تعامل فقط اطلاعات همان کاربر واردشده را از طریق RLS نمایش می‌دهند. تابع get_user_engagement_report نیز گزارش شخصی کاربر است و برای گزارش سراسری مدیر طراحی نشده است.',
        style: TextStyle(height: 1.8),
      ),
      const SizedBox(height: 10),
      const Text(
        'برای جلوگیری از نمایش آمار ناقص یا اطلاعات حساب مدیر به‌جای آمار کل کاربران، این صفحه تا زمان ارائه یک RPC امن و مخصوص گزارش مدیریتی غیرفعال است.',
        style: TextStyle(color: Color(0xFF777D8E), height: 1.8),
      ),
    ]),
  )));
}

class _AudioDurationInfo {
  final Duration duration;
  final bool exact;
  const _AudioDurationInfo(this.duration, this.exact);
}

Future<_AudioDurationInfo> _detectAudioDuration(Uint8List bytes) async {
  final probe = sniffBytes(bytes, fileLength: bytes.length);
  Duration? duration = probe.duration;
  var exact = probe.isDurationExact;
  if (duration == null || !exact) {
    try {
      final metadata = AudioMeta(bytes);
      final fallback = metadata.duration;
      if (fallback > Duration.zero) {
        duration = fallback;
        exact = false;
      }
    } catch (_) {}
  }
  if (duration == null || duration.inMilliseconds <= 0) {
    throw Exception('مدت زمان این فایل از روی اطلاعات صوتی قابل تشخیص نیست.');
  }
  return _AudioDurationInfo(duration, exact);
}

String _formatAudioDuration(Duration value) {
  final hours = value.inHours;
  final minutes = value.inMinutes.remainder(60);
  final seconds = value.inSeconds.remainder(60);
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return hours.toString().padLeft(2, '0') + ':' + mm + ':' + ss;
  return mm + ':' + ss;
}

String _formatFileSize(int bytes) {
  if (bytes >= 1024 * 1024) return (bytes / (1024 * 1024)).toStringAsFixed(1) + ' MB';
  if (bytes >= 1024) return (bytes / 1024).toStringAsFixed(1) + ' KB';
  return bytes.toString() + ' B';
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  bool busy = false;
  List<Map<String,dynamic>> categories = [], subs = [], items = [];
  Map<String,dynamic>? selectedCategory;
  Map<String,dynamic>? selectedSubcategory;

  @override
  void initState() { super.initState(); refresh(); }

  void message(String text, [bool bad = false]) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? Colors.red.shade700 : null));

  Future<void> refresh() async {
    setState(() => busy = true);
    try {
      final db = Supabase.instance.client;
      final r = await Future.wait([
        db.from('categories').select().order('display_order'),
        db.from('subcategories').select('*,categories(title)').order('display_order'),
        db.from('content_items').select('*,categories(title),subcategories(title),audio_assets(id,object_path,duration_seconds)').order('created_at', ascending: false),
      ]);
      if (!mounted) return;
      final nextCategories = (r[0] as List).cast<Map<String,dynamic>>();
      final nextSubs = (r[1] as List).cast<Map<String,dynamic>>();
      final nextItems = (r[2] as List).cast<Map<String,dynamic>>();
      setState(() {
        categories = nextCategories; subs = nextSubs; items = nextItems;
        if (selectedCategory != null) {
          final matches = categories.where((x) => x['id'] == selectedCategory!['id']).toList();
          selectedCategory = matches.isEmpty ? null : matches.first;
        }
        if (selectedCategory == null) selectedSubcategory = null;
        if (selectedSubcategory != null && !subs.any((x) => x['id'] == selectedSubcategory!['id'])) selectedSubcategory = null;
      });
    } catch (e) { message(_error(e), true); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> editCategory([Map<String,dynamic>? row]) async {
    final title = TextEditingController(text: row?['title']?.toString() ?? '');
    final slug = TextEditingController(text: row?['slug']?.toString() ?? '');
    final desc = TextEditingController(text: row?['description']?.toString() ?? '');
    String? iconKey = row?['icon_key']?.toString() ?? 'self_improvement';
    final order = TextEditingController(text: (row?['display_order'] ?? 0).toString());
    var published = row?['is_published'] == true;
    final ok = await showDialog<bool>(context: context, builder: (dc) => StatefulBuilder(builder: (c, setD) => AlertDialog(
      title: Text(row == null ? 'دسته جدید' : 'ویرایش دسته'),
      content: SizedBox(width: 470, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        _Field(title,'عنوان'), const SizedBox(height: 9), _Field(slug,'شناسه انگلیسی (slug)',ltr:true),
        const SizedBox(height: 9), _Field(desc,'توضیحات',lines:2), const SizedBox(height: 9),
        _catalogIconField(iconKey, () async { final picked = await _chooseCatalogIcon(c, iconKey); if (picked != null) setD(() => iconKey = picked == '__clear__' ? null : picked); }), const SizedBox(height: 9),
        _Field(order,'ترتیب نمایش',ltr:true,keyboard:TextInputType.number),
        SwitchListTile(value: published, onChanged: (v) => setD(() => published = v), title: const Text('انتشار در اپ')),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(dc,false), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(dc,true), child: const Text('ذخیره'))],
    )));
    if (ok == true) {
      try {
        final data = {'title':title.text.trim(),'slug':slug.text.trim(),'description':desc.text.trim(),'icon_key':iconKey,'display_order':int.tryParse(order.text) ?? 0,'is_published':published};
        if (row == null) { await Supabase.instance.client.from('categories').insert(data); } else { await Supabase.instance.client.from('categories').update(data).eq('id',row['id']); }
        await refresh();
      } catch(e) { message(_error(e),true); }
    }
    title.dispose(); slug.dispose(); desc.dispose(); order.dispose();
  }
  Future<void> editSub([Map<String,dynamic>? row]) async {
    if (categories.isEmpty) return;
    final title = TextEditingController(text: row?['title']?.toString() ?? '');
    final slug = TextEditingController(text: row?['slug']?.toString() ?? '');
    final desc = TextEditingController(text: row?['description']?.toString() ?? '');
    final order = TextEditingController(text: (row?['display_order'] ?? 0).toString());
    final sku = TextEditingController(text: row?['sku']?.toString() ?? '');
    final priceDisplay = TextEditingController(text: row?['price_display']?.toString() ?? '');
    final currency = TextEditingController(text: row?['currency']?.toString() ?? 'IRR');
    var iconKey = row?['icon_key']?.toString();
    var category = (row?['category_id'] ?? categories.first['id']).toString();
    var accessLevel = row?['access_level']?.toString() ?? 'free';
    var published = row?['is_published'] == true;
    final ok = await showDialog<bool>(context: context, builder: (dc) => StatefulBuilder(builder: (c,setD) => AlertDialog(
      title: Text(row == null ? 'موضوع جدید' : 'ویرایش موضوع'),
      content: SizedBox(width: 470, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(
          initialValue: category,
          decoration: const InputDecoration(labelText: 'دسته'),
          items: categories.map((x) => DropdownMenuItem(value: x['id'].toString(), child: Text(x['title'].toString()))).toList(),
          onChanged: (v) { if (v != null) setD(() => category = v); },
        ),
        const SizedBox(height: 9),
        _Field(title, 'عنوان'),
        const SizedBox(height: 9),
        _Field(slug, 'شناسه انگلیسی', ltr: true),
        const SizedBox(height: 9),
        _Field(desc, 'توضیحات', lines: 2),
        const SizedBox(height: 9),
        _catalogIconField(iconKey, () async {
          final picked = await _chooseCatalogIcon(c, iconKey);
          if (picked != null) setD(() => iconKey = picked == '__clear__' ? null : picked);
        }),
        const SizedBox(height: 9),
        DropdownButtonFormField<String>(
          initialValue: accessLevel,
          decoration: const InputDecoration(labelText: 'سطح دسترسی موضوع'),
          items: const [
            DropdownMenuItem(value: 'free', child: Text('رایگان')),
            DropdownMenuItem(value: 'paid', child: Text('پولی / نیازمند خرید')),
          ],
          onChanged: (v) { if (v != null) setD(() => accessLevel = v); },
        ),
        if (accessLevel == 'paid') ...[
          const SizedBox(height: 9),
          _Field(sku, 'SKU خرید Myket', ltr: true),
          const SizedBox(height: 9),
          _Field(priceDisplay, 'قیمت نمایشی'),
          const SizedBox(height: 9),
          _Field(currency, 'واحد پول', ltr: true),
        ],
        const SizedBox(height: 9),
        _Field(order, 'ترتیب نمایش', ltr: true, keyboard: TextInputType.number),
        SwitchListTile(value: published, onChanged: (v) => setD(() => published = v), title: const Text('انتشار در اپ')),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dc, false), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(dc, true), child: const Text('ذخیره')),
      ],
    )));
    if (ok == true) {
      try {
        final data = {
          'category_id': category,
          'title': title.text.trim(),
          'slug': slug.text.trim(),
          'description': desc.text.trim(),
          'icon_key': iconKey,
          'display_order': int.tryParse(order.text) ?? 0,
          'is_published': published,
          'access_level': accessLevel,
          'sku': accessLevel == 'paid' && sku.text.trim().isNotEmpty ? sku.text.trim() : null,
          'price_display': accessLevel == 'paid' && priceDisplay.text.trim().isNotEmpty ? priceDisplay.text.trim() : null,
          'currency': accessLevel == 'paid' && currency.text.trim().isNotEmpty ? currency.text.trim().toUpperCase() : null,
        };
        if (row == null) {
          await Supabase.instance.client.from('subcategories').insert(data);
        } else {
          await Supabase.instance.client.from('subcategories').update(data).eq('id', row['id']);
        }
        await refresh();
      } catch (e) {
        message(_error(e), true);
      }
    }
    title.dispose();
    slug.dispose();
    desc.dispose();
    order.dispose();
    sku.dispose();
    priceDisplay.dispose();
    currency.dispose();
  }
  Future<void> editContent([Map<String,dynamic>? row]) async {
    if (categories.isEmpty) return;
    final title = TextEditingController(text: row?['title']?.toString() ?? '');
    final legacy = TextEditingController(text: row?['legacy_key']?.toString() ?? '');
    final body = TextEditingController(text: row?['body']?.toString() ?? '');
    final desc = TextEditingController(text: row?['description']?.toString() ?? '');
    final order = TextEditingController(text: (row?['display_order'] ?? 0).toString());

    final currentAudioAssets = (row?['audio_assets'] as List?)
        ?.whereType<Map<String, dynamic>>().toList() ?? <Map<String, dynamic>>[];
    final currentAudio = currentAudioAssets.isEmpty ? null : currentAudioAssets.first;
    final currentAudioPath = currentAudio?['object_path']?.toString();
    final currentDuration = int.tryParse(currentAudio?['duration_seconds']?.toString() ?? '');
    var detectedDurationSeconds = currentDuration;
    var durationIsExact = currentDuration != null;
    var detectingAudio = false;
    var uploadingAudio = false;
    var uploadProgress = 0.0;
    var uploadSentBytes = 0;
    var uploadTotalBytes = 0;
    String? audioDurationError;

    var iconKey = row?['icon_key']?.toString();
    var category = (row?['category_id'] ?? categories.first['id']).toString();
    var subcategory = row?['subcategory_id']?.toString();
    var type = row?['content_type']?.toString() ?? 'quote';
    var published = row?['is_published'] == true;
    PlatformFile? audio;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dc) => StatefulBuilder(builder: (c, setD) {
        final filtered = subs.where((item) => item['category_id'].toString() == category).toList();
        if (subcategory != null && !filtered.any((item) => item['id'].toString() == subcategory)) {
          subcategory = null;
        }
        final audioType = type == 'audio' || type == 'meditation';
        final fileLabel = audio != null
            ? 'جایگزینی: ' + audio!.name
            : currentAudioPath != null ? 'جایگزینی فایل صوتی فعلی' : 'انتخاب فایل صوتی';

        return AlertDialog(
          title: Text(row == null ? 'محتوای جدید' : 'ویرایش محتوا'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _Field(title, 'عنوان'),
                const SizedBox(height: 9),
                _Field(legacy, 'شناسه قدیمی اپ (اختیاری)', ltr: true),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'نوع محتوا'),
                  items: const [
                    DropdownMenuItem(value: 'quote', child: Text('متن انگیزشی')),
                    DropdownMenuItem(value: 'mantra', child: Text('مانترا')),
                    DropdownMenuItem(value: 'audio', child: Text('صوت')),
                    DropdownMenuItem(value: 'meditation', child: Text('مدیتیشن')),
                  ],
                  onChanged: (value) { if (value != null) setD(() => type = value); },
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'دسته'),
                  items: categories.map((item) => DropdownMenuItem(
                    value: item['id'].toString(),
                    child: Text(item['title'].toString()),
                  )).toList(),
                  onChanged: (value) {
                    if (value != null) setD(() { category = value; subcategory = null; });
                  },
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  initialValue: subcategory,
                  decoration: const InputDecoration(labelText: 'موضوع (اختیاری)'),
                  items: [
                    const DropdownMenuItem<String>(value: null, child: Text('بدون موضوع')),
                    ...filtered.map((item) => DropdownMenuItem(
                      value: item['id'].toString(),
                      child: Text(item['title'].toString()),
                    )),
                  ],
                  onChanged: (value) => setD(() => subcategory = value),
                ),
                const SizedBox(height: 9),
                _Field(body, 'متن / توضیحات', lines: 4),
                const SizedBox(height: 9),
                _Field(desc, 'توضیحات کوتاه', lines: 2),
                const SizedBox(height: 9),
                _catalogIconField(iconKey, () async {
                  final picked = await _chooseCatalogIcon(c, iconKey);
                  if (picked != null) setD(() => iconKey = picked == '__clear__' ? null : picked);
                }),
                const SizedBox(height: 9),
                _Field(order, 'ترتیب نمایش', ltr: true, keyboard: TextInputType.number),
                if (audioType) ...[
                  const SizedBox(height: 16),
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text('فایل صوتی', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: detectingAudio || uploadingAudio ? null : () async {
                      try {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: const ['mp3', 'm4a', 'aac', 'ogg', 'wav'],
                          withData: true,
                          allowMultiple: false,
                        );
                        if (result == null || result.files.isEmpty) return;
                        final picked = result.files.first;
                        final bytes = picked.bytes;
                        if (bytes == null || bytes.isEmpty) throw Exception('خواندن فایل انتخاب‌شده ممکن نیست.');
                        if (bytes.length > 100 * 1024 * 1024) throw Exception('حداکثر حجم مجاز فایل صوتی ۱۰۰ مگابایت است.');
                        setD(() {
                          audio = picked;
                          detectingAudio = true;
                          detectedDurationSeconds = null;
                          durationIsExact = false;
                          audioDurationError = null;
                        });
                        final detected = await _detectAudioDuration(bytes);
                        setD(() {
                          detectedDurationSeconds = (detected.duration.inMilliseconds / 1000).round();
                          durationIsExact = detected.exact;
                        });
                      } catch (error) {
                        setD(() {
                          audioDurationError = _error(error);
                          detectedDurationSeconds = null;
                        });
                      } finally {
                        setD(() => detectingAudio = false);
                      }
                    },
                    icon: const Icon(Icons.audio_file_outlined),
                    label: Text(fileLabel),
                  ),
                  if (detectingAudio) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 4),
                    const Text('در حال خواندن مدت زمان فایل...', style: TextStyle(fontSize: 11)),
                  ],
                  if (audio == null && currentAudioPath != null) ...[
                    const SizedBox(height: 8),
                    Text('فایل فعلی: ' + currentAudioPath.split('/').last, textAlign: TextAlign.center),
                  ],
                  if (audio != null) ...[
                    const SizedBox(height: 8),
                    Text('فایل انتخاب‌شده: ' + audio!.name, textAlign: TextAlign.center),
                    Text('حجم فایل: ' + _formatFileSize(audio!.size), style: const TextStyle(fontSize: 12, color: Color(0xFF858A99))),
                  ],
                  if (detectedDurationSeconds != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.timer_outlined, size: 18, color: Color(0xFF6657D9)),
                        const SizedBox(width: 6),
                        Text(
                          'مدت زمان: ' + _formatAudioDuration(Duration(seconds: detectedDurationSeconds!)) +
                              (durationIsExact ? '' : ' (تخمینی)'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                  if (uploadingAudio) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    const Icon(Icons.cloud_upload_outlined, color: Color(0xFF6657D9), size: 19),
                    const SizedBox(width: 7),
                    const Expanded(child: Text('در حال آپلود فایل صوتی به فضای ذخیره‌سازی...', style: TextStyle(fontWeight: FontWeight.w700))),
                    Text(uploadTotalBytes > 0 ? (uploadProgress * 100).round().toString() + '%' : 'در حال ارسال', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF6657D9))),
                  ]),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: uploadTotalBytes > 0 ? uploadProgress : null, minHeight: 8, borderRadius: BorderRadius.circular(8)),
                  const SizedBox(height: 5),
                  Text(
                    uploadTotalBytes > 0
                      ? _formatFileSize(uploadSentBytes) + ' از ' + _formatFileSize(uploadTotalBytes)
                      : 'در حال برقراری ارتباط...',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF858A99)),
                  ),
                ],
                if (audioDurationError != null) ...[
                    const SizedBox(height: 8),
                    Text(audioDurationError!, style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
                  ],
                  const SizedBox(height: 4),
                  const Text(
                    'مدت زمان به‌صورت خودکار از اطلاعات خود فایل خوانده می‌شود؛ نیازی به ورود دستی نیست.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Color(0xFF858A99)),
                  ),
                ],
                SwitchListTile(
                  value: published,
                  onChanged: (value) => setD(() => published = value),
                  title: const Text('انتشار در اپ'),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dc, false), child: const Text('انصراف')),
            FilledButton(onPressed: detectingAudio || uploadingAudio ? null : () => Navigator.pop(dc, true), child: const Text('ذخیره محتوا')),
          ],
        );
      }),
    );

    if (ok == true) {
      final audioType = type == 'audio' || type == 'meditation';
      if (audioType && audio == null && currentAudio == null) {
        message('برای محتوای صوتی باید یک فایل انتخاب کنی.', true);
      } else if (audio != null && detectedDurationSeconds == null) {
        message('مدت زمان فایل تشخیص داده نشده است؛ فایل دیگری انتخاب کن.', true);
      } else {
        final db = Supabase.instance.client;
        final data = {
          'title': title.text.trim(),
          'legacy_key': legacy.text.trim().isEmpty ? null : legacy.text.trim(),
          'content_type': type,
          'category_id': category,
          'subcategory_id': subcategory,
          'body': body.text.trim(),
          'description': desc.text.trim(),
          'icon_key': iconKey,
          'display_order': int.tryParse(order.text) ?? 0,
          'is_published': published,
        };

        String? id;
        String? uploadedPath;
        String? oldPath;
        var createdItem = false;
        var contentUpdated = false;
        Map<String, dynamic>? rollbackData;

        try {
          if (audio != null && mounted) {
            setState(() {
              uploadingAudio = true;
              uploadProgress = 0;
              uploadSentBytes = 0;
              // The Supabase Storage SDK does not expose browser upload progress.
              // Keep the indicator indeterminate until the server confirms success.
              uploadTotalBytes = 0;
            });
          }
          if (row == null) {
            final inserted = await db.from('content_items').insert(data).select('id').single();
            id = inserted['id'].toString();
            createdItem = true;
          } else {
            id = row['id'].toString();
            rollbackData = {
              for (final key in data.keys)
                if (row.containsKey(key)) key: row[key],
            };
            await db.from('content_items').update(data).eq('id', id);
            contentUpdated = true;
          }

          if (audioType && audio != null) {
            final bytes = audio!.bytes!;
            final extension = (audio!.extension ?? '').toLowerCase();
            final mime = switch (extension) {
              'mp3' => 'audio/mpeg',
              'm4a' => 'audio/mp4',
              'aac' => 'audio/aac',
              'ogg' => 'audio/ogg',
              'wav' => 'audio/wav',
              _ => throw Exception('فرمت فایل صوتی پشتیبانی نمی‌شود.'),
            };
            final safeName = audio!.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
            final path = id + '/' + DateTime.now().microsecondsSinceEpoch.toString() + '_' + safeName;

            // Use Supabase's Storage client instead of a hand-built REST request.
            // The SDK handles auth, URL encoding and browser-specific transport/CORS.
            await db.storage.from('private-audio').uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(contentType: mime, upsert: false),
            );
            if (mounted) {
              setState(() {
                uploadSentBytes = bytes.length;
                uploadTotalBytes = bytes.length;
                uploadProgress = 1.0;
              });
            }
            uploadedPath = path;

            final existingAssets = (await db
                .from('audio_assets')
                .select('id,object_path')
                .eq('content_item_id', id)
                .order('created_at'))
                .cast<Map<String, dynamic>>();

            final assetData = {
              'content_item_id': id,
              'bucket_id': 'private-audio',
              'object_path': path,
              'mime_type': mime,
              'duration_seconds': detectedDurationSeconds,
              'file_size_bytes': bytes.length,
            };

            if (existingAssets.isEmpty) {
              await db.from('audio_assets').insert(assetData);
            } else {
              oldPath = existingAssets.first['object_path']?.toString();
              await db.from('audio_assets').update(assetData).eq('id', existingAssets.first['id']);
            }

            if (oldPath != null && oldPath != path) {
              try {
                final references = await db
                    .from('audio_assets')
                    .select('id')
                    .eq('bucket_id', 'private-audio')
                    .eq('object_path', oldPath);
                if ((references as List).isEmpty) await db.storage.from('private-audio').remove([oldPath]);
              } catch (_) {}
            }
          }

          await refresh();
          if (mounted) setState(() => uploadingAudio = false);
          message(audio != null ? 'آپلود فایل صوتی ۱۰۰٪ تکمیل شد و اطلاعات آن ذخیره شد.' : 'محتوا با موفقیت ذخیره شد.');
        } catch (error) {
          if (uploadedPath != null) {
            try { await db.storage.from('private-audio').remove([uploadedPath]); } catch (_) {}
          }
          if (createdItem && id != null) {
            try { await db.from('content_items').delete().eq('id', id); } catch (_) {}
          } else if (contentUpdated && id != null && rollbackData != null && rollbackData.isNotEmpty) {
            try { await db.from('content_items').update(rollbackData).eq('id', id); } catch (_) {}
          }
          if (mounted) setState(() => uploadingAudio = false);
          message(_error(error), true);
        }
      }
    }

    title.dispose();
    legacy.dispose();
    body.dispose();
    desc.dispose();
    order.dispose();
  }

  Future<void> delete(String table,Map<String,dynamic> row)async{
    final yes=await showDialog<bool>(context:context,builder:(dc)=>AlertDialog(title:const Text('حذف مورد'),content:Text('«'+row['title'].toString()+'» حذف شود؟'),actions:[TextButton(onPressed:()=>Navigator.pop(dc,false),child:const Text('انصراف')),FilledButton.tonal(onPressed:()=>Navigator.pop(dc,true),child:const Text('حذف'))]));
    if(yes!=true)return;
    try{await Supabase.instance.client.from(table).delete().eq('id',row['id']);await refresh();}catch(e){message(_error(e),true);}
  }

  List<Map<String,dynamic>> get visibleSubs => selectedCategory == null ? [] : subs.where((x) => x['category_id'].toString() == selectedCategory!['id'].toString()).toList();
  List<Map<String,dynamic>> get visibleItems => selectedCategory == null ? [] : items.where((x) {
    if (x['category_id'].toString() != selectedCategory!['id'].toString()) return false;
    if (selectedSubcategory != null) return x['subcategory_id']?.toString() == selectedSubcategory!['id'].toString();
    return x['subcategory_id'] == null;
  }).toList();

  Widget _sectionHeader(String title, String subtitle, VoidCallback add, String addLabel) => Row(children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
      const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: Color(0xFF858A99), fontSize: 12)),
    ])),
    IconButton(onPressed: refresh, tooltip: 'بروزرسانی', icon: const Icon(Icons.refresh)),
    FilledButton.icon(onPressed: add, icon: const Icon(Icons.add), label: Text(addLabel)),
  ]);

  Widget _iconFor(String? key, IconData fallback) => Container(
    width: 44, height: 44,
    decoration: BoxDecoration(color: const Color(0xFFEDEBFF), borderRadius: BorderRadius.circular(13)),
    child: Icon(_catalogIcons[key] ?? fallback, color: const Color(0xFF6657D9)),
  );

  Widget _catalogTile({
    required String title, required String subtitle, required String status,
    required IconData icon, String? iconKey, required VoidCallback open,
    required VoidCallback edit, required VoidCallback delete,
  }) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          _iconFor(iconKey, icon), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4), Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF858A99))),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFF0F1F6), borderRadius: BorderRadius.circular(20)), child: Text(status, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700))),
          IconButton(onPressed: edit, tooltip: 'ویرایش', icon: const Icon(Icons.edit_outlined, size: 18)),
          IconButton(onPressed: delete, tooltip: 'حذف', icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18)),
          const Icon(Icons.chevron_left, color: Color(0xFF8A8FA0)),
        ]),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final level = selectedCategory == null ? 0 : selectedSubcategory == null ? 1 : 2;
    final title = level == 0 ? 'دسته‌بندی‌ها' : level == 1 ? 'موضوع‌های «${selectedCategory!['title']}»' : 'محتوای «${selectedSubcategory!['title']}»';
    final addLabel = level == 0 ? 'دسته جدید' : level == 1 ? 'موضوع جدید' : 'محتوای جدید';
    return _Frame(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        if (level > 0) IconButton(onPressed: () => setState(() { if (selectedSubcategory != null) { selectedSubcategory = null; } else { selectedCategory = null; } }), icon: const Icon(Icons.arrow_forward), tooltip: 'بازگشت'),
        Expanded(child: Text('مدیریت محتوا', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 5, crossAxisAlignment: WrapCrossAlignment.center, children: [
        TextButton(onPressed: () => setState(() { selectedCategory = null; selectedSubcategory = null; }), child: const Text('دسته‌ها')),
        if (selectedCategory != null) ...[
          const Icon(Icons.chevron_left, size: 17),
          TextButton(onPressed: () => setState(() => selectedSubcategory = null), child: Text(selectedCategory!['title'].toString())),
        ],
        if (selectedSubcategory != null) ...[
          const Icon(Icons.chevron_left, size: 17), Text(selectedSubcategory!['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ]),
      const SizedBox(height: 12),
      _sectionHeader(title, level == 0 ? 'یک دسته را انتخاب کن تا موضوع‌های آن نمایش داده شوند.' : level == 1 ? 'یک موضوع را انتخاب کن تا محتواهای داخل آن را ببینی.' : 'محتواهای این موضوع را مدیریت کن.', () { if (level == 0) { editCategory(); } else if (level == 1) { editSub(); } else { editContent(); } }, addLabel),
      if (busy) const LinearProgressIndicator(),
      const SizedBox(height: 10),
      if (level == 0) ...[
        if (categories.isEmpty && !busy) const _Error('هنوز دسته‌ای ثبت نشده است.'),
        ...categories.map((r) => _catalogTile(
          title: r['title'].toString(), subtitle: r['slug'].toString() + ' • ترتیب ' + r['display_order'].toString(),
          status: r['is_published'] == true ? 'منتشر' : 'پیش‌نویس', icon: Icons.category_outlined, iconKey: r['icon_key']?.toString(),
          open: () => setState(() { selectedCategory = r; selectedSubcategory = null; }),
          edit: () => editCategory(r), delete: () => delete('categories', r),
        )),
      ] else if (level == 1) ...[
        if (visibleSubs.isEmpty && !busy) const _Error('برای این دسته هنوز موضوعی ثبت نشده است.'),
        ...visibleSubs.map((r) => _catalogTile(
          title: r['title'].toString(), subtitle: r['slug'].toString() + ' • ' + ((r['description'] ?? 'بدون توضیحات').toString()),
          status: r['is_published'] == true ? 'منتشر' : 'پیش‌نویس', icon: Icons.account_tree_outlined, iconKey: r['icon_key']?.toString(),
          open: () => setState(() => selectedSubcategory = r),
          edit: () => editSub(r), delete: () => delete('subcategories', r),
        )),
      ] else ...[
        if (visibleItems.isEmpty && !busy) const _Error('هنوز محتوایی در این موضوع ثبت نشده است.'),
        ...visibleItems.map((r) => _catalogTile(
          title: r['title'].toString(),
          subtitle: _type(r['content_type']) + ((((r['audio_assets'] as List?) ?? []).isNotEmpty) ? ' • فایل صوتی متصل' : ''),
          status: r['is_published'] == true ? 'منتشر' : 'پیش‌نویس', icon: Icons.article_outlined, iconKey: r['icon_key']?.toString(),
          open: () => editContent(r), edit: () => editContent(r), delete: () => delete('content_items', r),
        )),
      ],
    ]));
  }
}

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});
  @override
  State<UsersPage> createState() => _UsersPageState();
}
class _UsersPageState extends State<UsersPage> {
  late Future<List<Map<String,dynamic>>> future;
  @override
  void initState() { super.initState(); future = load(); }
  Future<List<Map<String,dynamic>>> load() async =>
      (await Supabase.instance.client.rpc('admin_list_users')).cast<Map<String,dynamic>>();
  @override
  Widget build(BuildContext context) => _Frame(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Expanded(child: Text('کاربران', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
      IconButton(onPressed: () => setState(() => future = load()), icon: const Icon(Icons.refresh)),
    ]),
    FutureBuilder<List<Map<String,dynamic>>>(future: future, builder: (context, state) {
      if (state.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (state.hasError) return _Error(_error(state.error));
      return _Card(child: Column(children: (state.data ?? []).map((user) => _RowItem(
        title: user['display_name']?.toString().trim().isNotEmpty == true ? user['display_name'].toString() : 'کاربر بدون نام',
        subtitle: (user['email'] ?? 'بدون ایمیل').toString() + ' • زبان: ' + (user['locale'] ?? '—').toString() + ' • ' + (user['role'] ?? 'user').toString() + ' • ' + _date(user['created_at']),
        status: 'کاربر',
        edit: () => showDialog<void>(context: context, builder: (dc) => AlertDialog(
          title: const Text('شناسه کاربر'),
          content: SelectableText(user['user_id'].toString()),
          actions: [TextButton(onPressed: () => Navigator.pop(dc), child: const Text('بستن'))],
        )),
      )).toList()));
    }),
  ]));
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}
class _OrdersPageState extends State<OrdersPage> {
  late Future<List<Map<String,dynamic>>> future;
  @override
  void initState() { super.initState(); future = load(); }
  Future<List<Map<String,dynamic>>> load() async => (await Supabase.instance.client
      .from('orders')
      .select('id,user_id,subcategory_id,store,sku,status,created_at,subcategories(title)')
      .order('created_at', ascending: false)
      .limit(300)).cast<Map<String,dynamic>>();
  @override
  Widget build(BuildContext context) => _Frame(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Expanded(child: Text('سفارش‌ها', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
      IconButton(onPressed: () => setState(() => future = load()), icon: const Icon(Icons.refresh)),
    ]),
    FutureBuilder<List<Map<String,dynamic>>>(future: future, builder: (context, state) {
      if (state.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (state.hasError) return _Error(_error(state.error));
      return _Card(child: Column(children: (state.data ?? []).map((order) {
        final subcategory = order['subcategories'] as Map?;
        return _RowItem(
          title: subcategory?['title']?.toString() ?? order['sku']?.toString() ?? 'سفارش',
          subtitle: 'کاربر: ' + order['user_id'].toString() + ' • فروشگاه: ' + (order['store'] ?? '—').toString() + ' • SKU: ' + (order['sku'] ?? '—').toString() + ' • ' + _date(order['created_at']),
          status: (order['status'] ?? '—').toString(),
          edit: () => showDialog<void>(context: context, builder: (dc) => AlertDialog(
            title: const Text('جزئیات سفارش'),
            content: SelectableText('شناسه: ' + order['id'].toString() + '\\nکاربر: ' + order['user_id'].toString() + '\\nموضوع: ' + (subcategory?['title']?.toString() ?? order['subcategory_id'].toString()) + '\\nSKU: ' + order['sku'].toString() + '\\nفروشگاه: ' + order['store'].toString() + '\\nوضعیت: ' + order['status'].toString()),
            actions: [TextButton(onPressed: () => Navigator.pop(dc), child: const Text('بستن'))],
          )),
        );
      }).toList()));
    }),
  ]));
}

class PurchasesPage extends StatefulWidget {
  const PurchasesPage({super.key});
  @override
  State<PurchasesPage> createState() => _PurchasesPageState();
}
class _PurchasesPageState extends State<PurchasesPage> {
  late Future<List<Map<String,dynamic>>> future;
  @override
  void initState() { super.initState(); future = load(); }
  Future<List<Map<String,dynamic>>> load() async => (await Supabase.instance.client
      .from('purchases')
      .select('id,user_id,order_id,subcategory_id,store,store_order_id,verification_status,verified_at,transaction_reference,amount,currency,transaction_status,raw_status,transaction_recorded_at,created_at,subcategories(title)')
      .order('created_at', ascending: false)
      .limit(300)).cast<Map<String,dynamic>>();
  @override
  Widget build(BuildContext context) => _Frame(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Expanded(child: Text('خریدهای Myket', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900))),
      IconButton(onPressed: () => setState(() => future = load()), icon: const Icon(Icons.refresh)),
    ]),
    FutureBuilder<List<Map<String,dynamic>>>(future: future, builder: (context, state) {
      if (state.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (state.hasError) return _Error(_error(state.error));
      return _Card(child: Column(children: (state.data ?? []).map((purchase) {
        final subcategory = purchase['subcategories'] as Map?;
        final amount = purchase['amount']?.toString();
        final currency = purchase['currency']?.toString() ?? '';
        return _RowItem(
          title: subcategory?['title']?.toString() ?? 'خرید موضوع',
          subtitle: 'کاربر: ' + purchase['user_id'].toString() + ' • مبلغ: ' + (amount ?? '—') + (currency.isEmpty ? '' : ' ' + currency) + ' • ' + _date(purchase['created_at']),
          status: (purchase['verification_status'] ?? '—').toString(),
          edit: () => showDialog<void>(context: context, builder: (dc) => AlertDialog(
            title: const Text('جزئیات خرید Myket'),
            content: SelectableText(
              'شناسه خرید: ' + purchase['id'].toString() +
              '\\nشناسه سفارش: ' + purchase['order_id'].toString() +
              '\\nشناسه کاربر: ' + purchase['user_id'].toString() +
              '\\nموضوع: ' + (subcategory?['title']?.toString() ?? purchase['subcategory_id'].toString()) +
              '\\nوضعیت تأیید: ' + purchase['verification_status'].toString() +
              '\\nزمان تأیید: ' + (purchase['verified_at']?.toString() ?? '—') +
              '\\nوضعیت تراکنش: ' + (purchase['transaction_status']?.toString() ?? '—') +
              '\\nوضعیت خام فروشگاه: ' + (purchase['raw_status']?.toString() ?? '—') +
              '\\nشناسه مرجع تراکنش: ' + (purchase['transaction_reference']?.toString() ?? '—') +
              '\\nشناسه سفارش فروشگاه: ' + (purchase['store_order_id']?.toString() ?? '—') +
              '\\nزمان ثبت تراکنش: ' + (purchase['transaction_recorded_at']?.toString() ?? '—'),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(dc), child: const Text('بستن'))],
          )),
        );
      }).toList()));
    }),
  ]));
}
