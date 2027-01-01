-- As armaduras, capas e coroas que aparecem no corpo de quem usa um item (modulo Itens), feitas com Malhas. GeradorR6 monta
-- ReplicatedStorage.ArmadurasModelos com elas; Mochila copia para o personagem. Destino: ServerStorage
-- Cada desenho e feito no espaco do membro R6: -Z e a frente, +Y o alto. Membros: meia largura 1 (tronco) ou 0.5, meia altura 1,
-- meia profundidade 0.5. So os elmos (ModelosConjuntos) cobrem o rosto.
-- Nomes que o cliente conhece (ArmadurasVisual): "Nucleo" pulsa, "Pano" (numa dobradica) balanca com o andar.

local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())
local Neon, Metal, Fabric, Glass = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Glass
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

local M = {}

---------------------------------------------------------------- superficies que as placas vestem

-- Volta de cantos redondos em torno de um membro: u corre para a direita de quem olha de frente, v e a altura.
-- fat(u, v) = gordura a mais, para peito estufado e barriga cavada
local function volta(w, deep, r, fat)
	return function(u, v, h)
		local a, s = math.abs(u), if u < 0 then -1 else 1
		h += fat and fat(u, v) or 0
		local x, z, nx, nz
		if a < w - r then
			x, z, nx, nz = a, -deep, 0, -1
		elseif a < w - r + r * PI / 2 then
			local t = (a - w + r) / r
			nx, nz = math.sin(t), -math.cos(t)
			x, z = w - r + r * nx, -(deep - r) + r * nz
		else
			x, z, nx, nz = w, -(deep - r) + a - (w - r + r * PI / 2), 1, 0
		end
		return V(-s * (x + nx * h), v, z + nz * h)
	end
end
-- Cupula do ombro: u da a volta, v sobe do lado (0) ate o topo (1.33)
local function domo(w, low, high, power)
	power = power or 0.72
	return function(u, v, h)
		local f, a = math.clamp(v / 0.85, -0.6, PI / 2), u / w
		local c, s = math.max(math.cos(f), 0) ^ power, math.sign(f) * math.abs(math.sin(f)) ^ (if f < 0 then 1 else power)
		local x, z = math.sin(a), math.cos(a)
		local k = 1 / (math.abs(x) ^ 3 + math.abs(z) ^ 3) ^ (1 / 3)
		return V(-x * k * w * c, low + high * s, -z * k * w * c) + V(-x * math.cos(f), math.sin(f), -z * math.cos(f)) * h
	end
end

-- placa com debrum: uma folha de outra cor aparece em volta dela
local function dupla(d, ink, trim, contour, surface, o)
	o = o or {}
	local thick = o.grossa or 0.1
	local step = o.passo or 0.24
	if trim then
		d:placa(trim, thick * 0.62, contour, { curva = surface, encolhe = -(o.debrum or 0.035), chanfro = 0.02, passo = step })
	end
	d:placa(ink, thick, contour, { curva = surface, chanfro = o.chanfro or 0.035, passo = step })
end
-- o mesmo contorno do outro lado
local function espelho(list, s)
	local out = {}
	for i, q in list do
		out[i] = { q[1] * s, q[2], q[3] }
	end
	return out
end
-- metade direita de um contorno simetrico, de cima para baixo: completa a outra. wide alarga
local function inteiro(half, wide)
	local out = {}
	if wide then
		half = table.clone(half)
		for i, q in half do
			half[i] = { q[1] * wide, q[2], q[3] }
		end
	end
	for _, q in half do
		table.insert(out, q)
	end
	for i = #half, 1, -1 do
		if math.abs(half[i][1]) > 1e-4 then
			table.insert(out, { -half[i][1], half[i][2], half[i][3] })
		end
	end
	return out
end

-- casco de cantos arredondados: aneis { y, meia largura, meia profundidade, x, z }
local function casco(d, ink, rings, o)
	o = o or {}
	local power, each = 2 / (o.quina or 3.4), math.min(o.passo or 2, 2)
	local lists = {}
	for k = 1, 5 do
		local list = {}
		for i, r in rings do
			list[i] = r[k] or 0
		end
		lists[k] = Malhas.spline(list, each)
	end
	local last, n = #lists[1], o.lados or 20
	d:grade(ink, n, last + 1, true, function(i, j)
		local k = math.clamp(j, 1, last)
		local open = if j == 0 or j == last + 1 then 0 else 1
		local a = i / n * TAU
		local c, s = math.cos(a), math.sin(a)
		local x, z = math.sign(c) * math.abs(c) ^ power * lists[2][k] * open, math.sign(s) * math.abs(s) ^ power * lists[3][k] * open
		return V(lists[4][k] + x, lists[1][k], lists[5][k] + z), o.tom and o.tom((k - 1) / (last - 1), a)
	end)
end
-- friso em volta de um membro
local function friso(d, ink, y, w, z, r)
	casco(d, ink, { { y - r, w - 0.02, z - 0.02 }, { y, w + r, z + r }, { y + r, w - 0.02, z - 0.02 } }, { passo = 2 })
end
-- roupa de baixo: cobre o membro quadrado
local function forro(c, ink, hands)
	for name, d in c do
		if name ~= "Head" then
			local w = if name == "Torso" then 1.03 else 0.518
			local low = if string.find(name, "Arm") and not hands then -0.72 else -1.01
			casco(d, ink, { { low, w, 0.518 }, { 1.005, w, 0.518 } }, { quina = 40, passo = 1, lados = 32 }) -- quadrada: nem os cantos do corpo aparecem
		end
	end
end
local function corpo(...)
	local c = {}
	for _, name in { ... } do
		c[name] = Malhas.novo()
		c[name].leve = true -- uma armadura por jogador: poupa triangulos
	end
	return c
end
local FULL = { "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
-- desenha olhando para outro lado: 0 frente, PI costas; para fora do braco do lado s, -s * PI / 2
local function virado(d, angle, draw)
	local old = d.giro
	d.giro = old * CFrame.Angles(0, angle, 0)
	draw()
	d.giro = old
end
-- tira de pano rasgado presa em cima por uma dobradica
local function tira(d, color, x0, x1, top, base, z, seed, o)
	o = o or {}
	local mid = (x0 + x1) / 2
	local ink = { color, Fabric, "Pano", nil, CFrame.new(mid, top, z), seed }
	d:pano(ink, o.u or 7, 12, function(u, v)
		local x = x0 + (x1 - x0) * u
		local rag = if o.reto then -0.22 * (1 - math.abs(2 * u - 1)) else (math.noise(u * 5 + seed * 2.7, 1.3) + 0.35) * 0.7
		local fold = math.sin(u * PI * 2 + seed) * 0.06 * (0.3 + v)
		local hump = (o.lombo or 0) * math.sin(math.min(1, v * 7) * PI / 2) -- passa por cima das costas da armadura
		return V(mid + (x - mid) * (1 + (o.abre or 0.14) * v), top + (base + rag - top) * v, z + hump + (o.sai or 0.25) * v ^ 1.4 + fold), (0.66 + 0.34 * math.cos(u * PI * 2 + seed) ^ 2) * (1 - 0.35 * v)
	end, 0.05)
end
-- pelo: bolas em tufos ao longo de um arco nas costas e nos ombros
local function pelo(d, ink, wide, y, z, size, n)
	for i = 0, n do
		local u = i / n * 2 - 1
		local at = V(wide * math.sin(u * 1.75) / math.sin(1.75) * 1.02, y - 0.1 * u * u, z * math.cos(u * 1.95))
		d:bola(ink, at, V(size, size * 0.86, size) * (0.9 + 0.2 * math.noise(i * 1.7, 4.2)), function(dir)
			return 1 + 0.5 * math.noise(dir.X * 5 + i * 3, dir.Y * 5, dir.Z * 5) + 0.12 * math.abs(math.sin(dir.X * 9 + dir.Y * 7))
		end, 1.5, function(dir)
			return 0.72 + 0.28 * dir.Y
		end)
	end
end

---------------------------------------------------------------- Fivela Amassada: couro batido, tira cruzada e uma ombreira de ferro

function M.fivela()
	local c = corpo(table.unpack(FULL))
	local linen, hide, hide2 = { rgb(124, 112, 94), Fabric }, { rgb(112, 74, 48) }, { rgb(70, 46, 34) }
	local iron, rust, stitch = { rgb(132, 134, 144) }, { rgb(98, 84, 78) }, { rgb(204, 176, 132) }
	forro(c, linen, false)
	local t = c.Torso
	local chest = volta(1.02, 0.52, 0.22, function(u, v)
		return 0.1 * math.exp(-((v - 0.4) / 0.5) ^ 2)
	end)
	-- gibao de couro: duas abas que se cruzam, com costura
	local flap = { { -0.1, 0.72 }, { -0.5, 0.96 }, { -0.86, 0.92 }, { -1.3, 0.5, true }, { -1.35, -0.1, true }, { -1.25, -0.6 }, { 0.26, -0.62 }, { 0.2, 0, true } }
	for _, turn in { 0, PI } do
		virado(t, turn, function()
			dupla(t, hide, hide2, espelho(flap, -1), chest, { grossa = 0.09 })
			dupla(t, hide, hide2, flap, function(u, v, h)
				return chest(u, v, h + 0.05)
			end, { grossa = 0.09 })
			for s = -1, 1, 2 do
				for i = 0, 8 do -- pontos da costura
					local v = 0.5 - i * 0.12
					local u = (0.3 + 0.16 * (v + 0.5)) * s
					t:tubo(stitch, { chest(u - 0.045, v + 0.02, 0.14), chest(u + 0.045, v - 0.02, 0.14) }, 0.013, { lados = 5, passo = 1 })
				end
			end
		end)
	end
	-- tira cruzada com a fivela torta
	for _, turn in { 0, PI } do
		virado(t, turn, function()
			local s = if turn == 0 then 1 else -1
			dupla(t, hide2, nil, { { -0.98 * s, 0.9 }, { -0.66 * s, 1.0 }, { 0.98 * s, -0.36 }, { 0.84 * s, -0.56 } }, function(u, v, h)
				return chest(u, v, h + 0.12)
			end, { grossa = 0.07, chanfro = 0.025 })
		end)
	end
	local buckle = CFrame.new(chest(-0.02, 0.28, 0.24)) * CFrame.Angles(0, 0, 0.62)
	for i = 0, 3 do
		local a = i * PI / 2
		local function corner(k)
			local w = a + k * PI / 2 + PI / 4
			return buckle * V(math.cos(w) * 0.34, math.sin(w) * 0.34 + (if i == 1 and k == 0 then -0.05 else 0), if i % 2 == 0 then 0.02 else -0.02)
		end
		t:tubo(iron, { corner(0), corner(1) }, 0.05, { lados = 7, passo = 2 })
	end
	t:tubo(rust, { buckle * V(-0.24, 0, -0.03), buckle * V(0.26, 0.03, -0.06) }, { 0.035, 0.022 }, { lados = 6 })
	-- cinto, bolsa e saia de tiras
	casco(t, hide2, { { -0.78, 1.03, 0.55 }, { -0.74, 1.08, 0.6 }, { -0.54, 1.08, 0.6 }, { -0.5, 1.03, 0.55 } }, { passo = 1, quina = 6 })
	t:prisma(iron, { V(0, -0.64, -0.58), V(0, -0.64, -0.68) }, { 0.22, 0.18 }, 4, 0.5)
	t:bola(hide, V(0.78, -0.86, -0.5), V(0.46, 0.5, 0.34), nil, 1.5)
	t:tubo(hide2, { V(0.56, -0.74, -0.62), V(0.78, -0.8, -0.7), V(1, -0.74, -0.6) }, 0.06, { lados = 7 })
	local skirt = volta(1.06, 0.58, 0.2)
	for _, turn in { 0, PI } do
		virado(t, turn, function()
			for i = -2, 2 do
				local u, long = i * 0.44, if i % 2 == 0 then -1.42 else -1.3
				dupla(t, if i % 2 == 0 then hide else hide2, nil, { { u - 0.2, -0.72 }, { u + 0.2, -0.72 }, { u + 0.21, long + 0.16 }, { u, long }, { u - 0.21, long + 0.16 } }, function(a, v, h)
					return skirt(a, v, h + 0.12 * (-0.7 - v))
				end, { grossa = 0.06, chanfro = 0.02 })
				t:bola(iron, skirt(u, long + 0.3, 0.14), 0.09, nil, 0.75)
			end
		end)
	end
	for s = -1, 1, 2 do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		if s < 0 then -- ombreira de ferro amassada, so de um lado
			for i = 0, 2 do
				local w, y = 0.7 - i * 0.035, 0.62 - i * 0.2
				casco(arm, if i == 1 then rust else iron, { { y - 0.1, w, w, -0.05 }, { y + 0.14, w * 0.97, w * 0.97, -0.05 }, { y + 0.36, w * 0.76, w * 0.76, -0.02 }, { y + 0.47, w * 0.3, w * 0.3 } }, { quina = 2.9, tom = function(_, a)
					return 0.84 + 0.16 * math.sin(a * 5 + i)
				end })
			end
			for i = -1, 1 do
				arm:bola(rust, V(-0.74, 0.56, i * 0.36), 0.12, nil, 0.75)
			end
		else -- do outro, pano enrolado
			for i = 0, 2 do
				friso(arm, hide2, 0.72 - i * 0.2, 0.52, 0.52, 0.06)
			end
		end
		local wrist = volta(0.54, 0.54, 0.24)
		virado(arm, -s * PI / 2, function() -- bracal de couro com tres tiras
			dupla(arm, hide, hide2, { { -0.84, -0.06 }, { 0, 0.16 }, { 0.84, -0.06 }, { 0.8, -0.74 }, { 0, -0.84 }, { -0.8, -0.74 } }, wrist, { grossa = 0.1 })
		end)
		for i = 0, 2 do
			friso(arm, hide2, -0.18 - i * 0.24, 0.58, 0.58, 0.035)
			arm:bola(iron, V(0.16 * s, -0.18 - i * 0.24, -0.63), 0.1, nil, 0.75)
		end
		local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
		casco(leg, hide, { { -1, 0.54, 0.66, 0, -0.12 }, { -0.86, 0.55, 0.62, 0, -0.08 }, { -0.5, 0.54, 0.55 }, { -0.12, 0.57, 0.57 }, { -0.04, 0.55, 0.55 } })
		casco(leg, hide2, { { -0.22, 0.58, 0.58 }, { -0.12, 0.63, 0.63 }, { 0, 0.62, 0.62 }, { 0.04, 0.56, 0.56 } }, { passo = 2 })
		casco(leg, hide2, { { -1.02, 0.56, 0.7, 0, -0.14 }, { -0.92, 0.57, 0.71, 0, -0.14 }, { -0.88, 0.54, 0.66, 0, -0.12 } }, { passo = 1 })
		friso(leg, hide2, -0.6, 0.55, 0.56, 0.04)
		leg:prisma(iron, { V(0.3 * s, -0.6, -0.58), V(0.3 * s, -0.6, -0.65) }, { 0.12, 0.1 }, 4, 0.5)
	end
	return c
end

---------------------------------------------------------------- Peitoral do Vigia: cavaleiro de aco e ouro, pano azul-noite

function M.peitoral()
	local c = corpo(table.unpack(FULL))
	local navy, steel, dark = { rgb(34, 42, 74), Fabric }, { rgb(122, 132, 158) }, { rgb(62, 70, 96) }
	local gold, blue = { rgb(226, 176, 84), Metal }, { rgb(86, 164, 255), Neon, "Nucleo" }
	forro(c, navy, true)
	local t = c.Torso
	local chest = volta(1.04, 0.54, 0.34, function(u, v)
		return 0.15 * math.exp(-((v - 0.3) / 0.6) ^ 2) + 0.07 * math.max(0, 1 - math.abs(u) * 1.5)
	end)
	-- peito em duas placas, com a quina no meio, e a barriga em laminas
	local half = { { 0.02, 0.84 }, { 0.3, 0.98 }, { 0.74, 0.98 }, { 1.0, 0.7, true }, { 1.3, 0.32, true }, { 1.24, 0 }, { 0.7, -0.16, true }, { 0.02, -0.3 } }
	for _, turn in { 0, PI } do
		virado(t, turn, function()
			for s = -1, 1, 2 do
				dupla(t, steel, gold, espelho(half, s), chest, { grossa = 0.12, chanfro = 0.05 })
				t:tubo(dark, { chest(0.2 * s, 0.8, 0.13), chest(0.62 * s, 0.56, 0.13), chest(0.9 * s, 0.2, 0.13), chest(0.5 * s, -0.02, 0.13) }, { 0.006, 0.022, 0.02, 0.005 }, { lados = 6, passo = 4 })
			end
			for i = 0, 2 do
				local v = -0.16 - i * 0.18
				dupla(t, if i % 2 == 0 then dark else steel, if i == 2 then gold else nil, inteiro({ { 0, v - 0.1 }, { 0.6, v, true }, { 1.3, v + 0.06 }, { 1.3, v - 0.16 }, { 0.6, v - 0.2, true }, { 0, v - 0.3 } }), function(u, y, h)
					return chest(u, y, h - 0.02 - i * 0.01)
				end, { grossa = 0.1 })
			end
		end)
	end
	-- emblema: torre acesa dentro de um losango
	local badge = chest(0, 0.42, 0.16)
	t:prisma(gold, { badge + V(0, 0, 0.06), badge + V(0, 0, -0.04), badge + V(0, 0, -0.07) }, { 0.25, 0.25, 0.2 }, 4)
	t:prisma(dark, { badge + V(0, 0, -0.05), badge + V(0, 0, -0.085) }, { 0.19, 0.17 }, 4)
	t:prisma(blue, { badge + V(0, 0, -0.07), badge + V(0, 0, -0.12) }, { 0.1, 0.05 }, 4)
	-- gola alta de tres laminas
	for i = 0, 2 do
		local y = 0.96 + i * 0.1
		casco(t, if i == 1 then dark else steel, { { y - 0.06, 0.66 - i * 0.03, 0.5 - i * 0.01 }, { y + 0.03, 0.68 - i * 0.03, 0.52 - i * 0.01 }, { y + 0.07, 0.62 - i * 0.03, 0.47 - i * 0.01 } }, { passo = 2, quina = 2.6 })
	end
	casco(t, gold, { { 1.18, 0.6, 0.46 }, { 1.22, 0.64, 0.5 }, { 1.26, 0.6, 0.46 } }, { passo = 2, quina = 2.6 })
	-- cinto, tabardo e escarcelas
	casco(t, dark, { { -0.8, 1.05, 0.6 }, { -0.76, 1.1, 0.66 }, { -0.62, 1.1, 0.66 }, { -0.58, 1.05, 0.6 } }, { passo = 1, quina = 5 })
	friso(t, gold, -0.58, 1.08, 0.63, 0.03)
	friso(t, gold, -0.8, 1.08, 0.63, 0.03)
	t:prisma(gold, { V(0, -0.69, -0.62), V(0, -0.69, -0.78) }, { 0.2, 0.15 }, 6)
	tira(t, navy[1], -0.3, 0.3, -0.78, -1.9, -0.72, 1, { reto = true, sai = -0.16, abre = 0.1 })
	tira(t, navy[1], -0.74, 0.74, -0.78, -1.85, 0.68, 2, { reto = true, sai = 0.2, u = 10 })
	for s = -1, 1, 2 do
		t:tubo(gold, { V(0.26 * s, -0.84, -0.78), V(0.28 * s, -1.3, -0.84), V(0.29 * s, -1.68, -0.92) }, 0.02, { lados = 6 })
	end
	local hip = volta(1.1, 0.66, 0.34)
	for _, turn in { 0, PI } do
		virado(t, turn, function()
			for s = -1, 1, 2 do
				for i = 1, 0, -1 do
					local v = -0.72 - i * 0.26
					dupla(t, if i == 0 then steel else dark, gold, espelho({ { 0.36, v }, { 1.28, v + 0.02 }, { 1.34, v - 0.3 }, { 0.86, v - 0.46, true }, { 0.4, v - 0.3 } }, s), function(u, y, h)
						return hip(u, y, h + 0.3 * (-0.68 - y) - i * 0.04)
					end, { grossa = 0.1, debrum = 0.03 })
				end
			end
		end)
	end
	for s = -1, 1, 2 do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		-- ombreira redonda de tres laminas, com friso de ouro e crista
		for i = 2, 0, -1 do
			local w, y = 0.76 - i * 0.05, 0.6 - i * 0.24
			casco(arm, if i == 1 then dark else steel, { { y - 0.13, w, w, 0.07 * s }, { y + 0.1, w * 0.99, w * 0.99, 0.07 * s }, { y + 0.36, w * 0.82, w * 0.82, 0.04 * s }, { y + 0.52, w * 0.4, w * 0.4, 0.02 * s }, { y + 0.55, 0.05, 0.05 } }, { quina = 2.8 })
			casco(arm, gold, { { y - 0.16, w, w, 0.07 * s }, { y - 0.12, w + 0.035, w + 0.035, 0.07 * s }, { y - 0.08, w, w, 0.07 * s } }, { quina = 2.8, passo = 2 })
		end
		arm:tubo(gold, { V(0.5 * s, 0.56, -0.66), V(0.48 * s, 1.02, -0.36), V(0.46 * s, 1.14, 0), V(0.48 * s, 1.02, 0.36), V(0.5 * s, 0.56, 0.66) }, { 0.02, 0.06, 0.08, 0.06, 0.02 }, { lados = 8, passo = 4 })
		arm:prisma(blue, { V(0.8 * s, 0.68, 0), V(0.9 * s, 0.68, 0) }, { 0.14, 0.07 }, 4)
		arm:prisma(gold, { V(0.76 * s, 0.68, 0), V(0.86 * s, 0.68, 0) }, { 0.22, 0.17 }, 4)
		-- bracal em V, cotovelo e manopla
		local wrist = volta(0.55, 0.55, 0.3)
		casco(arm, dark, { { -0.74, 0.54, 0.54 }, { -0.4, 0.57, 0.57 }, { -0.04, 0.55, 0.55 } })
		virado(arm, -s * PI / 2, function()
			dupla(arm, steel, gold, inteiro({ { 0, 0.14 }, { 0.42, -0.04, true }, { 0.8, -0.12 }, { 0.72, -0.6 }, { 0.3, -0.7, true }, { 0, -0.78 } }), wrist, { grossa = 0.14, chanfro = 0.05 })
			arm:prisma(steel, { V(0, 0.06, -0.58), V(0, 0.16, -0.72), V(0, 0.34, -0.86) }, { 0.22, 0.17, 0.005 }, 4)
		end)
		casco(arm, steel, { { -1.06, 0.44, 0.46 }, { -1, 0.54, 0.56 }, { -0.8, 0.58, 0.59 }, { -0.7, 0.6, 0.6 }, { -0.66, 0.54, 0.54 } }, { passo = 2 })
		for i = -1, 1 do -- nos dos dedos
			arm:bola(dark, V(0.56 * s, -0.92, i * 0.28), V(0.16, 0.2, 0.24), nil, 1)
		end
		-- pernas
		local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
		local shin = volta(0.55, 0.55, 0.28)
		casco(leg, dark, { { -0.8, 0.54, 0.55 }, { -0.44, 0.56, 0.58, 0, 0.02 }, { -0.1, 0.54, 0.55 } })
		dupla(leg, steel, gold, inteiro({ { 0, 0.72 }, { 0.56, 0.84, true }, { 0.72, 0.5, true }, { 0.52, 0.24 }, { 0, 0.16 } }), shin, { grossa = 0.12 })
		dupla(leg, steel, gold, inteiro({ { 0, -0.06 }, { 0.5, -0.1, true }, { 0.72, -0.4, true }, { 0.5, -0.76 }, { 0, -0.84 } }), shin, { grossa = 0.14, chanfro = 0.05 })
		leg:tubo(gold, { V(0, -0.22, -0.7), V(0, -0.5, -0.72), V(0, -0.78, -0.69) }, { 0.01, 0.035, 0.01 }, { lados = 6 })
		leg:bola(steel, V(0, 0.02, -0.5), V(0.66, 0.46, 0.46), nil, 1.5)
		leg:prisma(gold, { V(0, 0.02, -0.68), V(0, 0.02, -0.79) }, { 0.13, 0.05 }, 4)
		casco(leg, steel, { { -1.01, 0.56, 0.76, 0, -0.18 }, { -0.92, 0.56, 0.74, 0, -0.17 }, { -0.8, 0.55, 0.62, 0, -0.07 }, { -0.72, 0.52, 0.54 } }, { passo = 3 })
		for i = 0, 1 do
			leg:tubo(dark, { V(-0.5, -0.94, -0.52 - i * 0.18), V(0, -0.78 - i * 0.05, -0.56 - i * 0.18), V(0.5, -0.94, -0.52 - i * 0.18) }, 0.028, { lados = 6 })
		end
	end
	return c
end

---------------------------------------------------------------- Coracao de Armadura: placas negras e rubras em volta de um coracao aceso

function M.coracao()
	local c = corpo(table.unpack(FULL))
	local cloth, black, deep = { rgb(30, 26, 32), Fabric }, { rgb(58, 52, 62) }, { rgb(34, 30, 37) }
	local red, wine = { rgb(196, 24, 42) }, rgb(120, 16, 30)
	local silver, gold, fire = { rgb(206, 202, 212) }, { rgb(214, 168, 96), Metal }, { rgb(255, 44, 54), Neon, "Nucleo" }
	forro(c, cloth, true)
	local t = c.Torso
	local chest = volta(1.04, 0.54, 0.3, function(u, v)
		return 0.13 * math.exp(-((v - 0.5) / 0.6) ^ 2) + 0.04 * math.min(1, math.abs(u) * 3)
	end)
	local function over(h0)
		return function(u, v, h)
			return chest(u, v, h + h0)
		end
	end
	-- costelas de tras, mais escuras, e as duas placas do peito abertas em volta do coracao
	local pec = { { 0.05, 0.9 }, { 0.34, 1 }, { 0.78, 0.99 }, { 1.06, 0.66, true }, { 1.26, 0.3 }, { 1, 0.06 }, { 0.62, 0 }, { 0.3, -0.16 }, { 0.14, 0.06 }, { 0.3, 0.36 }, { 0.12, 0.62 } }
	local rib = { { 0.1, -0.04 }, { 0.4, -0.14 }, { 1.3, 0.16 }, { 1.34, -0.1 }, { 0.86, -0.3, true }, { 0.42, -0.34 }, { 0.22, -0.24 } }
	for s = -1, 1, 2 do
		dupla(t, deep, red, espelho(rib, s), chest, { grossa = 0.1 })
		dupla(t, black, red, espelho(pec, s), over(0.03), { grossa = 0.14, chanfro = 0.055, debrum = 0.04 })
		-- recorte vermelho e risca de prata na placa
		t:placa(red, 0.03, espelho({ { 0.44, 0.86 }, { 0.8, 0.8 }, { 1, 0.5 }, { 0.84, 0.58 }, { 0.66, 0.72 } }, s), { curva = over(0.16), chanfro = 0.012 })
		t:tubo(silver, { chest(0.36 * s, 0.62, 0.17), chest(0.5 * s, 0.36, 0.18), chest(0.74 * s, 0.16, 0.17), chest(1.02 * s, 0.14, 0.15) }, { 0.004, 0.022, 0.018, 0.003 }, { lados = 6, passo = 4 })
		-- garras que seguram o coracao
		for i = -1, 1, 2 do
			t:prisma(gold, { chest(0.36 * s, 0.36 + i * 0.26, 0.12), chest(0.24 * s, 0.36 + i * 0.2, 0.27), chest(0.08 * s, 0.36 + i * 0.12, 0.27) }, { 0.07, 0.055, 0.003 }, 4)
		end
	end
	-- o coracao: cristal facetado, com veias acesas que descem
	local heart = chest(0, 0.36, 0.08)
	t:prisma(fire, { heart + V(0, 0.27, 0), heart + V(0, 0.08, 0), heart + V(0, -0.34, 0) }, { 0.004, 0.23, 0.004 }, 6)
	t:bola({ fire[1], Neon, "Halo", 0.82 }, heart, V(0.7, 0.9, 0.44), nil, 1)
	for s = -1, 1, 2 do
		t:tubo(fire, { chest(0.05 * s, 0.7, 0.06), chest(0.02 * s, 0.84, 0.05), chest(0.16 * s, 0.97, 0.03) }, { 0.022, 0.018, 0.004 }, { lados = 6 })
	end
	-- abdomen: laminas em V
	for i = 0, 2 do
		local v = -0.24 - i * 0.18
		dupla(t, if i % 2 == 0 then black else deep, if i == 1 then nil else red, inteiro({ { 0, v - 0.16 }, { 0.3, v - 0.02 }, { 0.66 - i * 0.03, v + 0.04 }, { 0.7 - i * 0.03, v - 0.12 }, { 0.3, v - 0.2 }, { 0, v - 0.36 } }), over(-0.02), { grossa = 0.1, debrum = 0.025 })
	end
	-- costas: espinha de placas e omoplatas
	virado(t, PI, function()
		for s = -1, 1, 2 do
			dupla(t, black, red, espelho({ { 0.16, 0.94 }, { 0.8, 0.98 }, { 1.24, 0.4 }, { 1.1, 0 }, { 0.5, -0.2 }, { 0.16, 0.2 } }, s), chest, { grossa = 0.12, chanfro = 0.05 })
		end
		for i = 0, 4 do
			local v = 0.78 - i * 0.3
			t:prisma(if i % 2 == 0 then silver else black, { chest(0, v + 0.2, 0.04), chest(0, v, 0.14), chest(0, v - 0.16, 0.06) }, { 0.06, 0.12, 0.03 }, 4)
		end
	end)
	-- gola alta aberta na frente: preta por fora, rubra por dentro
	for s = -1, 1, 2 do
		local function collar(u, v, h)
			local a = u * s
			local r = 0.72 + 0.16 * (v - 0.9) + h
			return V(math.sin(a) * r, v, math.cos(a) * r * 0.78 + 0.02)
		end
		-- u corre das costas (0) para a frente (2.5)
		dupla(t, black, gold, espelho({ { -0.02, 0.86 }, { 2.3, 0.86 }, { 2.05, 1.16 }, { 1.5, 1.32 }, { 0.9, 1.4 }, { 0.36, 1.58 }, { -0.02, 1.36 } }, s), function(u, v, h)
			return collar(u * s, v, h)
		end, { grossa = 0.07, debrum = 0.03, chanfro = 0.02, passo = 0.13 })
		t:grade(red, 20, 4, false, function(i, j)
			local u = i / 20 * 2.25
			local high = if u < 0.36 then 1.34 + 0.2 * u / 0.36 elseif u < 0.9 then 1.54 - 0.18 * (u - 0.36) / 0.54 elseif u < 1.5 then 1.36 - 0.08 * (u - 0.9) / 0.6 else 1.28 - 0.4 * (u - 1.5) / 0.75
			return collar(u, 0.86 + (high - 0.86) * j / 4, -0.012), 0.75
		end, s > 0)
	end
	-- cinto, saiote em pontas e abas de casaco
	casco(t, deep, { { -0.84, 1.04, 0.58 }, { -0.8, 1.09, 0.64 }, { -0.64, 1.09, 0.64 }, { -0.6, 1.04, 0.58 } }, { passo = 1, quina = 5 })
	friso(t, gold, -0.62, 1.06, 0.61, 0.025)
	t:prisma(gold, { V(0, -0.72, -0.6), V(0, -0.72, -0.76) }, { 0.24, 0.17 }, 4)
	t:prisma(fire, { V(0, -0.72, -0.72), V(0, -0.72, -0.82) }, { 0.1, 0.04 }, 4)
	local hip = volta(1.08, 0.64, 0.3)
	for _, turn in { 0, PI } do
		virado(t, turn, function()
			for s = -1, 1, 2 do
				local function flare(u, v, h)
					return hip(u, v, h + 0.34 * (-0.7 - v))
				end
				dupla(t, deep, red, espelho({ { 0.84, -0.78 }, { 1.5, -0.78 }, { 1.52, -1.2 }, { 1.2, -1.62 }, { 0.92, -1.2 } }, s), flare, { grossa = 0.08 })
				dupla(t, black, red, espelho({ { 0.3, -0.76 }, { 1.02, -0.76 }, { 1.02, -1.12 }, { 0.66, -1.46 }, { 0.34, -1.14 } }, s), function(u, v, h)
					return flare(u, v, h + 0.05)
				end, { grossa = 0.11, chanfro = 0.045 })
			end
		end)
	end
	for s = -1, 1, 2 do
		tira(t, wine, 0.04 * s, 0.98 * s, -0.78, -2.5, 0.62, 3 + s, { sai = 0.42, u = 9 })
	end
	for s = -1, 1, 2 do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		-- ombreira: tres folhas pontudas que sobem para fora, com esporoes
		casco(arm, deep, { { 0.1, 0.56, 0.56 }, { 0.5, 0.62, 0.62, 0.03 * s }, { 0.9, 0.58, 0.58, 0.02 * s }, { 1.08, 0.3, 0.3 } }, { quina = 3.2 })
		virado(arm, -s * PI / 2, function()
			local low, top = domo(0.66, 0.28, 0.6), domo(0.7, 0.5, 0.62)
			dupla(arm, deep, red, inteiro({ { 0, -0.5 }, { 0.44, -0.26 }, { 0.94, -0.2 }, { 1.06, 0.16 }, { 0.6, 0.4 }, { 0, 0.44 } }, 1.4), low, { grossa = 0.1 })
			dupla(arm, black, red, inteiro({ { 0, -0.36 }, { 0.3, -0.1 }, { 0.8, -0.14 }, { 1.06, -0.04 }, { 1.14, 0.34 }, { 1.08, 1 }, { 0.5, 1.24 }, { 0, 1.28 } }, 1.5), top, { grossa = 0.13, chanfro = 0.05, debrum = 0.045 })
			arm:placa(red, 0.03, inteiro({ { 0, -0.12 }, { 0.2, 0.16 }, { 0.56, 0.24 }, { 0.24, 0.42 }, { 0, 0.86 } }), { curva = function(u, v, h)
				return top(u, v, h + 0.12)
			end, chanfro = 0.012 })
			arm:prisma(fire, { top(0, 0.1, 0.13), top(0, 0.2, 0.22), top(0, 0.44, 0.13) }, { 0.004, 0.07, 0.004 }, 4)
		end)
		for i = -1, 1 do
			arm:prisma(silver, { V(0.44 * s, 0.98, i * 0.34), V(0.72 * s, 1.24 - math.abs(i) * 0.06, i * 0.42), V(0.9 * s, 1.72 - math.abs(i) * 0.34, i * 0.6) }, { 0.13, 0.085, 0.003 }, 4)
			arm:prisma(deep, { V(0.34 * s, 0.9, i * 0.32), V(0.5 * s, 1.08, i * 0.36) }, { 0.19, 0.14 }, 6)
		end
		-- bracal que abre em lamina no cotovelo
		local wrist = volta(0.55, 0.55, 0.28)
		casco(arm, deep, { { -0.78, 0.53, 0.53 }, { -0.4, 0.56, 0.56 }, { -0.02, 0.54, 0.54 } })
		virado(arm, -s * PI / 2, function()
			local function open(u, v, h)
				return wrist(u, v, h + 0.22 * math.max(0, v + 0.3) ^ 1.3)
			end
			dupla(arm, black, red, inteiro({ { 0, 0.42 }, { 0.22, 0.06 }, { 0.72, 0 }, { 0.8, -0.3 }, { 0.5, -0.66 }, { 0, -0.8 } }), open, { grossa = 0.14, chanfro = 0.05 })
			arm:tubo(fire, { open(0, 0.16, 0.15), open(0, -0.2, 0.16), open(0, -0.66, 0.15) }, { 0.004, 0.026, 0.004 }, { lados = 6 })
			for k = -1, 1, 2 do
				arm:tubo(silver, { open(0.14 * k, 0.02, 0.15), open(0.34 * k, -0.24, 0.15), open(0.2 * k, -0.6, 0.15) }, { 0.003, 0.018, 0.003 }, { lados = 6 })
			end
		end)
		casco(arm, black, { { -1.06, 0.42, 0.44 }, { -1, 0.53, 0.55 }, { -0.82, 0.57, 0.58 }, { -0.74, 0.55, 0.55 } }, { passo = 2 })
		for i = -1, 1 do -- garras nos dedos
			arm:prisma(silver, { V(0.52 * s, -0.84, i * 0.28), V(0.62 * s, -0.96, i * 0.29), V(0.54 * s, -1.2, i * 0.3) }, { 0.1, 0.085, 0.003 }, 4)
		end
		-- pernas: coxote, joelho em ponta, greva com quina e bota em bico
		local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
		local shin = volta(0.55, 0.55, 0.26, function(u, v)
			return 0.06 * math.max(0, 1 - math.abs(u) * 3)
		end)
		dupla(leg, black, red, inteiro({ { 0, 0.5 }, { 0.3, 0.72 }, { 0.8, 0.7 }, { 0.84, 0.3 }, { 0.44, 0.14 }, { 0, 0.02 } }), shin, { grossa = 0.11 })
		casco(leg, deep, { { -0.84, 0.54, 0.56 }, { -0.4, 0.56, 0.58 }, { -0.04, 0.54, 0.55 } })
		dupla(leg, black, red, inteiro({ { 0, 0.02 }, { 0.3, -0.14 }, { 0.78, -0.08 }, { 0.8, -0.44 }, { 0.46, -0.74 }, { 0, -0.88 } }), shin, { grossa = 0.14, chanfro = 0.05 })
		leg:prisma(silver, { V(0, -0.2, -0.6), V(0, 0.06, -0.78), V(0, 0.48, -0.72) }, { 0.1, 0.16, 0.003 }, 4)
		leg:prisma(fire, { V(0, -0.04, -0.8), V(0, 0.08, -0.93), V(0, 0.24, -0.82) }, { 0.003, 0.05, 0.003 }, 4)
		leg:tubo(silver, { V(0, -0.3, -0.75), V(0, -0.56, -0.77), V(0, -0.84, -0.73) }, { 0.004, 0.028, 0.004 }, { lados = 6 })
		casco(leg, black, { { -1.01, 0.54, 0.74, 0, -0.18 }, { -0.94, 0.55, 0.74, 0, -0.18 }, { -0.82, 0.54, 0.6, 0, -0.06 }, { -0.76, 0.5, 0.52 } }, { passo = 3 })
		leg:prisma(silver, { V(0, -0.86, -0.72), V(0, -0.92, -0.96), V(0, -0.97, -1.16) }, { 0.2, 0.12, 0.003 }, 4)
	end
	return c
end

---------------------------------------------------------------- Couraca da Nevasca: placas brancas, pelo, cristais de gelo e um floco aceso

function M.nevasca()
	local c = corpo(table.unpack(FULL))
	local cloth, white, silver = { rgb(38, 62, 118), Fabric }, { rgb(232, 240, 252) }, { rgb(160, 184, 220), Metal }
	local blue, fur = { rgb(74, 118, 196) }, { rgb(246, 250, 255), Fabric }
	local ice, clear, glow = { rgb(150, 220, 255), Glass, nil, 0.2 }, { rgb(206, 242, 255), Neon, nil, 0.35 }, { rgb(120, 218, 255), Neon, "Nucleo" }
	forro(c, cloth, true)
	local function crystal(d, a, b, wide) -- cristal de seis faces com a luz por dentro
		local way = b - a
		d:prisma(ice, { a, a + way * 0.66, b }, { wide * 0.78, wide, 0.003 }, 6)
		d:prisma(clear, { a, a + way * 0.62, a + way * 0.9 }, { wide * 0.34, wide * 0.4, 0.002 }, 6)
	end
	local t = c.Torso
	local chest = volta(1.04, 0.54, 0.34, function(u, v)
		return 0.13 * math.exp(-((v - 0.5) / 0.7) ^ 2) + 0.06 * math.max(0, 1 - math.abs(u) * 1.4)
	end)
	local function over(h0)
		return function(u, v, h)
			return chest(u, v, h + h0)
		end
	end
	for _, turn in { 0, PI } do
		virado(t, turn, function()
			for s = -1, 1, 2 do -- asas brancas sobre uma folha azul
				dupla(t, blue, silver, espelho({ { 0, 0.1 }, { 0.5, 0.36 }, { 1.3, 0.36 }, { 1.3, -0.12 }, { 0.6, -0.34 }, { 0, -0.5 } }, s), chest, { grossa = 0.08 })
				dupla(t, white, silver, espelho({ { 0.02, 0.76 }, { 0.34, 0.98 }, { 0.8, 0.98 }, { 1.2, 0.5, true }, { 1.3, 0.1 }, { 0.84, 0.22 }, { 0.66, -0.16 }, { 0.52, -0.02 }, { 0.3, -0.34 }, { 0.02, -0.2 } }, s), over(0.05), { grossa = 0.12, chanfro = 0.05 })
				t:tubo(glow, { chest(0.3 * s, 0.84, 0.175), chest(0.72 * s, 0.64, 0.175), chest(1.02 * s, 0.34, 0.16) }, { 0.004, 0.02, 0.004 }, { lados = 6, passo = 4 })
			end
			for i = 0, 1 do
				local v = -0.3 - i * 0.2
				dupla(t, white, silver, inteiro({ { 0, v - 0.1 }, { 0.5, v + 0.02, true }, { 0.9, v + 0.08 }, { 0.86, v - 0.1 }, { 0.4, v - 0.18, true }, { 0, v - 0.3 } }), over(-0.01), { grossa = 0.1, debrum = 0.025 })
			end
		end)
	end
	-- floco de neve no peito
	local hub = chest(0, 0.34, 0.2)
	t:prisma(silver, { hub + V(0, 0, 0.1), hub + V(0, 0, -0.02) }, { 0.3, 0.26 }, 6)
	for i = 0, 5 do
		local a = i * TAU / 6 + PI / 6
		local function q(r, turn)
			local w = a + (turn or 0)
			return hub + V(math.cos(w) * r, math.sin(w) * r, -0.035 + r * 0.1)
		end
		t:tubo(glow, { q(0), q(0.36) }, { 0.024, 0.008 }, { lados = 6, passo = 1 })
		for s = -1, 1, 2 do
			t:tubo(glow, { q(0.17), q(0.28, 0.38 * s) }, { 0.018, 0.005 }, { lados = 5, passo = 1 })
		end
	end
	crystal(t, hub + V(0, 0, 0), hub + V(0, 0, -0.16), 0.08)
	-- gola de pelo, com cristais atras
	pelo(t, fur, 1.02, 1.08, 0.5, 0.52, 14)
	for i = -2, 2 do
		crystal(t, V(i * 0.3, 0.9, 0.58), V(i * 0.46, 1.62 - math.abs(i) * 0.2, 0.86), 0.11 - math.abs(i) * 0.012)
	end
	-- cinto e panos compridos
	casco(t, silver, { { -0.82, 1.04, 0.58 }, { -0.78, 1.09, 0.64 }, { -0.64, 1.09, 0.64 }, { -0.6, 1.04, 0.58 } }, { passo = 1, quina = 5 })
	t:prisma(white, { V(0, -0.71, -0.6), V(0, -0.71, -0.74) }, { 0.26, 0.2 }, 6)
	crystal(t, V(0, -0.71, -0.7), V(0, -0.71, -0.86), 0.11)
	tira(t, cloth[1], -0.32, 0.32, -0.8, -2.1, -0.7, 1, { reto = true, sai = -0.2, abre = 0.16 })
	tira(t, cloth[1], -1, -0.02, -0.8, -2.4, 0.64, 2, { sai = 0.34, u = 9 })
	tira(t, cloth[1], 0.02, 1, -0.8, -2.4, 0.64, 5, { sai = 0.34, u = 9 })
	local hip = volta(1.08, 0.64, 0.3)
	for _, turn in { 0, PI } do
		virado(t, turn, function()
			for s = -1, 1, 2 do
				dupla(t, white, silver, espelho({ { 0.38, -0.76 }, { 1.44, -0.76 }, { 1.5, -1.06 }, { 1.12, -1.3 }, { 0.98, -1.16 }, { 0.72, -1.44 }, { 0.42, -1.1 } }, s), function(u, v, h)
					return hip(u, v, h + 0.34 * (-0.7 - v))
				end, { grossa = 0.11, chanfro = 0.045 })
			end
		end)
	end
	for s = -1, 1, 2 do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		casco(arm, blue, { { 0.08, 0.56, 0.56 }, { 0.5, 0.62, 0.62, 0.03 * s }, { 0.88, 0.56, 0.56, 0.02 * s }, { 1.05, 0.3, 0.3 } }, { quina = 3.2 })
		virado(arm, -s * PI / 2, function()
			local low, top = domo(0.66, 0.26, 0.6), domo(0.71, 0.5, 0.6)
			dupla(arm, white, silver, inteiro({ { 0, -0.52 }, { 0.24, -0.3 }, { 0.6, -0.4 }, { 0.98, -0.16 }, { 1.06, 0.16 }, { 0.6, 0.4 }, { 0, 0.44 } }, 1.4), low, { grossa = 0.1 })
			dupla(arm, white, silver, inteiro({ { 0, -0.34 }, { 0.26, -0.12 }, { 0.6, -0.22 }, { 0.9, -0.02 }, { 1.1, -0.1 }, { 1.14, 0.4 }, { 1.08, 1 }, { 0.5, 1.24 }, { 0, 1.28 } }, 1.5), top, { grossa = 0.13, chanfro = 0.05 })
			arm:tubo(glow, { top(-0.84, 0.16, 0.135), top(-0.4, 0.06, 0.135), top(0, -0.1, 0.135), top(0.4, 0.06, 0.135), top(0.84, 0.16, 0.135) }, { 0.003, 0.02, 0.024, 0.02, 0.003 }, { lados = 6, passo = 4 })
		end)
		-- cristais que nascem da ombreira
		for _, q in { { 0.5, 1.02, 0, 1.06, 1.9, 0.02, 0.15 }, { 0.44, 1, -0.3, 0.82, 1.62, -0.58, 0.115 }, { 0.44, 1, 0.3, 0.84, 1.66, 0.56, 0.12 }, { 0.7, 0.86, -0.16, 1.34, 1.3, -0.26, 0.1 }, { 0.7, 0.86, 0.2, 1.3, 1.24, 0.34, 0.09 }, { 0.3, 1.06, 0.06, 0.42, 1.56, 0.16, 0.085 } } do
			crystal(arm, V(q[1] * s, q[2], q[3]), V(q[4] * s, q[5], q[6]), q[7])
		end
		local wrist = volta(0.55, 0.55, 0.3)
		casco(arm, blue, { { -0.78, 0.53, 0.53 }, { -0.4, 0.56, 0.56 }, { -0.02, 0.54, 0.54 } })
		virado(arm, -s * PI / 2, function()
			dupla(arm, white, silver, inteiro({ { 0, 0.26 }, { 0.2, 0 }, { 0.5, 0.06 }, { 0.82, -0.14 }, { 0.72, -0.58 }, { 0.3, -0.7 }, { 0, -0.8 } }), wrist, { grossa = 0.14, chanfro = 0.05 })
			for i = 0, 2 do -- lascas ao longo do bracal
				crystal(arm, V(0, -0.5 + i * 0.22, -0.62), V(0, -0.2 + i * 0.26, -0.94 - i * 0.03), 0.075)
			end
		end)
		casco(arm, silver, { { -1.06, 0.42, 0.44 }, { -1, 0.53, 0.55 }, { -0.84, 0.57, 0.58 }, { -0.76, 0.55, 0.55 } }, { passo = 2 })
		for i = 0, 9 do -- punho de pelo
			local a = i / 10 * TAU
			arm:bola(fur, V(math.cos(a) * 0.56, -0.72, math.sin(a) * 0.56), V(0.36, 0.26, 0.36), function(dir)
				return 1 + 0.5 * math.noise(dir.X * 5 + i * 3, dir.Y * 5, dir.Z * 5)
			end, 1)
		end
		local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
		local shin = volta(0.55, 0.55, 0.28)
		dupla(leg, white, silver, inteiro({ { 0, 0.7 }, { 0.56, 0.84, true }, { 0.78, 0.5 }, { 0.44, 0.26 }, { 0, 0.1 } }), shin, { grossa = 0.11 })
		casco(leg, blue, { { -0.84, 0.54, 0.56 }, { -0.4, 0.56, 0.58 }, { -0.04, 0.54, 0.55 } })
		dupla(leg, white, silver, inteiro({ { 0, -0.04 }, { 0.3, -0.16 }, { 0.76, -0.1 }, { 0.78, -0.44 }, { 0.44, -0.72 }, { 0, -0.86 } }), shin, { grossa = 0.14, chanfro = 0.05 })
		crystal(leg, V(0, -0.14, -0.58), V(0, 0.44, -0.86), 0.14)
		crystal(leg, V(0.14, -0.12, -0.56), V(0.3, 0.26, -0.78), 0.085)
		crystal(leg, V(-0.14, -0.12, -0.56), V(-0.3, 0.26, -0.78), 0.085)
		leg:tubo(glow, { V(0, -0.28, -0.7), V(0, -0.52, -0.71), V(0, -0.8, -0.69) }, { 0.003, 0.024, 0.003 }, { lados = 6 })
		casco(leg, white, { { -1.01, 0.55, 0.74, 0, -0.18 }, { -0.93, 0.56, 0.74, 0, -0.18 }, { -0.82, 0.54, 0.6, 0, -0.06 }, { -0.76, 0.5, 0.52 } }, { passo = 3 })
		friso(leg, silver, -0.78, 0.54, 0.56, 0.04)
	end
	return c
end

---------------------------------------------------------------- capas

-- cinco tiras que balancam uma depois da outra
local function capa(t, color, color2, top, base, wide)
	for i = -2, 2 do
		local mid, half = i * wide * 0.4, wide * 0.27
		local back = if i % 2 == 0 then 0.6 else 0.66
		tira(t, if i % 2 == 0 then color else color2, mid - half, mid + half, top - 0.06 * i * i, base + 0.12 * math.abs(i), back, i * 1.7 + 9, { sai = 0.3, u = 8, abre = 0.2, lombo = 0.27 })
	end
end

-- Manto do Carrasco: meia capa rasgada, capuz caido, corrente e argola de ferro
function M.manto()
	local c = corpo("Torso")
	local t = c.Torso
	local iron, cloth = { rgb(150, 152, 164), Metal }, { rgb(70, 22, 32), Fabric }
	capa(t, rgb(92, 24, 36), rgb(64, 18, 30), 0.96, -1.9, 1.02)
	-- capuz caido nos ombros
	for i = 0, 2 do
		t:tubo(cloth, { V(-0.66, 1, -0.42 + i * 0.06), V(-0.92 + i * 0.05, 1.04 + i * 0.08, 0.06), V(-0.56, 1.06 + i * 0.1, 0.56 + i * 0.06), V(0, 1.02 + i * 0.12, 0.72 + i * 0.08), V(0.56, 1.06 + i * 0.1, 0.56 + i * 0.06), V(0.92 - i * 0.05, 1.04 + i * 0.08, 0.06), V(0.66, 1, -0.42 + i * 0.06) }, { 0.07, 0.16, 0.2, 0.22, 0.2, 0.16, 0.07 }, { lados = 9, passo = 5, chato = 0.8, tom = function(f)
			return 0.72 + 0.28 * math.sin(f * 40 + i) ^ 2
		end })
	end
	t:tubo(cloth, { V(0, 0.98, 0.9), V(0, 0.6, 1.12), V(0, 0.16, 1.04) }, { 0.3, 0.22, 0.03 }, { lados = 9, passo = 4 })
	for s = -1, 1, 2 do
		t:argola(iron, CFrame.new(0.68 * s, 0.92, -0.62), 0.14, 0.04, 16)
		t:prisma(iron, { V(0.68 * s, 0.92, -0.6), V(0.68 * s, 0.92, -0.7) }, { 0.09, 0.05 }, 4)
	end
	for i = 0, 8 do -- corrente
		local u = i / 8 * 2 - 1
		t:argola(iron, CFrame.new(0.56 * u, 0.74 + 0.16 * u * u, -0.8 + 0.1 * u * u) * CFrame.Angles(0, if i % 2 == 0 then 0.2 else 1.35, 0.3 * u), 0.085, 0.022, 10)
	end
	return c
end

-- Manto do Trono Vazio: capa real comprida, gola de pelo escuro e broche com a brasa
function M.mantorei()
	local c = corpo("Torso")
	local t = c.Torso
	local gold, fire = { rgb(226, 176, 84), Metal }, { rgb(255, 52, 60), Neon, "Nucleo" }
	capa(t, rgb(150, 22, 38), rgb(106, 16, 30), 0.98, -2.7, 1.14)
	pelo(t, { rgb(74, 62, 68), Fabric }, 1.12, 1.06, 0.54, 0.56, 15)
	for s = -1, 1, 2 do
		t:tubo(gold, { V(0.9 * s, 0.94, -0.5), V(0.5 * s, 0.76, -0.78), V(0.12 * s, 0.66, -0.86) }, { 0.03, 0.045, 0.03 }, { lados = 7 })
		t:prisma(gold, { V(0.94 * s, 0.94, -0.44), V(0.94 * s, 0.94, -0.64) }, { 0.19, 0.13 }, 6)
		t:prisma(fire, { V(0.94 * s, 0.94, -0.6), V(0.94 * s, 0.94, -0.7) }, { 0.08, 0.03 }, 6)
	end
	t:prisma(gold, { V(0, 0.64, -0.74), V(0, 0.64, -0.92) }, { 0.24, 0.17 }, 4)
	t:prisma(fire, { V(0, 0.64, -0.88), V(0, 0.64, -1) }, { 0.12, 0.05 }, 4)
	return c
end

---------------------------------------------------------------- coroa e aneis

-- Coroa Partida: aro de ouro com pontas altas; uma quebrou, outra falta
function M.coroa()
	local c = corpo("Head")
	local h = c.Head
	local gold, old, fire = { rgb(240, 176, 70) }, { rgb(160, 104, 44) }, { rgb(255, 52, 60), Neon, "Nucleo" }
	local R = 0.66
	local function band(u, v, k)
		local a = u / R
		local r = R + 0.16 * (v - 0.36) + k
		return V(-math.sin(a) * r, v, -math.cos(a) * r)
	end
	casco(h, old, { { 0.3, R - 0.04, R - 0.04 }, { 0.34, R + 0.05, R + 0.05 }, { 0.4, R + 0.05, R + 0.05 }, { 0.44, R - 0.02, R - 0.02 } }, { quina = 2, passo = 2, lados = 32 })
	for i = 0, 7 do
		if i ~= 5 then
			local u, half = i / 8 * TAU * R, TAU * R / 16 + 0.01
			local tall = if i == 0 then 1.24 elseif i % 2 == 0 then 1.02 else 0.84
			local line = if i == 3 then { { u - half, 0.38 }, { u + half, 0.38 }, { u + half, 0.5 }, { u + 0.1, 0.62 }, { u + 0.03, 0.76 }, { u - 0.03, 0.66 }, { u - 0.1, 0.7 }, { u - half, 0.5 } } -- quebrada
				else { { u - half, 0.38 }, { u + half, 0.38 }, { u + half, 0.5 }, { u + 0.12, 0.6 }, { u + 0.07, tall - 0.22 }, { u, tall }, { u - 0.07, tall - 0.22 }, { u - 0.12, 0.6 }, { u - half, 0.5 } }
			h:placa(gold, 0.08, line, { curva = band, chanfro = 0.03, passo = 0.12 })
			-- por dentro tambem se ve
			h:placa(old, 0.02, line, { curva = function(a, v, k)
				return band(2 * u - a, v, -k) * 1
			end, chanfro = 0.01, passo = 0.12 })
			if i ~= 3 then
				h:prisma(if i % 2 == 0 then fire else old, { band(u, 0.5, 0.05), band(u, 0.5, 0.15) }, { if i == 0 then 0.1 else 0.075, 0.03 }, 4)
			end
		end
	end
	return c
end

-- No R6 nao ha dedos: o anel vira uma pulseira larga na mao esquerda
local function anel(band, gem, glows)
	local c = corpo("Left Arm")
	local d = c["Left Arm"]
	casco(d, band, { { -0.8, 0.58, 0.58 }, { -0.77, 0.64, 0.64 }, { -0.68, 0.64, 0.64 }, { -0.65, 0.58, 0.58 } }, { passo = 2, quina = 3 })
	local ink = if glows then { gem, Neon, "Nucleo" } else { gem, Metal }
	d:prisma(band, { V(-0.6, -0.72, 0), V(-0.72, -0.72, 0) }, { 0.19, 0.15 }, 6)
	d:prisma(ink, { V(-0.7, -0.72, 0), V(-0.8, -0.72, 0) }, { 0.11, 0.05 }, 6)
	if glows == "fogo" then
		for i = -1, 1 do
			d:chama(ink, CFrame.new(-0.74, -0.66, i * 0.1), 0.42 - math.abs(i) * 0.14, 0.11, 0.05)
		end
	end
	return c
end
function M.anelferro()
	return anel({ rgb(140, 144, 154), Metal }, rgb(206, 210, 220), nil)
end
function M.anelbrasa()
	return anel({ rgb(120, 92, 76), Metal }, rgb(255, 128, 48), "brasa")
end
function M.chama()
	return anel({ rgb(226, 176, 84), Metal }, rgb(255, 60, 54), "fogo")
end

---------------------------------------------------------------- montagem

M.NOMES = { "fivela", "peitoral", "coracao", "nevasca", "manto", "mantorei", "coroa", "anelferro", "anelbrasa", "chama" }
local SIZES = { Head = V(2, 1, 1), Torso = V(2, 2, 1) }

-- os conjuntos com elmo ficam num modulo a parte
M.FERRAMENTAS = { -- ModelosConjuntos acrescenta as dele aqui; ModelosChefes tambem usa
	volta = volta, domo = domo, dupla = dupla, espelho = espelho, inteiro = inteiro, casco = casco, friso = friso,
	forro = forro, corpo = corpo, virado = virado, capa = capa, FULL = FULL,
}
local conjuntos = require(game:GetService("ServerStorage").ModelosConjuntos:Clone())(M.FERRAMENTAS)
M.PESADAS = conjuntos.NOMES -- demoram mais: RefazMalhas as deixa por ultimo, uma de cada vez
for _, name in conjuntos.NOMES do
	M[name] = conjuntos[name]
	table.insert(M.NOMES, name)
end

-- Refaz as pecas dentro de `model` (um bloco invisivel por membro, com as malhas soldadas nele)
function M.montar(model)
	local triangles = 0
	for limb, drawing in M[model.Name]() do
		local base = model:FindFirstChild(limb)
		if not base then
			base = Instance.new("Part")
			base.Name, base.Size, base.Transparency = limb, SIZES[limb] or V(1, 2, 1), 1
			base.CanCollide, base.CanTouch, base.CanQuery, base.Massless, base.CastShadow = false, false, false, true, false
			base.CFrame = CFrame.new(({ ["Left Arm"] = V(-1.5, 0, 0), ["Right Arm"] = V(1.5, 0, 0), ["Left Leg"] = V(-0.5, -2, 0), ["Right Leg"] = V(0.5, -2, 0), Head = V(0, 1.5, 0) })[limb] or V(0, 0, 0))
			base.Parent = model
		end
		for _, piece in base:GetChildren() do
			piece:Destroy()
		end
		triangles += drawing:montar(base, nil, model.Name .. "/" .. limb)
		task.wait()
	end
	return triangles
end

return M
