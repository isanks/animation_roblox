# Fontes e referências

De onde veio a pesquisa de cada peça: modelo, pegada, golpes, efeitos e sons. **Toda peça nova ganha um bloco aqui, no mesmo commit dela.**

As fontes servem de estudo (como a arma é segurada, como o corpo se move, como o efeito nasce e some). Os modelos, as animações e os
efeitos do jogo são feitos do zero, por código: nada destes sites é copiado, porque o jogo é publicado. Os sons são gravações liberadas da
loja do Roblox.

## Onde procurar

| Lugar | Bom para | Observação |
|---|---|---|
| [Sketchfab](https://sketchfab.com) | modelos 3D que dá para girar, e personagens com andar e correr animados | mostra a licença de cada modelo |
| [ArtStation](https://www.artstation.com) | desenho de armas e armaduras em alta qualidade | algumas páginas pedem login |
| [CGTrader](https://www.cgtrader.com) | armas e armaduras vistas de vários lados | só olhar |
| [Pinterest](https://www.pinterest.com) | juntar muitas ideias de um tema | pede login; a busca de imagens do [DuckDuckGo](https://duckduckgo.com) mostra quase o mesmo |
| [80.lv](https://80.lv) e [Real Time VFX](https://realtimevfx.com) | como um efeito é montado, camada por camada | |
| [Fórum da Unreal](https://forums.unrealengine.com) | vídeos de efeitos por elemento (gelo, raiz, água) | |
| [AnimSchool](https://blog.animschool.edu) e [Animation Mentor](https://www.animationmentor.com/blog/) | poses e ritmo de animação | |
| [Muybridge, na National Gallery of Art](https://www.nga.gov/artworks/166508-plate-number-4-walking) | fotos em sequência de gente andando e correndo | fotos de estudo de 1887, algumas sem roupa |
| [Fórum de criadores do Roblox](https://devforum.roblox.com) | o que funciona no R6 | |
| [Loja do Roblox, áudio](https://create.roblox.com/store/audio) | sons | usar ProSoundEffects, APM e os gratuitos; nunca sons tirados de outros jogos |

## Movimento

### Andar e correr sem arma

- [O ciclo de caminhada](https://en.wikipedia.org/wiki/Walk_cycle) e [12 passos de uma caminhada](https://www.pluralsight.com/blog/tutorials/12-steps-walk-cycle-animation): pisar, afundar, cruzar, subir
- [As poses da corrida](https://blog.animschool.edu/2024/04/10/the-key-poses-of-a-run-cycle/): o ponto mais baixo é com um pé no chão; o mais alto, no ar. Os quadros são de Richard Williams
- [Corridas com dinâmica](https://www.animationmentor.com/blog/animating-dynamic-run-cycles/)
- [Corrida em velocidade máxima, Muybridge](https://www.nga.gov/artworks/181201-plate-number-63-running-full-speed) e [caminhada, Muybridge](https://www.nga.gov/artworks/166508-plate-number-4-walking)
- [Como as pessoas andam](https://pressbooks.calstate.edu/humanneuromechanics/?p=48) e [como correm](https://www.physio-pedia.com/Running_Biomechanics): andando, cada pé fica uns 60% do tempo no chão; correndo, menos da metade
- [Personagem low poly com andar e correr](https://sketchfab.com/3d-models/lowpoly-boy-base-character-rigged-animation-pack-23f0eab8c1084c64a06bec119a47207c)
- Buscas de imagens: [poses de caminhada](https://duckduckgo.com/?q=walk+cycle+chart+contact+down+passing+up+side+front+view+hips+shoulders+rotation&iax=images&ia=images), [poses de corrida](https://duckduckgo.com/?q=run+cycle+key+poses+side+view+contact+down+passing+up+character+animation+reference+chart&iax=images&ia=images)
- [Andar e correr em R6](https://devforum.roblox.com/t/r6-run-walk-animations/2484804) e [conselhos sobre uma corrida em R6](https://devforum.roblox.com/t/feedback-on-my-running-animation/315329)

O que foi aproveitado, com os números, está em [referencia-andar-correr.md](referencia-andar-correr.md).

### Dash

- [Dash sem o pé escorregar](https://www.youtube.com/shorts/fzAGCxGOFEg) e [efeito de dash](https://www.youtube.com/shorts/xMybWUghySg)

### Golpes de todas as armas

- [Guia de animação de armas brancas](https://mocaponline.com/blogs/mocap-news/sword-melee-animation-guide)
- [O que faz um golpe parecer pesado](https://exputer.com/features/what-makes-combat-hits-feel-heavy-action-games/)
- [Sons de armas em jogos](https://splice.com/blog/design-weapon-sound-video-games/)

## Música e som dos lugares

Tudo gratuito da loja do Roblox, de duas contas oficiais: APM Music (músicas) e Pro Sound Effects (sons). A lista que o jogo usa fica em
`Trilhas` (músicas, fundo, eco) e `Sons` (passos e sons ao longe).

- Como achar: [música da APM no Roblox](https://devforum.roblox.com/t/how-to-find-good-music-in-robloxs-audio-library-using-the-apm-music-website/2149632), [objetos de áudio](https://create.roblox.com/docs/audio/objects), [efeitos de áudio](https://create.roblox.com/docs/audio/effects)
- Superfície: [On the Wing](https://create.roblox.com/store/asset/1842316119), harpa e flauta; [The Mystic Oracle](https://create.roblox.com/store/asset/1837133051); [pássaros](https://create.roblox.com/store/asset/9112749254)
- Castelo dos Ocos: [Monuments From Another Time](https://create.roblox.com/store/asset/9038326521) e [She Was a Great Leader](https://create.roblox.com/store/asset/9038328601), corais; [ronco de corredor](https://create.roblox.com/store/asset/9112775414)
- Vila da Nevasca: [Mercury Lake 1](https://create.roblox.com/store/asset/9039650215) e [2](https://create.roblox.com/store/asset/9039650243), sinos e metal; o vento é o do `Clima`
- Rei Oco: Midnight Escape, [metais e tambores](https://create.roblox.com/store/asset/1841591320) e [coro](https://create.roblox.com/store/asset/1841594630), duas gravações da mesma música tocando juntas
- Skarn: Hell's Canyon, [só os tambores](https://create.roblox.com/store/asset/1837850904) e [inteira](https://create.roblox.com/store/asset/1837842549)
- Passos: pisadas [1](https://create.roblox.com/store/asset/9114523161), [2](https://create.roblox.com/store/asset/9114523345), [3](https://create.roblox.com/store/asset/9114523358), [4](https://create.roblox.com/store/asset/9114523629); neve [1](https://create.roblox.com/store/asset/9119316620), [2](https://create.roblox.com/store/asset/9119316609); [pedrinhas](https://create.roblox.com/store/asset/9118685591); [entulho](https://create.roblox.com/store/asset/9118586419); [armadura](https://create.roblox.com/store/asset/9113154271)
- Ao longe: gotas [1](https://create.roblox.com/store/asset/9126179289), [2](https://create.roblox.com/store/asset/9126178620), [3](https://create.roblox.com/store/asset/9126179016); [porta](https://create.roblox.com/store/asset/9120839599); [metal rangendo](https://create.roblox.com/store/asset/9116553316); [gelo estalando](https://create.roblox.com/store/asset/9120826020), que é madeira tocada devagar; lobos [1](https://create.roblox.com/store/asset/9120052385), [2](https://create.roblox.com/store/asset/9120052193)

## Armas

### Tridente Maré Alta

- Modelo: [1](https://www.artstation.com/artwork/Bk9Yq9), [2](https://www.artstation.com/artwork/JvObrn), [Poseidon](https://sketchfab.com/3d-models/poseidon-trident-mythic-ocean-weapon-d363c2d0d17f4e5583618af593694fc2), [Atlântida](https://www.cgtrader.com/3d-models/watercraft/other/legendary-trident-of-atlantis-3d-model-v03), [arma principal](https://www.cgtrader.com/3d-models/character/fantasy-character/trident-poseidon-primary-weapon)
- Buscas de imagens: [desenhos de tridente](https://duckduckgo.com/?q=trident+weapon+concept+art+ocean+fantasy+game+weapon+design&iax=images&ia=images), [gente segurando um](https://duckduckgo.com/?q=character+holding+trident+combat+pose+two+hands+concept+art&iax=images&ia=images), [golpes](https://duckduckgo.com/?q=trident+attack+animation+thrust+spin+poses+sheet&iax=images&ia=images)
- Pegada e golpes: [dangpa, o tridente coreano](https://en.wikipedia.org/wiki/Dangpa), [forma de dangpa](https://taekwondopreschool.com/muyesinbo_dangpa.html), [pose de ataque](https://posemy.art/demon-poses/dynamic-demon-attack-pose/1699/), [lança com uma mão](https://forums.funcom.com/t/one-handed-spear/78843), [tridente em jogo](https://github-wiki-see.page/m/UQdeco2800/2022-studio-2/wiki/Trident)

### Martelo Trovoada

- [Animações de martelo gigante](https://superhivemarket.com/products/giant-hammer-animations---motion-cast18-vol), [martelo no Monster Hunter Wilds](https://pcgamer.com/games/action/monster-hunter-wilds-hammer-builds), [martelos de raio](https://br.pinterest.com/search/pins/?q=lightning%20war%20hammer%20fantasy%20weapon%20design), [poses com martelo de duas mãos](https://duckduckgo.com/?q=two+handed+giant+war+hammer+character+pose+concept+art+thunder&iax=images&ia=images)
- Sons: [tímpano](https://create.roblox.com/store/asset/1842312794), [rufo de tímpanos](https://create.roblox.com/store/asset/1840207747)

### Foice Minguante

- [Postura da foice em Dark Souls 3](https://darksouls3.wiki.fextralife.com/Elfriede's+Stance), [foice de guerra](https://en.wikipedia.org/wiki/War_scythe), [tamanho de uma foice de batalha](https://cyberpost.co/how-big-is-a-scythe-weapon/), [foices no Warframe](https://forums.warframe.com/topic/948883-scythes-feedback-on-the-dev-stream-changes)
- Buscas de imagens: [foices gigantes na mão](https://duckduckgo.com/?q=giant+fantasy+scythe+weapon+concept+art+anime+character+holding&iax=images&ia=images), [folhas de desenho](https://duckduckgo.com/?q=scythe+weapon+design+sheet+full+length+giant+blade+game+art&iax=images&ia=images), [corte em lua](https://duckduckgo.com/?q=stylized+slash+vfx+crescent+scythe+purple+game+effect+breakdown&iax=images&ia=images)
- Som: [lâmina grande](https://create.roblox.com/store/asset/9119076604)

### Tesoura Átropos

- [Como a Gwen foi criada](https://www.leagueoflegends.com/en-us/news/dev/champion-insights-gwen/) e [habilidades dela](https://euw.leagueoflegends.com/en-gb/event/gwen-abilities-rundown/)
- Sons: [tesourão](https://create.roblox.com/store/asset/9125934168), [tesoura de poda](https://create.roblox.com/store/asset/9114794521), [fio no fio](https://create.roblox.com/store/asset/9125901929)

### Espadão Sentença

- [Wolf's Gravestone](https://genshin-impact.fandom.com/wiki/Wolf%27s_Gravestone) e [sobre a arma](https://www.sportskeeda.com/esports/wolfs-gravestone-genshin-impact)

### Geada, a espada de gelo

- [Hyorinmaru](https://fandomwire.com/bleach-thousand-year-blood-war-the-calamity-toshiro-hitsugaya-complete-bankai-explained/)
- Gelo: [espinhos](https://80.lv/articles/ice-spikes-vfx-production-tips-and-tricks), [rachaduras](https://80.lv/articles/check-out-this-simple-trick-for-deep-ice-cracks-in-3d), [feitiço de inverno](https://forums.unrealengine.com/t/odd-jelly-games-winter-light-frost-spell-vfx/2875294.md), [habilidade de geada](https://www.ui-skills.com/skills/mengto/ice-frost-skill-vfx), [pacote de efeitos](https://www.fab.com/listings/4e5b6aea-948d-4f7e-ba14-99c43204f3f3)

### Fogaréu, o espadão de brasa

- Buscas de imagens: [espadões de lava](https://duckduckgo.com/?q=molten+lava+greatsword+fantasy+weapon+concept+art+broken+blade+ember&iax=images&ia=images), [como se carrega um espadão](https://duckduckgo.com/?q=character+carrying+greatsword+on+shoulder+pose+reference+fantasy+concept+art&iax=images&ia=images), [cortes de fogo](https://duckduckgo.com/?q=anime+fire+sword+slash+vfx+flame+arc+stylized+game+effect&iax=images&ia=images)
- Modelo: [Inferno Rift](https://forums.unrealengine.com/t/mmyc-inferno-rift-greatsword/2703622), [Emberrune](https://forums.unrealengine.com/t/dark-flame-emberrune-skull-greatsword/2841776), [Fire Great Sword](https://www.cgtrader.com/3d-models/military/melee/fire-great-sword)
- Mais modelos, vistos antes de desenhar (crosta que se solta, veios de lava, guarda em garras, corrente no pomo): [Emberfang](https://forums.unrealengine.com/t/lbig-dz17-emberfang-infernal-greatblade-game-ready-fantasy-fire-sword/2845954), [Vhalzareth](https://forums.unrealengine.com/t/spideyfr-vhalzareth-the-emberbound-greatsword/2846749), [Fab](https://www.fab.com/listings/a14d45e6-cf94-413b-9048-a37c13e8f0e1), [Magma Blade](https://www.cgtrader.com/3d-models/military/melee/phoenix-rising-magma-blade), [Lava Demon Sword](https://www.cgtrader.com/3d-models/military/melee/lava-demon-sword-3d-model-dark-fantasy-weapon), [Infernal Great Sword](https://www.cgtrader.com/3d-models/military/other/infernal-great-sword)
- Golpes de espadão pesado (peso que puxa o corpo, encontrão de ombro, golpe carregado): [GamesRadar](https://www.gamesradar.com/games/monster-hunter/monster-hunter-wilds-great-sword), [Kiranico](https://mhworld.kiranico.com/guide/great-sword), [PC Gamer](https://www.pcgamer.com/uk/monster-hunters-greatsword-has-the-best-videogame-animation-since-chris-redfield-punched-a-boulder), [fórum da Fatshark](https://forums.fatsharkgames.com/t/making-the-greatsword-great-animated-moveset-concept/48388), [Mobalytics](https://mobalytics.gg/mhw/great-sword-guide)
- Pegada e golpes: [montante](https://wikipedia.com/wiki/Montante), [como usar uma zweihander](https://www.historicaleuropeanmartialarts.com/?p=15797), [meia-espada](https://www.wikipedia.org/wiki/Halfsword)
- Fogo: [Fire Magic VFX](https://forums.unrealengine.com/t/mythforge-games-fire-magic-vfx/2855802.md), [Ignis Flare](https://sprwtv.artstation.com/projects/L4Bv85), [rastro e impacto](https://80.lv/articles/trail-impact-vfx-production)
- Sons (Pro Sound Effects): [fósforos]($loja/9120930385), estouros de fogo [1]($loja/9114432334), [2]($loja/9114429845), [3]($loja/9114429292), [bola de fogo passando]($loja/9114428740), [fogo no vento]($loja/9112906396), [machadada surda]($loja/9113225734), [algemas]($loja/9116460378)
- O modelo, o pavio que corre, a fogueira de toras, o cesto de ferro e a final que parte o círculo são nossos (`Fogareu`, `EfeitosFogareu`, `EfeitosDia`).

### Armas de anime pesquisadas para as portas secretas

- [Nuvem Divertida](https://sportskeeda.com/anime/jujutsu-kaisen-what-playful-cloud-the-famous-cursed-tool-explained), [arma do Gyomei](https://www.koimoi.com/television/demon-slayer-everything-to-know-about-gyomei-himejimas-stone-breathing-style-his-unique-nichirin-sword/)

## Armaduras

### Tempestade

- Armadura de penas: [Phoenix Queen](https://www.cgtrader.com/3d-models/character/woman/phoenix-queen-base-mesh-winged-solar-guardian-female-knight), [ombreiras de corvo](https://www.cgtrader.com/3d-print-models/fashion/other/raven-pauldrons-feathered-fantasy-shoulder-armor), [Feathered Embrace](https://cgtrader.com/3d-models/character/clothing/feathered-embrace-armor)
- Cavaleiro de tempestade: [Storm Knight](https://www.myminifactory.com/object/3d-print-spear-shield-storm-knight-thunder-spearhead-a-all-variants-806148)
- O que ficou da pesquisa: armadura escura com filete dourado, penas em camadas como escamas, elmo com asas e um halo de raios.
- Sons: [voo elétrico](https://create.roblox.com/store/asset/9125548297); o grito e as asas vêm das mesmas gravações da [fênix](#voo-da-fênix-espadão-sentença)

### Espinheiro

- Armadura: [Lady of Thorns](https://gamesartist.co.uk/lady-of-thorns), [Forest Guardian](https://www.cgtrader.com/3d-models/various/various-models/forest-guardian-suit-1), [ArtStation](https://www.artstation.com/a/54928338), [Sylloren](https://www.worldanvil.com/w/tanaria-alikzanderwulfe/a/sylloren-species), [Patreon](https://www.patreon.com/posts/47085254)
- Buscas de imagens: [armaduras de casca e raiz](https://duckduckgo.com/?q=wooden+bark+armor+knight+roots+thorns+flowers+concept+art&iax=images&ia=images), [elmos com galhada](https://duckduckgo.com/?q=treant+knight+helmet+antlers+branches+moss+fantasy+armor+helm&iax=images&ia=images), [raízes que prendem](https://duckduckgo.com/?q=entangling+roots+spell+vfx+game+thorns+ground+stylized&iax=images&ia=images)
- Raízes: [efeito de raiz](https://realtimevfx.com/t/harry-halis-alisavakis-sketch-25-root/9683), [Wild Roots](https://forums.unrealengine.com/t/ugurvfx-wild-roots-spell-vfx/2442445), [magia de natureza](https://forums.unrealengine.com/t/mythforge-games-nature-magic-vfx/2855801), [feitiço de druida](https://forums.unrealengine.com/t/odd-jelly-games-natures-light-druid-spell-vfx/2875262.md), [Hampus Helin](https://hampushelin.artstation.com/projects/a0BK92)
- Sons: [madeira lascando](https://create.roblox.com/store/asset/9120963881), [aperto](https://create.roblox.com/store/asset/9125407239), [rangido](https://create.roblox.com/store/asset/9126282474), [folhagem](https://create.roblox.com/store/asset/9114576220), [folhas](https://create.roblox.com/store/asset/9114518577)

### Maré Funda

- Armadura: [busca de imagens](https://duckduckgo.com/?q=deep+sea+knight+armor+concept+art+shell+pauldron+scales&iax=images&ia=images), [Abyssal Pelagic Armor](https://ericscottpfeiffer.com), [Alex Labella](https://alexlabella.artstation.com/projects/NG0rXd), [Jarold Sng](https://jaroldsng.artstation.com/projects/0va88), [Fab](https://www.fab.com/listings/758cab8f-df84-4ccb-a4eb-211879757c0a)
- Mais buscas: [armaduras do fundo do mar](https://duckduckgo.com/?q=abyssal+ocean+armor+set+game+helmet+fin+crest+nautilus&iax=images&ia=images), [ondas](https://duckduckgo.com/?q=stylized+water+wave+vfx+game+texture+foam+anime+tsunami+skill&iax=images&ia=images)
- Água: [desenhar água estilizada](https://www.vfxapprentice.com/blog/how-to-draw-stylized-water), [água em camadas](https://80.lv/articles/making-layered-water-vfx-inspired-by-avatar-the-last-airbender), [água estilizada](https://80.lv/articles/how-to-build-stylized-water-shader-design-implementation-for-nimue), [ondas do mar](https://bitreal.github.io/Technical-Art-Blog/2026/03/04/ocean_waves_shader.html)
- Sons de água: [1](https://create.roblox.com/store/asset/9120610532), [2](https://create.roblox.com/store/asset/9120617236), [3](https://create.roblox.com/store/asset/9119476512), [4](https://create.roblox.com/store/asset/9119481909)

### Forja Viva

- [Cavaleiro de brasa](https://creativepool.com/asheesbasnet/projects/crimson-ember-knight-dark-fantasy-character)
- Explosão: [lava que racha o chão](https://realtimevfx.com/t/groundbreaking-lava-attack-vfx-breakdown/17186), [crítica de uma explosão](https://realtimevfx.com/t/looking-for-feedback-on-explosion-vfx/29528), [explosão estilizada](https://80.lv/articles/creating-league-of-legends-inspired-explosion-vfx-with-ue5), [explosões em jogos](https://www.pcgamer.com/uk/how-great-game-explosions-are-made/)

## Efeitos e finais refeitos

### Aura das armas e armaduras lendárias

- Como uma aura é montada (círculo no chão, forma em volta do corpo, partículas): [radiância do Guan Yu](https://hellhades.com/godforge/news/godforge-how-guan-yus-radiance-vfx-was-brought-to-life/), auras de anime [1](https://forums.unrealengine.com/t/released-anime-aura-vfx/733724.md), [2](https://forums.unrealengine.com/t/anime-style-auras/2679755), [VSQUAD](https://vsquadstudio.artstation.com/projects/a0e6QL), [World of Warcraft, 80.lv](https://80.lv/articles/world-of-warcraft-vfx-overview-from-luis-aguas/), [efeito sagrado, 80.lv](https://80.lv/articles/a-detailed-tutorial-on-how-to-create-enhanced-holy-vfx-effect-in-ue5)
- Misturar malha e imagem, e manter a pessoa legível no meio do efeito: [Blightbound](https://www.gamedeveloper.com/art/vfx-breakdown-combining-2d-and-3d-in-blightbound), [guia do League of Legends](https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf), [lança azul, Real Time VFX](https://realtimevfx.com/t/vfx-blue-fire-burst-with-spear/24180)
- As formas, as cores e o encontro da arma com a armadura são nossos (`Aura`, `FormasAura`).

### Pedras e crateras (no lugar dos blocos quadrados)

- Crateras e destroços: [Rock Module](https://devforum.roblox.com/t/rock-module-v10-craters-explosions-and-more-effects/3041562), [Bezier Debris](https://devforum.roblox.com/t/bezier-debris-10/4755754), [como fazer a cratera de pedras](https://devforum.roblox.com/t/how-do-i-create-this-craterrock-effect/2796810)
- Forma das pedras: [busca de imagens](https://www.bing.com/images/search?q=stylized+low+poly+rocks+artstation), entre elas "Stylized Low Poly Rocks 01", no ArtStation

### Fim do Céu (cajado)

- [Ataque em área de um chefe, quadro a quadro](https://zenn.dev/kurie/articles/62049e2d3808b4). Não achei uma quebra de ataque com planetas: a ordem, os planos e as batidas são nossos.

### Voo da Fênix (espadão Sentença)

- O golpe refeito em 02/01/2027 (espada para trás, giro largo que solta a ave para a frente): [Dawn, Fextralife](https://genshinimpact.wiki.fextralife.com/Dawn), [Gamer Guides](https://gamerguides.com/genshin-impact/guide/characters/pyro/diluc), [PC Gamer](https://www.pcgamer.com/how-to-get-genshin-impact-diluc-build), [guia rápido do KQM](https://keqingmains.com/q/diluc-quickguide/), [busca de imagens](https://duckduckgo.com/?q=diluc+burst+phoenix+fire+bird+wings+genshin&iax=images&ia=images)
- Modelagem da ave (penas em camadas, crista, cauda longa): [Embercrest Phoenix](https://www.cgtrader.com/3d-models/character/fantasy-character/embercrest-phoenix), [estátua estilizada](https://www.cgtrader.com/3d-models/animals/other/stylized-phoenix-statue-3d-model), [Phoenix Bird](https://www.turbosquid.com/3d-models/phoenix-bird-model-2411616), [fênix em Maya e Substance, 80.lv](https://80.lv/articles/harry-potter-inspired-phoenix-model-made-with-maya-substance-3d-painter), [busca de imagens](https://duckduckgo.com/?q=stylized+phoenix+fire+bird+3d+model+wings+spread+game&iax=images&ia=images)
- Sons (Pro Sound Effects): ave pré-histórica [1](https://create.roblox.com/store/asset/9117890479), [2](https://create.roblox.com/store/asset/9117889959), [3](https://create.roblox.com/store/asset/9117890142), [4](https://create.roblox.com/store/asset/9117890291); [pano enorme se abrindo](https://create.roblox.com/store/asset/9117234408), para as asas; [lava roncando](https://create.roblox.com/store/asset/9112823552)
- Fênix do Diluc: [KQM](https://keqingmains.com/diluc/), [biblioteca do KQM](https://library.keqingmains.com/characters/pyro/diluc), [Icy Veins](https://www.icy-veins.com/genshin-impact/diluc-profile-talents-constellations)
- O caminho dela, a pose empinada, o desenho da ave (`AveFenix`) e os planos de câmera (`EfeitosFenix`) são nossos; as malhas e texturas são feitas em `Energia`.

### Veredito, Tribunal, Cárcere e Pena Tripla (espadão Sentença)

- Três cortes seguidos que crescem, do Diluc: [biblioteca do KQM](https://library.keqingmains.com/characters/pyro/diluc), [Icy Veins](https://www.icy-veins.com/genshin-impact/diluc-guide-best-builds)
- Espada cravada que chama outras em volta, e o golpe de julgamento: [Executor's Sword](https://invenglobal.com/lostark/skill/3616001/executors-sword), [Execution of Justice](https://www.invenglobal.com/lostark/skill/3618001/execution-of-justice) e [Judgment](https://labs.invenglobal.com/lostark/skill/2306001/judgment), do Lost Ark
- Espada que cai do céu e camadas de fogo: [efeito sagrado, 80.lv](https://80.lv/articles/a-detailed-tutorial-on-how-to-create-enhanced-holy-vfx-effect-in-ue5), [CrocoWarrior, 80.lv](https://80.lv/articles/004adk-crocowarrior-vfx-breakdown), [combo inspirado em Elden Ring, 80.lv](https://80.lv/articles/vfx-artist-reveals-an-elden-ring-inspired-combo-attack-created-in-ue5/)
- A fenda em linha, a estrela de sete pontas no chão, a grade de lâminas cruzadas e as poses são nossas (`EfeitosSentenca`); os espadões que caem são o nosso próprio modelo, maior.

### Fundo do Mar e Tubarão (tridente Maré Alta)

- Bolha de água que ergue e prende o alvo: Nami, [Aqua Prison](https://wiki.leagueoflegends.com/en-us/Template:Data_Nami/Aqua_Prison) ([descrição](https://www.mobafire.com/league-of-legends/ability/aqua-prison-551))
- Tridente que chama um tubarão: [Fizz](https://wiki.leagueoflegends.com/en-us/Fizz/LoL) ([guia da Red Bull](https://www.redbull.com/us-en/how-to-play-fizz))
- O bote do tubarão-branco, que vem de baixo e sai inteiro da água: [Smithsonian Ocean](https://ocean.si.edu/ocean-life/sharks-rays/breaching-great-white-shark-hunt) e [Reed College](https://www.reed.edu/biology/professors/srenn/pages/teaching/web_2006/Great_White_Sharks_PG_RB/mechanism.html)
- Água em esfera e em fita: [escudo de água](https://80.lv/articles/cool-water-shield-vfx-made-with-godot-engine), [dobra de água](https://80.lv/articles/tutorial-avatar-style-water-bending-effect-in-unity) e [orbe que pinga](https://80.lv/articles/realistic-dripping-water-orb-in-unreal-engine-5), 80 Level
- O tubarão (corpo, mandíbula que abre, dentes e barbatanas), as três barbatanas que cortam e a esfera são nossos (`EfeitosTubarao`).

### Saturno, Supernova, Buraco Negro e Sagitário (cajado Astral)

- Mago que atira corpos celestes e puxa tudo para um ponto: [Aurelion Sol](https://wiki.leagueoflegends.com/en-us/Aurelion_Sol) ([as habilidades](https://www.leagueoflegends.com/en-pl/event/aurelion-sol-abilities-rundown/))
- A forma do buraco negro (a sombra, o disco fino e quente, a luz que se dobra em volta): [NASA SVS 14619](https://svs.gsfc.nasa.gov/14619) e [NASA SVS 13326](https://svs.gsfc.nasa.gov/cgi-bin/details.cgi?aid=13326)
- O mesmo em jogo: [simulação em Niagara, 80 Level](https://80.lv/articles/a-stunning-black-hole-simulation-made-in-unreal-engine-niagara)
- O planeta que rola como serra, a estrela que desaba e explode, o arco feito de constelação e o signo aceso no alvo são nossos (`EfeitosAstral`).

### Ciranda, Lampião e Mangual (Necromante Lanterna)

- Lanterna que guarda almas, e a alma que atravessa a linha para agarrar: [Thresh](https://wiki.leagueoflegends.com/Thresh)
- Lanterna na mão de quem chama os mortos: [Soulbound lantern, RuneScape](https://runescape.wiki/w/Soulbound_lantern_(Soul))
- Fogo-fátuo e caveira acesa em verde: [pacote de magia da morte da Mythforge](https://forums.unrealengine.com/t/mythforge-games-death-unholy-black-magic-vfx/2855807.md)
- Os fantasmas em roda, a lanterna gigante que tranca o alvo e a lanterna girada na corrente são nossos (`EfeitosLanterna`); a lanterna grande é a do próprio modelo da arma.

### Ribombo, Para-raios, Gaiola e Rufar (martelo Trovoada)

- Área de raios em volta de quem ergue o martelo, e o salto que termina esmagando o chão: Thor em [Marvel Rivals, Liquipedia](https://liquipedia.net/marvelrivals/Thor) e [Dexerto](https://dexerto.com/gaming/marvel-rivals-thor-guide-2841715)
- Martelada que cai do alto com o lugar marcado no chão antes: luta do Thor em God of War Ragnarök, [Gamer Guides](https://gamerguides.com/god-of-war-ragnarok/guide/bosses/strategies/thor-boss-fight)
- O tambor gigante, a onda de som que corre, a gaiola de quatro tambores e o arco que descarrega junto são nossos (`EfeitosTambor`), com o mesmo tambor e o mesmo raio do poder da arma.

### Crescente, Lua Nova, Luar e Quatro Fases (foice Minguante)

- Foice que gira inteira e empurra quem está em volta: [Scythe Spin, Guild Wars 2](https://wiki.guildwars2.com/wiki/Scythe_Spin)
- Ceifas largas que terminam num golpe de força: Souleater, [Lost Ark](https://www.playlostark.com/pt-br/news/articles/souleater-academy)
- Como um corte nasce, cresce e se desfaz: [combo inspirado em Elden Ring, 80 Level](https://80.lv/articles/vfx-artist-reveals-an-elden-ring-inspired-combo-attack-created-in-ue5/)
- A foice que volta trazendo o alvo, a noite no chão com as quatro fases e a lua que prende num feixe são nossas (`EfeitosLua`).

### Linha de Corte, Ponto Cruz, Casulo e Retalhos (tesoura Átropos)

- Tesouradas em leque que terminam numa mais forte, e agulhas com linha: habilidades da Gwen, [Dot Esports](https://dotesports.com/?p=377816) e [Mobalytics](https://mobalytics.gg/blog/lol-how-to-play-gwen/)
- Lâmina de tesoura que se alonga para o golpe grande: [Scissor Blades](https://kill-la-kill.fandom.com/wiki/Scissor_Blades)
- O pontilhado no chão, a teia que puxa, o casulo esticado por quatro agulhas e os retalhos são nossos (`EfeitosCostura`); a tesoura gigante é o nosso próprio modelo, maior.

### Juízo da Montanha com o sol (machado)

- Sol do Escanor: [Cruel Sun](https://7dsgc.fandom.com/wiki/Blue_%22The_One%22_Escanor?oldid=7419), [Sunshine](https://all-worlds-alliance.fandom.com/wiki/Sunshine_(Seven_Deadly_Sins)?oldid=6143)
- Das referências vieram a bola laranja manchada, a borda clara e o gesto de erguê-la com uma mão só. O pilar, as mãos de pedra, o salto e o corte que a parte ao meio são nossos (`EfeitosSol`, `EfeitosMontanha`).

- Caminhada pesada em cima da pedra, refeita em 02/01/2027 (o corpo cai em cada pisada e demora a subir, o peso fica para trás): [Animation Apprentice](https://animationapprentice.blogspot.com/2023/06/animate-basic-walk-with-heavy.html), [Pluralsight](https://www.pluralsight.com/blog/tutorials/12-steps-walk-cycle-animation), [Universidade de Washington](https://courses.cs.washington.edu/courses/cse459/18au/assignments/assignment_5/index.html), [Cursa](https://cursa.app/en/page/character-animation-starter-kit-adding-weight-and-personality-to-walks), [Adobe](https://www.adobe.com/uk/creativecloud/animation/discover/animation-walk-cycle.html)
- Sons (Pro Sound Effects): [ferro arrastado no concreto](https://create.roblox.com/store/asset/9116816796), [tanque de metal raspando](https://create.roblox.com/store/asset/9116892875), [lava roncando](https://create.roblox.com/store/asset/9112823552), para o sol

### Fogo com volume (todo o jogo)

- Labareda como modelo 3D que se torce, com cor em faixas: [Godot, 80.lv](https://80.lv/articles/learn-how-to-create-stylized-fire-shader-in-godot), [fogo todo por código, 80.lv](https://80.lv/articles/check-out-this-fully-procedural-stylized-fire-vfx-made-with-shaders), [Sam Hedges](https://sam-hedges.github.io/1-stylized-fire), [Duck in Town](https://papaya-games.itch.io/duck-in-town/devlog/95149/how-to-make-an-stylized-fire-shader), [tutorial do fórum do Roblox](https://devforum.roblox.com/t/vfx-tutorial-roblox/872437), [busca de imagens](https://duckduckgo.com/?q=stylized+3d+flame+mesh+game+vfx+fire+low+poly+swirl&iax=images&ia=images)
- Como fazer no Roblox: [SurfaceAppearance](https://create.roblox.com/docs/reference/engine/classes/SurfaceAppearance), [AssetService](https://create.roblox.com/docs/reference/engine/classes/AssetService)
- As malhas e as paletas são nossas (`Energia`, `Fogo`). **Fogo novo usa `VFX.Fogo`, nunca imagem virada para a câmera.**

### Sete Sombras e Dança das Sombras (adagas)

- Corpo que vira fumaça e se desfaz: [fumaça de sombra, Morphic](https://morphic.com/de/resources/vfx/shadow-smoke-effect), [dissolver, Game Developer](https://gamedeveloper.com/programming/the-great-disappearing-act-creating-dissolve-vfx-with-unity-surface-shaders), [fumaça que vira personagem, fórum da Unreal](https://forums.unrealengine.com/t/black-smoke-become-character/67990)
- Forma lida de longe, com poucas cores: [guia de efeitos do League of Legends](https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf), [conversa no Real Time VFX](https://realtimevfx.com/t/shannon-mcsheehan-lol-fx-knowledge-share/1133/72)
- O capuz, o manto rasgado e o fogo negro são nossos (`CorpoSombra`, `EfeitosAdagas`).

## Inimigos e chefes

- Mobs de gelo: [Ice Golem](https://terraria.wiki.gg/wiki/Ice_Golems), [Yeti](https://tds.fandom.com/wiki/Yeti), [Yuki-onna](https://www.dndbeyond.com/monsters/858200-yuki-onna), [Frozum](https://www.kidicaruswiki.org/wiki/Frozum), [busca de imagens](https://www.bing.com/images/search?q=ice+knight+golem+frost+wraith+enemy+concept+art+stylized+game)
- Rei Oco: [Igris](https://www.bing.com/images/search?q=igris+blood+red+commander+solo+leveling+armor+full+body)
- Skarn: [wendigo de gelo](https://www.bing.com/images/search?q=wendigo+ice+boss+concept+art+antlers+skull+fur+full+body), [dragão menor de gelo](https://gamedev.net/blogs/entry/2267886-fragments-moonrise-22-the-lesser-dragon-of-frost)
- Lutas de chefe: [Evil Wizard](https://unity.com/blog/games/how-rubber-duck-games-developed-evil-wizard-boss-fight), [Endgame & QoL](https://endgame-and-qol.gitbook.io/endgame-and-qol-wiki/bosses)

## O que falta registrar

As primeiras peças (Espada, Lança, Machado, Adagas, Cajado, Necromante, armadura Véspera e os esqueletos) foram feitas antes deste
documento, e não achei as fontes delas nas conversas guardadas. Anotar aqui quando forem refeitas.
