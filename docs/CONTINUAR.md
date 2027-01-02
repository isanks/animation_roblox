# Continuar daqui

Passagem para outra sessão ou conta do Claude. Estado em 02/01/2027, depois dos conjuntos de armadura, do espadão de duas mãos, dos efeitos novos de gelo, dos cinco mobs novos, do andar e do espadão mais fluidos, do Rei Oco refeito e do chefe do 2º andar.

## Mensagem para colar na outra conta

```text
Abra a pasta do repositório animation_roblox (https://github.com/isanks/animation_roblox) e leia, nesta ordem:
docs/CONTINUAR.md, README.md, docs/dungeons.md, docs/abismo.md, docs/colecao.md e docs/esboco-skills.md.
Responda em português. Trabalhe direto na main, sem branches.
Confira se o Roblox Studio está conectado e se o lugar aberto tem os mesmos scripts do repositório.
Armas e esqueletos já estão lisos, feitos por código com `Malhas`. Agora tudo está sendo refeito a partir de referências, uma peça por vez e com vídeo de cada uma (lista em "Em aberto").
Teste no Studio nesta mesma sessão e faça commit e push ao fechar cada arma.
```

## Antes de trocar de PC ou de conta

- [ ] **Salvar o lugar.** Ele está em `placeroblox.rbxl`, na raiz do repositório, e não vai para o GitHub. Copie o arquivo.
- [ ] Os vídeos dos testes ficam em `blender/renders`, que não vai para o GitHub. Copie a pasta se quiser guardá-los.
- [ ] As memórias e conversas do Claude não passam de uma conta para outra. O que importa está neste arquivo.

## O que já existe

Personagem R6 de braços quadrados, em terceira pessoa, com andar, correr, dash, combo, guardar e sacar, 6 armas, 2 armas escondidas, a foice Minguante, a tesoura Átropos, o martelo Trovoada e o tridente Maré Alta (saem dos baús dos chefes), armaduras que aparecem no corpo (nove conjuntos completos; a Véspera, a Forja Viva, a Maré Funda, o Espinheiro e a Tempestade têm poder próprio), boneco que apanha e revida, efeitos e sons. Nos dois andares há dez tipos de inimigo, contando os dois chefes: o Rei Oco e Skarn, o Uivo Branco. Cada chefe tem uma cena de entrada, que dá para pular. São mais de 200 animações, contando as dos inimigos, todas geradas por código. Quem está perto também vê os efeitos.

| Arma | Z | X | C (trava) | V | G (final com cena) | Estado |
| --- | --- | --- | --- | --- | --- | --- |
| Espada | Eclipse | Vórtice | Selo | Lâminas | Ruína | pronta |
| Geada (estilo da espada) | Sopro Branco | Lua Branca | Lótus | Dragão de Neve | Asas do Inverno | pronta |
| Lança | Perfurar | Hélice | Cravar | Mil Agulhas | Queda do Falcão | pronta |
| Machado | Arranque | Terremoto | Mordaça | Moinho | Juízo da Montanha | pronta |
| Adagas | Cruz Rubra | Roda de Facas | Alfinetar | Dança das Sombras | Sete Sombras | pronta |
| Cajado | Meteoro | Órbita | Sem Peso | Constelação | Fim do Céu | pronta |
| Necromante | Invocar | Colosso | Mãos da Cova | Almas | Cortejo | pronta |
| Minguante (estilo do machado) | Crescente | Lua Nova | Luar | Quatro Fases | Noite Cheia | pronta |
| Fogaréu (estilo da espada) | Rastilho | Fogueira | Braseiro | Girândola | Dia em Chamas | pronta |
| Trovoada (estilo do machado) | Ribombo | Para-raios | Gaiola | Rufar | Bigorna do Céu | pronta |
| Maré Alta (estilo da lança) | Perfurar | Hélice | Fundo do Mar | Tubarão | Redemoinho | pronta |
| Sentença (estilo da espada) | Veredito | Tribunal | Cárcere | Pena Tripla | Voo da Fênix | pronta |
| Átropos (estilo da espada) | Linha de Corte | Ponto Cruz | Casulo | Retalhos | Último Fio | pronta |

Estilos prontos: cajado Astral e Necromante Lanterna (apertar 4 ou 5 de novo). Esqueletos: os seis estão lisos, feitos por código em `ModelosEsqueletos`, com andar e ataque próprios.

## Em aberto

**Foco pedido depois, ainda em 02/01/2027:** voltar às armas e armaduras novas, agora com mais efeito, aura e modelos mais detalhados. Feito: a aura das lendárias (`Aura`, `FormasAura`, `AuraVisual`), o espadão Fogaréu, par da Forja Viva, e a armadura Tempestade, par da Trovoada, com a Ave do Trovão (`EfeitosAve`). A seguir, a próxima da lista em [colecao.md](colecao.md).

**Deixado para depois, a pedido:** o tempo de preparo ao entrar. As texturas vivas levam uns 30 a 40 s, pintadas em fatias pequenas para não travar (`SLICE` em `Energia`). Ideia: preparar primeiro as da arma em uso.

**Foco pedido em 02/01/2027:** melhorar o que já existe antes de criar peças novas. Feito: pedras e lajes de malha no lugar dos blocos (`Pedras`, `ModelosPedras`) e a final do cajado, com os planetas indo um a um até o alvo (`EfeitosPlanetas`); final própria da Sentença, o Voo da Fênix (`EfeitosFenix`); o sol na final do machado (`EfeitosSol`); música de fundo em cada lugar e em cada chefe, eco, passos por tipo de chão e sons ao longe (`Trilhas`, `Musica`, `Passos`). Habilidades próprias das lendárias, uma por vez: prontas Sentença (`EfeitosSentenca`), Átropos (`EfeitosCostura`), Minguante (`EfeitosLua`), Trovoada (`EfeitosTambor`), Maré Alta (`EfeitosTubarao`), Astral (`EfeitosAstral`) e Lanterna (`EfeitosLanterna`). Depois disso: fogo com volume em todo o jogo (`Fogo`, `FogoVisual`), a fênix remodelada e solta por um golpe largo (`AveFenix`, `EfeitosFenix`), a caminhada pesada do machado em cima da pedra, as sombras das adagas sem quadrados (`CorpoSombra`) e sons novos nessas três finais. Um estilo que todos têm desde o começo ganha habilidades próprias em `Armas.PROPRIAS`; uma arma escondida, no campo `skills` dela em `Armas.ESCONDIDAS`.

**Agora:** a coleção de 10 armaduras e 10 armas originais, cada uma com seu poder. Lista e situação em [colecao.md](colecao.md). Prontas as armaduras Véspera, Forja Viva, Maré Funda, Espinheiro e Tempestade, a foice Minguante, o martelo Trovoada, o tridente Maré Alta, o espadão Fogaréu e a tesoura Átropos (extra). Faltam cinco armaduras e seis armas. Antes de cada arma, procurar modelos e ataques daquela mesma arma.

A foice cresceu, e a foice, a tesoura, o martelo, o tridente e as raízes do Espinheiro têm sons próprios; todas as armas de lâmina usam o corte e o acerto novos (`EfeitosCorte`, explicado em [colecao.md](colecao.md)). Falta ouvir os sons e dizer quais trocar.

Refazer o visual por referência. Prontos: as oito armas, os planetas das skills, os seis esqueletos e os sons (cada arma tem os seus: aço, vento, fogo, magia, almas; volumes medidos com `AudioAnalyzer`). Falta ouvir e dizer quais trocar.

Música: trocar uma faixa é mudar o número dela em `Trilhas`, e `Trilhas.VOLUME` muda o volume de todas. A música do chefe cresce a cada fase (`fases`): entra em `de` e repete o trecho `laco`. Tudo passa pela mesa de som montada em `Musica` (pasta `Mesa` em `SoundService`), que baixa a música nas finais e com a mochila aberta. O script de sons padrão do Roblox é desligado em `Passos`: pôr um script com o mesmo nome não funciona mais, o motor põe o dele por cima.

A seguir:

Andar e correr de mãos livres foram refeitos pelas poses de referência (`strideGait` no gerador, explicado em [referencia-andar-correr.md](referencia-andar-correr.md)): os dois braços balançam, o corpo vira para onde anda e deita na curva. As passadas com arma (`freeGait`) são outras, já aprovadas: não mexer nelas. Com a arma na mão, o corpo mira pela câmera.

1. 1º andar: falta a sala secreta com o puzzle das velas, para onde vai a Sentença (hoje ela sai do baú do rei) (ver [abismo.md](abismo.md));
2. salvar itens e armas de cada pessoa entre uma partida e outra;
3. comparar com o jogo publicado e melhorar o PvP (pedido para depois dos andares);
4. testar com duas ou mais pessoas, acertar a dificuldade e levar para o jogo publicado (precisa de acesso à conta).

O estilo de mapas e luz segue as sete camadas do fim de [abismo.md](abismo.md).

Cada arma tem a sua cor de efeito: espada roxo-azulado, lança ciano, machado dourado, cajado rubi, Astral azul e ouro, necromante verde, adagas brasa, Sentença negro e rubro, Geada azul-gelo.

**Regra combinada, por fazer:** ao vestir armadura, a skin do jogador vira o corpo padrão, para a armadura caber; ao tirar, a skin volta. Está em [dungeons.md](dungeons.md), na parte das armaduras.

Ainda não medido: a pedra acesa dos inimigos (`InimigosVisual`) e dos esqueletos invocados (`InvocadosVisual`) também muda de cor o tempo todo dentro do corpo, o que no jogador custava metade dos quadros por segundo.

Ainda não testado:

- errar a abertura da final na lança e no cajado (na espada e no necromante funciona, no machado e nas adagas também);
- as skills novas da lança, do machado, das adagas, do cajado e do necromante com dois jogadores;
- as skills da Geada com dois jogadores;
- a dificuldade dos mobs novos e dos dois chefes com vida normal (os testes usaram vida alta, para gravar);
- o combo de duas mãos da Sentença visto por outro jogador;
- Cortejo com o estilo Lanterna;
- controle e celular, também na mochila e na tela de vida;
- os sons e as músicas: foram escolhidos pela descrição e por medida, sem ouvir (os vídeos de teste têm som);
- o jogo publicado;
- remontar tudo do zero, pelo README, em um lugar vazio;
- o último ajuste da Queda do Falcão, que faz o sol sumir mais cedo na cena.

## Opções depois disso

| Opção | O que é |
| --- | --- |
| Skills em outros jogadores | hoje só acertam modelos com a tag `Alvo`, ou seja, o boneco |
| Esqueletos com vida | levam dano, perdem um braço e se desfazem; o boneco pode atacá-los |
| Mais estilos de armas | as ideias estão em [estilos.md](estilos.md), por exemplo Lua Partida e Rocha Viva |
| Mais esqueletos | Lanceiro, Ladino, Mago de osso, Coveiro, Cavaleiro e Serpente |
| Publicar | enviar as animações ao Roblox, preencher `ASSET_IDS` e ligar Allow Mesh / Image APIs |

Recomendação: fechar os esqueletos e então fazer as skills acertarem outros jogadores.

## Preferências já combinadas

- Direto na `main`, separado por pastas, sem branches. Testar no Studio na mesma sessão.
- Subir para o GitHub ao fechar cada etapa e sempre que o limite de uso estiver perto do fim.
- Efeitos com textura e detalhe, que somem aos poucos. Nada que pareça acabar do nada.
- Manter o quadro de impacto em preto e branco.
- Quem apanha sempre reage, cai e se levanta. Nunca fica duro.
- A cena da final só acontece se a abertura acertar, e precisa fazer sentido com o que houve antes (por exemplo, o alvo já no ar).
- Golpes comuns não arremessam o boneco; isso é papel das skills.
- Não mexer em rostos: vêm da skin do jogador.
- Barra de skills simples. Andar e correr próprios com a arma guardada.
- Mira automática só no cajado e no necromante.
- Vídeos servem de referência de ritmo e estilo; nada é copiado.
- Toda peça nova registra as fontes dela em [referencias.md](referencias.md), no mesmo commit.

## Padrão das skills

- C trava por 3 s. V cabe dentro da trava e não solta o alvo. A abertura do G pega o alvo ainda preso. Combo: **C, V, G**.
- Final: 80 de dano, cena de 4 a 5 s, recarga de 20 s, ou 5 s se errar.

O que mexer para criar uma final, usando a Queda do Falcão como modelo:

| Arquivo | O que entra |
| --- | --- |
| `animations/r6/GeradorR6.luau` | animação da abertura e da final, e o nome das duas em `casts` |
| `src/shared/r6/VFX/Efeitos….luau` | módulo novo: `lancar` (abertura), função da cena (devolve como encerrar) e função do golpe |
| `src/shared/r6/VFX/Habilidades.luau` | entrada com `abertura`, `marcas` (sons), `carregar` e `soltar` |
| `src/server/r6/Combate.server.luau` | entrada em `SKILLS`: `raio.cena` é o segundo do golpe, `palco` a distância do alvo, `rota` o caminho dele na cena |
| `src/client/r6/Cena.luau` | planos de câmera em `SHOTS` e duração em `ENDS` |
| `src/client/r6/Movimento.client.luau` | animação da abertura em `openingTracks` |
| `src/client/r6/Impactos.client.luau` | trava nova: um valor de `prende` com o efeito dela |
| `src/shared/r6/Armas.luau` e `BarraSkills` | ordem das teclas e nome com acento |

Os tempos da cena se repetem em Combate, Cena, efeitos e animação, e precisam ser iguais.

## Como trabalhar e testar

Ferramentas: Roblox Studio com o MCP ligado, Blender 5.3 e Git. A configuração está em [SETUP.md](SETUP.md) e `.mcp.json`.

- O Studio e o repositório não se sincronizam sozinhos. Toda mudança feita em um precisa ir para o outro antes do commit. Até aqui, um script temporário fazia isso lendo a conversa; na conta nova, edite o arquivo do repositório e copie para o Studio, ou configure o Rojo.
- Onde cada script fica no Studio: seção "Remontar o R6 em um lugar novo" do README.
- Mudou o gerador? Rode no Studio, em modo de edição:

  ```lua
  print(require(game.ServerStorage.GeradorR6:Clone()).gerar())
  ```

- Para testar sem teclado, com o jogo rodando, no cliente (`Arma1` a `Arma6`, `Skill1` a `Skill5`, `Atacar`, `Dash`, `Guardar`):

  ```lua
  local P = game.ReplicatedStorage.Inputs.PlayContext
  P.Skill3:Fire(true) task.wait(0.06) P.Skill3:Fire(false)
  ```

- Espere uns 13 s depois de dar play. O boneco nasce perto de (0, 3, -18). O personagem olha para onde a câmera aponta, então para testar um erro é preciso virar a câmera.
- Em cada teste, conferir: dano recebido, console limpo, fps, nenhum objeto `Efeito` sobrando em `workspace` e os quadros do vídeo.

Aprendizados que economizam tempo:

- Madeira e cores escuras somem nas cenas escurecidas. Use tons claros e neon.
- A câmera da cena desvia do que tem colisão; os atores ficam numa pasta `Efeito` para serem ignorados.
- No gerador, `off` move o corpo inteiro pela animação. Foi assim que o personagem subiu 15 studs sem sair do lugar no servidor.
- Silhueta: `Highlight` escuro nos dois personagens, contra uma esfera de neon.

O repositório é público: não colocar e-mail, senhas nem chaves.
