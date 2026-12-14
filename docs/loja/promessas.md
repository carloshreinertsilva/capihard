# O que a ficha promete, onde está e qual teste prova

Gerado por `python tool/promessas.py` a partir de `promessas.json`.
O teste `test/ficha_test.dart` falha se a ficha prometer algo fora desta lista
ou se um teste citado não existir.

| Promessa (pt) | Tela | Testes |
|---|---|---|
| 200 fases em 10 mundos, cada mundo com um chefe. | Mundos, Fases | `test/fases_test.dart: 200 fases: 10 mundos de 20, a 20ª é o chefe`<br>`e2e/tests/mundo.spec.ts: chefe vencido: resumo do mundo, dobrar laranjas com anúncio e próximo mundo` |
| Toda fase foi vencida por um robô antes de chegar a você. | Partida | `test/fases_test.dart: seguindo a Capi-fantasma, toda fase é vencida sem morrer` |
| Joystick flutuante: encoste em qualquer lugar e puxe para onde quer ir. Prefere arrastar? Também tem. | Partida, Ajustes | `e2e/tests/partida.spec.ts: joystick: encostar e inclinar move a Capi; o arrasto também` |
| A água salva o ponto: morreu, a Capi volta na hora. | Partida | `e2e/tests/partida.spec.ts: morrer volta ao ponto salvo; vencer mostra o cartão e segue` |
| Passe sem morrer e ganhe a laranja dourada. | Partida, Fases | `e2e/tests/partida.spec.ts: sem morrer: laranja dourada e a marca na grade` |
| Empacou? A Ajuda chega aos poucos: o caminho da Capi-fantasma, uma boia, a lentidão e, por fim, pular a fase. | Partida (botão Ajuda e Pausa) | `e2e/tests/ajuda.spec.ts: ajuda: o botão aparece com 8 mortes e a escada libera 15, 25 e 40`<br>`e2e/tests/ajuda.spec.ts: ajuda: a Capi-fantasma leva ao fim e a fase fica "com ajuda", sem laranja dourada`<br>`e2e/tests/ajuda.spec.ts: o chefe não pode ser pulado` |
| Junte laranjas e troque o visual da Capi. | Visuais | `e2e/tests/loja.spec.ts: visuais: com laranjas e os do Capi Pro` |
| Sem anúncio durante a partida: o intervalo só aparece entre fases vencidas. | Partida → Próxima fase | `e2e/tests/anuncios.spec.ts: intervalo: aparece na 3ª fase vencida, ao tocar em Próxima`<br>`e2e/tests/anuncios.spec.ts: intervalo: nunca depois de morrer nem ao sair; adiado após 30 mortes`<br>`test/regras_test.dart: intervalo` |
| "Sem anúncios" e "Capi Pro": compras de uma vez só, que voltam com "Restaurar compras". | Loja, Ajustes | `e2e/tests/loja.spec.ts: loja: comprar "Sem anúncios" e "Capi Pro"`<br>`e2e/tests/loja.spec.ts: restaurar compras: na Loja e nos Ajustes, com o resultado por cima`<br>`e2e/tests/anuncios.spec.ts: "Sem anúncios": nada de intervalo; 3 ajudas grátis por dia, depois anúncio`<br>`e2e/tests/anuncios.spec.ts: Capi Pro: ajudas à vontade, sem anúncio` |
| Em português, inglês e espanhol. | Ajustes → Idioma | `e2e/tests/ajustes.spec.ts: idioma: inglês e espanhol pelos Ajustes, e a escolha fica`<br>`test/traducoes_test.dart: idiomas: todo texto do jogo tem tradução em inglês e espanhol` |
| Sem cadastro: seu progresso fica no aparelho. | Ajustes → Política de privacidade | `e2e/tests/ajustes.spec.ts: ajustes: privacidade, introdução de novo e apagar progresso`<br>`test/regras_test.dart: salvar e ler devolve o mesmo progresso` |
