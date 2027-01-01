-- Desenho das armas. GeradorR6 le esta tabela e monta ReplicatedStorage.ArmasModelos. Destino: ServerStorage
-- A arma aponta para -Z e a mao fica na origem. Nos desenhos, um ponto e (f, y): f = distancia da mao para a ponta, y = altura da lamina.
-- Peca pronta: { classe, tamanho, posicao, cor, material (true = Neon), nome, transparencia }.
-- Nomes que os scripts do cliente conhecem: "Pedra" gira em volta do cabo, "Alma" sai nas skills e "Nucleo" pulsa (ArmasVisual, EfeitosArmas).
-- Por arma: cabo, bainha (lugar guardado, em relacao ao tronco), brilho (centro da luz) e fio (trecho da lamina que deixa rastro).

local Neon, Slate, Metal, Glass, Wood = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Glass, Enum.Material.Wood
local rgb = Color3.fromRGB
local P = Vector2.new

local function turned(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

---------------------------------------------------------------- desenho

-- Cada desenho guarda as pecas em `pecas`. `giro` roda tudo em volta do cabo.
local Desenho = {}
Desenho.__index = Desenho
local function novo()
	return setmetatable({ pecas = {}, giro = CFrame.identity }, Desenho)
end
function Desenho:peca(class, size, at, color, material, name, clear)
	table.insert(self.pecas, { class, size, self.giro * at, color, material or false, name or false, clear or 0 })
end
function Desenho:bloco(size, at, color, material, name)
	self:peca("Part", size, at, color, material, name)
end
-- triangulo no plano da lamina: duas cunhas encostadas na altura
function Desenho:tri(thick, a, b, c, color, material, name, clear)
	local ab, bc, ca = (b - a).Magnitude, (c - b).Magnitude, (a - c).Magnitude
	if bc >= ab and bc >= ca then
		a, b, c = b, c, a
	elseif ca >= ab and ca >= bc then
		a, b, c = c, a, b
	end
	local function at(p)
		return Vector3.new(0, p.Y, -p.X)
	end
	local A, B, C = at(a), at(b), at(c)
	local along = (B - A).Unit
	local foot = A + along * (C - A):Dot(along)
	local up = C - foot
	if up.Magnitude < 0.004 then
		return
	end
	local h = up.Unit
	for _, side in { { A, along }, { B, -along } } do
		local length = (foot - side[1]).Magnitude
		if length > 0.004 then
			self:peca("WedgePart", Vector3.new(thick, up.Magnitude, length), CFrame.fromMatrix((side[1] + C) / 2, h:Cross(side[2]), h, side[2]), color, material, name, clear)
		end
	end
end
-- faixa entre duas linhas com o mesmo numero de pontos
function Desenho:faixa(thick, top, low, color, material, name, clear)
	for i = 1, #top - 1 do
		self:tri(thick, low[i], top[i], top[i + 1], color, material, name, clear)
		self:tri(thick, low[i], top[i + 1], low[i + 1], color, material, name, clear)
	end
end
-- lamina: cada corte e { f, alto, baixo }; sem `baixo`, e simetrica
function Desenho:lamina(thick, cuts, color, material, name, clear)
	local top, low = {}, {}
	for i, cut in cuts do
		top[i], low[i] = P(cut[1], cut[2]), P(cut[1], cut[3] or -cut[2])
	end
	self:faixa(thick, top, low, color, material, name, clear)
end
-- losango comprido de `from` ate `to`, mais largo perto de `belly` (0 a 1)
function Desenho:pena(thick, from, to, wide, belly, color, material, name, clear)
	local way = to - from
	local side = P(-way.Y, way.X).Unit * wide / 2
	local mid = from + way * belly
	self:tri(thick, from, mid + side, to, color, material, name, clear)
	self:tri(thick, from, mid - side, to, color, material, name, clear)
end
-- barra entre dois pontos
function Desenho:barra(thick, a, b, wide, color, material, name)
	local way, mid = b - a, (a + b) / 2
	self:bloco(Vector3.new(thick, wide, way.Magnitude + wide * 0.4), CFrame.new(0, mid.Y, -mid.X) * CFrame.Angles(math.atan2(way.Y, way.X), 0, 0), color, material, name)
end
function Desenho:curva(thick, points, wide, color, material, name)
	for i = 1, #points - 1 do
		local w = if type(wide) == "table" then wide[1] + (wide[2] - wide[1]) * (i - 1) / math.max(1, #points - 2) else wide
		self:barra(if thick == 0 then w else thick, points[i], points[i + 1], w, color, material, name)
	end
end
-- pontos de um arco: 0 grau aponta para a ponta da arma
local function arco(f, y, radius, from, to, count)
	local list = {}
	for i = 0, count do
		local a = math.rad(from + (to - from) * i / count)
		list[i + 1] = P(f + math.cos(a) * radius, y + math.sin(a) * radius)
	end
	return list
end
-- aneis em volta do cabo, nas distancias dadas
function Desenho:aneis(size, places, color, material)
	for _, f in places do
		self:bloco(Vector3.new(size, size, 0.1), turned(0, 0, -f), color, material)
	end
end

---------------------------------------------------------------- lugares guardados

local BACK_DOWN = Vector3.new(-0.55, -0.83, 0).Unit
local function onBack(slide)
	return CFrame.fromMatrix(Vector3.new(0, 0, 0.68) - BACK_DOWN * slide, Vector3.zAxis, (-BACK_DOWN):Cross(Vector3.zAxis), -BACK_DOWN)
end
-- as adagas ficam cruzadas nas costas, um cabo sobre cada ombro
local function crossed(side)
	local down = Vector3.new(-0.55 * side, -0.83, 0).Unit
	return CFrame.fromMatrix(Vector3.new(0, 0, 0.68 + 0.1 * side) - down * 1.05, Vector3.zAxis, (-down):Cross(Vector3.zAxis), -down)
end
local FLIP = CFrame.Angles(0, math.pi, 0) -- ponta para cima

---------------------------------------------------------------- armas

local STEEL, SHADOW, GOLD = rgb(226, 231, 244), rgb(36, 38, 56), rgb(236, 166, 62)
local DARK_WOOD, BONE, PIT = rgb(62, 46, 50), rgb(226, 219, 196), rgb(22, 20, 28)
local SOUL, CRIMSON = rgb(90, 255, 150), rgb(255, 44, 68)
local Armas = {}

-- Lua Partida: lamina curva com um vao aceso no meio e a guarda em lua crescente
do
	local d, moon, night = novo(), rgb(98, 112, 255), rgb(46, 52, 104)
	d:lamina(0.08, { { 0.8, 0.27 }, { 1.2, 0.3, -0.27 }, { 1.6, 0.3, -0.29 } }, STEEL)
	d:faixa(0.08, { P(1.6, 0.3), P(2.4, 0.32), P(3.2, 0.38), P(3.9, 0.46) }, { P(1.6, 0.07), P(2.4, 0.06), P(3.2, 0.09), P(3.9, 0.16) }, STEEL)
	d:faixa(0.08, { P(1.6, -0.05), P(2.4, -0.08), P(3.2, -0.05), P(3.9, 0.02) }, { P(1.6, -0.29), P(2.4, -0.37), P(3.2, -0.38), P(3.9, -0.29) }, STEEL)
	d:lamina(0.08, { { 3.9, 0.46, -0.29 }, { 4.5, 0.53, -0.1 }, { 5, 0.6, 0.2 }, { 5.35, 0.68, 0.66 } }, STEEL)
	-- dorso azul-noite, mais grosso: da o chanfro
	d:faixa(0.15, { P(0.85, 0.2), P(1.6, 0.22), P(2.4, 0.24), P(3.2, 0.3), P(3.9, 0.38), P(4.6, 0.48) }, { P(0.85, -0.14), P(1.6, 0.09), P(2.4, 0.08), P(3.2, 0.11), P(3.9, 0.18), P(4.6, 0.4) }, night)
	d:faixa(0.11, { P(1.45, 0.025), P(2.4, 0.01), P(3.2, 0.04), P(4, 0.11) }, { P(1.45, -0.015), P(2.4, -0.035), P(3.2, -0.005), P(4, 0.08) }, moon, Neon, "Nucleo")
	d:faixa(0.3, arco(1.36, 0, 0.76, 80, 280, 10), arco(1.52, 0, 0.66, 88, 272, 10), rgb(206, 212, 236), Metal)
	d:faixa(0.34, arco(1.36, 0, 0.7, 110, 250, 7), arco(1.4, 0, 0.66, 112, 248, 7), night)
	d:peca("Bola", Vector3.one * 0.34, turned(0, 0, -0.84), moon, Neon, "Nucleo")
	d:aneis(0.28, { -0.5, -0.17, 0.17, 0.5 }, rgb(120, 128, 176), Metal)
	d:faixa(0.24, arco(-0.84, 0, 0.26, -110, 110, 6), arco(-0.92, 0, 0.2, -100, 100, 6), rgb(206, 212, 236), Metal)
	d:peca("Bola", Vector3.one * 0.2, turned(0, 0, 0.84), moon, Neon)
	Armas.Espada = { cabo = { Vector3.new(0.22, 0.24, 1.3), rgb(40, 42, 62) }, pecas = d.pecas, brilho = Vector3.new(0, 0, -0.84), fio = { Vector3.new(0, 0, -1.6), Vector3.new(0, 0.6, -5.2) } }
end

-- Asa de Falcao: folha longa com vinco aceso e duas asas douradas
do
	local d, wind, sea = novo(), rgb(96, 214, 255), rgb(28, 62, 84)
	d:lamina(0.07, { { 3.7, 0.1 }, { 4, 0.33 }, { 4.35, 0.3 }, { 4.9, 0.2 }, { 5.9, 0 } }, STEEL)
	d:lamina(0.15, { { 3.7, 0.08 }, { 4.02, 0.2 }, { 4.4, 0.17 }, { 4.9, 0.1 }, { 5.45, 0 } }, sea)
	d:lamina(0.2, { { 3.8, 0.03 }, { 4.2, 0.05 }, { 5.2, 0 } }, wind, Neon, "Nucleo")
	for _, s in { -1, 1 } do
		-- penas de fora para dentro, cada uma um pouco mais curta
		for i, tip in { P(4.5, 0.98), P(4.12, 1.12), P(3.72, 1.08), P(3.36, 0.9), P(3.08, 0.66) } do
			d:pena(0.1 + i * 0.022, P(3.42 - i * 0.03, 0.06 * s), P(tip.X, tip.Y * s), 0.27, 0.55, if i % 2 == 1 then GOLD else rgb(250, 222, 160))
		end
	end
	d:bloco(Vector3.new(0.34, 0.34, 0.5), turned(0, 0, -3.45), sea)
	d:bloco(Vector3.new(0.4, 0.28, 0.28), turned(0, 0, -3.5, 45), wind, Neon, "Nucleo")
	d:aneis(0.32, { 3.16, 2.6, 0.62, -0.62, -2.9 }, GOLD)
	d:bloco(Vector3.new(0.27, 0.27, 1.2), turned(0, 0, 0), sea)
	d:lamina(0.26, { { -4.1, 0 }, { -3.6, 0.16 }, { -3.3, 0.13 } }, GOLD)
	Armas.Lanca = { bainha = onBack(-0.4) * FLIP, cabo = { Vector3.new(0.21, 0.21, 7), rgb(70, 52, 52), 0, Wood }, pecas = d.pecas, brilho = Vector3.new(0, 0, -3.5), fio = { Vector3.new(0, 0, -4), Vector3.new(0, 0, -5.8) } }
end

-- Rocha Viva: duas laminas de basalto lascado, com brasa nas rachaduras e fio de aco
do
	local d, rock, deep, ember = novo(), rgb(84, 84, 96), rgb(56, 54, 64), rgb(255, 138, 48)
	for _, s in { -1, 1 } do
		local function side(list)
			local out = {}
			for i, p in list do
				out[i] = P(p.X, p.Y * s)
			end
			return out
		end
		local inner = side({ P(2.1, 0.2), P(2.3, 0.2), P(2.5, 0.2), P(2.7, 0.2), P(2.9, 0.2) })
		local waist = side({ P(2.02, 0.62), P(2.26, 0.66), P(2.5, 0.66), P(2.74, 0.66), P(2.98, 0.62) })
		-- um lado e mais lascado que o outro
		local rim = side(if s > 0 then { P(1.45, 1.12), P(1.95, 1.32), P(2.5, 1.38), P(3.05, 1.32), P(3.6, 1.06) } else { P(1.6, 1.02), P(1.98, 1.3), P(2.5, 1.24), P(3.02, 1.36), P(3.5, 1.12) })
		local edge = side(if s > 0 then { P(1.28, 1.26), P(1.9, 1.52), P(2.5, 1.6), P(3.1, 1.52), P(3.78, 1.18) } else { P(1.45, 1.16), P(1.9, 1.5), P(2.5, 1.46), P(3.1, 1.56), P(3.66, 1.24) })
		d:faixa(0.34, inner, waist, deep, Slate)
		d:faixa(0.24, waist, rim, rock, Slate)
		d:faixa(0.1, rim, edge, rgb(214, 216, 226), Metal)
		for _, crack in { { P(2.5, 0.34), P(2.38, 0.66), P(2.52, 0.94), P(2.4, 1.24) }, { P(2.38, 0.66), P(2.08, 0.9), P(1.9, 1.16) }, { P(2.52, 0.94), P(2.86, 1.04), P(3.06, 1.24) } } do
			d:curva(0.27, side(crack), { 0.075, 0.035 }, ember, Neon, "Nucleo")
		end
	end
	d:bloco(Vector3.new(0.5, 0.56, 0.86), turned(0, 0, -2.5), deep, Slate)
	d:bloco(Vector3.new(0.58, 0.34, 0.34), turned(0, 0, -2.5, 45), ember, Neon, "Nucleo")
	d:lamina(0.28, { { 2.9, 0.24 }, { 3.25, 0.2 }, { 3.85, 0.02, -0.02 } }, rock, Slate)
	for i = 0, 3 do -- tiras cruzadas que prendem a pedra
		d:bloco(Vector3.new(0.36, 0.36, 0.1), turned(0, 0, -1.98 + i * 0.16, if i % 2 == 0 then 10 else -10), rgb(128, 86, 54))
	end
	d:bloco(Vector3.new(0.3, 0.32, 1.1), turned(0, 0, 0.1), rgb(46, 36, 40))
	d:aneis(0.36, { -0.66, -0.3, 0.1, 0.46 }, rgb(120, 126, 146), Metal)
	d:bloco(Vector3.new(0.42, 0.42, 0.42), turned(0, 0, 1.02, 30, 20, 45), rock, Slate)
	Armas.Machado = {
		-- atravessado atras da cintura, com a lamina para a direita
		bainha = CFrame.fromMatrix(Vector3.new(-0.95, -0.95, 0.72), Vector3.zAxis, Vector3.new(-0.97, -0.24, 0).Unit:Cross(Vector3.zAxis), Vector3.new(-0.97, -0.24, 0).Unit),
		cabo = { Vector3.new(0.24, 0.26, 3.8), DARK_WOOD, -0.9, Wood }, pecas = d.pecas,
		brilho = Vector3.new(0, 0, -2.5), fio = { Vector3.new(0, 1.5, -2.5), Vector3.new(0, -1.5, -2.5) },
	}
end

-- Cristal do Ceu: galho de tres garras que segura um cristal, com lascas em orbita
do
	local d, ice, bark = novo(), rgb(96, 206, 255), rgb(92, 64, 54)
	for i = 0, 2 do
		d.giro = CFrame.Angles(0, 0, math.rad(i * 120 + 90))
		d:curva(0, { P(2.3, 0.1), P(2.62, 0.38), P(3.02, 0.6), P(3.5, 0.64), P(3.95, 0.48), P(4.3, 0.22) }, { 0.24, 0.1 }, bark, Wood)
		d:barra(0.1, P(3.1, 0.62), P(3.42, 0.9), 0.1, bark, Wood)
		-- o cristal: tres losangos cruzados, vidro por fora e luz por dentro
		d.giro = CFrame.Angles(0, 0, math.rad(i * 60))
		d:lamina(0.3, { { 2.62, 0 }, { 3.15, 0.36 }, { 3.45, 0.36 }, { 4.35, 0 } }, ice, Glass, nil, 0.45)
		d:lamina(0.12, { { 2.85, 0 }, { 3.25, 0.2 }, { 3.95, 0 } }, rgb(190, 240, 255), Neon, "Nucleo")
		local a = i * math.pi * 2 / 3
		d.giro = CFrame.identity
		d:bloco(Vector3.new(0.15, 0.15, 0.46), turned(math.cos(a) * 1.05, math.sin(a) * 1.05, -3.35, 0, 0, 45), ice, Neon, "Pedra")
	end
	d:aneis(0.34, { 2.28, 2.1, 0.66, -0.66, -2.2 }, GOLD)
	d:aneis(0.29, { 1.7, 1.45, 1.2 }, ice, Neon)
	d:bloco(Vector3.new(0.29, 0.29, 1.2), turned(0, 0, 0), rgb(40, 48, 78))
	d:lamina(0.24, { { -3.05, 0 }, { -2.6, 0.17 }, { -2.3, 0.14 } }, GOLD)
	Armas.Cajado = { bainha = onBack(-0.2) * FLIP, cabo = { Vector3.new(0.23, 0.23, 4.8), bark, -0.1, Wood }, pecas = d.pecas, brilho = Vector3.new(0, 0, -3.35) }
end

-- Astral: lua aberta com uma estrela no meio e tres pedras em orbita
do
	local d, night, star = novo(), rgb(36, 44, 108), rgb(255, 184, 72)
	d:faixa(0.2, arco(3.5, 0, 1.1, 28, 332, 14), arco(3.62, 0, 0.94, 22, 338, 14), night)
	d:faixa(0.27, arco(3.5, 0, 1.13, 50, 310, 12), arco(3.5, 0, 1.05, 50, 310, 12), GOLD)
	d:faixa(0.24, arco(3.6, 0, 0.94, 75, 285, 8), arco(3.6, 0, 0.88, 75, 285, 8), star, Neon)
	for i = 0, 3 do
		local a = i * math.pi / 2
		local long, short = P(math.cos(a), math.sin(a)), P(math.cos(a + math.pi / 4), math.sin(a + math.pi / 4))
		d:pena(0.16, P(3.5, 0), P(3.5, 0) + long * 0.66, 0.24, 0.16, star, Neon, "Nucleo")
		d:pena(0.1, P(3.5, 0), P(3.5, 0) + short * 0.36, 0.18, 0.2, rgb(255, 246, 214), Neon, "Nucleo")
	end
	d:peca("Bola", Vector3.one * 0.26, turned(0, 0, -3.5), rgb(255, 246, 214), Neon, "Nucleo")
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2
		d:bloco(Vector3.new(0.22, 0.22, 0.36), turned(math.cos(a) * 1.35, math.sin(a) * 1.35, -3.5, 45, 45, 0), rgb(120, 150, 255), Neon, "Pedra")
	end
	d:bloco(Vector3.new(0.34, 0.34, 0.3), turned(0, 0, -2.38), GOLD)
	d:aneis(0.32, { 1.9, 1.62, 0.66, -0.66 }, GOLD)
	d:pena(0.3, P(-2.2, 0), P(-3, 0), 0.4, 0.4, GOLD)
	Armas.Astral = { bainha = onBack(-0.2) * FLIP, cabo = { Vector3.new(0.24, 0.24, 4.8), night, -0.1 }, pecas = d.pecas, brilho = Vector3.new(0, 0, -3.5) }
end

-- Coroa: caveira coroada sobre uma coluna com costelas e um manto rasgado
do
	local d, old, cloth = novo(), rgb(196, 152, 70), rgb(66, 34, 84)
	d:bloco(Vector3.new(0.74, 0.76, 0.62), turned(0, 0, -3.1), BONE)
	d:bloco(Vector3.new(0.6, 0.62, 0.2), turned(0, -0.02, -3.48), BONE)
	d:bloco(Vector3.new(0.5, 0.5, 0.25), turned(0, 0.08, -2.7), BONE)
	d:bloco(Vector3.new(0.44, 0.1, 0.1), turned(0, 0.34, -2.56, 14), BONE)
	for _, s in { -1, 1 } do
		d:bloco(Vector3.new(0.23, 0.07, 0.22), turned(0.18 * s, 0.37, -3.1, 0, 12 * s), PIT)
		d:bloco(Vector3.new(0.13, 0.07, 0.12), turned(0.18 * s, 0.4, -3.1), SOUL, Neon, "Nucleo")
		d:bloco(Vector3.new(0.07, 0.06, 0.14), turned(0.12 * s, 0.34, -2.68), PIT)
	end
	d:bloco(Vector3.new(0.1, 0.06, 0.12), turned(0, 0.38, -2.92), PIT)
	d:bloco(Vector3.new(0.84, 0.86, 0.13), turned(0, 0, -3.5), old)
	for i = 0, 7 do -- uma ponta quebrada
		d.giro = CFrame.Angles(0, 0, i * math.pi / 4)
		local high = if i == 1 then 0.16 elseif i % 2 == 0 then 0.56 else 0.38
		local at = CFrame.new(0.4, 0, 0)
		d.giro = d.giro * at
		d:tri(0.09, P(3.54, -0.16), P(3.54, 0.16), P(3.54 + high, 0), old)
	end
	for i = 0, 2 do -- costelas que abracam o cabo
		local f = 2.28 - i * 0.28
		for _, s in { 0, 180 } do
			d.giro = CFrame.Angles(0, 0, math.rad(s))
			d:curva(0.11, { P(f, 0.08), P(f - 0.03, 0.34 - i * 0.03), P(f + 0.14, 0.52 - i * 0.05), P(f + 0.34, 0.5 - i * 0.05) }, { 0.12, 0.07 }, BONE)
		end
	end
	d.giro = CFrame.identity
	for i = 0, 5 do
		d:bloco(Vector3.new(0.36, 0.36, 0.15), turned(0, 0, -2.42 + i * 0.28, 0, 0, i * 12), BONE)
	end
	for _, s in { -1, 1 } do -- tiras do manto, rasgadas na ponta
		d.giro = CFrame.new(0.17 * s, 0, 0) * CFrame.Angles(0, math.rad(-5 * s), 0)
		d:faixa(0.05, { P(2.5, 0.3), P(1.7, 0.36), P(1, 0.3), P(0.72, 0.22) }, { P(2.5, 0.02), P(1.7, 0), P(1.15, 0.02), P(1.1, 0.14) }, cloth)
		d:faixa(0.05, { P(2.5, 0.02), P(1.7, 0), P(1.15, 0.02) }, { P(2.5, -0.3), P(1.6, -0.38), P(0.8, -0.26) }, cloth:Lerp(Color3.new(), 0.25))
	end
	d.giro = CFrame.identity
	d:bloco(Vector3.new(0.27, 0.27, 1.1), turned(0, 0, 0), cloth)
	d:aneis(0.32, { -0.62, 0.6 }, old)
	d:lamina(0.22, { { -3, 0 }, { -2.5, 0.16 }, { -2.2, 0.15 } }, BONE)
	Armas.Necromante = { bainha = onBack(-0.2) * FLIP, cabo = { Vector3.new(0.24, 0.24, 4.8), rgb(44, 36, 46), -0.1, Wood }, pecas = d.pecas, brilho = Vector3.new(0, 0.3, -3.1) }
end

-- Lanterna: gaiola de costelas com uma alma presa e garras na ponta
do
	local d, iron = novo(), rgb(92, 88, 96)
	d:bloco(Vector3.new(0.92, 0.92, 0.16), turned(0, 0, -2.6), iron, Metal)
	d:bloco(Vector3.new(0.62, 0.62, 0.2), turned(0, 0, -2.44, 0, 0, 45), iron, Metal)
	d:bloco(Vector3.new(0.8, 0.8, 0.14), turned(0, 0, -4.16), iron, Metal)
	d:bloco(Vector3.new(0.52, 0.52, 0.2), turned(0, 0, -4.3, 0, 0, 45), iron, Metal)
	for i = 0, 5 do
		d.giro = CFrame.Angles(0, 0, i * math.pi / 3)
		d:curva(0.12, { P(2.62, 0.4), P(2.95, 0.6), P(3.38, 0.68), P(3.8, 0.58), P(4.14, 0.36) }, 0.13, BONE)
		if i % 2 == 0 then
			d:curva(0, { P(4.2, 0.3), P(4.5, 0.42), P(4.85, 0.32), P(5.1, 0.1) }, { 0.16, 0.07 }, BONE)
		end
	end
	d.giro = CFrame.identity
	d:peca("Bola", Vector3.one * 0.72, turned(0, 0, -3.38), SOUL, Neon, "Alma")
	d:bloco(Vector3.new(0.12, 0.06, 0.16), turned(0.15, 0.36, -3.45), PIT, nil, "Alma")
	d:bloco(Vector3.new(0.12, 0.06, 0.16), turned(-0.15, 0.36, -3.45), PIT, nil, "Alma")
	for i = 0, 4 do
		d:bloco(Vector3.new(0.35, 0.35, 0.14), turned(0, 0, -2.16 + i * 0.27, 0, 0, i * 14), BONE)
	end
	d:bloco(Vector3.new(0.27, 0.27, 1.1), turned(0, 0, 0), rgb(44, 62, 56))
	d:aneis(0.31, { -0.62, 0.62 }, iron, Metal)
	d:lamina(0.22, { { -3, 0 }, { -2.5, 0.16 }, { -2.2, 0.15 } }, BONE)
	Armas.Lanterna = { bainha = onBack(-0.2) * FLIP, cabo = { Vector3.new(0.24, 0.24, 4.8), rgb(54, 56, 66), -0.1, Metal }, pecas = d.pecas, brilho = Vector3.new(0, 0, -3.38) }
end

-- Presas: laminas negras curvas, serrilha no dorso, fio claro e um veio vermelho
do
	local d, black = novo(), rgb(40, 36, 50)
	d:lamina(0.06, { { 0.55, 0.2 }, { 0.95, 0.26, -0.27 }, { 1.5, 0.25, -0.3 }, { 2, 0.28, -0.18 }, { 2.4, 0.38, 0.06 }, { 2.75, 0.56, 0.52 } }, STEEL)
	d:lamina(0.14, { { 0.55, 0.17, -0.12 }, { 0.95, 0.24, -0.13 }, { 1.5, 0.24, -0.15 }, { 2, 0.27, -0.03 }, { 2.4, 0.37, 0.2 }, { 2.6, 0.45, 0.4 } }, black)
	d:faixa(0.18, { P(0.6, 0.06), P(1.5, 0.05), P(2, 0.13), P(2.35, 0.29) }, { P(0.6, 0), P(1.5, -0.02), P(2, 0.08), P(2.35, 0.27) }, CRIMSON, Neon, "Nucleo")
	for i = 0, 2 do
		local f = 0.98 + i * 0.32
		d:tri(0.1, P(f, 0.22), P(f + 0.3, 0.22), P(f - 0.02, 0.42 - i * 0.03), black)
	end
	-- guarda em garras e argola no fim do cabo
	d:curva(0.22, { P(0.5, 0.1), P(0.52, 0.34), P(0.74, 0.52) }, { 0.17, 0.1 }, rgb(120, 118, 140), Metal)
	d:curva(0.22, { P(0.5, -0.1), P(0.52, -0.34), P(0.78, -0.56) }, { 0.17, 0.1 }, rgb(120, 118, 140), Metal)
	d:bloco(Vector3.new(0.28, 0.2, 0.2), turned(0, 0, -0.52, 45), CRIMSON, Neon, "Nucleo")
	d:faixa(0.13, arco(-0.66, 0, 0.27, 0, 360, 10), arco(-0.66, 0, 0.17, 0, 360, 10), rgb(120, 118, 140), Metal)
	d:aneis(0.27, { -0.3, -0.08, 0.14, 0.34 }, rgb(112, 28, 44))
	Armas.Adagas = { duas = true, bainha = crossed(1), bainhaE = crossed(-1), cabo = { Vector3.new(0.21, 0.25, 0.85), rgb(44, 30, 42) }, pecas = d.pecas, brilho = Vector3.new(0, 0, -0.52), fio = { Vector3.new(0, 0, -0.9), Vector3.new(0, 0.5, -2.7) } }
end

---------------------------------------------------------------- montagem

-- Solda o desenho em `handle`. As pecas "Pedra" usam Weld, que o cliente gira.
local MOVES = { Pedra = true }
function Armas.montar(handle, spec)
	local list = table.clone(spec.pecas)
	table.insert(list, { "Part", spec.cabo[1], turned(0, 0, spec.cabo[3] or 0), spec.cabo[2], spec.cabo[4] or false, false, 0 })
	for _, row in list do
		local p = Instance.new(if row[1] == "Bola" then "Part" else row[1])
		if row[1] == "Bola" then
			p.Shape = Enum.PartType.Ball
		end
		p.Name, p.Size, p.Color, p.Transparency = row[6] or "Peca", row[2], row[4], row[7]
		p.Material = row[5] or Enum.Material.SmoothPlastic
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CastShadow = p.Material ~= Neon
		p.CFrame, p.Parent = handle.CFrame * row[3], handle
		local w = Instance.new(if MOVES[p.Name] then "Weld" else "WeldConstraint")
		w.Part0, w.Part1 = handle, p
		if w:IsA("Weld") then
			w.C0 = row[3]
		end
		w.Parent = p
	end
	handle:SetAttribute("Brilho", spec.brilho)
	if spec.fio then
		handle:SetAttribute("FioA", spec.fio[1])
		handle:SetAttribute("FioB", spec.fio[2])
	end
end

Armas.NOMES = { "Espada", "Lanca", "Machado", "Cajado", "Astral", "Necromante", "Lanterna", "Adagas" }
Armas.novo, Armas.arco = novo, arco -- ModelosEsqueletos desenha com as mesmas funcoes
return Armas
