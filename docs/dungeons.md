# Dungeons: os andares do abismo

Cada andar é uma dungeon: salas em ordem, inimigos, armadilhas, chefe e tesouro, para uma pessoa ou um grupo. O primeiro, o **Castelo dos Ocos**, está pronto para testar. O segundo, a **Vila da Nevasca**, também: vila, puzzle, arma escondida, inimigos e o covil do chefe. O plano dos sete andares está em [abismo.md](abismo.md).

## Como entrar

No lugar de testes, o portal vermelho (castelo) fica à esquerda de onde se nasce e o azul (vila), à direita. Segure E em "Descer". A tela fica preta com o nome do andar por 3 a 8 segundos, até as luzes e texturas carregarem.

## 1º andar: Castelo dos Ocos

| Parte | O que acontece |
| --- | --- |
| Ponte | 2 cavaleiros; a grade do castelo sobe |
| Pátio | fecha durante a luta; 2 ondas, com besteiros nas passarelas, um feiticeiro, o primeiro carrasco e duas gárgulas |
| Corredor das Lâminas | espinhos, pêndulos e gárgulas que atiram |
| Celas Esquecidas | passagem secreta que sai do pátio e desvia do corredor; um cavaleiro, um feiticeiro e um baú |
| Salão | 2 ondas, com mais duas gárgulas; depois, duas alavancas nos mezaninos abrem o portão |
| Escadaria | fonte que cura uma vez e ponto de retorno |
| Trono | o Rei Oco |
| Tesouro | baú do rei e portal de saída |

| Inimigo | Vida | Como luta |
| --- | --- | --- |
| Cavaleiro | 130 | três golpes de espada; no máximo dois atacam a mesma pessoa ao mesmo tempo |
| Besteiro | 85 | atira de longe e recua |
| Carrasco | 280 | machado lento; a pancada no chão tem aviso |
| Feiticeiro Oco | 95 | flutua, atira três brasas seguidas, faz cair pilares de fogo e recua devagar |
| Gárgula | 160 | parece estátua no pedestal; na segunda onda a pedra racha, ela voa e mergulha no alvo, uma de cada vez |
| Rei Oco | 1500 | três fases, chama reforço e tem postura: ao quebrar, fica de joelhos e leva 50% a mais |

Cada pessoa a mais no grupo aumenta a vida dos inimigos em 60%. Área vermelha no chão avisa os golpes fortes. O dash (Q) desvia se for dado na hora. Quem morre volta ao último ponto; se todos caírem, só aquela sala recomeça.

O baú grande do rei dá também a **Sentença**, a arma escondida do castelo, até a sala secreta dela existir. É um estilo da espada.

Itens (24, de comum a lendário) dão dano, vida, guarda ou roubo de vida. Couraças, mantos e a coroa aparecem no corpo de quem usa. Vão para a mochila; um melhor que o do mesmo lugar já é equipado. Valem enquanto a pessoa estiver no servidor: **ainda não são salvos**.

## 2º andar: Vila da Nevasca

O caminho é o puzzle **Fogo na Nevasca**:

1. Pegue fogo na fogueira da praça.
2. Leve-o até uma das quatro lanternas de pedra. Andando, a chama dura uns 17 s; correndo, 2,4 s.
3. A cada 11 s vem uma rajada que apaga o fogo em menos de 1 s. Atrás de uma parede, casa ou pilha de lenha, ele não apaga. A tela avisa antes.
4. Cada lanterna fica acesa por 2 minutos. Com as quatro acesas juntas, a porta de gelo do santuário derrete.
5. Na gruta está a **Geada**, a arma escondida, e com ela a **Couraça da Nevasca**, que não sai em baú.
6. Ao tocar na Geada, o gelo do fundo da gruta cede e abre a passagem para o covil do chefe.

Cada lanterna tem um bando de guarda, que surge do gelo quando alguém chega perto:

| Lugar | Quem guarda |
| --- | --- |
| 1ª lanterna | 2 guardas |
| 2ª lanterna, no mirante | 1 guarda e 1 dama |
| 3ª lanterna, no lago | 2 damas |
| 4ª lanterna | 2 guardas e 1 dama |
| Santuário, quando a porta derrete | 1 golem, 1 guarda e 1 dama |

| Inimigo | Vida | Como luta |
| --- | --- | --- |
| Guarda Congelado | 170 | dois cortes; crava a espada e os cristais sobem em volta |
| Dama da Nevasca | 115 | flutua, atira lanças de gelo em leque, estoura gelo em roda e recua devagar |
| Golem de Gelo | 420 | varre com o braço, bate os punhos no chão e abre uma linha de espinhos |

Levar um golpe com o fogo na mão gasta 30% da chama. Se todos saem da vila, os bandos somem; na próxima entrada, tudo recomeça.

A Geada é um estilo da espada (tecla 1 de novo, ou pela mochila). O último golpe do combo congela o alvo por 1,8 s. Tem cinco skills só dela, descritas no [README](../README.md).

### O covil de Skarn, o Uivo Branco

Um lago congelado dentro de uma cratera, com os ossos do que ele comeu no fundo. O chefe dorme ali, com 1900 de vida, e acorda uivando quando alguém chega ao meio do gelo. A entrada se fecha, e quem ficou para trás é levado para dentro.

| Golpe | Quando | Como escapar |
| --- | --- | --- |
| Garras e pancada | de perto, até três seguidos | recuar depois da segunda garra; o círculo avisa a pancada |
| Salto | média e longa distância | sair do círculo; na segunda fase, pular a onda de gelo que se abre |
| Investida | de longe | sair da faixa; se ele bater na parede, perde um terço da postura e fica zonzo por 2 s |
| Espinhos | média e longa distância | uma fila pelo chão; na segunda fase, três em leque |
| Lanças do céu | da segunda fase em diante | não ficar parado: caem onde a pessoa está |

| Fase | Vida | O que muda |
| --- | --- | --- |
| 1 | acima de 66% | garras, salto, investida e espinhos |
| 2 | abaixo de 66% | uiva, chama 2 guardas e crescem lâminas de gelo nos braços |
| 3 | abaixo de 33% | uiva, chama 1 dama e 2 guardas, e um salto emenda no outro |

Com a postura quebrada, ele cai por 3,4 s e leva mais dano. Quando ele morre, os ajudantes caem juntos, o gelo do baú derrete e cada pessoa recebe a **Presa do Uivo Branco** (lendária, só dele) e mais um item sorteado. O portal do covil só acende depois do baú.

Quem morre volta para a gruta. Se todos caírem, ele volta a dormir com a vida cheia.

## A entrada dos chefes

Na primeira vez que alguém do grupo chega a um chefe, a câmera sai do ombro e mostra ele acordando: uns 10 s, com o nome no fim. Espaço (ou A no controle, ou o texto na tela) pula, se todos pedirem. Quem já viu a cena no mesmo servidor recebe a versão curta, de uns 3 s, sem tirar a câmera. Durante a cena ninguém anda, ataca ou leva dano.

| Chefe | O que se vê |
| --- | --- |
| Rei Oco | as brasas voltam para o peito, os olhos abrem, a coroa partida se junta e gira nas costas, ele arranca a espada do chão, ergue e corta |
| Skarn | o bafo, uma garra no gelo, depois a outra; ele se levanta, sacode a neve das costas e uiva para a aurora |

Os tempos estão em `Inimigos` (`entrada`), os planos da câmera em `Cena` (`king` e `howler`), os efeitos em `EfeitosChefes` e os movimentos no gerador (`ReiDesperta` e `UivoDesperta`). `Masmorra.entrada` comanda tudo; um chefe novo precisa de uma parte em cada um.

## Armaduras

| Item | Peça | Como é |
| --- | --- | --- |
| Fivela Amassada | couraça | couro, tachas e uma fivela de ferro torta |
| Peitoral do Vigia | couraça | aço azulado com frisos de ouro |
| Coração de Armadura | couraça | placas negras com espinhos e um coração de brasa que pulsa |
| Couraça da Nevasca | couraça | placas brancas e azuis, gola de pelo, cristais nos ombros e um floco aceso no peito |
| Conjunto da Meia-Noite | couraça e elmo | placas negras em V, cachecol roxo e cintos cruzados |
| Conjunto Rubro | couraça, elmo com penacho e capa | placas vermelhas em losangos com fio de ouro e uma gema azul no peito |
| Conjunto da Ordem Branca | couraça, capuz e manto | placas brancas com cruzes vermelhas sobre malha preta |
| Conjunto da Alvorada | couraça e elmo | escamas brancas com borda de ouro e ombreiras em asa |
| Manto do Carrasco, Manto do Trono Vazio | capa | pano rasgado que balança com o passo |
| Coroa Partida | coroa | ouro quebrado com pedras rubras |
| anéis e fios | mão e arma | aparecem só na mochila e como brilho |

Os conjuntos saem nos baús, épicos ou lendários. Elmos fechados escondem o cabelo e o chapéu. O desenho está em `ModelosArmaduras` e `ModelosConjuntos`, `Mochila.vestir` prende as peças ao corpo e `ArmadurasVisual` move a capa e acende os núcleos. Com armadura ou capa, a arma guardada recua para não atravessá-las (`Mochila.encostar`).

### Regra combinada, ainda por fazer: com armadura, o corpo vira o padrão

Pedido de 02/01/2027, só registrado por enquanto:

- O jogador entra no jogo com a **skin dele**, normal.
- Algumas skins têm cabelo muito grande, asas ou peças para os lados, que ficam para fora da armadura.
- Ao **vestir uma armadura**, o personagem passa para o **corpo padrão** (o R6 quadrado do jogo), para a armadura caber. Ao **tirar**, a skin volta inteira.

Para quando for feita:

- guardar a skin ao entrar (`HumanoidDescription`) e trocar só enquanto houver armadura vestida; morrer, renascer e mudar de andar não podem perdê-la;
- hoje só os elmos fechados escondem cabelo e chapéu (`Mochila.vestir`): a regra nova substitui esse caso;
- decidir antes: se capa, coroa e anéis sozinhos também trocam o corpo (o pedido fala só de armadura), e se o rosto e a cor da pele continuam os do jogador.

## Telas

| Tela | O que mostra |
| --- | --- |
| Vida | retrato, nome, vida com número e os cinco itens em uso, na cor da raridade |
| Mochila (tecla I) | o personagem, os itens, as armas, a soma dos bônus e a comparação antes de trocar |
| Fogo | quanto resta da chama, a rajada chegando e o tempo de cada lanterna |

## Arquivos

| Arquivo | Vai para | O que é |
| --- | --- | --- |
| `maps/GeradorCastelo.luau` | `ServerStorage` | constrói o mapa em `Workspace.Castelo` |
| `animations/r6/ModelosInimigos.luau` | `ServerStorage` | o desenho do Cavaleiro, do Besteiro e do Carrasco |
| `animations/r6/ModelosMobs.luau` e `ModelosMobsGelo.luau` | `ServerStorage` | o desenho do Feiticeiro e da Gárgula; da Dama, do Guarda e do Golem |
| `animations/r6/ModelosChefes.luau` | `ServerStorage` | o desenho do Rei Oco e do Skarn |
| `src/client/dungeon/InimigosVisual.client.luau` | `StarterPlayerScripts` | o que dá vida a eles: brilho, panos, asas, névoa, a estátua que acorda e o corpo que se desfaz |
| `src/shared/r6/VFX/EfeitosChefes.luau` | `ReplicatedStorage.VFX` | os efeitos dos chefes acordando |
| `src/shared/dungeon/Inimigos.luau` | `ReplicatedStorage` | vida, golpes, tempos e sons de cada inimigo |
| `src/shared/dungeon/Itens.luau` | `ReplicatedStorage` | itens e raridades |
| `src/server/dungeon/Masmorra.luau` | `ServerScriptService` | salas, portões, armadilhas, baús, entrada e saída |
| `src/server/dungeon/CerebroInimigos.luau` | `ServerScriptService` | como os inimigos pensam e atacam |
| `src/client/dungeon/MasmorraVisual.client.luau` | `StarterPlayerScripts` | avisos, efeitos, barra do chefe, textos e a tela de chegada |
| `src/client/dungeon/FogoVisual.client.luau` | `StarterPlayerScripts` | troca o fogo de imagem das tochas, braseiros, fogueiras e inimigos pelas labaredas 3D de `VFX.Fogo` |
| `src/client/dungeon/Clima.client.luau` | `StarterPlayerScripts` | luz, céu, neblina, neve e foco da câmera de cada andar |
| `src/client/dungeon/Musica.client.luau` | `StarterPlayerScripts` | música de cada lugar e chefe, fundo, sons ao longe, eco e volume geral |
| `src/server/dungeon/Mochila.luau` | `ServerScriptService` | o que cada pessoa tem e usa |
| `animations/r6/ModelosArmaduras.luau` | `ServerStorage` | o desenho das armaduras |
| `src/client/r6/ArmadurasVisual.client.luau` | `StarterPlayerScripts` | o movimento da capa e o brilho das armaduras |
| `src/client/ui/Vida.client.luau` e `MochilaTela.client.luau` | `StarterPlayerScripts` | as telas de vida e mochila |
| `maps/GeradorNevasca.luau` e `maps/ModelosMapa.luau` | `ServerStorage` | constroem a vila em `Workspace.Nevasca`; os enfeites lisos (neve, pinheiros, telhados, cristais) |
| `src/shared/dungeon/Vento.luau` | `ReplicatedStorage` | as rajadas, iguais para todos |
| `src/shared/dungeon/Trilhas.luau` | `ReplicatedStorage` | quais músicas e sons tocam em cada lugar |
| `src/server/dungeon/Nevasca.server.luau` | `ServerScriptService` | as regras do puzzle da vila, os bandos (`BANDOS`) e o covil do chefe (`HELP` diz quem atende ao uivo) |
| `src/client/dungeon/NevascaVisual.client.luau` | `StarterPlayerScripts` | a tocha, o medidor do fogo, as lanternas e o pedestal |

Os que terminam em `.client.luau` são LocalScript, `Nevasca` é Script e os outros são ModuleScript. Para construir os mapas, em modo de edição:

```lua
print(require(game.ServerStorage.GeradorCastelo:Clone()).gerar())
print(require(game.ServerStorage.GeradorNevasca:Clone()).gerar())
```

Os inimigos são criados pelo `GeradorR6`; `.inimigos()` refaz só eles, em uns 20 s, e `.inimigos("Uivo")` refaz um só.

Duas coisas evitam peças trocadas na tela, e não devem sair:

- o portal de cada andar só responde quando os modelos dos inimigos terminam de ser refeitos, entre 10 e 20 s depois de o servidor abrir;
- a peça `Bloco`, guardada dentro de `ServerStorage.ModelosMapa`, ocupa o lugar das malhas perdidas até elas voltarem. Em um lugar novo, crie-a em modo de edição e salve: `require(game.ServerStorage.ModelosMapa).limpar(Instance.new("Folder"))`.

Gerar um mapa de novo apaga mudanças feitas à mão em `Workspace.Castelo` ou `Workspace.Nevasca`. O gerador da vila também liga `Lighting.PrioritizeLightingQuality`: sem isso, em PC fraco as luzes somem e tudo fica azul. Um script do jogo não consegue ligar essa opção.

## Mudar ou criar um andar

`Masmorra` lê tudo do mapa. As salas são volumes invisíveis em `Castelo.Salas`; dentro deles, cada ponto tem o nome do inimigo e o atributo `Onda`. Uma gárgula precisa de um pedestal embaixo (`pedestal` no gerador). Arraste ou duplique no Studio. Atributos da sala: `Titulo`, `Ordem`, `Abre` (portão), `Selo` (parede que fecha), `Alavancas`, `Chefe`, `Porta`. As armadilhas são tags: `Espinhos`, `Pendulo`, `Seteira`.

Todos do servidor dividem a mesma dungeon de cada andar.

## Levar para o jogo publicado

1. Salvar uma cópia do jogo (File > Save to File) e testar nela primeiro.
2. Remontar o R6 pelo [README](../README.md) e copiar os arquivos da tabela.
3. Mudar `ORIGEM`, no começo de `GeradorCastelo` e de `GeradorNevasca`, para lugares vazios do mapa, e mover os dois `PortalEntrada` para o portal do abismo.
4. Enviar as animações à conta dona do jogo e preencher `ASSET_IDS`.

## Falta testar

- duas ou mais pessoas, celular e controle (as telas novas também);
- ouvir os sons;
- a dificuldade: os testes usaram vida alta, para gravar. Vale também para o Skarn;
- o Skarn com duas ou mais pessoas;
- a cena de entrada com duas ou mais pessoas (pular só vale quando todas pedem).

As duas entradas foram testadas em partida com uma pessoa, sem avisos de erro; a versão curta e o pular, só no Rei Oco.

Na vila, um jogador automático fez o puzzle inteiro, das quatro lanternas à Geada, em uns 85 s. Mochila, troca de item e de arma e tela de vida também foram testadas com teclado e mouse. A entrega da Sentença, pelo baú do rei, e da Geada com a couraça, na gruta, foi testada em partida.

Os cinco mobs novos lutaram, apanharam e caíram em partida, sem avisos de erro: pátio e salão do castelo, praça, lago, quarta lanterna e a emboscada do santuário.

O Skarn foi testado do gelo que cede ao portal de volta: todos os golpes, as três fases, a queda, o baú, a morte de quem luta e a volta dele ao sono, sem avisos de erro.

Testado no jogo em 01/01/2027, do portal à volta, com um jogador automático: portais, alavancas, fonte, baú, luz, textos e barra do chefe funcionam. No PC de teste, gravando, ficou entre 35 e 56 quadros por segundo; sem gravar, 60.
