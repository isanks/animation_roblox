-- Conjunto da Mare Funda: um guardiao do fundo do mar. Escamas redondas que vao do azul petroleo ao verde-agua, bronze comido pelo sal,
-- um caramujo no ombro esquerdo, conchas e coral no direito, barbatanas, e uma isca acesa no elmo, como a dos peixes do escuro.
-- As cores sao pintadas na malha (funcao `pinta`). Filho de ModelosConjuntos (ferramentas em T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, max, min, abs, clamp, noise = math.sin, math.cos, math.max, math.min, math.abs, math.clamp, math.noise

return function(T)
	local volta, domo, dupla, espelho, inteiro, casco, friso, virado = T.volta, T.domo, T.dupla, T.espelho, T.inteiro, T.casco, T.friso, T.virado
	local DEEP, STEEL, VOID = { rgb(9, 32, 46) }, { rgb(18, 66, 84) }, { rgb(4, 14, 22) }
	local SCALE, BRONZE, PEARL = { rgb(28, 128, 140) }, { rgb(170, 122, 58) }, { rgb(196, 178, 178) }
	local SHELL, CORAL, BONE = { rgb(222, 200, 168) }, { rgb(214, 74, 66) }, { rgb(214, 208, 176) }
	local FIN = { rgb(36, 168, 170), nil, nil, 0.12 }
	local GLOW, LIGHT = { rgb(48, 226, 214), Neon, "Nucleo" }, { rgb(196, 255, 246), Neon, "Nucleo" }
	local SILK, SILK2 = rgb(8, 44, 68), rgb(12, 66, 86)
	local HEM = { rgb(96, 244, 226), Neon }

	local function dark(c, k)
		return Color3.new(c.R * k, c.G * k, c.B * k)
	end
	local function pinta(at, tone, ink)
		if ink == SCALE[1] then -- a raiz e petroleo, a ponta e verde-agua
			local k = clamp(0.5 + 0.9 * noise(at.X * 1.5, at.Y * 1.5, at.Z * 1.5 + 3), 0, 1)
			local body = rgb(8, 62, 92):Lerp(rgb(20, 116, 116), k)
			return dark(body:Lerp(rgb(104, 214, 184), clamp((tone - 0.72) / 0.28, 0, 1) ^ 2 * 0.75), 0.18 + 0.82 * tone)
		elseif ink == BRONZE[1] then -- azinhavre nas dobras e em manchas
			local sea = clamp(0.2 + 1.3 * noise(at.X * 2.4, at.Y * 2.4, at.Z * 2.4) + (0.8 - tone) * 0.9, 0, 1)
			return dark(ink:Lerp(rgb(58, 150, 132), sea * 0.8), 0.3 + 0.7 * tone)
		elseif ink == PEARL[1] then -- madreperola: creme que vira agua e lilas
			local w = noise(at.X * 1.4, at.Y * 1.4, at.Z * 1.4 + 7)
			return dark(ink:Lerp(rgb(150, 216, 214), clamp(w * 2, 0, 0.8)):Lerp(rgb(214, 158, 196), clamp(-w * 2, 0, 0.7)), 0.3 + 0.7 * tone)
		elseif ink == SHELL[1] then -- o tom e a listra
			return rgb(70, 34, 40):Lerp(rgb(166, 84, 56), clamp(tone * 2, 0, 1)):Lerp(ink, clamp(tone * 2 - 1, 0, 1))
		elseif ink == CORAL[1] then
			return dark(ink:Lerp(rgb(255, 196, 168), clamp((tone - 0.8) * 4, 0, 1)), 0.35 + 0.65 * tone)
		elseif ink == FIN[1] then
			return rgb(6, 34, 62):Lerp(rgb(14, 112, 134), clamp(tone * 1.5, 0, 1)):Lerp(rgb(104, 232, 206), clamp(tone * 3.4 - 2.4, 0, 1))
		elseif ink == SILK or ink == SILK2 then -- a seda clareia para a barra
			return dark(ink:Lerp(rgb(48, 196, 190), clamp((-0.5 - at.Y) / 2, 0, 1) ^ 1.6), 0.25 + 0.75 * tone)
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

	---------------------------------------------------------------- escamas, conchas, caramujo, coral, barbatana

	local STEPS = { 0, 0.42, 0.74, 0.92, 1 }
	local function escama(d, surface, u, v, w, long, base, lift)
		d:grade(SCALE, 4, 4, false, function(i, j)
			local x, y = i / 2 - 1, STEPS[j + 1]
			local half = if y <= 0.42 then 1 else math.sqrt(max(0, 1 - ((y - 0.42) / 0.58) ^ 2))
			return surface(u + x * w * half, v - long * y, base + lift * y + 0.035 * (1 - x * x) * (0.4 + 0.6 * y)), (0.4 + 0.6 * y ^ 1.4) * (1 - 0.2 * abs(x))
		end, true)
	end
	-- fileiras desencontradas de u0 a u1, descendo de v0 a v1. o: w (meia largura), passo, base, ergue, pula = fn(u, v)
	local function escamas(d, surface, u0, u1, v0, v1, o)
		local w, step, row = o.w or 0.17, o.passo or 0.19, 0
		local v = v0
		while v > v1 + 1e-3 do
			local u = u0 + (if row % 2 == 0 then 0 else w)
			while u <= u1 + 1e-3 do
				if not (o.pula and o.pula(u, v)) then
					escama(d, surface, u, v, w * 1.08, step * 1.75, o.base or 0.02, o.ergue or 0.075)
				end
				u += 2 * w
			end
			v -= step
			row += 1
		end
	end
	-- concha de vieira: um leque de gomos que nasce em (u0, v0) e veste a superficie. o: gira (0 = abre para baixo), abre (meio angulo),
	-- gomos, bojo, base, largo (estica em u), aro
	local function leque(d, ink, surface, u0, v0, r, o)
		o = o or {}
		local ribs, open, turn = o.gomos or 9, o.abre or 1.2, o.gira or 0
		local function at(u, k)
			local a, rib = turn + (u * 2 - 1) * open, cos(u * ribs * TAU)
			local long = r * (0.95 + 0.05 * rib) * (1 - 0.12 * (2 * u - 1) ^ 2) * k
			return surface(u0 + sin(a) * long * (o.largo or 1), v0 - cos(a) * long, (o.base or 0.03) + (o.bojo or 0.14) * sin(k * PI * 0.8) + 0.028 * rib * k), (0.55 + 0.45 * (0.5 + 0.5 * rib)) * (0.55 + 0.45 * k)
		end
		d:pano(ink, ribs * 2, 5, at, 0.05)
		if o.aro then
			local edge = {}
			for i = 0, ribs * 2 do
				edge[i + 1] = (at(i / ribs / 2, 1))
			end
			d:prisma(o.aro, edge, 0.034, 4, 0.5)
		end
	end
	-- caramujo: espiral que cresce e se abraca; o eixo e o +Z de `at`, a boca fica embaixo e olha para -X. Devolve a boca
	local function caramujo(d, at, size, turns)
		local m = math.floor(turns * 40)
		local function spine(t)
			local a = -PI / 2 + (1 - t) * turns * TAU
			local grow = size * math.exp((t - 1) * turns * 1.02)
			return a, grow, at * V(cos(a) * grow * 0.62, sin(a) * grow * 0.62, 0)
		end
		d:grade(SHELL, 12, m, true, function(i, j)
			local a, grow, c = spine(j / m)
			local b = i / 12 * TAU
			local out = at:VectorToWorldSpace(V(cos(a) * cos(b), sin(a) * cos(b), sin(b) * 0.86))
			local stripe = clamp(1.6 * sin(a * 8 + 0.9 * cos(b)) - 0.1, 0, 1) * clamp(0.35 + 1.1 * cos(b), 0, 1)
			return c + out * grow * (0.4 + 0.012 * sin(a * 24)), 1 - 0.8 * stripe
		end)
		local _, grow, mouth = spine(1)
		local way = at:VectorToWorldSpace(V(-1, 0, 0))
		d:argola(BRONZE, CFrame.lookAlong(mouth + way * 0.01, way), grow * 0.41, grow * 0.07, 18)
		d:bola(VOID, CFrame.lookAlong(mouth, way), V(0.78, 0.78, 0.2) * grow, nil, 1)
		d:bola(GLOW, CFrame.lookAlong(mouth + way * 0.05 * grow, way), V(0.58, 0.58, 0.2) * grow, nil, 1)
		for i = 0, 4 do -- espinhos na crista da ultima volta
			local a, g, c = spine(0.96 - i * 0.075)
			local out = at:VectorToWorldSpace(V(cos(a), sin(a), 0))
			d:prisma(BONE, { c + out * g * 0.34, c + out * g * 0.56, c + out * g * 0.86 - way * 0.1 * g }, { 0.12 * g, 0.085 * g, 0.004 }, 6)
		end
		return mouth, way
	end
	local function coral(d, from, way, long, fat, depth, rng)
		local bend = (way + V(rng:NextNumber(-0.3, 0.3), 0.12, rng:NextNumber(-0.3, 0.3))).Unit
		local mid = from + way * long * 0.5
		local tip = mid + bend * long * 0.5
		d:prisma(CORAL, { from, mid, tip }, { fat, fat * 0.86, fat * 0.74 }, 6)
		if depth == 0 then
			d:bola(CORAL, tip, fat * 2, nil, 0.7)
			return
		end
		d:bola(CORAL, tip, fat * 1.7, nil, 0.6)
		local side = bend:Cross(V(rng:NextNumber(-1, 1), 0.2, rng:NextNumber(-1, 1))).Unit
		for k = -1, 1, 2 do
			coral(d, tip, (bend + side * k * rng:NextNumber(0.55, 0.95)).Unit, long * rng:NextNumber(0.66, 0.84), fat * 0.76, depth - 1, rng)
		end
	end
	-- barbatana: raios de bronze e a pele esticada entre eles, mais curta no meio de cada vao
	local function barbatana(d, roots, tips, thick)
		local n = #roots
		d:pano(FIN, (n - 1) * 3, 3, function(u, v)
			local f = u * (n - 1)
			local i = min(n - 1, math.floor(f) + 1)
			local t = f - i + 1
			local a, b = roots[i]:Lerp(roots[i + 1], t), tips[i]:Lerp(tips[i + 1], t)
			return a:Lerp(b, v * (1 - 0.26 * sin(t * PI) * v)), 0.12 + 0.88 * v
		end, 0.02)
		for i = 1, n do
			local a, b = roots[i], tips[i]
			d:prisma(BRONZE, { a, a:Lerp(b, 0.55), b + (b - a).Unit * 0.08 }, { thick, thick * 0.66, 0.004 }, 5)
		end
	end
	local function perola(d, at, size)
		d:bola(PEARL, at, size, nil, 0.9)
	end

	---------------------------------------------------------------- couraca

	local function mare()
		local c = corpo(table.unpack(T.FULL))
		T.forro(c, { rgb(9, 28, 42), Fabric }, true)
		local t = c.Torso
		local chest = volta(1.04, 0.54, 0.34, function(u, v)
			return 0.17 * math.exp(-((v - 0.46) / 0.42) ^ 2) * (1 - 0.3 * math.exp(-(u * 5) ^ 2)) + 0.03
		end)
		local function over(h0)
			return function(u, v, h)
				return chest(u, v, h + h0)
			end
		end
		casco(t, DEEP, { { -0.7, 1.05, 0.56 }, { -0.1, 1.06, 0.58 }, { 0.3, 1.09, 0.64 }, { 0.7, 1.08, 0.64 }, { 1, 0.96, 0.56 } }, { quina = 4 })
		escamas(t, chest, -1.36, 1.36, 0.94, -0.62, { w = 0.17, passo = 0.19, pula = function(u, v)
			return abs(u) < 0.3 and v > 0.3 and v < 0.9
		end })
		virado(t, PI, function()
			escamas(t, chest, -1.36, 1.36, 0.94, -0.62, { w = 0.17, passo = 0.19 })
			for i = 0, 5 do -- a espinha
				local v = 0.84 - i * 0.26
				t:prisma(BRONZE, { chest(0, v + 0.16, 0.06), chest(0, v, 0.17), chest(0, v - 0.16, 0.08) }, { 0.05, 0.11, 0.03 }, 4)
			end
		end)
		-- duas faixas de bronze cruzam o peito, presas por uma concha aberta com a perola acesa
		for s = -1, 1, 2 do
			dupla(t, BRONZE, DEEP, espelho({ { 0.16, 0.5 }, { 0.74, 1.02 }, { 1.02, 0.96 }, { 0.3, 0.28 } }, s), over(0.13), { grossa = 0.1, chanfro = 0.04, debrum = 0.03 })
			dupla(t, BRONZE, DEEP, espelho({ { 0.16, 0.42 }, { 0.3, 0.52 }, { 1.44, -0.2 }, { 1.44, -0.44 }, { 1.2, -0.38 } }, s), over(0.12), { grossa = 0.1, chanfro = 0.04, debrum = 0.03 })
			for i = 1, 4 do
				perola(t, chest((0.3 + 0.235 * i) * s, 0.4 - 0.152 * i, 0.25), 0.11)
			end
			for i = 1, 2 do
				perola(t, chest((0.3 + 0.2 * i) * s, 0.46 + 0.17 * i, 0.26), 0.1)
			end
		end
		local heart = chest(0, 0.4, 0.2)
		local function flat(u, v, h)
			return heart + V(-u, v, -h)
		end
		leque(t, PEARL, flat, 0, -0.12, 0.36, { abre = 1.15, gomos = 7, bojo = 0.1, aro = BRONZE })
		leque(t, PEARL, flat, 0, -0.14, 0.6, { gira = PI, abre = 1.3, gomos = 9, bojo = 0.14, aro = BRONZE })
		t:bola(GLOW, heart + V(0, -0.02, -0.16), V(0.3, 0.3, 0.3), nil, 1.3)
		t:bola(LIGHT, heart + V(-0.03, 0.03, -0.24), V(0.17, 0.17, 0.17), nil, 1)
		t:bola({ GLOW[1], Neon, "Halo", 0.84 }, heart + V(0, 0, -0.16), V(0.56, 0.56, 0.4), nil, 1)
		t:argola(BRONZE, C(heart + V(0, -0.02, -0.13)), 0.17, 0.035, 18)
		-- gola: a borda de uma concha grande, mais baixa na frente
		t:pano(PEARL, 56, 4, function(u, v)
			local a = u * TAU
			local back = 0.5 + 0.5 * cos(a)
			local rib = cos(a * 14)
			local high = (0.3 + 0.3 * back) * (1 + 0.08 * rib)
			local grow = 0.1 + 0.3 * v ^ 1.5 + 0.02 * rib * v
			return V(sin(a) * (0.6 + grow), 0.86 + high * v, cos(a) * (0.48 + grow)), (0.55 + 0.45 * (0.5 + 0.5 * rib)) * (0.5 + 0.5 * v)
		end, 0.05)
		casco(t, BRONZE, { { 0.8, 0.68, 0.56 }, { 0.86, 0.79, 0.66 }, { 0.96, 0.79, 0.66 }, { 1.02, 0.7, 0.57 } }, { quina = 2.5, passo = 2 })
		-- cinto de bronze com uma ancora
		casco(t, DEEP, { { -0.96, 1.08, 0.62 }, { -0.92, 1.14, 0.7 }, { -0.7, 1.13, 0.69 }, { -0.66, 1.07, 0.61 } }, { passo = 1, quina = 5 })
		friso(t, BRONZE, -0.68, 1.11, 0.67, 0.035)
		friso(t, BRONZE, -0.94, 1.11, 0.67, 0.035)
		T.chapa(t, BRONZE, DEEP, 0.12, inteiro({ { 0, 0.26 }, { 0.045, 0.22 }, { 0.045, 0.15 }, { 0.2, 0.15 }, { 0.2, 0.08 }, { 0.045, 0.08 }, { 0.045, -0.15 }, { 0.16, -0.08 }, { 0.22, 0.02 }, { 0.34, 0.06 }, { 0.31, -0.08 }, { 0.22, -0.21 }, { 0.1, -0.29 }, { 0, -0.32 } }), C(0, -0.84, -0.78), { chanfro = 0.03, debrum = 0.035 })
		t:argola(BRONZE, C(0, -0.52, -0.78), 0.075, 0.026, 14)
		-- panos de agua: a barra faz onda e brilha
		local function wavy(base, seed)
			return function(u)
				return base + 0.13 * sin(u * 8 + seed) + 0.07 * sin(u * 19 + seed * 2)
			end
		end
		for s = -1, 1, 2 do
			T.saia(t, SILK, s, 126, 184, -0.86, wavy(-2.5, 1 + s), 91 + s, { forro = rgb(18, 88, 104), abre = 0.3, u = 12, v = 8, dobras = 2, barra = HEM, fio = 0.016 })
			T.saia(t, SILK2, s, 74, 140, -0.86, wavy(-2.2, 2.4 + s), 94 + s, { forro = SILK, abre = 0.42, largo = 1.16, fundo = 0.7, u = 12, v = 8, dobras = 2, barra = HEM, fio = 0.016 })
			-- escarcela: um escudo de escamas grandes
			local hip = volta(1.13, 0.68, 0.34)
			local function flare(u, y, h)
				return hip(u, y, h + 0.36 * (-0.72 - y))
			end
			dupla(t, DEEP, BRONZE, espelho({ { 0.56, -0.72 }, { 1.96, -0.72 }, { 1.98, -1.2 }, { 1.66, -1.5 }, { 1.2, -1.66 }, { 0.74, -1.4 }, { 0.54, -1.1 } }, s), flare, { grossa = 0.08 })
			local a, b = if s > 0 then 0.72 else -1.84, if s > 0 then 1.84 else -0.72
			escamas(t, flare, a, b, -0.72, -1.3, { w = 0.19, passo = 0.2, base = 0.05, ergue = 0.1, pula = function(u, v)
				local x = abs(u) - 1.26
				return v < -1.05 and abs(x) > 0.5 - 0.5 * (-1.05 - v)
			end })
		end
		T.saia(t, SILK2, 1, -22, 22, -0.84, wavy(-2.3, 0.7), 101, { abre = 0.14, fundo = 0.76, largo = 1.16, barra = HEM, fio = 0.018, dobra = 0.03, u = 12 })

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, DEEP, { { 0.02, 0.54, 0.54 }, { 0.5, 0.6, 0.6, 0.03 * s }, { 0.9, 0.58, 0.58, 0.03 * s }, { 1.06, 0.3, 0.3 } }, { quina = 3.2 })
			if s < 0 then
				-- o caramujo sobre um aro de bronze; embaixo, uma saia de escamas
				casco(arm, BRONZE, { { 0.22, 0.66, 0.66, -0.04 }, { 0.27, 0.75, 0.75, -0.05 }, { 0.38, 0.75, 0.75, -0.05 }, { 0.44, 0.66, 0.66, -0.04 } }, { quina = 3, passo = 2 })
				-- o disco fica de frente e de costas para quem olha, com a boca para fora
				caramujo(arm, CFrame.lookAlong(V(-0.56, 1.16, -0.02), V(0.42, -0.06, -0.9).Unit) * CFrame.Angles(0, 0, -0.45), 0.96, 2.4)
				casco(arm, DEEP, { { 0.3, 0.62, 0.62, -0.05 }, { 0.6, 0.6, 0.6, -0.05 }, { 0.88, 0.44, 0.44, -0.02 }, { 0.98, 0.16, 0.16 } }, { quina = 2.8 })
				escamas(arm, domo(0.66, 0.42, 0.58, 0.7), -2.07, 1.9, 0.9, 0, { w = 0.18, passo = 0.2, ergue = 0.09 })
			else
				-- tres conchas, uma por cima da outra, e um galho de coral atras
				local cup = domo(0.74, 0.42, 0.66, 0.7)
				local function dome(u, v, h)
					return cup(u, v, h) + V(0, 0, -0.07)
				end
				casco(arm, DEEP, { { 0.26, 0.64, 0.64, 0.07 }, { 0.6, 0.64, 0.64, 0.07 }, { 0.92, 0.48, 0.48, 0.05 }, { 1.04, 0.1, 0.1, 0.05 } }, { quina = 3 })
				escamas(arm, domo(0.68, 0.42, 0.6, 0.7), -0.72, 3, 0.9, 0, { w = 0.18, passo = 0.2, ergue = 0.09 })
				virado(arm, -PI / 2, function()
					leque(arm, STEEL, dome, 0, 0.62, 0.92, { abre = 1.3, largo = 1.35, gomos = 11, bojo = 0.1, base = 0.03, aro = BRONZE })
					leque(arm, PEARL, dome, 0, 0.92, 0.86, { abre = 1.3, largo = 1.35, gomos = 11, bojo = 0.13, base = 0.1, aro = BRONZE })
					leque(arm, PEARL, dome, 0, 1.2, 0.8, { abre = 1.3, largo = 1.4, gomos = 11, bojo = 0.16, base = 0.17, aro = BRONZE })
					perola(arm, dome(0, 1.14, 0.3), 0.24)
				end)
				local rng = Random.new(5)
				coral(arm, V(0.16, 1, 0.3), V(0.2, 0.9, 0.3).Unit, 0.44, 0.1, 3, rng)
				coral(arm, V(0.5, 0.9, 0.36), V(0.6, 0.7, 0.36).Unit, 0.34, 0.08, 2, rng)
				coral(arm, V(-0.08, 1, 0.1), V(-0.3, 0.9, 0.1).Unit, 0.3, 0.07, 2, rng)
			end
			-- antebraco: escamas por fora, e a barbatana que aponta para tras
			casco(arm, STEEL, { { -0.92, 0.55, 0.55 }, { -0.8, 0.59, 0.59 }, { -0.4, 0.64, 0.64 }, { -0.2, 0.7, 0.7 }, { -0.12, 0.68, 0.68 }, { -0.12, 0.54, 0.54 } }, { quina = 3.4 })
			friso(arm, BRONZE, -0.16, 0.68, 0.68, 0.045)
			friso(arm, BRONZE, -0.88, 0.57, 0.57, 0.04)
			virado(arm, -s * PI / 2, function()
				local wrist = volta(0.6, 0.6, 0.28, function(_, v)
					return 0.11 * (v + 0.9)
				end)
				escamas(arm, wrist, -0.84, 0.84, -0.18, -0.66, { w = 0.14, passo = 0.16, base = 0.02, ergue = 0.07 })
			end)
			barbatana(arm, { V(0.6 * s, -0.12, 0.34), V(0.6 * s, -0.34, 0.38), V(0.58 * s, -0.56, 0.38), V(0.54 * s, -0.78, 0.36) }, { V(0.98 * s, 0.36, 0.98), V(1.06 * s, 0.02, 1.04), V(0.98 * s, -0.36, 0.98), V(0.8 * s, -0.7, 0.8) }, 0.05)
			-- punho
			casco(arm, DEEP, { { -1.1, 0.44, 0.46 }, { -1.05, 0.55, 0.57 }, { -0.94, 0.58, 0.59 }, { -0.88, 0.55, 0.55 } }, { passo = 2, quina = 4 })
			for i = -1, 1 do
				perola(arm, V(0.57 * s, -0.98, i * 0.3), V(0.14, 0.17, 0.2))
			end

			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			casco(leg, DEEP, { { -0.9, 0.55, 0.57 }, { -0.5, 0.6, 0.62 }, { -0.1, 0.56, 0.57 }, { 0, 0.52, 0.52 } })
			local shin = volta(0.56, 0.58, 0.28, function(u, v)
				return 0.05 * max(0, 1 - abs(u) * 2) + 0.06 * math.exp(-((v + 0.3) / 0.3) ^ 2)
			end)
			escamas(leg, volta(0.53, 0.53, 0.26), -0.84, 0.84, 0.74, 0.28, { w = 0.14, passo = 0.16, base = 0.02, ergue = 0.07 })
			-- greva lisa com tres nervuras; o joelho e uma concha que abre para cima
			dupla(leg, STEEL, BRONZE, inteiro({ { 0, 0 }, { 0.5, 0.02 }, { 0.78, -0.16 }, { 0.74, -0.44 }, { 0.5, -0.74 }, { 0, -0.82 } }), shin, { grossa = 0.14, chanfro = 0.05, debrum = 0.04 })
			for i = -1, 1 do
				leg:tubo(BRONZE, { shin(i * 0.1, -0.1, 0.13), shin(i * 0.26, -0.4, 0.15), shin(i * 0.2, -0.7, 0.13) }, { 0.008, 0.03, 0.008 }, { lados = 6 })
			end
			leque(leg, PEARL, function(u, v, h)
				return V(-u, v, -0.64 - h + 0.3 * u * u)
			end, 0, -0.06, 0.48, { gira = PI, abre = 1.2, gomos = 7, bojo = 0.14, aro = BRONZE })
			perola(leg, V(0, 0, -0.74), 0.17)
			barbatana(leg, { V(0.5 * s, 0, 0.44), V(0.5 * s, -0.24, 0.5), V(0.48 * s, -0.5, 0.5) }, { V(0.78 * s, 0.3, 0.98), V(0.82 * s, -0.06, 1.04), V(0.7 * s, -0.42, 0.92) }, 0.045)
			-- bota
			casco(leg, DEEP, { { -1.02, 0.57, 0.82, 0, -0.22 }, { -0.96, 0.59, 0.84, 0, -0.22 }, { -0.84, 0.58, 0.7, 0, -0.1 }, { -0.72, 0.55, 0.57 } }, { passo = 3, quina = 5 })
			for i = 0, 2 do
				local z, y = -0.6 - 0.15 * i, -0.66 - 0.1 * i
				leg:placa(STEEL, 1.08 - 0.07 * i, { { -z - 0.2, y - 0.12 }, { -z - 0.2, y }, { -z + 0.1, y - 0.07 }, { -z + 0.14, -1.01 }, { -z - 0.1, -1.01 } }, { chanfro = 0.05 })
			end
			friso(leg, BRONZE, -0.76, 0.57, 0.59, 0.035)
		end
		return c
	end

	---------------------------------------------------------------- elmo: olhos grandes do escuro, boca de dentes, guelras, crista e a isca

	local function elmo()
		local c = corpo("Head")
		local h = c.Head
		local rows = { { -0.8, 0.28, 0.44, 0.34 }, { -0.6, 0.52, 0.68, 0.56 }, { -0.2, 0.67, 0.77, 0.7 }, { 0.25, 0.71, 0.76, 0.77 }, { 0.6, 0.61, 0.63, 0.7 }, { 0.8, 0.42, 0.42, 0.5 }, { 0.88, 0.2, 0.2, 0.26 } }
		local at = T.concha(h, DEEP, rows, 2.5, 0.05)
		local function lip(u) -- a linha da boca: sobe para os lados
			return -0.42 + 0.46 * u * u
		end
		local upper, lower = {}, {}
		for i = -6, 6 do
			local u = i / 6 * 0.74
			local k = 0.13 * math.sqrt(max(0, 1 - (i / 6) ^ 2)) + 0.004
			table.insert(upper, { u, lip(u) + k })
			table.insert(lower, 1, { u, lip(u) - k })
		end
		local mouth = {}
		for _, q in upper do
			table.insert(mouth, q)
		end
		for _, q in lower do
			table.insert(mouth, q)
		end
		h:placa(VOID, 0.04, mouth, { curva = at, chanfro = 0.01, passo = 0.12 })
		for i = -4, 4 do -- dentes compridos que se cruzam: os de baixo passam na frente
			local u = i * 0.145
			local long = 0.26 - 0.022 * abs(i) + (if i % 2 == 0 then 0.05 else 0)
			h:prisma(BONE, { at(u, lip(u) - 0.15, 0.05), at(u * 1.01, lip(u) - 0.02, 0.13), at(u * 1.03, lip(u) - 0.15 + long, 0.1) }, { 0.045, 0.036, 0.003 }, 5)
			if i < 4 then
				local w = u + 0.072
				h:prisma(BONE, { at(w, lip(w) + 0.15, 0.04), at(w, lip(w) + 0.03, 0.09), at(w, lip(w) - 0.07, 0.06) }, { 0.04, 0.03, 0.003 }, 5)
			end
		end
		for s = -1, 1, 2 do
			-- olhos: grandes, caidos para o nariz
			h:placa(GLOW, 0.05, espelho({ { 0.1, 0.06 }, { 0.3, 0 }, { 0.56, 0.08 }, { 0.78, 0.3 }, { 0.54, 0.33 }, { 0.28, 0.24 } }, s), { curva = at, chanfro = 0.01, passo = 0.12 })
			h:placa(LIGHT, 0.06, espelho({ { 0.24, 0.08 }, { 0.38, 0.05 }, { 0.54, 0.14 }, { 0.58, 0.24 }, { 0.4, 0.22 } }, s), { curva = at, chanfro = 0.01, passo = 0.12 })
			-- testa, focinho e queixo
			dupla(h, STEEL, BRONZE, espelho({ { 0.012, 0.14 }, { 0.26, 0.29 }, { 0.56, 0.38 }, { 0.86, 0.35 }, { 1.06, 0.5 }, { 0.84, 0.66 }, { 0.4, 0.74 }, { 0.012, 0.76 } }, s), T.sobre(at, 0.05), { grossa = 0.14, chanfro = 0.05, debrum = 0.035, passo = 0.14 })
			dupla(h, STEEL, BRONZE, espelho({ { 0.012, 0.06 }, { 0.16, -0.02 }, { 0.32, -0.06 }, { 0.6, 0.03 }, { 0.86, 0.24 }, { 0.9, 0.06 }, { 0.74, -0.1 }, { 0.5, -0.17 }, { 0.26, -0.26 }, { 0.012, -0.28 } }, s), T.sobre(at, 0.03), { grossa = 0.13, chanfro = 0.045, debrum = 0.025, passo = 0.14 })
			dupla(h, STEEL, BRONZE, espelho({ { 0.012, -0.57 }, { 0.3, -0.53 }, { 0.58, -0.38 }, { 0.84, -0.14 }, { 0.92, -0.4 }, { 0.7, -0.66 }, { 0.36, -0.77 }, { 0.012, -0.79 } }, s), T.sobre(at, 0.03), { grossa = 0.13, chanfro = 0.045, debrum = 0.025, passo = 0.14 })
			-- guelras: tres folhas que se abrem, com a luz por dentro
			for k = 2, 0, -1 do
				local u = 0.98 + 0.19 * k
				h:tubo(GLOW, { at((u + 0.15) * s, 0.2, 0.03), at((u + 0.2) * s, -0.14, 0.05), at((u + 0.13) * s, -0.5, 0.03) }, { 0.006, 0.034, 0.006 }, { lados = 6, passo = 3 })
				h:placa(STEEL, 0.09, espelho({ { u - 0.05, 0.24 }, { u + 0.1, 0.22 }, { u + 0.17, -0.12 }, { u + 0.09, -0.52 }, { u - 0.05, -0.56 }, { u + 0.01, -0.14 } }, s), { curva = T.sobre(at, 0.05 + 0.02 * (2 - k)), chanfro = 0.03, passo = 0.14 })
			end
			-- leque da orelha
			barbatana(h, { V(0.7 * s, 0.42, 0.02), V(0.73 * s, 0.24, 0.1), V(0.72 * s, 0.04, 0.14), V(0.68 * s, -0.16, 0.14) }, { V(1.2 * s, 1.08, 0.5), V(1.46 * s, 0.66, 0.72), V(1.44 * s, 0.14, 0.8), V(1.16 * s, -0.3, 0.72) }, 0.05)
			h:bola(BRONZE, V(0.72 * s, 0.14, 0.04), V(0.2, 0.34, 0.34), nil, 1)
		end
		escamas(h, at, 1.5, 2.66, 0.56, -0.56, { w = 0.13, passo = 0.16, base = 0.01, ergue = 0.06 })
		-- crista, da testa a nuca
		barbatana(h, { V(0, 0.8, -0.3), V(0, 0.88, -0.06), V(0, 0.88, 0.2), V(0, 0.76, 0.46), V(0, 0.52, 0.66), V(0, 0.2, 0.76), V(0, -0.12, 0.72) }, { V(0, 1.2, -0.34), V(0, 1.62, -0.04), V(0, 1.84, 0.46), V(0, 1.72, 1), V(0, 1.32, 1.4), V(0, 0.76, 1.52), V(0, 0.16, 1.34) }, 0.055)
		h:prisma(BRONZE, { at(0, 0.76, 0.1), V(0, 0.9, -0.28), V(0, 0.95, 0.1), V(0, 0.84, 0.44), V(0, 0.5, 0.72), V(0, 0, 0.8) }, { 0.05, 0.08, 0.09, 0.08, 0.07, 0.04 }, 5)
		-- a isca: um talo que balanca com o andar e a luz na ponta
		local hinge = C(0, 0.7, -0.58)
		local stalk = { V(0, 0.68, -0.58), V(0, 1.08, -0.82), V(0, 1.34, -1.2), V(0, 1.26, -1.6), V(0, 1, -1.74) }
		h:tubo({ STEEL[1], nil, "Pano", nil, hinge, 88 }, stalk, { 0.085, 0.055, 0.042, 0.034, 0.03 }, { lados = 7, passo = 3 })
		h:bola({ LIGHT[1], Neon, "Pano", nil, hinge, 88 }, V(0, 0.86, -1.75), V(0.24, 0.28, 0.24), nil, 1.2)
		h:bola({ GLOW[1], Neon, "Pano", 0.78, hinge, 88 }, V(0, 0.86, -1.75), V(0.5, 0.54, 0.5), nil, 1.2)
		h:bola(BRONZE, V(0, 0.68, -0.6), V(0.24, 0.18, 0.2), nil, 1)
		return c
	end

	---------------------------------------------------------------- capa: camadas de agua-viva, com fitas compridas de ponta acesa

	local function manto()
		local c = corpo("Torso")
		local t = c.Torso
		-- folha que alarga para baixo; a beirada faz babado. o: u, v, abre, sai, lombo, onda, vidro
		local function folha(color, x0, x1, top, base, z, seed, o) -- o.fio: a beirada acesa
			local mid = (x0 + x1) / 2
			local hinge = C(mid, top, z)
			local function at(u, v)
				local x, side = x0 + (x1 - x0) * u, 2 * u - 1
				local ruffle = sin(v * 15 + seed + side * 1.4) * o.onda * v * side * side + sin(u * 17 + seed) * 0.07 * v ^ 3
				local long = base + 0.34 * side * side + 0.06 * sin(u * 15 + seed)
				return V(mid + (x - mid) * (1 + o.abre * v) + ruffle * 0.3, top + (long - top) * v, z + o.sai * v ^ 1.4 + ruffle + sin(u * PI * 2 + seed) * 0.05 * v + o.lombo * sin(min(1, v * 7) * PI / 2))
			end
			t:pano({ color, Fabric, "Pano", o.vidro, hinge, seed }, o.u, o.v, function(u, v)
				return at(u, v), (0.62 + 0.38 * cos(u * PI * 4 + seed) ^ 2) * (0.78 + 0.22 * v)
			end, 0.03)
			if o.fio then
				local hem = {}
				for i = 0, 16 do
					hem[i + 1] = at(i / 16, 1)
				end
				t:prisma({ HEM[1], Neon, "Pano", nil, hinge, seed }, hem, table.create(#hem, 0.016), 4)
			end
			return at, hinge
		end
		for i = -2, 2 do
			local mid = i * 0.45
			local at, hinge = folha(if i % 2 == 0 then SILK else SILK2, mid - 0.34, mid + 0.34, 1 - 0.05 * i * i, -2.3 + 0.1 * abs(i), if i % 2 == 0 then 0.66 else 0.74, i * 1.3 + 120, { u = 10, v = 14, abre = 0.3, sai = 0.44, lombo = 0.28, onda = 0.13, vidro = 0.06, fio = true })
			for k = -1, 1, 2 do -- as fitas descem da barra
				local line = {}
				for j = 0, 5 do
					local v = j / 5
					line[j + 1] = at(0.5 + 0.24 * k, 0.9 + 0.1 * v) + V(0.09 * sin(j * 1.5 + i + k) * v, -(0.5 + 0.16 * ((i + k) % 3)) * v, 0.03 + 0.08 * sin(j * 1.3 + k) * v)
				end
				t:tubo({ rgb(40, 168, 172), nil, "Pano", nil, hinge, i * 1.3 + 120 }, line, { 0.012, 0.036, 0.034, 0.028, 0.022, 0.014 }, { lados = 5, passo = 2 })
				t:bola({ HEM[1], Neon, "Pano", nil, hinge, i * 1.3 + 120 }, line[6], V(0.085, 0.14, 0.085), nil, 0.8)
			end
		end
		-- por cima, o sino da agua-viva: gomos inchados que fecham para dentro, com a beirada em bicos
		local hood = C(0, 1, 0.7)
		local function bell(u, v)
			local side = u * 2 - 1
			local rib = abs(cos(u * PI * 5))
			return V(side * (1.02 + 0.3 * sin(v * 2.3)), 1.06 - 1.34 * v + 0.2 * side * side * v - 0.34 * (1 - rib) * v ^ 4, 0.62 + (0.5 * sin(v * 2.5) + 0.24 * v) * (1 - 0.3 * side * side) + 0.09 * (1 - rib) * sin(min(1, v * 1.4) * PI / 2)), rib
		end
		t:pano({ FIN[1], nil, "Pano", nil, hood, 133 }, 50, 9, function(u, v)
			local p, rib = bell(u, v)
			return p, clamp(0.1 + 0.34 * (1 - rib ^ 2) + 0.22 * v + 0.5 * v ^ 9, 0, 1)
		end, 0.035)
		for i = 0, 5 do -- nervuras acesas que morrem antes da gola
			local line = {}
			for j = 0, 6 do
				line[j + 1] = bell(clamp((i - 0) / 5, 0.01, 0.99) * 0.8 + 0.1, 0.3 + 0.7 * j / 6) + V(0, 0, 0.03)
			end
			t:tubo({ GLOW[1], Neon, "Pano", nil, hood, 133 }, line, { 0.002, 0.008, 0.012, 0.016, 0.02, 0.024, 0.02 }, { lados = 5, passo = 1 })
			t:bola({ HEM[1], Neon, "Pano", nil, hood, 133 }, line[7], V(0.08, 0.1, 0.08), nil, 0.8)
		end
		-- sobre as costas, um babado parado que fecha a gola
		t:pano({ SILK2, Fabric }, 48, 4, function(u, v)
			local a = (u * 2 - 1) * 1.72
			local wave = sin(a * 13) * v
			return V(sin(a) * (0.76 + 0.34 * v), 1.1 - 0.3 * v ^ 1.3 + 0.04 * wave, 0.02 + cos(a) * (0.66 + 0.42 * v) + 0.05 * wave), (0.6 + 0.4 * (0.5 + 0.5 * sin(a * 13))) * (0.5 + 0.5 * v)
		end, 0.04)
		-- colar de perolas e duas conchas que prendem a capa
		for i = 0, 12 do
			local u = i / 12 * 2 - 1
			perola(t, V(0.78 * u, 0.86 - 0.26 * (1 - u * u), -0.8 - 0.16 * (1 - u * u)), 0.11 + 0.05 * (1 - u * u))
		end
		for s = -1, 1, 2 do
			local spot = V(0.88 * s, 0.9, -0.72)
			leque(t, PEARL, function(u, v, k)
				return spot + V(-u, v, -k)
			end, 0, 0.14, 0.34, { abre = 1.1, gomos = 7, bojo = 0.1, aro = BRONZE })
			t:bola(GLOW, spot + V(0, 0.1, -0.1), 0.12, nil, 1)
		end
		return c
	end

	return { { "mare", mare }, { "elmomare", elmo }, { "mantomare", manto } }
end
