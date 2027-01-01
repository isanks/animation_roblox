-- Conjunto da Meia-Noite: placas negras em V com aco escuro na borda, cachecol roxo, cintos cruzados e abas de casaco.
-- Filho de ModelosConjuntos, de onde vem as ferramentas (T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, max, abs = math.sin, math.cos, math.max, math.abs

return function(T)
	local volta, dupla, espelho, inteiro, casco, friso, virado = T.volta, T.dupla, T.espelho, T.inteiro, T.casco, T.friso, T.virado
	local cloth, black, deep = { rgb(26, 24, 31), Fabric }, { rgb(56, 54, 64) }, { rgb(36, 34, 42) }
	local steel, leather = { rgb(112, 103, 112) }, { rgb(62, 50, 54) }
	local glow, purple, dark = { rgb(104, 36, 226), Neon, "Nucleo" }, rgb(96, 58, 160), rgb(42, 39, 50)

	local function sombra()
		local c = T.corpo(table.unpack(T.FULL))
		T.forro(c, cloth, true)
		local t = c.Torso
		local chest = volta(1.03, 0.53, 0.3, function(u, v)
			return 0.15 * math.exp(-((v - 0.56) / 0.46) ^ 2) + 0.05 * max(0, 1 - abs(u) * 1.2) - 0.02 * math.exp(-((v + 0.45) / 0.3) ^ 2)
		end)
		local function over(h0)
			return T.sobre(chest, h0)
		end
		for s = -1, 1, 2 do
			-- costelas, peito de baixo e peito de cima, um por cima do outro
			for i = 0, 2 do
				local v = -0.1 - i * 0.2
				dupla(t, deep, steel, espelho({ { 0.72, v }, { 1.3, v + 0.2 }, { 1.34, v - 0.02 }, { 0.84, v - 0.2 } }, s), chest, { grossa = 0.08, debrum = 0.022 })
			end
			dupla(t, deep, steel, espelho({ { 0.03, 0.34 }, { 0.5, 0.2 }, { 0.94, 0.14 }, { 1.28, 0.26 }, { 1.2, -0.02 }, { 0.68, -0.16 }, { 0.03, 0.04 } }, s), over(0.02), { grossa = 0.11, debrum = 0.03 })
			dupla(t, black, steel, espelho({ { 0.03, 0.84 }, { 0.3, 0.98 }, { 0.86, 1 }, { 1.14, 0.66 }, { 1.3, 0.36 }, { 0.92, 0.22 }, { 0.48, 0.26 }, { 0.03, 0.44 } }, s), over(0.04), { grossa = 0.14, chanfro = 0.07, debrum = 0.04 })
			t:placa(glow, 0.03, espelho({ { 0.5, 0.5 }, { 0.98, 0.68 }, { 1.12, 0.56 }, { 0.8, 0.42 } }, s), { curva = over(0.17), chanfro = 0.01 })
		end
		for i = 0, 4 do -- abdomen em V
			local v, w = 0.04 - i * 0.155, 0.62 - i * 0.035
			dupla(t, if i % 2 == 0 then black else deep, steel, inteiro({ { 0, v - 0.1 }, { w * 0.5, v }, { w, v + 0.06 }, { w + 0.05, v - 0.1 }, { w * 0.5, v - 0.16 }, { 0, v - 0.28 } }), over(0.03 - i * 0.006), { grossa = 0.08, debrum = 0.016 })
		end
		virado(t, PI, function()
			for s = -1, 1, 2 do
				dupla(t, black, steel, espelho({ { 0.14, 0.94 }, { 0.86, 0.98 }, { 1.24, 0.4 }, { 0.9, 0.06 }, { 0.5, 0.2 }, { 0.14, -0.1 } }, s), chest, { grossa = 0.12, chanfro = 0.05, debrum = 0.035 })
				dupla(t, deep, steel, espelho({ { 0.2, -0.1 }, { 0.6, 0.1 }, { 1.24, 0 }, { 1.1, -0.4 }, { 0.2, -0.5 } }, s), chest, { grossa = 0.08, debrum = 0.025 })
			end
			for i = 0, 5 do
				local v = 0.84 - i * 0.27
				t:prisma(if i % 2 == 0 then steel else black, { chest(0, v + 0.17, 0.04), chest(0, v, 0.13), chest(0, v - 0.14, 0.05) }, { 0.05, 0.1, 0.03 }, 4)
			end
		end)
		-- correia atravessada no peito
		t:placa(leather, 0.05, { { 0.46, 1 }, { 0.64, 1.02 }, { 1.3, 0.02 }, { 1.2, -0.12 } }, { curva = over(0.18), chanfro = 0.015 })
		t:prisma(steel, { chest(0.86, 0.52, 0.2), chest(0.86, 0.52, 0.28) }, { 0.13, 0.1 }, 4, 0.5)
		-- cachecol: voltas grossas que sobem ate o queixo e caem na frente
		local wool = { purple, Fabric }
		for i = 0, 4 do
			local r, y = 1.02 - i * 0.08, 0.96 + i * 0.1
			local line, fat = {}, {}
			for k = 0, 12 do
				local a = k / 12 * TAU
				line[k + 1] = V(sin(a) * r, y - (0.34 - i * 0.07) * max(0, cos(a)) ^ 2 + 0.06 * sin(a * 2 + i * 1.7) + 0.05 * max(0, -cos(a)), -cos(a) * (r * 0.74 + 0.1))
				fat[k + 1] = 0.15 + 0.04 * sin(k * 1.9 + i)
			end
			t:tubo(wool, line, fat, { lados = 9, passo = 3, tom = function(f)
				return 0.62 + 0.38 * sin(f * 30 + i * 2) ^ 2
			end })
		end
		T.faixa(t, purple, 0.78, 1.16, 0.94, -0.36, -0.74, 21, { u = 4, v = 9, corte = function(u)
			return 0.5 * (1 - u)
		end, sai = 0.02, dobra = 0.03 })
		T.faixa(t, purple, 0.24, 0.74, 1, -0.94, 0.76, 22, { u = 4, v = 9, corte = T.ponta(0.34), sai = 0.5, lombo = 0.12 })
		T.faixa(t, purple, -0.34, 0.16, 1, -0.5, 0.78, 23, { u = 4, v = 9, corte = T.ponta(0.28), sai = 0.44, lombo = 0.12 })
		-- cintos cruzados, com fivelas e a estrela de aco
		local hip = volta(1.1, 0.63, 0.3)
		for i, q in { { -0.58, 0.1, 0.085 }, { -0.76, -0.12, 0.1 }, { -0.66, -0.05, 0.06 } } do
			local old = t.giro
			t.giro = old * C(0, q[1], 0) * CFrame.Angles(0, 0, q[2])
			casco(t, leather, { { -q[3], 1.06, 0.6 }, { -q[3] + 0.02, 1.1 + i * 0.014, 0.65 + i * 0.014 }, { q[3] - 0.02, 1.1 + i * 0.014, 0.65 + i * 0.014 }, { q[3], 1.06, 0.6 } }, { passo = 1, quina = 5 })
			t.giro = old
		end
		local star = {}
		for i = 0, 7 do
			local a, r = i / 8 * TAU, if i % 2 == 0 then (if i % 4 == 2 then 0.36 else 0.29) else 0.13
			star[i + 1] = { cos(a) * r, sin(a) * r }
		end
		T.chapa(t, steel, nil, 0.14, star, C(0, -0.66, -0.78), { chanfro = 0.06 })
		t:prisma(glow, { V(0, -0.66, -0.82), V(0, -0.66, -0.9) }, { 0.07, 0.02 }, 4)
		for _, q in { { 0.58, -0.53, 0.1 }, { -0.62, -0.66, 0.1 }, { 0.86, -0.87, -0.12 }, { -0.84, -0.66, -0.12 } } do
			local old = t.giro
			t.giro = old * C(hip(q[1], q[2], 0.08)) * CFrame.Angles(0, 0, q[3])
			for _, e in { { -0.12, 0, 0, 0.11 }, { 0.12, 0, 0, 0.11 }, { 0, 0.11, 0.12, 0 }, { 0, -0.11, 0.12, 0 } } do
				t:prisma(steel, { V(e[1] - e[3], e[2] - e[4], 0), V(e[1] + e[3], e[2] + e[4], 0) }, 0.036, 4, 0.5)
			end
			t.giro = old
		end
		-- abas de casaco: quatro camadas de cada lado, abertas na frente, com aco na barra e roxo por dentro
		for s = -1, 1, 2 do
			T.saia(t, dark, s, 158, 184, -0.86, function(u)
				return -2.5 + 0.35 * u
			end, 41 + s, { forro = purple, abre = 0.3, u = 5, barra = steel, fio = 0.026 })
			T.saia(t, dark, s, 104, 164, -0.86, function(u)
				return -2.95 + 0.55 * u + 0.16 * abs(sin(u * PI * 1.5))
			end, 43 + s, { forro = purple, abre = 0.42, barra = steel, fio = 0.03 })
			T.saia(t, dark, s, 54, 122, -0.84, function(u)
				return -2 - 0.95 * u ^ 0.8 + 0.14 * abs(sin(u * PI * 1.5))
			end, 46 + s, { forro = purple, abre = 0.5, largo = 1.17, fundo = 0.72, barra = steel, fio = 0.036 })
			T.saia(t, dark, s, 24, 84, -0.82, function(u)
				return -1.24 - 0.92 * u
			end, 49 + s, { forro = purple, abre = 0.46, largo = 1.2, fundo = 0.74, barra = steel, fio = 0.04, dobra = 0.03 })
			T.saia(t, rgb(52, 48, 58), s, 30, 104, -0.8, function(u)
				return -1.02 - 0.36 * sin(u * PI)
			end, 52 + s, { abre = 0.5, largo = 1.24, fundo = 0.78, barra = steel, fio = 0.034, dobra = 0, v = 4, volta = true })
		end
		-- avental em bico, com a borda de aco e um recorte roxo
		local at, hinge = T.saia(t, dark, 1, -24, 24, -0.8, function(u)
			return -2.04 + 0.66 * abs(2 * u - 1)
		end, 31, { abre = 0.16, fundo = 0.74, largo = 1.16, barra = steel, fio = 0.045, dobra = 0, volta = true, u = 8 })
		t:pano({ purple, Fabric, "Pano", nil, hinge, 31 }, 4, 6, function(u, v)
			return at(0.1 + 0.34 * u, 0.3 + (0.3 + 0.28 * u) * v, 0.03), 1 - 0.3 * v
		end, 0.01)
		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, deep, { { 0.1, 0.54, 0.54 }, { 0.5, 0.58, 0.58, 0.02 * s }, { 0.9, 0.54, 0.54, 0.02 * s }, { 1.04, 0.3, 0.3 } }, { quina = 3.2 })
			virado(arm, -s * PI / 2, function()
				-- ombreira: telhado de faces planas, com a aba virada para fora e uma ponta que sobe; duas folhas embaixo
				T.faces(arm, deep, steel, { { { 0, 0.1, -0.6 }, { 0.44, 0.16, -0.6 }, { 0.68, 0.1, -0.34 }, { 0.68, 0.2, 0.34 } }, { { 0, -0.5, -0.84 }, { 0.4, -0.34, -0.78 }, { 0.72, -0.3, -0.44 }, { 0.7, 0, 0.36 } } }, { fio = 0.045 })
				T.faces(arm, black, steel, { { { 0, 0.5, -0.7 }, { 0.46, 0.54, -0.68 }, { 0.74, 0.46, -0.36 }, { 0.74, 0.6, 0.38 } }, { { 0, -0.2, -1.04 }, { 0.46, -0.04, -0.96 }, { 0.84, -0.06, -0.56 }, { 0.78, 0.26, 0.42 } } }, { fio = 0.055 })
				T.faces(arm, black, steel, {
					{ { 0, 1.3, 0.3 }, { 0.34, 1.36, 0.3 }, { 0.7, 1.14, 0.34 }, { 0.78, 0.86, 0.42 } },
					{ { 0, 1.2, -0.44 }, { 0.38, 1.14, -0.42 }, { 0.78, 0.9, -0.3 }, { 0.84, 0.72, 0.1 } },
					{ { 0, 0.92, -0.8 }, { 0.42, 0.84, -0.76 }, { 0.84, 0.64, -0.48 }, { 0.88, 0.58, 0.16 } },
					{ { 0, 0.5, -0.96 }, { 0.46, 0.46, -0.9 }, { 0.9, 0.4, -0.6 }, { 0.9, 0.5, 0.3 } },
					{ { 0, 0.22, -1.3 }, { 0.5, 0.2, -1.16 }, { 1, 0.14, -0.8 }, { 0.96, 0.46, 0.46 } },
				}, { fio = 0.075 })
				if s > 0 then -- o emblema roxo, so num dos ombros
					for k = -1, 1, 2 do
						arm:faceta(glow, V(0.03 * k, 0.9, -0.83), V(0.34 * k, 0.84, -0.77), V(0.16 * k, 0.66, -0.885), V(0.03 * k, 0.56, -0.95), V(0, 0, -1))
						arm:faceta(glow, V(0.05 * k, 1.16, -0.53), V(0.14 * k, 1.12, -0.53), V(0.5 * k, 0.86, -0.67), V(0.4 * k, 0.9, -0.75), V(0, 0.5, -1))
						arm:faceta(glow, V(0.03 * k, 0.5, -0.97), V(0.1 * k, 0.5, -0.95), V(0.05 * k, 0.2, -1.2), V(0.02 * k, 0.16, -1.25), V(0, 0, -1))
					end
				end
			end)
			for i = 0, 1 do -- correias do braco
				friso(arm, leather, 0.02 - i * 0.14, 0.5, 0.5, 0.045)
			end
			casco(arm, deep, { { -0.84, 0.52, 0.52 }, { -0.5, 0.56, 0.56 }, { -0.2, 0.53, 0.53 } })
			virado(arm, -s * PI / 2, function()
				-- bracal: folha de baixo aberta e a lamina que passa do cotovelo
				T.faces(arm, deep, steel, { { { 0, 0.16, -0.66 }, { 0.4, 0.12, -0.72 }, { 0.76, 0.14, -0.5 }, { 0.68, -0.18, 0.3 } }, { { 0, -0.4, -0.66 }, { 0.36, -0.46, -0.64 }, { 0.64, -0.5, -0.36 }, { 0.62, -0.52, 0.24 } }, { { 0, -0.84, -0.62 }, { 0.3, -0.82, -0.6 }, { 0.6, -0.8, -0.34 }, { 0.58, -0.74, 0.2 } } }, { fio = 0.05 })
				T.faces(arm, black, steel, {
					{ { 0, 0.5, -1.24 }, { 0.03, 0.42, -1.18 }, { 0.05, 0.36, -1.14 } },
					{ { 0, 0.04, -1.02 }, { 0.2, 0.02, -0.92 }, { 0.38, 0.06, -0.78 } },
					{ { 0, -0.24, -0.92 }, { 0.26, -0.22, -0.82 }, { 0.54, -0.16, -0.62 } },
					{ { 0, -0.62, -0.8 }, { 0.18, -0.6, -0.72 }, { 0.34, -0.56, -0.58 } },
					{ { 0, -0.9, -0.7 }, { 0.06, -0.86, -0.68 }, { 0.12, -0.82, -0.64 } },
				}, { fio = 0.06, nervura = true })
			end)
			casco(arm, deep, { { -1.06, 0.42, 0.44 }, { -1, 0.53, 0.55 }, { -0.86, 0.56, 0.57 }, { -0.8, 0.54, 0.54 } }, { passo = 2 })
			for i = -1, 1 do
				arm:prisma(black, { V(0.5 * s, -0.84, i * 0.3), V(0.6 * s, -0.96, i * 0.31), V(0.52 * s, -1.12, i * 0.3) }, { 0.1, 0.09, 0.02 }, 4)
			end
			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			local old = leg.giro
			leg.giro = old * C(0, 0.56, 0) * CFrame.Angles(0, 0, 0.16 * s)
			friso(leg, leather, 0, 0.55, 0.57, 0.06)
			leg.giro = old
			leg:prisma(steel, { V(0.14 * s, 0.58, -0.6), V(0.14 * s, 0.58, -0.68) }, { 0.14, 0.11 }, 4, 0.5)
			casco(leg, deep, { { -0.84, 0.53, 0.55 }, { -0.4, 0.55, 0.57 }, { -0.06, 0.53, 0.54 } })
			-- greva: duas folhas em V, e o joelho em losango por cima
			T.faces(leg, deep, steel, { { { 0, -0.44, -0.66 }, { 0.3, -0.36, -0.62 }, { 0.58, -0.28, -0.24 } }, { { 0, -0.98, -0.72 }, { 0.26, -0.84, -0.64 }, { 0.57, -0.76, -0.24 } } }, { fio = 0.034 })
			T.faces(leg, black, steel, { { { 0, -0.06, -0.72 }, { 0.3, 0, -0.64 }, { 0.58, 0.06, -0.24 } }, { { 0, -0.64, -0.8 }, { 0.28, -0.42, -0.7 }, { 0.6, -0.32, -0.26 } } }, { fio = 0.045, nervura = true })
			T.faces(leg, deep, steel, { { { 0, 0.42, -0.62 }, { 0.3, 0.3, -0.58 }, { 0.5, 0.14, -0.44 } }, { { 0, -0.3, -0.76 }, { 0.26, -0.1, -0.7 }, { 0.5, 0, -0.48 } } }, { fio = 0.04 })
			T.faces(leg, black, steel, {
				{ { 0, 0.5, -0.74 }, { 0.04, 0.44, -0.72 } },
				{ { 0, 0.16, -0.96 }, { 0.3, 0.12, -0.72 } },
				{ { 0, -0.24, -0.78 }, { 0.04, -0.18, -0.76 } },
			}, { fio = 0.055 })
			casco(leg, black, { { -1.01, 0.54, 0.74, 0, -0.18 }, { -0.94, 0.55, 0.74, 0, -0.18 }, { -0.82, 0.54, 0.6, 0, -0.06 }, { -0.76, 0.5, 0.52 } }, { passo = 3 })
			T.faces(leg, black, steel, { { { 0, -0.78, -0.72 }, { 0.26, -0.84, -0.66 }, { 0.5, -0.94, -0.42 } }, { { 0, -0.97, -1.14 }, { 0.2, -0.98, -0.94 }, { 0.5, -0.99, -0.56 } } }, { fio = 0.036 })
		end
		return c
	end

	-- Elmo: liso, em quilha, com fendas roxas em V e duas orelhas altas
	local function elmo()
		local c = T.corpo("Head")
		local h = c.Head
		local rows = { { -0.74, 0.24, 0.42, 0.3 }, { -0.5, 0.48, 0.64, 0.5 }, { -0.1, 0.66, 0.74, 0.66 }, { 0.3, 0.69, 0.74, 0.72 }, { 0.58, 0.56, 0.62, 0.62 }, { 0.78, 0.34, 0.4, 0.42 }, { 0.9, 0.06, 0.1, 0.12 } }
		local at = T.concha(h, deep, rows, 2.3, 0.1)
		for s = -1, 1, 2 do
			-- testa que desce em bico entre os olhos, face e nuca
			dupla(h, black, steel, espelho({ { 0.012, -0.1 }, { 0.14, 0.08 }, { 0.46, 0.22 }, { 0.8, 0.34 }, { 0.84, 0.56 }, { 0.4, 0.74 }, { 0.012, 0.8 } }, s), at, { grossa = 0.09, chanfro = 0.035, debrum = 0.022, passo = 0.13 })
			dupla(h, black, steel, espelho({ { 0.012, -0.24 }, { 0.16, -0.12 }, { 0.5, 0.04 }, { 0.86, 0.14 }, { 0.8, -0.3 }, { 0.42, -0.52 }, { 0.012, -0.7 } }, s), at, { grossa = 0.09, chanfro = 0.035, debrum = 0.022, passo = 0.13 })
			dupla(h, black, steel, espelho({ { 1, 0.5 }, { 1.9, 0.6 }, { 2.04, 0.1 }, { 1.8, -0.5 }, { 1.2, -0.44 }, { 1, -0.1 } }, s), at, { grossa = 0.08, debrum = 0.022, passo = 0.16 })
			-- olho: fenda acesa que sobe para a tempora e segue ate a orelha
			h:placa(glow, 0.05, espelho({ { 0.06, -0.14 }, { 0.2, 0 }, { 0.5, 0.15 }, { 0.84, 0.26 }, { 0.86, 0.2 }, { 0.5, 0.08 }, { 0.2, -0.1 } }, s), { curva = at, chanfro = 0.01, passo = 0.13 })
			h:tubo(glow, { at(0.86 * s, 0.24, 0.05), at(0.92 * s, 0.44, 0.08), at(0.9 * s, 0.6, 0.1) }, { 0.016, 0.02, 0.012 }, { lados = 6 })
			-- orelhas: folha negra por fora, roxa por dentro
			local ear = espelho({ { -0.11, 0 }, { -0.17, 0.4 }, { -0.1, 0.86 }, { 0.12, 1.4 }, { 0.12, 0.7 }, { 0.17, 0.26 }, { 0.12, 0 } }, s)
			local place = C(-0.62 * s, 0.28, -0.1) * CFrame.Angles(0.1, 0.42 * s, 0.1 * s)
			T.chapa(h, black, steel, 0.14, ear, place, { chanfro = 0.055, debrum = 0.028 })
			T.chapa(h, glow, nil, 0.05, espelho({ { -0.08, 0.2 }, { -0.1, 0.44 }, { -0.04, 0.84 }, { 0.06, 1.1 }, { 0.03, 0.66 }, { 0.01, 0.24 } }, s), place * C(0, 0, -0.06), { chanfro = 0.01 })
		end
		-- crista baixa no meio e a quilha do queixo
		h:prisma(steel, { at(0, -0.14, 0.06), at(0, 0.24, 0.1), at(0, 0.6, 0.12), V(0, 0.98, -0.06), V(0, 0.92, 0.3), at(2.07, 0.5, 0.06), at(2.07, 0.1, 0.03) }, { 0.012, 0.045, 0.05, 0.055, 0.05, 0.04, 0.01 }, 4, 0.5)
		h:prisma(steel, { at(0, -0.26, 0.05), at(0, -0.5, 0.08), at(0, -0.72, 0.05) }, { 0.01, 0.036, 0.01 }, 4)
		return c
	end

	return { { "sombra", sombra }, { "elmosombra", elmo } }
end
