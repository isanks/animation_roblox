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

-- peca de torno com quinas vivas: lista de { f, raio }. `flat` = numero de faces planas (telhados); sem ele, redonda
local function disc(d, ink, cuts, flat)
	local sides = flat or 32
	for j = 1, #cuts - 1 do
		local a, b = cuts[j], cuts[j + 1]
		for part = 0, if flat then flat - 1 else 0 do
			local from, count = part / sides * TAU, if flat then 1 else sides
			local function q(i, k)
				local cut, w = if k == 0 then a else b, from + i / sides * TAU
				return p(cut[1], math.sin(w) * cut[2], math.cos(w) * cut[2])
			end
			local mid = from + 0.5 / sides * TAU
			local out = p(a[2] - b[2], math.sin(mid) * (b[1] - a[1]), math.cos(mid) * (b[1] - a[1])) -- normal da faixa
			local normal = (q(1, 0) - q(0, 0)):Cross(q(1, 1) - q(0, 0)) + (q(1, 1) - q(0, 0)):Cross(q(0, 1) - q(0, 0))
			d:grade(ink, count, 1, not flat, q, normal:Dot(out) < 0)
		end
	end
end

-- voluta: nasce em (f, y) no plano da lamina, sai no angulo `a` e se enrola para o lado `s`
local function curl(d, ink, f, y, a, s, size, thick)
	local list, radii, at = {}, {}, p(f, y)
	for i = 0, 12 do
		local t = i / 12
		list[i + 1], radii[i + 1] = at, thick * (1 - 0.75 * t)
		local way = math.rad(a) + s * t ^ 1.5 * 6
		at += p(math.cos(way), math.sin(way)) * size / 6 * (1 - 0.72 * t)
	end
	d:tubo(ink, list, radii, { lados = 8, passo = 2 })
	d:bola(ink, list[13], thick * 1.1, nil, 0.75)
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

-- disco com o eixo atravessado na lamina (X); o que for desenhado com p(f) vai para o lado `s`
local function sideways(f, y, s)
	return CFrame.new(0, y or 0, -f) * CFrame.Angles(0, -s * PI / 2, 0)
end
-- gira o desenho em torno de (f, 0): p(r) passa a apontar para o angulo `a` do plano da lamina (90 = +Y)
local function toward(f, a)
	return CFrame.new(0, 0, -f) * CFrame.Angles(math.rad(a), 0, 0)
end

-- Lua Partida: espada larga e farpada, runas acesas no sulco e um cranio com chifres em lua crescente na guarda
Armas.Espada = { cor = rgb(40, 42, 62), brilho = p(1.5), fio = { p(1.9), p(5.5) }, desenho = function(d)
	local moon, night = rgb(104, 92, 255), { rgb(38, 42, 78), Metal }
	local iron, dark = { rgb(132, 138, 168), Metal }, { rgb(66, 70, 98), Metal }
	local function side(s, shift)
		local list = { { 1, 0.2 }, { 1.36 + shift, 0.22 }, { 1.42 + shift, 0.52, true }, { 1.62 + shift, 0.36 }, { 1.92 + shift, 0.27 }, { 1.98 + shift, 0.44, true }, { 2.2 + shift, 0.3 }, { 2.6, 0.26 }, { 3.5, 0.28 }, { 4.5, 0.25 }, { 5.15, 0.19 }, { 5.8, 0 } }
		for _, q in list do
			q[2] *= s
		end
		return list
	end
	d:folha({ rgb(206, 214, 236), Metal }, 0.15, side(1, 0), side(-1, 0.13), { chanfro = 0.12, passos = 110, tom = function(f, v)
		return 0.68 + 0.32 * math.abs(2 * v - 1)
	end })
	d:folha(night, 0.19, { { 1, 0.13 }, { 2, 0.12 }, { 3.6, 0.11 }, { 4.6, 0.07 }, { 4.95, 0 } }, { { 1, -0.13 }, { 2, -0.12 }, { 3.6, -0.11 }, { 4.6, -0.07 }, { 4.95, 0 } }, { chanfro = 0.03, passos = 40 })
	-- runas: cada uma e uma lista de riscos { f1, y1, f2, y2 } dentro de um quadrado de -1 a 1
	local RUNES = {
		{ { -1, 0, 1, 0 }, { 0.2, 0, 0.9, 0.9 }, { -0.3, 0, 0.4, 0.9 } },
		{ { -1, -0.7, 1, -0.7 }, { 1, -0.7, 0.2, 0.7 }, { 0.2, 0.7, -0.2, -0.7 } },
		{ { -1, 0, 0, 0.9 }, { 0, 0.9, 1, 0 }, { 1, 0, 0, -0.9 }, { 0, -0.9, -1, 0 } },
		{ { -1, 0, 1, 0 }, { 1, 0, 0.3, 0.9 }, { 1, 0, 0.3, -0.9 } },
		{ { -1, -0.7, 1, 0.7 }, { -1, 0.7, 1, -0.7 } },
		{ { -1, 0.7, 1, 0.7 }, { -1, -0.7, 1, -0.7 }, { 0.6, 0.7, -0.6, -0.7 } },
		{ { -1, 0, 1, 0 }, { 0.5, -0.9, -0.5, 0.9 } },
		{ { -1, 0, 0.2, 0 }, { 0.2, 0, 1, 0.8 }, { 0.2, 0, 1, -0.8 } },
	}
	for s = -1, 1, 2 do
		for i, rune in RUNES do
			local f, k = 1.34 + i * 0.37, 1 - i * 0.045
			for _, q in rune do
				d:tubo(core(moon), { p(f + q[1] * 0.115 * k, q[2] * 0.075 * k, 0.096 * s), p(f + q[3] * 0.115 * k, q[4] * 0.075 * k, 0.096 * s) }, 0.014, { lados = 6, passo = 1 })
			end
		end
		d:tubo(core(moon), { p(1.2, 0.17 * s, 0), p(1.5, 0.2 * s, 0), p(1.5, 0.2 * s, 0.001), p(1.2, 0.17 * s, 0.001) }, 0.004, { lados = 5, passo = 1 })
		-- cranio olhando para este lado, com a testa para o cabo
		Malhas.cranio(d, CFrame.fromMatrix(p(0.9, 0, 0.05 * s), V(0, -s, 0), V(0, 0, 1)), 0.58, iron, { alma = core(rgb(140, 124, 255)) })
		-- chifre em lua crescente e a asa de ferro logo abaixo
		local function rib(t)
			return 0.6 + 0.4 * math.abs(math.sin(t * 30))
		end
		d:tubo(dark, { p(0.84, 0.16 * s), p(0.66, 0.44 * s), p(0.66, 0.76 * s), p(0.9, 1.04 * s), p(1.28, 1.12 * s), p(1.66, 1 * s) }, { 0.15, 0.165, 0.145, 0.11, 0.065, 0.004 }, { lados = 12, passo = 7, tom = rib })
		d:folha(iron, 0.1, if s > 0 then { { 0.94, 0.12 }, { 1.05, 0.5 }, { 1.2, 0.72 }, { 1.42, 0.86 } } else { { 0.94, -0.1 }, { 1.05, -0.14 }, { 1.16, -0.3 }, { 1.28, -0.58 }, { 1.42, -0.86 } }, if s > 0 then { { 0.94, 0.1 }, { 1.05, 0.14 }, { 1.16, 0.3 }, { 1.28, 0.58 }, { 1.42, 0.86 } } else { { 0.94, -0.12 }, { 1.05, -0.5 }, { 1.2, -0.72 }, { 1.42, -0.86 } }, { chanfro = 0.06, passos = 30 })
	end
	turned(d, dark, { { 1.12, 0.12 }, { 0.9, 0.2 }, { 0.66, 0.18 }, { 0.58, 0.12 } })
	wrap(d, { rgb(34, 34, 50), Fabric }, 0.6, -0.6, 0.118, 9)
	for _, f in { 0.58, 0, -0.58 } do
		ring(d, iron, f, 0.13, 0.034)
	end
	turned(d, dark, { { -0.6, 0.11 }, { -0.68, 0.17 }, { -0.78, 0.2 }, { -0.88, 0.16 }, { -0.96, 0.09 } })
	for i = 0, 3 do
		local a = i * TAU / 4 + PI / 4
		local c, k = math.cos(a), math.sin(a)
		claw(d, iron, p(-0.72, k * 0.15, c * 0.15), p(-0.92, k * 0.22, c * 0.22), p(-1.14, k * 0.12, c * 0.12), 0.05)
	end
	d:bola(core(moon), p(-1), 0.19, nil, 1)
end }

-- Sentenca: espadao negro de ponta partida em duas, fio de prata com dentes, petalas e arranhoes rubros, e uma guarda gotica com
-- medalhao de gema, bracos em flecha e pontas de lanca. Desenhada em unidades proprias: f a partir do medalhao, y do meio da lamina.
local HUB, LONG, WIDE = 1.28, 0.0078, 0.009
Armas.Sentenca = { bainha = onBack(3), cor = rgb(24, 22, 26), brilho = p(HUB + 1.5), fio = { p(HUB + 1.3, 0.2), p(HUB + 690 * LONG, -0.3) }, desenho = function(d)
	-- nada e de metal, fora o ouro: metal espelha o ceu e o miolo negro virava azul
	local black, silver, shine = { rgb(24, 15, 20) }, { rgb(214, 216, 226) }, { rgb(255, 255, 255) }
	local iron, dark, light = { rgb(134, 117, 99) }, { rgb(54, 47, 45) }, { rgb(192, 176, 154) }
	local red, blood, glow = { rgb(204, 24, 42) }, { rgb(140, 12, 28) }, core(rgb(226, 30, 40))
	local gold = { rgb(222, 182, 112), Metal }
	local function F(f)
		return HUB + f * LONG
	end
	local function map(list, s) -- contorno nas unidades da arma, espelhado se s = -1
		local out = {}
		for i, q in list do
			out[i] = { F(q[1]), q[2] * WIDE * (s or 1), q[3] }
		end
		return out
	end
	local function plate(ink, thick, list, s, o)
		d:placa(ink, thick, map(list, s), o)
	end
	local function shard(ink, list, s) -- { f, y, meia largura, meia espessura em studs }
		local out = {}
		for i, q in list do
			out[i] = { F(q[1]), q[2] * WIDE * (s or 1), q[3] * WIDE, q[4] }
		end
		d:lasca(ink, out)
	end
	-- pincelada rente a lamina, nos dois lados: pontos { f, y } e a largura em cada um
	local function stroke(ink, list, wide, s, x)
		for side = -1, 1, 2 do
			local line = {}
			for i, q in list do
				line[i] = p(F(q[1]), q[2] * WIDE * (s or 1), (x or 0.082) * side)
			end
			local radii = {}
			for i in list do
				radii[i] = (if type(wide) == "table" then wide[i] else wide) * WIDE
			end
			d:tubo(ink, line, radii, { lados = 6, passo = 1, chato = 0.35, cima = FLAT })
		end
	end

	-- lamina: o miolo negro e uma placa so, com o rasgo que a parte em duas
	plate(black, 0.15, {
		{ 10, 36 }, { 150, 37 }, { 236, 42 }, { 262, 37 }, { 428, 37 }, { 441, 42 }, { 456, 36 }, { 508, 34 },
		{ 566, 7 }, { 548, 5 }, { 527, 10 }, { 510, 3.5 }, { 396, 0 }, { 510, -3.5 }, { 527, -10 }, { 548, -5 }, { 592, -5 },
		{ 668, -37 }, { 456, -37 }, { 441, -42 }, { 428, -37 }, { 262, -37 }, { 236, -42 }, { 150, -37 }, { 10, -36 },
	}, 1, { chanfro = 0.012 })
	-- fio de prata, facetado, com dois pares de dentes. Cada passo: f, y do fio, f e y da linha de dentro
	for s = -1, 1, 2 do
		local edge = { { 128, 40, 128, 34 }, { 150, 49, 158, 36 }, { 166, 47, 170, 35 }, { 205, 47, 205, 35 }, { 250, 59, 236, 41 }, { 257, 48, 262, 36 }, { 340, 46, 340, 35 }, { 428, 47, 428, 36 }, { 443, 56, 441, 41 }, { 450, 46, 456, 35 } }
		if s > 0 then
			table.insert(edge, { 517, 45, 508, 33 })
		else
			table.insert(edge, { 560, 45, 560, 35 })
			table.insert(edge, { 690, 43, 668, 36 })
		end
		local out = {}
		for i, q in edge do
			out[i] = { F(q[1]), q[2] * WIDE * s, F(q[3]), q[4] * WIDE * s }
		end
		d:gume(silver, 0.15, out)
		-- faceta clara no pe de cada dente
		for _, f in { 250, 443 } do
			local y = if f == 250 then 59 else 56
			for x = -1, 1, 2 do
				d:faceta(shine, p(F(f), y * WIDE * s, 0.004 * x), p(F(f + 7), 47 * WIDE * s, 0.03 * x), p(F(f - 2), 37 * WIDE * s, 0.088 * x), p(F(f - 30), 46.5 * WIDE * s, 0.034 * x), V(x, 0, 0))
			end
		end
	end
	-- as duas pontas, cortadas em diagonal e manchadas de rubro
	local function tip(list)
		local out = {}
		for i, q in list do
			out[i] = { F(q[1]), q[2] * WIDE, F(q[3]), q[4] * WIDE }
		end
		d:gume(red, 0.155, out)
	end
	tip({ { 517, 45, 506, 33 }, { 552, 25, 540, 19 }, { 584, 7, 566, 6 } })
	tip({ { 690, -43, 664, -36 }, { 650, -24, 632, -22 }, { 608, -5, 592, -5 } })
	plate(red, 0.166, { { 510, 33 }, { 496, 30 }, { 520, 22 }, { 528, 14 }, { 548, 7 }, { 568, 6.5 } }, 1, { chanfro = 0.006 })
	plate(red, 0.166, { { 668, -36 }, { 610, -33 }, { 628, -28 }, { 590, -24 }, { 612, -19 }, { 566, -13 }, { 592, -5.5 } }, 1, { chanfro = 0.006 })
	-- borda de ouro do rasgo, com o losango
	for s = -1, 1, 2 do
		stroke(gold, { { 394, 0 }, { 510, 4.2 }, { 527, 11 }, { 548, 6 }, { 578, 6 } }, { 0.8, 1.5, 1.7, 1.5, 0.6 }, s, 0.074)
	end

	-- petalas rubras junto ao fio, saindo da moldura
	for s = -1, 1, 2 do
		plate(red, 0.172, { { 104, 24 }, { 128, 20, true }, { 165, 24, true }, { 226, 37 }, { 180, 37.5, true }, { 140, 37 }, { 112, 34 } }, s, { chanfro = 0.02, fundo = 0.012 })
		stroke(blood, { { 118, 28 }, { 160, 30 }, { 212, 36 } }, { 1.2, 1, 0.2 }, s, 0.088)
	end

	-- no em trelica, a linha que desce e o ornamento
	for s = -1, 1, 2 do
		stroke(glow, { { 30, 2 }, { 46, 14 }, { 66, 11 }, { 92, 0 } }, { 1.2, 1.5, 1.4, 1.2 }, s)
		stroke(glow, { { 40, 4 }, { 54, -6 }, { 68, 6 }, { 82, 2 } }, 1.1, s)
		stroke(glow, { { 46, 14 }, { 58, 3 }, { 46, -4 } }, 1, s)
		stroke(glow, { { 96, 1 }, { 118, 12 }, { 138, 15 } }, { 1, 1.2, 0.2 }, s)
		stroke(glow, { { 172, 4 }, { 182, 14 }, { 196, 9 }, { 200, 17 }, { 214, 14 } }, { 1, 1.4, 1.3, 1.2, 0.2 }, s)
		stroke(glow, { { 200, 2 }, { 208, 8 }, { 220, 3 } }, 1.1, s)
		-- veios paralelos
		stroke(glow, { { 214, 4 }, { 394, 4.5 }, { 506, 9 } }, { 0.9, 0.9, 0.3 }, s)
		stroke(glow, { { 222, 9 }, { 400, 9.5 }, { 470, 13 } }, { 0.9, 0.9, 0.2 }, s)
		stroke(glow, { { 208, 14 }, { 300, 14 }, { 420, 15 } }, { 0.8, 0.8, 0.2 }, s)
	end
	stroke(glow, { { 84, 0 }, { 172, 0 }, { 204, 0 } }, { 1.5, 1.2, 1 })
	stroke(glow, { { 540, -13 }, { 640, -25 } }, { 0.9, 0.2 })
	stroke(glow, { { 500, -14 }, { 606, -18 } }, { 0.9, 0.2 })

	-- arranhoes: o X no meio e os riscos de baixo
	local scar = { rgb(206, 48, 30) }
	stroke(scar, { { 300, -42 }, { 312, -14 }, { 322, 12 }, { 336, 48 } }, { 0.3, 4.6, 3.4, 0.3 }, 1, 0.086)
	stroke(scar, { { 268, 52 }, { 302, 22 }, { 336, -10 }, { 376, -46 } }, { 0.3, 3, 5, 0.3 }, 1, 0.087)
	stroke(scar, { { 290, 38 }, { 312, 4 }, { 334, -34 } }, { 0.3, 3, 0.3 }, 1, 0.085)
	stroke(scar, { { 356, -44 }, { 344, -22 }, { 326, 2 } }, { 0.3, 3.6, 0.3 }, 1, 0.085)
	stroke(scar, { { 410, 50 }, { 428, 36 }, { 454, 10 } }, { 0.3, 4.4, 0.3 }, 1, 0.086)
	stroke(scar, { { 420, 16 }, { 430, 30 }, { 428, 48 } }, { 0.3, 2.8, 0.3 }, 1, 0.085)
	stroke(scar, { { 548, -46 }, { 528, -32 }, { 488, -4 } }, { 0.3, 5, 0.3 }, 1, 0.086)
	stroke(scar, { { 514, -46 }, { 522, -32 }, { 510, -12 } }, { 0.3, 3.4, 0.3 }, 1, 0.085)

	for s = -1, 1, 2 do
		-- molduras em degraus que descem pela lamina
		local frame = { { 4, 34 }, { 16, 50 }, { 44, 46 }, { 52, 54 }, { 84, 53 }, { 90, 61 }, { 104, 60 }, { 110, 55 }, { 132, 55 }, { 138, 60 }, { 160, 47 }, { 146, 41, true }, { 124, 36, true }, { 112, 26 }, { 92, 25 }, { 84, 30 }, { 60, 27 }, { 50, 21 }, { 20, 20 } }
		plate(dark, 0.24, frame, s, { chanfro = 0.02 })
		plate(iron, 0.3, frame, s, { encolhe = 0.035, chanfro = 0.03 })
		plate(light, 0.32, { { 24, 40 }, { 48, 37 }, { 58, 44 }, { 92, 44 }, { 100, 48 }, { 126, 46 }, { 146, 46 }, { 126, 42 }, { 104, 43 }, { 96, 38 }, { 62, 38 }, { 52, 31 }, { 28, 33 } }, s, { chanfro = 0.016 })
		-- lascas rubras sob os bracos
		shard(red, { { 22, 56, 5, 0.08 }, { 38, 62, 9, 0.1 }, { 72, 70, 0.1, 0.005 } }, s)
		-- bracos em flecha
		local arm = { { -10, 24 }, { -10, 98 }, { -24, 102 }, { -18, 114 }, { 0, 132 }, { 18, 114 }, { 24, 102 }, { 10, 98 }, { 10, 78 }, { 24, 72 }, { 34, 60 }, { 26, 50 }, { 12, 52 }, { 12, 24 } }
		plate(dark, 0.22, arm, s, { chanfro = 0.02 })
		plate(iron, 0.29, arm, s, { encolhe = 0.03, chanfro = 0.035 })
		shard(light, { { 0, 52, 3, 0.15 }, { 0, 100, 4, 0.165 }, { 0, 110, 9, 0.17 }, { 0, 125, 0.2, 0.14 } }, s)
		-- asas de tras da guarda
		local wing = { { -8, 26 }, { -14, 62 }, { -4, 78 }, { -22, 88 }, { -28, 66 }, { -40, 66 }, { -36, 40 }, { -26, 24 } }
		plate(dark, 0.26, wing, s, { chanfro = 0.02 })
		plate(iron, 0.34, wing, s, { encolhe = 0.035, chanfro = 0.035 })
		-- pontas de lanca viradas para o cabo
		shard(dark, { { -24, 50, 5, 0.06 }, { -42, 52, 4, 0.05 }, { -44, 52, 11, 0.12 }, { -48, 52, 11, 0.12 }, { -50, 52, 5, 0.07 }, { -56, 53, 9, 0.1 }, { -84, 55, 0.1, 0.005 } }, s)
	end

	-- corpo da guarda, estrela e medalhao
	local body = { { -40, 0 }, { -34, 22 }, { -18, 38 }, { 8, 42 }, { 26, 34 }, { 38, 16 }, { 46, 0 }, { 38, -16 }, { 26, -34 }, { 8, -42 }, { -18, -38 }, { -34, -22 } }
	plate(dark, 0.34, body, 1, { chanfro = 0.03 })
	plate(iron, 0.42, body, 1, { encolhe = 0.05, chanfro = 0.05 })
	for i = 0, 7 do
		local a = i * TAU / 8
		local long = if i % 2 == 0 then 0.44 else 0.4
		local c, k = math.cos(a), math.sin(a)
		d:lasca(light, { { HUB + c * 0.17, k * 0.17, 0.12, 0.27 }, { HUB + c * long, k * long, 0.002, 0.19 } })
	end
	for side = -1, 1, 2 do
		local face = CFrame.new(0.215 * side, 0, -HUB) * CFrame.Angles(0, PI / 2, 0)
		d:argola(iron, face * CFrame.new(0, 0, 0.01 * side), 0.228, 0.036, 32, 1.3)
		d:argola(dark, face * CFrame.new(0, 0, 0.012 * side), 0.186, 0.026, 32)
		d:bola({ rgb(214, 14, 34), Glass }, CFrame.new(0.2 * side, 0, -HUB), V(0.15, 0.35, 0.35), nil, 2)
		d:argola(core(rgb(255, 46, 58)), face * CFrame.new(0, 0, 0.022 * side), 0.16, 0.009, 32)
		-- emblema: garra de quatro pontas
		for i = 0, 3 do
			local a = i * TAU / 4
			local c, k = math.cos(a), math.sin(a)
			d:lasca(dark, { { HUB + c * 0.006, k * 0.006, 0.01, 0.015, 0.274 * side }, { HUB + c * 0.07, k * 0.07, 0.03, 0.016, 0.266 * side }, { HUB + c * 0.13, k * 0.13, 0.054, 0.016, 0.246 * side }, { HUB + c * 0.15, k * 0.15, 0.002, 0.01, 0.236 * side } })
		end
	end

	-- gola que fecha a guarda no cabo
	disc(d, iron, { { F(-14), 0.12 }, { F(-30), 0.2 }, { F(-46), 0.215 }, { F(-60), 0.16 }, { F(-70), 0.17 }, { F(-76), 0.13 }, { F(-88), 0.15 }, { F(-94), 0.11 } }, 8)
	for s = -1, 1, 2 do
		shard(iron, { { -30, 12, 8, 0.2 }, { -52, 22, 8, 0.14 }, { -78, 12, 0.2, 0.06 } }, s)
	end
	-- cabo negro de oito faces com o filete de ouro, comprido para as duas maos
	disc(d, { rgb(34, 30, 34) }, { { F(-90), 0.105 }, { F(-92), 0.118 }, { F(-276), 0.108 }, { F(-278), 0.09 } }, 8)
	for side = -1, 1, 2 do
		d:lasca(gold, { { F(-92), 0, 0.006, 0.01, 0.105 * side }, { F(-100), 0, 0.026, 0.014, 0.106 * side }, { F(-266), 0, 0.024, 0.014, 0.1 * side }, { F(-276), 0, 0.004, 0.01, 0.098 * side } })
	end
	disc(d, dark, { { F(-272), 0.1 }, { F(-276), 0.15 }, { F(-284), 0.16 }, { F(-290), 0.12 }, { F(-296), 0.075 } }, 8)
	d:bola(gold, p(F(-279)), V(0.36, 0.09, 0.1), nil, 1)
	-- pomo: cruz rubra de pontas abertas, a de tras em flecha
	local c = -320
	local cross = { { c + 28, 5 }, { c + 7, 5 }, { c + 9, 14 }, { c + 15, 22 }, { c + 5, 25 }, { c, 32 }, { c - 5, 25 }, { c - 15, 22 }, { c - 9, 14 }, { c - 6, 5.5 }, { c - 16, 6 }, { c - 20, 14 }, { c - 42, 0 } }
	local whole = {}
	for _, q in cross do
		table.insert(whole, q)
	end
	for i = #cross - 1, 1, -1 do
		table.insert(whole, { cross[i][1], -cross[i][2] })
	end
	plate(dark, 0.15, whole, 1, { encolhe = -0.014, chanfro = 0.02 })
	plate(red, 0.2, whole, 1, { encolhe = 0.02, chanfro = 0.02 })
end }

-- Geada: katana de aco branco com o gume tomado pelo gelo, guarda em floco de neve, cristais nascendo na base e, no fim
-- do cabo, uma corrente com uma meia-lua de gelo. Fica escondida na Vila da Nevasca.
Armas.Geada = { cor = rgb(70, 110, 170), brilho = p(1.6, -0.02), fio = { p(1.9, 0), p(5.9, -0.42) }, desenho = function(d)
	local frost, pale = rgb(120, 214, 255), { rgb(226, 238, 252), Metal }
	local silver, deep = { rgb(168, 190, 220), Metal }, { rgb(58, 92, 156), Metal }
	local ice, clear = { rgb(150, 220, 255), Glass, nil, 0.25 }, { rgb(206, 242, 255), Neon, nil, 0.35 }
	local function bow(f) -- a curva da lamina: o gume fica em +Y
		return -0.019 * math.max(0, f - 1.2) ^ 2
	end
	local function outline(list)
		for _, q in list do
			q[2] += bow(q[1])
		end
		return list
	end
	-- lamina: dorso reto, ponta cortada em diagonal
	d:folha(pale, 0.13, outline({ { 0.95, 0.17 }, { 2, 0.17 }, { 3.5, 0.16 }, { 5, 0.15 }, { 5.5, 0.14 }, { 5.62, 0.11 }, { 6.15, -0.1 } }), outline({ { 0.95, -0.15 }, { 2, -0.14 }, { 3.5, -0.13 }, { 5, -0.12 }, { 5.6, -0.11 }, { 6.15, -0.1 } }), { chanfro = 0.12, passos = 90, tom = polished })
	d:folha(deep, 0.15, outline({ { 1, -0.03 }, { 3.5, -0.03 }, { 4.9, -0.04 }, { 5.15, -0.07 } }), outline({ { 1, -0.11 }, { 3.5, -0.1 }, { 4.9, -0.09 }, { 5.15, -0.07 } }), { chanfro = 0.02, passos = 40 })
	-- gelo que cresceu no gume, em dentes, e a linha de tempera acesa
	local teeth, root = {}, {}
	for i = 0, 15 do
		local f = 1.3 + i * 0.27
		local k = 1 - 0.45 * i / 15
		teeth[i * 2 + 1] = { f, 0.17 }
		teeth[i * 2 + 2] = { f + 0.17, 0.17 + (if i % 3 == 1 then 0.2 elseif i % 2 == 0 then 0.13 else 0.08) * k, true }
		root[i + 1] = { f, 0.09 }
	end
	teeth[33], root[17] = { 5.64, 0.1 }, { 5.64, 0.08 }
	d:folha(ice, 0.075, outline(teeth), outline(root), { chanfro = 0.05, passos = 120 })
	for s = -1, 1, 2 do
		local line = {}
		for i = 0, 34 do
			local f = 1.25 + i * 0.128
			line[i + 1] = p(f, bow(f) + 0.065 + 0.028 * math.sin(i * 1.3) * (if i % 2 == 0 then 1 else 0.3), 0.068 * s)
		end
		d:tubo(core(frost), line, 0.014, { lados = 5, passo = 2 })
	end
	-- cristais nascendo da guarda
	local function shard(f, y, x, df, dy, dx, wide)
		local a, way = p(f, y, x), p(df, dy, dx)
		d:tubo(ice, { a, a + way * 0.68, a + way * 0.69, a + way }, { wide * 0.7, wide, wide, 0.004 }, { lados = 6, passo = 1 })
		d:tubo(clear, { a, a + way * 0.66, a + way * 0.9 }, { wide * 0.3, wide * 0.34, 0.003 }, { lados = 5, passo = 1 })
	end
	for s = -1, 1, 2 do
		shard(1, 0.16, 0.05 * s, 0.72, 0.34, 0.05 * s, 0.085)
		shard(1, -0.14, 0.05 * s, 0.62, -0.3, 0.06 * s, 0.08)
		shard(0.98, 0.04, 0.1 * s, 0.46, 0.06, 0.13 * s, 0.07)
		shard(0.98, 0.26, 0.04 * s, 0.34, 0.42, 0.04 * s, 0.06)
		shard(0.98, -0.24, 0.04 * s, 0.3, -0.4, 0.04 * s, 0.055)
	end
	-- guarda: floco de seis bracos
	turned(d, silver, { { 0.78, 0.13 }, { 0.84, 0.24 }, { 0.92, 0.26 }, { 1, 0.19 }, { 1.06, 0.13 } }, 12)
	for i = 0, 5 do
		local a = i * TAU / 6
		local function q(r, turn, f)
			local w = a + (turn or 0)
			return p(f or 0.9, math.sin(w) * r, math.cos(w) * r)
		end
		d:tubo(silver, { q(0.18), q(0.46), q(0.66), q(0.78) }, { 0.075, 0.062, 0.06, 0.005 }, { lados = 6, passo = 1 })
		for s = -1, 1, 2 do
			d:tubo(silver, { q(0.4), q(0.6, 0.32 * s) }, { 0.045, 0.006 }, { lados = 6, passo = 1 })
			d:tubo(silver, { q(0.56), q(0.7, 0.2 * s) }, { 0.036, 0.005 }, { lados = 6, passo = 1 })
		end
		d:tubo(core(frost), { q(0.24, 0, 0.965), q(0.62, 0, 0.955) }, { 0.022, 0.006 }, { lados = 5, passo = 1 })
	end
	-- cabo: pano azul-gelo com losangos brancos
	wrap(d, { rgb(104, 166, 214), Fabric }, 0.76, -0.84, 0.112, 11)
	braid(d, { rgb(236, 244, 252), Fabric }, 0.72, -0.8, 0.118, 3, 0.024)
	for _, f in { 0.76, -0.84 } do
		ring(d, silver, f, 0.125, 0.036)
	end
	turned(d, silver, { { -0.82, 0.12 }, { -0.9, 0.16 }, { -1, 0.15 }, { -1.06, 0.07 } })
	d:bola(core(frost), p(-1.04), 0.13, nil, 1)
	-- corrente e meia-lua: pendem e balancam
	local joint = CFrame.new(0, 0, 1.08)
	local link, moon = { silver[1], silver[2], nil, nil, joint }, { ice[1], ice[2], nil, 0.12, joint }
	for i = 0, 5 do
		d:argola(link, at(-1.15 - i * 0.125) * CFrame.Angles(0, PI / 2, 0) * CFrame.Angles(i % 2 * PI / 2, 0, 0), 0.07, 0.02, 12)
	end
	d:arco(moon, 0.1, p(-2.2), 35, 325, function(t)
		return 0.3 - 0.13 * math.sin(t * PI) ^ 1.3
	end, function()
		return 0.32
	end, { chanfro = 0.05, passos = 40 })
	d:tubo({ frost, Neon, "Nucleo", nil, joint }, { p(-1.9), p(-2.06), p(-2.2), p(-2.42) }, { 0.01, 0.06, 0.07, 0.004 }, { lados = 6, passo = 1 })
end }

-- Asa de Falcao: lamina de cristal do ceu entre asas de marfim, disco com espiral de vento e haste de ouro rosado
Armas.Lanca = { bainha = onBack(-0.4) * FLIP, cor = rgb(150, 92, 74), brilho = p(3.4), fio = { p(4), p(6) }, desenho = function(d)
	local wind, crystal = rgb(60, 220, 255), { rgb(130, 232, 255), Metal }
	local ivory, mist = { rgb(238, 240, 246) }, { rgb(160, 200, 226) }
	local rose, old = { rgb(226, 150, 112), Metal }, { rgb(150, 90, 72), Metal }
	local function kite(s, k, back)
		local list = { { 3.66 + back, 0.05 }, { 3.9 + back, 0.17 * k }, { 4.02 + back, 0.36 * k, true }, { 4.3, 0.25 * k }, { 4.56, 0.27 * k }, { 4.66, 0.37 * k, true }, { 5.2, 0.25 * k }, { 5.8, 0.11 * k }, { 6.3 - back * 3, 0 } }
		for _, q in list do
			q[2] *= s
		end
		return list
	end
	d:folha(crystal, 0.16, kite(1, 1, 0), kite(-1, 1, 0), { chanfro = 0.15, passos = 80, tom = function(f, v)
		return 0.66 + 0.34 * math.abs(2 * v - 1) ^ 0.7
	end })
	for s = -1, 1, 2 do
		d:tubo(core(wind), { p(3.9, 0, 0.075 * s), p(4.3, 0, 0.082 * s), p(4.9, 0, 0.078 * s), p(5.75, 0, 0.03 * s) }, { 0.02, 0.045, 0.034, 0.003 }, { lados = 8 })
		for e = -1, 1, 2 do -- facetas do cristal
			d:tubo({ rgb(224, 250, 255), Neon, nil, 0.2 }, { p(4.05, 0.3 * e, 0.03 * s), p(4.34, 0.02 * e, 0.084 * s), p(4.66, 0.31 * e, 0.03 * s) }, 0.009, { lados = 5, passo = 1 })
		end
	end
	-- asas: penas que nascem no disco e se enrolam para a ponta; as do meio sao as maiores
	for s = -1, 1, 2 do
		for i, q in { { 62, 30, 0.95 }, { 92, 44, 1.14 }, { 120, 62, 1.1 }, { 146, 92, 0.92 }, { 168, 126, 0.68 } } do
			local list, radii = {}, {}
			for k = 0, 6 do
				local t = k / 6
				local a, r = math.rad(q[1] + (q[2] - q[1]) * t ^ 1.5), 0.24 + (q[3] - 0.24) * t
				list[k + 1] = p(3.36 + math.cos(a) * r, math.sin(a) * r * s, 0.02 * (i - 3))
				radii[k + 1] = 0.004 + 0.118 * math.sin(math.min(1, t * 0.86 + 0.14) * PI) ^ 0.75
			end
			d:tubo(if i % 2 == 0 then ivory else mist, list, radii, { lados = 12, chato = 0.36, cima = FLAT, passo = 5, tom = function(t)
				return 0.62 + 0.38 * t
			end })
			local vein = {}
			for k = 2, 6 do
				vein[k - 1] = list[k]
			end
			d:tubo(rose, vein, { 0.05, 0.05, 0.046, 0.03, 0.004 }, { lados = 6, chato = 1, passo = 3 }) -- nervura
		end
	end
	for s = -1, 1, 2 do -- disco com uma espiral de vento de cada lado
		d.giro = sideways(3.36, 0, s)
		disc(d, rose, { { 0, 0.33 }, { 0.1, 0.33 }, { 0.15, 0.29 }, { 0.15, 0.25 }, { 0.12, 0.24 }, { 0.15, 0 } })
		local list, radii = {}, {}
		for i = 0, 26 do
			local t = i / 26
			local a, r = t * TAU * 1.6 * s, 0.03 + 0.2 * t
			list[i + 1], radii[i + 1] = p(0.17, math.sin(a) * r, math.cos(a) * r), 0.032 * (1 - 0.7 * t)
		end
		d:tubo(core(wind), list, radii, { lados = 7, passo = 2 })
		d:argola(old, at(0.13), 0.27, 0.026, 30)
	end
	d.giro = CFrame.identity
	turned(d, rose, { { 3.78, 0.05 }, { 3.66, 0.13 }, { 3.5, 0.12 } })
	turned(d, rose, { { 3.1, 0.1 }, { 3.02, 0.17 }, { 2.9, 0.19 }, { 2.78, 0.13 }, { 2.66, 0.14 }, { 2.56, 0.1 } })
	d:tubo(rose, { p(2.7), p(1.4), p(0), p(-1.6), p(-3) }, { 0.082, 0.09, 0.095, 0.09, 0.08 }, { lados = 16, passo = 7, tom = function(t)
		return 0.78 + 0.22 * math.sin(t * 44) ^ 2
	end })
	for s = 0, 1 do -- dois fios que sobem em volta da haste
		local list = {}
		for i = 0, 40 do
			local a = i * 0.42 + s * PI
			list[i + 1] = p(0.78 + i * 0.044, math.cos(a) * 0.094, math.sin(a) * 0.094)
		end
		d:tubo(if s == 0 then ivory else core(wind), list, 0.018, { lados = 6, passo = 2 })
	end
	for _, f in { 2.52, 0.72, -0.72, -2.4 } do
		ring(d, old, f, 0.108, 0.036)
	end
	wrap(d, { rgb(34, 86, 120), Fabric }, 0.68, -0.68, 0.112, 11)
	for s = -1, 1, 2 do
		d:pano({ rgb(64, 168, 206), Fabric }, 4, 14, function(u, v)
			return p(2.86 - v * (1.1 + 0.22 * s), (0.12 + 0.15 * v + 0.07 * math.sin(v * 8)) * s + (u - 0.5) * 0.2 * (1 - v * 0.75), 0.1 * s * (1 + math.sin(v * 6))), 0.7 + 0.3 * math.cos(v * 8)
		end, 0.02)
	end
	-- contrapeso: um cristal menor preso por garras
	turned(d, rose, { { -2.9, 0.09 }, { -3, 0.17 }, { -3.12, 0.18 }, { -3.24, 0.11 } })
	d:folha(crystal, 0.16, { { -4.3, 0 }, { -3.7, 0.17 }, { -3.2, 0.06 } }, { { -4.3, 0 }, { -3.7, -0.17 }, { -3.2, -0.06 } }, { chanfro = 0.12, passos = 24 })
	for s = -1, 1, 2 do
		claw(d, ivory, p(-3.1, 0.12 * s), p(-3.34, 0.27 * s), p(-3.72, 0.3 * s), 0.07, 0.5)
	end
end }

-- Meio-dia: um sol de ouro no alto, crescente de um lado com chamas no metal, dois esporoes do outro e guarda de raios
Armas.Machado = {
	-- atravessado atras da cintura, com a lamina para a direita
	bainha = CFrame.fromMatrix(V(-0.95, -0.95, 0.78), Vector3.zAxis, V(-0.97, -0.24, 0).Unit:Cross(Vector3.zAxis), V(-0.97, -0.24, 0).Unit),
	cor = rgb(214, 156, 52), brilho = p(2.5), fio = { p(3.72, -1.05), p(1.4, -1.2) },
	desenho = function(d)
		local sun, gold, old = rgb(255, 150, 20), { rgb(255, 190, 70), Metal }, { rgb(182, 118, 40), Metal }
		local F, hub = 2.5, p(2.5)
		local function inner(t)
			return 1.13 + 0.45 * math.abs(2 * t - 1) ^ 2.3
		end
		local function outer(t)
			return 1.68 - 0.08 * math.abs(2 * t - 1) ^ 3
		end
		local function flame(t) -- borda do ouro em linguas de fogo
			local k = t * 8 % 1 -- sobe devagar, dobra a ponta e cai
			return inner(t) + (outer(t) - inner(t)) * (0.34 + 0.36 * (if k < 0.72 then (k / 0.72) ^ 2 else (1 - (k - 0.72) / 0.28) ^ 1.7))
		end
		d:arco({ rgb(236, 238, 246), Metal }, 0.17, hub, 203, 345, inner, outer, { chanfro = 0.2, passos = 80, tom = function(_, v)
			return 0.66 + 0.34 * v
		end })
		d:arco({ gold[1], Metal, nil, nil, nil, 1 }, 0.27, hub, 205, 343, inner, flame, { chanfro = 0.05, costas = 0.06, passos = 132, tom = function(_, v)
			return 1 - 0.3 * v
		end })
		for s = -1, 1, 2 do -- calor que corre na borda das chamas
			local list, radii = {}, {}
			for i = 0, 88 do
				local t = 0.04 + 0.92 * i / 88
				local a, r = math.rad(205 + 138 * t), flame(t) + 0.012
				list[i + 1], radii[i + 1] = p(F + math.cos(a) * r, math.sin(a) * r, 0.078 * s), 0.006 + 0.017 * math.sin(t * PI)
			end
			d:tubo(core(sun), list, radii, { lados = 6, passo = 1 })
		end
		for i, a in { 228, 274, 320 } do -- bracos em folha, com volutas entre eles
			d.giro = toward(F, a)
			local bend = (i - 2) * 0.07
			d:tubo(gold, { p(0.3), p(0.58, bend), p(0.86, bend), p(1.22, 0) }, { 0.17, 0.1, 0.1, 0.23 }, { lados = 14, chato = 0.52, cima = FLAT, passo = 6 })
			for s = -1, 1, 2 do
				d:tubo(old, { p(0.42, bend * 0.5, 0.075 * s), p(0.7, bend, 0.062 * s), p(1.08, 0, 0.085 * s) }, { 0.03, 0.022, 0.03 }, { lados = 7 })
				curl(d, gold, 0.4, 0.09 * s, 22 * s, s, 0.62, 0.05)
			end
		end
		for _, a in { 16, 98 } do -- esporoes: folha de aco numa bainha de ouro
			d.giro = toward(F, a)
			d:folha({ rgb(236, 238, 246), Metal }, 0.15, { { 0.5, 0.08 }, { 0.78, 0.2 }, { 1.05, 0.17 }, { 1.62, 0 } }, { { 0.5, -0.08 }, { 0.78, -0.2 }, { 1.05, -0.17 }, { 1.62, 0 } }, { chanfro = 0.13, passos = 30 })
			d:folha(gold, 0.22, { { 0.32, 0.12 }, { 0.6, 0.17 }, { 0.78, 0.13 }, { 1.12, 0 } }, { { 0.32, -0.12 }, { 0.6, -0.17 }, { 0.78, -0.13 }, { 1.12, 0 } }, { chanfro = 0.05, passos = 24 })
			ring(d, old, 0.5, 0.13, 0.045)
		end
		for s = -1, 1, 2 do -- o sol: disco, raios em relevo e o coracao aceso
			d.giro = sideways(F, 0, s)
			disc(d, gold, { { 0, 0.47 }, { 0.13, 0.47 }, { 0.21, 0.43 }, { 0.21, 0.385 }, { 0.17, 0.37 }, { 0.19, 0 } })
			d:argola(old, at(0.2), 0.4, 0.028, 34)
			for i = 0, 15 do
				local a, long = i * TAU / 16, if i % 2 == 0 then 0.36 else 0.28
				local c, k = math.cos(a), math.sin(a)
				claw(d, if i % 2 == 0 then old else core(sun), p(0.215, k * 0.12, c * 0.12), p(0.225, k * 0.2, c * 0.2), p(0.215, k * long, c * long), if i % 2 == 0 then 0.04 else 0.022)
			end
			d:bola({ rgb(255, 196, 70), Neon, "Nucleo" }, at(0.22), V(0.27, 0.27, 0.14), nil, 1.5)
			d:argola(gold, at(0.225), 0.15, 0.03, 24)
		end
		d.giro = CFrame.identity
		-- haste de ouro com sulcos em espiral, virola e cabo de couro azul-escuro
		d:tubo(gold, { p(2.2), p(1.7), p(1.2), p(0.9) }, { 0.13, 0.115, 0.115, 0.12 }, { lados = 16, passo = 6 })
		for s = 0, 1 do
			local list = {}
			for i = 0, 26 do
				local a = i * 0.5 + s * PI
				list[i + 1] = p(1.12 + i * 0.037, math.cos(a) * 0.116, math.sin(a) * 0.116)
			end
			d:tubo(old, list, 0.018, { lados = 6, passo = 2 })
		end
		turned(d, gold, { { 1.1, 0.12 }, { 1.02, 0.2 }, { 0.92, 0.22 }, { 0.82, 0.19 }, { 0.72, 0.13 } }, 18)
		wrap(d, { rgb(40, 44, 104), Fabric }, 0.74, -0.74, 0.132, 10)
		turned(d, gold, { { -0.72, 0.13 }, { -0.8, 0.18 }, { -0.9, 0.2 }, { -1, 0.15 }, { -1.1, 0.07 } }, 18)
		d:bola(core(sun), p(-1.12), 0.17, nil, 1)
		-- guarda: meia-lua de ouro na frente da mao, com raios
		local list = {}
		for i = 0, 10 do
			local a = i / 10 * PI
			list[i + 1] = p(0.88 * math.cos(a), -0.1 - 0.66 * math.sin(a) ^ 0.8)
		end
		d:tubo(gold, list, { 0.05, 0.06, 0.066, 0.07, 0.074, 0.074, 0.074, 0.07, 0.066, 0.06, 0.05 }, { lados = 10, passo = 4 })
		for i = 1, 5 do
			local a = (i / 6) * PI
			local c, k = math.cos(a), math.sin(a)
			local base = p(0.88 * c, -0.12 - 0.66 * k ^ 0.8)
			local way = p(c * 0.8, -k)
			claw(d, if i % 2 == 1 then gold else old, base, base + way * 0.13, base + way * (if i == 3 then 0.36 else 0.28), 0.06)
		end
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

-- Astral: esfera armilar. Os aneis de ouro giram em volta de uma estrela presa, com planetas e a lua por baixo
Armas.Astral = { bainha = onBack(-0.2) * FLIP, cor = rgb(36, 44, 108), brilho = p(3.5), desenho = function(d)
	local F = 3.5
	local gold, old = { rgb(255, 200, 96), Metal }, { rgb(178, 126, 56), Metal }
	local night, lacquer = { rgb(46, 58, 150), Metal }, { rgb(30, 36, 96) }
	local star, pale = rgb(255, 176, 56), rgb(255, 240, 190)
	-- a lua azul que segura a esfera
	d:arco(night, 0.24, p(F), 68, 292, function(t)
		return 1.19 + 0.04 * math.abs(2 * t - 1)
	end, function(t)
		return 1.25 + 0.3 * math.sin(t * PI) ^ 0.8
	end, { chanfro = 0.1, costas = 0.05, passos = 70 })
	d:arco(gold, 0.29, p(F), 74, 286, function()
		return 1.185
	end, function(t)
		return 1.21 + 0.06 * math.sin(t * PI)
	end, { chanfro = 0.02, costas = 0.02, passos = 60 })
	for s = -1, 1, 2 do -- fases da lua no metal
		for i = -3, 3 do
			local a = PI + i * 0.36
			local r = 1.38 - 0.014 * i * i
			d:bola(core(if i == 0 then pale else star), p(F + math.cos(a) * r, math.sin(a) * r, 0.118 * s), V(0.04, 0.13, 0.13) * (1 - math.abs(i) * 0.2), nil, 0.75)
		end
	end
	-- meridiano fixo, com marcas
	local flat = at(F) * CFrame.Angles(0, PI / 2, 0)
	d:argola(gold, flat, 1.06, 0.036, 48, 2.2)
	for i = 0, 23 do
		local a = i * TAU / 24
		d:bola(old, p(F + math.cos(a) * 1.06, math.sin(a) * 1.06), if i % 6 == 0 then 0.13 else V(0.18, 0.05, 0.05), nil, 0.5)
	end
	-- aneis que giram (Pedra): cada um com a sua inclinacao e um planeta
	for i, q in { { 0.9, 1.15, rgb(120, 160, 255), 0.17 }, { 0.74, 0.5, rgb(255, 130, 84), 0.13 }, { 0.58, -0.8, rgb(150, 240, 214), 0.11 } } do
		d.giro = at(F) * CFrame.Angles(0, 0, i * 2.1) * CFrame.Angles(q[2], 0, 0)
		local ink = { (if i == 2 then old else gold)[1], Metal, "Pedra", 0, nil, i }
		d:argola(ink, CFrame.identity, q[1], 0.026, 44, 2)
		for k = 0, 11 do
			local a = k * TAU / 12
			d:bola(ink, V(math.cos(a), math.sin(a), 0) * q[1], V(0.05, 0.05, 0.13), nil, 0.5)
		end
		d:bola({ q[3], Neon, "Pedra", 0, nil, i }, V(q[1], 0, 0), q[4], nil, 1)
		d:bola({ q[3], Neon, "Pedra", 0, nil, i }, V(-q[1], 0, 0), q[4] * 0.001, nil, 0.5) -- o par invisivel deixa o centro da malha no eixo
	end
	d.giro = CFrame.identity
	-- a estrela: oito pontas vivas em todas as direcoes
	local from = p(F)
	for _, way in { V(0, 1, 0), V(0, -1, 0), V(0, 0, 1), V(0, 0, -1), V(1, 0, 0), V(-1, 0, 0) } do
		d:tubo(core(star), { from, from + way * 0.1, from + way * 0.22, from + way * 0.46 }, { 0.13, 0.12, 0.05, 0.003 }, { lados = 8 })
	end
	for i = 0, 7 do
		local way = V(if i % 2 == 0 then 1 else -1, if i // 2 % 2 == 0 then 1 else -1, if i // 4 == 0 then 1 else -1).Unit
		d:tubo(core(pale), { from, from + way * 0.12, from + way * 0.27 }, { 0.08, 0.07, 0.003 }, { lados = 6 })
	end
	d:bola(core(pale), p(F), 0.27, nil, 1.5)
	d:bola(halo(star, 0.86), p(F), 0.62, nil, 1.5)
	-- eixo do mundo: atravessa os aneis, com um florao na ponta
	for s = -1, 1, 2 do
		d:tubo(old, { p(F + 0.42 * s), p(F + 0.8 * s), p(F + 1.1 * s) }, { 0.016, 0.022, 0.05 }, { lados = 8 })
	end
	turned(d, gold, { { F + 1.06, 0.07 }, { F + 1.16, 0.12 }, { F + 1.24, 0.07 }, { F + 1.36, 0.075 }, { F + 1.66, 0.006 } }, 12)
	-- calice, haste laqueada com uma constelacao e ponteira de estrela
	turned(d, gold, { { 1.5, 0.1 }, { 1.58, 0.15 }, { 1.68, 0.11 }, { 1.8, 0.13 }, { 1.92, 0.24 }, { 2.02, 0.2 }, { 2.12, 0.1 } }, 20)
	for i = 0, 5 do
		local a = i * TAU / 6
		local c, k = math.cos(a), math.sin(a)
		claw(d, if i % 2 == 0 then gold else old, p(1.74, k * 0.11, c * 0.11), p(1.92, k * 0.27, c * 0.27), p(2.16, k * 0.34, c * 0.34), 0.055)
	end
	d:tubo(lacquer, { p(1.6), p(0.8), p(0), p(-1.4), p(-2.5) }, { 0.09, 0.096, 0.1, 0.095, 0.085 }, { lados = 16, passo = 6 })
	local last
	for i = 0, 13 do
		local f = if i < 5 then 1.42 - i * 0.16 else -0.86 - (i - 5) * 0.17
		local a = i * 2.3 + math.sin(i * 1.7)
		local dot = p(f, math.sin(a) * 0.1, math.cos(a) * 0.1)
		d:bola(core(if i % 3 == 0 then star else pale), dot, if i % 3 == 0 then 0.062 else 0.04, nil, 0.5)
		if last and i ~= 5 then
			local turn = {}
			for k = 0, 5 do -- a linha acompanha a volta da haste
				local b = last[2] + (a - last[2]) * k / 5
				turn[k + 1] = p(last[1] + (f - last[1]) * k / 5, math.sin(b) * 0.1, math.cos(b) * 0.1)
			end
			d:tubo(gold, turn, 0.008, { lados = 5, passo = 2 })
		end
		last = { f, a }
	end
	for _, f in { 1.5, 0.7, -0.7, -2.3 } do
		ring(d, gold, f, 0.112, 0.036)
	end
	wrap(d, { rgb(60, 72, 150), Fabric }, 0.66, -0.66, 0.116, 10)
	turned(d, gold, { { -2.36, 0.09 }, { -2.46, 0.16 }, { -2.56, 0.1 }, { -2.66, 0.12 }, { -2.8, 0.2 }, { -2.94, 0.1 }, { -3.16, 0.005 } }, 18)
	for i = 0, 4 do
		local a = i * TAU / 5
		local c, k = math.cos(a), math.sin(a)
		claw(d, old, p(-2.8, k * 0.16, c * 0.16), p(-2.84, k * 0.24, c * 0.24), p(-2.8, k * 0.38, c * 0.38), 0.05)
	end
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

-- Lanterna: gancho de ferro com fio, e dele pende por uma corrente a lanterna das almas (ArmasVisual a faz balancar)
Armas.Lanterna = { bainha = onBack(-0.2) * FLIP, cor = rgb(54, 56, 66), brilho = p(3.02, -0.86), desenho = function(d)
	local iron, dark = { rgb(106, 116, 122), Metal }, { rgb(54, 62, 66), Metal }
	local edge, bone = { rgb(176, 222, 204), Metal }, { rgb(206, 196, 158) }
	local green = rgb(50, 240, 130)
	-- gancho: nasce na coluna, sobe e desce na frente
	local hook = { p(2.5), p(3.1, 0.14), p(3.7, 0.2), p(4.2, 0.02), p(4.52, -0.42), p(4.46, -0.92), p(4.16, -1.3), p(3.72, -1.46) }
	d:tubo(dark, hook, { 0.13, 0.13, 0.14, 0.15, 0.15, 0.13, 0.08, 0.005 }, { lados = 12, chato = 0.62, cima = FLAT, passo = 6, tom = function(t)
		return 0.72 + 0.28 * math.sin(t * 40) ^ 2
	end })
	d:arco(edge, 0.1, p(3.66, -0.6), 78, -98, function(t) -- fio por fora do gancho
		return 0.8 + 0.06 * t
	end, function(t)
		return 0.82 + 0.06 * t + 0.22 * math.sin(t * PI) ^ 0.7
	end, { chanfro = 0.12, passos = 50 })
	for i, a in { 64, 30, -4, -38 } do -- espinhos nas costas do gancho
		local r = math.rad(a)
		local c, k = math.cos(r), math.sin(r)
		local long = ({ 0.42, 0.52, 0.42, 0.3 })[i]
		local base = p(3.66 + c * 0.86, -0.6 + k * 0.86)
		claw(d, if i % 2 == 0 then bone else iron, base, base + p(c * long * 0.5, k * long * 0.5), base + p(c * long + k * 0.14, k * long - c * 0.14), 0.085, 0.6)
	end
	for s = -1, 1, 2 do -- veios de alma no gancho
		d:tubo(core(green), { p(2.9, 0.1, 0.075 * s), p(3.5, 0.2, 0.085 * s), p(4.06, 0.1, 0.088 * s), p(4.42, -0.3, 0.09 * s), p(4.44, -0.84, 0.078 * s) }, { 0.004, 0.022, 0.026, 0.022, 0.003 }, { lados = 6 })
	end
	-- a lanterna inteira gira em torno do elo de cima
	local pivot = V(0, -0.86, -4.34)
	local joint = CFrame.new(pivot)
	local function hung(ink, name, clear)
		return { ink[1], ink[2], name or ink[3], clear or ink[4], joint }
	end
	local hungIron, hungDark, hungBone = hung(iron), hung(dark), hung(bone)
	for i = 0, 2 do
		d:argola(hungIron, at(4.27 - i * 0.15, -0.86) * CFrame.Angles(0, PI / 2, 0) * CFrame.Angles(0, 0, 0) * CFrame.Angles(i % 2 * PI / 2, 0, 0), 0.085, 0.026, 14)
	end
	d.giro = at(0, -0.86)
	-- telhado de seis aguas, com beirais virados para cima
	disc(d, hungDark, { { 3.98, 0 }, { 3.94, 0.07 }, { 3.84, 0.06 }, { 3.72, 0.13 }, { 3.6, 0.25 }, { 3.5, 0.44 }, { 3.47, 0.58 }, { 3.41, 0.56 }, { 3.41, 0.38 }, { 3.35, 0.36 }, { 3.35, 0 } }, 6)
	disc(d, hungDark, { { 2.7, 0 }, { 2.7, 0.38 }, { 2.63, 0.4 }, { 2.63, 0.5 }, { 2.56, 0.5 }, { 2.46, 0.32 }, { 2.4, 0.14 }, { 2.36, 0 } }, 6)
	d:tubo(hungIron, { p(2.4), p(2.3), p(2.16), p(1.9) }, { 0.14, 0.17, 0.09, 0.004 }, { lados = 10 })
	for i = 0, 5 do
		local a = i * PI / 3
		local c, k = math.cos(a), math.sin(a)
		local function q(f, r)
			return p(f, k * r, c * r)
		end
		claw(d, if i % 2 == 0 then hungIron else hungBone, q(3.48, 0.42), q(3.5, 0.62), q(3.76, 0.76), 0.055)
		d:tubo(hungIron, { q(3.42, 0.37), q(3.2, 0.44), q(2.9, 0.44), q(2.62, 0.37) }, { 0.04, 0.032, 0.032, 0.045 }, { lados = 8 })
		claw(d, hungIron, q(2.56, 0.42), q(2.42, 0.54), q(2.2, 0.5), 0.055)
		d:tubo(hungIron, { q(3.84, 0.06), q(3.72, 0.13), q(3.6, 0.25), q(3.49, 0.5) }, { 0.018, 0.022, 0.026, 0.03 }, { lados = 6 })
	end
	d:argola(hungIron, at(3.02), 0.445, 0.022, 30)
	-- o rosto preso la dentro: chama com olhos e boca abertos, que sai nas skills
	local soul = { rgb(60, 240, 120), Neon, "Alma", nil, joint }
	d:tubo(soul, { p(2.66), p(2.8), p(2.98), p(3.16, 0.03, 0.02), p(3.38, -0.02) }, { 0.08, 0.2, 0.235, 0.15, 0.01 }, { lados = 14, passo = 4 })
	for k = 0, 2 do
		local a = k * TAU / 3 + 0.6
		d:tubo(soul, { p(2.78, math.sin(a) * 0.12, math.cos(a) * 0.12), p(3, math.sin(a) * 0.26, math.cos(a) * 0.26), p(3.26, math.sin(a) * 0.22, math.cos(a) * 0.22) }, { 0.08, 0.06, 0.005 }, { lados = 8 })
	end
	local pit = { rgb(8, 34, 22), nil, "Alma", nil, joint }
	for s = -1, 1, 2 do
		for e = -1, 1, 2 do
			d:bola(pit, at(3.06, 0.07 * e, 0.212 * s) * CFrame.Angles(0.35 * e, 0, 0), V(0.06, 0.075, 0.12), nil, 0.75)
		end
		d:bola(pit, p(2.88, 0, 0.212 * s), V(0.06, 0.09, 0.15), nil, 0.75)
	end
	d:tubo({ rgb(70, 255, 150), Neon, "Halo", 0.84, joint }, { p(2.62), p(2.8), p(3.2), p(3.4) }, { 0.3, 0.4, 0.4, 0.32 }, { lados = 6, passo = 2 })
	d.giro = CFrame.identity
	-- coluna de ossos no alto da haste, ferro torcido e ponteira de garra
	spine(d, 2.42, 6, 0.24)
	d:tubo(dark, { p(1.1), p(0.5), p(-1), p(-2.4) }, { 0.11, 0.105, 0.1, 0.095 }, { lados = 12, passo = 6 })
	for s = 0, 1 do
		local list = {}
		for i = 0, 30 do
			local a = i * 0.5 + s * PI
			list[i + 1] = p(-0.74 - i * 0.052, math.cos(a) * 0.1, math.sin(a) * 0.1)
		end
		d:tubo(if s == 0 then iron else core(green), list, if s == 0 then 0.026 else 0.016, { lados = 6, passo = 2 })
	end
	for _, f in { 1, 0.68, -0.7, -2.34 } do
		ring(d, iron, f, 0.124, 0.042)
	end
	wrap(d, { rgb(38, 54, 48), Fabric }, 0.66, -0.66, 0.124, 10)
	for i = 0, 2 do
		d.giro = spin(i * TAU / 3)
		claw(d, if i == 0 then bone else iron, p(-2.3, 0.08), p(-2.62, 0.26), p(-3.1, 0.04), 0.085)
	end
	d.giro = CFrame.identity
	d:pano({ rgb(40, 62, 54), Fabric }, 5, 12, function(u, v)
		local long = 0.8 + 0.3 * math.abs(math.sin(u * 7))
		return p(2.36 - v * long, 0.16 + 0.12 * math.sin(v * 2.4) + 0.03 * math.sin(v * 9 + u * 5), (u - 0.5) * 0.44 * (1 - 0.3 * v)), 1 - 0.45 * v
	end, 0.02)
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

Armas.NOMES = { "Espada", "Sentenca", "Geada", "Lanca", "Machado", "Cajado", "Astral", "Necromante", "Lanterna", "Adagas" }
-- As armas da colecao (docs/colecao.md) ficam uma por arquivo, em modulos filhos. RefazMalhas so as monta quando alguem as pega.
Armas.PESADAS = { "Minguante", "Atropos", "Trovoada", "MareAlta", "Fogareu" }
local T = { p = p, at = at, core = core, arco = arco, braid = braid, ring = ring, shaft = shaft, claw = claw, wrap = wrap, turned = turned, disc = disc, curl = curl, sideways = sideways, toward = toward, onBack = onBack, FLIP = FLIP, Malhas = Malhas }
for _, name in Armas.PESADAS do
	Armas[name] = require(script:WaitForChild(name))(T)
	table.insert(Armas.NOMES, name)
end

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
	if spec.pino then -- tesoura: as pecas da dobradica `pino` viram uma metade so, que as animacoes giram (pose "Metade")
		local half, joint = Instance.new("Part"), Instance.new("Motor6D")
		half.Name, half.Size, half.Transparency, half.Massless = "Metade", V(0.2, 0.2, 0.2), 1, true
		half.CanCollide, half.CanTouch, half.CanQuery, half.CastShadow = false, false, false, false
		half.CFrame, half.Parent = handle.CFrame * spec.pino, handle
		for _, piece in handle:GetChildren() do
			local motor = piece:FindFirstChildOfClass("Motor6D")
			if motor and motor.C0 == spec.pino then
				motor:Destroy()
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1, weld.Parent = half, piece, piece
			end
		end
		joint.Part0, joint.Part1, joint.C0, joint.Parent = handle, half, spec.pino, handle
	end
	for _, piece in handle:GetChildren() do -- o que pende de uma dobradica, menos a mandibula, balanca no cliente
		if piece:IsA("BasePart") and piece.Name ~= "Mandibula" and piece:FindFirstChildOfClass("Motor6D") then
			piece:SetAttribute("Pendulo", true)
		end
	end
	handle:SetAttribute("Brilho", spec.brilho)
	if spec.fio then
		handle:SetAttribute("FioA", spec.fio[1])
		handle:SetAttribute("FioB", spec.fio[2])
	end
	return triangles
end

return Armas
