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
- **Intervalo** (`lib/core/regras.dart`): a cada 2 fases vencidas, só ao tocar
  em "Próxima fase"; carência de 4 fases e 2 minutos; no mínimo 100 s entre
  anúncios; adiado depois de uma fase com 30 mortes ou mais.
- **Recompensado**: a escada de Ajuda, liberada pelas mortes na fase:
  Caminho da Capi (3), Boia (9), Lentidão (15), Pular fase (30; o chefe não).
  Vencer com ajuda não dá a laranja dourada. Também "Dobrar laranjas" no
  cartão de vitória de cada fase e, no fim do mundo, das que ainda não foram
  dobradas. Sem vídeo para mostrar, uma ajuda por dia sai de graça. Assistir
  a um recompensado zera a contagem do intervalo.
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

É a mesma Capi do CapiBlocks, em dois jeitos:

- **Dentro da fase, a Capi 3D vista de cima** (`assets/capi3d/`): o modelo
  3D do CapiBlocks renderizado no Blender com a câmera a 50 graus, em folhas
  de sprites. Ela corre para cima, para baixo e de lado (o lado espelhado
  serve para a direita), fica preocupada quando para, triste depois de 8
  mortes e comemora ao vencer. Para refazer (Blender 5.3, com a pasta do
  CapiBlocks ao lado, em `../Capiblocks`):

  ```
  blender -b ../Capiblocks/art/capi/3d/capi_animado.blend -P tool/capi3d/animacoes.py -- art/capi3d/capi_hard.blend
  blender -b art/capi3d/capi_hard.blend -P tool/capi3d/acessorios.py
  blender -b art/capi3d/capi_hard.blend -P tool/capi3d/renderizar.py -- <visual> <pasta>   # um por visual
  python tool/capi3d/folhas.py <pasta>
  ```

  `animacoes.py` cria a corrida numa cópia (o arquivo do CapiBlocks não
  muda); `acessorios.py` põe o chapéu de palha e a coroa (modelados ali) e
  os óculos (do Tripo, do CapiBlocks); `renderizar.py` troca a pelagem
  (Noturna, Dourada) e liga o acessório do visual. O `.blend` fica fora do
  git (21 MB).
- **Nos menus, a Capi pintada de corpo inteiro** (`assets/capi/`), feliz,
  com o acessório e a pelagem do visual: `python tool/capi/gerar.py`, a
  partir das pinturas do CapiBlocks.

Nos testes de unidade vale o desenho em código de `lib/jogo/pintura.dart`.
