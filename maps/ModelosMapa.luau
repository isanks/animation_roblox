-- Enfeites lisos dos andares: neve acumulada, pinheiros, pingentes, lanternas de pedra, telhados curvos, cordas e cristais.
-- Uso: Mapa.por("Neve:12:5:0.9:3", cframe, pai). O nome e a receita com as medidas; receitas iguais usam a mesma malha.
-- As malhas sao feitas por codigo e somem quando o lugar e salvo e reaberto: Mapa.refazer(pasta) as refaz no lugar (ver RefazMalhas).
-- Destino: ServerStorage

local AssetService = game:GetService("AssetService")
local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())

local V, rgb = Vector3.new, Color3.fromRGB
local TAU = math.pi * 2
local noise, clamp = math.noise, math.clamp
local Mat = Enum.Material

local SNOW = { rgb(232, 240, 252), Mat.SmoothPlastic, "Neve" }
local ICE = { rgb(168, 218, 250), Mat.Glass, "Gelo", 0.25 }
local STONE, STONE2 = { rgb(128, 134, 148), Mat.Slate, "Pedra" }, { rgb(92, 98, 112), Mat.Slate, "Base" }
local PINE, BARK = { rgb(38, 74, 62), Mat.SmoothPlastic, "Folha" }, { rgb(70, 50, 40), Mat.Wood, "Tronco" }

local R = {}

local function smooth(x)
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Neve:largura:fundo:altura:semente -- almofada irregular, mais fina nas bordas, que transborda um pouco. Base em y = 0
function R.Neve(d, w, l, h, seed)
	local n, m = clamp(math.ceil(w / 0.6), 5, 30), clamp(math.ceil(l / 0.6), 5, 24)
	local s = (seed or 1) * 7.3
	d:grade(SNOW, n, m, false, function(i, j)
		local u, v = i / n * 2 - 1, j / m * 2 - 1
		local edge = math.max(math.abs(u), math.abs(v))
		local body = (1 - math.abs(u) ^ 7) ^ 0.5 * (1 - math.abs(v) ^ 7) ^ 0.5
		local x, z = u * w / 2, v * l / 2
		local bump = 0.8 + 0.42 * noise(x * 0.33 + s, z * 0.33, s) + 0.16 * noise(x * 1.1, z * 1.1 + s, 3)
		local y = h * body * bump
		if edge > 0.999 then -- a borda desce, com pequenas linguas
			y = -0.16 - 0.3 * h * math.max(0, noise(x * 0.9 + s, z * 0.9, 9))
		end
		return V(x * (1 + 0.1 * h / w), y, z * (1 + 0.1 * h / l)), 0.84 + 0.16 * smooth(y / h)
	end, true)
end

-- Monte:raio:altura:semente -- monte de neve encostado em paredes e postes
function R.Monte(d, r, h, seed)
	local n, m = 18, 7
	local s = (seed or 1) * 5.1
	d:grade(SNOW, n, m, true, function(i, j)
		local a, t = i / n * TAU, j / m
		local wide = r * t * (1 + 0.3 * noise(math.cos(a) * 1.3 + s, math.sin(a) * 1.3, 2))
		local y = h * (1 - smooth(t)) * (1 + 0.25 * noise(math.cos(a) * t * 2 + s, math.sin(a) * t * 2, 7)) - 0.1 * t
		return V(math.cos(a) * wide, y, math.sin(a) * wide), 0.9 + 0.1 * (1 - t)
	end, false)
end

-- Pingentes:largura:quantos:comprimento:semente -- fileira pendurada em X
function R.Pingentes(d, w, count, long, seed)
	local random = Random.new(seed or 1)
	for i = 1, count do
		local x = ((i - 0.5 + random:NextNumber(-0.35, 0.35)) / count - 0.5) * w
		local l, r = long * random:NextNumber(0.3, 1) ^ 1.3, random:NextNumber(0.09, 0.17)
		local lean = random:NextNumber(-0.05, 0.05)
		d:tubo(ICE, { V(x, 0.1, 0), V(x + lean * 0.5, -l * 0.45, lean), V(x + lean, -l, lean) }, { r, r * 0.55, 0.005 }, { lados = 6, passo = 2 })
	end
end

-- Pinheiro:altura:semente -- camadas em estrela, com as pontas caidas de peso e neve por cima
function R.Pinheiro(d, high, seed)
	local random = Random.new(seed or 1)
	local wide = high * 0.27
	d:tubo(BARK, { V(0, -1, 0), V(0, high * 0.3, 0), V(0, high * 0.9, 0) }, { high * 0.03, high * 0.022, 0.03 }, { lados = 7, passo = 1 })
	local tiers, n = 7, 16
	for k = 0, tiers - 1 do
		local f = k / (tiers - 1)
		local r, top = wide * (1 - f) ^ 0.85 + high * 0.035, high * (0.34 + 0.66 * f)
		local drop, turn = high * (0.19 - 0.06 * f), random:NextNumber(0, TAU)
		local reach = {}
		for i = 0, n - 1 do
			reach[i] = if i % 2 == 0 then random:NextNumber(0.88, 1.12) else random:NextNumber(0.58, 0.72)
		end
		local tip = V(random:NextNumber(-0.15, 0.15), 0, random:NextNumber(-0.15, 0.15))
		local function at(i, t, lift, cut)
			local a = turn + i / n * TAU
			local q = r * t * (1 + (reach[i % n] - 1) * t) * cut
			local low = drop * (t ^ 0.85) * (if i % 2 == 0 then 1.12 else 0.9)
			return tip + V(math.cos(a) * q, top - low + lift * (1 - 0.75 * t), math.sin(a) * q)
		end
		d:grade(PINE, n, 4, true, function(i, j)
			if j == 4 then -- por baixo, de volta ao tronco
				return tip + V(0, top - drop * 0.62, 0), 0.3
			end
			local t = ({ [0] = 0.02, 0.4, 0.75, 1 })[j]
			return at(i, t, 0, 1), 0.5 + 0.5 * t
		end)
		-- a neve cobre o meio de cada galho e deixa a ponta verde
		d:grade(SNOW, n, 3, true, function(i, j)
			local t = ({ [0] = 0.02, 0.38, 0.68, 0.86 })[j]
			local patch = 0.9 + 0.2 * noise(i * 0.9, k * 2.3, (seed or 1) * 3.7)
			return at(i, t * patch, high * 0.016 * (if j == 3 then -0.4 else 1), 0.97), 0.86 + 0.14 * (1 - t)
		end)
	end
end

-- peca de torno em pe: lista de { altura, raio }, com `sides` lados
local function lathe(d, ink, cuts, sides, turn, tone)
	local last = #cuts
	d:grade(ink, sides, last + 1, true, function(i, j)
		local cut = cuts[clamp(j, 1, last)]
		local r = if j == 0 or j == last + 1 then 0 else cut[2]
		local a = (i + (turn or 0)) / sides * TAU
		return V(math.cos(a) * r, cut[1], math.sin(a) * r), tone and tone(j / last) or 1
	end)
end

-- Toro -- lanterna de pedra, 6.4 de altura; a janela do fogo fica entre 3.5 e 4.7
function R.Toro(d)
	lathe(d, STONE2, { { 0, 1.5 }, { 0.35, 1.5 }, { 0.5, 1.3 }, { 0.75, 1.15 }, { 0.95, 0.72 } }, 6, 0.5)
	lathe(d, STONE, { { 0.8, 0.62 }, { 1.1, 0.5 }, { 1.7, 0.44 }, { 1.85, 0.54 }, { 2, 0.44 }, { 2.7, 0.46 }, { 2.95, 0.6 } }, 18)
	lathe(d, STONE2, { { 2.9, 0.6 }, { 3.15, 1.15 }, { 3.4, 1.25 }, { 3.5, 1.2 } }, 6, 0.5)
	for i = 0, 5 do -- colunas da caixa do fogo
		local a = (i + 0.5) / 6 * TAU
		local at = V(math.cos(a) * 0.86, 0, math.sin(a) * 0.86)
		d:tubo(STONE, { at + V(0, 3.45, 0), at + V(0, 4.8, 0) }, 0.16, { lados = 6, passo = 1 })
	end
	-- telhado de seis pontas viradas para cima
	d:grade(STONE2, 24, 6, true, function(i, j)
		local a = i / 24 * TAU
		local corner = math.abs(math.cos(a * 3 + math.pi * 0.5)) ^ 3
		local t = ({ [0] = 0, 0.25, 0.55, 0.85, 1, 0.97, 0 })[j]
		local y = ({ [0] = 5.75, 5.6, 5.2, 4.86, 4.8, 4.62, 4.7 })[j]
		local r = 1.75 * t * (0.88 + 0.16 * corner)
		return V(math.cos(a) * r, y + (if j >= 3 and j <= 5 then 0.3 * corner else 0), math.sin(a) * r), if j >= 5 then 0.6 else 1
	end)
	lathe(d, STONE, { { 5.6, 0.3 }, { 5.75, 0.36 }, { 5.95, 0.34 }, { 6.2, 0.18 }, { 6.42, 0.02 } }, 12)
	d:grade(SNOW, 24, 4, true, function(i, j) -- neve no telhado
		local a = i / 24 * TAU
		local corner = math.abs(math.cos(a * 3 + math.pi * 0.5)) ^ 3
		local t = ({ [0] = 0.16, 0.3, 0.6, 0.84, 0.93 })[j]
		local y = ({ [0] = 5.86, 5.8, 5.42, 5.06, 4.86 })[j]
		local r = 1.75 * t * (0.88 + 0.14 * corner) * (1 + 0.08 * noise(math.cos(a) * 2, math.sin(a) * 2, j))
		return V(math.cos(a) * r, y + (if j >= 3 then 0.28 * corner else 0), math.sin(a) * r), 1
	end)
end

-- Telhado:largura:fundo:altura -- telhado de santuario: cumeeira em X, abas que descem e viram para cima nas pontas
function R.Telhado(d, w, l, h)
	local tile, edge = { rgb(58, 66, 84), Mat.Slate, "Telha" }, { rgb(150, 44, 38), Mat.Wood, "Beiral" }
	local function at(u, v, lift) -- u de -1 a 1 na largura, v de -1 a 1 no fundo
		local a = math.abs(v)
		local y = h * (1 - a) ^ 1.5 + 0.9 * (u * u) ^ 2 * a ^ 2 + 0.25 * a ^ 6
		return V(u * w / 2 * (0.84 + 0.16 * a), y + lift, v * l / 2)
	end
	d:grade(tile, 48, 20, false, function(i, j)
		local rib = math.abs(math.sin(i / 48 * math.pi * 24))
		return at(i / 48 * 2 - 1, j / 20 * 2 - 1, 0.5 + 0.1 * rib), 0.6 + 0.4 * rib
	end, true)
	d:grade(edge, 24, 20, false, function(i, j)
		return at((i / 24 * 2 - 1) * 0.985, (j / 20 * 2 - 1) * 0.985, 0), 0.75
	end, false)
	for s = -1, 1, 2 do -- bordas: beiral da frente e das laterais
		local front, side = {}, {}
		for i = 0, 12 do
			front[i + 1] = at(i / 12 * 2 - 1, s * 0.99, 0.28)
			side[i + 1] = at(s * 0.99, i / 12 * 2 - 1, 0.3)
		end
		d:tubo(edge, front, 0.3, { lados = 6, passo = 2 })
		d:tubo(edge, side, 0.34, { lados = 6, passo = 2 })
		-- neve em cada agua
		d:grade(SNOW, 30, 9, false, function(i, j)
			local u, t = i / 30 * 2 - 1, j / 9
			local thick = 0.55 * (1 - math.abs(u) ^ 8) ^ 0.5 * (1 - math.abs(2 * t - 1) ^ 6) ^ 0.5 * (0.8 + 0.7 * noise(u * 4, t * 3, s * 5))
			return at(u * 0.95, s * (0.08 + 0.84 * t), 0.56 + math.max(0, thick)), 1
		end, s > 0)
	end
	local ridge = {}
	for i = 0, 10 do
		local u = i / 10 * 2 - 1
		ridge[i + 1] = V(u * w / 2 * 0.86, h + 0.75 + 0.7 * u ^ 4, 0)
	end
	d:tubo(tile, ridge, 0.5, { lados = 8, passo = 2 })
	local cap = {}
	for i, p in ridge do
		cap[i] = p + V(0, 0.4, 0)
	end
	d:tubo(SNOW, cap, 0.42, { lados = 8, passo = 2, chato = 0.7 })
end

-- Corda:largura:barriga:grossura -- corda de palha torcida, com papeis brancos em raio
function R.Corda(d, w, belly, thick)
	local straw, paper = { rgb(206, 176, 116), Mat.Fabric, "Palha" }, { rgb(244, 244, 240), Mat.SmoothPlastic, "Papel" }
	local function at(t)
		return V((t - 0.5) * w, -belly * (1 - (2 * t - 1) ^ 2), 0)
	end
	for s = 0, 1 do
		local list, radii = {}, {}
		local n = math.ceil(w * 2.4)
		for i = 0, n do
			local t = i / n
			local fat = thick * (0.45 + 0.55 * math.sin(t * math.pi))
			local a = t * w * 1.7 / thick * 0.45 + s * math.pi
			list[i + 1], radii[i + 1] = at(t) + V(0, math.cos(a), math.sin(a)) * fat * 0.5, fat * 0.62
		end
		d:tubo(straw, list, radii, { lados = 7, passo = 2 })
	end
	for k = 1, 3 do
		local top = at(k / 4) + V(0, -thick * 0.6, 0)
		for i = 0, 3 do
			local x = top.X + (if i % 2 == 0 then 0 else 0.34)
			local y = top.Y - i * 0.5
			d:grade(paper, 1, 1, false, function(a, b)
				return V(x + (a - 0.5) * 0.56 + b * 0.1, y - b * 0.62, 0.02 * i)
			end, false)
			d:grade(paper, 1, 1, false, function(a, b)
				return V(x + (a - 0.5) * 0.56 + b * 0.1, y - b * 0.62, 0.02 * i)
			end, true)
		end
	end
end

-- Guirlanda:largura:barriga:semente -- ramos de pinheiro pendurados
function R.Guirlanda(d, w, belly, seed)
	local random = Random.new(seed or 1)
	local n = math.ceil(w * 3.2)
	for i = 0, n do
		local t = i / n
		local at = V((t - 0.5) * w, -belly * (1 - (2 * t - 1) ^ 2), 0)
		for _ = 1, 3 do
			local way = (random:NextUnitVector() + V(random:NextNumber(-1, 1), -0.2, 0)).Unit * random:NextNumber(0.3, 0.52)
			d:tubo(PINE, { at, at + way * 0.55, at + way }, { 0.1, 0.085, 0.01 }, { lados = 4, passo = 1, tom = function(x)
				return 0.55 + 0.45 * x
			end })
		end
	end
end

-- Pano:largura:altura:tiras -- cortina curta de loja, em tiras que ondulam
function R.Pano(d, w, h, strips, r, g, b)
	local cloth = { rgb(r or 46, g or 72, b or 132), Mat.Fabric, "Pano" }
	local each = w / strips
	for k = 0, strips - 1 do
		for _, flip in { false, true } do
			d:grade(cloth, 6, 5, false, function(i, j)
				local x, t = (k + i / 6 * 0.97) * each - w / 2, j / 5
				return V(x, -h * t, (0.1 + 0.16 * t) * math.sin(x * 2.6 + k * 1.3 + t) + 0.02 * k), 0.78 + 0.22 * math.sin(x * 2.6 + k * 1.3)
			end, flip)
		end
	end
end

-- Cristais:raio:altura:semente -- tufo de cristais de gelo de seis lados
function R.Cristais(d, r, h, seed)
	local random = Random.new(seed or 1)
	for i = 0, 6 do
		local a = i / 6 * TAU + random:NextNumber(-0.3, 0.3)
		local off = if i == 6 then 0 else r * random:NextNumber(0.45, 1)
		local tall = h * (if i == 6 then 1 else random:NextNumber(0.35, 0.75))
		local wide = tall * random:NextNumber(0.12, 0.17)
		d.giro = CFrame.new(math.cos(a) * off, -0.3, math.sin(a) * off) * CFrame.Angles(math.sin(a) * off / r * 0.5, random:NextNumber(0, 2), -math.cos(a) * off / r * 0.5)
		lathe(d, ICE, { { 0, wide * 0.8 }, { tall * 0.68, wide }, { tall, 0.02 } }, 6)
	end
	d.giro = CFrame.identity
end

-- Agulha:altura:semente -- lanca de gelo enorme que rompeu o chao, com outras menores encostadas
function R.Agulha(d, h, seed)
	local random = Random.new(seed or 1)
	for i = 0, 4 do
		local a = i / 4 * TAU + random:NextNumber(-0.4, 0.4)
		local tall = h * (if i == 0 then 1 else random:NextNumber(0.28, 0.62))
		local wide = tall * random:NextNumber(0.1, 0.13)
		local off = if i == 0 then 0 else h * 0.13
		d.giro = CFrame.new(math.cos(a) * off, -0.6, math.sin(a) * off) * CFrame.Angles(0.16 + math.sin(a) * off / h * 2, random:NextNumber(0, 2), -math.cos(a) * off / h * 2)
		lathe(d, ICE, { { 0, wide }, { tall * 0.3, wide * 1.12 }, { tall * 0.74, wide * 0.72 }, { tall, 0.03 } }, 6)
	end
	d.giro = CFrame.identity
end

-- Costela:altura:semente -- osso enorme que sai do chao e se curva para +X, com neve em cima
function R.Costela(d, h, seed)
	local s = (seed or 1) * 2.7
	local bone = { rgb(206, 208, 204), Mat.SmoothPlastic, "Osso" }
	local way, fat, cap, thin = {}, {}, {}, {}
	for i = 0, 12 do
		local t = i / 12
		local a = -0.5 + 2.35 * t
		local at = V(0.52 * h * (math.cos(0.5) - math.cos(a)) + 0.1 * noise(t * 5, s), h * 0.66 * (math.sin(a) + math.sin(0.5)), 0.03 * h * math.sin(t * 3 + s))
		way[i + 1], fat[i + 1] = at, h * (0.05 - 0.036 * t ^ 1.6) * (1 + 0.16 * noise(t * 8, s, 2))
		if i >= 4 and i <= 11 then
			table.insert(cap, at + V(0, fat[i + 1] * 0.75, 0))
			table.insert(thin, fat[i + 1] * 0.8 * math.sin((i - 3.4) / 8 * math.pi) + 0.02)
		end
	end
	d:tubo(bone, way, fat, { lados = 9, passo = 2, tom = function(t)
		return 0.62 + 0.38 * math.min(1, t * 3)
	end })
	d:tubo(SNOW, cap, thin, { lados = 7, passo = 2, chato = 0.7 })
end

-- Rocha:tamanho:semente -- pedra com neve no topo
function R.Rocha(d, size, seed)
	local s = (seed or 1) * 3.1
	local function shape(dir)
		return 1 + 0.5 * noise(dir.X * 1.4 + s, dir.Y * 1.4, dir.Z * 1.4) + 0.18 * noise(dir.X * 4, dir.Y * 4 + s, dir.Z * 4)
	end
	d:bola({ rgb(84, 90, 106), Mat.Slate, "Rocha" }, V(0, size * 0.22, 0), V(size * 1.25, size * 0.9, size), shape, 1.6, function(dir)
		return 0.72 + 0.28 * clamp(dir.Y + 0.5, 0, 1)
	end)
	d:grade(SNOW, 18, 5, true, function(i, j)
		local a, t = i / 18 * TAU, j / 5
		local b = math.pi / 2 - t * (0.95 + 0.3 * noise(math.cos(a) * 2 + s, math.sin(a) * 2, 1))
		local dir = V(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b))
		return V(0, size * 0.22, 0) + dir * shape(dir) * V(size * 1.25, size * 0.9, size) / 2 * (1 + 0.1 * (1 - t ^ 4)), 1
	end, false)
end

---------------------------------------------------------------- montagem

local Mapa = {}

local function draw(name)
	local words = string.split(name, ":")
	local recipe = table.remove(words, 1)
	local numbers = {}
	for i, w in words do
		numbers[i] = tonumber(w)
	end
	local d = Malhas.novo()
	R[recipe](d, table.unpack(numbers))
	return d
end

local ready = {}
-- modelo pronto de uma receita; fica guardado para copiar
local function template(name)
	if not ready[name] then
		local d, list = draw(name), {}
		for i, group in d.ordem do
			local ink = group.ink
			local mesh, center = Malhas.conteudo(group)
			local p = AssetService:CreateMeshPartAsync(mesh, { CollisionFidelity = Enum.CollisionFidelity.Box })
			p.Name, p.Color, p.Material, p.Transparency = ink[3] or "Peca", ink[1], ink[2], ink[4] or 0
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.CastShadow = p.Transparency < 0.2 and p.Size.Magnitude > 2
			p:SetAttribute("Receita", name .. "/" .. i)
			list[i] = { p, center }
		end
		ready[name] = list
	end
	return ready[name]
end

-- Poe uma receita no lugar. `o`: escala, cor (troca a da primeira peca). Devolve as pecas.
function Mapa.por(name, cf, parent, o)
	o = o or {}
	local k, out = o.escala or 1, {}
	for i, pair in template(name) do
		local p = pair[1]:Clone()
		p.Size *= k
		p.CFrame = cf * CFrame.new(pair[2] * k)
		p.Parent = parent
		out[i] = p
	end
	return out
end

-- Poe uma malha pronta do Roblox no lugar das que se perderam, ate `refazer` (ver RefazMalhas).
-- A peca Bloco fica guardada dentro deste modulo: criar uma na hora espera o Roblox, e alguem pode entrar nesse meio tempo.
function Mapa.limpar(root)
	local block = script:FindFirstChild("Bloco")
	if not block then
		block = AssetService:CreateMeshPartAsync(Content.fromUri("rbxasset://fonts/torso.mesh"), { CollisionFidelity = Enum.CollisionFidelity.Box })
		block.Name, block.Parent = "Bloco", script
	end
	for _, p in root:GetDescendants() do
		if p:IsA("MeshPart") and p:GetAttribute("Receita") then
			local size = p.Size
			p:ApplyMesh(block)
			p.Size = size
		end
	end
end

-- Devolve a malha a todas as pecas de `root`.
function Mapa.refazer(root)
	local waiting = {}
	for _, p in root:GetDescendants() do
		local key = p:IsA("MeshPart") and p:GetAttribute("Receita")
		if key then
			local list = waiting[key] or {}
			waiting[key] = list
			table.insert(list, p)
		end
	end
	local count = 0
	for key, list in waiting do
		local name, index = string.match(key, "^(.*)/(%d+)$")
		local fresh = template(name)[tonumber(index)][1]
		for _, p in list do
			local size = p.Size
			p:ApplyMesh(fresh)
			p.Size = size
			count += 1
		end
	end
	return count
end

return Mapa
