import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/fases.dart';
import '../core/motor.dart';
import '../core/visuais.dart';
import 'capi_arte.dart';

/// Cores do brejo.
abstract final class Cores {
  static const fundo = Color(0xFF0F3B3A);
  static const tinta = Color(0xFFFDF6E3);
  static const areia = Color(0xFFF2E6C9);
  static const areia2 = Color(0xFFEFE1C0);
  static const agua = Color(0xFF6FCFC4);
  static const aguaSalva = Color(0xFF8FE3D9);
  static const espinho = Color(0xFFE8365D);
  static const escuro = Color(0xFF14201F);
  static const laranja = Color(0xFFFF9A1F);
  static const painel = Color(0xF009201F);
  static const ajuda = Color(0xFF9B8CE0);
}

Paint _p(Color c) => Paint()..color = c;
Paint _traco(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

Path _estrela(int k, double ro, double ri) {
  final p = Path();
  for (var i = 0; i < k * 2; i++) {
    final r = i.isOdd ? ri : ro, q = i * math.pi / k;
    final x = math.cos(q) * r, y = math.sin(q) * r;
    i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
  }
  return p..close();
}

/// A capivara, com o visual escolhido. [b]: balanço do passo; [f]: 1 ou -1.
void desenharCapi(
  Canvas c,
  double x,
  double y,
  double b,
  double f, {
  double escala = 1,
  Visual visual = Visual.classica,
  double alfa = 1,
  Humor humor = Humor.jogo,
  Rumo rumo = Rumo.baixo,
  bool andando = false,
}) {
  if (humor == Humor.menu) {
    final arte = CapiArte.imagem(visual);
    if (arte != null) {
      c.save();
      c.translate(x, y);
      final sq = math.sin(b) * .04;
      c.scale((1 + sq) * f * escala, (1 - sq) * escala);
      const h = CapiArte.altura;
      final w = h * arte.width / arte.height;
      c.drawImageRect(
        arte,
        Rect.fromLTWH(0, 0, arte.width.toDouble(), arte.height.toDouble()),
        Rect.fromLTWH(-w / 2, -h / 2, w, h),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, alfa),
      );
      c.restore();
      return;
    }
  } else {
    final q = Capi3D.quadro(visual, humor, rumo, andando);
    if (q != null) {
      final l = Capi3D.lado * escala, cen = Capi3D.centro;
      c.save();
      c.translate(x, y);
      // sombra no chão: a Capi "pisa" no brejo
      c.drawOval(
        Rect.fromCenter(
          center: Offset(0, 11 * escala),
          width: 26 * escala,
          height: 9 * escala,
        ),
        _p(Colors.black.withValues(alpha: .22 * alfa)),
      );
      // de lado, a folha olha para a esquerda
      if (rumo == Rumo.lado && f > 0 && humor != Humor.vitoria) {
        c.scale(-1, 1);
      }
      c.drawImageRect(
        q.$1,
        q.$2,
        Rect.fromLTWH(-l * cen.dx, -l * cen.dy, l, l),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, alfa),
      );
      c.restore();
      return;
    }
  }
  final (corpo, focinho, orelha, contorno) = switch (visual) {
    Visual.noturna => (
      const Color(0xFF5B5F8F),
      const Color(0xFF41456E),
      const Color(0xFF3B3F66),
      const Color(0xFF15172E),
    ),
    Visual.dourada => (
      const Color(0xFFE9B93C),
      const Color(0xFFC99528),
      const Color(0xFFC08A1E),
      const Color(0xFF5A3A00),
    ),
    _ => (
      const Color(0xFFB07240),
      const Color(0xFF8A5530),
      const Color(0xFF7A4826),
      const Color(0xFF3B2414),
    ),
  };
  Color a(Color k) => k.withValues(alpha: k.a * alfa);
  c.save();
  c.translate(x, y);
  final sq = math.sin(b) * .06;
  c.scale((1 + sq) * f * escala, (1 - sq) * escala);
  for (final ox in [-7.0, 7.0]) {
    c.drawCircle(Offset(ox, -11), 3.6, _p(a(orelha)));
    c.drawCircle(Offset(ox, -11), 3.6, _traco(a(contorno), 2));
  }
  final rr = RRect.fromLTRBR(-11, -11, 11, 11, const Radius.circular(7));
  c.drawRRect(rr, _p(a(corpo)));
  c.drawRRect(rr, _traco(a(contorno), 2.5));
  c.drawRRect(
    RRect.fromLTRBR(-5, 1, 9, 9.5, const Radius.circular(4)),
    _p(a(focinho)),
  );
  c.drawCircle(const Offset(-1, 4.5), 1.3, _p(a(contorno)));
  c.drawCircle(const Offset(5, 4.5), 1.3, _p(a(contorno)));
  if (visual == Visual.oculos) {
    c.drawRRect(
      RRect.fromLTRBR(-9, -7, -1, -1, const Radius.circular(2)),
      _p(a(const Color(0xFF111111))),
    );
    c.drawRRect(
      RRect.fromLTRBR(1, -7, 9, -1, const Radius.circular(2)),
      _p(a(const Color(0xFF111111))),
    );
    c.drawLine(
      const Offset(-1, -5),
      const Offset(1, -5),
      _traco(a(const Color(0xFF111111)), 1.5),
    );
  } else {
    final olho = _traco(a(contorno), 2);
    c.drawLine(const Offset(-6, -4), const Offset(-2, -4), olho);
    c.drawLine(const Offset(3, -4), const Offset(7, -4), olho);
  }
  if (visual == Visual.chapeu) {
    c.drawOval(
      const Rect.fromLTRB(-15, -15, 15, -9),
      _p(a(const Color(0xFFE8C66A))),
    );
    c.drawRRect(
      RRect.fromLTRBR(-8, -22, 8, -11, const Radius.circular(4)),
      _p(a(const Color(0xFFE8C66A))),
    );
    c.drawRect(const Rect.fromLTRB(-8, -14, 8, -11), _p(a(Cores.espinho)));
  }
  if (visual == Visual.coroa) {
    for (var i = 0; i < 5; i++) {
      final fx = -10.0 + i * 5;
      c.drawCircle(
        Offset(fx, -13),
        3,
        _p(a([Cores.espinho, Cores.laranja, const Color(0xFFFFE066)][i % 3])),
      );
    }
  }
  if (visual == Visual.dourada) {
    c.drawCircle(
      const Offset(-5, -6),
      1.6,
      _p(a(Colors.white.withValues(alpha: .7))),
    );
  }
  c.restore();
}

void desenharEspinho(
  Canvas c,
  double x,
  double y,
  double ang, {
  double escala = 1,
}) {
  c.save();
  c.translate(x, y);
  c.rotate(ang);
  c.scale(escala);
  final e = _estrela(8, 11.5, 7.5);
  c.drawPath(e, _p(Cores.espinho));
  c.drawPath(e, _traco(const Color(0xFF2A0D1A), 2.5));
  c.drawCircle(
    const Offset(-2.5, -2.5),
    2.2,
    _p(Colors.white.withValues(alpha: .55)),
  );
  c.restore();
}

void desenharJacare(
  Canvas c,
  double x,
  double y,
  double ax,
  double ay,
  double giro, {
  bool dormindo = false,
  double t = 0,
}) {
  c.save();
  c.translate(x, y);
  final e = _estrela(9, 15, 11);
  c.save();
  if (!dormindo) c.rotate(giro);
  c.drawPath(
    e,
    _p(const Color(0xFF3D8A4A).withValues(alpha: dormindo ? .75 : 1)),
  );
  c.drawPath(e, _traco(const Color(0xFF10301A), 2.5));
  c.restore();
  if (dormindo) {
    final t2 = _traco(const Color(0xFF10301A), 2);
    c.drawLine(const Offset(-7, -1), const Offset(-2, -1), t2);
    c.drawLine(const Offset(2, -1), const Offset(7, -1), t2);
    final z = (t * .8) % 1;
    final tp = TextPainter(
      text: TextSpan(
        text: 'z',
        style: TextStyle(
          color: Cores.tinta.withValues(alpha: 1 - z),
          fontSize: 11,
          fontWeight: FontWeight.w700,
          fontFamily: 'Fredoka',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(10 + z * 6, -20 - z * 10));
  } else {
    final a = math.atan2(ay - y, ax - x);
    for (final s in [-1, 1]) {
      final ex = math.cos(a + s * .55) * 6, ey = math.sin(a + s * .55) * 6;
      c.drawCircle(Offset(ex, ey), 3.6, _p(Cores.tinta));
      c.drawCircle(
        Offset(ex + math.cos(a) * 1.4, ey + math.sin(a) * 1.4),
        1.8,
        _p(const Color(0xFF10301A)),
      );
    }
  }
  c.restore();
}

void desenharLaranja(Canvas c, double x, double y) {
  c.save();
  c.translate(x + 3, y - 8);
  c.rotate(-.5);
  c.drawOval(const Rect.fromLTRB(-4, -2, 4, 2), _p(const Color(0xFF4A8F2A)));
  c.restore();
  c.drawCircle(Offset(x, y), 7, _p(Cores.laranja));
  c.drawCircle(Offset(x, y), 7, _traco(const Color(0xFF5A2A00), 2));
}

void _ondas(Canvas c, double x, double y, double o, {double alfa = .5}) {
  final p = Path()
    ..moveTo(x + 8 + o, y + 15)
    ..quadraticBezierTo(x + 14 + o, y + 11, x + 20 + o, y + 15)
    ..moveTo(x + 20 - o, y + 28)
    ..quadraticBezierTo(x + 26 - o, y + 24, x + 32 - o, y + 28);
  c.drawPath(p, _traco(Colors.white.withValues(alpha: alfa), 1.6));
}

/// Desenha a fase em unidades do jogo (360 x 600).
class PinturaFase extends CustomPainter {
  PinturaFase(
    this.p, {
    required this.visual,
    required this.marcas,
    required this.tremor,
    required this.particulas,
    super.repaint,
  });
  final Partida p;
  final Visual visual;
  final bool marcas;
  final double tremor;
  final List<Particula> particulas;

  @override
  void paint(Canvas c, Size size) {
    final f = p.fase, t = p.t;
    final s = math.min(size.width / kLargura, size.height / kAltura);
    final rnd = math.Random();
    c.save();
    c.translate(
      (size.width - kLargura * s) / 2 + (rnd.nextDouble() - .5) * 6 * tremor,
      (rnd.nextDouble() - .5) * 6 * tremor,
    );
    c.scale(s);
    for (var r = 0; r < kLinhas; r++) {
      for (var col = 0; col < kColunas; col++) {
        if (f.mapa[r][col] == '#') continue;
        c.drawRect(
          Rect.fromLTWH(col * kCasa - 4, r * kCasa + 2, kCasa + 8, kCasa + 8),
          _p(Colors.black.withValues(alpha: .25)),
        );
      }
    }
    for (var r = 0; r < kLinhas; r++) {
      for (var col = 0; col < kColunas; col++) {
        if (f.mapa[r][col] == '#') continue;
        c.drawRect(
          Rect.fromLTWH(col * kCasa - 4, r * kCasa - 4, kCasa + 8, kCasa + 8),
          _p(Cores.escuro),
        );
      }
    }
    for (var r = 0; r < kLinhas; r++) {
      for (var col = 0; col < kColunas; col++) {
        final v = f.mapa[r][col];
        if (v == '#') continue;
        final x = col * kCasa, y = r * kCasa;
        final cor = correnteza(v);
        if (cor != null) {
          _correnteza(c, x, y, cor, (col + r).isOdd, t * f.empurrao * .6 % 20);
          continue;
        }
        final molhada = v == 'S' || v == 'E' || v == 'C';
        final salva = v == 'C' && p.grupoEm(x + 1, y + 1) == p.salvo;
        c.drawRect(
          Rect.fromLTWH(x, y, kCasa, kCasa),
          _p(
            molhada
                ? (salva ? Cores.aguaSalva : Cores.agua)
                : ((col + r).isOdd ? Cores.areia : Cores.areia2),
          ),
        );
        if (molhada) _ondas(c, x, y, math.sin(t * 2 + col + r) * 3);
      }
    }
    for (final b in f.brotos) {
      _broto(c, b, t);
    }
    final boia = f.boia;
    if (p.boia && boia != null) {
      _boia(c, boia.$1, boia.$2 + math.sin(t * 3) * 1.2, p.salvo == -2);
    }
    if (marcas) {
      final tr = _traco(const Color(0xFF2A0D1A).withValues(alpha: .3), 2);
      for (final (x, y) in p.marcas) {
        c.drawLine(Offset(x - 4, y - 4), Offset(x + 4, y + 4), tr);
        c.drawLine(Offset(x + 4, y - 4), Offset(x - 4, y + 4), tr);
      }
    }
    for (final l in p.laranjas) {
      if (!l.pega) desenharLaranja(c, l.x, l.y + math.sin(t * 4 + l.x) * 1.5);
    }
    if (p.fantasma > 0) {
      final g = p.posFantasma;
      if (g != null) {
        desenharCapi(
          c,
          g.$1,
          g.$2,
          t * 18,
          g.$3 ? -1 : 1,
          visual: visual,
          alfa: .42,
          rumo: p.rumoFantasma,
          andando: true,
        );
      }
    }
    for (final h in f.perigos) {
      final (x, y) = h.pos(t);
      if (h is Jacare) {
        desenharJacare(
          c,
          x,
          y,
          p.x,
          p.y,
          t * 1.5,
          dormindo: p.fantasma > 0,
          t: t,
        );
      } else {
        desenharEspinho(c, x, y, t * 3);
      }
    }
    if (p.morta <= 0) {
      desenharCapi(
        c,
        p.x,
        p.y,
        p.andando ? t * 18 : 0,
        p.olhar,
        visual: visual,
        humor: p.vencida
            ? Humor.vitoria
            : (p.mortes >= 8 ? Humor.morte : Humor.jogo),
        rumo: p.rumo,
        andando: p.andando,
      );
    }
    for (final q in particulas) {
      c.drawRect(
        Rect.fromCenter(center: Offset(q.x, q.y), width: 5, height: 5),
        _p(q.cor.withValues(alpha: (q.vida * 2).clamp(0, 1))),
      );
    }
    c.restore();
  }

  void _correnteza(
    Canvas c,
    double x,
    double y,
    (int, int) d,
    bool impar,
    double o,
  ) {
    c.drawRect(
      Rect.fromLTWH(x, y, kCasa, kCasa),
      _p(impar ? const Color(0xFF4FA3C7) : const Color(0xFF4A9DC0)),
    );
    c.save();
    c.clipRect(Rect.fromLTWH(x, y, kCasa, kCasa));
    c.translate(x + 20, y + 20);
    c.rotate(math.atan2(d.$2.toDouble(), d.$1.toDouble()));
    final tr = _traco(Colors.white.withValues(alpha: .55), 2.5);
    for (var k = -2; k < 2; k++) {
      final px = k * 20 + o;
      c.drawPath(
        Path()
          ..moveTo(px - 4, -7)
          ..lineTo(px + 3, 0)
          ..lineTo(px - 4, 7),
        tr,
      );
    }
    c.restore();
  }

  void _broto(Canvas c, Broto b, double t) {
    final x = b.c * kCasa, y = b.r * kCasa, e = b.estado(t);
    if (e == EstadoBroto.dormindo) {
      for (final (a, bb) in const [
        (12.0, 12.0),
        (28.0, 12.0),
        (12.0, 28.0),
        (28.0, 28.0),
      ]) {
        c.drawCircle(
          Offset(x + a, y + bb),
          2.6,
          _p(const Color(0xFF2A0D1A).withValues(alpha: .28)),
        );
      }
      return;
    }
    final de = e == EstadoBroto.dePe, h = de ? 11.0 : 4.0;
    for (final (a, bb) in const [
      (12.0, 12.0),
      (28.0, 12.0),
      (12.0, 28.0),
      (28.0, 28.0),
      (20.0, 20.0),
    ]) {
      final tri = Path()
        ..moveTo(x + a - 5, y + bb + 4)
        ..lineTo(x + a, y + bb + 4 - h)
        ..lineTo(x + a + 5, y + bb + 4)
        ..close();
      c.drawPath(tri, _p(de ? Cores.espinho : const Color(0xFFF08AA2)));
      c.drawPath(tri, _traco(const Color(0xFF2A0D1A), de ? 2 : 1.5));
    }
  }

  void _boia(Canvas c, double x, double y, bool salva) {
    c.drawCircle(
      Offset(x, y),
      19,
      _p((salva ? Cores.aguaSalva : Cores.agua).withValues(alpha: .85)),
    );
    for (var i = 0; i < 4; i++) {
      c.drawArc(
        Rect.fromCircle(center: Offset(x, y), radius: 10),
        i * kTau / 4,
        kTau / 4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = i.isOdd ? Cores.tinta : Cores.espinho,
      );
    }
    c.drawCircle(Offset(x, y), 13.5, _traco(const Color(0xFF2A0D1A), 1.5));
    c.drawCircle(Offset(x, y), 6.5, _traco(const Color(0xFF2A0D1A), 1.5));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class Particula {
  Particula(this.x, this.y, this.vx, this.vy, this.vida, this.cor);
  double x, y, vx, vy, vida;
  final Color cor;

  static List<Particula> explosao(
    double x,
    double y,
    int n,
    List<Color> cores, {
    double min = 60,
    double max = 200,
  }) {
    final r = math.Random();
    return [
      for (var i = 0; i < n; i++)
        () {
          final a = r.nextDouble() * kTau,
              v = min + r.nextDouble() * (max - min);
          return Particula(
            x,
            y,
            math.cos(a) * v,
            math.sin(a) * v,
            .5,
            cores[i % cores.length],
          );
        }(),
    ];
  }

  static void andar(List<Particula> ps, double dt) {
    for (final q in ps) {
      q.x += q.vx * dt;
      q.y += q.vy * dt;
      q.vx *= .9;
      q.vy *= .9;
      q.vida -= dt;
    }
    ps.removeWhere((q) => q.vida <= 0);
  }
}

/// A cena do menu: a capivara boia numa ilhota cercada de espinhos.
class PinturaMenu extends CustomPainter {
  PinturaMenu(this.t, {required this.visual, super.repaint});
  final double t;
  final Visual visual;

  @override
  void paint(Canvas c, Size size) {
    const g = 36.0;
    for (var y = 0.0; y < size.height + g; y += g) {
      for (var x = 0.0; x < size.width + g; x += g) {
        c.drawRect(
          Rect.fromLTWH(x, y, g, g),
          _p(
            ((x / g + y / g) % 2) == 1 ? const Color(0xFF123F3E) : Cores.fundo,
          ),
        );
      }
    }
    for (var y = 0.0; y < size.height; y += 72) {
      for (var x = -40.0; x < size.width; x += 96) {
        _ondas(
          c,
          x + ((y / 72) % 2) * 48,
          y,
          math.sin(t * 1.5 + x * .05 + y) * 4,
          alfa: .12,
        );
      }
    }
    final s = math.min(size.width / 360, size.height / 640) * 1.15;
    c.save();
    c.translate(size.width / 2, size.height * .47);
    c.scale(s);
    c.drawOval(
      Rect.fromCenter(center: const Offset(0, 8), width: 156, height: 112),
      _p(Colors.black.withValues(alpha: .25)),
    );
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 160, height: 112),
      _p(Cores.agua),
    );
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 88, height: 60),
      _p(Cores.areia),
    );
    desenharLaranja(c, -30, -6 + math.sin(t * 3) * 1.5);
    desenharLaranja(c, 32, 8 + math.sin(t * 3 + 1) * 1.5);
    desenharCapi(
      c,
      0,
      math.sin(t * 2) * 2,
      math.sin(t * 2) * .8,
      math.sin(t * .4) > 0 ? 1 : -1,
      escala: 2.2,
      visual: visual,
      humor: Humor.menu,
    );
    for (var i = 0; i < 5; i++) {
      final a = t * .9 + i * kTau / 5, r = 118 + math.sin(t * 1.3 + i) * 10;
      desenharEspinho(
        c,
        math.cos(a) * r,
        math.sin(a) * r * .72,
        t * 3 + i,
        escala: 1.3,
      );
    }
    final ga = -t * .6;
    desenharJacare(c, math.cos(ga) * 170, math.sin(ga) * 120, 0, 0, t * 1.5);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant PinturaMenu old) => true;
}
