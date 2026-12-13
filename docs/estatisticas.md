# Estatísticas de uso (Firebase Analytics)

O Android e o iPhone registram eventos anônimos (`lib/servicos/estatisticas.dart`),
para saber onde as pessoas travam e se elas voltam. O jogador desliga em
**Ajustes → Estatísticas de uso**. Nada alimenta anúncios. A web não registra.

| Evento | Quando | Dados |
|---|---|---|
| `screen_open` | abriu uma tela (menos a partida) | `screen` |
| `introducao_fim` | terminou ou pulou a introdução da primeira vez | `passo` (cartão em que estava), `success` (1 = viu até o fim) |
| `level_start` | começou uma fase | `level` (1 a 200) |
| `level_end` | a fase terminou | `level`, `success`, `fim` (`venceu`, `pulou`, `recomecou`, `saiu`), `ajuda` (1/0), `mortes`, `seconds` |
| `ajuda_oferta` | uma ajuda foi liberada (8, 15, 25, 40 mortes) | `ajuda`, `level` |
| `ajuda_uso` | usou uma ajuda | `ajuda`, `level` |
| `reward_ad` | pediu um vídeo com recompensa | `onde` (`ajuda`, `dobrar_laranjas`), `success` (viu até o fim) |
| `interstitial_ad` | passou um anúncio de intervalo | — |
| `compra` | tentou comprar na Loja | `produto`, `resultado` |
| `visual_comprado` | trocou laranjas por um visual | `visual` |
| `mais_jogos_visto` | abriu "Mais jogos" ou viu o convite | `jogo` (`todos` na folha), `onde` (`menu`, `resultado`) |
| `mais_jogos_toque` | tocou num jogo ou numa rede | `jogo` (ou `instagram`, `tiktok`), `onde` |
| `mais_jogos_nao` | "Agora não" no convite | `jogo`, `onde` |

`level_end` não sai se o celular fechar o app no meio da fase: a desistência é
`level_start` sem `level_end`, mais os `saiu`. O Firebase mede sozinho a
primeira abertura, as sessões, a retenção, o país e o aparelho.

`mortes` e `seconds` são números (métricas); o resto vai como texto
(dimensões). Para aparecerem nos relatórios, precisam estar registrados no
Analytics em Administrador → Definições personalizadas.

## Configuração

Os valores ficam em `lib/servicos/firebase_config.dart` e, no Android, também
em `android/app/src/main/res/values/firebase.xml`: o Analytics do Android abre
antes do Dart e, sem o `google_app_id` ali, se desliga sem avisar. O teste
`test/estatisticas_test.dart` confere que os dois batem.

## Formulários das lojas

- **Play → Segurança dos dados:** Interações no app, Diagnóstico e IDs do
  dispositivo, coletados para **análise**; a coleta é opcional (Ajustes).
- **App Store → Privacidade do app:** Dados de uso (interação com o produto) e
  Identificadores (ID do dispositivo), para **análise**, sem vínculo com a
  identidade e sem rastreamento.
