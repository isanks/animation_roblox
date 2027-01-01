-- Mais inimigos do castelo: o Feiticeiro Oco, um manto vazio que flutua com o cajado-lanterna, e a Gargula, pedra de asas
-- abertas que dorme de estatua. Entram em ModelosInimigos (M); H traz as ferramentas de la. Destino: ServerStorage
-- Medidas no espaco de cada membro: -Z e a frente. "Pano", "Asa" e "Cauda" ficam em dobradicas: InimigosVisual as move.

local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())
local Neon, Metal, Fabric = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, noise = math.sin, math.cos, math.noise

local EYE, VOID = { rgb(255, 48, 60), Neon, "Nucleo" }, { rgb(8, 6, 11) }
local IRON, EDGE, GOLD = { rgb(56, 52, 64), Metal }, { rgb(150, 150, 164), Metal }, { rgb(206, 158, 72), Metal }
local BONE = { rgb(214, 200, 172) }

local function dark(color, tone)
	return Color3.new(color.R * tone, color.G * tone, color.B * tone)
end
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Saia: aneis { y, meia largura, meia profundidade, z } ligados por uma curva, com pregas que crescem para baixo e a barra rasgada.
-- o: pregas (fundura), quantas, rasgo, semente, de e ate (voltas; a emenda fica atras)
local function saia(d, ink, rings, o)
	local lists = {}
	for k = 1, 4 do
		local list = {}
		for i, r in rings do
			list[i] = r[k] or 0
		end
		lists[k] = Malhas.spline(list, 6)
	end
	local last = #lists[1] - 1
	local function at(k, v)
		local x = v * last
		local i = math.min(last - 1, math.floor(x))
		return lists[k][i + 1] + (lists[k][i + 2] - lists[k][i + 1]) * (x - i)
	end
	local seed, many, deep = o.semente or 0, o.quantas or 11, o.pregas or 0.1
	local from, to = o.de or 0, o.ate or 1
	d:pano(ink, o.lados or 36, o.passos or 7, function(u, v)
		local a = PI / 2 + TAU * (from + (to - from) * u)
		local wave = sin(a * many + seed + 1.3 * sin(a * 3 + seed))
		local k = 1 + deep * v ^ 1.3 * wave
		local rag = (noise(cos(a) * 2.6 + seed, sin(a) * 2.6, seed) * 1.3 + 0.35 * sin(a * many * 2 + seed)) * (o.rasgo or 0) * v ^ 4
		return V(cos(a) * at(2, v) * k, at(1, v) + rag, at(4, v) + sin(a) * at(3, v) * k), 0.66 + 0.34 * wave * v + 0.1 * (1 - v)
	end, o.grosso or 0.035)
end

-- capuz aberto na frente; a ponta cai para tras
local function capuz(d, ink, trim, o)
	local k = o.tamanho or 1
	local rows = { { -0.74, 0.02, 0.66, 0.78 }, { -0.45, 0.06, 0.76, 0.86 }, { 0, 0.05, 0.82, 0.88 }, { 0.42, 0, 0.72, 0.8 }, { 0.8, 0.1, 0.44, 0.52 }, { 1.12, 0.1, 0.16, 0.2 }, { 1.34, -0.06, 0.01, 0.01 } } -- z, y, largura, altura
	local lists = {}
	for c = 1, 4 do
		local list = {}
		for i, r in rows do
			list[i] = r[c]
		end
		lists[c] = Malhas.spline(list, 3)
	end
	local last = #lists[1] - 1
	local function at(u, j)
		local a = (u * 2 - 1) * math.rad(o.abre or 138)
		local peak = 1 + 0.2 * math.max(0, cos(a)) ^ 5 * (1 - j / last)
		local fold = 1 + 0.035 * sin(a * 7 + j * 0.5) * (j / last)
		local low = math.max(0, -cos(a)) -- embaixo abre sobre os ombros
		return V(sin(a) * lists[3][j + 1] * fold * (1 + 0.28 * low), lists[2][j + 1] + cos(a) * lists[4][j + 1] * peak * fold, lists[1][j + 1]) * k
	end
	d:pano(ink, 26, last, function(u, v)
		return at(u, math.floor(v * last + 0.5)), 0.72 + 0.28 * cos((u * 2 - 1) * 2.4) * (1 - 0.4 * v)
	end, 0.05)
	local rim = {}
	for i = 0, 12 do
		rim[i + 1] = at(i / 12, 0)
	end
	d:tubo(trim, rim, 0.05, { lados = 7, passo = 2 })
end

-- garra: dedos em gancho a partir de `at`. s = lado do membro
local function garra(d, ink, tip, at, s, size, many)
	for i = 1, many do
		local f = (i - (many + 1) / 2) / math.max(1, many - 1)
		local from = at + V(0.1 * s, 0, f * 0.62) * size
		local knuckle = from + V(0.1 * s, -0.3, f * 0.2) * size
		d:tubo(ink, { at + V(0, 0.1, f * 0.4) * size, from, knuckle }, { 0.13 * size, 0.12 * size, 0.09 * size }, { lados = 7, passo = 2 })
		d:prisma(tip, { knuckle + V(0, 0.05, 0) * size, knuckle + V(-0.02 * s, -0.26, f * 0.08) * size, knuckle + V(-0.2 * s, -0.56, f * 0.1) * size }, { 0.1 * size, 0.07 * size, 0.003 }, 5)
	end
	d:tubo(ink, { at + V(0, 0.1, -0.2) * size, at + V(-0.22 * s, -0.08, -0.36) * size }, { 0.12 * size, 0.09 * size }, { lados = 7, passo = 2 })
	d:prisma(tip, { at + V(-0.2 * s, -0.04, -0.34) * size, at + V(-0.3 * s, -0.22, -0.42) * size, at + V(-0.3 * s, -0.44, -0.46) * size }, { 0.09 * size, 0.06 * size, 0.003 }, 5)
end

return function(M, H)
	local casco, filete, corpo = H.casco, H.filete, H.corpo
	H.saia, H.capuz, H.garra = saia, capuz, garra

	---------------------------------------------------------------- Feiticeiro Oco

	M.LISTA.Feiticeiro = { corpo = rgb(20, 15, 24), escala = 1.1, forro = {} }
	function M.Feiticeiro()
		local c = corpo()
		local head, torso = c.Head, c.Torso
		local NIGHT, WINE = { rgb(58, 42, 70), Fabric }, { rgb(132, 24, 40), Fabric }
		-- o pano escurece para a barra, onde pega um resto de brasa
		local function cloth(at, tone, ink)
			local low = smooth((-at.Y - 1.2) / 1.9)
			return dark(ink:Lerp(rgb(126, 30, 38), 0.5 * low * low), (0.4 + 0.6 * tone) * (1 - 0.25 * low))
		end
		torso.cor = cloth
		-- dentro do capuz so ha escuro, dois olhos e a brasa que escapa
		head:bola(VOID, V(0, 0.02, 0.06), V(1.34, 1.56, 1.06), nil, 1)
		for s = -1, 1, 2 do
			head:tubo(EYE, { V(0.1 * s, 0.02, -0.55), V(0.24 * s, 0.07, -0.53), V(0.4 * s, 0.18, -0.44) }, { 0.015, 0.07, 0.008 }, { lados = 7 })
		end
		capuz(head, NIGHT, GOLD, { tamanho = 1.06 })
		for i = 0, 2 do -- testeira com pingentes
			local x = (i - 1) * 0.3
			local at = V(x, 0.78 - 0.12 * math.abs(i - 1), -0.84)
			head:prisma(GOLD, { at, at + V(0, -0.12, -0.02), at + V(0, -0.3, 0.02) }, { 0.03, 0.075, 0.003 }, 4)
		end
		head:prisma(EYE, { V(0, 0.94, -0.84), V(0, 0.84, -0.9), V(0, 0.74, -0.86) }, { 0.01, 0.09, 0.01 }, 4)

		-- tunica, murca em bicos e a saia que se arrasta
		casco(torso, NIGHT, { { -0.7, 0.94, 0.56 }, { -0.1, 0.96, 0.58 }, { 0.6, 1.04, 0.62 }, { 1.06, 0.66, 0.5 } }, { tom = function(t)
			return 0.55 + 0.45 * t
		end })
		saia(torso, NIGHT, { { -0.5, 0.98, 0.6 }, { -1.3, 1.16, 0.8 }, { -2.3, 1.42, 1.12, 0.1 }, { -3.15, 1.78, 1.5, 0.26 } }, { pregas = 0.13, quantas = 12, rasgo = 0.62, semente = 2 })
		saia(torso, WINE, { { -0.5, 1, 0.62 }, { -1.2, 1.24, 0.9, 0.06 }, { -2.2, 1.62, 1.3, 0.24 } }, { pregas = 0.1, quantas = 9, rasgo = 0.8, semente = 7, de = -0.36, ate = 0.36, lados = 26 })
		local points = 11
		for layer = 0, 1 do -- murca: duas voltas de bicos
			local ink = if layer == 0 then WINE else NIGHT
			torso:pano(ink, points * 4, 4, function(u, v)
				local a = PI / 2 + TAU * u
				local tip = math.abs((u * points + layer * 0.5) % 1 - 0.5) * 2 -- 1 no vao, 0 na ponta do bico
				local long = (0.72 - 0.16 * layer) * (1 - 0.42 * tip)
				local out = 0.5 + 0.98 * (v * (1 - 0.26 * tip)) ^ 0.75
				return V(cos(a) * out * 1.06, 1.18 - 0.06 * layer - long * v ^ 1.5, sin(a) * out * 0.78), 0.62 + 0.38 * (1 - tip)
			end, 0.05)
		end
		for i = 0, points - 1 do -- contas de ouro na ponta dos bicos
			local a = PI / 2 + TAU * (i + 0.5) / points
			torso:bola(GOLD, V(cos(a) * 1.57, 0.46, sin(a) * 1.155), 0.13, nil, 0.7)
		end
		-- cinto com a caveira e correntes
		casco(torso, { rgb(44, 30, 30) }, { { -0.68, 1, 0.62 }, { -0.5, 1.05, 0.66 }, { -0.32, 1, 0.62 } }, { passo = 2 })
		filete(torso, GOLD, -0.34, 1, 0.62, 0.035)
		filete(torso, GOLD, -0.66, 1, 0.62, 0.035)
		Malhas.cranio(torso, CFrame.new(0, -0.5, -0.78) * CFrame.Angles(0.12, 0, 0), 0.44, BONE, { alma = EYE, detalhe = 0.8 })
		for s = -1, 1, 2 do
			for i = 0, 5 do
				local u = i / 5
				torso:argola(EDGE, CFrame.new((0.24 + 0.66 * u) * s, -0.66 - 0.3 * sin(PI * u), -0.76 + 0.3 * u * u) * CFrame.Angles(0, if i % 2 == 0 then 0.2 else 1.35, 0.6 * (0.5 - u) * s), 0.085, 0.022, 9)
			end
		end
		-- estola da frente e a cauda de tras, soltas em dobradicas
		local function strip(x0, x1, top, base, z, out, ink, trim, seed)
			local hinge = CFrame.new((x0 + x1) / 2, top, z)
			local sheet, border = { ink[1], ink[2], "Pano", 0, hinge }, { trim[1], trim[2], "Pano", 0, hinge }
			local function at(u, v)
				local tip = (1 - math.abs(u * 2 - 1)) * 0.5 * v -- termina em bico
				return V(x0 + (x1 - x0) * u * 1, top + (base - top) * v - tip, z + out * v ^ 1.2 + 0.05 * sin(u * 9 + v * 5 + seed) * v)
			end
			torso:pano(sheet, 8, 10, function(u, v)
				return at(u, v), 0.75 + 0.25 * cos(u * 9 + seed)
			end, 0.04)
			for side = 0, 1 do
				local line = {}
				for i = 0, 6 do
					line[i + 1] = at(side, i / 6)
				end
				torso:tubo(border, line, 0.035, { lados = 5, passo = 2 })
			end
			torso:tubo(border, { at(0, 1), at(0.5, 1), at(1, 1) }, 0.035, { lados = 5, passo = 2 })
		end
		strip(-0.36, 0.36, -0.62, -2.5, -0.72, -0.42, WINE, GOLD, 1)
		strip(-0.8, 0.8, 0.7, -2.7, 0.74, 0.95, WINE, GOLD, 4)
		local rune = { EYE[1], Neon, "Pano", 0, CFrame.new(0, -0.62, -0.72) } -- os sinais da estola
		for i = 0, 2 do
			local y = -1.05 - i * 0.48
			local z = -0.8 - 0.42 * ((-0.62 - y) / 1.88) ^ 1.2
			torso:tubo(rune, { V(-0.13, y, z), V(0, y + 0.15, z), V(0.13, y, z), V(0, y - 0.15, z), V(-0.13, y, z) }, 0.02, { lados = 4, passo = 1 })
		end

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			arm.cor = function(at, tone, ink)
				return dark(ink, (0.42 + 0.58 * tone) * (0.8 + 0.2 * smooth((at.Y + 1) / 1.4)))
			end
			-- manga larga, mais comprida por baixo
			arm:pano(NIGHT, 26, 7, function(u, v)
				local a = PI / 2 + TAU * u
				local wide = 0.5 + 0.44 * v ^ 1.6
				local hang = math.max(0, sin(a)) * v ^ 2 -- a boca pende para tras
				local wave = sin(a * 7 + s)
				return V(cos(a) * wide * (1 + 0.05 * v * wave), 0.86 - 1.42 * v - 0.5 * hang + 0.06 * wave * v ^ 3, sin(a) * wide * (1 + 0.05 * v * wave) + 0.32 * hang), 0.7 + 0.3 * wave * v
			end, 0.05)
			arm:bola(NIGHT, V(-0.04 * s, 0.7, 0), V(1.06, 0.7, 1.06), nil, 1)
			casco(arm, IRON, { { -0.9, 0.24, 0.24 }, { -0.6, 0.3, 0.3 }, { -0.2, 0.34, 0.34 } }, { quina = 2.2 })
			for i = 0, 2 do
				filete(arm, GOLD, -0.78 + i * 0.16, 0.27 + i * 0.02, 0.27 + i * 0.02, 0.03)
			end
			garra(arm, IRON, EDGE, V(0, -0.94, 0), s, if s < 0 then 0.82 else 0.6, 4)
			-- dois cornos curtos que saem do pano, no ombro
			for i = -1, 1, 2 do
				arm:tubo(IRON, { V(0.2 * s, 0.82, 0.2 * i), V(0.52 * s, 1.16, 0.3 * i), V(0.6 * s, 1.56, 0.5 * i) }, { 0.15, 0.1, 0.005 }, { lados = 8 })
			end
		end

		-- cajado: haste torcida, arco de chifres e a brasa presa na gaiola
		local d = c.Espada
		local ROOT = { rgb(64, 42, 40) }
		local center = V(0, 0, -3.15)
		for k = 0, 1 do
			local line = {}
			for i = 0, 16 do
				local f = i / 16
				local a = f * 9 + k * PI
				line[i + 1] = V(cos(a) * 0.07, sin(a) * 0.07, 2.1 - 4.5 * f)
			end
			d:tubo(ROOT, line, 0.085, { lados = 7, passo = 2 })
		end
		d:prisma(IRON, { V(0, 0, 2), V(0, 0, 2.3), V(0, 0, 2.8) }, { 0.15, 0.13, 0.003 }, 6)
		for _, z in { 1.9, 0.62, -0.62, -2.1 } do
			d:argola(GOLD, CFrame.new(0, 0, z), 0.16, 0.05, 14)
		end
		for s = -1, 1, 2 do
			local arc = {}
			for i = 0, 6 do -- chifres que quase se fecham em volta da brasa
				local a = math.rad(8 + 156 * i / 6)
				arc[i + 1] = center + V(0, sin(a) * 0.8 * s, cos(a) * 0.95)
			end
			d:tubo(IRON, arc, { 0.17, 0.16, 0.14, 0.12, 0.1, 0.07, 0.004 }, { lados = 9 })
			for i = 2, 5 do
				local out = (arc[i] - center).Unit
				d:prisma(EDGE, { arc[i], arc[i] + out * 0.2, arc[i] + out * 0.42 + V(0, 0, -0.1) }, { 0.08, 0.05, 0.003 }, 4)
			end
			d:tubo(GOLD, { center + V(0, 0.1 * s, 0.62), center + V(0, 0.4 * s, 0.1), center + V(0, 0.08 * s, -0.46) }, 0.03, { lados = 5 }) -- gaiola
			d:tubo(GOLD, { center + V(0.1 * s, 0, 0.62), center + V(0.4 * s, 0, 0.1), center + V(0.08 * s, 0, -0.46) }, 0.03, { lados = 5 })
		end
		d:bola(EYE, center, V(0.5, 0.5, 0.6), function(dir)
			return 1 + 0.12 * noise(dir.X * 3, dir.Y * 3, dir.Z * 3)
		end, 1)
		d:chama(EYE, CFrame.new(center + V(0, 0, -0.1)) * CFrame.Angles(-PI / 2, 0, 0), 0.85, 0.34, 0.1)
		for i = 1, 3 do -- lascas de brasa que giram em volta
			local a = i / 3 * TAU
			local at = center + V(cos(a) * 0.66, sin(a) * 0.3, sin(a) * 0.5 - 0.3)
			d:prisma(EYE, { at + V(0, 0, 0.14), at, at - V(0, 0, 0.2) }, { 0.003, 0.055, 0.003 }, 4)
		end
		return c
	end

	---------------------------------------------------------------- Gargula

	M.LISTA.Gargula = { corpo = rgb(70, 66, 78), escala = 1.3, forro = {} }
	function M.Gargula()
		local c = corpo()
		local Slate = Enum.Material.Slate
		local STONE, DEEP, HORN, CLAW = { rgb(122, 116, 130), Slate }, { rgb(80, 74, 90), Slate }, { rgb(60, 52, 60) }, { rgb(34, 30, 38) }
		local HIDE = { rgb(92, 50, 62) }
		-- pedra gasta: manchas, e mais clara no alto, onde a poeira assenta
		for _, d in c do
			d.cor = function(at, tone, ink)
				local spot = noise(at.X * 2.3, at.Y * 2.3, at.Z * 2.3 + 4) * 0.42 + noise(at.X * 7, at.Y * 7, at.Z * 7) * 0.22
				return dark(ink:Lerp(rgb(186, 180, 188), smooth((at.Y - 0.3) / 1.6) * 0.2), (0.48 + 0.52 * tone) * (1 + spot))
			end
		end
		local head, torso = c.Head, c.Torso
		local function rough(k, seed)
			return function(dir)
				return 1 + k * noise(dir.X * 2.4 + seed, dir.Y * 2.4, dir.Z * 2.4)
			end
		end
		-- cabeca: cranio baixo, focinho curto, mandibula de presas
		head:bola(STONE, V(0, 0.08, 0), V(1.14, 1, 1.24), rough(0.12, 1), 1.4)
		head:bola(STONE, V(0, -0.1, -0.6), V(0.74, 0.44, 0.84), function(dir)
			return (1 + 0.1 * noise(dir.X * 2.4 + 3, dir.Y * 2.4, dir.Z * 2.4)) * (1 - 0.24 * smooth(-dir.Z)) -- o focinho afina
		end, 1.2)
		for i = 0, 2 do -- rugas do rosnado
			head:tubo(DEEP, { V(-0.24 + 0.03 * i, 0.03 - i * 0.02, -0.62 - i * 0.13), V(0, 0.13 - i * 0.03, -0.7 - i * 0.13), V(0.24 - 0.03 * i, 0.03 - i * 0.02, -0.62 - i * 0.13) }, { 0.02, 0.05, 0.02 }, { lados = 5 })
		end
		head:bola(VOID, V(0, -0.34, -0.55), V(0.62, 0.3, 0.72), nil, 1)
		head:bola(EYE, V(0, -0.36, -0.42), V(0.34, 0.16, 0.5), nil, 0.8) -- a brasa no fundo da goela
		head:bola(DEEP, V(0, -0.56, -0.46), V(0.76, 0.26, 0.9), rough(0.1, 6), 1.2)
		head:tubo(DEEP, { V(0, -0.58, -0.84), V(0, -0.74, -0.96), V(0, -0.98, -0.94) }, { 0.13, 0.09, 0.004 }, { lados = 7 })
		for s = -1, 1, 2 do
			head:tubo(DEEP, { V(0, 0.26, -0.66), V(0.28 * s, 0.34, -0.62), V(0.54 * s, 0.52, -0.38), V(0.62 * s, 0.64, -0.08) }, { 0.08, 0.12, 0.11, 0.04 }, { lados = 9 }) -- cenho
			head:tubo(EYE, { V(0.12 * s, 0.1, -0.64), V(0.28 * s, 0.16, -0.65), V(0.46 * s, 0.32, -0.5) }, { 0.015, 0.085, 0.01 }, { lados = 7 })
			head:tubo(VOID, { V(0.07 * s, -0.02, -0.93), V(0.16 * s, 0, -0.86) }, { 0.035, 0.015 }, { lados = 5, passo = 1 })
			head:bola(DEEP, V(0.46 * s, -0.24, -0.3), V(0.34, 0.5, 0.6), rough(0.1, 8), 1) -- queixo de quem morde
			for i, fang in { { 0.24, -0.2, -0.86, 0.34 }, { 0.3, -0.22, -0.62, 0.2 }, { 0.12, -0.22, -0.95, 0.16 } } do
				head:prisma(BONE, { V(fang[1] * s, fang[2], fang[3]), V(fang[1] * s * 1.05, fang[2] - fang[4], fang[3] - 0.02) }, { 0.07 - i * 0.008, 0.003 }, 5)
			end
			head:prisma(BONE, { V(0.3 * s, -0.48, -0.76), V(0.36 * s, -0.26, -0.84), V(0.34 * s, -0.06, -0.86) }, { 0.08, 0.06, 0.003 }, 5) -- presa de baixo
			-- chifres com aneis
			local horn = { V(0.32 * s, 0.42, -0.14), V(0.72 * s, 0.74, -0.06), V(1.06 * s, 1.08, 0.32), V(1.04 * s, 1.52, 0.72), V(0.78 * s, 1.84, 0.86) }
			head:tubo(HORN, horn, { 0.24, 0.21, 0.16, 0.09, 0.005 }, { lados = 10, tom = function(t)
				return 0.66 + 0.34 * (0.5 + 0.5 * sin(t * 60))
			end })
			head:tubo(HORN, { V(0.44 * s, 0.22, 0.14), V(0.8 * s, 0.24, 0.3), V(1 * s, 0.46, 0.46) }, { 0.13, 0.09, 0.005 }, { lados = 8 })
			head:tubo(STONE, { V(0.5 * s, 0.04, 0.06), V(0.9 * s, 0.1, 0.2), V(1.22 * s, 0.02, 0.5) }, { 0.2, 0.17, 0.005 }, { lados = 8, chato = 0.3 }) -- orelha
		end

		-- tronco: peito largo, cintura fina, costelas marcadas
		casco(torso, STONE, { { -1.02, 0.62, 0.46 }, { -0.6, 0.66, 0.46 }, { 0, 0.92, 0.6, 0, -0.02 }, { 0.5, 1.16, 0.72, 0, 0 }, { 0.9, 1.08, 0.66, 0, 0.06 }, { 1.2, 0.5, 0.44, 0, -0.02 } }, { quina = 2.5, lados = 24, tom = function(t, a)
			return 0.66 + 0.34 * t
		end })
		for s = -1, 1, 2 do
			torso:bola(STONE, CFrame.new(0.46 * s, 0.5, -0.52) * CFrame.Angles(0.25, 0.2 * s, -0.12 * s), V(0.94, 0.74, 0.44), rough(0.08, 11 + s), 1.2)
			for i = 0, 2 do
				torso:bola(STONE, V(0.24 * s, 0.02 - i * 0.28, -0.56 + i * 0.05), V(0.4, 0.27, 0.22), nil, 0.9)
				torso:tubo(DEEP, { V(0.5 * s, 0.14 - i * 0.24, -0.5), V(0.84 * s, 0.2 - i * 0.24, -0.26), V(0.9 * s, 0.3 - i * 0.24, 0.12) }, { 0.03, 0.065, 0.02 }, { lados = 6 })
			end
			torso:bola(STONE, V(0.55 * s, 1.02, 0.08), V(0.9, 0.5, 0.8), rough(0.1, 14), 1.1)
		end
		for _, crack in { { V(0.04, 0.84, -0.66), V(-0.08, 0.56, -0.78), V(0.1, 0.3, -0.74), V(-0.02, 0.02, -0.7), V(0.08, -0.3, -0.62) }, { V(-0.07, 0.56, -0.78), V(-0.36, 0.66, -0.78), V(-0.62, 0.52, -0.68) }, { V(0.1, 0.3, -0.76), V(0.42, 0.24, -0.72), V(0.66, 0.42, -0.66) } } do
			local radii = table.create(#crack, 0.045)
			radii[#crack], radii[1] = 0.004, if #crack == 5 then 0.005 else 0.04
			torso:tubo(EYE, crack, radii, { lados = 5, passo = 2 })
		end
		for i = 0, 5 do -- espinhos na coluna
			local at = V(0, 1.1 - i * 0.36, 0.6 - 0.05 * i)
			torso:prisma(HORN, { at, at + V(0, 0.1, 0.24), at + V(0, 0.34 - i * 0.02, 0.56 - i * 0.05) }, { 0.15, 0.11, 0.003 }, 5)
		end
		for i = 0, 9 do -- argola de ferro com a corrente partida
			if i == 0 then
				casco(torso, IRON, { { 1, 0.66, 0.58, 0, -0.02 }, { 1.12, 0.7, 0.62, 0, -0.02 }, { 1.24, 0.64, 0.56, 0, -0.02 } }, { quina = 2.2, passo = 2 })
			elseif i < 6 then
				torso:argola(EDGE, CFrame.new(0.1 + 0.02 * i, 1.02 - i * 0.16, -0.7 - 0.1 * sin(i * 0.7)) * CFrame.Angles(0, if i % 2 == 0 then 0.1 else 1.5, 0.1), 0.1, 0.03, 9)
			end
		end
		-- tanga de couro rasgada
		for side = -1, 1, 2 do
			torso:pano({ HIDE[1], Fabric, "Pano", 0, CFrame.new(0, -0.8, 0.46 * side) }, 9, 7, function(u, v)
				local wide = 0.5 - 0.14 * v
				return V((u * 2 - 1) * wide, -0.8 - (1.05 + 0.34 * noise(u * 6, side)) * v, (0.47 + 0.18 * v) * side + 0.05 * sin(u * 12) * v), 0.7 + 0.3 * cos(u * 12)
			end, 0.05)
		end
		casco(torso, IRON, { { -0.94, 0.68, 0.52 }, { -0.82, 0.72, 0.56 }, { -0.7, 0.68, 0.52 } }, { passo = 2, quina = 2.6 })

		-- asas: braco, dedos e membrana, tudo numa dobradica nas costas
		for s = -1, 1, 2 do
			local root = V(0.34 * s, 0.72, 0.56)
			local hinge = CFrame.new(root)
			local bone, skin = { DEEP[1], DEEP[2], "Asa", 0, hinge }, { rgb(112, 52, 66), nil, "Asa", 0, hinge }
			local function q(x, y, z)
				return root + V(x * s, y, z)
			end
			local wrist = q(2.25, 1.85, 0.75)
			local limb = Malhas.spline({ root, q(1.15, 0.7, 0.85), wrist }, 8)
			local function along(list, t)
				local x = math.clamp(t, 0, 1) * (#list - 1)
				local i = math.min(#list - 2, math.floor(x))
				return list[i + 1]:Lerp(list[i + 2], x - i)
			end
			local tips = { q(4.3, 1.5, 1.35), q(3.95, -0.1, 1.45), q(2.95, -1.45, 1.3), q(1.55, -1.95, 1.05) }
			torso:tubo(bone, { root, q(1.15, 0.7, 0.85), wrist }, { 0.2, 0.16, 0.15 }, { lados = 9, passo = 4 })
			torso:bola(bone, wrist, 0.42, nil, 0.9)
			torso:prisma(bone, { wrist, wrist + V(0.1 * s, 0.42, -0.06), wrist + V(0.02 * s, 0.86, -0.24) }, { 0.14, 0.1, 0.003 }, 5) -- esporao
			for i, tip in tips do
				local from = if i == 4 then along(limb, 0.55) else wrist
				local mid = from:Lerp(tip, 0.5) + V(0.22 * s, 0.2, 0.1)
				torso:tubo(bone, { from, mid, tip, tip + (tip - mid).Unit * 0.24 }, { 0.11, 0.08, 0.04, 0.003 }, { lados = 7 })
			end
			local function panel(from, a, b, sides)
				torso:pano(skin, sides, 8, function(u, v)
					local hang = v * (1 - 0.2 * sin(PI * u)) -- a borda faz um arco entre os dedos
					local at = from(u):Lerp(a:Lerp(b, u), hang)
					local swell = sin(PI * u) * sin(PI * math.min(1, v * 0.8 + 0.1))
					return at + V(0.1 * s * v * (1 - u), 0.12 * sin(PI * v) * (1 - sin(PI * u)), 0.24 * swell), 0.62 + 0.38 * (1 - swell) - 0.15 * v
				end, 0.04)
			end
			local function still()
				return wrist
			end
			panel(still, tips[1], tips[2], 7)
			panel(still, tips[2], tips[3], 7)
			panel(function(u)
				return along(limb, 1 - 0.45 * u)
			end, tips[3], tips[4], 8)
			panel(function(u)
				return along(limb, 0.55 - 0.55 * u)
			end, tips[4], q(0.12, -1.3, 0.1), 8)
		end
		-- cauda com a ponta em lanca
		local tail = { DEEP[1], DEEP[2], "Cauda", 0, CFrame.new(0, -0.86, 0.4) }
		torso:tubo(tail, { V(0, -0.8, 0.3), V(0, -1.28, 1), V(0.1, -1.85, 1.75), V(0.36, -1.9, 2.55), V(0.62, -1.45, 3.1) }, { 0.3, 0.24, 0.17, 0.11, 0.06 }, { lados = 9, passo = 4, tom = function(t)
			return 0.7 + 0.3 * (0.5 + 0.5 * sin(t * 50))
		end })
		torso:prisma({ CLAW[1], nil, "Cauda", 0, tail[5] }, { V(0.6, -1.5, 3.04), V(0.72, -1.24, 3.3), V(0.86, -0.72, 3.66) }, { 0.07, 0.24, 0.003 }, 4)

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			arm:bola(STONE, V(0.12 * s, 0.56, 0), V(1.26, 1.06, 1.16), rough(0.12, 20 + s), 1.3)
			casco(arm, STONE, { { -0.3, 0.36, 0.38, 0.04 * s }, { 0.06, 0.45, 0.47, 0.06 * s }, { 0.5, 0.5, 0.5, 0.08 * s } }, { quina = 2.3 })
			casco(arm, DEEP, { { -1.06, 0.34, 0.34, 0.02 * s }, { -0.72, 0.48, 0.5, 0.06 * s }, { -0.36, 0.5, 0.52, 0.06 * s }, { -0.14, 0.36, 0.38, 0.04 * s } }, { quina = 2.3 })
			arm:prisma(HORN, { V(0.3 * s, -0.24, 0.26), V(0.44 * s, -0.08, 0.56), V(0.46 * s, 0.24, 0.9) }, { 0.15, 0.1, 0.003 }, 5) -- espora do cotovelo
			for i = 0, 2 do
				arm:prisma(HORN, { V(0.52 * s, 0.9 - i * 0.24, -0.16 + i * 0.2), V(0.78 * s, 1.06 - i * 0.22, -0.16 + i * 0.24), V(0.92 * s, 1.36 - i * 0.26, -0.1 + i * 0.3) }, { 0.13, 0.09, 0.003 }, 5)
			end
			casco(arm, IRON, { { -0.94, 0.42, 0.42, 0.03 * s }, { -0.84, 0.46, 0.46, 0.03 * s }, { -0.74, 0.45, 0.46, 0.04 * s } }, { passo = 2, quina = 2.3 })
			arm:tubo(EYE, { V(0.4 * s, 0.9, -0.42), V(0.56 * s, 0.62, -0.46), V(0.44 * s, 0.34, -0.5), V(0.5 * s, 0.1, -0.42) }, { 0.004, 0.04, 0.035, 0.004 }, { lados = 5, passo = 2 })
			garra(arm, DEEP, CLAW, V(0.02 * s, -1.1, -0.04), s, 1.15, 4)

			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			casco(leg, STONE, { { 0.02, 0.4, 0.44, 0, -0.06 }, { 0.42, 0.56, 0.62, 0.02 * s, -0.04 }, { 0.86, 0.54, 0.56 }, { 1.05, 0.36, 0.38 } }, { quina = 2.4 })
			casco(leg, DEEP, { { -0.9, 0.3, 0.32, 0, 0.1 }, { -0.55, 0.35, 0.38, 0, 0.12 }, { -0.15, 0.4, 0.44, 0, 0.02 }, { 0.1, 0.36, 0.38, 0, -0.06 } }, { quina = 2.3 })
			leg:prisma(HORN, { V(0, 0.06, -0.36), V(0, 0.16, -0.62), V(0, 0.42, -0.78) }, { 0.2, 0.13, 0.003 }, 5)
			leg:bola(DEEP, V(0, -0.86, -0.18), V(0.8, 0.34, 1.06), rough(0.1, 30), 1)
			for i = -1, 1 do
				leg:tubo(DEEP, { V(0.16 * i, -0.84, -0.4), V(0.26 * i, -0.84, -0.78) }, { 0.17, 0.13 }, { lados = 7, passo = 2 })
				leg:prisma(CLAW, { V(0.25 * i, -0.82, -0.74), V(0.29 * i, -0.84, -0.98), V(0.3 * i, -0.98, -1.2) }, { 0.12, 0.08, 0.003 }, 5)
			end
			leg:prisma(CLAW, { V(0, -0.8, 0.3), V(0, -0.84, 0.52), V(0, -0.98, 0.68) }, { 0.11, 0.07, 0.003 }, 5)
		end
		return c
	end
end
