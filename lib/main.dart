import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'core/fases.dart';
import 'core/progresso.dart';
import 'jogo/capi_arte.dart';
import 'jogo/jogo.dart';
import 'jogo/pintura.dart';
import 'l10n/idioma.dart';
import 'servicos/anuncios.dart';
import 'servicos/armazem.dart';
import 'servicos/estatisticas.dart';
import 'servicos/loja.dart';
import 'servicos/musica/musica.dart';
import 'servicos/musica/tocador.dart';
import 'servicos/sons.dart';
import 'telas/abertura.dart';
import 'telas/comum.dart';
import 'telas/tela_introducao.dart';
import 'telas/telas_menu.dart';
import 'testes/ponte.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  if (kPonteDeTestes) {
    SemanticsBinding.instance.ensureSemantics();
    Sons.mudo = true;
  }
  // A abertura já fala a língua do celular; a escolhida nos Ajustes vem
  // com o progresso.
  Lingua.atual.value = Idioma.doCelular(
    WidgetsBinding.instance.platformDispatcher.locale.languageCode,
  );
  runApp(const Inicio());
}

/// Carrega tudo o que o jogo precisa e o monta.
Future<Jogo> _carregar() async {
  final ponte = PonteDeTestes.instancia;
  final fases = Fases.deJson(await rootBundle.loadString('assets/fases.json'));
  final armazem = await Armazem.abrir();
  final progresso = armazem.ler();
  await Future.wait([CapiArte.carregar(), Capi3D.carregar(progresso.visual)]);
  if (progresso.idioma != null) {
    Lingua.atual.value = Idioma.porCodigo(progresso.idioma!);
  }
  tituloVoltar = () => tr('Voltar');

  final anuncios = kPonteDeTestes
      ? AnunciosDeTeste()
      : (ServicoAnuncios.admob() ?? SemAnunciosWeb());
  final jogo = Jogo(
    fases: fases,
    progresso: progresso,
    armazem: armazem,
    anuncios: anuncios,
    musica: Musica(
      ligada: progresso.musica,
      tocador: kPonteDeTestes ? null : Tocador(),
    ),
    loja: (p, salvar) => kPonteDeTestes
        ? LojaDeTeste(p, salvar)
        : (ServicoLoja.lojas(p, salvar) ?? SemLoja(p, salvar)),
  );
  if (kPonteDeTestes) _ligarPonte(ponte, jogo);
  return jogo;
}

/// A abertura com a barra de carregamento e, quando o jogo carregou, o
/// jogo.
class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  /// Tempo mínimo da abertura, para a barra não piscar (os testes do
  /// navegador não esperam).
  static const _minimo = Duration(milliseconds: 1400);

  final _pronto = ValueNotifier(false);
  Jogo? _jogo;
  var _erro = false;

  @override
  void initState() {
    super.initState();
    _abrir();
  }

  Future<void> _abrir() async {
    setState(() => _erro = false);
    _pronto.value = false;
    final relogio = Stopwatch()..start();
    final Jogo jogo;
    try {
      jogo = await _carregar();
    } catch (e, pilha) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: pilha, library: 'abertura'),
      );
      if (mounted) setState(() => _erro = true);
      return;
    }
    if (!kPonteDeTestes) {
      final falta = _minimo - relogio.elapsed;
      if (falta > Duration.zero) await Future<void>.delayed(falta);
      _pronto.value = true;
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    if (!mounted) return;
    setState(() => _jogo = jogo);
    if (kPonteDeTestes) {
      Estatisticas.iniciar(
        ligada: jogo.progresso.estatisticas,
        criar: () async => _estatisticasDeTeste,
      );
    } else {
      Estatisticas.iniciar(ligada: jogo.progresso.estatisticas);
    }
    jogo.musica.tocar(Trilha.menu);
    if (!kIsWeb) {
      jogo.anuncios.iniciar();
      jogo.loja.iniciar();
    }
  }

  @override
  void dispose() {
    _pronto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final jogo = _jogo;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Cores.fundo,
        child: AnimatedSwitcher(
          // A abertura some antes de o menu aparecer (a pintura do lago fica
          // em lugares diferentes nas duas telas).
          duration: const Duration(milliseconds: 500),
          transitionBuilder: (filho, anim) => FadeTransition(
            opacity: CurvedAnimation(
              parent: anim,
              curve: const Interval(.5, 1),
            ),
            child: filho,
          ),
          child: jogo == null
              ? Abertura(
                  key: const ValueKey('abertura'),
                  erro: _erro,
                  aoTentarDeNovo: _abrir,
                  pronto: _pronto,
                )
              : AppCapiHard(key: const ValueKey('jogo'), jogo: jogo),
        ),
      ),
    );
  }
}

Map<String, Object? Function(Object?)> _comandosGerais = {};

final _estatisticasDeTeste = EstatisticasDeTeste();

void _ligarPonte(PonteDeTestes ponte, Jogo jogo) {
  var adiantar = Duration.zero;
  jogo.relogio = () => DateTime.now().add(adiantar);
  final anuncios = jogo.anuncios as AnunciosDeTeste;
  final loja = jogo.loja as LojaDeTeste;
  // Os testes rodam como Android e só anotam os links.
  final links = <String>[];
  jogo
    ..iphone = false
    ..abrirLink = (link) async {
      links.add('$link');
      return true;
    };
  ponte.estadoGeral = () => {
    'progresso': jogo.progresso.toJson(),
    'intervalos': anuncios.intervalos,
    'recompensados': anuncios.recompensados,
    'podeIntervalo': jogo.podeIntervalo(0),
    'idioma': Lingua.idioma.name,
    'contaDaLoja': loja.conta.toList(),
    'links': links,
    'estatisticasLigadas': _estatisticasDeTeste.ligada,
    'eventos': _estatisticasDeTeste.eventos,
  };
  ponte.instalar();
  // Comandos que valem em qualquer tela (as telas acrescentam os seus).
  _comandosGerais = {
    'progresso': (a) {
      final novo = Progresso.ler(a! as String);
      final p = jogo.progresso;
      p
        ..melhor.clear()
        ..melhor.addAll(novo.melhor)
        ..ajudadas.clear()
        ..ajudadas.addAll(novo.ajudadas)
        ..puladas.clear()
        ..puladas.addAll(novo.puladas)
        ..laranjas = novo.laranjas
        ..mortes = novo.mortes
        ..tempoJogo = novo.tempoJogo
        ..desdeAnuncio = novo.desdeAnuncio
        ..ultimoAnuncio = novo.ultimoAnuncio
        ..compras.clear()
        ..compras.addAll(novo.compras)
        ..introVista = novo.introVista;
      jogo.salvar();
      return true;
    },
    'iphone': (a) {
      jogo.iphone = a! as bool;
      jogo.salvar();
      return true;
    },
    'semVideo': (a) {
      anuncios.semVideo = a! as bool;
      return true;
    },
    'adiantarRelogio': (a) {
      adiantar += Duration(seconds: (a! as num).toInt());
      return true;
    },
  };
  ponte.comandos.addAll(_comandosGerais);
}

/// Põe de volta os comandos gerais toda vez que uma tela troca os seus.
class _Observador extends NavigatorObserver {
  void _repor() {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => PonteDeTestes.instancia.comandos.addAll(_comandosGerais),
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _repor();
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _repor();
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _repor();
}

class AppCapiHard extends StatelessWidget {
  const AppCapiHard({super.key, required this.jogo});
  final Jogo jogo;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Idioma>(
    valueListenable: Lingua.atual,
    builder: (_, idioma, _) => MaterialApp(
      key: ValueKey(idioma),
      title: 'CapiHard',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [_Observador()],
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Fredoka',
        scaffoldBackgroundColor: Cores.fundo,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Cores.agua,
          brightness: Brightness.dark,
          primary: Cores.laranja,
        ),
        dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF16312F)),
      ),
      home: jogo.progresso.introVista
          ? TelaInicio(jogo: jogo)
          : TelaIntroducao(jogo: jogo),
    ),
  );
}
