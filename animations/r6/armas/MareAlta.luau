-- Mare Alta: tridente da mesma agua da armadura Mare Funda. Tres dentes de aco claro em forma de lira, o do meio mais comprido, com
-- uma onda presa entre eles; um nautilo com a perola acesa no pescoco, coral, haste cor de petroleo com a mare subindo em espiral e
-- uma cauda de peixe no pe, que apoia no chao. Os dentes ficam no plano da lamina (Y). Filho de ModelosArmas (ferramentas em T).

local Metal, Fabric, Neon = Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Neon
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

return function(T)
	local p, at, core, claw, ring, turned, wrap, curl, sideways = T.p, T.at, T.core, T.claw, T.ring, T.turned, T.wrap, T.curl, T.sideways
	local F = 3.25 -- o nautilo, de onde saem os dentes
	local TIP, FOOT = 6.7, -3.15
	local FLAT = V(1, 0, 0)

	-- curva suave por uma lista de numeros: cada passo devolve os mesmos campos, misturados
	local function smooth(list, each)
		local out = {}
		for i = 1, #list - 1 do
			local a, b, c, e = list[math.max(1, i - 1)], list[i], list[i + 1], list[math.min(#list, i + 2)]
			for k = if i == 1 then 0 else 1, each do
				local t, q = k / each, {}
				for j = 1, #b do
					q[j] = 0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - e[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + e[j]) * t ^ 3)
				end
				table.insert(out, q)
			end
		end
		return out
	end

	local function desenho(d)
		local steel, petrol, deep = { rgb(206, 240, 236) }, { rgb(18, 92, 112) }, { rgb(9, 42, 60) }
		local bronze, green = { rgb(206, 160, 92), Metal }, { rgb(84, 164, 146) }
		local foam, glow = { rgb(240, 255, 251) }, core(rgb(64, 232, 220))
		local coral, pearl = { rgb(255, 132, 116) }, core(rgb(112, 236, 214))
		local film = { rgb(20, 158, 176), Neon, nil, 0.6 }

		-- os dentes de fora: uma lira, com a ponta virada para fora
		local LYRE = { { F - 0.1, 0.1, 0.15, 0.13 }, { F + 0.2, 0.62, 0.19, 0.13 }, { F + 0.62, 1.04, 0.21, 0.12 }, { F + 1.2, 1.16, 0.19, 0.11 }, { F + 1.78, 1, 0.16, 0.1 }, { F + 2.2, 0.9, 0.17, 0.095 }, { F + 2.62, 0.96, 0.1, 0.06 }, { F + 2.98, 1.1, 0.003, 0.003 } }
		for s = -1, 1, 2 do
			local line = smooth(LYRE, 6)
			for _, q in line do
				q[2] *= s
			end
			d:lasca(steel, line)
			-- o dorso cor de petroleo, por dentro da curva
			local spine, radii, vein, thin = {}, {}, {}, {}
			for i, q in line do
				if i <= #line * 0.74 then
					spine[#spine + 1], radii[#radii + 1] = p(q[1], q[2] - 0.05 * s), q[3] * 0.62 * math.clamp((#line * 0.74 - i) / 6, 0.1, 1)
				end
				if i > 5 and i < #line - 2 then
					vein[#vein + 1], thin[#thin + 1] = q, 0.03 * math.clamp(math.min(i - 5, #line - 2 - i) / 6, 0.12, 1)
				end
			end
			d:tubo(petrol, spine, radii, { lados = 10, passo = 1, chato = 1.25, cima = FLAT })
			for x = -1, 1, 2 do -- o veio aceso em cada face
				local list = {}
				for i, q in vein do
					list[i] = p(q[1], q[2], (math.max(q[4], if i < #vein * 0.66 then q[3] * 0.62 * 1.25 else 0) + 0.006) * x)
				end
				d:tubo(glow, list, thin, { lados = 6, passo = 1 })
			end
			-- farpas: uma para dentro, perto da ponta, e uma para fora no ombro
			claw(d, steel, p(F + 2.36, 0.94 * s), p(F + 2.06, 0.62 * s), p(F + 1.72, 0.58 * s), 0.1, 0.55)
			claw(d, steel, p(F + 2.3, 0.94 * s), p(F + 2.06, 1.26 * s), p(F + 1.74, 1.34 * s), 0.11, 0.55)
			-- as cristas que quebram por fora da lira, da maior para a menor
			for i, q in { { 0.66, 1, 1, 0 }, { 0.34, 0.78, 0.82, 22 }, { 0.06, 0.42, 0.66, 48 } } do
				local turn, k = math.rad(q[4]), q[3]
				local function w(f, y) -- cada crista nasce na lira, corre para a ponta e quebra para fora, enrolada
					return p(F + q[1] + (f * math.cos(turn) - y * math.sin(turn)) * k, (q[2] + (y * math.cos(turn) + f * math.sin(turn)) * k) * s)
				end
				local path = { w(-0.5, -0.02), w(-0.1, 0.1), w(0.26, 0.22), w(0.52, 0.42), w(0.54, 0.68), w(0.34, 0.78), w(0.2, 0.66), w(0.25, 0.54), w(0.35, 0.56) }
				d:tubo(if i == 2 then green else foam, path, { 0.02 * k, 0.1 * k, 0.115 * k, 0.088 * k, 0.066 * k, 0.052 * k, 0.042 * k, 0.034 * k, 0.03 * k }, { lados = 9, passo = 3, chato = 0.8, cima = FLAT })
			end
			-- a onda presa entre os dentes: uma lamina de agua, com a beirada de espuma em gomos
			local sheet = { { F + 0.12, 0.08 * s }, { F + 0.34, 0.6 * s, true }, { F + 0.68, 0.94 * s, true }, { F + 1.24, 1.02 * s, true }, { F + 1.52, 0.97 * s } }
			local lip = { { 1.52, 0.97 }, { 1.3, 0.82 }, { 1.42, 0.68 }, { 1.14, 0.56 }, { 1.22, 0.42 }, { 0.98, 0.32 }, { 1.06, 0.2 }, { 0.9, 0.1 } }
			for i = 2, #lip do
				table.insert(sheet, { F + lip[i][1], lip[i][2] * s, i % 2 == 0 })
			end
			d:placa(film, 0.05, sheet, { chanfro = 0.012 })
			local crest, wide = {}, {}
			for i, q in lip do
				crest[i], wide[i] = p(F + q[1], q[2] * s), 0.032 + 0.016 * (i % 2)
			end
			d:tubo(foam, crest, wide, { lados = 7, passo = 4 })
			for _, q in { { 1.5, 0.66, 0.06 }, { 1.36, 0.4, 0.045 }, { 1.22, 0.17, 0.05 }, { 1.68, 0.8, 0.04 } } do -- gotas que escapam
				d:bola(foam, p(F + q[1], q[2] * s, 0.02 * s), q[3] * 2)
			end
		end

		-- o dente do meio: haste de losango e ponta de arpao, com as farpas viradas para tras
		d:lasca(steel, { { F + 0.1, 0, 0.17, 0.15 }, { F + 0.9, 0, 0.125, 0.13 }, { F + 1.9, 0, 0.13, 0.125 }, { F + 2.4, 0, 0.12, 0.1 } })
		local function leaf(list, s)
			local out = {}
			for i, q in list do
				out[i] = { q[1], q[2] * s, q[3] }
			end
			return out
		end
		local HEAD = { { F + 1.94, 0.1 }, { F + 2.14, 0.3 }, { F + 2.36, 0.37 }, { F + 2.7, 0.27 }, { F + 3.1, 0.12 }, { TIP, 0 } }
		d:folha(steel, 0.21, leaf(HEAD, 1), leaf(HEAD, -1), { chanfro = 0.2, passos = 50, tom = function(_, v)
			return 0.7 + 0.3 * math.abs(2 * v - 1)
		end })
		local HEART = { { F + 2.08, 0.05 }, { F + 2.3, 0.14 }, { F + 2.6, 0.11 }, { F + 3.06, 0 } }
		d:folha(petrol, 0.24, leaf(HEART, 1), leaf(HEART, -1), { chanfro = 0.04, passos = 26 })
		for s = -1, 1, 2 do
			claw(d, steel, p(F + 2.42, 0.24 * s), p(F + 2.1, 0.47 * s), p(F + 1.7, 0.56 * s), 0.13, 0.5)
		end
		for x = -1, 1, 2 do
			d:tubo(glow, { p(F + 0.5, 0, 0.145 * x), p(F + 1.5, 0, 0.133 * x), p(F + 2.3, 0, 0.122 * x), p(F + 2.95, 0, 0.116 * x) }, { 0.012, 0.034, 0.036, 0.004 }, { lados = 6, passo = 4 })
			for k = 0, 2 do -- escamas acesas que descem pelo dente
				local f = F + 0.78 + k * 0.36
				d:tubo(bronze, { p(f + 0.1, 0.13, 0.05 * x), p(f, 0.02, 0.15 * x), p(f, -0.02, 0.15 * x), p(f + 0.1, -0.13, 0.05 * x) }, 0.024, { lados = 6, passo = 3 })
			end
		end

		-- o nautilo: a concha se enrola em volta da perola, nos dois lados
		for s = -1, 1, 2 do
			d.giro = sideways(F, 0, s)
			local list, radii = {}, {}
			for i = 0, 44 do
				local t = i / 44
				local a, r = (-0.35 + 1.62 * t) * TAU * s, 0.5 * math.exp(-1.02 * t)
				list[i + 1], radii[i + 1] = p(0.1 + 0.1 * t, math.cos(a) * r, math.sin(a) * r), 0.215 * math.exp(-1.25 * t) * (1 + 0.2 * math.max(0, 1 - t * 14))
			end
			d:tubo(petrol, list, radii, { lados = 14, passo = 2, tom = function(t) -- listras, como na concha de verdade
				return 0.62 + 0.38 * math.abs(math.sin(t * 34))
			end })
			for i = 1, 34, 3 do -- as costelas da concha; a primeira e a boca, de bronze e escura por dentro
				local across = CFrame.lookAt(list[i], list[i + 1])
				d:argola(if i == 1 then bronze else foam, across, radii[i] * (if i == 1 then 1 else 0.985), (if i == 1 then 0.045 else 0.024) * (1 - i / 60), 16)
			end
			d:bola(deep, CFrame.lookAt(list[1], list[2]), V(radii[1] * 1.9, radii[1] * 1.9, 0.08))
			d:argola(bronze, at(0.2), 0.215, 0.034, 28)
			d:bola(pearl, at(0.24), 0.34)
			for k = 0, 5 do -- garras que seguram a perola
				local a = k / 6 * TAU
				local c, q = math.cos(a), math.sin(a)
				claw(d, bronze, p(0.2, q * 0.22, c * 0.22), p(0.33, q * 0.18, c * 0.18), p(0.4, q * 0.08, c * 0.08), 0.034)
			end
		end
		d.giro = CFrame.identity

		-- o pescoco: virola de bronze com escamas e galhos de coral
		turned(d, bronze, { { F - 0.3, 0.16 }, { F - 0.46, 0.25 }, { F - 0.58, 0.26 }, { F - 0.7, 0.19 }, { F - 0.98, 0.15 }, { F - 1.06, 0.18 }, { F - 1.14, 0.15 } }, 20)
		for row = 0, 1 do
			for i = 0, 6 do
				local a = (i + row * 0.5) / 7 * TAU
				local c, k = math.cos(a), math.sin(a)
				local f, r = F - 0.7 - row * 0.16, 0.19 - row * 0.02
				d:tubo(green, { p(f + 0.1, k * r, c * r), p(f - 0.06, k * (r + 0.035), c * (r + 0.035)), p(f - 0.2, k * (r + 0.005), c * (r + 0.005)) }, { 0.05, 0.075, 0.008 }, { lados = 8, passo = 3, chato = 0.5, cima = V(c, k, 0) })
			end
		end
		local function twig(a, f, k) -- galho de coral com dois ramos e pontas redondas
			local c, q = math.cos(a), math.sin(a)
			local function w(up, out, side)
				return p(f + up * k, q * out * k + c * side * k, c * out * k - q * side * k)
			end
			for _, path in { { w(0, 0.16, 0), w(0.2, 0.34, 0.03), w(0.44, 0.38, -0.05), w(0.66, 0.5, -0.02) }, { w(0.16, 0.31, 0.03), w(0.3, 0.46, 0.14), w(0.46, 0.5, 0.24) }, { w(0.36, 0.38, -0.03), w(0.5, 0.34, -0.17), w(0.68, 0.38, -0.22) } } do
				d:tubo(coral, path, if #path == 4 then { 0.06, 0.05, 0.042, 0.034 } else { 0.042, 0.038, 0.03 }, { lados = 7, passo = 4 })
				d:bola(coral, path[#path], 0.095 * k + 0.01)
			end
		end
		for i, q in { { 0.5, 0.95 }, { 2.5, 0.72 }, { 3.75, 0.9 }, { 5.6, 0.68 } } do
			twig(q[1], F - 0.56 - 0.04 * i, q[2])
		end

		-- a haste: laca de petroleo, com a mare subindo em duas espirais ate o pescoco
		local list, radii = {}, {}
		for i = 0, 14 do
			local f = F - 1.06 + (FOOT + 0.7 - F + 1.06) * i / 14
			list[i + 1], radii[i + 1] = p(f), 0.102 + 0.01 * math.cos(i * 1.5)
		end
		d:tubo(deep, list, radii, { lados = 16, passo = 3, tom = function(t)
			return 0.8 + 0.2 * math.sin(t * 64) ^ 2
		end })
		for s = 0, 1 do
			for _, q in { { 0.92, 2.1 }, { -2.2, -1.1 } } do
				local turn, count = {}, 22
				for i = 0, count do
					local a = i * 0.5 + s * PI
					turn[i + 1] = p(q[1] + (q[2] - q[1]) * i / count, math.cos(a) * 0.108, math.sin(a) * 0.108)
				end
				d:tubo(if s == 0 then green else glow, turn, if s == 0 then 0.03 else 0.016, { lados = 6, passo = 2 })
			end
		end
		for _, f in { 2.14, 0.86, -0.7, -1.06, -2.24 } do
			ring(d, bronze, f, 0.122, 0.036)
		end
		wrap(d, { rgb(24, 116, 128), Fabric }, 0.8, -0.64, 0.12, 12)
		for i = 0, 6 do -- cracas no meio da haste
			local a, f = i * 2.3, 1.02 + i * 0.16
			local c, k = math.cos(a), math.sin(a)
			d:tubo(foam, { p(f, k * 0.09, c * 0.09), p(f, k * 0.155, c * 0.155) }, { 0.055 - 0.003 * i, 0.03 - 0.002 * i }, { lados = 8, passo = 1 })
		end

		-- o pe: cauda de peixe de bronze e uma ponteira que apoia no chao
		turned(d, bronze, { { FOOT + 0.86, 0.12 }, { FOOT + 0.76, 0.19 }, { FOOT + 0.62, 0.2 }, { FOOT + 0.5, 0.13 } }, 18)
		for s = -1, 1, 2 do
			d:placa(steel, 0.1, { { FOOT + 0.58, 0.04 * s }, { FOOT + 0.46, 0.3 * s, true }, { FOOT + 0.1, 0.56 * s }, { FOOT + 0.14, 0.3 * s, true }, { FOOT + 0.22, 0.05 * s } }, { chanfro = 0.06, fundo = 0.035 })
			for k = 0, 2 do -- os raios da nadadeira
				local y = 0.14 + 0.13 * k
				for x = -1, 1, 2 do
					d:tubo(green, { p(FOOT + 0.52, 0.06 * s, 0.056 * x), p(FOOT + 0.36 - 0.02 * k, y * 0.8 * s, 0.058 * x), p(FOOT + 0.24 - 0.02 * k, (y + 0.08) * s, 0.04 * x) }, { 0.022, 0.018, 0.005 }, { lados = 5, passo = 3 })
				end
			end
		end
		turned(d, bronze, { { FOOT + 0.56, 0.11 }, { FOOT + 0.3, 0.13 }, { FOOT + 0.1, 0.1 }, { FOOT, 0.05 } }, 14)

		-- o que pende do pescoco, numa dobradica: fio de perolas com uma concha, e duas algas
		local hinge = CFrame.new(p(F - 1, 0.17))
		local function hung(ink, key)
			return { ink[1], ink[2], ink[3], ink[4], hinge, key }
		end
		for i = 0, 5 do
			d:bola(hung(if i % 3 == 2 then bronze else foam), p(F - 1.06 - i * 0.1, 0.2), if i % 3 == 2 then 0.075 else 0.1)
		end
		local top = F - 1.66
		for i = -3, 3 do -- a concha em leque
			local a = i * 0.27
			d:tubo(hung(coral), { p(top, 0.2), p(top - 0.15 * math.cos(a), 0.2 + 0.17 * math.sin(a), 0.03), p(top - 0.27 * math.cos(a), 0.2 + 0.28 * math.sin(a)) }, { 0.02, 0.045, 0.05 }, { lados = 7, passo = 3 })
		end
		d:bola(hung(pearl), p(top - 0.02, 0.2, 0.03), 0.1)
		for s = -1, 1, 2 do
			d:pano({ if s > 0 then rgb(36, 150, 138) else rgb(20, 104, 116), Fabric }, 4, 14, function(u, v)
				return p(F - 1.02 - v * (1.3 + 0.22 * s), -(0.14 + 0.2 * v + 0.08 * math.sin(v * 8 + s)) + (u - 0.5) * 0.24 * (1 - v * 0.7), 0.12 * s * (1 + 0.9 * math.sin(v * 6))), 0.64 + 0.36 * math.cos(v * 10 + u * 3)
			end, 0.02)
		end
	end

	return { bainha = T.onBack(-0.4) * T.FLIP, cor = rgb(9, 42, 60), brilho = p(F), fio = { p(F + 0.9), p(TIP) }, desenho = desenho }
end
