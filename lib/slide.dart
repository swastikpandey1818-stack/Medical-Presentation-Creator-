import 'dart:io';
import 'package:flutter/material.dart';
import 'store.dart';

const navy = Color(0xFF0B3C5D), coral = Color(0xFFFF6B5E), paper = Color(0xFFF7FAFC);

class SlideView extends StatelessWidget {
  final Deck deck;
  final SlidePage page;
  final void Function(Label)? onTap;
  final VoidCallback? onMoved;
  const SlideView(this.deck, this.page, {super.key, this.onTap, this.onMoved});

  @override
  Widget build(BuildContext context) => Center(
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: LayoutBuilder(builder: (context, c) {
            final k = c.maxWidth / 400;
            return ClipRect(
              child: ColoredBox(
                color: Colors.white,
                child: Stack(fit: StackFit.expand, children: [
                  if (page.image != null)
                    Image.file(File('$dir/${page.image}'), fit: BoxFit.contain),
                  if (page.cover)
                    Padding(
                      padding: EdgeInsets.all(20 * k),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: 360 * k,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            for (final e in deck.info.entries)
                              if (e.value.isNotEmpty)
                                Text(e.value,
                                    textAlign: TextAlign.center,
                                    textScaler: TextScaler.noScaling,
                                    style: TextStyle(
                                        color: navy,
                                        fontSize: (e.key == 'Company name' ? 30 : 17) * k,
                                        fontWeight: e.key == 'Company name'
                                            ? FontWeight.bold
                                            : FontWeight.normal)),
                          ]),
                        ),
                      ),
                    ),
                  for (final l in page.labels)
                    Positioned(
                      left: l.x * c.maxWidth,
                      top: l.y * c.maxHeight,
                      child: GestureDetector(
                        onTap: onTap == null ? null : () => onTap!(l),
                        onPanUpdate: onMoved == null
                            ? null
                            : (d) {
                                l.x = (l.x + d.delta.dx / c.maxWidth).clamp(0.0, .9);
                                l.y = (l.y + d.delta.dy / c.maxHeight).clamp(0.0, .9);
                                onMoved!();
                              },
                        child: Text(l.text,
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(fontSize: l.size * k, color: Color(l.color))),
                      ),
                    ),
                ]),
              ),
            );
          }),
        ),
      );
}
