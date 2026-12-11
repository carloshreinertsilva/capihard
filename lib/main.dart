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
import 'servicos/loja.dart';
import 'servicos/musica/musica.dart';
import 'servicos/musica/tocador.dart';
import 'servicos/sons.dart';
import 'telas/comum.dart';
import 'telas/tela_introducao.dart';
import 'telas/telas_menu.dart';
import 'testes/ponte.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final ponte = PonteDeTestes.instancia;
  if (kPonteDeTestes) {
    SemanticsBinding.instance.ensureSemantics();
    Sons.mudo = true;
  }
  final fases = Fases.deJson(await rootBundle.loadString('assets/fases.json'));
  final armazem = await Armazem.abrir();
  final progresso = armazem.ler();
  await Future.wait([CapiArte.carregar(), Capi3D.carregar(progresso.visual)]);
  final celular =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  Lingua.atual.value = progresso.idioma == null
      ? Idioma.doCelular(celular)
      : Idioma.porCodigo(progresso.idioma!);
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
  runApp(AppCapiHard(jogo: jogo));
  jogo.musica.tocar(Trilha.menu);
  if (!kIsWeb) {
    jogo.anuncios.iniciar();
    jogo.loja.iniciar();
  }
}

Map<String, Object? Function(Object?)> _comandosGerais = {};

void _ligarPonte(PonteDeTestes ponte, Jogo jogo) {
  var adiantar = Duration.zero;
  jogo.relogio = () => DateTime.now().add(adiantar);
  final anuncios = jogo.anuncios as AnunciosDeTeste;
  final loja = jogo.loja as LojaDeTeste;
  ponte.estadoGeral = () => {
    'progresso': jogo.progresso.toJson(),
    'intervalos': anuncios.intervalos,
    'recompensados': anuncios.recompensados,
    'podeIntervalo': jogo.podeIntervalo(0),
    'idioma': Lingua.idioma.name,
    'contaDaLoja': loja.conta.toList(),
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
