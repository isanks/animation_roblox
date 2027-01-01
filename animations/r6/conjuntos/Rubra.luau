-- Conjunto Rubro: placas vermelhas em losangos com fio de ouro, juntas pretas, gema azul no peito, elmo de coroa com penacho
-- comprido e uma capa rasgada. Filho de ModelosConjuntos, de onde vem as ferramentas (T).

local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, max, abs = math.sin, math.cos, math.max, math.abs

return function(T)
	local volta, casco, friso, virado, pluma, escama, faces = T.volta, T.casco, T.friso, T.virado, T.pluma, T.escama, T.faces
	local cloth, red, wine = { rgb(30, 24, 28), Fabric }, { rgb(206, 30, 30) }, { rgb(132, 16, 22) }
	local gold, black = { rgb(206, 132, 62) }, { rgb(44, 38, 44) }
	local gem, ember = { rgb(44, 168, 255), Neon, "Nucleo" }, { rgb(255, 62, 24), Neon, "Nucleo" }

	local function rubra()
		local c = T.corpo(table.unpack(T.FULL))
		T.forro(c, cloth, true)
		local t = c.Torso
		local chest = volta(1.03, 0.53, 0.3, function(u, v)
			return 0.16 * math.exp(-((v - 0.5) / 0.46) ^ 2) + 0.05 * max(0, 1 - abs(u) * 1.3) - 0.03 * math.exp(-((v + 0.5) / 0.26) ^ 2)
		end)
		local function over(h0)
			return T.sobre(chest, h0)
		end
		for _, turn in { 0, PI } do
			virado(t, turn, function()
				t:grade(wine, 18, 8, false, function(i, j)
					return chest((i / 18 * 2 - 1) * 1.5, -0.56 + 1.54 * j / 8, 0.02), 0.8
				end, turn ~= turn)
				-- losangos grandes, um por cima do outro como escamas
				for row = 0, 4 do
					local v = -0.24 + row * 0.24
					for k = -3, 3 do
						local u = (k + (row % 2) * 0.5) * 0.44
						if abs(u) < 1.42 then
							escama(t, if (k + row) % 3 == 0 then wine else red, gold, chest, u, v + 0.06, 0, 0.44, 0.215, { base = 0.03 + row * 0.008, sobe = 0.09 + row * 0.008, borda = 0.02, raiz = 0.7, barriga = 0.4 })
						end
					end
				end
				-- gola e peitoral de cima: duas folhas que se cruzam
				for s = -1, 1, 2 do
					T.dupla(t, red, gold, T.espelho({ { 0.02, 0.62 }, { 0.34, 0.8 }, { 0.84, 0.66 }, { 1.24, 0.44 }, { 1.16, 0.78 }, { 0.8, 1 }, { 0.3, 0.99 }, { 0.02, 0.92 } }, s), over(0.1), { grossa = 0.1, chanfro = 0.05, debrum = 0.03 })
				end
			end)
		end
		-- gema azul, presa por quatro garras de ouro
		local eye = chest(-0.4, 0.56, 0.16)
		t:prisma(gold, { eye + V(0, 0, 0.06), eye + V(0, 0, -0.06) }, { 0.25, 0.19 }, 6)
		t:prisma(gem, { eye + V(0, 0, -0.03), eye + V(0, 0, -0.1), eye + V(0, 0, -0.17) }, { 0.14, 0.14, 0.003 }, 6)
		for i = 0, 3 do
			local a = i / 4 * TAU + PI / 4
			local out = V(cos(a), sin(a), 0)
			pluma(t, gold, nil, eye + out * 0.14 + V(0, 0, -0.06), eye + out * (if i % 2 == 0 then 0.42 else 0.34) + V(0, 0, -0.02), V(0, 0, -1), 0.06)
		end
		-- gola alta: folhas pontudas em volta do pescoco, abertas na frente
		for i = 0, 8 do
			local a = (i / 8 - 0.5) * 2 * 2.2 + PI
			local out = V(sin(a), 0, -cos(a) * 0.74)
			pluma(t, if i % 2 == 0 then red else wine, gold, out * 0.74 + V(0, 0.9, 0), out * 0.96 + V(0, 1.26 + (if i % 2 == 0 then 0.16 else 0), 0), out - V(0, 0.2, 0), 0.19, { borda = 0.024, raiz = 0.9 })
		end
		-- cintura preta, cinto e saiote curto de pontas
		casco(t, black, { { -0.72, 1.05, 0.56 }, { -0.6, 1.07, 0.6 }, { -0.5, 1.05, 0.58 } }, { passo = 1, quina = 5 })
		casco(t, wine, { { -0.92, 1.06, 0.6 }, { -0.88, 1.11, 0.66 }, { -0.72, 1.11, 0.66 }, { -0.68, 1.06, 0.6 } }, { passo = 1, quina = 5 })
		friso(t, gold, -0.7, 1.08, 0.63, 0.028)
		T.chapa(t, gold, nil, 0.14, { { -0.26, 0 }, { 0, 0.2 }, { 0.26, 0 }, { 0, -0.34 } }, C(0, -0.8, -0.74), { chanfro = 0.06 })
		t:prisma(ember, { V(0, -0.72, -0.8), V(0, -0.82, -0.88), V(0, -0.96, -0.8) }, { 0.003, 0.075, 0.003 }, 4)
		local hip = volta(1.1, 0.66, 0.3)
		for _, turn in { 0, PI } do
			virado(t, turn, function()
				for s = -1, 1, 2 do
					for i, q in { { 1.5, 0.66, 0.24 }, { 1.12, 0.8, 0.26 }, { 0.72, 0.66, 0.24 }, { 0.36, 0.46, 0.2 } } do
						local a, b = hip(q[1] * s, -0.82, 0.04 + i * 0.014), hip((q[1] + 0.06) * s, -0.82 - q[2], 0.24 + i * 0.014)
						pluma(t, if i % 2 == 0 then red else wine, gold, a, b, hip(q[1] * s, -0.9, 1) - hip(q[1] * s, -0.9, 0) + V(0, 0.2, 0), q[3], { raiz = 0.9, borda = 0.03, barriga = 0.4 })
					end
				end
			end)
		end
		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, wine, { { 0.06, 0.54, 0.54 }, { 0.5, 0.58, 0.58, 0.02 * s }, { 0.88, 0.54, 0.54, 0.02 * s }, { 1.04, 0.3, 0.3 } }, { quina = 3.2 })
			virado(arm, -s * PI / 2, function()
				-- ombreira: quatro laminas curvas empilhadas; a de cima se abre em ponta
				for i = 0, 2 do
					local y, out = 0.04 + i * 0.24, i * 0.06
					faces(arm, if i % 2 == 0 then wine else red, gold, {
						{ { 0, y + 0.24, -0.64 - out }, { 0.44, y + 0.24, -0.62 - out }, { 0.7 + out / 2, y + 0.2, -0.38 - out }, { 0.72 + out / 2, y + 0.26, 0.36 } },
						{ { 0, y - 0.22, -0.86 - out }, { 0.44, y - 0.1, -0.8 - out }, { 0.78 + out / 2, y - 0.08, -0.46 - out }, { 0.76 + out / 2, y + 0.04, 0.4 } },
					}, { fio = 0.042 })
				end
				faces(arm, red, gold, {
					{ { 0, 1.24, 0.34 }, { 0.34, 1.26, 0.34 }, { 0.68, 1.12, 0.36 }, { 0.8, 0.9, 0.42 } },
					{ { 0, 1.24, -0.42 }, { 0.38, 1.16, -0.4 }, { 0.78, 0.96, -0.28 }, { 0.86, 0.78, 0.1 } },
					{ { 0, 0.98, -0.86 }, { 0.44, 0.9, -0.8 }, { 0.86, 0.72, -0.5 }, { 0.9, 0.66, 0.16 } },
					{ { 0, 0.66, -1.24 }, { 0.48, 0.64, -1.06 }, { 0.98, 0.58, -0.7 }, { 0.94, 0.6, 0.44 } },
				}, { fio = 0.06, nervura = true })
			end)
			for k = -1, 1 do -- pontas que sobem na beira da ombreira
				pluma(arm, red, gold, V(0.5 * s, 1, k * 0.42), V(1.14 * s, 1.36 - 0.14 * abs(k), k * 0.6), V(-0.4 * s, 1, k * 0.4), 0.14, { borda = 0.026 })
			end
			friso(arm, black, -0.12, 0.52, 0.52, 0.06)
			casco(arm, wine, { { -0.84, 0.53, 0.53 }, { -0.5, 0.57, 0.57 }, { -0.22, 0.54, 0.54 } })
			virado(arm, -s * PI / 2, function()
				for i = 0, 1 do
					local y = -0.48 + i * 0.3
					faces(arm, if i == 0 then red else wine, gold, {
						{ { 0, y + 0.12, -0.68 - i * 0.05 }, { 0.4, y + 0.1, -0.64 - i * 0.05 }, { 0.66, y + 0.04, -0.38 }, { 0.64, y - 0.02, 0.3 } },
						{ { 0, y - 0.38, -0.66 - i * 0.03 }, { 0.34, y - 0.28, -0.62 - i * 0.03 }, { 0.62, y - 0.24, -0.36 }, { 0.6, y - 0.22, 0.26 } },
					}, { fio = 0.042 })
				end
				pluma(arm, red, gold, V(0, -0.6, -0.72), V(0, 0.32, -1.02), V(0, 0.1, -1), 0.24, { borda = 0.034, alto = 0.1 })
			end)
			casco(arm, red, { { -1.06, 0.42, 0.44 }, { -1, 0.53, 0.55 }, { -0.86, 0.57, 0.58 }, { -0.8, 0.54, 0.54 } }, { passo = 2 })
			for i = -1, 1 do
				arm:prisma(gold, { V(0.5 * s, -0.84, i * 0.3), V(0.6 * s, -0.95, i * 0.31), V(0.53 * s, -1.12, i * 0.3) }, { 0.09, 0.08, 0.004 }, 4)
			end
			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			local shin = volta(0.54, 0.54, 0.26, function(u)
				return 0.07 * max(0, 1 - abs(u) * 2.6)
			end)
			casco(leg, wine, { { -0.84, 0.53, 0.56 }, { -0.4, 0.56, 0.58 }, { -0.1, 0.53, 0.55 } })
			for k = -1, 1 do -- coxote em losangos
				escama(leg, if k == 0 then red else wine, gold, shin, k * 0.36, 0.72, 0, 0.62, 0.23, { base = 0.04, sobe = 0.07, barriga = 0.45, raiz = 0.7 })
			end
			for i = 0, 1 do -- greva em duas laminas
				local y = -0.52 + i * 0.3
				faces(leg, if i == 0 then red else wine, gold, { { { 0, y + 0.1, -0.74 - i * 0.04 }, { 0.3, y + 0.14, -0.66 - i * 0.04 }, { 0.6, y + 0.2, -0.26 }, { 0.58, y + 0.22, 0.2 } }, { { 0, y - 0.44, -0.72 - i * 0.04 }, { 0.28, y - 0.28, -0.66 - i * 0.04 }, { 0.58, y - 0.22, -0.24 }, { 0.56, y - 0.16, 0.2 } } }, { fio = 0.04, nervura = true })
			end
			for k = -1, 1, 2 do
				pluma(leg, wine, gold, V(0.2 * k, -0.06, -0.66), V(0.56 * k, 0.28, -0.6), V(0.5 * k, 0, -1), 0.14)
			end
			pluma(leg, red, gold, V(0, -0.3, -0.76), V(0, 0.46, -0.84), V(0, 0, -1), 0.25, { borda = 0.036, alto = 0.14, barriga = 0.42, dobra = V(0, 0, -0.08) })
			casco(leg, red, { { -1.01, 0.53, 0.72, 0, -0.17 }, { -0.94, 0.55, 0.74, 0, -0.18 }, { -0.82, 0.54, 0.6, 0, -0.06 }, { -0.76, 0.5, 0.52 } }, { passo = 3 })
			for i = 0, 1 do -- bota em escamas, com bico
				faces(leg, if i == 0 then red else wine, gold, { { { 0, -0.74 - i * 0.02, -0.66 + i * 0.1 }, { 0.26, -0.8, -0.6 + i * 0.1 }, { 0.52, -0.92, -0.36 + i * 0.1 } }, { { 0, -0.95 + i * 0.08, -1.24 + i * 0.3 }, { 0.16, -0.97 + i * 0.05, -0.98 + i * 0.24 }, { 0.53, -0.99, -0.52 + i * 0.16 } } }, { fio = 0.034 })
			end
		end
		return c
	end

	-- Elmo: rosto liso com respiros, coroa de pontas em volta da testa e o penacho que cai ate a cintura
	local function elmo()
		local c = T.corpo("Head")
		local h = c.Head
		local rows = { { -0.72, 0.28, 0.44, 0.32 }, { -0.46, 0.52, 0.66, 0.54 }, { -0.1, 0.66, 0.74, 0.66 }, { 0.3, 0.69, 0.73, 0.72 }, { 0.58, 0.57, 0.61, 0.62 }, { 0.78, 0.36, 0.4, 0.42 }, { 0.9, 0.08, 0.1, 0.12 } }
		local at = T.concha(h, wine, rows, 2.4, 0.08)
		local dupla, espelho = T.dupla, T.espelho
		for s = -1, 1, 2 do
			dupla(h, red, gold, espelho({ { 0.012, 0.04 }, { 0.2, 0.14 }, { 0.5, 0.2 }, { 0.86, 0.26 }, { 0.84, 0.54 }, { 0.4, 0.74 }, { 0.012, 0.8 } }, s), at, { grossa = 0.1, chanfro = 0.04, debrum = 0.026, passo = 0.13 })
			dupla(h, red, gold, espelho({ { 0.012, -0.1 }, { 0.14, -0.08 }, { 0.46, 0 }, { 0.86, 0.06 }, { 0.82, -0.3 }, { 0.44, -0.5 }, { 0.012, -0.68 } }, s), at, { grossa = 0.1, chanfro = 0.04, debrum = 0.026, passo = 0.13 })
			dupla(h, red, gold, espelho({ { 0.98, 0.5 }, { 1.9, 0.6 }, { 2.04, 0.1 }, { 1.8, -0.5 }, { 1.2, -0.44 }, { 0.98, -0.1 } }, s), at, { grossa = 0.08, debrum = 0.022, passo = 0.16 })
			h:placa(black, 0.03, espelho({ { 0.04, 0 }, { 0.2, 0.08 }, { 0.7, 0.18 }, { 0.74, 0.08 }, { 0.2, -0.04 } }, s), { curva = at, chanfro = 0.01, passo = 0.13 })
			h:placa(ember, 0.05, espelho({ { 0.12, 0.01 }, { 0.3, 0.09 }, { 0.5, 0.12 }, { 0.44, 0.05 }, { 0.26, 0 } }, s), { curva = at, chanfro = 0.01, passo = 0.13 })
			for i = 0, 3 do -- respiros na boca
				h:prisma(black, { at((0.1 + i * 0.09) * s, -0.24, 0.1), at((0.09 + i * 0.08) * s, -0.42 + i * 0.02, 0.1) }, { 0.022, 0.012 }, 4)
			end
			-- pontas da coroa, mais altas perto da testa; a da tempora vai para tras
			for i, q in { { 0.2, 0.34, 0.24, 0.94, -0.86, 0.12 }, { 0.5, 0.36, 0.58, 0.96, -0.68, 0.13 }, { 0.8, 0.34, 0.88, 0.9, -0.34, 0.14 }, { 1.06, 0.16, 1.02, 0.66, 0.24, 0.15 }, { 1.04, -0.12, 0.96, 0.18, 0.42, 0.12 } } do
				local a = at(q[1] * s, q[2], 0.07)
				pluma(h, if i % 2 == 1 then red else wine, gold, a, V(-q[3] * s * 0.94, q[4], q[5]), a - V(0, a.Y, 0), q[6], { borda = 0.026, dobra = V(-0.04 * s, 0, 0) })
			end
		end
		pluma(h, red, gold, at(0, -0.02, 0.09), V(0, 1.16, -0.9), V(0, 0.1, -1), 0.11, { borda = 0.028, alto = 0.07, dobra = V(0, 0, 0.02) })
		-- penacho: presilha de ouro e fios grossos que sobem, viram para tras e descem, em tres camadas que balancam
		h:prisma(gold, { V(0, 0.74, 0.1), V(0, 1, 0.22), V(0, 1.12, 0.28) }, { 0.2, 0.15, 0.19 }, 8)
		local tints = { rgb(226, 34, 36), rgb(176, 20, 28), rgb(244, 62, 48) }
		for i = 0, 16 do
			local layer = i % 3
			local spread = (i / 16 - 0.5) * 2
			local long = 1 + 0.24 * sin(i * 2.3) + layer * 0.14
			local ink = { tints[layer + 1], Fabric, "Pano", nil, C(0, 1.08, 0.3 + layer * 0.02), 70 + layer }
			local x = spread * 0.62 + 0.1
			h:tubo(ink, {
				V(x * 0.16, 1.04, 0.26),
				V(x * 0.5, 1.5 + 0.1 * cos(i * 1.7), 0.46 + 0.05 * layer),
				V(x * 0.95, 1.42 - 0.1 * abs(spread), 0.94 + 0.08 * layer),
				V(x * 1.1 + 0.04 * sin(i), 0.7 * (2 - long), 1.26 + 0.1 * sin(i * 1.3)),
				V(x * 1.35 + 0.16 * sin(i * 1.9), 0 - 0.6 * long, 1.3 + 0.16 * sin(i * 2.1)),
				V(x * 1.5 + 0.34 * sin(i * 2.7), -0.9 - 1.1 * long, 1.22 + 0.26 * sin(i * 1.1)),
			}, { 0.05, 0.11, 0.13, 0.12, 0.085, 0.004 }, { lados = 7, passo = 4, chato = 0.7, tom = function(f)
				return 0.72 + 0.28 * sin(f * 9 + i) ^ 2
			end })
		end
		return c
	end

	-- Capa Rubra: presa por dois broches, rasgada embaixo, comprida ate o calcanhar
	local function manto()
		local c = T.corpo("Torso")
		local t = c.Torso
		T.capa(t, rgb(222, 36, 36), rgb(184, 22, 28), 0.98, -2.86, 1.2)
		t:tubo({ rgb(176, 22, 28), Fabric }, { V(-1, 0.98, -0.36), V(-1.08, 1.06, 0.2), V(-0.5, 1.08, 0.7), V(0, 1.04, 0.8), V(0.5, 1.08, 0.7), V(1.08, 1.06, 0.2), V(1, 0.98, -0.36) }, { 0.06, 0.15, 0.17, 0.18, 0.17, 0.15, 0.06 }, { lados = 9, passo = 4, tom = function(f)
			return 0.7 + 0.3 * sin(f * 34) ^ 2
		end })
		for s = -1, 1, 2 do
			pluma(t, gold, nil, V(0.84 * s, 0.7, -0.66), V(1.02 * s, 1.16, -0.5), V(0, 0.1, -1), 0.14)
			t:prisma(ember, { V(0.89 * s, 0.84, -0.7), V(0.89 * s, 0.86, -0.78) }, { 0.06, 0.02 }, 4)
		end
		return c
	end

	return { { "rubra", rubra }, { "elmorubro", elmo }, { "mantorubro", manto } }
end
