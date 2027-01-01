-- Armaduras e armas dos inimigos do castelo: os Ocos, armaduras vazias com um fogo rubro dentro. Feito com Malhas. Destino: ServerStorage
-- vestir(modelo) tira as pecas "Osso" e desenha de novo, pelo nome do modelo. Medidas no espaco de cada membro: -Z e a frente.
-- Os outros inimigos ficam em ModelosMobs (castelo) e ModelosMobsGelo (vila), e entram aqui no fim.

local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())
local Neon, Metal, Fabric, Wood = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Wood
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

local M = {}
-- corpo = cor do membro por baixo da armadura; forro = em que membros ele aparece (sem a lista, em todos)
M.LISTA = {
	Cavaleiro = { corpo = rgb(30, 30, 38) },
	Besteiro = { corpo = rgb(44, 34, 34) },
	Carrasco = { corpo = rgb(24, 22, 26), escala = 1.28 },
	ReiOco = { corpo = rgb(18, 15, 20), escala = 1.75 },
}

local EYE = { rgb(255, 48, 60), Neon, "Nucleo" }
local VOID = { rgb(10, 8, 12) }
local STEEL, DARK, EDGE = { rgb(112, 118, 134), Metal }, { rgb(58, 61, 74), Metal }, { rgb(168, 172, 184), Metal }
local BLACK, BLACK2 = { rgb(52, 49, 60), Metal }, { rgb(34, 31, 40), Metal }
local GOLD = { rgb(206, 158, 72), Metal }
local RED, RED2 = { rgb(140, 24, 36), Fabric }, { rgb(84, 16, 28), Fabric }
local HIDE, WOOD = { rgb(92, 64, 46) }, { rgb(84, 58, 40), Wood }

-- Casco: aneis { y, meia largura, meia profundidade, x, z } de cantos arredondados, ligados por uma curva. o: em, quina, passo, tom
local function casco(d, ink, rings, o)
	o = o or {}
	local at, power, each = o.em or CFrame.identity, 2 / (o.quina or 3.4), o.passo or 4
	local lists = {}
	for k = 1, 5 do
		local list = {}
		for i, r in rings do
			list[i] = r[k] or 0
		end
		lists[k] = Malhas.spline(list, each)
	end
	local last = #lists[1]
	local n = o.lados or 20
	d:grade(ink, n, last + 1, true, function(i, j)
		local k = math.clamp(j, 1, last)
		local open = if j == 0 or j == last + 1 then 0 else 1
		local a = i / n * TAU
		local c, s = math.cos(a), math.sin(a)
		local x, z = math.sign(c) * math.abs(c) ^ power * lists[2][k] * open, math.sign(s) * math.abs(s) ^ power * lists[3][k] * open
		return at * V(lists[4][k] + x, lists[1][k], lists[5][k] + z), o.tom and o.tom((k - 1) / (last - 1), a)
	end)
end

-- borda mais clara em volta de uma placa
local function filete(d, ink, y, w, z, r, ox, oz)
	casco(d, ink, { { y - r, w - 0.01, z - 0.01, ox, oz }, { y, w + r, z + r, ox, oz }, { y + r, w - 0.01, z - 0.01, ox, oz } }, { passo = 2 })
end

local function corpo()
	local c = {}
	for _, name in { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "Espada" } do
		c[name] = Malhas.novo()
		c[name].leve = true -- muitos em cena
	end
	return c
end

-- Pano que cai do tronco: de x0 a x1, de top ate base, rasgado embaixo
local function pano(d, ink, x0, x1, top, base, z, out, seed, thick)
	d:pano(ink, 12, 8, function(u, v)
		local x = x0 + (x1 - x0) * u
		local rag = (math.noise(u * 7 + seed, 3.3) + 0.4) * 0.55
		local y = top + (base + rag - top) * v
		local fold = math.sin(u * 15 + seed) * 0.07 * v
		return V(x * (1 + 0.12 * v), y, z + out * v ^ 1.3 + fold * math.sign(out)), 0.72 + 0.28 * math.cos(u * 15 + seed) ^ 2
	end, thick or 0.04)
end

-- armadura de placas comum aos ocos; o: aco, escuro, fio, grossura
local function placas(c, o)
	local A, B, E, k = o.aco, o.escuro, o.fio, o.grossura or 1
	local torso = c.Torso
	casco(torso, A, { { -0.42, 0.86 * k, 0.5 * k }, { 0, 0.98 * k, 0.62 * k, 0, -0.04 }, { 0.5, 1.07 * k, 0.7 * k, 0, -0.07 }, { 0.88, 1.02 * k, 0.6 * k, 0, -0.02 }, { 1.08, 0.62 * k, 0.42 * k } }, { tom = function(t)
		return 0.7 + 0.3 * t
	end })
	torso:tubo(E, { V(0, 0.92, -0.58 * k), V(0, 0.45, -0.8 * k), V(0, -0.02, -0.7 * k), V(0, -0.4, -0.54 * k) }, { 0.03, 0.055, 0.05, 0.02 }, { lados = 6 }) -- quina do peito
	for s = -1, 1, 2 do
		torso:tubo(E, { V(0.1 * s, 0.98, -0.5 * k), V(0.55 * s, 0.62, -0.74 * k), V(0.95 * s, 0.34, -0.5 * k) }, { 0.02, 0.04, 0.02 }, { lados = 6 })
	end
	casco(torso, B, { { -0.66, 0.98 * k, 0.56 * k }, { -0.5, 1.04 * k, 0.6 * k }, { -0.34, 0.95 * k, 0.55 * k } }, { passo = 2 }) -- cinto
	torso:bola(E, V(0, -0.5, -0.62 * k), V(0.42, 0.36, 0.16), nil, 0.8)
	for i = 0, 1 do -- saiote de laminas
		casco(torso, if i == 0 then A else B, { { -1.0 - i * 0.22, (1.12 + i * 0.05) * k, (0.66 + i * 0.05) * k }, { -0.84 - i * 0.22, (1.08 + i * 0.05) * k, (0.64 + i * 0.05) * k }, { -0.62 - i * 0.22, (0.98 + i * 0.05) * k, (0.56 + i * 0.05) * k } }, { passo = 2 })
	end
	casco(torso, B, { { 0.9, 0.5, 0.46 }, { 1.1, 0.5, 0.48 }, { 1.3, 0.42, 0.44 } }, { quina = 2.4 }) -- gola
	for s = -1, 1, 2 do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		for i = 0, 2 do -- ombreira em tres laminas
			local w = (0.72 - i * 0.05) * k
			local y = 0.62 - i * 0.24
			casco(arm, if i == 1 then B else A, { { y - 0.12, w, w, 0.05 * s }, { y + 0.12, w * 0.98, w * 0.98, 0.05 * s }, { y + 0.36, w * 0.8, w * 0.8, 0.02 * s }, { y + 0.5, w * 0.36, w * 0.36 } }, { quina = 2.8, passo = 3 })
		end
		filete(arm, E, 0.5, 0.72 * k, 0.72 * k, 0.035, 0.05 * s)
		casco(arm, A, { { -0.72, 0.56 * k, 0.56 * k }, { -0.4, 0.6 * k, 0.6 * k }, { -0.12, 0.54 * k, 0.54 * k } }) -- braçal
		filete(arm, E, -0.14, 0.54 * k, 0.54 * k, 0.03)
		casco(arm, B, { { -1.06, 0.42, 0.44 }, { -0.94, 0.56, 0.56 }, { -0.7, 0.57, 0.57 } }, { passo = 2 }) -- manopla
		arm:tubo(A, { V(0.56 * s * k, -0.02, 0), V(0.74 * s * k, 0.06, 0.1), V(0.9 * s * k, 0.2, 0.24) }, { 0.2, 0.12, 0.01 }, { lados = 8 }) -- cotoveleira
		local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
		casco(leg, A, { { 0.12, 0.54 * k, 0.55 * k }, { 0.5, 0.57 * k, 0.58 * k }, { 0.82, 0.52 * k, 0.52 * k } })
		casco(leg, A, { { -0.78, 0.53 * k, 0.55 * k }, { -0.4, 0.57 * k, 0.6 * k, 0, -0.02 }, { -0.12, 0.53 * k, 0.55 * k } })
		leg:bola(E, V(0, 0, -0.5 * k), V(0.62, 0.56, 0.42), nil, 0.9) -- joelho
		leg:tubo(E, { V(0, -0.14, -0.62 * k), V(0, -0.45, -0.68 * k), V(0, -0.78, -0.58 * k) }, { 0.02, 0.045, 0.02 }, { lados = 6 })
		casco(leg, B, { { -1, 0.55 * k, 0.72 * k, 0, -0.16 }, { -0.9, 0.55 * k, 0.7 * k, 0, -0.14 }, { -0.68, 0.53 * k, 0.56 * k, 0, -0.02 } }, { passo = 2 }) -- escarpe
	end
end

local function elmo(head, A, B, E, k, eye)
	eye = eye or EYE
	casco(head, A, { { -0.66, 0.4 * k, 0.46 * k, 0, -0.04 }, { -0.42, 0.58 * k, 0.66 * k, 0, -0.06 }, { 0, 0.66 * k, 0.74 * k, 0, -0.04 }, { 0.36, 0.65 * k, 0.72 * k }, { 0.64, 0.48 * k, 0.54 * k }, { 0.8, 0.14 * k, 0.16 * k } }, { quina = 2.7, tom = function(t)
		return 0.72 + 0.28 * t
	end })
	-- fresta escura com a brasa la dentro
	head:tubo(VOID, { V(-0.56 * k, 0.1, -0.5 * k), V(-0.3 * k, 0.08, -0.74 * k), V(0, 0.05, -0.8 * k), V(0.3 * k, 0.08, -0.74 * k), V(0.56 * k, 0.1, -0.5 * k) }, { 0.06, 0.1, 0.1, 0.1, 0.06 }, { lados = 8, chato = 0.5, cima = V(0, 0, 1) })
	for s = -1, 1, 2 do
		head:tubo(eye, { V(0.1 * s, 0.05, -0.86 * k), V(0.28 * s, 0.09, -0.82 * k), V(0.44 * s, 0.13, -0.7 * k) }, { 0.02, 0.055, 0.01 }, { lados = 6 })
	end
	head:tubo(E, { V(-0.62 * k, 0.24, -0.4 * k), V(-0.34 * k, 0.24, -0.74 * k), V(0, 0.2, -0.82 * k), V(0.34 * k, 0.24, -0.74 * k), V(0.62 * k, 0.24, -0.4 * k) }, { 0.03, 0.06, 0.08, 0.06, 0.03 }, { lados = 7 })
	head:tubo(E, { V(0, 0.2, -0.82 * k), V(0, -0.2, -0.86 * k), V(0, -0.6, -0.56 * k) }, { 0.07, 0.06, 0.02 }, { lados = 7 })
	for s = -1, 1, 2 do -- respiros
		for i = 0, 2 do
			head:tubo(VOID, { V((0.16 + i * 0.12) * s * k, -0.16, (-0.79 + i * 0.05) * k), V((0.15 + i * 0.11) * s * k, -0.4, (-0.72 + i * 0.05) * k) }, 0.028, { lados = 5, passo = 1 })
		end
	end
end

-- Espada reta: lamina para -Z
local function espada(d, A, E, G, long, wide, glow)
	d:lamina(A, wide * 0.3, { { 0.42, wide * 0.5 }, { long * 0.5, wide * 0.46 }, { long * 0.85, wide * 0.38 }, { long, 0.01 } }, { vinco = 0.35, passo = 3 })
	if glow then
		d:lamina(EYE, wide * 0.33, { { 0.6, 0.03 }, { long * 0.45, 0.05 }, { long * 0.78, 0.01 } }, { passo = 3, fatias = 4 })
	end
	d:tubo(G, { V(0, -wide * 1.7, -0.5), V(0, -wide * 0.7, -0.36), V(0, 0, -0.34), V(0, wide * 0.7, -0.36), V(0, wide * 1.7, -0.5) }, { 0.05, 0.1, 0.13, 0.1, 0.05 }, { lados = 8 })
	d:tubo(HIDE, { V(0, 0, -0.3), V(0, 0, 0.2), V(0, 0, 0.7) }, { 0.08, 0.095, 0.08 }, { lados = 8 })
	d:bola(G, V(0, 0, 0.8), 0.27, nil, 0.8)
end

---------------------------------------------------------------- Cavaleiro

function M.Cavaleiro()
	local c = corpo()
	placas(c, { aco = STEEL, escuro = DARK, fio = EDGE })
	elmo(c.Head, STEEL, DARK, EDGE, 1)
	-- penacho rubro
	for i = 0, 4 do
		c.Head:tubo(RED, { V(0, 0.74, -0.2 + i * 0.1), V(0, 1.14 - i * 0.03, 0.02 + i * 0.16), V(0, 1.02 - i * 0.12, 0.6 + i * 0.13), V(0, 0.56 - i * 0.16, 1 + i * 0.06) }, { 0.05, 0.12, 0.11, 0.01 }, { lados = 7 })
	end
	pano(c.Torso, RED, -0.42, 0.42, -0.5, -1.95, -0.66, -0.2, 2)
	pano(c.Torso, RED2, -0.5, 0.5, -0.5, -1.9, 0.62, 0.24, 5)
	c.Torso:bola(GOLD, V(0, 0.42, -0.84), V(0.26, 0.34, 0.1), nil, 0.6)
	espada(c.Espada, EDGE, EDGE, GOLD, 3.9, 0.46)
	-- escudo no braco esquerdo: encara para fora
	local arm = c["Left Arm"]
	arm.giro = CFrame.new(-0.62, -0.35, -0.1) * CFrame.Angles(0, -PI / 2, 0) -- -Z do escudo aponta para fora
	arm:grade(DARK, 14, 12, false, function(i, j)
		local u, v = i / 14 * 2 - 1, j / 12
		local half = 0.95 * (if v < 0.45 then 1 else math.sqrt(math.max(0, 1 - ((v - 0.45) / 0.55) ^ 2.2)))
		return V(u * half, 0.95 - v * 2.5, -0.26 + 0.3 * u * u), 0.7 + 0.3 * (1 - math.abs(u))
	end, false)
	arm:grade(DARK, 14, 12, false, function(i, j)
		local u, v = i / 14 * 2 - 1, j / 12
		local half = 0.95 * (if v < 0.45 then 1 else math.sqrt(math.max(0, 1 - ((v - 0.45) / 0.55) ^ 2.2)))
		return V(u * half, 0.95 - v * 2.5, -0.16 + 0.3 * u * u), 0.5
	end, true)
	local rim = {}
	for j = 0, 10 do
		local v = j / 10
		rim[j + 1] = V(-0.95 * (if v < 0.45 then 1 else math.sqrt(math.max(0, 1 - ((v - 0.45) / 0.55) ^ 2.2))), 0.95 - v * 2.5, 0.06 - 0.26 * math.max(0, v - 0.45) ^ 2)
	end
	arm:tubo(EDGE, rim, 0.06, { lados = 6, passo = 2 })
	for i, p in rim do
		rim[i] = V(-p.X, p.Y, p.Z)
	end
	arm:tubo(EDGE, rim, 0.06, { lados = 6, passo = 2 })
	arm:tubo(EDGE, { V(-0.95, 0.95, 0.06), V(0, 0.95, -0.24), V(0.95, 0.95, 0.06) }, 0.06, { lados = 6 })
	arm:tubo(GOLD, { V(0, 0.75, -0.3), V(0, -0.1, -0.34), V(0, -1.2, -0.26) }, { 0.04, 0.07, 0.02 }, { lados = 6 })
	arm:bola(GOLD, V(0, 0.1, -0.34), V(0.5, 0.5, 0.26), nil, 0.9)
	arm.giro = CFrame.identity
	return c
end

---------------------------------------------------------------- Besteiro: couro, capuz de malha e chapeu de ferro

function M.Besteiro()
	local c = corpo()
	local torso = c.Torso
	casco(torso, HIDE, { { -0.6, 1.02, 0.56 }, { 0, 1.03, 0.58, 0, -0.02 }, { 0.6, 1.06, 0.6, 0, -0.03 }, { 1.05, 0.9, 0.5 } })
	for i = 0, 3 do -- tiras com rebites
		filete(torso, { rgb(58, 42, 34) }, -0.5 + i * 0.4, 1.04, 0.58, 0.05, 0, -0.02)
	end
	casco(torso, { rgb(58, 42, 34) }, { { -1.3, 1.16, 0.74 }, { -0.9, 1.1, 0.66 }, { -0.55, 1.02, 0.56 } }, { passo = 2 })
	pano(torso, RED2, -0.9, 0.9, 1.05, -0.9, 0.58, 0.3, 8)
	local head = c.Head
	casco(head, DARK, { { -0.8, 0.84, 0.66, 0, 0.04 }, { -0.55, 0.66, 0.64, 0, 0.02 }, { 0, 0.64, 0.68 }, { 0.4, 0.62, 0.66 }, { 0.62, 0.4, 0.42 } }, { quina = 2.5 })
	head:bola(VOID, V(0, 0.02, -0.5), V(0.84, 0.66, 0.44), nil, 1)
	for s = -1, 1, 2 do
		head:bola(EYE, V(0.2 * s, 0.06, -0.7), V(0.17, 0.09, 0.1), nil, 0.6)
	end
	casco(head, STEEL, { { 0.26, 1.04, 1.1 }, { 0.34, 0.98, 1.04 }, { 0.44, 0.68, 0.72 }, { 0.7, 0.56, 0.6 }, { 0.92, 0.18, 0.2 } }, { quina = 2.2 })
	filete(head, EDGE, 0.28, 1.04, 1.1, 0.035)
	for s = -1, 1, 2 do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		casco(arm, STEEL, { { 0.5, 0.64, 0.64, 0.04 * s }, { 0.82, 0.62, 0.62, 0.04 * s }, { 1.08, 0.36, 0.36 } }, { quina = 2.6 })
		casco(arm, HIDE, { { -0.84, 0.55, 0.55 }, { -0.5, 0.57, 0.57 }, { -0.16, 0.54, 0.54 } })
		for i = 0, 1 do
			filete(arm, DARK, -0.68 + i * 0.3, 0.56, 0.56, 0.04)
		end
		local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
		casco(leg, HIDE, { { -1, 0.55, 0.68, 0, -0.14 }, { -0.8, 0.55, 0.62, 0, -0.08 }, { -0.4, 0.56, 0.57 }, { -0.14, 0.58, 0.58 } })
		leg:bola(STEEL, V(0, 0.02, -0.48), V(0.56, 0.5, 0.36), nil, 0.8)
	end
	-- aljava
	torso:tubo(HIDE, { V(0.55, -0.5, 0.78), V(0.2, 0.3, 0.84), V(-0.2, 1.1, 0.8) }, { 0.2, 0.23, 0.26 }, { lados = 8 })
	for i = -1, 1 do
		torso:tubo(WOOD, { V(-0.2 + i * 0.1, 1.1, 0.8 + 0.05 * i), V(-0.38 + i * 0.13, 1.6, 0.8 + 0.06 * i) }, 0.035, { lados = 5, passo = 1 })
		torso:bola(RED, V(-0.38 + i * 0.13, 1.56, 0.8 + 0.06 * i), V(0.14, 0.3, 0.14), nil, 0.5)
	end
	-- besta
	local d = c.Espada
	d:tubo(WOOD, { V(0, -0.1, 0.9), V(0, -0.02, 0.3), V(0, 0.06, -0.6), V(0, 0.08, -1.9) }, { 0.19, 0.13, 0.13, 0.12 }, { lados = 8 })
	d:tubo(DARK, { V(-1.5, 0.12, -1.05), V(-0.95, 0.12, -1.6), V(0, 0.12, -1.86), V(0.95, 0.12, -1.6), V(1.5, 0.12, -1.05) }, { 0.04, 0.1, 0.14, 0.1, 0.04 }, { lados = 7 })
	d:tubo(EDGE, { V(-1.48, 0.14, -1.05), V(0, 0.2, -0.5), V(1.48, 0.14, -1.05) }, 0.02, { lados = 4, passo = 1 })
	d:tubo(EYE, { V(0, 0.24, -0.5), V(0, 0.24, -1.4), V(0, 0.24, -2.1) }, { 0.03, 0.035, 0.005 }, { lados = 6 })
	d:tubo(DARK, { V(0, -0.1, -0.1), V(0, -0.34, 0), V(0, -0.36, 0.3) }, 0.04, { lados = 5 })
	for _, group in d.ordem do -- na mira o punho fica de lado: gira a besta para o arco ficar deitado
		for i, p in group.points do
			group.points[i] = V(p.Y, -p.X, p.Z)
		end
	end
	return c
end

---------------------------------------------------------------- Carrasco: grande, capuz de ferro e machado

function M.Carrasco()
	local c = corpo()
	placas(c, { aco = BLACK, escuro = BLACK2, fio = STEEL, grossura = 1.08 })
	local head = c.Head
	-- elmo de balde, com uma cruz acesa
	casco(head, BLACK, { { -0.7, 0.62, 0.66 }, { -0.5, 0.7, 0.74 }, { 0.2, 0.72, 0.76 }, { 0.62, 0.68, 0.72 }, { 0.74, 0.4, 0.44 } }, { quina = 3, tom = function(t)
		return 0.68 + 0.32 * t
	end })
	head:tubo(EYE, { V(-0.44, 0.14, -0.7), V(0, 0.14, -0.8), V(0.44, 0.14, -0.7) }, { 0.01, 0.06, 0.01 }, { lados = 6 })
	head:tubo(EYE, { V(0, 0.44, -0.78), V(0, 0.1, -0.8), V(0, -0.5, -0.76) }, { 0.005, 0.04, 0.005 }, { lados = 6 })
	for _, y in { -0.52, 0.5 } do
		filete(head, STEEL, y, 0.71, 0.75, 0.045)
	end
	for s = -1, 1, 2 do
		head:tubo(EDGE, { V(0.64 * s, 0.4, 0), V(1.05 * s, 0.5, -0.05), V(1.34 * s, 0.9, -0.15), V(1.3 * s, 1.4, -0.35) }, { 0.19, 0.17, 0.11, 0.006 }, { lados = 9 })
		head:argola(GOLD, CFrame.new(0.74 * s, 0.42, 0) * CFrame.Angles(0, PI / 2, 0), 0.19, 0.045, 12)
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		for i = -1, 1 do
			arm:tubo(EDGE, { V(0.3 * s, 1, i * 0.34), V(0.5 * s, 1.32, i * 0.4), V(0.62 * s, 1.72 - math.abs(i) * 0.2, i * 0.48) }, { 0.13, 0.09, 0.006 }, { lados = 7 })
		end
	end
	pano(c.Torso, RED2, -0.56, 0.56, -0.5, -1.95, -0.72, -0.24, 4)
	pano(c.Torso, RED2, -1, 1, 0.95, -2, 0.66, 0.5, 11)
	for s = -1, 1, 2 do -- correntes cruzadas no peito
		for i = 0, 6 do
			local u = i / 6
			c.Torso:argola(EDGE, CFrame.new((-0.8 + 1.6 * u) * s, 0.8 - 1.1 * u, -0.66 - 0.2 * math.sin(PI * u)) * CFrame.Angles(0, if i % 2 == 0 then 0.2 else 1.3, 0.9 * s), 0.11, 0.032, 8)
		end
	end
	-- machado de duas maos
	local d = c.Espada
	d:tubo(WOOD, { V(0, 0, 1.5), V(0, 0, 0), V(0, 0, -1.6), V(0, 0, -3.5) }, { 0.1, 0.11, 0.1, 0.11 }, { lados = 8 })
	for s = -1, 1, 2 do
		local big = if s > 0 then 1 else 0.7
		local at = V(0, 0.25 * s, -2.9)
		-- pescoco escuro e a meia-lua afiada por fora
		d:arco(DARK, 0.24, V(0, 0, -2.9), 90 * s - 24, 90 * s + 24, function()
			return 0.05
		end, function()
			return 1.5 * big
		end, { passos = 10 })
		d:arco(EDGE, 0.2, at, 90 * s - 68, 90 * s + 68, function(t)
			return (1.02 + 0.86 * (t * 2 - 1) ^ 2) * big
		end, function()
			return 1.92 * big
		end, { passos = 26, chanfro = 0.3 * big, costas = 0.06 })
	end
	d:tubo(EDGE, { V(0, 0, -3.4), V(0, 0, -3.9), V(0, 0, -4.5) }, { 0.15, 0.1, 0.005 }, { lados = 8 })
	for _, z in { -2.3, -3.45 } do
		d:argola(GOLD, CFrame.new(0, 0, z), 0.14, 0.05, 12)
	end
	d:bola(EYE, V(0, 0, -2.9), V(0.34, 0.3, 0.3), nil, 0.7)
	d:bola(EDGE, V(0, 0, 1.55), 0.34, nil, 0.7)
	return c
end

---------------------------------------------------------------- Rei Oco

function M.ReiOco()
	local c = corpo()
	placas(c, { aco = BLACK, escuro = BLACK2, fio = GOLD, grossura = 1.05 })
	local head, torso = c.Head, c.Torso
	elmo(head, BLACK, BLACK2, GOLD, 1.02)
	-- coroa partida: pontas altas, uma quebrada e uma faltando
	filete(head, GOLD, 0.42, 0.68, 0.75, 0.07)
	for i = 0, 8 do
		if i ~= 5 then
			local a = i / 9 * TAU + PI
			local dir = V(math.sin(a), 0, math.cos(a))
			local tall = if i == 0 then 1.5 elseif i == 4 then 0.5 elseif i % 2 == 0 then 1.15 else 0.8
			local at = V(dir.X * 0.68, 0.44, dir.Z * 0.75)
			head:tubo(GOLD, { at, at + dir * 0.06 + V(0, tall * 0.5, 0), at + dir * 0.2 + V(0, tall, 0) }, { 0.15, 0.1, if i == 4 then 0.07 else 0.006 }, { lados = 6 })
			if i % 2 == 0 and i ~= 4 then
				head:bola(EYE, at + dir * 0.1 + V(0, 0.16, 0), 0.19, nil, 0.6)
			end
		end
	end
	for s = -1, 1, 2 do -- fogo que escapa da fresta
		head:chama(EYE, CFrame.new(0.52 * s, 0.12, -0.52) * CFrame.Angles(0.6, 0, -0.9 * s), 0.62, 0.13, 0.12)
	end
	-- peito rachado com o fogo dentro
	torso:tubo(EYE, { V(0.1, 0.78, -0.72), V(-0.12, 0.52, -0.84), V(0.1, 0.3, -0.86), V(-0.06, 0.04, -0.78), V(0.08, -0.24, -0.66) }, { 0.01, 0.07, 0.1, 0.06, 0.005 }, { lados = 6, passo = 2 })
	for _, crack in { { V(-0.1, 0.5, -0.84), V(-0.42, 0.62, -0.8), V(-0.66, 0.5, -0.72) }, { V(0.1, 0.3, -0.86), V(0.4, 0.2, -0.82), V(0.58, 0.34, -0.76) }, { V(-0.05, 0.05, -0.8), V(-0.34, -0.08, -0.74), V(-0.46, -0.26, -0.64) } } do
		torso:tubo(EYE, crack, { 0.05, 0.03, 0.003 }, { lados = 5, passo = 2 })
	end
	-- ombreiras com pontas em leque
	for s = -1, 1, 2 do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		for i = -2, 2 do
			local a = i * 0.42
			arm:tubo(if i % 2 == 0 then GOLD else BLACK, { V(0.34 * s, 0.94, 0.3 * i), V(0.66 * s, 1.24, 0.4 * i), V((1.06 - math.abs(i) * 0.08) * s, 1.78 - math.abs(i) * 0.22, 0.5 * i + a * 0.2) }, { 0.15, 0.1, 0.005 }, { lados = 7 })
		end
		arm:bola(EYE, V(0.62 * s, 0.66, -0.34), V(0.14, 0.26, 0.26), nil, 0.7)
	end
	-- capa longa e rasgada, com gola de pele
	pano(torso, RED, -1.15, 1.15, 1, -2.7, 0.62, 1.2, 3, 0.06)
	pano(torso, RED2, -1.05, 1.05, 0.95, -2.3, 0.72, 0.9, 9, 0.05)
	for i = 0, 10 do
		local u = i / 10 * 2 - 1
		torso:bola({ rgb(74, 64, 66), Fabric }, V(1.15 * u, 1.08 - 0.16 * u * u, 0.52 - 0.34 * math.abs(u) ^ 2), V(0.5, 0.42, 0.46), function(dir)
			return 1 + 0.16 * math.noise(dir.X * 4 + i, dir.Y * 4, dir.Z * 4)
		end, 0.9)
	end
	pano(torso, RED, -0.5, 0.5, -0.5, -1.95, -0.7, -0.24, 6)
	torso:tubo(GOLD, { V(-0.5, -0.56, -0.72), V(0, -0.62, -0.8), V(0.5, -0.56, -0.72) }, 0.06, { lados = 6 })
	-- montante: lamina larga, serrilhada perto da guarda, com o fogo no meio
	local d = c.Espada
	espada(d, STEEL, EDGE, GOLD, 5.6, 0.72, true)
	for s = -1, 1, 2 do
		for i = 0, 2 do
			d:tubo(STEEL, { V(0, 0.28 * s, -0.95 - i * 0.42), V(0, 0.5 * s, -1.08 - i * 0.42), V(0, 0.72 * s - i * 0.05 * s, -0.96 - i * 0.42) }, { 0.1, 0.06, 0.004 }, { lados = 5, passo = 2 })
		end
		d:tubo(GOLD, { V(0, 1.1 * s, -0.48), V(0, 1.4 * s, -0.66), V(0, 1.36 * s, -1.02) }, { 0.08, 0.06, 0.005 }, { lados = 6 })
	end
	d:bola(EYE, V(0, 0, -0.36), V(0.34, 0.34, 0.34), nil, 0.8)
	return c
end

---------------------------------------------------------------- os outros

local H = { casco = casco, filete = filete, corpo = corpo, placas = placas, elmo = elmo }
for _, name in { "ModelosMobs", "ModelosMobsGelo" } do
	require(game:GetService("ServerStorage"):WaitForChild(name):Clone())(M, H)
end

---------------------------------------------------------------- montagem

-- corpo de dentro, de cantos redondos: o membro quadrado fica invisivel e so este aparece entre as placas
local FORRO = { Head = { 0.56, 0.42, 0.44 }, Torso = { 0.97, 0.98, 0.5 } }
function M.desenhos(name)
	local c, only = M[name](), M.LISTA[name].forro
	for limb, drawing in c do
		if limb ~= "Espada" and not (only and not table.find(only, limb)) then
			local f = FORRO[limb] or { 0.99, 0.47, 0.48 }
			casco(drawing, { M.LISTA[name].corpo, Fabric }, { { -f[1], f[2] * 0.9, f[3] * 0.9 }, { -f[1] * 0.8, f[2], f[3] }, { f[1] * 0.8, f[2], f[3] }, { f[1], f[2] * 0.86, f[3] * 0.86 } }, { quina = 4.5, passo = 2, lados = 16 })
		end
	end
	return c
end

function M.vestir(model)
	local scale = model:GetScale()
	if scale ~= 1 then
		model:ScaleTo(1)
	end
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Osso" then
			p:Destroy()
		end
	end
	local triangles = 0
	for limb, drawing in M.desenhos(model.Name) do
		if limb ~= "Espada" then
			model[limb].Transparency = 1
		end
		triangles += drawing:montar(model[limb], "Osso", model.Name .. "/" .. limb)
		task.wait()
	end
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	return triangles
end

return M
