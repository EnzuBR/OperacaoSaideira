# Operação Saideira: design

Descreve o jogo que está em `jogo/` (Godot 4.7.2). Os números de cada fase moram na própria cena, em `jogo/party/levels/`, e se ajustam no Inspector; aqui fica a ideia por trás deles.

## Em uma frase

Você é o anfitrião de um churrasco na laje e precisa manter a cerveja gelada, a carne no ponto e os convidados felizes do pôr do sol ao amanhecer, sozinho ou em dupla, enquanto tudo dá errado ao mesmo tempo.

## Pilares

1. **Correria cômica.** Tarefas simples que colidem. O erro tem que ser engraçado antes de ser punição.
2. **A garrafa é a vida.** Não existe barra de vida. Existe um número finito de cascos, e tudo o que dá errado custa um.
3. **Cada objeto da laje serve para alguma coisa.** Isopor, churrasqueira, caixa de som, TV, varal: nada é só enfeite no caminho.
4. **Brasil de verdade, legível para quem é de fora.** As piadas são locais; as regras se entendem por ícone.

## Ciclo do casco

```
CESTA (sobe cheia, quente) > ISOPOR (gela) > CONVIDADO (bebe) > CASCO no chão > CESTA (desce vazia)
```

- O anfitrião carrega até 3 coisas, equilibradas acima da cabeça. A pilha balança.
- Garrafa gelada fora do isopor esquenta aos poucos. Servir rápido vale mais.
- Convidado que cansa de esperar vai embora **levando uma garrafa debaixo do braço**: um casco a menos. Se não houver nenhuma dando sopa, ele vai buscar na pilha do anfitrião. Servir quem está saindo ainda traz a pessoa de volta.
- Garrafa que cai quebra e vira caco com poça: um casco a menos e um lugar para escorregar.
- Sem casco, não tem festa: a fase acaba.

A soma das garrafas espalhadas pela laje é sempre igual ao número do placar. Quem some com uma chama `lose_casco`, em `party.gd`, e os testes conferem a conta a cada quadro.

**Sem beco sem saída.** Mãos cheias nunca podem travar a partida. Com cerveja quente na mão e isopor lotado, a ação troca uma pela outra. Com casco na mão e cesta lotada, também.

## Verbos

| Verbo | Para que serve |
| --- | --- |
| Andar | Desviar é o jogo. O corpo colide pelos pés. |
| Ação | Pega, larga, serve, conserta. Segurar repete, então dá para sair coletando. |
| Arrancada | Escapa do tio, tira o cunhado do lugar, recupera o casco de quem ia levando. Bater em alguém derruba o que está no topo da pilha. |
| Arremesso | Joga o item do topo. Quem pega no ar salva a garrafa; se ninguém pega, quebra. Pedido entregue no arremesso vale mais. |

Item derrubado voa para cima antes de cair. Quem chega embaixo a tempo pega de volta ("SALVOU!").

## Quem atrapalha

| Quem | O que faz | Como resolver |
| --- | --- | --- |
| **Tio do "só mais uma"** | Persegue cerveja gelada na sua mão e toma uma | Arrancada, ou dar uma para ele sossegar |
| **Tia do "já vai?"** | Segura você numa conversa | Balançar o direcional, entregar comida, ou a dupla solta |
| **Cunhado palpiteiro** | Mexe na grelha (queima rápido), abre o isopor, troca a música | Esbarrar nele ou dar uma cerveja |
| **Caramelo** | Rouba carne da grelha ou da mão | Fazer carinho, ou jogar carne queimada para ele |
| **Trenzinho** | Fila de convidados dançando que atravessa a laje, puxa quem encontra e não para nem para beber | Servir andando ou arremessar |

## Confusões

| Evento | Aviso | Se resolver | Se ignorar |
| --- | --- | --- | --- |
| **Chuva** | Vento, roupa balançando, trovão | Lona puxada: laje seca | Brasa apaga, poças por toda parte |
| **Gol** | Convidados correm para a TV | Bombril na antena: GOL, todo mundo feliz e com sede | Convidados irritados |
| **Vizinha** | Janela acende, "ABAIXA ESSE SOM!" | Abaixar o som ou levar um espetinho para ela | Balde d'água na brasa |

Nos últimos 30 segundos de toda fase é a **saideira**: todos pedem ao mesmo tempo e cada entrega vale o dobro.

## A noite toda

| Fase | Hora | Ideia nova | Estrelas para abrir |
| --- | --- | --- | ---: |
| 1. Esquenta | 17h30 | Ciclo do casco, com o tio no final | 0 |
| 2. Acende a brasa | 19h00 | Churrasqueira e Caramelo | 1 |
| 3. Casa cheia | 20h30 | Tia, cunhado e trenzinho | 3 |
| 4. Final do campeonato | 21h45 | TV e gol | 5 |
| 5. Abaixa esse som | 22h30 | Duas lajes ligadas por uma tábua, e a vizinha | 7 |
| 6. A última, mesmo | 00h00 | Temporal e amanhecer, com tudo junto | 9 |

Chegar ao fim já vale uma estrela; as outras duas vêm da pontuação.

## Aprender jogando

Dá para entrar na primeira fase sem saber nada. Ela abre num **esquenta** que mostra a volta inteira do casco sem parar o jogo e sem caixa de texto:

1. A pessoa já entra andando. As teclas estão riscadas de giz no chão, perto dos pés; com controle, o desenho vira um direcional.
2. O bar mandou só 3 garrafas (4 em dupla), todas geladas e a um passo de quem joga. Um convidado pede, e os outros esperam a primeira entrega.
3. Servidas as geladas, o isopor está vazio e os cascos estão no chão. O caminho que sobra é a cesta, com uma placa que mostra a troca. Ela volta com o resto do engradado.
4. Quando a primeira cerveja trocada entra no isopor, a volta está completa: chega mais gente, o relógio desce e a festa começa a valer.

No esquenta o relógio espera, ninguém desiste e garrafa não quebra. Também não adianta enrolar para juntar pontos: só existem aquelas geladas.

A ajuda vem em degraus, e só até onde a pessoa precisa (`party/hud/coach.gd`):

| Quando | O que acontece |
| --- | --- |
| Sempre | O que serve para a mão de quem joga quica no ritmo do pagode |
| 5,5 segundos sem avançar | Um convidado dá a dica em voz alta |
| 11 segundos sem avançar | Uma seta aponta o lugar |
| O tio vem atrás | Aparece a tecla da arrancada |

Fora do esquenta, tudo isso some assim que a pessoa usa cada verbo algumas vezes. As novidades das outras fases ganham uma frase no alto da tela, uma vez só.

Depois disso a primeira fase aperta de verdade: a lotação sobe, o tio chega no último minuto e a terceira estrela pede sequência alta e uma boa saideira.

## Só mais uma

Rodadas de 80 segundos, com os cascos passando de uma para a outra.

- **Meta de pontos** por rodada, que sobe sempre no mesmo passo. É ela que encerra a partida: sem a meta, dava para sobreviver para sempre segurando as garrafas na mão.
- Vencida a rodada, chegam 2 cascos e o jogador escolhe **uma de três ajudas**, já sabendo qual **encrenca** vem a seguir.
- A lotação cresce e a paciência encurta a cada rodada.
- Cada rodada parece outra laje: mudam o piso, o tapete, a planta do canto, a frase do muro e as bandeirinhas. Os móveis ficam no lugar, para a rota aprendida continuar valendo.
- O recorde é gravado a cada rodada vencida e também na desistência: sair no meio nunca joga fora o que já foi feito.
- Partida jogada no modo tranquilo guarda recorde em casa, mas não disputa o placar mundial.

## Dificuldade

Os números foram ajustados com robôs que usam os mesmos botões de uma pessoa, em três níveis de habilidade, dezenas de partidas por fase. O alvo:

- Quem está aprendendo termina as duas primeiras fases sempre e pode perder a partir da terceira.
- A segunda estrela é o resultado de um jogo regular; a terceira pede sequência alta e saideira bem aproveitada.
- No modo sem fim, os robôs param em média entre as rodadas 6 e 10; em dupla se vai um pouco mais longe.

A abertura da primeira fase tem um robô só para ela: ele não conhece as regras e vai apenas até o que está chamando a atenção. Se ele trava, a abertura não está ensinando.

## Som

O pagode tem cinco faixas gravadas no mesmo andamento (104 batidas por minuto) e tocadas em sincronia. A festa esquenta e as faixas entram uma a uma; a batucada completa só aparece na saideira. Luzes, dança e balanço dos personagens seguem a mesma batida. Quando o cunhado mexe na caixa de som, entra a sofrência.

Os personagens falam enrolado, em sílabas sem idioma, para a piada funcionar em qualquer língua.

## Tela

- Desenho em 960 x 540: exatamente o dobro em 1080p e o quádruplo em 4K. Nas outras medidas, um acabamento (`core/picture.gd`) amacia só a emenda entre um pixel e outro, e a opção **Pixel exato** troca isso por uma borda escura.
- Personagem adulto tem 72 px de altura, e tudo está na mesma grade de pixel.
- As regras contam em unidades de 640 x 360 (uma unidade vale 1,5 pixel): velocidades, distâncias e posições das fases não dependem do tamanho do desenho.
- Câmera fixa, laje inteira visível, para funcionar em dupla.
- O placar fica sobre o céu, nunca sobre a área jogável.
- O jogo pronto abre em tela cheia. Trocar de janela no meio da festa pausa sozinho.

## Cenário e luz

A noite anda durante a fase, e o cenário anda junto. `party/skyline.gd` tem a tabela das horas (tarde, crepúsculo, noite, amanhecer e temporal) e mistura as duas vizinhas. `party/lamplight.gd` é uma folha por cima do piso e das paredes: escurece tudo com a cor da hora e devolve a cor onde bate lâmpada, brasa, TV, letreiro ou sol. As pessoas escurecem menos que o chão, para ninguém sumir.

- **Fim de tarde e amanhecer:** o sol passa por cima da mureta, dourando um pedaço do piso, e estica a sombra de tudo.
- **Noite:** poças de luz morna embaixo das lâmpadas, letreiro de neon com mau contato, mariposas.
- **Chuva:** chão molhado com reflexo, raio, roupa e bandeirinhas ao vento.
- **Gol e vitória:** fogos na cidade, que clareiam a laje.

Cada fase tem os próprios enfeites, em três nós da cena dela: `Chao` (pintado no piso), `Parede` (preso nas casas e na mureta) e `Mureta` (contra o céu). Eles não têm colisão. Para pôr um enfeite novo, basta soltar um `Sprite2D` no nó certo: a luz já cai em cima dele.

O que é jogo tem contorno escuro e cor viva; o que é enfeite fica mais apagado e nunca no caminho dos balões de pedido.

## Steam

`core/platform.gd` é o único arquivo que conversa com a loja. Sem a Steam, conquistas e recordes ficam no computador. Para ligar de verdade faltam o App ID e a extensão GodotSteam. Quando ela entrar, abrir o painel da Steam no meio da festa também deve pausar.
