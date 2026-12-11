# Lançamento nas lojas: passo a passo e lições

Reunido em 10/12/2026 a partir do que aconteceu no CapiBlocks e no Wisp!
(mesma empresa, CHS CONSULTORIA LTDA, e mesma conta do AdMob). Cada lição
aqui custou uma recusa, um dia de espera ou uma versão quebrada.

## AdMob

- Conta única, editor `pub-2477171262502738`. Apps e blocos do CapiHard:
  veja `lib/servicos/admob.dart`, `AndroidManifest.xml` e `Info.plist`.
- `app-ads.txt` (`google.com, pub-2477171262502738, DIRECT, f08c47fec0942fa0`)
  precisa estar na raiz do **site informado na ficha da Play**, não em
  qualquer site da empresa. Use `https://www.chstech.dev.br`, que já tem o
  arquivo, como site do desenvolvedor na ficha. Trocar o site no meio
  reinicia a verificação.
- O AdMob só acha o app na Play 1 a 3 dias depois da publicação; então se
  vincula o app à loja e há outra revisão de 2 a 3 dias. Até lá a veiculação
  é limitada. No iOS, só depois de sair na App Store.
- Mensagem de consentimento (Privacidade e mensagens → GDPR) publicada para
  os apps. **Lição do Wisp:** sem mensagem publicada o consentimento falha;
  o jogo não pode desligar os anúncios por isso (o Wisp saiu uma versão
  inteira sem anúncio nenhum).
- Vincular o AdMob ao Firebase, se houver, para ver a receita no Analytics.
- Nunca clicar nos próprios anúncios; para testar, ids de teste ou o
  celular cadastrado como dispositivo de teste.

## Compras no app

- Produtos: `capihard_sem_anuncios` e `capihard_pro` (compras de uma vez,
  não consumíveis).
- Play: Monetizar → Produtos → Produtos no app. Só aparece depois que um
  `.aab` com a permissão de cobrança foi enviado, e o perfil de pagamentos
  precisa estar sem pendências. Cada produto precisa ser **ativado**.
- Apple: contrato de apps pagos ativo (vale até 05/11/2027). Compras novas
  vão "Adicionar para revisão" junto com a versão.
- Recusas da Apple no CapiBlocks: 2.1(b) duas vezes (o revisor, num iPad,
  não achou as compras) e 3.1.1 (Restaurar compras escondido e sem
  `AppStore.sync()`). Daí a regra da ficha no `CLAUDE.md`.

## Ficha, ícone e capturas

- Público-alvo 13+, ficha com cara de jogo para adultos: a Play recusou o
  CapiBlocks em 07/12 ("Inaccurate Target Audience") por parecer infantil.
- A Apple recusou por 4.3(a) uma ficha genérica: destacar o que o jogo tem
  de próprio.
- Nenhum texto do iPhone cita Android ou Google Play.
- Ícone e banner: a Capi pintada no Gemini (`art/loja/fontes/`, conversa
  "Capiblocks - Imagens APP" na conta Carlos Pro), recortada pelo
  `tool/recortar_fundo.py` do CapiBlocks → `tool/loja/icone.py` →
  `tool/loja/espalhar_icone.py`.
- iPad pede capturas de 2048x2732. Prévia em vídeo da App Store precisa de
  faixa de áudio (uma muda serve: `ffmpeg ... anullsrc`).
- No aviso de conteúdo de IA da Play foi marcado "Não rotular".

## Play Console

- Conta de organização: não precisa do teste fechado com 12 testadores.
  Confirmar "app de comerciante".
- **O primeiro `.aab` vai à mão** (Teste interno → Criar nova versão,
  aceitando a assinatura de apps do Google). A API só aceita depois.
- Conta de serviço `play-publicador`: dar acesso ao app novo em Usuários e
  permissões (o papel de administrador do app é bloqueado; marcar as
  permissões uma a uma).
- Secrets do GitHub não passam de um repositório a outro: cadastrar de
  novo no `capihard` (`PLAY_SERVICE_ACCOUNT_JSON`, `ASC_ISSUER_ID`,
  `ASC_KEY_ID`, `ASC_KEY_P8` e os da chave do Android).
- R8 já tirou classes na versão de loja (tela branca no CapiBlocks, app
  fechando no Wisp): o CI deve instalar a versão de loja num emulador e
  conferir que o jogo abre.
- O envio da ficha pela API falha com "mudanças recusadas pendentes":
  mandar pelo botão do Console.

## App Store Connect

- O login pede a senha do Carlos, que o Claude não digita.
- Registrar o bundle id (`com.capihard.app`) no portal antes: o formulário
  de app novo só lista ids registrados. A API não cria o app.
- A primeira revisão costuma pedir vídeo num iPhone físico. Comprimir
  (115 MB travou, 4,6 MB passou) e repetir a resposta nas Notes da revisão.
- Nome já usado numa localidade é recusado: ter um nome alternativo.
- `ITSAppUsesNonExemptEncryption = false` e `SKAdNetworkItems` no
  `Info.plist`.
