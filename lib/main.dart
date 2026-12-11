import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'editor.dart';
import 'slide.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await load();
  runApp(MaterialApp(
    title: 'Medical Presentation Maker',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy, surface: paper),
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white),
      floatingActionButtonTheme:
          const FloatingActionButtonThemeData(backgroundColor: coral, foregroundColor: navy),
    ),
    home: const Home(),
  ));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final List<String> picked = [];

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

  void create() => showModalBottomSheet(
        context: context,
        builder: (c) => SafeArea(
          child: ListTile(
            leading: const Icon(Icons.add_to_photos),
            title: const Text('Create a slide'),
            onTap: () {
              Navigator.pop(c);
              start();
            },
          ),
        ),
      );

  Future<void> remove(Deck d) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(title: Text('Delete "${d.name}"?'), actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
            ]));
    if (yes != true) return;
    decks.remove(d);
    picked.remove(d.id);
    await persist();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My slides'), actions: [
          if (picked.isNotEmpty)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              icon: const Icon(Icons.play_arrow),
              label: Text('Play ${picked.length}'),
              onPressed: () => open(Player([for (final id in picked) decks.firstWhere((d) => d.id == id)])),
            ),
        ]),
        floatingActionButton:
            FloatingActionButton(onPressed: create, child: const Icon(Icons.add)),
        body: decks.isEmpty
            ? const Center(child: Text('Tap + to create your first slide'))
            : ListView(padding: const EdgeInsets.only(bottom: 90), children: [
                const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Tick slides in the order you want to play them')),
                for (final d in decks)
                  ListTile(
                    key: ValueKey(d.id),
                    leading: Checkbox(
                        value: picked.contains(d.id),
                        onChanged: (v) => setState(
                            () => v == true ? picked.add(d.id) : picked.remove(d.id))),
                    title: Text(d.name),
                    subtitle: Text(picked.contains(d.id)
                        ? 'Plays number ${picked.indexOf(d.id) + 1}'
                        : '${d.pages.length} pages'),
                    onTap: () => open(Editor(d)),
                    trailing: IconButton(
                        icon: const Icon(Icons.delete_outline), onPressed: () => remove(d)),
                  ),
              ]),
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
        body: Center(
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
        ),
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
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = [for (final d in widget.list) for (final p in d.pages) (d, p)];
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
