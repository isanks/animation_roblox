-- Desenho liso das armas, feito com Malhas. GeradorR6 monta ReplicatedStorage.ArmasModelos com ele. Destino: ServerStorage
-- A arma aponta para -Z e a mao fica na origem. p(f, y, x): f = distancia da mao para a ponta, y = altura da lamina, x = espessura.
-- Nomes que o cliente conhece: "Nucleo" pulsa, "Halo" e a luz em volta dele, "Pedra" gira em volta do cabo, "Alma" sai nas skills,
-- "Mandibula" bate (ArmasVisual, EfeitosArmas).
-- Por arma: cor do cabo, bainha (lugar guardado, em relacao ao tronco), brilho (centro da luz) e fio (trecho da lamina que deixa rastro).

local ServerStorage = game:GetService("ServerStorage")
local Malhas = require(ServerStorage.Malhas:Clone())

local Neon, Slate, Metal, Glass, Wood, Fabric = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Glass, Enum.Material.Wood, Enum.Material.Fabric
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

local function p(f, y, x)
	return V(x or 0, y or 0, -f)
end
local function at(f, y, x)
	return CFrame.new(x or 0, y or 0, -f)
end
local function spin(a) -- roda em volta do cabo
	return CFrame.Angles(0, 0, a)
end
local FLAT = V(1, 0, 0) -- para tubos achatados no plano da lamina

local STEEL, CHROME = { rgb(226, 230, 242), Metal }, { rgb(196, 200, 216), Metal }
local GOLD, OLD_GOLD = { rgb(246, 178, 74), Metal }, { rgb(196, 148, 70), Metal }
local BONE, WORN = { rgb(214, 198, 160) }, { rgb(168, 148, 112) }
local SOUL = rgb(50, 235, 110)
local function core(color)
	return { color, Neon, "Nucleo" }
end
local function halo(color, clear)
	return { color, Neon, "Halo", clear or 0.8 }
end

-- pontos de um arco no plano da lamina: 0 grau aponta para a ponta da arma
local function arco(f, y, radius, from, to, count)
	local list = {}
	for i = 0, count do
		local a = math.rad(from + (to - from) * i / count)
		list[i + 1] = p(f + math.cos(a) * radius, y + math.sin(a) * radius)
	end
	return list
end

-- cordao enrolado no cabo, nos dois sentidos
local function braid(d, ink, from, to, radius, turns, thick)
	for s = -1, 1, 2 do
		local list, n = {}, turns * 8
		for i = 0, n do
			local a = i / 8 * TAU * s
			list[i + 1] = p(from + (to - from) * i / n, math.cos(a) * radius, math.sin(a) * radius)
		end
		d:tubo(ink, list, thick, { lados = 6, passo = 1 })
	end
end

-- anel em volta do cabo
local function ring(d, ink, f, radius, thick)
	d:argola(ink, at(f), radius, thick, 18)
end

-- haste torneada, com nos
local function shaft(d, ink, from, to, radius, knots)
	local list, radii = {}, {}
	for i = 0, 12 do
		local f = from + (to - from) * i / 12
		list[i + 1] = p(f)
		radii[i + 1] = radius * (1 + (if knots and i % 3 == 0 then 0.16 else 0))
	end
	d:tubo(ink, list, radii, { lados = 12, passo = 2, tom = function(t)
		return 0.8 + 0.2 * math.sin(t * 90) ^ 2
	end })
end

-- pena ou garra curva: nasce em `a`, passa por `b` e afina ate `c`
local function claw(d, ink, a, b, c, wide, flat)
	d:tubo(ink, { a, a:Lerp(b, 0.6), b, c }, { wide * (if flat then 1.5 else 0.9), wide * 1.1, wide * 0.7, 0.005 }, { lados = 9, chato = flat or 1, cima = if flat then FLAT else nil })
end

-- couro enrolado: voltas altas e baixas, mais escuras nos vincos
local function wrap(d, ink, from, to, radius, turns)
	local list, radii = {}, {}
	for i = 0, turns * 2 do
		list[i + 1] = p(from + (to - from) * i / (turns * 2))
		radii[i + 1] = radius * (if i % 2 == 0 then 0.84 else 1.08)
	end
	d:tubo(ink, list, radii, { lados = 14, passo = 3, tom = function(t)
		return 0.5 + 0.5 * math.sin(t * turns * PI) ^ 2
	end })
end

-- torneado: lista de { f, raio }, para ponteiras e virolas
local function turned(d, ink, cuts, sides)
	local list, radii = {}, {}
	for i, cut in cuts do
		list[i], radii[i] = p(cut[1]), cut[2]
	end
	d:tubo(ink, list, radii, { lados = sides or 16, passo = 4 })
end

-- lamina que so tem gume de um lado: `thick` no dorso
local function polished(f, v)
	return 0.72 + 0.28 * math.abs(2 * v - 1) ^ 0.8
end

---------------------------------------------------------------- lugares guardados

local BACK_DOWN = V(-0.55, -0.83, 0).Unit
local function onBack(slide)
	return CFrame.fromMatrix(V(0, 0, 0.72) - BACK_DOWN * slide, Vector3.zAxis, (-BACK_DOWN):Cross(Vector3.zAxis), -BACK_DOWN)
end
-- as adagas ficam cruzadas nas costas, um cabo sobre cada ombro
local function crossed(side)
	local down = V(-0.55 * side, -0.83, 0).Unit
	return CFrame.fromMatrix(V(0, 0, 0.7 + 0.12 * side) - down * 1.05, Vector3.zAxis, (-down):Cross(Vector3.zAxis), -down)
end
local FLIP = CFrame.Angles(0, PI, 0) -- ponta para cima

---------------------------------------------------------------- armas

local Armas = {}

-- Lua Partida: lamina curva com um veio de luar e a guarda em lua crescente
Armas.Espada = { cor = rgb(40, 42, 62), brilho = p(0.84), fio = { p(1.6), p(5.3, 0.6) }, desenho = function(d)
	local moon, night = rgb(98, 112, 255), { rgb(52, 58, 122), Metal }
	d:lamina(STEEL, 0.15, { { 0.75, 0.2, -0.16 }, { 1.05, 0.29, -0.27 }, { 1.8, 0.29, -0.31 }, { 2.8, 0.32, -0.34 }, { 3.7, 0.42, -0.27 }, { 4.5, 0.55, -0.06 }, { 5.1, 0.68, 0.28 }, { 5.55, 0.86, 0.84 } }, { perfil = 0.75, fatias = 12, passo = 5, tom = polished })
	-- dorso azul-noite, mais grosso
	d:lamina(night, 0.22, { { 0.78, 0.22, 0 }, { 1.2, 0.33, 0.04 }, { 2, 0.33, 0.07 }, { 2.9, 0.37, 0.09 }, { 3.8, 0.48, 0.2 }, { 4.5, 0.6, 0.4 }, { 5, 0.72, 0.66 } }, { perfil = 0.5, fatias = 8 })
	d:tubo(core(moon), { p(0.95, -0.02), p(1.8, 0.01), p(2.8, 0.03), p(3.7, 0.13), p(4.4, 0.3), p(4.85, 0.5) }, { 0.03, 0.045, 0.05, 0.045, 0.03, 0.004 }, { lados = 8, chato = 2.1, cima = FLAT })
	for i = 0, 2 do -- lascas de luz no dorso
		claw(d, night, p(1.42 + i * 0.75, 0.22 + i * 0.03), p(1.62 + i * 0.75, 0.39 + i * 0.03), p(1.98 + i * 0.75, 0.52 + i * 0.05), 0.085, 0.6)
	end
	-- lua crescente em volta da gema
	d:tubo(CHROME, arco(1.28, 0, 0.78, 62, 298, 10), { 0.006, 0.07, 0.11, 0.14, 0.155, 0.16, 0.155, 0.14, 0.11, 0.07, 0.006 }, { lados = 12 })
	d:tubo(night, arco(1.3, 0, 0.66, 100, 260, 8), { 0.01, 0.05, 0.07, 0.08, 0.08, 0.08, 0.07, 0.05, 0.01 }, { lados = 8 })
	d:bola({ rgb(150, 160, 255), Neon, "Nucleo" }, p(0.84), V(0.36, 0.36, 0.36), nil, 1)
	d:bola(halo(moon), p(0.84), V(0.58, 0.58, 0.58), nil, 1)
	ring(d, CHROME, 0.66, 0.15, 0.05)
	shaft(d, { rgb(34, 36, 54) }, 0.66, -0.66, 0.115)
	braid(d, { rgb(112, 122, 190) }, 0.58, -0.6, 0.118, 4, 0.026)
	ring(d, CHROME, -0.66, 0.14, 0.05)
	d:tubo(CHROME, arco(-0.94, 0, 0.24, -120, 120, 6), { 0.005, 0.05, 0.075, 0.085, 0.075, 0.05, 0.005 }, { lados = 9 })
	d:bola(core(moon), p(-0.92), 0.2, nil, 0.75)
end }

-- Asa de Falcao: folha longa com veio de vento e duas asas douradas
Armas.Lanca = { bainha = onBack(-0.4) * FLIP, cor = rgb(70, 52, 52), brilho = p(3.5), fio = { p(4), p(5.9) }, desenho = function(d)
	local wind, sea, cream = rgb(70, 196, 255), { rgb(34, 84, 120), Metal }, { rgb(255, 226, 160), Metal }
	d:lamina(STEEL, 0.15, { { 3.66, 0.05 }, { 3.85, 0.24 }, { 4.12, 0.36 }, { 4.5, 0.3 }, { 5.1, 0.19 }, { 5.7, 0.08 }, { 6.15, 0 } }, { perfil = 0.75, fatias = 12, passo = 5, tom = polished })
	d:lamina(sea, 0.24, { { 3.66, 0.05 }, { 3.9, 0.16 }, { 4.2, 0.2 }, { 4.7, 0.12 }, { 5.5, 0 } }, { perfil = 0.6 })
	d:tubo(core(wind), { p(3.7), p(4.1), p(4.6), p(5.4) }, { 0.045, 0.06, 0.045, 0.004 }, { lados = 8, chato = 2.9, cima = FLAT })
	for s = -1, 1, 2 do
		for i, tip in { V(4.72, 1.12, 0), V(4.3, 1.3, 0), V(3.86, 1.28, 0), V(3.46, 1.1, 0), V(3.12, 0.82, 0), V(2.88, 0.55, 0) } do -- penas em leque, de fora para dentro
			local base = p(3.44 - i * 0.05, 0.08 * s)
			local tipAt = p(tip.X, tip.Y * s)
			local belly = base:Lerp(tipAt, 0.55) + p(-0.24 + i * 0.015, 0.1 * s)
			d:tubo(if i % 2 == 1 then GOLD else cream, { base, base:Lerp(belly, 0.55), belly, tipAt }, { 0.06, 0.12, 0.115, 0.006 }, { lados = 10, chato = 0.34, cima = FLAT, passo = 4, tom = function(t)
				return 0.68 + 0.32 * t
			end })
		end
	end
	d:bola(GOLD, p(3.42), V(0.42, 0.42, 0.56), nil, 1.5)
	for s = -1, 1, 2 do
		d:bola(core(wind), p(3.44, 0, 0.17 * s), V(0.2, 0.26, 0.34), nil, 1)
	end
	d:bola(halo(wind), p(3.46), V(0.66, 0.6, 0.8), nil, 1)
	shaft(d, { rgb(74, 54, 50), Wood }, 3.3, -3.3, 0.1)
	for _, f in { 3.1, 2.5, 0.72, -0.72, -2.7 } do
		ring(d, GOLD, f, 0.125, 0.045)
	end
	braid(d, { rgb(40, 96, 132) }, 2.44, 0.78, 0.108, 3, 0.02)
	braid(d, { rgb(46, 110, 150) }, 0.64, -0.64, 0.108, 4, 0.026)
	-- flamulas presas abaixo da folha
	for s = -1, 1, 2 do
		d:pano({ rgb(40, 112, 156), Fabric }, 4, 12, function(u, v)
			return p(3.02 - v * 1.25, (0.1 + 0.13 * v + 0.07 * math.sin(v * 8)) * s + (u - 0.5) * 0.24 * (1 - v * 0.8), 0.1 * s * (1 + math.sin(v * 6)))
		end, 0.02)
	end
	d:tubo(GOLD, { p(-3.2), p(-3.45), p(-3.8), p(-4.25) }, { 0.1, 0.17, 0.11, 0.005 }, { lados = 12 })
end }

-- Rocha Viva: duas luas de basalto com lava nas rachaduras e fio de aco
Armas.Machado = {
	-- atravessado atras da cintura, com a lamina para a direita
	bainha = CFrame.fromMatrix(V(-0.95, -0.95, 0.78), Vector3.zAxis, V(-0.97, -0.24, 0).Unit:Cross(Vector3.zAxis), V(-0.97, -0.24, 0).Unit),
	cor = rgb(62, 46, 50), brilho = p(2.5), fio = { p(2.5, 1.6), p(2.5, -1.6) },
	desenho = function(d)
		local rock, deep, ember = { rgb(98, 96, 108), Slate }, { rgb(62, 58, 68), Slate }, rgb(255, 84, 14)
		local function lumps(dir)
			return 1 + 0.09 * math.sin(dir.X * 7 + dir.Y * 5) * math.cos(dir.Z * 6 + dir.Y * 3)
		end
		for s = -1, 1, 2 do
			local function cut(f, outer, inner)
				return if s > 0 then { f, outer, inner } else { f, -inner, -outer }
			end
			local big = if s > 0 then 1 else 0.93 -- um lado e mais lascado que o outro
			d:lamina(rock, 0.52, { cut(1.16, 1.34 * big, 1.28 * big), cut(1.42, 1.4 * big, 0.86), cut(1.85, 1.46 * big, 0.42), cut(2.2, 1.44 * big, 0.18), cut(2.5, 1.4 * big, 0.1), cut(2.8, 1.44 * big, 0.18), cut(3.15, 1.46 * big, 0.42), cut(3.58, 1.4 * big, 0.86), cut(3.84, 1.34 * big, 1.28 * big) }, { perfil = 0.5, fatias = 12 })
			d:lamina(STEEL, 0.3, { cut(1.02, 1.4 * big, 1.36 * big), cut(1.4, 1.58 * big, 1.16 * big), cut(1.9, 1.7 * big, 1.2 * big), cut(2.5, 1.74 * big, 1.2 * big), cut(3.1, 1.7 * big, 1.2 * big), cut(3.6, 1.58 * big, 1.16 * big), cut(3.98, 1.4 * big, 1.36 * big) }, { perfil = 0.8, fatias = 10, tom = polished })
			for side = -1, 1, 2 do -- lava, nas duas faces
				local function lava(list, thick)
					local line, radii = {}, {}
					for i, q in list do
						line[i] = p(q.X, q.Y * s * big, (0.235 - math.abs(q.Y - 0.8) * 0.05) * side)
						radii[i] = thick * (1.05 - i / #list)
					end
					d:tubo(core(ember), line, radii, { lados = 7 })
				end
				lava({ Vector2.new(2.5, 0.2), Vector2.new(2.42, 0.5), Vector2.new(2.56, 0.78), Vector2.new(2.44, 1.02), Vector2.new(2.5, 1.26) }, 0.1)
				lava({ Vector2.new(2.44, 0.52), Vector2.new(2.16, 0.72), Vector2.new(2.08, 0.96), Vector2.new(1.74, 1.14) }, 0.075)
				lava({ Vector2.new(2.55, 0.76), Vector2.new(2.84, 0.86), Vector2.new(2.96, 1.08), Vector2.new(3.28, 1.16) }, 0.075)
			end
		end
		d:bola(deep, p(2.5), V(0.62, 0.78, 1.1), lumps, 1.5)
		for side = -1, 1, 2 do
			d:bola({ rgb(255, 140, 40), Neon, "Nucleo" }, p(2.5, 0, 0.28 * side), V(0.18, 0.34, 0.42), nil, 1)
			d:argola(CHROME, at(2.5, 0, 0.3 * side) * CFrame.Angles(0, PI / 2, 0), 0.23, 0.045, 18)
		end
		d:bola(halo(ember, 0.84), p(2.5), V(0.86, 0.72, 0.9), nil, 1)
		d:tubo(rock, { p(2.9), p(3.2), p(3.6, 0.03), p(4.15) }, { 0.2, 0.19, 0.12, 0.006 }, { lados = 8 })
		shaft(d, { rgb(74, 52, 48), Wood }, 2.1, -0.95, 0.125, true)
		braid(d, { rgb(146, 98, 60) }, 2.02, 1.3, 0.135, 3, 0.04)
		braid(d, { rgb(52, 40, 44) }, 0.62, -0.72, 0.132, 5, 0.032)
		for _, f in { 1.22, 0.7, -0.8 } do
			ring(d, CHROME, f, 0.155, 0.05)
		end
		d:bola(rock, p(-1.12), V(0.46, 0.46, 0.5), lumps, 1.5)
		d:tubo(core(ember), { p(-0.94, 0.16, 0.12), p(-1.1, 0.2, 0.1), p(-1.26, 0.1, 0.16) }, { 0.01, 0.04, 0.01 }, { lados = 6 })
	end,
}

-- Lua de Rubi: haste fina de laca vinho, lua dourada aberta de lado e um orbe cor de vinho preso no meio
Armas.Cajado = { bainha = onBack(-0.2) * FLIP, cor = rgb(112, 22, 34), brilho = p(3.35), desenho = function(d)
	local gold, old = { rgb(255, 184, 96), Metal }, { rgb(176, 124, 58), Metal }
	local lacquer, deep = { rgb(206, 26, 38) }, { rgb(124, 24, 36) }
	local wine = rgb(255, 30, 60)
	local F, R = 3.35, 0.9
	local function sweep(ink, from, to, count, size, opts)
		local radii = {}
		for i = 0, count do
			radii[i + 1] = size(i / count)
		end
		d:tubo(ink, arco(F, 0, R, from, to, count), radii, opts or { lados = 14, passo = 4 })
	end
	-- a lua: ponta curta, trecho em laca vermelha junto da haste, e o braco longo que fecha por cima
	sweep(gold, 112, 196, 7, function(t)
		return 0.045 + 0.075 * math.min(1, t * 1.6)
	end)
	sweep(lacquer, 194, 276, 7, function()
		return 0.135
	end)
	sweep(gold, 274, 414, 11, function(t)
		return 0.128 - 0.075 * t ^ 1.6
	end)
	for _, a in { 196, 203, 268, 275, 300, 352 } do -- aneis que prendem os trechos
		local r = math.rad(a)
		d:argola(if a < 280 then gold else old, at(F + math.cos(r) * R, math.sin(r) * R) * CFrame.Angles(r - PI / 2, 0, 0), if a < 280 then 0.145 else 0.118, 0.026, 16)
	end
	for _, a in { 112, 414 } do -- as pontas terminam em botao
		local r = math.rad(a)
		d:bola(old, p(F + math.cos(r) * R, math.sin(r) * R), 0.13, nil, 1)
	end
	turned(d, gold, { { F + R + 0.05, 0.1 }, { F + R + 0.16, 0.13 }, { F + R + 0.22, 0.07 }, { F + R + 0.42, 0.012 } }, 12)
	-- o orbe: aro duplo, luz no fundo e vidro vinho por cima
	d:argola(gold, at(F) * CFrame.Angles(0, PI / 2, 0), 0.47, 0.065, 34)
	d:argola(old, at(F) * CFrame.Angles(0, PI / 2, 0), 0.56, 0.026, 34)
	d:bola({ rgb(84, 4, 24), Glass, nil, 0.12 }, p(F), V(0.86, 0.86, 0.86), nil, 2)
	d:bola({ rgb(150, 10, 34), Neon, "Nucleo" }, p(F), V(0.5, 0.5, 0.5), nil, 1)
	d:bola({ rgb(255, 214, 220), Neon, nil, 0.25 }, p(F + 0.2, 0.17, 0.33), V(0.08, 0.12, 0.17), nil, 0.5) -- reflexo
	d:bola({ rgb(255, 214, 220), Neon, nil, 0.25 }, p(F + 0.2, 0.17, -0.33), V(0.08, 0.12, 0.17), nil, 0.5)
	d:argola(halo(wine, 0.55), at(F) * CFrame.Angles(0, PI / 2, 0), 0.515, 0.03, 34, 3) -- luz que vaza entre os dois aros
	for _, a in { 0, 90 + 180, 180 } do -- hastes que ligam o aro a lua
		local r = math.rad(a)
		local way = p(math.cos(r), math.sin(r))
		local from = p(F)
		d:tubo(gold, { from + way * 0.5, from + way * 0.62, from + way * 0.72, from + way * 0.86 }, { 0.06, 0.034, 0.034, 0.07 }, { lados = 10 })
	end
	for i = 0, 2 do -- gotas de rubi em orbita, cada uma numa garra de ouro
		local a = i * TAU / 3
		d.giro = CFrame.new(math.cos(a) * 1.25, math.sin(a) * 1.25, -F)
		d:tubo({ rgb(255, 44, 70), Neon, "Pedra", 0, nil, i }, { p(-0.2), p(-0.07), p(0.06), p(0.26) }, { 0.01, 0.075, 0.07, 0.004 }, { lados = 8, passo = 2 })
		d:tubo({ gold[1], Metal, "Pedra", 0, nil, i + 3 }, { p(-0.3), p(-0.2), p(-0.1) }, { 0.01, 0.035, 0.085 }, { lados = 10 })
	end
	d.giro = CFrame.identity
	-- virola em degraus, como um no de bambu
	turned(d, gold, { { 1.72, 0.1 }, { 1.78, 0.15 }, { 1.86, 0.15 }, { 1.92, 0.11 }, { 2.02, 0.12 }, { 2.1, 0.17 }, { 2.17, 0.17 }, { 2.24, 0.12 }, { 2.36, 0.14 }, { 2.46, 0.19 }, { 2.54, 0.13 } }, 18)
	-- fita vermelha amarrada na base da lua, com as pontas soltas
	for i = 0, 2 do
		d:argola(lacquer, at(2.3 - i * 0.05, 0, 0) * CFrame.Angles(0.35 - i * 0.3, 0.2, 0), 0.155, 0.03, 16)
	end
	for s = -1, 1, 2 do
		d:pano({ rgb(206, 26, 38), Fabric }, 4, 14, function(u, v)
			return p(2.28 - v * (0.95 + 0.2 * s) + (u - 0.5) * 0.05, 0.16 + 0.2 * math.sin(v * 2.4) + 0.05 * math.sin(v * 9 + s), (0.05 + 0.1 * v) * s + (u - 0.5) * 0.17 * (1 - 0.5 * v)), 0.7 + 0.3 * math.cos(v * 9 + s)
		end, 0.02)
	end
	-- haste laqueada, um pouco mais grossa no meio, com fio de ouro
	d:tubo(deep, { p(1.8), p(0.9), p(0), p(-1.6), p(-2.75) }, { 0.082, 0.09, 0.095, 0.09, 0.08 }, { lados = 16, passo = 6, tom = function(t)
		return 0.82 + 0.18 * math.sin(t * 34) ^ 2
	end })
	for _, f in { 1.3, 0.66, 0.6, -0.6, -0.66, -2.2 } do
		ring(d, gold, f, 0.1, 0.03)
	end
	wrap(d, { rgb(74, 14, 26), Fabric }, 0.56, -0.56, 0.112, 9)
	turned(d, gold, { { -2.6, 0.095 }, { -2.66, 0.14 }, { -2.74, 0.14 }, { -2.8, 0.1 }, { -2.95, 0.11 }, { -3.16, 0.2 }, { -3.28, 0.22 }, { -3.38, 0.16 } }, 18)
	ring(d, old, -3.2, 0.215, 0.025)
end }

-- Astral: lua aberta com uma estrela no meio e pedras em orbita
Armas.Astral = { bainha = onBack(-0.2) * FLIP, cor = rgb(36, 44, 108), brilho = p(3.5), desenho = function(d)
	local night, star, pale = { rgb(58, 70, 168), Metal }, rgb(255, 176, 56), rgb(255, 240, 190)
	local radii, rim = {}, {}
	for i = 0, 14 do
		local k = math.sin(i / 14 * PI)
		radii[i + 1], rim[i + 1] = 0.006 + 0.21 * k, 0.005 + 0.06 * k
	end
	d:tubo(night, arco(3.5, 0, 1, 32, 328, 14), radii, { lados = 12, chato = 0.7, cima = FLAT, passo = 4 })
	d:tubo(GOLD, arco(3.44, 0, 1.17, 40, 320, 14), rim, { lados = 8, passo = 4 })
	d:tubo(core(star), arco(3.56, 0, 0.8, 52, 308, 14), rim, { lados = 8, passo = 4 })
	for i = -2, 2 do -- raios na borda de fora
		local a = PI + i * 0.5
		if i ~= 0 then
			claw(d, GOLD, p(3.44 + math.cos(a) * 1.14, math.sin(a) * 1.14), p(3.44 + math.cos(a) * 1.3, math.sin(a) * 1.3), p(3.5 + math.cos(a) * 1.56, math.sin(a) * 1.6), 0.08)
		end
	end
	for i = 0, 7 do
		local a, long = i * PI / 4, if i % 2 == 0 then 0.72 else 0.38
		local way = p(math.cos(a), math.sin(a))
		local from = p(3.5)
		d:tubo(if i % 2 == 0 then core(star) else core(pale), { from, from + way * 0.12, from + way * long * 0.45, from + way * long }, { 0.12, 0.12, 0.05, 0.004 }, { lados = 8 })
	end
	d:bola(core(pale), p(3.5), 0.34, nil, 1)
	d:bola(halo(star, 0.82), p(3.5), 0.85, nil, 1.5)
	for i = 1, 3 do
		local a = i / 3 * TAU
		d.giro = CFrame.new(math.cos(a) * 1.42, math.sin(a) * 1.42, -3.5)
		d:bola({ rgb(120, 150, 255), Neon, "Pedra", 0, nil, i }, V(0, 0, 0), V(0.2, 0.2, 0.2), nil, 0.75)
		d:argola({ GOLD[1], Metal, "Pedra", 0, nil, i + 3 }, CFrame.Angles(1, i, 0), 0.18, 0.018, 18) -- aneis, como Saturno
	end
	d.giro = CFrame.identity
	d:tubo(GOLD, { p(1.9), p(2.15), p(2.35), p(2.55) }, { 0.13, 0.16, 0.24, 0.12 }, { lados = 14 })
	shaft(d, night, 2.2, -2.3, 0.115)
	d:tubo(GOLD, (function()
		local list = {}
		for i = 0, 24 do
			list[i + 1] = p(0.75 + i * 0.048, math.cos(i * 0.52) * 0.125, math.sin(i * 0.52) * 0.125)
		end
		return list
	end)(), 0.024, { lados = 6, passo = 2 })
	for _, f in { 1.92, 0.7, -0.7, -2.2 } do
		ring(d, GOLD, f, 0.14, 0.05)
	end
	braid(d, { rgb(96, 112, 214) }, 0.62, -0.62, 0.124, 4, 0.026)
	d:tubo(GOLD, { p(-2.2), p(-2.45), p(-2.7), p(-3.05) }, { 0.1, 0.18, 0.1, 0.005 }, { lados = 12 })
	d:bola(core(star), p(-2.45), V(0.4, 0.4, 0.12), nil, 1)
end }

-- caveira em pe no alto do cajado, olhando para -Y: para o inimigo na mao, para fora nas costas
local function standing(f, y)
	return CFrame.fromMatrix(p(f, y), V(1, 0, 0), V(0, 0, -1), V(0, 1, 0))
end
local function spine(d, from, count, step)
	for i = 0, count - 1 do
		local f = from - i * step
		d:bola(if i % 2 == 0 then BONE else WORN, p(f), V(0.4, 0.4, step * 0.95) * (1 - i * 0.03), nil, 1)
		for k = 0, 2 do
			local a = k * TAU / 3 + i * 0.35
			claw(d, WORN, p(f, math.sin(a) * 0.14, math.cos(a) * 0.14), p(f - 0.02, math.sin(a) * 0.25, math.cos(a) * 0.25), p(f - 0.14, math.sin(a) * 0.35, math.cos(a) * 0.35), 0.055)
		end
	end
end

-- cranio de fera: focinho curvo de ave, orbitas fundas, presas e uma crista de espinhos. Frente em -Z, alto em +Y.
local function beast(d, where, k)
	local bone, worn, pit = { rgb(222, 208, 164) }, { rgb(164, 148, 108) }, { rgb(20, 24, 20) }
	local eye = { SOUL, Neon, "Nucleo" }
	local old = d.giro
	d.giro = old * where
	local function q(x, y, z)
		return V(x, y, z) * k
	end
	local function near(dir, x, y, z, wide)
		return math.exp(-((dir - V(x, y, z).Unit).Magnitude / wide) ^ 2)
	end
	d:bola(bone, V(0, 0, 0), q(0.66, 0.62, 0.92), function(dir)
		local dent, brow = 0, 0
		for s = -1, 1, 2 do
			dent += near(dir, 0.78 * s, 0.1, -0.5, 0.34) + 0.5 * near(dir, 0.9 * s, -0.25, 0.35, 0.3)
			brow += near(dir, 0.6 * s, 0.6, -0.5, 0.26) + 0.8 * near(dir, 0.85 * s, -0.4, -0.25, 0.22)
		end
		return 1 - 0.34 * dent + 0.2 * brow + 0.08 * near(dir, 0, 1, 0, 0.3)
	end, 3, function(dir)
		local dark = 0
		for s = -1, 1, 2 do
			dark += 1.15 * near(dir, 0.78 * s, 0.1, -0.5, 0.3) + 0.5 * near(dir, 0.9 * s, -0.25, 0.35, 0.26)
		end
		return math.clamp(1 - dark, 0.06, 1) * (0.78 + 0.22 * math.clamp(dir.Y + 0.5, 0, 1))
	end)
	-- focinho com a ponta em gancho e sulcos de osso gasto
	d:tubo(bone, { q(0, 0.02, -0.2), q(0, 0, -0.5), q(0, -0.07, -0.82), q(0, -0.22, -1.08), q(0, -0.46, -1.2) }, { 0.25 * k, 0.2 * k, 0.14 * k, 0.085 * k, 0.006 }, { lados = 14, passo = 5, tom = function(t)
		return 0.7 + 0.3 * math.cos(t * 30) ^ 2
	end })
	d:tubo(worn, { q(0, 0.26, -0.12), q(0, 0.2, -0.48), q(0, 0.08, -0.8), q(0, -0.1, -1.04) }, { 0.05 * k, 0.05 * k, 0.04 * k, 0.01 }, { lados = 8 })
	for s = -1, 1, 2 do
		d:bola(pit, CFrame.new(q(0.1 * s, 0.01, -0.84)) * CFrame.Angles(0.3, 0.2 * s, 0), q(0.07, 0.07, 0.2), nil, 0.75)
		d:bola(pit, q(0.235 * s, 0.045, -0.24), q(0.15, 0.2, 0.22), nil, 1)
		d:bola(eye, q(0.262 * s, 0.045, -0.27), q(0.12, 0.12, 0.14), nil, 1)
		-- a alma escorre dos olhos para tras
		d:tubo({ SOUL, Neon, "Halo", 0.45 }, { q(0.28 * s, 0.05, -0.27), q(0.36 * s, 0.12, -0.08), q(0.39 * s, 0.25, 0.14), q(0.35 * s, 0.44, 0.34) }, { 0.055 * k, 0.05 * k, 0.03 * k, 0.003 }, { lados = 8 })
		claw(d, bone, q(0.16 * s, 0.17, -0.42), q(0.33 * s, 0.2, -0.24), q(0.47 * s, 0.34, 0.08), 0.07 * k) -- sobrancelha
		claw(d, bone, q(0.26 * s, -0.14, -0.14), q(0.35 * s, -0.16, 0.12), q(0.5 * s, -0.3, 0.42), 0.085 * k) -- maca do rosto
		for i = 0, 4 do -- presas de cima
			local z = -0.42 - i * 0.14
			local long = if i == 3 then 0.24 else 0.13
			claw(d, bone, q((0.17 - i * 0.027) * s, -0.1 - i * 0.026, z), q((0.175 - i * 0.027) * s, -0.15 - i * 0.026 - long * 0.4, z - 0.01), q((0.15 - i * 0.025) * s, -0.15 - i * 0.026 - long, z + 0.03), 0.032 * k)
		end
	end
	local hinge = d.giro * CFrame.new(q(0, -0.16, 0.06))
	local jaw = { worn[1], nil, "Mandibula", nil, hinge }
	d:tubo(jaw, { q(0.24, -0.14, 0.06), q(0.23, -0.34, -0.12), q(0.15, -0.42, -0.5), q(0, -0.46, -0.84), q(-0.15, -0.42, -0.5), q(-0.23, -0.34, -0.12), q(-0.24, -0.14, 0.06) }, { 0.05 * k, 0.075 * k, 0.06 * k, 0.05 * k, 0.06 * k, 0.075 * k, 0.05 * k }, { lados = 9, passo = 4 })
	for s = -1, 1, 2 do
		for i = 0, 3 do
			local z = -0.3 - i * 0.14
			claw(d, jaw, q((0.19 - i * 0.04) * s, -0.38 - i * 0.015, z), q((0.19 - i * 0.04) * s, -0.32 - i * 0.015, z), q((0.18 - i * 0.04) * s, -0.24 - i * 0.02, z + 0.02), 0.028 * k)
		end
	end
	-- crista: tres fileiras de espinhos chatos, maiores no meio, que se abrem para tras
	for row = -1, 1 do
		for i = 0, 5 do
			local a = math.rad(64 + i * 30 + math.abs(row) * 12)
			local long = (if row == 0 then ({ 0.3, 0.62, 0.82, 0.74, 0.5, 0.32 })[i + 1] else ({ 0.22, 0.44, 0.62, 0.5, 0.34, 0.2 })[i + 1])
			local tilt = row * 0.62
			local way = V(math.sin(tilt), math.sin(a) * math.cos(tilt), -math.cos(a) * math.cos(tilt))
			local base = way * V(0.27, 0.25, 0.38)
			local lean = V(0, -0.1, 0.16) * long
			claw(d, if (i + row) % 2 == 0 then bone else worn, base * k, (base + way * long * 0.45) * k, (base + way * long + lean) * k, 0.115 * k, 0.42)
		end
	end
	d.giro = old
end

-- Fera da Cova: cranio de fera com crista sobre raizes torcidas, com espinhos de osso e seiva de alma entre elas
Armas.Necromante = { bainha = onBack(-0.2) * FLIP, cor = rgb(38, 32, 28), brilho = p(3.35, -0.3), desenho = function(d)
	local root, dark, bone = { rgb(92, 74, 60), Wood }, { rgb(58, 46, 40), Wood }, { rgb(190, 182, 150) }
	beast(d, standing(3.35, 0) * CFrame.Angles(-0.22, 0, 0), 1.12)
	-- tres raizes torcidas: juntas na mao, soltas perto do cranio e na ponta de baixo
	local function open(f)
		return 0.058 + 0.1 * math.clamp((f - 1.5) / 1.5, 0, 1) ^ 1.3 + 0.13 * math.clamp((-1.7 - f) / 1.5, 0, 1) ^ 1.5
	end
	local function strand(f, phase, push)
		local a = phase + f * 1.9 + 0.35 * math.sin(f * 2.7 + phase)
		local r = open(f) + (push or 0)
		return p(f, math.sin(a) * r + 0.05 * math.sin(f * 1.3), math.cos(a) * r)
	end
	for i = 0, 2 do
		local list, radii = {}, {}
		for j = 0, 26 do
			local f = 3.15 - j / 26 * 6.35
			list[j + 1] = strand(f, i * TAU / 3)
			radii[j + 1] = (0.082 + 0.016 * math.sin(j * 1.7 + i * 2)) * (if j > 23 then (27 - j) / 4 else 1)
		end
		d:tubo(if i == 1 then dark else root, list, radii, { lados = 10, passo = 3, tom = function(t)
			return 0.66 + 0.34 * math.sin(t * 46 + i) ^ 2
		end })
	end
	-- seiva verde que corre nos vaos
	for i = 0, 2 do
		local list = {}
		for j = 0, 14 do
			list[j + 1] = strand((if i == 2 then -0.75 else 2.9) - j * 0.14, i * TAU / 3 + PI / 3, 0.022)
		end
		d:tubo(core(SOUL), list, 0.03, { lados = 6, passo = 2 })
	end
	for i = 0, 8 do -- espinhos ao longo da haste
		local f = ({ 2.75, 2.5, 2.2, 1.9, 1.55, 1.15, -0.95, -1.5, -2.1 })[i + 1]
		local a = i * 2.4
		local c, s, r = math.cos(a), math.sin(a), open(f) + 0.04
		local long = if i < 4 then 0.34 else 0.2
		claw(d, if i % 3 == 1 then dark else bone, p(f, s * r, c * r), p(f + 0.04, s * (r + long * 0.55), c * (r + long * 0.55)), p(f + 0.24, s * (r + long), c * (r + long)), 0.052)
	end
	for i = 0, 3 do -- garras que seguram o cranio por baixo
		local a = i * TAU / 4 + PI / 4
		local c, s = math.cos(a), math.sin(a)
		d:tubo(dark, { p(2.35, s * 0.08, c * 0.08), p(2.72, s * 0.25, c * 0.25), p(3.02, s * 0.37, c * 0.37), p(3.3, s * 0.3, c * 0.36) }, { 0.06, 0.07, 0.05, 0.006 }, { lados = 8 })
	end
	for i = 0, 2 do -- raizes finas soltas embaixo
		local a = i * TAU / 3 + 0.5
		local c, s = math.cos(a), math.sin(a)
		claw(d, root, p(-2.5, s * 0.1, c * 0.1), p(-2.72, s * 0.28, c * 0.28), p(-3.06, s * 0.34, c * 0.34), 0.05)
	end
	-- trapos escuros presos no pescoco
	for i = 0, 2 do
		local a = i * TAU / 3 + 0.4
		d:pano({ rgb(52, 58, 50), Fabric }, 5, 12, function(u, v)
			local b = a + (u - 0.5) * (1.1 - 0.5 * v)
			local long = 0.95 + 0.28 * i + 0.25 * math.abs(math.sin(u * 9 + i))
			local r = 0.19 + 0.13 * math.sin(v * 2.2) + 0.03 * math.sin(v * 9 + u * 5)
			return p(2.5 - v * long, math.sin(b) * r, math.cos(b) * r), 1 - 0.45 * v
		end, 0.02)
	end
	braid(d, { rgb(128, 118, 88) }, 2.6, 2.3, 0.2, 2, 0.022)
	wrap(d, { rgb(50, 46, 38), Fabric }, 0.58, -0.58, 0.155, 9)
end }

-- Lanterna: gaiola de costelas com uma alma presa e garras na ponta
Armas.Lanterna = { bainha = onBack(-0.2) * FLIP, cor = rgb(54, 56, 66), brilho = p(3.38), desenho = function(d)
	local iron = { rgb(132, 130, 140), Metal }
	d:tubo(iron, { p(2.2), p(2.4), p(2.55), p(2.68) }, { 0.14, 0.24, 0.46, 0.4 }, { lados = 18 })
	d:argola(iron, at(2.66), 0.46, 0.07, 26)
	d:tubo(iron, { p(4.1), p(4.22), p(4.36), p(4.6) }, { 0.38, 0.42, 0.22, 0.05 }, { lados = 18 })
	d:argola(iron, at(4.14), 0.4, 0.06, 26)
	for i = 0, 5 do
		d.giro = spin(i * PI / 3)
		d:tubo(if i % 2 == 0 then BONE else WORN, { p(2.6, 0.42), p(2.86, 0.66, 0.03), p(3.35, 0.78), p(3.84, 0.66, -0.03), p(4.16, 0.38) }, { 0.075, 0.085, 0.075, 0.08, 0.07 }, { lados = 9 })
		claw(d, WORN, p(3.35, 0.78), p(3.5, 0.94), p(3.78, 1.04), 0.055)
		if i % 2 == 0 then
			claw(d, BONE, p(4.2, 0.32), p(4.62, 0.48), p(5.2, 0.1), 0.1)
		end
	end
	d.giro = CFrame.identity
	-- a alma: chama com olhos, que sai nas skills
	local soul = { rgb(60, 240, 120), Neon, "Alma" }
	d:tubo(soul, { p(2.9), p(3.08), p(3.3), p(3.6, 0.05, 0.04), p(4.05, -0.03) }, { 0.1, 0.27, 0.31, 0.19, 0.01 }, { lados = 12 })
	for k = 0, 2 do
		local a = k * TAU / 3 + 0.6
		d:tubo(soul, { p(3.1, math.sin(a) * 0.16, math.cos(a) * 0.16), p(3.4, math.sin(a) * 0.34, math.cos(a) * 0.34), p(3.78, math.sin(a) * 0.3, math.cos(a) * 0.3) }, { 0.12, 0.09, 0.006 }, { lados = 8 })
	end
	for s = -1, 1, 2 do
		d:bola({ rgb(14, 40, 28), nil, "Alma" }, p(3.3, 0.285, 0.12 * s), V(0.11, 0.08, 0.17), nil, 0.75)
	end
	d:bola({ rgb(60, 240, 120), Neon, "Halo", 0.86 }, p(3.38), V(1.2, 1.2, 1.4), nil, 1.5)
	spine(d, 2.1, 5, 0.25)
	shaft(d, { rgb(74, 76, 88), Metal }, 1, -2.4, 0.115)
	braid(d, { rgb(56, 120, 88) }, 0.6, -0.62, 0.126, 4, 0.028)
	for _, f in { 0.86, 0.68, -0.7, -2.1 } do
		ring(d, iron, f, 0.145, 0.05)
	end
	for i = 0, 4 do -- corrente pendurada
		d:argola(iron, at(2.42 - i * 0.16, 0.34 + math.sin(i * 0.8) * 0.05) * CFrame.Angles(0, PI / 2, 0) * CFrame.Angles(i % 2 * PI / 2, 0, 0), 0.085, 0.028, 12)
	end
	d:tubo(BONE, { p(-2.2), p(-2.45), p(-2.7), p(-3.15) }, { 0.1, 0.16, 0.1, 0.005 }, { lados = 10 })
end }

-- Garra de Brasa: lamina negra recortada com fio de prata, guarda de bronze entalhada e um chifre azul que protege a mao
Armas.Adagas = { duas = true, bainha = crossed(1), bainhaE = crossed(-1), cor = rgb(26, 24, 28), brilho = p(0.7), fio = { p(1), p(2.95, 0.55) }, desenho = function(d)
	local silver, slate = { rgb(214, 220, 234), Metal }, { rgb(58, 62, 74), Metal }
	local bronze, blue, black = { rgb(214, 88, 36), Metal }, { rgb(38, 84, 136), Metal }, { rgb(22, 20, 24) }
	local ember = rgb(255, 92, 20)
	d:folha(silver, 0.1, { { 0.6, 0.24 }, { 0.92, 0.23 }, { 1.04, 0.28, true }, { 1.1, 0.22 }, { 1.36, 0.21 }, { 1.5, 0.19 }, { 1.68, 0.24 }, { 1.82, 0.37, true }, { 1.88, 0.24 }, { 2.1, 0.22 }, { 2.4, 0.3 }, { 2.7, 0.46 }, { 3.05, 0.78 } },
		{ { 0.6, -0.3 }, { 0.84, -0.3 }, { 0.93, -0.36, true }, { 0.98, -0.28 }, { 1.12, -0.33, true }, { 1.17, -0.25 }, { 1.5, -0.24 }, { 1.68, -0.28 }, { 1.84, -0.42, true }, { 1.9, -0.31 }, { 2.15, -0.25 }, { 2.45, -0.06 }, { 2.75, 0.24 }, { 3.05, 0.78 } },
		{ chanfro = 0.1, passos = 90, tom = function(_, v)
			return 0.62 + 0.38 * math.abs(2 * v - 1)
		end })
	d:folha(slate, 0.16, { { 0.6, 0.14 }, { 1, 0.14 }, { 1.45, 0.1 }, { 1.72, 0.14 }, { 1.85, 0.16 }, { 2.1, 0.12 }, { 2.4, 0.19 }, { 2.72, 0.38 } },
		{ { 0.6, -0.2 }, { 1, -0.19 }, { 1.45, -0.15 }, { 1.72, -0.17 }, { 1.85, -0.21 }, { 2.1, -0.17 }, { 2.4, 0.02 }, { 2.72, 0.38 } }, { chanfro = 0.05, passos = 50 })
	for side = -1, 1, 2 do
		local function vein(ink, list, thick, out)
			local line, radii = {}, {}
			for i, q in list do
				line[i], radii[i] = p(q[1], q[2], out * side), thick * (1.1 - i / #list)
			end
			d:tubo(ink, line, radii, { lados = 6, passo = 2 })
		end
		-- rachaduras na lamina: as grossas ainda tem brasa por dentro
		vein(core(ember), { { 1.4, -0.03 }, { 1.55, 0.03 }, { 1.68, -0.05 }, { 1.86, 0.02 }, { 2.02, -0.04 }, { 2.22, 0.02 }, { 2.45, 0.15 } }, 0.026, 0.078)
		vein(core(ember), { { 1.68, -0.05 }, { 1.78, -0.12 }, { 1.86, -0.18 } }, 0.02, 0.078)
		vein(core(ember), { { 1.86, 0.02 }, { 1.9, 0.08 }, { 1.84, 0.14 } }, 0.018, 0.078)
		vein(black, { { 1.1, 0.11 }, { 1.28, 0.06 }, { 1.42, 0.08 }, { 1.56, 0.03 } }, 0.02, 0.078)
		vein(black, { { 1.05, -0.17 }, { 1.22, -0.1 }, { 1.38, -0.13 }, { 1.55, -0.1 } }, 0.02, 0.078)
		vein(black, { { 2.02, -0.04 }, { 2.12, -0.12 } }, 0.018, 0.078)
		vein(black, { { 2.22, 0.02 }, { 2.3, 0.12 } }, 0.018, 0.078)
		-- entalhes da guarda: gotas escuras com fogo no fundo e riscos em volta
		for _, q in { { 0.5, 0.06, 0.24, 0.1, 0.5 }, { 0.72, -0.08, 0.3, 0.1, -0.25 }, { 0.76, 0.12, 0.22, 0.08, 0.35 }, { 1, 0.02, 0.26, 0.09, -0.1 }, { 1.25, -0.02, 0.2, 0.06, 0.05 } } do
			local where = at(q[1], q[2], 0.125 * side) * CFrame.Angles(q[5], 0, 0)
			d:bola(black, where, V(0.05, q[4] * 1.35, q[3] * 1.2), nil, 1)
			d:bola(core(ember), where, V(0.07, q[4] * 0.34, q[3] * 0.8), nil, 0.75)
		end
		vein(black, { { 0.36, -0.1 }, { 0.5, -0.08 }, { 0.62, 0.02 }, { 0.78, 0.03 }, { 0.9, -0.06 } }, 0.02, 0.128)
		vein(black, { { 0.86, 0.1 }, { 1, 0.1 }, { 1.14, 0.02 }, { 1.34, 0.03 } }, 0.018, 0.128)
	end
	-- guarda de bronze que desce em lingua sobre a lamina
	d:folha(bronze, 0.26, { { 0.28, 0.14 }, { 0.42, 0.2 }, { 0.6, 0.27 }, { 0.84, 0.25 }, { 1.02, 0.14 }, { 1.2, 0.1 }, { 1.38, 0.05 }, { 1.6, -0.02 } },
		{ { 0.28, -0.14 }, { 0.45, -0.18 }, { 0.65, -0.24 }, { 0.84, -0.17 }, { 1.02, -0.13 }, { 1.2, -0.12 }, { 1.38, -0.08 }, { 1.6, -0.02 } }, { chanfro = 0.07, passos = 44 })
	local function hook(ink, list, wide, flat)
		local line, radii = {}, {}
		for i, q in list do
			line[i] = p(q[1], q[2])
			radii[i] = if i == #list then 0.004 else wide * (1 - 0.72 * ((i - 1) / (#list - 1)) ^ 1.6)
		end
		d:tubo(ink, line, radii, { lados = 12, passo = 5, chato = flat, cima = FLAT })
	end
	hook(bronze, { { 0.5, 0.14 }, { 0.53, 0.36 }, { 0.42, 0.53 }, { 0.24, 0.56 }, { 0.08, 0.46 } }, 0.12, 0.75)
	hook(bronze, { { 0.78, 0.18 }, { 0.85, 0.36 }, { 0.8, 0.5 }, { 0.67, 0.55 }, { 0.56, 0.47 } }, 0.095, 0.75)
	-- chifre: nervura negra por dentro, casca azul por fora
	local horn = { { 0.95, -0.2 }, { 0.74, -0.42 }, { 0.44, -0.6 }, { 0.1, -0.62 }, { -0.22, -0.52 }, { -0.52, -0.34 } }
	hook(blue, horn, 0.19, 0.5)
	local inner = {}
	for i, q in horn do
		inner[i] = { q[1] * 0.97 - 0.01, q[2] + 0.045 }
	end
	hook(slate, inner, 0.14, 0.95)
	for side = -1, 1, 2 do
		d:tubo(core(ember), { p(0.72, -0.34, 0.125 * side), p(0.5, -0.5, 0.115 * side), p(0.28, -0.54, 0.1 * side), p(0.06, -0.56, 0.08 * side) }, { 0.02, 0.022, 0.016, 0.003 }, { lados = 6 })
	end
	-- cabo de couro e a garra de prata no fim
	turned(d, bronze, { { 0.36, 0.13 }, { 0.3, 0.16 }, { 0.24, 0.13 } })
	wrap(d, black, 0.26, -0.5, 0.125, 8)
	turned(d, slate, { { -0.48, 0.12 }, { -0.54, 0.155 }, { -0.62, 0.13 }, { -0.68, 0.09 } })
	hook(silver, { { -0.6, -0.02 }, { -0.76, -0.05 }, { -0.92, 0 }, { -1.06, 0.14 } }, 0.105, 0.8)
	hook(silver, { { -0.6, 0.04 }, { -0.7, 0.14 }, { -0.74, 0.25 } }, 0.06, 0.8)
end }

---------------------------------------------------------------- montagem

Armas.NOMES = { "Espada", "Lanca", "Machado", "Cajado", "Astral", "Necromante", "Lanterna", "Adagas" }

-- Tira as pecas antigas de `handle` e solda o desenho da arma `name`. Devolve o numero de triangulos.
function Armas.montar(handle, name)
	local spec = Armas[name]
	for _, piece in handle:GetChildren() do
		if piece:IsA("BasePart") and piece.Name ~= "Esquerda" then
			piece:Destroy()
		end
	end
	local d = Malhas.novo()
	spec.desenho(d)
	local triangles = d:montar(handle, nil, name)
	handle:SetAttribute("Brilho", spec.brilho)
	if spec.fio then
		handle:SetAttribute("FioA", spec.fio[1])
		handle:SetAttribute("FioB", spec.fio[2])
	end
	return triangles
end

return Armas
