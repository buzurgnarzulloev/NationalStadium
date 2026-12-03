import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'seats.dart';
import 'stadium_map.dart';
import 'strings.dart';

final lang = ValueNotifier('ru');
final sold = <String>{}; // "матч:место", сохраняется на устройстве
String t(String key) => strings[key]![lang.value]!;
const matches = ['A — B', 'C — D'];

bool isBusy(int match, Seat s) {
  var h = 0x811c9dc5;
  for (final c in '$match:${s.id}'.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  return h % 100 < 28 || sold.contains('$match:${s.id}');
}

String describe(Seat s) =>
    '${t('sector')} ${s.sector}, ${t('row')} ${s.row}, ${t('seat')} ${s.number}';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  sold.addAll(prefs.getStringList('sold') ?? []);
  runApp(const App());
}

Future<void> saveTickets() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList('sold', sold.toList());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: lang,
        builder: (_, __, ___) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: const Color(0xFF0B6B47)),
          darkTheme: ThemeData(
              colorSchemeSeed: const Color(0xFF0B6B47), brightness: Brightness.dark),
          // плашка "демо" видна на всех экранах
          builder: (context, child) => Column(children: [
            Material(
              color: const Color(0xFFE8B730),
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(t('demo'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black, fontSize: 12)),
                  ),
                ),
              ),
            ),
            Expanded(
                child: MediaQuery.removePadding(
                    context: context, removeTop: true, child: child!)),
          ]),
          home: const Home(),
        ),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  var tab = 0;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: lang,
        builder: (context, _, __) => Scaffold(
          appBar: AppBar(title: Text(t(tab == 0 ? 'home' : 'tickets')), actions: [
            TextButton(
              onPressed: () => lang.value = lang.value == 'ru' ? 'tg' : 'ru',
              child: Text(lang.value == 'ru' ? 'Тоҷикӣ' : 'Русский'),
            ),
          ]),
          body: tab == 0 ? _matches(context) : _tickets(),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: [
              NavigationDestination(icon: const Icon(Icons.stadium), label: t('home')),
              NavigationDestination(
                  icon: const Icon(Icons.confirmation_number), label: t('tickets')),
            ],
          ),
        ),
      );

  Widget _matches(BuildContext context) => ListView(children: [
        for (final (i, name) in matches.indexed)
          Card(
            child: ListTile(
              title: Text(name),
              subtitle: Text(t('match')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => SectorList(i))),
            ),
          ),
      ]);

  Widget _tickets() => sold.isEmpty
      ? Center(child: Text(t('empty')))
      : ListView(children: [
          for (final key in sold)
            Card(
              child: ListTile(
                leading: const Icon(Icons.confirmation_number),
                title: Text('${matches[int.parse(key.split(':')[0])]} · ${key.split(':')[1]}'),
                subtitle: Text(t('invalid')),
              ),
            ),
        ]);
}

class SectorList extends StatelessWidget {
  const SectorList(this.match, {super.key});
  final int match;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(t('sectors'))),
        body: Column(children: [
          Expanded(
            child: StadiumMap(
              sectors: buildStadium(),
              onTap: (s) => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => SeatPage(match, s))),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(spacing: 12, runSpacing: 8, children: [
                for (final c in const [vip, c1, c2, c3, c4])
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 12, height: 12, color: Color(c.color)),
                    const SizedBox(width: 4),
                    Text('${c.code} · ${c.price} ${t('currency')}'),
                  ]),
              ]),
            ),
          ),
        ]),
      );
}

class SeatPage extends StatefulWidget {
  const SeatPage(this.match, this.sector, {super.key});
  final int match;
  final Sector sector;
  @override
  State<SeatPage> createState() => _SeatPageState();
}

class _SeatPageState extends State<SeatPage> {
  final selected = <Seat>{};
  var qty = 2;

  void say(String key) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(key))));

  void toggle(Seat s) => setState(() {
        if (selected.remove(s)) return;
        if (selected.length >= 6) return say('limit');
        selected.add(s);
      });

  void auto() {
    final found = bestSeats(widget.sector, qty, (s) => isBusy(widget.match, s));
    if (found.isEmpty) return say('none');
    setState(() => selected
      ..clear()
      ..addAll(found));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sector;
    return Scaffold(
      appBar: AppBar(title: Text('${t('sector')} ${s.id}')),
      body: Column(children: [
        Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(t('count')),
          DropdownButton<int>(
            value: qty,
            items: [for (var i = 1; i <= 6; i++) DropdownMenuItem(value: i, child: Text('$i'))],
            onChanged: (v) => setState(() => qty = v!),
          ),
          OutlinedButton(onPressed: auto, child: Text(t('auto'))),
        ]),
        // выбранные места текстом, чтобы не искать их на схеме
        for (final seat in selected) Text(describe(seat)),
        Expanded(
          child: ListView.builder(
            itemCount: s.rows.length,
            itemBuilder: (_, r) => SizedBox(
              height: 48,
              child: Row(children: [
                SizedBox(width: 36, child: Center(child: Text('${r + 1}'))),
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: s.rows[r],
                    itemBuilder: (_, n) {
                      final seat = Seat(s.id, r + 1, n + 1);
                      final busy = isBusy(widget.match, seat);
                      final on = selected.contains(seat);
                      final colors = Theme.of(context).colorScheme;
                      return Padding(
                        padding: const EdgeInsets.all(2),
                        child: SizedBox(
                          width: 44,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: on ? colors.primary : colors.surfaceVariant,
                              foregroundColor: on ? colors.onPrimary : colors.onSurface,
                            ),
                            onPressed: busy ? null : () => toggle(seat),
                            child: Text(busy ? '×' : '${n + 1}'),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ]),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () async {
                      await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => Checkout(widget.match, s, selected.toList())));
                      if (mounted) setState(() => selected.removeWhere((x) => isBusy(widget.match, x)));
                    },
              child: Text(
                  '${t('next')} · ${selected.length * s.category.price} ${t('currency')}'),
            ),
          ),
        ),
      ]),
    );
  }
}

class Checkout extends StatefulWidget {
  const Checkout(this.match, this.sector, this.seats, {super.key});
  final int match;
  final Sector sector;
  final List<Seat> seats;
  @override
  State<Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<Checkout> {
  final deadline = DateTime.now().add(const Duration(minutes: 10));
  late final Timer timer;
  int get left => deadline.difference(DateTime.now()).inSeconds.clamp(0, 600);

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(t('order'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final s in widget.seats) Text(describe(s)),
          const SizedBox(height: 16),
          Text('${widget.seats.length * widget.sector.category.price} ${t('currency')}',
              style: Theme.of(context).textTheme.headlineMedium),
          Text(left > 0
              ? '${t('hold')}: ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}'
              : t('expired')),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: left == 0
                ? null
                : () {
                    sold.addAll(widget.seats.map((s) => '${widget.match}:${s.id}'));
                    saveTickets();
                    Navigator.popUntil(context, (r) => r.isFirst);
                  },
            child: Text(t('pay')),
          ),
        ]),
      );
}
