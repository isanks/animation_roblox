--!strict
--!native
-- Energia com detalhe para os VFX: texturas pintadas por codigo (fios, raios, estouros, aneis de fumaca)
-- aplicadas em malhas, com a textura correndo pela superficie. Nenhuma imagem externa.
-- Beam nao aceita EditableImage; MeshPart.TextureContent aceita.
-- Para publicar o jogo: ligue Experience Settings > Security > Allow Mesh / Image APIs.
-- Destino: ReplicatedStorage

local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

local Energia = { pronta = false, TALHO = 4, TALHO_CURTO = 2 } -- abertura do arco de um corte, em radianos: os largos e os de meio giro

local TAU = math.pi * 2
local noise, clamp = math.noise, math.clamp

-- fundo, meio e nucleo de cada paleta (os planetas usam mais cores)
local PALETAS: { [string]: { Color3 } } = {
	eclipse = { Color3.fromRGB(105, 0, 150), Color3.fromRGB(255, 55, 185), Color3.fromRGB(255, 245, 253) },
	fio = { Color3.fromRGB(150, 0, 62), Color3.fromRGB(255, 48, 140), Color3.fromRGB(255, 242, 249) },
	vortice = { Color3.fromRGB(84, 34, 190), Color3.fromRGB(176, 112, 255), Color3.fromRGB(252, 246, 255) },
	ruina = { Color3.fromRGB(120, 0, 34), Color3.fromRGB(255, 42, 62), Color3.fromRGB(255, 246, 240) },
	brasa = { Color3.fromRGB(118, 16, 0), Color3.fromRGB(255, 92, 24), Color3.fromRGB(255, 240, 214) },
	fenix = { Color3.fromRGB(86, 4, 8), Color3.fromRGB(206, 30, 8), Color3.fromRGB(255, 112, 18), Color3.fromRGB(255, 204, 70), Color3.fromRGB(255, 251, 220) },
	sol = { Color3.fromRGB(132, 22, 0), Color3.fromRGB(226, 74, 4), Color3.fromRGB(255, 142, 20), Color3.fromRGB(255, 208, 84), Color3.fromRGB(255, 250, 216) },
	selo = { Color3.fromRGB(150, 70, 0), Color3.fromRGB(255, 184, 40), Color3.fromRGB(255, 252, 226) },
	lamina = { Color3.fromRGB(0, 70, 140), Color3.fromRGB(70, 205, 255), Color3.fromRGB(244, 254, 255) },
	trovao = { Color3.fromRGB(182, 94, 0), Color3.fromRGB(255, 220, 34), Color3.fromRGB(255, 255, 230) },
	astral = { Color3.fromRGB(30, 40, 150), Color3.fromRGB(255, 196, 84), Color3.fromRGB(255, 250, 232) },
	alma = { Color3.fromRGB(0, 84, 50), Color3.fromRGB(60, 240, 140), Color3.fromRGB(240, 255, 246) },
	fantasma = { Color3.fromRGB(2, 16, 14), Color3.fromRGB(8, 104, 70), Color3.fromRGB(70, 238, 150), Color3.fromRGB(232, 255, 244) },
	seiva = { Color3.fromRGB(38, 78, 6), Color3.fromRGB(150, 226, 40), Color3.fromRGB(250, 255, 206) }, -- o verde-folha da armadura Espinheiro
	sombra = { Color3.fromRGB(6, 0, 14), Color3.fromRGB(26, 4, 44), Color3.fromRGB(150, 40, 200) },
	breu = { Color3.fromRGB(6, 5, 12), Color3.fromRGB(26, 20, 38), Color3.fromRGB(78, 66, 104) }, -- a borda escura dos cortes, que serve a qualquer cor
	planeta_mar = { Color3.fromRGB(34, 78, 190), Color3.fromRGB(60, 132, 236), Color3.fromRGB(130, 214, 246), Color3.fromRGB(226, 206, 146), Color3.fromRGB(112, 176, 92), Color3.fromRGB(74, 134, 76), Color3.fromRGB(150, 140, 126), Color3.fromRGB(246, 250, 255) },
	planeta_gas = { Color3.fromRGB(112, 48, 26), Color3.fromRGB(184, 96, 48), Color3.fromRGB(226, 162, 98), Color3.fromRGB(246, 220, 176), Color3.fromRGB(255, 246, 226) },
	planeta_lua = { Color3.fromRGB(40, 22, 72), Color3.fromRGB(92, 60, 150), Color3.fromRGB(150, 112, 206), Color3.fromRGB(226, 206, 255) },
	planeta_lava = { Color3.fromRGB(16, 10, 14), Color3.fromRGB(58, 26, 26), Color3.fromRGB(190, 40, 12), Color3.fromRGB(255, 138, 30), Color3.fromRGB(255, 236, 150) },
	planeta_lunar = { Color3.fromRGB(92, 64, 156), Color3.fromRGB(172, 146, 226), Color3.fromRGB(226, 212, 255), Color3.fromRGB(255, 251, 255) },
	luar = { Color3.fromRGB(44, 14, 110), Color3.fromRGB(146, 84, 255), Color3.fromRGB(232, 216, 255), Color3.fromRGB(255, 255, 255) },
	aneis = { Color3.fromRGB(120, 84, 70), Color3.fromRGB(214, 176, 130), Color3.fromRGB(255, 244, 220) },
	tormenta = { Color3.fromRGB(20, 22, 52), Color3.fromRGB(66, 72, 138), Color3.fromRGB(128, 138, 206), Color3.fromRGB(214, 220, 255) },
	tormenta_acesa = { Color3.fromRGB(54, 58, 124), Color3.fromRGB(142, 138, 184), Color3.fromRGB(255, 232, 150), Color3.fromRGB(255, 255, 240) },
	temporal = { Color3.fromRGB(4, 6, 24), Color3.fromRGB(14, 22, 78), Color3.fromRGB(84, 120, 240) }, -- o azul escuro em volta dos raios
	ferro = { Color3.fromRGB(28, 30, 52), Color3.fromRGB(86, 90, 128), Color3.fromRGB(158, 162, 200), Color3.fromRGB(255, 218, 60), Color3.fromRGB(255, 252, 214) },
	tambor = { Color3.fromRGB(14, 18, 50), Color3.fromRGB(34, 42, 106), Color3.fromRGB(140, 88, 18), Color3.fromRGB(250, 188, 54), Color3.fromRGB(255, 238, 120) },
	mare = { Color3.fromRGB(2, 26, 54), Color3.fromRGB(8, 92, 132), Color3.fromRGB(58, 204, 204), Color3.fromRGB(240, 255, 252) },
	fumaca = { Color3.fromRGB(120, 112, 140), Color3.fromRGB(190, 182, 210), Color3.fromRGB(245, 240, 255) },
}

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Pinturas: recebem (u, v) de 0 a 1 e devolvem calor (0 = fundo, 1 = nucleo) e opacidade -----------------

type Pintura = (number, number) -> (number, number)

-- pinceladas ao longo de u, que se repete sem emenda; some nas bordas de v
local function fita(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU) * 0.6, math.sin(u * TAU) * 0.6
	local w = v + noise(c * 2, s * 2, v * 2.5) * 0.28
	local broad = noise(c * 1.5 + 7, s * 1.5, w * 7)
	local fine = noise(c * 3, s * 3 + 4, w * 26)
	local line = clamp(1 - math.abs(broad + 0.45 * fine) * 3.4, 0, 1)
	local edge = math.sin(v * math.pi) ^ 0.8
	-- a borda e comida pelo ruido, como pincel seco
	local body = smooth((edge * 1.25 + broad * 1.3 + fine * 0.5 - 0.35) / 0.55)
	return line ^ 2 * edge + 0.24 * body, clamp(line ^ 2 * 0.95 + body * 0.62, 0, 1) * smooth(edge * 2.2)
end

-- fios que se repetem nos dois sentidos, para tubos
local function tubo(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU) * 0.55, math.sin(u * TAU) * 0.55
	local c2, s2 = math.cos(v * TAU) * 1.5, math.sin(v * TAU) * 1.5
	local warp = noise(c * 2 + c2 * 0.5, s * 2, s2 * 0.5) * 0.8
	local broad = noise(c * 1.6 + c2, s * 1.6 + s2, warp + c2 * 0.4)
	local fine = noise(c * 2.4 + c2 * 3, s * 2.4 + s2 * 3, warp * 2)
	local line = clamp(1 - math.abs(broad + 0.5 * fine) * 3.2, 0, 1)
	local body = smooth((broad * 1.6 + fine * 0.6 + 0.12) / 0.5)
	return line ^ 1.8 + 0.2 * body, clamp(line ^ 2 * 0.95 + body * 0.55, 0, 1)
end

-- mancha radial de pontas irregulares
local function estouro(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r = math.sqrt(x * x + y * y)
	local c, s = x / math.max(r, 1e-4), y / math.max(r, 1e-4)
	local big = noise(c * 3.1, s * 3.1, 2.2)
	local thin = noise(c * 11, s * 11, 5.1)
	local reach = 0.34 + clamp(big * 0.9 + 0.12, 0, 0.5) + clamp(thin, 0, 1) ^ 1.3 * 0.75
	local rays = clamp(0.55 + noise(c * 17, s * 17, r * 1.5) * 1.5, 0, 1)
	local inside = smooth((reach - r) / 0.16)
	local core = smooth(1 - r / 0.42)
	return core + (1 - r) * rays * 0.55, clamp(inside * (0.35 + 0.65 * rays) + core, 0, 1) * smooth((1 - r) / 0.12)
end

-- aneis finos e falhados, para a onda que sobra no ar
local function anel(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r = math.sqrt(x * x + y * y)
	local c, s = x / math.max(r, 1e-4), y / math.max(r, 1e-4)
	local bent = r + noise(c * 1.7, s * 1.7, 3) * 0.06
	local alpha = 0
	for i, ring in { 0.93, 0.86, 0.8, 0.66, 0.52 } do
		local broken = clamp(0.45 + noise(c * 2.2, s * 2.2, i * 3.7) * 1.9, 0, 1)
		alpha += broken * clamp(1 - math.abs(bent - ring) / (0.008 + 0.012 * broken), 0, 1) * (1 - i * 0.12)
	end
	local mist = clamp(noise(c * 2 + r * 5, s * 2, r * 7) + 0.12, 0, 1) * smooth((r - 0.45) / 0.35) * smooth((0.97 - r) / 0.12)
	return alpha, clamp(alpha + mist * 0.5, 0, 1)
end

-- clarao de quatro pontas
local function estrela(u: number, v: number): (number, number)
	local x, y = math.abs(u * 2 - 1), math.abs(v * 2 - 1)
	local r = math.sqrt(x * x + y * y)
	local fade = smooth((1 - r) / 0.8)
	local arms = (math.exp(-x * 26) * math.exp(-y * 1.6) + math.exp(-y * 26) * math.exp(-x * 1.6)) * fade
	local core = math.exp(-r * r * 60)
	local halo = math.exp(-r * 5) * 0.55 * fade
	return arms + core + halo * 0.5, clamp(arms * 1.2 + core + halo, 0, 1)
end

-- Planetas: u da a volta e v vai de um polo ao outro. O ruido e lido na esfera, entao nao ha emenda.
local function nuvem(x: number, y: number, z: number): number
	return noise(x, y, z) + 0.5 * noise(x * 2.1, y * 2.1, z * 2.1 + 5) + 0.25 * noise(x * 4.3, y * 4.3 + 9, z * 4.3) + 0.12 * noise(x * 8.7 + 3, y * 8.7, z * 8.7)
end
local function esfera(u: number, v: number): (number, number, number)
	local a, b = u * TAU, v * math.pi
	return math.sin(b) * math.cos(a), math.cos(b), math.sin(b) * math.sin(a)
end
local function mar(u: number, v: number): (number, number)
	local x, y, z = esfera(u, v)
	local land = nuvem(x * 1.6 + 4, y * 1.6, z * 1.6) + 0.04
	local heat = if land < 0 then clamp(0.28 + land * 0.9, 0, 0.28) else 0.42 + clamp(land * 0.75, 0, 0.4)
	heat = math.max(heat, smooth((math.abs(y) + 0.12 * nuvem(x * 3, y * 3, z * 3) - 0.82) / 0.06)) -- gelo nos polos
	local cloud = smooth((nuvem(x * 1.9 + 20, y * 4.4, z * 1.9) - 0.1) / 0.24)
	return heat + (1 - heat) * cloud * 0.9, 1
end
local function gas(u: number, v: number): (number, number)
	local x, y, z = esfera(u, v)
	local swirl = nuvem(x * 2.2, y * 5, z * 2.2)
	local band = 0.5 + 0.34 * math.sin(y * 17 + swirl * 2.6) + 0.16 * math.sin(y * 41 + swirl * 4)
	local du, dv = (u - 0.3) * 2.3, (v - 0.62) * 3.4 -- a tempestade
	local eye = math.sqrt(du * du + dv * dv)
	local storm = smooth((0.3 - eye) / 0.06)
	return band * (1 - storm) + storm * (0.12 + 0.3 * math.abs(math.sin(eye * 34 + swirl * 2))), 1
end
local function lua(): Pintura
	local random, holes = Random.new(8), {}
	for i = 1, 34 do
		holes[i] = { at = random:NextUnitVector(), size = 0.07 + 0.3 * random:NextNumber() ^ 2.4 }
	end
	return function(u, v)
		local x, y, z = esfera(u, v)
		local at, heat = Vector3.new(x, y, z), 0.52 + 0.42 * nuvem(x * 2.4, y * 2.4, z * 2.4)
		for _, hole in holes do
			local r = (at - hole.at).Magnitude / hole.size
			if r < 1.5 then -- fundo escuro e borda clara
				heat += 0.34 * math.exp(-((r - 1) * 6) ^ 2) - 0.3 * smooth((0.95 - r) / 0.25)
			end
		end
		return heat, 1
	end
end
local function lava(u: number, v: number): (number, number)
	local x, y, z = esfera(u, v)
	local crack = clamp(1 - math.abs(nuvem(x * 1.9, y * 1.9 + 7, z * 1.9)) * 7, 0, 1)
	local pool = smooth((nuvem(x * 1.3 + 30, y * 1.3, z * 1.3) - 0.28) / 0.16)
	return 0.2 + 0.25 * nuvem(x * 6, y * 6, z * 6) + 0.8 * math.max(crack ^ 1.5, pool * 0.8), 1
end
-- Sol, para o machado: graos claros numa rede escura, fios em brasa e manchas
local function sol(u: number, v: number): (number, number)
	local x, y, z = esfera(u, v)
	local flow = nuvem(x * 2.6, y * 2.6 + 3, z * 2.6)
	local grain = noise(x * 13 + flow * 3, y * 13, z * 13) + 0.6 * noise(x * 27, y * 27 + flow * 4, z * 27)
	local thread = clamp(1 - math.abs(nuvem(x * 1.7 + 8, y * 1.7, z * 1.7)) * 8, 0, 1)
	local spot = smooth((nuvem(x * 1.5 + 21, y * 2.1, z * 1.5) - 0.24) / 0.2)
	return clamp(0.5 + 0.34 * flow + 0.34 * grain + 0.42 * thread ^ 2 - 0.42 * spot, 0.03, 1), 1
end
-- a coroa em volta dele: a bola ocupa o meio (raio 0.44) e as linguas saem da borda
local function corona(seed: number): Pintura
	local R = 0.44
	return function(u, v)
		local x, y = u * 2 - 1, v * 2 - 1
		local r = math.sqrt(x * x + y * y)
		local far = (r - R) / (1 - R)
		if far < 0 then
			return 1, smooth((r - R + 0.08) / 0.08)
		end
		local c, s = x / r, y / r
		local big = noise(c * 2.6 + seed, s * 2.6, far * 1.6)
		local thin = noise(c * 9, s * 9 + seed, far * 3 + big * 2)
		local reach = 0.16 + 0.75 * clamp(0.3 + big * 0.9 + thin * 0.65, 0, 1)
		local tongue = smooth((reach - far) / (0.1 + 0.25 * reach))
		return 1.02 - far * 1.55 + 0.25 * thin, clamp(tongue * (1 - 0.6 * far) + 0.55 * math.exp(-far * 6), 0, 1) * smooth((1 - r) / 0.12)
	end
end
-- Fases da lua, para a foice: disco escuro com a parte acesa crescendo da direita (0 = nova, 4 = cheia) e o brilho em volta
local function fase(k: number): Pintura
	local edge, R = ({ 0.45, 0, -0.5, -1.1 })[k] or 1.1, 0.6
	return function(u, v)
		local x, y = u * 2 - 1, v * 2 - 1
		local r = math.sqrt(x * x + y * y)
		if r >= R then
			return 0.34, math.exp(-(r - R) * 7) * (0.16 + 0.12 * k) * smooth((1 - r) / 0.25)
		end
		local lit = smooth((x - edge * math.sqrt(R * R - y * y)) / 0.05)
		local rim = smooth((r - R + 0.06) / 0.04)
		return lit * (0.74 + 0.42 * nuvem(x * 3.2, y * 3.2, 1.5)) + (1 - lit) * (0.05 + 0.4 * rim), (0.8 + 0.2 * lit) * smooth((R - r) / 0.02)
	end
end
-- meia-lua de luz com pinceladas; a barriga fica para a esquerda
local function minguante(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local a, b = 0.9 - math.sqrt(x * x + y * y), math.sqrt((x - 0.36) ^ 2 + y * y) - 0.8
	if a < 0 or b < 0 then
		return 0.3, 0.4 * math.exp(math.min(a, b) * 16) * smooth((1 - math.max(math.abs(x), math.abs(y))) / 0.08)
	end
	local f, turn = a / (a + b), math.atan2(y, -x)
	local streak = clamp(1 - math.abs(noise(turn * 1.3, f * 9, 4) + 0.4 * noise(turn * 3, f * 22, 9)) * 3.2, 0, 1)
	local body = (1 - f) ^ 1.5
	return body + 0.45 * streak * (1 - f), clamp(0.18 + body + 0.5 * streak * (1 - 0.6 * f), 0, 1) * smooth(math.min(a, b) / 0.03)
end
-- o rasto de uma lamina: u da cauda a ponta, v da borda de dentro a de fora. Miolo branco perto do fio, pinceladas atras dele e a
-- cauda em fiapos; cada etapa (0, 1, 2) come um pouco mais do desenho, para o corte se desfazer em vez de so apagar
local function rasgo(stage: number): Pintura
	return function(u, v)
		local w = v + noise(u * 2.6, v * 2, 3) * 0.1
		local broad, fine = noise(u * 2.4, w * 8, 11), noise(u * 5.5, w * 30, 17)
		local strand = clamp(1 - math.abs(broad + 0.5 * fine) * 3.2, 0, 1)
		local tail = smooth(u / 0.6)
		local field = 0.2 + 0.75 * broad + 0.45 * fine + 0.8 * tail + 0.3 * v * v - 0.3 * (1 - v)
		local kept = smooth((field - 0.14 - stage * 0.36) / 0.13)
		local rim = smooth((v - 0.86) / 0.06) * smooth((1 - v) / 0.03)
		local belly = math.exp(-((v - 0.7) / 0.17) ^ 2)
		local edge = smooth(v / 0.1) * smooth((1 - v) / 0.03) * smooth(u / 0.1) * smooth((1 - u) / 0.04)
		return 0.1 + belly * 0.85 * tail + strand * 0.4 * v + rim * 0.55 - stage * 0.13, kept * (0.4 + 0.6 * math.max(belly, strand, rim)) * edge
	end
end
-- risco de um acerto: fuso comprido de miolo branco, com as bordas em farpas
local function risco(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local half = 0.34 * (1 - math.abs(x) ^ 1.5)
	local side = if y > 0 then 4.1 else 9.3
	local barb = half * (1.15 + 2.2 * clamp(noise(x * 15 + y * 2.2, side) + 0.5 * noise(x * 37 + y * 3, side), 0, 0.75))
	local d = math.abs(y)
	local core = smooth((half * 0.55 - d) / 0.05)
	local body = smooth((barb - d) / 0.06)
	return core + 0.5 * body * (1 - d / math.max(barb, 0.01)), clamp(core + body * 0.85, 0, 1) * smooth((1 - math.abs(x)) / 0.06)
end
-- luz redonda e macia, sem raios
local function brilho(u: number, v: number): (number, number)
	local r = math.sqrt((u * 2 - 1) ^ 2 + (v * 2 - 1) ^ 2)
	return 0.2 + 0.8 * math.exp(-r * r * 14), clamp(1 - r, 0, 1) ^ 2
end
-- labareda em pe: base larga e clara, linguas que se soltam no alto
local function labareda(u: number, v: number): (number, number)
	local up = 1 - v
	local x = (u - 0.5) + noise(up * 3.4, 1.7) * 0.34 * up
	local wide = 0.4 * (1 - up) ^ 0.55 * (1 + 0.35 * noise(up * 5, 6.3)) + 0.02
	local near = clamp(1 - math.abs(x) / wide, 0, 1)
	local licks = noise(x * 13, up * 4.5 + 2, 3.1) + 0.5 * noise(x * 27, up * 8, 8.4)
	local top = 1 - smooth((up - 0.5 - licks * 0.55) / 0.3)
	return near ^ 0.9 * (1.15 - up) + licks * 0.25, clamp(smooth(near / 0.45) * top * (0.85 + licks * 0.5), 0, 1) * smooth(v / 0.04) * smooth(up / 0.05)
end
-- Asa da fenix: u do ombro a ponta, v da borda da frente ate as pontas das penas. Cada pena nasce na borda e se deita para fora, as da
-- ponta mais; por cima vem uma segunda fileira, curta e mais clara
local TIP = 0.72 -- onde nasce a ultima pena
local function plumas(u: number, down: number, count: number, short: number): (number, number)
	local at = u - down * (0.05 + 0.95 * u ^ 1.5)
	if at > TIP or at < -0.02 then
		return 0, 0
	end
	local k = math.floor(at * count)
	local x = math.abs((at * count) % 1 - 0.5)
	local long = (0.64 - 0.3 * smooth((at - 0.42) / 0.3) - 0.16 * smooth((0.14 - at) / 0.14)) * short * (0.9 + 0.2 * noise(k * 3.7, 1.3))
	local far = down / math.max(long, 0.01)
	if far > 1 then
		return 0, 0
	end
	local half = 0.53 * math.sqrt(1 - clamp((far - 0.35) / 0.65, 0, 1) ^ 2.2)
	local shaft = math.exp(-(x / 0.07) ^ 2) * (1 - far)
	local edge = smooth((half - x) / 0.16)
	return 0.34 + 0.5 * (1 - far) ^ 1.6 + 0.3 * shaft - 0.3 * (1 - edge) + 0.14 * noise(u * 16, down * 9 + k), edge
end
local function asaFenix(u: number, v: number): (number, number)
	local front = 0.3 - 0.24 * math.sin(math.min(1, u / TIP) * math.pi / 2)
	local down = v - front
	if down < 0 then
		return 0, 0
	end
	local heat, alpha = plumas(u, down, 19, 1)
	local over, cover = plumas(u, down, 27, 0.46)
	if cover > 0 then
		heat, alpha = heat + (over + 0.2 - heat) * cover, math.max(alpha, cover)
	end
	local bone = math.exp(-(down / 0.035) ^ 2) -- a borda da frente, quase branca
	return math.max(heat, 0.95 * bone), alpha * smooth(down / 0.012)
end
-- o corpo dela: penas em escama, claras na raiz; v vai da cauda ao bico
local function peitoFenix(u: number, v: number): (number, number)
	local row = v * 17
	local f = 1 - row % 1
	local x = (u * 12 + (math.floor(row) % 2) * 0.5) % 1 - 0.5
	local d = math.sqrt(x * x * 1.9 + (f - 0.15) ^ 2)
	return clamp(0.9 - d * 0.75 + 0.25 * smooth((v - 0.7) / 0.2) + 0.15 * noise(u * 9, v * 14), 0.12, 1), 1
end
-- Trovao, para o martelo. Pele de tambor: um redemoinho de tres gotas dentro de um aro; acesa, ela brilha e as gotas ficam brancas
local function pele(lit: boolean): Pintura
	return function(u, v)
		local x, y = u * 2 - 1, v * 2 - 1
		local r, a = math.sqrt(x * x + y * y), math.atan2(y, x)
		local near = 1 -- distancia ate a gota mais proxima (negativa = dentro)
		for k = 0, 2 do
			local turn = k * TAU / 3
			near = math.min(near, math.sqrt((x - 0.3 * math.cos(turn)) ^ 2 + (y - 0.3 * math.sin(turn)) ^ 2) - 0.2)
			local f = ((a - turn) % TAU) / 2.2 -- a cauda da volta e afina
			if f < 1 then
				near = math.min(near, math.abs(r - 0.4 - 0.26 * f) - 0.13 * (1 - f) ^ 0.8)
			end
		end
		local drop, rim = smooth(-near / 0.03 + 0.5), smooth((0.035 - math.abs(r - 0.84)) / 0.02)
		local grain = 0.05 * noise(x * 9, y * 9, 2)
		local line = math.max(drop, rim)
		local heat = if lit then 0.52 - 0.3 * smooth((0.1 - math.abs(near)) / 0.1) * (1 - drop) - 0.18 * r + grain + line * 0.7 else 0.1 + grain + line * 0.42
		return heat, smooth((0.98 - r) / 0.03)
	end
end
-- casco do tambor: ripas escuras, aros de ouro nas bocas e dois raios em zigue-zague
local function casco(u: number, v: number): (number, number)
	local hoop = smooth((math.abs(v - 0.5) - 0.37) / 0.02)
	local wave = math.abs((u * 9) % 1 * 2 - 1) - 0.5
	local zig = math.min(math.abs(v - 0.27 - wave * 0.13), math.abs(v - 0.73 - wave * 0.13))
	local seam = smooth((math.abs((u * 12) % 1 - 0.5) - 0.44) / 0.04)
	local wood = 0.16 + 0.1 * noise(u * 40, v * 3, 1) - 0.14 * seam
	local gold = 0.66 + 0.16 * noise(u * 30, v * 20, 4) + 0.2 * math.sin(clamp(math.abs(v - 0.5) - 0.37, 0, 0.13) / 0.13 * math.pi)
	local heat = wood * (1 - hoop) + gold * hoop
	return math.max(heat, smooth((0.035 - zig) / 0.02) * (1 - hoop)), 1
end
-- ferro batido com veios de luz
local function ferro(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU) * 1.4, math.sin(u * TAU) * 1.4
	local vein = clamp(1 - math.abs(noise(c * 1.5, s * 1.5, v * 4) + 0.35 * noise(c * 4, s * 4, v * 11)) * 15, 0, 1)
	local dent = 0.24 + 0.2 * noise(c * 3, s * 3, v * 7) + 0.12 * noise(c * 9, s * 9, v * 20)
	return math.max(dent, vein ^ 1.5 * 0.95), 1
end
-- nuvem de tempestade: clara em cima, escura no ventre; acesa por dentro, o contrario
local function tormenta(lit: boolean): Pintura
	return function(u, v)
		local x, y, z = esfera(u, v)
		local puff = nuvem(x * 2.2, y * 2.2, z * 2.2)
		return (if lit then 0.5 - 0.34 * y + 0.5 * puff else 0.34 + 0.22 * y + 0.5 * puff), 1
	end
end
-- onda de som: um aro fino com farpas de raio dos dois lados
local function onda(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r = math.sqrt(x * x + y * y)
	local c, s = x / math.max(r, 1e-4), y / math.max(r, 1e-4)
	local at = 0.74 + 0.05 * noise(c * 3, s * 3, 1) + 0.035 * noise(c * 11, s * 11, 6)
	local barb = clamp(noise(c * 15, s * 15, 9) + 0.3, 0, 1) * 0.2
	local d = math.abs(r - at)
	local core = clamp(1.4 - d / 0.02, 0, 1)
	local body = smooth((barb - d) / 0.07)
	return core + 0.35 * body, clamp(core + body * 0.75 + 0.35 * math.exp(-d / 0.05), 0, 1) * smooth((1 - r) / 0.05)
end
-- Agua, para a mare. Na onda, v sobe do pe (0), passa pela crista e termina na beirada que cai (1)
-- renda de espuma: bolhas redondas, grandes e pequenas, e a parede clara entre elas
local GRAIN = 32
local seeds: { Vector3 } = table.create(GRAIN * GRAIN)
do
	local random = Random.new(77)
	for i = 1, GRAIN * GRAIN do
		seeds[i] = Vector3.new(random:NextNumber(0.12, 0.88), random:NextNumber(0.12, 0.88), 0)
	end
end
local function parede(x: number, y: number, thick: number): number
	local cx, cy, first, second = math.floor(x), math.floor(y), 9, 9
	for i = -1, 1 do
		for j = -1, 1 do
			local seed = seeds[((cy + j) % GRAIN) * GRAIN + (cx + i) % GRAIN + 1]
			local dx, dy = cx + i + seed.X - x, cy + j + seed.Y - y
			local d = math.sqrt(dx * dx + dy * dy)
			if d < first then
				first, second = d, first
			elseif d < second then
				second = d
			end
		end
	end
	return smooth(1 - (second - first) / thick)
end
local function renda(x: number, y: number): number
	local bx, by = x + 0.5 * noise(x * 0.8, y * 0.8, 4), y + 0.5 * noise(x * 0.8, y * 0.8, 9)
	local body = noise(x * 0.7, y * 0.7, 2) -- aqui a espuma e grossa, ali ja se abriu
	local big = parede(bx, by, clamp(0.3 + 0.5 * body, 0.08, 0.6))
	local small = parede(bx * 2.3 + 9, by * 2.3, clamp(0.34 + 0.7 * body, 0.05, 0.7)) * smooth((body + 0.2) / 0.3)
	return math.max(big, small * 0.85)
end
local function vagaCorpo(u: number, v: number): (number, number)
	local strand = clamp(1 - math.abs(noise(u * 15 + noise(v * 3, u * 4) * 0.7, v * 1.7, 3)) * 4, 0, 1)
	local thin = smooth((v - 0.3) / 0.6) -- perto da crista a agua e fina e a luz passa
	return 0.06 + 0.56 * thin + 0.1 * noise(u * 5, v * 4, 8) + 0.13 * strand * (0.4 + thin), smooth(v / 0.14) * (0.8 + 0.14 * strand)
end
local function vagaFios(u: number, v: number): (number, number) -- repete em v: corre para a crista
	local c, s = math.cos(v * TAU) * 0.3, math.sin(v * TAU) * 0.3
	local bent = u * 15 + noise(c * 2, s * 2, u * 3) * 0.9
	local line = clamp(1 - math.abs(noise(bent, c, s) + 0.3 * noise(bent * 2.4, c * 1.6, s * 1.6)) * 3, 0, 1) ^ 1.6
	local gap = smooth((noise(u * 6, c * 2.6, s * 2.6 + 5) + 0.28) / 0.3)
	return 0.6 + 0.4 * line, line * gap * 0.7 * smooth(u / 0.05) * smooth((1 - u) / 0.05)
end
local function vagaEspuma(u: number, v: number): (number, number)
	local comb = clamp(math.abs(noise(u * 9, 2.2)) * 1.3 + math.abs(noise(u * 23, 5.1)) * 0.7, 0, 1) -- dedos que escorrem para tras
	local lip = smooth((v - 0.9 + 0.3 * comb) / 0.05)
	local web = renda(u * 13, v * 8)
	local holes = smooth((noise(u * 26, v * 20, 3) - 0.16) / 0.1)
	local reach = smooth((v - 0.3) / 0.5)
	local foot = smooth((0.2 + 0.1 * noise(u * 12, 1) - v) / 0.08) * smooth(v / 0.05) * clamp(0.5 + noise(u * 18, v * 18, 7) * 1.6, 0, 1)
	return 0.76 + 0.24 * math.max(lip * (1 - 0.6 * holes), web), clamp(math.max(lip * (1 - 0.35 * holes), web * (0.06 + 0.8 * reach), foot * 0.8), 0, 1)
end
-- a espuma que fica no chao
local function rastro(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r = math.sqrt(x * x + y * y)
	local inside = smooth((0.82 + 0.3 * noise(x * 2.2, y * 2.2, 5) - r) / 0.28)
	local web = renda(x * 5.5 + 12, y * 5.5 + 12)
	return 0.4 + 0.6 * web, inside * clamp(0.14 + 0.86 * web * (0.45 + 0.55 * inside), 0, 1)
end
-- agua que corre, sem emenda nos dois sentidos: fios claros sobre o corpo escuro, para a tromba e os jatos grossos
local function correnteza(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU) * 0.55, math.sin(u * TAU) * 0.55
	local c2, s2 = math.cos(v * TAU) * 0.5, math.sin(v * TAU) * 0.5
	local warp = noise(c * 2 + c2, s * 2, s2) * 0.7
	local broad = noise(c * 2.6 + c2 + 4, s * 2.6 + s2, warp)
	local fine = noise(c * 6 + c2 * 1.6, s * 6 + s2 * 1.6, warp * 2 + 7)
	local line = clamp(1 - math.abs(broad + 0.45 * fine) * 4, 0, 1)
	return 0.2 + 0.34 * (broad + 0.3) + 0.2 * fine + 0.6 * line ^ 2.2, 0.84 + 0.14 * line
end
-- redemoinho visto de cima: bracos de espuma em espiral, olho escuro e a beirada branca
local function redemoinho(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r = math.sqrt(x * x + y * y)
	local a = math.atan2(y, x) + 3.4 * math.log(r + 0.07)
	local c, s = math.cos(a), math.sin(a)
	local broad = noise(c * 1.5, s * 1.5, r * 2.2 + 3)
	local fine = noise(c * 3.6 + 5, s * 3.6, r * 5)
	local line = clamp(1 - math.abs(broad + 0.45 * fine) * 3.8, 0, 1) ^ 1.6
	local edge = 0.88 + 0.09 * noise(c * 2.5, s * 2.5, 11)
	local rim = math.exp(-((r - edge + 0.05) / 0.04) ^ 2) * clamp(0.55 + fine * 2, 0, 1)
	local eye = smooth((0.24 - r) / 0.2)
	return 0.14 + 0.3 * r + 0.55 * line * (1 - eye) + 0.55 * rim - 0.3 * eye, smooth((edge - r) / 0.09) * clamp(0.82 + 0.18 * line, 0, 1)
end
-- coroa de respingo: a parede de agua que abre em volta de uma queda. u da a volta, v sobe; em cima ela se rasga em dedos brancos
local function coroa(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU), math.sin(u * TAU)
	local tooth = math.abs(noise(c * 3.4, s * 3.4, 2)) * 1.5 + math.abs(noise(c * 8, s * 8, 6)) * 0.8
	local top = clamp(0.3 + 0.66 * tooth, 0.26, 0.97)
	local streak = smooth((noise(c * 6, s * 6, v * 1.5) + 0.35 * noise(c * 14, s * 14, v * 3) + 0.04) / 0.3)
	local rim = smooth((v - top + 0.15) / 0.12)
	local torn = smooth((noise(c * 8, s * 8, v * 7) + 0.55 - 0.5 * v) / 0.3)
	return 0.3 + 0.22 * v + 0.26 * streak + 0.5 * rim, smooth((top - v) / 0.03) * (0.6 + 0.4 * math.max(rim, streak * 0.7)) * (0.4 + 0.6 * torn) * smooth(v / 0.06)
end
-- fantasma: pano de luz com dobras que descem, dois olhos tortos e a boca aberta (o rosto fica em u = 0.5); a barra se desfaz em fiapos
local function fantasma(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU), math.sin(u * TAU)
	local fold = noise(c * 2.6, s * 2.6, v * 1.3) + 0.5 * noise(c * 6, s * 6, v * 2.2 + 4)
	local side = math.abs(u - 0.5)
	local eye = ((side - 0.082) / 0.048) ^ 2 + ((v - 0.15 + (side - 0.082) * 0.45) / 0.034) ^ 2
	local mouth = (side / (0.036 + 0.012 * noise(v * 40, 2))) ^ 2 + ((v - 0.245) / 0.05) ^ 2
	local hole = math.max(1 - smooth((eye - 0.7) / 0.5), 1 - smooth((mouth - 0.7) / 0.5))
	local glow = math.exp(-math.min(eye, mouth) * 0.35) * 0.35 -- a luz em volta dos buracos
	local value = clamp(0.62 + 0.7 * fold - 0.3 * v + glow, 0.12, 1) * (1 - hole)
	local hem = 1 - smooth((v - 0.5 - 0.42 * (fold + 0.35)) / 0.34)
	return value, math.max(hole * 0.96, clamp(0.86 + 0.3 * fold - 0.25 * v, 0.2, 0.96)) * hem * smooth((1 - v) / 0.08)
end

-- a sombra de uma pessoa deitada no chao: cabeca em cima (v = 0), pes embaixo. A borda treme e se desfaz
local BONES = { { 0.5, 0.21, 0.5, 0.23, 0.095 }, { 0.5, 0.42, 0.5, 0.76, 0.115 }, { 0.41, 0.42, 0.2, 0.78, 0.05 }, { 0.59, 0.42, 0.8, 0.78, 0.05 }, { 0.44, 0.78, 0.36, 1.36, 0.06 }, { 0.56, 0.78, 0.64, 1.36, 0.06 } } -- x, y, x, y, grossura
local function silhueta(u: number, v: number): (number, number)
	local x, y = u + 0.02 * noise(u * 9, v * 12, 2), v * 1.5 + 0.02 * noise(u * 9, v * 12, 7)
	local near = math.huge
	for _, b in BONES do
		local dx, dy = b[3] - b[1], b[4] - b[2]
		local k = clamp(((x - b[1]) * dx + (y - b[2]) * dy) / (dx * dx + dy * dy), 0, 1)
		near = math.min(near, math.sqrt((x - b[1] - dx * k) ^ 2 + (y - b[2] - dy * k) ^ 2) - b[5])
	end
	local wisp = 0.035 + 0.03 * noise(u * 16, v * 24, 4)
	return 0.75 * math.exp(-(near / 0.02) ^ 2), 1 - smooth(near / math.max(0.012, wisp))
end

-- tubarao de agua. u da a volta (0.25 = lombo, 0.75 = barriga), v vai da cauda ao focinho: lombo fundo com fios de corrente, barriga de
-- espuma, guelras, olho aceso e o ceu da boca escuro
local function couroMar(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU), math.sin(u * TAU)
	local broad = noise(c * 1.3 + 4, s * 1.3, v * 5)
	local line = clamp(1 - math.abs(broad + 0.4 * noise(c * 3, s * 3, v * 11)) * 5, 0, 1) ^ 1.7
	local border = -0.12 + 0.3 * noise(v * 9, 2.4) + 0.14 * noise(v * 26, 7.7)
	local back = smooth((s - border + 0.07) / 0.14)
	local heat = (0.84 + 0.2 * broad) * (1 - back) + (0.1 + 0.1 * noise(c * 2, s * 2, v * 14) + 0.5 * line) * back
	heat += 0.5 * math.exp(-((s - border) / 0.07) ^ 2)
	if s > -0.35 and s < 0.5 then
		for i = 0, 4 do -- guelras
			heat -= 0.9 * math.exp(-((v - 0.64 - 0.019 * i - 0.02 * s) / 0.0038) ^ 2) * smooth((s + 0.35) / 0.15) * smooth((0.5 - s) / 0.2)
		end
	end
	local eye = math.sqrt((v - 0.862) ^ 2 + ((math.asin(s) - 0.42) * 0.085) ^ 2)
	if s > 0 and eye < 0.026 then
		heat = if eye < 0.013 then (if math.abs(v - 0.862) < 0.0032 then 0 else 1) else 0.02
	end
	if s < -0.02 and v > 0.725 and v < 0.925 then
		heat = 0.05 + 0.05 * math.sin(v * 190)
	end
	return heat, 1
end
-- barbatana: u da frente para tras, v da raiz a ponta; a beira de tras se desfaz em agua
local function nadadeira(u: number, v: number): (number, number)
	local line = clamp(1 - math.abs(noise(u * 2.4 + v * 1.6, v * 3, 3)) * 5, 0, 1) ^ 1.6
	local torn = u + 0.16 * noise(v * 11, 3.3) + 0.08 * noise(v * 27, 9.1)
	return 0.1 + 0.16 * v + 0.42 * line + 0.75 * smooth((torn - 0.7) / 0.2), smooth((1.0 - torn) / 0.07)
end
local function dentes(u: number, v: number): (number, number)
	local row = u * 15
	local x = math.abs(row % 1 - 0.5)
	local long = 0.82 + 0.3 * noise(math.floor(row) * 1.7, 5.5)
	return 0.55 + 0.45 * smooth(v / 0.3), smooth((0.5 * clamp(1 - v / long, 0, 1) ^ 0.8 - x) / 0.06)
end
-- esfera de agua vista de frente: o meio deixa ver, a beirada e clara e a luz faz uma mancha no alto
local function bolha(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r, a = math.sqrt(x * x + y * y), math.atan2(y, x)
	local c, s = math.cos(a), math.sin(a)
	local edge = 0.93 + 0.025 * noise(c * 2, s * 2, 4)
	local rim = math.exp(-((r - edge + 0.05) / 0.035) ^ 2) * clamp(0.75 + noise(c * 3, s * 3, 8), 0.3, 1)
	local depth = smooth((r - 0.35) / 0.6) ^ 2 * 0.62
	local shine = math.exp(-(((x + 0.42) * 0.8 + (y + 0.5) * 0.6) / 0.1) ^ 2 - (((x + 0.42) * 0.6 - (y + 0.5) * 0.8) / 0.22) ^ 2)
	local low = math.exp(-((r - 0.78) / 0.035) ^ 2) * smooth((math.cos(a - 0.8) - 0.75) / 0.2) * 0.8
	return 0.34 + 0.2 * depth + 0.66 * math.max(rim, shine, low), clamp(math.max(depth, rim, shine * 0.95, low), 0, 1) * smooth((edge - r) / 0.03)
end
-- jato de agua: uma lamina branca que sobe, se rasga em dedos abertos em leque e solta gotas pelas pontas
local function respingo(): Pintura
	local random, blobs = Random.new(12), {}
	for i = 1, 9 do
		local side = (i - 5) / 4
		local turn, long = side * 0.5 + random:NextNumber(-0.06, 0.06), random:NextNumber(0.5, 0.86) * (1 - 0.3 * side * side)
		local function at(f: number): (number, number)
			return side * 0.2 + math.sin(turn) * long * f * (0.6 + 0.4 * f), long * f - 0.12 * math.abs(side) * f ^ 3
		end
		for k = 0, 8 do
			local f = 0.4 + 0.6 * k / 8
			local x, y = at(f)
			table.insert(blobs, Vector3.new(x, y, 0.085 * ((1 - f) / 0.6) ^ 1.3 + 0.007))
		end
		for _ = 1, 4 do -- gotas que passaram da ponta
			local x, y = at(random:NextNumber(0.9, 1.25))
			table.insert(blobs, Vector3.new(x + random:NextNumber(-0.05, 0.05), math.min(0.95, y), random:NextNumber(0.005, 0.014)))
		end
	end
	-- cada canto da pintura so olha as gotas que chegam ate ele: sem isto, pintar leva 16 s
	local COLS, ROWS, WIDE, cells = 12, 16, 1.04, {}
	for j = 0, ROWS - 1 do
		for i = 0, COLS - 1 do
			local x, y, list = ((i + 0.5) / COLS - 0.5) * WIDE, (j + 0.5) / ROWS, {}
			for _, b in blobs do
				if math.sqrt((b.X - x) ^ 2 + (b.Y - y) ^ 2) - b.Z < 0.12 then
					table.insert(list, b)
				end
			end
			cells[j * COLS + i] = list
		end
	end
	return function(u, v)
		local up, x = 1 - v, (u - 0.5) * WIDE
		local near = (up - 0.42 * (1 - (x / 0.4) ^ 2)) * 0.8 -- a lamina
		for _, b in cells[math.min(ROWS - 1, math.floor(up * ROWS)) * COLS + math.min(COLS - 1, math.floor(u * COLS))] do
			local dx, dy = b.X - x, b.Y - up
			local d = math.sqrt(dx * dx + dy * dy) - b.Z
			local blend = math.max(0, 0.05 - math.abs(near - d)) -- uma se funde na outra, como agua
			near = math.min(near, d) - blend * blend * 5
		end
		near += 0.03 * noise(u * 13, v * 7, 3) + 0.012 * noise(u * 34, v * 20, 8)
		local fan = x / (0.3 + 0.8 * up) -- os veios abrem junto com o leque
		local streak = smooth((noise(fan * 7, up * 1.8, 1) + 0.35 * noise(fan * 17, up * 4, 5) + 0.02) / 0.3) -- largos e macios: finos, viram cristal de gelo
		local rim = smooth((0.085 + near) / 0.07)
		local froth = smooth((0.3 + 0.3 * noise(u * 8, v * 8, 6) - up) / 0.25)
		local torn = smooth((noise(fan * 8, up * 9, 12) + 0.55 - 0.6 * up) / 0.3) -- furos perto das pontas
		return math.max(0.44 + 0.16 * up + 0.3 * streak, 0.5 + 0.5 * rim, froth), smooth(-near / 0.012) * (0.62 + 0.38 * math.max(rim, streak * 0.6, froth)) * (0.35 + 0.65 * torn) * smooth(up / 0.12) * smooth(math.min(u, 1 - u) / 0.05)
	end
end
-- u vai da borda de dentro para a de fora
local function aneis(u: number, v: number): (number, number)
	local grain = noise(u * 46, 3.3) + 0.6 * noise(u * 15, 8.1)
	local gap = 1 - smooth(1 - math.abs(u - 0.62) / 0.05)
	return 0.55 + 0.7 * grain, clamp(0.62 + grain * 0.9 + 0.1 * noise(u * 20, math.cos(v * TAU) * 3, math.sin(v * TAU) * 3), 0.05, 1) * gap * smooth(u / 0.06) * smooth((1 - u) / 0.1)
end

-- buraco negro. O disco de materia: aneis finos, mais quentes perto do centro (u = de dentro para fora, v = a volta)
local function acrecao(u: number, v: number): (number, number)
	local c, s = math.cos(v * TAU), math.sin(v * TAU)
	local thread = noise(u * 24, c * 1.1, s * 1.1) + 0.5 * noise(u * 60, c * 2 + 4, s * 2)
	local arms = noise(c * 2.2 + u * 2, s * 2.2, u * 3 + 6)
	return 1 - 0.62 * u + 0.42 * thread, smooth(u / 0.05) * smooth((1 - u) / 0.55) * clamp(0.62 + 0.95 * thread + 0.7 * arms, 0, 1)
end
-- e a luz que se dobra em volta da sombra, vista de frente: um fio branco e o clarao por fora, mais forte de um lado
local function horizonte(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r, a = math.sqrt(x * x + y * y), math.atan2(y, x)
	local c, s = math.cos(a), math.sin(a)
	local side = 0.72 + 0.28 * math.cos(a - 2.6)
	local wire = math.exp(-((r - 0.56) / 0.016) ^ 2)
	local second = math.exp(-((r - 0.64 - 0.012 * noise(c * 3, s * 3, 2)) / 0.03) ^ 2) * 0.75
	local glow = if r > 0.55 then math.exp(-(r - 0.55) / 0.11) * (0.75 + 0.5 * noise(c * 5, s * 5, r * 6)) else 0
	return 0.25 + 0.75 * math.max(wire, second * side) + 0.3 * glow, clamp(math.max(wire, second * side, glow * 0.8 * side), 0, 1) * smooth((1 - r) / 0.12)
end

-- Atlas de 8 raios: tronco tremido, com halo e galhos que se abrem dele
local BOLTS, BOLT_MESHES = 8, 3
local FLICKER = 0.045 -- de quanto em quanto tempo os raios mudam de forma
local function makeBolts(): Pintura
	local random = Random.new(41)
	type Path = { from: number, to: number, y: { number }, width: number }
	local rows: { { Path } } = {}
	local STEPS = 48
	for row = 1, BOLTS do
		local seed = random:NextNumber(0, 90)
		local trunk: Path = { from = 0, to = 1, y = {}, width = 1 }
		for i = 0, STEPS do
			local f = i / STEPS
			local pinned = math.min(1, f * 7, (1 - f) * 7) -- as pontas ficam no meio, para emendar
			trunk.y[i + 1] = 0.5 + pinned * (noise(f * 4.5, seed) * 0.36 + noise(f * 13, seed + 5) * 0.24 + random:NextNumber(-0.035, 0.035))
		end
		rows[row] = { trunk }
		for k = 1, 5 do
			local from = random:NextNumber(0.06, 0.78)
			local branch: Path = { from = from, to = math.min(0.99, from + random:NextNumber(0.1, 0.26)), y = {}, width = 0.5 }
			local at = trunk.y[math.floor(from * STEPS) + 1]
			local slope = (if k % 2 == 0 then 1 else -1) * random:NextNumber(0.16, 0.36)
			for i = 0, 12 do
				branch.y[i + 1] = clamp(at + slope * i / 12 + (if i > 0 then random:NextNumber(-0.035, 0.035) else 0), 0.07, 0.93)
			end
			table.insert(rows[row], branch)
		end
	end
	return function(u, v)
		local row = math.min(BOLTS, math.floor(v * BOLTS) + 1)
		local y = v * BOLTS - (row - 1)
		local core, halo = 0, 0
		for _, p in rows[row] do
			if u >= p.from and u <= p.to then
				local f = (u - p.from) / (p.to - p.from)
				local x = f * (#p.y - 1)
				local i = math.min(math.floor(x), #p.y - 2)
				local y0, y1 = p.y[i + 1], p.y[i + 2]
				local rise = (y1 - y0) * (#p.y - 1) / (p.to - p.from) / 8
				local d = math.abs(y - (y0 + (y1 - y0) * (x - i))) / math.sqrt(1 + rise * rise)
				local width = p.width * (if p.width == 1 then 0.75 + 0.5 * noise(u * 9, row) else 1 - f)
				core = math.max(core, clamp(1.35 - d / (0.034 * width + 0.004), 0, 1))
				halo = math.max(halo, math.exp(-d / 0.075) * (0.35 + 0.65 * width) * 0.62)
			end
		end
		local edge = smooth(y / 0.1) * smooth((1 - y) / 0.1) * smooth(u / 0.03) * smooth((1 - u) / 0.03)
		return core + halo * 0.45, clamp(core + halo, 0, 1) * edge
	end
end

-- Cria a imagem em fatias de poucos milissegundos, para nao travar um quadro.
local SLICE = 0.007
local sliceStart = 0
local function paint(width: number, height: number, palette: { Color3 }, fn: Pintura): Content
	local pixels = buffer.create(width * height * 4)
	local last = #palette - 1
	for y = 0, height - 1 do
		for x = 0, width - 1 do
			local heat, alpha = fn((x + 0.5) / width, (y + 0.5) / height)
			local f = clamp(heat, 0, 1) * last
			local step = math.min(math.floor(f), last - 1)
			local a, b = palette[step + 1], palette[step + 2]
			f -= step
			local o = (y * width + x) * 4
			buffer.writeu8(pixels, o, (a.R + (b.R - a.R) * f) * 255)
			buffer.writeu8(pixels, o + 1, (a.G + (b.G - a.G) * f) * 255)
			buffer.writeu8(pixels, o + 2, (a.B + (b.B - a.B) * f) * 255)
			buffer.writeu8(pixels, o + 3, alpha * 255)
		end
		if os.clock() - sliceStart > SLICE then
			task.wait()
			sliceStart = os.clock()
		end
	end
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(width, height) })
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(width, height), pixels)
	return Content.fromObject(image)
end

-- Malhas: todas cabem num cubo de lado 1, para Size ser o tamanho real -------------------------------------

type Ponto = { at: Vector3, uv: Vector2, alpha: number }
-- flow = quanto a textura corre por segundo; salto = linha do atlas em que a malha de raio comeca
type Malha = { part: MeshPart, mesh: EditableMesh, uvs: { { id: number, uv: Vector2 } }, flow: Vector2, salto: number?, emCena: number, viva: { ids: { number }, tiras: { Tira }, vez: number }? }
-- Malha viva: brilha sozinha (neon, com a cor em cada ponto) e muda de forma a cada quadro. E um feixe de tiras; linha(g, t) devolve o
-- meio da tira em g (0 a 1) e dois eixos. Com `lados` 2 e uma pena: borda, haste (no segundo eixo) e borda; com mais, e um tubo.
-- cor recebe a volta e o comprimento, de 0 a 1, e pode devolver tambem a opacidade daquele ponto
type Tira = { lados: number, linhas: number, linha: (number, number) -> (Vector3, Vector3, Vector3), cor: (number, number) -> (Color3, number?) }
local malhas: { [string]: Malha } = {}
local texturas: { [string]: Content } = {}

-- fn(i/n, j/m) devolve o ponto da superficie.
local function build(name: string, n: number, m: number, flow: Vector2, fn: (number, number) -> Ponto, salto: number?)
	local mesh = AssetService:CreateEditableMesh()
	local vertices, uvIds, colors = {}, {}, {}
	local function add(p: Ponto): number
		local k = #vertices + 1
		vertices[k], uvIds[k], colors[k] = mesh:AddVertex(p.at), mesh:AddUV(p.uv), mesh:AddColor(Color3.new(1, 1, 1), p.alpha)
		return k
	end
	local function triangle(a: number, b: number, c: number)
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		mesh:SetFaceUVs(face, { uvIds[a], uvIds[b], uvIds[c] })
		mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
	end
	for j = 0, m do
		for i = 0, n do
			add(fn(i / n, j / m))
		end
	end
	for j = 0, m - 1 do
		for i = 1, n do
			local a = j * (n + 1) + i
			triangle(a, a + 1, a + n + 2)
			triangle(a, a + n + 2, a + n + 1)
		end
	end
	-- dois triangulos invisiveis nos cantos: sem eles a peca giraria em volta do meio do desenho
	for _, side in { -0.5, 0.5 } do
		local corner = Vector3.one * side
		local list = {}
		for k, shift in { Vector3.zero, Vector3.new(-side * 0.004, 0, 0), Vector3.new(0, 0, -side * 0.004) } do
			list[k] = add({ at = corner + shift, uv = Vector2.zero, alpha = 0 })
		end
		triangle(list[1], list[2], list[3])
	end
	-- a copia de tamanho fixo gasta muito menos do limite de memoria de malhas editaveis
	local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	local uvs = {}
	for k, id in fixed:GetUVs() do
		uvs[k] = { id = id, uv = fixed:GetUV(id) :: Vector2 }
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(fixed), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = "Energia", true, false, false, false, false
	part.DoubleSided, part.Material, part.Transparency = true, Enum.Material.SmoothPlastic, 1
	malhas[name] = { part = part, mesh = fixed, uvs = uvs, flow = flow, salto = salto, emCena = 0 }
end

local RODA: { [number]: { Vector2 } } = {} -- cosseno e seno de cada lado, por quantidade de lados
local function pontos(tiras: { Tira }, t: number, put: (number, Vector3) -> ())
	local k = 0
	for _, tira in tiras do
		local n, m, linha = tira.lados, tira.linhas, tira.linha
		local wheel = RODA[n]
		for j = 0, m do
			local c, a, b = linha(j / m, t)
			if n == 2 then
				put(k + 1, c - a)
				put(k + 2, c + b)
				put(k + 3, c + a)
			else
				for i = 1, n + 1 do
					put(k + i, c + a * wheel[i].X + b * wheel[i].Y)
				end
			end
			k += n + 1
		end
	end
end
-- vez: em qual quadro ela se mexe (0 ou 1, alternadas); -1 = parada. matte: sem brilho proprio, recebe a luz do lugar
local function buildViva(name: string, vez: number, tiras: { Tira }, matte: boolean?)
	local mesh = AssetService:CreateEditableMesh()
	for _, tira in tiras do
		if not RODA[tira.lados] then
			local wheel = {}
			for i = 0, tira.lados do
				wheel[i + 1] = Vector2.new(math.cos(i / tira.lados * TAU), math.sin(i / tira.lados * TAU))
			end
			RODA[tira.lados] = wheel
		end
	end
	local vertices, colors = {}, {}
	pontos(tiras, 0, function(k, at)
		vertices[k] = mesh:AddVertex(at)
	end)
	local first = 0
	local function triangle(a: number, b: number, c: number)
		mesh:SetFaceColors(mesh:AddTriangle(vertices[a], vertices[b], vertices[c]), { colors[a], colors[b], colors[c] })
	end
	for _, tira in tiras do
		local n, m = tira.lados, tira.linhas
		for j = 0, m do
			for i = 0, n do
				local tone, full = tira.cor(i / n, j / m)
				colors[first + j * (n + 1) + i + 1] = mesh:AddColor(tone, full or 1)
			end
		end
		for j = 0, m - 1 do
			for i = 1, n do
				local a = first + j * (n + 1) + i
				triangle(a, a + n + 2, a + 1)
				triangle(a, a + n + 1, a + n + 2)
			end
		end
		first += (m + 1) * (n + 1)
	end
	for _, side in { -0.5, 0.5 } do -- os cantos invisiveis, como nas outras malhas
		local corner = Vector3.one * side
		for k, shift in { Vector3.zero, Vector3.new(-side * 0.004, 0, 0), Vector3.new(0, 0, -side * 0.004) } do
			vertices[first + k], colors[first + k] = mesh:AddVertex(corner + shift), mesh:AddColor(Color3.new(), 0)
		end
		triangle(first + 1, first + 2, first + 3)
	end
	local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(fixed), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = "Energia", true, false, false, false, false
	part.DoubleSided, part.Material, part.Color, part.Transparency = true, if matte then Enum.Material.SmoothPlastic else Enum.Material.Neon, Color3.new(1, 1, 1), 1
	malhas[name] = { part = part, mesh = fixed, uvs = {}, flow = Vector2.zero, emCena = 0, viva = if vez >= 0 then { ids = fixed:GetVertices(), tiras = tiras, vez = vez } else nil }
end

-- Fogo: cores do pe (0) a ponta (1)
local CALOR = {
	-- o neon puxa para o vermelho: o verde daqui e mais alto do que parece preciso
	brasa = { Color3.fromRGB(255, 230, 156), Color3.fromRGB(255, 188, 80), Color3.fromRGB(255, 148, 48), Color3.fromRGB(250, 132, 38), Color3.fromRGB(232, 104, 26), Color3.fromRGB(184, 66, 14) },
	frio = { Color3.fromRGB(226, 246, 255), Color3.fromRGB(150, 220, 255), Color3.fromRGB(70, 168, 255), Color3.fromRGB(28, 108, 238), Color3.fromRGB(8, 52, 170), Color3.fromRGB(0, 14, 80) },
	negro = { Color3.fromRGB(4, 2, 6), Color3.fromRGB(10, 5, 14), Color3.fromRGB(18, 9, 24), Color3.fromRGB(30, 14, 38), Color3.fromRGB(46, 20, 54), Color3.fromRGB(66, 28, 74) },
	alma = { Color3.fromRGB(214, 255, 226), Color3.fromRGB(96, 255, 168), Color3.fromRGB(36, 228, 132), Color3.fromRGB(16, 188, 110), Color3.fromRGB(6, 138, 88), Color3.fromRGB(0, 88, 64) },
}
local function calor(cores: { Color3 }, x: number): Color3
	local f = clamp(x, 0, 1) * (#cores - 1)
	local i = math.min(math.floor(f), #cores - 2)
	return cores[i + 1]:Lerp(cores[i + 2], f - i)
end
-- Uma chama: a lingua do meio, seis em volta e tres pontas que se soltam e somem no alto. Tudo se torce e ondula de baixo para cima
local function chama(seed: number, cores: { Color3 }): { Tira }
	local random, tiras = Random.new(seed), {}
	local function rnd(a: number, b: number): number
		return random:NextNumber(a, b)
	end
	for i = 0, 6 do
		local turn, far = i / 6 * TAU + rnd(-0.3, 0.3), if i == 0 then 0 else rnd(0.13, 0.24)
		local high, wide, phase, out = if i == 0 then 0.94 else rnd(0.34, 0.8), if i == 0 then 0.25 else rnd(0.085, 0.14), rnd(0, TAU), if i == 0 then 0 else rnd(0.04, 0.15)
		local c, s = math.cos(turn), math.sin(turn)
		table.insert(tiras, {
			lados = 7, linhas = if i == 0 then 13 else 8,
			linha = function(h: number, t: number)
				local w = t * 8.2 - h * 5.6 + phase
				local sway = 0.14 * h ^ 1.4 * (0.4 + 0.6 * high)
				local r = far * (1 - 0.25 * h) + out * math.sin(h * 2.5)
				local fat = wide * (1 - h) ^ 1.1 * (0.7 + 1.5 * h) * (1 + 0.2 * math.sin(h * 10 - t * 12 + phase))
				local twist = h * 2.8 + phase + t * 1.5
				local x, z = math.cos(twist), math.sin(twist)
				return Vector3.new(c * r + sway * math.sin(w), h * high * (0.88 + 0.12 * math.sin(t * 9 + phase * 2)) - 0.5, s * r + sway * math.cos(w * 0.83 + 1)), Vector3.new(x, 0, z) * fat, Vector3.new(-z, 0, x) * fat * 0.6
			end,
			cor = function(f: number, h: number)
				return calor(cores, h * (0.62 + 0.38 * high) + (1 - high) * 0.18 + 0.16 * (0.5 + 0.5 * math.cos(f * 2 * TAU + 0.6)) * smooth(h * 3) - 0.05)
			end,
		})
	end
	for i = 1, 3 do
		local x, z, turn = rnd(-0.1, 0.1), rnd(-0.1, 0.1), rnd(0, TAU)
		table.insert(tiras, {
			lados = 5, linhas = 5,
			linha = function(h: number, t: number)
				local u = (t * 1.1 + i / 3) % 1
				local k = math.sin(u * math.pi)
				local fat = 0.05 * k * (1 - h) ^ 0.9 * (0.5 + 2.4 * h)
				local a = h * 3 + turn
				return Vector3.new(x + 0.1 * math.sin(u * 7 + turn), 0.05 + 0.4 * u + (h - 0.5) * 0.22 * k, z + 0.1 * math.cos(u * 6 + turn)), Vector3.new(math.cos(a), 0, math.sin(a)) * fat, Vector3.new(-math.sin(a), 0, math.cos(a)) * fat * 0.6
			end,
			cor = function(_f: number, h: number)
				return calor(cores, 0.52 + 0.36 * h)
			end,
		})
	end
	return tiras
end
-- bola de fogo cheia de gomos: as cristas claras, os vaos em brasa escura
local function bolaDeFogo(seed: number, cores: { Color3 }): { Tira }
	local function lump(x: number, y: number, z: number): number
		return clamp(0.25 + math.abs(noise(x * 1.9 + seed, y * 1.9, z * 1.9)) * 1.5 + math.abs(noise(x * 3.9, y * 3.9 + seed, z * 3.9)) * 0.8, 0, 1)
	end
	local tiras = {}
	for i = 0, 15 do -- gomos de polo a polo
		local function spot(a: number, h: number): (Vector3, number)
			local b = h * math.pi
			local at = Vector3.new(math.sin(b) * math.cos(a), math.cos(b), math.sin(b) * math.sin(a))
			local k = lump(at.X, at.Y, at.Z)
			return at * 0.5 * (0.6 + 0.4 * k), k
		end
		local left, right = i / 16 * TAU, (i + 1) / 16 * TAU
		table.insert(tiras, {
			lados = 2, linhas = 14,
			linha = function(h: number)
				local a, b, middle = (spot(left, h)), (spot(right, h)), (spot((left + right) / 2, h))
				return (a + b) / 2, (b - a) / 2, middle - (a + b) / 2
			end,
			cor = function(f: number, h: number)
				local _, k = spot(left + (right - left) * f, h)
				return calor(cores, 0.86 - 0.8 * k)
			end,
		})
	end
	return tiras
end
-- lasca de fogo que voa: uma folha torcida
local function petala(cores: { Color3 }): { Tira }
	return { {
		lados = 2, linhas = 7,
		linha = function(h: number)
			local a = h * 1.5 - 0.7
			local fat = 0.2 * math.sin(h ^ 0.7 * math.pi)
			return Vector3.new(0.12 * math.sin(h * 3), h * 0.96 - 0.48, 0.1 * math.sin(h * 5)), Vector3.new(math.cos(a), 0, math.sin(a)) * fat, Vector3.new(-math.sin(a), 0, math.cos(a)) * fat * 0.5
		end,
		cor = function(f: number, h: number)
			return calor(cores, 0.16 + 0.62 * h + 0.3 * math.abs(f * 2 - 1))
		end,
	} }
end

local function buildAll()
	for i = 1, 3 do
		buildViva("chama" .. i, i, chama(2 + i, CALOR.brasa))
	end
	buildViva("bola1", -1, bolaDeFogo(3, CALOR.brasa))
	buildViva("bola2", -1, bolaDeFogo(8, CALOR.brasa))
	buildViva("petala", -1, petala(CALOR.brasa))
	local Ave = require(script.Parent:WaitForChild("VFX"):WaitForChild("AveFenix") :: ModuleScript) :: any
	buildViva("fenix_asas", 0, Ave.asas)
	buildViva("fenix_corpo", 1, Ave.corpo)
	-- meia-lua no chao, borda de fora mais alta; u segue o arco
	build("arco", 40, 4, Vector2.new(-0.9, 0), function(f, g)
		local width = 0.17 * math.sin(f ^ 1.5 * math.pi)
		local radius = 0.5 - width * (1 - g)
		local angle = f * 4.4
		return { at = Vector3.new(math.cos(angle) * radius, g * width * 2.6 - 0.22, math.sin(angle) * radius), uv = Vector2.new(f, g), alpha = smooth(f / 0.3) * smooth((1 - f) / 0.12) }
	end)
	-- meia-lua inteira de um corte: a ponta fica no fim do arco. Duas, espelhadas, porque a borda de fora sempre sobe
	for _, side in { "E", "D", "CurtoE", "CurtoD" } do
		local short = #side > 1
		build("talho" .. side, if short then 28 else 48, 5, Vector2.zero, function(f, g)
			local width = (if short then 0.2 else 0.25) * math.sin(f ^ 1.35 * math.pi) ^ 0.85
			local radius, angle = 0.5 - width * (1 - g), f * (if short then Energia.TALHO_CURTO else Energia.TALHO)
			local rise = (g * width * 0.8 - 0.1) * (if side:sub(-1) == "E" then -1 else 1)
			return { at = Vector3.new(math.cos(angle) * radius, rise, math.sin(angle) * radius), uv = Vector2.new(f, g), alpha = 1 }
		end)
	end
	-- fita que sai do centro e se abre
	build("espiral", 64, 4, Vector2.new(-0.7, 0), function(f, g)
		local width = 0.19 * math.sin(f ^ 0.9 * math.pi)
		local radius = 0.04 + 0.46 * f - width * (1 - g) * 0.8
		local angle = f * TAU * 1.55
		return { at = Vector3.new(math.cos(angle) * radius, g * width * 1.5 - 0.3, math.sin(angle) * radius), uv = Vector2.new(f * 2, g), alpha = smooth(f / 0.15) * smooth((1 - f) / 0.2) }
	end)
	-- tubo ao longo de -Z: comeca em ponta, engrossa e abre no fim
	build("tubo", 16, 16, Vector2.new(-2.6, 0.35), function(g, f)
		local angle = g * TAU
		local radius = 0.5 * smooth(f / 0.3 + 0.08) * (1 - 0.3 * smooth((f - 0.72) / 0.28))
		return { at = Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, 0.5 - f), uv = Vector2.new(f * 2, g * 2 + f * 0.6), alpha = smooth(f / 0.06) * smooth((1 - f) / 0.3) }
	end)
	-- funil em pe, com os fios subindo em helice
	build("funil", 28, 12, Vector2.new(-1.3, 0.5), function(g, f)
		local angle = g * TAU
		local radius = 0.17 + 0.33 * f ^ 1.5
		return { at = Vector3.new(math.cos(angle) * radius, f - 0.5, math.sin(angle) * radius), uv = Vector2.new(g * 2 + f * 0.9, f * 1.2), alpha = smooth(f / 0.12) * smooth((1 - f) / 0.5) }
	end)
	-- tromba d'agua: funil inteiro com tres gomos torcidos, que aparecem quando ele gira
	build("tromba", 42, 18, Vector2.new(-0.9, 0.5), function(g, f)
		local angle = g * TAU
		local radius = (0.15 + 0.31 * f ^ 1.3) * (1 + 0.085 * math.sin(angle * 3 - f * 11))
		return { at = Vector3.new(math.cos(angle) * radius, f - 0.5, math.sin(angle) * radius), uv = Vector2.new(g * 3 + f * 1.3, f * 1.5), alpha = smooth(f / 0.05) * smooth((1 - f) / 0.22) }
	end)
	-- coroa: tigela sem fundo que abre para cima
	build("coroa", 40, 8, Vector2.zero, function(g, f)
		local radius = 0.3 + 0.2 * f ^ 1.7
		return { at = Vector3.new(math.cos(g * TAU) * radius, f - 0.5, math.sin(g * TAU) * radius), uv = Vector2.new(g, f), alpha = 1 }
	end)
	-- quadrado em pe (estouro, estrela) ou deitado (anel)
	build("plano", 1, 1, Vector2.zero, function(f, g)
		return { at = Vector3.new(f - 0.5, 0.5 - g, 0), uv = Vector2.new(f, g), alpha = 1 }
	end)
	-- bola do planeta, e o disco dos aneis em volta dela
	build("planeta", 36, 20, Vector2.new(0.04, 0), function(f, g)
		local x, y, z = esfera(f, g)
		return { at = Vector3.new(x, y, z) * 0.5, uv = Vector2.new(f, g), alpha = 1 }
	end)
	for k = 1, 2 do -- as duas metades da mesma bola (x > 0 e x < 0, de frente), para quando ela se parte
		build("meia" .. k, 18, 20, Vector2.zero, function(f, g)
			local u = (k - 1) * 0.5 + f * 0.5
			local x, y, z = esfera(u, g)
			return { at = Vector3.new(z, y, -x) * 0.5, uv = Vector2.new(u, g), alpha = 1 }
		end)
	end
	build("disco", 48, 1, Vector2.zero, function(f, g)
		local radius = 0.3 + 0.2 * g
		return { at = Vector3.new(math.cos(f * TAU) * radius, 0, math.sin(f * TAU) * radius), uv = Vector2.new(g, f), alpha = 1 }
	end)
	-- elo de corrente, comprido em Z; sem textura, pintado pela cor da peca
	build("elo", 16, 6, Vector2.zero, function(f, g)
		local a, b = f * TAU, g * TAU
		local out = Vector3.new(0, math.sin(a), math.cos(a))
		local path = Vector3.new(0, out.Y * 0.36, out.Z * 0.42)
		return { at = path + out * math.cos(b) * 0.08 + Vector3.xAxis * math.sin(b) * 0.16, uv = Vector2.new(f, g), alpha = 1 }
	end)
	-- tambor: barrica deitada em Z, com um aro saltado em cada boca (as peles sao planos a parte)
	build("tambor", 24, 10, Vector2.zero, function(f, g)
		local from = math.abs(g - 0.5) * 2
		local radius = if from > 0.75 then 0.5 else 0.4 + 0.07 * (1 - from * from)
		return { at = Vector3.new(math.cos(f * TAU) * radius, math.sin(f * TAU) * radius, g - 0.5), uv = Vector2.new(f, g), alpha = 1 }
	end)
	-- bigorna: fatias da base ao topo { altura, para tras, para a frente, meia largura }; o chifre aponta para +X
	local SLICES = { { -0.5, 0.33, 0.33, 0.24 }, { -0.3, 0.33, 0.33, 0.24 }, { -0.26, 0.28, 0.28, 0.2 }, { -0.1, 0.19, 0.17, 0.13 }, { 0.08, 0.2, 0.18, 0.13 }, { 0.16, 0.34, 0.3, 0.19 }, { 0.2, 0.4, 0.36, 0.2 }, { 0.38, 0.41, 0.46, 0.2 }, { 0.46, 0.41, 0.5, 0.2 }, { 0.5, 0.39, 0.48, 0.18 }, { 0.5, 0.39, 0.48, 0.18 }, { 0.5, 0, 0, 0 } } -- a borda de cima repetida deixa a mesa com quina viva
	build("bigorna", 32, #SLICES - 1, Vector2.zero, function(f, g)
		local slice = SLICES[math.floor(g * (#SLICES - 1) + 0.5) + 1]
		local c, s = math.cos(f * TAU), math.sin(f * TAU)
		local long, wide = math.abs(c) ^ 0.35, math.abs(s) ^ 0.35 -- cantos quase retos
		if c > 0 and slice[1] > 0.1 then
			long, wide = math.abs(c) ^ 0.8, math.abs(s) ^ 0.8 -- o chifre termina em ponta
		end
		return { at = Vector3.new((if c > 0 then slice[3] else -slice[2]) * long, slice[1], (if s > 0 then 1 else -1) * slice[4] * wide), uv = Vector2.new(f, g), alpha = 1 }
	end)
	-- onda do mar, que avanca para -Z: um perfil que sobe por tras, passa pela crista e se enrola; baixa nas pontas, que ficam para tras
	local PROFILE = { { 0.5, -0.5 }, { 0.28, -0.36 }, { 0.1, -0.04 }, { -0.03, 0.27 }, { -0.17, 0.46 }, { -0.33, 0.47 }, { -0.45, 0.32 }, { -0.5, 0.12 }, { -0.43, -0.05 } }
	local function roll(f: number, g: number): Vector3
		local at = g * (#PROFILE - 1)
		local i = math.min(math.floor(at), #PROFILE - 2)
		local t, a, b = at - i, PROFILE[i + 1], PROFILE[i + 2]
		local p, q = PROFILE[math.max(1, i)], PROFILE[math.min(#PROFILE, i + 3)]
		local list = {}
		for k = 1, 2 do
			list[k] = 0.5 * (2 * a[k] + (b[k] - p[k]) * t + (2 * p[k] - 5 * a[k] + 4 * b[k] - q[k]) * t * t + (3 * a[k] - p[k] - 3 * b[k] + q[k]) * t * t * t)
		end
		local middle = smooth(math.min(f, 1 - f) * 2.6)
		local high = (0.26 + 0.74 * middle) * (0.88 + 0.24 * noise(f * 5, 2.4))
		return Vector3.new(f - 0.5, clamp((list[2] + 0.5) * high - 0.5, -0.5, 0.5), clamp(list[1] * 0.8 - 0.1 + 0.2 * (1 - middle), -0.5, 0.5))
	end
	for name, repeats in { vaga = Vector2.one, vagaCorre = Vector2.new(1, 1.3) } do
		build(name, 30, 16, if name == "vaga" then Vector2.zero else Vector2.new(0, -1.5), function(f, g)
			return { at = roll(f, g), uv = Vector2.new(f, g) * repeats, alpha = smooth(math.min(f, 1 - f) / 0.08) * smooth(g / 0.1) }
		end)
	end
	-- asas da fenix, cada uma em duas partes que dobram no meio; E e D sao espelhadas. A da ponta se curva para cima
	for _, side in { "E", "D" } do
		local s = if side == "D" then 1 else -1
		for half = 1, 2 do
			build("asa" .. half .. side, 10, 8, Vector2.zero, function(f, g)
				local arch = (1.5 * g * (1 - g) - 0.16 - 0.2 * g) * (if half == 1 then 1 else 1 - 0.5 * f)
				return { at = Vector3.new((f - 0.5) * s, arch + (if half == 1 then 0 else 0.34 * f * f), g - 0.5), uv = Vector2.new((half - 1 + f) / 2, g), alpha = 1 }
			end)
		end
	end
	-- corpo da fenix, da cauda ao bico: { z, altura, meia largura, meia altura }
	local BIRD = { { 0.5, 0.02, 0.004, 0.004 }, { 0.4, 0.01, 0.05, 0.035 }, { 0.2, -0.02, 0.1, 0.085 }, { 0.02, -0.02, 0.125, 0.115 }, { -0.12, 0.02, 0.1, 0.1 }, { -0.22, 0.09, 0.06, 0.07 }, { -0.3, 0.155, 0.045, 0.055 }, { -0.36, 0.19, 0.05, 0.055 }, { -0.405, 0.19, 0.046, 0.048 }, { -0.435, 0.18, 0.026, 0.03 }, { -0.475, 0.16, 0.014, 0.018 }, { -0.5, 0.128, 0.002, 0.003 } }
	build("ave", 16, (#BIRD - 1) * 2, Vector2.zero, function(f, g)
		local at = g * (#BIRD - 1)
		local i = math.min(math.floor(at), #BIRD - 2)
		local a, b, t = BIRD[i + 1], BIRD[i + 2], at - i
		local c, s = math.cos(f * TAU), math.sin(f * TAU)
		return { at = Vector3.new(c * (a[3] + (b[3] - a[3]) * t), a[2] + (b[2] - a[2]) * t + s * (a[4] + (b[4] - a[4]) * t), a[1] + (b[1] - a[1]) * t), uv = Vector2.new(f, g), alpha = 1 }
	end)
	-- o tubarao do tridente, da cauda ao focinho: { z, meia largura, altura acima e abaixo do eixo }. Todas as partes dele usam os mesmos eixos
	local SHARK = { { 0.5, 0.006, 0.012, 0.012 }, { 0.43, 0.02, 0.028, 0.024 }, { 0.32, 0.045, 0.054, 0.05 }, { 0.2, 0.078, 0.088, 0.08 }, { 0.08, 0.104, 0.118, 0.108 }, { -0.04, 0.118, 0.128, 0.118 }, { -0.14, 0.117, 0.12, 0.11 }, { -0.24, 0.106, 0.104, 0.092 }, { -0.32, 0.092, 0.086, 0.07 }, { -0.4, 0.072, 0.064, 0.05 }, { -0.45, 0.052, 0.046, 0.036 }, { -0.485, 0.028, 0.025, 0.02 }, { -0.5, 0.002, 0.002, 0.002 } }
	local function girth(z: number): (number, number, number)
		local i = 1
		while i < #SHARK - 1 and z < SHARK[i + 1][1] do
			i += 1
		end
		local a, b = SHARK[i], SHARK[i + 1]
		local t = clamp((a[1] - z) / (a[1] - b[1]), 0, 1)
		return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t
	end
	local function hide(z: number, f: number, slim: number): Ponto
		local w, high, low = girth(z)
		local c, s = math.cos(f * TAU), math.sin(f * TAU)
		local y = s * (if s > 0 then high else low)
		if s < 0 then -- debaixo da cabeca, o ceu da boca
			local open = smooth((-z - 0.215) / 0.03) * (1 - smooth((-z - 0.425) / 0.02))
			y += (-0.016 + 0.034 * (1 - c * c) - y) * open
		end
		return { at = Vector3.new(c * w, y, z) * Vector3.new(slim, slim, 1), uv = Vector2.new(f, 0.5 - z), alpha = 1 }
	end
	build("tubarao", 24, 34, Vector2.zero, function(f, g)
		return hide(0.1 - 0.6 * g, f, 1)
	end)
	build("rabo", 18, 12, Vector2.zero, function(f, g)
		return hide(0.5 - 0.46 * g, f, 0.985)
	end)
	build("mandibula", 20, 10, Vector2.zero, function(f, g)
		local z = -0.19 - 0.24 * g
		local c, s = math.cos(f * TAU), math.sin(f * TAU)
		local round = math.sqrt(math.max(0, 1 - g ^ 5))
		local w = girth(z) * 0.95 * round
		local y = -0.03 + (if s > 0 then -0.016 * s else s * (0.075 - 0.04 * g) * round)
		return { at = Vector3.new(c * w, y, z), uv = if s > 0 then Vector2.new(0.52 + f * 0.9, 0.76 + 0.13 * g) else Vector2.new(0.65 + 0.2 * (f - 0.5), 0.3 + 0.16 * g), alpha = 1 }
	end)
	build("dentes", 26, 1, Vector2.zero, function(f, g) -- a fileira de cima; a de baixo e a mesma, virada
		local a = f * math.pi
		return { at = Vector3.new(math.cos(a) * (0.088 - 0.006 * g), -0.012 - 0.042 * g, -0.225 - math.sin(a) * (0.196 - 0.008 * g)), uv = Vector2.new(f, g), alpha = 1 }
	end)
	-- barbatana: raiz em baixo, frente para -Z, inclinada para tras
	build("barbatana", 14, 8, Vector2.zero, function(f, g)
		local along = 0.5 - 0.5 * math.cos(f * TAU)
		local front, rear = -0.5 + 0.94 * g ^ 1.35, 0.3 + 0.2 * g ^ 2.2 - 0.12 * math.sin(g * math.pi)
		return { at = Vector3.new(0.5 * math.sin(f * TAU) * (1 - 0.85 * g), g - 0.5, front + (math.max(rear, front + 0.03) - front) * along), uv = Vector2.new(along, g), alpha = 1 }
	end)
	-- fantasma: capuz, ombros e a barra que fica para tras; o rosto olha para -Z
	local SHROUD = { { 0, 0.004 }, { 0.03, 0.07 }, { 0.09, 0.125 }, { 0.17, 0.152 }, { 0.25, 0.142 }, { 0.32, 0.128 }, { 0.4, 0.168 }, { 0.48, 0.18 }, { 0.62, 0.16 }, { 0.8, 0.145 }, { 1, 0.19 } }
	build("fantasma", 30, 26, Vector2.zero, function(f, g)
		local i = 1
		while i < #SHROUD - 1 and g > SHROUD[i + 1][1] do
			i += 1
		end
		local a, b = SHROUD[i], SHROUD[i + 1]
		local wide = a[2] + (b[2] - a[2]) * smooth((g - a[1]) / (b[1] - a[1]))
		local turn = f * TAU
		local c, s = math.cos(turn), math.sin(turn)
		local wave = 1 + 0.5 * noise(c * 2.4, s * 2.4, g * 2) * smooth((g - 0.35) / 0.5)
		local back = 0.42 * math.max(0, g - 0.34) ^ 1.5
		return { at = Vector3.new(s * wide * wave, 0.5 - g + 0.07 * noise(c * 3 + 7, s * 3, 1) * g ^ 4, c * wide * 0.86 * wave - 0.1 + back), uv = Vector2.new(f, g), alpha = 1 }
	end)
	-- floco de nuvem: uma bola coberta de gomos
	build("nuvem", 34, 20, Vector2.zero, function(f, g)
		local x, y, z = esfera(f, g)
		local puff = math.abs(noise(x * 1.9 + 3, y * 1.9, z * 1.9)) * 1.5 + math.abs(noise(x * 3.8, y * 3.8 + 8, z * 3.8)) * 0.7
		return { at = Vector3.new(x, y, z) * 0.5 * clamp(0.62 + 0.38 * puff, 0.4, 1), uv = Vector2.new(f, g), alpha = 1 }
	end)
	for k = 1, BOLT_MESHES do
		-- comprimento em -Z, largura em Y. Cada malha pula de uma forma para outra do atlas, e o raio treme
		build("raio" .. k, 1, 1, Vector2.zero, function(f, g)
			return { at = Vector3.new(0, 0.5 - g, 0.5 - f), uv = Vector2.new(f, g / BOLTS), alpha = 1 }
		end, k * 3)
	end
end

-- Uso ---------------------------------------------------------------------

-- O motor esquece a textura transparente quando a ultima peca que a usa some, e ela nunca mais e desenhada. Uma peca invisivel
-- de cada textura fica sempre viva, longe de tudo, para isso nao acontecer.
local vivas: Folder? = nil
local function manter()
	local folder = vivas or Instance.new("Folder")
	vivas, folder.Name = folder, "TexturasVivas"
	for name, content in texturas do
		if not folder:FindFirstChild(name) then
			local part = malhas.plano.part:Clone()
			part.Name, part.TextureContent = name, content
			part.Size, part.CFrame = Vector3.one * 0.05, CFrame.new(0, -400, 0)
			part.Parent = folder
		end
	end
	folder.Parent = workspace
end

local started = false
-- Prepara tudo uma vez por partida. Ate terminar (ou se a API estiver desligada), os efeitos saem sem a textura.
function Energia.preparar()
	if started then
		return
	end
	started = true
	local ok, problem = pcall(function()
		buildAll()
		local bolts = makeBolts()
		for _, name in { "eclipse", "fio", "vortice", "sombra", "ruina", "brasa", "selo", "lamina", "alma", "astral", "trovao" } do
			local palette = PALETAS[name]
			texturas["fita_" .. name] = paint(512, 128, palette, fita)
			texturas["tubo_" .. name] = paint(256, 256, palette, tubo)
			texturas["raio_" .. name] = paint(512, 512, palette, bolts)
			texturas["estouro_" .. name] = paint(256, 256, palette, estouro)
		end
		for _, name in { "eclipse", "fio", "vortice", "ruina", "brasa", "selo", "lamina", "alma", "astral", "trovao" } do
			texturas["estrela_" .. name] = paint(128, 128, PALETAS[name], estrela)
		end
		for _, name in { "vortice", "fio", "ruina", "lamina", "selo", "brasa", "breu", "trovao" } do
			for stage = 0, 2 do
				texturas["rasgo" .. stage .. "_" .. name] = paint(384, 96, PALETAS[name], rasgo(stage))
			end
		end
		for _, name in { "vortice", "fio", "ruina", "lamina", "selo", "brasa", "eclipse" } do
			texturas["risco_" .. name] = paint(256, 64, PALETAS[name], risco)
		end
		texturas.anel_fumaca = paint(512, 512, PALETAS.fumaca, anel)
		for k = 0, 4 do
			texturas["fase_" .. k] = paint(128, 128, PALETAS.luar, fase(k))
		end
		texturas.silhueta = paint(128, 192, PALETAS.sombra, silhueta)
		texturas.corte_lua = paint(256, 256, PALETAS.luar, minguante)
		texturas.brilho_lua, texturas.brilho_sombra = paint(128, 128, PALETAS.luar, brilho), paint(128, 128, PALETAS.sombra, brilho)
		texturas.brilho_brasa, texturas.labareda = paint(128, 128, PALETAS.brasa, brilho), paint(192, 256, PALETAS.brasa, labareda)
		texturas.raio_temporal, texturas.tubo_temporal = paint(512, 512, PALETAS.temporal, bolts), paint(256, 256, PALETAS.temporal, tubo)
		texturas.fita_temporal = paint(512, 128, PALETAS.temporal, fita)
		texturas.brilho_temporal, texturas.estouro_temporal = paint(128, 128, PALETAS.temporal, brilho), paint(256, 256, PALETAS.temporal, estouro)
		texturas.brilho_trovao, texturas.onda_trovao = paint(128, 128, PALETAS.trovao, brilho), paint(384, 384, PALETAS.trovao, onda)
		texturas.pele_0, texturas.pele_1, texturas.casco = paint(192, 192, PALETAS.tambor, pele(false)), paint(192, 192, PALETAS.trovao, pele(true)), paint(384, 96, PALETAS.tambor, casco)
		manter()
	end)
	Energia.pronta = ok
	if not ok then
		warn("Energia: texturas indisponiveis, efeitos simplificados:", problem)
		return
	end
	for i = 1, 2 do
		buildViva("alma" .. i, i, chama(6 + i, CALOR.alma))
		buildViva("frio" .. i, i, chama(4 + i, CALOR.frio))
	end
	buildViva("petala_alma", -1, petala(CALOR.alma))
	buildViva("petala_frio", -1, petala(CALOR.frio))
	local Corpo = require(script.Parent:WaitForChild("VFX"):WaitForChild("CorpoSombra") :: ModuleScript) :: any
	for name, item in Corpo.malhas do
		buildViva("sombra_" .. name, item.vez, item.tiras, not item.neon)
	end
	for i = 1, 2 do -- fogo negro
		buildViva("negro" .. i, i, chama(9 + i, CALOR.negro), true)
	end
	buildViva("petala_negra", -1, petala(CALOR.negro), true)
	local Formas = require(script.Parent:WaitForChild("VFX"):WaitForChild("FormasAura") :: ModuleScript) :: any
	for name, item in Formas.malhas do
		buildViva("aura_" .. name, item.vez, item.tiras)
	end
	-- a agua so e de quem veste a Mare Funda: nao atrasa os golpes de todos
	texturas.vaga_corpo, texturas.vaga_fios, texturas.vaga_espuma = paint(256, 128, PALETAS.mare, vagaCorpo), paint(256, 192, PALETAS.mare, vagaFios), paint(512, 256, PALETAS.mare, vagaEspuma)
	texturas.rastro_mare, texturas.respingo_mare = paint(256, 256, PALETAS.mare, rastro), paint(192, 256, PALETAS.mare, respingo())
	texturas.fita_mare, texturas.brilho_mare = paint(512, 128, PALETAS.mare, fita), paint(128, 128, PALETAS.mare, brilho)
	texturas.fita_seiva = paint(512, 128, PALETAS.seiva, fita)
	manter()
	-- o tridente Mare Alta corta, fura e gira com ela
	texturas.tubo_mare, texturas.estrela_mare, texturas.estouro_mare = paint(256, 256, PALETAS.mare, tubo), paint(128, 128, PALETAS.mare, estrela), paint(256, 256, PALETAS.mare, estouro)
	for stage = 0, 2 do
		texturas["rasgo" .. stage .. "_mare"] = paint(384, 96, PALETAS.mare, rasgo(stage))
	end
	texturas.risco_mare, texturas.correnteza = paint(256, 64, PALETAS.mare, risco), paint(256, 256, PALETAS.mare, correnteza)
	texturas.coroa, texturas.redemoinho = paint(512, 192, PALETAS.mare, coroa), paint(384, 384, PALETAS.mare, redemoinho)
	texturas.tubarao, texturas.nadadeira = paint(256, 384, PALETAS.mare, couroMar), paint(96, 128, PALETAS.mare, nadadeira)
	texturas.fantasma = paint(256, 192, PALETAS.fantasma, fantasma)
	texturas.labareda_alma, texturas.brilho_alma, texturas.risco_alma = paint(192, 256, PALETAS.alma, labareda), paint(128, 128, PALETAS.alma, brilho), paint(256, 64, PALETAS.alma, risco)
	texturas.dentes, texturas.bolha = paint(384, 32, PALETAS.mare, dentes), paint(256, 256, PALETAS.mare, bolha)
	manter()
	-- os planetas so aparecem em habilidades finais: ficam por ultimo
	for name, fn in { planeta_mar = mar, planeta_gas = gas, planeta_lua = lua(), planeta_lunar = lua(), planeta_lava = lava } do
		texturas[name] = paint(384, 192, PALETAS[name], fn)
	end
	texturas.aneis = paint(256, 32, PALETAS.aneis, aneis)
	texturas.ferro = paint(256, 128, PALETAS.ferro, ferro)
	texturas.acrecao, texturas.horizonte = paint(128, 256, PALETAS.astral, acrecao), paint(256, 256, PALETAS.astral, horizonte)
	texturas.nuvem, texturas.nuvem_acesa = paint(256, 128, PALETAS.tormenta, tormenta(false)), paint(256, 128, PALETAS.tormenta_acesa, tormenta(true))
	texturas.asa_fenix, texturas.peito_fenix = paint(512, 320, PALETAS.fenix, asaFenix), paint(192, 256, PALETAS.fenix, peitoFenix)
	texturas.sol, texturas.corona_1, texturas.corona_2 = paint(512, 256, PALETAS.sol, sol), paint(320, 320, PALETAS.sol, corona(2)), paint(320, 320, PALETAS.sol, corona(9))
	manter()
end

-- A textura so corre nas malhas que tem alguma peca em cena.
local alive = 0
local flowing: RBXScriptConnection? = nil
local function track(part: MeshPart, malha: Malha)
	alive += 1
	malha.emCena += 1
	part.Destroying:Once(function()
		alive -= 1
		malha.emCena -= 1
		if alive == 0 and flowing then
			flowing:Disconnect()
			flowing = nil
		end
	end)
	if flowing then
		return
	end
	local start, lastFrame = os.clock(), -1
	local turn = 0
	flowing = RunService.PreRender:Connect(function()
		local t = os.clock() - start
		local frame = math.floor(t / FLICKER)
		turn += 1
		for _, item in malhas do
			local viva = item.viva
			if viva and item.emCena > 0 and (turn + viva.vez) % 2 == 0 then -- metade das malhas em cada quadro
				local mesh, ids = item.mesh, viva.ids
				pontos(viva.tiras, t, function(k, at)
					mesh:SetPosition(ids[k], at)
				end)
			end
			if item.emCena > 0 and (item.flow ~= Vector2.zero or (item.salto and frame ~= lastFrame)) then
				local shift = item.flow * t
				shift = Vector2.new(shift.X % 1, if item.salto then (item.salto + frame * 3) % BOLTS / BOLTS else shift.Y % 1)
				for _, entry in item.uvs do
					item.mesh:SetUV(entry.id, entry.uv + shift)
				end
			end
		end
		lastFrame = frame
	end)
end

-- Peca texturizada, invisivel ate receber alpha(). Exemplo: peca(ancora, "arco", "fita_vortice").
function Energia.peca(parent: Instance, mesh: string, texture: string): MeshPart?
	if not Energia.pronta or not texturas[texture] then
		return nil
	end
	local part = malhas[mesh].part:Clone()
	part.TextureContent = texturas[texture]
	track(part, malhas[mesh])
	part.Parent = parent
	return part
end

-- Peca que brilha sozinha: "chama1" a "chama3", "alma1" e "alma2", "bola1" e "bola2", "petala" (ver VFX.Fogo) e as duas da fenix.
function Energia.viva(parent: Instance, mesh: string): MeshPart?
	local malha = malhas[mesh]
	if not malha then
		return nil
	end
	local part = malha.part:Clone()
	track(part, malha)
	part.Parent = parent
	return part
end

-- Troca a pintura de uma peca que ja esta em cena (as etapas de um corte que se desfaz).
function Energia.trocar(part: MeshPart?, texture: string)
	if part and texturas[texture] then
		part.TextureContent = texturas[texture]
	end
end

-- 0 = invisivel. O maximo fica abaixo de 1: peca opaca perde a transparencia da textura.
function Energia.alpha(part: MeshPart, value: number)
	part.Transparency = 1 - clamp(value, 0, 0.98)
end

-- Vira um plano para a camera, girado `roll` radianos.
function Energia.encarar(part: MeshPart, position: Vector3, size: number, roll: number)
	local camera = workspace.CurrentCamera
	if camera then
		part.Size = Vector3.new(size, size, 0.05)
		part.CFrame = camera.CFrame.Rotation * CFrame.Angles(0, 0, roll) + position
	end
end

-- Raio com detalhe, que treme sozinho.
-- A tinta escura que vai por baixo de cada cor: azul fundo sob o amarelo do trovao e sob a agua, roxo quase preto sob as outras
function Energia.escura(palette: string): string
	return if palette == "trovao" or palette == "mare" then "temporal" else "sombra"
end

function Energia.raio(parent: Instance, palette: string): MeshPart?
	return Energia.peca(parent, "raio" .. math.random(1, BOLT_MESHES), "raio_" .. palette)
end

-- Elo de corrente aceso.
function Energia.elo(parent: Instance, color: Color3): MeshPart?
	if not Energia.pronta then
		return nil
	end
	local part = malhas.elo.part:Clone()
	part.Color, part.Material = color, Enum.Material.Neon
	part.Parent = parent
	return part
end

-- Estica o raio entre dois pontos do mundo. flatNormal deita o raio num plano (rachadura no chao).
function Energia.esticar(part: MeshPart?, from: Vector3, to: Vector3, width: number, value: number, flatNormal: Vector3?)
	local camera = workspace.CurrentCamera
	local length = (to - from).Magnitude
	if not part then
		return
	elseif not camera or length < 0.05 or value < 0.01 then
		part.Transparency = 1
		return
	end
	local middle = (from + to) / 2
	local up = (to - from):Cross(flatNormal or (camera.CFrame.Position - middle))
	part.Size = Vector3.new(0.05, width, length)
	if up.Magnitude > 1e-3 then
		part.CFrame = CFrame.lookAt(middle, to, up)
	end
	Energia.alpha(part, value)
end

return Energia
