# Dungeons: os andares do abismo

Cada andar é uma dungeon: salas em ordem, inimigos, armadilhas, chefe e tesouro, para uma pessoa ou um grupo. O primeiro, o **Castelo dos Ocos**, está pronto para testar. O segundo, a **Vila da Nevasca**, já tem o começo: a vila, o puzzle e a arma escondida. O plano dos sete andares está em [abismo.md](abismo.md).

## Como entrar

No lugar de testes, o portal vermelho (castelo) fica à esquerda de onde se nasce e o azul (vila), à direita. Segure E em "Descer". A tela fica preta com o nome do andar por 3 a 8 segundos, até as luzes e texturas carregarem.

## 1º andar: Castelo dos Ocos

| Parte | O que acontece |
| --- | --- |
| Ponte | 2 cavaleiros; a grade do castelo sobe |
| Pátio | fecha durante a luta; 2 ondas, com besteiros nas passarelas e o primeiro carrasco |
| Corredor das Lâminas | espinhos, pêndulos e gárgulas que atiram |
| Celas Esquecidas | passagem secreta que sai do pátio e desvia do corredor; tem um baú |
| Salão | 2 ondas; depois, duas alavancas nos mezaninos abrem o portão |
| Escadaria | fonte que cura uma vez e ponto de retorno |
| Trono | o Rei Oco |
| Tesouro | baú do rei e portal de saída |

| Inimigo | Vida | Como luta |
| --- | --- | --- |
| Cavaleiro | 130 | três golpes de espada; no máximo dois atacam a mesma pessoa ao mesmo tempo |
| Besteiro | 85 | atira de longe e recua |
| Carrasco | 280 | machado lento; a pancada no chão tem aviso |
| Rei Oco | 1500 | três fases, chama reforço e tem postura: ao quebrar, fica de joelhos e leva 50% a mais |

Cada pessoa a mais no grupo aumenta a vida dos inimigos em 60%. Área vermelha no chão avisa os golpes fortes. O dash (Q) desvia se for dado na hora. Quem morre volta ao último ponto; se todos caírem, só aquela sala recomeça.

O baú grande do rei dá também a **Sentença**, a arma escondida do castelo, até a sala secreta dela existir. É um estilo da espada.

Itens (13, de comum a lendário) dão dano, vida, guarda ou roubo de vida. Couraças, mantos e a coroa aparecem no corpo de quem usa. Vão para a mochila; um melhor que o do mesmo lugar já é equipado. Valem enquanto a pessoa estiver no servidor: **ainda não são salvos**.

## 2º andar: Vila da Nevasca

Ainda sem inimigos nem chefe. O que existe é o puzzle **Fogo na Nevasca**:

1. Pegue fogo na fogueira da praça.
2. Leve-o até uma das quatro lanternas de pedra. Andando, a chama dura uns 17 s; correndo, 2,4 s.
3. A cada 11 s vem uma rajada que apaga o fogo em menos de 1 s. Atrás de uma parede, casa ou pilha de lenha, ele não apaga. A tela avisa antes.
4. Cada lanterna fica acesa por 2 minutos. Com as quatro acesas juntas, a porta de gelo do santuário derrete.
5. Na gruta está a **Geada**, a arma escondida, e com ela a **Couraça da Nevasca**, que não sai em baú.

A Geada é um estilo da espada (tecla 1 de novo, ou pela mochila). O último golpe do combo congela o alvo por 1,8 s. Tem cinco skills só dela, descritas no [README](../README.md).

## Armaduras

| Item | Peça | Como é |
| --- | --- | --- |
| Fivela Amassada | couraça | couro, tachas e uma fivela de ferro torta |
| Peitoral do Vigia | couraça | aço azulado com frisos de ouro |
| Coração de Armadura | couraça | placas negras com espinhos e um coração de brasa que pulsa |
| Couraça da Nevasca | couraça | placas brancas e azuis, gola de pelo, cristais nos ombros e um floco aceso no peito |
| Manto do Carrasco, Manto do Trono Vazio | capa | pano rasgado que balança com o passo |
| Coroa Partida | coroa | ouro quebrado com pedras rubras |
| anéis e fios | mão e arma | aparecem só na mochila e como brilho |

O desenho está em `ModelosArmaduras`, `Mochila.vestir` prende as peças ao corpo e `ArmadurasVisual` move a capa e acende os núcleos. Com armadura ou capa, a arma guardada recua para não atravessá-las (`Mochila.encostar`).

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
| `animations/r6/ModelosInimigos.luau` | `ServerStorage` | o desenho dos quatro inimigos |
| `src/shared/dungeon/Inimigos.luau` | `ReplicatedStorage` | vida, golpes, tempos e sons de cada inimigo |
| `src/shared/dungeon/Itens.luau` | `ReplicatedStorage` | itens e raridades |
| `src/server/dungeon/Masmorra.luau` | `ServerScriptService` | salas, portões, armadilhas, baús, entrada e saída |
| `src/server/dungeon/CerebroInimigos.luau` | `ServerScriptService` | como os inimigos pensam e atacam |
| `src/client/dungeon/MasmorraVisual.client.luau` | `StarterPlayerScripts` | avisos, efeitos, barra do chefe, textos e a tela de chegada |
| `src/client/dungeon/Clima.client.luau` | `StarterPlayerScripts` | luz, céu, neblina, neve e foco da câmera de cada andar |
| `src/server/dungeon/Mochila.luau` | `ServerScriptService` | o que cada pessoa tem e usa |
| `animations/r6/ModelosArmaduras.luau` | `ServerStorage` | o desenho das armaduras |
| `src/client/r6/ArmadurasVisual.client.luau` | `StarterPlayerScripts` | o movimento da capa e o brilho das armaduras |
| `src/client/ui/Vida.client.luau` e `MochilaTela.client.luau` | `StarterPlayerScripts` | as telas de vida e mochila |
| `maps/GeradorNevasca.luau` e `maps/ModelosMapa.luau` | `ServerStorage` | constroem a vila em `Workspace.Nevasca`; os enfeites lisos (neve, pinheiros, telhados, cristais) |
| `src/shared/dungeon/Vento.luau` | `ReplicatedStorage` | as rajadas, iguais para todos |
| `src/server/dungeon/Nevasca.server.luau` | `ServerScriptService` | as regras do puzzle da vila |
| `src/client/dungeon/NevascaVisual.client.luau` | `StarterPlayerScripts` | a tocha, o medidor do fogo, as lanternas e o pedestal |

Os que terminam em `.client.luau` são LocalScript, `Nevasca` é Script e os outros são ModuleScript. Para construir os mapas, em modo de edição:

```lua
print(require(game.ServerStorage.GeradorCastelo:Clone()).gerar())
print(require(game.ServerStorage.GeradorNevasca:Clone()).gerar())
```

Os inimigos são criados pelo `GeradorR6`. Gerar um mapa de novo apaga mudanças feitas à mão em `Workspace.Castelo` ou `Workspace.Nevasca`. O gerador da vila também liga `Lighting.PrioritizeLightingQuality`: sem isso, em PC fraco as luzes somem e tudo fica azul. Um script do jogo não consegue ligar essa opção.

## Mudar ou criar um andar

`Masmorra` lê tudo do mapa. As salas são volumes invisíveis em `Castelo.Salas`; dentro deles, cada ponto tem o nome do inimigo e o atributo `Onda`. Arraste ou duplique no Studio. Atributos da sala: `Titulo`, `Ordem`, `Abre` (portão), `Selo` (parede que fecha), `Alavancas`, `Chefe`, `Porta`. As armadilhas são tags: `Espinhos`, `Pendulo`, `Seteira`.

Todos do servidor dividem a mesma dungeon de cada andar.

## Levar para o jogo publicado

1. Salvar uma cópia do jogo (File > Save to File) e testar nela primeiro.
2. Remontar o R6 pelo [README](../README.md) e copiar os arquivos da tabela.
3. Mudar `ORIGEM`, no começo de `GeradorCastelo` e de `GeradorNevasca`, para lugares vazios do mapa, e mover os dois `PortalEntrada` para o portal do abismo.
4. Enviar as animações à conta dona do jogo e preencher `ASSET_IDS`.

## Falta testar

- duas ou mais pessoas, celular e controle (as telas novas também);
- ouvir os sons.

Na vila, um jogador automático fez o puzzle inteiro, das quatro lanternas à Geada, em uns 85 s. Mochila, troca de item e de arma e tela de vida também foram testadas com teclado e mouse. A entrega da Sentença, pelo baú do rei, e da Geada com a couraça, na gruta, foi testada em partida.

Testado no jogo em 01/01/2027, do portal à volta, com um jogador automático: portais, alavancas, fonte, baú, luz, textos e barra do chefe funcionam. No PC de teste, gravando, ficou entre 35 e 56 quadros por segundo; sem gravar, 60.
