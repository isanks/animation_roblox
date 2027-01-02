-- Trovoada: martelo de guerra de duas maos cuja cabeca e um tambor de trovao. Aco azul-noite em ripas, aros de ouro com cravos, o
-- redemoinho de tres gotas aceso nas duas peles, raio em zigue-zague em volta do casco, coroa de raios, corda e tiras de papel dobrado
-- no pescoco. A pele que bate olha para -Y, como a lamina do machado. Filho de ModelosArmas (ferramentas em T).

local Metal, Fabric = Enum.Material.Metal, Enum.Material.Fabric
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

return function(T)
	local p, at, core, claw, ring, turned, wrap, disc, curl, toward, sideways = T.p, T.at, T.core, T.claw, T.ring, T.turned, T.wrap, T.disc, T.curl, T.toward, T.sideways
	local F = 3.05 -- o meio do tambor
	local HALF = 1.3 -- do meio ate a boca do tambor
	local TAIL = -2.35

	local function desenho(d)
		local night, deep, black = { rgb(52, 62, 116), Metal }, { rgb(24, 28, 58) }, { rgb(16, 16, 28) }
		local gold, pale = { rgb(252, 188, 54), Metal }, { rgb(255, 232, 150) }
		local skin, glow = { rgb(250, 238, 206) }, core(rgb(255, 205, 26))
		local rope, paper = { rgb(236, 214, 158), Fabric }, { rgb(255, 250, 236), Fabric }
		local STAVES = 12

		-- o casco: ripas planas que incham no meio, com uma cinta escura no centro
		d.giro = toward(F, 270) -- p(r) anda de uma pele a outra: r positivo e o lado que bate
		local function belly(r)
			return 0.9 - 0.13 * (r / 1.05) ^ 2
		end
		disc(d, night, { { -1.05, belly(-1.05) }, { -0.66, belly(-0.66) }, { -0.3, belly(-0.3) }, { 0.3, belly(0.3) }, { 0.66, belly(0.66) }, { 1.05, belly(1.05) } }, STAVES)
		for i = 0, STAVES - 1 do -- a junta de cada ripa: uma nervura escura
			local a, list = i / STAVES * TAU, {}
			for k = 0, 6 do
				local r = -1.02 + 2.04 * k / 6
				list[k + 1] = p(r, math.sin(a) * (belly(r) + 0.004), math.cos(a) * (belly(r) + 0.004))
			end
			d:tubo(deep, list, 0.026, { lados = 5, passo = 1 })
		end
		for _, way in { 270, 90 } do -- as duas bocas: a que bate e a de tras
			d.giro = toward(F, way)
			-- o aro: quinas vivas, com um degrau para dentro ate a pele
			local function cut(r, wide)
				return { r, wide }
			end
			disc(d, gold, { cut(0.98, 0.78), cut(0.98, 0.93), cut(1.04, 0.97), cut(1.22, 0.97), cut(HALF, 0.91), cut(HALF, 0.78), cut(1.2, 0.74) })
			disc(d, deep, { cut(0.84, 0.8), cut(0.84, 0.875), cut(0.98, 0.9) })
			disc(d, skin, { cut(1.2, 0.76), cut(1.215, 0.5), cut(1.225, 0) })
			for i = 0, 17 do -- cravos
				local a = i / 18 * TAU
				d:bola(pale, p(1.13, math.sin(a) * 0.975, math.cos(a) * 0.975), 0.115, nil, 0.5)
			end
			-- o redemoinho: tres gotas que se perseguem dentro de um aro aceso
			local face = 1.235
			local hoop = {}
			for i = 0, 30 do
				local a = i / 30 * TAU
				hoop[i + 1] = p(face, math.sin(a) * 0.66, math.cos(a) * 0.66)
			end
			d:tubo(glow, hoop, 0.024, { lados = 5, passo = 1 })
			for k = 0, 2 do
				local list, radii = {}, {}
				for i = 0, 10 do
					local t = i / 10
					local a, r = k / 3 * TAU + 2.35 * t, 0.25 + 0.31 * t ^ 0.7
					list[i + 1], radii[i + 1] = p(face, math.sin(a) * r, math.cos(a) * r), math.max(0.006, 0.155 * (1 - t) ^ 0.75)
				end
				d:tubo(glow, list, radii, { lados = 8, passo = 2, chato = 0.3, cima = p(1) })
			end
			-- raio em zigue-zague em volta do casco, entre duas cintas de ouro
			local bolt = {}
			for i = 0, 24 do
				local a = i / 24 * TAU
				local r = 0.56 + (if i % 2 == 0 then 0.1 else -0.1)
				bolt[i + 1] = p(r, math.sin(a) * (belly(r) + 0.012), math.cos(a) * (belly(r) + 0.012))
			end
			d:tubo(glow, bolt, 0.03, { lados = 5, passo = 1 })
			for _, r in { 0.36, 0.77 } do
				local wide = belly(r) + 0.012
				disc(d, gold, { cut(r - 0.04, wide - 0.05), cut(r - 0.035, wide), cut(r + 0.035, wide), cut(r + 0.04, wide - 0.05) })
			end
		end
		-- a cinta do meio, de ferro, com o cabo passando por dentro
		d.giro = toward(F, 270)
		disc(d, deep, { { -0.27, 0.86 }, { -0.25, 0.95 }, { 0.25, 0.95 }, { 0.27, 0.86 } }, STAVES)
		for s = -1, 1, 2 do -- medalhao de cada lado, com um raio
			d.giro = sideways(F, 0, s)
			disc(d, gold, { { 0.84, 0.34 }, { 1, 0.34 }, { 1.05, 0.3 }, { 1.05, 0.24 }, { 1, 0.22 }, { 1, 0 } })
			d.giro = CFrame.identity
			local x = 1.03 * s
			d:tubo(glow, { p(F + 0.2, 0.06, x), p(F + 0.02, -0.07, x), p(F + 0.02, 0.07, x), p(F - 0.2, -0.05, x) }, { 0.014, 0.045, 0.045, 0.006 }, { lados = 6, passo = 1 })
		end

		-- a coroa: tres raios de aco claro, o do meio mais alto, com o fio aceso por dentro
		turned(d, gold, { { F + 0.86, 0.3 }, { F + 0.98, 0.32 }, { F + 1.05, 0.2 }, { F + 1.16, 0.14 } }, 14)
		for i, q in { { 0, 1, 1 }, { 0.44, 0.62, 1 }, { -0.44, 0.62, -1 } } do
			local y, k, way = q[1], q[2], q[3]
			local base = if i == 1 then F + 0.98 else F + 0.82
			local function z(f, side, wide, thick)
				return { base + f * k, y + side * way * k + (if i == 1 then 0 else y * f * 0.55), wide * k, thick * k, 0 }
			end
			local line = { z(0, 0, 0.2, 0.13), z(0.5, 0.17, 0.17, 0.11), z(0.56, -0.15, 0.17, 0.11), z(1.3, 0.07, 0.004, 0.004) }
			d:lasca(pale, line)
			for s = -1, 1, 2 do
				local list = {}
				for j, c in line do
					list[j] = p(c[1], c[2], (c[4] + 0.004) * s)
				end
				d:tubo(glow, list, { 0.02, 0.032, 0.03, 0.004 }, { lados = 5, passo = 1 })
			end
		end

		-- nuvens de ouro no pescoco, duas de cada lado
		for s = -1, 1, 2 do
			curl(d, gold, F - 0.95, 0.1 * s, 90 * s + 18 * s, s, 0.98, 0.1)
			curl(d, gold, F - 1.16, 0.08 * s, 90 * s + 40 * s, s, 0.62, 0.07)
		end
		turned(d, gold, { { F - 0.84, 0.3 }, { F - 0.95, 0.27 }, { F - 1.05, 0.17 }, { F - 1.3, 0.14 } }, 16)

		-- a corda trancada e as tiras de papel, que balancam
		local neck = F - 1.42
		for s = 0, 1 do
			local list = {}
			for i = 0, 40 do
				local a = i / 40 * TAU
				local w = a * 7 + s * PI
				local r = 0.2 + 0.055 * math.cos(w)
				list[i + 1] = p(neck + 0.055 * math.sin(w), math.sin(a) * r, math.cos(a) * r)
			end
			d:tubo(rope, list, 0.062, { lados = 6, passo = 1 })
		end
		for s = -1, 1, 2 do
			local hinge = CFrame.new(p(neck, 0, 0.27 * s))
			local ink = { paper[1], paper[2], nil, nil, hinge }
			for i = 0, 2 do -- cada dobra cai para um lado
				local f, y = neck - 0.06 - i * 0.34, (if i % 2 == 0 then -0.1 else 0.1)
				d:placa(ink, 0.022, { { f, y - 0.14 }, { f - 0.4, y - 0.2 }, { f - 0.4, y + 0.08 }, { f, y + 0.14 } }, { chanfro = 0.004, x = (0.27 + 0.012 * i) * s })
			end
		end

		-- o cabo: laca negra com aneis, couro e cordao de ouro na empunhadura
		local list, radii = {}, {}
		for i = 0, 12 do
			list[i + 1], radii[i + 1] = p(F - 0.8 + (TAIL - F + 0.8) * i / 12), 0.115 + 0.01 * math.cos(i * 1.7)
		end
		d:tubo(deep, list, radii, { lados = 14, passo = 2, tom = function(t)
			return 0.8 + 0.2 * math.sin(t * 60) ^ 2
		end })
		wrap(d, black, 1.1, -1.5, 0.13, 17)
		T.braid(d, gold, 1.08, -1.48, 0.142, 7, 0.02)
		for _, f in { 1.2, -1.58, -1.95 } do
			ring(d, gold, f, 0.135, 0.042)
		end
		-- a ponta do cabo: bulbo de ouro com um caco de raio
		turned(d, gold, { { TAIL + 0.14, 0.12 }, { TAIL + 0.06, 0.2 }, { TAIL - 0.08, 0.22 }, { TAIL - 0.2, 0.13 } }, 14)
		d:lasca(pale, { { TAIL - 0.1, 0, 0.1, 0.09 }, { TAIL - 0.4, 0.07, 0.09, 0.08 }, { TAIL - 0.44, -0.06, 0.08, 0.07 }, { TAIL - 0.85, 0.02, 0.004, 0.004 } })
		for i = 0, 3 do -- garras que seguram o caco
			local a = i / 4 * TAU + PI / 4
			local c, k = math.cos(a), math.sin(a)
			claw(d, gold, p(TAIL - 0.1, k * 0.16, c * 0.16), p(TAIL - 0.3, k * 0.17, c * 0.17), p(TAIL - 0.44, k * 0.08, c * 0.08), 0.05)
		end
	end

	return { bainha = T.onBack(-0.5) * T.FLIP, cor = rgb(52, 62, 116), brilho = p(F), fio = { p(F - 0.85, -HALF), p(F + 0.85, -HALF) }, desenho = desenho }
end
