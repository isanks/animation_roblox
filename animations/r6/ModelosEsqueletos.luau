-- Desenho liso dos seis esqueletos, feito com Malhas: ossos torneados, costelas curvas, panos, elmos e armas. Destino: ServerStorage
-- vestir(modelo) tira as pecas "Osso" e desenha de novo, pelo nome do modelo. Medidas no espaco de cada membro: -Z e a frente.
-- O nome da tinta vira o atributo Parte, que os clientes conhecem (InvocadosVisual, EfeitosCova): "Nucleo" pulsa,
-- "Halo" e a casca de luz em volta dele, "Mandibula" bate, "Espada" some no Cortejo, "Flecha" aparece no tiro.

local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())
local Neon, Metal, Wood, Fabric = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Fabric
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

-- osso encardido, ferro velho e pano de mortalha; a sujeira e a luz da alma sao pintadas em cada ponto (ver `grime`)
local BONE, WORN, PIT = { rgb(158, 148, 120) }, { rgb(104, 95, 76) }, { rgb(12, 14, 14) }
local SOUL, HALO = { rgb(50, 235, 110), Neon, "Nucleo" }, { rgb(60, 235, 120), Neon, "Halo", 0.8 }
local Rusted = Enum.Material.CorrodedMetal
local IRON, RUST, EDGE = { rgb(118, 120, 122) }, { rgb(128, 82, 58), Rusted }, { rgb(160, 156, 146), Metal }
local LEATHER = { rgb(62, 46, 36) }
local SHROUD, GLOOM, HAIR = { rgb(146, 150, 128), Fabric }, { rgb(98, 104, 90), Fabric }, { rgb(128, 120, 102) }

local function at(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end
-- escurece perto das juntas, onde a luz nao chega
local function joint(t)
	return 0.68 + 0.32 * math.sin(PI * math.clamp(t, 0, 1)) ^ 0.6
end

local function bump(dir, x, y, z, wide)
	return math.exp(-((dir - V(x, y, z).Unit).Magnitude / wide) ^ 2)
end

local function skull(d, where, size, ink, detail, _, withJaw)
	Malhas.cranio(d, where, size, ink, { detalhe = detail, mandibula = withJaw })
end

-- Osso comprido: pontas largas com dois calombos, meio fino
local function bone(d, ink, from, to, r, bow)
	local way, side = (to - from), V(1, 0, 0)
	local mid = bow or V(0, 0, 0)
	d:tubo(ink, { from, from + way * 0.16, from + way * 0.5 + mid, to - way * 0.16, to }, { r, r * 0.66, r * 0.5, r * 0.62, r * 0.95 }, { lados = 10, tom = joint })
	for _, e in { from, to } do
		for s = -1, 1, 2 do
			d:bola(ink, e + side * s * r * 0.55, V(1.15, 1.3, 1.45) * r, nil, 0.75, function()
				return 0.82
			end)
		end
	end
end

-- Casca: pedaco de bola, para elmos, ombreiras e couracas. Angulos em graus: a = em volta (0 = frente), b = altura.
-- `edge(u)` encurta a borda de baixo.
local function shell(d, ink, where, size, a0, a1, b0, b1, edge, thick)
	d:pano(ink, 18, 9, function(u, v)
		local a = math.rad(a0 + (a1 - a0) * u)
		local low = b0 + (if edge then edge(u) else 0)
		local b = math.rad(low + (b1 - low) * v)
		return where * V(math.sin(a) * math.cos(b) * size.X, math.sin(b) * size.Y, -math.cos(a) * math.cos(b) * size.Z), 0.75 + 0.25 * v
	end, thick or 0.05)
end

local function rags(seed, deep)
	return function(u)
		return deep * (math.abs(math.sin(u * 7.3 + seed)) * 0.6 + math.abs(math.sin(u * 17.1 + seed * 2)) * 0.4)
	end
end

-- Pano que cai de `top(u)` ate `base(u)`, com ondas que crescem para baixo
local function cloth(d, ink, top, base, wave, folds)
	d:pano(ink, 22, 8, function(u, v)
		local p = top(u):Lerp(base(u), v)
		return p + V(0, 0, math.sin(u * folds * TAU) * wave * v), 0.95 - 0.35 * v - 0.14 * math.sin(u * folds * TAU)
	end, 0.035)
end

local function corpo()
	local limbs = {}
	return setmetatable({}, {
		__index = function(_, limb)
			if not limbs[limb] then
				limbs[limb] = Malhas.novo()
				limbs[limb].leve = true
			end
			return limbs[limb]
		end,
		__call = function()
			return limbs
		end,
	})
end

local function mirror(p, s)
	return V(p.X * s, p.Y, p.Z)
end

---------------------------------------------------------------- corpo comum

-- Mortalha: cai do pescoco sobre os ombros e se desfaz em tiras. `from` e `to` = volta coberta, em graus (180 = costas)
local function shroud(d, ink, seed, from, to, drop, tear, wide)
	local rag = rags(seed, tear)
	d:pano(ink, 46, 15, function(u, v)
		local a = math.rad(from + (to - from) * u)
		local s, low = math.min(1, v / 0.34), math.max(0, v - 0.34) / 0.66
		local fold = math.sin(a * 7 + seed) * 0.05 * v + math.sin(a * 3 + seed * 2) * 0.05 * low
		local r = (0.3 + 0.8 * math.sin(s * PI / 2) + 0.14 * low + fold) * (wide or 1)
		local long = drop + 0.3 * math.sin(a * 2 + seed) - rag(u)
		return V(math.sin(a) * r * 1.02, 1.26 - 0.32 * s ^ 2 - low * long, -math.cos(a) * r * 0.66 + 0.06), 0.95 - 0.35 * v - 0.2 * math.sin(a * 7 + seed)
	end, 0.03)
	local random = Random.new(seed)
	for _ = 1, 12 do -- fios soltos da barra
		local a = math.rad(random:NextNumber(from, to))
		local r, y, long = 1.16 * (wide or 1), 0.9 - drop * random:NextNumber(0.5, 0.85), random:NextNumber(0.35, 0.95)
		local x, z, sway = math.sin(a) * r, -math.cos(a) * r * 0.66 + 0.06, random:NextNumber(-0.1, 0.1)
		d:tubo(ink, { V(x, y + 0.2, z), V(x + sway, y - long * 0.5, z), V(x - sway * 0.5, y - long, z + sway) }, { 0.022, 0.016, 0.003 }, { lados = 5 })
	end
end

-- Trapos na bacia: duas camadas, uma tira comprida na frente e cordas
local function loin(d, seed, long)
	for i = 0, 1 do
		local rag = rags(seed + i * 3, 0.75)
		cloth(d, if i == 0 then GLOOM else SHROUD, function(u)
			local a = (u - 0.5) * 6.1 + i
			return V(math.sin(a) * (0.66 + i * 0.05), -0.62 - 0.06 * i, -math.cos(a) * (0.42 + i * 0.05))
		end, function(u)
			local a = (u - 0.5) * 6.1 + i
			local front = math.exp(-(a / 0.45) ^ 2) + math.exp(-((math.abs(a) - PI) / 0.5) ^ 2)
			return V(math.sin(a) * 0.84, (if i == 0 then -1.7 else -1.35) - long * front * (1 - i * 0.6) + rag(u), -math.cos(a) * 0.6)
		end, 0.05, 6)
	end
	for i = 0, 2 do
		d:tubo(LEATHER, (function()
			local list = {}
			for k = 0, 12 do
				local a = k / 12 * TAU
				list[k + 1] = V(math.sin(a) * 0.72, -0.62 - i * 0.1 + 0.12 * math.sin(a + i * 1.9), -math.cos(a) * 0.48)
			end
			return list
		end)(), 0.035, { lados = 6, passo = 2 })
	end
end

-- Flecha cravada: entra em `to`
local function stuck(d, from, to)
	local way = (from - to).Unit
	d:tubo(WORN, { to, from:Lerp(to, 0.5), from }, 0.026, { lados = 6, passo = 1 })
	local frame = CFrame.lookAt(from - way * 0.16, from + way)
	for k = 0, 2 do
		d:bola({ rgb(196, 192, 176) }, frame * CFrame.Angles(0, 0, k * TAU / 3) * CFrame.new(0, 0.07, 0), V(0.018, 0.15, 0.4), nil, 0.5)
	end
end

-- opts: t (grossura), osso, gasto, semBracos, semMaos, semCostelas, semCabeca, costelas (largura)
local function body(c, opts)
	local t, ink, worn = opts.t, opts.osso or BONE, opts.gasto or WORN
	local random = Random.new(opts.semente or 7)
	if not opts.semCabeca then
		Malhas.cranio(c.Head, CFrame.new(0, 0.1, 0), 1, ink, { detalhe = 3, mandibula = true })
	end
	local torso = c.Torso
	for i = -1, 8 do -- coluna em S, do pescoco a bacia
		local y = 1.05 - i * 0.235
		local z = 0.18 + 0.1 * math.sin(i * 0.75)
		torso:bola(ink, V(0, y, z), V(0.29 * t, 0.17, 0.3 * t), nil, 0.75, function(dir)
			return 0.7 + 0.3 * math.abs(dir.Y)
		end)
		torso:tubo(worn, { V(0, y, z + 0.1), V(0, y - 0.03, z + 0.25 * t), V(0, y - 0.15, z + 0.44 * t) }, { 0.06 * t, 0.045 * t, 0.006 }, { lados = 6, passo = 2 })
		for s = -1, 1, 2 do
			torso:tubo(worn, { V(0.06 * s, y, z), V(0.24 * s * t, y + 0.03, z + 0.06) }, { 0.045 * t, 0.012 }, { lados = 5, passo = 1 })
		end
	end
	if not opts.semCostelas then
		for i, wide in { 0.62, 0.78, 0.84, 0.82, 0.74, 0.6 } do
			wide *= opts.costelas or 1
			local y, r = 0.88 - i * 0.2, 0.05 * (0.4 + 0.6 * t)
			for s = -1, 1, 2 do
				local broken = (s == 1 and (i == 3 or i == 6)) or (s == -1 and i == 5) or random:NextNumber() < 0.1
				local sag = random:NextNumber(-0.04, 0.04)
				local points = { V(0.07, y + 0.12, 0.26), V(wide * 0.62, y + 0.17, 0.42 * t), V(wide, y + 0.01, 0.06), V(wide * 0.84, y - 0.19 + sag, -0.34 * t) }
				local radii = { r * 0.9, r * 1.15, r, r }
				if not broken then
					table.insert(points, V(0.34, y - 0.24 + i * 0.03 + sag, -0.5 * t))
					table.insert(points, V(0.06, y - 0.12 + i * 0.035, -0.5 * t))
					table.insert(radii, r * 0.9)
					table.insert(radii, r * 0.7)
				else
					radii[4] = 0.008
				end
				for k, p in points do
					points[k] = mirror(p, s)
				end
				torso:tubo(if random:NextNumber() < 0.35 then worn else ink, points, radii, { lados = 8, chato = 1.7, cima = V(0, 1, 0), tom = function(k)
					return 0.5 + 0.5 * k
				end })
			end
		end
		torso:tubo(ink, { V(0, 0.84, -0.44 * t), V(0, 0.42, -0.53 * t), V(0, 0.02, -0.5 * t), V(0, -0.22, -0.42 * t) }, { 0.11, 0.08, 0.075, 0.012 }, { lados = 10, chato = 0.55, cima = V(1, 0, 0) })
		-- a alma presa no peito, com dedos que tentam sair entre as costelas
		torso:chama(SOUL, CFrame.new(0, -0.2, -0.06), 0.9, 0.36, 0.07)
		torso:chama(HALO, CFrame.new(0, -0.3, -0.06), 1.2, 0.7, 0.09)
		for i = 0, 4 do
			local a = -1.3 + i * 0.65
			torso:tubo({ SOUL[1], Neon, "Halo", 0.5 }, { V(0, 0.1 + 0.08 * i, -0.08), V(math.sin(a) * 0.4, 0.05 + 0.1 * i, -0.1 - math.cos(a) * 0.3), V(math.sin(a) * 0.7, 0.25 + 0.1 * i, -0.06 - math.cos(a) * 0.5) }, { 0.06, 0.045, 0.003 }, { lados = 6 })
		end
	end
	for s = -1, 1, 2 do
		torso:tubo(ink, { V(0.08 * s, 0.86, -0.4 * t), V(0.42 * s, 1, -0.36 * t), V(0.8 * s, 0.94, -0.1), V(1.02 * s, 0.9, 0.05) }, { 0.075, 0.05, 0.058, 0.09 }, { lados = 8 })
		torso:bola(worn, at(0.55 * s, 0.48, 0.44 * t, -8, 24 * s, 12 * s), V(0.5, 0.86, 0.08), function(dir) -- escapula
			return if dir.Y < 0 then 1 + 0.34 * dir.Y * math.abs(dir.X) else 1
		end, 1)
		torso:bola(ink, at(0.4 * s, -0.76, 0.06, 18, -40 * s, -26 * s), V(0.68, 0.5, 0.11 * t), function(dir) -- bacia
			return 1 - 0.4 * bump(dir, -0.2 * s, 0.7, -0.4, 0.5)
		end, 1.5, function(dir)
			return 0.55 + 0.45 * math.abs(dir.X)
		end)
		torso:bola(ink, V(0.48 * s, -1, 0), V(0.24, 0.22, 0.28) * t, nil, 0.75)
	end
	torso:tubo(ink, { V(-0.24, -1, -0.2 * t), V(0, -1.07, -0.25 * t), V(0.24, -1, -0.2 * t) }, 0.065 * t, { lados = 8, passo = 3 })
	for i, limb in { "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local leg, s = i > 2, if i % 2 == 1 then -1 else 1
		if leg or not opts.semBracos then
			local d = c[limb]
			local x = if leg then 0 else -0.12 * s
			bone(d, ink, V(x, 0.86, 0), V(0, 0.1, 0), 0.135 * t, V(0.04 * s, 0, if leg then -0.06 else 0.05))
			for k = 0, 2 do -- tendoes de alma seguram a junta
				local a = k * TAU / 3 + i
				local px, pz = math.cos(a) * 0.13 * t, math.sin(a) * 0.13 * t
				d:tubo(SOUL, { V(px * 0.5, 0.3, pz * 0.5), V(px * 1.15, 0.03, pz * 1.15), V(-px * 0.6, -0.28, -pz * 0.6) }, { 0.006, 0.03 * t, 0.006 }, { lados = 6, passo = 3 })
			end
			if leg then
				d:bola(ink, V(0, 0.02, -0.14 * t), V(0.2, 0.24, 0.12) * t, nil, 0.75) -- patela
			else
				d:tubo(worn, { V(0, 0.02, 0.08 * t), V(0, 0.08, 0.17 * t), V(0, 0.14, 0.2 * t) }, { 0.07 * t, 0.05 * t, 0.006 }, { lados = 6, passo = 2 }) -- cotovelo
			end
			bone(d, ink, V(0.08 * s * t, -0.08, 0), V(0.05 * s * t, -0.76, 0), 0.09 * t, V(0.05 * s, 0, 0.02))
			d:tubo(worn, { V(-0.1 * s * t, -0.06, 0.02), V(-0.15 * s * t, -0.42, 0.02), V(-0.07 * s * t, -0.76, 0) }, { 0.055 * t, 0.036 * t, 0.05 * t }, { lados = 8, passo = 3, tom = joint })
			if leg then
				d:bola(ink, V(0, -0.86, 0.12 * t), V(0.22 * t, 0.22, 0.36 * t), nil, 0.75) -- calcanhar
				for k = -1.5, 1.5 do
					d:tubo(ink, { V(k * 0.05 * t, -0.8, 0), V(k * 0.1 * t, -0.85, -0.24 * t), V(k * 0.14 * t, -0.9, -0.48 * t) }, { 0.065 * t, 0.045 * t, 0.055 * t }, { lados = 7, passo = 3 })
					d:tubo(PIT, { V(k * 0.14 * t, -0.89, -0.48 * t), V(k * 0.155 * t, -0.88, -0.6 * t), V(k * 0.16 * t, -0.99, -0.74 * t) }, { 0.045 * t, 0.036 * t, 0.004 }, { lados = 6, passo = 3 }) -- garra
				end
			elseif not opts.semMaos then
				d:bola(ink, V(0, -0.84, 0), V(0.25, 0.18, 0.18) * t, nil, 0.75)
				for k = -1.5, 1.5 do
					local long = 1 + 0.12 * (1.5 - math.abs(k))
					d:tubo(ink, { V(k * 0.05 * t, -0.86, 0), V(k * 0.085 * t, -1.02 * long, -0.02 * t), V(k * 0.1 * t, -1.18 * long, -0.1 * t) }, { 0.045 * t, 0.03 * t, 0.036 * t }, { lados = 6, passo = 3 })
					d:tubo(PIT, { V(k * 0.1 * t, -1.17 * long, -0.1 * t), V(k * 0.1 * t, -1.27 * long, -0.18 * t), V(k * 0.09 * t, -1.34 * long, -0.32 * t) }, { 0.032 * t, 0.024 * t, 0.003 }, { lados = 6, passo = 3 })
				end
				d:tubo(ink, { V(-0.1 * s * t, -0.82, -0.02), V(-0.22 * s * t, -0.97, -0.1 * t), V(-0.2 * s * t, -1.12, -0.24 * t) }, { 0.045 * t, 0.034 * t, 0.006 * t }, { lados = 6, passo = 3 })
			end
		end
	end
end

-- Encardido: manchas escuras e limo, e o verde da alma que bate no osso perto dela
local function grime(d)
	local lamps = {}
	for _, group in d.ordem do
		if group.ink[2] == Neon and group.ink[3] == "Nucleo" then
			for i = 1, #group.points, 46 do
				table.insert(lamps, group.points[i])
			end
		end
	end
	local step = math.max(1, #lamps // 36)
	return function(p, tone, base)
		local big = math.noise(p.X * 1.9 + 3, p.Y * 1.9, p.Z * 1.9)
		local fine = math.noise(p.X * 7, p.Y * 5 + 9, p.Z * 7)
		local dirt = math.clamp(0.82 + big * 0.75 + fine * 0.45, 0.3, 1.08) * tone
		local r, g, b = base.R * dirt, base.G * dirt, base.B * dirt
		if base == IRON[1] then -- ferrugem que come o aco em manchas
			local rust = math.clamp(0.35 + big * 1.5 + fine * 1.1, 0, 0.95)
			r, g, b = r + (0.4 * tone - r) * rust, g + (0.2 * tone - g) * rust, b + (0.1 * tone - b) * rust
		end
		local moss = math.clamp((-big - fine * 0.5) * 2.2, 0, 0.5) * tone
		r, g, b = r + (0.1 - r) * moss, g + (0.17 - g) * moss, b + (0.09 - b) * moss
		local lit = 0
		for i = 1, #lamps, step do
			local far = (lamps[i] - p).Magnitude
			if far < 0.75 then
				lit = math.max(lit, (1 - far / 0.75) ^ 2)
			end
		end
		lit *= 0.25 + 0.75 * tone
		return Color3.new(math.min(1, r + 0.04 * lit), math.min(1, g + 0.5 * lit), math.min(1, b + 0.14 * lit))
	end
end

local M = { cranio = skull } -- o cajado do necromante usa o mesmo cranio

---------------------------------------------------------------- Guerreiro: elmo com mascara, cabelo ralo, mortalha e um facao maior que ele
function M.Guerreiro()
	local c = corpo()
	body(c, { t = 0.86, semente = 3 })
	local head = c.Head
	local function around(a, y, k) -- ponto na borda do elmo
		return V(math.sin(a) * 0.61 * k, y, -math.cos(a) * 0.73 * k)
	end
	shell(head, IRON, CFrame.new(0, 0.1, 0), V(0.61, 0.68, 0.73), 0, 360, 10, 90, nil, 0.05)
	local rim = {}
	for i = 0, 16 do
		local a = i / 16 * TAU
		rim[i + 1] = around(a, 0.24 - 0.04 * math.cos(a), 1)
	end
	head:tubo(RUST, rim, 0.062, { lados = 8, passo = 2, chato = 1.5, cima = V(0, 1, 0) })
	for k = 0, 1 do -- cintas em cruz
		local list = {}
		for i = 0, 10 do
			local b = i / 10 * PI
			list[i + 1] = V(if k == 1 then math.cos(b) * 0.63 else 0, 0.16 + math.sin(b) * 0.66, if k == 0 then -math.cos(b) * 0.75 else 0)
		end
		head:tubo(RUST, list, 0.05, { lados = 8, chato = 0.6, cima = if k == 0 then V(1, 0, 0) else V(0, 0, 1) })
		for i = 1, 9 do
			head:bola(EDGE, list[i + 1] * 1.05, 0.07, nil, 0.5)
		end
	end
	for s = -1, 1, 2 do -- mascara: aro em volta de cada olho
		local list = {}
		for i = 0, 10 do
			local a = i / 10 * TAU
			list[i + 1] = V((0.215 + math.cos(a) * 0.185) * s, 0.07 + math.sin(a) * 0.15 + math.cos(a) * 0.05, -0.68 + 0.12 * (0.5 + 0.5 * math.cos(a)))
		end
		head:tubo(IRON, list, 0.042, { lados = 7 })
	end
	head:tubo(IRON, { V(0, 0.3, -0.76), V(0, 0.08, -0.77), V(0, -0.16, -0.74), V(0, -0.24, -0.7) }, { 0.07, 0.055, 0.06, 0.01 }, { lados = 8, chato = 0.6, cima = V(1, 0, 0) })
	head:tubo(SOUL, { V(0.26, 0.66, -0.42), V(0.34, 0.5, -0.5), V(0.28, 0.38, -0.62), V(0.38, 0.28, -0.6) }, { 0.004, 0.028, 0.022, 0.004 }, { lados = 6 }) -- rachadura do elmo
	local random = Random.new(4)
	for i = 0, 21 do -- cabelo ralo que escorre por baixo do elmo
		local a = math.rad(58 + 244 * i / 21)
		local from, long, sway = around(a, 0.2, 0.96), random:NextNumber(0.55, 1.25), random:NextNumber(-0.12, 0.12)
		head:tubo(HAIR, { from, from + V(math.sin(a) * 0.05, -long * 0.35, 0), from + V(math.sin(a) * 0.02 + sway, -long * 0.7, sway), from + V(sway * 1.6, -long, sway) }, { 0.035, 0.03, 0.018, 0.002 }, { lados = 5 })
	end
	local torso = c.Torso
	shroud(torso, GLOOM, 5, 34, 326, 1.5, 1)
	shroud(torso, SHROUD, 2, 70, 350, 0.9, 0.7, 1.05)
	loin(torso, 2, 0.55)
	stuck(torso, V(0.62, 1.5, 1.35), V(0.3, 0.55, 0.3))
	stuck(torso, V(-0.25, 1.05, 1.6), V(-0.15, 0.3, 0.35))
	for i = 0, 6 do -- faixas no antebraco
		c["Left Arm"]:argola(SHROUD, at(0, -0.2 - i * 0.07, 0, 90 + 14 * math.sin(i * 2), 0, 12 * math.cos(i * 3)), 0.135, 0.034, 12)
	end
	cloth(c["Left Arm"], GLOOM, function(u)
		return V(0.12 - 0.24 * u, -0.6, 0.12)
	end, function(u)
		return V(0.18 - 0.36 * u, -1.25 + rags(8, 0.5)(u), 0.2)
	end, 0.04, 2)
	-- facao: cabo comprido enfaixado, lamina larga e comida, e a alma vazando pela rachadura
	local d = c["Right Arm"]
	local steel, wrap = { rgb(140, 138, 134), Rusted, "Espada" }, { rgb(86, 76, 60), Fabric, "Espada" }
	local dark, glow = { RUST[1], Metal, "Espada" }, { SOUL[1], Neon, "Espada" }
	d.giro = CFrame.new(0, -0.9, 0)
	local line, radii = {}, {}
	for i = 0, 18 do
		line[i + 1], radii[i + 1] = V(0, 0.03 * math.sin(i * 0.3), 1.05 - i * 0.092), if i % 2 == 0 then 0.095 else 0.122
	end
	d:tubo(wrap, line, radii, { lados = 10, tom = function(k)
		return 0.6 + 0.4 * math.sin(k * PI * 9) ^ 2
	end })
	d:bola(dark, at(0, 0.06, 1.18, 20), V(0.3, 0.36, 0.3), function(dir)
		return 1 + 0.15 * math.sin(dir.Y * 5 + dir.X * 4)
	end, 1)
	d:argola(dark, CFrame.new(0, 0, -0.62), 0.15, 0.06, 14)
	d:folha(steel, 0.17, { { 0.55, 0.13 }, { 1, 0.17 }, { 1.9, 0.2 }, { 2.05, 0.1, true }, { 2.2, 0.21 }, { 3, 0.25 }, { 3.8, 0.16 }, { 4.35, -0.08 }, { 4.75, -0.5 } },
		{ { 0.55, -0.14 }, { 0.85, -0.32 }, { 1.3, -0.36 }, { 1.4, -0.22, true }, { 1.52, -0.38 }, { 2.3, -0.46 }, { 2.52, -0.48 }, { 2.62, -0.28, true }, { 2.76, -0.5 }, { 3.3, -0.62 }, { 3.45, -0.5, true }, { 3.56, -0.66 }, { 4.1, -0.7 }, { 4.75, -0.5 } },
		{ chanfro = 0.17, passos = 90, tom = function(_, v)
			return 0.7 + 0.3 * math.abs(2 * v - 1)
		end })
	for s = -1, 1, 2 do
		d:tubo(glow, { V(0.085 * s, -0.1, -0.9), V(0.088 * s, -0.16, -1.5), V(0.088 * s, -0.06, -2), V(0.088 * s, -0.2, -2.6), V(0.088 * s, -0.12, -3.2), V(0.08 * s, -0.3, -3.9) }, { 0.004, 0.03, 0.022, 0.032, 0.022, 0.003 }, { lados = 6 })
		d:tubo(glow, { V(0.088 * s, -0.2, -2.6), V(0.088 * s, -0.3, -2.62) }, { 0.026, 0.01 }, { lados = 6, passo = 1 })
	end
	d.giro = CFrame.identity
	return c
end

---------------------------------------------------------------- Arqueiro: capuz fundo, manto rasgado, aljava e um arco feito de costelas
function M.Arqueiro()
	local c = corpo()
	local green, dark = { rgb(96, 110, 90), Fabric }, { rgb(66, 76, 66), Fabric }
	body(c, { t = 0.78, semente = 5 })
	local head = c.Head
	-- capuz: bola aberta na frente que escorre numa ponta para tras
	head:pano(green, 26, 14, function(u, v)
		local a = math.rad(42 + 276 * u)
		local b = math.rad(-62 + 152 * v)
		local back = math.max(0, -math.cos(a) * math.cos(b) * -1)
		local lip = math.exp(-((u - 0.5) * 2.1) ^ 8)
		local wide = 0.8 + (1 - lip) * 0.05 + (if b < 0 then -b * 0.08 else 0)
		local p = V(math.sin(a) * math.cos(b) * wide, math.sin(b) * 0.86 + 0.08, -math.cos(a) * math.cos(b) * (wide + 0.06))
		if v > 0.55 then -- puxa o alto para a frente
			p += V(0, 0, -0.3 * (v - 0.55) * (1 - u * 0))
		end
		local tail = math.exp(-((a - PI) / 0.5) ^ 2 - ((b - 0.6) / 0.42) ^ 2)
		return p + V(0, -0.1, 0.75) * tail + V(0, 0, 0.02 * math.sin(a * 9)) * back, 0.62 + 0.38 * v
	end, 0.06)
	head:tubo(dark, { V(0.5, -0.66, -0.52), V(0.62, -0.1, -0.66), V(0.5, 0.52, -0.78), V(0, 0.84, -0.84), V(-0.5, 0.52, -0.78), V(-0.62, -0.1, -0.66), V(-0.5, -0.66, -0.52) }, { 0.06, 0.08, 0.09, 0.1, 0.09, 0.08, 0.06 }, { lados = 8 })
	local torso = c.Torso
	-- gola e manto em duas camadas
	for i = 0, 1 do
		local rag = rags(3 + i * 2, if i == 0 then 1.5 else 0.8)
		cloth(torso, if i == 0 then green else dark, function(u)
			local a = (u - 0.5) * 3.9
			return V(math.sin(a) * (1.02 - i * 0.1), 1.06 - 0.12 * math.abs(math.sin(a)) + i * 0.04, math.cos(a) * 0.5 + 0.04)
		end, function(u)
			local a = (u - 0.5) * 3.9
			return V(math.sin(a) * (1.22 + i * 0.08), (if i == 0 then -2.15 else -0.35) + rag(u), math.cos(a) * 0.72 + (if i == 0 then 0.55 else 0.34))
		end, 0.08, 7)
	end
	torso:tubo(dark, { V(-0.7, 0.98, 0.35), V(-0.78, 1, -0.2), V(-0.3, 0.92, -0.52), V(0.3, 0.92, -0.52), V(0.78, 1, -0.2), V(0.7, 0.98, 0.35) }, { 0.12, 0.15, 0.14, 0.14, 0.15, 0.12 }, { lados = 10 })
	loin(torso, 6, 0.4)
	stuck(torso, V(-0.9, 1.2, -1.2), V(-0.4, 0.5, -0.35))
	-- aljava atravessada, com flechas de alma
	torso.giro = at(0.15, 0.3, 1.02, -8, 0, -26)
	torso:tubo(LEATHER, { V(0, -0.85, 0), V(0, -0.4, 0), V(0, 0.3, 0), V(0, 0.72, 0) }, { 0.17, 0.22, 0.25, 0.29 }, { lados = 14 })
	for _, y in { -0.55, 0.1, 0.72 } do
		torso:argola(BONE, CFrame.new(0, y, 0) * CFrame.Angles(PI / 2, 0, 0), 0.25 + y * 0.04, 0.045, 18)
	end
	for i = 0, 4 do
		local a = i / 5 * TAU
		local x, z = math.cos(a) * 0.13, math.sin(a) * 0.13
		torso:tubo(WORN, { V(x, 0.5, z), V(x * 1.5, 1.35, z * 1.5) }, 0.025, { lados = 6, passo = 1 })
		for k = 0, 1 do
			torso.giro = at(0.15, 0.3, 1.02, -8, 0, -26) * CFrame.new(x * 1.45, 1.2, z * 1.45) * CFrame.Angles(0, k * PI / 2 + i, 0)
			torso:bola(SOUL, V(0, 0.05, 0), V(0.2, 0.44, 0.025), nil, 0.75)
		end
		torso.giro = at(0.15, 0.3, 1.02, -8, 0, -26)
	end
	torso.giro = CFrame.identity
	-- arco em pe quando o braco aponta: tres costelas trancadas de cada lado
	local bow = c["Left Arm"]
	for s = -1, 1, 2 do
		local line = { V(0, -1.1, 0), V(0, -1.3, -0.45 * s), V(0, -1.26, -1.05 * s), V(0, -0.96, -1.62 * s), V(0, -0.5, -2.02 * s), V(0, -0.42, -2.42 * s), V(0, -0.6, -2.68 * s) }
		bow:tubo(BONE, line, { 0.13, 0.15, 0.125, 0.1, 0.075, 0.06, 0.01 }, { lados = 10 })
		local thin = {}
		for i, p in line do
			thin[i] = p + V(0.11 * math.sin(i * 2.1), -0.09, 0.02)
		end
		bow:tubo(WORN, thin, { 0.05, 0.06, 0.06, 0.05, 0.04, 0.02, 0.01 }, { lados = 7 })
		bow:tubo(SOUL, { V(0, -1.17, -0.4 * s), V(0, -1.12, -1.02 * s), V(0, -0.84, -1.52 * s) }, { 0.02, 0.06, 0.015 }, { lados = 8 })
		for i = 0, 2 do -- pontas de costela para fora
			local f = 0.55 + i * 0.42
			bow:tubo(WORN, { V(0, -1.28 + i * 0.12, -f * s), V(0, -1.48 + i * 0.13, -(f + 0.16) * s), V(0, -1.6 + i * 0.17, -(f + 0.42) * s) }, { 0.075, 0.05, 0.006 }, { lados = 7, passo = 3 })
		end
		bow:tubo({ rgb(170, 255, 205), Neon }, { V(0, -0.5, 0), V(0, -0.48, -1 * s), V(0, -0.47, -2.05 * s) }, 0.018, { lados = 5, passo = 1 })
	end
	-- a flecha e uma costela acesa; so aparece enquanto ele puxa a corda
	bow:tubo({ BONE[1], nil, "Flecha", 1 }, { V(0, -0.46, 0), V(0.06, -1.1, 0), V(0.05, -1.7, 0), V(0, -2.2, 0) }, { 0.045, 0.06, 0.055, 0.03 }, { lados = 8 })
	bow:tubo({ SOUL[1], Neon, "Flecha", 1 }, { V(0, -1.95, 0), V(0, -2.2, 0), V(0, -2.75, 0) }, { 0.05, 0.13, 0.006 }, { lados = 8 })
	bow:tubo(LEATHER, { V(0, -1.12, 0.28), V(0, -1.1, 0), V(0, -1.12, -0.28) }, { 0.15, 0.17, 0.15 }, { lados = 10 })
	return c
end

---------------------------------------------------------------- Escudeiro: elmo fechado com chifres, couraca e um portao como escudo
function M.Escudeiro()
	local c = corpo()
	body(c, { t = 0.96, semente = 11 })
	local head = c.Head
	-- elmo de guerra aberto num T: a caveira olha de dentro. Um chifre inteiro, o outro quebrado
	shell(head, IRON, CFrame.new(0, 0.1, 0), V(0.66, 0.74, 0.77), 0, 360, 15, 90, nil, 0.06)
	shell(head, IRON, CFrame.new(0, 0.1, 0), V(0.66, 0.74, 0.77), 44, 316, -58, 17, function(u)
		return 10 * math.sin(u * 9) ^ 2
	end, 0.06)
	for s = -1, 1, 2 do -- face: bochecha que desce em ponta
		head:tubo(EDGE, { V(0.06 * s, 0.3, -0.79), V(0.3 * s, 0.34, -0.72), V(0.49 * s, 0.26, -0.58), V(0.47 * s, 0, -0.6), V(0.33 * s, -0.2, -0.68), V(0.3 * s, -0.5, -0.56), V(0.22 * s, -0.8, -0.46) }, { 0.05, 0.06, 0.055, 0.05, 0.055, 0.05, 0.008 }, { lados = 7 })
		for i = 0, 5 do
			local a = (0.9 + i * 0.4) * s
			head:bola(EDGE, V(math.sin(a) * 0.69, 0.3, -math.cos(a) * 0.8), 0.09, nil, 0.5)
		end
		local horn = { V(0.58 * s, 0.4, 0), V(0.95 * s, 0.4, -0.05), V(1.24 * s, 0.66, -0.2), V(1.28 * s, 1.1, -0.42), V(1.06 * s, 1.56, -0.62) }
		local radii = { 0.17, 0.165, 0.13, 0.08, 0.006 }
		if s == 1 then
			horn, radii = { horn[1], horn[2], V(1.12, 0.5, -0.12) }, { 0.17, 0.165, 0.14 }
		end
		head:tubo(WORN, horn, radii, { lados = 10, tom = function(k)
			return 0.72 + 0.28 * k + 0.1 * math.sin(k * 60)
		end })
		head:argola(RUST, CFrame.new(0.7 * s, 0.4, -0.01) * CFrame.Angles(0, PI / 2, 0), 0.17, 0.05, 14)
	end
	for i = 0, 2 do -- lascas do chifre quebrado
		local a = i * TAU / 3
		head:tubo(WORN, { V(1.06, 0.47 + 0.07 * math.sin(a), -0.1 + 0.07 * math.cos(a)), V(1.2 + 0.05 * i, 0.55 + 0.09 * math.sin(a), -0.14 + 0.09 * math.cos(a)) }, { 0.07, 0.005 }, { lados = 6, passo = 1 })
	end
	head:tubo(IRON, { V(0, 0.34, -0.83), V(0, 0.08, -0.82), V(0, -0.2, -0.78), V(0, -0.3, -0.72) }, { 0.08, 0.06, 0.07, 0.01 }, { lados = 8, chato = 0.6, cima = V(1, 0, 0) })
	head:tubo(EDGE, { V(0, 0.34, -0.8), V(0, 0.74, -0.52), V(0, 0.9, 0), V(0, 0.72, 0.56), V(0, 0.2, 0.84) }, { 0.05, 0.09, 0.11, 0.09, 0.03 }, { lados = 8 }) -- crista
	local torso = c.Torso
	-- couraca arrombada: falta um pedaco, e as costelas aparecem com a alma dentro
	shell(torso, IRON, CFrame.new(0, 0.3, 0.02), V(1.02, 0.84, 0.72), -96, 4, -30, 62, function(u)
		return -14 * math.sin(u * PI) + 9 * math.sin(u * 23)
	end, 0.07)
	shell(torso, IRON, CFrame.new(0, 0.3, 0.02), V(1.02, 0.84, 0.72), 4, 78, 24, 62, function(u)
		return -50 * (1 - u) ^ 3 + 11 * math.sin(u * 19)
	end, 0.07)
	torso:tubo(RUST, { V(-0.98, 0.72, 0.08), V(-0.7, 0.98, -0.26), V(-0.3, 0.92, -0.52), V(0.06, 0.84, -0.6), V(0.4, 0.94, -0.46), V(0.76, 0.98, -0.18), V(0.98, 0.72, 0.08) }, 0.065, { lados = 8 })
	for i = 0, 2 do -- tres garras rasgaram o peito
		torso:tubo(SOUL, { V(-0.86 + i * 0.2, 0.62, -0.56 - i * 0.07), V(-0.62 + i * 0.2, 0.3, -0.72 - i * 0.04), V(-0.5 + i * 0.2, -0.04, -0.68 - i * 0.02) }, { 0.004, 0.04, 0.004 }, { lados = 6 })
	end
	for i = 0, 1 do -- cintas de couro
		torso:tubo(LEATHER, { V(-0.76, 0.8 - i * 0.5, -0.42), V(0, 0.34 - i * 0.5, -0.76 + i * 0.1), V(0.7, -0.1 - i * 0.34, -0.5) }, 0.06, { lados = 7, chato = 0.5, cima = V(0, 1, 0) })
	end
	shroud(torso, GLOOM, 9, 84, 276, 2.2, 1.3, 1.06)
	for s = -1, 1, 2 do
		shell(torso, RUST, CFrame.new(0, -1.02, 0) * CFrame.Angles(0, math.rad(-62 * s), 0), V(0.5, 0.72, 0.82), -30, 30, -56, 30, function(u)
			return 12 * math.sin(u * 11 + s)
		end, 0.06)
		local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
		shell(leg, IRON, CFrame.new(0, -0.42, 0.02), V(0.22, 0.5, 0.26), -100, 100, -62, 70, function(u)
			return 9 * math.sin(u * 13 + s)
		end, 0.05) -- caneleira
	end
	-- ombreira so do lado do escudo, com espinhos; no outro ombro sobrou o osso e uma tira de pano
	local arm = c["Left Arm"]
	for i = 0, 2 do
		shell(arm, if i == 1 then RUST else IRON, at(-0.02 - i * 0.07, 0.72 - i * 0.24, 0, 0, 0, 12 + i * 9), V(0.62 - i * 0.05, 0.5, 0.62 - i * 0.05), 0, 360, 8, 90, function(u)
			return 6 * math.sin(u * 31 + i)
		end, 0.06)
	end
	for i = -1, 1 do
		arm:tubo(BONE, { V(-0.1, 1.1, i * 0.3), V(-0.3, 1.38, i * 0.36), V(-0.34, 1.78 - math.abs(i) * 0.2, i * 0.46) }, { 0.12, 0.085, 0.006 }, { lados = 8 })
	end
	cloth(c["Right Arm"], SHROUD, function(u)
		local a = u * TAU
		return V(0.24 * math.cos(a) - 0.05, 0.86, 0.24 * math.sin(a))
	end, function(u)
		local a = u * TAU
		return V(0.3 * math.cos(a) - 0.05, -0.3 + rags(4, 0.7)(u), 0.3 * math.sin(a))
	end, 0.04, 3)
	loin(torso, 9, 0.35)
	stuck(torso, V(-0.5, 1.45, 1.5), V(-0.3, 0.5, 0.4))
	-- escudo oval de tabuas lascadas, uma partida, com flechas cravadas. Encara -Y do braco; f vai para o alto dele
	local d = c["Left Arm"]
	local oak, wood = { rgb(92, 76, 56), Wood }, { rgb(66, 54, 42), Wood }
	local face = CFrame.new(0, -1.25, 0) * CFrame.Angles(0, 0, PI / 2)
	local random = Random.new(21)
	for i = -3, 3 do
		local y = i * 0.385
		local high = 2.3 * math.sqrt(1 - (math.abs(y) / 1.52) ^ 2)
		d.giro = face * CFrame.new(0.035 * i * i, 0, 0) * CFrame.Angles(0, 0, -0.05 * i)
		local function plank(f0, f1, rough0, rough1) -- pontas lascadas em dentes
			local hi, lo = { { f0 + random:NextNumber(0, 0.22) * rough0, y + 0.06 } }, { { f0, y - 0.04 } }
			table.insert(hi, { f0 + 0.2, y + 0.18, true })
			table.insert(lo, { f0 + 0.14 + 0.12 * rough0, y - 0.18, true })
			if i == 1 or i == -2 then -- talho de machado na borda
				local f = (f0 + f1) / 2 + random:NextNumber(-0.3, 0.3)
				table.insert(hi, { f - 0.16, y + 0.18, true })
				table.insert(hi, { f, y + 0.04, true })
				table.insert(hi, { f + 0.1, y + 0.18, true })
			end
			table.insert(hi, { f1 - 0.16 - 0.1 * rough1, y + 0.18, true })
			table.insert(lo, { f1 - 0.22, y - 0.18, true })
			table.insert(hi, { f1, y + 0.03 })
			table.insert(lo, { f1, y - 0.07 })
			d:folha(if i % 2 == 0 then oak else wood, 0.17, hi, lo, { chanfro = 0.03, passos = 26, tom = function(f, v)
				return 0.74 + 0.26 * math.sin(v * 17 + math.sin(f * 9 + i) * 2)
			end })
		end
		if i == 2 then
			plank(-high, -0.25, 0.5, 1)
			plank(0.62, high, 1, 0.5)
		else
			plank(-high + random:NextNumber(0, 0.2), high - random:NextNumber(0, 0.2), 0.5, 0.5)
		end
	end
	d.giro = face
	local function oval(a, k) -- f e y na borda
		return V(0.3, math.sin(a) * 1.4 * k, -math.cos(a) * 2.24 * k)
	end
	for _, arc in { { 0.5, 2.5 }, { 3.4, 5.5 } } do -- o que sobrou do aro
		local rim = {}
		for i = 0, 10 do
			local a = arc[1] + (arc[2] - arc[1]) * i / 10
			rim[i + 1] = oval(a, 1) - V(0.3 - 0.26 * math.sin(a) ^ 2, 0, 0)
		end
		d:tubo(RUST, rim, 0.085, { lados = 8, passo = 3 })
	end
	for s = -1, 1, 2 do -- travas em X
		d:tubo(IRON, { V(0.1, 1.05 * s, 1.35), V(-0.13, 0.5 * s, 0.66), V(-0.17, 0, 0), V(-0.13, -0.5 * s, -0.66), V(0.1, -1.05 * s, -1.35) }, 0.07, { lados = 8, chato = 0.6, cima = V(1, 0, 0) })
		for i = -2, 2 do
			if i ~= 0 then
				d:bola(EDGE, V(-0.2 + 0.05 * math.abs(i), 0.45 * i * s, 0.58 * i), 0.13, nil, 0.5)
			end
		end
	end
	d:bola(IRON, V(-0.14, 0, 0), V(0.5, 0.82, 0.82), nil, 1.5)
	d:argola(RUST, CFrame.new(-0.15, 0, 0) * CFrame.Angles(0, PI / 2, 0), 0.43, 0.06, 24)
	d:tubo(EDGE, { V(-0.34, 0, 0), V(-0.5, 0, 0), V(-0.86, 0, 0) }, { 0.13, 0.085, 0.005 }, { lados = 8 })
	for i = -1, 1 do -- tres garras riscaram a madeira e a alma entrou
		d:tubo(SOUL, { V(-0.07, -0.95 + i * 0.05, 1.25 + i * 0.2), V(-0.105, -0.62, 0.95 + i * 0.22), V(-0.11, -0.2, 0.72 + i * 0.22) }, { 0.004, 0.034, 0.004 }, { lados = 6 })
	end
	stuck(d, V(-1.25, 0.95, -1.3), V(0, 0.6, -0.95))
	stuck(d, V(-1.15, -1.1, -0.5), V(0, -0.72, -0.6))
	d.giro = CFrame.identity
	return c
end

---------------------------------------------------------------- Explosivo: a alma nao cabe mais nas costelas
function M.Explosivo()
	local c = corpo()
	local ash, old = { rgb(138, 130, 106) }, { rgb(92, 84, 68) }
	body(c, { t = 0.95, osso = ash, gasto = old, semente = 13, semBracos = true, semCostelas = true })
	local torso = c.Torso
	local heart = CFrame.new(0, 0.1, -0.14)
	loin(torso, 12, 0.3)
	for s = -1, 1, 2 do -- ha um rosto gritando la dentro
		torso:bola(PIT, heart * CFrame.new(0.27 * s, 0.21, -0.6) * CFrame.Angles(0, -0.4 * s, 0.55 * s), V(0.42, 0.27, 0.26), nil, 1)
		torso:bola({ rgb(200, 255, 215), Neon, "Nucleo" }, heart * CFrame.new(0.24 * s, 0.18, -0.74), V(0.07, 0.05, 0.05), nil, 0.5)
		torso:tubo(PIT, { heart * V(0.03 * s, 0.14, -0.72), heart * V(0.27 * s, 0.36, -0.68), heart * V(0.52 * s, 0.56, -0.44) }, { 0.03, 0.065, 0.004 }, { lados = 6 })
	end
	torso:bola(PIT, heart * CFrame.new(0, -0.27, -0.56) * CFrame.Angles(0.4, 0, 0), V(0.5, 0.68, 0.36), nil, 1.5)
	for i = -2, 2 do -- dentes da boca
		torso:tubo(ash, { heart * V(i * 0.1, 0.06 - math.abs(i) * 0.06, -0.72), heart * V(i * 0.092, -0.16 - math.abs(i) * 0.02, -0.74) }, { 0.045, 0.004 }, { lados = 5, passo = 1 })
		torso:tubo(ash, { heart * V(i * 0.095, -0.6 + math.abs(i) * 0.07, -0.58), heart * V(i * 0.09, -0.39 + math.abs(i) * 0.03, -0.68) }, { 0.045, 0.004 }, { lados = 5, passo = 1 })
	end
	torso:bola({ rgb(40, 210, 95), Neon, "Nucleo" }, heart, 1.1, function(dir)
		return 1 + 0.08 * math.sin(dir.X * 9 + dir.Y * 7) * math.cos(dir.Z * 8)
	end, 2)
	torso:bola({ SOUL[1], Neon, "Halo", 0.55 }, heart, 1.5, function(dir)
		return 1 + 0.07 * math.sin(dir.Y * 11 + dir.X * 6)
	end, 2)
	torso:bola({ SOUL[1], Neon, "Halo", 0.82 }, heart, 1.95, nil, 2)
	for i = 0, 9 do -- costelas inchadas, arrombadas na frente
		local turn = 18 + i * 36
		torso.giro = heart * CFrame.Angles(0, math.rad(turn), 0)
		local front = turn < 80 or turn > 280
		local function arc(a0, a1, r0, r1)
			local list = {}
			for k = 0, 5 do
				local a, r = math.rad(a0 + (a1 - a0) * k / 5), r0 + (r1 - r0) * k / 5
				list[k + 1] = V(0, math.sin(a) * r, -math.cos(a) * r)
			end
			return list
		end
		if front then
			torso:tubo(ash, arc(84, 14, 1.06, 1.42), { 0.06, 0.08, 0.085, 0.08, 0.06, 0.008 }, { lados = 9 })
			torso:tubo(old, arc(-84, -22, 1.06, 1.36), { 0.06, 0.08, 0.085, 0.07, 0.05, 0.008 }, { lados = 9 })
		else
			torso:tubo(if i % 2 == 0 then ash else old, arc(84, -84, 1.06, 1.06), { 0.06, 0.08, 0.09, 0.09, 0.08, 0.06 }, { lados = 9 })
		end
	end
	torso.giro = CFrame.identity
	for i = 0, 4 do -- espinhos na coluna
		torso:tubo(old, { V(0, 0.95 - i * 0.4, 0.85), V(0, 1.1 - i * 0.4, 1.25), V(0, 1.42 - i * 0.42, 1.6 - i * 0.05) }, { 0.14, 0.09, 0.008 }, { lados = 8 })
	end
	for s = -1, 1, 2 do -- correntes onde estavam os bracos
		torso:bola(ash, V(1.02 * s, 0.86, 0), 0.34, nil, 1)
		for i = 0, 5 do
			local where = CFrame.new((1.1 + math.sin(i * 0.5) * 0.14) * s, 0.64 - i * 0.2, 0.02 * i) * CFrame.Angles(0, i % 2 * PI / 2 + 0.3, 0) * CFrame.new(0, 0, 0)
			torso:argola(IRON, where, 0.1, 0.035, 12)
		end
		torso:argola(RUST, at(1.2 * s, -0.66, 0.1, 80, 0, 14), 0.2, 0.07, 18) -- grilhao
	end
	local head = c.Head
	for i = 0, 4 do -- o cranio abriu e a chama sai
		local a = i / 5 * TAU
		head:chama(SOUL, CFrame.new(math.cos(a) * 0.2, 0.42, math.sin(a) * 0.2 + 0.05) * CFrame.Angles(math.sin(a) * 0.3, 0, -math.cos(a) * 0.3), 0.95 + 0.28 * (i % 2), 0.42, 0.1)
	end
	head:chama({ rgb(210, 255, 225), Neon, "Nucleo" }, CFrame.new(0, 0.4, 0.02), 1.15, 0.4, 0.06)
	head:chama(HALO, CFrame.new(0, 0.3, 0.04), 1.9, 1.15, 0.12)
	head:tubo(SOUL, { V(0.06, 0.66, -0.34), V(-0.06, 0.5, -0.5), V(0.07, 0.34, -0.6), V(-0.02, 0.2, -0.64) }, { 0.06, 0.05, 0.04, 0.006 }, { lados = 7 })
	for i = 1, 2 do -- rachaduras de luz nas pernas
		local leg = c[if i == 1 then "Left Leg" else "Right Leg"]
		leg:tubo(SOUL, { V(0.02, 0.76, -0.1), V(-0.05, 0.56, -0.08), V(0.05, 0.4, -0.08), V(0, 0.24, -0.1) }, { 0.01, 0.045, 0.04, 0.008 }, { lados = 7 })
	end
	return c
end

---------------------------------------------------------------- Colosso: feito dos ossos dos outros
function M.Colosso()
	local c = corpo()
	local grey, old = { rgb(142, 134, 108) }, { rgb(98, 90, 72) }
	body(c, { t = 1.7, osso = grey, gasto = old, semente = 17, costelas = 1.16, semMaos = true })
	local head = c.Head
	for s = -1, 1, 2 do -- chifres de carneiro
		head:tubo({ rgb(58, 50, 56) }, { V(0.44 * s, 0.42, 0.02), V(0.86 * s, 0.62, 0.16), V(1.2 * s, 0.34, 0.24), V(1.2 * s, -0.16, 0.02), V(0.96 * s, -0.38, -0.34), V(0.88 * s, -0.16, -0.68) }, { 0.24, 0.24, 0.21, 0.16, 0.1, 0.01 }, { lados = 12, passo = 6, tom = function(k)
			return 0.8 + 0.2 * math.sin(k * 75)
		end })
	end
	local torso = c.Torso
	loin(torso, 15, 0.5)
	torso:bola({ rgb(40, 210, 95), Neon, "Nucleo" }, V(0, 0.2, -0.16), V(0.86, 0.95, 0.8), nil, 2)
	torso:bola({ SOUL[1], Neon, "Halo", 0.72 }, V(0, 0.2, -0.16), V(1.25, 1.35, 1.15), function(dir)
		return 1 + 0.06 * math.sin(dir.Y * 10 + dir.X * 7)
	end, 2)
	torso:bola(grey, at(0, 0.95, 0.55, 20), V(2.3, 0.95, 1.2), function(dir) -- corcunda
		return 1 + 0.07 * math.sin(dir.X * 12) * math.cos(dir.Y * 5)
	end, 2.5, function(dir)
		return 0.72 + 0.28 * math.clamp(dir.Y + 0.4, 0, 1)
	end)
	for i = 0, 5 do
		local y = 1.35 - i * 0.38
		torso:tubo(BONE, { V(0, y, 0.85 - i * 0.05), V(0, y + 0.32, 1.25 - i * 0.05), V(0, y + 0.86 - i * 0.08, 1.42 - i * 0.08) }, { 0.2, 0.13, 0.008 }, { lados = 9 })
		if i < 3 then
			for s = -1, 1, 2 do
				torso:tubo(old, { V((0.5 + i * 0.1) * s, y - 0.06, 0.85), V((0.66 + i * 0.12) * s, y + 0.24, 1.12), V((0.72 + i * 0.16) * s, y + 0.56, 1.2) }, { 0.14, 0.09, 0.008 }, { lados = 8 })
			end
		end
	end
	for s = -1, 1, 2 do -- bracos compridos, para andar apoiado nos punhos
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		bone(arm, grey, V(0.2 * s, -0.8, 0), V(0.16 * s, -1.84, 0), 0.24, V(0.1 * s, 0, 0))
		bone(arm, old, V(-0.2 * s, -0.8, 0), V(-0.16 * s, -1.84, 0), 0.17, V(-0.1 * s, 0, 0))
		arm:bola(SOUL, V(0, -0.84, 0), 0.34, nil, 1)
		arm:bola(SOUL, V(0, -1.94, 0), V(0.5, 0.26, 0.5), nil, 1)
		arm:bola(HALO, V(0, -1.94, 0), V(0.95, 0.5, 0.95), nil, 1)
		arm:bola(grey, V(0, -2.2, 0.06), V(1.14, 0.66, 1), nil, 1.5)
		for k = -1.5, 1.5 do -- dedos fechados
			arm:tubo(BONE, { V(k * 0.27, -2.12, -0.32), V(k * 0.3, -2.3, -0.68), V(k * 0.3, -2.58, -0.66), V(k * 0.28, -2.6, -0.3) }, { 0.15, 0.17, 0.155, 0.12 }, { lados = 9 })
		end
		arm:tubo(BONE, { V(-0.46 * s, -2.1, 0), V(-0.66 * s, -2.36, -0.3), V(-0.42 * s, -2.52, -0.6) }, { 0.16, 0.15, 0.1 }, { lados = 9 })
		arm:bola(old, V(0.1 * s, 0.9, 0), V(0.95, 0.75, 0.95), function(dir)
			return 1 + 0.07 * math.sin(dir.X * 11 + dir.Z * 7) * math.cos(dir.Y * 9)
		end, 1.5)
	end
	-- cranios de outros presos no corpo
	skull(c["Left Arm"], at(-0.5, 0.95, -0.12, 0, 42, 10), 0.72, BONE, 2, true, true)
	skull(c["Right Arm"], at(0.5, 0.98, -0.2, 0, -34, -14), 0.78, BONE, 2, true, true)
	skull(torso, at(0.62, -0.55, -0.62, 0, -18, 18), 0.66, BONE, 2, true, true)
	skull(torso, at(-0.72, 1.3, 0.1, -14, 24, 14), 0.6, old, 2, true)
	skull(c["Left Leg"], at(-0.18, 0.4, -0.36, 0, 20, -10), 0.62, old, 2, true, true)
	for s = -1, 1, 2 do -- correntes cruzadas no peito
		for i = 0, 9 do
			local u = i / 9
			local where = CFrame.new((1 - 1.9 * u) * s, 0.9 - 1.5 * u, -0.66 - 0.34 * math.sin(u * PI)) * CFrame.Angles(0, 0, -0.9 * s) * CFrame.Angles(0, i % 2 * PI / 2, 0)
			torso:argola(IRON, where, 0.12, 0.042, 12)
		end
	end
	return c
end

---------------------------------------------------------------- Cao
function M.Cao()
	local c = corpo()
	local body = c.HumanoidRootPart
	local function back(f) -- altura da coluna
		return 0.44 + 0.1 * math.sin((f + 1.3) * 1.25)
	end
	for i = 0, 10 do
		local f = 1.45 - i * 0.28
		local y = back(f)
		body:bola(BONE, V(0, y, -f), V(0.3, 0.3, 0.24), nil, 0.75, function(dir)
			return 0.8 + 0.2 * dir.Y
		end)
		local tall = 0.5 * math.exp(-((f - 0.75) / 0.9) ^ 2) + 0.2
		body:tubo(WORN, { V(0, y + 0.08, -f), V(0, y + 0.1 + tall * 0.6, -f + 0.1), V(0, y + 0.1 + tall, -f + 0.28) }, { 0.1, 0.065, 0.008 }, { lados = 7, passo = 3 })
	end
	for i = 0, 5 do -- peito fundo, barriga recolhida
		local f, k = 0.98 - i * 0.27, 1 - i * 0.085
		local y = back(f)
		for s = -1, 1, 2 do
			body:tubo(if i == 3 then WORN else BONE, { V(0.06 * s, y, -f), V(0.44 * s * k, y - 0.03, -f + 0.04), V(0.64 * s * k, y - 0.42, -f + 0.02), V(0.5 * s * k, y - 0.86 * k, -f - 0.08), V(0.12 * s, y - 1.06 * k, -f - 0.16) }, { 0.06, 0.085, 0.08, 0.065, 0.03 }, { lados = 8, chato = 1.4, cima = V(0, 0, 1), tom = function(t)
				return 0.7 + 0.3 * t
			end })
		end
	end
	body:tubo(BONE, { V(0, -0.5, -1.25), V(0, -0.62, -0.9), V(0, -0.5, -0.3) }, { 0.1, 0.09, 0.02 }, { lados = 8 })
	body:chama(SOUL, CFrame.new(0, -0.05, -0.4) * CFrame.Angles(PI / 2 - 0.3, 0, 0), 1.25, 0.5, 0.05)
	body:chama(HALO, CFrame.new(0, -0.05, -0.62) * CFrame.Angles(PI / 2 - 0.3, 0, 0), 1.7, 0.86, 0.06)
	for s = -1, 1, 2 do
		body:bola(WORN, at(0.5 * s, 0.24, -1.02, 20, 0, 12 * s), V(0.12, 0.8, 0.52), nil, 1)
		body:bola(BONE, at(0.38 * s, 0.3, 1.12, -26, 0, 20 * s), V(0.18, 0.56, 0.72), nil, 1)
	end
	local random = Random.new(31)
	for i = 0, 25 do -- restos de pelo e couro pendurados no lombo
		local s, f = if i % 2 == 0 then 1 else -1, random:NextNumber(-1.2, 1.3)
		local y, long, out = back(f), random:NextNumber(0.35, 0.95), random:NextNumber(0.34, 0.6)
		body:tubo(if i % 3 == 0 then GLOOM else HAIR, { V(0.04 * s, y + 0.1, -f), V(out * s, y + 0.02, -f + 0.1), V((out + 0.1) * s, y - long * 0.6, -f + 0.16), V((out + 0.04) * s, y - long, -f + 0.26) }, { 0.06, 0.055, 0.035, 0.003 }, { lados = 5, chato = 2, cima = V(0, 0, 1) })
	end
	stuck(body, V(0.7, 1.35, 0.5), V(0.2, 0.3, 0.2))
	-- coleira de ferro com a corrente partida
	body:argola(IRON, CFrame.new(0, 0.5, -1.5) * CFrame.Angles(0.35, 0, 0), 0.34, 0.09, 22)
	for i = 0, 5 do
		local a = i / 6 * TAU
		local where = CFrame.new(0, 0.5, -1.5) * CFrame.Angles(0.35, 0, 0)
		local out = V(math.cos(a), math.sin(a), 0)
		body:tubo(EDGE, { where * (out * 0.38), where * (out * 0.52), where * (out * 0.66) }, { 0.07, 0.045, 0.006 }, { lados = 7, passo = 2 })
	end
	for i = 0, 3 do
		body:argola(IRON, CFrame.new(0.05 * i, 0 - i * 0.17, -1.46 + i * 0.02) * CFrame.Angles(0, i % 2 * PI / 2, 0), 0.09, 0.032, 12)
	end
	-- cranio comprido, olhos de lado e juba de alma
	local head = c.Head
	local function socket(dir, wide)
		return bump(dir, 0.66, 0.3, -0.42, wide) + bump(dir, -0.66, 0.3, -0.42, wide)
	end
	head:bola(BONE, V(0, 0.08, -0.35), V(0.92, 0.8, 1.7), function(dir)
		local snout = math.clamp((-dir.Z - 0.1) / 0.9, 0, 1)
		local k = 1 - 0.3 * socket(dir, 0.26) - 0.3 * bump(dir, 0, 0.18, -1, 0.14) + 0.14 * (bump(dir, 0.5, 0.62, -0.4, 0.22) + bump(dir, -0.5, 0.62, -0.4, 0.22))
		return V(dir.X * k * (1 - 0.42 * snout), math.max(dir.Y * k * (1 - 0.3 * snout), -0.52), dir.Z * k) - dir
	end, 3, function(dir)
		return math.clamp(1 - 1.15 * socket(dir, 0.24) - 1.1 * bump(dir, 0, 0.18, -1, 0.15), 0.05, 1) * (0.82 + 0.18 * math.clamp(dir.Y + 0.6, 0, 1))
	end)
	for s = -1, 1, 2 do
		head:bola(PIT, CFrame.new(0.27 * s, 0.17, -0.62) * CFrame.Angles(0, 0, 0.4 * s), V(0.2, 0.2, 0.34), nil, 1)
		head:bola(SOUL, CFrame.new(0.33 * s, 0.17, -0.66) * CFrame.Angles(0, 0, 0.4 * s), V(0.1, 0.09, 0.17), nil, 0.75)
		head:tubo({ SOUL[1], Neon, "Halo", 0.5 }, { V(0.36 * s, 0.2, -0.6), V(0.46 * s, 0.3, -0.36), V(0.5 * s, 0.46, 0), V(0.46 * s, 0.62, 0.4) }, { 0.035, 0.045, 0.03, 0.003 }, { lados = 7 })
		head:tubo(BONE, { V(0.1 * s, 0.2, -0.98), V(0.26 * s, 0.3, -0.78), V(0.4 * s, 0.4, -0.5), V(0.4 * s, 0.4, -0.2) }, { 0.04, 0.08, 0.075, 0.02 }, { lados = 8 }) -- testa franzida
		head:bola(PIT, V(0.07 * s, 0.1, -1.13), V(0.08, 0.1, 0.14), nil, 0.75)
		head:tubo({ rgb(58, 50, 56) }, { V(0.26 * s, 0.36, 0.02), V(0.42 * s, 0.66, 0.22), V(0.4 * s, 0.92, 0.6), V(0.3 * s, 0.98, 0.95) }, { 0.14, 0.11, 0.07, 0.008 }, { lados = 9 })
		for i = 0, 4 do -- presas
			local f, long = 1.1 - i * 0.16, if i == 0 then 0.42 else 0.2 - i * 0.02
			local x = 0.13 + i * 0.035
			head:tubo(BONE, { V(x * s, -0.1, -f), V((x + 0.02) * s, -0.14 - long * 0.5, -f - 0.02), V(x * s, -0.14 - long, -f + 0.03) }, { 0.055, 0.04, 0.005 }, { lados = 6, passo = 2 })
		end
	end
	for i = -3, 3 do -- juba
		local a = math.rad(i * 27)
		head:chama(SOUL, CFrame.new(math.sin(a) * 0.32, 0.14 + math.cos(a) * 0.3, 0.3) * CFrame.Angles(0, 0, -a) * CFrame.Angles(1.05, 0, 0), 1.15 - math.abs(i) * 0.12, 0.34, 0.07)
	end
	head:chama(HALO, CFrame.new(0, 0.2, 0.2) * CFrame.Angles(1.05, 0, 0), 1.7, 1.1, 0.06)
	local jawbone = c.Mandibula
	jawbone:tubo(BONE, { V(0.3, 0.14, 0.42), V(0.27, -0.02, 0.1), V(0.15, -0.05, -0.38), V(0, -0.05, -0.56), V(-0.15, -0.05, -0.38), V(-0.27, -0.02, 0.1), V(-0.3, 0.14, 0.42) }, { 0.06, 0.085, 0.07, 0.085, 0.07, 0.085, 0.06 }, { lados = 8 })
	for s = -1, 1, 2 do
		for i = 0, 3 do
			local f, long = 0.47 - i * 0.16, if i == 0 then 0.34 else 0.17
			local x = 0.09 + i * 0.045
			jawbone:tubo(BONE, { V(x * s, 0, -f), V(x * s, 0.05 + long * 0.5, -f - 0.02), V(x * s, 0.05 + long, -f + 0.02) }, { 0.05, 0.035, 0.005 }, { lados = 6, passo = 2 })
		end
	end
	-- cauda de vertebras com uma lamina na ponta
	local tail = c.Cauda
	for i = 0, 6 do
		local u = i / 6
		tail:bola(if i % 2 == 0 then BONE else WORN, V(0, 0.16 * math.sin(u * 3), -0.62 + u * 1.3), V(0.24, 0.22, 0.24) * (1 - u * 0.4), nil, 0.75)
		tail:tubo(WORN, { V(0, 0.16 * math.sin(u * 3) + 0.06, -0.62 + u * 1.3), V(0, 0.16 * math.sin(u * 3) + 0.34 - u * 0.1, -0.48 + u * 1.3) }, { 0.055, 0.006 }, { lados = 6, passo = 2 })
	end
	tail:tubo(SOUL, { V(0, 0, -0.66), V(0, 0.15, 0), V(0, 0.02, 0.7) }, 0.06, { lados = 7 })
	tail:lamina(EDGE, 0.14, { { -0.62, 0.1, -0.06 }, { -0.85, 0.34, -0.06 }, { -1.2, 0.48, 0.1 }, { -1.55, 0.6, 0.34 }, { -1.85, 0.74, 0.72 } }, { perfil = 0.6 })
	-- pernas
	for _, name in { "FrenteE", "FrenteD", "TrasE", "TrasD" } do
		local d, rear = c[name], string.sub(name, 1, 1) == "T"
		local b = if rear then 1 else -1
		local knee, ankle = V(0, 0.06, -0.18 * b), V(0, -0.52, 0.16 * b)
		bone(d, BONE, V(0, 0.9, 0.04 * b), knee + V(0, 0.07, 0), 0.15, V(0, 0, -0.05 * b))
		for k = 0, 2 do -- tendoes de alma
			local a = k * TAU / 3
			local out = V(math.cos(a) * 0.14, 0, math.sin(a) * 0.14)
			d:tubo(SOUL, { knee + out * 0.5 + V(0, 0.24, 0.05 * b), knee + out, knee - out * 0.5 - V(0, 0.24, -0.05 * b) }, { 0.006, 0.03, 0.006 }, { lados = 6, passo = 3 })
		end
		bone(d, BONE, knee - V(0, 0.07, 0), ankle, 0.11, V(0, 0, 0.04 * b))
		d:tubo(WORN, { ankle, V(0, -0.74, 0.08 * b), V(0, -0.88, -0.04) }, { 0.095, 0.075, 0.1 }, { lados = 8 })
		d:tubo(WORN, { knee + V(0, 0, 0.08 * b), knee + V(0, 0.16, 0.26 * b), knee + V(0, 0.34, 0.36 * b) }, { 0.08, 0.055, 0.006 }, { lados = 7 }) -- espora
		for k = -1, 1 do
			d:tubo(BONE, { V(k * 0.05, -0.84, -0.04), V(k * 0.1, -0.84, -0.22), V(k * 0.13, -0.92, -0.36) }, { 0.08, 0.07, 0.055 }, { lados = 7, passo = 3 })
			d:tubo({ rgb(58, 50, 56) }, { V(k * 0.13, -0.9, -0.36), V(k * 0.14, -0.9, -0.48), V(k * 0.14, -0.98, -0.6) }, { 0.05, 0.04, 0.005 }, { lados = 6, passo = 3 })
		end
	end
	return c
end

---------------------------------------------------------------- montagem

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
	for limb, drawing in M.desenhar(model.Name) do
		triangles += drawing:montar(model[limb], "Osso", model.Name .. "/" .. limb)
		task.wait()
	end
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	return triangles
end

-- os desenhos de cada membro, ja com a pintura de sujeira e luz
function M.desenhar(name)
	local limbs = M[name]()()
	for _, drawing in limbs do
		drawing.cor = grime(drawing)
	end
	return limbs
end

return M
