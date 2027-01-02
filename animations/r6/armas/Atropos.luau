-- Atropos: a tesoura da fiandeira que corta o fio da vida. Uma lamina branca e uma negra, costuradas com linha acesa; no pino, um
-- carretel; nas argolas, a forma do fundo de uma agulha; e a fita que mede a vida pendurada.
-- A metade branca e a da mao direita (a argola fica na origem). A negra (tinta com a dobradica em PINO) gira no pino: vira a peca
-- "Metade", que as animacoes abrem e fecham. Filho de ModelosArmas (ferramentas em T).

local Neon, Metal, Fabric = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

return function(T)
	local p, at, core, claw, curl, disc, sideways = T.p, T.at, T.core, T.claw, T.curl, T.disc, T.sideways
	local F, AXIS = 2.15, 0.65 -- o pino; a linha do meio da tesoura fechada
	local PINO = CFrame.new(p(F, AXIS))
	local FLAT = V(1, 0, 0)
	local PINK = rgb(255, 44, 138)

	local function desenho(d)
		local gold, old = { rgb(255, 206, 128), Metal }, { rgb(214, 152, 92), Metal }
		local glow = core(PINK)

		-- uma metade: s = 1 a branca (argola embaixo, lamina em cima), s = -1 a negra, espelhada
		local function half(s, main, deep, edge, trim, light)
			local function q(f, y, x) -- y medido da linha do meio, para o lado da lamina
				return p(f, AXIS + y * s, x)
			end
			local function mirrored(list)
				local out = {}
				for i, c in list do
					out[i] = { c[1], AXIS + c[2] * s, c[3] }
				end
				return out
			end
			local function blade(ink, thick, back, cut, opts)
				back, cut = mirrored(back), mirrored(cut)
				d:folha(ink, thick, if s > 0 then back else cut, if s > 0 then cut else back, opts)
			end
			local SIDE = 0.075 * s -- as laminas passam uma do lado da outra
			d.giro = CFrame.new(SIDE, 0, 0)
			local BACK = { { 2.05, 0.1 }, { 2.3, 0.4 }, { 2.66, 0.74, true }, { 2.76, 0.6, true }, { 3.4, 0.84 }, { 3.96, 0.86, true }, { 4.02, 0.74, true }, { 4.6, 0.7 }, { 5.4, 0.42 }, { 6.2, 0.14 }, { 6.75, -0.02 } }
			local CUT = { { 2.05, -0.16 }, { 2.5, -0.1 } }
			for i = 0, 8 do -- dentes de tesoura de picotar
				table.insert(CUT, { 2.62 + i * 0.2, 0.05, true })
				table.insert(CUT, { 2.72 + i * 0.2, -0.09, true })
			end
			for _, c in { { 4.44, -0.04 }, { 5.6, -0.045 }, { 6.75, -0.02 } } do
				table.insert(CUT, c)
			end
			blade(edge, 0.13, BACK, CUT, { chanfro = 0.22, passos = 46, tom = function(_, v)
				return 0.74 + 0.26 * (if s > 0 then 1 - v else v)
			end })
			-- a cor da metade cobre as costas da lamina e deixa o aco aparecer no fio
			blade(main, 0.17, BACK, { { 2.05, 0 }, { 2.5, 0.1 }, { 3.3, 0.26 }, { 4.3, 0.26 }, { 5.4, 0.16 }, { 6, 0.1 }, { 6.4, 0.06 } }, { chanfro = 0.07, passos = 46, tom = function(f, v)
				return 0.8 + 0.2 * math.abs(2 * v - 1) - 0.12 * (1 - f) * (if s > 0 then 0 else 1)
			end })
			-- friso de ouro entre as duas cores, e a costura acesa nas duas faces
			for face = -1, 1, 2 do
				local list = {}
				for i, c in { { 2.5, 0.13 }, { 3.3, 0.28 }, { 4.3, 0.28 }, { 5.4, 0.18 }, { 6.05, 0.11 } } do
					list[i] = q(c[1], c[2], 0.084 * face)
				end
				d:tubo(trim, list, { 0.03, 0.04, 0.038, 0.028, 0.006 }, { lados = 6, passo = 5 })
				for i = 0, 9 do -- pontos de costura: um X a cada tres, os outros inclinados
					local f = 3.34 + i * 0.25
					local k = i / 9
					local mid, size = 0.54 - 0.06 * k - 0.2 * k * k, 0.115 * (1 - 0.6 * k)
					d:tubo(light, { q(f - size * 0.8, mid - size, 0.09 * face), q(f + size * 0.8, mid + size, 0.09 * face) }, 0.024 * (1 - 0.3 * k), { lados = 5, passo = 1 })
					if i % 3 == 0 then
						d:tubo(light, { q(f - size * 0.8, mid + size, 0.09 * face), q(f + size * 0.8, mid - size, 0.09 * face) }, 0.024 * (1 - 0.3 * k), { lados = 5, passo = 1 })
					end
				end
				-- arabesco de ouro na raiz
				d.giro = CFrame.new(SIDE + 0.086 * face, 0, 0)
				curl(d, trim, 2.56, AXIS + 0.3 * s, 24 * s, s, 0.62, 0.03)
				curl(d, trim, 2.62, AXIS + 0.26 * s, 4 * s, -s, 0.5, 0.026)
				d.giro = CFrame.new(SIDE, 0, 0)
			end
			-- asas de ouro nas costas da lamina
			claw(d, trim, q(2.62, 0.6), q(2.86, 1.06), q(3.36, 1.34), 0.12, 0.5)
			claw(d, trim, q(2.46, 0.48), q(2.52, 0.98), q(2.84, 1.34), 0.105, 0.5)
			claw(d, trim, q(2.32, 0.38), q(2.22, 0.78), q(2.36, 1.14), 0.085, 0.5)
			curl(d, trim, 2.26, AXIS + 0.32 * s, if s > 0 then 140 else -140, s, 0.62, 0.055)

			-- o braco: da lamina, pelo pino, ate a argola do outro lado
			d:tubo(main, { q(2.5, 0.2), q(2.15, 0.02), q(1.72, -0.2), q(1.3, -0.3), q(0.98, -0.46), q(0.74, -0.58) }, { 0.15, 0.19, 0.125, 0.1, 0.11, 0.13 }, { lados = 14, passo = 6, chato = 0.8, cima = FLAT })
			d:tubo(trim, { q(1.9, 0.02, 0.1 * s), q(1.66, -0.13, 0.12 * s), q(1.3, -0.22, 0.1 * s), q(0.94, -0.4, 0.1 * s) }, { 0.01, 0.035, 0.03, 0.008 }, { lados = 7, passo = 5 })
			for _, c in { { 1.46, -0.265, 0.128 }, { 1.12, -0.385, 0.128 } } do
				d:tubo(trim, { q(c[1] - 0.05, c[2] - 0.02), q(c[1] + 0.05, c[2] + 0.02) }, c[3], { lados = 14, passo = 1, chato = 0.86, cima = FLAT })
			end
			curl(d, trim, 1.42, AXIS - 0.34 * s, if s > 0 then -140 else 140, -s, 0.42, 0.04)

			-- argola: o fundo de uma agulha, comprida, com a ponta de tras afiada
			local ring, thick, inner = {}, {}, {}
			for i = 0, 28 do
				local a = i / 28 * TAU
				local c, k = math.cos(a), math.sin(a)
				local long = if c > 0 then 0.76 else 0.84 + 0.2 * (-c) ^ 8
				local wide = 0.6 * (1 - 0.16 * c)
				ring[i + 1] = q(c * long, -AXIS + k * wide)
				inner[i + 1] = q(c * (long - 0.1), -AXIS + k * (wide - 0.1))
				thick[i + 1] = 0.115 + 0.035 * c * c + 0.02 * math.max(0, -k)
			end
			d:tubo(main, ring, thick, { lados = 14, passo = 3, chato = 0.86, cima = FLAT, tom = function(t)
				return 0.84 + 0.16 * math.sin(t * TAU * 2) ^ 2
			end })
			d:tubo(trim, inner, 0.04, { lados = 6, passo = 2 })
			-- renda de ouro em volta do lado de fora: arcos pequenos, com uma conta em cada emenda
			local function rim(a, more)
				local c, k = math.cos(a), math.sin(a)
				local long = if c > 0 then 0.76 else 0.84 + 0.2 * (-c) ^ 8
				return q(c * (long + more), -AXIS + k * (0.6 * (1 - 0.16 * c) + more))
			end
			local STEP = 17
			for i = 0, 10 do
				local from = math.rad(146 + i * STEP)
				local arch = {}
				for j = 0, 4 do
					arch[j + 1] = rim(from + math.rad(STEP) * j / 4, 0.08 + 0.17 * math.sin(j / 4 * PI) ^ 0.7)
				end
				d:tubo(trim, arch, 0.026, { lados = 5, passo = 3 })
				d:bola(trim, CFrame.new(rim(from + math.rad(STEP) / 2, 0.3)), 0.085, nil, 0.6)
			end
			-- uma joia acesa onde o braco encontra a argola
			d:bola(light, CFrame.new(q(0.72, -0.62)), V(0.34, 0.17, 0.17))
			for face = -1, 1, 2 do
				d:argola(trim, CFrame.new(q(0.72, -0.62, 0.12 * face)) * CFrame.Angles(0, PI / 2, 0), 0.1, 0.03, 18)
			end
			-- tres agulhas saem da renda, como uma coroa; a maior aponta para tras
			for _, n in { { 180, 0.95, 1 }, { 214, 0.74, 0.76 }, { 248, 0.58, 0.56 } } do
				local a = math.rad(n[1])
				local c, k = math.cos(a), math.sin(a)
				local root = V(0, -AXIS + k * 0.66, c * 0.9)
				local tip = n[2] * 1.15
				local function out(r, bend)
					return q(root.Z + c * r - 0.12 * bend, root.Y + k * r - 0.1 * bend)
				end
				d:bola(trim, CFrame.new(out(0.07, 0)), 0.17 * n[3] + 0.08)
				claw(d, edge, out(0.1, 0), out(tip * 0.55, 0.4), out(tip, 1.4), 0.085 * (0.5 + n[3] / 2), 0.62)
			end
			-- linha enrolada no braco, perto da argola
			for i = 0, 4 do
				local f = 0.86 + i * 0.045
				local y = -0.52 + i * 0.022
				d:tubo(if i % 2 == 0 then light else deep, { q(f - 0.012, y - 0.005), q(f + 0.012, y + 0.005) }, 0.145, { lados = 14, passo = 1, chato = 0.86, cima = FLAT })
			end
			d.giro = CFrame.identity
		end
		local function turning(ink) -- pecas da metade que gira
			return { ink[1], ink[2], ink[3], ink[4], PINO }
		end
		local thread = { rgb(214, 30, 112), Fabric }
		half(1, { rgb(246, 238, 232) }, thread, { rgb(222, 222, 234), Metal }, gold, glow)
		half(-1, turning({ rgb(40, 28, 38) }), turning(thread), turning({ rgb(150, 142, 164), Metal }), turning(old), turning(glow))

		-- o carretel no pino: duas tampas de ouro e a linha acesa enrolada no meio
		for s = -1, 1, 2 do
			d.giro = sideways(F, AXIS, s)
			disc(d, gold, { { 0.2, 0.3 }, { 0.22, 0.43 }, { 0.28, 0.45 }, { 0.32, 0.41 }, { 0.33, 0.32 }, { 0.29, 0.29 }, { 0.29, 0.17 }, { 0.36, 0.14 }, { 0.4, 0.07 }, { 0.41, 0 } })
			for i = 0, 7 do -- raios
				local a = i * TAU / 8
				d:bola(old, CFrame.new(p(0.31, math.sin(a) * 0.235, math.cos(a) * 0.235)), 0.085)
			end
			d:argola(glow, at(0.335), 0.15, 0.018, 24)
		end
		d.giro = CFrame.identity
		for i = -3, 3 do
			d:argola(if i % 2 == 0 then glow else thread, CFrame.new(p(F, AXIS, i * 0.056)) * CFrame.Angles(0, PI / 2, 0), 0.33 - 0.012 * math.abs(i), 0.04, 26)
		end
		-- uma agulha espetada no carretel, com a linha saindo do fundo dela
		local silver = { rgb(232, 232, 242), Metal }
		d:tubo(silver, { p(F + 0.62, AXIS + 0.5, -0.3), p(F - 0.1, AXIS - 0.02, -0.44), p(F - 0.66, AXIS - 0.42, -0.5) }, { 0.003, 0.026, 0.03 }, { lados = 7, passo = 3 })
		d:argola(silver, CFrame.new(p(F - 0.74, AXIS - 0.475, -0.51)) * CFrame.Angles(0, PI / 2, 0), 0.07, 0.022, 14)
		d:tubo(glow, { p(F - 0.74, AXIS - 0.5, -0.5), p(F - 0.95, AXIS - 0.3, -0.46), p(F - 0.7, AXIS + 0.1, -0.44), p(F - 0.36, AXIS + 0.28, -0.3), p(F - 0.1, AXIS + 0.3, -0.14) }, 0.014, { lados = 6, passo = 5 })

		-- a fita que mede a vida, numa dobradica do outro lado (no desenho ela pende para o cabo; ArmasVisual a vira para baixo)
		local hinge = CFrame.new(p(F, AXIS, 0.43))
		local function hung(ink)
			return { ink[1], ink[2], ink[3], ink[4], hinge }
		end
		local function tape(v, u)
			return p(F - 1.75 * v, AXIS + (u - 0.5) * 0.24 + 0.07 * math.sin(v * 5), 0.43 + 0.1 * math.sin(v * 7))
		end
		d:pano(hung({ rgb(250, 232, 196), Fabric }), 3, 18, function(u, v)
			return tape(v, u), 0.9 + 0.1 * math.cos(v * 7)
		end, 0.02)
		for i = 1, 12 do
			local v, long = i / 13, if i % 4 == 0 then 0.86 else 0.45
			for _, x in { -0.016, 0.022 } do
				d:tubo(hung(if i % 4 == 0 then glow else { rgb(60, 34, 44) }), { tape(v, 0.04) + V(x, 0, 0), tape(v, long) + V(x, 0.001, 0) }, 0.011, { lados = 5, passo = 1 })
			end
		end
		d:tubo(hung(gold), { tape(1, 0.02), tape(1, 0.98) }, 0.04, { lados = 8, passo = 1 })
	end

	return { bainha = T.onBack(2.95) * CFrame.new(0, -AXIS, 0), cor = rgb(226, 214, 208), brilho = p(F, AXIS), fio = { p(3.3, AXIS), p(6.6, AXIS) }, pino = PINO, desenho = desenho }
end
