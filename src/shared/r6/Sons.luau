--!strict
-- Sons do combate: Sons.tocar("acerto", parte ou posicao). So no cliente.
-- Destino: ReplicatedStorage. Os numericos sao gratuitos da Creator Store (Pro Sound Effects e Daily Sounds);
-- os rbxasset:// ja vem com o Roblox.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

-- Os tempos de inicio e os volumes foram medidos com um AudioAnalyzer: o pico cai junto do golpe.

-- outros = variacoes { id, inicio, quantas vezes o volume }: cada toque sorteia uma; inicio = pula o silencio do arquivo; tom = velocidade sorteada entre os dois; some = { quando comeca a sumir, em quanto tempo }; atraso = segundos ate tocar
type Som = { id: string, volume: number, inicio: number?, tom: { number }, some: { number }?, atraso: number?, outros: { { any } }? }
local SWISH = "rbxasset://sounds/swordslash.wav"
local LUNGE = "rbxasset://sounds/swordlunge.wav"
local METAL = "rbxasset://sounds/unsheath.wav"
local BOOM = "rbxasset://sounds/collide.wav"
local ROCKET = "rbxasset://sounds/Rocket shot.wav"
local THWACK = "rbxassetid://9119329569"
local THUD = "rbxassetid://9113480915"
local ZIP = "rbxassetid://9120992187"
local ZIP_SHORT = "rbxassetid://9120994637"
local CHARGE = "rbxassetid://75223250925800"
-- eletricidade, trovao, estrondo e pedras; o comentario diz onde fica o pico de cada arquivo
local ZAP, ZAP_DRY = "rbxassetid://9116279560", "rbxassetid://9116279339" -- descarga curta: 0.3 s / logo no inicio
local ARC, ARC_SHORT = "rbxassetid://9114237736", "rbxassetid://9114237705" -- arco eletrico: 0.4 s em diante / 0.8 s
local THUNDER = "rbxassetid://9120032392" -- trovao longo e baixo
local DEEP, DEEP_LONG = "rbxassetid://9125484700", "rbxassetid://9125484367" -- estrondo grave: no inicio
local SUCK, SUCK_BIG = "rbxassetid://9113083076", "rbxassetid://9113082007" -- vento que cresce: pico em 1.45 s / 2.2 s
local ROCKS, RUBBLE = "rbxassetid://9118585250", "rbxassetid://9118690959" -- pedra rachando: no inicio / caindo: 0.1 e 0.9 s
local CHAIN, CHAIN_HIT = "rbxassetid://9113760351", "rbxassetid://9113764228" -- corrente: 0.1 s / corrente batendo em metal: no inicio
local SHACKLE, WINCH = "rbxassetid://9116460113", "rbxassetid://9113766302" -- algema: 0.1 s / corrente sendo puxada: 0 a 0.6 s
local SHEATH = "rbxassetid://9119747270" -- espada na bainha: 0.15 a 0.6 s

-- laminas no ar
local BLADE = "rbxassetid://9119749145" -- corte limpo de espada: no inicio
local AIRCUT = "rbxassetid://9126013644" -- lamina rapida, mais grave: 0.1 s
local WHIP, WHIPS = "rbxassetid://9119751604", { { "rbxassetid://9119750538", 0.08 }, { "rbxassetid://9119751891", 0.12 } } -- lamina flexivel, longa
local FLICK, FLICKS = "rbxassetid://9119738811", { { "rbxassetid://9119738017", 0 } } -- faca: seco e curto
local SHING, ZING = "rbxassetid://9119076600", "rbxassetid://9113450910" -- aco que canta: 0.1 s / fio raspando em fio: 0.1 s
local GUST, GUST_LOW = "rbxassetid://9113080188", "rbxassetid://9113080102" -- massa de ar que passa: pico em 0.75 s / 0.6 s
local RINGING = "rbxassetid://9119076604" -- lamina grande que canta, mais grave que SHING: 0.2 a 0.3 s
-- tesouras: tesourao de metal (estalo em 0.04 s), tesoura de poda (a batida, em 0.11 s), tesoura pequena (0.1 a 0.28 s) e fio no fio (0.5 a 0.65 s)
local SNIP, SNIPS = "rbxassetid://9125934168", { { "rbxassetid://9125934073", 0 }, { "rbxassetid://9125933861", 0.02 } }
local CLACK, CLACKS = "rbxassetid://9114794521", { { "rbxassetid://9114794685", 0.08 } }
local QUICK, QUICKS = "rbxassetid://9118818192", { { "rbxassetid://9118816543", 0.08 } }
local RASP, HEDGE = "rbxassetid://9125901929", "rbxassetid://9116222675"
-- acertos
local FLESH, FLESHES = "rbxassetid://9114485291", { { "rbxassetid://9114483898", 0.08 }, { "rbxassetid://9114483899", 0.28 } } -- corte na carne
local STAB, STABS = "rbxassetid://9116197520", { { "rbxassetid://9116197517", 0 }, { "rbxassetid://9116197790", 0 } } -- facada
local BONE, BONES = "rbxassetid://9113509723", { { "rbxassetid://9113510005", 0 }, { "rbxassetid://9113510041", 0 } } -- corpo batendo
local PUNCH, PUNCHES = "rbxassetid://9117973375", { { "rbxassetid://9117973532", 0.17 }, { "rbxassetid://9117973177", 0.17 } }
local CRACK, CRACKS = "rbxassetid://9113542363", "rbxassetid://9119560180" -- um osso / muitos ossos
local SUB = "rbxassetid://9126009571" -- soco grave no peito, 0.4 s
local STEEL = "rbxassetid://9119746592" -- espada em aco: 0.2 s
local AXE, AXES = "rbxassetid://9113225476", { { "rbxassetid://9113225486", 0 } } -- machado na pedra
local BLAST, ROCK = "rbxassetid://9114362396", "rbxassetid://9118613208" -- explosao / rocha
-- martelo: timpano de orquestra (uma batida em 0.1 s), rufo de timpanos que cresce ate o pico em 3.8 s, marreta em viga de aco e tambor de metal oco (no inicio)
local TIMPANI, ROLL = "rbxassetid://1842312794", "rbxassetid://1840207747"
local SLEDGE, SLEDGES = "rbxassetid://9125672731", { { "rbxassetid://9125672562", 0 }, { "rbxassetid://9125672551", 0 } }
local BARREL = "rbxassetid://9116502193"
-- magia, fogo e almas
local POOF, POOF_DRY = "rbxassetid://9125640290", "rbxassetid://9125639986" -- sopro magico / seco
local DUST, TWIRL = "rbxassetid://9114369623", "rbxassetid://9125644775" -- poeira de estrela / sininhos girando
local GLOW, SEAR = "rbxassetid://9116394876", "rbxassetid://9126218691" -- brilho macio / luz que queima
local BEAM = "rbxassetid://9116226996" -- teletransporte: 0.3 a 1.2 s
local FLAME, COMET = "rbxassetid://9114447022", "rbxassetid://9125445726" -- labareda: 0.5 s / cometa: 0.8 s
local WHISPER, WHISPERS = "rbxassetid://9114228524", { { "rbxassetid://9126213993", 0.18 }, { "rbxassetid://9126214321", 0.38 }, { "rbxassetid://9126213992", 0.38 } } -- sussurros de demonio
local WAIL, BELL = "rbxassetid://9113124233", "rbxassetid://9113803661" -- lamento: 0.3 s em diante / sino de igreja: 0.1 s
local ROAR, GROWL = "rbxassetid://9113985604", "rbxassetid://9114624345" -- rugido longo / rosnado
local SCREECH, WINGS = "rbxassetid://9125474505", "rbxassetid://9120772394" -- grito de ave / asas grandes: 0.3 s
-- finais de fogo: ave pre-historica (grita de 0.4 a 1.7 s; a segunda, de 0 a 1.2 s), pano enorme que se abre e bate (0.5 a 1 s),
-- lava que ronca sem parar, ferro arrastado no concreto (0.2 a 3 s, baixo) e tanque de metal raspando (0.2 a 2.2 s, alto)
local FENIX = {
	grito = "rbxassetid://9117890479", chamado = "rbxassetid://9117889959", chamados = { { "rbxassetid://9117890142", 0.38 }, { "rbxassetid://9117890291", 0.38 } },
	asas = "rbxassetid://9117234408", lava = "rbxassetid://9112823552", arrasta = "rbxassetid://9116816796", tanque = "rbxassetid://9116892875",
}
-- Fogareu: fosforo que risca e acende, rajada de fogo que sobe, rajada que ronca e deixa cauda, bola de fogo que passa, fogo batido pelo vento
-- (sem parar, baixo), pancada surda de machado enorme e algemas de ferro. Picos: risco do fosforo no inicio e a chama dele em 4.4 e 5.4 s (bem
-- baixos); 1.2 a 1.7 s; 0.5 a 0.8 s; 1.8 s (alto); 0.9 a 2.2 s; 1.5 s em diante; 0.1 s (alto); no inicio (alto)
local BRASA = {
	fosforo = "rbxassetid://9120930385", sobe = "rbxassetid://9114432334", ronca = "rbxassetid://9114429845", queima = "rbxassetid://9114429292",
	passa = "rbxassetid://9114428740", vento = "rbxassetid://9112906396", surda = "rbxassetid://9113225734", algema = "rbxassetid://9116460378",
}
local RATTLE, DRAW = "rbxassetid://9120924561", "rbxassetid://9119742466" -- madeira e osso chocalhando / espada saindo

local ICE, GLASS = "rbxassetid://9114858583", "rbxassetid://9116938119" -- gelo rachando / espelho que se parte

-- agua: onda que quebra no casco de um navio (forte de 0.3 a 1.6 s), onda que rola (cresce ate 1.2 s), mergulho fundo (0.15 a 0.5 s) e respingo curto (no inicio)
local SURF, SWELL = "rbxassetid://9120610532", "rbxassetid://9120617236"
local PLUNGE, SPLASH = "rbxassetid://9119476512", "rbxassetid://9119481909"
-- baleia que passa debaixo d'agua, um sopro grosso e borbulhado (pico em 1.1 s / 0.7 s); onda de choque submersa (1.1 s / 1.5 s);
-- respingo gigante (de 0.4 s em diante); hidrante aberto (constante); bolhas que sobem (1.6 s)
local WHALE, WHALES = "rbxassetid://9120653862", { { "rbxassetid://9120653665", 0.42 } }
local SHOCK, SHOCK_BIG = "rbxassetid://9120351586", "rbxassetid://9120352001"
local GEYSER, GUSH, BUBBLES = "rbxassetid://9114588063", "rbxassetid://9120559990", "rbxassetid://9113603907"

-- mato: tabua que se parte em lascas (estalos em 0.5, 1.1 e 2.6 s), arco de madeira esticado ate ranger (0.2 a 0.8 s), madeira pesada sob esforco
-- (range de 0.6 a 4 s), folhas grandes (0.2 a 0.5 s) e um tufo de folhas ao vento (0.5 a 1.3 s)
local SPLINTER, BOW, BOWS = "rbxassetid://9120963881", "rbxassetid://9125407239", { { "rbxassetid://9125407481", 0.12 } }
local STRAIN = "rbxassetid://9126282474"
local FOLIAGE, LEAVES = "rbxassetid://9114576220", "rbxassetid://9114518577"

-- passos e ambiente: pisada surda, a 1 e a mais forte (no inicio); neve socada, varias batidas; torrao de terra e pedrinha; entulho arrastado
-- (0.04, 0.88 e 1.1 s); placas de armadura (0.54 e 1.8 s); gota com eco (0.23 s); porta de madeira (0.75 a 1.6 s); metal que range (o tempo todo);
-- lobos ao longe (0.2 s em diante / 1.2 s)
local STOMP, STOMPS = "rbxassetid://9114523161", { { "rbxassetid://9114523345", 0, 1.9 }, { "rbxassetid://9114523358", 0, 1.5 }, { "rbxassetid://9114523629", 0, 1.75 } }
local SNOW, SNOW2 = "rbxassetid://9119316620", "rbxassetid://9119316609"
local SNOWS = { { SNOW, 9.1, 1.8 }, { SNOW, 12.36, 1.2 }, { SNOW, 7.13, 2.5 }, { SNOW2, 7.07, 1.65 }, { SNOW2, 3.21, 3.4 } }
local GRIT, SCUFF = "rbxassetid://9118685591", "rbxassetid://9118586419"
local PLATE, DRIP = "rbxassetid://9113154271", "rbxassetid://9126179289"
local HINGE, GROAN = "rbxassetid://9120839599", "rbxassetid://9116553316"
local WOLVES, WOOD = "rbxassetid://9120052385", "rbxassetid://9120826020"

local LISTA: { [string]: { Som } } = {
	-- passos: o volume e a altura mudam com a velocidade e o tamanho de quem pisa
	passoPedra = {
		{ id = STOMP, outros = STOMPS, volume = 0.3, tom = { 1.1, 1.3 } },
		{ id = GRIT, volume = 0.7, tom = { 1.45, 1.75 }, some = { 0.1, 0.12 } },
	},
	passoNeve = {
		{ id = SNOW, outros = SNOWS, volume = 0.34, inicio = 10.62, tom = { 1.2, 1.45 }, some = { 0.15, 0.14 } },
		{ id = STOMP, outros = STOMPS, volume = 0.1, tom = { 0.9, 1 } },
	},
	passoTerra = {
		{ id = STOMP, outros = STOMPS, volume = 0.28, tom = { 0.9, 1.05 } },
		{ id = SCUFF, outros = { { SCUFF, 0.04, 1.4 }, { SCUFF, 1.1, 1.4 } }, volume = 0.7, inicio = 0.88, tom = { 1, 1.2 }, some = { 0.14, 0.14 } },
	},
	passoMadeira = {
		{ id = STOMP, outros = STOMPS, volume = 0.45, tom = { 0.72, 0.82 } },
		{ id = GRIT, volume = 0.35, tom = { 0.9, 1 }, some = { 0.1, 0.1 } },
	},
	passoPlaca = { { id = PLATE, outros = { { PLATE, 0.54, 1.3 } }, volume = 0.07, inicio = 1.8, tom = { 1.1, 1.35 }, some = { 0.14, 0.2 } } },
	passoGigante = {
		{ id = THUD, volume = 0.6, inicio = 0.05, tom = { 0.5, 0.58 } },
		{ id = STOMP, outros = STOMPS, volume = 0.6, tom = { 0.5, 0.58 } },
	},
	pulo = {
		{ id = GUST, volume = 0.16, inicio = 0.6, tom = { 1.8, 2 }, some = { 0.1, 0.15 } },
		{ id = STOMP, outros = STOMPS, volume = 0.15, tom = { 1.2, 1.35 } },
	},
	pouso = {
		{ id = STOMP, outros = STOMPS, volume = 0.5, tom = { 0.75, 0.85 } },
		{ id = THUD, volume = 0.3, inicio = 0.05, tom = { 0.9, 1 } },
	},
	-- ao longe, para o lugar ter vida
	ambGota = { { id = DRIP, outros = { { "rbxassetid://9126178620", 0.18, 1.5 }, { "rbxassetid://9126179016", 0.18, 1.2 } }, volume = 1.9, inicio = 0.18, tom = { 0.85, 1.1 } } },
	ambCorrente = { { id = CHAIN, volume = 1, inicio = 0.05, tom = { 0.6, 0.75 }, some = { 1.4, 1 } } },
	ambPorta = { { id = HINGE, volume = 2.8, inicio = 0.7, tom = { 0.5, 0.65 }, some = { 1.8, 0.9 } } },
	ambMetal = { { id = GROAN, outros = { { GROAN, 31, 1 }, { GROAN, 62, 1 }, { GROAN, 97, 1 }, { GROAN, 124, 1 } }, volume = 0.55, inicio = 5.1, tom = { 0.7, 0.85 }, some = { 2.6, 1.8 } } },
	ambLobo = { { id = WOLVES, outros = { { "rbxassetid://9120052193", 1.1, 1.2 } }, volume = 2.4, inicio = 0.2, tom = { 0.88, 1 }, some = { 7.5, 2.2 } } },
	ambGelo = { { id = WOOD, outros = { { WOOD, 4.1, 2.4 } }, volume = 0.5, inicio = 2.75, tom = { 0.4, 0.5 }, some = { 1.5, 1.2 } } },
	-- a armadura do espinheiro: a raiz corre pela terra, se enrola no alvo e murcha; e a cura
	raizCorre = {
		{ id = SPLINTER, volume = 0.6, inicio = 0.44, tom = { 0.82, 0.9 }, some = { 0.4, 0.35 } },
		{ id = FOLIAGE, volume = 0.45, inicio = 0.18, tom = { 0.9, 1 } },
		{ id = ROCKS, volume = 0.3, tom = { 0.8, 0.9 }, some = { 0.4, 0.3 } },
	},
	raizSobe = {
		{ id = SPLINTER, volume = 0.8, inicio = 1, tom = { 0.68, 0.74 }, some = { 0.55, 0.4 } },
		{ id = BOW, outros = BOWS, volume = 1.3, inicio = 0.15, tom = { 0.72, 0.8 }, atraso = 0.2 }, -- o aperto
		{ id = FOLIAGE, volume = 0.5, inicio = 0.18, tom = { 0.8, 0.86 } },
		{ id = DEEP, volume = 0.35, tom = { 1, 1.1 } },
		{ id = STRAIN, volume = 0.8, inicio = 0.7, tom = { 1, 1.1 }, atraso = 0.55, some = { 1, 0.5 } }, -- range enquanto segura
	},
	raizSolta = {
		{ id = SPLINTER, volume = 0.45, inicio = 2.52, tom = { 1.05, 1.15 }, some = { 0.4, 0.4 } },
		{ id = BOW, outros = BOWS, volume = 0.7, inicio = 0.1, tom = { 0.56, 0.62 }, some = { 0.5, 0.5 } },
		{ id = LEAVES, volume = 1.6, inicio = 0.45, tom = { 0.95, 1.05 }, some = { 0.6, 0.5 } },
	},
	floresce = {
		{ id = LEAVES, volume = 1.8, inicio = 0.42, tom = { 1.1, 1.2 }, some = { 0.8, 0.6 } },
		{ id = TWIRL, volume = 0.3, tom = { 0.9, 0.95 }, some = { 1, 0.8 } },
		{ id = GLOW, volume = 0.35, tom = { 1.1, 1.15 }, some = { 0.9, 0.7 } },
	},
	-- a armadura da mare
	mareSobe = {
		{ id = SWELL, volume = 3.8, inicio = 0.5, tom = { 1.25, 1.35 }, some = { 0.7, 0.5 } },
		{ id = GUST, volume = 0.75, inicio = 0.45, tom = { 0.7, 0.75 }, some = { 0.5, 0.3 } },
	},
	mareQuebra = {
		{ id = SURF, volume = 1.7, inicio = 0.3, tom = { 1, 1.05 }, some = { 1.5, 1.4 } },
		{ id = PLUNGE, volume = 1, inicio = 0.13, tom = { 0.75, 0.8 } },
		{ id = DEEP, volume = 0.4, tom = { 0.8, 0.8 } },
	},
	mareBate = { { id = SPLASH, volume = 1.7, tom = { 1, 1.2 } } },
	-- o tridente: os dentes cortam o ar e a agua vem atras
	tridente = {
		{ id = AIRCUT, volume = 0.75, inicio = 0.07, tom = { 0.86, 0.95 } },
		{ id = WHALE, outros = WHALES, volume = 1.3, inicio = 0.82, tom = { 1.5, 1.65 }, some = { 0.3, 0.25 } },
		{ id = SPLASH, volume = 0.7, tom = { 1.1, 1.3 }, atraso = 0.1 },
	},
	tridenteEstoca = {
		{ id = AIRCUT, volume = 0.7, inicio = 0.07, tom = { 1.15, 1.3 } },
		{ id = WHALE, outros = WHALES, volume = 1.2, inicio = 0.92, tom = { 1.9, 2.1 }, some = { 0.2, 0.2 } },
		{ id = ZING, volume = 0.25, inicio = 0.1, tom = { 1.1, 1.25 }, some = { 0.1, 0.15 } },
		{ id = SPLASH, volume = 0.9, tom = { 1.3, 1.5 }, atraso = 0.08 },
	},
	tridenteVolta = {
		{ id = AIRCUT, volume = 0.9, inicio = 0.07, tom = { 0.68, 0.74 } },
		{ id = WHALE, volume = 1.7, inicio = 0.75, tom = { 1.1, 1.2 }, some = { 0.5, 0.35 } },
		{ id = GUSH, volume = 0.7, inicio = 0.4, tom = { 1, 1.1 }, some = { 0.3, 0.35 } },
	},
	tridenteCrava = {
		{ id = AIRCUT, volume = 1, inicio = 0.07, tom = { 0.6, 0.66 } },
		{ id = PLUNGE, volume = 1.5, inicio = 0.13, tom = { 0.9, 1 }, atraso = 0.07 },
		{ id = SHOCK, volume = 1.1, inicio = 0.98, tom = { 1.1, 1.2 }, atraso = 0.07, some = { 0.35, 0.4 } },
		{ id = ROCKS, volume = 0.25, tom = { 0.95, 1.05 }, atraso = 0.08, some = { 0.4, 0.3 } },
	},
	tridenteCarga = { -- a agua se junta nos dentes
		{ id = BUBBLES, volume = 1.1, inicio = 1.1, tom = { 1, 1.1 }, some = { 0.4, 0.2 } },
		{ id = GUST, volume = 0.3, inicio = 0.35, tom = { 0.85, 0.9 }, some = { 0.45, 0.2 } },
	},
	tridenteFura = { -- Perfurar
		{ id = AIRCUT, volume = 1, inicio = 0.07, tom = { 0.8, 0.85 } },
		{ id = WHALE, volume = 1.8, inicio = 0.85, tom = { 1.3, 1.4 }, some = { 0.4, 0.35 } },
		{ id = GUSH, volume = 1, inicio = 0.35, tom = { 1.2, 1.25 }, some = { 0.25, 0.4 } },
		{ id = DEEP, volume = 0.35, tom = { 1.2, 1.2 } },
	},
	tridenteTromba = { -- Helice
		{ id = WHALE, volume = 1.7, inicio = 0.7, tom = { 0.8, 0.85 } },
		{ id = GUSH, volume = 1.2, inicio = 0.35, tom = { 0.9, 0.95 }, some = { 0.8, 0.5 } },
		{ id = PLUNGE, volume = 0.9, inicio = 0.13, tom = { 0.85, 0.85 } },
		{ id = GUST_LOW, volume = 0.5, inicio = 0.4, tom = { 0.8, 0.8 } },
	},
	tridenteAgulhas = { -- oito pontas de agua, juntas
		{ id = FLICK, outros = FLICKS, volume = 1.2, tom = { 1.1, 1.2 } },
		{ id = SPLASH, volume = 1.2, tom = { 1.3, 1.4 } },
		{ id = SPLASH, volume = 1.1, tom = { 1.5, 1.6 }, atraso = 0.1 },
		{ id = SPLASH, volume = 1, tom = { 1.7, 1.8 }, atraso = 0.2 },
		{ id = WHALE, volume = 1.2, inicio = 0.9, tom = { 1.7, 1.7 }, some = { 0.3, 0.3 } },
	},
	-- Fundo do Mar: a bola que sai, a agua que se fecha (o som some, como debaixo dela) e o estouro
	fundoSolta = {
		{ id = AIRCUT, volume = 0.9, inicio = 0.07, tom = { 0.6, 0.66 } },
		{ id = PLUNGE, volume = 0.9, inicio = 0.13, tom = { 1.3, 1.4 } },
		{ id = GUSH, volume = 1, inicio = 0.35, tom = { 1.2, 1.3 }, some = { 0.3, 0.3 } },
	},
	fundoFecha = {
		{ id = WHALE, volume = 1.8, inicio = 0.7, tom = { 0.9, 0.95 }, some = { 0.5, 0.4 } },
		{ id = PLUNGE, volume = 1.3, inicio = 0.13, tom = { 0.75, 0.8 }, atraso = 0.12 },
		{ id = BUBBLES, volume = 1.3, inicio = 0.9, tom = { 0.7, 0.75 }, atraso = 0.25, some = { 2.2, 0.5 } },
	},
	fundoAbre = {
		{ id = PLUNGE, volume = 1.5, inicio = 0.13, tom = { 0.95, 1 } },
		{ id = SPLASH, volume = 1.3, tom = { 0.8, 0.85 } },
		{ id = GUSH, volume = 0.8, inicio = 0.35, tom = { 1, 1.05 }, some = { 0.3, 0.5 } },
	},
	-- Tubarao: cada barbatana corta mais grave; o redemoinho puxa, ele morde na subida e cai de volta
	barbatana1 = { { id = AIRCUT, volume = 1, inicio = 0.07, tom = { 1, 1.05 } }, { id = SPLASH, volume = 1.2, tom = { 1.35, 1.4 } }, { id = WHALE, volume = 0.9, inicio = 0.9, tom = { 1.8, 1.8 }, some = { 0.2, 0.2 } } },
	barbatana2 = { { id = AIRCUT, volume = 1.05, inicio = 0.07, tom = { 0.86, 0.9 } }, { id = SPLASH, volume = 1.25, tom = { 1.15, 1.2 } }, { id = WHALE, volume = 1, inicio = 0.9, tom = { 1.6, 1.6 }, some = { 0.2, 0.2 } } },
	barbatana3 = { { id = AIRCUT, volume = 1.1, inicio = 0.07, tom = { 0.72, 0.76 } }, { id = SPLASH, volume = 1.3, tom = { 0.95, 1 } }, { id = WHALE, volume = 1.1, inicio = 0.9, tom = { 1.4, 1.4 }, some = { 0.2, 0.2 } } },
	tubaraoVem = {
		{ id = GROWL, volume = 0.9, inicio = 0.1, tom = { 0.55, 0.58 }, some = { 0.35, 0.15 } },
		{ id = SUCK, volume = 0.6, inicio = 0.98, tom = { 1, 1 }, some = { 0.42, 0.08 } },
		{ id = BUBBLES, volume = 1, inicio = 1.2, tom = { 0.6, 0.6 }, some = { 0.35, 0.15 } },
	},
	tubaraoMorde = {
		{ id = CRACK, volume = 1, inicio = 0.06, tom = { 0.62, 0.66 } },
		{ id = FLESH, outros = FLESHES, volume = 1.5, inicio = 0.07, tom = { 0.7, 0.75 } },
		{ id = SUB, volume = 1.2, tom = { 0.66, 0.7 } },
		{ id = PLUNGE, volume = 1.8, inicio = 0.13, tom = { 0.66, 0.7 } },
		{ id = GEYSER, volume = 1.2, inicio = 0.45, tom = { 0.9, 0.9 }, some = { 0.6, 0.6 } },
		{ id = SHOCK_BIG, volume = 1.3, inicio = 1.35, tom = { 1, 1.05 }, some = { 0.6, 0.6 } },
	},
	tubaraoCai = {
		{ id = PLUNGE, volume = 1.8, inicio = 0.13, tom = { 0.58, 0.62 } },
		{ id = SPLASH, volume = 1.4, tom = { 0.6, 0.64 } },
		{ id = SURF, volume = 0.8, inicio = 0.3, tom = { 1, 1 }, some = { 0.5, 0.9 } },
	},
	acertoTridente = { -- tres furos e o respingo
		{ id = STAB, outros = STABS, volume = 1.1, tom = { 0.9, 1.05 } },
		{ id = BONE, outros = BONES, volume = 1.3, tom = { 0.95, 1.1 } },
		{ id = SPLASH, volume = 1.2, tom = { 1.15, 1.4 } },
	},
	acertoTridenteForte = {
		{ id = STAB, outros = STABS, volume = 1.2, tom = { 0.7, 0.8 } },
		{ id = SUB, volume = 0.9, tom = { 0.85, 0.95 } },
		{ id = CRACK, volume = 0.6, inicio = 0.06, tom = { 0.8, 0.9 } },
		{ id = PLUNGE, volume = 1.2, inicio = 0.13, tom = { 1.1, 1.25 } },
	},
	-- o poder: cada anel que fecha soa mais agudo; os tres sobem num jato
	anelAgua1 = { { id = BUBBLES, volume = 1, inicio = 1.5, tom = { 1.1, 1.1 }, some = { 0.2, 0.2 } }, { id = SPLASH, volume = 0.6, tom = { 0.9, 0.9 } } },
	anelAgua2 = { { id = BUBBLES, volume = 1.1, inicio = 1.5, tom = { 1.35, 1.35 }, some = { 0.2, 0.2 } }, { id = SPLASH, volume = 0.65, tom = { 1.1, 1.1 } } },
	anelAgua3 = { { id = BUBBLES, volume = 1.2, inicio = 1.5, tom = { 1.65, 1.65 }, some = { 0.25, 0.25 } }, { id = SPLASH, volume = 0.7, tom = { 1.3, 1.3 } }, { id = TWIRL, volume = 0.4, inicio = 0.12, tom = { 1.1, 1.1 }, some = { 0.3, 0.3 } } },
	jorro1 = { { id = PLUNGE, volume = 1.2, inicio = 0.13, tom = { 1.2, 1.2 }, atraso = 0.17 }, { id = GEYSER, volume = 0.5, inicio = 0.5, tom = { 1.25, 1.25 }, atraso = 0.19, some = { 0.25, 0.4 } } },
	jorro2 = { { id = PLUNGE, volume = 1.4, inicio = 0.13, tom = { 1.05, 1.05 }, atraso = 0.17 }, { id = GEYSER, volume = 0.7, inicio = 0.5, tom = { 1.15, 1.15 }, atraso = 0.19, some = { 0.35, 0.5 } } },
	jorro3 = {
		{ id = WHALE, volume = 1.2, inicio = 0.8, tom = { 1.5, 1.5 }, some = { 0.2, 0.15 } },
		{ id = PLUNGE, volume = 1.7, inicio = 0.13, tom = { 0.85, 0.85 }, atraso = 0.16 },
		{ id = GEYSER, volume = 1, inicio = 0.5, tom = { 1, 1 }, atraso = 0.18, some = { 0.5, 0.7 } },
		{ id = SHOCK, volume = 1, inicio = 1, tom = { 1, 1 }, atraso = 0.18, some = { 0.5, 0.5 } },
	},
	-- a final, na ordem em que acontecem
	marBate = { -- o pe do cabo no chao, e a crista que sai dele
		{ id = SLEDGE, volume = 0.5, tom = { 0.6, 0.6 } },
		{ id = PLUNGE, volume = 1.1, inicio = 0.13, tom = { 0.9, 0.9 } },
		{ id = GUSH, volume = 1, inicio = 0.35, tom = { 1.1, 1.1 }, some = { 0.4, 0.3 } },
	},
	marAbre = {
		{ id = WHALE, volume = 1.8, inicio = 0.7, tom = { 0.7, 0.7 } },
		{ id = BUBBLES, volume = 1, inicio = 0.9, tom = { 0.8, 0.8 }, some = { 0.9, 0.5 } },
		{ id = GUSH, volume = 0.6, inicio = 0.3, tom = { 0.7, 0.7 }, some = { 4, 0.4 } }, -- a agua girando, ate o mergulho
	},
	marPuxa = { { id = PLUNGE, volume = 1.1, inicio = 0.13, tom = { 1, 1 } }, { id = WHALE, volume = 1.2, inicio = 0.8, tom = { 1.1, 1.1 } } },
	marErgue = { -- as ondas em pe
		{ id = SWELL, volume = 4, inicio = 0.35, tom = { 1.05, 1.05 }, some = { 1.1, 0.6 } },
		{ id = DEEP_LONG, volume = 0.6, tom = { 0.8, 0.8 } },
		{ id = GEYSER, volume = 0.45, inicio = 0.5, tom = { 0.7, 0.7 }, some = { 1.2, 0.8 } },
	},
	marCorre = {
		{ id = GUSH, volume = 1.3, inicio = 0.35, tom = { 1.3, 1.3 }, some = { 0.95, 0.25 } },
		{ id = GUST, volume = 0.6, inicio = 0.3, tom = { 0.9, 0.9 } },
	},
	marCala = { -- tudo para, so as bolhas
		{ id = SUCK, volume = 0.5, inicio = 0.95, tom = { 1, 1 }, some = { 0.45, 0.1 } },
		{ id = BUBBLES, volume = 0.6, inicio = 1.9, tom = { 0.7, 0.7 }, some = { 0.5, 0.3 } },
	},
	marCrava = {
		{ id = PLUNGE, volume = 1.8, inicio = 0.13, tom = { 0.7, 0.7 } },
		{ id = SHOCK, volume = 1.6, inicio = 1, tom = { 0.9, 0.9 }, some = { 0.5, 0.5 } },
		{ id = STAB, volume = 1, tom = { 0.6, 0.6 } },
		{ id = SUB, volume = 1, tom = { 0.75, 0.75 } },
	},
	marFecha = { { id = SWELL, volume = 3.6, inicio = 0.75, tom = { 1, 1 }, some = { 0.42, 0.1 } } },
	marQuebra = { -- o mar inteiro no mesmo lugar
		{ id = GEYSER, volume = 1.5, inicio = 0.42, tom = { 0.8, 0.8 }, some = { 1.8, 1.6 } },
		{ id = SHOCK_BIG, volume = 1.9, inicio = 1.35, tom = { 0.9, 0.9 } },
		{ id = PLUNGE, volume = 1.6, inicio = 0.13, tom = { 0.55, 0.55 } },
		{ id = SURF, volume = 1.5, inicio = 0.3, tom = { 0.85, 0.85 }, some = { 1.5, 1.5 } },
		{ id = DEEP, volume = 0.7, tom = { 0.7, 0.7 } },
	},
	acertoGelo = {
		{ id = FLESH, outros = FLESHES, volume = 2, inicio = 0.07, tom = { 1, 1.15 } },
		{ id = GLASS, volume = 0.5, tom = { 1.5, 1.7 }, some = { 0.15, 0.2 } },
		{ id = THWACK, volume = 0.3, inicio = 0.05, tom = { 1.1, 1.3 }, some = { 0.15, 0.12 } },
	},
	congela = {
		{ id = ICE, volume = 1.2, tom = { 1.15, 1.25 }, some = { 0.7, 0.5 } },
		{ id = GUST, volume = 0.5, inicio = 0.6, tom = { 1.1, 1.2 } },
		{ id = SUB, volume = 0.5, tom = { 1, 1.1 } },
	},
	quebraGelo = {
		{ id = GLASS, volume = 0.9, tom = { 0.95, 1.05 } },
		{ id = ICE, volume = 0.8, tom = { 1.4, 1.5 }, some = { 0.3, 0.4 } },
	},
	cargaGelo = { -- o ar esfria e estala
		{ id = SUCK, volume = 0.5, inicio = 0.85, tom = { 1.1, 1.2 }, some = { 0.5, 0.2 } },
		{ id = TWIRL, volume = 0.35, tom = { 1.3, 1.4 }, some = { 0.5, 0.4 } },
		{ id = ICE, volume = 0.5, tom = { 1.6, 1.7 }, some = { 0.3, 0.3 } },
	},
	sopro = { -- a onda de cristais
		{ id = BLADE, volume = 0.6, tom = { 0.7, 0.75 } },
		{ id = GUST, volume = 1, inicio = 0.55, tom = { 0.9, 1 } },
		{ id = ICE, volume = 1.5, tom = { 0.95, 1.05 }, some = { 0.7, 0.5 } },
		{ id = GLASS, volume = 0.5, tom = { 0.8, 0.85 }, atraso = 0.12 },
	},
	luaBranca = { -- o chao congela de uma vez
		{ id = DEEP, volume = 0.8, tom = { 1.1, 1.1 } },
		{ id = ICE, volume = 1.7, tom = { 0.75, 0.8 } },
		{ id = GLASS, volume = 0.8, tom = { 0.6, 0.65 } },
		{ id = GLOW, volume = 0.6, tom = { 1.2, 1.2 }, some = { 0.9, 0.9 } },
	},
	semente = {
		{ id = POOF, volume = 0.8, tom = { 1.2, 1.3 } },
		{ id = ICE, volume = 0.9, tom = { 1.4, 1.5 }, some = { 0.4, 0.4 } },
	},
	dragaoNeve = { -- sai do floco rugindo, com a ventania junto
		{ id = ROAR, volume = 1.1, tom = { 1.15, 1.2 }, some = { 1.2, 0.8 } },
		{ id = GUST, volume = 1.2, inicio = 0.5, tom = { 0.7, 0.75 } },
		{ id = ICE, volume = 0.9, tom = { 0.9, 1 }, some = { 0.8, 0.5 } },
	},
	rugeDragao = {
		{ id = ROAR, volume = 1.5, tom = { 0.9, 0.9 } },
		{ id = SCREECH, volume = 0.5, tom = { 0.55, 0.55 } },
		{ id = DEEP_LONG, volume = 0.6, tom = { 0.9, 0.9 } },
	},
	asas = { -- abrem de uma vez
		{ id = WINGS, volume = 1.3, inicio = 0.25, tom = { 0.8, 0.8 } },
		{ id = ICE, volume = 1.2, tom = { 1.2, 1.2 }, some = { 0.7, 0.5 } },
		{ id = SHING, volume = 0.3, inicio = 0.08, tom = { 0.8, 0.8 } },
	},
	fechaAsas = {
		{ id = WINGS, volume = 0.7, inicio = 0.3, tom = { 1, 1 } },
		{ id = GLASS, volume = 0.35, tom = { 1.5, 1.5 } },
	},
	estilhaca = { -- o cristal inteiro se parte
		{ id = METAL, volume = 0.4, inicio = 0.05, tom = { 1.2, 1.2 } },
		{ id = GLASS, volume = 1.6, tom = { 0.7, 0.7 } },
		{ id = GLASS, volume = 1, tom = { 1.1, 1.1 }, atraso = 0.1 },
		{ id = ICE, volume = 1.6, tom = { 0.8, 0.8 } },
		{ id = BLAST, volume = 1.1, tom = { 0.8, 0.8 } },
		{ id = DEEP, volume = 0.8, tom = { 0.8, 0.8 } },
	},
	derrete = {
		{ id = ICE, volume = 1.4, tom = { 0.75, 0.75 } },
		{ id = DEEP_LONG, volume = 0.5, tom = { 0.8, 0.8 } },
		{ id = GLASS, volume = 0.7, tom = { 0.7, 0.7 }, atraso = 2.6 },
	},
	pegaFogo = { { id = FLAME, volume = 1.2, inicio = 0.42, tom = { 1, 1.1 } } },
	apagaFogo = { { id = POOF_DRY, volume = 1.3, tom = { 0.9, 1 } }, { id = GUST, volume = 0.5, inicio = 0.6, tom = { 1, 1.1 } } },
	-- golpes no ar, um jeito para cada arma
	corte = {
		{ id = BLADE, volume = 0.65, tom = { 0.9, 1.08 } },
		{ id = AIRCUT, volume = 0.85, inicio = 0.06, tom = { 0.85, 1 } },
	},
	corteForte = {
		{ id = BLADE, volume = 0.5, tom = { 0.7, 0.78 } },
		{ id = SHING, volume = 0.22, inicio = 0.08, tom = { 0.85, 0.92 }, some = { 0.2, 0.3 } },
		{ id = GUST, volume = 0.5, inicio = 0.6, tom = { 1.3, 1.4 } },
	},
	corteFaca = {
		{ id = FLICK, outros = FLICKS, volume = 1.3, tom = { 1, 1.25 } },
		{ id = BLADE, volume = 0.24, tom = { 1.35, 1.55 } },
	},
	corteFacaForte = {
		{ id = FLICK, outros = FLICKS, volume = 1.5, tom = { 0.85, 0.95 } },
		{ id = BLADE, volume = 0.36, tom = { 1.15, 1.25 } },
		{ id = FLAME, volume = 0.9, inicio = 0.42, tom = { 1.2, 1.3 }, some = { 0.2, 0.25 } },
	},
	-- espadao (Sentenca): a mesma espada, com o peso de um portao
	espadao = {
		{ id = GUST_LOW, volume = 1.1, inicio = 0.5, tom = { 0.82, 0.9 } },
		{ id = BLADE, volume = 0.5, tom = { 0.52, 0.58 } },
		{ id = AIRCUT, volume = 1, inicio = 0.1, tom = { 0.5, 0.56 } },
		{ id = SHING, volume = 0.14, inicio = 0.1, tom = { 0.6, 0.66 }, some = { 0.25, 0.4 } },
	},
	espadaoCrava = {
		{ id = AIRCUT, volume = 1.3, inicio = 0.12, tom = { 0.44, 0.5 } },
		{ id = FLAME, volume = 1, inicio = 0.35, tom = { 0.75, 0.85 } },
		{ id = STEEL, volume = 0.9, inicio = 0.3, tom = { 0.48, 0.52 }, atraso = 0.07 },
		{ id = BLAST, volume = 0.7, tom = { 0.9, 1 }, atraso = 0.07, some = { 0.4, 0.4 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.75, 0.85 }, atraso = 0.08 },
	},
	-- foice: muito ar, grave, e a lamina comprida cantando por cima
	foice = {
		{ id = GUST_LOW, volume = 1, inicio = 0.52, tom = { 0.95, 1.08 } },
		{ id = AIRCUT, volume = 1.1, inicio = 0.1, tom = { 0.6, 0.7 } },
		{ id = RINGING, volume = 0.5, inicio = 0.13, tom = { 0.72, 0.82 }, some = { 0.3, 0.5 } },
		{ id = BLADE, volume = 0.28, tom = { 0.6, 0.66 } },
	},
	foiceVolta = { -- da a volta inteira: o ar passa duas vezes
		{ id = GUST_LOW, volume = 1.25, inicio = 0.45, tom = { 0.8, 0.86 } },
		{ id = AIRCUT, volume = 1.1, inicio = 0.1, tom = { 0.55, 0.6 } },
		{ id = AIRCUT, volume = 1.1, inicio = 0.1, tom = { 0.68, 0.74 }, atraso = 0.17 },
		{ id = GUST, volume = 0.7, inicio = 0.66, tom = { 1, 1.1 }, atraso = 0.12 },
		{ id = RINGING, volume = 0.6, inicio = 0.13, tom = { 0.6, 0.66 }, some = { 0.5, 0.6 } },
	},
	foiceCrava = { -- desce do alto e a ponta entra no chao
		{ id = AIRCUT, volume = 1.3, inicio = 0.12, tom = { 0.5, 0.55 } },
		{ id = RINGING, volume = 0.45, inicio = 0.15, tom = { 0.9, 0.98 }, some = { 0.3, 0.4 } },
		{ id = STEEL, volume = 0.75, inicio = 0.3, tom = { 0.6, 0.66 }, atraso = 0.07 },
		{ id = SUB, volume = 1, tom = { 0.8, 0.86 }, atraso = 0.07 },
		{ id = ROCKS, volume = 0.5, tom = { 0.85, 0.95 }, atraso = 0.08 },
	},
	foiceCravaForte = {
		{ id = STEEL, volume = 1, inicio = 0.3, tom = { 0.5, 0.54 } },
		{ id = RINGING, volume = 0.7, inicio = 0.18, tom = { 0.55, 0.6 }, some = { 0.6, 0.7 } },
		{ id = BLAST, volume = 0.8, tom = { 0.85, 0.9 }, some = { 0.5, 0.5 } },
		{ id = ROCKS, volume = 0.7, tom = { 0.85, 0.9 } },
		{ id = DEEP_LONG, volume = 0.5, tom = { 1, 1 } },
		{ id = RUBBLE, volume = 0.35, inicio = 0.05, tom = { 1, 1 } },
	},
	foiceArrasta = { -- a ponta raspa no chao enquanto a forca junta
		{ id = SHEATH, volume = 0.75, inicio = 0.12, tom = { 0.68, 0.75 } },
		{ id = RINGING, volume = 0.3, inicio = 0.1, tom = { 0.5, 0.55 }, some = { 0.4, 0.4 } },
		{ id = SUCK, volume = 0.3, inicio = 0.85, tom = { 0.9, 0.9 }, some = { 0.6, 0.15 } },
	},
	foiceMoinho = {
		{ id = GUST_LOW, volume = 1.1, inicio = 0.5, tom = { 0.9, 0.95 } },
		{ id = AIRCUT, volume = 1, inicio = 0.1, tom = { 0.6, 0.64 }, atraso = 0.05 },
		{ id = AIRCUT, volume = 1.05, inicio = 0.1, tom = { 0.66, 0.7 }, atraso = 0.31 },
		{ id = GUST, volume = 0.8, inicio = 0.66, tom = { 1, 1.05 }, atraso = 0.36 },
		{ id = AIRCUT, volume = 1.1, inicio = 0.1, tom = { 0.72, 0.76 }, atraso = 0.57 },
		{ id = AIRCUT, volume = 1.2, inicio = 0.1, tom = { 0.56, 0.6 }, atraso = 0.83 },
		{ id = RINGING, volume = 0.55, inicio = 0.13, tom = { 0.62, 0.66 }, atraso = 0.83, some = { 0.4, 0.6 } },
	},
	-- marcas de lua: um sino distante que sobe a cada fase, e a lua que se parte
	lua1 = { { id = BELL, volume = 0.16, inicio = 0.06, tom = { 1.5, 1.5 }, some = { 0.3, 0.5 } }, { id = GLOW, volume = 1.4, inicio = 0.05, tom = { 1.2, 1.2 } } },
	lua2 = { { id = BELL, volume = 0.2, inicio = 0.06, tom = { 1.68, 1.68 }, some = { 0.3, 0.5 } }, { id = GLOW, volume = 1.6, inicio = 0.05, tom = { 1.35, 1.35 } } },
	lua3 = { { id = BELL, volume = 0.26, inicio = 0.06, tom = { 2, 2 }, some = { 0.5, 0.6 } }, { id = GLOW, volume = 2, inicio = 0.05, tom = { 1.6, 1.6 } }, { id = TWIRL, volume = 0.35, tom = { 1.2, 1.2 } } },
	-- Minguante: a foice que gira no ar e volta, a mao que a pega, a noite que se abre e a lua que cai
	crescente = {
		{ id = AIRCUT, volume = 1.2, inicio = 0.1, tom = { 0.56, 0.6 } },
		{ id = AIRCUT, volume = 0.9, inicio = 0.1, tom = { 0.74, 0.78 }, atraso = 0.14 },
		{ id = AIRCUT, volume = 0.8, inicio = 0.1, tom = { 0.8, 0.84 }, atraso = 0.28 },
		{ id = AIRCUT, volume = 0.9, inicio = 0.1, tom = { 0.76, 0.8 }, atraso = 0.44 },
		{ id = GUST_LOW, volume = 1, inicio = 0.45, tom = { 0.9, 0.95 } },
		{ id = RINGING, volume = 0.5, inicio = 0.13, tom = { 0.7, 0.76 }, some = { 0.5, 0.5 } },
	},
	crescentePega = {
		{ id = STEEL, volume = 0.6, inicio = 0.3, tom = { 0.85, 0.9 } },
		{ id = PUNCH, outros = PUNCHES, volume = 0.5, tom = { 1, 1.1 } },
		{ id = RINGING, volume = 0.35, inicio = 0.18, tom = { 0.9, 0.96 }, some = { 0.2, 0.4 } },
	},
	luaNovaCarga = {
		{ id = BELL, volume = 0.3, inicio = 0.06, tom = { 0.8, 0.8 }, some = { 0.4, 0.5 } },
		{ id = GLOW, volume = 1.5, inicio = 0.05, tom = { 0.7, 0.75 } },
		{ id = SUCK, volume = 0.5, inicio = 0.85, tom = { 1, 1 }, some = { 0.58, 0.12 } },
		{ id = WHISPER, outros = WHISPERS, volume = 0.9, inicio = 0.1, tom = { 0.8, 0.9 }, some = { 0.5, 0.3 } },
	},
	luaNova = {
		{ id = GUST_LOW, volume = 1.3, inicio = 0.45, tom = { 0.74, 0.8 } },
		{ id = AIRCUT, volume = 1.3, inicio = 0.1, tom = { 0.48, 0.52 } },
		{ id = RINGING, volume = 0.6, inicio = 0.15, tom = { 0.55, 0.6 }, some = { 0.5, 0.7 } },
		{ id = GLASS, volume = 0.5, tom = { 0.8, 0.84 }, atraso = 0.04 },
		{ id = GLASS, volume = 0.5, tom = { 0.92, 0.96 }, atraso = 0.1 },
		{ id = GLASS, volume = 0.55, tom = { 1.04, 1.08 }, atraso = 0.19 },
		{ id = BLAST, volume = 1, tom = { 0.8, 0.85 }, some = { 0.5, 0.5 } },
		{ id = DEEP, volume = 0.8, tom = { 0.8, 0.8 } },
	},
	fasesFim = {
		{ id = STEEL, volume = 0.9, inicio = 0.3, tom = { 0.5, 0.54 } },
		{ id = BLAST, volume = 1.2, tom = { 0.76, 0.8 }, some = { 0.5, 0.6 } },
		{ id = BELL, volume = 0.5, inicio = 0.06, tom = { 0.6, 0.6 }, some = { 0.7, 0.9 } },
		{ id = GLASS, volume = 0.8, tom = { 0.66, 0.7 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.85, 0.9 } },
		{ id = DEEP, volume = 0.8, tom = { 0.8, 0.8 } },
	},
	luaQuebra = {
		{ id = GLASS, volume = 0.5, tom = { 0.9, 0.95 } },
		{ id = BELL, volume = 0.3, inicio = 0.06, tom = { 0.9, 0.9 }, some = { 0.4, 0.5 } },
		{ id = DEEP, volume = 0.45, tom = { 1, 1 } },
	},
	luaCheia = {
		{ id = BELL, volume = 0.75, inicio = 0.06, tom = { 0.55, 0.55 } },
		{ id = GLASS, volume = 0.9, tom = { 0.62, 0.66 } },
		{ id = BLAST, volume = 0.9, tom = { 0.8, 0.85 }, some = { 0.6, 0.6 } },
		{ id = RINGING, volume = 0.5, inicio = 0.18, tom = { 0.5, 0.52 }, some = { 0.5, 0.6 } },
		{ id = DEEP, volume = 0.8, tom = { 0.8, 0.8 } },
	},
	luaNasce = {
		{ id = BELL, volume = 0.55, inicio = 0.06, tom = { 0.7, 0.7 } },
		{ id = GLOW, volume = 1.8, inicio = 0.05, tom = { 0.8, 0.8 } },
		{ id = SUCK, volume = 0.6, inicio = 0.65, tom = { 1, 1 }, some = { 0.8, 0.15 } },
	},
	luaParte = { -- a final: um unico talho de ponta a ponta do ceu
		{ id = AIRCUT, volume = 1.7, inicio = 0.12, tom = { 0.42, 0.42 } },
		{ id = STEEL, volume = 1, inicio = 0.3, tom = { 0.48, 0.48 } },
		{ id = SHING, volume = 0.45, inicio = 0.1, tom = { 0.5, 0.5 }, some = { 0.7, 0.8 } },
		{ id = GLASS, volume = 1.6, tom = { 0.55, 0.55 }, atraso = 0.06 },
		{ id = GLASS, volume = 1, tom = { 0.9, 0.9 }, atraso = 0.18 },
		{ id = BLAST, volume = 1.6, tom = { 0.62, 0.62 } },
		{ id = DEEP, volume = 0.95, tom = { 0.75, 0.75 } },
		{ id = BELL, volume = 0.9, inicio = 0.06, tom = { 0.45, 0.45 } },
	},
	-- tesoura: as laminas correm uma na outra e fecham com um estalo de metal
	tesouraTalho = { -- as duas juntas, como uma espada que tilinta
		{ id = BLADE, volume = 0.45, tom = { 1, 1.1 } },
		{ id = AIRCUT, volume = 0.6, inicio = 0.1, tom = { 0.95, 1.05 } },
		{ id = RASP, volume = 0.3, inicio = 0.5, tom = { 1.2, 1.35 }, some = { 0.06, 0.1 } },
		{ id = SNIP, outros = SNIPS, volume = 0.4, tom = { 1.1, 1.25 }, atraso = 0.09 },
	},
	tesoura = {
		{ id = BLADE, volume = 0.35, tom = { 1.1, 1.2 } },
		{ id = RASP, volume = 0.4, inicio = 0.48, tom = { 1.35, 1.45 }, some = { 0.05, 0.06 } },
		{ id = SNIP, outros = SNIPS, volume = 1.2, tom = { 0.88, 0.96 }, atraso = 0.04 },
		{ id = CLACK, outros = CLACKS, volume = 1.4, inicio = 0.08, tom = { 0.85, 0.92 }, atraso = 0.05 },
	},
	tesouraForte = {
		{ id = BLADE, volume = 0.5, tom = { 0.72, 0.78 } },
		{ id = RASP, volume = 0.6, inicio = 0.5, tom = { 0.9, 0.96 }, some = { 0.08, 0.08 } },
		{ id = SNIP, outros = SNIPS, volume = 1.6, tom = { 0.6, 0.66 }, atraso = 0.02 },
		{ id = CLACK, outros = CLACKS, volume = 2, inicio = 0.08, tom = { 0.58, 0.64 }, atraso = 0.03 },
		{ id = STEEL, volume = 0.45, inicio = 0.3, tom = { 0.8, 0.86 }, atraso = 0.07 },
		{ id = SUB, volume = 0.8, tom = { 0.9, 0.95 }, atraso = 0.06 },
		{ id = SHING, volume = 0.2, inicio = 0.1, tom = { 0.8, 0.85 }, atraso = 0.07, some = { 0.3, 0.5 } },
	},
	tesouraGigante = { -- a final: as laminas do tamanho de uma casa
		{ id = RASP, volume = 1, inicio = 0.5, tom = { 0.55, 0.55 }, some = { 0.14, 0.12 } },
		{ id = SNIP, volume = 2, tom = { 0.42, 0.42 } },
		{ id = CLACK, volume = 2.6, inicio = 0.08, tom = { 0.42, 0.42 }, atraso = 0.03 },
		{ id = STEEL, volume = 0.9, inicio = 0.3, tom = { 0.5, 0.5 }, atraso = 0.07 },
		{ id = SHING, volume = 0.4, inicio = 0.1, tom = { 0.5, 0.5 }, atraso = 0.07, some = { 0.6, 0.8 } },
		{ id = SUB, volume = 1.1, tom = { 0.7, 0.7 }, atraso = 0.07 },
		{ id = DEEP, volume = 0.9, tom = { 0.8, 0.8 }, atraso = 0.07 },
	},
	tesouraRajada = { -- seis talhos, um a cada 0.11 s: a tesoura abre e fecha cada vez mais aguda
		{ id = SNIP, volume = 0.7, tom = { 0.95, 1 } },
		{ id = QUICK, outros = QUICKS, volume = 1.6, inicio = 0.08, tom = { 1, 1.05 }, atraso = 0.11 },
		{ id = SNIP, volume = 0.75, tom = { 1.1, 1.15 }, atraso = 0.22 },
		{ id = QUICK, outros = QUICKS, volume = 1.7, inicio = 0.08, tom = { 1.15, 1.2 }, atraso = 0.33 },
		{ id = SNIP, volume = 0.8, tom = { 1.25, 1.3 }, atraso = 0.44 },
		{ id = QUICK, outros = QUICKS, volume = 1.8, inicio = 0.08, tom = { 1.3, 1.35 }, atraso = 0.55 },
		{ id = BLADE, volume = 0.3, tom = { 1, 1.1 } },
		{ id = BLADE, volume = 0.3, tom = { 1.2, 1.3 }, atraso = 0.33 },
	},
	abreTesoura = {
		{ id = RASP, volume = 0.8, inicio = 0.44, tom = { 0.5, 0.52 }, some = { 0.35, 0.25 } },
		{ id = HEDGE, volume = 0.5, inicio = 0.1, tom = { 0.5, 0.52 }, some = { 0.4, 0.2 } },
		{ id = SUCK, volume = 0.45, inicio = 0.35, tom = { 1, 1 }, some = { 1, 0.2 } },
	},
	fioCorta = { -- um estalo seco e a linha esticada que chicoteia
		{ id = SNIP, outros = SNIPS, volume = 1, tom = { 1.2, 1.3 } },
		{ id = QUICK, outros = QUICKS, volume = 1.2, inicio = 0.1, tom = { 1.1, 1.2 } },
		{ id = WHIP, outros = WHIPS, volume = 1, inicio = 0.1, tom = { 1.5, 1.7 } },
		{ id = SHING, volume = 0.22, inicio = 0.1, tom = { 1.2, 1.3 }, some = { 0.2, 0.3 } },
	},
	-- Atropos: a tesoura que corre pelo pano, as agulhas que tecem, a teia recolhida e a linha que enrola
	linhaCorta = {
		{ id = SNIP, volume = 1.5, tom = { 0.6, 0.64 } },
		{ id = RASP, volume = 0.9, inicio = 0.44, tom = { 0.62, 0.66 }, some = { 0.4, 0.15 } },
		{ id = SNIP, volume = 1.5, tom = { 0.66, 0.7 }, atraso = 0.14 },
		{ id = SNIP, volume = 1.6, tom = { 0.72, 0.76 }, atraso = 0.28 },
		{ id = GUST_LOW, volume = 0.7, inicio = 0.42, tom = { 1, 1.1 }, some = { 0.3, 0.3 } },
	},
	tece = {
		{ id = ZIP_SHORT, volume = 0.55, tom = { 1.2, 1.25 } },
		{ id = ZIP_SHORT, volume = 0.55, tom = { 1.32, 1.38 }, atraso = 0.11 },
		{ id = ZIP_SHORT, volume = 0.6, tom = { 1.45, 1.5 }, atraso = 0.22 },
		{ id = ZIP_SHORT, volume = 0.6, tom = { 1.58, 1.64 }, atraso = 0.33 },
		{ id = ZIP_SHORT, volume = 0.65, tom = { 1.72, 1.8 }, atraso = 0.43 },
		{ id = TWIRL, volume = 0.7, inicio = 0.12, tom = { 1.1, 1.2 }, some = { 0.6, 0.3 } },
	},
	pontoCruz = {
		{ id = WHIP, outros = WHIPS, volume = 1.2, tom = { 0.9, 0.95 } },
		{ id = RASP, volume = 0.7, inicio = 0.5, tom = { 0.8, 0.84 }, some = { 0.08, 0.08 } },
		{ id = SUB, volume = 1, tom = { 0.8, 0.84 }, atraso = 0.1 },
		{ id = DEEP, volume = 0.6, tom = { 0.9, 0.95 }, atraso = 0.12 },
	},
	casuloFecha = {
		{ id = WHIP, outros = WHIPS, volume = 0.9, tom = { 1.15, 1.25 } },
		{ id = ZIP, volume = 0.5, tom = { 1.2, 1.3 }, some = { 0.45, 0.2 } },
		{ id = TWIRL, volume = 0.6, inicio = 0.12, tom = { 1, 1.1 }, some = { 0.6, 0.4 } },
		{ id = FLICK, outros = FLICKS, volume = 1.1, tom = { 1.3, 1.4 }, atraso = 0.36 },
	},
	retalhos = {
		{ id = SNIP, outros = SNIPS, volume = 1.2, tom = { 0.92, 1 } },
		{ id = CLACK, outros = CLACKS, volume = 1.3, inicio = 0.08, tom = { 0.9, 0.96 }, atraso = 0.02 },
		{ id = BLADE, volume = 0.35, tom = { 1.1, 1.2 } },
	},
	agulha = { { id = ZIP_SHORT, volume = 0.7, tom = { 1.3, 1.4 } }, { id = FLICK, outros = FLICKS, volume = 1.2, tom = { 1.5, 1.6 } } },
	puxaFio = { { id = WHIP, outros = WHIPS, volume = 0.8, tom = { 1.1, 1.2 } }, { id = TWIRL, volume = 0.5, tom = { 1, 1 } } },
	costura = { { id = AIRCUT, volume = 0.7, inicio = 0.1, tom = { 1.1, 1.25 } }, { id = ZIP_SHORT, volume = 0.45, tom = { 1.5, 1.7 } }, { id = QUICK, outros = QUICKS, volume = 1.5, inicio = 0.08, tom = { 1.05, 1.25 } } },
	-- martelo: cada pancada e uma batida de tambor; a cabeca corta o ar devagar e pesada
	martelo = {
		{ id = AIRCUT, volume = 0.9, inicio = 0.06, tom = { 0.6, 0.66 } },
		{ id = GUST_LOW, volume = 0.55, inicio = 0.42, tom = { 1, 1.1 }, some = { 0.25, 0.25 } },
	},
	marteloFrente = { -- o ariete: o ar empurrado de uma vez
		{ id = GUST_LOW, volume = 0.8, inicio = 0.5, tom = { 1.1, 1.2 }, some = { 0.2, 0.25 } },
		{ id = BARREL, volume = 0.2, tom = { 0.6, 0.66 }, atraso = 0.08, some = { 0.15, 0.25 } },
	},
	marteloCrava = { -- desce do alto: a pele do tambor bate no chao
		{ id = AIRCUT, volume = 1, inicio = 0.06, tom = { 0.5, 0.55 } },
		{ id = TIMPANI, volume = 1.5, inicio = 0.1, tom = { 0.6, 0.64 }, atraso = 0.08 },
		{ id = SLEDGE, outros = SLEDGES, volume = 0.7, tom = { 0.5, 0.56 }, atraso = 0.08 },
		{ id = SUB, volume = 0.9, tom = { 0.7, 0.75 }, atraso = 0.06 },
		{ id = ROCKS, volume = 0.3, tom = { 0.95, 1.05 }, atraso = 0.08, some = { 0.4, 0.3 } },
	},
	marteloRonca = { -- a carga: os timpanos rufam
		{ id = ROLL, volume = 0.8, inicio = 3.2, tom = { 1, 1 }, some = { 0.55, 0.2 } },
		{ id = ARC_SHORT, volume = 0.2, inicio = 0.5, tom = { 1.1, 1.1 } },
	},
	marteloTrovao = { -- as skills da familia, na voz dele
		{ id = TIMPANI, volume = 1.6, inicio = 0.1, tom = { 0.52, 0.56 } },
		{ id = ZAP, volume = 0.6, inicio = 0.1, tom = { 0.8, 0.85 } },
		{ id = THUNDER, volume = 1.3, inicio = 0.3, tom = { 1, 1.05 }, some = { 0.9, 0.9 } },
		{ id = DEEP, volume = 0.6, tom = { 0.9, 0.95 } },
		{ id = ROCKS, volume = 0.35, tom = { 0.9, 1 } },
	},
	-- as habilidades dele: o tambor gigante, o martelo cravado que chama os raios, a gaiola e a descarga do fim do rufo
	ribombo = {
		{ id = TIMPANI, volume = 1.8, inicio = 0.1, tom = { 0.48, 0.5 } },
		{ id = TIMPANI, volume = 1, inicio = 0.1, tom = { 0.74, 0.76 }, atraso = 0.14 },
		{ id = TIMPANI, volume = 0.7, inicio = 0.1, tom = { 0.74, 0.76 }, atraso = 0.28 },
		{ id = SUB, volume = 1.1, tom = { 0.68, 0.72 } },
		{ id = ZAP, volume = 0.5, inicio = 0.1, tom = { 0.9, 0.95 } },
		{ id = GUST_LOW, volume = 1, inicio = 0.5, tom = { 0.8, 0.86 } },
		{ id = THUNDER, volume = 1.1, inicio = 0.3, tom = { 1.1, 1.15 }, atraso = 0.3, some = { 0.6, 0.8 } },
	},
	paraRaiosCarga = {
		{ id = ROLL, volume = 0.9, inicio = 3.1, tom = { 1, 1 }, some = { 0.6, 0.15 } },
		{ id = THUNDER, volume = 0.7, inicio = 0.7, tom = { 0.85, 0.85 }, some = { 0.5, 0.4 } },
		{ id = ARC_SHORT, volume = 0.3, inicio = 0.5, tom = { 1, 1.1 } },
	},
	paraRaios = {
		{ id = SLEDGE, volume = 1.1, tom = { 0.48, 0.5 } },
		{ id = TIMPANI, volume = 1.6, inicio = 0.1, tom = { 0.5, 0.52 } },
		{ id = ZAP, volume = 0.9, inicio = 0.1, tom = { 0.75, 0.8 }, atraso = 0.1 },
		{ id = ZAP_DRY, volume = 0.7, tom = { 1, 1.1 }, atraso = 0.2 },
		{ id = ZAP_DRY, volume = 0.7, tom = { 1.2, 1.3 }, atraso = 0.27 },
		{ id = ZAP_DRY, volume = 0.7, tom = { 0.9, 1 }, atraso = 0.33 },
		{ id = THUNDER, volume = 1.7, inicio = 0.3, tom = { 0.95, 1 }, atraso = 0.12, some = { 1, 1 } },
		{ id = DEEP, volume = 0.7, tom = { 0.8, 0.8 }, atraso = 0.1 },
		{ id = ROCKS, volume = 0.45, tom = { 0.9, 1 } },
	},
	gaiolaCorre = {
		{ id = TIMPANI, volume = 1.2, inicio = 0.1, tom = { 0.64, 0.68 } },
		{ id = ZAP, volume = 0.6, inicio = 0.1, tom = { 1, 1.05 } },
		{ id = ROCKS, volume = 0.3, tom = { 1, 1.1 } },
	},
	gaiolaFecha = {
		{ id = TIMPANI, volume = 0.9, inicio = 0.1, tom = { 0.8, 0.8 } },
		{ id = TIMPANI, volume = 0.9, inicio = 0.1, tom = { 0.95, 0.95 }, atraso = 0.06 },
		{ id = TIMPANI, volume = 0.9, inicio = 0.1, tom = { 1.1, 1.1 }, atraso = 0.12 },
		{ id = TIMPANI, volume = 1, inicio = 0.1, tom = { 1.3, 1.3 }, atraso = 0.18 },
		{ id = ZAP, volume = 0.8, inicio = 0.2, tom = { 1.1, 1.1 }, atraso = 0.16 },
	},
	gaiolaAbre = {
		{ id = ZAP_DRY, volume = 0.9, tom = { 0.8, 0.85 } },
		{ id = TIMPANI, volume = 0.9, inicio = 0.1, tom = { 0.7, 0.7 } },
	},
	rufarFim = {
		{ id = TIMPANI, volume = 1.8, inicio = 0.1, tom = { 0.46, 0.46 } },
		{ id = SLEDGE, volume = 0.9, tom = { 0.45, 0.48 } },
		{ id = BLAST, volume = 0.9, tom = { 0.74, 0.78 }, some = { 0.5, 0.6 } },
		{ id = ZAP, volume = 0.9, inicio = 0.1, tom = { 0.68, 0.72 }, atraso = 0.1 },
		{ id = THUNDER, volume = 1.7, inicio = 0.3, tom = { 0.9, 0.95 }, atraso = 0.1, some = { 1, 1.1 } },
		{ id = ROCKS, volume = 0.5, tom = { 0.85, 0.9 } },
	},
	marteloMoinho = {
		{ id = AIRCUT, volume = 1, inicio = 0.06, tom = { 0.62, 0.7 } },
		{ id = TIMPANI, volume = 0.7, inicio = 0.1, tom = { 0.85, 0.95 } },
	},
	-- o poder: um tambor acende a cada golpe, mais agudo que o anterior; o ultimo golpe toca os tres e o ceu responde
	tambor1 = { { id = TIMPANI, volume = 0.9, inicio = 0.1, tom = { 0.9, 0.9 } }, { id = ZAP_DRY, volume = 0.25, tom = { 1.3, 1.3 } } },
	tambor2 = { { id = TIMPANI, volume = 0.95, inicio = 0.1, tom = { 1.07, 1.07 } }, { id = ZAP_DRY, volume = 0.3, tom = { 1.4, 1.4 } } },
	tambor3 = { { id = TIMPANI, volume = 1, inicio = 0.1, tom = { 1.35, 1.35 } }, { id = ZAP_DRY, volume = 0.35, tom = { 1.5, 1.5 } }, { id = ARC_SHORT, volume = 0.25, inicio = 0.6, tom = { 1, 1 } } },
	raioSalta = { { id = ZAP_DRY, volume = 1, tom = { 1.1, 1.25 } } },
	-- a Ave do Trovao (armadura Tempestade): o grito ao sair do ombro, o chiado eletrico do voo, a garra em cada inimigo e o trovao de longe no fim
	aveSolta = {
		{ id = FENIX.chamado, outros = FENIX.chamados, volume = 1.7, tom = { 1.5, 1.6 }, atraso = 0.05 },
		{ id = WINGS, volume = 0.8, inicio = 0.25, tom = { 1.15, 1.25 } },
		{ id = ZAP_DRY, volume = 0.6, tom = { 0.85, 0.95 } },
	},
	aveVoa = { { id = "rbxassetid://9125548297", volume = 0.5, inicio = 1, tom = { 1, 1.05 }, some = { 0.9, 0.4 } } }, -- nuvem eletrica que passa: pico em 1.5 s, na hora do mergulho
	aveBate = {
		{ id = ZAP_DRY, volume = 1, tom = { 1.05, 1.2 } },
		{ id = FLICK, outros = FLICKS, volume = 0.8, tom = { 0.8, 0.9 } },
		{ id = TIMPANI, volume = 0.5, inicio = 0.1, tom = { 1.2, 1.25 } },
	},
	aveSome = {
		{ id = WINGS, volume = 0.5, inicio = 0.25, tom = { 1, 1.1 } },
		{ id = THUNDER, volume = 0.7, inicio = 0.3, tom = { 1.2, 1.3 }, some = { 0.7, 0.9 } },
	},
	trovaoCai = {
		{ id = TIMPANI, volume = 0.9, inicio = 0.1, tom = { 1.35, 1.35 } },
		{ id = TIMPANI, volume = 0.9, inicio = 0.1, tom = { 1.07, 1.07 }, atraso = 0.08 },
		{ id = TIMPANI, volume = 1.5, inicio = 0.1, tom = { 0.55, 0.55 }, atraso = 0.2 },
		{ id = ZAP, volume = 0.9, inicio = 0.2, tom = { 0.85, 0.85 }, atraso = 0.16 },
		{ id = THUNDER, volume = 1.5, inicio = 0.3, tom = { 1.05, 1.05 }, atraso = 0.2, some = { 1, 1 } },
		{ id = DEEP, volume = 0.6, tom = { 0.9, 0.9 }, atraso = 0.2 },
	},
	-- a final, na ordem em que acontecem
	bigornaSobe = {
		{ id = SLEDGE, volume = 0.9, tom = { 0.42, 0.42 } },
		{ id = BARREL, volume = 0.35, tom = { 0.5, 0.5 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.8, 0.8 } },
		{ id = DEEP, volume = 0.5, tom = { 1, 1 } },
	},
	nuvemForma = {
		{ id = THUNDER, volume = 1, inicio = 0.7, tom = { 0.8, 0.8 }, some = { 1.2, 0.9 } },
		{ id = GUST, volume = 0.5, inicio = 0.1, tom = { 0.7, 0.7 }, some = { 1.2, 0.5 } },
	},
	batidaTrovao1 = { { id = TIMPANI, volume = 1.5, inicio = 0.1, tom = { 0.75, 0.75 } }, { id = SLEDGE, volume = 0.4, tom = { 0.8, 0.8 } }, { id = ZAP, volume = 0.6, inicio = 0.2, tom = { 1, 1 }, atraso = 0.05 }, { id = THUNDER, volume = 0.9, inicio = 0.3, tom = { 1.2, 1.2 }, atraso = 0.05, some = { 0.2, 0.35 } } },
	batidaTrovao2 = { { id = TIMPANI, volume = 1.6, inicio = 0.1, tom = { 0.89, 0.89 } }, { id = SLEDGE, volume = 0.45, tom = { 0.88, 0.88 } }, { id = ZAP, volume = 0.65, inicio = 0.2, tom = { 1.05, 1.05 }, atraso = 0.05 }, { id = THUNDER, volume = 1, inicio = 0.3, tom = { 1.25, 1.25 }, atraso = 0.05, some = { 0.2, 0.35 } } },
	batidaTrovao3 = { { id = TIMPANI, volume = 1.8, inicio = 0.1, tom = { 1.12, 1.12 } }, { id = TIMPANI, volume = 1.4, inicio = 0.1, tom = { 0.56, 0.56 } }, { id = SLEDGE, volume = 0.5, tom = { 1, 1 } }, { id = ZAP, volume = 0.7, inicio = 0.2, tom = { 0.9, 0.9 }, atraso = 0.05 }, { id = THUNDER, volume = 1.2, inicio = 0.3, tom = { 1.1, 1.1 }, atraso = 0.05, some = { 0.5, 0.6 } } },
	raioNoMartelo = { -- la no alto a nuvem o acerta, e o rufo cresce ate a queda
		{ id = ZAP, volume = 1, inicio = 0.1, tom = { 0.7, 0.7 } },
		{ id = THUNDER, volume = 1.5, inicio = 0.3, tom = { 0.95, 0.95 }, some = { 0.5, 0.4 } },
		{ id = ROLL, volume = 1, inicio = 2.95, tom = { 1, 1 }, some = { 0.84, 0.06 } },
	},
	bigornaBate = { -- ferro com ferro: um unico toque que fica no ar
		{ id = SLEDGE, volume = 1.5, tom = { 0.5, 0.5 } },
		{ id = SLEDGE, volume = 0.8, tom = { 1, 1 } },
		{ id = BELL, volume = 0.5, inicio = 0.08, tom = { 1.1, 1.1 } },
		{ id = TIMPANI, volume = 1.6, inicio = 0.1, tom = { 0.5, 0.5 } },
		{ id = SUB, volume = 1.1, tom = { 0.7, 0.7 } },
		{ id = SUCK, volume = 0.5, inicio = 0.9, tom = { 1, 1 }, some = { 0.5, 0.1 } }, -- o ceu puxa o ar ate a resposta
	},
	bigornaParte = { -- o martelo do ceu
		{ id = TIMPANI, volume = 1.5, inicio = 0.1, tom = { 0.42, 0.42 } },
		{ id = BLAST, volume = 1.35, tom = { 0.6, 0.6 } },
		{ id = DEEP, volume = 0.75, tom = { 0.75, 0.75 } },
		{ id = ZAP, volume = 1, inicio = 0.1, tom = { 0.6, 0.6 } },
		{ id = THUNDER, volume = 1.9, inicio = 0.3, tom = { 0.85, 0.85 }, some = { 1.5, 1.4 } },
		{ id = SLEDGE, volume = 0.9, tom = { 0.4, 0.4 } },
		{ id = RUBBLE, volume = 0.35, inicio = 0.7, tom = { 0.95, 0.95 }, atraso = 0.7 },
	},
	-- Fogareu: ferro largo e pesado que corta com uma labareda atras; cada habilidade comeca num som de verdade do fogo (o fosforo, o fole, a fogueira)
	fogareu = {
		{ id = AIRCUT, volume = 1.1, inicio = 0.07, tom = { 0.48, 0.54 } },
		{ id = FLAME, volume = 1.2, inicio = 0.4, tom = { 0.78, 0.88 }, some = { 0.3, 0.35 } },
		{ id = GUST_LOW, volume = 0.5, inicio = 0.45, tom = { 1, 1.1 }, some = { 0.25, 0.25 } },
	},
	fogareuVolta = {
		{ id = AIRCUT, volume = 1.1, inicio = 0.07, tom = { 0.56, 0.62 } },
		{ id = FLAME, volume = 1.2, inicio = 0.4, tom = { 0.92, 1.02 }, some = { 0.3, 0.35 } },
		{ id = RINGING, volume = 0.22, inicio = 0.15, tom = { 0.66, 0.72 }, some = { 0.25, 0.3 } },
	},
	encontrao = { -- o ombro: placas de armadura, o corpo e o ar
		{ id = GUST, volume = 0.8, inicio = 0.55, tom = { 1, 1.1 }, some = { 0.25, 0.2 } },
		{ id = PLATE, volume = 0.8, inicio = 0.5, tom = { 0.85, 0.95 }, some = { 0.3, 0.25 } },
		{ id = BRASA.surda, inicio = 0.07, volume = 0.6, tom = { 0.8, 0.88 }, atraso = 0.05 },
		{ id = FLAME, volume = 0.9, inicio = 0.42, tom = { 1.05, 1.15 }, atraso = 0.05, some = { 0.25, 0.3 } },
	},
	fogareuCrava = { -- o salto: o ar e, 0.1 s depois, o chao
		{ id = AIRCUT, volume = 1.2, inicio = 0.07, tom = { 0.42, 0.46 } },
		{ id = BRASA.surda, inicio = 0.07, volume = 0.85, tom = { 0.6, 0.66 }, atraso = 0.08 },
		{ id = BLAST, volume = 1, tom = { 0.82, 0.88 }, atraso = 0.08, some = { 0.4, 0.5 } },
		{ id = FLAME, volume = 1.5, inicio = 0.42, tom = { 0.68, 0.74 }, atraso = 0.1, some = { 0.6, 0.5 } },
		{ id = RUBBLE, volume = 0.4, inicio = 0.05, tom = { 1, 1.1 }, atraso = 0.2 },
	},
	queima = { { id = SEAR, volume = 0.35, tom = { 1.3, 1.6 }, some = { 0.15, 0.25 } }, { id = FLAME, volume = 0.45, inicio = 0.42, tom = { 1.3, 1.5 }, some = { 0.12, 0.2 } } },
	queimaPega = { { id = BRASA.passa, volume = 0.9, inicio = 0.95, tom = { 1.5, 1.7 }, some = { 0.4, 0.3 } }, { id = FLAME, volume = 1, inicio = 0.42, tom = { 1, 1.15 }, some = { 0.4, 0.4 } } },
	brasaBranca = { -- o combo inteiro volta de uma vez
		{ id = SUCK, volume = 0.5, inicio = 1.3, tom = { 1, 1 }, some = { 0.1, 0.08 } },
		{ id = BLAST, volume = 1.7, tom = { 0.66, 0.7 }, atraso = 0.1, some = { 0.6, 0.6 } },
		{ id = BRASA.queima, inicio = 1.72, volume = 0.7, tom = { 0.95, 1 }, atraso = 0.1, some = { 1.1, 0.8 } },
		{ id = SUB, volume = 1, tom = { 0.62, 0.66 }, atraso = 0.1 },
	},
	riscaFosforo = {
		{ id = BRASA.fosforo, volume = 5, tom = { 0.8, 0.86 }, atraso = 0.16, some = { 0.2, 0.1 } },
		{ id = BRASA.fosforo, inicio = 4.38, volume = 6, tom = { 0.9, 0.96 }, atraso = 0.28, some = { 0.3, 0.15 } },
		{ id = FENIX.arrasta, volume = 0.8, inicio = 0.3, tom = { 1.1, 1.2 }, some = { 0.38, 0.1 } },
	},
	rastilhoCorre = { -- o pavio
		{ id = AIRCUT, volume = 0.8, inicio = 0.07, tom = { 0.52, 0.58 } },
		{ id = BRASA.fosforo, inicio = 5.36, volume = 6, tom = { 1.25, 1.35 }, some = { 0.4, 0.1 } },
		{ id = BRASA.passa, volume = 1, inicio = 1, tom = { 1.3, 1.4 }, some = { 0.36, 0.12 } },
	},
	rastilhoSobe = {
		{ id = BLAST, volume = 1.5, tom = { 0.74, 0.8 }, some = { 0.5, 0.6 } },
		{ id = BRASA.sobe, inicio = 1.12, volume = 2, tom = { 1, 1.06 }, some = { 1, 0.8 } },
		{ id = ROCK, volume = 0.55, inicio = 0.09, tom = { 0.76, 0.82 }, some = { 0.5, 0.4 } },
		{ id = RUBBLE, volume = 0.45, inicio = 0.05, tom = { 0.9, 0.96 }, atraso = 0.3 },
	},
	brasaJunta = {
		{ id = SUCK, volume = 0.45, inicio = 1, tom = { 1.1, 1.15 }, some = { 0.3, 0.1 } },
		{ id = FLAME, volume = 0.9, inicio = 0.25, tom = { 0.72, 0.78 }, some = { 0.3, 0.2 } },
	},
	fogueiraCarga = {
		{ id = SUCK, volume = 0.6, inicio = 0.85, tom = { 1, 1 }, some = { 0.55, 0.1 } },
		{ id = BRASA.vento, volume = 4, inicio = 1.5, tom = { 1, 1.1 }, some = { 0.5, 0.2 } },
		{ id = RINGING, volume = 0.28, inicio = 0.15, tom = { 0.6, 0.64 }, some = { 0.35, 0.3 } },
	},
	fogueira = {
		{ id = BRASA.surda, inicio = 0.07, volume = 0.85, tom = { 0.55, 0.6 } },
		{ id = BLAST, volume = 1.5, tom = { 0.68, 0.74 }, some = { 0.6, 0.6 } },
		{ id = BRASA.ronca, inicio = 0.48, volume = 1.5, tom = { 1, 1.05 }, some = { 1.1, 0.9 } },
		{ id = SPLINTER, volume = 0.5, inicio = 0.45, tom = { 0.8, 0.86 }, atraso = 0.06, some = { 0.8, 0.5 } },
		{ id = DEEP_LONG, volume = 0.6, tom = { 0.9, 0.9 } },
	},
	braseiroLanca = {
		{ id = BRASA.algema, volume = 0.25, tom = { 0.8, 0.86 }, some = { 0.25, 0.2 } },
		{ id = BRASA.passa, volume = 1.3, inicio = 0.95, tom = { 1.05, 1.15 }, some = { 0.6, 0.4 } },
		{ id = FLAME, volume = 1, inicio = 0.42, tom = { 1, 1.1 }, some = { 0.35, 0.3 } },
	},
	braseiroFecha = {
		{ id = ROCKS, volume = 0.5, tom = { 1, 1.1 }, some = { 0.35, 0.3 } },
		{ id = BRASA.algema, volume = 0.4, tom = { 0.62, 0.68 }, atraso = 0.08, some = { 0.9, 0.5 } },
		{ id = SLEDGE, outros = SLEDGES, volume = 0.45, tom = { 0.6, 0.66 }, atraso = 0.24 },
		{ id = CHAIN_HIT, volume = 0.5, tom = { 0.66, 0.7 }, atraso = 0.24, some = { 0.5, 0.5 } },
		{ id = FLAME, volume = 1.2, inicio = 0.42, tom = { 0.8, 0.86 }, atraso = 0.26, some = { 0.5, 0.4 } },
	},
	foleSopra = { { id = GUST_LOW, volume = 0.5, inicio = 0.3, tom = { 1.1, 1.2 }, some = { 0.3, 0.2 } }, { id = FLAME, volume = 0.8, inicio = 0.36, tom = { 0.9, 1 }, some = { 0.3, 0.3 } } },
	braseiroAbre = {
		{ id = BLAST, volume = 0.9, tom = { 1, 1.08 }, some = { 0.4, 0.4 } },
		{ id = BRASA.algema, volume = 0.32, tom = { 0.9, 1 }, some = { 0.8, 0.5 } },
		{ id = GROAN, volume = 0.3, tom = { 0.8, 0.86 }, some = { 0.35, 0.3 } },
	},
	girandola1 = { { id = AIRCUT, volume = 1.1, inicio = 0.07, tom = { 0.5, 0.5 } }, { id = BRASA.passa, volume = 1.1, inicio = 0.95, tom = { 1.1, 1.1 }, some = { 0.4, 0.3 } } },
	girandola2 = { { id = AIRCUT, volume = 1.15, inicio = 0.07, tom = { 0.58, 0.58 } }, { id = BRASA.passa, volume = 1.2, inicio = 0.95, tom = { 1.25, 1.25 }, some = { 0.35, 0.3 } }, { id = FLAME, volume = 0.9, inicio = 0.4, tom = { 0.95, 0.95 }, some = { 0.25, 0.3 } } },
	girandola3 = { { id = AIRCUT, volume = 1.2, inicio = 0.07, tom = { 0.68, 0.68 } }, { id = BRASA.passa, volume = 1.3, inicio = 0.95, tom = { 1.42, 1.42 }, some = { 0.3, 0.3 } }, { id = FLAME, volume = 1.1, inicio = 0.4, tom = { 1.1, 1.1 }, some = { 0.25, 0.3 } } },
	girandolaFim = {
		{ id = BRASA.surda, inicio = 0.07, volume = 0.9, tom = { 0.56, 0.6 } },
		{ id = BLAST, volume = 1.5, tom = { 0.7, 0.76 }, some = { 0.5, 0.6 } },
		{ id = BRASA.queima, inicio = 1.72, volume = 0.65, tom = { 1, 1.06 }, some = { 0.9, 0.7 } },
		{ id = RUBBLE, volume = 0.45, inicio = 0.05, tom = { 0.92, 1 }, atraso = 0.25 },
	},
	-- Dia em Chamas: a volta que se acende e corre, o calor puxado como um folego, o silencio, e o corte que e um so estrondo
	diaCorre = {
		{ id = BRASA.surda, inicio = 0.07, volume = 0.7, tom = { 0.66, 0.7 } },
		{ id = BRASA.passa, volume = 1.5, inicio = 0.95, tom = { 1, 1.05 }, some = { 0.6, 0.4 } },
		{ id = FLAME, volume = 1.3, inicio = 0.42, tom = { 0.76, 0.82 }, some = { 0.5, 0.4 } },
	},
	diaPrende = {
		{ id = FLAME, volume = 1.3, inicio = 0.4, tom = { 0.7, 0.7 }, some = { 0.6, 0.5 } },
		{ id = DEEP_LONG, volume = 0.5, tom = { 0.8, 0.8 } },
	},
	diaLamina = { -- o aco que canta diante do rosto
		{ id = SHING, volume = 0.5, inicio = 0.08, tom = { 0.62, 0.62 }, some = { 0.5, 0.9 } },
		{ id = BRASA.fosforo, inicio = 5.36, volume = 5, tom = { 0.8, 0.8 }, some = { 0.5, 0.3 } },
	},
	diaCrava = {
		{ id = BRASA.surda, inicio = 0.07, volume = 0.9, tom = { 0.52, 0.52 } },
		{ id = SLEDGE, outros = SLEDGES, volume = 0.5, tom = { 0.5, 0.54 } },
		{ id = ROCK, volume = 0.6, inicio = 0.09, tom = { 0.76, 0.76 }, some = { 0.5, 0.4 } },
	},
	diaCirculo = {
		{ id = BRASA.ronca, inicio = 0.48, volume = 1.6, tom = { 0.9, 0.9 }, some = { 1.1, 0.9 } },
		{ id = BRASA.passa, volume = 1.2, inicio = 0.7, tom = { 0.8, 0.8 }, some = { 0.9, 0.5 } },
		{ id = FENIX.lava, volume = 0.35, inicio = 1, tom = { 1, 1 }, some = { 1.6, 0.5 } },
	},
	diaPuxa = {
		{ id = SUCK_BIG, volume = 0.9, inicio = 1.15, tom = { 1, 1 }, some = { 1, 0.06 } },
		{ id = BRASA.vento, volume = 4.5, inicio = 1.5, tom = { 0.8, 0.8 }, some = { 0.9, 0.15 } },
		{ id = RINGING, volume = 0.3, inicio = 0.15, tom = { 0.5, 0.5 }, some = { 0.8, 0.3 } },
	},
	diaArranca = {
		{ id = DRAW, volume = 1, tom = { 0.7, 0.7 } },
		{ id = BLAST, volume = 1.1, tom = { 0.9, 0.9 }, some = { 0.4, 0.4 } },
		{ id = SEAR, volume = 0.6, tom = { 0.8, 0.8 }, some = { 0.6, 0.5 } },
	},
	diaSobe = {
		{ id = BRASA.sobe, inicio = 1, volume = 2.2, tom = { 0.8, 0.8 }, some = { 1, 0.24 } },
		{ id = FENIX.lava, volume = 0.4, inicio = 1, tom = { 1.35, 1.35 }, some = { 1, 0.2 } },
		{ id = BELL, volume = 0.3, inicio = 0.1, tom = { 0.5, 0.5 }, some = { 0.9, 0.3 } },
	},
	diaCorta = {
		{ id = AIRCUT, volume = 1.5, inicio = 0.07, tom = { 0.36, 0.36 } },
		{ id = BLAST, volume = 2.1, tom = { 0.56, 0.56 }, some = { 0.8, 0.9 } },
		{ id = BRASA.ronca, inicio = 0.48, volume = 1.9, tom = { 0.8, 0.8 }, some = { 1.6, 1.4 } },
		{ id = SUB, volume = 1.2, tom = { 0.5, 0.5 } },
	},
	diaFenda = {
		{ id = RINGING, volume = 0.5, inicio = 0.15, tom = { 0.44, 0.44 }, some = { 0.8, 1.2 } },
		{ id = ROCKS, volume = 0.7, tom = { 0.72, 0.72 }, atraso = 0.06 },
		{ id = RUBBLE, volume = 0.5, inicio = 0.7, tom = { 0.85, 0.85 }, atraso = 0.7 },
	},
	acertoFogareu = { -- ferro largo: o baque primeiro, a carne que chia depois
		{ id = BONE, outros = BONES, volume = 1.5, tom = { 0.7, 0.8 } },
		{ id = FLESH, outros = FLESHES, volume = 1.8, inicio = 0.07, tom = { 0.72, 0.8 } },
		{ id = FLAME, volume = 0.9, inicio = 0.44, tom = { 1.1, 1.25 }, some = { 0.2, 0.25 } },
	},
	acertoFogareuForte = {
		{ id = BRASA.surda, inicio = 0.07, volume = 0.65, tom = { 0.7, 0.76 } },
		{ id = SUB, volume = 1, tom = { 0.72, 0.8 } },
		{ id = CRACK, volume = 0.8, inicio = 0.06, tom = { 0.68, 0.76 } },
		{ id = FLAME, volume = 1.3, inicio = 0.44, tom = { 0.86, 0.96 }, some = { 0.35, 0.35 } },
	},
	acertoMartelo = { -- pancada: osso, pele de tambor e um estalo eletrico
		{ id = TIMPANI, volume = 0.9, inicio = 0.1, tom = { 0.95, 1.1 } },
		{ id = BONE, outros = BONES, volume = 1.5, tom = { 0.75, 0.85 } },
		{ id = SLEDGE, outros = SLEDGES, volume = 0.3, tom = { 0.7, 0.8 }, some = { 0.12, 0.15 } },
		{ id = ZAP_DRY, volume = 0.35, tom = { 1.1, 1.3 } },
	},
	acertoMarteloForte = {
		{ id = TIMPANI, volume = 1.3, inicio = 0.1, tom = { 0.62, 0.7 } },
		{ id = SUB, volume = 1, tom = { 0.72, 0.8 } },
		{ id = CRACK, volume = 0.8, inicio = 0.06, tom = { 0.7, 0.8 } },
		{ id = SLEDGE, outros = SLEDGES, volume = 0.45, tom = { 0.55, 0.62 }, some = { 0.2, 0.25 } },
		{ id = ZAP_DRY, volume = 0.6, tom = { 0.85, 0.95 } },
	},
	-- acertos
	acertoFoice = { -- corte comprido: a carne abre e a lamina continua cantando
		{ id = FLESH, outros = FLESHES, volume = 2.8, inicio = 0.07, tom = { 0.82, 0.92 } },
		{ id = BONE, outros = BONES, volume = 1.2, tom = { 0.85, 0.95 } },
		{ id = RINGING, volume = 0.3, inicio = 0.2, tom = { 1.05, 1.2 }, some = { 0.2, 0.35 } },
		{ id = THWACK, volume = 0.3, inicio = 0.05, tom = { 0.95, 1.1 }, some = { 0.15, 0.12 } },
	},
	acertoFoiceForte = {
		{ id = FLESH, outros = FLESHES, volume = 2.8, inicio = 0.07, tom = { 0.66, 0.74 } },
		{ id = CRACK, volume = 0.8, inicio = 0.06, tom = { 0.75, 0.85 } },
		{ id = SUB, volume = 1, tom = { 0.8, 0.86 } },
		{ id = BELL, volume = 0.28, inicio = 0.06, tom = { 0.6, 0.6 }, some = { 0.6, 0.7 } },
	},
	acertoTesoura = { -- as laminas fecham em cima do alvo
		{ id = STAB, outros = STABS, volume = 2.1, tom = { 1, 1.15 } },
		{ id = QUICK, outros = QUICKS, volume = 1.3, inicio = 0.1, tom = { 1.05, 1.25 } },
		{ id = BONE, outros = BONES, volume = 1, tom = { 1.1, 1.25 } },
		{ id = THWACK, volume = 0.22, inicio = 0.05, tom = { 1.3, 1.5 }, some = { 0.12, 0.1 } },
	},
	acertoTesouraForte = {
		{ id = FLESH, outros = FLESHES, volume = 2.7, inicio = 0.07, tom = { 0.75, 0.85 } },
		{ id = SNIP, outros = SNIPS, volume = 1.1, tom = { 0.74, 0.8 } },
		{ id = CRACK, volume = 0.8, inicio = 0.06, tom = { 0.85, 0.95 } },
		{ id = SUB, volume = 0.9, tom = { 0.88, 0.95 } },
	},
	acerto = {
		{ id = FLESH, outros = FLESHES, volume = 2.8, inicio = 0.07, tom = { 0.95, 1.12 } },
		{ id = BONE, outros = BONES, volume = 1.7, tom = { 0.95, 1.1 } },
		{ id = THWACK, volume = 0.38, inicio = 0.05, tom = { 1.05, 1.25 }, some = { 0.15, 0.12 } },
	},
	acertoForte = {
		{ id = FLESH, outros = FLESHES, volume = 2.8, inicio = 0.07, tom = { 0.75, 0.85 } },
		{ id = CRACK, volume = 0.8, inicio = 0.06, tom = { 0.8, 0.9 } },
		{ id = SUB, volume = 0.9, tom = { 0.85, 0.95 } },
		{ id = THWACK, volume = 0.5, inicio = 0.05, tom = { 0.8, 0.9 }, some = { 0.3, 0.2 } },
	},
	acertoFaca = {
		{ id = STAB, outros = STABS, volume = 2.3, tom = { 1, 1.2 } },
		{ id = BONE, outros = BONES, volume = 1.3, tom = { 1.2, 1.35 } },
		{ id = THWACK, volume = 0.25, inicio = 0.05, tom = { 1.3, 1.5 }, some = { 0.12, 0.1 } },
	},
	acertoPesado = { -- machado: a pedra, o osso e o chao
		{ id = AXE, outros = AXES, volume = 0.42, tom = { 0.8, 0.9 }, some = { 0.3, 0.3 } },
		{ id = SUB, volume = 1.1, tom = { 0.7, 0.78 } },
		{ id = CRACK, volume = 1, inicio = 0.06, tom = { 0.65, 0.75 } },
		{ id = FLAME, volume = 0.8, inicio = 0.45, tom = { 0.9, 1 }, some = { 0.3, 0.3 } },
	},
	acertoMagia = {
		{ id = POOF_DRY, volume = 1.6, tom = { 1, 1.15 } },
		{ id = GLOW, volume = 2.4, inicio = 0.05, tom = { 1.1, 1.3 }, some = { 0.5, 0.4 } },
		{ id = BONE, outros = BONES, volume = 0.5, tom = { 1, 1.1 } },
	},
	acertoMagiaForte = {
		{ id = POOF_DRY, volume = 1.4, tom = { 0.75, 0.85 } },
		{ id = BLAST, volume = 1.5, tom = { 1.2, 1.3 }, some = { 0.5, 0.5 } },
		{ id = SEAR, volume = 1, tom = { 0.95, 1.05 }, some = { 0.6, 0.4 } },
		{ id = SUB, volume = 0.45, tom = { 0.9, 1 } },
	},
	acertoAlma = {
		{ id = POOF, volume = 1.1, tom = { 0.75, 0.85 } },
		{ id = CRACK, volume = 0.6, inicio = 0.06, tom = { 1, 1.15 } },
		{ id = WHISPER, outros = WHISPERS, volume = 0.9, inicio = 0.1, tom = { 1.1, 1.3 }, some = { 0.25, 0.3 } },
	},
	acertoAlmaForte = {
		{ id = POOF, volume = 1.5, tom = { 0.55, 0.62 } },
		{ id = CRACKS, volume = 2, inicio = 0.3, tom = { 0.85, 0.95 }, some = { 0.5, 0.4 } },
		{ id = SUB, volume = 0.6, tom = { 0.75, 0.85 } },
		{ id = WHISPER, outros = WHISPERS, volume = 1.5, inicio = 0.1, tom = { 0.75, 0.85 }, some = { 0.5, 0.5 } },
	},
	ferido = {
		{ id = PUNCH, outros = PUNCHES, volume = 1.8, inicio = 0.2, tom = { 0.9, 1 }, some = { 0.3, 0.25 } },
		{ id = THWACK, volume = 0.3, inicio = 0.05, tom = { 0.75, 0.85 }, some = { 0.2, 0.15 } },
		{ id = BONE, outros = BONES, volume = 1.3, tom = { 0.75, 0.85 } },
	},
	queda = {
		{ id = THUD, volume = 1, inicio = 0.05, tom = { 0.85, 0.95 } },
		{ id = BONE, outros = BONES, volume = 1.2, tom = { 0.7, 0.8 } },
		{ id = SCUFF, volume = 1.4, inicio = 0.88, tom = { 0.8, 0.9 }, atraso = 0.05, some = { 0.3, 0.3 } },
	},
	dash = {
		{ id = GUST, volume = 0.5, inicio = 0.55, tom = { 1.5, 1.7 } },
		{ id = ZIP, volume = 0.3, inicio = 0.28, tom = { 0.85, 1 } },
	},
	soco = {
		{ id = AIRCUT, volume = 0.8, inicio = 0.06, tom = { 0.6, 0.7 } },
		{ id = GUST, volume = 0.35, inicio = 0.62, tom = { 1.4, 1.6 }, some = { 0.15, 0.2 } },
	},
	aviso = { -- o golpe forte vem ai: um fio que canta e um sopro que sobe
		{ id = METAL, volume = 0.3, inicio = 0.05, tom = { 0.7, 0.75 } },
		{ id = SHING, volume = 0.3, inicio = 0.08, tom = { 1.35, 1.45 }, some = { 0.25, 0.3 } },
		{ id = SUCK, volume = 0.25, inicio = 1.05, tom = { 1.2, 1.2 }, some = { 0.35, 0.15 } },
	},
	carga = {
		{ id = CHARGE, volume = 0.5, tom = { 1.2, 1.2 } },
		{ id = METAL, volume = 0.25, inicio = 0.05, tom = { 1, 1 } },
	},
	cargaVortice = {
		{ id = SUCK, volume = 0.45, inicio = 0.85, tom = { 1, 1 }, some = { 0.6, 0.15 } },
		{ id = CHARGE, volume = 0.45, tom = { 1.55, 1.55 } },
		{ id = METAL, volume = 0.25, inicio = 0.05, tom = { 0.85, 0.85 } },
	},
	vortice = {
		{ id = DEEP_LONG, volume = 0.45, tom = { 1.1, 1.1 } },
		{ id = LUNGE, volume = 0.6, tom = { 0.6, 0.6 } },
		{ id = ZIP, volume = 0.5, inicio = 0.28, tom = { 0.55, 0.55 }, some = { 0.5, 0.7 } },
		{ id = BOOM, volume = 0.5, tom = { 0.42, 0.42 } },
	},
	estocada = { -- lanca: o ar abre na ponta
		{ id = AIRCUT, volume = 0.65, inicio = 0.07, tom = { 1.25, 1.45 } },
		{ id = GUST, volume = 0.4, inicio = 0.68, tom = { 1.7, 1.9 } },
		{ id = ZING, volume = 0.3, inicio = 0.1, tom = { 1.3, 1.5 }, some = { 0.1, 0.15 } },
	},
	machado = { -- pesado, com fogo atras da lamina
		{ id = GUST_LOW, volume = 0.9, inicio = 0.45, tom = { 0.95, 1.05 } },
		{ id = FLAME, volume = 1.2, inicio = 0.35, tom = { 0.85, 0.95 } },
		{ id = BLADE, volume = 0.22, tom = { 0.55, 0.6 } },
	},
	orbe = {
		{ id = POOF, volume = 1.3, tom = { 1.15, 1.3 } },
		{ id = DUST, volume = 1.2, inicio = 0.15, tom = { 1.2, 1.35 }, some = { 0.35, 0.35 } },
	},
	orbeAlma = {
		{ id = POOF, volume = 0.9, tom = { 0.7, 0.8 } },
		{ id = WHISPER, outros = WHISPERS, volume = 1.3, inicio = 0.12, tom = { 1, 1.2 }, some = { 0.4, 0.35 } },
	},
	terremoto = {
		{ id = BLAST, volume = 1.2, tom = { 0.8, 0.85 }, some = { 0.6, 0.6 } },
		{ id = ROCK, volume = 0.35, inicio = 0.09, tom = { 0.8, 0.9 }, some = { 0.5, 0.4 } },
		{ id = DEEP_LONG, volume = 0.5, tom = { 1, 1 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.9, 0.9 } },
		{ id = RUBBLE, volume = 0.4, inicio = 0.05, tom = { 1, 1 } },
	},
	-- cargas: o que se ouve enquanto a skill e preparada
	cargaFaca = {
		{ id = ZING, volume = 1, inicio = 0.08, tom = { 1.1, 1.2 } },
		{ id = FLAME, volume = 0.7, inicio = 0.3, tom = { 1.1, 1.2 }, some = { 0.3, 0.25 } },
	},
	cargaVento = {
		{ id = GUST, volume = 0.45, inicio = 0.3, tom = { 0.9, 1 } },
		{ id = ZING, volume = 0.6, inicio = 0.08, tom = { 0.9, 1 } },
	},
	cargaSol = {
		{ id = FLAME, volume = 1.3, inicio = 0.3, tom = { 0.7, 0.75 } },
		{ id = SHING, volume = 0.14, inicio = 0.08, tom = { 0.6, 0.65 }, some = { 0.3, 0.4 } },
		{ id = SUCK, volume = 0.3, inicio = 0.85, tom = { 1, 1 }, some = { 0.6, 0.15 } },
	},
	cargaMagia = {
		{ id = TWIRL, volume = 1.1, inicio = 0.12, tom = { 0.9, 1 }, some = { 0.7, 0.4 } },
		{ id = SUCK, volume = 0.35, inicio = 0.85, tom = { 1, 1 }, some = { 0.6, 0.15 } },
	},
	cargaAlma = {
		{ id = WHISPER, outros = WHISPERS, volume = 1.7, inicio = 0.1, tom = { 0.7, 0.8 }, some = { 1, 0.5 } },
		{ id = SUCK, volume = 0.35, inicio = 0.85, tom = { 0.9, 0.9 }, some = { 0.6, 0.15 } },
	},
	-- lanca
	furacao = {
		{ id = GUST_LOW, volume = 1.1, inicio = 0.4, tom = { 0.8, 0.8 } },
		{ id = GUST, volume = 0.8, inicio = 0.5, tom = { 1.1, 1.1 }, atraso = 0.25 },
		{ id = GUST_LOW, volume = 0.6, inicio = 0.45, tom = { 1.2, 1.2 }, atraso = 0.55 },
		{ id = DEEP_LONG, volume = 0.4, tom = { 1.1, 1.1 } },
	},
	falcao = {
		{ id = SCREECH, volume = 1.4, tom = { 1.05, 1.1 } },
		{ id = WINGS, volume = 0.3, inicio = 0.22, tom = { 1.1, 1.1 }, some = { 0.8, 0.3 } },
	},
	agulhas = { -- oito pontas de vento, juntas
		{ id = FLICK, outros = FLICKS, volume = 1.4, tom = { 1.2, 1.3 } },
		{ id = BEAM, volume = 0.4, inicio = 0.2, tom = { 1.3, 1.3 }, some = { 0.5, 0.3 } },
		{ id = FLICK, outros = FLICKS, volume = 1.4, tom = { 1.3, 1.4 }, atraso = 0.1 },
		{ id = FLICK, outros = FLICKS, volume = 1.4, tom = { 1.4, 1.5 }, atraso = 0.2 },
	},
	-- cajado
	magia = {
		{ id = COMET, volume = 0.75, inicio = 0.55, tom = { 1, 1 }, some = { 0.9, 0.6 } },
		{ id = DUST, volume = 1, inicio = 0.15, tom = { 0.9, 0.9 }, some = { 0.8, 0.5 } },
		{ id = DEEP, volume = 0.35, tom = { 1.2, 1.2 } },
	},
	magiaLeve = {
		{ id = BEAM, volume = 0.45, inicio = 0.15, tom = { 0.9, 0.95 }, some = { 0.6, 0.4 } },
		{ id = DUST, volume = 1.2, inicio = 0.15, tom = { 1, 1.1 }, some = { 0.7, 0.5 } },
	},
	-- Cajado Astral. Saturno: a poeira se junta, ele rola raspando o chao (a quebra e planetaBate)
	saturnoCarga = {
		{ id = TWIRL, volume = 1, inicio = 0.12, tom = { 0.7, 0.75 }, some = { 0.7, 0.4 } },
		{ id = GUST_LOW, volume = 0.6, inicio = 0.05, tom = { 0.7, 0.75 }, some = { 0.6, 0.3 } },
		{ id = GLOW, volume = 1.6, inicio = 0.05, tom = { 0.6, 0.65 } },
	},
	saturnoRola = {
		{ id = COMET, volume = 0.9, inicio = 0.5, tom = { 0.72, 0.78 }, some = { 0.7, 0.5 } },
		{ id = RASP, volume = 0.8, tom = { 0.5, 0.55 }, atraso = 0.1, some = { 0.5, 0.3 } },
		{ id = ROCKS, volume = 0.5, tom = { 0.8, 0.85 }, atraso = 0.1 },
		{ id = DEEP, volume = 0.5, tom = { 0.9, 0.95 } },
	},
	-- Supernova: puxa o ar, cala por um instante e rompe
	supernovaCarga = {
		{ id = FLAME, volume = 0.9, inicio = 0.4, tom = { 0.7, 0.75 }, some = { 0.4, 0.3 } },
		{ id = SUCK, volume = 1, inicio = 0.68, tom = { 1, 1 }, some = { 0.74, 0.06 } },
		{ id = GLOW, volume = 1.6, inicio = 0.05, tom = { 0.8, 0.8 }, atraso = 0.3 },
	},
	supernovaCala = { { id = DUST, volume = 0.5, inicio = 0.15, tom = { 1.6, 1.6 }, some = { 0.1, 0.05 } } },
	supernova = {
		{ id = BLAST, volume = 2.2, tom = { 0.6, 0.64 } },
		{ id = SUB, volume = 1.2, tom = { 0.58, 0.62 } },
		{ id = DEEP_LONG, volume = 0.8, tom = { 0.7, 0.7 } },
		{ id = THUNDER, volume = 1.2, inicio = 0.1, tom = { 0.8, 0.84 }, some = { 1, 1.2 } },
		{ id = RINGING, volume = 0.5, inicio = 0.18, tom = { 0.5, 0.54 }, some = { 0.9, 1 } },
		{ id = DUST, volume = 1.3, inicio = 0.15, tom = { 0.7, 0.75 }, atraso = 0.2, some = { 1, 0.7 } },
	},
	buracoSolta = {
		{ id = ZIP, volume = 0.6, inicio = 0.1, tom = { 0.6, 0.65 } },
		{ id = BEAM, volume = 0.5, inicio = 0.15, tom = { 0.6, 0.65 }, some = { 0.5, 0.3 } },
	},
	buracoAbre = { -- um grave que nao larga, e tudo sendo sugado
		{ id = DEEP_LONG, volume = 1, tom = { 0.5, 0.52 }, some = { 2.4, 0.7 } },
		{ id = SUCK_BIG, volume = 0.5, inicio = 0.3, tom = { 0.7, 0.7 }, some = { 2.5, 0.4 } },
		{ id = BOOM, volume = 0.6, tom = { 0.36, 0.38 } },
		{ id = WHISPER, outros = WHISPERS, volume = 0.5, inicio = 0.1, tom = { 0.5, 0.55 }, atraso = 0.4, some = { 1.2, 0.8 } },
	},
	buracoFecha = {
		{ id = BOOM, volume = 0.8, tom = { 0.5, 0.52 } },
		{ id = GLASS, volume = 0.6, tom = { 0.6, 0.64 } },
		{ id = SEAR, volume = 1, tom = { 1.1, 1.1 } },
	},
	-- Sagitario: cada estrela do arco acende, a corda range, as tres flechas sobem de tom e a ultima demora
	arcoForma = {
		{ id = GLOW, volume = 2, inicio = 0.05, tom = { 1.1, 1.1 } },
		{ id = GLOW, volume = 2, inicio = 0.05, tom = { 1.4, 1.4 }, atraso = 0.1 },
		{ id = GLOW, volume = 2, inicio = 0.05, tom = { 1.75, 1.75 }, atraso = 0.2 },
		{ id = STRAIN, volume = 0.6, tom = { 1.1, 1.15 }, atraso = 0.12, some = { 0.25, 0.1 } },
	},
	arcoPuxa = { { id = DUST, volume = 0.5, inicio = 0.15, tom = { 1.4, 1.5 }, some = { 0.2, 0.2 } } },
	flecha1 = { { id = BOW, outros = BOWS, volume = 1.3, tom = { 1.1, 1.15 } }, { id = ZING, volume = 0.5, inicio = 0.08, tom = { 1.2, 1.2 } }, { id = SEAR, volume = 0.9, tom = { 1.3, 1.3 }, atraso = 0.06 } },
	flecha2 = { { id = BOW, outros = BOWS, volume = 1.3, tom = { 1.1, 1.15 } }, { id = ZING, volume = 0.5, inicio = 0.08, tom = { 1.35, 1.35 } }, { id = SEAR, volume = 0.95, tom = { 1.45, 1.45 }, atraso = 0.06 } },
	flecha3 = { { id = BOW, outros = BOWS, volume = 1.3, tom = { 1.1, 1.15 } }, { id = ZING, volume = 0.5, inicio = 0.08, tom = { 1.5, 1.5 } }, { id = SEAR, volume = 1, tom = { 1.6, 1.6 }, atraso = 0.06 } },
	arcoCarrega = {
		{ id = STRAIN, volume = 1, tom = { 0.75, 0.8 }, some = { 0.36, 0.06 } },
		{ id = SUCK, volume = 0.5, inicio = 1.03, tom = { 1, 1 }, some = { 0.4, 0.05 } },
		{ id = TWIRL, volume = 0.8, inicio = 0.12, tom = { 1.2, 1.2 }, some = { 0.35, 0.1 } },
	},
	flechaFim = {
		{ id = BOW, outros = BOWS, volume = 1.8, tom = { 0.7, 0.75 } },
		{ id = AIRCUT, volume = 1, inicio = 0.07, tom = { 0.6, 0.64 } },
	},
	signo = { -- o signo se acende: sino e vidro em cima da pancada
		{ id = BLAST, volume = 1.5, tom = { 0.8, 0.84 }, some = { 0.6, 0.5 } },
		{ id = SUB, volume = 1, tom = { 0.7, 0.74 } },
		{ id = BELL, volume = 0.5, inicio = 0.06, tom = { 1.25, 1.25 }, some = { 0.9, 0.9 } },
		{ id = GLASS, volume = 0.6, tom = { 0.9, 0.95 }, atraso = 0.03 },
		{ id = GLOW, volume = 2.4, inicio = 0.05, tom = { 1.3, 1.3 }, atraso = 0.08 },
		{ id = GLOW, volume = 2.4, inicio = 0.05, tom = { 1.75, 1.75 }, atraso = 0.2 },
	},
	estrelas = { -- as linhas acendem uma depois da outra
		{ id = BEAM, volume = 0.6, inicio = 0.2, tom = { 1.2, 1.2 } },
		{ id = SEAR, volume = 1.2, tom = { 1.2, 1.2 }, atraso = 0.1 },
		{ id = GLOW, volume = 2.6, inicio = 0.05, tom = { 1.3, 1.3 }, atraso = 0.2 },
		{ id = GLOW, volume = 2.6, inicio = 0.05, tom = { 1.6, 1.6 }, atraso = 0.35 },
	},
	-- Voo da Fenix: cada corte leva uma labareda; o fogo cresce por 2 s ate o grito; ela bate as asas, mergulha (chega em 0.75 s) e explode
	corteFogo = {
		{ id = AIRCUT, volume = 1, inicio = 0.07, tom = { 0.62, 0.7 } },
		{ id = FLAME, volume = 1.5, inicio = 0.4, tom = { 0.9, 1.05 }, some = { 0.45, 0.4 } },
		{ id = GUST, volume = 0.5, inicio = 0.6, tom = { 1, 1.1 }, some = { 0.3, 0.3 } },
	},
	-- Sentenca: o sino do julgamento, aco gigante cravando na pedra e fogo
	vereditoCarga = {
		{ id = FLAME, volume = 1.5, inicio = 0.3, tom = { 0.58, 0.62 }, some = { 0.5, 0.3 } },
		{ id = RINGING, volume = 0.3, inicio = 0.15, tom = { 0.72, 0.76 }, some = { 0.4, 0.3 } },
		{ id = SUCK, volume = 0.45, inicio = 0.85, tom = { 1, 1 }, some = { 0.58, 0.1 } },
	},
	veredito = {
		{ id = AIRCUT, volume = 1.3, inicio = 0.1, tom = { 0.46, 0.5 } },
		{ id = BLAST, volume = 1.7, tom = { 0.7, 0.75 }, some = { 0.6, 0.6 } },
		{ id = FLAME, volume = 1.9, inicio = 0.42, tom = { 0.66, 0.7 }, some = { 0.8, 0.6 } },
		{ id = ROCK, volume = 0.5, inicio = 0.09, tom = { 0.75, 0.8 }, some = { 0.5, 0.4 } },
		{ id = BELL, volume = 0.5, inicio = 0.1, tom = { 0.74, 0.74 }, some = { 0.5, 1.3 } },
		{ id = RUBBLE, volume = 0.4, inicio = 0.05, tom = { 0.95, 1 }, atraso = 0.25 },
	},
	tribunalCarga = {
		{ id = COMET, volume = 1.1, inicio = 0.25, tom = { 0.95, 1 }, some = { 0.5, 0.15 } },
		{ id = FLAME, volume = 1.1, inicio = 0.3, tom = { 0.7, 0.75 } },
		{ id = RINGING, volume = 0.25, inicio = 0.15, tom = { 0.9, 1 }, some = { 0.4, 0.3 } },
	},
	tribunal = {
		{ id = SLEDGE, outros = SLEDGES, volume = 0.5, tom = { 0.62, 0.7 } },
		{ id = SLEDGE, outros = SLEDGES, volume = 0.4, tom = { 0.78, 0.86 }, atraso = 0.04 },
		{ id = SLEDGE, outros = SLEDGES, volume = 0.35, tom = { 0.7, 0.9 }, atraso = 0.09 },
		{ id = BLAST, volume = 1.5, tom = { 0.76, 0.8 }, some = { 0.5, 0.6 } },
		{ id = DEEP_LONG, volume = 0.6, tom = { 0.9, 0.9 } },
		{ id = BELL, volume = 0.7, inicio = 0.1, tom = { 0.58, 0.58 }, some = { 0.9, 1.8 } },
		{ id = FLAME, volume = 1.4, inicio = 0.42, tom = { 0.7, 0.75 }, atraso = 0.06, some = { 0.9, 0.6 } },
	},
	carcere = {
		{ id = DRAW, volume = 0.6, tom = { 0.75, 0.8 } },
		{ id = FLAME, volume = 1.3, inicio = 0.42, tom = { 0.95, 1.05 }, some = { 0.4, 0.3 } },
		{ id = ROCKS, volume = 0.5, tom = { 1.1, 1.2 }, some = { 0.4, 0.3 } },
	},
	carcereFecha = {
		{ id = SLEDGE, outros = SLEDGES, volume = 0.45, tom = { 0.95, 1.05 } },
		{ id = CHAIN_HIT, volume = 0.6, tom = { 0.72, 0.76 }, some = { 0.5, 0.5 } },
		{ id = SHING, volume = 0.3, inicio = 0.08, tom = { 0.7, 0.75 }, some = { 0.4, 0.6 } },
	},
	pena = {
		{ id = BLAST, volume = 1.9, tom = { 0.62, 0.66 }, some = { 0.6, 0.7 } },
		{ id = FLAME, volume = 1.9, inicio = 0.42, tom = { 0.62, 0.66 }, some = { 0.8, 0.6 } },
		{ id = SUB, volume = 1, tom = { 0.6, 0.64 } },
		{ id = SLEDGE, outros = SLEDGES, volume = 0.35, tom = { 0.55, 0.6 } },
		{ id = ROCK, volume = 0.5, inicio = 0.09, tom = { 0.72, 0.76 }, some = { 0.5, 0.4 } },
	},
	fogoJunta = {
		{ id = SUCK_BIG, volume = 0.8, inicio = 0.3, tom = { 1, 1 }, some = { 1.9, 0.3 } },
		{ id = FLAME, volume = 1.3, inicio = 0.2, tom = { 0.5, 0.5 }, some = { 1.5, 0.6 } },
		{ id = FLAME, volume = 1.3, inicio = 0.2, tom = { 0.62, 0.62 }, atraso = 0.8, some = { 1, 0.6 } },
		{ id = DEEP_LONG, volume = 0.5, tom = { 0.7, 0.7 } },
		{ id = FENIX.lava, volume = 0.3, inicio = 1, tom = { 1.3, 1.3 }, some = { 1.9, 0.5 } },
	},
	fenixGrita = {
		{ id = FENIX.grito, volume = 2, inicio = 0.38, tom = { 0.74, 0.74 } },
		{ id = FENIX.grito, volume = 1, inicio = 0.38, tom = { 0.5, 0.5 }, atraso = 0.04 },
		{ id = FENIX.asas, volume = 1, inicio = 0.4, tom = { 0.62, 0.62 } },
		{ id = WINGS, volume = 0.9, inicio = 0.25, tom = { 0.62, 0.62 } },
		{ id = FLAME, volume = 1.6, inicio = 0.4, tom = { 0.66, 0.66 }, some = { 0.7, 0.5 } },
		{ id = ROAR, volume = 0.35, tom = { 1.3, 1.3 }, some = { 0.7, 0.5 } },
	},
	fenixSai = {
		{ id = FENIX.chamado, volume = 1.5, tom = { 0.9, 0.9 }, atraso = 0.1 },
		{ id = FENIX.asas, volume = 1, inicio = 0.5, tom = { 0.8, 0.8 } },
		{ id = AIRCUT, volume = 1.1, inicio = 0.07, tom = { 0.55, 0.55 } },
		{ id = BLAST, volume = 1.4, tom = { 0.9, 0.9 }, some = { 0.4, 0.5 } },
		{ id = FLAME, volume = 1.8, inicio = 0.42, tom = { 0.75, 0.75 }, some = { 0.6, 0.5 } },
	},
	fenixBate = {
		{ id = FENIX.asas, volume = 0.9, inicio = 0.52, tom = { 0.85, 0.95 } },
		{ id = WINGS, volume = 0.8, inicio = 0.25, tom = { 0.7, 0.78 } },
		{ id = FLAME, volume = 0.9, inicio = 0.4, tom = { 0.85, 0.95 }, some = { 0.4, 0.4 } },
	},
	fenixMergulha = {
		{ id = FENIX.chamado, outros = FENIX.chamados, volume = 1.8, tom = { 0.95, 0.95 } },
		{ id = COMET, volume = 1.3, inicio = 0.14, tom = { 0.88, 0.88 }, some = { 0.75, 0.2 } },
		{ id = GUST, volume = 0.9, inicio = 0.1, tom = { 0.88, 0.88 }, some = { 0.75, 0.2 } },
	},
	fenixExplode = {
		{ id = BLAST, volume = 2.6, tom = { 0.55, 0.55 } },
		{ id = FLAME, volume = 2.2, inicio = 0.4, tom = { 0.55, 0.55 } },
		{ id = SUB, volume = 1, tom = { 0.55, 0.55 } },
		{ id = FENIX.grito, volume = 1.5, inicio = 0.38, tom = { 0.6, 0.6 }, atraso = 0.3, some = { 1.3, 0.9 } },
		{ id = FENIX.lava, volume = 0.4, inicio = 4, tom = { 1, 1 }, some = { 0.6, 1.4 } },
		{ id = THUNDER, volume = 1.4, inicio = 0.1, tom = { 0.75, 0.75 }, some = { 1.4, 1.4 } },
		{ id = ROCK, volume = 0.6, inicio = 0.09, tom = { 0.7, 0.7 } },
		{ id = RUBBLE, volume = 0.4, inicio = 0.05, tom = { 0.95, 0.95 }, atraso = 0.45 },
	},
	-- Juizo da Montanha: cada pisada em cima do bloco (pe de pedra, estrondo surdo e lascas) e o ferro arrastado por 2 s
	passoMontanha = {
		{ id = THUD, volume = 1.1, inicio = 0.05, tom = { 0.42, 0.48 } },
		{ id = STOMP, outros = STOMPS, volume = 1, tom = { 0.48, 0.56 } },
		{ id = DEEP, volume = 0.55, tom = { 0.8, 0.88 }, some = { 0.25, 0.35 } },
		{ id = GRIT, volume = 0.9, tom = { 0.7, 0.85 }, atraso = 0.05, some = { 0.25, 0.25 } },
	},
	machadoArrasta = {
		{ id = FENIX.arrasta, volume = 1.7, inicio = 0.25, tom = { 0.74, 0.8 }, some = { 1.75, 0.3 } },
		{ id = FENIX.tanque, volume = 0.13, inicio = 0.25, tom = { 0.62, 0.66 }, some = { 1.75, 0.3 } },
		{ id = ZING, volume = 0.14, inicio = 0.1, tom = { 0.5, 0.55 }, atraso = 0.5, some = { 0.4, 0.5 } },
	},
	-- Sete Sombras: ele some em fumaca; cada sombra se ergue sussurrando; passa cortando; no clique os sete cortes abrem juntos
	sombraSome = {
		{ id = POOF_DRY, volume = 1, tom = { 0.6, 0.66 } },
		{ id = GUST, volume = 0.8, inicio = 0.45, tom = { 0.8, 0.9 }, some = { 0.5, 0.4 } },
		{ id = WHISPER, outros = WHISPERS, volume = 0.9, inicio = 0.1, tom = { 0.7, 0.8 }, atraso = 0.1 },
	},
	sombraErgue = {
		{ id = WHISPER, outros = WHISPERS, volume = 1.1, inicio = 0.1, tom = { 0.62, 0.95 } },
		{ id = FLAME, volume = 0.7, inicio = 0.4, tom = { 0.42, 0.5 }, some = { 0.3, 0.3 } },
		{ id = SHING, volume = 0.2, inicio = 0.1, tom = { 1.1, 1.35 }, atraso = 0.08, some = { 0.2, 0.3 } },
	},
	sombraCorta = {
		{ id = FLICK, outros = FLICKS, volume = 1, tom = { 0.7, 0.85 } },
		{ id = AIRCUT, volume = 0.9, inicio = 0.1, tom = { 0.9, 1.1 } },
		{ id = GUST_LOW, volume = 0.4, inicio = 0.45, tom = { 1.3, 1.5 }, some = { 0.2, 0.25 } },
		{ id = FLESH, outros = FLESHES, volume = 0.5, tom = { 0.9, 1.05 }, atraso = 0.04 },
	},
	sombraClique = {
		{ id = SHEATH, volume = 1, inicio = 0.15, tom = { 0.86, 0.9 } },
		{ id = RINGING, volume = 0.35, inicio = 0.2, tom = { 1.15, 1.2 }, atraso = 0.22, some = { 0.3, 0.9 } },
	},
	sombraEstoura = {
		{ id = BLADE, volume = 1.3, tom = { 0.7, 0.75 } },
		{ id = AIRCUT, volume = 1.2, inicio = 0.1, tom = { 0.6, 0.65 }, atraso = 0.03 },
		{ id = FLESH, outros = FLESHES, volume = 1, tom = { 0.75, 0.8 }, atraso = 0.04 },
		{ id = BLAST, volume = 1.5, tom = { 0.66, 0.7 }, some = { 0.5, 0.6 } },
		{ id = SUB, volume = 1, tom = { 0.6, 0.64 } },
		{ id = WAIL, volume = 0.5, inicio = 0.3, tom = { 0.7, 0.74 }, atraso = 0.1, some = { 0.8, 1 } },
	},
	-- o sol do Juizo da Montanha: cresce por 2 s, desce por 1.5 s (rufo e cometa chegam juntos), ferve no alvo e explode
	solNasce = {
		{ id = FLAME, volume = 1.5, inicio = 0.3, tom = { 0.55, 0.55 }, some = { 1.5, 0.6 } },
		{ id = FLAME, volume = 1.3, inicio = 0.3, tom = { 0.7, 0.7 }, atraso = 0.9, some = { 1, 0.6 } },
		{ id = SUCK_BIG, volume = 0.8, inicio = 0.25, tom = { 1, 1 }, some = { 1.9, 0.3 } },
		{ id = BELL, volume = 0.5, tom = { 0.5, 0.5 }, atraso = 0.1, some = { 1.8, 1 } },
		{ id = DEEP_LONG, volume = 0.5, tom = { 0.6, 0.6 } },
		{ id = FENIX.lava, volume = 0.35, inicio = 1, tom = { 0.85, 0.85 }, some = { 2, 0.5 } },
	},
	solDesce = {
		{ id = FENIX.lava, volume = 0.5, inicio = 3, tom = { 0.7, 0.7 }, some = { 1.5, 0.4 } },
		{ id = COMET, volume = 1.2, tom = { 0.53, 0.53 }, some = { 1.5, 0.4 } },
		{ id = FLAME, volume = 1.5, inicio = 0.2, tom = { 0.48, 0.48 }, some = { 1.5, 0.4 } },
		{ id = ROLL, volume = 0.6, inicio = 2.3, tom = { 1, 1 }, some = { 1.5, 0.15 } },
		{ id = DEEP_LONG, volume = 0.7, tom = { 0.5, 0.5 } },
	},
	solEncosta = {
		{ id = FLAME, volume = 1.9, inicio = 0.4, tom = { 0.7, 0.7 }, some = { 0.7, 0.3 } },
		{ id = SEAR, volume = 0.8, tom = { 0.6, 0.6 }, some = { 0.7, 0.3 } },
		{ id = THUNDER, volume = 1.2, inicio = 0.1, tom = { 0.6, 0.6 }, some = { 0.7, 0.3 } },
		{ id = SUCK, volume = 0.6, inicio = 0.72, tom = { 1, 1 }, some = { 0.72, 0.08 } },
	},
	solExplode = {
		{ id = BLAST, volume = 2.6, tom = { 0.48, 0.48 } },
		{ id = FLAME, volume = 2.2, inicio = 0.4, tom = { 0.5, 0.5 } },
		{ id = SUB, volume = 1, tom = { 0.5, 0.5 } },
		{ id = BELL, volume = 0.6, tom = { 0.42, 0.42 }, some = { 1.6, 1.2 } },
		{ id = THUNDER, volume = 1.5, inicio = 0.1, tom = { 0.7, 0.7 }, some = { 1.5, 1.5 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.7, 0.7 } },
		{ id = RUBBLE, volume = 0.4, inicio = 0.05, tom = { 0.9, 0.9 }, atraso = 0.6 },
	},
	-- Fim do Ceu: os tempos contam ate o planeta chegar (0.9 a 1 s; o ultimo, 1.55 s, com o rufo ate o estalo em 2.25 s)
	planetaSai = {
		{ id = COMET, volume = 0.9, tom = { 0.8, 0.86 }, some = { 0.95, 0.3 } },
		{ id = GUST_LOW, volume = 0.7, tom = { 0.65, 0.7 }, some = { 0.9, 0.3 } },
	},
	planetaBate = {
		{ id = BLAST, volume = 1.4, tom = { 0.8, 0.9 }, some = { 0.5, 0.5 } },
		{ id = GLASS, volume = 0.5, tom = { 0.5, 0.56 } },
		{ id = ROCK, volume = 0.5, inicio = 0.09, tom = { 0.8, 0.9 } },
		{ id = DEEP, volume = 0.5, tom = { 0.95, 1.05 } },
	},
	planetaBateForte = {
		{ id = BLAST, volume = 2, tom = { 0.65, 0.65 }, some = { 0.7, 0.5 } },
		{ id = GLASS, volume = 0.7, tom = { 0.42, 0.42 } },
		{ id = SUB, volume = 0.7, tom = { 0.7, 0.7 } },
		{ id = ROCK, volume = 0.6, inicio = 0.09, tom = { 0.72, 0.72 } },
		{ id = RUBBLE, volume = 0.35, inicio = 0.05, tom = { 1, 1 }, atraso = 0.25 },
	},
	planetaDesce = {
		{ id = SUCK_BIG, volume = 0.9, inicio = 0.65, tom = { 1, 1 }, some = { 1.6, 0.3 } },
		{ id = COMET, volume = 1, tom = { 0.5, 0.5 }, some = { 1.6, 0.5 } },
		{ id = DEEP_LONG, volume = 0.7, tom = { 0.55, 0.55 } },
		{ id = ROLL, volume = 0.6, inicio = 1.55, tom = { 1, 1 }, some = { 2.2, 0.15 } },
	},
	planetaEsmaga = {
		{ id = THUNDER, volume = 1.3, inicio = 0.1, tom = { 0.6, 0.6 }, some = { 0.7, 0.3 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.6, 0.6 } },
		{ id = SUCK, volume = 0.6, inicio = 0.75, tom = { 1, 1 }, some = { 0.62, 0.08 } },
	},
	planetaQuebra = {
		{ id = BLAST, volume = 2.6, tom = { 0.5, 0.5 } },
		{ id = GLASS, volume = 1, tom = { 0.45, 0.45 } },
		{ id = SUB, volume = 1, tom = { 0.5, 0.5 } },
		{ id = DEEP_LONG, volume = 0.9, tom = { 0.6, 0.6 } },
		{ id = THUNDER, volume = 1.8, inicio = 0.1, tom = { 0.7, 0.7 }, some = { 1.6, 1.6 } },
		{ id = ROCK, volume = 0.7, inicio = 0.09, tom = { 0.65, 0.65 } },
		{ id = RINGING, volume = 0.4, inicio = 0.18, tom = { 0.4, 0.4 }, some = { 0.8, 1 } },
		{ id = RUBBLE, volume = 0.5, inicio = 0.05, tom = { 0.9, 0.9 }, atraso = 0.5 },
	},
	meteoro = {
		{ id = BLAST, volume = 2.4, tom = { 0.65, 0.65 } },
		{ id = ROCK, volume = 0.6, inicio = 0.09, tom = { 0.75, 0.75 } },
		{ id = SUB, volume = 0.8, tom = { 0.6, 0.6 } },
		{ id = FLAME, volume = 1.3, inicio = 0.4, tom = { 0.7, 0.7 } },
		{ id = RUBBLE, volume = 0.4, inicio = 0.05, tom = { 1, 1 }, atraso = 0.35 },
	},
	-- necromante e esqueletos
	almas = {
		{ id = WHISPER, outros = WHISPERS, volume = 1.8, inicio = 0.12, tom = { 1.1, 1.2 } },
		{ id = WHISPER, outros = WHISPERS, volume = 1.5, inicio = 0.12, tom = { 0.8, 0.9 }, atraso = 0.18 },
		{ id = WAIL, volume = 1.3, inicio = 0.35, tom = { 1.2, 1.25 }, some = { 0.9, 0.7 } },
		{ id = POOF, volume = 1, tom = { 0.6, 0.65 } },
	},
	-- Necromante Lanterna. Ciranda: as vozes saem uma a uma, rodam cada vez mais depressa e o fogo sobe
	cirandaChama = {
		{ id = WHISPER, outros = WHISPERS, volume = 1.6, inicio = 0.12, tom = { 0.9, 0.95 } },
		{ id = WHISPER, outros = WHISPERS, volume = 1.6, inicio = 0.12, tom = { 1.15, 1.2 }, atraso = 0.16 },
		{ id = WHISPER, outros = WHISPERS, volume = 1.6, inicio = 0.12, tom = { 1.4, 1.45 }, atraso = 0.32 },
		{ id = POOF, volume = 0.8, tom = { 0.7, 0.75 } },
	},
	ciranda = {
		{ id = WAIL, volume = 1.1, inicio = 0.35, tom = { 1, 1.05 }, some = { 0.9, 0.3 } },
		{ id = GUST_LOW, volume = 0.8, tom = { 0.9, 0.95 }, some = { 0.85, 0.2 } },
	},
	cirandaPasso1 = { { id = POOF, volume = 0.7, tom = { 0.9, 0.9 } }, { id = BELL, volume = 0.16, inicio = 0.06, tom = { 1, 1 }, some = { 0.25, 0.4 } } },
	cirandaPasso2 = { { id = POOF, volume = 0.75, tom = { 1, 1 } }, { id = BELL, volume = 0.18, inicio = 0.06, tom = { 1.19, 1.19 }, some = { 0.25, 0.4 } } },
	cirandaPasso3 = { { id = POOF, volume = 0.8, tom = { 1.1, 1.1 } }, { id = BELL, volume = 0.2, inicio = 0.06, tom = { 1.41, 1.41 }, some = { 0.25, 0.4 } } },
	cirandaFogo = {
		{ id = FLAME, volume = 1.6, inicio = 0.4, tom = { 0.62, 0.66 } },
		{ id = DEEP_LONG, volume = 0.7, tom = { 0.9, 0.95 } },
		{ id = SUB, volume = 1, tom = { 0.66, 0.7 } },
		{ id = WAIL, volume = 1.6, inicio = 0.3, tom = { 1.3, 1.35 }, some = { 0.9, 0.7 } },
		{ id = POOF, volume = 1.2, tom = { 0.5, 0.55 } },
	},
	lampiaoSolta = {
		{ id = WHISPER, outros = WHISPERS, volume = 1.7, inicio = 0.12, tom = { 1.2, 1.3 } },
		{ id = WINCH, volume = 0.5, tom = { 1.1, 1.15 }, some = { 0.35, 0.2 } },
		{ id = POOF, volume = 0.9, tom = { 0.8, 0.85 } },
	},
	lampiaoCai = { -- a corrente corre, a lanterna bate e o fogo pega
		{ id = WINCH, volume = 0.9, tom = { 0.8, 0.85 }, some = { 0.25, 0.1 } },
		{ id = CHAIN_HIT, volume = 1, tom = { 0.6, 0.64 }, atraso = 0.19 },
		{ id = SHACKLE, volume = 1.1, tom = { 0.55, 0.6 }, atraso = 0.2 },
		{ id = BOOM, volume = 0.6, tom = { 0.42, 0.45 }, atraso = 0.2 },
		{ id = FLAME, volume = 1.1, inicio = 0.4, tom = { 0.8, 0.85 }, atraso = 0.3 },
		{ id = WHISPER, outros = WHISPERS, volume = 1.2, inicio = 0.12, tom = { 0.7, 0.75 }, atraso = 0.7, some = { 1.4, 0.8 } },
	},
	lampiaoAbre = {
		{ id = CHAIN_HIT, volume = 0.8, tom = { 1, 1.05 }, some = { 0.3, 0.3 } },
		{ id = GLASS, volume = 0.9, tom = { 0.8, 0.85 } },
		{ id = POOF, volume = 1.3, tom = { 0.7, 0.75 } },
		{ id = WAIL, volume = 1, inicio = 0.35, tom = { 1.4, 1.5 }, some = { 0.5, 0.5 } },
	},
	mangualGira = {
		{ id = CHAIN, volume = 1, inicio = 0.05, tom = { 1.2, 1.3 }, some = { 0.3, 0.15 } },
		{ id = GUST_LOW, volume = 0.6, inicio = 0.05, tom = { 1.1, 1.2 }, some = { 0.25, 0.15 } },
	},
	mangualVai = { { id = WINCH, volume = 0.7, tom = { 1.2, 1.3 }, some = { 0.25, 0.15 } } },
	mangual1 = { { id = CHAIN_HIT, volume = 0.9, tom = { 0.85, 0.9 }, some = { 0.25, 0.25 } }, { id = ROCK, volume = 0.4, inicio = 0.09, tom = { 0.9, 0.95 } }, { id = POOF, volume = 0.9, tom = { 0.8, 0.8 } }, { id = AIRCUT, volume = 0.7, inicio = 0.07, tom = { 0.6, 0.65 } } },
	mangual2 = { { id = CHAIN_HIT, volume = 0.95, tom = { 0.95, 1 }, some = { 0.25, 0.25 } }, { id = ROCK, volume = 0.4, inicio = 0.09, tom = { 1, 1.05 } }, { id = POOF, volume = 0.9, tom = { 0.9, 0.9 } }, { id = AIRCUT, volume = 0.7, inicio = 0.07, tom = { 0.66, 0.7 } } },
	mangual3 = { { id = CHAIN_HIT, volume = 1, tom = { 1.05, 1.1 }, some = { 0.25, 0.25 } }, { id = ROCK, volume = 0.45, inicio = 0.09, tom = { 1.1, 1.15 } }, { id = POOF, volume = 1, tom = { 1, 1 } }, { id = AIRCUT, volume = 0.75, inicio = 0.07, tom = { 0.7, 0.75 } } },
	mangualErgue = {
		{ id = WINCH, volume = 0.9, tom = { 0.9, 0.95 }, some = { 0.3, 0.1 } },
		{ id = WAIL, volume = 1, inicio = 0.3, tom = { 0.9, 0.95 }, some = { 0.3, 0.1 } },
	},
	mangualCai = {
		{ id = BLAST, volume = 1.8, tom = { 0.66, 0.7 } },
		{ id = CHAIN_HIT, volume = 1.1, tom = { 0.55, 0.6 } },
		{ id = GLASS, volume = 0.9, tom = { 0.55, 0.6 } },
		{ id = SUB, volume = 1.1, tom = { 0.6, 0.64 } },
		{ id = FLAME, volume = 1.4, inicio = 0.4, tom = { 0.68, 0.72 }, atraso = 0.06 },
		{ id = WAIL, volume = 1.5, inicio = 0.3, tom = { 1.15, 1.2 }, atraso = 0.15, some = { 0.9, 0.8 } },
		{ id = RUBBLE, volume = 0.35, inicio = 0.05, tom = { 1, 1 }, atraso = 0.3 },
	},
	erguer = {
		{ id = ROCK, volume = 0.45, inicio = 0.09, tom = { 0.7, 0.75 } },
		{ id = CRACKS, volume = 2.2, inicio = 0.1, tom = { 0.8, 0.9 }, atraso = 0.15 },
		{ id = WHISPER, outros = WHISPERS, volume = 1.8, inicio = 0.12, tom = { 0.6, 0.65 } },
		{ id = DEEP_LONG, volume = 0.45, tom = { 0.9, 0.9 } },
	},
	rugido = {
		{ id = ROAR, volume = 2, tom = { 0.62, 0.66 } },
		{ id = ROCK, volume = 0.5, inicio = 0.09, tom = { 0.65, 0.7 } },
		{ id = DEEP_LONG, volume = 0.6, tom = { 0.8, 0.8 } },
	},
	uivo = { -- a voz sobe por cima de um rugido
		{ id = WAIL, volume = 2, inicio = 0.3, tom = { 0.6, 0.66 } },
		{ id = ROAR, volume = 1.4, tom = { 1.05, 1.15 } },
		{ id = GUST_LOW, volume = 0.9, tom = { 0.7, 0.75 } },
	},
	rosnado = {
		{ id = GROWL, volume = 1.3, inicio = 0.3, tom = { 0.62, 0.72 }, some = { 0.6, 0.4 } },
	},
	mordida = {
		{ id = GROWL, volume = 0.9, inicio = 0.35, tom = { 1.1, 1.3 }, some = { 0.35, 0.25 } },
		{ id = CRACK, volume = 0.8, inicio = 0.06, tom = { 1, 1.1 }, atraso = 0.05 },
	},
	invocar = {
		{ id = ROCKS, volume = 0.3, tom = { 1.1, 1.3 } },
		{ id = CRACKS, volume = 1.3, inicio = 0.1, tom = { 0.9, 1.1 }, some = { 0.7, 0.4 } },
		{ id = WHISPER, outros = WHISPERS, volume = 0.9, inicio = 0.12, tom = { 0.75, 0.95 }, some = { 0.7, 0.5 } },
	},
	desfazer = {
		{ id = RATTLE, volume = 0.8, tom = { 1.1, 1.3 }, some = { 0.5, 0.3 } },
		{ id = WHISPER, outros = WHISPERS, volume = 0.6, inicio = 0.12, tom = { 1.2, 1.4 }, some = { 0.4, 0.5 } },
	},
	cargaSelo = {
		{ id = CHARGE, volume = 0.3, tom = { 1.9, 1.9 }, some = { 0.3, 0.1 } },
		{ id = CHAIN, volume = 0.6, tom = { 1.1, 1.1 }, some = { 0.25, 0.15 } },
	},
	selo = { -- a corrente sai da mao
		{ id = LUNGE, volume = 0.35, tom = { 1.1, 1.1 } },
		{ id = WINCH, volume = 0.5, tom = { 1.35, 1.35 }, some = { 0.3, 0.2 } },
		{ id = ZAP, volume = 0.3, inicio = 0.1, tom = { 1.4, 1.4 } },
	},
	trava = { -- pegou alguem
		{ id = SHACKLE, volume = 0.9, tom = { 0.8, 0.8 } },
		{ id = CHAIN_HIT, volume = 0.55, tom = { 0.85, 0.85 }, some = { 0.4, 0.4 } },
		{ id = DEEP, volume = 0.35, tom = { 1.3, 1.3 } },
	},
	destrava = {
		{ id = CHAIN_HIT, volume = 0.6, tom = { 1.2, 1.2 }, some = { 0.25, 0.3 } },
		{ id = ZAP_DRY, volume = 0.5, tom = { 1.3, 1.3 } },
	},
	cargaLaminas = {
		{ id = METAL, volume = 0.3, inicio = 0.05, tom = { 1.25, 1.25 } },
		{ id = ZING, volume = 0.9, inicio = 0.08, tom = { 0.95, 1.05 } },
	},
	laminas = { -- seis cortes, um a cada 0.11 s, cada vez mais agudos
		{ id = BLADE, volume = 0.34, tom = { 1, 1.05 } },
		{ id = FLICK, outros = FLICKS, volume = 1.2, tom = { 1, 1.1 }, atraso = 0.11 },
		{ id = BLADE, volume = 0.36, tom = { 1.15, 1.2 }, atraso = 0.22 },
		{ id = FLICK, outros = FLICKS, volume = 1.3, tom = { 1.15, 1.25 }, atraso = 0.33 },
		{ id = BLADE, volume = 0.38, tom = { 1.3, 1.35 }, atraso = 0.44 },
		{ id = FLICK, outros = FLICKS, volume = 1.4, tom = { 1.3, 1.4 }, atraso = 0.55 },
	},
	laminasFim = {
		{ id = BLADE, volume = 0.55, tom = { 0.62, 0.62 } },
		{ id = SHING, volume = 0.35, inicio = 0.08, tom = { 0.9, 0.9 }, some = { 0.25, 0.35 } },
		{ id = WHIP, outros = WHIPS, volume = 2, inicio = 0.1, tom = { 0.8, 0.85 } },
		{ id = DEEP, volume = 0.4, tom = { 1.25, 1.25 } },
	},
	guarda = { { id = SHEATH, volume = 0.5, inicio = 0.1, tom = { 1, 1 } } },
	saca = {
		{ id = METAL, volume = 0.35, inicio = 0.05, tom = { 1, 1.05 } },
		{ id = DRAW, volume = 3, tom = { 1, 1.1 } },
		{ id = ZING, volume = 1, inicio = 0.08, tom = { 1, 1.1 }, atraso = 0.1 },
	},
	-- Cortejo
	caixaoFecha = {
		{ id = THUD, volume = 1.2, inicio = 0.05, tom = { 0.6, 0.6 } },
		{ id = SHACKLE, volume = 0.6, tom = { 0.6, 0.6 } },
		{ id = DEEP, volume = 0.4, tom = { 1.2, 1.2 } },
	},
	sino = { { id = BELL, volume = 1, inicio = 0.08, tom = { 0.62, 0.62 } }, { id = DEEP, volume = 0.25, tom = { 1.5, 1.5 } } },
	batida = { { id = THUD, volume = 0.8, inicio = 0.05, tom = { 0.8, 0.9 } }, { id = PUNCH, outros = PUNCHES, volume = 0.8, inicio = 0.17, tom = { 0.6, 0.7 } } },
	cortejoFim = {
		{ id = ROAR, volume = 1.5, tom = { 0.6, 0.6 } },
		{ id = BLAST, volume = 2, tom = { 0.6, 0.6 } },
		{ id = BELL, volume = 0.9, inicio = 0.08, tom = { 0.45, 0.45 }, atraso = 0.5 },
		{ id = DEEP_LONG, volume = 0.9, tom = { 0.8, 0.8 } },
		{ id = THUD, volume = 1.2, inicio = 0.05, tom = { 0.45, 0.45 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.75, 0.75 } },
		{ id = THUNDER, volume = 1.2, inicio = 0.1, tom = { 0.8, 0.8 }, some = { 1.2, 1.3 } },
		{ id = RUBBLE, volume = 0.4, tom = { 0.95, 0.95 }, atraso = 0.9 },
	},
	-- Ruina, na ordem em que acontecem
	raioCarga = {
		{ id = METAL, volume = 0.3, inicio = 0.05, tom = { 0.8, 0.8 } },
		{ id = ARC, volume = 0.25, inicio = 0.45, tom = { 1.35, 1.35 }, some = { 0.2, 0.15 } },
	},
	raioSolta = { -- a espada bate no chao e o raio corre
		{ id = LUNGE, volume = 0.35, tom = { 0.8, 0.8 } },
		{ id = ZAP, volume = 0.9, inicio = 0.06, tom = { 1, 1 } },
		{ id = ROCKS, volume = 0.35, tom = { 1.1, 1.1 }, some = { 0.3, 0.3 } },
		{ id = ARC, volume = 0.45, inicio = 0.38, tom = { 1.15, 1.15 }, some = { 0.35, 0.3 } },
	},
	raioPega = {
		{ id = ZAP_DRY, volume = 1.3, tom = { 1, 1 } },
		{ id = ARC_SHORT, volume = 0.5, inicio = 0.78, tom = { 1, 1 } },
	},
	descarga = { -- a segunda onda, maior, corre ate o alvo
		{ id = THUNDER, volume = 1.6, inicio = 0.08, tom = { 1.15, 1.15 }, some = { 0.6, 0.9 } },
		{ id = ARC, volume = 0.6, inicio = 0.38, tom = { 0.95, 0.95 }, some = { 0.5, 0.25 } },
	},
	lanca = { -- explode embaixo do alvo
		{ id = DEEP, volume = 0.75, tom = { 1, 1 } },
		{ id = ZAP, volume = 1, inicio = 0.1, tom = { 0.75, 0.75 } },
		{ id = ROCKS, volume = 0.5, tom = { 0.9, 0.9 } },
		{ id = ARC, volume = 0.22, inicio = 1.4, tom = { 0.9, 0.9 }, some = { 1.8, 0.5 } }, -- a energia que o segura no ar
	},
	acende = {
		{ id = METAL, volume = 0.3, inicio = 0.05, tom = { 1.1, 1.1 } },
		{ id = SUCK_BIG, volume = 0.55, inicio = 1.4, tom = { 1, 1 }, some = { 0.8, 0.3 } }, -- cresce ate a erupcao
	},
	erupcao = {
		{ id = DEEP_LONG, volume = 0.75, tom = { 0.9, 0.9 } },
		{ id = THUNDER, volume = 1.5, inicio = 0.1, tom = { 0.9, 0.9 }, some = { 0.9, 1 } },
		{ id = ROCKS, volume = 0.4, tom = { 0.8, 0.8 } },
	},
	laminaCresce = {
		{ id = SUCK, volume = 0.6, inicio = 0.65, tom = { 1, 1 }, some = { 0.8, 0.15 } }, -- cresce ate o golpe
		{ id = ARC, volume = 0.35, inicio = 4, tom = { 0.8, 0.8 } },
	},
	ruina = {
		{ id = BLADE, volume = 0.5, tom = { 0.5, 0.5 } },
		{ id = BLAST, volume = 1.8, tom = { 0.6, 0.6 } },
		{ id = DEEP, volume = 0.95, tom = { 0.8, 0.8 } },
		{ id = ZAP, volume = 0.9, inicio = 0.1, tom = { 0.6, 0.6 } },
		{ id = THUNDER, volume = 1.8, inicio = 0.1, tom = { 0.8, 0.8 }, some = { 1.4, 1.5 } },
		{ id = ROCKS, volume = 0.6, tom = { 0.75, 0.75 } },
		{ id = RUBBLE, volume = 0.35, inicio = 0.7, tom = { 0.95, 0.95 }, atraso = 0.7 }, -- os pedacos caindo
	},
	feixe = {
		{ id = DEEP, volume = 0.5, tom = { 1.1, 1.1 } },
		{ id = ZAP, volume = 0.5, inicio = 0.1, tom = { 0.9, 0.9 } },
		{ id = ROCKET, volume = 0.5, inicio = 0.06, tom = { 0.8, 0.8 }, some = { 0.55, 0.9 } },
		{ id = BOOM, volume = 0.45, tom = { 0.5, 0.5 } },
	},
}

local Sons = {}
local random = Random.new()

-- force = quantas vezes o volume; low = quantas vezes a altura do som (menor = mais grave)
function Sons.tocar(name: string, where: BasePart | Vector3, force: number?, low: number?)
	local parent: BasePart
	local lasts = 4
	if typeof(where) == "Vector3" then
		parent = Instance.new("Part")
		parent.Name, parent.Size, parent.Transparency = "Som", Vector3.one * 0.1, 1
		parent.Anchored, parent.CanCollide, parent.CanQuery, parent.CanTouch = true, false, false, false
		parent.Position = where
		parent.Parent = workspace
		for _, som in LISTA[name] do
			if som.some then
				lasts = math.max(lasts, (som.atraso or 0) + som.some[1] + som.some[2] + 0.2)
			end
		end
		Debris:AddItem(parent, lasts)
	else
		parent = where
	end
	for _, som in LISTA[name] do
		local emitter, sound, wire = Instance.new("AudioEmitter"), Instance.new("AudioPlayer"), Instance.new("Wire")
		emitter.DistanceAttenuationMode = Enum.DistanceAttenuationMode.InverseTapered
		emitter.DistanceAttenuationBounds = NumberRange.new(12, 120)
		local id, start, gain = som.id, som.inicio or 0, force or 1
		local pick = if som.outros then random:NextInteger(0, #som.outros) else 0
		if som.outros and pick > 0 then
			id, start = som.outros[pick][1], som.outros[pick][2]
			gain *= som.outros[pick][3] or 1
		end
		sound.Name, sound.Asset, sound.Volume = name, id, math.min(3, som.volume * gain)
		sound.PlaybackSpeed = random:NextNumber(som.tom[1], som.tom[2]) * (low or 1)
		wire.SourceInstance, wire.TargetInstance = sound, emitter
		sound.Parent, wire.Parent, emitter.Parent = emitter, emitter, parent
		sound.TimePosition = start
		local late = som.atraso or 0
		if late > 0 then
			task.delay(late, sound.Play, sound)
		else
			sound:Play()
		end
		local some = som.some
		if some then
			TweenService:Create(sound, TweenInfo.new(some[2], Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, late + some[1]), { Volume = 0 }):Play()
			Debris:AddItem(emitter, late + some[1] + some[2] + 0.1)
		else
			Debris:AddItem(emitter, 3.5)
		end
	end
end

-- Carrega os arquivos antes do primeiro golpe. Os AudioPlayers ficam guardados em SoundService: sem nenhum vivo,
-- o Roblox descarta o arquivo e cada som sai uns 0.35 s atrasado.
function Sons.preparar()
	if SoundService:FindFirstChild("SonsCarregados") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "SonsCarregados", SoundService
	local ids: { [string]: boolean }, list: { Instance } = {}, {}
	local function keep(id: string)
		if not ids[id] then
			ids[id] = true
			local sound = Instance.new("AudioPlayer")
			sound.Asset, sound.Parent = id, folder
			table.insert(list, sound)
		end
	end
	for _, group in LISTA do
		for _, som in group do
			keep(som.id)
			for _, other in som.outros or {} do
				keep(other[1])
			end
		end
	end
	ContentProvider:PreloadAsync(list)
end

return Sons
