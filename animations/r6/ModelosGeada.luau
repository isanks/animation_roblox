-- As pecas de gelo das habilidades da Geada, feitas com Malhas: o dragao de neve (cabeca, queixo, corpo, pata, cauda), a pena e
-- o osso das asas, a petala do lotus, os espinhos e o floco do chao. GeradorR6 monta ReplicatedStorage.PecasGeada com elas;
-- EfeitosGeada copia, junta e anima. Destino: ServerStorage
-- Cada desenho fica em volta da origem: -Z e a frente, +Y o alto. Nomes: "Nucleo" brilha, "Halo" e brilho solto.

local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())
local Neon, Glass = Enum.Material.Neon, Enum.Material.Glass
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos = math.sin, math.cos

local SNOW, PALE, ICE, DEEP, NIGHT = { rgb(236, 245, 255) }, { rgb(192, 222, 246) }, { rgb(128, 190, 238) }, { rgb(58, 104, 174) }, { rgb(14, 24, 48) }
local CLEAR = { rgb(178, 230, 255), Glass, nil, 0.3 }
local GLOW, HALO = { rgb(96, 222, 255), Neon, "Nucleo" }, { rgb(120, 228, 255), Neon, "Halo", 0.55 }

local M = {}

-- Secoes ao longo de Z { z, meia largura, alto, baixo }: cranio e queixo
local function casco(d, ink, rows, sides, tone)
	local lists = { {}, {}, {}, {} }
	for i, r in rows do
		for k = 1, 4 do
			lists[k][i] = r[k]
		end
	end
	for k = 1, 4 do
		lists[k] = Malhas.spline(lists[k], 5)
	end
	local z, w, hi, lo = lists[1], lists[2], lists[3], lists[4]
	d:grade(ink, sides, #z - 1, true, function(i, j)
		local a, k = i / sides * TAU, j + 1
		local c, s = cos(a), sin(a)
		local middle = lo[k] + (hi[k] - lo[k]) * 0.42
		local x = math.sign(c) * math.abs(c) ^ 0.8 * math.max(w[k], 0.001)
		local y = middle + (if s > 0 then (hi[k] - middle) * s ^ 0.85 else (middle - lo[k]) * -((-s) ^ 0.7))
		return V(x, y, z[k]), tone and tone(x, y, z[k])
	end)
end

-- Cristal: prisma que afina num bico. bend = desvio da ponta
local function shard(d, ink, from, to, wide, sides, belly)
	local way = to - from
	d:prisma(ink, { from, from + way * (belly or 0.3), to }, { wide * 0.7, wide, 0.004 }, sides or 5, from.X * 7)
end

-- Escama em losango com nervura, deitada para tras sobre um tubo de raio r
local function scale(d, ink, a, r, z, wide, long, lift, squash)
	local function at(angle, radius, depth)
		return V(sin(angle) * radius, cos(angle) * radius * (squash or 1), depth)
	end
	local front, tip = at(a, r * 0.97, z - 0.3 * long), at(a, r + lift, z + 0.7 * long)
	local left, right = at(a - wide / 2, r, z + 0.2 * long), at(a + wide / 2, r, z + 0.2 * long)
	local ridge, out = at(a, r + lift * 0.75 + 0.06, z + 0.18 * long), at(a, 1, 0)
	for _, f in { { front, left }, { left, tip }, { tip, right }, { right, front } } do
		d:faceta(ink, f[1], f[2], ridge, ridge, out)
	end
	d:faceta(DEEP, left, tip, right, left, -out) -- por baixo, mais escura
end

---------------------------------------------------------------- dragao: cabeca de uns 4 studs, pescoco em z = 1.4
function M.cabeca()
	local d = Malhas.novo()
	local function shade(x, y, z) -- mais escuro em volta dos olhos e no fundo da boca
		local eye = math.exp(-((math.abs(x) - 0.62) ^ 2 + (y - 0.3) ^ 2 + (z + 0.75) ^ 2) * 9)
		return math.clamp(1 - 0.75 * eye - (if y < -0.2 then 0.5 else 0), 0.1, 1)
	end
	casco(d, SNOW, { { 1.75, 0.5, 0.46, -0.5 }, { 1.2, 0.86, 0.74, -0.5 }, { 0.5, 0.98, 0.9, -0.38 }, { -0.2, 0.92, 0.84, -0.3 }, { -0.8, 0.62, 0.54, -0.28 }, { -1.5, 0.42, 0.3, -0.27 }, { -2.1, 0.42, 0.3, -0.3 }, { -2.5, 0.38, 0.3, -0.34 }, { -2.84, 0.22, 0.06, -0.42 }, { -2.98, 0.02, -0.22, -0.36 } }, 26, shade)
	-- crista do nariz: tres laminas que sobem para tras
	shard(d, ICE, V(0, 0.16, -2.72), V(0, 0.98, -2.0), 0.17, 4, 0.3)
	shard(d, CLEAR, V(0, 0.22, -2.3), V(0, 1.0, -1.35), 0.15, 4, 0.3)
	shard(d, PALE, V(0, 0.3, -1.8), V(0, 1.05, -0.7), 0.14, 4, 0.3)
	-- escudo de gelo da testa ao focinho, em laminas que se sobrepoem
	for i, q in { { -0.1, 0.5, 0.84, 1.3 }, { -0.75, 0.36, 0.62, 1.05 }, { -1.3, 0.25, 0.44, 0.85 }, { -1.85, 0.17, 0.38, 0.7 } } do
		local ink = if i % 2 == 1 then ICE else PALE
		local nose, back = V(0, q[3] - 0.03, q[1] - q[4] * 0.45), V(0, q[3] + 0.3, q[1] + q[4] * 0.55)
		local crest = V(0, q[3] + 0.15, q[1])
		for s = -1, 1, 2 do
			local side = V(q[2] * s, q[3] - 0.06, q[1] + 0.05)
			d:faceta(ink, nose, side, crest, crest, V(s * 0.6, 1, -0.3))
			d:faceta(ink, side, back, crest, crest, V(s * 0.6, 1, 0.3))
		end
	end
	for s = -1, 1, 2 do
		-- sobrancelha brava, que vira chifre curto
		d:prisma(ICE, { V(0.2 * s, 0.44, -1.62), V(0.52 * s, 0.6, -1.0), V(0.86 * s, 0.76, -0.4), V(1.2 * s, 1.02, 0.5), V(1.62 * s, 1.34, 1.7) }, { 0.05, 0.17, 0.22, 0.17, 0.004 }, 5)
		-- galhada: dois troncos compridos com pontas, como chifre de veado
		d:prisma(DEEP, { V(0.44 * s, 0.72, 0.5), V(0.66 * s, 1.2, 1.2) }, { 0.34, 0.28 }, 6)
		d:prisma(PALE, { V(0.62 * s, 1.12, 1.1), V(0.9 * s, 1.72, 2.1), V(1.0 * s, 2.06, 3.3), V(0.78 * s, 2.62, 4.5), V(0.5 * s, 3.3, 5.3) }, { 0.26, 0.22, 0.16, 0.1, 0.004 }, 6)
		d:prisma(PALE, { V(0.92 * s, 1.74, 2.15), V(1.42 * s, 2.3, 2.6), V(1.7 * s, 3.1, 2.7) }, { 0.15, 0.11, 0.004 }, 5)
		d:prisma(PALE, { V(1.0 * s, 2.1, 3.35), V(1.5 * s, 2.5, 3.9), V(1.9 * s, 3.1, 4.2) }, { 0.12, 0.08, 0.004 }, 5)
		d:prisma(GLOW, { V(0.6 * s, 1.14, 1.06), V(0.68 * s, 1.24, 1.26) }, { 0.3, 0.29 }, 6) -- anel aceso na raiz
		-- olho: fenda funda e acesa, com a luz que escapa para tras
		d:bola(NIGHT, CFrame.new(0.5 * s, 0.3, -0.84) * CFrame.Angles(0.25, -0.4 * s, 0.35 * s), V(0.3, 0.3, 0.84), nil, 1)
		d:bola(GLOW, CFrame.new(0.6 * s, 0.31, -0.93) * CFrame.Angles(0.25, -0.4 * s, 0.35 * s), V(0.26, 0.19, 0.72), nil, 1)
		-- placas da face: do olho a boca
		for i = 0, 2 do
			local z = -0.35 - i * 0.55
			shard(d, ({ PALE, ICE, SNOW })[i + 1], V((0.52 - i * 0.06) * s, 0.02 - i * 0.02, z - 0.35), V((0.96 - i * 0.14) * s, -0.06, z + 0.55), 0.15, 4, 0.45)
		end
		d:tubo(HALO, { V(0.72 * s, 0.4, -0.72), V(0.98 * s, 0.56, -0.2), V(1.2 * s, 0.84, 0.7), V(1.3 * s, 1.05, 1.9) }, { 0.06, 0.1, 0.07, 0.004 }, { lados = 7 })
		-- narina e labio
		d:bola(NIGHT, CFrame.new(0.3 * s, 0.2, -2.52) * CFrame.Angles(0.3, -0.5 * s, 0), V(0.14, 0.12, 0.24), nil, 0.75)
		d:tubo(ICE, { V(0.1 * s, -0.16, -2.84), V(0.4 * s, -0.22, -2.45), V(0.5 * s, -0.24, -1.7), V(0.64 * s, -0.24, -0.9), V(0.92 * s, -0.16, 0) }, { 0.07, 0.1, 0.08, 0.09, 0.05 }, { lados = 8 })
		-- bigode comprido e aceso
		d:tubo(GLOW, { V(0.42 * s, 0.06, -2.5), V(1.1 * s, -0.1, -2.5), V(1.85 * s, 0.25, -1.5), V(2.25 * s, 0.3, 0.1), V(2.15 * s, -0.15, 1.8), V(2.5 * s, 0.1, 3.4) }, { 0.06, 0.055, 0.05, 0.042, 0.03, 0.004 }, { lados = 6, passo = 5 })
		-- dentes de cima: a presa na frente e a fila
		shard(d, SNOW, V(0.36 * s, -0.2, -2.42), V(0.4 * s, -0.98, -2.5), 0.12, 5, 0.2)
		for i = 0, 5 do
			local z = -2.02 + i * 0.3
			shard(d, SNOW, V((0.44 + i * 0.03) * s, -0.2, z), V((0.44 + i * 0.03) * s, -0.5 - 0.1 * (i % 2), z - 0.03), 0.07, 4, 0.2)
		end
		shard(d, SNOW, V(0.18 * s, -0.2, -2.74), V(0.18 * s, -0.55, -2.78), 0.07, 4, 0.2)
		-- barbatanas da bochecha
		for i = 0, 3 do
			local a = -0.5 + i * 0.36
			shard(d, if i % 2 == 0 then CLEAR else ICE, V(0.84 * s, -0.1 + i * 0.16, 0.3 + i * 0.12), V((1.75 - i * 0.05) * s, -0.1 + sin(a) * 1.5, 1.9 + i * 0.25), 0.15, 4, 0.35)
		end
	end
	-- juba: coroa de cristais deitados para tras, em tres voltas
	for ring = 0, 2 do
		local count = 13 + ring * 2
		for i = 0, count - 1 do
			local a = (i + ring * 0.5) / count * TAU
			local c, s = sin(a), cos(a)
			local long = (1.5 + 0.55 * ring) * (1 + 0.28 * sin(i * 4.1 + ring * 2)) * (if s < -0.3 then 0.7 else 1)
			local from = V(c * (0.78 - 0.06 * ring), s * (0.66 - 0.05 * ring) + 0.1, 0.9 + 0.4 * ring)
			local open = 0.85 - 0.16 * ring
			local ink = ({ PALE, SNOW, CLEAR, ICE })[(i * 3 + ring) % 4 + 1]
			shard(d, ink, from, from + V(c * open, s * open + 0.1, 1) * long, 0.17, 4, 0.3)
		end
	end
	return d
end

-- Queixo: a dobradica fica em (0, -0.3, 0.6) da cabeca, aqui na origem
function M.queixo()
	local d = Malhas.novo()
	d.giro = CFrame.new(0, 0.3, -0.6)
	casco(d, SNOW, { { 0.95, 0.5, -0.3, -0.6 }, { 0.5, 0.84, -0.3, -0.76 }, { -0.3, 0.72, -0.36, -0.74 }, { -1.2, 0.5, -0.38, -0.66 }, { -2, 0.42, -0.36, -0.66 }, { -2.45, 0.34, -0.34, -0.62 }, { -2.68, 0.1, -0.4, -0.5 } }, 22, function(_, y)
		return if y > -0.42 then 0.25 else 1
	end)
	d:tubo({ rgb(70, 150, 210) }, { V(0, -0.36, 0.2), V(0, -0.3, -0.9), V(0, -0.26, -1.7), V(0, -0.2, -2.2) }, { 0.26, 0.24, 0.16, 0.03 }, { chato = 0.4, lados = 10 })
	d:bola(HALO, V(0, -0.2, 0.3), V(0.9, 0.5, 1), nil, 1) -- o sopro guardado na garganta
	for s = -1, 1, 2 do
		shard(d, SNOW, V(0.28 * s, -0.42, -2.36), V(0.34 * s, 0.24, -2.5), 0.1, 5, 0.2)
		for i = 0, 5 do
			local z = -1.95 + i * 0.3
			shard(d, SNOW, V((0.38 + i * 0.035) * s, -0.42, z), V((0.4 + i * 0.035) * s, -0.14 + 0.07 * (i % 2), z), 0.06, 4, 0.2)
		end
		d:tubo(ICE, { V(0.08 * s, -0.5, -2.66), V(0.34 * s, -0.48, -2.3), V(0.46 * s, -0.5, -1.4), V(0.74 * s, -0.48, -0.2), V(0.84 * s, -0.42, 0.5) }, { 0.05, 0.08, 0.07, 0.08, 0.04 }, { lados = 8 })
	end
	for i = 0, 8 do -- barba de pingentes
		local x = (i - 4) * 0.11
		local z = -2.2 + math.abs(i - 4) * 0.3
		shard(d, ({ CLEAR, PALE, ICE })[i % 3 + 1], V(x, -0.6, z), V(x * 1.7, -1.75 + math.abs(i - 4) * 0.17, z + 0.75), 0.1, 4, 0.25)
	end
	return d
end

-- Um gomo do corpo: raio 1, comprimento 1.5; escamas nas costas, placas na barriga e uma barbatana de gelo
function M.corpo()
	local d = Malhas.novo()
	d:grade(GLOW, 14, 3, true, function(i, j) -- a luz de dentro aparece nas dobras
		local a, r = i / 14 * TAU, ({ 0.6, 0.84, 0.84, 0.6 })[j + 1]
		return V(cos(a) * r, sin(a) * r, -0.85 + j * 0.56)
	end)
	for row = 0, 2 do
		local z, r = -0.62 + row * 0.44, 0.9 + row * 0.04
		for i = -5, 5 do
			local a = (i + (row % 2) * 0.5) * 0.4
			if math.abs(a) < 2.12 then
				local ink = if math.abs(a) < 0.5 then ICE elseif (i + row) % 3 == 0 then PALE else SNOW
				scale(d, ink, a, r, z, 0.46, 0.82, 0.16)
			end
		end
	end
	for row = 0, 1 do -- barriga: telhas largas
		local z = -0.5 + row * 0.62
		d:grade(if row == 0 then PALE else SNOW, 10, 2, false, function(i, j)
			local a = PI + (i / 10 - 0.5) * 2.1
			local r = ({ 0.88, 0.97, 1.08 })[j + 1]
			return V(sin(a) * r, cos(a) * r, z + (j - 1) * 0.42), if j == 0 then 0.55 else 1
		end)
	end
	shard(d, CLEAR, V(0, 0.8, -0.2), V(0, 2.15, 1.15), 0.3, 4, 0.3)
	shard(d, SNOW, V(0, 0.85, 0.1), V(0, 1.6, 0.95), 0.19, 4, 0.3)
	for s = -1, 1, 2 do
		shard(d, ICE, V(0.34 * s, 0.8, 0), V(0.72 * s, 1.5, 0.95), 0.16, 4, 0.3)
	end
	return d
end

-- Pata do lado direito (+X), com quatro garras; o outro lado e o espelho
local function paw(s)
	local d = Malhas.novo()
	d:tubo(SNOW, { V(0.5 * s, -0.1, 0.1), V(1.3 * s, -0.5, 0.5), V(1.75 * s, -1.05, 0.35) }, { 0.5, 0.4, 0.27 }, { lados = 12 })
	for row = 0, 3 do -- escamas do ombro ao cotovelo
		local at = V(0.75 * s, -0.18, 0.2):Lerp(V(1.72 * s, -0.95, 0.5), row / 3)
		for k = -1, 1 do
			local out = V(0.25 * s, 0.9, k * 0.75).Unit
			shard(d, ({ SNOW, ICE, PALE })[(row + k + 1) % 3 + 1], at + out * (0.3 - row * 0.04), at + out * (0.56 - row * 0.05) + V(0.42 * s, -0.28, 0.12), 0.16, 4, 0.35)
		end
	end
	d:tubo(PALE, { V(1.75 * s, -1.0, 0.45), V(1.7 * s, -1.5, -0.3), V(1.75 * s, -1.8, -0.95) }, { 0.28, 0.22, 0.27 }, { lados = 12 })
	shard(d, CLEAR, V(1.7 * s, -0.9, 0.5), V(2.25 * s, -0.5, 1.7), 0.2, 4, 0.3)
	shard(d, ICE, V(1.5 * s, -0.7, 0.6), V(1.8 * s, -0.1, 1.6), 0.16, 4, 0.3)
	for i = 0, 3 do
		local a = (i - 1.5) * 0.5
		local from = V(1.75 * s + sin(a) * 0.16, -1.84, -1.05)
		local knuckle = from + V(sin(a) * 0.5, 0.12, -0.5 * cos(a))
		d:tubo(SNOW, { from, from:Lerp(knuckle, 0.6) + V(0, 0.08, 0), knuckle }, { 0.13, 0.13, 0.11 }, { lados = 8 })
		d:prisma(DEEP, { knuckle, knuckle + V(sin(a) * 0.3, -0.1, -0.3), knuckle + V(sin(a) * 0.42, -0.5, -0.42) }, { 0.11, 0.08, 0.003 }, 5)
	end
	return d
end
function M.pataD()
	return paw(1)
end
function M.pataE()
	return paw(-1)
end

function M.cauda()
	local d = Malhas.novo()
	for row = 0, 2 do
		local z, r = -0.6 + row * 0.5, 0.86 - row * 0.2
		for i = 0, 9 do
			scale(d, if i % 3 == 0 then ICE else SNOW, (i + (row % 2) * 0.5) / 10 * TAU, r, z, 0.72, 0.9, 0.12)
		end
	end
	for i = -4, 4 do -- leque de laminas
		local a = i * 0.24
		local long = 4.4 - math.abs(i) * 0.5
		shard(d, ({ CLEAR, SNOW, ICE })[math.abs(i) % 3 + 1], V(0, sin(a) * 0.3, 0.3), V(0.16 * (i % 2), sin(a) * long, 0.3 + cos(a) * long), 0.24, 4, 0.4)
	end
	return d
end

---------------------------------------------------------------- asas: a pena e uma lamina de gelo que aponta para +Y, de comprimento 1
function M.pena()
	local d = Malhas.novo()
	d.giro = CFrame.Angles(PI / 2, 0, 0) * CFrame.Angles(0, 0, PI / 2) -- f -> +Y, a largura em X
	local blade = { { 0, 0.02 }, { 0.12, 0.075, true }, { 0.45, 0.1, true }, { 0.78, 0.07, true }, { 1, 0.03 }, { 0.84, -0.03 }, { 0.8, -0.052 }, { 0.62, -0.06 }, { 0.58, -0.085 }, { 0.38, -0.08 }, { 0.34, -0.098 }, { 0.14, -0.06, true } }
	d:placa(CLEAR, 0.022, blade, { chanfro = 0.02, fundo = 0.008 })
	d:placa(SNOW, 0.03, { { 0, 0.018 }, { 0.3, 0.085, true }, { 0.62, 0.088, true }, { 0.96, 0.034 }, { 0.6, 0.05, true }, { 0.3, 0.045, true } }, { chanfro = 0.01, fundo = 0.012 })
	d:lasca(GLOW, { { 0.02, 0, 0.012, 0.02 }, { 0.4, 0.012, 0.009, 0.018 }, { 0.9, 0.02, 0.001, 0.003 } })
	for i = 1, 5 do -- nervuras
		local f = 0.08 + i * 0.13
		d:lasca(ICE, { { f, 0.008, 0.004, 0.017 }, { f + 0.09, -0.045, 0.001, 0.012 } })
	end
	return d
end
-- osso da asa: cristal comprido em +Y, de comprimento 1, com espinhos
function M.osso()
	local d = Malhas.novo()
	d:prisma(PALE, { V(0, 0, 0), V(0, 0.18, 0.01), V(0, 0.8, 0.02), V(0, 1.06, 0) }, { 0.05, 0.085, 0.055, 0.02 }, 6)
	d:prisma(CLEAR, { V(0, -0.03, 0.02), V(0, 0.3, 0.05), V(0, 1.1, 0.05) }, { 0.06, 0.1, 0.01 }, 5, 0.5)
	for i = 0, 3 do
		local y = 0.15 + i * 0.25
		shard(d, if i % 2 == 0 then SNOW else ICE, V(0, y, -0.03), V(0.02, y + 0.2, -0.17 + 0.02 * i), 0.03, 4, 0.3)
	end
	d:prisma(GLOW, { V(0, -0.02, 0), V(0, 0.05, 0) }, { 0.075, 0.08 }, 6)
	return d
end

---------------------------------------------------------------- petala do lotus: nasce na origem, sobe 1 e curva para dentro (-Z)
function M.petala()
	local d = Malhas.novo()
	local function surface(u, v, push)
		local w = 0.27 * sin(math.clamp(v * 0.9 + 0.1, 0, 1) * PI) ^ 0.75 * (1 - 0.25 * v) + 0.002
		local x = (u * 2 - 1) * w
		local depth = 0.34 * sin(v * 2.1) - 0.3 * v * v
		return V(x, v * (1 - 0.03 * (u * 2 - 1) ^ 2), depth - 1.4 * x * x + (push or 0))
	end
	d:pano({ rgb(190, 226, 250), nil, nil, 0.08 }, 10, 16, function(u, v)
		return surface(u, v), 0.55 + 0.45 * v
	end, 0.05)
	d:pano(CLEAR, 8, 14, function(u, v)
		local p = surface(0.5 + (u - 0.5) * 1.24, v * 1.04, 0.03)
		return p
	end, 0.02)
	for s = -1, 1, 2 do -- bordas e nervura acesas
		local rim = {}
		for i = 0, 8 do
			rim[i + 1] = surface(if s < 0 then 0 else 1, 0.06 + i / 8 * 0.94, -0.01)
		end
		d:tubo(SNOW, rim, { 0.018, 0.02, 0.022, 0.022, 0.02, 0.018, 0.015, 0.01, 0.003 }, { lados = 6 })
	end
	local vein = {}
	for i = 0, 6 do
		vein[i + 1] = surface(0.5, 0.04 + i / 6 * 0.86, -0.03)
	end
	d:tubo(GLOW, vein, { 0.022, 0.02, 0.018, 0.015, 0.011, 0.007, 0.002 }, { lados = 6 })
	return d
end

---------------------------------------------------------------- espinhos do chao: grupos de cristais inclinados para a frente (-Z)
local function cluster(seed, list)
	local d = Malhas.novo()
	for i, q in list do -- { x, z, altura, grossura, inclina x, inclina z }
		local from, to = V(q[1], -0.4, q[2]), V(q[1] + q[5], q[3], q[2] + q[6])
		local sides = 5 + (i + seed) % 2
		local way = to - from
		d:prisma(if i % 3 == 1 then CLEAR else ({ ICE, PALE, SNOW })[(i + seed) % 3 + 1], { from, from + way * 0.62, from + way * 0.8 + V(0, 0.05, 0), to }, { q[4], q[4] * 0.92, q[4] * 0.55, 0.005 }, sides, i * 0.37)
		if i % 3 == 1 then -- o de vidro tem um fio aceso por dentro
			d:prisma(GLOW, { from, from + way * 0.82 }, { q[4] * 0.34, 0.01 }, 4)
		end
		d:bola(SNOW, V(q[1], 0, q[2]), V(q[4] * 3.4, q[4] * 1.1, q[4] * 3.4), nil, 0.9) -- neve no pe
	end
	return d
end
function M.espinho1()
	return cluster(1, { { 0, 0, 4.4, 0.52, 0.2, -1.5 }, { 0.7, 0.3, 2.9, 0.36, 0.9, -0.7 }, { -0.7, 0.2, 3.3, 0.38, -0.8, -1 }, { 0.3, -0.7, 2, 0.28, 0.3, -1.3 }, { -0.4, 0.9, 1.9, 0.26, -0.5, 0.2 } })
end
function M.espinho2()
	return cluster(2, { { 0.1, 0.1, 3.6, 0.44, -0.5, -1.2 }, { -0.6, -0.3, 2.3, 0.3, -1, -0.9 }, { 0.7, 0, 2.7, 0.32, 0.7, -1.1 }, { 0, 0.8, 1.7, 0.24, 0.2, 0.3 } })
end
-- a flor de cristal que fecha o alvo na cena final: uns 9 de altura
function M.pilar()
	local list = { { 0, 0, 10.5, 1.55, 0.3, 0.2 } }
	for i = 0, 7 do
		local a = i / 8 * TAU
		table.insert(list, { sin(a) * 1.5, cos(a) * 1.5, 5.6 + 2 * sin(i * 2.6), 0.72, sin(a) * 2, cos(a) * 2 })
	end
	for i = 0, 10 do
		local a = (i + 0.4) / 11 * TAU
		table.insert(list, { sin(a) * 2.5, cos(a) * 2.5, 2.6 + 1.1 * sin(i * 3.7), 0.44, sin(a) * 2.2, cos(a) * 2.2 })
	end
	return cluster(3, list)
end

---------------------------------------------------------------- floco: o circulo que se abre no chao, raio 1, deitado (y = 0)
function M.floco()
	local d = Malhas.novo()
	local flat = { rgb(160, 236, 255), Neon, "Nucleo" }
	local function line(a, b, wide) -- fita fina no chao
		local way = (b - a).Unit
		local side = V(-way.Z, 0, way.X) * wide
		d:faceta(flat, a - side, a + side, b + side * 0.5, b - side * 0.5, V(0, 1, 0))
	end
	for arm = 0, 5 do
		local a = arm / 6 * TAU
		local function at(r, turn)
			return V(sin(a + (turn or 0)) * r, 0, cos(a + (turn or 0)) * r)
		end
		line(at(0.06), at(0.93), 0.014)
		for i, r in { 0.26, 0.42, 0.58, 0.74 } do
			local long = ({ 0.15, 0.2, 0.17, 0.11 })[i]
			for s = -1, 1, 2 do
				line(at(r), at(r) + V(sin(a + s * PI / 3), 0, cos(a + s * PI / 3)) * long, 0.01)
			end
		end
		line(at(0.2), V(sin(a + PI / 3), 0, cos(a + PI / 3)) * 0.2, 0.008)
		-- losango entre os bracos
		local p = PI / 6
		line(at(0.5, p), at(0.62, p - 0.07), 0.008)
		line(at(0.5, p), at(0.62, p + 0.07), 0.008)
		line(at(0.76, p), at(0.62, p - 0.07), 0.008)
		line(at(0.76, p), at(0.62, p + 0.07), 0.008)
	end
	for _, ring in { { 0.95, 0.012 }, { 0.985, 0.005 }, { 0.34, 0.006 } } do
		for i = 0, 71 do
			local function at(k, r)
				return V(sin(k / 72 * TAU) * r, 0, cos(k / 72 * TAU) * r)
			end
			local low, high = ring[1] - ring[2], ring[1] + ring[2]
			d:faceta(flat, at(i, low), at(i + 1, low), at(i + 1, high), at(i, high), V(0, 1, 0))
		end
	end
	return d
end

M.NOMES = { "cabeca", "queixo", "corpo", "pataD", "pataE", "cauda", "pena", "osso", "petala", "espinho1", "espinho2", "pilar", "floco" }
require(game:GetService("ServerStorage").ModelosCristais:Clone())(M) -- ourico, rachadura, onda, bloco, lanca e lascas

-- Faz (ou refaz) as malhas de `model`, em volta de uma peca invisivel chamada Base. Devolve os triangulos.
function M.montar(model)
	local base = model:FindFirstChild("Base")
	if not base then
		base = Instance.new("Part")
		base.Name, base.Size, base.Transparency, base.Anchored = "Base", V(0.1, 0.1, 0.1), 1, true
		base.CanCollide, base.CanTouch, base.CanQuery, base.CastShadow = false, false, false, false
		base.CFrame = CFrame.identity
		base.Parent = model
	end
	for _, piece in base:GetChildren() do
		piece:Destroy()
	end
	return M[model.Name]():montar(base, nil, "geada/" .. model.Name)
end

return M
