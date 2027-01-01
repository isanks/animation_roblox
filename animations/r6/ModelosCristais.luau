-- Mais pecas de gelo, para os efeitos variarem: lasca e caco soltos, lanca, ourico de cristais, rede de rachaduras acesas, onda
-- congelada e o bloco que prende o alvo. Entram em ModelosGeada (M), que as monta junto com as outras. Destino: ServerStorage
-- Cada desenho fica em volta da origem, com -Z para a frente e +Y para o alto. Quase todos tem tamanho 1: o efeito escala.

local Malhas = require(game:GetService("ServerStorage").Malhas:Clone())
local Neon, Glass = Enum.Material.Neon, Enum.Material.Glass
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2
local sin, cos = math.sin, math.cos

local WHITE, FOAM, SKY, BLUE, NIGHT = rgb(250, 254, 255), rgb(222, 242, 255), rgb(118, 204, 255), rgb(44, 122, 226), rgb(18, 58, 142)
local SOLID, COLD, CLEAR = { SKY }, { BLUE }, { rgb(150, 220, 255), Glass, nil, 0.35 }
local LIGHT, HALO = { rgb(112, 206, 255), Neon, "Nucleo" }, { rgb(30, 120, 220), Neon, "Halo", 0.84 }

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function dark(color, tone)
	return Color3.new(color.R * tone, color.G * tone, color.B * tone)
end
-- cor pela distancia: miolo branco, corpo na cor da tinta e pontas claras
local function fromCore(reach)
	return function(at, tone, ink)
		local r = at.Magnitude / reach
		return dark(WHITE:Lerp(ink, smooth((r - 0.1) / 0.45)):Lerp(FOAM, 0.7 * smooth((r - 0.78) / 0.22)), 0.55 + 0.45 * tone)
	end
end
-- cristal de verdade: base estreita, barriga, e a ponta cortada em bisel, fora do eixo
local function crystal(d, ink, from, to, wide, sides, turn, bend)
	local way = to - from
	local side = way:Cross(V(0.3, 0.2, 0.9)).Unit * wide * (bend or 0.5)
	d:prisma(ink, { from, from + way * 0.3, from + way * 0.78, to + side }, { wide * 0.62, wide, wide * 0.72, 0.003 }, sides or 5, turn or 0)
end

return function(M)
	-- um cristal so, de pe: nasce na origem e sobe 1
	function M.lasca()
		local d = Malhas.novo()
		d.cor = function(at, tone, ink)
			return dark(WHITE:Lerp(ink, smooth(at.Y / 0.5)):Lerp(FOAM, smooth((at.Y - 0.75) / 0.25)), 0.6 + 0.4 * tone)
		end
		crystal(d, SOLID, V(0, 0, 0), V(0, 1, 0), 0.11, 5, 0.2)
		crystal(d, COLD, V(0.05, 0, 0.03), V(0.2, 0.62, 0.06), 0.07, 4, 0.6)
		crystal(d, CLEAR, V(-0.05, 0, -0.02), V(-0.17, 0.74, -0.05), 0.075, 5, 0.1)
		d:prisma(LIGHT, { V(0, 0, 0), V(0, 0.55, 0) }, { 0.075, 0.004 }, 4)
		return d
	end

	-- pedaco quebrado, de quinas vivas; para os estilhacos
	local function chunk(seed, ink, stretch)
		local d = Malhas.novo()
		local random = Random.new(seed)
		d.cor = function(at, tone, color)
			return dark(color:Lerp(WHITE, smooth(0.5 + at.Y * 1.2 + at.X)), 0.6 + 0.4 * tone)
		end
		local top, low = V(0.1, 0.5 * stretch, -0.05), V(-0.06, -0.5 * stretch, 0.04)
		local ring = {}
		for i = 1, 5 do
			local a, r = (i + random:NextNumber(-0.25, 0.25)) / 5 * TAU, random:NextNumber(0.2, 0.34)
			ring[i] = V(cos(a) * r, random:NextNumber(-0.16, 0.16), sin(a) * r * 0.7)
		end
		for i = 1, 5 do
			local a, b = ring[i], ring[i % 5 + 1]
			d:faceta(ink, a, b, top, top, (a + b + top) / 3)
			d:faceta(ink, a, b, low, low, (a + b + low) / 3)
		end
		return d
	end
	function M.caco1()
		return chunk(3, SOLID, 1)
	end
	function M.caco2()
		return chunk(8, { rgb(170, 226, 255), Glass, nil, 0.25 }, 1.5)
	end

	-- lanca de gelo: a ponta em -Z, comprimento 1
	function M.lanca()
		local d = Malhas.novo()
		d.cor = function(at, tone, ink)
			return dark(ink:Lerp(WHITE, smooth((-at.Z - 0.1) / 0.45)), 0.6 + 0.4 * tone)
		end
		d:prisma(CLEAR, { V(0, 0, 0.42), V(0, 0, 0.3), V(0, 0, -0.1), V(0, 0, -0.56) }, { 0.02, 0.075, 0.062, 0.002 }, 6, 0.3)
		d:prisma(LIGHT, { V(0, 0, 0.3), V(0, 0, 0.1), V(0, 0, -0.5) }, { 0.01, 0.036, 0.002 }, 5)
		for i = 0, 8 do -- lascas que abracam o cabo, viradas para tras
			local a, z = i * 2.4, -0.06 + i * 0.05
			local out = V(cos(a), sin(a), 0)
			crystal(d, if i % 2 == 0 then SOLID else COLD, out * 0.03 + V(0, 0, z - 0.08), out * (0.1 + 0.012 * i) + V(0, 0, z + 0.16), 0.026, 4, i)
		end
		return d
	end

	-- ourico: cristais para todo lado, saindo de um miolo que brilha. Raio 1
	function M.ourico()
		local d = Malhas.novo()
		d.cor = fromCore(1)
		local random = Random.new(21)
		local count = 46
		for i = 0, count - 1 do
			local y = 1 - (i + 0.5) / count * 1.42 -- um pouco abaixo do meio tambem, para nao parecer cortado
			local r, a = math.sqrt(math.max(0, 1 - y * y)), i * 2.39996
			local way = V(cos(a) * r, y, sin(a) * r)
			local long = if i % 3 == 0 then random:NextNumber(0.84, 1) elseif i % 3 == 1 then random:NextNumber(0.55, 0.78) else random:NextNumber(0.34, 0.5)
			crystal(d, ({ COLD, SOLID, CLEAR })[(i * 5 + i // 7) % 3 + 1], way * 0.1, way * long, 0.045 + 0.05 * long * random:NextNumber(0.7, 1.1), 5, random:NextNumber(), 0.35)
		end
		d:bola(LIGHT, CFrame.identity, V(0.34, 0.34, 0.34), nil, 1)
		for i = 0, 15 do
			local a, y = i * 2.39996, random:NextNumber(-0.2, 1)
			local r = math.sqrt(math.max(0, 1 - y * y))
			d:prisma(LIGHT, { V(0, 0, 0), V(cos(a) * r, y, sin(a) * r) * random:NextNumber(0.38, 0.62) }, { 0.055, 0.002 }, 4)
		end
		return d
	end

	-- rede de rachaduras acesas, deitada no chao. Raio 1
	function M.rachadura()
		local d = Malhas.novo()
		local random = Random.new(5)
		local function strip(a, b, w0, w1)
			local way = b - a
			if way.Magnitude < 0.004 then
				return
			end
			local side = V(-way.Z, 0, way.X).Unit
			d:faceta(LIGHT, a - side * w0, a + side * w0, b + side * w1, b - side * w1, V(0, 1, 0))
			local down = V(0, -0.006, 0)
			d:faceta(HALO, a - side * w0 * 3.4 + down, a + side * w0 * 3.4 + down, b + side * w1 * 3.4 + down, b - side * w1 * 3.4 + down, V(0, 1, 0))
		end
		local function crack(at, angle, long, wide, deep)
			local steps = math.max(2, math.floor(long * 8))
			for i = 1, steps do
				angle += random:NextNumber(-0.55, 0.55)
				local to = at + V(cos(angle), 0, sin(angle)) * long / steps * random:NextNumber(0.75, 1.2)
				local w0, w1 = wide * (1 - (i - 1) / steps), wide * (1 - i / steps) + 0.0006
				if to.Magnitude < 1 then
					strip(at, to, w0, w1)
				end
				if deep > 0 and random:NextNumber() < 0.62 then
					crack(to, angle + (if random:NextNumber() < 0.5 then -1 else 1) * random:NextNumber(0.5, 1.15), long * (1 - i / steps) * 0.75 + 0.06, w1 * 0.75, deep - 1)
				end
				at = to
			end
		end
		for i = 1, 8 do
			crack(V(0, 0, 0), (i + random:NextNumber(-0.3, 0.3)) / 8 * TAU, random:NextNumber(0.72, 1), 0.016, 2)
		end
		local last -- a volta quebrada que liga as rachaduras, perto do meio
		for i = 0, 13 do
			local a, r = i / 13 * TAU, 0.3 + 0.07 * sin(i * 5.1)
			local at = V(cos(a) * r, 0, sin(a) * r)
			if last and i % 4 ~= 0 then
				strip(last, at, 0.006, 0.004)
			end
			last = at
		end
		return d
	end

	-- onda do mar congelada no instante em que quebra. Largura 2 (X de -1 a 1), altura 1, quebra para -Z
	function M.onda()
		local d = Malhas.novo()
		local random = Random.new(12)
		d.cor = function(at, tone, ink)
			local c = NIGHT:Lerp(ink, smooth(at.Y / 0.45)):Lerp(WHITE, smooth((at.Y - 0.5 - 0.35 * math.max(0, at.Z)) / 0.4))
			return dark(c, 0.5 + 0.5 * tone)
		end
		-- perfil { z, y }: sobe pelas costas, dobra na crista e volta por dentro
		local profile = { { 0.62, -0.05 }, { 0.46, 0.3 }, { 0.26, 0.64 }, { 0.04, 0.9 }, { -0.2, 1 }, { -0.42, 0.95 }, { -0.58, 0.76 }, { -0.44, 0.78 }, { -0.26, 0.72 }, { -0.12, 0.48 }, { -0.08, 0.2 }, { -0.14, -0.05 } }
		local rows, COLS = {}, 15
		for i = 0, COLS do
			local x = i / COLS * 2 - 1
			local high = (0.34 + 0.66 * cos(x * 1.35)) * (1 + 0.16 * sin(i * 2.7))
			rows[i] = {}
			for k, q in profile do
				local wild = if k == 1 or k == #profile then 0 else 0.035
				rows[i][k] = V(x + random:NextNumber(-wild, wild), q[2] * high + random:NextNumber(-wild, wild), q[1] * (0.55 + 0.45 * high) + 0.3 * x * x + random:NextNumber(-wild, wild))
			end
		end
		for i = 0, COLS - 1 do
			for k = 1, #profile - 1 do
				local a, b, c, e = rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]
				local way = c - b
				local out = V(0, -way.Z, way.Y) -- o perfil da a volta sempre no mesmo sentido
				local ink = if (i * 3 + k * 5) % 7 < 2 then COLD else SOLID
				d:faceta(ink, a, b, c, c, out)
				d:faceta(ink, a, c, e, e, out)
			end
			local lip, crest = rows[i][7], rows[i][5]
			-- pingentes no labio e dentes de gelo na crista
			crystal(d, if i % 2 == 0 then CLEAR else SOLID, lip + V(0.05, 0.05, 0), lip + V(0.05, -0.16 - 0.16 * random:NextNumber(), -0.06), 0.035, 4, i)
			if i > 0 then
				crystal(d, ({ SOLID, CLEAR, COLD })[i % 3 + 1], crest + V(0, -0.05, 0), crest + V(random:NextNumber(-0.1, 0.1), 0.1 + 0.2 * random:NextNumber(), -0.3 - 0.2 * random:NextNumber()), 0.05, 5, i)
			end
		end
		for i = 0, 12 do -- cristais no pe
			local x = i / 12 * 1.9 - 0.95
			local z = -0.2 + 0.3 * x * x
			crystal(d, ({ COLD, SOLID, CLEAR })[i % 3 + 1], V(x, -0.05, z), V(x * 1.06, 0.2 + 0.18 * random:NextNumber(), z - 0.2 - 0.2 * random:NextNumber()), 0.05, 5, i)
		end
		return d
	end

	-- bloco que fecha um corpo de 5 de altura; em medidas de verdade, com o pe na origem
	function M.bloco()
		local d = Malhas.novo()
		local random = Random.new(31)
		d.cor = function(at, tone, ink)
			return dark(ink:Lerp(WHITE, 0.25 + 0.6 * smooth((at.Y - 3.4) / 2.6)):Lerp(NIGHT, 0.35 * smooth((1.1 - at.Y) / 1.2)), 0.6 + 0.4 * tone)
		end
		local HULL = { rgb(150, 214, 250), Glass, nil, 0.5 }
		d:prisma(HULL, { V(0, -0.3, 0), V(0.05, 1.4, 0), V(0, 3.6, 0.05), V(0.1, 5.1, 0.1), V(0.35, 6.3, 0.25) }, { 1.7, 2.05, 1.95, 1.3, 0.02 }, 7, 0.2)
		for i = 0, 8 do -- cristais encostados em volta; os da frente ficam baixos para o alvo aparecer
			local a = (i + random:NextNumber(-0.2, 0.2)) / 9 * TAU
			local out = V(sin(a), 0, cos(a))
			local high = if out.Z < -0.3 then random:NextNumber(1.3, 2) else random:NextNumber(2.6, 4.6)
			crystal(d, ({ SOLID, CLEAR, COLD })[i % 3 + 1], out * 1.5 + V(0, -0.4, 0), out * (2.1 + 0.16 * high) + V(0, high, 0), 0.46 + 0.05 * high, 6, i * 0.3)
		end
		for i = 0, 13 do
			local a = (i + 0.5) / 14 * TAU
			local out = V(sin(a), 0, cos(a))
			crystal(d, ({ COLD, SOLID, SOLID })[i % 3 + 1], out * 1.9 + V(0, -0.3, 0), out * random:NextNumber(2.7, 3.3) + V(0, random:NextNumber(0.5, 1.3), 0), 0.24, 5, i)
		end
		local FILM = { rgb(236, 250, 255), nil, nil, 0.62 }
		for i = 0, 6 do -- rachaduras por dentro: planos finos que pegam luz
			local at = V(random:NextNumber(-0.9, 0.9), random:NextNumber(0.8, 4.6), random:NextNumber(-1.2, -0.5))
			local a, b = random:NextUnitVector(), random:NextUnitVector()
			d:faceta(FILM, at, at + a * 0.9, at + a * 0.7 + b * 0.8, at + b * 0.6, V(0, 0, -1))
		end
		return d
	end

	for _, name in { "lasca", "caco1", "caco2", "lanca", "ourico", "rachadura", "onda", "bloco" } do
		table.insert(M.NOMES, name)
	end
end
