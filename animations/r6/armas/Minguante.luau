-- Minguante: foice da mesma noite da armadura Vespera. Uma lamina em lua minguante com as fases acesas no aco, um eclipse no eixo,
-- meia-lua nas costas, panos rasgados e um pingente que balanca. A lamina desce para -Y, como a do machado.
-- Filho de ModelosArmas (ferramentas em T).

local Neon, Metal, Fabric = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

return function(T)
	local p, at, core, claw, ring, turned, wrap, disc, sideways, toward = T.p, T.at, T.core, T.claw, T.ring, T.turned, T.wrap, T.disc, T.sideways, T.toward
	local F = 3.3 -- o eixo da lamina
	local K = 1.26 -- a cabeca inteira (lamina, meia-lua e eclipse) cresce em volta do eixo; a haste nao engrossa
	local TAIL = -2.5 -- onde a haste acaba e comeca o contrapeso
	local FLAT = V(1, 0, 0)

	local function desenho(d)
		local night, deep = { rgb(38, 26, 78) }, { rgb(22, 15, 44) }
		local steel, violet = { rgb(222, 212, 255) }, { rgb(104, 72, 186) }
		local rim, glow = { rgb(150, 128, 214), Metal }, core(rgb(104, 38, 244))
		local function lua(ink, center, from, to, radius, wide, thick, steps) -- meia-lua no plano da lamina
			d:arco(ink, thick, center, from, to, function(t)
				return radius - wide * math.sin(t * PI) ^ 0.8
			end, function()
				return radius
			end, { passos = steps or 24, chanfro = wide * 0.3, costas = wide * 0.16 })
		end

		-- a lamina: r sai do eixo para -Y e y e para a ponta da arma
		d.giro = toward(F, 270)
		local SPINE = { { -0.3, 0.28 }, { 0.3, 0.62 }, { 1.2, 0.92 }, { 2.2, 0.74 }, { 3.1, 0.05 }, { 3.85, -1.2 } }
		local EDGE = { { -0.3, -0.24 }, { 0.3, -0.12 }, { 1.2, 0.04 }, { 2.2, -0.1 }, { 3.05, -0.62 }, { 3.85, -1.2 } }
		local function shift(list, by)
			local out = {}
			for i, q in list do
				out[i] = { q[1], q[2] + by * math.sin(math.clamp((q[1] + 0.3) / 4.15, 0, 1) * PI) ^ 0.5, q[3] }
			end
			return out
		end
		d:folha(steel, 0.13, shift(EDGE, 0.3), shift(EDGE, -0.08), { chanfro = 0.2, passos = 90, tom = function(_, v)
			return 0.72 + 0.28 * (1 - v)
		end })
		d:folha(night, 0.22, SPINE, shift(EDGE, 0.22), { chanfro = 0.09, passos = 90, tom = function(f, v)
			return 0.7 + 0.3 * v * (1 - 0.4 * f)
		end })
		-- a luz corre entre o aco e a noite
		local line = shift(EDGE, 0.25)
		for s = -1, 1, 2 do
			local list = {}
			for i, q in line do
				list[i] = p(q[1], q[2], (0.116 - 0.016 * i) * s)
			end
			d:tubo(glow, list, { 0.022, 0.03, 0.036, 0.032, 0.022, 0.004 }, { lados = 6, passo = 8 })
		end
		-- espinhos no dorso, virados para a ponta
		for i, q in { { 0.6, 0.76, 0.38 }, { 1.36, 0.93, 0.5 }, { 2.16, 0.74, 0.42 } } do
			local r, y, long = q[1], q[2], q[3]
			claw(d, if i == 2 then steel else violet, p(r - 0.2, y - 0.08), p(r + 0.02, y + long * 0.62), p(r + 0.34, y + long), 0.14, 0.42)
		end
		-- as fases da lua, do eixo para a ponta: nova, crescente, meia, cheia
		for i, q in { { 0.5, 0.39, 0.13 }, { 1.04, 0.56, 0.155 }, { 1.66, 0.58, 0.175 }, { 2.3, 0.4, 0.195 } } do
			local center, radius = p(q[1], q[2]), q[3]
			for s = -1, 1, 2 do
				d:argola(rim, CFrame.new(center + V(0.112 * s, 0, 0)) * CFrame.Angles(0, PI / 2, 0), radius, 0.022, 20)
			end
			if i == 4 then
				d:bola(glow, CFrame.new(center), V(0.36, radius * 1.7, radius * 1.7))
			elseif i > 1 then
				lua(glow, center, -90, 90, radius * 0.84, radius * (if i == 2 then 0.42 else 0.8), 0.27, 14)
			end
		end

		-- meia-lua nas costas da lamina, com um fio aceso por dentro
		d.giro = CFrame.identity
		lua(violet, p(F + 0.05, 0.1), 8, 168, 1.02, 0.34, 0.17, 44)
		lua(steel, p(F + 0.05, 0.1), 14, 162, 1.07, 0.13, 0.11, 44)
		for s = -1, 1, 2 do
			local list, radii = {}, {}
			for i = 0, 16 do
				local t = i / 16
				local a, r = math.rad(20 + 136 * t), 1.01 - 0.3 * math.sin(t * PI) ^ 0.8
				list[i + 1], radii[i + 1] = p(F + 0.05 + math.cos(a) * r, 0.1 + math.sin(a) * r, 0.05 * s), 0.008 + 0.018 * math.sin(t * PI)
			end
			d:tubo(glow, list, radii, { lados = 6, passo = 2 })
		end
		for _, a in { 62, 112 } do -- presa por duas garras
			local c, k = math.cos(math.rad(a)), math.sin(math.rad(a))
			d:tubo(rim, { p(F + c * 0.25, k * 0.25), p(F + c * 0.5 + 0.03, k * 0.5), p(F + c * 0.8 + 0.05, 0.1 + k * 0.7) }, { 0.1, 0.055, 0.08 }, { lados = 9, chato = 0.7, cima = FLAT, passo = 5 })
		end

		-- o eclipse: disco negro com a coroa acesa em volta
		for s = -1, 1, 2 do
			d.giro = sideways(F, 0, s)
			disc(d, violet, { { 0, 0.4 }, { 0.12, 0.4 }, { 0.19, 0.35 }, { 0.19, 0.28 }, { 0.14, 0.26 }, { 0.14, 0 } })
			d:argola(glow, at(0.17), 0.235, 0.034, 30)
			d:bola({ rgb(8, 5, 18) }, at(0.15), V(0.4, 0.4, 0.2))
			for i = 0, 11 do -- a coroa: raios de tamanhos diferentes
				local a, long = i * TAU / 12 + 0.13, if i % 3 == 0 then 0.52 elseif i % 3 == 1 then 0.42 else 0.46
				local c, k = math.cos(a), math.sin(a)
				claw(d, rim, p(0.16, k * 0.33, c * 0.33), p(0.17, k * 0.4, c * 0.4), p(0.12, k * long, c * long), 0.05)
			end
		end
		d.giro = CFrame.identity
		-- ate aqui so a cabeca foi desenhada
		local O = p(F)
		for _, group in d.ordem do
			for i, q in group.points do
				group.points[i] = O + (q - O) * V(1.1, K, K)
			end
		end

		-- a haste: laca escura, um pouco torta, com dois fios em espiral perto da cabeca
		local function bend(f)
			return 0.08 * math.sin((f - TAIL) / (F - TAIL) * TAU)
		end
		local list, radii = {}, {}
		for i = 0, 14 do
			local f = F - 0.2 + (TAIL - F) * i / 14
			list[i + 1], radii[i + 1] = p(f, bend(f) * math.clamp((math.abs(f) - 1) / 0.5, 0, 1)), 0.098 + 0.014 * math.cos(i * 1.3)
		end
		d:tubo(deep, list, radii, { lados = 14, passo = 3, tom = function(t)
			return 0.82 + 0.18 * math.sin(t * 70) ^ 2
		end })
		for s = 0, 1 do
			local turn = {}
			for i = 0, 30 do
				local a, f = i * 0.46 + s * PI, 1.4 + i * 0.042
				turn[i + 1] = p(f, bend(f) + math.cos(a) * 0.106, math.sin(a) * 0.106)
			end
			d:tubo(if s == 0 then rim else glow, turn, if s == 0 then 0.02 else 0.014, { lados = 6, passo = 2 })
		end
		turned(d, violet, { { F - 0.36, 0.13 }, { F - 0.44, 0.22 }, { F - 0.58, 0.23 }, { F - 0.7, 0.16 }, { F - 0.8, 0.13 } }, 18)
		for _, f in { 1.34, 1.06, -1.16, -1.9 } do
			ring(d, rim, f, 0.118, 0.034)
		end
		wrap(d, { rgb(74, 46, 140), Fabric }, 1.02, -1.12, 0.118, 15)
		-- contrapeso: uma lua pequena e a ponta
		turned(d, violet, { { TAIL + 0.2, 0.1 }, { TAIL + 0.12, 0.17 }, { TAIL + 0.02, 0.18 }, { TAIL - 0.1, 0.1 } }, 16)
		lua(steel, p(TAIL - 0.3, 0), 20, 340, 0.3, 0.17, 0.11, 30)
		d:bola(glow, p(TAIL - 0.3), 0.19)
		claw(d, rim, p(TAIL - 0.06), p(TAIL - 0.56), p(TAIL - 0.84), 0.1, 0.6)

		-- panos rasgados no pescoco da arma
		for s = -1, 1, 2 do
			d:pano({ if s > 0 then rgb(96, 46, 176) else rgb(60, 30, 122), Fabric }, 4, 14, function(u, v)
				local torn = 0.14 * math.abs(math.sin(u * 7 + s))
				return p(F - 0.56 - v * (1.5 + 0.3 * s - torn), (0.12 + 0.2 * v + 0.08 * math.sin(v * 7 + s)) * (if s > 0 then 1 else 0.6) + (u - 0.5) * 0.26 * (1 - v * 0.55), 0.12 * s * (1 + 0.8 * math.sin(v * 5))), 0.66 + 0.34 * math.cos(v * 9 + u * 3)
			end, 0.02)
		end
		-- pingente: corrente, lua de prata e uma gota de luz, numa dobradica
		local hinge = CFrame.new(p(F - 0.52, 0.22))
		local function hung(ink)
			return { ink[1], ink[2], ink[3], ink[4], hinge }
		end
		for i = 0, 4 do
			d:argola(hung(rim), CFrame.new(p(F - 0.56 - i * 0.085, 0.22)) * (if i % 2 == 0 then CFrame.Angles(0, PI / 2, 0) else CFrame.Angles(PI / 2, 0, 0)), 0.05, 0.014, 12)
		end
		lua(hung(steel), p(F - 1.15, 0.22), 200, 520, 0.19, 0.11, 0.07, 24)
		d:bola(hung(glow), p(F - 1.15, 0.22), 0.1)
	end

	return { bainha = T.onBack(-0.65) * T.FLIP, cor = rgb(38, 26, 78), brilho = p(F), fio = { p(F - 1.2 * K, -3.8 * K), p(F + 0.6 * K, -1.3 * K) }, desenho = desenho }
end
