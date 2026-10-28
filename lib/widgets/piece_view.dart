import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'medallion.dart';

/// Parçanın belirme / kaybolma geçişi; tezgâh silinen parçayı bu kadar sonra
/// kaldırır.
const pieceFade = Duration(milliseconds: 250);

/// Çalışma alanındaki tek bir öğe.
class PieceData {
  PieceData({
    required this.uid,
    required this.id,
    required this.pos,
    this.fresh = false,
  });

  final int uid;
  final String id;
  Offset pos; // merkez, craft alanına göre
  bool gone = false;
  bool fresh;
  int shake = 0; // her artışta sallanma animasyonu tetiklenir
}

class PieceView extends StatefulWidget {
  const PieceView({
    super.key,
    required this.data,
    required this.emoji,
    this.icon,
    required this.label,
    required this.lang,
    required this.size,
    required this.hot,
    required this.dragging,
    this.removing = false,
    required this.reduceMotion,
  });

  final PieceData data;
  final String emoji, label, lang;
  final String? icon;
  final double size;
  final bool hot, dragging, removing, reduceMotion;

  @override
  State<PieceView> createState() => _PieceViewState();
}

class _PieceViewState extends State<PieceView>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  // PieceData yerinde değişir: old.data ile widget.data aynı nesnedir, bu
  // yüzden son görülen sayaç burada tutulur.
  late int _shakes;

  @override
  void initState() {
    super.initState();
    _shakes = widget.data.shake;
  }

  @override
  void didUpdateWidget(PieceView old) {
    super.didUpdateWidget(old);
    if (widget.data.shake != _shakes) {
      _shakes = widget.data.shake;
      if (!widget.reduceMotion) _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data, s = widget.size;
    final glow = widget.hot || d.fresh;
    final dur = widget.reduceMotion ? Duration.zero : pieceFade;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: widget.reduceMotion ? 1 : .2, end: 1),
      duration: widget.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      builder: (_, pop, child) => Transform.scale(scale: pop, child: child),
      child: AnimatedBuilder(
        animation: _shake,
        builder: (_, child) => Transform.translate(
          offset: Offset(
            math.sin(_shake.value * math.pi * 6) * 7 * (1 - _shake.value),
            0,
          ),
          child: child,
        ),
        child: AnimatedScale(
          scale: d.gone
              ? .3
              : (widget.removing
                    ? .85
                    : widget.dragging
                    ? 1.12
                    : 1),
          duration: dur,
          child: AnimatedOpacity(
            opacity: d.gone ? 0 : 1,
            duration: dur,
            // Ad, parçanın kutusundan taşabilir: biraz daha geniş yazılır ve
            // gerekirse alta ikinci satıra iner. Dokunma alanı kutu kadar kalır.
            child: SizedBox(
              width: s,
              height: s,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: s * .05,
                    child: Medallion(
                      emoji: widget.emoji,
                      icon: widget.icon,
                      diameter: s * .72,
                      glow: glow,
                      removing: widget.removing,
                      lifted: widget.dragging,
                    ),
                  ),
                  Positioned(
                    top: s * .77 + 2,
                    left: -s * .2,
                    width: s * 1.4,
                    child: MedallionLabel(
                      widget.label,
                      lang: widget.lang,
                      fontSize: s * .14,
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
