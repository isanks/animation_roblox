-- Conjunto da Ordem Branca: placas brancas com cruzes vermelhas de pontas largas, malha preta em gomos, capuz e mascara.
-- Filho de ModelosConjuntos, de onde vem as ferramentas (T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, max, abs, exp = math.sin, math.cos, math.max, math.abs, math.exp

return function(T)
	local volta, domo, dupla, espelho, inteiro = T.volta, T.domo, T.dupla, T.espelho, T.inteiro
	local casco, friso, virado, pluma, faces = T.casco, T.friso, T.virado, T.pluma, T.faces
	local cloth, white, steel = { rgb(30, 29, 36), Fabric }, { rgb(238, 240, 246) }, { rgb(148, 154, 172) }
	local black, red, gem = { rgb(50, 49, 58) }, { rgb(204, 22, 34) }, { rgb(255, 34, 44), Neon, "Nucleo" }
	local linen, blood = { rgb(244, 245, 250), Fabric }, rgb(176, 18, 30)

	-- cruz de pontas largas: meio estreito, bracos que se abrem. `low` alonga o braco de baixo. Pede chanfro bem pequeno:
	-- as pontas sao finas e um chanfro maior que elas se cruza e deixa a placa vazada
	local function cruz(x, y, size, low)
		local out = {}
		for k = 0, 3 do
			local a = k * PI / 2
			local s, c, far = sin(a), cos(a), if k == 2 then (low or 1) else 1
			for _, q in { { 0.12, 0.12 }, { 0.17, 0.5 * far, true }, { 0.46, far }, { 0, far * 0.88 }, { -0.46, far }, { -0.17, 0.5 * far, true } } do
				table.insert(out, { x + (q[1] * c - q[2] * s) * size, y + (q[1] * s + q[2] * c) * size, q[3] })
			end
		end
		return out
	end

	local function ordem()
		local c = T.corpo(table.unpack(T.FULL))
		T.forro(c, cloth, true)
		local t = c.Torso
		local bulge = 0.2 -- o peito e cheio; as costas, quase retas, para a capa passar por cima
		local chest = volta(1.03, 0.53, 0.3, function(u, v)
			return bulge * exp(-((v - 0.44) / 0.48) ^ 2) + 0.05 * max(0, 1 - abs(u) * 1.1) - 0.03 * exp(-((v + 0.5) / 0.26) ^ 2)
		end)
		local function over(h0)
			return T.sobre(chest, h0)
		end
		-- malha preta em gomos, com fios de luz vermelha
		for i = 0, 5 do
			local v = -0.06 - i * 0.13
			casco(t, black, { { v - 0.07, 1.035, 0.53 }, { v - 0.03, 1.07, 0.57 }, { v + 0.03, 1.07, 0.57 }, { v + 0.07, 1.035, 0.53 } }, { passo = 1, quina = 4.5 })
		end
		for _, turn in { 0, PI } do
			bulge = if turn == 0 then 0.2 else 0.03
			virado(t, turn, function()
				for s = -1, 1, 2 do
					t:tubo(gem, { chest(1.3 * s, -0.14, 0.06), chest(0.94 * s, -0.24, 0.07), chest(0.72 * s, -0.5, 0.06) }, { 0.004, 0.02, 0.004 }, { lados = 5, passo = 3 })
					-- placa do flanco, descendo em ponta ate o cinto
					dupla(t, white, steel, espelho({ { 0.02, 0.1 }, { 0.5, 0.06 }, { 0.62, -0.14 }, { 0.44, -0.44 }, { 0.16, -0.62 }, { 0.02, -0.66 } }, s), over(0.03), { grossa = 0.09, chanfro = 0.04, debrum = 0.018 })
					dupla(t, white, steel, espelho({ { 1.5, 0.26 }, { 1.5, -0.06 }, { 1.1, -0.16 }, { 0.8, -0.02 }, { 0.7, 0.2 } }, s), over(0.03), { grossa = 0.09, chanfro = 0.04, debrum = 0.018 })
					-- peito largo e liso
					dupla(t, white, steel, espelho({ { 0.014, 0.97 }, { 0.5, 1 }, { 0.92, 0.94 }, { 1.2, 0.6 }, { 1.36, 0.22 }, { 0.9, 0.04 }, { 0.5, 0.12 }, { 0.014, 0 } }, s), over(0.06), { grossa = 0.15, chanfro = 0.07, debrum = 0.022 })
				end
				t:placa(red, 0.045, cruz(0, 0.5, 0.44, 1.05), { curva = over(0.21), chanfro = 0.004, passo = 0.13 })
				for s = -1, 1, 2 do -- filetes que acompanham a cruz
					t:placa(red, 0.03, espelho({ { 0.62, 0.86 }, { 0.98, 0.8 }, { 1.16, 0.5 }, { 0.94, 0.7 } }, s), { curva = over(0.21), chanfro = 0.01 })
				end
				t:placa(red, 0.04, { { 0, 0.02 }, { 0.12, -0.1 }, { 0.4, -0.06 }, { 0.3, -0.24 }, { 0.12, -0.24 }, { 0.16, -0.44 }, { 0, -0.56 }, { -0.16, -0.44 }, { -0.12, -0.24 }, { -0.3, -0.24 }, { -0.4, -0.06 }, { -0.12, -0.1 } }, { curva = over(0.12), chanfro = 0.014, passo = 0.13 })
			end)
		end
		-- gola de pano branco, caida sobre os ombros
		for i = 0, 4 do
			local r, y = 1.1 - i * 0.09, 0.96 + i * 0.1
			local line, fat = {}, {}
			for k = 0, 12 do
				local a = k / 12 * TAU
				line[k + 1] = V(sin(a) * r, y - (0.3 - i * 0.06) * max(0, cos(a)) ^ 2 + 0.05 * sin(a * 2 + i * 1.3), -cos(a) * (r * 0.72 + 0.1))
				fat[k + 1] = 0.14 + 0.04 * sin(k * 2.1 + i * 1.4)
			end
			t:tubo(linen, line, fat, { lados = 9, passo = 3, tom = function(f)
				return 0.84 + 0.16 * sin(f * 26 + i * 2) ^ 2
			end })
		end
		-- cinto de aco, placas do quadril e gemas
		casco(t, steel, { { -0.94, 1.06, 0.6 }, { -0.9, 1.12, 0.67 }, { -0.7, 1.12, 0.67 }, { -0.66, 1.06, 0.6 } }, { passo = 1, quina = 5 })
		friso(t, white, -0.68, 1.1, 0.65, 0.035)
		friso(t, white, -0.92, 1.1, 0.65, 0.035)
		local function joia(d, at, size, out)
			T.gema(d, gem, steel, at, size, out)
		end
		joia(t, V(0, -0.8, -0.7), 0.13)
		local hip = volta(1.13, 0.68, 0.3)
		for s = -1, 1, 2 do
			joia(t, V(0.72 * s, -0.8, -0.68), 0.09)
		end
		for _, turn in { 0, PI } do
			virado(t, turn, function()
				for s = -1, 1, 2 do
					local function flare(u, v, h)
						return hip(u, v, h + 0.36 * max(0, -0.84 - v))
					end
					dupla(t, white, steel, espelho({ { 0.5, -0.72 }, { 1.56, -0.68 }, { 1.58, -1.12 }, { 1.24, -1.4 }, { 0.98, -1.14 }, { 0.56, -1.1 } }, s), flare, { grossa = 0.12, chanfro = 0.05, debrum = 0.022 })
					t:placa(red, 0.03, espelho({ { 0.68, -0.88 }, { 1.44, -0.84 }, { 1.24, -1.18 }, { 1.04, -0.98 } }, s), { curva = T.sobre(flare, 0.115), chanfro = 0.01 })
				end
			end)
		end
		-- avental branco com faixas e cruz; atras e dos lados, panos brancos e vermelhos
		for _, turn in { 0, PI } do
			local from = if turn == 0 then -25 else 155
			local at, hinge = T.saia(t, rgb(232, 233, 240), 1, from, from + 50, -0.86, function(u)
				return -2.7 + 0.2 * abs(2 * u - 1)
			end, 31, { abre = 0.16, fundo = 0.74, largo = 1.16, barra = steel, fio = 0.026, dobra = 0.016, volta = true, u = 8, sombra = 0.08, material = Enum.Material.SmoothPlastic })
			for _, x in { 0.05, 0.84 } do
				t:pano({ blood, Fabric, "Pano", nil, hinge, 31 }, 2, 9, function(u, v)
					return at(x + 0.11 * u, 0.03 + 0.95 * v, 0.024), 1 - 0.2 * v
				end, 0.01)
			end
			t:placa({ red[1], nil, "Pano", nil, hinge, 31 }, 0.03, cruz(0, 0, 0.3, 1.5), { curva = function(u, v, h)
				return at(0.5 - u * 0.95, 0.44 - v * 0.55, h + 0.03)
			end, chanfro = 0.003, passo = 0.13 })
		end
		for s = -1, 1, 2 do
			T.saia(t, blood, s, 96, 158, -0.86, function(u)
				return -2.72 + 0.1 * abs(sin(u * PI * 3))
			end, 43 + s, { abre = 0.36, barra = linen, fio = 0.03 })
			local at, hinge = T.saia(t, rgb(232, 233, 240), s, 32, 104, -0.86, function(u)
				return -2.1 - 0.56 * u
			end, 46 + s, { forro = blood, abre = 0.42, largo = 1.16, fundo = 0.71, barra = { blood, Fabric }, fio = 0.05, sombra = 0.12, material = Enum.Material.SmoothPlastic })
			t:pano({ blood, Fabric, "Pano", nil, hinge, 46 + s }, 3, 8, function(u, v)
				return at(0.62 + 0.14 * u, 0.1 + 0.88 * v, 0.024), 1 - 0.2 * v
			end, 0.01)
		end
		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, white, { { 0.02, 0.55, 0.55 }, { 0.16, 0.6, 0.6, 0.02 * s }, { 0.5, 0.62, 0.62, 0.03 * s }, { 0.9, 0.56, 0.56, 0.02 * s }, { 1.05, 0.3, 0.3 } }, { quina = 3 })
			virado(arm, -s * PI / 2, function()
				local low, mid, top = domo(0.63, 0.2, 0.6), domo(0.69, 0.36, 0.62), domo(0.74, 0.54, 0.6)
				local function aba(f, k)
					return function(u, v, h)
						return f(u, v, h + k * max(0, 0.3 - v) ^ 1.3)
					end
				end
				dupla(arm, white, steel, inteiro({ { 0, -0.34 }, { 0.5, -0.16 }, { 1.5, -0.1 }, { 1.52, 0.3 }, { 0.6, 0.4 }, { 0, 0.4 } }, 1.5), aba(low, 0.3), { grossa = 0.09, debrum = 0.022 })
				dupla(arm, white, steel, inteiro({ { 0, -0.14 }, { 0.5, 0.02 }, { 1.5, 0.08 }, { 1.52, 0.5 }, { 0.6, 0.6 }, { 0, 0.6 } }, 1.5), aba(mid, 0.3), { grossa = 0.1, chanfro = 0.04, debrum = 0.022 })
				dupla(arm, white, steel, inteiro({ { 0, 0.08 }, { 0.5, 0.2 }, { 1.5, 0.26 }, { 1.54, 0.8 }, { 1.2, 1.12 }, { 0.5, 1.26 }, { 0, 1.28 } }, 1.54), aba(top, 0.3), { grossa = 0.14, chanfro = 0.06, debrum = 0.026 })
				for k = -1, 1 do -- cruzes: fora, na frente e atras
					arm:placa(red, 0.04, cruz(k * 1.12, 0.68, if k == 0 then 0.42 else 0.34), { curva = T.sobre(aba(top, 0.3), 0.135), chanfro = 0.003, passo = 0.13 })
					arm:placa(red, 0.03, { { k * 1.12, 0.1 }, { k * 1.12 + 0.13, -0.02 }, { k * 1.12, -0.24 }, { k * 1.12 - 0.13, -0.02 } }, { curva = T.sobre(aba(low, 0.3), 0.16), chanfro = 0.01 })
				end
			end)
			for i = 0, 1 do
				friso(arm, black, -0.02 - i * 0.12, 0.5, 0.5, 0.06)
			end
			-- bracal em ponta, com a gema
			casco(arm, white, { { -0.86, 0.53, 0.53 }, { -0.5, 0.58, 0.58 }, { -0.24, 0.55, 0.55 } })
			virado(arm, -s * PI / 2, function()
				faces(arm, white, steel, { { { 0, -0.1, -0.74 }, { 0.36, -0.14, -0.68 }, { 0.68, -0.1, -0.44 }, { 0.64, -0.28, 0.3 } }, { { 0, -0.5, -0.74 }, { 0.32, -0.52, -0.68 }, { 0.63, -0.54, -0.38 }, { 0.61, -0.56, 0.26 } }, { { 0, -0.9, -0.64 }, { 0.3, -0.86, -0.6 }, { 0.58, -0.84, -0.34 }, { 0.56, -0.8, 0.22 } } }, { fio = 0.034 })
				pluma(arm, white, steel, V(0, -0.84, -0.7), V(0, 0.44, -1.06), V(0, 0.1, -1), 0.28, { borda = 0.03, alto = 0.12, barriga = 0.5, dobra = V(0, 0, 0.02) })
				joia(arm, V(0, -0.26, -0.96), 0.1)
				for k = -1, 1, 2 do
					joia(arm, V(0.63 * k, -0.34, -0.02), 0.085, V(k, 0, 0))
				end
			end)
			casco(arm, black, { { -1.06, 0.42, 0.44 }, { -1, 0.53, 0.55 }, { -0.9, 0.56, 0.57 }, { -0.84, 0.54, 0.54 } }, { passo = 2 })
			for i = -1, 1 do
				arm:prisma(steel, { V(0.5 * s, -0.86, i * 0.3), V(0.59 * s, -0.96, i * 0.31), V(0.52 * s, -1.08, i * 0.3) }, { 0.09, 0.085, 0.02 }, 4)
			end
			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			local shin = volta(0.54, 0.54, 0.26, function(u)
				return 0.06 * max(0, 1 - abs(u) * 2.6)
			end)
			dupla(leg, white, steel, inteiro({ { 0, 0.24 }, { 0.4, 0.36 }, { 0.84, 0.3 }, { 0.86, 0.86 }, { 0, 0.9 } }), shin, { grossa = 0.1, chanfro = 0.04, debrum = 0.02 })
			casco(leg, white, { { -0.84, 0.53, 0.56 }, { -0.4, 0.57, 0.59 }, { -0.1, 0.53, 0.55 } })
			faces(leg, white, steel, { { { 0, -0.14, -0.78 }, { 0.3, -0.08, -0.68 }, { 0.6, 0.02, -0.26 }, { 0.58, 0, 0.2 } }, { { 0, -0.56, -0.78 }, { 0.28, -0.5, -0.68 }, { 0.59, -0.42, -0.26 }, { 0.57, -0.4, 0.2 } }, { { 0, -0.94, -0.72 }, { 0.26, -0.8, -0.64 }, { 0.57, -0.74, -0.24 }, { 0.55, -0.72, 0.2 } } }, { fio = 0.036, nervura = true })
			pluma(leg, white, steel, V(0, -0.32, -0.76), V(0, 0.5, -0.84), V(0, 0, -1), 0.3, { borda = 0.032, alto = 0.14, barriga = 0.45, dobra = V(0, 0, -0.06) })
			joia(leg, V(0, 0.06, -0.9), 0.1)
			casco(leg, white, { { -1.01, 0.53, 0.72, 0, -0.17 }, { -0.94, 0.55, 0.74, 0, -0.18 }, { -0.82, 0.54, 0.6, 0, -0.06 }, { -0.76, 0.5, 0.52 } }, { passo = 3 })
			faces(leg, white, steel, { { { 0, -0.74, -0.7 }, { 0.26, -0.8, -0.64 }, { 0.52, -0.92, -0.4 } }, { { 0, -0.96, -1.18 }, { 0.2, -0.98, -0.96 }, { 0.52, -0.99, -0.54 } } }, { fio = 0.03 })
		end
		return c
	end

	-- Capuz e mascara: o pano faz um tunel em volta do rosto; a mascara tem a cruz no nariz e olhos escuros
	local function elmo()
		local c = T.corpo("Head")
		local h = c.Head
		local rows = { { -0.7, 0.26, 0.44, 0.3 }, { -0.46, 0.48, 0.66, 0.5 }, { -0.1, 0.63, 0.74, 0.62 }, { 0.3, 0.65, 0.72, 0.66 }, { 0.56, 0.52, 0.58, 0.56 }, { 0.74, 0.2, 0.24, 0.24 } }
		local at = T.concha(h, black, rows, 2.3, 0.08)
		for s = -1, 1, 2 do
			dupla(h, white, steel, espelho({ { 0.012, 0.02 }, { 0.16, 0.1 }, { 0.5, 0.24 }, { 0.86, 0.3 }, { 0.84, 0.5 }, { 0.4, 0.68 }, { 0.012, 0.7 } }, s), at, { grossa = 0.09, chanfro = 0.035, debrum = 0.016, passo = 0.13 })
			dupla(h, white, steel, espelho({ { 0.012, 0 }, { 0.1, -0.02 }, { 0.2, -0.06 }, { 0.5, 0.02 }, { 0.86, 0.1 }, { 0.8, -0.3 }, { 0.42, -0.5 }, { 0.012, -0.66 } }, s), at, { grossa = 0.09, chanfro = 0.035, debrum = 0.016, passo = 0.13 })
			h:placa(gem, 0.04, espelho({ { 0.2, 0.02 }, { 0.32, 0.08 }, { 0.48, 0.13 }, { 0.44, 0.08 }, { 0.32, 0.03 } }, s), { curva = at, chanfro = 0.008, passo = 0.13 })
			-- bracos da cruz, que se abrem na testa e na face
			h:placa(red, 0.03, espelho({ { 0.02, 0.26 }, { 0.16, 0.24 }, { 0.38, 0.32 }, { 0.36, 0.44 }, { 0.14, 0.38 }, { 0.02, 0.38 } }, s), { curva = T.sobre(at, 0.085), chanfro = 0.01, passo = 0.12 })
			h:placa(red, 0.03, espelho({ { 0.02, -0.2 }, { 0.12, -0.22 }, { 0.3, -0.18 }, { 0.27, -0.33 }, { 0.12, -0.3 }, { 0.02, -0.3 } }, s), { curva = T.sobre(at, 0.085), chanfro = 0.01, passo = 0.12 })
			for i = 0, 1 do
				h:prisma(black, { at((0.36 + i * 0.1) * s, -0.22, 0.09), at((0.3 + i * 0.1) * s, -0.4, 0.09) }, { 0.018, 0.008 }, 4)
			end
		end
		h:placa(red, 0.035, { { -0.06, -0.58 }, { 0.06, -0.58 }, { 0.035, -0.1 }, { 0.05, 0.3 }, { 0.09, 0.64 }, { -0.09, 0.64 }, { -0.05, 0.3 }, { -0.035, -0.1 } }, { curva = T.sobre(at, 0.09), chanfro = 0.012, passo = 0.12 })
		-- o capuz
		local function hood(u, v, grow)
			local a = (u - 0.5) * 2 * 2.55
			local s, k = sin(a), cos(a)
			local size = max(0, cos(v * PI / 2)) ^ 0.62 * (0.9 + 0.1 * math.min(1, v * 5))
			local wave = 0.03 * sin(a * 5 + v * 4) * sin(v * PI) + 0.02 * sin(a * 9 + v * 7)
			local w, high = (0.84 + grow + wave) * size, (0.88 + grow + wave) * size
			local peak = 0.16 * exp(-(a / 0.42) ^ 2) * (1 - v) + 0.1 * exp(-(a / 0.6) ^ 2) * sin(v * PI)
			local front = -0.78 - 0.16 * max(0, k) - 0.1 * max(0, -k) * abs(s)
			return V(s * w * (1 + 0.12 * max(0, -k)), 0.02 + k * high + peak - 0.06 * v, front + (1.7 - front - 0.78) * sin(v * PI / 2) * 0.98)
		end
		h:pano(linen, 30, 14, function(u, v)
			return hood(u, v, 0.03), 0.8 + 0.2 * cos((u - 0.5) * 24 + v * 5) ^ 2
		end, 0.02)
		h:pano({ rgb(150, 24, 34), Fabric }, 26, 8, function(u, v)
			return hood(u, v * 0.7, -0.02), 0.7 - 0.5 * v
		end, 0.01)
		local rim, fat = {}, {}
		for i = 0, 16 do
			rim[i + 1], fat[i + 1] = hood(i / 16, 0, 0.01), 0.05 + 0.012 * sin(i * 2)
		end
		h:tubo(linen, rim, fat, { lados = 8, passo = 2 })
		return c
	end

	-- Manto da Ordem: azul claro por fora, vermelho por dentro, preso por duas cruzes
	local function manto()
		local c = T.corpo("Torso")
		local t = c.Torso
		for s = -1, 1, 2 do -- quatro panos que abracam as costas e se abrem embaixo, com o forro vermelho aparecendo
			for i, q in { { 150, 184, 0.99, -2.95, 0.34 }, { 122, 158, 0.94, -2.8, 0.44 } } do
				T.saia(t, if i == 1 then rgb(196, 208, 238) else rgb(170, 186, 226), s, q[1], q[2], q[3], function(u)
					return q[4] + 0.26 * abs(sin(u * PI * 2 + i + s)) + 0.14 * math.noise(u * 7, i + s * 3.1)
				end, 60 + i * 2 + s, { forro = blood, abre = q[5], largo = 1.06 + i * 0.03, fundo = 0.9 + i * 0.03, dobra = 0.13, dobras = 3, u = 10, v = 12, barra = { blood, Fabric }, fio = 0.03, sombra = 0.34 })
			end
		end
		for s = -1, 1, 2 do
			t:tubo({ rgb(136, 156, 206), Fabric }, { V(0.98 * s, 0.94, 0.7), V(1.06 * s, 1.1, 0.3), V(0.98 * s, 1.02, -0.2), V(0.9 * s, 0.84, -0.66) }, { 0.1, 0.17, 0.15, 0.08 }, { lados = 8 })
			t:prisma(steel, { V(0.9 * s, 0.84, -0.7), V(0.9 * s, 0.84, -0.8) }, { 0.19, 0.15 }, 8)
			T.chapa(t, red, nil, 0.05, cruz(0, 0, 0.13), C(0.9 * s, 0.84, -0.82), { chanfro = 0.002 })
		end
		return c
	end

	return { { "ordem", ordem }, { "elmoordem", elmo }, { "mantoordem", manto } }
end
