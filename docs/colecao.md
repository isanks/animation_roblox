# A coleção: 10 armaduras e 10 armas

Peças originais, feitas para este jogo. Obras famosas servem de clima (sombra roxa, lava, gelo), nunca de molde: nome, forma e
cores são nossos, porque o jogo é publicado.

Cada peça entra uma por vez: modelo, poder, efeitos, teste numa partida, vídeo.

## Armaduras

O poder fica na couraça (campo `poder` em `Itens`). O elmo e a capa só somam números. Todas são lendárias e caem dos chefes.

| # | Nome | Cara | Poder | Situação |
|---|------|------|-------|----------|
| 1 | Véspera | roxa, lua minguante no ombro, crina acesa | **Vulto**: o dash deixa uma sombra que golpeia quem estiver em volta (18 de dano, raio 9,5, a cada 2,4 s) | pronta |
| 2 | Forja Viva | crosta de ferro negro partida com lava nas frestas, boca de forno no peito, canos de fumaça, coroa de vidro negro | **Fornalha**: cada golpe levado esquenta a armadura; no quarto, ela explode em volta (40 de dano, raio 13) | pronta |
| 3 | Maré Funda | escamas do azul petróleo ao verde-água, bronze comido pelo sal, caramujo em um ombro, conchas e coral no outro, elmo de peixe do fundo com dentes e isca acesa, capa de água-viva | **Maré**: a cada quatro golpes dados, uma onda corre 27 para a frente, derruba e arrasta quem estiver no caminho (20 de dano, 14 de largura) | pronta |
| 4 | Espinheiro | placas de casca com fendas, rosa acesa no peito, toco com musgo em um ombro e espinhos no outro, máscara de madeira com galhada em flor, capa de folhas do verde ao outono | **Raízes**: ao levar um golpe, o inimigo mais perto (até 16) fica preso por 2,2 s (descanso de 7 s); depois de 4 s sem apanhar, flores nascem em volta e curam 2% da vida por segundo | pronta |
| 5 | Tempestade | penas de metal grafite e azul-noite com ouro, águia com a asa erguida em um ombro, elmo com bico e sobrancelhas que viram chifres, garras nas mãos e nos pés, capa de penas com raios | **Ave do Trovão**: um golpe solta do ombro uma águia de raio, que mergulha no alvo e passa para mais três inimigos (15 de dano em cada, até 19 de um para o outro), a cada 3,4 s; no fim ela sobe e se desfaz em penas | pronta |
| 6 | Ossário | osso e verde | **Costelas**: seguram um golpe inteiro e se partem; voltam em 11 s | poder escrito |
| 7 | Relojoeiro | latão e turquesa | **Relógio**: com pouca vida, o tempo para em volta por 3 s | poder escrito |
| 8 | Lua Rubra | carmesim e prata | **Sede**: parte do dano volta como vida | poder escrito |
| 9 | Cometa | azul-noite e ouro, constelações | **Cometa**: a cada oito golpes, uma estrela cai no alvo | poder escrito |
| 10 | Porcelana | branca com remendos de ouro | **Remendo**: no golpe que derrubaria, quebra e volta com 45% da vida; a cada 2 min | poder escrito |

"Poder escrito" quer dizer que a regra já está em `Poderes`, mas ainda sem teste, sem modelo e sem efeito na tela.

## Armas

Cada uma é um estilo novo de uma família que já existe, com cor, poder no combo e habilidade final só dela.

As fontes de cada peça ficam em [referencias.md](referencias.md). Antes de desenhar uma arma nova, procurar modelos e ataques daquela mesma arma (tridente para tridente, adaga para adaga) e ver como ela é
segurada e como bate. Cada uma tem a própria pegada: parada,
andando, correndo, no dash e em cada golpe (campo `postura` em `Armas.ESCONDIDAS`).

| # | Nome | Família | Poder no combo | Final | Situação |
|---|------|---------|----------------|-------|----------|
| 1 | Minguante, a foice da Véspera (violeta) | machado | **Fases da lua**: cada acerto acende uma fase sobre o alvo (até três); o último golpe a derruba e a cheia estoura em volta. Sai do baú de um chefe (60%) | Noite Cheia | pronta |
| 2 | Trovoada, o martelo de tambor (amarelo e azul) | machado | **Tambores**: cada acerto acende um tambor atrás de quem bate (até três) e um raio salta do alvo para mais dois inimigos (5 de dano, até 17 de distância); o último golpe toca todos, e cai um raio em cada inimigo ligado. Sai do baú de um chefe | Bigorna do Céu | pronta |
| 3 | Maré Alta, o tridente (azul petróleo, coral e espuma) | lança | **Correnteza**: cada acerto prende um anel de água nas pernas do alvo (até três), e cada anel tira 20% da velocidade dele (10% num chefe) por 4 s; o último golpe faz os anéis subirem num jato (7 de dano por anel), que com os três respinga um anel em quem estiver perto. Sai do baú de um chefe | Redemoinho | pronta |
| 4 | Fogaréu, o espadão de brasa (carvão e laranja) | espada | **Brasa**: cada acerto esquenta a lâmina um ponto (até quatro; 4 s sem acertar e ela esfria). Quente, ela pega fogo e alcança mais longe, e o alvo sai queimando por 3,4 s. Quem cai em chamas passa o fogo para quem estiver a até 11. Com a lâmina branca, o último golpe estoura em volta (26 de dano, raio 12). Sai do baú de um chefe | Dia em Chamas | pronta |
| 5 | Espada de vidro negro | espada | cacos que voam | Mil Reflexos | |
| 6 | Cajado Raiz-Mestra (verde) | cajado | prende no chão | Floresta Engole | |
| 7 | Adagas Ponteiros (latão) | adagas | desacelera | Meia-Noite em Ponto | |
| 8 | Praga (verde-escuro) | necromante | corvos | Revoada | |
| 9 | Lâmina Carmesim | espada | sangra e cura | Banquete | |
| 10 | Lança Aurora (prisma) | lança | cada golpe muda de cor | Sétimo Raio | |
| extra | Átropos, a tesoura (rosa e preto) | espada | **Fio**: cada acerto enrola uma volta de linha no alvo (até três), que guarda o dano que ele sofrer de qualquer pessoa; o último golpe corta a linha e devolve 40% (de 8 a 70). Sai do baú de um chefe | Último Fio | pronta |

## A aura das lendárias

Quem empunha uma arma lendária ou veste uma couraça lendária tem uma aura: círculo aceso no chão, a forma do tema em volta do corpo e
faíscas que sobem. A arma dá metade da força, a couraça um terço, o elmo e a capa do mesmo conjunto um pouco cada. **Arma e armadura que
combinam levam a aura ao máximo.** Ela some na cena de uma final, de longe e com a arma guardada (a parte da arma).

| Tema | Forma | Arma | Armadura |
|------|-------|------|----------|
| brasa | línguas de fogo que sobem em volta do corpo | Fogaréu | Forja Viva |
| trovão | raios que saltam do chão | Trovoada | Tempestade |
| maré | água que gira | Maré Alta | Maré Funda |
| lua | luas e névoa violeta | Minguante | Véspera |
| seiva | folhas | | Espinheiro |
| ruína, gelo, ouro, fio | variações | Sentença, Geada, Átropos | Ordem, Nevasca, Alvorada |

- `VFX/FormasAura` tem as malhas e `VFX/Aura` os temas (cores, tamanho, para onde sobe); `AuraVisual` decide quem acende. Arma ou armadura
  nova: pôr o nome nas tabelas `ARMA` ou `COURACA` de `AuraVisual`.
- **Cor de peça vestida não pode mudar o tempo todo.** Cada mudança faz o Roblox remontar o boneco inteiro: com a Forja Viva o jogo caía de 60
  para 40 quadros por segundo. Por isso `ArmadurasVisual` põe uma cópia de cada gema fora do boneco (`workspace.NucleosVivos`) e só ela pulsa.
  A pedra acesa da **arma** tinha o mesmo problema: agora `ArmasVisual` só troca a cor dela quando a diferença se vê (acerto, rastro, lâmina
  quente), e quem pulsa parado é o brilho de fora. Medido com a Tempestade na mão da Trovoada: de 24 para 40 a 50 quadros por segundo.

## Pegadas

| Arma | Parada e andando | Correndo | Golpe |
|------|------------------|----------|-------|
| Minguante | mãos afastadas no cabo, mais alto que a pessoa; lâmina no alto, atrás do ombro | arrasta a lâmina atrás do corpo | o cabo desliza na mão da frente; o corpo todo gira |
| Trovoada | no ombro direito, só com a mão direita no cabo; a cabeça descansa atrás do ombro | igual, com o corpo mais deitado e o braço esquerdo livre | a esquerda entra no cabo e as duas batem; o peso da cabeça puxa o corpo, e o último golpe salta e crava no chão |
| Maré Alta | em pé ao lado do corpo, só com a mão direita, o pé do cabo no chão como cajado de guarda | deitado ao lado do quadril, na mesma mão, com os dentes para a frente | as duas mãos bem afastadas no cabo: estoca da cintura, varre, roda em volta do corpo e salta para cravar |
| Fogaréu | a ponta encostada no chão ao lado do corpo, a mão direita junto da guarda; andando, deitado no ombro | a ponta risca o chão atrás e solta fagulhas | talho de cima, volta que sobe, encontrão de ombro com a espada atrás e um salto que racha o chão |
| Átropos | fechada atrás do corpo, em uma mão só | na mesma mão, com as lâminas para trás | a outra mão entra na segunda argola: abre, morde e fecha |

O motor fica em `GeradorR6` (`haft` e `grasp`: a mão é colocada no cabo e o braço é calculado a partir dela).
`animations/r6/PreviaPoses.luau` (em `ServerStorage`) monta uma fila de bonecos parados, cada um num instante da animação, para
conferir a pegada sem entrar em partida.

## O corte, o acerto e o som de cada arma

- `VFX/EfeitosCorte` desenha todo golpe de lâmina. `rasgo` é a meia-lua pintada (miolo branco, pinceladas, borda escura) que varre, para
  e se desfaz em fiapos; `acerto` é o risco afiado no ponto em que a lâmina pega; `fecha` são as duas linhas da tesoura que se cruzam.
- A cor sai da arma: tabela `PALETTES` em `EfeitosCorte`. As pinturas (`rasgo0` a `rasgo2` e `risco`) estão em `Energia`. Arma com cor
  nova precisa entrar na lista de paletas de lá.
- O tridente fura: `VFX/EfeitosTridente` desenha os jatos dos golpes, os três furos do acerto, os anéis do poder, a tromba da Hélice e a final.
  Os tempos da final se repetem em `GeradorR6` (animação), `Cena` (câmera), `Habilidades` (sons) e `Combate` (rota do alvo).
- O martelo não corta: `VFX/EfeitosTrovao` desenha a batida, o acerto, o raio do céu, os tambores do poder e a final. As bordas escuras
  dele usam a paleta `temporal` (azul) no lugar da `sombra` (roxa); quem escolhe é `Energia.escura`.
- Luz dos efeitos: entre 0,7 e 1,2. Acima de 2 ela pinta o chão inteiro e deixa os personagens lavados.
- Som próprio nas habilidades da família: campo `sons` em `Armas.ESCONDIDAS` (`Armas.som` troca um nome pelo outro).
- Cor, número e som do acerto nas habilidades também são os da arma na mão (`Armas.acerto`, lido por `Impactos`).
- Os sons são gravações grátis da ProSoundEffects na loja do Roblox. Nenhum foi copiado de outro jogo.

## Como os poderes funcionam

- `src/server/r6/Poderes.luau` tem as regras. `Combate` avisa três momentos: `Poderes.dash`, `Poderes.acertou` e `Poderes.levou`
  (este devolve o dano que sobra, então um poder pode segurar o golpe).
- Golpe dado por um poder leva `eco = true`: ele não dispara outro poder.
- O servidor manda o nome e os lugares pelo RemoteEvent `Combate.Poder`. `PoderesVisual` recebe em cada cliente e
  `VFX/EfeitosPoderes` desenha.
- Para criar outro: função em `DASH`, `HIT` ou `HURT`, o campo `poder` no item e uma função com o mesmo nome em `EfeitosPoderes`.
- Poder que enche aos poucos: `counted` grava `PoderCarga` (0 a 1) no personagem, e `ArmadurasVisual` esquenta o brilho da armadura.
- A água da Maré Funda está em `VFX/EfeitosMare`: a onda tem três camadas (corpo escuro, fios que sobem, espuma) na malha `vaga` de
  `Energia`, e deixa uma renda de espuma no chão. As pinturas `vaga_*`, `respingo_mare`, `rastro_mare`, `fita_mare` e `brilho_mare` servem
  também para o tridente Maré Alta, que tem ainda `correnteza`, `coroa` e `redemoinho`. Gota grande parece neve e coroa esticada parece
  cristal: gotas até 0,3 e coroas mais largas do que altas. Elas são feitas depois das dos golpes comuns, para não atrasar a entrada de quem não usa água.
- Os tempos da onda se repetem em `Poderes` e em `EfeitosMare` e precisam ser iguais.
- As raízes do Espinheiro são peças de verdade (`ModelosRaizes`, guardadas em `ReplicatedStorage.PecasRaizes` e refeitas a cada partida por
  `RefazMalhas`); `VFX/EfeitosRaizes` faz correrem, prenderem, murcharem e florescerem. Quem veste a armadura já carrega uma cópia
  invisível de cada peça (`Raizes.preparar`), senão a primeira vez atrasa mais de um segundo. `ALTURA` e `VOLTAS` se repetem nos dois arquivos.
- Tingir uma peça com textura de `Energia` não muda a cor: a cor vem pintada. Para outra cor, criar uma paleta (foi assim com `fita_seiva`).
- O poder de uma arma fica no campo `poder` em `Armas.ESCONDIDAS`; a regra, em `WEAPON`, dentro de `Poderes`. Os modelos pesados
  (`Armas.PESADAS`) só são montados quando alguém ganha a arma. As que saem dos baús estão em `Armas.COLECAO`.

## Defeitos achados no caminho

- **Quadro de impacto colorido.** Dois filtros de preto e branco somados passavam de -1 e invertiam as cores (tela verde).
  Descontar o valor dos outros não bastava, porque a cena muda de cor no mesmo instante. `EfeitosEclipse.quadroImpacto` agora
  desliga os outros filtros enquanto o quadro dura.

- **Habilidade na cor errada.** O Selo, o Vórtice e as Lâminas tinham cor fixa. `EfeitosArmas.tinta` devolve as cores da arma na mão
  (tabela `TONES`), e as correntes ficam na cor de quem prendeu.
- **Chefe que não aparecia.** `RefazMalhas` montava todos os modelos numa corrida só. Com o PC ocupado, ela passava do limite de tempo
  do Roblox, a fila era cortada e os últimos (os chefes entre eles) nunca ficavam prontos. Agora há uma pausa entre um e outro.
- **Textura que sumia.** O motor esquecia a textura de um efeito quando a última peça com ela saía de cena, e do segundo uso em
  diante nada aparecia. `Energia` agora deixa uma peça invisível de cada textura sempre viva (pasta `workspace.TexturasVivas`).
- **Mochila sem fim.** Com várias peças pesadas pedidas ao mesmo tempo, `Mochila.vestir` marcava um pedido novo para cada uma, e
  eles se multiplicavam até acabar a memória. Agora há uma só volta marcada por pessoa.
