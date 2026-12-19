import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'editor.dart';
import 'export.dart';
import 'slide.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await load();
  applyOrientation();
  runApp(MaterialApp(
    title: 'Medical Presentation Maker',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy, surface: paper),
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white),
    ),
    home: const Splash(),
  ));
}

class Pulse extends CustomPainter {
  final double t;
  Pulse(this.t);
  @override
  void paint(Canvas c, Size s) {
    final p = Path()..moveTo(0, s.height / 2);
    for (final e in [[.3, .5], [.38, .5], [.44, .1], [.5, .9], [.56, .5], [1.0, .5]]) {
      p.lineTo(e[0] * s.width, e[1] * s.height);
    }
    final PathMetric m = p.computeMetrics().first;
    c.drawPath(
        m.extractPath(0, m.length * t),
        Paint()
          ..color = coral
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(Pulse o) => true;
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();

  @override
  void initState() {
    super.initState();
    c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => userName.isEmpty ? const Welcome() : const Home()));
      }
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: navy,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: Image.asset('assets/app_icon.png', width: 140)),
            const SizedBox(height: 24),
            const Text('Medical Presentation Maker',
                style: TextStyle(color: Colors.white, fontSize: 20)),
            const SizedBox(height: 24),
            SizedBox(
                width: 220,
                height: 50,
                child: AnimatedBuilder(
                    animation: c, builder: (_, __) => CustomPaint(painter: Pulse(c.value)))),
          ]),
        ),
      );
}

class Welcome extends StatefulWidget {
  const Welcome({super.key});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  final name = TextEditingController();

  Future<void> go(String v) async {
    if (name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter your name first')));
      return;
    }
    userName = name.text.trim();
    device = v;
    applyOrientation();
    await persist();
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Home()));
  }

  Widget choice(String v, IconData icon) => Padding(
        padding: const EdgeInsets.all(6),
        child: Glass(
          child: InkWell(
            onTap: () => go(v),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [Icon(icon, size: 40, color: navy), Text(v)]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Bg(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Welcome',
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: navy)),
                    const SizedBox(height: 16),
                    TextField(
                        controller: name,
                        decoration: const InputDecoration(labelText: 'Your name')),
                    const SizedBox(height: 24),
                    const Text('Which device is this?'),
                    Row(children: [
                      Expanded(child: choice('Phone', Icons.phone_android)),
                      Expanded(child: choice('Tablet', Icons.tablet_android)),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final List<String> queue = [];

  Future<void> open(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    await load();
    if (mounted) setState(() {});
  }

  Future<void> start() async {
    final deck = await Navigator.push<Deck>(
        context, MaterialPageRoute(builder: (_) => const Details()));
    if (deck != null && mounted) await open(Editor(deck));
  }

  Future<void> newGroup() async {
    final n = await askText(context, 'New group', '');
    if (n == null || n.isEmpty) return;
    groups.add(Group('${DateTime.now().microsecondsSinceEpoch}', n));
    await persist();
    if (mounted) setState(() {});
  }

  void create() => showModalBottomSheet(
        context: context,
        builder: (c) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.add_to_photos),
              title: const Text('Create a slide'),
              onTap: () {
                Navigator.pop(c);
                start();
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder),
              title: const Text('New group'),
              onTap: () {
                Navigator.pop(c);
                newGroup();
              },
            ),
          ]),
        ),
      );

  Future<bool> sure(String t) async =>
      await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(title: Text(t), actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
              ])) ==
      true;

  Future<void> removeDeck(Deck d) async {
    if (!await sure('Delete "${d.name}"?')) return;
    decks.remove(d);
    queue.remove(d.id);
    await persist();
    if (mounted) setState(() {});
  }

  Future<void> removeGroup(Group g) async {
    if (!await sure('Delete group "${g.name}"? Its slides are kept.')) return;
    groups.remove(g);
    await persist();
    if (mounted) setState(() {});
  }

  Widget row(Deck d, int pos) {
    final q = queue.indexOf(d.id);
    return ListTile(
      leading: GestureDetector(
        onTap: () => setState(() => q < 0 ? queue.add(d.id) : queue.remove(d.id)),
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: q < 0 ? null : coral,
              border: Border.all(color: q < 0 ? navy : coral, width: 2)),
          child: Text('${q < 0 ? pos : q + 1}',
              style: TextStyle(color: q < 0 ? navy : Colors.white)),
        ),
      ),
      title: Text(d.name),
      subtitle: Text('${d.pages.length} pages'),
      onTap: () => open(Editor(d)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        FilledButton(onPressed: () => open(Player([d])), child: const Text('Play')),
        PopupMenuButton<String>(
          onSelected: (v) => v == 'pdf' ? exportPdf(context, [d], d.name) : removeDeck(d),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
            PopupMenuItem(value: 'del', child: Text('Delete')),
          ],
        ),
      ]),
    );
  }

  Widget section(String title, List<Deck> list, Group? g) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        child: Glass(
          child: Column(children: [
            ListTile(
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (list.isNotEmpty)
                  FilledButton(onPressed: () => open(Player(list)), child: const Text('Play')),
                if (g != null)
                  PopupMenuButton<String>(
                    onSelected: (v) => v == 'pdf' ? exportPdf(context, list, title) : removeGroup(g),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
                      PopupMenuItem(value: 'del', child: Text('Delete group')),
                    ],
                  ),
              ]),
            ),
            for (var i = 0; i < list.length; i++) row(list[i], i + 1),
            if (list.isEmpty)
              const Padding(padding: EdgeInsets.all(12), child: Text('No slides yet')),
          ]),
        ),
      );

  bool orphan(Deck d) => !groups.any((g) => g.id == d.group);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Bg(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Welcome, $userName',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: navy)),
              ),
              for (final g in groups) section(g.name, [for (final d in decks) if (d.group == g.id) d], g),
              if (decks.any(orphan)) section('Other slides', decks.where(orphan).toList(), null),
              if (decks.isEmpty && groups.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Tap + to create your first slide'))),
            ]),
          ),
        ),
        floatingActionButton: queue.isEmpty
            ? null
            : FloatingActionButton.extended(
                backgroundColor: coral,
                foregroundColor: navy,
                onPressed: () => open(Player([for (final id in queue) decks.firstWhere((d) => d.id == id)])),
                label: Text('Play ${List.generate(queue.length, (i) => i + 1).join(',')}'),
                icon: const Icon(Icons.play_arrow),
              ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Glass(
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                const IconButton(onPressed: null, icon: Icon(Icons.home, color: navy)),
                Material(
                  color: coral,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: create,
                    child: const Padding(
                        padding: EdgeInsets.all(12), child: Icon(Icons.add, color: navy, size: 28)),
                  ),
                ),
                IconButton(
                    onPressed: () => open(const Settings()),
                    icon: const Icon(Icons.tune, color: navy)),
              ]),
            ),
          ),
        ),
      );
}

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  Future<void> edit(bool first) async {
    final d = (first ? startDeck : endDeck) ??
        Deck(id: first ? 'start' : 'end', info: {}, pages: [SlidePage()]);
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => Editor(d, template: first ? 'start' : 'end')));
    await load();
    if (mounted) setState(() {});
  }

  Widget tile(String title, bool first) {
    final set = (first ? startDeck : endDeck) != null;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Glass(
        child: ListTile(
          title: Text(title),
          subtitle: Text(set ? 'Set' : 'Not set'),
          onTap: () => edit(first),
          trailing: set
              ? IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (first) {
                      startDeck = null;
                    } else {
                      endDeck = null;
                    }
                    await persist();
                    setState(() {});
                  })
              : const Icon(Icons.chevron_right),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: Bg(
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Glass(
                child: ListTile(
                  title: const Text('Your name'),
                  subtitle: Text(userName),
                  trailing: const Icon(Icons.edit),
                  onTap: () async {
                    final n = await askText(context, 'Your name', userName);
                    if (n == null || n.isEmpty) return;
                    userName = n;
                    await persist();
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(height: 12),
              Glass(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    for (final v in ['Phone', 'Tablet'])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: device == v
                              ? FilledButton(onPressed: () async {
                              device = v;
                              applyOrientation();
                              await persist();
                              setState(() {});
                            },
                            child: Text(v))
                              : OutlinedButton(onPressed: () async {
                              device = v;
                              applyOrientation();
                              await persist();
                              setState(() {});
                            },
                            child: Text(v)),
                        ),
                      ),
                  ]),
                ),
              ),
              tile('Starting page of every slide', true),
              tile('Ending page of every slide', false),
            ]),
          ),
        ),
      );
}

class Details extends StatefulWidget {
  const Details({super.key});
  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  final info = {
    for (final k in ['Company name', 'Your name', 'Manager name', 'Designation', 'Medicine note'])
      k: ''
  };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('First page')),
        body: Bg(child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              for (final k in info.keys)
                TextField(
                    decoration: InputDecoration(labelText: k),
                    maxLines: k == 'Medicine note' ? 3 : 1,
                    onChanged: (v) => info[k] = v.trim()),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(
                    context,
                    Deck(
                        id: '${DateTime.now().microsecondsSinceEpoch}',
                        info: info,
                        pages: [SlidePage(cover: true)])),
                child: const Text('Next'),
              ),
            ]),
          ),
        )),
      );
}

class Player extends StatefulWidget {
  final List<Deck> list;
  const Player(this.list, {super.key});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    applyOrientation();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = sequence(widget.list);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
            itemCount: all.length, itemBuilder: (c, i) => SlideView(all[i].$1, all[i].$2)),
        const SafeArea(child: CloseButton(color: coral)),
      ]),
    );
  }
}
