import 'dart:convert';
import 'dart:math' as math;

/// Tamanho de uma casa da fase, em unidades do jogo.
const double kCasa = 40;
const int kColunas = 9;
const int kLinhas = 15;
const double kLargura = kColunas * kCasa;
const double kAltura = kLinhas * kCasa;
const double kTau = math.pi * 2;

/// Centro da casa [v] (coluna ou linha) em unidades do jogo.
double centro(num v) => (v + .5) * kCasa;

/// Um espinho que se move (ou o jacaré, que persegue).
sealed class Perigo {
  Perigo(this.raio);
  final double raio;

  /// Posição no instante [t] (o jacaré tem posição própria; veja [Jacare]).
  (double, double) pos(double t);

  static Perigo deJson(Map<String, dynamic> j) {
    final rad = (j['rad'] as num).toDouble();
    double d(String k) => (j[k] as num).toDouble();
    switch (j['k']) {
      case 'line':
      case 'loop':
        return Trilho(
          rad,
          [
            for (final p in j['pts'] as List)
              ((p[0] as num).toDouble(), (p[1] as num).toDouble()),
          ],
          d('speed'),
          d('phase'),
          laco: j['k'] == 'loop',
        );
      case 'orb':
        return Orbita(rad, d('cx'), d('cy'), d('r'), d('w'), d('a'));
      case 'pulse':
        return Pulso(
          rad,
          d('cx'),
          d('cy'),
          d('r0'),
          d('r1'),
          d('pw'),
          d('w'),
          d('po'),
          d('a'),
        );
      case 'chase':
        return Jacare(rad, d('sx'), d('sy'), d('speed'));
    }
    throw FormatException('perigo desconhecido: ${j['k']}');
  }
}

/// Vai e volta numa linha quebrada ([laco] = falso) ou dá voltas num
/// caminho fechado ([laco] = verdadeiro), com velocidade constante.
class Trilho extends Perigo {
  Trilho(
    super.raio,
    List<(double, double)> pts,
    this.vel,
    this.fase, {
    required this.laco,
  }) {
    final p = [...pts];
    if (laco) p.add(p.first);
    for (var i = 0; i < p.length - 1; i++) {
      final l = math.sqrt(
        math.pow(p[i + 1].$1 - p[i].$1, 2) + math.pow(p[i + 1].$2 - p[i].$2, 2),
      );
      _seg.add((p[i], p[i + 1], l));
      comprimento += l;
    }
  }
  final double vel, fase;
  final bool laco;
  final List<((double, double), (double, double), double)> _seg = [];
  double comprimento = 0;

  @override
  (double, double) pos(double t) {
    double s;
    if (laco) {
      s =
          ((fase * comprimento + vel * t) % comprimento + comprimento) %
          comprimento;
    } else {
      final l2 = 2 * comprimento;
      s = ((fase * l2 + vel * t) % l2 + l2) % l2;
      if (s > comprimento) s = l2 - s;
    }
    for (final (a, b, l) in _seg) {
      if (s <= l) {
        final f = l == 0 ? 0.0 : s / l;
        return (a.$1 + (b.$1 - a.$1) * f, a.$2 + (b.$2 - a.$2) * f);
      }
      s -= l;
    }
    return _seg.last.$2;
  }
}

/// Gira em volta de um centro (raio 0 = espinho parado).
class Orbita extends Perigo {
  Orbita(super.raio, this.cx, this.cy, this.r, this.w, this.a);
  final double cx, cy, r, w, a;
  @override
  (double, double) pos(double t) {
    final ang = a + w * t;
    return (cx + math.cos(ang) * r, cy + math.sin(ang) * r);
  }
}

/// Gira em volta de um centro com o raio abrindo e fechando (os anéis).
class Pulso extends Perigo {
  Pulso(
    super.raio,
    this.cx,
    this.cy,
    this.r0,
    this.r1,
    this.pw,
    this.w,
    this.po,
    this.a,
  );
  final double cx, cy, r0, r1, pw, w, po, a;
  @override
  (double, double) pos(double t) {
    final r = r0 + (r1 - r0) * (.5 - .5 * math.cos(pw * t + po));
    final ang = a + w * t;
    return (cx + math.cos(ang) * r, cy + math.sin(ang) * r);
  }
}

/// O jacaré: persegue a capivara, mas não entra na água.
class Jacare extends Perigo {
  Jacare(super.raio, this.sx, this.sy, this.vel) : x = sx, y = sy;
  final double sx, sy, vel;
  double x, y;
  void voltar() {
    x = sx;
    y = sy;
  }

  @override
  (double, double) pos(double t) => (x, y);
}

/// Estado de um broto (espinho que sai do chão).
enum EstadoBroto { dormindo, avisando, dePe }

class Broto {
  const Broto(this.c, this.r, this.periodo, this.fase, this.duracao);
  final int c, r;
  final double periodo, fase, duracao;

  /// Quanto tempo antes de subir os espinhos avisam (pontinhas).
  static double aviso = .4;

  EstadoBroto estado(double t) {
    final f = ((t / periodo + fase) % 1 + 1) % 1;
    if (f < duracao) return EstadoBroto.dePe;
    return (1 - f) * periodo < aviso
        ? EstadoBroto.avisando
        : EstadoBroto.dormindo;
  }
}

class Mundo {
  const Mundo(this.nome, this.descricao, this.cor);
  final String nome, descricao;
  final int cor;
}

/// Uma fase: o mapa (# parede, . areia, o laranja, S começo, E fim, C água
/// que salva, < > ^ v correnteza), os espinhos, os brotos e o caminho que o
/// robô achou (a Capi-fantasma), com a boia.
class Fase {
  Fase({
    required this.indice,
    required this.mundo,
    required this.numero,
    required this.chefe,
    required this.nome,
    required this.dica,
    required this.mapa,
    required this.empurrao,
    required this.perigos,
    required this.brotos,
    required this.fantasma,
    required this.boia,
  });
  final int indice, mundo, numero;
  final bool chefe;
  final String nome, dica;
  final List<String> mapa;
  final double empurrao;
  final List<Perigo> perigos;
  final List<Broto> brotos;

  /// Posições (x, y) da Capi-fantasma a cada [Fases.passoFantasma] segundos.
  final List<(double, double)> fantasma;
  final (double, double)? boia;

  bool get temJacare => perigos.any((p) => p is Jacare);

  String casa(int c, int r) =>
      (r >= 0 && r < kLinhas && c >= 0 && c < kColunas) ? mapa[r][c] : '#';
  String em(double x, double y) =>
      casa((x / kCasa).floor(), (y / kCasa).floor());
}

class Fases {
  Fases._(this.mundos, this.fases, this.porMundo, this.passoFantasma);
  final List<Mundo> mundos;
  final List<Fase> fases;
  final int porMundo;
  final double passoFantasma;

  int get total => fases.length;
  Fase doMundo(int mundo, int numero) => fases[mundo * porMundo + numero];

  static Fases deJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    Broto.aviso = (j['warn'] as num).toDouble();
    final mundos = [
      for (final m in j['worlds'] as List)
        Mundo(
          m['name'] as String,
          m['desc'] as String,
          int.parse((m['col'] as String).substring(1), radix: 16) | 0xFF000000,
        ),
    ];
    final fases = <Fase>[];
    for (final (k, l) in (j['levels'] as List).indexed) {
      final g = base64Decode(l['ghost'] as String);
      final boia = l['boia'] as List?;
      fases.add(
        Fase(
          indice: k,
          mundo: l['w'] as int,
          numero: l['i'] as int,
          chefe: l['boss'] as bool,
          nome: l['name'] as String,
          dica: l['tip'] as String,
          mapa: [for (final r in l['map'] as List) r as String],
          empurrao: (l['push'] as num).toDouble(),
          perigos: [
            for (final h in l['hz'] as List)
              Perigo.deJson(h as Map<String, dynamic>),
          ],
          brotos: [
            for (final s in l['sp'] as List)
              Broto(
                s[0] as int,
                s[1] as int,
                (s[2] as num).toDouble(),
                (s[3] as num).toDouble(),
                (s[4] as num).toDouble(),
              ),
          ],
          fantasma: [
            for (var i = 0; i + 1 < g.length; i += 2)
              (g[i] * 5 + 2.5, g[i + 1] * 5 + 2.5),
          ],
          boia: boia == null
              ? null
              : ((boia[0] as num).toDouble(), (boia[1] as num).toDouble()),
        ),
      );
    }
    return Fases._(
      mundos,
      fases,
      j['per'] as int,
      (j['ghostStep'] as num).toDouble(),
    );
  }
}
