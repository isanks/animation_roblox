# animation_roblox

Projeto de animação e desenvolvimento no Roblox. Para retomar o trabalho, comece por [docs/CONTINUAR.md](docs/CONTINUAR.md).

## Pastas

- `animations/r6/GeradorR6.luau`: monta o personagem R6, as seis armas, os esqueletos, o boneco de treino, os controles e todas as animações (versão atual)
- `animations/r6/ModelosArmas.luau`: o desenho liso das armas, feito com `Malhas`. `ModelosArmasV1.luau` guarda a versão anterior; para voltar a uma arma, copie o bloco dela
- `animations/r6/ModelosArmaduras.luau`: o desenho liso das armaduras, capas, coroa e anéis, e como cada peça se prende ao corpo
- `animations/r6/ModelosConjuntos.luau` e `animations/r6/conjuntos`: as armaduras completas, uma por arquivo. A coleção nova (10 armaduras e 10 armas, cada uma com seu poder) está em [docs/colecao.md](docs/colecao.md)
- `animations/r6/ModelosGeada.luau`: as peças de gelo das skills da Geada (dragão, asas, pétalas, espinhos, floco). `ModelosCristais.luau` tem os cristais de cada efeito (ouriço, rachadura, onda, bloco, lança, lascas)
- `animations/r6/ModelosEsqueletos.luau`: o desenho liso dos seis esqueletos
- `animations/r6/Malhas.luau`: cria as formas lisas por código (tubos, bolas, lâminas, panos). `src/server/r6/RefazMalhas.server.luau` as refaz quando o lugar é aberto, porque o arquivo `.rbxl` não as guarda
- `src/client/r6`: scripts do R6: movimento, combo, skills, câmera, cena da Ruína (`Cena`), impacto dos golpes, barra de skills e `Vizinhos`, que mostra o que os outros jogadores fazem
- `src/shared/r6/VFX`: os efeitos de cada skill e `Habilidades`, a lista das skills com tempos, sons e efeitos
- `src/client/AndarCorrer.client.luau`, `animations/r15`, `blender/r15`: primeira versão, em R15
- `src/server/r6/Combate.server.luau`: dano, recuo e queda de quem apanha, e o boneco que revida, decididos no servidor
- `src/shared/r6/Sons.luau`: lista de sons do combate e função para tocá-los
- `src/shared/r6/Energia.luau`: texturas e malhas de energia dos efeitos (raios, pinceladas, estouros), pintadas por código
- `blender/prototipos`: testes antigos, como R6 x R15
- `maps`, `src/*/dungeon`, `animations/r6/ModelosInimigos.luau`, `ModelosMobs.luau`, `ModelosMobsGelo.luau` e `ModelosChefes.luau`: os andares do abismo (o castelo e a vila na neve), com mapas, inimigos, chefes, puzzle e itens. Ver [docs/dungeons.md](docs/dungeons.md) e o plano em [docs/abismo.md](docs/abismo.md)
- `src/client/ui`: as telas de vida e da mochila
- `places`: lugares do Roblox Studio (`.rbxl`)

## Controles do R6

WASD anda, Shift corre, Q dá dash na direção do movimento, clique ataca (combo de 4), R guarda ou saca a espada, I abre a mochila, Alt esquerdo solta ou prende o mouse. O personagem nasce com a espada nas costas; atacar ou usar uma skill já a saca.

| Tecla | Skill | O que faz | Dano | Recarga |
| --- | --- | --- | --- | --- |
| Z | Eclipse | Feixe à frente, arremessa | 45 | 8 s |
| X | Vórtice | Explosão em volta, joga para cima | 30 | 10 s |
| C | Selo | Corrente de 32 studs; trava quem ela pegar por 3 s | 8 | 12 s, ou 5 se errar |
| V | Lâminas | Seis cortes rápidos e um final | 6 × 5 + 14 | 9 s |
| G | Ruína | Raio pelo chão; se acertar, começa a cena | 80 | 20 s, ou 5 se errar |

Combo de exemplo: Selo, dash, Lâminas, Ruína. Golpes comuns e Lâminas não soltam quem está travado; Eclipse, Vórtice e Ruína arrebentam as correntes.

Quem está a até 220 studs vê os efeitos e ouve os sons. O quadro preto e branco e a cena da Ruína aparecem só para quem usa.

## Boneco de treino

Tem 200 de vida. O combo tira 8, 10, 12 e 18 e só faz recuar. O Eclipse tira 45 e arremessa para trás. O Vórtice tira 30 e joga para cima quem estiver em volta. A Ruína começa com um raio que corre até 38 studs à frente e pega também quem está no ar ou caído. Só se ele acertar vêm a cena e os 80 de dano: a descarga joga o alvo para cima, a energia o segura no ar e o golpe final arremessa. Quem usa a Ruína não leva dano durante a cena. Sem vida, ele cai e volta com a vida cheia.

Depois de apanhar, ele persegue e revida: dois socos de 8 e um golpe forte de 18, avisado pelo corpo ficando vermelho. Apanhar interrompe o ataque, mas depois de 4 golpes seguidos ele responde com o golpe forte sem parar. Só uma skill ou a derrota o interrompem nessa hora. Ele desiste após 12 segundos sem apanhar ou se o jogador se afastar, e volta ao lugar.

Para ter mais bonecos, duplique `Workspace.BonecoTreino`. Os valores ficam em `BLOWS`, `SKILLS` e `ATTACKS`, no `Combate`.

## Skill nova

1. `Combate`: uma entrada em `SKILLS` (dano, recarga, caixa de acerto).
2. `GeradorR6`: a animação e a tecla em `buildInputs`.
3. `Habilidades`: uma entrada com tempos, sons e funções dos efeitos; a animação tem o mesmo nome da skill. `Movimento` e `Vizinhos` leem daqui. Para uma skill que só continua se o primeiro golpe acertar, use `abertura` e `marcas`, como na Ruína; os planos de câmera ficam em `Cena`.
4. `CameraOmbro`: o enquadramento em `FRAMINGS`.
5. `BarraSkills`: uma linha em `SKILLS` (nome e tecla).
6. Os efeitos, num módulo como `EfeitosVortice`, com as peças de `Energia`. Para outra cor, acrescente uma paleta em `PALETAS` e o nome dela em `preparar`.

## Remontar o R6 em um lugar novo

1. Copie `GeradorR6.luau`, `Malhas.luau`, `ModelosArmas.luau`, `ModelosArmaduras.luau`, `ModelosConjuntos.luau`, `ModelosGeada.luau`, `ModelosCristais.luau`, `ModelosEsqueletos.luau`, `ModelosInimigos.luau`, `ModelosMobs.luau`, `ModelosMobsGelo.luau` e `ModelosChefes.luau` para ModuleScripts com os mesmos nomes em `ServerStorage`. Todos os de `conjuntos` ficam dentro de `ModelosConjuntos`.
2. Em `StarterPlayer.StarterCharacterScripts`: `Movimento`, `CameraOmbro` e `Animate` como LocalScript e `Cena` como ModuleScript.
3. Em `StarterPlayer.StarterPlayerScripts`: `Impactos`, `Vizinhos`, `BarraSkills`, `InvocadosVisual`, `MiraVisual`, `ArmasVisual`, `ArmadurasVisual`, `PoderesVisual`, `Molejo`, `Passos`, `FogoVisual` e `AuraVisual` como LocalScript. Em `ServerScriptService`: `Combate` como Script, `Invocados` e `Poderes` como ModuleScript. Em `ReplicatedStorage`: `Sons`, `Energia`, `Armas` e `Mira` como ModuleScript e uma pasta `VFX` com os módulos de `src/shared/r6/VFX`. O `Combate` também precisa dos módulos da dungeon, e as telas de `src/client/ui` vão em `StarterPlayerScripts`; a tabela está em [docs/dungeons.md](docs/dungeons.md).
4. Na barra de comando do Studio, rode:

   ```lua
   print(require(game.ServerStorage.GeradorR6:Clone()).gerar())
   ```

`Molejo` dá a inércia do corpo por cima de qualquer animação: o tronco se joga ao arrancar, recua ao frear, chega atrasado na curva e afunda ao cair; os braços soltos balançam até parar. As forças ficam nas molas do começo do arquivo.

As animações tocam só dentro do Studio. Para publicar, é preciso enviá-las ao Roblox e preencher `ASSET_IDS` em `Movimento` e `Impactos`.

Os efeitos das skills usam imagens criadas em tempo real. No jogo publicado, ligue Experience Settings > Security > Allow Mesh / Image APIs; sem isso, as skills funcionam, mas com efeitos simplificados, e as armas e os esqueletos ficam sem modelo.

## Armas

Teclas 1 a 6 (ou ► no controle) trocam de arma; R guarda e saca. Apertar de novo 4 ou 5 troca o estilo: Cajado e Cajado Astral, Necromante e Necromante Lanterna. A espada ganha dois estilos para quem achar as armas escondidas: Sentença (Castelo dos Ocos) e Geada (Vila da Nevasca). A Sentença é segurada com as duas mãos e tem combo, pose e skills próprias; a Geada também tem as skills dela, abaixo.

| Tecla | Arma | Combo | Skill no Z | Guardada |
| --- | --- | --- | --- | --- |
| 1 | Espada | 4 cortes | as cinco da tabela de skills | costas |
| 2 | Lança | 2 estocadas e um giro, com alcance maior | Perfurar, Hélice (X), Cravar (C), Mil Agulhas (V) e Queda do Falcão (G), abaixo | costas |
| 3 | Machado | 2 golpes pesados e uma pancada no chão | Arranque, Terremoto (X), Mordaça (C), Moinho (V) e Juízo da Montanha (G), abaixo | atrás da cintura |
| 4 | Cajado | 3 orbes à distância | Meteoro, Órbita (X), Sem Peso (C), Constelação (V) e Fim do Céu (G), abaixo | costas |
| 5 | Necromante | 3 orbes de alma | Invocar, Colosso (X), Mãos da Cova (C), Almas (V) e Cortejo (G), abaixo | costas |
| 6 | Adagas | 4 cortes rápidos, alternando as mãos, e um X com as duas | Cruz Rubra, Roda de Facas (X), Alfinetar (C), Dança das Sombras (V) e Sete Sombras (G), abaixo | cruzadas nas costas |

Skills da Sentença (efeitos em `EfeitosSentenca`; sem mira automática):

- Veredito (Z): a lâmina vira fogo, desce com as duas mãos e racha 34 studs de chão em linha, 42; o dobro em quem está com menos de 30% da vida.
- Tribunal (X): crava a espada e sete espadões caem em volta, 14 studs, 30 e joga para o alto.
- Cárcere (C): lâminas correm pelo chão e prendem o alvo numa grade por 3 s.
- Pena Tripla (V): três cortes que crescem, com um passo em cada, 11 + 11 + 22. Não solta quem está preso: Cárcere, Pena Tripla e a final se encaixam.
- Voo da Fênix (G): a final.

Skills da Átropos (efeitos em `EfeitosCostura`; sem mira automática):

- Linha de Corte (Z): risca um pontilhado de 34 studs no chão e uma tesoura gigante corre por ele cortando, 42.
- Ponto Cruz (X): oito agulhas tecem uma teia em volta, 14 studs; o corte a recolhe, puxa todos para perto e joga para o alto, 30.
- Casulo (C): a agulha leva a linha até o alvo, que fica enrolado por 3 s.
- Retalhos (V): quatro tesouradas avançando e um salto com a tesoura gigante, 4 × 6 + 20. Não solta quem está preso.
- Último Fio (G): a final.

Skills da Minguante (efeitos em `EfeitosLua`; sem mira automática):

- Crescente (Z): a foice voa 30 studs girando, fere 18 na ida e 24 na volta, e traz o alvo para perto.
- Lua Nova (X): a noite se abre no chão, 15 studs, com as quatro fases; uma volta inteira estoura todas, 30.
- Luar (C): a meia-lua rasteira acerta e a lua prende o alvo num feixe de luz por 3 s.
- Quatro Fases (V): três ceifas que crescem e a lâmina enorme que cai, 3 × 8 + 22. Não solta quem está preso.
- Noite Cheia (G): a final.

Skills da Maré Alta (efeitos em `EfeitosTridente` e `EfeitosTubarao`; sem mira automática):

- Perfurar (Z) e Hélice (X): as da lança, feitas de água.
- Fundo do Mar (C): uma bola de água voa 34 studs e prende o alvo por 3 s numa esfera, boiando.
- Tubarão (V): três barbatanas cortam e o tubarão salta de baixo e morde, 3 × 8 + 22. Não solta quem está preso.
- Redemoinho (G): a final.

Skills do Fogaréu (efeitos em `EfeitosFogareu` e `EfeitosDia`; sem mira automática):

- Rastilho (Z): a ponta risca o chão como um fósforo, a faísca corre e a linha toda entra em erupção, 42.
- Fogueira (X): a espada crava e toras em brasa sobem em volta, com uma onda de fogo, 30.
- Braseiro (C): um carvão arremessado vira um cesto de ferro que prende o alvo, 8 + 2 a cada 0,7 s.
- Girândola (V): três voltas que soltam fogo e um salto, 3 × 8 + 22.
- Dia em Chamas (G): a final.

Skills da Trovoada (efeitos em `EfeitosTambor`; sem mira automática):

- Ribombo (Z): bate num tambor gigante e a onda de som corre 34 studs, 42.
- Para-raios (X): chama a nuvem e crava o martelo; os raios caem em roda, 15 studs, 30, e jogam para o alto. Com teto baixo não há nuvem, só os raios.
- Gaiola (C): o raio corre pelo chão e quatro tambores prendem o alvo por 3 s.
- Rufar (V): três batidas acendem três tambores e a quarta descarrega todos, 3 × 8 + 22. Não solta quem está preso.
- Bigorna do Céu (G): a final.

Skills da Geada (efeitos em `EfeitosGeada`; sem mira automática):

- Sopro Branco (Z): um corte de baixo para cima solta uma onda de cristais de 34 studs, 42.
- Lua Branca (X): crava a espada, o chão em volta vira gelo num círculo de 13 studs e quem está nele congela por 2,2 s, 26.
- Lótus (C): a geada corre até o alvo (34 studs) e uma flor de gelo se fecha nele por 3 s.
- Dragão de Neve (V): um floco se abre no ar e o dragão sai dele, atravessa o campo e leva o alvo para o céu, 54 no total. Só fere quem ele já alcançou.
- Asas do Inverno (G): a final. Se o gelo da abertura acertar, as asas se abrem, o dragão dá a volta no jogador e mergulha, e o alvo se parte dentro do cristal com o jogador de costas (80). Se errar, a recarga é de 5 s.

Combo: C, V, G. Um estilo com skills próprias tem `skills` em `Armas.ESCONDIDAS`; quem pergunta é `Armas.habilidades(arma, estilo)`.

Cajado e necromante têm mira automática: um losango marca o inimigo que será acertado, a até 48 studs e na frente do jogador (a menos de 14, vale até de costas). Orbes, Meteoro e Almas perseguem esse alvo. A escolha fica em `src/shared/r6/Mira.luau`, usada pelo servidor e pelo cliente.

Skills da lança (efeitos em `EfeitosFalcao`; sem mira automática, acertam em linha reta):

- Perfurar (Z): atravessa tudo em linha, 38.
- Hélice (X): uma coluna de vento e penas joga para cima quem estiver em volta, 30.
- Cravar (C): arremessa a lança na sombra do alvo (34 studs) e o prende por 3 s.
- Mil Agulhas (V): oito estocadas no ar, sem dano, que acertam todas juntas quando ele vira de costas, 44.
- Queda do Falcão (G): a final. Se o arremesso acertar, os dois sobem contra o sol, seis lanças de vento abrem como asas e ele mergulha com o alvo (80). Se errar, a recarga é de 5 s.

Skills do machado (efeitos em `EfeitosMontanha`; sem mira automática):

- Arranque (Z): arranca um bloco do chão e o atira a até 42 studs, 38. Acerta também quem está no ar.
- Terremoto (X): salta e racha o chão em volta, 40.
- Mordaça (C): uma rachadura corre 30 studs e duas lajes prendem as pernas do alvo por 3 s.
- Moinho (V): cinco giros, cada um mais rápido, 42 no total, sem soltar quem está preso. O alcance é curto: é preciso estar perto.
- Juízo da Montanha (G): a final. Se a rachadura acertar, duas mãos de pedra seguram o alvo, um pilar ergue o jogador e um único golpe parte a imagem ao meio (80). Se errar, a recarga é de 5 s.

Combos: C, V, G, ou X, Z.

Skills das adagas (efeitos em `EfeitosAdagas`; sem mira automática):

- Cruz Rubra (Z): um X cortante voa 22 studs e atravessa tudo, 36.
- Roda de Facas (X): dez facas giram em volta e jogam para cima quem estiver perto, 28.
- Alfinetar (C): facas (34 studs) e fios prendem o alvo por 3 s.
- Dança das Sombras (V): sete clones cruzam o alvo, 42 no total, sem soltar quem está preso.
- Sete Sombras (G): a final. Se a faca acertar, o jogador some, sete sombras cortam o alvo e as linhas ficam no ar; quando ele fecha as adagas, todas estouram (80). Se errar, a recarga é de 5 s.

Combo: C, V, G. A segunda adaga é a peça `Esquerda`, presa pelas juntas `PunhoE` e `BainhaE`; no gerador, use `duas = true` no modelo e `twin` nas animações.

Skills do cajado (efeitos em `EfeitosCeu`):

- Meteoro (Z): cai em cima do alvo da mira, 42.
- Órbita (X): três planetas giram em volta do mago e jogam para cima quem estiver perto, 32.
- Sem Peso (C): uma estrela (36 studs) prende o alvo numa bolha por 3 s, boiando.
- Constelação (V): seis estrelas cercam o alvo e seis linhas o cortam, 42 no total, sem soltar quem está preso.
- Fim do Céu (G): a final. Se a estrela da abertura acertar, o alvo cai para cima, os planetas se alinham e tudo é engolido num ponto (80). Se errar, a recarga é de 5 s.

Skills do Cajado Astral (efeitos em `EfeitosAstral`):

- Saturno (Z): o planeta rola 44 studs com os anéis em pé, como uma serra, e se parte no primeiro que encontra, 42.
- Supernova (X): a estrela puxa tudo, desaba e explode em volta do mago, 14 studs, 30, e joga para o alto.
- Buraco Negro (C): corre 36 studs e prende o alvo por 3 s, puxado pelas costas.
- Sagitário (V): um arco de estrelas solta três flechas e uma grande, 3 × 8 + 22. Não solta quem está preso.
- Fim do Céu (G): a mesma final do cajado.

Skills do Necromante Lanterna (efeitos em `EfeitosLanterna`):

- Invocar (Z): a tropa da Lanterna, descrita abaixo.
- Ciranda (X): seis fantasmas dançam em roda, cada vez mais rápido, e mergulham; o fogo sobe do chão, 14 studs, 3 × 6 + 12, e joga para o alto.
- Lampião (C): um fantasma corre 34 studs e uma lanterna gigante cai e tranca o alvo por 3 s.
- Mangual (V): a lanterna cresce na corrente, bate de um lado, do outro, de novo, e cai do alto, 3 × 8 + 22. Não solta quem está preso.
- Cortejo (G): a mesma final do necromante.

Skills do necromante:

- Invocar (Z): dois guerreiros e um arqueiro por 18 s.
- Invocar com o Lanterna: um Escudeiro (fica na frente, e você leva metade do dano), um Cão de ossos (morde e segura o alvo) e dois Explosivos (26 em área).
- Colosso (X): um esqueleto gigante por 16 s, com pancada em área de 24.
- Mãos da Cova (C): uma alma rasteja até o alvo da mira (34 studs) e mãos de osso o prendem por 3 s.
- Almas (V): cinco almas perseguem o alvo da mira, 46 no total; a última joga para cima, menos quem está preso.
- Cortejo (G): a final. Se a alma da abertura acertar, um caixão engole o alvo, seis esqueletos o carregam e o Colosso o crava no chão (80). Se errar, não há cena e a recarga é de 5 s. Os efeitos ficam em `EfeitosCova` e os planos de câmera em `Cena`.

Combo nas três: C, V, G. No necromante, o alvo continua preso durante as almas, e o Cortejo entra antes de ele se soltar.

Os esqueletos seguem o dono, atacam alvos a até 65 studs dele e se desfazem no fim do tempo ou quando ele morre. Invocar de novo troca os antigos. Eles não levam dano. A lógica fica em `Invocados` (servidor, ao lado de `Combate`) e as animações e efeitos em `InvocadosVisual`.

`src/shared/r6/Armas.luau` lista os golpes e as skills de cada arma. Para uma arma nova: modelo em `ModelosArmas` (e em `NOMES`), brilho em `STYLES` de `ArmasVisual`, animações no gerador, uma entrada em `Armas` (e em `ORDEM`), e os danos das skills em `Combate`. A peça principal de toda arma se chama `Espada` dentro do personagem, porque é esse nome que as animações movem.

## Visual das armas

| Arma | Modelo | Efeito na mão |
| --- | --- | --- |
| Espada | Lua Partida: lâmina larga com farpas e oito runas roxas, caveira na guarda e chifres em lua | runas que pulsam, faíscas roxas ao longo do fio |
| Sentença | espadão negro rachado de brasa: fio claro recortado, cruz vermelha no disco da guarda, garras de ferro e cabo longo | brasa nas rachaduras e brilho rubro; o último golpe do combo tira o dobro de quem está com menos de 30% da vida |
| Geada | katana de gelo: guarda em floco de neve, cristais na base da lâmina e uma corrente com lua e cristal no cabo | névoa fria e flocos que caem; os golpes soltam lascas de gelo |
| Lança | Asa de Falcão: ponta de cristal ciano, asas de marfim e um disco com espiral de vento | vento ciano na ponta |
| Machado | Meio-dia: disco de sol, lâmina em crescente com chamas de ouro, dois esporões e guarda de raios | brilho dourado e faíscas de sol |
| Cajado | Lua de Rubi: haste de laca vinho, lua dourada aberta e um orbe cor de vinho | gotas de rubi em órbita, luz vermelha |
| Cajado Astral | esfera de anéis dourados com uma estrela no meio, sobre uma lua azul | os anéis giram, poeira de estrela |
| Necromante | Fera da Cova: crânio de fera com crista de espinhos sobre raízes torcidas | olhos em chama verde, seiva de alma e névoa |
| Necromante Lanterna | gancho de ferro com uma lanterna de seis lados pendurada | a lanterna balança com o passo, alma acesa e névoa |
| Adagas | Garra de Brasa: lâmina recortada com fio de prata, guarda de bronze entalhada e chifre azul | brasa nas rachaduras, fumaça escura e faíscas laranja |

Em todas, o núcleo pulsa, um clarão acende ao sacar e um rastro aparece quando a lâmina corre. Nas lâminas a energia escorre do cabo para a ponta; nos cajados, duas fitas de luz giram em volta da cabeça (`ArmasVisual`). Guardada, a arma quase se apaga. Em `ModelosArmas`, a lâmina é desenhada por pontos (distância da mão, altura), e peça com dobradiça balança como pêndulo, e os nomes `Nucleo`, `Halo`, `Pedra`, `Mandibula` e `Alma` são os que os efeitos procuram.

## Visual dos esqueletos

| Esqueleto | Modelo |
| --- | --- |
| Guerreiro | elmo de ferro com máscara, cabelo ralo, mortalha rasgada, flechas nas costas e um facão maior que ele |
| Arqueiro | capuz fundo, manto em tiras e um arco feito de costelas |
| Escudeiro | couraça arrombada, um chifre quebrado e escudo oval de tábuas lascadas |
| Explosivo | a alma grita dentro das costelas inchadas |
| Cão | crânio de fera com presas, restos de pelo e uma flecha no lombo |
| Colosso | feito dos ossos e crânios dos outros |

Todos usam a mesma caveira brava (`Malhas.cranio`), ossos encardidos e luz verde pintada perto da alma (`cor` do desenho, em `Malhas`), olhos que deixam rastro e névoa nos pés (`InvocadosVisual`).

Ideias de visual para as armas e de novos esqueletos: [docs/estilos.md](docs/estilos.md).

## Próximos passos

1. Refazer o resto do visual por referência (lista em docs/CONTINUAR.md).
2. Esqueletos com vida, para o boneco poder atacá-los também.
3. Skills acertando outros jogadores, e não só alvos com a tag `Alvo`.
