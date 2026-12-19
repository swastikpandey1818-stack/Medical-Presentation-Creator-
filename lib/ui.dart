import 'dart:ui';
import 'package:flutter/material.dart';
import 'slide.dart';

class Glass extends StatelessWidget {
  final Widget child;
  const Glass({super.key, required this.child});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              color: const Color.fromRGBO(255, 255, 255, .55),
              border: Border.all(color: const Color.fromRGBO(255, 255, 255, .85)),
              borderRadius: BorderRadius.circular(22),
            ),
            child: child,
          ),
        ),
      );
}

class Bg extends StatelessWidget {
  final Widget child;
  const Bg({super.key, required this.child});
  Widget blob(Color c, double s) =>
      Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: c));
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [paper, Color(0xFFD9F3EE)])),
        child: Stack(fit: StackFit.expand, children: [
          Positioned(top: -80, right: -60, child: blob(const Color(0x440F9D8A), 260)),
          Positioned(bottom: 140, left: -80, child: blob(const Color(0x33FF6B5E), 240)),
          child,
        ]),
      );
}
