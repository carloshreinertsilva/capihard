# Respostas das declarações das lojas

Preparadas em 14/12/2026 para a primeira versão pública. Quem aceita e envia é
o Carlos.

## Google Play → Conteúdo do app

| Declaração | Resposta |
|---|---|
| Política de privacidade | https://capihard.vercel.app/privacidade |
| Anúncios | Sim, contém anúncios |
| Detalhes do login (acesso ao app) | Sim, parte é restrita: não há login, mas o Capi Pro é pago (instruções em inglês, "No login - in-app purchases only") |
| Status de comerciante | Sim, herdado da conta; sem link de Termos de Serviço |
| Público-alvo | 13 a 15, 16 a 17 e 18 ou mais |
| Pode atrair crianças sem querer? | Sim (mascote em desenho); em 16/12 o Google não perguntou |
| ID de publicidade | Sim: publicidade, análise e prevenção de fraudes |
| Notícias, governo, saúde, finanças | Não |

**Classificação (IARC)**, categoria Jogo, contato@chstech.dev.br:
violência leve de desenho, sim (a capivara "morre" ao tocar nos espinhos e
volta na hora, sem sangue nem ferimento); sangue, medo, sexo, linguagem,
drogas e apostas, não; usuários conversam ou trocam conteúdo, não; mostra a
localização a outros, não; compras digitais, sim; itens aleatórios, não.
Nos detalhes da violência: só contra não humanos, ambiente fantástico, estilo de
desenho, reações irrealistas, frequente e vista de longe, sem sangue, sem animais
reais. Resultado em 16/12/2026: Brasil 14 anos (por causa das compras) e ESRB
Livre.

**Segurança dos dados:** coleta e compartilha, sim; criptografado em trânsito,
sim; o app não tem conta.

| Dado | Coletado | Compartilhado | Para quê | Opcional? |
|---|---|---|---|---|
| Localização aproximada (pelo IP) | Sim | Sim | Publicidade, análise, fraude (AdMob) | Não |
| Interações no app | Sim | Sim | Publicidade e fraude (AdMob); análise (Firebase) | Não |
| Registros de falhas e diagnóstico | Sim | Sim | Análise, publicidade, fraude (AdMob) | Não |
| IDs do dispositivo | Sim | Sim | Publicidade, análise, fraude | Não |
| Histórico de compras | Sim | Não | Funcionalidade do app e análise (o Firebase registra sozinho) | Não |

As estatísticas do Firebase podem ser desligadas nos Ajustes, mas o AdMob coleta
os mesmos tipos de dados; por isso a coleta é declarada como obrigatória.

As 11 declarações foram salvas no Play Console em 16/12/2026, com o OK do Carlos,
ainda sem envio para a revisão do Google.

**Anúncios:** o código aceita até T (adolescentes) em todos os países, e o AdMob
não bloqueia nada. MA (bebidas, armas, conteúdo sexual) não combina com um app
13+, então T é o teto.

## App Store → Privacidade do app

Rastreamento: não (anúncios não personalizados). Nada é vinculado à identidade.

| Dado | Para quê |
|---|---|
| Localização aproximada | Publicidade de terceiros, análise |
| ID do dispositivo | Publicidade de terceiros, análise |
| Histórico de compras | Análise (o Firebase registra as compras sozinho) |
| Interação com o produto | Publicidade de terceiros, análise |
| Dados de publicidade | Publicidade de terceiros, análise |
| Dados de falhas, desempenho e outros diagnósticos | Publicidade de terceiros, análise |

Publicado na App Store Connect em 15/12/2026, com o OK do Carlos. Na classificação indicativa,
as duas perguntas novas (compartilhamento de localização e encontros) estão
respondidas com "não"; o app continua 13+.

O resto da ficha (textos, capturas, compras, classificação, preço e notas) é
gravado por `tool/asc_ficha.py` (Actions → "iOS: TestFlight" → gravar-ficha).
A versão fica com lançamento **manual**: aprovada, só sai com o OK do Carlos.

**No dia do envio:** as compras "Capi Pro" e "Sem anúncios" precisam ir no mesmo
envio da versão. Depois de "Adicionar para revisão", conferir que os três itens
estão na lista antes de enviar.

## App Store: lições das recusas anteriores (14/12/2026)

| Recusa | Como o CapiHard responde |
|---|---|
| 4.3(a), app parecido com outros (CapiBlocks) | notas da revisão contam a origem do jogo; ficha abre com o que ele tem de próprio |
| 2.1(b), compras não encontradas, duas vezes (CapiBlocks) | "Pular" na introdução, Loja no menu, itens à vista mesmo sem resposta da App Store, espera com limite (`test/loja_sem_resposta_test.dart`) |
| 3.1.1, Restaurar compras (CapiBlocks) | botão na Loja e nos Ajustes, `AppStore.sync()`, resultado numa janela por cima |
| 2.1, informações pedidas (Wisp) | as respostas já vão nas notas, e o vídeo num iPhone de verdade está no campo Anexo |

Também conferido: nenhum texto cita outra plataforma (2.3.10), classificação
13+ como o teto dos anúncios e "Denunciar um anúncio" nos Ajustes (2.5.18),
política com prazos e exclusão de dados (5.1.1), iPad em pé e deitado, e a
China fora da lista de países (exige licença própria para jogos).
