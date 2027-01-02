--!strict
-- As armas: golpes do combo e skills de cada uma. Combate le o dano daqui (na copia do servidor); Movimento e
-- Vizinhos, a animacao e o efeito; BarraSkills, os nomes. Os modelos sao feitos por GeradorR6.
-- Golpe: anim = animacao (o corte comeca no atributo CorteInicio); dura = segundos ate poder emendar o proximo;
-- avanco = velocidade do passo a frente; caixa = area de acerto a frente do corpo; raio = em vez da caixa, um tiro.
-- porte = animacao tocada com a arma na mao; saque = sufixo das animacoes Sacar e Guardar proprias.
-- visual: corte (e corte2, ao mesmo tempo) = arco (numero de Efeitos.corte ou {roll, from, to, escala}); estocada = alcance; orbe = cor;
-- chao = pancada no chao. golpe, pausa e reacao: ver Combate.
-- Destino: ReplicatedStorage

local V = Vector3.new
local Armas: { [string]: any } = {}

Armas.Espada = {
	nome = "Espada", estilos = { "Espada", "Sentenca", "Geada", "Atropos", "Fogareu" }, skills = { "Eclipse", "Vortice", "Selo", "Laminas", "Ruina" },
	golpes = {
		{ anim = "Golpe1", dura = 0.38, avanco = 20, som = "corte", visual = { corte = 1 }, golpe = 1, dano = 8, empurrao = 20, duracao = 0.15, subida = 0, pausa = 0.05, reacao = 1 },
		{ anim = "Golpe2", dura = 0.38, avanco = 20, som = "corte", visual = { corte = 2 }, golpe = 2, dano = 10, empurrao = 20, duracao = 0.15, subida = 0, pausa = 0.05, reacao = 2 },
		{ anim = "Golpe3", dura = 0.38, avanco = 20, som = "corte", visual = { corte = 3 }, golpe = 3, dano = 12, empurrao = 22, duracao = 0.16, subida = 0, pausa = 0.06, reacao = 1 },
		{ anim = "Golpe4", dura = 0.62, avanco = 34, som = "corteForte", visual = { corte = 4 }, golpe = 4, dano = 18, empurrao = 34, duracao = 0.24, subida = 0, pausa = 0.09, reacao = 3 },
	},
}

-- alcance longo e estreito, rapida
Armas.Lanca = {
	nome = "Lança", estilos = { "Lanca", "MareAlta" }, porte = "PorteLanca", skills = { "Perfurar", "Helice", "Cravar", "MilAgulhas", "QuedaDoFalcao" },
	golpes = {
		{ anim = "LancaGolpe1", dura = 0.34, avanco = 16, som = "estocada", visual = { estocada = 11 }, caixa = V(4.5, 6, 12), golpe = 13, dano = 9, empurrao = 14, duracao = 0.12, subida = 0, pausa = 0.04, reacao = 3 },
		{ anim = "LancaGolpe2", dura = 0.34, avanco = 16, som = "estocada", visual = { estocada = 11 }, caixa = V(4.5, 6, 12), golpe = 13, dano = 9, empurrao = 14, duracao = 0.12, subida = 0, pausa = 0.04, reacao = 3 },
		{ anim = "LancaGolpe3", dura = 0.6, avanco = 18, som = "corteForte", visual = { corte = { roll = -4, from = -35, to = 215, escala = 1.45 } }, caixa = V(15, 6, 10), golpe = 14, dano = 16, empurrao = 34, duracao = 0.22, subida = 0, pausa = 0.08, reacao = 1 },
	},
}

-- lento, pesado, empurra mais
Armas.Machado = {
	nome = "Machado", estilos = { "Machado", "Minguante", "Trovoada" }, porte = "PorteMachado", skills = { "Arranque", "Terremoto", "Mordaca", "Moinho", "JuizoDaMontanha" },
	golpes = {
		{ anim = "MachadoGolpe1", dura = 0.58, avanco = 18, som = "machado", visual = { corte = { roll = -14, from = -30, to = 205, escala = 1.1 } }, golpe = 15, dano = 15, empurrao = 30, duracao = 0.2, subida = 0, pausa = 0.09, reacao = 1 },
		{ anim = "MachadoGolpe2", dura = 0.58, avanco = 18, som = "machado", visual = { corte = { roll = 14, from = 205, to = -30, escala = 1.1 } }, golpe = 15, dano = 17, empurrao = 30, duracao = 0.2, subida = 0, pausa = 0.09, reacao = 2 },
		{ anim = "MachadoGolpe3", dura = 0.86, avanco = 26, som = "machado", visual = { corte = { roll = 86, from = -45, to = 158, escala = 1.15 }, chao = true }, golpe = 16, dano = 30, empurrao = 44, duracao = 0.3, subida = 0, pausa = 0.14, reacao = 3 },
	},
}

-- de longe: cada golpe atira um orbe que persegue o alvo da mira (modulo Mira); mira = alcance dela
local function orb(anim: string, dura: number, color: string, blow: number, damage: number, size: number): any
	return { anim = anim, dura = dura, avanco = 0, som = if color == "alma" then "orbeAlma" else "orbe", visual = { orbe = color, tamanho = size }, raio = { alcance = 48, velocidade = 75, largura = 3.5, erro = 0 }, golpe = blow, dano = damage, empurrao = 12 * size, duracao = 0.15, subida = 0, pausa = 0.04, reacao = if size > 1 then 3 else 1 }
end
Armas.Cajado = {
	nome = "Cajado", estilos = { "Cajado", "Astral" }, mira = 48, porte = "PorteCajado", skills = { "Meteoro", "Orbita", "SemPeso", "Constelacao", "FimDoCeu" },
	golpes = { orb("CajadoGolpe1", 0.4, "lamina", 17, 8, 1), orb("CajadoGolpe2", 0.4, "lamina", 17, 8, 1), orb("CajadoGolpe3", 0.66, "lamina", 18, 16, 1.7) },
}

Armas.Necromante = {
	nome = "Necromante", estilos = { "Necromante", "Lanterna" }, mira = 48, porte = "PorteCajado", skills = { "Invocar", "Colosso", "MaosDaCova", "Almas", "Cortejo" },
	golpes = { orb("CajadoGolpe1", 0.4, "alma", 19, 7, 1), orb("CajadoGolpe2", 0.4, "alma", 19, 7, 1), orb("CajadoGolpe3", 0.66, "alma", 20, 14, 1.7) },
}

-- uma em cada mao: rapidas e fracas, alternando os lados; o quinto golpe usa as duas
local function stab(index: number, cut: any, damage: number): any
	return { anim = "AdagasGolpe" .. index, dura = 0.28, avanco = 20, som = "corteFaca", visual = { corte = cut }, golpe = 21, dano = damage, empurrao = 12, duracao = 0.1, subida = 0, pausa = 0.03, reacao = (index - 1) % 2 + 1 }
end
Armas.Adagas = {
	nome = "Adagas", porte = "PorteAdagas", saque = "Adagas", skills = { "CruzRubra", "RodaDeFacas", "Alfinetar", "DancaDasSombras", "SeteSombras" },
	golpes = {
		stab(1, { roll = -8, from = -25, to = 190, escala = 0.74 }, 5),
		stab(2, { roll = 8, from = 205, to = -10, escala = 0.74 }, 5),
		stab(3, { roll = -42, from = -25, to = 190, escala = 0.78 }, 6),
		stab(4, { roll = 42, from = 205, to = -10, escala = 0.78 }, 6),
		{ anim = "AdagasGolpe5", dura = 0.5, avanco = 30, som = "corteFacaForte", visual = { corte = { roll = -40, from = -30, to = 205, escala = 0.95 }, corte2 = { roll = 40, from = 210, to = -25, escala = 0.95 } }, golpe = 22, dano = 13, empurrao = 30, duracao = 0.2, subida = 0, pausa = 0.08, reacao = 3 },
	},
}

-- estilos = modelos da mesma arma; apertar de novo a tecla dela passa para o proximo
-- as armas escondidas so aparecem para quem as achou (atributo Tem_<estilo> no jogador)
-- dica = o que a mochila mostra enquanto isso; golpes = numero do golpe em Impactos, por passo do combo; congela = segundos
-- que o ultimo golpe do combo prende o alvo no gelo; executa = abaixo dessa fracao de vida, o ultimo golpe fere em dobro;
-- cor e efeito = como a mochila a apresenta; skills = as que so ela tem, no lugar das da arma;
-- combo = os golpes que so ela tem; postura = Movimento usa as animacoes que terminam com esse nome (parado, andar, dash, skills)
local function swing(index: number, dura: number, damage: number, cut: any, heavy: boolean?): any
	return {
		anim = "EspadaoGolpe" .. index, dura = dura, avanco = if heavy then 32 else 22, som = if heavy then "espadaoCrava" else "espadao", visual = { corte = cut, chao = heavy and "ruina" or nil },
		caixa = if heavy then V(8, 8, 12) else V(16, 6, 10.5), golpe = if heavy then 26 else 25, dano = damage, empurrao = if heavy then 42 else 26, duracao = if heavy then 0.28 else 0.18, subida = 0,
		pausa = if heavy then 0.13 else 0.08, reacao = if index == 2 then 2 elseif index == 1 then 1 else 3,
	}
end
-- a foice: tres ceifas largas (a terceira da a volta inteira) e uma que crava e puxa o alvo para perto
local function reap(index: number, dura: number, damage: number, cut: any): any
	local last = index == 4
	return {
		anim = "FoiceGolpe" .. index, dura = dura, avanco = if last then 30 else 22, som = if last then "foiceCrava" elseif index == 3 then "foiceVolta" else "foice", visual = { corte = cut, fita = "vortice", chao = last and "vortice" or nil, luas = index == 3 and 7 or nil },
		caixa = if last then V(9, 8, 15) elseif index == 3 then V(24, 7, 24) else V(20, 6, 13), emVolta = index == 3, puxa = if last then 26 else nil, golpe = if last then 28 else 27, dano = damage,
		empurrao = if last then 8 else 16, duracao = 0.18, subida = 0, pausa = if last then 0.12 else 0.06, reacao = if last then 3 else (index - 1) % 2 + 1,
	}
end
-- a tesoura: talho largo, mordida, rasgo para cima e o corte que junta as duas laminas no alvo
local function snip(index: number, dura: number, damage: number, visual: any): any
	local last = index == 4
	visual.fita = "fio"
	return {
		anim = "TesouraGolpe" .. index, dura = dura, avanco = if last then 30 else 22, som = if last then "tesouraForte" elseif index == 2 then "tesoura" else "tesouraTalho", visual = visual,
		caixa = if last then V(10, 8, 13) elseif index == 2 then V(10, 6, 12) else V(16, 7, 11), golpe = if last then 30 else 29, dano = damage,
		empurrao = if last then 32 else 14, duracao = if last then 0.24 else 0.16, subida = 0, pausa = if last then 0.13 elseif index == 2 then 0.08 else 0.06, reacao = ({ 1, 3, 2, 3 })[index],
	}
end
-- o martelo: varrida, volta de baixo para cima, ariete e a martelada que desce do salto. batida = a onda que sai da cabeca quando ela acerta
local function pound(index: number, dura: number, damage: number, cut: any): any
	local last, ram = index == 4, index == 3
	return {
		anim = "MarteloGolpe" .. index, dura = dura, avanco = if last then 34 elseif ram then 32 else 20, som = if last then "marteloCrava" elseif ram then "marteloFrente" else "martelo",
		visual = { corte = cut, fita = cut and "trovao" or nil, chao = last and "trovao" or nil, batida = { em = if ram then 0.07 else 0.1, lado = ({ V(0, -1, 0), V(0, 1, 0), V(0, 0, -1), V(0, -1, 0) })[index], tamanho = if last or ram then 1.5 else 1 } },
		caixa = if last then V(13, 9, 14) elseif ram then V(8, 7, 16) else V(18, 7, 12), golpe = if last then 32 else 31, dano = damage,
		empurrao = ({ 26, 22, 44, 36 })[index], duracao = if last or ram then 0.26 else 0.18, subida = 0, pausa = if last then 0.15 else 0.09, reacao = ({ 1, 2, 3, 3 })[index],
	}
end
-- o tridente: estocada longa, torcao que varre, volta inteira do corpo e o salto que crava. agua = o que a agua faz em cada um (EfeitosTridente)
local function wash(index: number, dura: number, damage: number, cut: any): any
	local last, ring = index == 4, index == 3
	return {
		anim = "TridenteGolpe" .. index, dura = dura, avanco = ({ 26, 20, 16, 32 })[index], som = ({ "tridenteEstoca", "tridente", "tridenteVolta", "tridenteCrava" })[index],
		visual = { corte = cut, fita = cut and "mare" or nil, agua = index },
		caixa = ({ V(6, 7, 15), V(18, 7, 12), V(23, 7, 23), V(11, 9, 14) })[index], emVolta = ring, golpe = if last then 34 else 33, dano = damage,
		empurrao = ({ 18, 16, 24, 30 })[index], duracao = if last then 0.24 else 0.16, subida = 0, pausa = if last then 0.13 else 0.06, reacao = ({ 3, 2, 1, 3 })[index],
	}
end
-- o espadao de brasa: talho de cima, volta que sobe, encontrao de ombro e o salto que racha o chao. brasas = o que o fogo faz em cada um (EfeitosFogareu)
local function scorch(index: number, dura: number, damage: number, cut: any): any
	local last, ram = index == 4, index == 3
	return {
		anim = "BrasaGolpe" .. index, dura = dura, avanco = ({ 20, 18, 46, 32 })[index], som = ({ "fogareu", "fogareuVolta", "encontrao", "fogareuCrava" })[index],
		visual = { corte = cut, fita = cut and "brasa" or nil, brasas = index },
		caixa = if last then V(11, 9, 14) elseif ram then V(9, 7, 9) else V(18, 7, 11.5), golpe = if last then 36 else 35, dano = damage,
		empurrao = ({ 22, 20, 38, 34 })[index], duracao = if last or ram then 0.26 else 0.18, subida = 0, pausa = if last then 0.15 elseif ram then 0.11 else 0.08, reacao = ({ 1, 2, 3, 3 })[index],
	}
end
-- sons = nas habilidades da familia, o som que esta arma toca no lugar do som de sempre
-- poder = o que a arma faz alem do golpe (modulo Poderes, no servidor); porte = como ela e carregada, no lugar do da familia
local CHEST = "Lend\u{E1}ria: pode sair do ba\u{FA} de um chefe"
Armas.ESCONDIDAS = {
	Minguante = { dica = CHEST, golpes = { 27, 27, 27, 28 }, poder = "lua", postura = "Foice", skills = { "Crescente", "LuaNova", "Luar", "QuatroFases", "NoiteCheia" }, sons = { cargaSol = "foiceArrasta", terremoto = "foiceCravaForte", machado = "foiceMoinho" }, combo = {
		reap(1, 0.5, 10, { roll = -5, from = -45, to = 228, escala = 1.56 }),
		reap(2, 0.48, 11, { roll = 5, from = 228, to = -45, escala = 1.56 }),
		reap(3, 0.62, 14, { roll = -3, from = -70, to = 300, escala = 1.66, tempo = 0.3 }),
		reap(4, 0.86, 22, { roll = 86, from = 172, to = -12, escala = 1.7 }),
	}, cor = Color3.fromRGB(186, 130, 255), efeito = "Cada acerto acende uma fase da lua sobre o alvo. O \u{FA}ltimo golpe a derruba; a lua cheia estoura em volta." },
	Trovoada = { dica = CHEST, golpes = { 31, 31, 31, 32 }, poder = "trovao", postura = "Martelo", skills = { "Ribombo", "ParaRaios", "Gaiola", "Rufar", "BigornaDoCeu" }, sons = { cargaSol = "marteloRonca", terremoto = "marteloTrovao", machado = "marteloMoinho" }, combo = {
		pound(1, 0.64, 13, { roll = -4, from = -40, to = 222, escala = 1.45 }),
		pound(2, 0.64, 14, { roll = 34, from = 218, to = -38, escala = 1.45 }),
		pound(3, 0.62, 17, nil),
		pound(4, 1.04, 27, { roll = 86, from = 172, to = -12, escala = 1.5 }),
	}, cor = Color3.fromRGB(255, 216, 64), efeito = "Cada golpe acende um tambor atr\u{E1}s de voc\u{EA}, e o raio salta do alvo para quem estiver perto. O \u{FA}ltimo golpe toca todos: o c\u{E9}u cai em cada um que o raio tocou." },
	MareAlta = { dica = CHEST, golpes = { 33, 33, 33, 34 }, poder = "correnteza", postura = "Tridente", skills = { "Perfurar", "Helice", "FundoDoMar", "Tubarao", "Redemoinho" }, sons = { cargaVento = "tridenteCarga", estocada = "tridenteEstoca", furacao = "tridenteTromba", agulhas = "tridenteAgulhas", laminasFim = "tridenteFura" }, combo = {
		wash(1, 0.46, 10, nil),
		wash(2, 0.5, 11, { roll = 5, from = 204, to = -42, escala = 1.45 }),
		wash(3, 0.66, 13, { roll = -3, from = -60, to = 318, escala = 1.5, tempo = 0.32 }),
		wash(4, 0.92, 21, nil),
	}, cor = Color3.fromRGB(92, 226, 220), efeito = "Cada acerto prende um anel de \u{E1}gua nas pernas do alvo e o deixa mais lento. O \u{FA}ltimo golpe faz os an\u{E9}is subirem num jato, que fere mais quanto mais an\u{E9}is houver." },
	Atropos = { dica = CHEST, golpes = { 29, 29, 29, 30 }, poder = "fio", postura = "Tesoura", skills = { "LinhaDeCorte", "PontoCruz", "Casulo", "Retalhos", "UltimoFio" }, sons = { carga = "abreTesoura", cargaLaminas = "abreTesoura", laminas = "tesouraRajada", laminasFim = "tesouraForte", selo = "agulha" }, combo = {
		snip(1, 0.46, 10, { corte = { roll = -5, from = -45, to = 225, escala = 1.28 } }),
		snip(2, 0.48, 11, { corte = { roll = 0, from = -20, to = 84, escala = 1.3, tempo = 0.1 }, corte2 = { roll = 0, from = 200, to = 96, escala = 1.3, tempo = 0.1 }, mordida = 7 }),
		snip(3, 0.48, 12, { corte = { roll = 78, from = -25, to = 168, escala = 1.3 } }),
		snip(4, 0.84, 20, { corte = { roll = 0, from = -50, to = 86, escala = 1.5, tempo = 0.1 }, corte2 = { roll = 0, from = 230, to = 94, escala = 1.5, tempo = 0.1 }, mordida = 8.5, chao = "fio" }),
	}, cor = Color3.fromRGB(255, 120, 184), efeito = "Cada acerto passa uma linha em volta do alvo e guarda todo o dano que ele sofrer, de quem for. O \u{FA}ltimo golpe corta a linha: parte volta de uma vez." },
	Fogareu = { dica = CHEST, golpes = { 35, 35, 35, 36 }, poder = "brasa", postura = "Brasa", skills = { "Rastilho", "Fogueira", "Braseiro", "Girandola", "DiaEmChamas" }, combo = {
		scorch(1, 0.66, 14, { roll = 28, from = -42, to = 216, escala = 1.6 }),
		scorch(2, 0.62, 15, { roll = 26, from = 220, to = -42, escala = 1.6 }),
		scorch(3, 0.56, 14, nil),
		scorch(4, 1.1, 30, { roll = 86, from = 172, to = -12, escala = 1.6 }),
	}, cor = Color3.fromRGB(255, 132, 52), efeito = "Cada golpe que acerta esquenta a l\u{E2}mina: ela alcan\u{E7}a mais longe e o alvo sai queimando. Quem cai em chamas passa o fogo para quem est\u{E1} perto. Com a l\u{E2}mina branca, o \u{FA}ltimo golpe estoura." },
	Sentenca = { dica = "Castelo dos Ocos: o tesouro do rei", golpes = { 25, 25, 25, 26 }, executa = 0.3, postura = "Duas", skills = { "Veredito", "Tribunal", "Carcere", "PenaTripla", "VooDaFenix" }, combo = {
		swing(1, 0.54, 14, { roll = -5, from = -40, to = 222, escala = 1.5 }),
		swing(2, 0.54, 15, { roll = 5, from = 222, to = -40, escala = 1.5 }),
		swing(3, 0.6, 18, { roll = -62, from = -50, to = 175, escala = 1.5 }),
		swing(4, 0.98, 30, { roll = 86, from = 175, to = -8, escala = 1.5 }, true),
	}, cor = Color3.fromRGB(255, 92, 92), efeito = "O \u{FA}ltimo golpe da sequ\u{EA}ncia e o Veredito ferem em dobro quem est\u{E1} com pouca vida." },
	Geada = { dica = "Vila da Nevasca: as quatro lanternas", golpes = { 23, 23, 23, 24 }, congela = 1.8, skills = { "SoproBranco", "LuaBranca", "Lotus", "DragaoDeNeve", "AsasDoInverno" }, cor = Color3.fromRGB(150, 220, 255), efeito = "O \u{FA}ltimo golpe da sequ\u{EA}ncia congela o alvo." },
} :: { [string]: any }
-- estilos que todos tem desde o comeco, mas com habilidades so deles
Armas.PROPRIAS = {
	Astral = { "Saturno", "Supernova", "BuracoNegro", "Sagitario", "FimDoCeu" },
	Lanterna = { "Invocar", "Ciranda", "Lampiao", "Mangual", "Cortejo" },
} :: { [string]: { string } }
function Armas.liberada(player: Player, style: string): boolean
	return not Armas.ESCONDIDAS[style] or player:GetAttribute("Tem_" .. style) == true
end

-- o som de uma habilidade na voz da arma em uso
function Armas.som(style: string?, name: string): string
	local hidden = Armas.ESCONDIDAS[style or ""]
	return hidden and hidden.sons and hidden.sons[name] or name
end

-- o numero do golpe que da a cor e o som do acerto: nas habilidades da familia, uma arma da colecao usa os dela
function Armas.acerto(style: string?, blow: number, strong: boolean): number
	local hidden = Armas.ESCONDIDAS[style or ""]
	if not hidden or not hidden.skills or not hidden.golpes or blow < 5 or blow > 16 then
		return blow
	end
	return hidden.golpes[if strong then #hidden.golpes else 1]
end

-- as skills de uma arma no estilo em uso
function Armas.habilidades(weapon: any, style: string?): { string }
	local own = Armas.PROPRIAS[style or ""]
	if own and table.find(weapon.estilos or {}, style) then
		return own
	end
	local hidden = Armas.ESCONDIDAS[style or ""]
	return if hidden and hidden.skills and table.find(weapon.estilos or {}, style) then hidden.skills else weapon.skills
end

-- os golpes do combo no estilo em uso
function Armas.combo(weapon: any, style: string?): { any }
	local hidden = Armas.ESCONDIDAS[style or ""]
	return if hidden and hidden.combo and table.find(weapon.estilos or {}, style) then hidden.combo else weapon.golpes
end

-- nomes das skills com acento ou espaco; as outras usam o proprio nome
Armas.NOMES_SKILLS = { Girandola = "Gir\u{E2}ndola", DiaEmChamas = "Dia em Chamas", Lampiao = "Lampi\u{E3}o", BuracoNegro = "Buraco Negro", Sagitario = "Sagit\u{E1}rio", FundoDoMar = "Fundo do Mar", Tubarao = "Tubar\u{E3}o", ParaRaios = "Para-raios", LuaNova = "Lua Nova", QuatroFases = "Quatro Fases", LinhaDeCorte = "Linha de Corte", PontoCruz = "Ponto Cruz", Carcere = "C\u{E1}rcere", PenaTripla = "Pena Tripla", VooDaFenix = "Voo da F\u{EA}nix", BigornaDoCeu = "Bigorna do C\u{E9}u", UltimoFio = "\u{DA}ltimo Fio", NoiteCheia = "Noite Cheia", SoproBranco = "Sopro Branco", LuaBranca = "Lua Branca", Lotus = "L\u{F3}tus", DragaoDeNeve = "Drag\u{E3}o de Neve", AsasDoInverno = "Asas do Inverno", Vortice = "Vórtice", Laminas = "Lâminas", Ruina = "Ruína", MaosDaCova = "Mãos da Cova", Orbita = "Órbita", SemPeso = "Sem Peso", Constelacao = "Constelação", FimDoCeu = "Fim do Céu", Helice = "Hélice", MilAgulhas = "Mil Agulhas", QuedaDoFalcao = "Queda do Falcão", Mordaca = "Mordaça", JuizoDaMontanha = "Juízo da Montanha", CruzRubra = "Cruz Rubra", RodaDeFacas = "Roda de Facas", DancaDasSombras = "Dança das Sombras", SeteSombras = "Sete Sombras" }

Armas.NOMES = { Fogareu = "Fogar\u{E9}u", MareAlta = "Mar\u{E9} Alta", Trovoada = "Trovoada", Minguante = "Minguante", Atropos = "\u{C1}tropos", Sentenca = "Senten\u{E7}a", Geada = "Geada", Astral = "Cajado Astral", Lanterna = "Necromante Lanterna" }

-- as armas da colecao (docs/colecao.md): saem dos baus dos chefes
Armas.COLECAO = { "Minguante", "Atropos", "Trovoada", "MareAlta", "Fogareu" }

-- na ordem das teclas 1, 2, 3...
Armas.ORDEM = { "Espada", "Lanca", "Machado", "Cajado", "Necromante", "Adagas" }

return Armas
