-- Os inimigos da Vila da Nevasca: a Dama da Nevasca, um espectro de mascara branca; o Guarda Congelado, um cavaleiro que o gelo
-- tomou; e o Golem de Gelo, blocos quebrados em volta de um cristal aceso. Entram em ModelosInimigos (M); H traz as ferramentas
-- de la e de ModelosMobs. Destino: ServerStorage
-- Medidas no espaco de cada membro: -Z e a frente. "Pano" fica em dobradicas: InimigosVisual o move.

local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())
local Neon, Fabric = Enum.Material.Neon, Enum.Material.Fabric
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos, noise = math.sin, math.cos, math.noise

local LIGHT = { rgb(52, 150, 255), Neon, "Nucleo" }
local SNOW, ICE, SKY, BLUE, NIGHT = rgb(246, 251, 255), rgb(200, 230, 250), rgb(122, 198, 246), rgb(54, 122, 206), rgb(22, 48, 104)

local function dark(color, tone)
	return Color3.new(color.R * tone, color.G * tone, color.B * tone)
end
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- cristal: base estreita, barriga e a ponta cortada fora do eixo
local function cristal(d, ink, from, to, wide, sides, turn)
	local way = to - from
	local side = way:Cross(V(0.3, 0.2, 0.9)).Unit * wide * 0.5
	d:prisma(ink, { from, from + way * 0.3, from + way * 0.76, to + side }, { wide * 0.7, wide, wide * 0.7, 0.003 }, sides or 5, turn or 0)
end
-- bloco de gelo lascado: caixa de quinas cortadas, cada canto de um jeito
local function bloco(d, ink, at, size, seed, cut)
	if typeof(at) == "Vector3" then
		at = CFrame.new(at)
	end
	local r = Random.new(seed)
	local half, edge = size / 2, (cut or 0.2) * math.min(size.X, size.Y, size.Z)
	local P = {}
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				local k = V(half.X * r:NextNumber(0.86, 1.1), half.Y * r:NextNumber(0.86, 1.1), half.Z * r:NextNumber(0.86, 1.1))
				local e = edge * r:NextNumber(0.5, 1.5)
				P[x * 9 + y * 3 + z] = {
					at * V(x * k.X, y * (k.Y - e), z * (k.Z - e)),
					at * V(x * (k.X - e), y * k.Y, z * (k.Z - e)),
					at * V(x * (k.X - e), y * (k.Y - e), z * k.Z),
				}
			end
		end
	end
	local function p(x, y, z, k)
		return P[x * 9 + y * 3 + z][k]
	end
	local function out(x, y, z)
		return at:VectorToWorldSpace(V(x, y, z))
	end
	for s = -1, 1, 2 do
		d:faceta(ink, p(s, -1, -1, 1), p(s, 1, -1, 1), p(s, 1, 1, 1), p(s, -1, 1, 1), out(s, 0, 0))
		d:faceta(ink, p(-1, s, -1, 2), p(1, s, -1, 2), p(1, s, 1, 2), p(-1, s, 1, 2), out(0, s, 0))
		d:faceta(ink, p(-1, -1, s, 3), p(1, -1, s, 3), p(1, 1, s, 3), p(-1, 1, s, 3), out(0, 0, s))
		for t = -1, 1, 2 do
			d:faceta(ink, p(-1, s, t, 2), p(1, s, t, 2), p(1, s, t, 3), p(-1, s, t, 3), out(0, s, t))
			d:faceta(ink, p(s, -1, t, 1), p(s, 1, t, 1), p(s, 1, t, 3), p(s, -1, t, 3), out(s, 0, t))
			d:faceta(ink, p(s, t, -1, 1), p(s, t, 1, 1), p(s, t, 1, 2), p(s, t, -1, 2), out(s, t, 0))
			for u = -1, 1, 2 do
				local a, b, c = p(s, t, u, 1), p(s, t, u, 2), p(s, t, u, 3)
				d:faceta(ink, a, b, c, (a + c) / 2, out(s, t, u))
			end
		end
	end
end

return function(M, H)
	local casco, filete, corpo, saia = H.casco, H.filete, H.corpo, H.saia

	---------------------------------------------------------------- Dama da Nevasca

	M.LISTA.Dama = { corpo = rgb(214, 230, 244), escala = 1.12, forro = {} }
	function M.Dama()
		local c = corpo()
		local head, torso = c.Head, c.Torso
		local PALE, SILK, SASH = { rgb(226, 236, 246) }, { rgb(206, 226, 246), Fabric }, { rgb(46, 92, 168), Fabric }
		local VEIL, HAIR, CROWN = { rgb(150, 208, 250), Fabric, "Veu", 0.38 }, { rgb(232, 240, 250), Fabric }, { rgb(150, 214, 255) }
		-- a seda vai do branco ao azul-noite na barra
		local function silk(at, tone, ink)
			return dark(ink:Lerp(BLUE, smooth((-at.Y - 0.9) / 1.5) * 0.8):Lerp(NIGHT, smooth((-at.Y - 2.1) / 1.2) * 0.7), 0.5 + 0.5 * tone)
		end
		torso.cor = silk
		head.cor = function(at, tone, ink)
			return dark(ink:Lerp(SKY, smooth((-at.Y - 0.9) / 1.8) * 0.75), 0.58 + 0.42 * tone)
		end
		-- mascara lisa, de queixo fino, trincada
		head:bola(PALE, V(0, -0.04, -0.04), V(0.98, 1.2, 0.98), function(dir)
			return 1 - 0.17 * smooth(-dir.Y) * (1 - math.abs(dir.Z) * 0.3)
		end, 1.5)
		for s = -1, 1, 2 do
			head:tubo({ NIGHT }, { V(0.07 * s, 0, -0.5), V(0.21 * s, 0.03, -0.49), V(0.37 * s, 0.14, -0.39) }, { 0.02, 0.085, 0.01 }, { lados = 8, chato = 0.7 })
			head:tubo(LIGHT, { V(0.1 * s, 0.01, -0.54), V(0.21 * s, 0.035, -0.535), V(0.33 * s, 0.12, -0.45) }, { 0.008, 0.045, 0.006 }, { lados = 6 })
			head:tubo({ BLUE }, { V(0.21 * s, -0.08, -0.52), V(0.2 * s, -0.24, -0.5), V(0.17 * s, -0.4, -0.43) }, { 0.03, 0.02, 0.003 }, { lados = 5 }) -- risco de lagrima
		end
		head:tubo({ BLUE }, { V(0.02, 0.5, -0.42), V(0.1, 0.34, -0.5), V(0.02, 0.2, -0.53), V(0.08, 0.1, -0.54) }, { 0.022, 0.014, 0.016, 0.002 }, { lados = 4 })
		head:bola({ rgb(74, 120, 190) }, V(0, -0.35, -0.44), V(0.2, 0.07, 0.08), nil, 0.7)
		-- cabelo: touca, franja partida e as mechas que flutuam atras
		head:bola(HAIR, V(0, 0.1, 0.1), V(1.16, 1.14, 1.12), function(dir)
			return 1 + 0.025 * sin(math.atan2(dir.X, dir.Z) * 14)
		end, 1.5, function(dir)
			return 0.74 + 0.26 * sin(math.atan2(dir.X, dir.Z) * 14) ^ 2
		end)
		for s = -1, 1, 2 do
			for i = 0, 2 do
				head:tubo(HAIR, { V(0.04 * s, 0.66 - i * 0.03, -0.32 + i * 0.1), V((0.36 + i * 0.06) * s, 0.44, -0.44 + i * 0.12), V((0.55 + i * 0.03) * s, 0, -0.3 + i * 0.14), V((0.52 + i * 0.05) * s, -0.66 - i * 0.16, -0.3 + i * 0.16), V((0.44 + i * 0.1) * s, -1.3 - i * 0.3, -0.34 + i * 0.2) }, { 0.07, 0.11, 0.11, 0.08, 0.004 }, { lados = 7 })
			end
		end
		local nape = CFrame.new(0, 0.3, 0.5)
		local lock = { HAIR[1], Fabric, "Pano", 0, nape }
		for i = -4, 4 do
			local f = i / 4
			local wave = 0.14 * sin(i * 2.1)
			local long = 2.5 - 0.5 * math.abs(f) + 0.25 * sin(i * 3.7)
			head:tubo(lock, { V(0.34 * f, 0.38, 0.46), V(0.52 * f + wave, -0.3, 0.74 - 0.14 * math.abs(f)), V(0.62 * f - wave, -1.05, 0.72), V(0.8 * f + wave, -1.75, 0.94), V(0.92 * f - wave, -long, 1.24) }, { 0.17, 0.2, 0.17, 0.11, 0.004 }, { lados = 8, chato = 0.8, tom = function(t)
				return 0.84 + 0.16 * sin(t * 9 + i)
			end })
		end
		-- tiara de gelo e, atras dela, o sol de cristais
		for i = -3, 3 do
			local a = i * 0.3
			local at = V(sin(a) * 0.56, 0.5 + 0.12 * cos(a * 2), -cos(a) * 0.5 + 0.02)
			cristal(head, CROWN, at, at + V(sin(a) * 0.28, 0.74 - 0.15 * math.abs(i), -0.06), 0.085 - 0.008 * math.abs(i), 5, i)
		end
		head:tubo(CROWN, { V(-0.56, 0.46, -0.1), V(-0.34, 0.52, -0.4), V(0, 0.52, -0.52), V(0.34, 0.52, -0.4), V(0.56, 0.46, -0.1) }, { 0.03, 0.05, 0.06, 0.05, 0.03 }, { lados = 7 })
		head:prisma(LIGHT, { V(0, 0.66, -0.55), V(0, 0.54, -0.6), V(0, 0.38, -0.55) }, { 0.004, 0.075, 0.004 }, 4)
		for i = -6, 6 do
			local a = i / 6 * 1.9
			local dir = V(sin(a), cos(a), 0)
			local at = V(0, 0.16, 0.86) + dir * 1.06
			local long = if i % 2 == 0 then 1.12 - 0.05 * math.abs(i) else 0.6
			cristal(head, if i % 2 == 0 then CROWN else { rgb(96, 170, 236) }, at, at + dir * long + V(0, 0, 0.16), if i % 2 == 0 then 0.13 else 0.09, 5, i * 0.3)
		end
		local ring = {}
		for i = 0, 14 do
			local a = (i / 14 * 2 - 1) * 2.05
			ring[i + 1] = V(sin(a) * 1.04, 0.16 + cos(a) * 1.04, 0.86)
		end
		head:tubo(LIGHT, ring, 0.028, { lados = 5, passo = 2 })

		-- corpo: gola cruzada, faixa larga com no atras
		casco(torso, SILK, { { -0.5, 0.56, 0.4 }, { -0.1, 0.62, 0.44 }, { 0.4, 0.8, 0.54 }, { 0.8, 0.86, 0.5 }, { 1.08, 0.42, 0.34 } }, { quina = 2.4, tom = function(t)
			return 0.72 + 0.28 * t
		end })
		torso:bola(PALE, V(0, 1.06, -0.04), V(0.5, 0.62, 0.46), nil, 1)
		for s = -1, 1, 2 do
			torso:tubo(SASH, { V(0.34 * s, 1.16, 0.2), V(0.36 * s, 1, -0.3), V(0.04 * s, 0.5, -0.6), V(-0.34 * s, 0.1, -0.5) }, { 0.06, 0.1, 0.1, 0.07 }, { lados = 8, chato = 0.6 })
		end
		casco(torso, SASH, { { -0.56, 0.64, 0.5 }, { -0.4, 0.69, 0.53 }, { 0, 0.69, 0.53 }, { 0.14, 0.64, 0.5 } }, { passo = 2, quina = 2.5 })
		filete(torso, CROWN, -0.2, 0.68, 0.53, 0.045)
		torso:prisma(LIGHT, { V(0, -0.02, -0.56), V(0, -0.2, -0.64), V(0, -0.4, -0.56) }, { 0.004, 0.1, 0.004 }, 4)
		for s = -1, 1, 2 do
			torso:bola(SASH, CFrame.new(0.42 * s, -0.12, 0.64) * CFrame.Angles(0, 0, 0.35 * s), V(0.8, 0.44, 0.24), nil, 1)
			torso:pano({ SASH[1], Fabric, "Pano", 0, CFrame.new(0.2 * s, -0.3, 0.62) }, 5, 9, function(u, v)
				return V((0.06 + 0.36 * u + 0.3 * v) * s, -0.3 - (1.9 + 0.25 * u) * v, 0.66 + 0.5 * v + 0.05 * sin(u * 7 + v * 6) * v), 0.75 + 0.25 * cos(u * 7)
			end, 0.04)
		end
		-- saia em camadas: a de dentro fechada, as de fora viram veu
		saia(torso, SILK, { { -0.44, 0.62, 0.48 }, { -1.2, 0.86, 0.72 }, { -2.2, 1.12, 1.02, 0.14 }, { -3, 1.36, 1.3, 0.34 } }, { pregas = 0.11, quantas = 13, rasgo = 0.7, semente = 3 })
		saia(torso, { rgb(176, 212, 246), Fabric }, { { -0.44, 0.66, 0.52 }, { -1, 0.98, 0.84, 0.03 }, { -1.9, 1.34, 1.24, 0.2 } }, { pregas = 0.12, quantas = 9, rasgo = 0.9, semente = 8, de = -0.4, ate = 0.4, lados = 38 })
		saia(torso, VEIL, { { -1.3, 1.02, 0.9, 0.06 }, { -2.3, 1.5, 1.4, 0.3 }, { -3.4, 1.9, 1.9, 0.75 } }, { pregas = 0.15, quantas = 8, rasgo = 1.1, semente = 12, de = -0.38, ate = 0.38, lados = 36 })
		for i = 1, 9 do -- gelo que cresceu na barra
			local a = i / 9 * TAU + 0.4
			local at = V(cos(a) * 1.2, -2.5 - 0.2 * sin(i * 2.3), 0.2 + sin(a) * 1.08)
			cristal(torso, CROWN, at, at + V(cos(a) * 0.16, -0.5 - 0.2 * sin(i * 4.1), sin(a) * 0.16), 0.075, 4, i)
		end

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			arm.cor = function(at, tone, ink)
				return dark(ink:Lerp(BLUE, smooth((-at.Y - 0.5) / 1.5) * 0.75), 0.54 + 0.46 * tone)
			end
			arm.giro = CFrame.new(-0.42 * s, 0, 0) -- ombros estreitos
			arm:bola(SILK, V(0, 0.74, 0), V(0.8, 0.5, 0.78), nil, 1)
			casco(arm, PALE, { { -0.95, 0.15, 0.17 }, { -0.5, 0.2, 0.22 }, { 0.3, 0.27, 0.28 }, { 0.8, 0.2, 0.2 } }, { quina = 2 })
			-- manga comprida: justa no ombro, e a boca cai muito abaixo da mao
			local function sleeve(ink, reach, wide, rag, seed)
				arm:pano(ink, 26, 9, function(u, v)
					local a = PI / 2 + TAU * u
					local back = math.max(0, sin(a))
					local r = 0.36 + wide * v ^ 1.7
					local wave = sin(a * 6 + seed)
					local tear = rag * noise(a * 2, seed) * v ^ 4
					return V(cos(a) * r * (0.72 + 0.05 * wave * v), 0.84 - reach * v - 1.25 * back * v ^ 2.2 + tear, sin(a) * r + 0.3 * back * v ^ 2), 0.72 + 0.28 * wave * v
				end, 0.04)
			end
			sleeve(SILK, 1.36, 0.42, 0.3, s)
			sleeve(VEIL, 1.6, 0.6, 0.9, s + 4)
			arm:tubo(SASH, { V(-0.34, 0.6, 0), V(0, 0.62, -0.38), V(0.34, 0.6, 0), V(0, 0.62, 0.38), V(-0.34, 0.6, 0) }, 0.045, { lados = 6 })
			H.garra(arm, PALE, CROWN, V(0, -0.98, 0), s, 0.84, 4)
			for i = 0, 2 do -- cristais no ombro
				local at = V((0.1 + i * 0.1) * s, 0.76 - i * 0.05, -0.14 + i * 0.16)
				cristal(arm, CROWN, at, at + V((0.3 + i * 0.14) * s, 0.62 - i * 0.16, 0.05 + i * 0.12), 0.1, 5, i)
			end
		end
		return c
	end

	---------------------------------------------------------------- Guarda Congelado

	M.LISTA.Congelado = { corpo = rgb(34, 46, 74), escala = 1.1 }
	function M.Congelado()
		local c = corpo()
		local STEEL, DEEP, EDGE = { rgb(70, 92, 132) }, { rgb(38, 54, 88) }, { rgb(164, 200, 232) }
		local CLEAR, CLOTH = { rgb(150, 214, 252) }, { rgb(64, 96, 150), Fabric }
		-- geada que desce do alto de cada placa
		for _, d in c do
			d.cor = function(at, tone, ink)
				local frost = smooth((noise(at.X * 3.4, at.Y * 3.4, at.Z * 3.4) * 1.2 + 0.24 * at.Y) * 1.5)
				return dark(ink:Lerp(ICE, 0.5 * frost), 0.46 + 0.54 * tone)
			end
		end
		H.placas(c, { aco = STEEL, escuro = DEEP, fio = EDGE, grossura = 1.03 })
		local head, torso = c.Head, c.Torso
		H.elmo(head, STEEL, DEEP, EDGE, 1, LIGHT)
		-- coroa de gelo que rompeu o elmo, e a barba de pingentes
		for i = 0, 8 do
			local a = i / 9 * TAU + PI
			local dir = V(sin(a), 0, cos(a))
			local at = V(dir.X * 0.5, 0.42, dir.Z * 0.56)
			cristal(head, CLEAR, at, at + dir * (0.3 + 0.1 * sin(i * 2.7)) + V(0, if i == 0 then 1.2 else 0.72 + 0.22 * sin(i * 3.1), 0), if i == 0 then 0.17 else 0.13, 5, i)
		end
		for i = -2, 2 do
			local at = V(0.14 * i, -0.46, -0.66 + 0.05 * math.abs(i))
			cristal(head, CLEAR, at, at + V(0.02 * i, -0.56 + 0.1 * math.abs(i), -0.04), 0.075, 5, i)
		end
		-- o gelo tomou um ombro, meio peito e uma perna
		local left, right = c["Left Arm"], c["Right Arm"]
		bloco(left, CLEAR, CFrame.new(-0.2, 0.62, 0) * CFrame.Angles(0.2, 0.3, 0.3), V(1.5, 1, 1.4), 4, 0.26)
		bloco(left, CLEAR, CFrame.new(-0.34, 0, 0.1) * CFrame.Angles(0, 0.5, -0.1), V(0.9, 0.8, 1), 9, 0.26)
		for i, q in { { -0.3, 1, 0, -0.5, 1.5, 0, 0.27 }, { -0.1, 1, 0.34, 0, 1.05, 0.5, 0.2 }, { -0.66, 0.8, 0.14, -0.95, 0.9, 0.2, 0.22 }, { -0.5, 0.86, -0.4, -0.5, 0.9, -0.5, 0.18 }, { 0.1, 1, -0.3, 0.16, 0.7, -0.3, 0.16 } } do
			local at = V(q[1], q[2], q[3])
			cristal(left, CLEAR, at, at + V(q[4], q[5], q[6]), q[7], 5, i * 0.4)
		end
		left:prisma(LIGHT, { V(-0.34, 0.9, 0), V(-0.62, 1.6, 0) }, { 0.13, 0.004 }, 4)
		for i, q in { { -0.62, 0.62, -0.62, 0.6 }, { -0.34, 0.2, -0.72, 0.46 }, { -0.74, 0.1, -0.5, 0.42 } } do
			bloco(torso, CLEAR, CFrame.new(q[1], q[2], q[3]) * CFrame.Angles(i, i * 0.7, 0), V(1, 0.9, 0.7) * q[4], i + 20, 0.28)
		end
		torso:tubo(LIGHT, { V(-0.1, 0.3, -0.8), V(0.14, 0.44, -0.8), V(0.3, 0.26, -0.76), V(0.5, 0.4, -0.7) }, { 0.045, 0.04, 0.03, 0.003 }, { lados = 5, passo = 2 })
		torso:tubo(LIGHT, { V(-0.12, 0.3, -0.8), V(0.02, 0.04, -0.76), V(-0.06, -0.24, -0.66) }, { 0.045, 0.03, 0.003 }, { lados = 5, passo = 2 })
		local leg = c["Right Leg"]
		bloco(leg, CLEAR, CFrame.new(0.06, -0.62, 0) * CFrame.Angles(0, 0.3, 0), V(1.24, 0.86, 1.4), 31, 0.24)
		for i, q in { { 0.5, -0.4, -0.2, 0.34, 0.66, -0.16 }, { 0.4, -0.4, 0.4, 0.3, 0.5, 0.3 }, { -0.1, -0.4, -0.6, -0.1, 0.44, -0.24 } } do
			cristal(leg, CLEAR, V(q[1], q[2], q[3]), V(q[1] + q[4], q[2] + q[5], q[3] + q[6]), 0.15, 5, i)
		end
		-- cota de pano dura de gelo, com pingentes na barra, e a capa rasgada
		for side = -1, 1, 2 do
			local hinge = CFrame.new(0, if side < 0 then -0.5 else 0.96, 0.66 * side)
			local top, base, wide = if side < 0 then -0.5 else 0.98, if side < 0 then -1.9 else -2.3, if side < 0 then 0.46 else 1
			torso:pano({ CLOTH[1], Fabric, "Pano", 0, hinge }, 12, 9, function(u, v)
				local rag = 0.34 * noise(u * 7, side * 3) * v ^ 2
				return V((u * 2 - 1) * wide * (1 + 0.12 * v), top + (base - top) * v + rag, (0.66 + (if side < 0 then 0.16 else 0.5) * v) * side + 0.06 * sin(u * 16) * v), 0.72 + 0.28 * cos(u * 16)
			end, 0.05)
			for i = 0, 4 do
				local u = (i + 0.5) / 5
				local at = V((u * 2 - 1) * wide * 1.1, base + 0.12 + 0.34 * noise(u * 7, side * 3), (0.66 + (if side < 0 then 0.16 else 0.5)) * side)
				cristal(torso, { CLEAR[1], nil, "Pano", 0, hinge }, at, at - V(0, 0.42 + 0.14 * sin(i * 3), 0), 0.06, 4, i)
			end
		end
		-- o gelo fechou a mao na espada: lamina de cristal quebrada em degraus
		bloco(right, CLEAR, CFrame.new(0, -0.92, -0.02) * CFrame.Angles(0.2, 0.2, 0), V(0.98, 0.62, 1), 41, 0.28)
		local d = c.Espada
		d.cor = function(at, tone, ink)
			local f = -at.Z / 4.4
			return dark(ink:Lerp(BLUE, 0.55 * smooth(1 - math.abs(at.Y) * 3.4)):Lerp(SNOW, 0.6 * smooth((f - 0.6) / 0.4)), 0.56 + 0.44 * tone)
		end
		d:lasca(CLEAR, { { 0.3, 0, 0.2, 0.1 }, { 0.9, 0.03, 0.42, 0.13 }, { 1.7, -0.03, 0.33, 0.12 }, { 2.5, 0.04, 0.4, 0.11 }, { 3.4, 0, 0.26, 0.09 }, { 4.5, 0.06, 0.004, 0.004 } })
		for i, q in { { 0.8, 0.34, 1.5, 0.72 }, { 1.9, -0.28, 2.6, -0.68 }, { 2.5, 0.34, 3.2, 0.62 }, { 0.9, -0.34, 1.4, -0.62 } } do
			cristal(d, CLEAR, V(0, q[2] * 0.5, -q[1]), V(0, q[4], -q[3]), 0.12, 4, i)
		end
		d:prisma(LIGHT, { V(0, 0, -0.5), V(0, 0.02, -2), V(0, 0, -3.7) }, { 0.15, 0.13, 0.004 }, 4)
		for s = -1, 1, 2 do
			cristal(d, { DEEP[1] }, V(0, 0, -0.34), V(0, 0.86 * s, -0.62), 0.14, 5, s)
		end
		d:tubo({ rgb(44, 54, 78) }, { V(0, 0, -0.3), V(0, 0, 0.2), V(0, 0, 0.72) }, { 0.09, 0.1, 0.085 }, { lados = 8 })
		cristal(d, CLEAR, V(0, 0, 0.66), V(0, 0, 1.14), 0.15, 5)
		return c
	end

	---------------------------------------------------------------- Golem de Gelo

	M.LISTA.Golem = { corpo = rgb(96, 158, 214), escala = 1.55, forro = {} }
	function M.Golem()
		local c = corpo()
		local BODY, CORE, POINT = { rgb(92, 156, 214) }, { rgb(38, 82, 156) }, { rgb(140, 208, 252) }
		local WHITE = { SNOW }
		-- azul fundo embaixo e nas juntas, claro no alto de cada bloco
		for _, d in c do
			d.cor = function(at, tone, ink)
				local mix = 0.5 + 0.5 * noise(at.X * 1.4 + 3, at.Y * 1.4, at.Z * 1.4)
				return dark(ink:Lerp(ICE, 0.55 * smooth((at.Y + 0.5) / 1.7)):Lerp(BLUE, 0.34 * mix * smooth((0.6 - at.Y) / 1.8)), 0.42 + 0.58 * tone)
			end
		end
		local head, torso = c.Head, c.Torso
		local function neve(d, at, size, seed) -- neve acumulada em cima
			d:bola(WHITE, at, size, function(dir)
				return V(dir.X, math.max(dir.Y, -0.25) + 0.2 * noise(dir.X * 3 + seed, dir.Z * 3), dir.Z) * (1 + 0.16 * noise(dir.X * 2 + seed, dir.Z * 2, 7))
			end, 1)
		end
		-- tronco: dois blocos de peito que se abrem para mostrar o cristal
		for s = -1, 1, 2 do
			bloco(torso, BODY, CFrame.new(0.86 * s, 0.52, -0.1) * CFrame.Angles(0.1, 0.24 * s, 0.14 * s), V(1.4, 1.6, 1.7), 50 + s, 0.2)
			bloco(torso, CORE, CFrame.new(0.5 * s, -0.42, -0.1) * CFrame.Angles(0, 0.2 * s, -0.2 * s), V(0.86, 0.8, 1.16), 54 + s, 0.22)
			neve(torso, V(0.9 * s, 1.27, 0.1), V(1.2, 0.34, 1.2), s)
		end
		bloco(torso, CORE, CFrame.new(0, 0.5, 0.2), V(1.2, 1.7, 1.3), 60, 0.2)
		bloco(torso, BODY, CFrame.new(0, -0.86, 0) * CFrame.Angles(0, 0.3, 0), V(1.56, 0.66, 1.16), 61, 0.24)
		for i, q in { { 0, 0.4, 0, 1, 0.24 }, { -0.28, 0.3, -0.5, 0.66, 0.16 }, { 0.28, 0.3, 0.52, 0.72, 0.16 }, { 0.14, 0.14, 0.3, -0.3, 0.15 }, { -0.14, 0.14, -0.3, -0.24, 0.13 } } do
			cristal(torso, if i == 1 then LIGHT else POINT, V(q[1], q[2], -0.7), V(q[3], q[4], -1.16), q[5], 5, q[5] * 4)
		end
		torso:bola(LIGHT, V(0, 0.24, -0.66), V(0.5, 0.5, 0.4), nil, 0.7)
		for i, crack in { { V(0.3, 0.5, -0.92), V(0.66, 0.66, -1), V(0.96, 0.5, -1), V(1.26, 0.74, -0.9) }, { V(-0.3, 0.5, -0.92), V(-0.62, 0.34, -1), V(-0.92, 0.56, -1), V(-1.2, 0.36, -0.92) }, { V(0, 0, -0.8), V(0.16, -0.36, -0.78), V(0.02, -0.7, -0.66), V(0.12, -1, -0.6) } } do
			torso:tubo(LIGHT, crack, { 0.06, 0.05, 0.04, 0.004 }, { lados = 5, passo = 1 })
		end
		-- a serra de cristais nas costas
		for i, q in {
			{ 0, 0.9, 0.7, 0.1, 2.3, 1.1, 0.42 }, { -0.66, 0.8, 0.66, -0.66, 1.8, 0.9, 0.34 }, { 0.66, 0.84, 0.66, 0.72, 1.6, 0.9, 0.34 }, { -0.3, 0.3, 0.8, -0.3, 1.2, 1.5, 0.3 },
			{ 0.4, 0.2, 0.8, 0.3, 0.9, 1.5, 0.28 }, { 0, -0.4, 0.66, 0, 0.5, 1.2, 0.24 }, { -1.1, 0.7, 0.4, -1, 1.1, 0.5, 0.24 }, { 1.1, 0.7, 0.4, 1.06, 1, 0.5, 0.24 },
		} do
			cristal(torso, if i % 3 == 0 then CORE else POINT, V(q[1], q[2], q[3]), V(q[1] + q[4], q[2] + q[5], q[3] + q[6]), q[7], 5 + i % 2, i * 0.37)
		end
		torso:prisma(LIGHT, { V(0.1, 0.8, 0.86), V(0.14, 1.9, 1.3) }, { 0.2, 0.004 }, 5)

		-- cabeca pequena, enterrada entre os ombros
		head.giro = CFrame.new(0, 0.34, -0.42)
		bloco(head, BODY, CFrame.new(0, -0.14, -0.3) * CFrame.Angles(0.1, 0, 0), V(1.12, 0.94, 1), 70, 0.24)
		bloco(head, BODY, CFrame.new(0, 0.22, -0.62) * CFrame.Angles(0.35, 0, 0), V(1.24, 0.3, 0.62), 71, 0.3)
		bloco(head, CORE, CFrame.new(0, -0.56, -0.46) * CFrame.Angles(-0.1, 0, 0), V(0.92, 0.42, 0.9), 72, 0.28)
		neve(head, V(0, 0.36, -0.16), V(0.9, 0.24, 0.8), 9)
		for s = -1, 1, 2 do
			head:tubo({ NIGHT }, { V(0.1 * s, -0.06, -0.8), V(0.3 * s, -0.03, -0.8), V(0.48 * s, 0.05, -0.72) }, { 0.06, 0.13, 0.05 }, { lados = 7 })
			head:tubo(LIGHT, { V(0.14 * s, -0.05, -0.88), V(0.29 * s, -0.02, -0.89), V(0.43 * s, 0.05, -0.8) }, { 0.02, 0.075, 0.015 }, { lados = 6 })
			cristal(head, POINT, V(0.5 * s, 0.1, -0.2), V(1.02 * s, 0.84, 0.02), 0.17, 5, s)
			cristal(head, POINT, V(0.4 * s, 0.26, 0), V(0.62 * s, 1.02, 0.34), 0.14, 5, s * 2)
		end
		for i = -2, 2 do
			local at = V(0.17 * i, -0.68, -0.8 + 0.06 * math.abs(i))
			cristal(head, POINT, at, at + V(0, -0.6 + 0.12 * math.abs(i), 0.04), 0.085, 5, i)
		end

		for s = -1, 1, 2 do
			local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
			arm.giro = CFrame.new(0.24 * s, 0, 0)
			bloco(arm, BODY, CFrame.new(0.08 * s, 0.62, 0) * CFrame.Angles(0.1, 0.3 * s, 0.2 * s), V(1.5, 1.24, 1.5), 80 + s, 0.22)
			neve(arm, V(0.12 * s, 1.2, 0), V(1.1, 0.34, 1.1), 20 + s)
			bloco(arm, CORE, CFrame.new(0, -0.22, 0) * CFrame.Angles(0, 0.4, 0), V(0.84, 0.8, 0.86), 84 + s, 0.24)
			bloco(arm, BODY, CFrame.new(0.04 * s, -1.06, -0.04) * CFrame.Angles(0.06, 0.2 * s, -0.06 * s), V(1.3, 1.3, 1.36), 88 + s, 0.2)
			bloco(arm, CORE, CFrame.new(0.02 * s, -1.86, -0.08) * CFrame.Angles(0, -0.2 * s, 0), V(1.2, 0.7, 1.3), 92 + s, 0.24)
			for i = -1, 1 do -- dedos
				bloco(arm, BODY, CFrame.new(-0.18 * s, -2.14, -0.06 + 0.4 * i) * CFrame.Angles(0, 0, 0.2 * s), V(0.66, 0.5, 0.36), 96 + i + s * 4, 0.28)
			end
			for i, q in { { 0.3, 0.9, -0.2, 0.7, 1.2, -0.1, 0.27 }, { 0.5, 0.8, 0.34, 1, 0.8, 0.5, 0.22 }, { 0.1, 1, 0.4, 0.2, 1.05, 0.4, 0.2 }, { 0.6, -0.8, 0.1, 0.9, 0.66, 0.3, 0.2 }, { 0.58, -1.2, -0.3, 0.72, 0.34, -0.2, 0.17 } } do
				cristal(arm, POINT, V(q[1] * s, q[2], q[3]), V((q[1] + q[4]) * s, q[2] + q[5], q[3] + q[6]), q[7], 5, i * s)
			end
			arm:tubo(LIGHT, { V(0.3 * s, -0.6, -0.68), V(0.1 * s, -0.84, -0.76), V(0.26 * s, -1.1, -0.76), V(0.06 * s, -1.4, -0.72) }, { 0.004, 0.05, 0.05, 0.004 }, { lados = 5, passo = 1 })

			local leg = c[if s < 0 then "Left Leg" else "Right Leg"]
			leg.giro = CFrame.new(0.14 * s, 0, 0)
			bloco(leg, CORE, CFrame.new(0, 0.46, 0) * CFrame.Angles(0, 0.3 * s, 0), V(0.94, 0.94, 1), 100 + s, 0.24)
			bloco(leg, BODY, CFrame.new(0, -0.48, -0.04) * CFrame.Angles(0, 0.16 * s, 0), V(1.16, 1.02, 1.3), 104 + s, 0.2)
			for i = -1, 1 do
				bloco(leg, BODY, CFrame.new(0.34 * i, -0.82, -0.72), V(0.34, 0.34, 0.5), 108 + i + s * 4, 0.3)
			end
			cristal(leg, POINT, V(0.44 * s, -0.2, -0.1), V(0.86 * s, 0.5, -0.1), 0.17, 5, s)
		end
		return c
	end
end
