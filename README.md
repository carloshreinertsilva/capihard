# CapiHard

Jogo de desviar em Flutter, da CHS TECH. A Capi atravessa fases curtas de
baixo para cima, pega as laranjas, desvia de espinhos (que vão e voltam,
giram, saem do chão), da correnteza e do jacaré, e chega à água do topo.
A água salva o ponto. 200 fases em 10 mundos; a 20ª de cada mundo é o chefe.

## Rodar

```
flutter pub get
flutter run                     # celular ou emulador
flutter run -d chrome           # navegador (sem anúncios nem loja)
```

## Testes

```
dart format lib test
flutter analyze
flutter test                    # inclui as 200 fases vencidas pela Capi-fantasma
cd e2e && npm ci && npm run build && npx playwright test
```

Nesta máquina (Windows) use `npx playwright test -c playwright.local.config.ts`.

Os testes do navegador rodam numa versão com a ponte de testes
(`--dart-define=TEST_BRIDGE=true`, `window.__ch`): anúncios de mentira com
contagem, loja que aprova na hora, e comandos para morrer, vencer e seguir a
fantasma. Os botões são achados pelos rótulos de acessibilidade.

## Fases

As fases saem de um gerador com semente (`tool/fases/levels.js`). Um robô
(`tool/fases/validate.js`) procura no espaço e no tempo um caminho para cada
fase, calibra a dificuldade, grava o caminho da Capi-fantasma e escolhe o
lugar da boia. O resultado vai para `assets/fases.json`:

```
cd tool/fases
node validate.js search 0 1 2 3 4 5 6 7 8 9   # calibragem (demora; só se mudar o gerador)
node validate.js final                        # caminhos-fantasma e boias
node exportar.js                              # assets/fases.json
```

O teste `test/fases_test.dart` joga as 200 fases seguindo a fantasma no
motor do jogo e falha se alguma não for vencida sem morrer, se um espinho
encostar na água ou se a boia ficar num lugar perigoso.

## Anúncios e compras

- Nunca há banner nem anúncio durante a partida.
- **Intervalo** (`lib/core/regras.dart`): a cada 3 fases vencidas, só ao tocar
  em "Próxima fase"; carência de 5 fases e 10 minutos; no mínimo 150 s entre
  anúncios; adiado depois de uma fase com 30 mortes ou mais.
- **Recompensado**: a escada de Ajuda, liberada pelas mortes na fase:
  Caminho da Capi (8), Boia (15), Lentidão (25), Pular fase (40; o chefe não).
  Vencer com ajuda não dá a laranja dourada. Também "Dobrar laranjas" no fim
  do mundo. Assistir a um recompensado zera a contagem do intervalo.
- **Compras** (de uma vez só): "Sem anúncios" (sem intervalo; 3 ajudas grátis
  por dia) e "Capi Pro" (sem intervalo, ajudas à vontade, visuais Noturna e
  Dourada). "Restaurar compras" fica na Loja e nos Ajustes e, no iPhone,
  chama `AppStore.sync()`.
- Ids do AdMob em `lib/servicos/admob.dart` (vazios até o app ser criado no
  AdMob: sem eles a versão de lançamento não mostra anúncio e as ajudas saem
  de graça).

## A ficha das lojas

`distribution/ficha/{pt,en,es}.txt`. Cada item da descrição precisa estar em
`docs/loja/promessas.json`, com a tela onde aparece e os testes que provam
que funciona; `test/ficha_test.dart` falha se a ficha prometer algo sem teste.

## A Capi

O busto da Capi (`assets/capi/`) sai das pinturas do CapiBlocks, a mesma
Capi das duas lojas: `python tool/capi/gerar.py` recorta a cabeça de quatro
poses (preocupada jogando, triste depois de 8 mortes, comemorando ao vencer,
feliz nos menus), encaixa o acessório de cada visual (chapéu de palha,
óculos escuros, coroa) e troca a pelagem (Noturna = galáxia, Dourada =
dourado). Precisa da pasta do CapiBlocks ao lado (`../Capiblocks`). Nos
testes de unidade vale o desenho em código de `lib/jogo/pintura.dart`.
