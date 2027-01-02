-- As pecas do poder do Espinheiro: a raiz em espiral que se enrola no alvo, o arco que corre pelo chao, a garra, a teia de raizes rasteiras,
-- a rosa, os brotos da cura, e a folha, a petala e o torrao que voam. GeradorR6 monta ReplicatedStorage.PecasRaizes com elas; EfeitosRaizes copia
-- e anima. Destino: ServerStorage
-- Cada desenho fica em volta da origem, com o chao em y = 0; -Z e a frente.

local ServerStorage = game:GetService("ServerStorage")
local Malhas = require(ServerStorage.Malhas:Clone())
local T = {}
require(ServerStorage.ModelosConjuntos.Espinheiro:Clone())(T)
local mato = T.mato
local raiz, folha, flor, curva = mato.raiz, mato.folha, mato.flor, mato.curva

local V, UP, TAU = Vector3.new, Vector3.yAxis, math.pi * 2
local sin, cos = math.sin, math.cos
local EARTH = { Color3.fromRGB(84, 62, 46) }

local M = {}
-- a espiral: EfeitosRaizes a faz sair do chao girando como um parafuso, e para isso precisa destas medidas
M.ALTURA, M.VOLTAS = 4.7, 1.3

local function novo(seed)
	local d = Malhas.novo()
	d.cor = mato.pinta
	mato.semear(seed)
	return d
end
-- a raiz grossa, outra fina enrolada nela, um veio de seiva acesa e as folhas
local function grossa(d, points, r0, r1, o)
	raiz(d, points, r0, r1, { tinta = mato.BARK, lados = 8, passo = 2, espinhos = o.espinhos, longo = o.longo, centro = o.centro })
	local second, vein = {}, {}
	local n = #points * 2
	for i = 0, n do
		local t = i / n * 0.94
		local at = curva(points, t)
		local way = (curva(points, t + 0.02) - curva(points, math.max(0, t - 0.02))).Unit
		local x = way:Cross(UP)
		x = if x.Magnitude > 0.1 then x.Unit else V(1, 0, 0)
		local y = x:Cross(way)
		local a, thick = i * 1.25, (r0 + (r1 - r0) * t) * 1.05
		second[i + 1] = at + (x * cos(a) + y * sin(a)) * thick
		local out = at - o.centro
		out = (out - way * out:Dot(way)).Unit
		vein[i + 1] = at + (out + way:Cross(out) * 0.5 * sin(i * 1.1)).Unit * thick * 0.98
	end
	raiz(d, second, r0 * 0.36, r1 * 0.5, { lados = 5, passo = 2 })
	d:tubo(mato.GLOW, table.move(vein, math.floor(n * 0.25), n + 1, 1, {}), 0.032, { lados = 4, passo = 2 })
	for i, t in o.folhas or {} do
		local at = curva(points, t)
		local out = at - o.centro
		out = (out * V(1, 0.2, 1)).Unit
		local side = out:Cross(UP) * (if i % 2 == 0 then 1 else -1)
		folha(d, if i % 3 == 0 then mato.LEAF2 else mato.LEAF, at, at + (out * 0.5 + side * 0.5 + UP * 0.35) * 0.72, out + UP * 0.6, 0.2)
	end
end

local function espiral(seed, wide, thick)
	local d = novo(seed)
	local points = {}
	for i = 0, 16 do
		local t = i / 16
		local a, r = t * M.VOLTAS * TAU, wide * (1 - 0.14 * t) * (1 + 0.05 * sin(i * 2.3 + seed))
		points[i + 1] = V(sin(a) * r, t * M.ALTURA, cos(a) * r)
	end
	grossa(d, points, thick, 0.035, { espinhos = 13, longo = 0.36, centro = V(0, M.ALTURA * 0.5, 0), folhas = { 0.22, 0.4, 0.55, 0.7, 0.86 } })
	d:bola(mato.LIGHT, points[17], 0.15, nil, 0.7)
	return d
end
function M.espiral1()
	return espiral(3, 1.8, 0.4)
end
function M.espiral2()
	return espiral(8, 1.68, 0.31)
end

-- sai do chao e volta a entrar, como o lombo de uma cobra; comprido em Z (uns 4 studs)
function M.lombo()
	local d = novo(11)
	grossa(d, { V(0, -0.6, 2), V(0.16, 0.4, 1.35), V(-0.14, 1.02, 0.5), V(0.12, 1.06, -0.4), V(-0.16, 0.5, -1.3), V(0, -0.6, -2) }, 0.33, 0.22, { espinhos = 7, longo = 0.42, centro = V(0, -0.4, 0), folhas = { 0.26, 0.5, 0.74 } })
	for s = -1, 1, 2 do -- raizes finas que escorrem para os lados
		raiz(d, { V(0, 0.9, 0.4 * s), V(0.4 * s, 0.6, 0.5 * s), V(0.66 * s, 0.1, 0.7 * s), V(0.9 * s, -0.3, 0.8 * s) }, 0.12, 0.05, { lados = 5 })
	end
	return d
end

-- costela de raiz: nasce longe do meio e se curva para -Z
function M.garra()
	local d = novo(14)
	grossa(d, { V(0, -0.6, -0.1), V(0.08, 0.7, 0.34), V(-0.06, 1.8, 0.3), V(0.06, 2.7, -0.24), V(0, 3.1, -1) }, 0.34, 0.03, { espinhos = 7, longo = 0.4, centro = V(0, 1, -2), folhas = { 0.3, 0.6 } })
	d:bola(mato.LIGHT, V(0, 3.1, -1), 0.13, nil, 0.7)
	return d
end

-- raizes rasteiras, meio enterradas, abrindo do meio (raio de uns 4 studs)
function M.teia()
	local d = novo(19)
	local random = Random.new(5)
	for k = 1, 8 do
		local a, long = k / 8 * TAU + random:NextNumber(-0.2, 0.2), random:NextNumber(3, 4.3)
		local line = {}
		for i = 0, 5 do
			local f = i / 5
			local turn = a + 0.5 * f * sin(k * 2.1) + 0.14 * sin(i * 2.4 + k)
			line[i + 1] = V(sin(turn) * (0.5 + long * f), 0.14 * (1 - f) + 0.05 * sin(i * 2 + k), cos(turn) * (0.5 + long * f))
		end
		raiz(d, line, 0.26, 0.03, { tinta = mato.BARK, lados = 6, passo = 2, espinhos = 3, longo = 0.24, centro = V(0, -3, 0) })
		local from = line[3]
		local turn = a + (if k % 2 == 0 then 0.7 else -0.7)
		raiz(d, { from, from + V(sin(turn) * 0.7, 0.05, cos(turn) * 0.7), from + V(sin(turn * 1.05) * 1.5, -0.02, cos(turn * 1.05) * 1.5) }, 0.11, 0.02, { lados = 5 })
		if k % 2 == 0 then
			local out = (line[4] * V(1, 0, 1)).Unit
			for s = -1, 1, 2 do
				folha(d, if s > 0 then mato.LEAF else mato.LEAF2, line[4], line[4] + out * 0.4 + out:Cross(UP) * s * 0.45 + UP * 0.35, UP, 0.19)
			end
		end
	end
	return d
end

-- virada para -Z
function M.rosa()
	local d = novo(23)
	local front = V(0, 0, -1)
	for k = 1, 5 do
		local a = k / 5 * TAU + 0.3
		folha(d, if k % 2 == 0 then mato.LEAF2 else mato.LEAF, Vector3.zero, V(cos(a) * 0.86, sin(a) * 0.86, -0.12), front, 0.24)
	end
	flor(d, V(0, 0, -0.02), front, 0.66, { tinta = mato.ROSE, gira = 0.3, copa = 0.3, m = 4, miolo = false })
	flor(d, V(0, 0, -0.06), front, 0.5, { tinta = mato.ROSE, gira = 0.93, copa = 0.6, m = 4, miolo = false })
	flor(d, V(0, 0, -0.1), front, 0.3, { tinta = mato.ROSE, gira = 0.2, copa = 0.95, m = 3, miolo = false })
	d:bola(mato.GLOW, V(0, 0, -0.2), 0.24, nil, 1)
	d:bola(mato.LIGHT, V(0, 0, -0.3), 0.13, nil, 1)
	return d
end

-- os brotos da cura: um pe de flor branca e um tufo de capim com frutinhas
function M.broto1()
	local d = novo(31)
	for i, q in { { 0, 0, 0.78, 0.3 }, { 0.2, 0.1, 0.5, 0.22 }, { -0.17, 0.14, 0.4, 0.19 } } do
		local top = V(q[1] * 1.5, q[3], q[2] * 1.5)
		d:tubo(mato.LEAF2, { V(q[1] * 0.4, -0.1, q[2] * 0.4), V(q[1], q[3] * 0.5, q[2]), top }, { 0.03, 0.025, 0.02 }, { lados = 5 })
		flor(d, top, (UP + V(q[1], 0, q[2] - 0.3) * 1.2).Unit, q[4], { m = 3, copa = 0.36 })
		local a = i * 2.1
		folha(d, mato.LEAF, V(q[1] * 0.5, 0.06, q[2] * 0.5), V(q[1] * 0.5 + cos(a) * 0.36, 0.26, q[2] * 0.5 + sin(a) * 0.36), UP, 0.11)
	end
	return d
end
function M.broto2()
	local d = novo(37)
	for i = 1, 9 do
		local a, high = i * 2.4, 0.42 + 0.3 * math.abs(sin(i * 1.9))
		local out = V(cos(a), 0, sin(a))
		folha(d, if i % 2 == 0 then mato.LEAF else mato.LEAF2, out * 0.07 - UP * 0.08, out * (0.2 + 0.1 * (i % 3)) + UP * high, -out + UP * 0.3, 0.055, { m = 3 })
	end
	flor(d, V(0.06, 0.5, -0.05), (UP - V(0, 0, 0.5)).Unit, 0.2, { tinta = mato.ROSE, m = 3, copa = 0.5, miolo = mato.LIGHT })
	for i = 1, 3 do
		local a = i * 2.1 + 0.4
		d:bola(mato.BERRY, V(cos(a) * 0.2, 0.3 + 0.07 * i, sin(a) * 0.2), 0.11, nil, 0.7)
	end
	return d
end

function M.folha()
	local d = novo(41)
	folha(d, mato.LEAF, V(0, -0.28, 0), V(0, 0.28, 0), V(0, 0, 1), 0.15, { cai = 0.2 })
	return d
end
function M.petalaRosa()
	local d = novo(43)
	d:pano(mato.ROSE, 3, 3, function(u, v)
		local s = u * 2 - 1
		return V(s * 0.16 * sin(math.pi * (0.1 + 0.7 * v)), (v - 0.5) * 0.36, 0.12 * (v - 0.5) ^ 2 + 0.05 * s * s), 0.3 + 0.7 * v
	end, 0.01)
	return d
end
function M.torrao()
	local d = novo(47)
	d:bola(EARTH, Vector3.zero, 1, function(dir)
		return 1 + 0.9 * math.noise(dir.X * 2.3, dir.Y * 2.3 + 4, dir.Z * 2.3)
	end, 0.75, function(dir)
		return 0.6 + 0.4 * dir.Y
	end)
	return d
end

M.NOMES = { "espiral1", "espiral2", "lombo", "garra", "teia", "rosa", "broto1", "broto2", "folha", "petalaRosa", "torrao" } -- "petala" ja e a do gelo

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
	return M[model.Name]():montar(base, nil, "raizes/" .. model.Name)
end

return M
