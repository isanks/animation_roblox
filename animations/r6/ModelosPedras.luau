-- As pedras que os efeitos copiam: pedacos soltos, lascas, lajes do chao, o bloco do Arranque, as colunas, a parede e a mao do machado.
-- Tambem as toras do Fogareu e a Ave do Trovao da Tempestade.
-- GeradorR6 monta ReplicatedStorage.PecasPedra com elas; VFX.Pedras copia e pinta. Destino: ServerStorage
-- Cada pedra e um solido de faces grandes com as quinas amaciadas (um plano a mais em cada quina, mais claro, como borda gasta).
-- Os tons vao na malha em cinza: a cor e a da peca, entao a mesma pedra serve a qualquer chao.

local ServerStorage = game:GetService("ServerStorage")
local Malhas = require(ServerStorage.Malhas:Clone())

local V, C, A, UP, TAU = Vector3.new, CFrame.new, CFrame.Angles, Vector3.yAxis, math.pi * 2
local GREY = Color3.fromRGB(168, 160, 156)
local ROCHA = { GREY, Enum.Material.SmoothPlastic, "Rocha" }
local VEIO = { Color3.fromRGB(255, 132, 44), Enum.Material.Neon, "Veio" }

local M = {}

-- Solido convexo a partir de planos { normal, distancia }: cada face e um quadrado enorme cortado por todos os outros planos.
local function faces(planes)
	local list = {}
	for i, plane in planes do
		local n, d = plane[1], plane[2]
		local u = n:Cross(if math.abs(n.Y) < 0.9 then UP else V(1, 0, 0)).Unit
		local v = n:Cross(u)
		local shape = {}
		for _, k in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do
			table.insert(shape, n * d + (u * k[1] + v * k[2]) * 60)
		end
		for j, other in planes do
			if j ~= i and #shape > 2 then
				local kept = {}
				for k, a in shape do
					local b = shape[k % #shape + 1]
					local da, db = other[1]:Dot(a) - other[2], other[1]:Dot(b) - other[2]
					if da <= 1e-6 then
						table.insert(kept, a)
					end
					if (da < -1e-6 and db > 1e-6) or (da > 1e-6 and db < -1e-6) then
						table.insert(kept, a:Lerp(b, da / (da - db)))
					end
				end
				shape = kept
			end
		end
		if #shape > 2 then
			if (shape[2] - shape[1]):Cross(shape[3] - shape[1]):Dot(n) < 0 then
				local turned = {}
				for k = #shape, 1, -1 do
					table.insert(turned, shape[k])
				end
				shape = turned
			end
			table.insert(list, { shape = shape, n = n, i = i })
		end
	end
	return list
end

-- Um plano a mais em cada quina, `worn` para dentro. Devolve os planos e quantos sao os primeiros.
local function wear(planes, worn)
	local all = table.clone(planes)
	for _, f in faces(planes) do
		for j = f.i + 1, #planes do
			local other = planes[j]
			for k, a in f.shape do
				local b = f.shape[k % #f.shape + 1]
				if math.abs(other[1]:Dot(a) - other[2]) < 1e-4 and math.abs(other[1]:Dot(b) - other[2]) < 1e-4 and (b - a).Magnitude > worn * 0.8 then
					local open = f.n:Dot(other[1])
					if open < 0.95 then
						local n = (f.n + other[1]).Unit
						table.insert(all, { n, n:Dot(a) - worn * math.sqrt((1 - open) / 2) })
					end
					break
				end
			end
		end
	end
	return all, #planes
end

-- Desenha o solido. o: gasto (largura da quina), veios = fracao das quinas que vira brasa, tom, seed
local function solido(d, planes, o)
	local random = Random.new(o.seed or 1)
	local all, first = wear(planes, o.gasto or 0.05)
	local list = faces(all)
	local low, high = math.huge, -math.huge
	for _, f in list do
		for _, p in f.shape do
			low, high = math.min(low, p.Y), math.max(high, p.Y)
		end
	end
	for _, f in list do
		local edge = f.i > first
		local hot = edge and o.veios and random:NextNumber() < o.veios
		local group = d:grupo(if hot then VEIO else (o.tinta or ROCHA))
		local tone = (o.tom or 1) * (0.56 + 0.2 * (f.n.Y * 0.5 + 0.5) + random:NextNumber(-0.06, 0.06) + (if edge then 0.17 else 0))
		local start = #group.points
		for k, p in f.shape do
			group.points[start + k] = d.giro * p
			group.tones[start + k] = if hot then 1 else math.clamp(tone * (0.86 + 0.2 * (p.Y - low) / math.max(high - low, 0.01)), 0, 1)
		end
		for k = 2, #f.shape - 1 do
			table.insert(group.faces, { start + 1, start + k, start + k + 1 })
		end
	end
end

-- planos espalhados em volta, com a pedra esticada por `size`; `calm` = menos irregular
local function cascalho(random, size, count, rough)
	local planes = {}
	local turn = random:NextNumber(0, TAU)
	for i = 1, count do
		local y = 1 - 2 * (i - 0.5) / count
		local r, a = math.sqrt(1 - y * y), i * 2.399963 + turn
		local n = (V(r * math.cos(a), y, r * math.sin(a)) + random:NextUnitVector() * rough).Unit
		local d = 0.5 * random:NextNumber(0.74, 1)
		local stretched = V(n.X / size.X, n.Y / size.Y, n.Z / size.Z)
		planes[i] = { stretched.Unit, d / stretched.Magnitude }
	end
	return planes
end
local function pedra(d, at, size, seed, o)
	o = o or {}
	local random = Random.new(seed)
	local before = d.giro
	d.giro = before * at
	o.seed = seed
	o.gasto = o.gasto or math.min(size.X, size.Y, size.Z) * 0.09
	solido(d, cascalho(random, size, o.faces or 12, o.rude or 0.34), o)
	d.giro = before
end
-- bloco em pe de contorno quebrado: lados inclinados, topo quase plano. sides = quantos lados
local function toco(d, at, size, seed, sides, o)
	o = o or {}
	local random = Random.new(seed)
	local planes = {
		{ (UP + V(random:NextNumber(-0.1, 0.1), 0, random:NextNumber(-0.1, 0.1)) * (o.torto or 1)).Unit, size.Y / 2 },
		{ (-UP + V(random:NextNumber(-0.14, 0.14), 0, random:NextNumber(-0.14, 0.14)) * (o.torto or 1)).Unit, size.Y / 2 },
	}
	for i = 1, sides do
		local a = (i + random:NextNumber(-0.3, 0.3)) / sides * TAU
		local n = V(math.cos(a) / size.X, random:NextNumber(-0.09, 0.09) / size.X, math.sin(a) / size.Z)
		table.insert(planes, { n.Unit, 0.5 * random:NextNumber(0.84, 1) / n.Magnitude })
	end
	local before = d.giro
	d.giro = before * at
	o.seed = seed
	o.gasto = o.gasto or math.min(size.X, size.Y, size.Z) * 0.08
	solido(d, planes, o)
	d.giro = before
end

-- pedacos soltos, de mais ou menos 1 stud
function M.pedra1()
	local d = Malhas.novo()
	pedra(d, C(), V(1.05, 0.86, 0.95), 4)
	return d
end
function M.pedra2()
	local d = Malhas.novo()
	pedra(d, C(), V(1.15, 0.72, 0.84), 11, { faces = 10, rude = 0.44 })
	return d
end
function M.pedra3()
	local d = Malhas.novo()
	pedra(d, C(), V(0.86, 1.04, 0.9), 23, { faces = 13 })
	return d
end
function M.pedra4() -- duas que se partiram juntas
	local d = Malhas.novo()
	pedra(d, C(-0.14, 0.02, 0) * A(0.2, 0, 0.3), V(0.84, 0.86, 0.84), 31, { faces = 11 })
	pedra(d, C(0.3, -0.12, 0.1) * A(0.5, 0.4, -0.4), V(0.6, 0.58, 0.62), 37, { faces = 10, tom = 0.92 })
	return d
end
-- lascas compridas, de ponta; 1 stud de altura
function M.lasca1()
	local d = Malhas.novo()
	pedra(d, C(), V(0.5, 1.25, 0.36), 43, { faces = 11, rude = 0.3, gasto = 0.025 })
	return d
end
function M.lasca2()
	local d = Malhas.novo()
	pedra(d, C() * A(0, 0, 0.12), V(0.62, 1.15, 0.3), 53, { faces = 10, rude = 0.4, gasto = 0.025 })
	return d
end
-- pedaco do chao: largo em X e Z (1 stud), com 0.42 de grossura; o topo e liso e claro, embaixo a terra pendurada
local function laje(seed, sides)
	local d = Malhas.novo()
	toco(d, C(0, 0.08, 0), V(1.06, 0.26, 0.96), seed, sides, { gasto = 0.028, torto = 0.5, tom = 1.12 })
	pedra(d, C(0.05, -0.1, -0.04), V(0.84, 0.34, 0.74), seed + 1, { faces = 10, tom = 0.7 })
	pedra(d, C(-0.16, -0.16, 0.12) * A(0.3, 0.4, 0.2), V(0.44, 0.3, 0.4), seed + 2, { faces = 9, tom = 0.62 })
	return d
end
function M.laje1()
	return laje(61, 6)
end
function M.laje2()
	return laje(71, 5)
end
function M.laje3()
	return laje(83, 7)
end

-- o bloco do Arranque: 1 stud de ponta a ponta, com a brasa nas quinas
function M.bloco()
	local d = Malhas.novo()
	pedra(d, C(), V(0.94, 0.84, 0.88), 97, { faces = 15, veios = 0.34, gasto = 0.04 })
	local random = Random.new(9)
	for i = 1, 7 do
		local a = i * 2.4
		local y = -0.7 + 1.4 * i / 8
		local out = V(math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y))
		pedra(d, C(out * 0.29) * A(random:NextNumber(0, 6), random:NextNumber(0, 6), 0), V(1, 0.8, 0.9) * random:NextNumber(0.34, 0.46), 100 + i, { faces = 10, veios = 0.12, tom = random:NextNumber(0.86, 1.06) })
	end
	return d
end

-- coluna de basalto: um feixe de tres prismas de seis lados, cada um partido em alturas diferentes. 2.4 de largo, 10 de alto, topo liso em y = 5
local function coluna(seed)
	local d = Malhas.novo()
	local random = Random.new(seed)
	for j = 0, 3 do -- o do meio, largo, e tres finos encostados nele
		local a = j * 2.1 + seed
		local x, z = if j == 0 then 0 else math.cos(a) * 0.86, if j == 0 then 0 else math.sin(a) * 0.86
		local wide = if j == 0 then 2.1 else random:NextNumber(1, 1.3)
		local turn = random:NextNumber(0, 1)
		local y = if j == 0 then 5 else 5 - random:NextNumber(0.1, 1.5)
		local k = 0
		while y > -4.9 do
			k += 1
			local high = random:NextNumber(2, 4.2)
			if y - high < -3.6 then
				high = y + 5
			end
			local slip = if k == 1 then 0 else 0.07
			toco(d, C(x + random:NextNumber(-slip, slip), y - high / 2, z + random:NextNumber(-slip, slip)) * A(0, turn + random:NextNumber(-slip, slip), 0), V(wide, high + 0.05, wide), seed * 7 + j, 6, { gasto = 0.07, torto = if k == 1 and j == 0 then 0 else 0.35, veios = if k > 1 or j > 0 then 0.07 else nil, tom = random:NextNumber(0.9, 1.06) - 0.06 * k })
			y -= high
		end
	end
	for i = 1, 4 do -- pedacos que sobraram na lateral
		local a = i * 1.7 + seed
		pedra(d, C(math.cos(a) * 1.05, random:NextNumber(-3, 3), math.sin(a) * 1.05) * A(i, i * 2, 0), V(0.9, 1.1, 0.8) * random:NextNumber(0.7, 1), seed + 50 + i, { faces = 11, tom = 0.9 })
	end
	return d
end
function M.coluna1()
	return coluna(201)
end
function M.coluna2()
	return coluna(233)
end
function M.coluna3()
	return coluna(277)
end

-- a parede que aperta o alvo (Mordaca): 3.6 de alto, olhando para -X; o lado de dentro e liso
function M.parede()
	local d = Malhas.novo()
	toco(d, C(0, -0.1, 0) * A(0, 0, math.rad(90)) , V(3.5, 0.9, 3.1), 301, 7, { gasto = 0.09, torto = 0.5, veios = 0.16 })
	for i, q in { { 0.02, 1.55, -0.72, 1.5, 0.3 }, { 0.06, 1.42, 0.72, 1.3, -0.25 }, { 0.5, -0.9, 0.85, 1.35, 0.2 }, { 0.52, -1, -0.8, 1.25, 0 }, { 0.44, 0.3, 0.1, 1.1, 0.5 }, { 0.62, -1.5, 0.1, 1.2, 0.1 } } do
		pedra(d, C(q[1], q[2], q[3]) * A(q[5], i, q[5]), V(0.62, 1, 0.9) * q[4], 310 + i, { faces = 11, veios = 0.1, tom = 0.84 + 0.05 * (i % 4) })
	end
	return d
end

-- a mao de pedra: punho e palma (os dedos fecham para +X) e um osso de dedo, com 1.5 de alto
function M.palma()
	local d = Malhas.novo()
	toco(d, C(-0.2, -0.1, 0), V(1.9, 2.5, 2.3), 401, 7, { gasto = 0.12, veios = 0.12, tom = 0.84 })
	pedra(d, C(-0.1, 1.2, 0), V(1.7, 1.3, 2.4), 407, { faces = 13, veios = 0.5, tom = 0.8 })
	for k = 1, 4 do -- a palma, um gomo por dedo
		toco(d, C(-0.02 - 0.05 * (k % 2), 2.35, (k - 2.5) * 0.84) * A(0.03 * (k - 2.5), 0, 0), V(1.15, 2.5, 0.98), 410 + k, 6, { gasto = 0.07, veios = 0.14, tom = 0.94 + 0.04 * (k % 2) })
	end
	pedra(d, C(-0.5, 2.7, 0.5) * A(0.3, 0.2, 0.3), V(0.9, 1.3, 1.5), 421, { faces = 12 })
	pedra(d, C(-0.48, 1.9, -0.7) * A(-0.4, 0, 0.2), V(0.8, 1.3, 1.2), 423, { faces = 12, tom = 0.9 })
	pedra(d, C(0.1, 1.9, 1.5) * A(0.5, 0, 0), V(1, 1.3, 1), 427, { faces = 12, tom = 0.95 }) -- a base do polegar
	return d
end
function M.dedo()
	local d = Malhas.novo()
	toco(d, C(0, 0, 0), V(0.84, 1.5, 0.8), 431, 6, { gasto = 0.08, veios = 0.1 })
	pedra(d, C(0, 0.68, 0), V(0.94, 0.56, 0.9), 433, { faces = 11, tom = 1.05 })
	return d
end
function M.garra() -- a ponta do dedo
	local d = Malhas.novo()
	local planes = cascalho(Random.new(441), V(0.78, 1.5, 0.74), 11, 0.24)
	solido(d, planes, { seed = 441, gasto = 0.06, veios = 0.06 })
	return d
end

-- a costela de ferro do Braseiro (Fogareu): nasce do chao, abre a barriga e fecha por cima do alvo, com a brasa correndo por dentro.
-- O pe fica na origem, +X e para dentro, 6 de alto
function M.costela()
	local d = Malhas.novo()
	local spine = { V(0.1, -0.8, 0), V(-0.36, 0.7, 0), V(-0.52, 2.2, 0), V(-0.2, 3.7, 0), V(0.72, 5, 0), V(1.95, 5.86, 0), V(2.8, 5.9, 0), V(3.3, 5.5, 0) }
	local thick = { 0.46, 0.42, 0.37, 0.33, 0.27, 0.2, 0.12, 0.02 }
	d:tubo(ROCHA, spine, thick, { lados = 8, passo = 4, chato = 0.74, cima = Vector3.zAxis, tom = function(f)
		return 0.8 + 0.25 * f
	end })
	local vein, thin = {}, {}
	for i = 1, 7 do -- a brasa aparece no lado de dentro
		local way = (spine[math.min(#spine, i + 1)] - spine[math.max(1, i - 1)]).Unit
		local into = way:Cross(Vector3.zAxis)
		vein[i], thin[i] = spine[i] + into * thick[i] * 0.74, thick[i] * 0.42
	end
	d:tubo(VEIO, vein, thin, { lados = 6, passo = 4 })
	for _, y in { 0.95, 2.75, 4.35 } do -- as cintas batidas e, em cada uma, um espinho para fora
		local best, near = spine[1], 99
		for _, at in Malhas.spline(spine, 12) do
			if math.abs(at.Y - y) < near then
				best, near = at, math.abs(at.Y - y)
			end
		end
		local up = if y > 4 then V(0.6, 0.8, 0) else UP
		d:tubo(ROCHA, { best - up * 0.17, best + up * 0.17 }, { 0.5, 0.5 }, { lados = 8, passo = 1, chato = 0.8, cima = Vector3.zAxis, tom = function()
			return 1.15
		end })
		d:tubo(ROCHA, { best + V(-0.3, 0, 0), best + V(-0.75, 0.16, 0), best + V(-1.06, 0.62, 0) }, { 0.2, 0.13, 0.015 }, { lados = 6 })
	end
	return d
end

-- a tora carbonizada da Fogueira (Fogareu): a casca partida em placas de carvao, a brasa acesa nas fendas, a ponta quebrada e um toco de
-- galho. O pe fica na origem, 10 de alto
local function tora(seed)
	local d, r = Malhas.novo(), Random.new(seed)
	local ROWS, PLATES, HIGH = 9, 7, 10
	local turn, sway = r:NextNumber(0, TAU), r:NextNumber(0.14, 0.3)
	local function mid(y)
		local f = y / HIGH
		return V(math.sin(f * 4 + turn) * sway, y, math.cos(f * 3.1 + turn) * sway)
	end
	local function thick(y)
		local f = y / HIGH
		return (1.02 - 0.34 * f) * (1 + 0.05 * math.sin(f * 9 + turn))
	end
	local core, size = {}, {}
	for i = 0, 6 do
		core[i + 1], size[i + 1] = mid(HIGH * 0.965 * i / 6), thick(HIGH * i / 6) * 0.84
	end
	size[7] *= 0.72
	d:tubo(VEIO, core, size, { lados = 12, passo = 2 })
	local rows = {}
	for k = 1, ROWS do -- cada fileira de placas: onde comeca, quanto gira, e o relevo de cada placa
		local row = { shift = r:NextNumber(0, TAU), plates = {}, bend = r:NextNumber(0, TAU), tilt = r:NextNumber(0.16, 0.34), at = (k - 1 + (if k > 1 then r:NextNumber(-0.22, 0.22) else 0)) / ROWS * HIGH }
		for p = 1, PLATES do
			row.plates[p] = { out = r:NextNumber(-0.04, 0.1), lift = r:NextNumber(-0.05, 0.05), slip = r:NextNumber(-0.16, 0.16), tone = r:NextNumber(0.72, 1.12), tall = if k == ROWS then r:NextNumber(-0.5, 0.75) else 0 }
		end
		rows[k] = row
	end
	local function crack(k, a) -- a altura da fenda de baixo da fileira k, torta em volta da tora
		local row = rows[k]
		return if not row then HIGH else row.at + (if k > 1 then row.tilt * (math.sin(a * 2 + row.bend) + 0.6 * math.sin(a * 5 + row.bend * 3)) else 0)
	end
	-- em volta: fenda, beirada, meio e beirada de cada placa; para cima: fenda, beirada, meio e beirada
	d:grade(ROCHA, PLATES * 4, ROWS * 4, true, function(i, j)
		local k = math.min(ROWS, j // 4 + 1)
		local part, row = if j == ROWS * 4 then 4 else j % 4, rows[k]
		local p, q = i // 4 + 1, i % 4
		local plate = row.plates[p]
		local a = row.shift + (p - 1 + ({ [0] = 0, 0.1, 0.5, 0.9 })[q]) / PLATES * TAU
		a += (if q == 0 then 0 else plate.slip) * 0.5 / PLATES * TAU * (if part == 0 or part == 4 then 0 else 1)
		local below, above = crack(k, a), crack(k + 1, a)
		local y = below + (above - below) * ({ [0] = 0, 0.08, 0.5, 0.92, 1 })[part]
		local deep = q == 0 or part == 0 or part == 4
		if not deep then
			y += plate.lift + plate.tall * (if part == 3 then 1 elseif part == 2 then 0.5 else 0)
		end
		local wide = thick(y) * (if deep then 0.74 else 1 + plate.out + (if q == 2 and part == 2 then 0.015 else 0))
		return mid(y) + V(math.cos(a), 0, math.sin(a)) * wide, if deep then 0.35 else plate.tone * (if q == 2 and part == 2 then 1.1 else 0.92)
	end)
	local y, a = HIGH * r:NextNumber(0.42, 0.62), r:NextNumber(0, TAU) -- o toco de galho
	local out = V(math.cos(a), 0, math.sin(a))
	local from = mid(y) + out * thick(y) * 0.6
	d:tubo(ROCHA, { from, from + out * 0.75 + UP * 0.3, from + out * 1.25 + UP * 0.85 }, { 0.36, 0.28, 0.22 }, { lados = 7, passo = 2, tom = function()
		return 0.9
	end })
	d:bola(VEIO, from + out * 1.3 + UP * 0.93, V(0.34, 0.34, 0.34))
	return d
end
function M.tora1()
	return tora(71)
end
function M.tora2()
	return tora(72)
end

---------------------------------------------------------------- a Ave do Trovao (VFX.EfeitosAve): plumagem escura, nervura e fio de raio

-- pena chata de `a` ate `b`, deitada no plano de normal `n`. bend = quanto entorta de lado; lit = com raio na nervura e a ponta acesa
local function pluma(d, a, b, n, wide, bend, lit, tone)
	local way = (b - a).Unit
	local side, long = way:Cross(n).Unit, (b - a).Magnitude
	local function at(x, t, lift)
		local half = wide * (math.sin(math.min(1, t * 1.25 + 0.16) * math.pi * 0.5) ^ 0.7) * (1 - math.max(0, (t - 0.55) / 0.45) ^ 1.7)
		-- dois dentes na borda de tras
		half *= if x > 0 and ((t > 0.5 and t < 0.62) or (t > 0.72 and t < 0.84)) then 0.72 else 1
		return a + way * long * t + side * (x * half + bend * t * t) + n * (lift or 0)
	end
	d:pano(ROCHA, 2, 7, function(u, v)
		local x = u * 2 - 1
		return at(x, v, 0.02 - 0.02 * math.abs(x)), (tone or 1) * (0.5 + 0.5 * v) * (if math.abs(x) < 0.5 then 0.72 else 1.15)
	end, 0.03)
	if lit then
		local line, fat = {}, {}
		for i = 0, 6 do
			line[i + 1] = at((if i == 0 or i == 6 then 0 elseif i % 2 == 0 then 0.3 else -0.3), 0.06 + 0.9 * i / 6)
			fat[i + 1] = wide * 0.11 * (1 - 0.8 * i / 6)
		end
		d:prisma(VEIO, line, fat, 4, 0.5)
		for _, x in { -1, 1 } do -- o fio aceso, so na metade da ponta
			d:prisma(VEIO, { (at(x, 0.5)), (at(x, 0.68)), (at(x, 0.86)), (at(0, 1)) }, { 0.004, 0.022, 0.026, 0.006 }, 3)
		end
	end
end

-- o corpo, com o bico para -Z: cranio, gola de penas, cauda em leque e as garras
function M.ave()
	local d = Malhas.novo()
	local cuts = { { 1.3, 0.04, 0.05, 0.04 }, { 0.95, 0.04, 0.24, 0.17 }, { 0.5, 0.02, 0.41, 0.34 }, { 0, 0, 0.5, 0.45 }, { -0.5, 0.07, 0.45, 0.42 }, { -0.86, 0.2, 0.3, 0.31 }, { -1.12, 0.3, 0.27, 0.28 }, { -1.36, 0.3, 0.24, 0.23 }, { -1.52, 0.27, 0.03, 0.03 } }
	d:grade(ROCHA, 14, #cuts - 1, true, function(i, j)
		local c, a = cuts[j + 1], i / 14 * TAU
		return V(math.cos(a) * c[3], c[2] + math.sin(a) * c[4], c[1]), 0.72 + 0.3 * math.sin(a)
	end)
	d:tubo(VEIO, { V(0, 0.28, -1.42), V(0, 0.3, -1.66), V(0, 0.22, -1.86), V(0, 0.02, -1.94) }, { 0.15, 0.13, 0.075, 0.005 }, { lados = 8, passo = 3 }) -- o bico
	d:tubo(VEIO, { V(0, 0.14, -1.4), V(0, 0.09, -1.6), V(0, 0.08, -1.74) }, { 0.1, 0.07, 0.005 }, { lados = 6, passo = 2 })
	for s = -1, 1, 2 do
		d:bola(VEIO, V(0.215 * s, 0.37, -1.3), V(0.1, 0.13, 0.17))
		d:tubo(ROCHA, { V(0.1 * s, 0.46, -1.5), V(0.22 * s, 0.49, -1.34), V(0.3 * s, 0.56, -1.06), V(0.36 * s, 0.74, -0.72) }, { 0.03, 0.06, 0.05, 0.004 }, { lados = 6, passo = 2, tom = function()
			return 1.25
		end }) -- sobrancelha que vira crista
		-- perna dobrada para a frente e quatro garras abertas
		local foot = V(0.3 * s, -0.78, -0.42)
		d:tubo(ROCHA, { V(0.24 * s, -0.24, 0.22), V(0.29 * s, -0.56, 0.02), foot }, { 0.2, 0.13, 0.09 }, { lados = 8, passo = 3 })
		for _, q in { { -0.16, -0.34 }, { 0, -0.42 }, { 0.17, -0.34 }, { 0.02, 0.26 } } do
			local tip = foot + V(q[1], -0.02, q[2])
			d:tubo(VEIO, { foot, foot + V(q[1] * 0.6, 0.07, q[2] * 0.6), tip, tip + V(q[1] * 0.2, -0.22, q[2] * 0.12) }, { 0.055, 0.06, 0.045, 0.004 }, { lados = 5, passo = 2 })
		end
	end
	for q = 2, 0, -1 do -- gola: tres voltas de penas da nuca ao peito
		for i = 0, 6 do
			local a = (i + (q % 2) * 0.5) / 7 * TAU
			local out = V(math.cos(a), math.sin(a), 0)
			local from = V(0, 0.26 - 0.07 * q, -0.98 + 0.3 * q) + out * (0.22 + 0.07 * q)
			pluma(d, from, from + V(0, 0, 0.62 + 0.08 * q) + out * (0.2 + 0.03 * q), out, 0.15 + 0.02 * q, 0, q == 1 and i % 2 == 0, 1.15)
		end
	end
	for i = -3, 3 do -- cauda
		local a = i * 0.17
		local from = V(0.05 * i, 0.06 - 0.012 * math.abs(i), 0.9)
		pluma(d, from, from + V(math.sin(a), 0.02, math.cos(a)) * (2.1 - 0.13 * math.abs(i)), UP, 0.2, 0.05 * i, true)
	end
	return d
end

-- A asa, em duas partes que dobram no meio. Igual por cima e por baixo: a esquerda e a mesma peca virada. Cada uma nasce na origem e vai para +X
local function asa(reach, count, short, long, from, to, bone)
	local d = Malhas.novo()
	d:tubo(ROCHA, bone, { 0.17, 0.15, 0.09 }, { lados = 8, passo = 3, tom = function(t)
		return 1.15 - 0.2 * t
	end })
	local line = Malhas.spline(bone, 12)
	local function root(t)
		return line[math.clamp(math.floor(t * (#line - 1) + 0.5) + 1, 1, #line)]
	end
	for i = 0, count - 1 do -- as longas
		local t = i / (count - 1)
		local a = from + (to - from) * t ^ 1.15
		local base = root(0.04 + 0.94 * t) + UP * (0.012 * (i % 2))
		pluma(d, base, base + V(math.sin(a), 0, math.cos(a)) * (short + (long - short) * math.sin(math.min(1, t * 1.1) * math.pi * 0.5)), UP, 0.235, 0.1, true)
	end
	for s = -1, 1, 2 do -- duas fileiras curtas por cima e por baixo
		for q = 1, 0, -1 do
			for i = 0, count - 2 do
				local t = (i + 0.5) / (count - 1)
				local a = from + (to - from) * t ^ 1.15
				local base = root(0.04 + 0.94 * t) + UP * s * (0.1 - 0.03 * q)
				pluma(d, base, base + V(math.sin(a), -0.05 * s, math.cos(a)) * (short * (0.34 + 0.27 * q)), UP * s, 0.19, 0.04, false, 1.2 - 0.2 * q)
			end
		end
	end
	return d
end
function M.aveasa()
	return asa(1.9, 7, 1.45, 1.75, -0.12, 0.3, { V(0, 0, 0), V(0.95, 0.02, -0.34), V(1.9, 0, -0.16) })
end
function M.aveponta()
	return asa(1.5, 8, 1.7, 2.5, 0.3, 1.42, { V(0, 0, 0), V(0.72, 0.02, -0.16), V(1.45, 0, 0.06) })
end
function M.avepena() -- uma pena solta
	local d = Malhas.novo()
	pluma(d, V(0, 0, -0.6), V(0, 0, 0.6), UP, 0.17, 0.08, true, 1.1)
	return d
end

M.NOMES = { "ave", "aveasa", "aveponta", "avepena", "costela", "tora1", "tora2", "pedra1", "pedra2", "pedra3", "pedra4", "lasca1", "lasca2", "laje1", "laje2", "laje3", "bloco", "coluna1", "coluna2", "coluna3", "parede", "palma", "dedo", "garra" }

-- Faz (ou refaz) as malhas de `model`, em volta de uma peca invisivel chamada Base. Devolve os triangulos.
function M.montar(model)
	local base = model:FindFirstChild("Base")
	if not base then
		base = Instance.new("Part")
		base.Name, base.Size, base.Transparency, base.Anchored = "Base", Vector3.one * 0.1, 1, true
		base.CanCollide, base.CanTouch, base.CanQuery, base.CastShadow = false, false, false, false
		base.CFrame = CFrame.identity
		base.Parent = model
	end
	for _, piece in base:GetChildren() do
		piece:Destroy()
	end
	return M[model.Name]():montar(base, nil, "pedras/" .. model.Name)
end

return M
