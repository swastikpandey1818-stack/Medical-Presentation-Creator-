import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class Label {
  String text;
  double x, y, size;
  int color;
  Label(this.text, {this.x = .1, this.y = .1, this.size = 24, this.color = 0xFF0B3C5D});
  Map<String, dynamic> toJson() => {'t': text, 'x': x, 'y': y, 's': size, 'c': color};
  static Label from(Map j) => Label(j['t'], x: (j['x'] as num).toDouble(),
      y: (j['y'] as num).toDouble(), size: (j['s'] as num).toDouble(), color: j['c']);
}

class SlidePage {
  final String id;
  final String? image;
  final bool cover;
  final List<Label> labels;
  SlidePage({String? id, this.image, this.cover = false, List<Label>? labels})
      : id = id ?? '${DateTime.now().microsecondsSinceEpoch}',
        labels = labels ?? [];
  Map<String, dynamic> toJson() => {'id': id, 'img': image, 'cover': cover,
      'l': labels.map((e) => e.toJson()).toList()};
  static SlidePage from(Map j) => SlidePage(id: j['id'], image: j['img'], cover: j['cover'],
      labels: [for (final l in j['l']) Label.from(l)]);
}

class Group {
  final String id;
  String name;
  Group(this.id, this.name);
}

class Deck {
  final String id;
  String name;
  String? group;
  Map<String, String> info;
  List<SlidePage> pages;
  Deck({required this.id, this.name = '', this.group, required this.info, required this.pages});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'g': group, 'info': info,
      'pages': pages.map((e) => e.toJson()).toList()};
  static Deck from(Map j) => Deck(id: j['id'], name: j['name'], group: j['g'],
      info: Map<String, String>.from(j['info']),
      pages: [for (final p in j['pages']) SlidePage.from(p)]);
}

late String dir;
List<Deck> decks = [];
List<Group> groups = [];
String userName = '', device = '';
Deck? startDeck, endDeck;

void applyOrientation() {
  SystemChrome.setPreferredOrientations(
      device == 'Tablet' ? DeviceOrientation.values : [DeviceOrientation.portraitUp]);
}

List<(Deck, SlidePage)> sequence(List<Deck> list) => [
      for (final d in list) ...[
        if (startDeck != null) for (final p in startDeck!.pages) (startDeck!, p),
        for (final p in d.pages) (d, p),
        if (endDeck != null) for (final p in endDeck!.pages) (endDeck!, p),
      ]
    ];

Future<void> load() async {
  dir = (await getApplicationDocumentsDirectory()).path;
  decks = [];
  groups = [];
  startDeck = endDeck = null;
  final f = File('$dir/decks.json');
  if (!await f.exists()) return;
  final j = jsonDecode(await f.readAsString());
  if (j is List) {
    decks = [for (final d in j) Deck.from(d)];
    return;
  }
  decks = [for (final d in j['decks']) Deck.from(d)];
  groups = [for (final g in j['groups']) Group(g['id'], g['name'])];
  userName = j['name'] ?? '';
  device = j['device'] ?? '';
  if (j['start'] != null) startDeck = Deck.from(j['start']);
  if (j['end'] != null) endDeck = Deck.from(j['end']);
}

Future<void> persist() async {
  final tmp = File('$dir/decks.tmp');
  await tmp.writeAsString(
      jsonEncode({
        'decks': decks.map((e) => e.toJson()).toList(),
        'groups': [for (final g in groups) {'id': g.id, 'name': g.name}],
        'name': userName,
        'device': device,
        'start': startDeck?.toJson(),
        'end': endDeck?.toJson(),
      }),
      flush: true);
  await tmp.rename('$dir/decks.json');
}
