import 'dart:io';

import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';

/// The buyer's photo on a navy card. While [scanning] a gold line sweeps over
/// it inside four corner brackets; afterwards the photo just rests there.
class PhotoScanCard extends StatefulWidget {
  const PhotoScanCard({super.key, required this.photo, required this.scanning, this.height = 280});

  final File photo;
  final bool scanning;
  final double height;

  @override
  State<PhotoScanCard> createState() => _PhotoScanCardState();
}

class _PhotoScanCardState extends State<PhotoScanCard> with SingleTickerProviderStateMixin {
  late final AnimationController _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    if (widget.scanning) _line.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(PhotoScanCard old) {
    super.didUpdateWidget(old);
    if (widget.scanning == old.scanning) return;
    if (widget.scanning) {
      _line.repeat(reverse: true);
    } else {
      _line.stop();
    }
  }

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect "reduce motion": brackets only, no sweeping line.
    final still = MediaQuery.of(context).disableAnimations;
    return Container(
      height: widget.height,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: Luxe.heroGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: Luxe.shadowSoft(false),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(widget.photo, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported_outlined, color: Colors.white54, size: 40)),
              ),
            ),
          ),
          const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _CornerPainter()))),
          if (widget.scanning && !still)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _line,
                  builder: (_, __) => Align(
                    alignment: Alignment(0, Curves.easeInOut.transform(_line.value) * 2 - 1),
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Luxe.gold.withValues(alpha: 0), Luxe.goldLight, Luxe.gold.withValues(alpha: 0)]),
                        boxShadow: [BoxShadow(color: Luxe.gold.withValues(alpha: .7), blurRadius: 18, spreadRadius: 2)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const len = 26.0;
    const r = 12.0;
    final paint = Paint()
      ..color = Luxe.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, len)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(len, 0)
      ..moveTo(w - len, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, len)
      ..moveTo(w, h - len)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(w - len, h)
      ..moveTo(len, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, h - len);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CornerPainter oldDelegate) => false;
}
