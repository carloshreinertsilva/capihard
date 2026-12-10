import 'dart:math' as math;

import 'fases.dart';

/// Velocidade da Capi com o joystick todo inclinado (unidades por segundo).
const double kVelocidade = 130;

/// Quanto o arrasto anda no máximo por segundo.
const double kVelocidadeArrasto = 240;

/// Lentidão: os espinhos andam a esta fração da velocidade.
const double kLentidao = .75;

const _correnteza = {'<': (-1, 0), '>': (1, 0), '^': (0, -1), 'v': (0, 1)};

/// Direção da correnteza de uma casa, ou nula.
(int, int)? correnteza(String casa) => _correnteza[casa];

class Laranja {
  Laranja(this.x, this.y);
  final double x, y;
  bool pega = false;

  /// Guardada na água: não volta mais ao morrer.
  bool guardada = false;
}

/// O que aconteceu num passo da partida (para som, vibração e avisos).
enum Acontecimento {
  pegouLaranja,
  salvouNaAgua,
  salvouNaBoia,
  morreu,
  renasceu,
  venceu,
  fantasmaFoiEmbora,
  lentidaoAcabou,
}

/// Uma partida de uma fase: a Capi, o tempo, os espinhos, as laranjas, a
/// água que salva e as ajudas (Capi-fantasma, boia e lentidão). Não desenha
/// nada: a tela lê o estado e manda a direção do dedo.
class Partida {
  Partida(this.fase) {
    for (var r = 0; r < kLinhas; r++) {
      for (var c = 0; c < kColunas; c++) {
        if (fase.mapa[r][c] == 'o') laranjas.add(Laranja(centro(c), centro(r)));
      }
    }
    _aguas();
    inicio = _escolher('S');
    _colocar(inicio);
  }

  final Fase fase;
  final laranjas = <Laranja>[];

  /// Pontos de água (C) em grupos: cada grupo salva num ponto só.
  final pontosAgua = <(double, double)>[];
  final _grupoDaCasa = <int, int>{};

  late (double, double) inicio;
  double x = 0, y = 0;

  /// Para que lado a Capi olha (1 direita, -1 esquerda).
  double olhar = 1;

  /// Andando (para o balanço do desenho).
  bool andando = false;

  /// Para onde a Capi está virada no desenho (de frente, de costas ou de
  /// lado); fica como estava quando ela para.
  Rumo rumo = Rumo.baixo;

  /// Tempo da fase (os espinhos andam com ele).
  double t = 0;

  /// Ponto salvo: -1 começo, -2 boia, 0+ grupo de água.
  int salvo = -1;

  /// Tempo que falta para renascer (>0 = morta).
  double morta = 0;
  bool vencida = false;
  int mortes = 0;

  /// Onde a Capi morreu (as marquinhas no chão).
  final marcas = <(double, double)>[];

  int fantasma = 0, lentidao = 0;
  bool boia = false;

  /// Usou alguma ajuda nesta fase.
  bool ajudada = false;

  /// Arrasto pendente (modo arrastar).
  double _px = 0, _py = 0;

  int get pegas => laranjas.where((l) => l.pega).length;
  bool get temBoia => fase.boia != null;

  int _chave(int c, int r) => r * kColunas + c;

  void _aguas() {
    final visto = <int>{};
    for (var r = 0; r < kLinhas; r++) {
      for (var c = 0; c < kColunas; c++) {
        if (fase.mapa[r][c] != 'C' || visto.contains(_chave(c, r))) continue;
        final fila = [(c, r)], casas = <(int, int)>[];
        visto.add(_chave(c, r));
        while (fila.isNotEmpty) {
          final (a, b) = fila.removeLast();
          casas.add((a, b));
          for (final (da, db) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            final na = a + da, nb = b + db;
            if (fase.casa(na, nb) == 'C' && visto.add(_chave(na, nb))) {
              fila.add((na, nb));
            }
          }
        }
        final id = pontosAgua.length;
        pontosAgua.add(_maisCentral(casas));
        for (final (a, b) in casas) {
          _grupoDaCasa[_chave(a, b)] = id;
        }
      }
    }
  }

  (double, double) _maisCentral(List<(int, int)> casas) {
    final ax = casas.fold<double>(0, (s, p) => s + p.$1) / casas.length;
    final ay = casas.fold<double>(0, (s, p) => s + p.$2) / casas.length;
    double d((int, int) p) =>
        math.sqrt(math.pow(p.$1 - ax, 2) + math.pow(p.$2 - ay, 2));
    final m = [...casas]..sort((a, b) => d(a).compareTo(d(b)));
    return (centro(m.first.$1), centro(m.first.$2));
  }

  (double, double) _escolher(String ch) {
    final casas = <(int, int)>[];
    for (var r = 0; r < kLinhas; r++) {
      for (var c = 0; c < kColunas; c++) {
        if (fase.mapa[r][c] == ch) casas.add((c, r));
      }
    }
    return _maisCentral(casas);
  }

  /// Grupo de água da casa onde a Capi está, ou nulo.
  int? grupoEm(double px, double py) =>
      _grupoDaCasa[_chave((px / kCasa).floor(), (py / kCasa).floor())];

  bool _naBoia(double px, double py, double h) {
    final b = fase.boia;
    return boia &&
        b != null &&
        (px - b.$1).abs() < h + 14 &&
        (py - b.$2).abs() < h + 14;
  }

  /// A Capi (meia-largura [h]) cabe em (px, py)? [seco]: o jacaré não entra
  /// na água nem na boia.
  bool livre(double px, double py, {double h = 10, bool seco = false}) {
    for (final (a, b) in [
      (px - h, py - h),
      (px + h, py - h),
      (px - h, py + h),
      (px + h, py + h),
    ]) {
      final v = fase.em(a, b);
      if (v == '#') return false;
      if (seco && (v == 'S' || v == 'E' || v == 'C')) return false;
    }
    return !(seco && _naBoia(px, py, h));
  }

  void _colocar((double, double) p) {
    x = p.$1;
    y = p.$2;
    _px = 0;
    _py = 0;
    for (final h in fase.perigos) {
      if (h is Jacare) h.voltar();
    }
  }

  double _moverEixo(bool emX, double d) {
    if (d == 0) return 0;
    final nx = emX ? x + d : x, ny = emX ? y : y + d;
    if (livre(nx, ny)) {
      x = nx;
      y = ny;
      return d;
    }
    final s = d.sign * .5;
    var m = 0.0;
    while ((m + s).abs() <= d.abs()) {
      final tx = emX ? x + s : x, ty = emX ? y : y + s;
      if (!livre(tx, ty)) break;
      x = tx;
      y = ty;
      m += s;
    }
    return m;
  }

  /// Arrasto do dedo (modo arrastar), em unidades do jogo.
  void arrastar(double dx, double dy) {
    if (morta > 0 || vencida) return;
    _px += dx;
    _py += dy;
    final m = math.sqrt(_px * _px + _py * _py);
    if (m > 80) {
      _px *= 80 / m;
      _py *= 80 / m;
    }
  }

  /// Volta tudo ao começo da fase (laranjas também).
  void doComeco() {
    t = 0;
    salvo = -1;
    for (final l in laranjas) {
      l.pega = false;
      l.guardada = false;
    }
    _colocar(inicio);
  }

  (double, double) get pontoSalvo {
    if (salvo == -2 && fase.boia != null) return fase.boia!;
    if (salvo >= 0) return pontosAgua[salvo];
    return inicio;
  }

  void _renascer() {
    if (fantasma > 0) {
      doComeco();
    } else {
      _colocar(pontoSalvo);
      for (final l in laranjas) {
        if (l.pega && !l.guardada) l.pega = false;
      }
    }
  }

  /// Mata a Capi (também usado pelos testes).
  List<Acontecimento> morrer() {
    final ev = [Acontecimento.morreu];
    marcas.add((x, y));
    mortes++;
    morta = .22;
    if (fantasma > 0 && --fantasma == 0) {
      ev.add(Acontecimento.fantasmaFoiEmbora);
    }
    if (lentidao > 0 && --lentidao == 0) ev.add(Acontecimento.lentidaoAcabou);
    return ev;
  }

  /// Ajudas: a Capi-fantasma volta tudo ao começo.
  void ligarFantasma() {
    ajudada = true;
    fantasma = 3;
    doComeco();
  }

  void ligarBoia() {
    ajudada = true;
    boia = true;
  }

  void ligarLentidao() {
    ajudada = true;
    lentidao = 3;
  }

  /// Posição da Capi-fantasma agora (e se anda para a esquerda).
  (double, double, bool)? get posFantasma {
    final g = fase.fantasma;
    if (g.isEmpty) return null;
    final f = math.min(g.length - 1.0, t / passoFantasma);
    final i = f.floor(), j = math.min(g.length - 1, i + 1), a = f - i;
    return (
      g[i].$1 + (g[j].$1 - g[i].$1) * a,
      g[i].$2 + (g[j].$2 - g[i].$2) * a,
      g[j].$1 < g[i].$1,
    );
  }

  /// Para onde a fantasma está virada.
  Rumo get rumoFantasma {
    final g = fase.fantasma;
    if (g.length < 2) return Rumo.baixo;
    final f = math.min(g.length - 1.0, t / passoFantasma);
    var i = math.min(g.length - 2, f.floor());
    // parada num ponto: olha o último trecho em que andou
    while (i > 0 && g[i] == g[i + 1]) {
      i--;
    }
    return rumoDe(g[i + 1].$1 - g[i].$1, g[i + 1].$2 - g[i].$2, Rumo.baixo);
  }

  /// Passo do caminho gravado (segundos); vem do arquivo das fases.
  static double passoFantasma = .06;

  /// Avança [dt] segundos com o joystick em ([jx], [jy]) (comprimento até 1).
  List<Acontecimento> passo(double dt, {double jx = 0, double jy = 0}) {
    final ev = <Acontecimento>[];
    if (vencida) return ev;
    final k = lentidao > 0 ? kLentidao : 1.0;
    t += dt * k;
    if (morta > 0) {
      morta -= dt;
      if (morta <= 0) {
        _renascer();
        ev.add(Acontecimento.renasceu);
      }
      return ev;
    }
    final ox = x, oy = y;
    andando = false;
    final pm = math.sqrt(_px * _px + _py * _py);
    if (pm > 0) {
      final mx = kVelocidadeArrasto * dt, f = pm > mx ? mx / pm : 1.0;
      final dx = _px * f, dy = _py * f;
      final ax = _moverEixo(true, dx), ay = _moverEixo(false, dy);
      _px -= dx;
      _py -= dy;
      if (ax != dx) _px = 0;
      if (ay != dy) _py = 0;
      andando = pm > .5;
    }
    if (jx != 0 || jy != 0) {
      _moverEixo(true, jx * kVelocidade * dt);
      _moverEixo(false, jy * kVelocidade * dt);
      andando = true;
    }
    final cor = correnteza(fase.em(x, y));
    if (cor != null) {
      final ps = fase.empurrao * dt;
      _moverEixo(true, cor.$1 * ps);
      _moverEixo(false, cor.$2 * ps);
    }
    if (x != ox) olhar = x > ox ? 1 : -1;
    if (andando) rumo = rumoDe(x - ox, y - oy, rumo);

    for (final h in fase.perigos) {
      if (h is! Jacare || fantasma > 0) continue;
      final dx = x - h.x, dy = y - h.y, m = math.sqrt(dx * dx + dy * dy);
      if (m <= 1) continue;
      final st = h.vel * dt * k, nx = h.x + dx / m * st, ny = h.y + dy / m * st;
      if (livre(nx, h.y, h: 9, seco: true)) h.x = nx;
      if (livre(h.x, ny, h: 9, seco: true)) h.y = ny;
    }
    for (final l in laranjas) {
      if (!l.pega &&
          math.sqrt(math.pow(l.x - x, 2) + math.pow(l.y - y, 2)) < 17) {
        l.pega = true;
        ev.add(Acontecimento.pegouLaranja);
      }
    }
    final z = fase.em(x, y);
    if (z == 'C' && fantasma <= 0) {
      final id = grupoEm(x, y)!;
      if (id != salvo) {
        salvo = id;
        ev.add(Acontecimento.salvouNaAgua);
      }
      for (final l in laranjas) {
        if (l.pega) l.guardada = true;
      }
    }
    final b = fase.boia;
    if (boia &&
        b != null &&
        fantasma <= 0 &&
        math.sqrt(math.pow(x - b.$1, 2) + math.pow(y - b.$2, 2)) < 18) {
      if (salvo != -2) {
        salvo = -2;
        ev.add(Acontecimento.salvouNaBoia);
      }
      for (final l in laranjas) {
        if (l.pega) l.guardada = true;
      }
    }
    if (z == 'E' && laranjas.every((l) => l.pega)) {
      vencida = true;
      ev.add(Acontecimento.venceu);
      return ev;
    }
    if (tocaPerigo()) ev.addAll(morrer());
    return ev;
  }

  /// A Capi encosta num espinho, no jacaré ou num broto de pé agora?
  bool tocaPerigo() {
    for (final h in fase.perigos) {
      if (h is Jacare && fantasma > 0) continue;
      final (hx, hy) = h.pos(t);
      final qx = hx.clamp(x - 8, x + 8), qy = hy.clamp(y - 8, y + 8);
      if ((hx - qx) * (hx - qx) + (hy - qy) * (hy - qy) < h.raio * h.raio) {
        return true;
      }
    }
    for (final s in fase.brotos) {
      if (s.estado(t) != EstadoBroto.dePe) continue;
      // 8 px de folga em cada lado: a ponta do broto só mata no miolo da casa
      // (e a Capi passa na diagonal entre dois brotos de pé, como o robô).
      final x0 = s.c * kCasa + 8,
          x1 = x0 + kCasa - 16,
          y0 = s.r * kCasa + 8,
          y1 = y0 + kCasa - 16;
      if (x + 8 > x0 && x - 8 < x1 && y + 8 > y0 && y - 8 < y1) return true;
    }
    return false;
  }
}

/// Para onde a Capi está virada no desenho.
enum Rumo { baixo, cima, lado }

/// O rumo de um passo ([dx], [dy]). Na diagonal fica o [atual], se ainda
/// servir, para o desenho não ficar trocando de vista a cada quadro.
Rumo rumoDe(double dx, double dy, Rumo atual) {
  final ax = dx.abs(), ay = dy.abs();
  if (ax < 1e-6 && ay < 1e-6) return atual;
  final serveLado = ax > ay * .5, serveVertical = ay > ax * .5;
  if (atual == Rumo.lado && serveLado) return atual;
  if (atual == Rumo.cima && serveVertical && dy < 0) return atual;
  if (atual == Rumo.baixo && serveVertical && dy > 0) return atual;
  if (ax >= ay) return Rumo.lado;
  return dy < 0 ? Rumo.cima : Rumo.baixo;
}
