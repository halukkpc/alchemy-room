import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Simya işaretleri: font yerine çizgiyle çizilir, her platformda aynı
/// görünür ve renkli emojiye dönüşmez. [p] merkez, [s] yarı boyut, [k]
/// fırça (kalınlık ve renk çağırandan gelir).
typedef Sigil = void Function(Canvas canvas, Offset p, double s, Paint k);

/// Dört element, ardından Güneş, Ay, Merkür ve Venüs.
const List<Sigil> sigils = [
  fireSigil,
  airSigil,
  waterSigil,
  earthSigil,
  sunSigil,
  moonSigil,
  mercurySigil,
  venusSigil,
];

Path _triangle(Offset p, double s, {required bool up}) {
  final d = up ? 1 : -1;
  return Path()
    ..moveTo(p.dx, p.dy - .85 * s * d)
    ..lineTo(p.dx + .85 * s, p.dy + .6 * s * d)
    ..lineTo(p.dx - .85 * s, p.dy + .6 * s * d)
    ..close();
}

void fireSigil(Canvas c, Offset p, double s, Paint k) =>
    c.drawPath(_triangle(p, s, up: true), k);

void waterSigil(Canvas c, Offset p, double s, Paint k) =>
    c.drawPath(_triangle(p, s, up: false), k);

void airSigil(Canvas c, Offset p, double s, Paint k) {
  c.drawPath(_triangle(p, s, up: true), k);
  c.drawLine(p + Offset(-s * .62, s * .05), p + Offset(s * .62, s * .05), k);
}

void sunSigil(Canvas c, Offset p, double s, Paint k) {
  c.drawCircle(p, s * .85, k);
  c.drawCircle(p, s * .14, Paint()..color = k.color);
}

void moonSigil(Canvas c, Offset p, double s, Paint k) {
  final top = p + Offset(-s * .29, -s * .8),
      bottom = p + Offset(-s * .29, s * .8);
  c.drawPath(
    Path()
      ..moveTo(top.dx, top.dy)
      ..arcToPoint(bottom, radius: Radius.circular(s * .85), largeArc: true)
      ..arcToPoint(top, radius: Radius.circular(s * .95), clockwise: false)
      ..close(),
    k,
  );
}

void mercurySigil(Canvas c, Offset p, double s, Paint k) {
  c.drawCircle(p + Offset(0, -s * .1), s * .38, k);
  c.drawArc(
    Rect.fromCircle(center: p + Offset(0, -s * .78), radius: s * .32),
    .15,
    math.pi - .3,
    false,
    k,
  );
  c.drawLine(p + Offset(0, s * .28), p + Offset(0, s * .98), k);
  c.drawLine(p + Offset(-s * .3, s * .66), p + Offset(s * .3, s * .66), k);
}

void venusSigil(Canvas c, Offset p, double s, Paint k) {
  c.drawCircle(p + Offset(0, -s * .3), s * .48, k);
  c.drawLine(p + Offset(0, s * .18), p + Offset(0, s * .98), k);
  c.drawLine(p + Offset(-s * .32, s * .6), p + Offset(s * .32, s * .6), k);
}

void earthSigil(Canvas c, Offset p, double s, Paint k) {
  c.drawPath(_triangle(p, s, up: false), k);
  c.drawLine(p + Offset(-s * .62, -s * .05), p + Offset(s * .62, -s * .05), k);
}
