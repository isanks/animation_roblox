-- Os chefes dos andares. O Rei Oco (castelo): armadura negra e dourada, vazia, com o peito aberto em costelas de ferro, o fogo la
-- dentro e uma coroa partida que queima. O Uivo Branco (Vila da Nevasca): fera magra de caveira de cervo, galhada que vira gelo,
-- juba branca e garras compridas; na segunda fase crescem laminas nos bracos (pecas "Fase2", escondidas ate la).
-- Entram em ModelosInimigos (M); H traz as ferramentas de la e dos mobs, e as placas vem das armaduras completas
-- (ModelosArmaduras.FERRAMENTAS). Destino: ServerStorage
-- Os dois tem pecas que so InimigosVisual mexe: "Halo" (a coroa quebrada que gira atras do rei), "Cauda" e "Neve" (a que cobre o Skarn
-- enquanto dorme).
-- Medidas no espaco de cada membro: -Z e a frente. "Pano" fica em dobradicas e "Nucleo" pulsa: InimigosVisual cuida dos dois.

local ServerStorage = game:GetService("ServerStorage")
local Malhas = require(ServerStorage.Malhas:Clone())
local Neon, Metal, Fabric = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, abs, max, noise = math.sin, math.cos, math.abs, math.max, math.noise

local function dark(color, tone)
	return Color3.new(math.min(1, color.R * tone), math.min(1, color.G * tone), math.min(1, color.B * tone))
end
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

return function(M, H)
	local T = require(ServerStorage.ModelosArmaduras:Clone()).FERRAMENTAS
	local casco, filete, corpo, garra = H.casco, H.filete, H.corpo, H.garra
	local pluma, faces, virado, dupla, espelho, volta = T.pluma, T.faces, T.virado, T.dupla, T.espelho, T.volta

	---------------------------------------------------------------- Rei Oco

	M.LISTA.ReiOco = { corpo = rgb(18, 15, 20), escala = 1.75, forro = { "Left Arm", "Right Arm", "Left Leg", "Right Leg" } }
	function M.ReiOco()
		local c = corpo()
		local head, torso = c.Head, c.Torso
		local EYE, HOT, VOID = { rgb(255, 48, 52), Neon, "Nucleo" }, { rgb(255, 136, 60), Neon, "Nucleo" }, { rgb(9, 6, 10) }
		local IRON, STEEL, GOLD = { rgb(50, 44, 56) }, { rgb(78, 68, 86) }, { rgb(172, 114, 52) } -- sem o material Metal: ele reflete o ceu e a armadura fica azul
		local EDGE, BONE = { rgb(176, 176, 190), Metal }, { rgb(216, 202, 174) }
		local RED, WINE = { rgb(176, 26, 38), Fabric }, { rgb(108, 16, 30), Fabric }
		local FEATHER, FEATHER2 = { rgb(40, 35, 48) }, { rgb(74, 62, 84) }
		local HEART = V(0, 0.4, -0.44)

		-- ferro gasto: manchas, fuligem embaixo e o clarao da brasa em quem esta perto dela
		local function worn(light)
			return function(at, tone, ink)
				if ink == RED[1] or ink == WINE[1] then -- o pano queima na barra
					local low = smooth((-at.Y - 1.5) / 1.5)
					return dark(ink:Lerp(rgb(34, 18, 24), 0.75 * low), (0.36 + 0.64 * tone) * (1 + 0.2 * noise(at.X * 5, at.Y * 2, 3)))
				end
				local grime = 1 + 0.4 * noise(at.X * 2.1, at.Y * 2.1, at.Z * 2.1 + 7) + 0.2 * noise(at.X * 8, at.Y * 8, at.Z * 8)
				local color = dark(ink, (0.38 + 0.62 * tone) * grime)
				return if light then color:Lerp(rgb(255, 74, 40), 0.55 * math.exp(-((at - light).Magnitude / 0.5) ^ 2)) else color
			end
		end
		for name, d in c do
			d.cor = worn(if name == "Torso" then V(0, 0.4, -0.7) elseif name == "Head" then V(0, 0.7, 0) else nil)
		end

		-------- peito: o oco escuro, o fogo, as duas metades do peitoral e as costelas que o prendem
		casco(torso, VOID, { { -1, 0.9, 0.4, 0, 0.04 }, { 0, 0.92, 0.3, 0, 0.12 }, { 0.6, 0.94, 0.28, 0, 0.14 }, { 1, 0.9, 0.38, 0, 0.04 } }, { quina = 5 })
		torso:bola(EYE, HEART, V(0.5, 0.66, 0.34), function(dir)
			return 1 + 0.22 * noise(dir.X * 2.6, dir.Y * 2.6, dir.Z * 2.6 + 2)
		end, 1)
		torso:bola(HOT, HEART + V(0, -0.06, -0.1), V(0.28, 0.34, 0.24), nil, 0.9)
		for i, q in { { -0.13, 0.5, 0.16 }, { 0.12, 0.62, 0.15 }, { 0, 0.78, 0.2 } } do
			torso:chama(if i == 3 then HOT else EYE, CFrame.new(HEART + V(q[1], 0.06, -0.06)), q[2], q[3], 0.07)
		end
		local chest = volta(1.06, 0.6, 0.34, function(u, v)
			return 0.2 * math.exp(-((v - 0.52) / 0.46) ^ 2) + 0.05 * max(0, 1 - abs(u) * 1.2)
		end)
		local function over(h0)
			return T.sobre(chest, h0)
		end
		for s = -1, 1, 2 do
			dupla(torso, IRON, GOLD, espelho({ { 0.1, 0.98 }, { 0.84, 1.02 }, { 1.62, 0.86 }, { 1.62, -0.14 }, { 1.02, -0.3 }, { 0.5, -0.4 }, { 0.44, -0.14 }, { 0.3, -0.06 }, { 0.46, 0.16 }, { 0.27, 0.27 }, { 0.44, 0.5 }, { 0.22, 0.62 }, { 0.34, 0.8 } }, s), chest, { grossa = 0.12, chanfro = 0.05, debrum = 0.035 })
			dupla(torso, STEEL, GOLD, espelho({ { 0.5, 0.94 }, { 1.06, 0.94 }, { 1.5, 0.74 }, { 1.36, 0.42 }, { 0.92, 0.34 }, { 0.6, 0.56 } }, s), over(0.1), { grossa = 0.08, chanfro = 0.04, debrum = 0.025 })
			-- costelas: garras de ouro velho que se fecham sobre a brasa
			for i, v in { 0.72, 0.42, 0.14, -0.14 } do
				local a = chest(-(0.5 - 0.02 * i) * s, v + 0.02, 0.1)
				pluma(torso, GOLD, nil, a, V(0.05 * s, v - 0.13, -0.86 + 0.03 * i), V(0, 0.2, -1), 0.085, { dobra = V(0.02 * s, 0.1, -0.12), raiz = 0.9, barriga = 0.25, alto = 0.06 })
			end
			-- rachaduras acesas no ferro
			for _, crack in { { { 0.46, 0.5 }, { 0.72, 0.28 }, { 0.84, 0.3 }, { 1.12, 0.08 } }, { { 0.32, -0.05 }, { 0.62, 0.02 }, { 0.78, -0.16 }, { 1, -0.14 } }, { { 0.72, 0.28 }, { 0.7, 0.14 }, { 0.84, 0.04 } } } do
				local line, fat = {}, {}
				for i, q in crack do
					line[i], fat[i] = chest(-q[1] * s, q[2], 0.125), 0.03 * (1 - (i - 1) / #crack)
				end
				torso:prisma(EYE, line, fat, 4)
			end
		end
		virado(torso, PI, function() -- costas inteiras, com espinhos na coluna
			dupla(torso, IRON, GOLD, T.inteiro({ { 0, 1 }, { 0.86, 1.02 }, { 1.5, 0.84 }, { 1.5, -0.1 }, { 0.9, -0.3 }, { 0, -0.44 } }), chest, { grossa = 0.12, chanfro = 0.05, debrum = 0.03 })
		end)
		-- barriga em laminas
		for i = 0, 2 do
			local y = -0.24 - i * 0.17
			casco(torso, if i == 1 then STEEL else IRON, { { y - 0.13, 0.9 + 0.03 * i, 0.5 + 0.03 * i }, { y, 0.98 + 0.02 * i, 0.58 + 0.03 * i }, { y + 0.1, 0.92, 0.52 } }, { passo = 2, quina = 3.6 })
		end
		-- gola: folhas de ferro em volta do pescoco, as de tras bem altas
		for i = 0, 10 do
			local a = (i / 10 - 0.5) * 2 * 2.5 + PI
			local back = 0.5 + 0.5 * cos(a - PI)
			local out = V(sin(a), 0, -cos(a) * 0.76)
			pluma(torso, if i % 2 == 0 then IRON else STEEL, GOLD, out * 0.72 + V(0, 0.88, 0), out * (0.94 + 0.16 * back) + V(0, 1.24 + 0.62 * back + (if i % 2 == 0 then 0.14 else 0), 0), out - V(0, 0.2, 0), 0.2, { borda = 0.026, raiz = 0.9 })
		end

		-------- a coroa que ele perdeu: um aro partido que gira nas costas, com a brasa por dentro. Some enquanto ele dorme
		local hub = C(0, 1.85, 1.5)
		local ARO, PONTA, FIO = { rgb(104, 92, 112), nil, "Halo", 0, hub }, { GOLD[1], nil, "Halo", 0, hub }, { EYE[1], Neon, "Halo", 0, hub }
		local function rim(a, r, z)
			return hub.Position + V(sin(a) * r, cos(a) * r, z or 0)
		end
		for i = 0, 11 do
			if i ~= 4 and i ~= 7 and i ~= 8 then -- pedacos que faltam
				local line, fire = {}, {}
				for k = 0, 5 do
					local a = (i + 0.06 + 0.88 * k / 5) / 12 * TAU
					line[k + 1], fire[k + 1] = rim(a, 2.15 + 0.03 * sin(i * 2.7 + k)), rim(a, 1.96)
				end
				torso:tubo(ARO, line, { 0.02, 0.12, 0.14, 0.14, 0.12, 0.02 }, { lados = 6, passo = 2 })
				torso:tubo(FIO, fire, { 0.006, 0.06, 0.07, 0.07, 0.06, 0.006 }, { lados = 5, passo = 2 })
				local mid, tall = (i + 0.5) / 12 * TAU, if i % 3 == 0 then 1.15 elseif i % 3 == 1 then 0.62 else 0.8
				for side = -1, 1, 2 do
					pluma(torso, if i % 3 == 0 then PONTA else ARO, nil, rim(mid, 2.1), rim(mid + 0.05 * sin(i * 3), 2.15 + tall), V(0, 0, side), if i % 3 == 0 then 0.3 else 0.22, { raiz = 0.85, barriga = 0.3, alto = 0.1 })
				end
				if i % 3 == 0 then
					torso:prisma(FIO, { rim(mid, 2.3, -0.11), rim(mid, 2.55, -0.13), rim(mid, 2.95, -0.08) }, { 0.01, 0.045, 0.004 }, 4)
					torso:prisma(FIO, { rim(mid, 2.3, 0.11), rim(mid, 2.55, 0.13), rim(mid, 2.95, 0.08) }, { 0.01, 0.045, 0.004 }, 4)
				end
			end
		end

		-------- manto de penas de corvo nas costas e a capa em tres panos queimados
		for row = 0, 2 do
			local many = 11 - row
			for i = 0, many - 1 do
				local u = (i / (many - 1) - 0.5) * 2
				local x = u * (1.16 - 0.1 * row)
				local a = V(x * 0.84, 1.16 + 0.04 * row - 0.06 * u * u, 0.68 + 0.16 * row - 0.2 * u * u)
				local b = V(x * 1.42 + 0.06 * sin(i * 2.3 + row), -0.46 + 0.42 * row - 0.2 * cos(i * 1.7) + 0.3 * u * u, 1.34 + 0.1 * row - 0.3 * u * u)
				pluma(torso, if (i + row) % 2 == 0 then FEATHER else FEATHER2, nil, a, b, V(u * 0.5, 0.5, 1), 0.23, { raiz = 0.6, barriga = 0.45, alto = 0.06, dobra = V(0.1 * u, 0.2, 0.14) })
			end
		end
		for k = -1, 1 do
			local x0, x1 = k * 0.78 - 0.56, k * 0.78 + 0.56
			local hinge = C(k * 0.7, 0.86, 0.66)
			local cloth = { if k == 0 then WINE[1] else RED[1], Fabric, "Pano", 0, hinge, 40 + k }
			local long = if k == 0 then -2.9 else -2.72
			local function at(u, v)
				local x = (x0 + (x1 - x0) * u) * (1 + 0.34 * v)
				local rag = (noise(u * 4.6 + k * 3.1, 1.7) * 0.9 + 0.34 * abs(sin(u * 11 + k))) * v ^ 5
				local fold = 0.1 * sin(u * 10 + k * 2.1 + 0.9 * v) * (0.25 + v)
				return V(x, 0.92 + (long - 0.92) * v + rag, 0.7 + 0.96 * v ^ 1.25 - 0.12 * k * k * v + fold + (if k == 0 then 0.07 else 0))
			end
			torso:pano(cloth, 14, 12, function(u, v)
				return at(u, v), 0.62 + 0.38 * cos(u * 10 + k * 2.1 + 0.9 * v)
			end, 0.05)
			if k ~= 0 then -- debrum de ouro na beira de fora
				local line = {}
				for i = 0, 9 do
					line[i + 1] = at(if k > 0 then 1 else 0, i / 10)
				end
				torso:tubo({ GOLD[1], Metal, "Pano", 0, hinge, 40 + k }, line, { 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.045, 0.03, 0.004 }, { lados = 5, passo = 2 })
			end
		end

		-------- cinto, caveira, saiote de laminas e a estola da frente
		casco(torso, { rgb(46, 30, 32) }, { { -0.86, 1.02, 0.6 }, { -0.74, 1.06, 0.66 }, { -0.62, 1.02, 0.6 } }, { passo = 2, quina = 4 })
		filete(torso, GOLD, -0.62, 1.02, 0.62, 0.035)
		filete(torso, GOLD, -0.87, 1.02, 0.62, 0.035)
		Malhas.cranio(torso, C(0, -0.72, -0.8) * CFrame.Angles(0.1, 0, 0), 0.5, GOLD, { alma = EYE, detalhe = 0.8 })
		local hip = volta(1.1, 0.66, 0.3)
		for _, turn in { 0, PI } do
			virado(torso, turn, function()
				for s = -1, 1, 2 do
					for i, q in { { 1.52, 0.9, 0.26 }, { 1.12, 1.16, 0.3 }, { 0.68, 0.98, 0.27 } } do
						local a, b = hip(q[1] * s, -0.84, 0.04 + i * 0.016), hip((q[1] + 0.1) * s, -0.84 - q[2], 0.34 + i * 0.016)
						pluma(torso, if i % 2 == 0 then IRON else STEEL, GOLD, a, b, hip(q[1] * s, -0.9, 1) - hip(q[1] * s, -0.9, 0) + V(0, 0.2, 0), q[3], { raiz = 0.9, borda = 0.032, barriga = 0.45 })
					end
				end
			end)
		end
		local front = C(0, -0.86, -0.72)
		local function stole(u, v)
			local tip = (1 - abs(u * 2 - 1)) * 0.46 * v
			return V((u * 2 - 1) * (0.38 + 0.1 * v), -0.86 - 1.3 * v - tip, -0.74 - 0.36 * v ^ 1.2 + 0.05 * sin(u * 9) * v)
		end
		torso:pano({ RED[1], Fabric, "Pano", 0, front }, 8, 9, function(u, v)
			return stole(u, v), 0.72 + 0.28 * cos(u * 9)
		end, 0.04)
		local rim = {}
		for i = 0, 5 do
			rim[#rim + 1] = stole(0, i / 5)
		end
		rim[#rim + 1] = stole(0.5, 1)
		for i = 5, 0, -1 do
			rim[#rim + 1] = stole(1, i / 5)
		end
		torso:prisma({ GOLD[1], Metal, "Pano", 0, front }, rim, 0.04, 4, 0.5)
		local mark = { EYE[1], Neon, "Nucleo", 0, front } -- a coroa bordada que brilha
		local function on(x, y)
			return V(x, y, -0.79 - 0.36 * ((-0.86 - y) / 1.3) ^ 1.2)
		end
		torso:prisma(mark, { on(-0.2, -1.72), on(-0.25, -1.4), on(-0.11, -1.56), on(0, -1.3), on(0.11, -1.56), on(0.25, -1.4), on(0.2, -1.72), on(-0.2, -1.72) }, 0.022, 4)

		-------- elmo: caveira de ferro, com a fresta brava e os dentes
		local rows = { { -0.8, 0.2, 0.46, 0.3 }, { -0.5, 0.44, 0.7, 0.52 }, { -0.12, 0.62, 0.72, 0.66 }, { 0.26, 0.7, 0.76, 0.72 }, { 0.54, 0.64, 0.7, 0.68 }, { 0.62, 0.5, 0.56, 0.54 } }
		local at = T.concha(head, IRON, rows, 2.5, 0.08)
		for s = -1, 1, 2 do
			dupla(head, STEEL, GOLD, espelho({ { 0.012, 0.1 }, { 0.2, 0.18 }, { 0.5, 0.3 }, { 0.92, 0.34 }, { 0.94, 0.56 }, { 0.012, 0.56 } }, s), at, { grossa = 0.16, chanfro = 0.06, debrum = 0.02, passo = 0.13 }) -- cenho
			dupla(head, IRON, GOLD, espelho({ { 0.24, -0.06 }, { 0.6, 0.06 }, { 1.1, 0.16 }, { 1.2, -0.3 }, { 0.84, -0.62 }, { 0.56, -0.76 }, { 0.5, -0.44 }, { 0.36, -0.28 } }, s), at, { grossa = 0.12, chanfro = 0.05, debrum = 0.024, passo = 0.13 }) -- faces
			dupla(head, STEEL, GOLD, espelho({ { 1.14, 0.54 }, { 2.05, 0.54 }, { 2.05, -0.2 }, { 1.6, -0.5 }, { 1.24, -0.3 } }, s), at, { grossa = 0.08, debrum = 0.022, passo = 0.16 })
			head:placa(VOID, 0.03, espelho({ { 0.03, 0.06 }, { 0.2, 0.14 }, { 0.7, 0.3 }, { 0.78, 0.12 }, { 0.3, -0.1 } }, s), { curva = at, chanfro = 0.01, passo = 0.13 })
			head:placa(EYE, 0.09, espelho({ { 0.12, 0.06 }, { 0.3, 0.14 }, { 0.58, 0.25 }, { 0.5, 0.1 }, { 0.28, 0.01 } }, s), { curva = at, chanfro = 0.02, passo = 0.13 })
			head:placa(VOID, 0.03, espelho({ { 0.012, -0.08 }, { 0.1, -0.26 }, { 0.012, -0.24 } }, s), { curva = at, chanfro = 0.008, passo = 0.13 }) -- nariz
			local spark = at(-0.56 * s, 0.24, 0.05)
			head:chama(EYE, CFrame.lookAt(spark, spark + V(0.2 * s, 0, -1)) * CFrame.Angles(0.9, 0, -0.9 * s), 0.6, 0.13, 0.09) -- o olho escorre para cima
			for i = 0, 3 do -- dentes
				local u = (0.06 + i * 0.115) * s
				head:prisma(GOLD, { at(-u, -0.32 + 0.02 * i, 0.07), at(-u, -0.5 + 0.03 * i, 0.1), at(-u * 0.96, -0.62 + 0.05 * i, 0.06) }, { 0.05, 0.045, 0.004 }, 4)
				head:prisma(GOLD, { at(-u * 0.92, -0.78 + 0.05 * i, 0.07), at(-u, -0.66 + 0.04 * i, 0.09) }, { 0.045, 0.004 }, 4)
			end
			-- chifres curtos das temporas, para tras
			pluma(head, STEEL, GOLD, at(-1.14 * s, 0.16, 0.06), V(1.2 * s, 0.62, 0.7), V(s, 0, -0.4), 0.17, { borda = 0.026, dobra = V(0.18 * s, -0.1, 0) })
			pluma(head, IRON, GOLD, at(-1.16 * s, -0.2, 0.06), V(1.06 * s, -0.16, 0.74), V(s, 0, -0.4), 0.13, { borda = 0.022, dobra = V(0.14 * s, -0.06, 0) })
		end
		head:placa(VOID, 0.02, T.inteiro({ { 0, -0.3 }, { 0.5, -0.26 }, { 0.46, -0.7 }, { 0, -0.78 } }), { curva = at, chanfro = 0.008, passo = 0.16 })
		pluma(head, GOLD, nil, at(0, -0.14, 0.06), V(0, 0.62, -0.96), V(0, 0.1, -1), 0.1, { alto = 0.08 })

		-------- coroa partida que queima
		casco(head, GOLD, { { 0.4, 0.73, 0.79 }, { 0.47, 0.8, 0.86 }, { 0.62, 0.77, 0.83 }, { 0.72, 0.84, 0.9 }, { 0.78, 0.76, 0.82 } }, { quina = 2.5, passo = 2 })
		for i = 0, 10 do
			local a = i / 11 * TAU
			local out = V(sin(a), 0, -cos(a) * 1.06)
			local tall = if i == 0 then 1.86 elseif i % 2 == 0 then 1.4 else 0.92
			if i == 7 then
				tall = 0.34 -- quebrada
			end
			if i ~= 4 then -- e uma que falta
				local from = out * 0.76 + V(0, 0.64, 0)
				pluma(head, GOLD, STEEL, from, out * (0.84 + 0.14 * tall) + V(0, 0.66 + tall, 0), out, if i % 2 == 0 then 0.2 else 0.15, { raiz = 0.9, barriga = 0.3, borda = 0.02, alto = 0.09, dobra = out * 0.14 })
				if i % 2 == 0 and i ~= 7 then
					T.gema(head, EYE, STEEL, out * 0.86 + V(0, 0.6, 0), 0.085, out)
				end
			end
		end
		for i, q in { { 0, 0, 1.5, 0.5 }, { -0.3, 0.12, 1.06, 0.34 }, { 0.32, 0.06, 1.18, 0.34 }, { 0.1, 0.34, 0.98, 0.34 }, { -0.1, -0.3, 0.84, 0.3 } } do
			head:chama(if i == 1 then HOT else EYE, CFrame.new(q[1], 0.6, q[2]) * CFrame.Angles(0.16, i * 1.9, 0), q[3], q[4], 0.11)
		end
		-- cabelo cinza, comprido, solto nas costas
		local ash = { rgb(206, 200, 206), rgb(170, 160, 172), rgb(128, 118, 134) }
		for i = 0, 12 do
			local u = (i / 12 - 0.5) * 2
			local layer = i % 3
			local long = 1.5 + 0.4 * sin(i * 2.4) - 0.5 * abs(u)
			local ink = { ash[layer + 1], Fabric, "Pano", 0, C(0, 0.2, 0.7), 60 + layer }
			head:tubo(ink, {
				V(u * 0.6, 0.42, 0.66 - 0.22 * u * u),
				V(u * 0.84, 0.02, 0.98 - 0.18 * u * u + 0.05 * layer),
				V(u * 0.86 + 0.06 * sin(i * 1.3), -0.6 * long / 1.6, 1.36 - 0.1 * u * u + 0.07 * layer),
				V(u * 0.84 + 0.16 * sin(i * 2.1), -1.1 * long / 1.6, 1.52 + 0.12 * sin(i * 1.9)),
				V(u * 0.8 + 0.24 * sin(i * 2.9), -1.1 * long, 1.64 + 0.2 * sin(i * 1.1)),
			}, { 0.07, 0.12, 0.12, 0.08, 0.004 }, { lados = 6, passo = 4, chato = 0.7, tom = function(f)
				return 0.66 + 0.34 * sin(f * 8 + i) ^ 2
			end })
		end

		-------- bracos
		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			casco(arm, IRON, { { 0.02, 0.53, 0.53 }, { 0.5, 0.58, 0.58, 0.02 * s }, { 0.88, 0.54, 0.54, 0.02 * s }, { 1.04, 0.3, 0.3 } }, { quina = 3 })
			virado(arm, -s * PI / 2, function()
				for i = 0, 2 do -- ombreira: laminas empilhadas, cada uma mais para fora
					local y, out = -0.02 + i * 0.26, i * 0.09
					faces(arm, if i % 2 == 0 then STEEL else IRON, GOLD, {
						{ { 0, y + 0.26, -0.66 - out }, { 0.46, y + 0.26, -0.64 - out }, { 0.76 + out / 2, y + 0.22, -0.38 - out }, { 0.78 + out / 2, y + 0.28, 0.36 } },
						{ { 0, y - 0.3, -0.92 - out }, { 0.46, y - 0.14, -0.84 - out }, { 0.84 + out / 2, y - 0.12, -0.48 - out }, { 0.82 + out / 2, y + 0.02, 0.4 } },
					}, { fio = 0.03 })
				end
				faces(arm, STEEL, GOLD, {
					{ { 0, 1.28, 0.34 }, { 0.36, 1.3, 0.34 }, { 0.74, 1.14, 0.36 }, { 0.88, 0.9, 0.42 } },
					{ { 0, 1.28, -0.44 }, { 0.4, 1.2, -0.42 }, { 0.84, 0.98, -0.3 }, { 0.94, 0.78, 0.1 } },
					{ { 0, 1, -0.94 }, { 0.48, 0.92, -0.88 }, { 0.94, 0.74, -0.54 }, { 0.98, 0.66, 0.16 } },
					{ { 0, 0.66, -1.36 }, { 0.5, 0.64, -1.14 }, { 1.06, 0.58, -0.76 }, { 1.02, 0.6, 0.44 } },
				}, { fio = 0.06, nervura = s > 0 })
			end)
			if s < 0 then -- uma caveira coroada morde o ombro esquerdo
				Malhas.cranio(arm, C(-0.66, 1.06, -0.5) * CFrame.Angles(0, PI / 2 * 0.36, 0) * CFrame.Angles(-0.06, 0, 0), 1.06, BONE, { alma = EYE, detalhe = 0.9 })
				for i = -2, 2 do
					pluma(arm, IRON, GOLD, V(-0.62 + 0.05 * abs(i), 1.3, 0.16 * i + 0.1), V(-0.94 - 0.1 * abs(i), 2.1 - 0.2 * abs(i), 0.34 * i + 0.34), V(-1, 0.1, -0.6), 0.14, { borda = 0.024, raiz = 0.9 })
				end
			else -- no direito, um leque de laminas
				for i = -2, 2 do
					local tall = 1.18 - 0.16 * abs(i)
					pluma(arm, if i % 2 == 0 then STEEL else IRON, GOLD, V(0.5, 1, 0.24 * i), V(1.3 - 0.08 * abs(i), 1 + tall, 0.52 * i + 0.12), V(1, 0.3, 0), 0.19, { borda = 0.028, raiz = 0.8, dobra = V(0.24, -0.14, 0) })
				end
			end
			filete(arm, GOLD, -0.14, 0.5, 0.5, 0.05)
			casco(arm, IRON, { { -0.84, 0.53, 0.53 }, { -0.5, 0.58, 0.58 }, { -0.2, 0.54, 0.54 } })
			virado(arm, -s * PI / 2, function()
				for i = 0, 1 do
					local y = -0.5 + i * 0.3
					faces(arm, if i == 0 then STEEL else IRON, GOLD, {
						{ { 0, y + 0.12, -0.7 - i * 0.05 }, { 0.4, y + 0.1, -0.66 - i * 0.05 }, { 0.68, y + 0.04, -0.38 }, { 0.66, y - 0.02, 0.3 } },
						{ { 0, y - 0.38, -0.7 - i * 0.03 }, { 0.34, y - 0.28, -0.64 - i * 0.03 }, { 0.64, y - 0.24, -0.36 }, { 0.62, y - 0.22, 0.26 } },
					}, { fio = 0.042 })
				end
				for i = 0, 2 do -- barbatanas do antebraco
					pluma(arm, STEEL, GOLD, V(0, -0.72 + 0.26 * i, -0.7), V(0, -0.34 + 0.32 * i, -1.14 - 0.07 * i), V(1, 0, 0), 0.13, { borda = 0.024, alto = 0.05 })
				end
			end)
			-- corrente partida no pulso: balanca com ele
			local hang = C(0.56 * s, -0.84, 0.3)
			local LINK = { rgb(96, 88, 102), nil, "Pano", 0, hang, 90 + s }
			for i = 0, if s < 0 then 6 else 3 do
				local at, loop = hang.Position + V(0.02 * s * i, -0.14 - 0.25 * i, 0.03 * sin(i * 2)), {}
				for k = 0, 8 do
					local a = k / 8 * TAU * (if s > 0 and i == 3 then 0.62 else 1) -- o ultimo elo do direito esta aberto
					local x, y = sin(a) * 0.1, cos(a) * 0.17
					loop[k + 1] = at + (if i % 2 == 0 then V(x, y, 0) else V(0, y, x))
				end
				arm:tubo(LINK, loop, { 0.04, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04, 0.04 }, { lados = 5, passo = 1 })
			end
			casco(arm, IRON, { { -1.02, 0.42, 0.44 }, { -0.96, 0.53, 0.55 }, { -0.84, 0.56, 0.57 }, { -0.78, 0.52, 0.52 } }, { passo = 2 })
			garra(arm, STEEL, GOLD, V(0, -1, 0), s, if s < 0 then 0.96 else 0.66, 4)

			-------- pernas
			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			casco(leg, IRON, { { 0, 0.52, 0.53 }, { 0.5, 0.57, 0.58 }, { 0.9, 0.53, 0.53 } })
			for k = -1, 1 do -- coxote
				pluma(leg, if k == 0 then STEEL else IRON, GOLD, V(0.3 * k, 0.86, -0.56), V(0.34 * k, 0.1, -0.7), V(0.3 * k, 0, -1), 0.2, { borda = 0.026, raiz = 0.8, barriga = 0.4 })
			end
			casco(leg, IRON, { { -0.84, 0.53, 0.56 }, { -0.4, 0.57, 0.6 }, { -0.08, 0.53, 0.55 } })
			for i = 0, 1 do -- greva em duas laminas
				local y = -0.52 + i * 0.3
				faces(leg, if i == 0 then STEEL else IRON, GOLD, { { { 0, y + 0.1, -0.76 - i * 0.04 }, { 0.3, y + 0.14, -0.68 - i * 0.04 }, { 0.62, y + 0.2, -0.26 }, { 0.6, y + 0.22, 0.2 } }, { { 0, y - 0.44, -0.74 - i * 0.04 }, { 0.28, y - 0.28, -0.68 - i * 0.04 }, { 0.6, y - 0.22, -0.24 }, { 0.58, y - 0.16, 0.2 } } }, { fio = 0.042, nervura = true })
			end
			pluma(leg, STEEL, GOLD, V(0, -0.3, -0.78), V(0, 0.52, -0.92), V(0, 0, -1), 0.27, { borda = 0.036, alto = 0.15, barriga = 0.42, dobra = V(0, 0, -0.1) }) -- joelho
			for k = -1, 1, 2 do
				pluma(leg, IRON, GOLD, V(0.22 * k, -0.06, -0.68), V(0.68 * k, 0.34, -0.66), V(0.5 * k, 0, -1), 0.15)
			end
			casco(leg, IRON, { { -1.01, 0.54, 0.74, 0, -0.17 }, { -0.94, 0.56, 0.76, 0, -0.18 }, { -0.82, 0.55, 0.62, 0, -0.06 }, { -0.76, 0.51, 0.53 } }, { passo = 3 })
			for i = 0, 1 do -- bota com bico
				faces(leg, if i == 0 then STEEL else IRON, GOLD, { { { 0, -0.74 - i * 0.02, -0.68 + i * 0.1 }, { 0.26, -0.8, -0.62 + i * 0.1 }, { 0.54, -0.92, -0.38 + i * 0.1 } }, { { 0, -0.95 + i * 0.08, -1.36 + i * 0.34 }, { 0.16, -0.97 + i * 0.05, -1.04 + i * 0.26 }, { 0.55, -0.99, -0.54 + i * 0.16 } } }, { fio = 0.036 })
			end
		end

		-------- montante: lamina negra de fio claro, lascada, com a brasa correndo nas rachaduras; a guarda e uma coroa aberta
		local d = c.Espada
		local blade = { { 0.5, 0.3 }, { 0.86, 0.5 }, { 1.06, 0.38 }, { 1.44, 0.68 }, { 1.72, 0.45 }, { 3, 0.47 }, { 3.12, 0.32 }, { 3.28, 0.48 }, { 4.9, 0.45, true }, { 5.5, 0.3, true }, { 6.1, 0 }, { 5.5, -0.28, true }, { 4.66, -0.45 }, { 4.5, -0.27 }, { 4.34, -0.46 }, { 1.72, -0.45 }, { 1.44, -0.68 }, { 1.06, -0.38 }, { 0.86, -0.5 }, { 0.5, -0.3 } }
		d:placa(EDGE, 0.12, blade, { chanfro = 0.13, fundo = 0.055 })
		d:placa(IRON, 0.22, blade, { encolhe = 0.14, chanfro = 0.05, fundo = 0.06 })
		for side = -1, 1, 2 do
			local x = 0.115 * side
			for _, crack in { { { 0.6, 0 }, { 1.3, 0.05 }, { 2, -0.05 }, { 2.9, 0.06 }, { 3.8, -0.03 }, { 4.9, 0.02 }, { 5.6, 0 } }, { { 1.3, 0.05 }, { 1.44, 0.24 }, { 1.5, 0.4 } }, { { 2, -0.05 }, { 2.3, -0.2 }, { 2.4, -0.34 } }, { { 2.9, 0.06 }, { 3.06, 0.2 }, { 3.14, 0.3 } }, { { 3.8, -0.03 }, { 4.2, -0.16 }, { 4.46, -0.26 } }, { { 4.3, 0 }, { 4.6, 0.18 }, { 4.9, 0.24 } } } do
				local line, fat = {}, {}
				for i, q in crack do
					line[i], fat[i] = V(x, q[2], -q[1]), (if #crack > 3 then 0.05 else 0.032) * (if i == #crack then 0.1 else 1 - 0.3 * i / #crack)
				end
				d:prisma(EYE, line, fat, 4)
			end
		end
		for s = -1, 1, 2 do
			for i, q in { { 0.5, -0.9, 1.62 }, { 0.3, -1.1, 0.9 }, { 0.46, 0.12, 1.16 } } do
				pluma(d, GOLD, STEEL, V(0, 0.14 * s, -0.34), V(0, q[3] * s, q[2]), V(1, 0, 0), 0.17 - 0.02 * i, { borda = 0.022, alto = 0.1, dobra = V(0, 0.3 * s, if i == 3 then 0 else 0.2) })
				pluma(d, GOLD, nil, V(0, 0.14 * s, -0.34), V(0, q[3] * s, q[2]), V(-1, 0, 0), 0.17 - 0.02 * i, { alto = 0.1, dobra = V(0, 0.3 * s, if i == 3 then 0 else 0.2) })
			end
			T.gema(d, EYE, GOLD, V(0.15 * s, 0, -0.4), 0.15, V(s, 0, 0))
		end
		d:tubo({ rgb(74, 34, 36) }, { V(0, 0, -0.3), V(0, 0, 0.2), V(0, 0, 1) }, { 0.1, 0.115, 0.1 }, { lados = 9, tom = function(t)
			return 0.6 + 0.4 * sin(t * 40) ^ 2
		end })
		for i = 0, 3 do
			local a = i / 4 * TAU
			d:prisma(GOLD, { V(0, 0, 1), V(cos(a) * 0.16, sin(a) * 0.16, 1.12), V(cos(a) * 0.14, sin(a) * 0.14, 1.46) }, { 0.1, 0.09, 0.004 }, 4)
		end
		d:bola(EYE, V(0, 0, 1.24), 0.2, nil, 0.8)
		return c
	end

	---------------------------------------------------------------- O Uivo Branco

	-- cristal: base estreita, barriga e a ponta cortada fora do eixo
	local function cristal(d, ink, from, to, wide, turn)
		local way = to - from
		local side = way:Cross(V(0.3, 0.2, 0.9)).Unit * wide * 0.5
		d:prisma(ink, { from, from + way * 0.3, from + way * 0.76, to + side }, { wide * 0.7, wide, wide * 0.7, 0.003 }, 5, turn or 0)
	end
	-- tufo de pelo: mecha comprida que sai de `at` para `out` e cai; drop = quanto pende. Cada um sai um pouco diferente
	local wild = Random.new(7)
	local function tufo(d, ink, at, out, long, wide, drop)
		out = (out.Unit + V(wild:NextNumber(-0.22, 0.22), wild:NextNumber(-0.12, 0.2), wild:NextNumber(-0.22, 0.22))).Unit
		long *= wild:NextNumber(0.8, 1.25)
		wide *= wild:NextNumber(0.85, 1.2)
		pluma(d, ink, nil, at - out * 0.06, at + out * long * (1 - 0.6 * drop) + V(0, -long * drop, 0), out + V(0, 0.35, 0), wide, { raiz = 0.85, barriga = 0.2, alto = wide * 0.6, dobra = out * long * 0.24 + V(0, 0.1 * long, 0) })
	end

	M.LISTA.Uivo = { corpo = rgb(44, 52, 76), escala = 1.9, forro = {} }
	function M.Uivo()
		local c = corpo()
		local head, torso = c.Head, c.Torso
		local LIGHT, VOID = { rgb(70, 170, 255), Neon, "Nucleo" }, { rgb(7, 10, 18) }
		local BONE, SKIN, SINEW = { rgb(222, 224, 216) }, { rgb(78, 88, 118) }, { rgb(48, 56, 82) }
		local FUR, FUR2, FUR3 = { rgb(222, 232, 246) }, { rgb(150, 172, 210) }, { rgb(78, 98, 146) } -- pontas claras sobre um fundo escuro: o volume aparece mesmo na neve
		local ICE, DEEP, CLAW = { rgb(146, 212, 252) }, { rgb(62, 134, 214) }, { rgb(186, 230, 255) }
		local CLOTH, ROPE, RIBBON = rgb(44, 58, 104), { rgb(112, 92, 74) }, rgb(178, 38, 50)

		-- pele com veias escuras, osso encardido embaixo e geada no que aponta para cima
		local function paint(at, tone, ink)
			local spot = 0.3 * noise(at.X * 2.3, at.Y * 2.3, at.Z * 2.3 + 5) + 0.16 * noise(at.X * 8, at.Y * 8, at.Z * 8)
			if ink == FUR[1] or ink == FUR2[1] or ink == FUR3[1] then
				return dark(ink:Lerp(rgb(96, 130, 190), 0.4 * (1 - tone)), 0.5 + 0.5 * tone + 0.3 * spot)
			end
			return dark(ink, (0.38 + 0.62 * tone) * (1 + spot))
		end
		for _, d in c do
			d.cor = paint
		end
		head.cor = function(at, tone, ink)
			if ink == BONE[1] then -- a galhada vira gelo nas pontas
				local far = smooth((math.sqrt(at.X * at.X + at.Y * at.Y) - 1.5) / 1.5)
				ink = ink:Lerp(rgb(96, 180, 250), 0.85 * far)
			end
			return paint(at, tone, ink)
		end

		-------- cabeca: caveira comprida de cervo. aneis { z, y do meio, meia largura, para cima, para baixo }
		head.giro = C(0, 0.06, -0.3)
		local function osso(ink, rows, sides)
			local lists = {}
			for k = 1, 5 do
				local list = {}
				for i, r in rows do
					list[i] = r[k]
				end
				lists[k] = Malhas.spline(list, 4)
			end
			local last = #lists[1]
			head:grade(ink, sides, last - 1, true, function(i, j)
				local a = i / sides * TAU
				local x, y = cos(a), sin(a)
				x, y = math.sign(x) * abs(x) ^ 0.8, math.sign(y) * abs(y) ^ 0.8
				local k = j + 1
				return V(x * lists[3][k], lists[2][k] + y * (if y > 0 then lists[4][k] else lists[5][k]), lists[1][k]), 0.72 + 0.28 * max(0, y)
			end)
		end
		osso(BONE, { { 0.66, 0.14, 0.01, 0.01, 0.01 }, { 0.5, 0.15, 0.4, 0.32, 0.26 }, { 0.1, 0.14, 0.58, 0.46, 0.3 }, { -0.28, 0.1, 0.56, 0.42, 0.22 }, { -0.56, 0, 0.36, 0.33, 0.18 }, { -0.95, -0.14, 0.24, 0.23, 0.15 }, { -1.4, -0.3, 0.21, 0.15, 0.12 }, { -1.86, -0.46, 0.15, 0.08, 0.08 }, { -2.02, -0.52, 0.01, 0.01, 0.01 } }, 22)
		-- a venta: um vao fundo entre dois ossos compridos, com a ponta do osso do nariz por cima
		head:bola(VOID, C(0, -0.2, -1.5) * CFrame.Angles(-0.42, 0, 0), V(0.25, 0.14, 0.86), nil, 0.9)
		head:tubo(BONE, { V(0, 0.34, -0.6), V(0, 0.12, -0.98), V(0, -0.05, -1.34) }, { 0.06, 0.09, 0.01 }, { lados = 7 })
		for s = -1, 1, 2 do
			head:tubo(BONE, { V(0.12 * s, 0.02, -1.08), V(0.17 * s, -0.16, -1.42), V(0.12 * s, -0.37, -1.82), V(0.04 * s, -0.48, -2.04) }, { 0.03, 0.065, 0.06, 0.03 }, { lados = 7 })
		end
		head:tubo(LIGHT, { V(0.02, 0.56, 0.1), V(-0.08, 0.53, -0.16), V(0.06, 0.46, -0.36), V(-0.02, 0.36, -0.58) }, { 0.004, 0.035, 0.03, 0.003 }, { lados = 5, passo = 2 })
		head:bola(LIGHT, V(0, -0.3, -0.62), V(0.4, 0.2, 0.9), nil, 0.9) -- a goela acesa
		for s = -1, 1, 2 do
			head:bola(VOID, C(0.36 * s, 0.12, -0.46) * CFrame.Angles(0, 0, 0.5 * s), V(0.52, 0.36, 0.44), nil, 1)
			head:tubo(LIGHT, { V(0.24 * s, 0.05, -0.68), V(0.4 * s, 0.12, -0.68), V(0.55 * s, 0.24, -0.54) }, { 0.02, 0.075, 0.01 }, { lados = 7 })
			head:chama(LIGHT, CFrame.new(0.52 * s, 0.2, -0.56) * CFrame.Angles(0.9, 0, -0.85 * s), 0.86, 0.14, 0.11)
			head:tubo(BONE, { V(0.06 * s, 0.14, -0.92), V(0.3 * s, 0.34, -0.74), V(0.64 * s, 0.5, -0.4), V(0.72 * s, 0.3, -0.06), V(0.58 * s, 0.06, 0.16) }, { 0.05, 0.13, 0.13, 0.09, 0.02 }, { lados = 8 }) -- cenho fechado
			head:tubo(BONE, { V(0.6 * s, -0.06, 0.1), V(0.6 * s, -0.12, -0.34), V(0.38 * s, -0.16, -0.74), V(0.2 * s, -0.24, -1.16) }, { 0.05, 0.11, 0.08, 0.02 }, { lados = 8 }) -- maca do rosto
			for i, q in { { -1.88, 0.09, 0.46 }, { -1.64, 0.15, 0.24 }, { -1.42, 0.18, 0.34 }, { -1.2, 0.2, 0.2 }, { -1, 0.21, 0.24 }, { -0.82, 0.23, 0.15 } } do
				local y = -0.5 + 0.32 * (i - 1) / 5
				head:prisma(BONE, { V(q[2] * s, y + 0.06, q[1]), V(q[2] * s * 1.06, y - q[3] * 0.5, q[1] - 0.02), V(q[2] * s * 0.96, y - q[3], q[1] + 0.05) }, { 0.065, 0.05, 0.003 }, 5)
			end
			-- mandibula aberta
			head:tubo(BONE, { V(0.54 * s, -0.08, 0.16), V(0.5 * s, -0.5, 0), V(0.32 * s, -0.76, -0.6), V(0.14 * s, -0.96, -1.3), V(0.03 * s, -1, -1.56) }, { 0.08, 0.14, 0.1, 0.08, 0.05 }, { lados = 8, chato = 0.8 })
			for i = 0, 4 do
				local t = i / 4
				local at = V((0.13 + 0.16 * t) * s, -0.9 + 0.17 * t, -1.42 + 0.7 * t)
				local long = if i == 0 then 0.4 else 0.18 + 0.05 * (i % 2)
				head:prisma(BONE, { at, at + V(0.02 * s, long * 0.55, -0.02), at + V(0, long, 0.05) }, { 0.055, 0.045, 0.003 }, 5)
			end
			for i = 0, 2 do -- barba de pingentes
				local at = V((0.06 + 0.12 * i) * s, -0.98 + 0.08 * i, -1.3 + 0.3 * i)
				cristal(head, ICE, at, at + V(0.02 * s, -0.66 + 0.14 * i, 0.08), 0.075, i)
			end

			-- galhada
			local beam = Malhas.spline({ V(0.34 * s, 0.4, 0.16), V(0.72 * s, 0.92, 0.5), V(1.46 * s, 1.46, 0.66), V(2.02 * s, 2.2, 0.4), V(2.04 * s, 3.04, -0.12), V(1.6 * s, 3.74, -0.56) }, 6)
			local function along(t)
				local x = t * (#beam - 1)
				local i = math.min(#beam - 2, math.floor(x))
				return beam[i + 1]:Lerp(beam[i + 2], x - i)
			end
			local fat = {}
			for i = 1, #beam do
				local t = (i - 1) / (#beam - 1)
				fat[i] = 0.2 * (1 - t) ^ 0.7 + 0.012
			end
			head:tubo(BONE, beam, fat, { lados = 9, passo = 1, tom = function(t)
				return 0.72 + 0.28 * sin(t * 70) ^ 2
			end })
			for i, q in { { 0.1, 0.14, 0.5, -0.86, 0.12 }, { 0.3, 0.06, 0.94, -0.34, 0.12 }, { 0.42, 0.62, 0.52, -0.3, 0.12 }, { 0.56, -0.44, 0.9, 0.06, 0.12 }, { 0.7, 0.52, 0.72, 0.12, 0.1 }, { 0.84, -0.46, 0.5, 0.1, 0.08 }, { 0.86, 0.3, 0.56, -0.2, 0.07 } } do
				local from = along(q[1])
				local tip = from + V(q[2] * s, q[3], q[4])
				local mid = from:Lerp(tip, 0.5) + V(0.1 * s, -0.1, -0.06)
				head:tubo(BONE, { from, mid, tip }, { q[5], q[5] * 0.72, 0.006 }, { lados = 7 })
				if i % 2 == 0 then
					head:prisma(LIGHT, { mid:Lerp(tip, 0.5), tip, tip + (tip - mid) * 0.3 }, { 0.01, 0.05, 0.003 }, 4)
				end
			end
			for i = 0, 3 do -- gelo que cresce na raiz dos chifres
				local at = V((0.3 + 0.08 * i) * s, 0.42, 0.22 - 0.16 * i)
				cristal(head, if i % 2 == 0 then ICE else DEEP, at, at + V((0.1 + 0.08 * i) * s, 0.5 - 0.07 * i, -0.04 + 0.1 * i), 0.1, i)
			end
			-- o que restou das oferendas da vila: fitas vermelhas e ossinhos pendurados
			for i, t in { 0.36, 0.52, 0.68 } do
				local at = along(t) - V(0, 0.08, 0)
				local hang = { RIBBON, Fabric, "Pano", 0, head.giro * C(at), i + 3 * s }
				local long = 1.5 - 0.3 * i
				head:pano(hang, 2, 8, function(u, v)
					return at + V((u - 0.5) * 0.15 + 0.05 * sin(v * 7 + i), -long * v, 0.06 * sin(v * 6 + i * 2)), 0.7 + 0.3 * cos(v * 7 + i) ^ 2
				end, 0.02)
				head:tubo({ BONE[1], nil, "Pano", 0, hang[5], i + 3 * s }, { at + V(0.14 * s, 0, 0), at + V(0.16 * s, -0.5, 0.02), at + V(0.14 * s, -0.78, 0) }, { 0.012, 0.016, 0.06 }, { lados = 5 })
			end
		end
		head.giro = CFrame.identity
		for i = -6, 6 do -- juba que sobe na nuca
			tufo(head, if i % 2 == 0 then FUR else FUR2, V(0.09 * i, 0.46 - 0.02 * abs(i), 0.16), V(0.5 * i / 6, 0.7, 1), 1.3 - 0.05 * abs(i), 0.1, 0.3)
			tufo(head, if i % 3 == 0 then FUR3 else FUR2, V(0.1 * i, 0.12, 0.26), V(0.8 * i / 6, 0.3, 1), 1.2, 0.11, 0.42)
		end

		-------- tronco: peito fundo, cintura de fome, costelas por fora e a luz entre elas
		casco(torso, SINEW, { { -1.04, 0.56, 0.4 }, { -0.6, 0.54, 0.38 }, { -0.16, 0.68, 0.5, 0, -0.02 }, { 0.4, 0.96, 0.66, 0, -0.03 }, { 0.86, 1.04, 0.68 }, { 1.16, 0.56, 0.48 } }, { quina = 2.5, lados = 24 })
		pluma(torso, BONE, nil, V(0, 0.9, -0.64), V(0, -0.34, -0.62), V(0, 0, -1), 0.13, { alto = 0.12, barriga = 0.4, dobra = V(0, 0, -0.12) })
		for s = -1, 1, 2 do
			for i = 0, 4 do
				local y, k = 0.76 - 0.25 * i, 1 - 0.07 * i * i * 0.5
				torso:tubo(BONE, { V(0.06 * s, y - 0.06, -0.72 + 0.02 * i), V(0.5 * s * k, y + 0.06, -0.74 + 0.03 * i), V(0.98 * s * k, y - 0.02, -0.34), V(0.98 * s * k, y - 0.04, 0.2) }, { 0.07, 0.085, 0.075, 0.02 }, { lados = 7 })
				if i < 4 then
					torso:tubo(LIGHT, { V(0.12 * s, y - 0.17, -0.66 + 0.03 * i), V(0.46 * s * k, y - 0.07, -0.67 + 0.04 * i), V(0.84 * s * k, y - 0.13, -0.38) }, { 0.01, 0.045, 0.006 }, { lados = 5 })
				end
			end
			torso:tubo(SKIN, { V(0.14 * s, 1.06, -0.54), V(0.6 * s, 1.04, -0.56), V(1.04 * s, 1.02, -0.2) }, { 0.06, 0.13, 0.1 }, { lados = 8 }) -- clavicula
			for i = 0, 2 do -- barriga seca
				torso:bola(SKIN, V(0.19 * s, -0.5 - 0.2 * i, -0.39), V(0.34, 0.2, 0.14), nil, 0.8)
			end
		end
		-- juba: voltas de tufos; as de baixo so nas costas e nos lados
		for row = 0, 5 do
			local many = 30 - 2 * row
			local open = ({ 0.02, 0.02, 0.24, 0.36, 0.4, 0.43 })[row + 1] -- quanto fica aberto na frente
			for i = 0, many - 1 do
				local a = TAU * (open + (1 - 2 * open) * (i + 0.5 * (row % 2)) / (many - 1)) -- 0 = frente
				local dir = V(sin(a), 0, -cos(a))
				local wide = 0.66 + 0.13 * math.min(row, 3)
				local back = max(0, -cos(a))
				local at = V(dir.X * wide * 1.12, 1.24 - 0.26 * row + 0.16 * back, dir.Z * wide * 0.8 + 0.04)
				local pick = (i * 2 + row) % 5
				tufo(torso, if pick < 2 then FUR elseif pick < 4 then FUR2 else FUR3, at, dir + V(0, 0.3 - 0.05 * row, 0), 1.16 + 0.34 * back + 0.16 * sin(i * 2.7 + row), 0.125, 0.42 + 0.07 * row)
			end
		end
		for i = 0, 10 do -- fios acesos no meio da juba
			local a = TAU * (0.14 + 0.72 * i / 10)
			local dir = V(sin(a), 0, -cos(a))
			local from = V(dir.X * 0.9, 1.02 - 0.3 * (i % 3), dir.Z * 0.64)
			torso:tubo(LIGHT, { from, from + dir * 0.5 + V(0, 0.16, 0), from + dir * 0.96 + V(0.05 * sin(i * 2), -0.16, 0), from + dir * 1.2 + V(0, -0.62, 0) }, { 0.01, 0.032, 0.026, 0.002 }, { lados = 5, passo = 3 })
		end
		-- cauda de vertebras, peluda na raiz e com gelo na ponta
		local tailAt = C(0, -0.82, 0.36)
		local function tailed(ink)
			return { ink[1], ink[2], "Cauda", 0, tailAt }
		end
		local TAIL, VERTEBRA, TFUR, TFUR2, TICE, TGLOW = tailed(SINEW), tailed(BONE), tailed(FUR2), tailed(FUR3), tailed(ICE), tailed(LIGHT)
		local tail = Malhas.spline({ V(0, -0.82, 0.3), V(0.04, -1.22, 0.96), V(0.1, -1.62, 1.8), V(0.14, -1.66, 2.7), V(0.06, -1.3, 3.56), V(-0.08, -0.66, 4.2) }, 5)
		local fat = {}
		for i = 1, #tail do
			fat[i] = 0.24 * (1 - (i - 1) / (#tail - 1)) ^ 0.8 + 0.03
		end
		torso:tubo(TAIL, tail, fat, { lados = 9, passo = 1 })
		for i = 3, #tail - 1, 2 do
			local t = i / #tail
			local at, way = tail[i], (tail[i + 1] - tail[i - 1]).Unit
			local up = (V(0, 1, 0) - way * way.Y).Unit
			torso:prisma(VERTEBRA, { at + up * fat[i] * 0.7, at + up * (fat[i] + 0.1) + way * 0.05, at + up * (fat[i] + 0.34 * (1 - 0.5 * t)) + way * 0.2 }, { 0.1, 0.08, 0.003 }, 5)
			if t < 0.7 then
				for k = -2, 2 do
					local dir = (V(1, 0, 0) * sin(k * 0.95) - up * cos(k * 0.95)).Unit
					tufo(torso, if (i + k) % 3 == 0 then TFUR else TFUR2, at + dir * fat[i] * 0.7, dir + way * 1.3, 0.72 * (1 - 0.4 * t), 0.1, 0.3)
				end
			else
				for k = -1, 1, 2 do
					cristal(torso, TICE, at, at + V(0.34 * k, 0.16, 0) + way * 0.46, 0.13, i + k)
				end
			end
		end
		local tip, last = tail[#tail], (tail[#tail] - tail[#tail - 2]).Unit
		cristal(torso, TICE, tip - last * 0.2, tip + last * 1.2, 0.3, 0.4)
		cristal(torso, TICE, tip - last * 0.1, tip + last * 0.6 + V(0.34, 0.1, 0), 0.18, 1.1)
		cristal(torso, TICE, tip - last * 0.1, tip + last * 0.56 + V(-0.32, 0.16, 0), 0.17, 2)
		torso:prisma(TGLOW, { tip, tip + last * 0.6, tip + last * 1.1 }, { 0.01, 0.06, 0.003 }, 4)
		-- a neve que o cobriu enquanto dormia: cai quando ele se ergue (InimigosVisual)
		local function drift(n)
			return { rgb(238, 244, 252), Enum.Material.SmoothPlastic, "Neve", 0, nil, n }
		end
		for i, q in { { 0, 0.35, 1, 2.3, 2.1, 1.3 }, { -0.7, 1, 0.8, 1.5, 1.3, 1.1 }, { 0.75, 0.8, 0.86, 1.4, 1.5, 1.1 }, { 0.1, -0.5, 0.86, 1.7, 1.1, 1 } } do
			torso:bola(drift(i), V(q[1], q[2], q[3]), V(q[4], q[5], q[6]), function(dir)
				return 1 + 0.2 * noise(dir.X * 1.9 + i, dir.Y * 1.9, dir.Z * 1.9) + 0.06 * noise(dir.X * 6, dir.Y * 6 + i, dir.Z * 6)
			end, 1.4)
		end
		-- serra de gelo que rompe as costas
		for i, q in { { 0, 1, 0.7, 0, 1.9, 1, 0.34 }, { -0.42, 0.9, 0.66, -0.56, 1.5, 0.86, 0.27 }, { 0.42, 0.9, 0.66, 0.62, 1.34, 0.9, 0.27 }, { 0.06, 0.46, 0.8, 0.1, 1.26, 1.36, 0.3 }, { -0.28, 0.1, 0.72, -0.3, 0.8, 1.14, 0.2 }, { 0.3, -0.02, 0.7, 0.26, 0.66, 1.1, 0.2 }, { -0.8, 0.9, 0.3, -0.6, 1, 0.5, 0.2 }, { 0.8, 0.9, 0.3, 0.66, 0.9, 0.5, 0.2 } } do
			cristal(torso, if i % 3 == 0 then DEEP else ICE, V(q[1], q[2], q[3]), V(q[1] + q[4], q[2] + q[5], q[3] + q[6]), q[7], i * 0.37)
		end
		torso:prisma(LIGHT, { V(0.1, 1, 0.8), V(0.12, 2.3, 1.4) }, { 0.16, 0.004 }, 5)
		-- corda na cintura, uma caveira e os trapos do estandarte da vila
		for i = 0, 1 do
			casco(torso, ROPE, { { -0.94 + 0.13 * i, 0.57, 0.42 }, { -0.88 + 0.13 * i, 0.64, 0.49 }, { -0.82 + 0.13 * i, 0.57, 0.42 } }, { passo = 2, quina = 2.5 })
		end
		Malhas.cranio(torso, C(0.44, -0.98, -0.5) * CFrame.Angles(0.1, -0.5, 0.2), 0.36, BONE, { alma = LIGHT, detalhe = 0.7 })
		for side = -1, 1, 2 do
			for k = -1, 1 do
				local long = (if side < 0 then 1.7 else 2) - 0.34 * abs(k)
				local hinge = C(k * 0.34, -0.84, 0.44 * side)
				torso:pano({ if k == 0 then CLOTH else dark(CLOTH, 0.72), Fabric, "Pano", 0, hinge, 70 + k }, 7, 10, function(u, v)
					local rag = (0.6 * noise(u * 5.2 + k * 3, side * 2.2) + 0.2 * abs(sin(u * 9 + k))) * v ^ 3
					return V(k * 0.36 + (u - 0.5) * (0.6 + 0.16 * v), -0.84 - long * v + rag, (0.45 + 0.03 * (1 - abs(k)) + 0.34 * v ^ 1.3) * side + 0.06 * sin(u * 8 + k) * v), 0.62 + 0.38 * cos(u * 8 + k) ^ 2
				end, 0.04)
			end
		end
		local sign = { rgb(206, 224, 246), Fabric, "Pano", 0, C(0, -0.84, -0.44), 70 } -- o floco bordado
		for i = 0, 2 do
			local a = i / 3 * PI + PI / 6
			local dir = V(cos(a) * 0.17, sin(a) * 0.2, 0)
			local mid = V(0, -1.56, -0.64)
			torso:prisma(sign, { mid - dir + V(0, 0, -dir.Y * 0.2), mid + dir + V(0, 0, dir.Y * 0.2) }, 0.022, 4)
		end

		for s = -1, 1, 2 do
			-------- bracos compridos demais, com o gelo fechando o antebraco
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			arm.giro = C(0.1 * s, 0, 0)
			casco(arm, SKIN, { { -0.5, 0.25, 0.27 }, { -0.1, 0.34, 0.36 }, { 0.4, 0.44, 0.46 }, { 0.8, 0.4, 0.42 }, { 1.06, 0.16, 0.18 } }, { quina = 2.3 })
			casco(arm, SINEW, { { -1.62, 0.2, 0.22 }, { -1.3, 0.28, 0.32 }, { -0.9, 0.36, 0.4 }, { -0.5, 0.33, 0.36 }, { -0.3, 0.2, 0.22 } }, { quina = 2.3 })
			for i = 0, 2 do -- tendoes
				local a = -0.6 + 0.6 * i
				arm:tubo(SKIN, { V(sin(a) * 0.3 * s, -0.4, -cos(a) * 0.34), V(sin(a) * 0.36 * s, -0.9, -cos(a) * 0.4), V(sin(a) * 0.2 * s, -1.56, -cos(a) * 0.24) }, { 0.03, 0.08, 0.03 }, { lados = 6 })
			end
			for row = -1, 2 do -- a primeira volta cobre o alto do ombro
				for i = 0, if row < 0 then 6 else 12 do
					local a = (i + 0.5 * (row % 2)) / (if row < 0 then 7 else 13) * TAU
					local dir = V(cos(a), 0, sin(a))
					tufo(arm, if (i + row) % 3 == 0 then FUR2 elseif (i + row) % 3 == 1 then FUR else FUR3, V(dir.X * (0.28 + 0.1 * row), if row < 0 then 1.06 else 0.98 - 0.26 * row, dir.Z * (0.3 + 0.1 * row)), dir + V(0.3 * s, if row < 0 then 0.9 else 0.4, 0), 1, 0.12, 0.45 + 0.1 * row)
				end
			end
			for i = 0, 7 do -- pelo no cotovelo
				tufo(arm, if i % 2 == 0 then FUR2 else FUR3, V((-0.2 + 0.06 * i) * s, -0.3 - 0.1 * (i % 2), 0.26), V((-0.3 + 0.1 * i) * s, 0.2, 1), 0.8, 0.09, 0.3)
			end
			for i, q in { { 0.3, -0.5, -0.1, 0.5, 0.74, 0.1, 0.2 }, { 0.34, -0.8, 0.12, 0.56, 0.5, 0.24, 0.19 }, { 0.3, -1.1, -0.06, 0.48, 0.3, 0, 0.16 }, { 0.22, -0.7, -0.34, 0.24, 0.46, -0.3, 0.14 }, { 0.3, -1.34, 0.1, 0.34, 0.2, 0.1, 0.12 } } do
				cristal(arm, if i % 2 == 0 then DEEP else ICE, V(q[1] * s, q[2], q[3]), V((q[1] + q[4]) * s, q[2] + q[5], q[3] + q[6]), q[7], i * s)
			end
			arm:tubo(LIGHT, { V(0.16 * s, -0.4, -0.38), V(0.3 * s, -0.7, -0.34), V(0.18 * s, -1, -0.38), V(0.24 * s, -1.36, -0.28) }, { 0.004, 0.04, 0.035, 0.004 }, { lados = 5, passo = 2 })
			-- mao e garras de gelo
			arm:bola(SKIN, V(0, -1.66, -0.02), V(0.5, 0.42, 0.62), nil, 1)
			for i = 1, 4 do
				local f = (i - 2.5) / 1.5
				local from = V(0.06 * s, -1.74, 0.24 * f)
				local knuckle = V(0.16 * s, -2.02 - 0.05 * (1 - abs(f)), 0.36 * f)
				local last = V(0.08 * s, -2.3 - 0.06 * (1 - abs(f)), 0.42 * f)
				arm:tubo(SINEW, { from, knuckle, last }, { 0.12, 0.1, 0.075 }, { lados = 7 })
				pluma(arm, CLAW, nil, last + V(0, 0.08, 0), V(-0.24 * s, -2.98 - 0.08 * (1 - abs(f)), 0.46 * f), V(s, 0.1, 0), 0.085, { raiz = 0.9, alto = 0.07, dobra = V(0.17 * s, -0.04, 0) })
			end
			arm:tubo(SINEW, { V(-0.06 * s, -1.6, -0.24), V(-0.24 * s, -1.84, -0.42), V(-0.26 * s, -2.02, -0.48) }, { 0.11, 0.09, 0.07 }, { lados = 7 })
			pluma(arm, CLAW, nil, V(-0.26 * s, -1.96, -0.47), V(-0.42 * s, -2.44, -0.4), V(-s, 0.1, -0.4), 0.08, { raiz = 0.9, alto = 0.06, dobra = V(-0.06 * s, 0, -0.1) })
			-- lamina que so cresce na segunda fase
			local GROWN, VEIN = { rgb(160, 220, 255), nil, "Fase2", 1 }, { LIGHT[1], Neon, "Fase2", 1 } -- InimigosVisual as mostra
			for k = -1, 1, 2 do
				pluma(arm, GROWN, nil, V(0.36 * s, -0.34, 0.24), V(0.5 * s, -3.5, -0.9), V(k, 0, 0), 0.4, { raiz = 0.5, barriga = 0.3, alto = 0.09, dobra = V(0.3 * s, 0.1, 0.95) })
			end
			arm:prisma(VEIN, { V(0.5 * s, -0.6, 0.44), V(0.62 * s, -1.5, 0.52), V(0.6 * s, -2.4, 0.1), V(0.53 * s, -3.1, -0.5) }, { 0.02, 0.13, 0.11, 0.004 }, 4)
			for i = 0, 2 do
				cristal(arm, GROWN, V(0.4 * s, -0.5 - 0.5 * i, 0.34 + 0.08 * i), V(0.66 * s, 0.2 - 0.42 * i, 1.06 + 0.1 * i), 0.16, i)
			end

			-------- pernas de bicho: coxa peluda, canela para tras e garras no chao
			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			casco(leg, SKIN, { { -0.14, 0.24, 0.28, 0, -0.16 }, { 0.2, 0.38, 0.44, 0.02 * s, -0.1 }, { 0.62, 0.48, 0.52, 0.04 * s, 0 }, { 1, 0.38, 0.42 } }, { quina = 2.3 })
			leg:tubo(SINEW, { V(0, 0.04, -0.2), V(0.02 * s, -0.28, 0.16), V(0.02 * s, -0.56, 0.34), V(0, -0.84, 0.04) }, { 0.26, 0.22, 0.17, 0.17 }, { lados = 9 })
			leg:bola(BONE, V(0, 0.02, -0.34), V(0.4, 0.42, 0.28), nil, 0.9)
			for row = 0, 2 do
				for i = 0, 10 do
					local a = (i + 0.5 * (row % 2)) / 11 * TAU
					local dir = V(cos(a), 0, sin(a))
					tufo(leg, if (i + row) % 3 == 0 then FUR elseif (i + row) % 3 == 1 then FUR2 else FUR3, V(dir.X * 0.4, 0.84 - 0.24 * row, dir.Z * 0.42 - 0.03 * row), dir + V(0, 0.1, 0), 0.74, 0.115, 0.66)
				end
			end
			cristal(leg, ICE, V(0.02 * s, -0.5, 0.4), V(0.08 * s, 0.1, 0.86), 0.13, 1)
			cristal(leg, DEEP, V(0.16 * s, -0.3, 0.06), V(0.5 * s, 0.14, 0.16), 0.12, 2)
			leg:bola(SINEW, V(0, -0.84, -0.16), V(0.6, 0.32, 0.9), nil, 1)
			for i = -1, 1 do
				leg:tubo(SINEW, { V(0.13 * i, -0.84, -0.36), V(0.25 * i, -0.84, -0.78) }, { 0.15, 0.12 }, { lados = 7, passo = 2 })
				leg:prisma(CLAW, { V(0.24 * i, -0.82, -0.72), V(0.3 * i, -0.84, -1.02), V(0.32 * i, -0.99, -1.32) }, { 0.11, 0.08, 0.003 }, 5)
			end
		end
		return c
	end
end
