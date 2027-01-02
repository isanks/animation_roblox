-- Conjunto da Forja Viva: uma fornalha que anda. Crosta de ferro negro partida, com a lava acesa nas frestas; uma boca de forno no
-- peito, canos de fumaca no ombro esquerdo e lascas de vidro negro no direito. Filho de ModelosConjuntos (ferramentas em T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, max, min, abs = math.sin, math.cos, math.max, math.min, math.abs

return function(T)
	local volta, domo, dupla, espelho, inteiro, casco, friso, virado, pluma = T.volta, T.domo, T.dupla, T.espelho, T.inteiro, T.casco, T.friso, T.virado, T.pluma
	local under = { rgb(30, 24, 24), Fabric }
	local iron, iron2, coal = { rgb(54, 48, 52) }, { rgb(38, 34, 39) }, { rgb(23, 20, 24) }
	local rim, worn = { rgb(128, 66, 32) }, { rgb(82, 45, 28) } -- bronze queimado
	local glass = { rgb(34, 26, 34) }
	local glow, hot = { rgb(255, 84, 14), Neon, "Nucleo" }, { rgb(255, 176, 60), Neon, "Nucleo" }
	local leather, leather2, lining = rgb(74, 44, 32), rgb(50, 30, 25), rgb(140, 52, 24)

	---------------------------------------------------------------- crosta: a placa se parte em pedacos, e a luz vaza entre eles

	-- tira de `poly` o lado em que nx * x + ny * y > d
	local function clip(poly, nx, ny, d)
		local out = {}
		for i, a in poly do
			local b = poly[i % #poly + 1]
			local da, db = a[1] * nx + a[2] * ny - d, b[1] * nx + b[2] * ny - d
			if da <= 0 then
				table.insert(out, a)
			end
			if da * db < 0 then
				local t = da / (da - db)
				table.insert(out, { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t })
			end
		end
		return out
	end
	local function area(poly)
		local sum = 0
		for i, a in poly do
			local b = poly[i % #poly + 1]
			sum += a[1] * b[2] - b[1] * a[2]
		end
		return abs(sum) / 2
	end
	-- contorno sem reentrancias sobre uma superficie. o: tam (tamanho dos pedacos), fresta, grossa, base (altura), seed, solto (quanto as
	-- alturas variam), borda (friso de bronze em volta), frio = sem luz por baixo
	local function crosta(d, contour, surface, o)
		local size, gap, base = o.tam or 0.4, o.fresta or 0.05, o.base or 0.02
		local rng = Random.new(o.seed or 1)
		if o.borda ~= false then
			d:placa(rim, (o.grossa or 0.1) * 0.5, contour, { curva = T.sobre(surface, base - 0.01), encolhe = -0.045, chanfro = 0.02, passo = 0.26 })
		end
		d:placa(if o.frio then coal else glow, 0.03, contour, { curva = T.sobre(surface, base + (o.grossa or 0.1) * 0.5), encolhe = 0.02, chanfro = 0.01, passo = 0.24 })
		local x0, x1, y0, y1 = 9, -9, 9, -9
		for _, q in contour do
			x0, x1, y0, y1 = min(x0, q[1]), max(x1, q[1]), min(y0, q[2]), max(y1, q[2])
		end
		local nx, ny = max(1, math.round((x1 - x0) / size)), max(1, math.round((y1 - y0) / size))
		local seeds = {}
		for i = 0, nx - 1 do
			for j = 0, ny - 1 do
				table.insert(seeds, {
					x0 + (x1 - x0) * (i + 0.5 + (if j % 2 == 0 then 0.18 else -0.18) + rng:NextNumber(-0.26, 0.26)) / nx,
					y0 + (y1 - y0) * (j + 0.5 + rng:NextNumber(-0.3, 0.3)) / ny,
				})
			end
		end
		for i, p in seeds do
			local poly = contour
			for k, q in seeds do
				if k ~= i and #poly > 2 then
					local dx, dy = q[1] - p[1], q[2] - p[2]
					poly = clip(poly, dx, dy, (q[1] ^ 2 + q[2] ^ 2 - p[1] ^ 2 - p[2] ^ 2) / 2)
				end
			end
			if #poly > 2 and area(poly) > 0.016 then
				local ink = ({ iron, iron2, iron, coal })[rng:NextInteger(1, 4)]
				d:placa(ink, (o.grossa or 0.1) * 0.9, poly, { curva = T.sobre(surface, base + 0.03 + rng:NextNumber(0, o.solto or 0.035)), encolhe = gap / 2, chanfro = 0.032, passo = 0.3 })
			end
		end
	end
	-- disco: um toco de cilindro com a face da frente fechada, de `a` para `b`
	local function disco(d, ink, a, b, r, sides)
		d:prisma(ink, { a, b, b + (b - a).Unit * r * 0.12 }, { r, r * 0.94, 0.01 }, sides or 14)
	end
	local function rebite(d, at, size)
		d:bola(rim, at, V(size, size, size), nil, 0.7)
	end
	-- lasca de vidro vulcanico: cinco faces, torta, com a raiz acesa
	local function lasca(d, a, b, r, lit)
		local way, side = b - a, (b - a):Cross(V(0.3, 0.2, 1)).Unit
		d:prisma(glass, { a, a + way * 0.3 + side * r * 0.25, a + way * 0.72 - side * r * 0.1, b }, { r * 0.86, r, r * 0.52, 0.004 }, 5)
		if lit then
			d:prisma(glow, { a - way * 0.03, a + way * 0.09 }, { r * 1.16, r * 0.98 }, 5)
		end
	end
	-- elos de corrente ao longo de uma curva
	local function corrente(d, ink, points, size)
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local at = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, 0, if i % 2 == 0 then PI / 2 else 0) * CFrame.Angles(0, PI / 2, 0)
			d:argola(ink, at, size, size * 0.34, 10)
		end
	end
	-- cano de fumaca: corpo curvo, aneis de bronze e a boca acesa
	local function cano(d, points, r)
		d:tubo(iron2, points, { r * 0.9, r, r * 0.96, r * 1.12 }, { lados = 12, passo = 5 })
		local tip, before = points[#points], points[#points - 1]
		local way = (tip - before).Unit
		local mouth = CFrame.lookAlong(tip, way)
		d:argola(rim, mouth, r * 1.12, r * 0.24, 14)
		d:argola(worn, CFrame.lookAlong(points[2], (points[3] - points[1]).Unit), r * 1.02, r * 0.16, 14)
		d:argola(worn, CFrame.lookAlong(points[3], (points[4] - points[2]).Unit), r * 1, r * 0.16, 14)
		d:bola(glow, tip + way * 0.02, V(r, r, r) * 2.06, nil, 1)
		d:bola(hot, tip + way * r * 0.6, V(r, r, r) * 1.1, nil, 0.8)
	end

	local function forja()
		local c = T.corpo(table.unpack(T.FULL))
		T.forro(c, under, true)
		local t = c.Torso
		local chest = volta(1.04, 0.54, 0.34, function(u, v) -- peito de barril
			return 0.2 * math.exp(-((v - 0.42) / 0.5) ^ 2) + 0.07 * max(0, 1 - abs(u))
		end)
		casco(t, coal, { { -0.66, 1.05, 0.56 }, { -0.1, 1.06, 0.58 }, { 0.2, 1.09, 0.66 }, { 0.7, 1.08, 0.66 }, { 1, 0.96, 0.56 } }, { quina = 4 })
		for s = -1, 1, 2 do
			crosta(t, espelho({ { 0.3, 0.98 }, { 0.94, 1.02 }, { 1.34, 0.8 }, { 1.46, 0.4 }, { 1.3, 0.06 }, { 0.72, -0.06 }, { 0.3, 0 } }, s), chest, { tam = 0.36, seed = 11 + s, grossa = 0.13, base = 0.03, solto = 0.05 })
		end
		-- a boca do forno: aro de bronze, brasa funda, grade de ferro e rebites
		local door = chest(0, 0.5, 0.12)
		local at = C(door)
		t:prisma(coal, { door + V(0, 0, 0.1), door + V(0, 0, -0.05) }, { 0.5, 0.47 }, 18)
		disco(t, glow, door + V(0, 0, 0.02), door + V(0, 0, -0.03), 0.4, 20)
		disco(t, hot, door + V(0, -0.06, -0.03), door + V(0, -0.06, -0.07), 0.24, 14)
		t:argola(rim, at * C(0, 0, -0.06), 0.4, 0.07, 24)
		t:argola(worn, at * C(0, 0, 0), 0.49, 0.045, 24)
		for i = -2, 2 do
			local x = i * 0.13
			local y = math.sqrt(0.37 ^ 2 - x ^ 2)
			t:prisma(coal, { door + V(x, -y, -0.1), door + V(x, 0, -0.15), door + V(x, y, -0.1) }, { 0.032, 0.036, 0.032 }, 6)
		end
		for i = -1, 1, 2 do
			t:prisma(iron2, { door + V(-0.36, i * 0.13, -0.09), door + V(0.36, i * 0.13, -0.09) }, { 0.026, 0.026 }, 6)
		end
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * TAU
			rebite(t, door + V(sin(a) * 0.49, cos(a) * 0.49, -0.05), 0.1)
		end
		-- gola: um aro grosso com o fogo por dentro; atras, lascas de vidro em leque
		casco(t, iron, { { 0.84, 0.66, 0.54 }, { 0.98, 0.84, 0.68 }, { 1.16, 0.82, 0.68 }, { 1.26, 0.74, 0.6 }, { 1.22, 0.62, 0.5 } }, { quina = 2.6 })
		friso(t, rim, 1.24, 0.75, 0.61, 0.035)
		friso(t, glow, 1.05, 0.845, 0.69, 0.024)
		for i = -2, 2 do
			local a = i * 0.46
			local from = V(sin(a) * 0.74, 1.06, cos(a) * 0.6)
			lasca(t, from, from + V(sin(a) * 0.5, 0.86 - 0.14 * abs(i) + 0.1 * (i % 2), 0.3 * cos(a)), 0.17 - 0.015 * abs(i), true)
		end
		-- abdomen: aletas de ferro empilhadas, com o calor entre elas
		for i = 0, 2 do
			local y = -0.14 - i * 0.19
			casco(t, if i == 1 then iron2 else iron, { { y - 0.08, 1.05, 0.6 }, { y - 0.04, 1.12 - i * 0.01, 0.7 - i * 0.02 }, { y + 0.04, 1.12 - i * 0.01, 0.7 - i * 0.02 }, { y + 0.08, 1.05, 0.6 } }, { quina = 4.4 })
			friso(t, glow, y - 0.095, 1.06, 0.61, 0.022)
		end
		virado(t, PI, function()
			crosta(t, { { -1.3, 0.94 }, { 1.3, 0.94 }, { 1.44, 0.4 }, { 1.24, -0.02 }, { -1.24, -0.02 }, { -1.44, 0.4 } }, chest, { tam = 0.42, seed = 23, grossa = 0.11, solto = 0.05 })
		end)
		-- cinto de couro e fivela em forma de bigorna
		casco(t, { leather2, Fabric }, { { -0.94, 1.08, 0.62 }, { -0.9, 1.14, 0.7 }, { -0.7, 1.13, 0.69 }, { -0.66, 1.07, 0.61 } }, { passo = 1, quina = 5 })
		friso(t, worn, -0.68, 1.1, 0.66, 0.02)
		T.chapa(t, rim, coal, 0.14, { { -0.2, -0.2 }, { 0.2, -0.2 }, { 0.16, -0.11 }, { 0.08, -0.05 }, { 0.1, 0.04 }, { 0.3, 0.08 }, { 0.5, 0.2 }, { -0.26, 0.2 }, { -0.36, 0.12 }, { -0.26, 0.04 }, { -0.1, 0.02 }, { -0.08, -0.05 }, { -0.16, -0.11 } }, C(-0.04, -0.78, -0.76), { chanfro = 0.03, debrum = 0.035 })
		-- avental de ferreiro: couro grosso, a barra queimada ainda em brasa
		local function burnt(base, seed)
			return function(u)
				return base + 0.24 * abs(sin(u * 7 + seed)) ^ 1.4 + 0.12 * sin(u * 17 + seed * 2)
			end
		end
		for s = -1, 1, 2 do
			T.saia(t, leather2, s, 128, 184, -0.84, burnt(-2.5, 1 + s), 61 + s, { forro = lining, abre = 0.3, u = 12, v = 7, dobras = 2, barra = { rgb(255, 96, 24), Neon }, fio = 0.02 })
			T.saia(t, leather, s, 72, 142, -0.84, burnt(-2.25, 2.4 + s), 64 + s, { forro = lining, abre = 0.4, largo = 1.16, fundo = 0.7, u = 12, v = 7, dobras = 2, barra = { rgb(255, 96, 24), Neon }, fio = 0.02 })
			local hip = volta(1.13, 0.68, 0.34)
			local function flare(u, y, h) -- escarcela: crosta inclinada para fora
				return hip(u, y, h + 0.36 * (-0.72 - y))
			end
			crosta(t, espelho({ { 0.66, -0.74 }, { 1.86, -0.74 }, { 1.94, -1.16 }, { 1.6, -1.46 }, { 1.02, -1.5 }, { 0.66, -1.2 } }, s), flare, { tam = 0.36, seed = 31 + s, grossa = 0.11, base = 0.02, solto = 0.04 })
			for i = 0, 2 do
				rebite(t, flare((0.86 + 0.42 * i) * s, -0.8, 0.14), 0.1)
			end
		end
		local at2, hinge = T.saia(t, leather, 1, -23, 23, -0.82, function(u)
			return burnt(-2.35, 0.7)(u)
		end, 71, { abre = 0.14, fundo = 0.76, largo = 1.16, barra = { rgb(255, 96, 24), Neon }, fio = 0.022, dobra = 0.02, u = 12 })
		T.veios(t, glow, at2, hinge, 71, { { { 0.3, 0.99 }, { 0.36, 0.8 }, { 0.28, 0.66 }, { 0.34, 0.52 } }, { { 0.66, 0.97 }, { 0.6, 0.84 }, { 0.68, 0.7 }, { 0.62, 0.6 } }, { { 0.36, 0.8 }, { 0.48, 0.72 }, { 0.52, 0.6 } } }, 0.018)

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, coal, { { 0.06, 0.54, 0.54 }, { 0.5, 0.58, 0.58, 0.02 * s }, { 0.9, 0.56, 0.56, 0.02 * s }, { 1.04, 0.3, 0.3 } }, { quina = 3.2 })
			-- ombreira: cupula de crosta sobre um aro de bronze; embaixo, mais duas aletas
			local big = if s < 0 then 0.84 else 0.78
			local cup = domo(big, 0.5, 0.7, 0.66)
			local function dome(u, v, h)
				return cup(u, v, h) + V(0.1 * s, 0, 0)
			end
			casco(arm, coal, { { 0.34, big - 0.04, big - 0.04, 0.1 * s }, { 0.7, big - 0.04, big - 0.04, 0.1 * s }, { 1.02, big * 0.72, big * 0.72, 0.1 * s }, { 1.16, 0.1, 0.1, 0.1 * s } }, { quina = 3 })
			local round = PI * big - 0.02
			crosta(arm, { { -round, -0.16 }, { round, -0.16 }, { round, 1.16 }, { -round, 1.16 } }, dome, { tam = 0.46, seed = 41 + s, grossa = 0.14, base = 0, solto = 0.07, fresta = 0.06, borda = false })
			casco(arm, rim, { { 0.3, big, big, 0.1 * s }, { 0.35, big + 0.07, big + 0.07, 0.1 * s }, { 0.41, big + 0.07, big + 0.07, 0.1 * s }, { 0.46, big, big, 0.1 * s } }, { quina = 3, passo = 2 })
			for i = 0, 1 do
				local y, w = 0.2 - i * 0.2, 0.68 - i * 0.06
				casco(arm, if i == 0 then iron else iron2, { { y - 0.07, w - 0.06, w - 0.06, 0.05 * s }, { y - 0.03, w, w, 0.05 * s }, { y + 0.05, w - 0.02, w - 0.02, 0.05 * s }, { y + 0.08, w - 0.08, w - 0.08, 0.05 * s } }, { quina = 3 })
				casco(arm, glow, { { y - 0.11, w - 0.1, w - 0.1, 0.05 * s }, { y - 0.085, w - 0.06, w - 0.06, 0.05 * s }, { y - 0.06, w - 0.1, w - 0.1, 0.05 * s } }, { quina = 3, passo = 1 })
			end
			if s < 0 then -- os canos da fornalha
				cano(arm, { V(-0.34, 0.86, 0.3), V(-0.56, 1.3, 0.46), V(-0.66, 1.72, 0.42), V(-0.7, 2.1, 0.5) }, 0.2)
				cano(arm, { V(0.04, 0.96, 0.34), V(-0.02, 1.34, 0.56), V(-0.06, 1.66, 0.58), V(-0.08, 1.92, 0.68) }, 0.16)
				for i = 0, 4 do
					local a = -1.1 + i * 0.55
					rebite(arm, V(-0.1 - sin(a) * (big + 0.07), 0.38, -cos(a) * (big + 0.07)), 0.11)
				end
			else -- lascas de vidro negro que romperam a crosta
				for _, q in { { 0.36, 1, -0.2, 0.5, 0.94, -0.16, 0.22 }, { 0.62, 0.78, 0.14, 0.86, 0.66, 0.16, 0.2 }, { 0.16, 1.08, 0.26, 0.14, 0.8, 0.3, 0.18 }, { 0.72, 0.6, -0.34, 0.64, 0.3, -0.3, 0.14 }, { 0.5, 0.86, 0.5, 0.42, 0.46, 0.4, 0.13 } } do
					local from = V(q[1], q[2], q[3])
					lasca(arm, from, from + V(q[4], q[5], q[6]), q[7], true)
				end
			end
			-- antebraco: manopla larga de ferreiro, aberta no alto, com tres frestas de calor
			casco(arm, iron2, { { -0.92, 0.55, 0.55 }, { -0.8, 0.6, 0.6 }, { -0.4, 0.66, 0.66 }, { -0.2, 0.72, 0.72 }, { -0.12, 0.7, 0.7 }, { -0.12, 0.54, 0.54 } }, { quina = 3.4 })
			friso(arm, rim, -0.16, 0.7, 0.7, 0.045)
			friso(arm, rim, -0.86, 0.57, 0.57, 0.04)
			virado(arm, -s * PI / 2, function()
				local wrist = volta(0.62, 0.62, 0.28, function(_, v)
					return 0.1 * (v + 0.8)
				end)
				crosta(arm, { { -1.3, -0.24 }, { 1.3, -0.24 }, { 1.24, -0.6 }, { 0.9, -0.8 }, { -0.9, -0.8 }, { -1.24, -0.6 } }, wrist, { tam = 0.38, borda = false, seed = 51 + s, grossa = 0.12, base = 0, solto = 0.05 })
				lasca(arm, V(0, -0.3, -0.66), V(0, 0.3, -1.16), 0.15, true) -- ponta do cotovelo
			end)
			-- punho: bloco de ferro com nos de bronze
			casco(arm, iron, { { -1.1, 0.44, 0.46 }, { -1.05, 0.56, 0.58 }, { -0.94, 0.59, 0.6 }, { -0.88, 0.55, 0.55 } }, { passo = 2, quina = 4 })
			for i = -1, 1 do
				arm:prisma(rim, { V(0.54 * s, -0.98, i * 0.32), V(0.68 * s, -1, i * 0.33) }, { 0.13, 0.05 }, 4, 0.5)
			end

			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			casco(leg, coal, { { -0.9, 0.55, 0.57 }, { -0.5, 0.6, 0.62 }, { -0.1, 0.56, 0.57 }, { 0, 0.52, 0.52 } })
			for i = 0, 1 do
				local y = 0.56 - i * 0.2
				casco(leg, if i == 0 then iron else iron2, { { y - 0.08, 0.52, 0.54 }, { y - 0.03, 0.57, 0.59 }, { y + 0.05, 0.56, 0.58 }, { y + 0.08, 0.52, 0.54 } }, { quina = 3.6 })
			end
			friso(leg, glow, 0.46, 0.53, 0.55, 0.02)
			local shin = volta(0.58, 0.6, 0.28, function(u, v)
				return 0.06 * max(0, 1 - abs(u) * 2) + 0.05 * math.exp(-((v + 0.3) / 0.3) ^ 2)
			end)
			crosta(leg, { { -0.56, -0.08 }, { 0.56, -0.08 }, { 0.7, -0.3 }, { 0.6, -0.72 }, { -0.6, -0.72 }, { -0.7, -0.3 } }, shin, { tam = 0.32, seed = 61 + s, grossa = 0.12, base = 0, solto = 0.05 })
			-- joelho: um disco de brasa com aro e uma ponta
			leg:prisma(coal, { V(0, 0.12, -0.56), V(0, 0.12, -0.74) }, { 0.32, 0.27 }, 12)
			leg:argola(rim, C(0, 0.12, -0.74), 0.235, 0.05, 16)
			disco(leg, glow, V(0, 0.12, -0.7), V(0, 0.12, -0.745), 0.2)
			lasca(leg, V(0, 0.28, -0.7), V(0, 0.68, -0.96), 0.13, false)
			-- bota pesada, bico de ferro
			casco(leg, coal, { { -1.02, 0.58, 0.84, 0, -0.22 }, { -0.96, 0.6, 0.86, 0, -0.22 }, { -0.84, 0.59, 0.72, 0, -0.1 }, { -0.72, 0.55, 0.57 } }, { passo = 3, quina = 6 })
			for i = 0, 2 do -- tres chapas em degrau ate o bico
				local z, y = -0.6 - 0.15 * i, -0.66 - 0.1 * i
				leg:placa(if i % 2 == 0 then iron else iron2, 1.1 - 0.06 * i, { { -z - 0.2, y - 0.12 }, { -z - 0.2, y }, { -z + 0.1, y - 0.07 }, { -z + 0.14, -1.01 }, { -z - 0.1, -1.01 } }, { chanfro = 0.05 })
			end
			friso(leg, rim, -0.74, 0.58, 0.6, 0.035)
			leg:tubo(glow, { V(-0.5, -0.86, -0.52), V(-0.36, -0.68, -0.6), V(0.36, -0.68, -0.6), V(0.5, -0.86, -0.52) }, { 0.004, 0.03, 0.03, 0.004 }, { lados = 6, passo = 5 })
		end
		return c
	end

	-- Elmo: uma fornalha de ferro. Fenda acesa nos olhos, grade na boca, coroa de vidro negro e o fogo saindo por cima
	local function elmo()
		local c = T.corpo("Head")
		local h = c.Head
		local rows = { { -0.76, 0.3, 0.5, 0.36 }, { -0.56, 0.54, 0.72, 0.56 }, { -0.1, 0.68, 0.77, 0.7 }, { 0.3, 0.7, 0.76, 0.74 }, { 0.58, 0.62, 0.66, 0.68 }, { 0.76, 0.46, 0.48, 0.5 }, { 0.84, 0.28, 0.3, 0.3 } }
		local at = T.concha(h, coal, rows, 2.8, 0.04)
		for s = -1, 1, 2 do
			-- a testa pesada, as bochechas e a nuca
			dupla(h, iron, rim, espelho({ { 0.012, 0.14 }, { 0.5, 0.24 }, { 0.98, 0.34 }, { 1, 0.56 }, { 0.6, 0.66, true }, { 0.012, 0.68 } }, s), T.sobre(at, 0.04), { grossa = 0.15, chanfro = 0.05, debrum = 0.03, passo = 0.14 })
			dupla(h, iron2, rim, espelho({ { 0.34, -0.06 }, { 0.72, 0.04 }, { 1.02, 0.12 }, { 1.02, -0.3 }, { 0.8, -0.6 }, { 0.44, -0.7 }, { 0.36, -0.4 } }, s), T.sobre(at, 0.02), { grossa = 0.12, chanfro = 0.04, debrum = 0.022, passo = 0.14 })
			crosta(h, espelho({ { 1.1, 0.5 }, { 2.05, 0.5 }, { 2.05, -0.5 }, { 1.3, -0.5 }, { 1.1, -0.2 } }, s), at, { tam = 0.36, seed = 81 + s, grossa = 0.1, solto = 0.04 })
			-- olhos: fenda de brasa inclinada, mais clara perto do nariz
			h:placa(glow, 0.05, espelho({ { 0.05, -0.02 }, { 0.5, 0.1 }, { 0.92, 0.27 }, { 0.5, 0.2 }, { 0.05, 0.11 } }, s), { curva = at, chanfro = 0.01, passo = 0.12 })
			h:placa(hot, 0.06, espelho({ { 0.1, 0.02 }, { 0.42, 0.11 }, { 0.58, 0.17 }, { 0.1, 0.085 } }, s), { curva = at, chanfro = 0.01, passo = 0.12 })
			-- parafuso da viseira, com respiro aceso
			local hub = at(1.04 * s, 0.12, 0.1)
			local out = V(hub.X, 0, hub.Z * 0.2).Unit
			disco(h, rim, hub - out * 0.06, hub + out * 0.08, 0.2, 8)
			disco(h, glow, hub + out * 0.08, hub + out * 0.11, 0.1, 8)
			-- a coroa: lascas que crescem para tras
			for i, q in { { 0.3, 0.64, 0.56, 0.16 }, { 0.72, 0.6, 0.78, 0.17 }, { 1.12, 0.52, 1.02, 0.19 }, { 1.56, 0.44, 0.74, 0.15 } } do
				local from = at(q[1] * s, q[2], -0.02)
				local lean = V(from.X, 0, from.Z).Unit
				lasca(h, from, from + lean * (0.3 + 0.1 * i) + V(0, q[3], 0.1 * i), q[4], true)
			end
		end
		-- a grade da boca: brasa atras de cinco barras
		h:placa(glow, 0.03, { { -0.34, -0.14 }, { 0.34, -0.14 }, { 0.3, -0.56 }, { 0.16, -0.66 }, { -0.16, -0.66 }, { -0.3, -0.56 } }, { curva = at, chanfro = 0.01, passo = 0.14 })
		for i = -2, 2 do
			local u = i * 0.125
			h:prisma(iron, { at(u, -0.08, 0.05), at(u * 0.98, -0.36, 0.09), at(u * 0.8, -0.68, 0.06) }, { 0.045, 0.05, 0.04 }, 5)
		end
		-- queixo em bigorna e a quilha do nariz
		casco(h, iron, { { -0.84, 0.28, 0.2, 0, -0.44 }, { -0.78, 0.42, 0.34, 0, -0.44 }, { -0.66, 0.46, 0.38, 0, -0.44 }, { -0.62, 0.4, 0.32, 0, -0.44 } }, { quina = 3, passo = 2 })
		h:prisma(rim, { at(0, 0.7, 0.16), at(0, 0.3, 0.22), at(0, -0.12, 0.16) }, { 0.06, 0.085, 0.05 }, 4, 0.5)
		-- o fogo no alto: aro de bronze, brasa e linguas
		casco(h, rim, { { 0.72, 0.42, 0.44 }, { 0.8, 0.48, 0.5 }, { 0.9, 0.44, 0.46 }, { 0.9, 0.3, 0.32 } }, { quina = 2.4, passo = 2 })
		h:bola(glow, V(0, 0.82, 0), V(0.66, 0.22, 0.68), nil, 1)
		for i, q in { { 0, 0, 0.62, 0.3, 0.05 }, { -0.17, 0.08, 0.46, 0.22, -0.06 }, { 0.16, 0.12, 0.5, 0.22, 0.06 }, { 0.05, -0.18, 0.38, 0.2, -0.05 }, { -0.06, 0.24, 0.42, 0.2, 0.05 } } do
			h:chama(if i == 1 then hot else glow, C(q[1], 0.84, q[2]) * CFrame.Angles(0.3, i * 1.3, 0), q[3], q[4], q[5])
		end
		return c
	end

	-- Capa: couro queimado em tiras largas, a barra ainda em brasa, presa por uma corrente
	local function manto()
		local c = T.corpo("Torso")
		local t = c.Torso
		local function tira(color, x0, x1, top, base, z, seed, o)
			local mid = (x0 + x1) / 2
			local hinge = C(mid, top, z)
			local function at(u, v)
				local x = x0 + (x1 - x0) * u
				local rag = 0.34 * abs(sin(u * 6.3 + seed)) ^ 1.5 + 0.14 * sin(u * 16 + seed * 3)
				local fold = sin(u * PI * 2 + seed) * 0.07 * (0.3 + v)
				return V(mid + (x - mid) * (1 + o.abre * v), top + (base + rag - top) * v, z + o.sai * v ^ 1.4 + fold + o.lombo * sin(min(1, v * 7) * PI / 2))
			end
			t:pano({ color, Fabric, "Pano", nil, hinge, seed }, o.u, o.v, function(u, v)
				return at(u, v), (0.68 + 0.32 * cos(u * PI * 2 + seed) ^ 2) * (1 - 0.55 * v ^ 3)
			end, 0.05)
			local hem, cracks = {}, {}
			for i = 0, 14 do
				hem[i + 1] = at(i / 14, 1)
			end
			t:prisma({ rgb(255, 92, 20), Neon, "Pano", nil, hinge, seed }, hem, table.create(#hem, 0.026), 4)
			for i = 0, 4 do -- uma rachadura acesa sobe do fogo
				local v = 1 - i * 0.07
				cracks[i + 1] = at(0.5 + 0.1 * sin(i * 2.3 + seed), v) + V(0, 0, 0.03)
			end
			t:prisma({ rgb(255, 92, 20), Neon, "Pano", nil, hinge, seed }, cracks, { 0.03, 0.026, 0.022, 0.014, 0.003 }, 4)
		end
		for i = -2, 2 do
			local mid, half = i * 0.46, 0.34
			tira(if i % 2 == 0 then leather2 else rgb(40, 26, 24), mid - half, mid + half, 1 - 0.05 * i * i, -2.9 + 0.12 * abs(i), if i % 2 == 0 then 0.64 else 0.7, i * 1.3 + 90, { abre = 0.26, sai = 0.46, lombo = 0.28, u = 12, v = 10 })
		end
		for i = -1, 1, 2 do
			local mid = i * 0.5
			tira(leather, mid - 0.6, mid + 0.6, 1.02, -0.7 - 0.1 * i, 0.74, i * 2.1 + 97, { abre = 0.2, sai = 0.34, lombo = 0.3, u = 12, v = 7 })
		end
		-- rolo de couro nos ombros, fechos redondos e a corrente na frente
		t:tubo({ leather, Fabric }, { V(-1, 0.96, -0.42), V(-1.12, 1.06, 0.14), V(-0.58, 1.12, 0.7), V(0, 1.08, 0.84), V(0.58, 1.12, 0.7), V(1.12, 1.06, 0.14), V(1, 0.96, -0.42) }, { 0.08, 0.15, 0.18, 0.2, 0.18, 0.15, 0.08 }, { lados = 9, passo = 4, tom = function(f)
			return 0.66 + 0.34 * sin(f * 26) ^ 2
		end })
		local line = {}
		for i = 0, 12 do
			local u = i / 12 * 2 - 1
			line[i + 1] = V(0.86 * u, 0.9 - 0.22 * (1 - u * u), -0.78 - 0.22 * (1 - u * u))
		end
		corrente(t, worn, line, 0.075)
		for s = -1, 1, 2 do
			disco(t, rim, V(0.9 * s, 0.92, -0.66), V(0.9 * s, 0.92, -0.82), 0.2, 8)
			disco(t, glow, V(0.9 * s, 0.92, -0.82), V(0.9 * s, 0.92, -0.85), 0.1, 8)
		end
		return c
	end

	return { { "forja", forja }, { "elmoforja", elmo }, { "mantoforja", manto } }
end
