-- Desenho liso dos seis esqueletos, feito com Malhas: ossos torneados, costelas curvas, panos, elmos e armas. Destino: ServerStorage
-- vestir(modelo) tira as pecas "Osso" e desenha de novo, pelo nome do modelo. Medidas no espaco de cada membro: -Z e a frente.
-- O nome da tinta vira o atributo Parte, que os clientes conhecem (InvocadosVisual, EfeitosCova): "Nucleo" pulsa,
-- "Halo" e a casca de luz em volta dele, "Mandibula" bate, "Espada" some no Cortejo, "Flecha" aparece no tiro.

local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())
local Neon, Metal, Wood, Fabric = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Fabric
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

local BONE, WORN, PIT = { rgb(214, 198, 160) }, { rgb(168, 148, 112) }, { rgb(24, 21, 30) }
local SOUL, HALO = { rgb(50, 235, 110), Neon, "Nucleo" }, { rgb(60, 235, 120), Neon, "Halo", 0.8 }
local IRON, RUST, EDGE = { rgb(128, 128, 134), Metal }, { rgb(150, 104, 76), Metal }, { rgb(205, 200, 190), Metal }
local LEATHER = { rgb(84, 56, 42) }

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

-- Cranio: orbitas e nariz afundados e escuros, macas do rosto, testa. Centro em `where`, largura `size`.
local function skull(d, where, size, ink, detail, lit, withJaw)
	local old = d.giro
	d.giro = old * where
	local function eyes(dir, wide)
		return bump(dir, 0.4, 0.02, -0.9, wide) + bump(dir, -0.4, 0.02, -0.9, wide)
	end
	d:bola(ink, V(0, 0, 0), V(1.12, 1.12, 1.24) * size, function(dir)
		local k = 1 - 0.36 * eyes(dir, 0.25) - 0.24 * bump(dir, 0, -0.36, -0.93, 0.13)
		for s = -1, 1, 2 do
			k += 0.13 * bump(dir, 0.66 * s, -0.34, -0.7, 0.24) + 0.1 * bump(dir, 0.38 * s, 0.34, -0.86, 0.22) - 0.1 * bump(dir, s, 0.05, -0.3, 0.36)
		end
		local low = math.clamp((-dir.Y - 0.25) / 0.75, 0, 1)
		return V(dir.X * k * (1 - 0.36 * low), math.max(dir.Y * k, -0.74), dir.Z * k * (1 - 0.12 * low)) - dir
	end, detail, function(dir)
		local dark = math.max(1.15 * eyes(dir, 0.235), 1.1 * bump(dir, 0, -0.36, -0.93, 0.13))
		return math.clamp(1 - dark, 0.05, 1) * (0.86 + 0.14 * math.clamp(dir.Y + 0.6, 0, 1))
	end)
	for i = -3, 3 do -- dentes de cima
		local a = i * 0.24
		d:bola(ink, CFrame.new(math.sin(a) * 0.37 * size, -0.45 * size, -math.cos(a) * 0.5 * size) * CFrame.Angles(0, -a, 0), V(0.095, 0.2, 0.08) * size, nil, 0.5)
	end
	if lit then
		for s = -1, 1, 2 do
			d:bola(SOUL, V(0.215 * s, 0, -0.43) * size, V(0.15, 0.17, 0.12) * size, nil, 0.75)
		end
	end
	if withJaw then
		local bone = { ink[1], ink[2], "Mandibula", nil, d.giro * CFrame.new(0, -0.2 * size, 0.06 * size) }
		d:tubo(bone, { V(0.43, -0.2, 0.06) * size, V(0.42, -0.55, -0.02) * size, V(0.27, -0.76, -0.38) * size, V(0, -0.8, -0.55) * size, V(-0.27, -0.76, -0.38) * size, V(-0.42, -0.55, -0.02) * size, V(-0.43, -0.2, 0.06) * size },
			{ 0.07 * size, 0.09 * size, 0.1 * size, 0.13 * size, 0.1 * size, 0.09 * size, 0.07 * size }, { lados = 8 })
		for i = -3, 3 do
			if i ~= 1 then -- falta um
				local a = i * 0.24
				d:bola(bone, CFrame.new(math.sin(a) * 0.35 * size, -0.64 * size, -math.cos(a) * 0.48 * size) * CFrame.Angles(0, -a, 0), V(0.085, 0.17, 0.075) * size, nil, 0.5)
			end
		end
	end
	d.giro = old
end

-- Osso comprido: pontas largas com dois calombos, meio fino
local function bone(d, ink, from, to, r, bow)
	local way, side = (to - from), V(1, 0, 0)
	local mid = bow or V(0, 0, 0)
	d:tubo(ink, { from, from + way * 0.16, from + way * 0.5 + mid, to - way * 0.16, to }, { r, r * 0.66, r * 0.5, r * 0.62, r * 0.95 }, { lados = 10, tom = joint })
	for _, e in { from, to } do
		for s = -1, 1, 2 do
			d:bola(ink, e + side * s * r * 0.55, V(1.25, 1.35, 1.6) * r, nil, 0.75, function()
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
			limbs[limb] = limbs[limb] or Malhas.novo()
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

-- opts: t (grossura), osso, gasto, semBracos, semCostelas, semCabeca, costelas (largura)
local function body(c, opts)
	local t, ink, worn = opts.t, opts.osso or BONE, opts.gasto or WORN
	local random = Random.new(opts.semente or 7)
	if not opts.semCabeca then
		skull(c.Head, CFrame.new(0, 0.1, 0), 1, ink, 3, true, true)
	end
	local torso = c.Torso
	for i = 0, 8 do -- coluna em S
		local y = 1.05 - i * 0.235
		local z = 0.2 + 0.08 * math.sin(i * 0.75)
		torso:bola(ink, V(0, y, z), V(0.34 * t, 0.19, 0.32 * t), nil, 0.75, function(dir)
			return 0.8 + 0.2 * math.abs(dir.Y)
		end)
		torso:tubo(worn, { V(0, y, z + 0.1), V(0, y - 0.05, z + 0.24 * t), V(0, y - 0.14, z + 0.36 * t) }, { 0.07 * t, 0.06 * t, 0.015 }, { lados = 6, passo = 2 })
	end
	if not opts.semCostelas then
		for i, wide in { 0.72, 0.86, 0.9, 0.84, 0.7 } do
			wide *= opts.costelas or 1
			local y, r = 0.84 - i * 0.235, 0.06 * (0.55 + 0.45 * t)
			for s = -1, 1, 2 do
				local broken = (s == 1 and i == 3) or (s == -1 and i == 5)
				local points = { V(0.08, y + 0.1, 0.27), V(wide * 0.6, y + 0.16, 0.42 * t), V(wide, y + 0.03, 0.06), V(wide * 0.86, y - 0.12, -0.33 * t) }
				local radii = { r * 0.9, r * 1.1, r, r * 1.05 }
				if not broken then
					table.insert(points, V(0.34, y - 0.16 + i * 0.02, -0.5 * t))
					table.insert(points, V(0.08, y - 0.08 + i * 0.03, -0.5 * t))
					table.insert(radii, r)
					table.insert(radii, r * 0.8)
				else
					radii[4] = 0.012
				end
				for k, p in points do
					points[k] = mirror(p, s)
				end
				torso:tubo(if random:NextNumber() < 0.3 then worn else ink, points, radii, { lados = 8, chato = 1.5, cima = V(0, 1, 0), tom = function(k)
					return 0.66 + 0.34 * k
				end })
			end
		end
		torso:tubo(ink, { V(0, 0.82, -0.44 * t), V(0, 0.4, -0.52 * t), V(0, 0, -0.5 * t), V(0, -0.2, -0.44 * t) }, { 0.13, 0.1, 0.1, 0.03 }, { lados = 10, chato = 0.6, cima = V(1, 0, 0) })
		-- a alma presa no peito
		torso:chama(SOUL, CFrame.new(0, -0.14, -0.08), 0.78, 0.42, 0.05)
		torso:chama(HALO, CFrame.new(0, -0.24, -0.08), 1.05, 0.74, 0.07)
	end
	for s = -1, 1, 2 do
		torso:tubo(ink, { V(0.1 * s, 0.86, -0.38 * t), V(0.45 * s, 0.97, -0.34 * t), V(0.8 * s, 0.93, -0.08), V(1.02 * s, 0.9, 0.05) }, { 0.09, 0.07, 0.075, 0.11 }, { lados = 8 })
		-- escapula e bacia
		torso:bola(worn, at(0.56 * s, 0.5, 0.45 * t, -8, 24 * s, 12 * s), V(0.52, 0.85, 0.1), function(dir)
			return if dir.Y < 0 then 1 + 0.3 * dir.Y * math.abs(dir.X) else 1
		end, 1)
		torso:bola(ink, at(0.42 * s, -0.78, 0.05, 14, -38 * s, -24 * s), V(0.66, 0.46, 0.14 * t), function(dir)
			return 1 - 0.34 * bump(dir, -0.2 * s, 0.7, -0.4, 0.5)
		end, 1.5, function(dir)
			return 0.7 + 0.3 * math.abs(dir.X)
		end)
		torso:bola(ink, V(0.5 * s, -1, 0), V(0.3, 0.26, 0.34) * t, nil, 0.75)
	end
	torso:tubo(ink, { V(-0.26, -1, -0.2 * t), V(0, -1.06, -0.25 * t), V(0.26, -1, -0.2 * t) }, 0.08 * t, { lados = 8, passo = 3 })
	for i, limb in { "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local leg, s = i > 2, if i % 2 == 1 then -1 else 1
		if leg or not opts.semBracos then
			local d = c[limb]
			local x = if leg then 0 else -0.12 * s
			bone(d, ink, V(x, 0.84, 0), V(0, 0.12, 0), 0.155 * t, V(0.03 * s, 0, if leg then -0.04 else 0.03))
			d:bola(SOUL, V(0, 0, 0), V(0.22, 0.2, 0.22) * t, nil, 0.75) -- luz na junta
			d:bola(HALO, V(0, 0, 0), V(0.4, 0.36, 0.4) * t, nil, 1)
			if leg then
				d:bola(ink, V(0, 0.02, -0.15 * t), V(0.24, 0.26, 0.14) * t, nil, 0.75) -- patela
			end
			bone(d, ink, V(0.06 * s * t, -0.1, 0), V(0.05 * s * t, -0.74, 0), 0.115 * t, V(0.03 * s, 0, 0))
			d:tubo(worn, { V(-0.1 * s * t, -0.1, 0.02), V(-0.14 * s * t, -0.42, 0.02), V(-0.07 * s * t, -0.74, 0) }, { 0.06 * t, 0.045 * t, 0.06 * t }, { lados = 8, passo = 3, tom = joint })
			if leg then
				d:bola(ink, V(0, -0.86, 0.1 * t), V(0.28 * t, 0.24, 0.38 * t), nil, 0.75) -- calcanhar
				for k = -1, 1 do
					d:tubo(ink, { V(k * 0.06 * t, -0.8, 0), V(k * 0.12 * t, -0.84, -0.22 * t), V(k * 0.15 * t, -0.93, -0.44 * t), V(k * 0.16 * t, -0.97, -0.6 * t) }, { 0.08 * t, 0.06 * t, 0.06 * t, 0.025 * t }, { lados = 7, passo = 3 })
				end
			elseif not opts.semMaos then
				d:bola(ink, V(0, -0.83, 0), V(0.28, 0.2, 0.22) * t, nil, 0.75)
				for k = -1.5, 1.5 do
					d:tubo(ink, { V(k * 0.05 * t, -0.84, 0), V(k * 0.085 * t, -0.98, -0.04 * t), V(k * 0.09 * t, -1.1, -0.1 * t), V(k * 0.085 * t, -1.17, -0.2 * t) }, { 0.05 * t, 0.038 * t, 0.042 * t, 0.014 * t }, { lados = 6, passo = 3 })
				end
				d:tubo(ink, { V(-0.1 * s * t, -0.82, -0.02), V(-0.2 * s * t, -0.94, -0.1 * t), V(-0.18 * s * t, -1.04, -0.2 * t) }, { 0.05 * t, 0.042 * t, 0.014 * t }, { lados = 6, passo = 3 })
			end
		end
	end
end

local M = { cranio = skull } -- o cajado do necromante usa o mesmo cranio

---------------------------------------------------------------- Guerreiro: meio elmo, ombreira e uma espada cega maior que ele
function M.Guerreiro()
	local c = corpo()
	body(c, { t = 1, semente = 3 })
	local head = c.Head
	shell(head, RUST, CFrame.new(0.02, 0.14, 0.02), V(0.66, 0.68, 0.72), -12, 196, -18, 90, rags(1, 16), 0.07) -- so o lado direito ficou
	head:tubo(EDGE, { V(0.1, 0.36, -0.68), V(0.08, 0.74, -0.34), V(0.05, 0.86, 0.05), V(0.05, 0.7, 0.45), V(0.05, 0.4, 0.66) }, 0.055, { lados = 8 })
	head:tubo(BONE, { V(0.6, 0.4, 0), V(0.95, 0.5, 0), V(1.14, 0.8, -0.06), V(1.06, 1.2, -0.16) }, { 0.15, 0.13, 0.085, 0.01 }, { lados = 10 })
	local arm = c["Left Arm"]
	for i = 0, 2 do -- ombreira em tres laminas
		shell(arm, if i == 1 then RUST else IRON, at(-0.08 - i * 0.09, 0.86 - i * 0.2, 0, 0, 0, 20 + i * 8), V(0.74 - i * 0.04, 0.52, 0.74 - i * 0.05), 0, 360, 8, 90, nil, 0.06)
	end
	for i = -1, 1 do
		arm:tubo(BONE, { V(-0.22, 1.22, i * 0.34), V(-0.36, 1.5, i * 0.42), V(-0.32, 1.84 - math.abs(i) * 0.2, i * 0.5) }, { 0.11, 0.075, 0.008 }, { lados = 8 })
	end
	local torso = c.Torso
	local rag = rags(2, 0.5)
	cloth(torso, { rgb(74, 50, 52), Fabric }, function(u)
		local a = (u - 0.5) * 5.4
		return V(math.sin(a) * 0.72, -0.8, -math.cos(a) * 0.46)
	end, function(u)
		local a = (u - 0.5) * 5.4
		return V(math.sin(a) * 0.86, -1.95 + rag(u), -math.cos(a) * 0.64)
	end, 0.05, 6)
	torso:tubo(LEATHER, { V(-0.74, 0.95, 0.3), V(-0.5, 0.6, -0.56), V(0.2, -0.1, -0.6), V(0.72, -0.62, -0.3), V(0.5, -0.66, 0.5), V(-0.1, 0.1, 0.62), V(-0.74, 0.95, 0.3) }, 0.07, { lados = 8, chato = 0.5 })
	torso:argola(EDGE, at(-0.1, 0.18, -0.66), 0.14, 0.035, 16)
	-- espada: fio comido, sulco no meio e uma rachadura por onde a alma vaza
	local d = c["Right Arm"]
	local steel, grip = { rgb(138, 134, 140), Metal, "Espada" }, { LEATHER[1], nil, "Espada" }
	local dark, glow = { RUST[1], Metal, "Espada" }, { SOUL[1], Neon, "Espada" }
	d.giro = CFrame.new(0, -0.9, 0)
	d:tubo(grip, { V(0, 0, 0.72), V(0, 0, 0.3), V(0, 0, -0.1), V(0, 0, -0.5) }, { 0.09, 0.115, 0.1, 0.12 }, { lados = 10 })
	d:bola(dark, V(0, 0, 0.82), V(0.3, 0.34, 0.26), nil, 1)
	d:tubo(dark, { V(0, 0.92, -0.78), V(0, 0.5, -0.6), V(0, 0, -0.56), V(0, -0.5, -0.6), V(0, -0.92, -0.78) }, { 0.04, 0.12, 0.17, 0.12, 0.04 }, { lados = 10 })
	d:bola(glow, V(0, 0, -0.58), V(0.4, 0.24, 0.24), nil, 1)
	d:lamina(steel, 0.2, { { 0.6, 0.3 }, { 0.95, 0.44 }, { 1.5, 0.4, -0.42 }, { 1.72, 0.27, -0.42 }, { 1.95, 0.41, -0.41 }, { 2.7, 0.42, -0.4 }, { 3.1, 0.42, -0.25 }, { 3.35, 0.43, -0.42 }, { 4.1, 0.46, -0.44 }, { 4.5, 0.42, -0.24 }, { 4.95, 0.1, -0.02 } }, { passo = 5, perfil = 0.45, vinco = 0.35, fatias = 12, tom = function(f, v)
		return 0.55 + 0.45 * math.abs(2 * v - 1) ^ 1.5
	end })
	d:tubo(glow, { V(0, 0.02, -0.9), V(0, -0.05, -1.6), V(0, 0.06, -2.2), V(0, -0.04, -2.9), V(0, 0.05, -3.6), V(0, 0, -4.2) }, { 0.1, 0.085, 0.095, 0.08, 0.08, 0.01 }, { lados = 8, chato = 0.5, cima = V(0, 1, 0) })
	d.giro = CFrame.identity
	return c
end

---------------------------------------------------------------- Arqueiro: capuz fundo, manto rasgado, aljava e um arco feito de costelas
function M.Arqueiro()
	local c = corpo()
	local green, dark = { rgb(66, 82, 72), Fabric }, { rgb(40, 52, 50), Fabric }
	body(c, { t = 0.85, semente = 5 })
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
		local rag = rags(3 + i * 2, if i == 0 then 0.95 else 0.5)
		cloth(torso, if i == 0 then green else dark, function(u)
			local a = (u - 0.5) * 3.9
			return V(math.sin(a) * (1.02 - i * 0.1), 1.06 - 0.12 * math.abs(math.sin(a)) + i * 0.04, math.cos(a) * 0.5 + 0.04)
		end, function(u)
			local a = (u - 0.5) * 3.9
			return V(math.sin(a) * (1.22 + i * 0.08), (if i == 0 then -2.15 else -0.35) + rag(u), math.cos(a) * 0.72 + (if i == 0 then 0.55 else 0.34))
		end, 0.08, 7)
	end
	torso:tubo(dark, { V(-0.7, 0.98, 0.35), V(-0.78, 1, -0.2), V(-0.3, 0.92, -0.52), V(0.3, 0.92, -0.52), V(0.78, 1, -0.2), V(0.7, 0.98, 0.35) }, { 0.12, 0.15, 0.14, 0.14, 0.15, 0.12 }, { lados = 10 })
	torso:chama(SOUL, CFrame.new(0, 0.78, -0.66), 0.3, 0.2, 0.01)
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
	body(c, { t = 1.2, semente = 11, semCabeca = true })
	local head = c.Head
	local function slit(dir)
		return math.exp(-((dir.Y - 0.08) / 0.1) ^ 4) * math.clamp((-dir.Z - 0.42) * 5, 0, 1)
	end
	head:bola(IRON, V(0, 0.06, 0), V(1.4, 1.5, 1.5), function(dir)
		local low = math.clamp(-dir.Y, 0, 1)
		return (1 - 0.2 * slit(dir) + 0.05 * bump(dir, 0, 0.1, -1, 0.16)) * (1 + 0.1 * low) * (if dir.Y < -0.72 then 0.95 else 1)
	end, 4, function(dir)
		return math.clamp(1 - slit(dir), 0.04, 1) * (0.7 + 0.3 * math.clamp(dir.Y + 0.7, 0, 1))
	end)
	head:tubo(SOUL, { V(0.44, 0.13, -0.52), V(0.22, 0.12, -0.655), V(0, 0.11, -0.69), V(-0.22, 0.12, -0.655), V(-0.44, 0.13, -0.52) }, { 0.01, 0.06, 0.035, 0.06, 0.01 }, { lados = 8 })
	head:tubo(EDGE, { V(0, -0.66, -0.66), V(0, -0.2, -0.82), V(0, 0.2, -0.8), V(0, 0.62, -0.56), V(0, 0.84, 0), V(0, 0.6, 0.6), V(0, 0, 0.8) }, { 0.03, 0.08, 0.06, 0.08, 0.1, 0.08, 0.03 }, { lados = 8 })
	head:argola(RUST, CFrame.new(0, 0.32, 0) * CFrame.Angles(PI / 2, 0, 0), 0.72, 0.055, 26)
	head:argola(RUST, CFrame.new(0, -0.54, 0) * CFrame.Angles(PI / 2, 0, 0), 0.68, 0.08, 26)
	for s = -1, 1, 2 do
		for i = 0, 3 do
			head:bola(PIT, V((0.16 + i % 2 * 0.16) * s, -0.18 - math.floor(i / 2) * 0.17, -0.74 + i % 2 * 0.07), 0.085, nil, 0.5)
		end
		head:tubo(BONE, { V(0.62 * s, 0.36, 0), V(1.02 * s, 0.34, -0.04), V(1.36 * s, 0.56, -0.16), V(1.42 * s, 1, -0.34), V(1.2 * s, 1.42, -0.5) }, { 0.2, 0.19, 0.15, 0.09, 0.008 }, { lados = 12, tom = function(k)
			return 0.72 + 0.28 * k + 0.07 * math.sin(k * 60)
		end })
		head:argola(EDGE, CFrame.new(0.74 * s, 0.35, -0.01) * CFrame.Angles(0, PI / 2, 0), 0.19, 0.05, 16)
	end
	local torso = c.Torso
	shell(torso, IRON, CFrame.new(0, 0.22, 0.02), V(1.12, 0.9, 0.84), -84, 84, -10, 66, function(u)
		return -16 * math.cos((u - 0.5) * PI)
	end, 0.08)
	torso:tubo(EDGE, { V(-1.1, 0.06, -0.08), V(-0.84, -0.02, -0.55), V(-0.42, -0.14, -0.77), V(0, -0.19, -0.79), V(0.42, -0.14, -0.77), V(0.84, -0.02, -0.55), V(1.1, 0.06, -0.08) }, 0.065, { lados = 8 })
	torso:bola(SOUL, V(0, 0.34, -0.83), V(0.34, 0.44, 0.2), nil, 1)
	torso:argola(EDGE, at(0, 0.34, -0.85), 0.25, 0.05, 20)
	torso:argola(LEATHER, CFrame.new(0, -0.74, 0) * CFrame.Angles(PI / 2, 0, 0), 0.72, 0.12, 24)
	for i = -2, 2 do -- saiote de placas
		local a = i * 32
		shell(torso, if i % 2 == 0 then IRON else RUST, CFrame.new(0, -1.05, 0) * CFrame.Angles(0, math.rad(-a), 0), V(0.5, 0.62, 0.78), -34, 34, -48, 30, nil, 0.06)
	end
	for s = -1, 1, 2 do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		for i = 0, 2 do
			shell(arm, if i == 1 then RUST else IRON, at((0.02 + i * 0.09) * s, 0.78 - i * 0.22, 0, 0, 0, (-14 - i * 8) * s), V(0.84 - i * 0.05, 0.6, 0.84 - i * 0.05), 0, 360, 6, 90, nil, 0.07)
		end
		arm:tubo(BONE, { V(0.1 * s, 1.24, 0), V(0.36 * s, 1.55, 0), V(0.42 * s, 1.98, 0) }, { 0.17, 0.12, 0.008 }, { lados = 9 })
		local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
		shell(leg, IRON, CFrame.new(0, -0.44, -0.02), V(0.27, 0.48, 0.3), -100, 100, -60, 70, nil, 0.05) -- caneleira
	end
	-- o escudo encara -Y do braco; f vai para o alto dele
	local d = c["Left Arm"]
	local oak, wood = { rgb(98, 66, 46), Wood }, { rgb(70, 46, 36), Wood }
	d.giro = CFrame.new(0, -1.25, 0) * CFrame.Angles(0, 0, PI / 2)
	local shape = { { -2.45, 0.02 }, { -1.9, 0.62 }, { -1, 1.14 }, { 0.3, 1.34 }, { 1.3, 1.34 }, { 1.8, 1.1 }, { 2.08, 0.55 }, { 2.16, 0.02 } }
	d:lamina(oak, 0.42, shape, { perfil = 0.3, fatias = 24, passo = 5, tom = function(_, v)
		return 0.45 + 0.55 * math.min(1, math.abs(math.sin(v * PI * 6)) * 2.2) -- tabuas
	end })
	local rim = {}
	for _, p in shape do
		table.insert(rim, V(0, p[2], -p[1]))
	end
	for i = #shape - 1, 1, -1 do
		table.insert(rim, V(0, -shape[i][2], -shape[i][1]))
	end
	d:tubo(EDGE, rim, 0.11, { lados = 10, passo = 5 })
	for _, f in { -1.05, 1.2 } do -- cintas
		local w = if f < 0 then 1.1 else 1.34
		d:tubo(IRON, { V(-0.06, w, -f), V(-0.24, w * 0.5, -f), V(-0.27, 0, -f), V(-0.24, -w * 0.5, -f), V(-0.06, -w, -f) }, 0.1, { lados = 8, chato = 0.55, cima = V(0, 0, 1) })
		for i = -2, 2 do
			d:bola(EDGE, V(-0.26 + math.abs(i) * 0.04, i * w * 0.4, -f), 0.15, nil, 0.75)
		end
	end
	d:tubo(SOUL, { V(-0.2, 0.02, 1.95), V(-0.23, -0.14, 1.6), V(-0.24, 0.1, 1.3), V(-0.25, 0, 0.9) }, { 0.01, 0.05, 0.06, 0.09 }, { lados = 8 })
	d:tubo(SOUL, { V(-0.25, 0.5, -0.62), V(-0.24, 0.78, -0.86), V(-0.2, 0.72, -1.04), V(-0.14, 1.06, -1.3) }, { 0.09, 0.06, 0.05, 0.01 }, { lados = 8 })
	for i = -1, 1 do
		d:tubo(EDGE, { V(0, i * 0.8, -1.95 - (1 - math.abs(i)) * 0.16), V(0, i * 0.9, -2.4 - (1 - math.abs(i)) * 0.2), V(0, i * 0.92, -2.72 - (1 - math.abs(i)) * 0.3) }, { 0.13, 0.085, 0.008 }, { lados = 8 })
	end
	d.giro = CFrame.new(0, -1.5, -0.1) * CFrame.Angles(-PI / 2, 0, 0)
	skull(d, CFrame.identity, 1.15, BONE, 3, true)
	for s = -1, 1, 2 do -- ossos cruzados atras do cranio
		bone(d, WORN, V(0.85 * s, 0.72, 0.1), V(-0.85 * s, -0.95, 0.1), 0.14)
	end
	d.giro = CFrame.identity
	return c
end

---------------------------------------------------------------- Explosivo: a alma nao cabe mais nas costelas
function M.Explosivo()
	local c = corpo()
	local ash, old = { rgb(186, 170, 138) }, { rgb(140, 124, 98) }
	body(c, { t = 0.95, osso = ash, gasto = old, semente = 13, semBracos = true, semCostelas = true })
	local torso = c.Torso
	local heart = CFrame.new(0, 0.1, -0.14)
	torso:bola({ rgb(150, 255, 190), Neon, "Nucleo" }, heart, 1.1, function(dir)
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
	local grey, old = { rgb(190, 172, 134) }, { rgb(146, 128, 98) }
	body(c, { t = 1.7, osso = grey, gasto = old, semente = 17, costelas = 1.16, semMaos = true })
	local head = c.Head
	for s = -1, 1, 2 do -- chifres de carneiro
		head:tubo({ rgb(58, 50, 56) }, { V(0.44 * s, 0.42, 0.02), V(0.86 * s, 0.62, 0.16), V(1.2 * s, 0.34, 0.24), V(1.2 * s, -0.16, 0.02), V(0.96 * s, -0.38, -0.34), V(0.88 * s, -0.16, -0.68) }, { 0.24, 0.24, 0.21, 0.16, 0.1, 0.01 }, { lados = 12, passo = 6, tom = function(k)
			return 0.8 + 0.2 * math.sin(k * 75)
		end })
	end
	local torso = c.Torso
	torso:bola({ rgb(160, 255, 200), Neon, "Nucleo" }, V(0, 0.2, -0.16), V(0.86, 0.95, 0.8), nil, 2)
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
		arm:bola(grey, V(0.1 * s, 0.9, 0), V(1.15, 0.85, 1.1), nil, 1.5)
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
		head:bola(SOUL, V(0.285 * s, 0.17, -0.64), V(0.13, 0.15, 0.2), nil, 0.75)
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
		d:bola(SOUL, knee, 0.24, nil, 0.75)
		d:bola(HALO, knee, 0.42, nil, 1)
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
	for limb, drawing in M[model.Name]()() do
		triangles += drawing:montar(model[limb], "Osso", model.Name .. "/" .. limb)
		task.wait()
	end
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	return triangles
end

return M
