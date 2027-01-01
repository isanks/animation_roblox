-- GUARDADO: primeira versao lisa das armas (janeiro de 2027). Para voltar a uma delas, copie o bloco para ModelosArmas.
-- Desenho liso das armas, feito com Malhas. GeradorR6 monta ReplicatedStorage.ArmasModelos com ele. Destino: ServerStorage
-- A arma aponta para -Z e a mao fica na origem. p(f, y, x): f = distancia da mao para a ponta, y = altura da lamina, x = espessura.
-- Nomes que o cliente conhece: "Nucleo" pulsa, "Halo" e a luz em volta dele, "Pedra" gira em volta do cabo, "Alma" sai nas skills,
-- "Mandibula" bate (ArmasVisual, EfeitosArmas).
-- Por arma: cor do cabo, bainha (lugar guardado, em relacao ao tronco), brilho (centro da luz) e fio (trecho da lamina que deixa rastro).

local ServerStorage = game:GetService("ServerStorage")
local Malhas = require(ServerStorage.Malhas:Clone())
local Esqueletos = require(ServerStorage.ModelosEsqueletos:Clone())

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

-- Cristal do Ceu: galho vivo de tres garras que segura um cristal, com lascas em orbita
Armas.Cajado = { bainha = onBack(-0.2) * FLIP, cor = rgb(92, 64, 54), brilho = p(3.35), desenho = function(d)
	local ice, bark = rgb(70, 190, 255), { rgb(112, 78, 62), Wood }
	for i = 0, 2 do
		d.giro = spin(i * TAU / 3 + PI / 2)
		-- as garras sobem torcidas
		d:tubo(bark, { p(1.7, 0.06, 0.03), p(2.15, 0.12, -0.05), p(2.5, 0.36, 0.06), p(2.95, 0.64, 0.02), p(3.5, 0.7, -0.08), p(4, 0.5, -0.06), p(4.42, 0.16, 0.02) }, { 0.09, 0.13, 0.12, 0.105, 0.085, 0.06, 0.006 }, { lados = 10 })
		claw(d, bark, p(3.05, 0.66), p(3.3, 0.86, 0.06), p(3.66, 0.98, 0.1), 0.06)
		d:bola({ rgb(96, 190, 130) }, at(3.4, 0.98, 0.1) * CFrame.Angles(0.5, 0.4, 0), V(0.06, 0.2, 0.34), nil, 0.75) -- folha
		d:tubo(core(ice), { p(2.2, 0.2, 0.09), p(2.7, 0.56, 0.1), p(3.3, 0.76, 0) }, { 0.004, 0.026, 0.004 }, { lados = 6 })
		local a = i * TAU / 3
		d.giro = CFrame.new(math.cos(a) * 1.15, math.sin(a) * 1.15, -3.35)
		d:tubo({ rgb(120, 215, 255), Neon, "Pedra", 0, nil, i }, { p(-0.34), p(-0.06), p(0.1), p(0.38) }, { 0.005, 0.1, 0.1, 0.005 }, { lados = 6, passo = 1 })
	end
	d.giro = CFrame.identity
	-- o cristal: luz por dentro, vidro por fora, lascas na base
	d:tubo({ rgb(150, 225, 255), Neon, "Nucleo" }, { p(2.72), p(3.1), p(3.45), p(4.1) }, { 0.005, 0.17, 0.17, 0.005 }, { lados = 6, passo = 1 })
	d:tubo({ ice, Glass, nil, 0.45 }, { p(2.56), p(3.05), p(3.5), p(4.5) }, { 0.01, 0.36, 0.34, 0.006 }, { lados = 6, passo = 1 })
	d:bola(halo(ice, 0.86), p(3.4), V(0.98, 0.98, 1.6), nil, 1.5)
	for i = 0, 4 do
		local a = i / 5 * TAU
		d:tubo({ ice, Glass, nil, 0.3 }, { p(2.55, math.sin(a) * 0.12, math.cos(a) * 0.12), p(2.75, math.sin(a) * 0.26, math.cos(a) * 0.26), p(3.06 + i % 2 * 0.14, math.sin(a) * 0.4, math.cos(a) * 0.4) }, { 0.07, 0.08, 0.005 }, { lados = 6, passo = 1 })
	end
	shaft(d, bark, 2.3, -2.4, 0.115, true)
	d:tubo(core(ice), (function()
		local list = {}
		for i = 0, 24 do -- fita de gelo que sobe enrolada
			list[i + 1] = p(0.8 + i * 0.065, math.cos(i * 0.62) * 0.135, math.sin(i * 0.62) * 0.135)
		end
		return list
	end)(), 0.022, { lados = 6, passo = 2 })
	for _, f in { 2.4, 0.7, -0.7, -2.2 } do
		ring(d, GOLD, f, 0.15, 0.05)
	end
	braid(d, { rgb(58, 76, 128) }, 0.62, -0.62, 0.128, 4, 0.03)
	d:tubo(GOLD, { p(-2.3), p(-2.55), p(-2.8), p(-3.15) }, { 0.11, 0.17, 0.11, 0.005 }, { lados = 12 })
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

-- Coroa: caveira coroada sobre uma coluna com costelas e um manto rasgado
Armas.Necromante = { bainha = onBack(-0.2) * FLIP, cor = rgb(44, 36, 46), brilho = p(3.15, -0.2), desenho = function(d)
	local cloth = { rgb(92, 46, 120), Fabric }
	Esqueletos.cranio(d, standing(3.1, 0), 0.86, BONE, 3, true, true)
	d:chama(halo(SOUL, 0.7), at(3.3) * CFrame.Angles(-PI / 2, 0, 0), 1.15, 0.6, 0.06) -- a alma escapa pela coroa
	-- coroa de pontas curvas; uma quebrou
	d:argola(OLD_GOLD, at(3.4), 0.45, 0.065, 28, 1.3)
	d:argola(OLD_GOLD, at(3.27), 0.48, 0.03, 28)
	for i = 0, 7 do
		local a = i * PI / 4 + PI / 8
		local high = if i == 1 then 0.18 elseif i % 2 == 0 then 0.72 else 0.46
		local c, s = math.cos(a), math.sin(a)
		d:tubo(OLD_GOLD, { p(3.38, s * 0.45, c * 0.45), p(3.5 + high * 0.3, s * 0.5, c * 0.5), p(3.44 + high, s * 0.44, c * 0.44) }, { 0.1, 0.06, if i == 1 then 0.04 else 0.005 }, { lados = 8 })
		d:bola(core(SOUL), p(3.41, s * 0.52, c * 0.52), 0.085, nil, 0.5)
	end
	spine(d, 2.5, 7, 0.24)
	for i = 0, 3 do -- costelas que abracam o cabo e sobem
		local f = 2.36 - i * 0.24
		for s = -1, 1, 2 do
			d:tubo(if i == 1 then WORN else BONE, { p(f, 0.1 * s), p(f - 0.08, 0.4 * s, -0.12), p(f + 0.06, 0.56 * s * (1 - i * 0.07), 0.02), p(f + 0.34, 0.44 * s * (1 - i * 0.07), 0.16), p(f + 0.42, 0.2 * s, 0.22) }, { 0.06, 0.07, 0.06, 0.045, 0.005 }, { lados = 8 })
		end
	end
	d:chama(core(SOUL), at(1.75, 0, 0.16) * CFrame.Angles(-PI / 2, 0, 0), 0.7, 0.2, 0.03)
	for s = -1, 1, 2 do -- manto rasgado
		d:pano(cloth, 12, 10, function(u, v)
			local a = (u - 0.5) * 2.5
			local long = 1.5 + 0.5 * math.abs(math.sin(u * 9 + s)) + 0.3 * math.abs(math.sin(u * 21))
			local r = 0.2 + 0.26 * math.sin(math.min(1, v * 1.5) * PI / 2) + 0.05 * math.sin(u * 20) * v
			return p(2.56 - v * long, math.sin(a) * r, math.cos(a) * r * s), 0.95 - 0.5 * v
		end, 0.025)
	end
	shaft(d, { rgb(58, 46, 58), Wood }, 1, -2.4, 0.115, true)
	braid(d, { rgb(120, 62, 150) }, 0.6, -0.62, 0.128, 4, 0.028)
	for _, f in { 0.68, -0.7, -2.1 } do
		ring(d, OLD_GOLD, f, 0.145, 0.05)
	end
	d:tubo(BONE, { p(-2.2), p(-2.45), p(-2.7), p(-3.15) }, { 0.1, 0.16, 0.1, 0.005 }, { lados = 10 })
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

-- Presas: laminas negras curvas como dentes, fio claro e um veio de sangue
Armas.Adagas = { duas = true, bainha = crossed(1), bainhaE = crossed(-1), cor = rgb(44, 30, 42), brilho = p(0.52), fio = { p(0.9), p(2.8, 0.55) }, desenho = function(d)
	local black, blood, dark = { rgb(66, 58, 80), Metal }, rgb(255, 36, 60), { rgb(136, 130, 152), Metal }
	d:lamina(STEEL, 0.11, { { 0.45, 0.12, -0.12 }, { 0.75, 0.24, -0.26 }, { 1.25, 0.27, -0.33 }, { 1.8, 0.28, -0.24 }, { 2.3, 0.4, 0 }, { 2.7, 0.58, 0.34 }, { 3, 0.86, 0.84 } }, { perfil = 0.8, fatias = 10, passo = 5, tom = polished })
	d:lamina(black, 0.19, { { 0.45, 0.12, -0.08 }, { 0.8, 0.26, -0.14 }, { 1.3, 0.28, -0.16 }, { 1.8, 0.31, -0.06 }, { 2.3, 0.43, 0.18 }, { 2.75, 0.64, 0.54 } }, { perfil = 0.55, fatias = 8 })
	d:tubo(core(blood), { p(0.6, 0.04), p(1.1, 0.06), p(1.6, 0.08), p(2.05, 0.18), p(2.5, 0.42) }, { 0.02, 0.045, 0.045, 0.035, 0.004 }, { lados = 8, chato = 2.2, cima = FLAT })
	for i = 0, 2 do -- espinhos curvados para tras, no dorso
		claw(d, black, p(1.24 + i * 0.36, 0.16 + i * 0.03), p(1.15 + i * 0.36, 0.36 + i * 0.03), p(0.94 + i * 0.36, 0.52 + i * 0.04), 0.085, 0.6)
	end
	-- guarda em garras
	d:bola(dark, p(0.46), V(0.3, 0.36, 0.28), nil, 1)
	claw(d, dark, p(0.46, 0.12), p(0.5, 0.42), p(0.92, 0.6), 0.09)
	claw(d, dark, p(0.46, -0.12), p(0.5, -0.44), p(0.96, -0.66), 0.09)
	for side = -1, 1, 2 do
		d:bola(core(blood), p(0.5, 0, 0.13 * side), V(0.12, 0.2, 0.26), nil, 0.75)
	end
	d:bola(halo(blood, 0.84), p(0.52), V(0.44, 0.44, 0.5), nil, 1)
	shaft(d, { rgb(48, 34, 46) }, 0.4, -0.46, 0.105)
	braid(d, { rgb(150, 34, 56) }, 0.32, -0.42, 0.112, 3, 0.026)
	d:argola(dark, at(-0.7) * CFrame.Angles(0, PI / 2, 0), 0.22, 0.055, 22)
	claw(d, dark, p(-0.84, 0.14), p(-0.98, 0.18), p(-1.14, 0.1), 0.045)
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
