-- Conjunto da Tempestade: o passaro do trovao. Aco grafite com fio de ouro e penas em camadas: duas asas abertas no peito em volta de uma
-- gema de raio, uma cabeca de aguia com a asa erguida no ombro esquerdo, cascata de penas no direito, garras nas maos e nos pes, elmo de
-- ave de rapina com coroa de raios, e capa de penas que vai do grafite ao azul da nuvem, com a ponta dourada. Par do martelo Trovoada.
-- As cores sao pintadas na malha (funcao `pinta`). Filho de ModelosConjuntos (ferramentas em T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU, UP = math.pi, math.pi * 2, Vector3.yAxis
local sin, cos, max, min, abs, clamp, noise, floor = math.sin, math.cos, math.max, math.min, math.abs, math.clamp, math.noise, math.floor

return function(T)
	local volta, domo, dupla, espelho, casco, virado = T.volta, T.domo, T.dupla, T.espelho, T.casco, T.virado
	local STEEL, DARK, PLUME, CLOUD = { rgb(74, 71, 74) }, { rgb(36, 34, 39) }, { rgb(70, 69, 78) }, { rgb(44, 48, 76) }
	local GOLD, VOID = { rgb(244, 168, 36) }, { rgb(10, 11, 18) }
	local GLOW, LIGHT = { rgb(255, 184, 16), Neon, "Nucleo" }, { rgb(255, 238, 150), Neon, "Nucleo" }
	local CLOTH = rgb(27, 27, 42)

	local rng = Random.new(1)
	local function r(a, b)
		return rng:NextNumber(a, b)
	end
	local function dark(c, k)
		return Color3.new(c.R * k, c.G * k, c.B * k)
	end
	local function pinta(at, tone, ink)
		if ink == GOLD[1] then -- cobre na sombra, quase branco na quina
			return rgb(74, 34, 12):Lerp(rgb(206, 124, 30), clamp(tone * 1.9, 0, 1)):Lerp(ink, clamp(tone * 2 - 0.8, 0, 1)):Lerp(rgb(255, 222, 130), clamp(tone * 6 - 5.2, 0, 1) * 0.5)
		elseif ink == STEEL[1] or ink == DARK[1] then -- manchas de nuvem; a sombra puxa para o azul
			local w = noise(at.X * 1.3, at.Y * 1.3, at.Z * 1.3 + 7) + 0.5 * noise(at.X * 3.1, at.Y * 3.1, at.Z * 3.1)
			local body = ink:Lerp(rgb(50, 52, 72), clamp(0.2 + w, 0, 0.6)):Lerp(rgb(168, 164, 166), clamp((tone - 0.8) * 5, 0, 1) * 0.34)
			return dark(body:Lerp(rgb(16, 16, 32), clamp(1 - tone * 1.5, 0, 1) * 0.6), 0.12 + 0.88 * tone)
		elseif ink == PLUME[1] or ink == CLOUD[1] then
			local w = noise(at.X * 0.9, at.Y * 1.1, at.Z * 0.9 + 3)
			local body = ink:Lerp(rgb(54, 60, 104), clamp(0.1 + w * 1.3, 0, 0.5)):Lerp(rgb(196, 192, 196), clamp((tone - 0.8) * 5, 0, 1) * 0.42)
			return dark(body, 0.14 + 0.86 * tone)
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
	local function aro(a, w, z, y) -- ponto em volta do corpo, de cantos redondos; a = 0 na frente, cresce para +X
		local k = 1 / (abs(sin(a)) ^ 3.4 + abs(cos(a)) ^ 3.4) ^ (1 / 3.4)
		return V(sin(a) * k * w, y, -cos(a) * k * z)
	end

	---------------------------------------------------------------- pena de aco, raio, garra, cabeca de aguia

	-- caminhos de uma pena: funcao de t (0 a 1) que devolve o ponto e para onde ela olha
	local function reta(a, b, n, bend)
		bend = bend or Vector3.zero
		return function(t)
			return a + (b - a) * t + bend * sin(PI * t), n
		end
	end
	local function sobre(surface, u0, v0, u1, v1, h0, h1) -- deitada numa superficie
		return function(t)
			local u, v, h = u0 + (u1 - u0) * t, v0 + (v1 - v0) * t, h0 + (h1 - h0) * t ^ 1.3
			local p = surface(u, v, h)
			return p, (surface(u, v, h + 0.1) - p).Unit
		end
	end
	-- a silhueta: { t, largura de um lado, do outro }. Os degraus sao os dentes da pena
	local SHAPE = { { 0, 0.3, 0.3 }, { 0.14, 0.78, 0.72 }, { 0.42, 1, 0.94 }, { 0.47, 0.84, 0.94 }, { 0.68, 0.82, 0.74 }, { 0.73, 0.58, 0.72 }, { 1, 0.01, 0.01 } }
	local FINE = { { 0, 0.3, 0.3 }, { 0.12, 0.8, 0.7 }, { 0.37, 1, 0.96 }, { 0.41, 1, 0.78 }, { 0.5, 1, 0.8 }, { 0.54, 0.8, 0.81 }, { 0.65, 0.82, 0.6 }, { 0.74, 0.78, 0.56 }, { 0.78, 0.54, 0.5 }, { 1, 0.01, 0.01 } }
	-- o: fina (mais dentes), eixo (tinta da nervura; false = sem), ponta (tinta da ponteira; nil = sem), alto (quanto o meio sobe), o.fio = grossura do eixo
	local function pena(d, ink, path, wide, o)
		o = o or {}
		local shape = if o.fina then FINE else SHAPE
		local m, high = #shape - 1, (o.alto or 0.3) * wide
		local function at(x, v, lift, grow)
			local f = clamp(v, 0, 1) * m
			local i = min(m - 1, floor(f))
			local a, b, k = shape[i + 1], shape[i + 2], f - i
			local t = a[1] + (b[1] - a[1]) * k
			local col = if x < 0 then 2 else 3
			local w = wide * (a[col] + (b[col] - a[col]) * k) * (grow or 1)
			local p, n = path(t)
			local q, l = path(min(1, t + 0.03)), path(max(0, t - 0.03))
			local way = (q - l).Unit
			local side = way:Cross(n).Unit
			return p + side * x * w + side:Cross(way) * ((1 - abs(x)) * high * (1 - 0.6 * t) + (lift or 0)), t
		end
		-- a frente com o meio alto; o avesso, que quase nao se ve, com a metade dos triangulos
		d:grade(ink, 4, m, false, function(i, j)
			local x = i / 2 - 1
			local p, t = at(x, j / m)
			return p, (0.34 + 0.66 * min(1, t * 1.7)) * (if i == 2 then 0.86 elseif i == 1 or i == 3 then 0.72 else 1)
		end, false)
		d:grade(ink, 2, m, false, function(i, j)
			local p, t = at(i - 1, j / m, -0.03)
			return p, 0.3 + 0.5 * min(1, t * 1.7)
		end, true)
		if o.ponta then -- a ponteira de metal veste o fim da pena
			local from = 1 - (if o.fina then 1.5 else 0.9) / m
			for k = 0, 1 do
				d:grade(o.ponta, 2, 3, false, function(i, j)
					return (at(i - 1, from + (1 - from) * j / 3, if k == 0 then 0.016 else -0.042, 1.14)), 0.62 + 0.38 * abs(i - 1)
				end, k == 1)
			end
		end
		if o.eixo ~= false then
			local fat = o.fio or wide * 0.11
			d:prisma(o.eixo or GOLD, { (at(0, 0.02, 0)), (at(0, 0.36, 0.004)), (at(0, 0.68, 0.004)), (at(0, 0.94, 0)) }, { fat, fat * 0.8, fat * 0.55, fat * 0.15 }, 4)
		end
	end
	-- raio: linha quebrada que afina nas duas pontas
	local function raio(d, ink, points, fat)
		local radii, n = {}, #points
		for i = 1, n do
			radii[i] = fat * (if i == 1 or i == n then 0.12 else 1 - 0.35 * abs(i / n - 0.5))
		end
		d:prisma(ink, points, radii, 4, 0.5)
	end
	local function quebra(a, b, side, size, n) -- pontos em zigue-zague de a ate b
		local list = {}
		for i = 0, n do
			local t = i / n
			list[i + 1] = a + (b - a) * (t + (if i % 2 == 1 then 0.05 else -0.02) * (if i == 0 or i == n then 0 else 1)) + side * (if i == 0 or i == n then 0 elseif i % 2 == 0 then size else -size)
		end
		return list
	end
	local function garra(d, a, b, c, fat) -- unha de ouro com a raiz de aco
		d:tubo(GOLD, { a, b, c }, { fat, fat * 0.72, 0.005 }, { lados = 7, passo = 4, tom = function(t)
			return 0.5 + 0.5 * t
		end })
		d:tubo(DARK, { a + (a - b) * 0.2, a + (b - a) * 0.22 }, { fat * 1.25, fat * 1.1 }, { lados = 7, passo = 1 })
	end
	-- cabeca de aguia: `frame` no meio do cranio, o bico para -Z
	local function aguia(d, frame, k)
		local function p(x, y, z)
			return frame * V(x * k, y * k, z * k)
		end
		local function way(x, y, z)
			return frame:VectorToWorldSpace(V(x, y, z)).Unit
		end
		local cuts = { { 0.66, 0.04, 0.02, 0.02, 0.02 }, { 0.6, 0.05, 0.3, 0.26, 0.26 }, { 0.34, 0.06, 0.48, 0.42, 0.4 }, { 0.02, 0.04, 0.5, 0.42, 0.4 }, { -0.26, 0, 0.42, 0.32, 0.36 }, { -0.46, -0.04, 0.3, 0.2, 0.26 }, { -0.5, -0.04, 0.02, 0.02, 0.02 } }
		d:grade(STEEL, 16, #cuts - 1, true, function(i, j)
			local c, a = cuts[j + 1], i / 16 * TAU
			local x, y = cos(a), sin(a)
			return p(x * c[3], c[2] + y * (if y > 0 then c[4] else c[5]), c[1]), 0.7 + 0.3 * y
		end, true)
		-- bico aberto, com a luz na garganta
		d:tubo(GOLD, { p(0, 0.02, -0.4), p(0, 0.06, -0.66), p(0, 0, -0.92), p(0, -0.16, -1.1), p(0, -0.42, -1.12) }, { 0.27 * k, 0.235 * k, 0.16 * k, 0.085 * k, 0.005 }, { lados = 9, passo = 3, tom = function(t)
			return 0.72 + 0.28 * sin(t * 9)
		end })
		d:tubo(GOLD, { p(0, -0.24, -0.34), p(0, -0.31, -0.6), p(0, -0.32, -0.84) }, { 0.19 * k, 0.13 * k, 0.008 }, { lados = 8, passo = 3 })
		d:bola(GLOW, p(0, -0.15, -0.52), 0.24 * k, nil, 0.8)
		for s = -1, 1, 2 do
			d:bola(VOID, p(0.13 * s, 0.14, -0.68), 0.09 * k, nil, 0.6) -- narina
			d:bola(VOID, p(0.33 * s, 0.1, -0.3), 0.27 * k, nil, 0.8)
			d:bola(GLOW, p(0.37 * s, 0.1, -0.34), 0.19 * k, nil, 0.8)
			d:bola(LIGHT, p(0.42 * s, 0.11, -0.37), 0.09 * k, nil, 0.7)
			-- sobrancelha em lamina, que vira chifre
			d:tubo(GOLD, { p(0.1 * s, 0.2, -0.6), p(0.34 * s, 0.25, -0.42), p(0.5 * s, 0.32, -0.08), p(0.66 * s, 0.56, 0.36) }, { 0.05 * k, 0.1 * k, 0.085 * k, 0.005 }, { lados = 6, passo = 3 })
		end
		-- penas do cranio, da nuca para a testa; depois a juba
		for q = 2, 0, -1 do
			local count = 4 + q * 2
			for i = 0, count - 1 do
				local a = (i / (count - 1) * 2 - 1) * (0.9 + 0.5 * q)
				local wide, z = 0.34 + 0.1 * q, -0.24 + 0.3 * q
				local from = p(sin(a) * wide, 0.06 + cos(a) * (0.34 + 0.06 * min(q, 1)), z)
				local out = way(sin(a), cos(a), 0)
				local long = (0.44 + 0.2 * q) * k * r(0.9, 1.1)
				pena(d, if q == 1 then CLOUD else PLUME, reta(from, from + (way(0, 0, 1) + out * (0.3 + 0.18 * q)) * long, out, out * 0.05), (0.13 + 0.03 * q) * k, { eixo = if q == 2 then GOLD else false, alto = 0.36 })
			end
		end
	end

	---------------------------------------------------------------- couraca

	local function couraca()
		rng = Random.new(11)
		local c = corpo(table.unpack(T.FULL))
		T.forro(c, { rgb(26, 28, 40), Fabric }, true)
		local t = c.Torso
		local chest = volta(1.04, 0.54, 0.34, function(u, v)
			return 0.2 * math.exp(-((v - 0.46) / 0.42) ^ 2) * (1 - 0.35 * math.exp(-(u * 4) ^ 2)) + 0.05
		end)
		casco(t, DARK, { { -0.7, 1.05, 0.56 }, { -0.1, 1.06, 0.58 }, { 0.3, 1.09, 0.66 }, { 0.7, 1.08, 0.66 }, { 1, 0.96, 0.56 } }, { quina = 4, lados = 28 })
		local heart = chest(0, 0.34, 0.2)
		for s = -1, 1, 2 do
			-- barriga: escamas de pena em V, de baixo para cima
			for k = 3, 0, -1 do
				for i = 0, 3 do
					local u = (0.14 + 0.36 * i + (if k % 2 == 0 then 0 else 0.17)) * s
					local v = 0.06 - 0.2 * k + 0.1 * i
					pena(t, if (i + k) % 3 == 0 then CLOUD else PLUME, sobre(chest, u, v, u + 0.1 * s, v - 0.4, 0.04, 0.13 - 0.01 * k), 0.2, { eixo = false })
				end
			end
			-- o peitoral liso, com debrum de ouro
			dupla(t, STEEL, GOLD, espelho({ { 0.05, 0.94 }, { 0.5, 1 }, { 0.98, 1.02 }, { 1.38, 0.82 }, { 1.52, 0.42 }, { 1.36, 0.08 }, { 0.84, -0.1 }, { 0.34, -0.02 }, { 0.05, -0.24 } }, s), T.sobre(chest, 0.05), { grossa = 0.14, chanfro = 0.05, debrum = 0.045, passo = 0.2 })
			-- a asa aberta: sete penas em leque que saem da gema
			for i, q in { { 1.16, -0.02, 0.15 }, { 1.38, 0.18, 0.16 }, { 1.52, 0.4, 0.17 }, { 1.5, 0.64, 0.17 }, { 1.32, 0.84, 0.16 }, { 1.04, 0.98, 0.15 }, { 0.7, 1.02, 0.13 } } do
				local a = 0.3 + i * 0.26
				pena(t, if i % 2 == 0 then CLOUD else PLUME, sobre(chest, (0.2 + 0.06 * sin(a)) * s, 0.24 + 0.05 * i, q[1] * s, q[2], 0.2 + 0.012 * i, 0.24 + 0.012 * i), q[3], { fina = true, ponta = GOLD, alto = 0.34 })
			end
			for i = 0, 3 do -- penas curtas por cima da raiz das compridas
				local a = -0.2 + i * 0.5
				pena(t, STEEL, sobre(chest, 0.12 * s, 0.3 + 0.03 * i, (0.12 + 0.5 * cos(a)) * s, 0.34 + 0.5 * sin(a), 0.3, 0.33), 0.13, { eixo = GOLD })
			end
		end
		-- a gema de raio, na moldura de quatro pontas
		local front = V(0, 0, -1)
		for k = 0, 3 do
			local a = k * PI / 2
			local dir = V(sin(a), cos(a), 0)
			local long = if k % 2 == 0 then 0.56 else 0.36
			t:tubo(GOLD, { heart + front * 0.16 + dir * 0.14, heart + front * 0.18 + dir * long * 0.6, heart + front * 0.1 + dir * long }, { 0.13, 0.085, 0.004 }, { lados = 4, passo = 2 })
		end
		t:argola(GOLD, C(heart + front * 0.18), 0.27, 0.06, 24)
		t:argola(STEEL, C(heart + front * 0.14), 0.36, 0.05, 24)
		T.gema(t, GLOW, GOLD, heart + front * 0.17, 0.2, front)
		t:bola(LIGHT, heart + front * 0.33, V(0.12, 0.17, 0.08), nil, 0.9)
		t:bola({ GLOW[1], Neon, "Halo", 0.92 }, heart + front * 0.3, V(0.56, 0.66, 0.2), nil, 1)
		-- o raio desce da gema ao cinto e racha em dois
		raio(t, GLOW, { chest(0, 0, 0.16), chest(0.07, -0.16, 0.2), chest(-0.05, -0.2, 0.2), chest(0.05, -0.44, 0.2), chest(-0.03, -0.46, 0.2), chest(0.02, -0.68, 0.17) }, 0.05)

		-- costas: uma espinha de ouro em zigue-zague e tres fileiras de penas para fora
		virado(t, PI, function()
			for k = 3, 0, -1 do
				for s = -1, 1, 2 do
					for i = 0, 3 do
						local u, v = (0.14 + 0.34 * i) * s, 0.84 - 0.38 * k + 0.05 * i
						pena(t, if (i + k) % 2 == 0 then PLUME else CLOUD, sobre(chest, u, v, u + 0.24 * s, v - 0.5, 0.05 + 0.02 * (3 - k), 0.15), 0.2, { eixo = if k == 0 then GOLD else false })
					end
				end
			end
			raio(t, GOLD, { chest(0, 0.98, 0.2), chest(0.1, 0.6, 0.24), chest(-0.08, 0.56, 0.24), chest(0.08, 0.1, 0.24), chest(-0.08, 0.06, 0.24), chest(0.04, -0.6, 0.2) }, 0.085)
			raio(t, GLOW, { chest(0, 0.9, 0.27), chest(0.085, 0.6, 0.31), chest(-0.065, 0.55, 0.31), chest(0.065, 0.1, 0.31), chest(-0.065, 0.05, 0.31), chest(0.03, -0.5, 0.26) }, 0.035)
		end)

		-- gola: aro de ouro e duas fileiras de penas em pe, mais altas atras
		casco(t, STEEL, { { 0.86, 0.72, 0.58 }, { 0.98, 0.84, 0.7 }, { 1.1, 0.82, 0.68 }, { 1.14, 0.72, 0.58 } }, { quina = 2.8, lados = 28 })
		T.friso(t, GOLD, 1.12, 0.75, 0.61, 0.04)
		for k = 0, 1 do
			for i = 0, 12 do
				local a = PI + ((i + 0.5 * k) / 12.5 * 2 - 1) * 2.1 + 0.04
				local back = 0.5 - 0.5 * cos(a)
				local long = (0.3 + 0.62 * back ^ 1.5) * (1 - 0.3 * k)
				local low, out = aro(a, 0.76 + 0.07 * k, 0.62 + 0.07 * k, 1), V(sin(a), 0, -cos(a))
				pena(t, if k == 0 then CLOUD else PLUME, reta(low, low + UP * long + out * long * (0.34 + 0.3 * k), (out - UP * 0.4).Unit, out * -0.05), 0.15, { ponta = if k == 0 then GOLD else nil, eixo = if k == 1 then GOLD else false })
			end
		end

		-- cinto: placas de ouro com a gema no meio e duas asinhas
		casco(t, DARK, { { -0.96, 1.08, 0.62 }, { -0.92, 1.13, 0.69 }, { -0.7, 1.12, 0.68 }, { -0.66, 1.07, 0.61 } }, { passo = 1, quina = 5 })
		T.friso(t, GOLD, -0.68, 1.12, 0.68, 0.032)
		T.friso(t, GOLD, -0.94, 1.12, 0.68, 0.032)
		for i = 1, 15 do -- o raio que da a volta no cinto
			local a, b = i / 16 * TAU, (i + 1) / 16 * TAU
			if i < 15 then
				t:prisma(GLOW, { aro(a, 1.15, 0.71, -0.81 + (if i % 2 == 0 then 0.06 else -0.06)), aro(b, 1.15, 0.71, -0.81 + (if i % 2 == 0 then -0.06 else 0.06)) }, { 0.022, 0.022 }, 4)
			end
		end
		local buckle = V(0, -0.8, -0.78)
		for s = -1, 1, 2 do
			for i = 0, 2 do
				pena(t, if i == 1 then GOLD else STEEL, reta(buckle + V(0.1 * s, 0.02, 0), buckle + V((0.62 - 0.1 * i) * s, 0.02 + 0.17 * (1 - i), 0.06), front, V(0, 0.02, -0.03)), 0.1, { eixo = if i == 1 then false else GOLD })
			end
		end
		T.gema(t, GLOW, GOLD, buckle + front * 0.04, 0.15, front)

		-- saia: pano azul da nuvem com raios acesos, e as penas do quadril por cima
		local function barra(base, seed)
			return function(u)
				return base + 0.3 * abs(((u * 3 + seed) % 1) * 2 - 1)
			end
		end
		for s = -1, 1, 2 do
			T.saia(t, CLOTH, s, 124, 183, -0.84, barra(-2.5, 0.2), 61 + s, { forro = rgb(120, 84, 24), abre = 0.3, u = 12, v = 7, dobras = 2, barra = { GOLD[1], Fabric }, fio = 0.03 })
			T.saia(t, CLOTH, s, 64, 136, -0.84, barra(-2.2, 0.6), 64 + s, { forro = rgb(120, 84, 24), abre = 0.38, largo = 1.16, fundo = 0.7, u = 12, v = 7, dobras = 2, barra = { GOLD[1], Fabric }, fio = 0.03 })
			for k = 2, 0, -1 do -- tres camadas: as compridas por baixo
				for i = 0, 3 do
					local a = (0.72 + 0.44 * (i + 0.5 * (k % 2))) * s
					local low, out = aro(a, 1.12 + 0.05 * (2 - k), 0.68 + 0.05 * (2 - k), -0.72 - 0.06 * k), V(sin(a), 0, -cos(a))
					local long = (0.5 + 0.34 * k) * (1 - 0.06 * abs(i - 1.5))
					pena(t, if k == 0 then STEEL elseif (i + k) % 2 == 0 then PLUME else CLOUD, reta(low, low - UP * long + out * long * 0.34, (out + UP * 0.3).Unit, out * 0.05), 0.25 - 0.02 * k, { fina = k == 2, ponta = if k > 0 then GOLD else nil, eixo = if k == 0 then GOLD else false })
				end
			end
		end
		local at2, hinge = T.saia(t, CLOTH, 1, -22, 22, -0.84, function(u)
			return -2.5 + 0.42 * abs(2 * u - 1)
		end, 71, { abre = 0.14, fundo = 0.78, largo = 1.16, barra = { GOLD[1], Fabric }, fio = 0.03, dobra = 0.02, u = 12, forro = rgb(120, 84, 24) })
		T.veios(t, GLOW, at2, hinge, 71, { { { 0.5, 0.1 }, { 0.64, 0.34 }, { 0.44, 0.38 }, { 0.6, 0.62 }, { 0.42, 0.66 }, { 0.52, 0.92 } }, { { 0.44, 0.38 }, { 0.26, 0.54 }, { 0.34, 0.58 }, { 0.22, 0.72 } }, { { 0.6, 0.62 }, { 0.78, 0.74 }, { 0.7, 0.78 }, { 0.78, 0.88 } } }, 0.026)

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, DARK, { { 0.02, 0.54, 0.54 }, { 0.5, 0.59, 0.59, 0.03 * s }, { 0.9, 0.57, 0.57, 0.03 * s }, { 1.06, 0.3, 0.3 } }, { quina = 3.2 })
			local big = if s < 0 then 0.74 else 0.78
			local cup = domo(big, 0.34, 0.68, 0.64)
			virado(arm, -s * PI / 2, function()
				local function shell(u, v, h)
					return cup(u, v, h) + V(0, 0, -0.08)
				end
				arm:grade(STEEL, 24, 7, true, function(i, j)
					local v = -0.1 + 1.42 * j / 7
					return shell((i / 24 * 2 - 1) * PI * big, v, 0.02), 0.5 + 0.5 * j / 7
				end, true)
				-- fileiras de penas que escorrem do ombro; no esquerdo so as de baixo, porque a aguia fica em cima
				for k = 3, (if s < 0 then 1 else 0), -1 do
					local count = 7 - (if k == 0 then 2 else 0)
					for i = 0, count - 1 do
						local u = (i / (count - 1) * 2 - 1) * (1.7 - 0.06 * k) * (if k % 2 == 0 then 1 else 0.9)
						local v = 1.12 - 0.34 * k
						local long = 0.62 + 0.13 * k
						pena(arm, if k == 0 then STEEL elseif (i + k) % 2 == 0 then PLUME else CLOUD, sobre(shell, u * (0.5 + 0.16 * min(3, k + 0.4)), v, u * (0.8 + 0.1 * k), v - long, 0.05 + 0.03 * (3 - k), 0.13 + 0.05 * k), 0.23 + 0.015 * k, { fina = k == 3, ponta = if k == 3 or k == 1 then GOLD else nil, eixo = if k % 2 == 0 then GOLD else false })
					end
				end
			end)
			if s < 0 then
				-- a asa erguida, atras da cabeca: penas longas em leque e as curtas na frente da raiz
				for k = 0, 1 do
					for i = 0, 6 - k do
						local th = -0.12 + 0.25 * (i + 0.5 * k)
						local root = V((0.02 + 0.09 * i) * s, 1.02 - 0.05 * i, 0.42 - 0.1 * k)
						local long = (if k == 0 then 2.15 else 1.2) * (1 - 0.08 * i) * (if i == 0 then 0.84 else 1)
						local dir = V(s * sin(th) * 0.95, cos(th), 0.34 + 0.03 * i).Unit
						pena(arm, if (i + k) % 2 == 0 then PLUME else CLOUD, reta(root, root + dir * long, V(0.12 * s, 0.28, -1).Unit, V(-0.1 * s, 0, 0.05)), 0.2 - 0.03 * k, { fina = k == 0, ponta = if k == 0 then GOLD else nil })
					end
				end
				aguia(arm, CFrame.lookAlong(V(0.16 * s, 1.1, -0.12), V(0.72 * s, -0.06, -0.8)), 0.98)
			else
				-- no alto do ombro direito, um losango de ouro com a gema
				T.gema(arm, GLOW, GOLD, V(0.66 * s, 0.86, 0), 0.15, V(0.8 * s, 0.6, 0).Unit)
			end
			-- antebraco: bracal liso, tres penas que passam do cotovelo e o raio aceso
			casco(arm, STEEL, { { -0.92, 0.55, 0.55 }, { -0.8, 0.59, 0.59 }, { -0.4, 0.63, 0.63 }, { -0.2, 0.68, 0.68 }, { -0.12, 0.66, 0.66 }, { -0.12, 0.54, 0.54 } }, { quina = 3.4 })
			T.friso(arm, GOLD, -0.16, 0.67, 0.67, 0.045)
			T.friso(arm, GOLD, -0.86, 0.57, 0.57, 0.045)
			virado(arm, -s * PI / 2, function()
				local wrist = volta(0.62, 0.62, 0.28, function(_, v)
					return 0.08 * (v + 0.9)
				end)
				for k = 1, 0, -1 do
					for i = -2 + k, 2, if k == 0 then 1 else 2 do -- apontam para cima, abertas como uma asa fechada
						local low = wrist(i * 0.3, -0.72 + 0.14 * k, 0.06)
						local long = 1.0 - 0.17 * abs(i) + 0.12 * k
						pena(arm, if (i + k) % 2 == 0 then PLUME else CLOUD, reta(low, low + V(-i * 0.06, long, -0.2 - 0.07 * k), V(-i * 0.1, 0.1, -1).Unit, V(0, 0, -0.07)), 0.17, { ponta = GOLD, eixo = if k == 0 then GOLD else false })
					end
				end
				raio(arm, GLOW, { wrist(0.02, -0.84, 0.16), wrist(0.1, -0.62, 0.2), wrist(-0.04, -0.6, 0.2), wrist(0.06, -0.38, 0.24), wrist(-0.06, -0.36, 0.24), wrist(0, -0.16, 0.24) }, 0.045)
			end)
			for k = 0, 2 do -- nos outros tres lados do bracal, uma placa em ponta com friso de ouro
				virado(arm, -s * PI / 2 + (k + 1) * PI / 2, function()
					local wrist = volta(0.62, 0.62, 0.28, function(_, v)
						return 0.08 * (v + 0.9)
					end)
					dupla(arm, DARK, GOLD, T.inteiro({ { 0, -0.24 }, { 0.3, -0.26 }, { 0.34, -0.46 }, { 0.16, -0.68 }, { 0, -0.8 } }), T.sobre(wrist, 0.02), { grossa = 0.09, chanfro = 0.035, debrum = 0.028, passo = 0.2 })
					pena(arm, STEEL, sobre(wrist, 0, -0.3, 0, -0.74, 0.1, 0.12), 0.13, {})
				end)
			end
			-- manopla: dorso de aco e quatro garras
			casco(arm, DARK, { { -1.1, 0.44, 0.46 }, { -1.05, 0.55, 0.57 }, { -0.94, 0.58, 0.59 }, { -0.88, 0.55, 0.55 } }, { passo = 2, quina = 4 })
			for i = -1, 1 do
				local z = i * 0.32
				garra(arm, V(0.54 * s, -0.92, z), V(0.7 * s, -1.06, z * 1.06), V(0.64 * s, -1.3, z * 1.1), 0.1)
			end
			garra(arm, V(0.1 * s, -0.92, -0.56), V(0.06 * s, -1.06, -0.72), V(0, -1.26, -0.68), 0.09)

			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			casco(leg, DARK, { { -0.9, 0.55, 0.57 }, { -0.5, 0.6, 0.62 }, { -0.1, 0.56, 0.57 }, { 0, 0.52, 0.52 } })
			local shin = volta(0.56, 0.58, 0.28, function(u, v)
				return 0.06 * max(0, 1 - abs(u) * 2) + 0.05 * math.exp(-((v + 0.3) / 0.3) ^ 2)
			end)
			for k = -1, 1, 2 do -- canela em duas placas, com o raio aceso na fresta
				dupla(leg, STEEL, GOLD, espelho({ { 0.045, 0 }, { 0.36, 0.06 }, { 0.68, -0.08 }, { 0.72, -0.36 }, { 0.54, -0.72 }, { 0.045, -0.84 } }, k), T.sobre(shin, 0.04), { grossa = 0.12, chanfro = 0.045, debrum = 0.03, passo = 0.18 })
			end
			for k = -1, 1, 2 do -- tres penas deitadas em cada placa
				for i = 2, 0, -1 do
					pena(leg, if i == 1 then CLOUD else PLUME, sobre(shin, 0.16 * k, -0.06 - 0.2 * i, (0.56 - 0.07 * i) * k, -0.3 - 0.2 * i, 0.16, 0.2), 0.12, { eixo = GOLD })
				end
			end
			raio(leg, GLOW, { shin(0, 0, 0.14), shin(0.05, -0.2, 0.17), shin(-0.04, -0.24, 0.17), shin(0.05, -0.5, 0.17), shin(-0.04, -0.54, 0.17), shin(0, -0.82, 0.12) }, 0.042)
			-- joelho: cabeca de lanca em ouro com a gema
			for i = -1, 1, 2 do
				pena(leg, STEEL, reta(V(0.04 * i, 0.06, -0.66), V(0.44 * i, 0.4, -0.58), V(0.2 * i, 0, -1).Unit), 0.13, {})
			end
			leg:tubo(GOLD, { V(0, -0.14, -0.68), V(0, 0.1, -0.78), V(0, 0.34, -0.78), V(0, 0.66, -0.7) }, { 0.06, 0.17, 0.12, 0.004 }, { lados = 4, passo = 2 })
			T.gema(leg, GLOW, GOLD, V(0, 0.12, -0.86), 0.09, V(0, 0, -1))
			for i = 0, 2 do -- coxa: escamas
				pena(leg, if i == 1 then CLOUD else PLUME, reta(V((i - 1) * 0.3, 0.72, -0.53), V((i - 1) * 0.32, 0.3, -0.62), V(0, 0.1, -1)), 0.17, { eixo = false })
			end
			for k = 0, 1 do -- por fora e por tras, a placa da panturrilha: friso de ouro e, por fora, um raio aceso entre duas penas
				virado(leg, if k == 0 then -s * PI / 2 else PI, function()
					local calf = volta(0.57, 0.57, 0.28, function(_, v)
						return 0.07 * math.exp(-((v + 0.3) / 0.3) ^ 2)
					end)
					dupla(leg, STEEL, GOLD, T.inteiro({ { 0, 0.08 }, { 0.26, -0.02 }, { 0.42, 0.02 }, { 0.44, -0.3 }, { 0.3, -0.58 }, { 0, -0.74 } }), T.sobre(calf, 0.03), { grossa = 0.11, chanfro = 0.04, debrum = 0.028, passo = 0.2 })
					for i = -1, 1, 2 do
						pena(leg, if i == s then CLOUD else PLUME, sobre(calf, 0.1 * i, -0.02, 0.26 * i, -0.46, 0.13, 0.17), 0.12, { eixo = GOLD })
					end
					if k == 0 then
						raio(leg, GLOW, { calf(0, 0, 0.12), calf(0.05, -0.18, 0.16), calf(-0.05, -0.24, 0.16), calf(0.04, -0.46, 0.16), calf(0, -0.64, 0.1) }, 0.036)
					end
				end)
			end
			-- asas no calcanhar: cinco penas para tras e para fora
			for k = 0, 1 do
				for i = 0, 4 - 2 * k do
					local from = V(0.52 * s, -0.76 + 0.1 * i, 0.3 - 0.04 * i - 0.05 * k)
					local long = (if k == 0 then 0.98 else 0.56) * (1 - 0.1 * abs(i - 2))
					pena(leg, if (i + k) % 2 == 0 then PLUME else CLOUD, reta(from, from + V(0.34 * s, 0.34 + 0.16 * i, 0.9 - 0.16 * i).Unit * long, V(s, 0.1, -0.3).Unit, V(0.07 * s, 0, 0)), 0.14, { ponta = if k == 0 then GOLD else nil, eixo = if k == 1 then GOLD else false })
				end
			end
			-- pe de ave: tres garras na frente e uma atras
			for i = 0, 8 do -- escamas em volta do pe, menos na frente, onde ficam as garras
				local a = 0.95 + i / 8 * (TAU - 1.9)
				local top, low = aro(a, 0.58, 0.6, -0.68), aro(a, 0.64, if cos(a) > 0 then 1 else 0.7, -1.01)
				pena(leg, if i % 2 == 0 then STEEL else CLOUD, reta(top, low, V(sin(a), 0.25, -cos(a)).Unit), 0.2, { eixo = if i % 2 == 0 then GOLD else false, alto = 0.34 })
			end
			casco(leg, DARK, { { -1.02, 0.57, 0.82, 0, -0.22 }, { -0.96, 0.59, 0.84, 0, -0.22 }, { -0.84, 0.58, 0.7, 0, -0.1 }, { -0.72, 0.55, 0.57 } }, { passo = 3, quina = 5 })
			T.friso(leg, GOLD, -0.74, 0.57, 0.59, 0.04)
			for i = -1, 1 do
				leg:tubo(DARK, { V(0.2 * i, -0.66, -0.58), V(0.32 * i, -0.72, -0.82), V(0.38 * i, -0.86, -1) }, { 0.15, 0.15, 0.12 }, { lados = 8, passo = 3 })
				garra(leg, V(0.38 * i, -0.86, -1.02), V(0.41 * i, -0.86, -1.22), V(0.42 * i, -1.01, -1.4), 0.1)
			end
			garra(leg, V(0, -0.84, 0.54), V(0, -0.86, 0.74), V(0, -1.01, 0.9), 0.1)
		end
		return c
	end

	---------------------------------------------------------------- elmo: bico, olhos acesos, asas nas temporas, crista e coroa de raios

	local function elmo()
		rng = Random.new(7)
		local c = corpo("Head")
		local h = c.Head
		local rows = { { -0.8, 0.26, 0.5, 0.34 }, { -0.58, 0.5, 0.7, 0.56 }, { -0.15, 0.66, 0.75, 0.7 }, { 0.28, 0.7, 0.75, 0.76 }, { 0.6, 0.62, 0.64, 0.7 }, { 0.82, 0.4, 0.42, 0.48 }, { 0.9, 0.14, 0.16, 0.2 } }
		local at = T.concha(h, DARK, rows, 2.4, 0.1)
		for s = -1, 1, 2 do
			-- olhos: fendas inclinadas, com o canto de dentro mais claro
			h:placa(GLOW, 0.05, espelho({ { 0.15, -0.06 }, { 0.3, 0.02 }, { 0.6, 0.16 }, { 0.9, 0.36 }, { 0.86, 0.2 }, { 0.56, 0.01 }, { 0.28, -0.12 } }, s), { curva = T.sobre(at, 0.09), chanfro = 0.01, passo = 0.12 })
			h:placa(LIGHT, 0.06, espelho({ { 0.3, -0.02 }, { 0.56, 0.1 }, { 0.74, 0.22 }, { 0.54, 0.05 }, { 0.34, -0.06 } }, s), { curva = T.sobre(at, 0.1), chanfro = 0.01, passo = 0.12 })
			-- sobrancelha de aguia em duas laminas, que se abrem para tras, e as faces
			local function horn(u, v, k) -- acima da testa a lamina sai da cabeca e sobe para fora, como chifre
				local up = max(0, v - 0.36)
				local q = at(u, min(v, 0.36), k + up * 0.42)
				return V(q.X, v, q.Z + up * 0.3)
			end
			dupla(h, DARK, GOLD, espelho({ { 0.014, 0.52 }, { 0.2, 0.44 }, { 0.5, 0.6 }, { 0.72, 0.98 }, { 0.86, 0.66 }, { 0.6, 0.34 }, { 0.3, 0.2 }, { 0.014, 0.16 } }, s), T.sobre(horn, 0.03), { grossa = 0.11, chanfro = 0.04, debrum = 0.026, passo = 0.12 })
			dupla(h, STEEL, GOLD, espelho({ { 0.014, 0.28 }, { 0.26, 0.26 }, { 0.56, 0.44 }, { 0.84, 0.76 }, { 1.06, 1.22 }, { 1.14, 0.78 }, { 1.0, 0.48 }, { 0.62, 0.2 }, { 0.3, 0.03 }, { 0.014, -0.02 } }, s), T.sobre(horn, 0.1), { grossa = 0.16, chanfro = 0.055, debrum = 0.03, passo = 0.12 })
			-- o alto da cabeca: penas que correm da testa para tras, as da frente por cima
			for k = 4, 0, -1 do
				for i = 0, 2 do
					local side = (0.2 + 0.36 * i + (if k % 2 == 0 then 0 else 0.14)) * -s
					local from = -0.96 + 0.5 * k + 0.12 * i
					local function dome(t)
						local a = from + 0.78 * t
						local n = V(sin(side), cos(a) * cos(side), sin(a) * cos(side))
						return V(0, 0.2, 0) + n * V(0.7, 0.74, 0.76) + n * (0.05 + 0.1 * t), n
					end
					pena(h, if (i + k) % 2 == 0 then PLUME else CLOUD, dome, 0.16, { eixo = if (i + k) % 2 == 0 then GOLD else false, alto = 0.4 })
				end
			end
			dupla(h, STEEL, GOLD, espelho({ { 0.17, -0.16 }, { 0.32, -0.14 }, { 0.62, 0 }, { 0.96, 0.2 }, { 1.2, 0.2 }, { 1.16, -0.24 }, { 0.86, -0.52 }, { 0.5, -0.74 }, { 0.22, -0.78 } }, s), T.sobre(at, 0.03), { grossa = 0.14, chanfro = 0.05, debrum = 0.03, passo = 0.13 })
			for k = 0, 2 do -- respiros na face
				local u, v = 0.42 + 0.12 * k, -0.34 + 0.1 * k
				h:tubo(VOID, { at((u - 0.05) * s, v - 0.12, 0.17), at(u * s, v, 0.18), at((u + 0.03) * s, v + 0.1, 0.17) }, { 0.005, 0.026, 0.005 }, { lados = 5 })
			end
			-- penas da nuca
			for k = 3, 0, -1 do
				for i = 0, 2 do
					local u = (1.3 + 0.3 * i + (if k % 2 == 0 then 0 else 0.14)) * s
					local v = 0.6 - 0.28 * k
					pena(h, if (i + k) % 2 == 0 then PLUME else CLOUD, sobre(at, u, v, u + 0.06 * s, v - 0.46, 0.05, 0.16 + 0.03 * k), 0.19, { eixo = if k == 0 then GOLD else false })
				end
			end
			-- asas nas temporas: compridas atras, curtas na frente
			for k = 0, 1 do
				for i = 0, 5 - 2 * k do
					local from = at((1.02 + 0.03 * i) * s, 0.42 - 0.11 * i, 0.12 + 0.05 * k)
					local long = (if k == 0 then 1.5 else 0.82) * (1 - 0.125 * i)
					local dir = V(-0.5 * s, 1 - 0.23 * i, 0.6 + 0.1 * i).Unit -- nesta superficie, u positivo cai em -X
					pena(h, if (i + k) % 2 == 0 then PLUME else CLOUD, reta(from, from + dir * long, V(-s, 0.1, -0.55).Unit, V(-0.14 * s, -0.05, 0)), 0.165 - 0.02 * k, { fina = k == 0, ponta = GOLD, eixo = if k == 1 then GOLD else false })
				end
			end
			local hub = at(1.04 * s, 0.14, 0.16)
			T.gema(h, GLOW, GOLD, hub, 0.12, V(-s, 0, -0.3).Unit)
		end
		-- o bico: quilha de ouro que nasce na testa e vira gancho na frente da boca
		local function p(v, out)
			return at(0, v, out)
		end
		h:tubo(GOLD, { V(0, 0.12, -0.56), V(0, 0.14, -0.82), V(0, 0.06, -1.06), V(0, -0.1, -1.22), V(0, -0.36, -1.24) }, { 0.25, 0.22, 0.155, 0.085, 0.005 }, { lados = 10, passo = 3, tom = function(t)
			return 0.74 + 0.26 * sin(t * 9)
		end })
		h:prisma(GOLD, { p(0.66, 0.1), p(0.44, 0.24), p(0.24, 0.26), V(0, 0.24, -0.98) }, { 0.01, 0.075, 0.08, 0.02 }, 4) -- a quilha que sobe para a testa
		for s = -1, 1, 2 do
			h:bola(VOID, V(0.13 * s, 0.17, -0.9), 0.09, nil, 0.6) -- narina
			h:tubo(GOLD, { p(-0.12, 0.16), at(0.16 * s, -0.36, 0.14), at(0.28 * s, -0.62, 0.1), at(0.34 * s, -0.82, 0.02) }, { 0.06, 0.05, 0.04, 0.005 }, { lados = 5, passo = 3 })
		end
		-- crista: penas em pe, da testa a nuca
		for i = 0, 6 do
			local a = -0.55 + i * 0.36
			local from = V(0, 0.2 + 0.72 * cos(a), 0.74 * sin(a))
			local dir = V(0, cos(a + 0.55), sin(a + 0.55))
			pena(h, if i % 2 == 0 then PLUME else CLOUD, reta(from, from + dir * (0.56 + 0.3 * sin(i / 6 * PI)), V(1, 0, 0), V(0, 0.04, -0.05)), 0.17, { fina = true, ponta = GOLD, eixo = GOLD })
		end
		-- coroa de raios: arco de ouro atras da cabeca, com sete raios acesos
		local mid, R = V(0, 0.3, 0.86), 1.02
		local arc = {}
		for i = 0, 18 do
			local a = (i / 18 * 2 - 1) * 1.75
			arc[i + 1] = mid + V(sin(a) * R, cos(a) * R, 0.06 * cos(a))
		end
		h:tubo(GOLD, arc, 0.045, { lados = 6, passo = 1 })
		for i = -3, 3 do
			local a = i * 0.5
			local out, side = V(sin(a), cos(a), 0), V(cos(a), -sin(a), 0)
			local long = if i % 2 == 0 then 0.66 else 0.42
			local low = mid + out * (R + 0.03) + V(0, 0, 0.06)
			raio(h, GLOW, quebra(low, low + out * long, side, 0.055, 4), 0.055)
			h:bola(GOLD, low, 0.15, nil, 0.7)
		end
		for s = -1, 1, 2 do -- as hastes que prendem o arco ao elmo
			h:tubo(GOLD, { at(1.5 * s, 0.3, 0.02), V(-0.72 * s, 0.5, 0.78), mid + V(-sin(0.8) * R * s, cos(0.8) * R, 0.04) }, { 0.05, 0.035, 0.03 }, { lados = 6, passo = 3 })
		end
		return c
	end

	---------------------------------------------------------------- capa: penas em fileiras, da cor da nuvem, com a ponta dourada e raios entre elas

	local function manto()
		rng = Random.new(23)
		local c = corpo("Torso")
		local t = c.Torso
		for i = -2, 2 do
			local mid, seed = i * 0.46, i * 1.3 + 180
			local top, base, z = 1 - 0.05 * i * i, -2.3 + 0.14 * abs(i), if i % 2 == 0 then 0.68 else 0.78
			local hinge = C(mid, top, z)
			local function at(u, v, h)
				local side = 2 * u - 1
				return V(mid + side * 0.35 * (1 + 0.36 * v), top + (base - top) * v + 0.1 * side * side * v, z + (h or 0) + 0.5 * v ^ 1.4 + 0.28 * sin(min(1, v * 7) * PI / 2) + 0.05 * sin(u * TAU + seed) * v)
			end
			t:pano({ CLOTH, Fabric, "Pano", nil, hinge, seed }, 6, 10, function(u, v)
				return at(u, v * 0.95), 0.7 + 0.3 * cos(u * TAU + seed) ^ 2
			end, 0.03)
			for k = 6, 0, -1 do -- de baixo para cima: cada fileira cobre o pe da outra
				local v = 0.03 + 0.125 * k
				local long = 0.25 + 0.012 * k
				for q = 0, if k % 2 == 0 then 2 else 1 do
					local u = if k % 2 == 0 then 0.06 + 0.44 * q else 0.28 + 0.44 * q
					local a, b = at(u, v, 0.04), at(u + r(-0.05, 0.05), v + long, 0.15)
					local low = k >= 5
					local ink = { (if (k + q + i) % 3 == 0 then PLUME else CLOUD)[1], Fabric, "Pano", nil, hinge, seed }
					local trim = { GOLD[1], Fabric, "Pano", nil, hinge, seed }
					pena(t, ink, reta(a, b, V(0, 0.15, 1).Unit, V(0, 0, 0.04)), 0.2, { fina = k == 6, ponta = if low or k == 2 then trim else nil, eixo = if k % 2 == 0 then trim else false, fio = 0.016 })
				end
			end
			if i % 2 == 0 then -- o raio que desce pelo meio da tira
				local line, fat = {}, {}
				for q = 0, 9 do
					local v = 0.12 + 0.078 * q
					line[q + 1], fat[q + 1] = at(0.5 + (if q % 2 == 0 then 1 else -1) * r(0.05, 0.19), v + r(-0.02, 0.02), 0.25), 0.03 * (1 - q / 9) + 0.004
				end
				t:prisma({ GLOW[1], Neon, "Pano", nil, hinge, seed }, line, fat, 4)
			end
		end
		-- a murca de penas curtas nos ombros, em duas voltas
		for k = 1, 0, -1 do
			for i = 0, 12 - k do
				local a = ((i + 0.5 * k) / 12 * 2 - 1) * 1.75
				local out = V(sin(a), 0, cos(a))
				local from = V(sin(a) * (0.8 + 0.12 * k), 1.06 - 0.14 * k - 0.08 * abs(sin(a)), 0.1 + cos(a) * (0.66 + 0.16 * k))
				pena(t, if k == 0 then STEEL elseif i % 2 == 0 then PLUME else CLOUD, reta(from, from + out * 0.3 - UP * (0.5 + 0.1 * k), (out + UP * 0.5).Unit, (out + UP) * 0.06), 0.2, { ponta = if k == 1 then GOLD else nil, eixo = if k == 0 then GOLD else false })
			end
		end
		-- na frente, duas gemas presas por uma corrente de ouro
		local chain = {}
		for i = 0, 8 do
			local u = i / 8 * 2 - 1
			chain[i + 1] = V(0.8 * u, 0.96 - 0.16 * (1 - u * u), -0.8 - 0.1 * (1 - u * u))
		end
		for i = 1, 8 do
			local a, b = chain[i], chain[i + 1]
			t:argola(GOLD, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, 0, if i % 2 == 0 then PI / 2 else 0) * CFrame.Angles(0, PI / 2, 0), 0.105, 0.034, 10)
		end
		for s = -1, 1, 2 do
			T.gema(t, GLOW, GOLD, V(0.86 * s, 0.96, -0.74), 0.13, V(0.3 * s, 0.2, -1).Unit)
		end
		return c
	end

	return { { "tempestade", couraca }, { "elmotempestade", elmo }, { "mantotempestade", manto } }
end
