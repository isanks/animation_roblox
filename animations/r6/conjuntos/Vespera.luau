-- Conjunto da Vespera: a hora em que a sombra engole a luz. Tudo roxo: placas lisas em curva, um eclipse aceso no peito, uma lua
-- minguante no ombro esquerdo, viseira em meia-lua e uma crina de chama escura. Filho de ModelosConjuntos (ferramentas em T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, max, abs = math.sin, math.cos, math.max, math.abs

return function(T)
	local volta, dupla, espelho, inteiro, casco, friso, virado, pluma = T.volta, T.dupla, T.espelho, T.inteiro, T.casco, T.friso, T.virado, T.pluma
	local under = { rgb(25, 17, 42), Fabric }
	local plate, deep, night = { rgb(72, 40, 142) }, { rgb(46, 27, 96) }, { rgb(25, 17, 48) }
	local rim, glow = { rgb(118, 84, 196) }, { rgb(98, 34, 236), Neon, "Nucleo" }
	local cloth, cloth2, lining = rgb(66, 38, 128), rgb(42, 26, 86), rgb(138, 74, 224)

	-- lua minguante no plano XY de `at`: angulo 0 = -X, 90 = +Y
	local function lua(d, ink, at, from, to, radius, wide, thick)
		local old = d.giro
		d.giro = old * at * CFrame.Angles(0, PI / 2, 0)
		d:arco(ink, thick, V(0, 0, 0), from, to, function(t)
			return radius - wide * sin(t * PI) ^ 0.75
		end, function()
			return radius
		end, { passos = 26, chanfro = wide * 0.3, costas = wide * 0.16 })
		d.giro = old
	end
	-- barra em linguas de fogo: pontas de tamanhos diferentes
	local function linguas(size, n, seed)
		return function(u)
			local k = u * n + seed
			return size * (1 - abs(2 * (k % 1) - 1) ^ 0.7) * (0.6 + 0.4 * sin(math.floor(k) * 2.4 + seed))
		end
	end

	local function vespera()
		local c = T.corpo(table.unpack(T.FULL))
		T.forro(c, under, true)
		local t = c.Torso
		local chest = volta(1.03, 0.53, 0.3, function(u, v)
			return 0.17 * math.exp(-((v - 0.5) / 0.48) ^ 2) + 0.06 * max(0, 1 - abs(u) * 1.1) - 0.03 * math.exp(-((v + 0.45) / 0.3) ^ 2)
		end)
		local function over(h0)
			return T.sobre(chest, h0)
		end
		for s = -1, 1, 2 do
			for i = 0, 3 do -- costelas: penas largas que descem do peito para o lado
				local v = 0.06 - i * 0.19
				dupla(t, if i % 2 == 0 then deep else night, rim, espelho({ { 0.34, v - 0.06 }, { 0.8, v + 0.02, true }, { 1.36, v + 0.24 }, { 1.38, v + 0.02 }, { 0.9, v - 0.17, true }, { 0.4, v - 0.2 } }, s), over(0.02 - i * 0.004), { grossa = 0.08, debrum = 0.018 })
			end
			-- peito: uma asa lisa que nasce no eclipse e cobre o ombro; outra menor por cima
			dupla(t, plate, rim, espelho({ { 0.24, 0.16 }, { 0.2, 0.6 }, { 0.38, 0.9, true }, { 0.8, 1.03 }, { 1.14, 0.84, true }, { 1.36, 0.46 }, { 1.06, 0.24, true }, { 0.62, 0.1, true } }, s), over(0.03), { grossa = 0.14, chanfro = 0.07, debrum = 0.032 })
			dupla(t, deep, rim, espelho({ { 0.34, 0.74 }, { 0.6, 0.98 }, { 1, 0.96, true }, { 1.2, 0.72 }, { 0.84, 0.7, true } }, s), over(0.13), { grossa = 0.1, chanfro = 0.05, debrum = 0.022 })
			-- veios acesos que saem do eclipse
			t:tubo(glow, { chest(0.26 * s, 0.44, 0.17), chest(0.56 * s, 0.34, 0.185), chest(0.94 * s, 0.46, 0.175), chest(1.24 * s, 0.52, 0.16) }, { 0.022, 0.03, 0.022, 0.003 }, { lados = 6, passo = 5 })
			t:tubo(glow, { chest(0.22 * s, 0.24, 0.16), chest(0.5 * s, 0.2, 0.17), chest(0.8 * s, 0.26, 0.17) }, { 0.016, 0.022, 0.003 }, { lados = 6, passo = 4 })
			-- gola: tres petalas abertas de cada lado, acesas por dentro
			for i = 0, 2 do
				local a = 0.62 + i * 0.66
				local from = V(sin(a) * 0.62 * s, 0.9, -cos(a) * 0.5)
				local out = V(sin(a) * s, 0, -cos(a) * 0.8)
				local tip = from + out * (0.42 + 0.1 * i) + V(0, 0.62 + 0.24 * i, 0)
				pluma(t, if i == 1 then deep else plate, rim, from, tip, out - V(0, 0.5, 0), 0.34 - 0.02 * i, { dobra = out * 0.16, raiz = 0.8, barriga = 0.34, alto = 0.07 })
				pluma(t, glow, nil, from + V(0, 0.12, 0) - out * 0.04, from:Lerp(tip, 0.84) - out * 0.05, V(0, 0.5, 0) - out, 0.1, { dobra = out * 0.14, alto = 0.02 })
			end
		end
		for i = 0, 4 do -- abdomen: laminas em gota, cada uma por baixo da de cima
			local v, w = 0.02 - i * 0.16, 0.4 - i * 0.02
			dupla(t, if i % 2 == 0 then plate else deep, rim, inteiro({ { 0, v + 0.06 }, { w * 0.7, v + 0.1, true }, { w, v - 0.02 }, { w * 0.6, v - 0.16, true }, { 0, v - 0.26 } }), over(0.06 - i * 0.008), { grossa = 0.08, debrum = 0.016 })
		end
		-- o eclipse: disco negro com a borda acesa e oito raios, no meio do peito
		local sun = chest(0, 0.46, 0.14)
		for i = 0, 7 do
			local a = i / 8 * TAU
			local long = if i % 2 == 0 then 0.42 else 0.3
			local dir = V(sin(a), cos(a), 0)
			pluma(t, rim, nil, sun + dir * 0.2, sun + dir * long + V(0, 0, 0.03), V(0, 0, -1), 0.07, { raiz = 0.9, barriga = 0.2, alto = 0.04 })
		end
		t:argola(glow, C(sun + V(0, 0, -0.05)), 0.215, 0.036, 28)
		t:prisma(night, { sun + V(0, 0, 0.06), sun + V(0, 0, -0.05), sun + V(0, 0, -0.1), sun + V(0, 0, -0.12) }, { 0.21, 0.21, 0.14, 0.02 }, 18)
		virado(t, PI, function()
			for s = -1, 1, 2 do
				dupla(t, plate, rim, espelho({ { 0.1, 0.96 }, { 0.7, 1.02, true }, { 1.2, 0.72 }, { 1.24, 0.3, true }, { 0.7, 0.1, true }, { 0.1, -0.1 } }, s), chest, { grossa = 0.12, chanfro = 0.06, debrum = 0.03 })
				for i = 0, 1 do
					local v = 0 - i * 0.26
					dupla(t, if i == 0 then deep else night, rim, espelho({ { 0.1, v - 0.1 }, { 0.7, v + 0.1, true }, { 1.3, v + 0.12 }, { 1.2, v - 0.18, true }, { 0.1, v - 0.38 } }, s), chest, { grossa = 0.08, debrum = 0.018 })
				end
			end
			for i = 0, 5 do -- espinha de chamas baixas
				local v = 0.86 - i * 0.27
				pluma(t, if i % 2 == 0 then rim else plate, nil, chest(0, v + 0.16, 0.08), chest(0, v - 0.16, 0.2 - i * 0.015), chest(0, v, 1) - chest(0, v, 0), 0.1 - i * 0.008, { alto = 0.07 })
			end
		end)
		-- cinto com uma lua deitada na fivela
		casco(t, night, { { -0.9, 1.07, 0.6 }, { -0.86, 1.12, 0.66 }, { -0.66, 1.1, 0.65 }, { -0.62, 1.05, 0.59 } }, { passo = 1, quina = 5 })
		friso(t, rim, -0.64, 1.08, 0.63, 0.022)
		friso(t, rim, -0.88, 1.09, 0.64, 0.022)
		lua(t, rim, C(0, -0.68, -0.76), 185, 355, 0.34, 0.15, 0.1)
		t:prisma(glow, { V(0, -0.72, -0.72), V(0, -0.72, -0.84) }, { 0.1, 0.03 }, 6)
		-- saiote: panos em camadas com a barra em linguas de fogo; escarcelas lisas por cima
		for s = -1, 1, 2 do
			T.saia(t, cloth2, s, 120, 184, -0.84, function(u)
				return -2.75 + linguas(0.7, 2.6, 0.3)(u)
			end, 41 + s, { forro = lining, abre = 0.36, u = 14, v = 8, dobras = 2 })
			T.saia(t, cloth, s, 66, 138, -0.84, function(u)
				return -2.5 + linguas(0.62, 2.4, 0.9)(u)
			end, 44 + s, { forro = lining, abre = 0.46, largo = 1.17, fundo = 0.71, u = 14, v = 8, dobras = 2 })
			T.saia(t, cloth2, s, 30, 84, -0.84, function(u)
				return -2.05 + linguas(0.5, 1.8, 0.6)(u)
			end, 47 + s, { forro = lining, abre = 0.44, largo = 1.19, fundo = 0.74, u = 12, v = 8, dobras = 2 })
			local hip = volta(1.13, 0.68, 0.34)
			for i = 2, 0, -1 do
				local v = -0.76 - i * 0.2
				dupla(t, if i % 2 == 0 then plate else deep, rim, espelho({ { 0.42 + 0.06 * i, v }, { 1, v + 0.05, true }, { 1.66, v }, { 1.72, v - 0.26 }, { 1.14, v - 0.5, true }, { 0.56 + 0.08 * i, v - 0.26 } }, s), function(u, y, h)
					return hip(u, y, h + 0.34 * (-0.72 - y) - i * 0.035)
				end, { grossa = 0.09, debrum = 0.024 })
			end
		end
		local at, hinge = T.saia(t, cloth, 1, -20, 20, -0.82, function(u)
			return -2.5 + 0.8 * abs(2 * u - 1) ^ 1.3
		end, 31, { abre = 0.14, fundo = 0.76, largo = 1.16, barra = rim, fio = 0.028, dobra = 0, volta = true, u = 8 })
		T.veios(t, glow, at, hinge, 31, { { { 0.5, 0.2 }, { 0.46, 0.45 }, { 0.5, 0.86 } }, { { 0.5, 0.36 }, { 0.3, 0.5 }, { 0.3, 0.66 } }, { { 0.5, 0.36 }, { 0.7, 0.5 }, { 0.7, 0.66 } } }, 0.02)

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, night, { { 0.1, 0.54, 0.54 }, { 0.5, 0.58, 0.58, 0.02 * s }, { 0.9, 0.54, 0.54, 0.02 * s }, { 1.04, 0.3, 0.3 } }, { quina = 3.2 })
			-- ombreira: cupula lisa em tres folhas
			for i = 2, 0, -1 do
				local w, y = 0.76 - i * 0.05, 0.66 - i * 0.23
				casco(arm, if i == 1 then night else deep, { { y - 0.16, w, w, 0.08 * s }, { y + 0.08, w, w, 0.08 * s }, { y + 0.36, w * 0.84, w * 0.84, 0.05 * s }, { y + 0.54, w * 0.44, w * 0.44, 0.02 * s }, { y + 0.58, 0.05, 0.05 } }, { quina = 2.5 })
				casco(arm, rim, { { y - 0.18, w, w, 0.08 * s }, { y - 0.15, w + 0.028, w + 0.028, 0.08 * s }, { y - 0.12, w, w, 0.08 * s } }, { quina = 2.5, passo = 2 })
			end
			if s < 0 then -- a lua minguante, com o fio aceso por dentro
				lua(arm, rim, C(0.02, 0.8, -0.12), -108, 74, 1.12, 0.4, 0.2)
				lua(arm, glow, C(0.02, 0.8, -0.12), -84, 50, 0.79, 0.07, 0.1)
				lua(arm, plate, C(0.02, 0.8, -0.24), -84, 52, 1.02, 0.24, 0.1)
			else -- tres penas viradas para tras
				for i = 0, 2 do
					local from = V(0.5 + 0.12 * i, 1.12 - 0.3 * i, 0.06)
					pluma(arm, if i == 1 then deep else plate, rim, from, from + V(0.5 + 0.08 * i, 0.74 - 0.34 * i, 0.34), V(0.4, 0.5, -0.8), 0.2, { dobra = V(0.2, -0.06, 0), alto = 0.08, raiz = 0.8 })
				end
				arm:tubo(glow, { V(0.3, 1.2, -0.42), V(0.66, 0.96, -0.5), V(0.86, 0.6, -0.42) }, { 0.004, 0.03, 0.004 }, { lados = 6, passo = 5 })
			end
			for i = 0, 1 do
				friso(arm, if i == 0 then night else deep, 0.04 - i * 0.14, 0.51, 0.51, 0.04)
			end
			casco(arm, night, { { -0.9, 0.5, 0.5 }, { -0.7, 0.55, 0.55 }, { -0.3, 0.57, 0.57 }, { -0.16, 0.52, 0.52 } })
			virado(arm, -s * PI / 2, function()
				-- bracal: folha em gota e a barbatana do cotovelo
				local wrist = volta(0.56, 0.56, 0.26)
				dupla(arm, plate, rim, inteiro({ { 0, 0.12 }, { 0.34, -0.06, true }, { 0.6, -0.3 }, { 0.5, -0.66, true }, { 0, -0.96 } }), T.sobre(wrist, 0.03), { grossa = 0.12, chanfro = 0.06, debrum = 0.028 })
				arm:tubo(glow, { wrist(0, -0.1, 0.16), wrist(0.04, -0.44, 0.17), wrist(0, -0.82, 0.15) }, { 0.004, 0.034, 0.004 }, { lados = 6, passo = 5 })
				for i = 0, 1 do
					pluma(arm, if i == 0 then plate else deep, rim, V(0, -0.26 - 0.24 * i, -0.62), V(0, 0.56 - 0.5 * i, -1.16 + 0.16 * i), V(1, 0, 0), 0.15, { dobra = V(0, -0.2, -0.1), alto = 0.06, raiz = 0.9 })
				end
			end)
			casco(arm, night, { { -1.06, 0.42, 0.44 }, { -1, 0.53, 0.55 }, { -0.9, 0.56, 0.57 }, { -0.84, 0.54, 0.54 } }, { passo = 2 })
			for i = -1, 1 do -- garras curtas nos dedos
				pluma(arm, rim, nil, V(0.5 * s, -0.84, i * 0.3), V(0.5 * s, -1.24, i * 0.33 - 0.08), V(s, 0, 0), 0.1, { dobra = V(0.1 * s, 0, 0), alto = 0.06, raiz = 0.9 })
			end

			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			casco(leg, night, { { -0.9, 0.53, 0.55 }, { -0.5, 0.57, 0.59 }, { -0.1, 0.53, 0.54 }, { 0, 0.5, 0.5 } })
			friso(leg, deep, 0.5, 0.53, 0.55, 0.05)
			local shin = volta(0.55, 0.57, 0.26, function(u, v)
				return 0.06 * max(0, 1 - abs(u) * 2) + 0.05 * math.exp(-((v + 0.3) / 0.3) ^ 2)
			end)
			dupla(leg, deep, rim, inteiro({ { 0, 0.66 }, { 0.3, 0.6, true }, { 0.52, 0.34 }, { 0.3, 0.1, true }, { 0, 0 } }), shin, { grossa = 0.09, debrum = 0.02 })
			dupla(leg, plate, rim, inteiro({ { 0, -0.06 }, { 0.34, -0.1, true }, { 0.7, 0 }, { 0.62, -0.5, true }, { 0.34, -0.84 }, { 0, -0.96 } }), T.sobre(shin, 0.02), { grossa = 0.12, chanfro = 0.06, debrum = 0.028 })
			leg:tubo(glow, { shin(0, -0.24, 0.16), shin(0.03, -0.5, 0.165), shin(0, -0.82, 0.15) }, { 0.004, 0.034, 0.004 }, { lados = 6, passo = 5 })
			lua(leg, rim, C(0, 0.1, -0.74), 190, 350, 0.3, 0.14, 0.12) -- meia-lua no joelho
			for i = 0, 1 do
				pluma(leg, if i == 0 then plate else deep, rim, V(0.5 * s, -0.5 + 0.2 * i, 0.1), V(0.84 * s, 0.14 + 0.1 * i, 0.4), V(s, 0.2, -0.4), 0.15, { alto = 0.06, raiz = 0.8 })
			end
			casco(leg, deep, { { -1.01, 0.54, 0.76, 0, -0.2 }, { -0.94, 0.56, 0.78, 0, -0.2 }, { -0.82, 0.54, 0.62, 0, -0.07 }, { -0.76, 0.5, 0.52 } }, { passo = 3 })
			pluma(leg, plate, rim, V(0, -0.74, -0.62), V(0, -0.98, -1.16), V(0, 1, -0.4), 0.34, { raiz = 0.9, alto = 0.1 })
		end
		return c
	end

	-- Elmo: uma mascara lisa, sem rosto; a viseira e uma lua deitada. Chifres longos para tras e a crina de chama escura
	local function elmo()
		local c = T.corpo("Head")
		local h = c.Head
		local rows = { { -0.78, 0.14, 0.42, 0.28 }, { -0.5, 0.46, 0.66, 0.5 }, { -0.1, 0.65, 0.76, 0.66 }, { 0.3, 0.68, 0.76, 0.72 }, { 0.58, 0.56, 0.64, 0.64 }, { 0.78, 0.34, 0.4, 0.44 }, { 0.9, 0.06, 0.1, 0.12 } }
		local at = T.concha(h, night, rows, 2.2, 0.08)
		for s = -1, 1, 2 do
			-- a mascara (embaixo da viseira), a testa e a nuca
			dupla(h, plate, rim, espelho({ { 0.012, -0.34 }, { 0.3, -0.26, true }, { 0.62, 0 }, { 0.92, 0.3 }, { 1, -0.1, true }, { 0.66, -0.5, true }, { 0.2, -0.72 }, { 0.012, -0.78 } }, s), at, { grossa = 0.1, chanfro = 0.05, debrum = 0.02, passo = 0.13 })
			dupla(h, plate, rim, espelho({ { 0.012, -0.06 }, { 0.3, 0.02, true }, { 0.62, 0.26 }, { 0.92, 0.5 }, { 0.8, 0.7, true }, { 0.4, 0.8 }, { 0.012, 0.84 } }, s), at, { grossa = 0.1, chanfro = 0.05, debrum = 0.02, passo = 0.13 })
			dupla(h, deep, rim, espelho({ { 1.06, 0.5 }, { 1.6, 0.66, true }, { 2.05, 0.6 }, { 2.05, -0.1 }, { 1.7, -0.5, true }, { 1.2, -0.44 }, { 1.06, 0 } }, s), at, { grossa = 0.09, debrum = 0.02, passo = 0.16 })
			h:placa(glow, 0.04, espelho({ { 0, -0.26 }, { 0.3, -0.18, true }, { 0.62, 0.08, true }, { 0.96, 0.46 }, { 0.62, 0.2, true }, { 0.3, -0.05, true }, { 0, -0.12 } }, s), { curva = at, chanfro = 0.01, passo = 0.12 })
			-- chifres em S, com aneis
			local line = { V(0.56 * s, 0.4, -0.1), V(0.9 * s, 0.66, 0.02), V(1.06 * s, 1.1, 0.3), V(0.92 * s, 1.62, 0.66), V(0.98 * s, 2.06, 0.84) }
			h:tubo(deep, line, { 0.2, 0.17, 0.13, 0.08, 0.005 }, { lados = 10, passo = 6 })
			for i, q in { { 0.72, 0.53, -0.05, 0.19 }, { 0.93, 0.72, 0.05, 0.17 }, { 1.04, 0.96, 0.2, 0.15 } } do
				h:bola(rim, V(q[1] * s, q[2], q[3]), V(q[4] * 2.1, q[4] * 1.1, q[4] * 2.1), nil, 1)
			end
			-- penas atras da orelha
			for i = 0, 1 do
				pluma(h, if i == 0 then plate else deep, rim, at(1.1 * s, 0.1 - 0.3 * i, 0.04), at(1.5 * s, 0.56 - 0.34 * i, 0.5), V(s, 0.2, -0.2), 0.16, { alto = 0.06 })
			end
		end
		-- crina: chamas que nascem da testa e correm para tras, escuras por fora e acesas por dentro
		for i = 0, 6 do
			local f = i / 6
			local base = V(0, 0.84 - 0.62 * f * f, -0.24 + 0.86 * f)
			local way = V(0, 1 - 0.75 * f, 0.5 + 0.7 * f).Unit
			local long = 0.66 + 0.5 * sin(f * PI) + 0.06 * (i % 2)
			for s = -1, 1, 2 do
				pluma(h, if i % 2 == 0 then deep else plate, nil, base + V(0.1 * s, 0, 0), base + way * long + V(0.16 * s, 0, 0.1), V(s, 0.1, 0), 0.19, { dobra = V(0.1 * s, 0.1, -0.12), alto = 0.06, raiz = 0.8 })
			end
			h:chama(glow, CFrame.lookAlong(base, V(1, 0, 0), way) * C(0, 0.06, 0), long * 1.12, 0.22, 0.07 * (-1) ^ i)
		end
		return c
	end

	-- Manto: sombra em cinco panos longos, barra em linguas, e uma segunda camada curta que cai dos ombros
	local function manto()
		local c = T.corpo("Torso")
		local t = c.Torso
		for i = -2, 2 do
			local mid, half = i * 0.48, 0.34
			T.faixa(t, if i % 2 == 0 then cloth else cloth2, mid - half, mid + half, 1 - 0.05 * i * i, -3 + 0.1 * abs(i), if i % 2 == 0 then 0.62 else 0.68, i * 1.7 + 9, { u = 14, v = 11, corte = linguas(0.85, 2.3, i * 0.37 + 2), sai = 0.5, abre = 0.3, lombo = 0.28, dobras = 2, dobra = 0.07 })
		end
		for i = -1, 1 do
			local mid, half = i * 0.66, 0.42
			T.faixa(t, if i == 0 then rgb(96, 56, 178) else rgb(82, 48, 156), mid - half, mid + half, 1.02 - 0.05 * i * i, -0.9 + 0.12 * abs(i), 0.72, i * 2.3 + 21, { u = 12, v = 8, corte = linguas(0.6, 2.2, i * 0.5 + 3), sai = 0.34, abre = 0.24, lombo = 0.3, dobras = 2 })
		end
		t:tubo({ rgb(74, 44, 142), Fabric }, { V(-1, 0.96, -0.4), V(-1.1, 1.06, 0.14), V(-0.58, 1.1, 0.68), V(0, 1.06, 0.82), V(0.58, 1.1, 0.68), V(1.1, 1.06, 0.14), V(1, 0.96, -0.4) }, { 0.05, 0.14, 0.18, 0.2, 0.18, 0.14, 0.05 }, { lados = 9, passo = 4, tom = function(f)
			return 0.66 + 0.34 * sin(f * 32) ^ 2
		end })
		for s = -1, 1, 2 do
			lua(t, rim, C(0.9 * s, 0.9, -0.62), 190, 350, 0.22, 0.1, 0.08)
			t:prisma(glow, { V(0.9 * s, 0.88, -0.6), V(0.9 * s, 0.88, -0.7) }, { 0.07, 0.02 }, 6)
		end
		return c
	end

	return { { "vespera", vespera }, { "elmovespera", elmo }, { "mantovespera", manto } }
end
