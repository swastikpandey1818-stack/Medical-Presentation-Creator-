import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'store.dart';

Future<Uint8List> renderPage(Deck d, SlidePage p) async {
  const w = 1600.0, h = 1200.0, k = w / 400;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec, const Rect.fromLTWH(0, 0, w, h));
  c.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = Colors.white);
  if (p.image != null) {
    final codec = await ui.instantiateImageCodec(await File('$dir/${p.image}').readAsBytes());
    final img = (await codec.getNextFrame()).image;
    final s = min(w / img.width, h / img.height);
    final dw = img.width * s, dh = img.height * s;
    c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromLTWH((w - dw) / 2, (h - dh) / 2, dw, dh), Paint()..filterQuality = FilterQuality.high);
  }
  TextPainter tp(String t, double size, int color, double width,
      {bool bold = false, TextAlign align = TextAlign.left}) {
    final x = TextPainter(
        text: TextSpan(
            text: t,
            style: TextStyle(
                fontSize: size,
                color: Color(color),
                fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        textAlign: align,
        textDirection: TextDirection.ltr);
    x.layout(minWidth: align == TextAlign.center ? width : 0, maxWidth: width);
    return x;
  }

  if (p.cover) {
    final list = [
      for (final e in d.info.entries)
        if (e.value.isNotEmpty)
          tp(e.value, (e.key == 'Company name' ? 30 : 17) * k, 0xFF0B3C5D, 360 * k,
              bold: e.key == 'Company name', align: TextAlign.center)
    ];
    var y = (h - list.fold<double>(0, (a, e) => a + e.height)) / 2;
    for (final t in list) {
      t.paint(c, Offset(20 * k, y));
      y += t.height;
    }
  }
  for (final l in p.labels) {
    tp(l.text, l.size * k, l.color, max(100.0, w - l.x * w)).paint(c, Offset(l.x * w, l.y * h));
  }
  final im = await rec.endRecording().toImage(w.toInt(), h.toInt());
  return (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

Future<void> exportPdf(BuildContext context, List<Deck> list, String name) async {
  final m = ScaffoldMessenger.of(context);
  m.showSnackBar(const SnackBar(content: Text('Creating PDF...')));
  try {
    final doc = pw.Document();
    for (final e in sequence(list)) {
      final img = pw.MemoryImage(await renderPage(e.$1, e.$2));
      doc.addPage(pw.Page(
          pageFormat: const PdfPageFormat(800, 600),
          build: (_) => pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain))));
    }
    final f = File('${(await getTemporaryDirectory()).path}/${name.replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '_')}.pdf');
    await f.writeAsBytes(await doc.save());
    await Share.shareXFiles([XFile(f.path)]);
  } catch (e) {
    m.showSnackBar(SnackBar(content: Text('PDF failed: $e')));
  }
}
