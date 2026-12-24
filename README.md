# Operação Saideira

Churrasco na laje, do pôr do sol ao amanhecer. Você é o anfitrião: mantenha a cerveja gelada e a carne no ponto enquanto o tio quer só mais uma, a tia puxa conversa, o cunhado dá palpite, o cachorro rouba espetinho e a vizinha reclama do som. Para uma ou duas pessoas no mesmo computador.

### [Baixar para Windows](https://github.com/EnzuBR/OperacaoSaideira/releases/latest/download/OperacaoSaideira-Windows.zip)

São 45 MB, em zip. Descompacte e abra `OperacaoSaideira.exe`; não precisa instalar. O jogo ainda não tem assinatura digital, então o Windows pode mostrar um aviso na primeira vez: clique em **Mais informações** e depois em **Executar assim mesmo**.

**Autor:** Enzo Provenza Trivellato Ristori  
**Código-fonte:** [github.com/EnzuBR/OperacaoSaideira](https://github.com/EnzuBR/OperacaoSaideira)

![A festa na terceira fase, com trenzinho atravessando a laje](docs/imagens/casa-cheia.png)

| 18h, o sol se pondo | 4h, temporal | 5h30, quase dia |
| --- | --- | --- |
| ![Fim de tarde na primeira fase, com sombras compridas](docs/imagens/por-do-sol.png) | ![Chuva na última fase, com a lona puxada sobre a churrasqueira](docs/imagens/temporal.png) | ![Amanhecer no fim da última fase](docs/imagens/amanhecer.png) |

## Como jogar

A festa tem um número contado de garrafas, os cascos. Pegue uma gelada no isopor, sirva quem está pedindo, recolha o casco vazio e devolva na cesta. O bar lá embaixo troca por uma cheia, que sobe quente e precisa gelar de novo.

- Quem cansa de esperar vai embora com uma garrafa debaixo do braço.
- Garrafa que cai quebra, mas dá para salvar no ar chegando embaixo a tempo.
- Quando os cascos acabam, a festa acaba.
- Nos últimos 30 segundos é a saideira: todo mundo pede e tudo vale o dobro.

**A noite toda** tem seis fases, cada uma com uma confusão nova: churrasqueira, tia e cunhado, final do campeonato na TV, vizinha e, por fim, um temporal com todo mundo junto. As estrelas ganhas abrem as próximas.

**Só mais uma** é o modo sem fim, liberado depois da terceira fase. A meta de pontos sobe a cada rodada. Entre uma e outra, você escolhe uma de três ajudas e descobre qual é a próxima encrenca.

## Controles

| | Sozinho | Dupla, lado esquerdo | Dupla, lado direito | Controle |
| --- | --- | --- | --- | --- |
| Andar | WASD ou setas | WASD | Setas | Analógico ou direcional |
| Pegar, servir, consertar | Espaço, E, Z ou J | Espaço ou E | Enter ou Num 0 | A |
| Arrancada | Shift, X ou K | Shift | Shift direito ou Num . | B ou RB |
| Jogar o que está na mão | Q, F, C ou L | Q ou F | Ponto ou Num Enter | X ou LB |
| Pausar | Esc | Esc | Esc | Start |

F11 ou Alt+Enter liga e desliga a tela cheia. As teclas podem ser trocadas em **Opções**. Ali também ficam o modo tranquilo, com mais folga nos tempos, e os ajustes de som, tremor de tela e idioma (português e inglês).

## Abrir e exportar

O jogo é feito em **Godot 4.7.2**. Abra `jogo/project.godot` no editor e pressione F5.

As exportações para Windows, Linux e navegador já estão configuradas em **Projeto > Exportar**. Pela linha de comando:

```
godot --headless --path jogo --import
godot --headless --path jogo --export-release Windows
godot --headless --path jogo --export-release Web
```

Os arquivos saem em `jogo/build/`.

## Testes

```
godot --headless --path jogo res://tests/check.tscn
godot --headless --path jogo --fixed-fps 60 res://tests/play.tscn -- level=2 players=2 skill=0.6 seed=7
```

O primeiro confere se todos os scripts e cenas abrem. O segundo põe robôs para jogar uma fase inteira, conta as garrafas a cada quadro e resume a partida em uma linha.

## Pastas

| Pasta | O que tem |
| --- | --- |
| `jogo/` | O projeto do Godot |
| `docs/design.md` | Regras, personagens e o motivo das escolhas |
| `Assets/`, `Packages/`, `ProjectSettings/` | A primeira versão, feita em Unity 6000.3.26f1 para a disciplina Jogos Digitais |

## Créditos

- **Jersey 20 e Jersey 25:** The Soft Type Project Authors. Licença SIL Open Font License 1.1 em `jogo/fonts/Jersey-OFL.txt`.
- **Shrikhand:** Jonny Pinhorn. Licença SIL Open Font License 1.1. Usada só para desenhar o logotipo.
- **Godot Engine:** Juan Linietsky, Ariel Manzur e colaboradores. Licença MIT.
- Arte, música e efeitos produzidos para este projeto, sem amostras externas.

Na versão em Unity: **Tiny5** (The Tiny5 Project Authors) e **Chakra Petch** (The Chakra Petch Project Authors), ambas SIL OFL 1.1, com as licenças em `Assets/Saideira/Fonts/`, e o [tutorial da disciplina](https://slender-ceder-1da.notion.site/Tutorial-Introdu-o-R-pida-1a6d1ae1773780a7a59cf823a8b599ec) como base de aprendizado.
