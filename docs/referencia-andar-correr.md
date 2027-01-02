# Referência: andar e correr

## Andar e correr, como estão hoje

Fontes em [referencias.md](referencias.md). Código: `strideGait`, `STRIDE_WALK` e `STRIDE_RUN` em `animations/r6/GeradorR6.luau`.

| O que as referências mostram | Como era | Como ficou |
|---|---|---|
| O corpo fica mais baixo logo depois de pisar e mais alto antes do próximo passo | correndo, era o contrário: mais baixo com os dois pés no ar | mais baixo perto de 10% do ciclo e mais alto perto de 35%, nos dois |
| Andando, um pé só sai quando o outro já chegou (uns 60% do tempo no chão) | 44% | 54% |
| Correndo, menos da metade do tempo no chão, com passos curtos e rápidos | ciclo de 0,60 s | 27% no chão, ciclo de 0,48 s |
| O joelho dobra quando a perna cruza | a perna ia reta, quase deitada para trás | a perna encolhe para dentro do quadril e a coxa avança |

- O R6 não tem joelho nem cotovelo: encolher a perna para dentro do tronco (até 0,85) é o que dá a ideia de dobra.
- A altura do corpo é escolhida, e a perna é calculada a partir dela. Tirar a altura do pé mais baixo foi o que inverteu o balanço.
- `PreviaPasso` (em `animations/r6/`) põe o ciclo inteiro lado a lado no Studio, com esquerda e direita em cores diferentes.
- As passadas com arma usam as mesmas pernas e o mesmo corpo. `wield` põe a arma na mão em cada instante, com a postura dela (`longa`, `cabo` ou `espada`).
- Correndo com o martelo, o cabo deita mais (`charging`), porque antes a ponta entrava no chão.
- O `Andar` comum também serve ao Cavaleiro Oco, ao Besteiro, ao Carrasco, ao Guarda Congelado e ao Rei Oco.

## Vídeo que serviu de primeira referência

Vídeo: 24 s, 1920x992, lido a 30 fps. Os quadros abaixo são os do vídeo.
O arquivo original não está no repositório.

| | Andar | Correr |
|---|---|---|
| Trecho analisado | 262 a 324 | 590 a 652 |
| Ciclo completo | cerca de 1 s (estimativa, o personagem gira no trecho) | cerca de 17 quadros, 0,57 s |
| Tronco | quase reto | inclinado para a frente, torce a cada passo |
| Braços | balanço médio, um pouco abertos | balanço amplo, a mão passa da altura do ombro |
| Pernas | passada média, pé de trás sai do chão | passada longa, perna de trás sobe bastante |
| Efeitos | pouca poeira | poeira e sombra afastada, sugerindo fase no ar |

## Poses-chave da corrida

- Braço esquerdo no alto: quadros 594, 612, 628 e 646
- Braço direito no alto: quadros 602, 620, 636 e 652
- Passagem, com uma perna de apoio: quadros 600, 616, 632 e 650

## Objetivo

Usar o ritmo e a energia como referência para criar animações próprias, sem copiar o asset original.
