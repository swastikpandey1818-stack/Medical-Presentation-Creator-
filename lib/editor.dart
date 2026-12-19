import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'slide.dart';
import 'store.dart';

Future<String?> askText(BuildContext context, String title, String initial) {
  var v = initial;
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextFormField(initialValue: initial, autofocus: true, onChanged: (s) => v = s),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(c, v.trim()), child: const Text('Save')),
      ],
    ),
  );
}

Future<(String, String?)?> askSlide(BuildContext context, String name, String? group) {
  var v = name;
  String? g = groups.any((e) => e.id == group) ? group : null;
  return showDialog<(String, String?)>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: const Text('Name this slide'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(initialValue: name, autofocus: true, onChanged: (s) => v = s),
          DropdownButton<String?>(
            isExpanded: true,
            value: g,
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('No group')),
              for (final e in groups) DropdownMenuItem<String?>(value: e.id, child: Text(e.name)),
            ],
            onChanged: (x) => set(() => g = x),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, (v.trim(), g)), child: const Text('Save')),
        ],
      ),
    ),
  );
}

class Editor extends StatefulWidget {
  final Deck deck;
  final String? template;
  const Editor(this.deck, {super.key, this.template});
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final Deck deck = widget.deck;
  int index = 0;
  late bool dirty = widget.template == null && !decks.any((d) => d.id == deck.id);
  SlidePage get page => deck.pages[index];
  void change(VoidCallback f) => setState(() {
        f();
        dirty = true;
      });

  Future<void> addPhotos(bool camera) async {
    try {
      final picker = ImagePicker();
      final files = <XFile>[];
      if (camera) {
        final x = await picker.pickImage(
            source: ImageSource.camera, maxWidth: 2000, imageQuality: 85);
        if (x != null) files.add(x);
      } else {
        files.addAll(await picker.pickMultiImage(maxWidth: 2000, imageQuality: 85));
      }
      for (final x in files) {
        final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
        await File(x.path).copy('$dir/$name');
        if (!mounted) return;
        change(() {
          deck.pages.add(SlidePage(image: name));
          index = deck.pages.length - 1;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not add photo: $e')));
      }
    }
  }

  Future<void> editText([Label? old]) async {
    final l = old == null ? Label('') : Label.from(old.toJson());
    final action = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          scrollable: true,
          title: const Text('Slide text'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(initialValue: l.text, maxLines: null, autofocus: true,
                onChanged: (s) => l.text = s),
            Slider(value: l.size, min: 12, max: 60, onChanged: (v) => set(() => l.size = v)),
            Wrap(spacing: 8, children: [
              for (final col in [0xFF0B3C5D, 0xFF0F9D8A, 0xFFFF6B5E, 0xFF000000, 0xFFFFFFFF])
                IconButton(
                  onPressed: () => set(() => l.color = col),
                  icon: Icon(l.color == col ? Icons.check_circle : Icons.circle,
                      color: col == 0xFFFFFFFF ? Colors.grey.shade300 : Color(col)),
                ),
            ]),
          ]),
          actions: [
            if (old != null)
              TextButton(onPressed: () => Navigator.pop(c, 'delete'), child: const Text('Delete')),
            FilledButton(onPressed: () => Navigator.pop(c, 'ok'), child: const Text('Done')),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    change(() {
      final i = old == null ? -1 : page.labels.indexOf(old);
      if (i >= 0) page.labels.removeAt(i);
      if (action == 'ok' && l.text.trim().isNotEmpty) page.labels.add(l);
    });
  }

  Future<void> save() async {
    if (widget.template != null) {
      if (widget.template == 'start') {
        startDeck = deck;
      } else {
        endDeck = deck;
      }
    } else {
      final r = await askSlide(context, deck.name, deck.group);
      if (r == null || r.$1.isEmpty) return;
      deck.name = r.$1;
      deck.group = r.$2;
      final i = decks.indexWhere((d) => d.id == deck.id);
      if (i < 0) {
        decks.add(deck);
      } else {
        decks[i] = deck;
      }
    }
    await persist();
    if (!mounted) return;
    setState(() => dirty = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
  }

  Widget tool(IconData icon, String text, VoidCallback? f) =>
      TextButton.icon(onPressed: f, icon: Icon(icon), label: Text(text));

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final nav = Navigator.of(context);
          final leave = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(title: const Text('Leave without saving?'), actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Stay')),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Leave')),
                  ]));
          if (leave == true) nav.pop();
        },
        child: Scaffold(
          appBar: AppBar(
              title: Text(widget.template == 'start' ? 'Starting page' : widget.template == 'end' ? 'Ending page' : deck.name.isEmpty ? 'New slide' : deck.name),
              actions: [IconButton(onPressed: save, icon: const Icon(Icons.save))]),
          body: SafeArea(
            child: Column(children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SlideView(deck, page, onTap: editText, onMoved: () => change(() {})),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  tool(Icons.text_fields, 'Text', editText),
                  tool(Icons.camera_alt, 'Camera', () => addPhotos(true)),
                  tool(Icons.photo_library, 'Gallery', () => addPhotos(false)),
                  tool(Icons.delete, 'Remove page', deck.pages.length < 2 ? null : () => change(() {
                        deck.pages.removeAt(index);
                        index = index.clamp(0, deck.pages.length - 1);
                      })),
                ]),
              ),
              const Text('Hold a page and drag to reorder'),
              SizedBox(
                height: 90,
                child: ReorderableListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: deck.pages.length,
                  onReorder: (a, b) => change(() {
                    final current = page;
                    if (b > a) b--;
                    deck.pages.insert(b, deck.pages.removeAt(a));
                    index = deck.pages.indexOf(current);
                  }),
                  itemBuilder: (c, i) => GestureDetector(
                    key: ValueKey(deck.pages[i].id),
                    onTap: () => setState(() => index = i),
                    child: Container(
                      width: 108,
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          border: Border.all(width: 3, color: i == index ? coral : navy)),
                      child: IgnorePointer(child: SlideView(deck, deck.pages[i])),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}
