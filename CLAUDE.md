# CapiHard — instruções para o Claude Code

Jogo de desviar em Flutter (veja o `README.md`).

## Fluxo de trabalho

- **Nada vai direto para `main`.** Toda mudança vai numa branch
  (`claude/<assunto>`) e entra por pull request, com o CI verde.
- Antes do PR: `dart format lib test`, `flutter analyze`, `flutter test` e,
  se mexer em tela ou jogabilidade, os testes do navegador (`e2e/`).
- Textos para o jogador e mensagens de commit/PR em português.
- **Produção na Google Play só depois de o Carlos confirmar no chat, a cada
  versão.** Teste interno e TestFlight podem ser enviados sem perguntar.

## A regra da ficha (lição das rejeições da Apple no CapiBlocks)

Tudo o que a ficha das lojas promete precisa existir na tela e ter teste.
Mudou a ficha (`distribution/ficha/`)? Atualize `docs/loja/promessas.json`.
Criou algo visível ao jogador? Dê rótulo de acessibilidade ao botão e um
teste no `e2e/`. A Loja aparece desde a primeira tela, "Restaurar compras"
é um botão de verdade (Loja e Ajustes), e o resultado aparece numa janela
por cima. O revisor costuma usar iPad: o projeto `ipad` roda no CI.

## Pontos de atenção

- Todo texto que o jogador vê passa por `tr('texto em português')` (ou
  `trN`), com a tradução em `tool/textos/geral.tsv` (rode
  `python tool/textos/gerar.py`). Nomes e dicas das fases ficam em
  `lib/l10n/textos/fases.dart`. `test/traducoes_test.dart` falha se faltar.
- Mudou o gerador de fases? Rode o robô (veja o README) e
  `flutter test test/fases_test.dart`.
- Anúncios: sem banner, nada durante a partida, regras em `lib/core/regras.dart`.
- Nunca subir a chave de assinatura do Android (`android/key.properties`,
  `*.jks`).
