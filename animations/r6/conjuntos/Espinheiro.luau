-- Conjunto do Espinheiro: um cavaleiro que o mato tomou. Placas de casca com a madeira clara na borda, um oco no peito com uma rosa de
-- miolo aceso presa por raizes, um ombro de toco (musgo, cogumelos e hera) e outro de espinhos, saia e capa de folhas, e um elmo de
-- madeira entalhada com galhada. As flores brancas e as frutinhas vermelhas sao as do espinheiro de verdade.
-- As cores sao pintadas na malha (funcao `pinta`). Filho de ModelosConjuntos (ferramentas em T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU, UP = math.pi, math.pi * 2, Vector3.yAxis
local sin, cos, max, min, abs, clamp, noise, floor = math.sin, math.cos, math.max, math.min, math.abs, math.clamp, math.noise, math.floor

return function(T)
	local volta, domo, dupla, espelho, casco, virado = T.volta, T.domo, T.dupla, T.espelho, T.casco, T.virado
	local BARK, BARK2, ROOT = { rgb(104, 72, 50) }, { rgb(44, 32, 28) }, { rgb(152, 118, 82) }
	local MASK, WOOD2 = { rgb(178, 118, 68) }, { rgb(190, 136, 82) }
	local WOOD, THORN, VOID = { rgb(214, 164, 106) }, { rgb(226, 196, 150) }, { rgb(12, 12, 8) }
	local MOSS, LEAF, LEAF2 = { rgb(104, 142, 44) }, { rgb(72, 128, 44) }, { rgb(34, 78, 42) }
	local PETAL, ROSE, BERRY = { rgb(255, 236, 230) }, { rgb(236, 66, 92) }, { rgb(200, 24, 34) }
	local FUNGUS, STAMEN = { rgb(232, 150, 66) }, { rgb(250, 206, 90) }
	local GLOW, LIGHT = { rgb(168, 255, 74), Neon, "Nucleo" }, { rgb(238, 255, 184), Neon, "Nucleo" }
	local CLOTH = rgb(30, 46, 28)

	local rng = Random.new(1)
	local function r(a, b)
		return rng:NextNumber(a, b)
	end
	local function dark(c, k)
		return Color3.new(c.R * k, c.G * k, c.B * k)
	end
	local function pinta(at, tone, ink)
		if ink == BARK[1] or ink == BARK2[1] or ink == ROOT[1] then -- a crista da casca e cinza; o limo mancha
			local w = noise(at.X * 1.7, at.Y * 0.8, at.Z * 1.7 + 3)
			local body = ink:Lerp(rgb(176, 156, 134), clamp((tone - 0.76) / 0.24, 0, 1) * 0.6)
			return dark(body:Lerp(rgb(84, 108, 46), clamp(w * 1.8 - 0.3, 0, 0.5)), 0.12 + 0.88 * tone)
		elseif ink == MASK[1] then -- aneis da madeira em volta dos olhos, mais escura embaixo e nos lados
			local far = math.sqrt((abs(at.X) - 0.34) ^ 2 + ((at.Y - 0.06) * 1.25) ^ 2)
			local ring = 0.5 + 0.5 * sin(far * 21 + 5 * noise(at.X * 1.5, at.Y * 1.5, 4))
			local body = rgb(112, 66, 40):Lerp(ink, ring):Lerp(rgb(226, 178, 116), ring ^ 3 * 0.5)
			return dark(body, (0.34 + 0.66 * tone) * (1 - 0.32 * clamp(-at.Y / 0.8, 0, 1)) * (1 - 0.3 * clamp(abs(at.X) - 0.35, 0, 1)))
		elseif ink == WOOD[1] or ink == THORN[1] then -- veios
			local grain = 0.5 + 0.5 * sin(at.Y * 30 + 9 * noise(at.X * 1.8, at.Y * 1.1, at.Z * 1.8))
			return dark(ink:Lerp(rgb(150, 94, 54), 0.5 * grain), 0.3 + 0.7 * tone)
		elseif ink == MOSS[1] then
			return rgb(18, 38, 18):Lerp(rgb(70, 108, 36), clamp(tone * 1.5, 0, 1)):Lerp(rgb(140, 168, 62), clamp(tone * 3.4 - 2.4, 0, 1))
		elseif ink == LEAF[1] or ink == LEAF2[1] then -- umas amarelam; as de baixo ja sao de outono
			local w = noise(at.X * 0.9, at.Y * 0.9, at.Z * 0.9 + 9)
			local fall = clamp((-0.9 - at.Y) / 1.9, 0, 1) ^ 1.5
			local body = ink:Lerp(rgb(138, 158, 46), clamp(w * 2, 0, 0.6)):Lerp(rgb(206, 132, 38), clamp(fall * (0.62 + w), 0, 0.85))
			return dark(body:Lerp(rgb(214, 228, 120), clamp((tone - 0.82) * 5, 0, 1) * 0.4), 0.2 + 0.8 * tone)
		elseif ink == PETAL[1] then
			return rgb(238, 104, 140):Lerp(ink, clamp(tone * 1.25, 0, 1))
		elseif ink == ROSE[1] then
			return rgb(92, 8, 26):Lerp(ink, clamp(tone * 1.3, 0, 1)):Lerp(rgb(255, 176, 176), clamp(tone * 4 - 3.2, 0, 1) * 0.7)
		elseif ink == FUNGUS[1] then -- faixas: miolo escuro, beirada creme
			return rgb(112, 52, 26):Lerp(ink, clamp(tone * 1.6, 0, 1)):Lerp(rgb(255, 236, 196), clamp(tone * 4 - 3, 0, 1))
		end
		return dark(ink, tone)
	end
	local function corpo(...)
		local c = T.corpo(...)
		for _, d in c do
			d.cor = pinta
		end
		return c
	end
	local function frente(out) -- dois eixos do plano que olha para `out`
		local x = out:Cross(if abs(out.Y) > 0.9 then V(1, 0, 0) else UP).Unit
		return x, x:Cross(out).Unit
	end
	local function normal(surface, u, v)
		return (surface(u, v, 0.1) - surface(u, v, 0)).Unit
	end
	local function aro(a, w, z, y) -- ponto em volta do corpo, de cantos redondos; a = 0 na frente, cresce para +X
		local k = 1 / (abs(sin(a)) ^ 3.4 + abs(cos(a)) ^ 3.4) ^ (1 / 3.4)
		return V(sin(a) * k * w, y, -cos(a) * k * z)
	end
	local function curva(p, t) -- ponto de uma linha suave, t de 0 a 1
		local n = #p - 1
		local f = clamp(t, 0, 1) * n
		local i = min(n - 1, floor(f))
		local k = f - i
		local a, b, c, e = p[max(1, i)], p[i + 1], p[i + 2], p[min(n + 1, i + 3)]
		return (b * 2 + (c - a) * k + (a * 2 - b * 5 + c * 4 - e) * k ^ 2 + (b * 3 - a - c * 3 + e) * k ^ 3) * 0.5
	end

	---------------------------------------------------------------- casca, raiz, espinho, folha, flor, musgo, cogumelo, no

	-- placa de casca vestindo `surface`, de u0 a u1 (s = -1 espelha), de topo(x) a base(x), x de 0 a 1. A madeira clara aparece na borda.
	-- o: s, n, m, em (altura), grossa, tinta, semente, lisa (sem a borda clara)
	local function casca(d, surface, u0, u1, top, low, o)
		local s, seed, thick, base = o.s or 1, o.semente or 1, o.grossa or 0.13, o.em or 0.02
		-- ripas de larguras, alturas e comprimentos diferentes, separadas por fendas estreitas
		local q = max(2, floor((o.n or 12) / 3 + 0.5))
		local edge = {}
		for k = 0, q do
			edge[k] = if k == 0 then 0 elseif k == q then 1 else (k + 0.5 * noise(k * 3.7 + seed, 8.1)) / q
		end
		local function rag(k, which)
			return noise(k * 2.9 + seed * 1.3, which)
		end
		local cols, rows = {}, (o.m or 5) + 1
		for k = 0, q - 1 do
			local a, b = edge[k], edge[k + 1]
			local gap = min(0.16 * (b - a), 0.03)
			table.insert(cols, { a, k, 0 })
			table.insert(cols, { a + gap, k, 1 })
			table.insert(cols, { a + (b - a) * (0.5 + 0.5 * rag(k, 15.2)), k, 1 })
			table.insert(cols, { b - gap, k, 1 })
		end
		table.insert(cols, { 1, q - 1, 0 })
		if not o.lisa then -- o cerne, mais claro, so um fio na beirada de baixo e dos lados
			d:grade(WOOD2, #cols - 1, 1, false, function(i, j)
				local c = cols[if s > 0 then i + 1 else #cols - i]
				local x, k = c[1], c[2]
				local a, b = top(x) + 0.16 * rag(k, 1.7), low(x) - 0.03 + 0.2 * rag(k, 5.3)
				return surface((u0 - 0.018 + (u1 - u0 + 0.036) * x) * s, if j == 0 then a else b, base + thick * 0.3), 0.55 + 0.45 * j
			end, true)
		end
		d:grade(o.tinta or BARK, #cols - 1, rows, false, function(i, j)
			local c = cols[if s > 0 then i + 1 else #cols - i]
			local x, k, up = c[1], c[2], c[3]
			local y = if j == 0 then 0 elseif j == rows then 1 else 0.07 + 0.86 * (j - 1) / (rows - 2)
			local a, b = top(x) + 0.16 * rag(k, 1.7), low(x) + 0.2 * rag(k, 5.3)
			local lip = if j == 0 or j == rows then 0 else 1
			local chip = noise(k * 5.1 + seed, j * 1.7, 3.3) -- lascas: pedacos mais fundos no meio da ripa
			local crack = if chip > 0.22 and lip == 1 then 0.62 else 1
			local high = (0.68 + 0.5 * (rag(k, 9.9) + 0.4)) * crack
			local u = u0 + (u1 - u0) * clamp(x + 0.02 * noise(i * 0.9 + seed, j * 1.1, 6.1) * lip, 0, 1)
			return surface(u * s, a + (b - a) * y, base + thick * (if up * lip == 1 then high else 0.1)),
				if up == 0 then 0.1 elseif lip == 0 then 0.45 else clamp(0.66 * crack + 0.36 * (rag(k, 12.4) + 0.5) + 0.5 * noise(i * 1.3, j * 0.9 + seed, 1.1) - (if i % 4 == 2 then 0.2 else 0), 0.16, 1)
		end, true)
	end
	local function reto(y) -- borda reta (um pouco torta, pela casca)
		return function()
			return y
		end
	end
	local function bico(y, deep) -- o meio avanca
		return function(x)
			return y + deep * (1 - abs(2 * x - 1))
		end
	end
	local function rampa(a, b)
		return function(x)
			return a + (b - a) * x
		end
	end
	local function espinho(d, at, out, long, fat, drop)
		d:prisma(THORN, { at - out * 0.03, at + out * long * 0.45, at + out * long + V(0, (drop or 0.25) * long, 0) }, { fat, fat * 0.66, 0.003 }, 5)
	end
	-- raiz que afina de r0 a r1. o: tinta, lados, passo, espinhos (quantos), longo, centro (de onde os espinhos fogem)
	local function raiz(d, points, r0, r1, o)
		o = o or {}
		local n, fat, phase = #points, {}, r(0, 6)
		for i = 1, n do
			fat[i] = (r0 + (r1 - r0) * (i - 1) / (n - 1)) * (1 + 0.16 * sin(i * 2.6 + phase))
		end
		d:tubo(o.tinta or ROOT, points, fat, { lados = o.lados or 7, passo = o.passo or 3, tom = function(t)
			return 0.7 + 0.3 * sin(t * n * 4 + phase)
		end })
		local count = o.espinhos or 0
		for k = 1, count do
			local t = (k - 0.5) / count
			local at = curva(points, t)
			local way = (curva(points, t + 0.03) - curva(points, t - 0.03)).Unit
			local out = at - (o.centro or Vector3.zero)
			out = (out - way * out:Dot(way)).Unit
			out = (out + way:Cross(out) * r(-0.8, 0.8) + way * 0.3).Unit
			local thick = r0 + (r1 - r0) * t
			espinho(d, at + out * thick * 0.7, out, (o.longo or 0.2) * r(0.8, 1.25), thick * 0.62 + 0.012)
		end
	end
	-- folha de `a` ate `b`, virada para `n`. o: cai (curva do dorso), n, m
	local function folha(d, ink, a, b, n, wide, o)
		o = o or {}
		local way = b - a
		local long = way.Magnitude
		local side = way:Cross(n).Unit
		n = side:Cross(way).Unit
		d:pano(ink, o.n or 2, o.m or 4, function(u, v)
			local x = u * 2 - 1
			local w = wide * (max(0, sin(PI * v ^ 0.74)) ^ 0.8 + 0.1 * (1 - v))
			return a + way * v + side * x * w + n * ((o.cai or 0.1) * long * sin(v * PI) + abs(x) * w * 0.34), (0.5 + 0.5 * abs(x)) * (0.5 + 0.5 * v)
		end, 0.012)
	end
	-- cinco petalas e o miolo. o: tinta, gira, miolo, copa (quanto fecha)
	local function flor(d, at, out, size, o)
		o = o or {}
		local x, y = frente(out)
		local spin = o.gira or r(0, 6)
		for k = 0, 4 do
			local a = k / 5 * TAU + spin
			local away, side = x * cos(a) + y * sin(a), y * cos(a) - x * sin(a)
			d:pano(o.tinta or PETAL, if o.tinta then 4 else 2, o.m or 2, function(u, v)
				local s = u * 2 - 1
				local long = size * v * (1 - 0.14 * (1 - abs(s)) * v ^ 2)
				return at + away * long + side * s * size * 0.62 * sin(PI * (0.1 + 0.68 * v)) + out * size * ((o.copa or 0.42) * v ^ 1.7 + 0.12 * abs(s) * v), 0.12 + 0.88 * v - 0.14 * (1 - abs(s))
			end, 0.01)
		end
		if o.miolo ~= false then
			d:bola(o.miolo or STAMEN, at + out * size * 0.1, size * 0.46, nil, 0.7)
		end
	end
	-- ramo de espinheiro: folhas, flores brancas e frutinhas
	local function ramo(d, at, out, size, flowers, berries)
		local x, y = frente(out)
		for k = 1, 6 do
			local a = k / 6 * TAU + r(-0.3, 0.3)
			folha(d, if k % 2 == 0 then LEAF else LEAF2, at, at + (x * cos(a) + y * sin(a)) * size * r(1.3, 1.7) + out * size * 0.3, out, size * 0.4, { m = 3 })
		end
		for k = 1, flowers do
			local a, far = k * 2.4, size * 0.78 * math.sqrt((k - 0.5) / flowers)
			local away = x * cos(a) + y * sin(a)
			flor(d, at + away * far + out * (size * 0.5 - far * 0.3), (out + away * 0.55).Unit, size * 0.46)
		end
		for k = 1, berries do
			local a = k * 2.4 + 1
			d:bola(BERRY, at + (x * cos(a) + y * sin(a)) * size * r(0.9, 1.15) + out * size * 0.36, size * 0.34, nil, 0.7, function(dir)
				return 0.7 + 0.3 * dir.Y
			end)
		end
	end
	-- tapete de musgo: mancha fofa de beirada irregular
	local function musgo(d, surface, u, v, ru, rv, o)
		o = o or {}
		local n, m, seed = o.n or 12, o.m or 8, o.semente or 1
		d:grade(MOSS, n, m, false, function(i, j)
			local x, y = i / n * 2 - 1, j / m * 2 - 1
			local px, py = x * math.sqrt(1 - y * y / 2), y * math.sqrt(1 - x * x / 2)
			local far = math.sqrt(px * px + py * py)
			local rag, puff = 1 + 0.5 * noise(px * 2.4 + seed, py * 2.4, seed), noise(i * 1.3 + seed * 3, j * 1.3, seed)
			local e = math.sqrt(max(0, 1 - far ^ 3))
			return surface(u + px * ru * rag, v - py * rv * rag, (o.em or 0.1) + (o.grossa or 0.16) * e * (0.7 + puff)), clamp(0.3 + 0.45 * e + 0.9 * puff, 0.12, 1)
		end, true)
	end
	local function tufo(d, at, size, seed, ink) -- bola de musgo
		local function k(dir)
			return noise(dir.X * 3.4 + seed * 3.1, dir.Y * 3.4, dir.Z * 3.4)
		end
		d:bola(ink or MOSS, at, size, function(dir)
			return 1 + 0.7 * k(dir)
		end, 1.17, function(dir)
			return clamp(0.58 + 0.28 * dir.Y + 0.9 * k(dir), 0.1, 1)
		end)
	end
	-- orelha-de-pau: meia-lua em faixas que sai do tronco, com a luz por baixo
	local function cogumelo(d, at, out, size)
		out = (out * V(1, 0, 1)).Unit
		local side = out:Cross(UP)
		local function fan(grow, y, fall)
			return function(u, v)
				local a = (u - 0.5) * PI * 1.1
				local far = size * grow * v * (1 + 0.07 * sin(a * 7))
				return at + side * sin(a) * far * 1.15 + out * cos(a) * far + V(0, y + size * (0.16 - fall * v ^ 2), 0), if v < 0.3 then 0.2 elseif v < 0.6 then 0.72 elseif v < 0.9 then 0.44 else 1
			end
		end
		d:pano(FUNGUS, 10, 4, fan(1, 0, 0.12), 0.06 * size + 0.02)
		d:pano(GLOW, 8, 2, fan(0.84, -0.09 * size - 0.03, 0.1), 0.01)
	end
	-- no da madeira: aneis de crescimento, virado para -Z de `at`
	local function no(d, at, size, high)
		d:grade(WOOD, 16, 9, true, function(i, j)
			local a, f = i / 16 * TAU, j / 9
			local far = size * f * (1 + 0.09 * sin(a * 2 + 0.6) * f)
			return at * V(cos(a) * far, sin(a) * far, -high * (1 - f ^ 5) - (if j % 2 == 0 then 0.02 else 0)), if j % 2 == 0 then 1 else 0.4
		end)
		d:argola(BARK, at, size * 1.06, size * 0.24, 14, 1.3)
	end
	-- cordao de hera que balanca: fio, folhas aos pares e um botao aceso na ponta
	local function hera(d, at, long, seed, hinge, out, away)
		hinge, out = hinge or C(at), out or V(0, 0, 1)
		local line = {}
		for i = 0, 5 do
			local v = i / 5
			line[i + 1] = at + V(0.07 * sin(i * 1.7 + seed) * v, -long * v, 0.07 * cos(i * 1.4 + seed) * v) + out * (away or 0) * v
		end
		d:tubo({ ROOT[1], nil, "Pano", nil, hinge, seed }, line, { 0.026, 0.024, 0.02, 0.018, 0.014, 0.01 }, { lados = 5, passo = 2 })
		local side = out:Cross(UP).Unit
		for i = 2, 6 do
			for k = -1, 1, 2 do
				folha(d, { (if (i + seed) % 2 < 1 then LEAF else LEAF2)[1], Fabric, "Pano", nil, hinge, seed }, line[i], line[i] + side * k * 0.17 + V(0, -0.12, 0) + out * 0.05, out, 0.075, { m = 3 })
			end
		end
		d:bola({ GLOW[1], Neon, "Pano", nil, hinge, seed }, line[6] - V(0, 0.05, 0), V(0.09, 0.15, 0.09), nil, 0.8)
	end

	---------------------------------------------------------------- couraca

	local function couraca()
		rng = Random.new(41)
		local c = corpo(table.unpack(T.FULL))
		T.forro(c, { rgb(36, 30, 24), Fabric }, true)
		local t = c.Torso
		local chest = volta(1.04, 0.54, 0.34, function(u, v)
			return 0.17 * math.exp(-((v - 0.46) / 0.42) ^ 2) * (1 - 0.3 * math.exp(-(u * 5) ^ 2)) + 0.03
		end)
		local function bark(_, a)
			return 0.35 + 0.5 * abs(sin(a * 9))
		end
		casco(t, BARK2, { { -0.7, 1.05, 0.56 }, { -0.1, 1.06, 0.58 }, { 0.3, 1.09, 0.64 }, { 0.7, 1.08, 0.64 }, { 1, 0.96, 0.56 } }, { quina = 4, lados = 32, tom = bark })
		for s = -1, 1, 2 do
			-- barriga: tres fileiras em V, a de cima cobre a de baixo; depois o peito
			for k = 2, 0, -1 do
				local y = -0.04 - 0.25 * k
				casca(t, chest, 0.04, 1.34, rampa(y + 0.06, y + 0.2), rampa(y - 0.36, y - 0.16), { s = s, n = 12, m = 4, em = 0.03 + 0.035 * (2 - k), semente = k * 3 + s + 5 })
			end
			casca(t, chest, 0.2, 1.46, function(x)
				return 0.6 + 0.36 * sin(min(1, x * 1.5) * PI / 2)
			end, rampa(-0.02, 0.14), { s = s, n = 14, m = 6, em = 0.1, grossa = 0.17, semente = 21 + s })
		end
		virado(t, PI, function()
			for k = 3, 0, -1 do
				local y = 0.76 - 0.38 * k
				for s = -1, 1, 2 do
					casca(t, chest, 0.03, 1.42, rampa(y + 0.12, y + 0.2), rampa(y - 0.4, y - 0.26), { s = s, n = 10, m = 3, em = 0.02 + 0.03 * (3 - k), semente = k * 5 + s + 40 })
				end
			end
			raiz(t, { chest(0, 0.9, 0.2), chest(0.06, 0.5, 0.24), chest(-0.06, 0, 0.2), chest(0.02, -0.6, 0.14) }, 0.13, 0.08)
		end)
		-- o oco do peito: tres raizes trancadas na beirada e a rosa de miolo aceso
		local heart = chest(0, 0.36, 0.16)
		t:bola(VOID, heart, V(1, 1.02, 0.24), nil, 1)
		for k = 0, 2 do
			local line = {}
			for i = 0, 12 do
				local a = i / 12 * TAU
				local w = a * 3 + k * TAU / 3
				line[i + 1] = heart + V(cos(a) * (0.5 + 0.075 * cos(w)), sin(a) * (0.5 + 0.075 * cos(w)), -0.1 - 0.08 * sin(w))
			end
			raiz(t, line, 0.07, 0.07, { lados = 6, passo = 2, espinhos = 4, longo = 0.17, centro = heart + V(0, 0, 0.3) })
		end
		local front = V(0, 0, -1)
		for k = 1, 4 do -- folhas que saem de tras da rosa
			local a = ({ 0.5, 2.5, 3.7, 5.7 })[k]
			folha(t, LEAF, heart + front * 0.12, heart + V(cos(a) * 0.66, sin(a) * 0.62, -0.26), front, 0.17)
		end
		flor(t, heart + front * 0.1, front, 0.47, { tinta = ROSE, gira = 0.3, copa = 0.34, m = 4, miolo = false })
		flor(t, heart + front * 0.13, front, 0.35, { tinta = ROSE, gira = 0.93, copa = 0.62, m = 4, miolo = false })
		flor(t, heart + front * 0.16, front, 0.22, { tinta = ROSE, gira = 0.2, copa = 0.95, m = 3, miolo = false })
		t:bola(GLOW, heart + front * 0.24, 0.2, nil, 1)
		t:bola(LIGHT, heart + front * 0.32, 0.11, nil, 1)
		t:bola({ GLOW[1], Neon, "Halo", 0.86 }, heart + front * 0.26, V(0.46, 0.46, 0.34), nil, 1)
		-- raizes que saem do oco: por cima dos ombros, para os lados e para o cinto
		for s = -1, 1, 2 do
			local back = { centro = V(0, 0.2, 0), espinhos = 3, longo = 0.18 }
			raiz(t, { heart + V(0.34 * s, 0.38, -0.08), chest(-0.52 * s, 0.84, 0.24), V(0.62 * s, 1.1, -0.34), V(0.62 * s, 1.14, 0.2), V(0.56 * s, 0.94, 0.72) }, 0.1, 0.06, back)
			raiz(t, { heart + V(0.48 * s, 0.06, -0.08), chest(-0.8 * s, 0.3, 0.3), chest(-1.18 * s, 0.1, 0.27), chest(-1.6 * s, 0.2, 0.16), chest(-2 * s, 0, 0.1) }, 0.09, 0.04, back)
			raiz(t, { heart + V(0.3 * s, -0.42, -0.08), chest(-0.52 * s, -0.24, 0.24), chest(-0.4 * s, -0.5, 0.24), chest(-0.6 * s, -0.78, 0.2) }, 0.085, 0.05, back)
		end
		-- gola: duas fileiras de folhas em pe, mais altas atras, sobre um rolo de musgo
		for i = 0, 15 do
			local a = i / 16 * TAU
			tufo(t, aro(a, 0.74, 0.6, 0.98), V(0.36, 0.26, 0.36), i * 1.7)
		end
		for k = 0, 1 do
			local count = if k == 0 then 18 else 16
			for i = 0, count - 1 do
				local a = (i + 0.5 * k) / count * TAU
				local back = 0.5 - 0.5 * cos(a)
				local long = (0.34 + 0.4 * back) * (1 - 0.14 * k) * r(0.88, 1.12)
				local low = aro(a, 0.74 + 0.07 * k, 0.6 + 0.07 * k, 0.98)
				local out = V(sin(a), 0, -cos(a))
				folha(t, if k == 0 then LEAF2 else LEAF, low, low + V(0, long, 0) + out * long * (0.45 + 0.3 * k), out - UP * 0.4, 0.15, { cai = -0.12 })
			end
		end
		-- cinto: cipo trancado, um no de madeira e um ramo florido no quadril
		casco(t, BARK2, { { -0.96, 1.08, 0.62 }, { -0.92, 1.12, 0.68 }, { -0.7, 1.11, 0.67 }, { -0.66, 1.07, 0.61 } }, { passo = 1, quina = 5 })
		for k = 0, 2 do
			local line = {}
			for i = 0, 30 do
				local a = i / 30 * TAU
				local w = a * 10 + k * TAU / 3
				line[i + 1] = aro(a, 1.14 + 0.05 * sin(w), 0.7 + 0.05 * sin(w), -0.82 + 0.09 * cos(w))
			end
			raiz(t, line, 0.062, 0.062, { lados = 5, passo = 1, tinta = if k == 0 then LEAF2 else ROOT })
		end
		no(t, C(0, -0.82, -0.76), 0.23, 0.14)
		ramo(t, V(-0.62, -0.84, -0.82), V(-0.25, 0.1, -1).Unit, 0.27, 5, 4)
		-- saia de folhas: as compridas por baixo, as claras por cima
		local function folhagem(s, a0, a1, seed)
			local mid = math.rad((a0 + a1) / 2)
			local hinge = C(aro(mid * s, 1.12, 0.68, -0.86))
			for k = 0, 1 do
				local count = floor((a1 - a0) / 17 + 0.5)
				for i = 0, count - 1 do
					local a = math.rad(a0 + (a1 - a0) * (i + 0.5 * (1 - k) + 0.25) / count) * s
					local low = aro(a, 1.11 + 0.06 * k, 0.67 + 0.06 * k, -0.84)
					local out = V(sin(a), 0, -cos(a))
					local long = (if k == 0 then 1.6 else 1.02) * r(0.88, 1.1)
					local ink = { (if k == 0 then LEAF2 else LEAF)[1], Fabric, "Pano", nil, hinge, seed }
					folha(t, ink, low, low - UP * long + out * long * (0.2 + 0.1 * k) + V(r(-0.08, 0.08), 0, 0), out, if k == 0 then 0.25 else 0.2, { cai = 0.06, m = 5 })
				end
			end
		end
		for s = -1, 1, 2 do
			folhagem(s, 14, 66, 61 + s)
			folhagem(s, 66, 122, 65 + s)
			folhagem(s, 122, 180, 69 + s)
			-- escarcela: duas placas de casca no quadril
			local hip = volta(1.15, 0.7, 0.34)
			local function flare(u, y, h)
				return hip(u, y, h + 0.34 * (-0.72 - y))
			end
			casca(t, flare, 0.72, 1.9, reto(-1.08), bico(-1.36, -0.34), { s = s, n = 12, m = 5, em = 0.08, semente = 71 + s })
			casca(t, flare, 0.66, 1.96, reto(-0.74), bico(-1.06, -0.24), { s = s, n = 12, m = 5, em = 0.17, semente = 75 + s })
			espinho(t, flare(1.3 * s, -0.96, 0.3), V(-0.9 * s, 0.1, 0), 0.34, 0.08, 0.3)
		end
		local tail = C(0, -0.86, -0.74)
		for i, q in { { -0.16, 1.15, LEAF }, { 0.17, 1.2, LEAF }, { 0, 1.62, LEAF2 } } do
			folha(t, { q[3][1], Fabric, "Pano", nil, tail, 101 }, V(q[1], -0.86, -0.72 - 0.02 * i), V(q[1] * 1.9, -0.86 - q[2], -1.02), front, 0.22, { cai = 0.05, m = 5 })
		end

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, BARK2, { { 0.02, 0.54, 0.54 }, { 0.5, 0.6, 0.6, 0.03 * s }, { 0.9, 0.58, 0.58, 0.03 * s }, { 1.06, 0.3, 0.3 } }, { quina = 3.2, tom = bark })
			virado(arm, -s * PI / 2, function()
				if s < 0 then
					-- o toco: casca em pe, musgo por cima, orelhas-de-pau para fora e hera pendurada
					local cup = domo(0.74, 0.34, 0.68, 0.62)
					for k = 0, 3 do
						local u = -1.72 + 0.88 * k
						casca(arm, cup, u, u + 0.84, reto(0.94), bico(0, -0.16), { n = 10, m = 5, em = 0.04, grossa = 0.2, semente = 81 + k * 3 })
					end
					musgo(arm, cup, 0, 1.12, 1.5, 0.42, { n = 18, m = 9, em = 0.12, grossa = 0.24, semente = 4 })
					for i = 0, 5 do
						local a = i / 6 * TAU
						tufo(arm, V(cos(a) * 0.36, 1.12 + 0.05 * sin(i * 2), sin(a) * 0.36), V(0.5, 0.3, 0.5), i * 2.3 + 30)
					end
					for _, q in { { -0.42, 0.52, 0.4 }, { 0.16, 0.34, 0.46 }, { 0.62, 0.6, 0.34 }, { -0.02, 0.72, 0.3 } } do
						cogumelo(arm, cup(q[1], q[2], 0.12), normal(cup, q[1], 0.2), q[3])
					end
					for _, q in { { -1.02, 0.9 }, { -0.74, 0.66 }, { 1, 0.8 } } do
						hera(arm, cup(q[1], 0.06, 0.24), q[2], floor(q[1] * 10) + 50, nil, normal(cup, q[1], 0))
					end
					ramo(arm, cup(-0.86, 0.98, 0.3), (normal(cup, -0.86, 0.5) + UP * 0.5).Unit, 0.26, 4, 3)
				else
					-- o espinheiral: tres placas em degraus, com espinhos cada vez maiores
					local cup = domo(0.72, 0.36, 0.66, 0.66)
					for k = 0, 2 do
						local y = 0.04 + 0.36 * k
						casca(arm, cup, -1.5 + 0.12 * k, 1.5 - 0.12 * k, reto(y + 0.5), bico(y, -0.2), { n = 16, m = 5, em = 0.04 + 0.09 * k, grossa = 0.17, semente = 91 + k * 3 })
						for i = -1, 1 do
							local u = i * (0.84 - 0.1 * k)
							local out = (normal(cup, u, y + 0.14) + UP * (0.25 + 0.3 * k)).Unit
							local long = (0.42 + 0.15 * k) * (if i == 0 then 1.3 else 1)
							local at = cup(u, y + 0.16, 0.16 + 0.09 * k)
							arm:bola(BARK, at, V(0.3, 0.3, 0.3), nil, 0.9)
							arm:tubo(THORN, { at, at + out * long * 0.5, at + out * long + UP * long * 0.36 }, { 0.115, 0.075, 0.004 }, { lados = 7, passo = 3, tom = function(f)
								return 0.45 + 0.55 * f
							end })
						end
					end
					musgo(arm, cup, 0.05, 1.3, 0.8, 0.24, { em = 0.3, grossa = 0.14, semente = 9 })
					ramo(arm, cup(0.84, 0.86, 0.34), (normal(cup, 0.84, 0.4) + UP * 0.3).Unit, 0.24, 4, 3)
				end
			end)
			-- antebraco: casca por fora e um cipo de espinhos que da duas voltas
			casco(arm, BARK2, { { -0.92, 0.55, 0.55 }, { -0.8, 0.59, 0.59 }, { -0.4, 0.62, 0.62 }, { -0.2, 0.66, 0.66 }, { -0.12, 0.64, 0.64 }, { -0.12, 0.54, 0.54 } }, { quina = 3.4, tom = bark })
			local wrist = volta(0.59, 0.59, 0.28, function(_, v)
				return 0.13 * (v + 0.9)
			end)
			for k = 0, 2 do
				virado(arm, -s * PI / 2 + (k - 1) * 1.7, function()
					casca(arm, wrist, -0.46, 0.46, bico(-0.14, 0.18), bico(-0.72, -0.14), { n = 10, m = 5, em = 0.03, semente = 111 + k * 4 + s })
				end)
			end
			local vine = {}
			for i = 0, 12 do
				local a = (i / 12 * 2 * TAU + 0.5) * s
				vine[i + 1] = aro(a, 0.8 - 0.012 * i, 0.8 - 0.012 * i, -0.06 - 0.066 * i)
			end
			raiz(arm, vine, 0.062, 0.03, { lados = 6, passo = 2, espinhos = 10, longo = 0.2, centro = V(0, -0.5, 0) })
			for _, i in { 3, 8 } do
				local at = vine[i]
				local out = (at * V(1, 0, 1)).Unit
				folha(arm, LEAF, at, at + out * 0.18 + V(0, 0.3, 0), out - UP * 0.3, 0.1)
			end
			-- punho de casca com nos de espinho
			casco(arm, BARK2, { { -1.1, 0.44, 0.46 }, { -1.05, 0.55, 0.57 }, { -0.94, 0.58, 0.59 }, { -0.88, 0.55, 0.55 } }, { passo = 2, quina = 4, tom = bark })
			for i = -1, 1 do
				espinho(arm, V(0.54 * s, -0.96, i * 0.3), V(0.85 * s, -0.5, 0).Unit, 0.2, 0.07, -0.1)
			end

			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			casco(leg, BARK2, { { -0.9, 0.55, 0.57 }, { -0.5, 0.6, 0.62 }, { -0.1, 0.56, 0.57 }, { 0, 0.52, 0.52 } }, { tom = bark })
			local shin = volta(0.56, 0.58, 0.28, function(u, v)
				return 0.05 * max(0, 1 - abs(u) * 2) + 0.06 * math.exp(-((v + 0.3) / 0.3) ^ 2)
			end)
			casca(leg, shin, -0.66, 0.66, bico(-0.12, 0.14), bico(-0.66, -0.2), { n = 14, m = 7, em = 0.05, grossa = 0.16, semente = 131 + s })
			for k = 0, 1 do
				virado(leg, -s * (PI / 2 + k * PI / 2), function()
					casca(leg, shin, -0.5, 0.5, bico(-0.06, 0.1), bico(-0.6, -0.12), { n = 8, m = 4, em = 0.02, semente = 135 + s + k * 3 })
				end)
			end
			-- joelho: um no da madeira com um espinho; na coxa, o cipo sobe
			no(leg, C(0, 0.08, -0.62) * CFrame.Angles(0.12, 0, 0), 0.25, 0.14)
			leg:tubo(THORN, { V(0, 0.1, -0.74), V(0, 0.18, -0.92), V(0, 0.36, -1.02) }, { 0.1, 0.066, 0.004 }, { lados = 7 })
			local climb = {}
			for i = 0, 8 do
				local a = (i / 8 * 1.25 * TAU + 2.4) * s
				climb[i + 1] = aro(a, 0.6, 0.6, 0.16 + 0.075 * i)
			end
			raiz(leg, climb, 0.065, 0.035, { lados = 6, passo = 2, espinhos = 5, longo = 0.15, centro = V(0, 0.4, 0) })
			for i = 0, 2 do -- folhas atras da canela, como uma asa
				local at = V(0.5 * s, 0 - 0.24 * i, 0.5)
				folha(leg, if i == 1 then LEAF2 else LEAF, at, at + V(0.26 * s, 0.34 - 0.1 * i, 0.36), V(0.8 * s, 0, 0.3), 0.14)
			end
			-- bota: a casca se abre em tres raizes que viram garras
			casco(leg, BARK2, { { -1.02, 0.57, 0.82, 0, -0.22 }, { -0.96, 0.59, 0.84, 0, -0.22 }, { -0.84, 0.58, 0.7, 0, -0.1 }, { -0.72, 0.55, 0.57 } }, { passo = 3, quina = 5, tom = bark })
			for i = -1, 1 do
				raiz(leg, { V(0.22 * i, -0.6, -0.56), V(0.32 * i, -0.72, -0.76), V(0.4 * i, -0.86, -0.98), V(0.42 * i, -0.93, -1.12) }, 0.13, 0.085, { lados = 7 })
				leg:tubo(THORN, { V(0.42 * i, -0.92, -1.1), V(0.43 * i, -0.93, -1.24), V(0.43 * i, -1, -1.34) }, { 0.078, 0.05, 0.004 }, { lados = 6 })
			end
			for i = 0, 4 do
				local a = (0.9 + i * 0.95) * s
				tufo(leg, aro(a, 0.58, 0.6, -0.74), V(0.34, 0.24, 0.34), i * 3.1 + 60 + s)
			end
		end
		return c
	end

	---------------------------------------------------------------- elmo: mascara entalhada, capuz de folhas, coroa de espinhos e galhada

	local function elmo()
		rng = Random.new(17)
		local c = corpo("Head")
		local h = c.Head
		local rows = { { -0.86, 0.2, 0.52, 0.3 }, { -0.6, 0.46, 0.7, 0.54 }, { -0.2, 0.64, 0.74, 0.7 }, { 0.25, 0.7, 0.74, 0.76 }, { 0.6, 0.62, 0.64, 0.7 }, { 0.82, 0.42, 0.44, 0.5 }, { 0.92, 0.16, 0.18, 0.22 } }
		local at = T.concha(h, BARK2, rows, 2.3, 0.12)
		for s = -1, 1, 2 do
			-- olhos: uma fresta inclinada, com a seiva que escorre
			h:placa(GLOW, 0.05, espelho({ { 0.1, -0.08 }, { 0.22, -0.02 }, { 0.5, 0.13 }, { 0.78, 0.32 }, { 0.78, 0.18 }, { 0.5, 0 }, { 0.22, -0.13 } }, s), { curva = T.sobre(at, 0.1), chanfro = 0.01, passo = 0.12 })
			h:placa(LIGHT, 0.06, espelho({ { 0.26, -0.03 }, { 0.5, 0.1 }, { 0.64, 0.19 }, { 0.5, 0.05 }, { 0.3, -0.06 } }, s), { curva = T.sobre(at, 0.11), chanfro = 0.01, passo = 0.12 })
			h:tubo(GLOW, { at(0.5 * s, 0, 0.18), at(0.54 * s, -0.2, 0.2), at(0.47 * s, -0.46, 0.19) }, { 0.022, 0.016, 0.003 }, { lados = 5 })
			-- a mascara: testa que abre em chifre e faces que descem num bico
			dupla(h, MASK, BARK2, espelho({ { 0.014, 0.66 }, { 0.2, 0.56 }, { 0.5, 0.62 }, { 0.84, 0.86 }, { 1.02, 0.84 }, { 0.94, 0.5 }, { 0.72, 0.3 }, { 0.46, 0.15 }, { 0.2, 0.01 }, { 0.014, -0.03 } }, s), T.sobre(at, 0.05), { grossa = 0.16, chanfro = 0.06, debrum = 0.035, passo = 0.12 })
			dupla(h, MASK, BARK2, espelho({ { 0.014, -0.1 }, { 0.18, -0.13 }, { 0.48, -0.01 }, { 0.78, 0.16 }, { 0.98, 0.12 }, { 0.92, -0.2 }, { 0.72, -0.44 }, { 0.4, -0.7 }, { 0.12, -0.96 }, { 0.014, -1 } }, s), T.sobre(at, 0.04), { grossa = 0.15, chanfro = 0.055, debrum = 0.03, passo = 0.12 })
			for k = 0, 2 do -- cortes na face, como respiros
				local y = -0.3 - 0.15 * k
				h:tubo(VOID, { at(0.14 * s, y - 0.06, 0.2), at(0.28 * s, y, 0.205), at((0.44 - 0.05 * k) * s, y + 0.1, 0.19) }, { 0.006, 0.026, 0.006 }, { lados = 5 })
			end
			-- sobrancelha de casca, que aperta o olho, e uma rachadura acesa na testa
			local brow = T.sobre(at, 0.2)
			casca(h, function(u, v, k)
				return brow(u, v + 0.42 * (abs(u) - 0.1), k * (1.15 - 0.5 * abs(u)))
			end, 0.05, 0.98, rampa(0.33, 0.4), rampa(0.1, 0.16), { s = s, n = 12, m = 3, em = 0, grossa = 0.15, semente = 163 + s, lisa = true })
			h:tubo(GLOW, if s > 0 then { at(0.02, 0.5, 0.215), at(0.1, 0.42, 0.22), at(0.07, 0.34, 0.22), at(0.17, 0.26, 0.22) } else { at(-0.3, 0.6, 0.21), at(-0.36, 0.5, 0.215), at(-0.31, 0.42, 0.215) }, { 0.004, 0.02, 0.016, 0.003 }, { lados = 5 })
			-- barba de raizes: sai de baixo do queixo
			for k = 0, 2 do
				raiz(h, { at((0.1 + 0.2 * k) * s, -0.72 + 0.16 * k, 0.06), at((0.14 + 0.24 * k) * s, -0.92 + 0.14 * k, 0.2), at((0.12 + 0.28 * k) * s, -1.12 + 0.13 * k, 0.24), at((0.18 + 0.3 * k) * s, -1.26 + 0.14 * k, 0.16) }, 0.055, 0.01, { lados = 6, passo = 2 })
			end
			-- casca dos lados
			casca(h, at, 0.9, 1.6, rampa(0.78, 0.66), rampa(-0.5, -0.66), { s = s, n = 10, m = 7, em = 0.03, semente = 151 + s })
		end
		-- capuz de folhas, da nuca para baixo
		for k = 4, 0, -1 do
			local v = 0.66 - 0.28 * k
			for i = -3, 3 do
				local u = 2.073 + (i + 0.5 * (k % 2)) * 0.25
				local long = 0.44 + 0.05 * k
				folha(h, if (i + k) % 3 == 0 then LEAF else LEAF2, at(u, v, 0.05), at(u, v - long, 0.2 + 0.05 * k), normal(at, u, v), 0.17, { cai = 0.12 })
			end
		end
		for i = 0, 6 do -- musgo no alto
			local a = i / 6 * TAU
			local far = if i == 6 then 0 else 0.3
			tufo(h, V(cos(a) * far, 0.86 + (if i == 6 then 0.06 else 0), sin(a) * far + 0.06), V(0.5, 0.3, 0.5), i * 2.9 + 3)
		end
		-- coroa de espinhos: dois cipos trancados
		for k = 0, 1 do
			local line = {}
			for i = 0, 16 do
				local u = (i / 16 * 2 - 1) * 2.073
				local w = i / 16 * TAU * 5 + k * PI
				line[i + 1] = at(u, 0.64 + 0.05 * sin(w) + 0.08 * cos(u / 0.66), 0.17 + 0.05 * cos(w))
			end
			raiz(h, line, 0.05, 0.05, { lados = 6, passo = 2, espinhos = 8, longo = 0.22, centro = V(0, 0.45, 0) })
		end
		-- galhada
		for s = -1, 1, 2 do
			local function p(x, y, z)
				return V(x * s, y, z)
			end
			local tips = {}
			local function ponta(points, r0)
				raiz(h, points, r0, 0.014, { lados = 6, passo = 2 })
				table.insert(tips, { points[#points], (points[#points] - points[#points - 1]).Unit })
			end
			raiz(h, { p(0.48, 0.56, 0), p(0.76, 0.86, 0.04), p(1.06, 1.1, 0.1), p(1.2, 1.44, 0.1) }, 0.13, 0.07, { lados = 8 })
			ponta({ p(1.2, 1.42, 0.1), p(1.16, 1.68, 0.04), p(1, 1.94, -0.04) }, 0.072)
			ponta({ p(0.72, 0.84, 0.02), p(0.76, 1.04, -0.24), p(0.7, 1.32, -0.44) }, 0.07)
			ponta({ p(0.86, 0.94, 0.06), p(0.78, 1.24, 0.18), p(0.58, 1.5, 0.2) }, 0.07)
			ponta({ p(1.04, 1.08, 0.1), p(1.36, 1.2, 0.08), p(1.58, 1.48, 0) }, 0.072)
			ponta({ p(1.2, 1.38, 0.1), p(1.38, 1.62, 0.28), p(1.36, 1.9, 0.42) }, 0.058)
			for i, q in tips do
				local way = q[2]
				local x, y = frente(way)
				for k = 1, 2 do
					local a = i * 2.1 + k * 2.6 + s
					local side = x * cos(a) + y * sin(a)
					local from = q[1] - way * 0.12 * k
					folha(h, if k == 1 then LEAF else LEAF2, from, from + side * 0.24 + way * 0.14, (way - side * 0.6).Unit, 0.1, { m = 3 })
				end
				if (i + (if s > 0 then 1 else 0)) % 2 == 0 then
					flor(h, q[1] - way * 0.06, (way + V(0, 0.2, -0.5)).Unit, 0.13)
				else
					h:bola(BERRY, q[1] - way * 0.1 - V(0, 0.07, 0), 0.1, nil, 0.7)
				end
			end
		end
		ramo(h, V(-0.72, 0.5, -0.36), V(-0.75, 0.3, -0.6).Unit, 0.2, 4, 3)
		return c
	end

	---------------------------------------------------------------- capa: camadas de folhas que vao do verde ao outono, sob um manto de musgo

	local function manto()
		rng = Random.new(29)
		local c = corpo("Torso")
		local t = c.Torso
		for i = -2, 2 do
			local mid, seed = i * 0.45, i * 1.3 + 140
			local top, base, z = 1 - 0.05 * i * i, -2.2 + 0.12 * abs(i), if i % 2 == 0 then 0.66 else 0.74
			local hinge = C(mid, top, z)
			local function at(u, v, h)
				local side = 2 * u - 1
				return V(mid + side * 0.34 * (1 + 0.34 * v), top + (base - top) * v + 0.1 * side * side * v, z + (h or 0) + 0.44 * v ^ 1.4 + 0.28 * sin(min(1, v * 7) * PI / 2) + 0.05 * sin(u * TAU + seed) * v)
			end
			t:pano({ CLOTH, Fabric, "Pano", nil, hinge, seed }, 6, 10, function(u, v)
				return at(u, v * 0.96), 0.7 + 0.3 * cos(u * TAU + seed) ^ 2
			end, 0.03)
			for k = 7, 0, -1 do -- de baixo para cima: cada fileira cobre o pe da outra
				local v = 0.05 + 0.118 * k
				for q = 0, if k % 2 == 0 then 2 else 1 do
					local u = if k % 2 == 0 then 0.06 + 0.44 * q else 0.28 + 0.44 * q
					local long = r(0.24, 0.3)
					local a, b = at(u, v, 0.04), at(clamp(u + r(-0.06, 0.06), -0.1, 1.1), v + long, 0.14)
					folha(t, { (if (k + q + i) % 3 == 0 then LEAF else LEAF2)[1], Fabric, "Pano", nil, hinge, seed }, a, b, V(0, 0.15, 1), 0.2, { cai = 0.06, m = 4 })
				end
			end
			if i ~= 0 then
				hera(t, at(0.5 + 0.2 * (if i > 0 then 1 else -1), 0.3, 0.26), 1.7 - 0.2 * abs(i), seed, hinge, V(0, 0, 1), 0.4)
			end
		end
		-- manto de musgo nos ombros, com folhas saindo por baixo e ramos floridos
		for i = 0, 12 do
			local a = (i / 12 * 2 - 1) * 1.9
			local at = V(sin(a) * 0.98, 0.98 - 0.08 * abs(sin(a)), 0.06 + cos(a) * 0.72)
			tufo(t, at, V(0.56, 0.42, 0.56), i * 1.9 + 7)
			if abs(a) < 1.6 then
				local out = V(sin(a), 0, cos(a))
				folha(t, LEAF, at + out * 0.1, at + out * 0.52 - V(0, 0.44, 0), out + UP * 0.6, 0.2)
			end
		end
		for i = 0, 8 do
			local a = (i / 8 * 2 - 1) * 1.3
			tufo(t, V(sin(a) * 0.9, 0.78, 0.1 + cos(a) * 0.82), V(0.5, 0.4, 0.5), i * 2.7 + 19)
		end
		ramo(t, V(-0.52, 1, 0.92), V(-0.3, 0.55, 0.8).Unit, 0.24, 4, 3)
		ramo(t, V(0.6, 0.86, 0.9), V(0.4, 0.4, 0.8).Unit, 0.2, 3, 3)
		-- na frente: dois nos de madeira e a raiz que os une, com frutinhas
		local chain = {}
		for i = 0, 6 do
			local u = i / 6 * 2 - 1
			chain[i + 1] = V(0.84 * u, 0.92 - 0.2 * (1 - u * u), -0.78 - 0.1 * (1 - u * u))
		end
		raiz(t, chain, 0.05, 0.05, { lados = 6, passo = 2, espinhos = 6, longo = 0.14, centro = V(0, 0.8, 0) })
		for i = 2, 6 do
			t:bola(BERRY, chain[i] - V(0, 0.1, 0.02), 0.11, nil, 0.7)
		end
		for s = -1, 1, 2 do
			no(t, C(0.88 * s, 0.94, -0.74) * CFrame.Angles(0, -0.35 * s, 0), 0.17, 0.1)
			folha(t, LEAF, V(0.9 * s, 0.86, -0.72), V(1 * s, 0.5, -0.86), V(0, 0, -1), 0.12)
		end
		return c
	end

	-- ModelosRaizes faz as pecas do poder com as mesmas raizes, folhas e flores
	T.mato = { pinta = pinta, raiz = raiz, folha = folha, flor = flor, curva = curva, GLOW = GLOW, LIGHT = LIGHT, ROSE = ROSE, PETAL = PETAL, LEAF = LEAF, LEAF2 = LEAF2, ROOT = ROOT, BARK = BARK, BARK2 = BARK2, BERRY = BERRY, semear = function(n)
		rng = Random.new(n)
	end }
	return { { "espinheiro", couraca }, { "elmoespinheiro", elmo }, { "mantoespinheiro", manto } }
end
