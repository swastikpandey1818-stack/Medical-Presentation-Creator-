import 'dart:convert';
import 'dart:io';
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

class Deck {
  final String id;
  String name;
  Map<String, String> info;
  List<SlidePage> pages;
  Deck({required this.id, this.name = '', required this.info, required this.pages});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'info': info,
      'pages': pages.map((e) => e.toJson()).toList()};
  static Deck from(Map j) => Deck(id: j['id'], name: j['name'],
      info: Map<String, String>.from(j['info']),
      pages: [for (final p in j['pages']) SlidePage.from(p)]);
}

late String dir;
List<Deck> decks = [];

Future<void> load() async {
  dir = (await getApplicationDocumentsDirectory()).path;
  final f = File('$dir/decks.json');
  if (await f.exists()) {
    decks = [for (final d in jsonDecode(await f.readAsString())) Deck.from(d)];
  }
}

Future<void> persist() async {
  final tmp = File('$dir/decks.tmp');
  await tmp.writeAsString(jsonEncode(decks.map((e) => e.toJson()).toList()), flush: true);
  await tmp.rename('$dir/decks.json');
}
