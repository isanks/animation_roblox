-- Conjunto da Alvorada: escamas brancas de dragao com borda de ouro, ombreiras em asa, veios de luz e panos claros ate o chao.
-- Filho de ModelosConjuntos, de onde vem as ferramentas (T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI = math.pi
local sin, cos, max, abs = math.sin, math.cos, math.max, math.abs

return function(T)
	local volta, casco, friso, virado, pluma, escama = T.volta, T.casco, T.friso, T.virado, T.pluma, T.escama
	local cloth, white, pale = { rgb(66, 74, 104), Fabric }, { rgb(236, 239, 247) }, { rgb(186, 194, 216) }
	local gold, old, glove = { rgb(222, 170, 74) }, { rgb(170, 122, 52) }, { rgb(62, 66, 84) }
	local light = { rgb(255, 142, 44), Neon, "Nucleo" }
	local silk, veil = rgb(218, 226, 246), rgb(184, 200, 238)

	local function alvorada()
		local c = T.corpo(table.unpack(T.FULL))
		T.forro(c, cloth, true)
		local t = c.Torso
		local chest = volta(1.03, 0.53, 0.3, function(u, v)
			return 0.16 * math.exp(-((v - 0.52) / 0.46) ^ 2) + 0.06 * max(0, 1 - abs(u) * 1.3) - 0.02 * math.exp(-((v + 0.5) / 0.26) ^ 2)
		end)
		for _, turn in { 0, PI } do
			virado(t, turn, function()
				t:grade(pale, 18, 8, false, function(i, j) -- chapa por baixo das escamas
					return chest((i / 18 * 2 - 1) * 1.5, -0.72 + 1.7 * j / 8, 0.02), 0.9
				end, turn ~= turn)
				for row = 0, 6 do -- escamas do abdomen ao peito, descendo para o meio
					local v = -0.36 + row * 0.19
					for k = 0, 5 do
						for s = -1, 1, 2 do
							local u = 0.14 + k * 0.25 + (row % 2) * 0.12
							if u < 1.46 and (row < 5 or k > 2) then
								escama(t, white, gold, chest, u * s, v, -0.07 * s, 0.36, 0.145, { base = 0.03 + row * 0.006, sobe = 0.1 + row * 0.006, borda = 0.02 })
							end
						end
					end
				end
				for s = -1, 1, 2 do -- plumas grandes, do meio do peito para os ombros
					for i, q in { { 0.08, 0.2, 0.98, 0.34, 0.15 }, { 0.08, 0.38, 1.1, 0.6, 0.17 }, { 0.08, 0.56, 1.06, 0.84, 0.17 }, { 0.1, 0.74, 0.86, 1.02, 0.15 } } do
						local a, b = chest(q[1] * s, q[2], 0.1 + i * 0.012), chest(q[3] * s, q[4], 0.13 + i * 0.012)
						local n = chest(0.5 * s, (q[2] + q[4]) / 2, 1) - chest(0.5 * s, (q[2] + q[4]) / 2, 0)
						pluma(t, white, gold, a, b, n, q[5], { dobra = V(0, -0.05, 0) + n.Unit * 0.09, borda = 0.028, alto = 0.06 })
					end
				end
			end)
		end
		-- o meio do peito: haste de ouro, losango aceso e as rachaduras de luz
		t:prisma(gold, { chest(0, 0.94, 0.1), chest(0, 0.6, 0.2), chest(0, 0.1, 0.17), chest(0, -0.5, 0.12) }, { 0.02, 0.085, 0.06, 0.012 }, 4)
		t:prisma(light, { chest(0, 0.72, 0.24), chest(0, 0.5, 0.31), chest(0, 0.26, 0.23) }, { 0.004, 0.07, 0.004 }, 4)
		for s = -1, 1, 2 do
			for _, line in { { { 0.1, 0.44 }, { 0.3, 0.4 }, { 0.46, 0.52 }, { 0.74, 0.5 } }, { { 0.1, 0.3 }, { 0.26, 0.16 }, { 0.5, 0.18 }, { 0.62, 0.04 } }, { { 0.3, 0.4 }, { 0.42, 0.28 }, { 0.6, 0.34 } } } do
				local points, fat = {}, {}
				for i, q in line do
					points[i], fat[i] = chest(q[1] * s, q[2], 0.215), if i == #line then 0.003 else 0.017
				end
				t:prisma(light, points, fat, 4)
			end
		end
		-- gola de plumas em volta do pescoco
		for i = 0, 10 do
			local a = (i / 10 - 0.5) * 2 * 2.45 + PI
			local out = V(sin(a), 0, -cos(a) * 0.72)
			pluma(t, white, gold, out * 0.66 + V(0, 0.92, 0), out * 0.94 + V(0, 1.3 + 0.1 * sin(i / 10 * PI), 0), out - V(0, 0.2, 0), 0.15, { borda = 0.022 })
		end
		-- cinto, medalhao e as plumas do quadril
		casco(t, white, { { -0.84, 1.06, 0.6 }, { -0.8, 1.11, 0.66 }, { -0.62, 1.11, 0.66 }, { -0.58, 1.06, 0.6 } }, { passo = 1, quina = 5 })
		friso(t, gold, -0.6, 1.08, 0.63, 0.03)
		friso(t, gold, -0.83, 1.08, 0.63, 0.03)
		T.chapa(t, gold, nil, 0.14, { { -0.3, 0.02 }, { -0.14, 0.18 }, { 0, 0.3 }, { 0.14, 0.18 }, { 0.3, 0.02 }, { 0.12, -0.16 }, { 0, -0.42 }, { -0.12, -0.16 } }, C(0, -0.7, -0.76), { chanfro = 0.06 })
		T.chapa(t, old, nil, 0.06, { { -0.17, 0.01 }, { 0, 0.16 }, { 0.17, 0.01 }, { 0, -0.2 } }, C(0, -0.7, -0.84), { chanfro = 0.03 })
		t:prisma(light, { V(0, -0.6, -0.87), V(0, -0.71, -0.94), V(0, -0.84, -0.87) }, { 0.003, 0.06, 0.003 }, 4)
		for s = -1, 1, 2 do
			pluma(t, gold, nil, V(0.16 * s, -0.68, -0.78), V(0.78 * s, -0.52, -0.72), V(0, 0.2, -1), 0.07, {})
			pluma(t, gold, nil, V(0.16 * s, -0.74, -0.78), V(0.7 * s, -0.82, -0.74), V(0, -0.1, -1), 0.06, {})
		end
		local hip = volta(1.1, 0.66, 0.3)
		for _, turn in { 0, PI } do
			virado(t, turn, function()
				for s = -1, 1, 2 do
					for i, q in { { 1.5, 0.94, 0.2 }, { 1.24, 1.02, 0.2 }, { 0.98, 0.92, 0.2 }, { 0.7, 0.78, 0.19 }, { 0.44, 0.6, 0.17 } } do
						local a = hip(q[1] * s, -0.78, 0.05 + i * 0.012)
						local b = hip((q[1] + 0.14) * s, -0.78 - q[2], 0.3 + i * 0.012)
						pluma(t, white, gold, a, b, hip(q[1] * s, -0.9, 1) - hip(q[1] * s, -0.9, 0) + V(0, 0.2, 0), q[3], { raiz = 0.8, borda = 0.03 })
					end
				end
			end)
		end
		-- panos: avental comprido com filete de ouro e veus claros dos lados e atras, com desenhos de luz
		local at, hinge = T.saia(t, silk, 1, -23, 23, -0.82, function(u)
			return -2.72 + 0.5 * abs(2 * u - 1)
		end, 31, { abre = 0.1, fundo = 0.72, largo = 1.16, barra = gold, fio = 0.04, dobra = 0.012, volta = true, u = 8, sombra = 0.1, material = Enum.Material.SmoothPlastic })
		T.veios(t, gold, at, hinge, 31, { { { 0.16, 0 }, { 0.16, 0.72 }, { 0.5, 0.93 } }, { { 0.84, 0 }, { 0.84, 0.72 }, { 0.5, 0.93 } }, { { 0.5, 0.2 }, { 0.5, 0.86 } } }, 0.02)
		T.veios(t, light, at, hinge, 31, { { { 0.5, 0.34 }, { 0.34, 0.46 }, { 0.5, 0.58 }, { 0.66, 0.46 }, { 0.5, 0.34 } }, { { 0.5, 0.62 }, { 0.38, 0.7 }, { 0.5, 0.8 }, { 0.62, 0.7 }, { 0.5, 0.62 } } }, 0.017)
		for s = -1, 1, 2 do
			for i, q in { { 142, 183, -2.86, 0.3, 0.34 }, { 92, 152, -3.02, 0.44, 0.28 }, { 46, 102, -2.9, 0.5, 0.34 } } do
				local side, turn = T.saia(t, veil, s, q[1], q[2], -0.84, function(u)
					return q[3] + (if i == 3 then 0.9 * (1 - u) ^ 1.5 else 0) + 0.12 * abs(sin(u * PI * 2.5))
				end, 40 + i * 2 + s, { abre = q[4], vidro = q[5], largo = 1.1 + i * 0.012, fundo = 0.64 + i * 0.012, barra = gold, fio = 0.022, dobra = 0.07, u = 8 })
				T.veios(t, light, side, turn, 40 + i * 2 + s, { { { 0.3, 0.1 }, { 0.36, 0.42 }, { 0.22, 0.6 }, { 0.3, 0.9 } }, { { 0.36, 0.42 }, { 0.56, 0.56 }, { 0.5, 0.8 } }, { { 0.72, 0.2 }, { 0.8, 0.5 }, { 0.68, 0.72 }, { 0.78, 0.92 } } }, 0.014)
			end
		end
		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, pale, { { 0.06, 0.54, 0.54 }, { 0.5, 0.6, 0.6, 0.03 * s }, { 0.88, 0.56, 0.56, 0.02 * s }, { 1.04, 0.3, 0.3 } }, { quina = 3 })
			-- ombreira: tres fileiras de plumas abertas como asa, a de cima por ultimo
			for i = -3, 3 do
				local f = i / 3
				local face = V(0, 0, f * 1.5)
				pluma(arm, white, gold, V((0.5 - 0.3 * f * f) * s, 0.36, f * 0.54), V((0.92 - 0.34 * f * f) * s, -0.2 - 0.04 * (i % 2), f * 0.74), V(s, 0.35, 0) + face, 0.155, { dobra = V(0.1 * s, 0.06, f * 0.08), borda = 0.024 })
			end
			for i = -3, 3 do
				local f = i / 3
				local face = V(0, 0, f * 1.4)
				pluma(arm, white, gold, V((0.42 - 0.3 * f * f) * s, 0.7, f * 0.5), V((1.16 - 0.4 * f * f) * s, 0.18, f * 0.84), V(0.8 * s, 0.7, 0) + face, 0.175, { dobra = V(0.1 * s, 0.14, f * 0.1), borda = 0.028 })
			end
			for k = -1, 1, 2 do -- a frente e as costas do ombro: duas fileiras que descem para fora
				for row = 0, 1 do
					for i = 0, 2 do
						local x = -0.34 + i * 0.32 + row * 0.06
						pluma(arm, white, gold, V(x * s, 0.62 + row * 0.42, (0.54 + row * 0.04) * k), V((x + 0.16) * s, -0.06 + row * 0.36 - i * 0.04, (0.68 + row * 0.1) * k), V(0, 0.15, k), 0.19, { dobra = V(0, 0.04, 0.07 * k), raiz = 0.8, borda = 0.026 })
					end
				end
			end
			for i = -2, 2 do
				local f = i / 2
				pluma(arm, white, gold, V((0.16 - 0.14 * f * f) * s, 1, f * 0.42), V((1.3 - 0.36 * f * f) * s, 0.84 + 0.16 * (1 - abs(f)), f * 0.8), V(0.3 * s, 1, 0) + V(0, 0, f * 0.9), 0.19, { dobra = V(0, 0.18, f * 0.08), borda = 0.03 })
			end
			-- as pontas altas, ao lado do pescoco
			for _, q in { { 0, -0.34, 0.62, 2.04, -0.42, 0.2 }, { 0.16, -0.06, 0.96, 1.86, -0.06, 0.18 }, { 0, 0.3, 0.58, 1.9, 0.5, 0.18 }, { -0.16, -0.16, 0.2, 1.74, -0.2, 0.15 } } do
				pluma(arm, white, gold, V(q[1] * s, 1, q[2]), V(q[3] * s, q[4], q[5]), V(-0.3 * s, 0.1, if q[2] > 0.2 then 1 else -1), q[6], { dobra = V(0.16 * s, -0.1, 0), borda = 0.034, alto = 0.07 })
			end
			pluma(arm, white, gold, V(-0.46 * s, 1.04, 0), V(0.5 * s, 1.16, 0), V(0, 1, 0), 0.5, { alto = 0.1, raiz = 1 })
			friso(arm, gold, 0.02, 0.52, 0.52, 0.03)
			-- bracal: casca branca, filetes e as plumas do cotovelo
			casco(arm, white, { { -0.84, 0.53, 0.53 }, { -0.5, 0.58, 0.58 }, { -0.14, 0.55, 0.55 } })
			virado(arm, -s * PI / 2, function()
				T.faces(arm, white, gold, { { { 0, 0.02, -0.72 }, { 0.36, -0.06, -0.66 }, { 0.64, -0.18, -0.4 }, { 0.62, -0.32, 0.3 } }, { { 0, -0.5, -0.74 }, { 0.3, -0.56, -0.68 }, { 0.62, -0.62, -0.36 }, { 0.6, -0.66, 0.24 } }, { { 0, -0.9, -0.64 }, { 0.3, -0.82, -0.6 }, { 0.58, -0.78, -0.32 }, { 0.56, -0.76, 0.2 } } }, { fio = 0.04 })
				for k = -1, 1, 2 do
					pluma(arm, white, gold, V(0.3 * k, -0.34, -0.66), V(0.52 * k, 0.34, -0.9), V(0.5 * k, 0, -1), 0.14, { dobra = V(0, 0, -0.08) })
				end
				pluma(arm, white, gold, V(0, -0.72, -0.72), V(0, 0.52, -1.1), V(0, 0.1, -1), 0.2, { dobra = V(0, 0, 0.02), borda = 0.036, alto = 0.09 })
				arm:prisma(light, { V(0, -0.52, -0.88), V(0, -0.3, -0.97), V(0, 0.02, -1.02) }, { 0.003, 0.03, 0.003 }, 4)
			end)
			casco(arm, glove, { { -1.06, 0.42, 0.44 }, { -1, 0.53, 0.55 }, { -0.86, 0.56, 0.57 }, { -0.8, 0.54, 0.54 } }, { passo = 2 })
			for i = -1, 1 do
				arm:prisma(gold, { V(0.5 * s, -0.84, i * 0.3), V(0.6 * s, -0.95, i * 0.31), V(0.53 * s, -1.14, i * 0.3) }, { 0.09, 0.08, 0.004 }, 4)
			end
			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			local shin = volta(0.54, 0.54, 0.26, function(u)
				return 0.08 * max(0, 1 - abs(u) * 2.6)
			end)
			casco(leg, white, { { -0.84, 0.53, 0.56 }, { -0.4, 0.56, 0.58 }, { -0.06, 0.53, 0.55 } })
			casco(leg, pale, { { 0.16, 0.53, 0.54 }, { 0.5, 0.56, 0.57 }, { 0.9, 0.53, 0.53 } })
			for k = -1, 1 do -- coxa
				escama(leg, white, gold, shin, k * 0.34, 0.66, 0, 0.5, 0.2, { base = 0.05, sobe = 0.1 })
			end
			for k = -2, 2 do -- canela recortada
				escama(leg, white, gold, shin, k * 0.3, -0.3, k * -0.04, 0.56 - abs(k) * 0.06, 0.17, { base = 0.05, sobe = 0.08 })
			end
			for k = -1, 1, 2 do
				pluma(leg, white, gold, V(0.3 * k, -0.34, -0.6), V(0.5 * k, 0.2, -0.78), V(0.6 * k, 0, -1), 0.14)
			end
			pluma(leg, white, gold, V(0, -0.62, -0.7), V(0, 0.48, -0.9), V(0, 0, -1), 0.23, { borda = 0.036, alto = 0.12, dobra = V(0, 0, -0.06) })
			leg:prisma(light, { V(0, -0.36, -0.88), V(0, -0.14, -0.98), V(0, 0.16, -0.96) }, { 0.003, 0.034, 0.003 }, 4)
			casco(leg, white, { { -1.01, 0.53, 0.72, 0, -0.17 }, { -0.94, 0.55, 0.74, 0, -0.18 }, { -0.82, 0.54, 0.6, 0, -0.06 }, { -0.76, 0.5, 0.52 } }, { passo = 3 })
			T.faces(leg, white, gold, { { { 0, -0.74, -0.7 }, { 0.26, -0.8, -0.64 }, { 0.52, -0.92, -0.4 } }, { { 0, -0.96, -1.3 }, { 0.16, -0.98, -1 }, { 0.5, -0.99, -0.56 } } }, { fio = 0.036, nervura = true })
			for k = -1, 1, 2 do -- asinhas no calcanhar
				pluma(leg, white, gold, V(0.5 * k, -0.84, 0.1), V(0.72 * k, -0.44, 0.7), V(k, 0.3, 0), 0.12)
			end
		end
		return c
	end

	-- Elmo: bico de dragao, olhos de luz, barbatanas de plumas e chifres finos que sobem e se curvam para dentro
	local function elmo()
		local c = T.corpo("Head")
		local h = c.Head
		local rows = { { -0.72, 0.26, 0.42, 0.32 }, { -0.46, 0.5, 0.66, 0.54 }, { -0.1, 0.66, 0.76, 0.66 }, { 0.3, 0.69, 0.74, 0.72 }, { 0.58, 0.56, 0.6, 0.62 }, { 0.78, 0.34, 0.38, 0.42 }, { 0.9, 0.06, 0.1, 0.12 } }
		local at = T.concha(h, pale, rows, 2.3, 0.12)
		local dupla, espelho = T.dupla, T.espelho
		for s = -1, 1, 2 do
			dupla(h, white, gold, espelho({ { 0.012, -0.06 }, { 0.16, 0.12 }, { 0.5, 0.2 }, { 0.84, 0.4 }, { 0.7, 0.62 }, { 0.3, 0.76 }, { 0.012, 0.82 } }, s), at, { grossa = 0.1, chanfro = 0.04, debrum = 0.03, passo = 0.13 })
			dupla(h, white, gold, espelho({ { 0.012, -0.22 }, { 0.14, -0.14 }, { 0.3, -0.06 }, { 0.62, 0.02 }, { 0.84, 0.12 }, { 0.8, -0.16 }, { 0.5, -0.4 }, { 0.3, -0.36 }, { 0.012, -0.66 } }, s), at, { grossa = 0.1, chanfro = 0.04, debrum = 0.03, passo = 0.13 })
			h:placa(light, 0.05, espelho({ { 0.1, -0.1 }, { 0.26, 0.04 }, { 0.6, 0.14 }, { 0.72, 0.12 }, { 0.5, 0.03 }, { 0.26, -0.05 } }, s), { curva = at, chanfro = 0.01, passo = 0.13 })
			for i = 0, 2 do -- respiros de ouro
				h:prisma(old, { at((0.16 + i * 0.11) * s, -0.24 + i * 0.03, 0.1), at((0.14 + i * 0.1) * s, -0.4 + i * 0.03, 0.09) }, { 0.018, 0.006 }, 4)
			end
			for i, q in { { 0.9, 0.5, 0.46, 1.16, 0.56, 0.15 }, { 1, 0.28, 0.86, 0.86, 0.66, 0.16 }, { 1.04, 0.04, 0.98, 0.44, 0.74, 0.15 }, { 1, -0.2, 0.9, 0.06, 0.66, 0.12 } } do -- barbatanas
				local a = at(q[1] * s, q[2], 0)
				pluma(h, white, gold, a, V(-q[3] * s, q[4], q[5]), V(-1 * s, 0.2, -0.5), q[6], { dobra = V(-0.12 * s, 0, -0.04), borda = 0.028 })
			end
			-- chifres
			h:tubo(gold, { at(0.5 * s, 0.56, 0), V(-0.66 * s, 0.98, -0.42), V(-0.74 * s, 1.38, -0.26), V(-0.56 * s, 1.86, -0.2) }, { 0.1, 0.085, 0.06, 0.004 }, { lados = 8, passo = 5 })
			h:tubo(white, { at(0.26 * s, 0.66, 0), V(-0.34 * s, 1.02, -0.56), V(-0.4 * s, 1.24, -0.5), V(-0.3 * s, 1.5, -0.46) }, { 0.07, 0.06, 0.042, 0.004 }, { lados = 7, passo = 4 })
			for i = 0, 2 do
				h:tubo(old, { V((-0.55 - i * 0.07) * s, 0.84 + i * 0.13, -0.46 + i * 0.03), V((-0.56 - i * 0.07) * s, 0.87 + i * 0.13, -0.46 + i * 0.03) }, 0.1 - i * 0.008, { lados = 8, passo = 1 })
			end
		end
		pluma(h, gold, nil, at(0, -0.16, 0.06), at(0, 0.76, 0.08), V(0, 0.2, -1), 0.07, { dobra = V(0, 0, -0.12), alto = 0.06 })
		pluma(h, white, gold, V(0, 0.72, -0.34), V(0, 1.26, 0.3), V(0, 0.8, -1), 0.12, { dobra = V(0, 0.1, -0.1) })
		return c
	end

	return { { "alvorada", alvorada }, { "elmoalvorada", elmo } }
end
