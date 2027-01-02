--!strict
-- As formas da aura, so geometria: linguas que fecham em volta do corpo, fitas em helice, raios que sobem, linhas com agulha, luas e
-- folhas, e o circulo aceso no chao. Sao brancas: quem da a cor e a peca (VFX.Aura). Cada ponto tem a propria opacidade, entao as
-- pontas somem no ar. Energia monta uma malha de cada, com o nome "aura_<forma>".
-- No cubo da malha, Y vai do chao (-0.5) ao alto (0.5) e o corpo fica no meio, livre.
-- Destino: ReplicatedStorage.VFX

local V = Vector3.new
local TAU, PI = math.pi * 2, math.pi
local sin, cos = math.sin, math.cos

type Tira = { lados: number, linhas: number, linha: (number, number) -> (Vector3, Vector3, Vector3), cor: (number, number) -> (Color3, number?) }
type Malha = { vez: number, tiras: { Tira } }

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function gray(k: number): Color3
	k = math.clamp(k, 0, 1)
	return Color3.new(k, k, k)
end
local random = Random.new(41)
local function rnd(a: number, b: number): number
	return random:NextNumber(a, b)
end
local malhas: { [string]: Malha } = {}

-- Linguas: uma roda de chamas que nascem nos pes, abrem na altura da cintura e fecham acima da cabeca; farrapos se soltam delas
local linguas: { Tira } = {}
for i = 1, 20 do
	local turn, phase = i / 20 * TAU + rnd(-0.14, 0.14), rnd(0, TAU)
	local tall = if i % 4 == 0 then rnd(0.72, 0.94) elseif i % 4 == 2 then rnd(0.44, 0.62) else rnd(0.2, 0.34)
	local far, wide, twist = rnd(0.3, 0.37), rnd(0.044, 0.07) * (0.7 + 0.5 * tall), rnd(0.3, 1.1)
	table.insert(linguas, {
		lados = 2, linhas = 10,
		linha = function(h: number, t: number)
			local w = t * 7.4 - h * 6 * tall + phase
			local up = h * tall * (0.84 + 0.16 * sin(t * 4.3 + phase * 2))
			local r = far * (1 + 0.35 * sin(up * 3.6)) * (1 - 0.82 * up * up) + 0.05 * h * sin(w)
			local a = turn + twist * up + 0.24 * h * cos(w * 0.8)
			local c, s = cos(a), sin(a)
			local fat = wide * (1 - h) ^ 1.05 * (0.5 + 2.5 * h) * (1 + 0.34 * sin(h * 11 - t * 10 + phase))
			return V(c * r, up - 0.5, s * r), V(-s, 0, c) * fat, V(c, 0, s) * fat * 0.45
		end,
		cor = function(f: number, h: number)
			local stem = 1 - math.abs(f * 2 - 1)
			return gray(0.5 + 0.42 * stem + 0.3 * (1 - h)), smooth(h / 0.1) * (1 - h) ^ 0.9 * (0.34 + 0.6 * stem)
		end,
	})
end
for i = 1, 9 do -- farrapos
	local turn, start, far = rnd(0, TAU), i / 9, rnd(0.2, 0.36)
	table.insert(linguas, {
		lados = 2, linhas = 4,
		linha = function(h: number, t: number)
			local u = (t * 0.62 + start) % 1
			local k = sin(u * PI)
			local a = turn + u * 1.1 + 0.3 * sin(u * 8 + turn)
			local r = far * (1 - 0.6 * u * u)
			local fat = 0.022 * k * sin(math.min(1, h + 0.04) * PI)
			return V(cos(a) * r, -0.3 + 0.76 * u + (h - 0.5) * 0.13 * k, sin(a) * r), V(-sin(a), 0, cos(a)) * fat, V(cos(a), 0, sin(a)) * fat * 0.5
		end,
		cor = function(_f: number, h: number)
			return gray(0.95 - 0.2 * h), 0.8
		end,
	})
end
malhas.linguas = { vez = 0, tiras = linguas }

-- Fitas: tres voltas largas que sobem girando, com a crista mais clara, e gotas em volta
local fitas: { Tira } = {}
for i = 1, 4 do
	local turn, start, way = i / 4 * TAU, i / 4, if i == 4 then -1 else 1
	local far, wide = if i == 4 then 0.47 else rnd(0.36, 0.42), if i == 4 then 0.02 else rnd(0.042, 0.06)
	table.insert(fitas, {
		lados = 2, linhas = 22,
		linha = function(h: number, t: number)
			local u = (t * 0.16 + start) % 1 -- nasce embaixo, sobe e se desfaz no alto
			local life = smooth(u / 0.2) * smooth((1 - u) / 0.3)
			local a = turn + way * (h * 4.4 + t * 2.3)
			local r = far * (1 - 0.22 * u) + 0.02 * sin(h * 9 - t * 6)
			local c, s = cos(a), sin(a)
			local fat = wide * life * sin(h * PI) ^ 0.8 * (1 + 0.25 * sin(h * 13 - t * 7))
			return V(c * r, -0.46 + 0.62 * u + 0.2 * h + 0.018 * sin(h * 8 - t * 5), s * r), V(c * 0.35, 1, s * 0.35) * fat, V(c, 0, s) * fat * 0.6
		end,
		cor = function(f: number, h: number)
			return gray(0.42 + 0.58 * f ^ 2), sin(h * PI) ^ 0.7 * (0.34 + 0.62 * f ^ 1.5)
		end,
	})
end
for i = 1, 8 do -- gotas
	local turn, start, far = rnd(0, TAU), i / 8, rnd(0.34, 0.46)
	table.insert(fitas, {
		lados = 4, linhas = 4,
		linha = function(h: number, t: number)
			local u = (t * 0.34 + start) % 1
			local a = turn + t * 1.5
			local fat = 0.011 * sin(u * PI) * sin(math.min(0.98, h + 0.02) * PI) ^ 0.6
			return V(cos(a) * far, -0.44 + 0.7 * sin(u * PI * 0.62) + (h - 0.5) * 0.034, sin(a) * far), V(fat, 0, 0), V(0, 0, fat)
		end,
		cor = function(_f: number, h: number)
			return gray(0.7 + 0.3 * h), 0.9
		end,
	})
end
malhas.fitas = { vez = 1, tiras = fitas }

-- Raios: riscos quebrados que pulam de lugar em volta do corpo; cada um acende por um instante, com um galho
local raios: { Tira } = {}
local function dice(i: number, n: number, k: number): number
	local x = sin(i * 127.1 + n * 311.7 + k * 74.7) * 43758.5453
	return x - math.floor(x)
end
for i = 1, 9 do
	local beat, late = 3.4 + 0.5 * (i % 4), i * 0.37
	local function bolt(h: number, t: number, twig: boolean): (Vector3, Vector3, Vector3)
		local clock = t * beat + late
		local n = math.floor(clock)
		local u = clock - n
		local frame = math.floor(u * 4) -- treme quatro vezes antes de sumir
		local on = if dice(i, n, 1) < 0.62 then smooth((1 - u) / 0.45) else 0
		local a0, y0 = dice(i, n, 2) * TAU, -0.46 + 0.4 * dice(i, n, 3)
		local long, way = 0.26 + 0.34 * dice(i, n, 4), (dice(i, n, 5) - 0.5) * 2.6
		local function spot(q: number): (number, number, number)
			local j = math.floor(q * 9 + 0.5)
			local jag = if j == 0 then 0 else 1
			return a0 + way * q + jag * (dice(i * 9 + j, n, 6 + frame) - 0.5) * 0.62, y0 + long * q + jag * (dice(i * 9 + j, n, 11 + frame) - 0.5) * 0.05, 0.34 + 0.06 * (dice(i * 9 + j, n, 16 + frame) - 0.5)
		end
		local a, y, r = spot(h)
		if twig then
			local ra, ry, rr = spot(4 / 9)
			local j = math.floor(h * 4 + 0.5)
			a = ra - way * 0.3 * h - 0.5 * h + (if j == 0 then 0 else (dice(i * 7 + j, n, 21 + frame) - 0.5) * 0.3)
			y, r = ry + 0.15 * h, rr + 0.05 * h
		end
		local c, s = cos(a), sin(a)
		local fat = (if twig then 0.0055 else 0.0095) * on * (1 - 0.75 * h) * (0.8 + 0.5 * dice(i, n, 30 + frame))
		return V(c * r, y, s * r), V(-s, 0.5, c) * fat, V(c, 0, s) * fat
	end
	table.insert(raios, { lados = 3, linhas = 9, linha = function(h: number, t: number)
		return bolt(h, t, false)
	end, cor = function(_f: number, h: number)
		return gray(1 - 0.25 * h), 1 - 0.35 * h
	end })
	if i % 2 == 1 then
		table.insert(raios, { lados = 3, linhas = 4, linha = function(h: number, t: number)
			return bolt(h, t, true)
		end, cor = function(_f: number, h: number)
			return gray(0.9 - 0.3 * h), 0.9 - 0.5 * h
		end })
	end
end
malhas.raios = { vez = 0, tiras = raios }

-- Linhas: fios finos que costuram o ar em volta do corpo, cada um puxado por uma agulha
local fios: { Tira } = {}
for i = 1, 6 do
	local turn, way, far = i / 6 * TAU, if i % 2 == 0 then 1 else -1, rnd(0.33, 0.45)
	local base, wave, speed = rnd(-0.3, 0.16), rnd(0.1, 0.2), rnd(1.5, 2.1)
	local function spot(a: number, t: number): Vector3
		local r = far + 0.03 * sin(a * 3 + i)
		return V(cos(a) * r, base + wave * sin(a * 1.5 + i * 1.3 + t * 0.4), sin(a) * r)
	end
	table.insert(fios, {
		lados = 3, linhas = 26,
		linha = function(h: number, t: number)
			local a = turn + way * (t * speed + h * 4.2)
			local fat = 0.0032 * (0.35 + 0.65 * h)
			return spot(a, t), V(cos(a), 0, sin(a)) * fat, V(0, fat, 0)
		end,
		cor = function(_f: number, h: number)
			return gray(0.6 + 0.4 * h), smooth(h / 0.5)
		end,
	})
	table.insert(fios, { -- a agulha
		lados = 4, linhas = 5,
		linha = function(h: number, t: number)
			local a = turn + way * (t * speed + 4.2 + h * 0.24)
			local fat = 0.0085 * (if h < 0.25 then h / 0.25 else (1 - h) / 0.75)
			return spot(a, t), V(cos(a), 0, sin(a)) * fat, V(0, fat, 0)
		end,
		cor = function()
			return gray(1), 1
		end,
	})
end
malhas.fios = { vez = 1, tiras = fios }

-- Luas: veus lentos que sobem, e cinco minguantes que orbitam em alturas diferentes
local luas: { Tira } = {}
for i = 1, 6 do
	local turn, phase = i / 6 * TAU, rnd(0, TAU)
	local tall, far, wide = rnd(0.5, 0.88), rnd(0.28, 0.36), rnd(0.05, 0.085)
	table.insert(luas, {
		lados = 2, linhas = 10,
		linha = function(h: number, t: number)
			local w = t * 2.1 - h * 4 + phase
			local a = turn + t * 0.35 + 0.9 * h + 0.3 * h * sin(w)
			local r = far * (1 + 0.3 * sin(h * 3)) * (1 - 0.5 * h * h)
			local fat = wide * sin(math.min(1, 0.12 + h * 0.88) * PI) ^ 0.8 * (1 + 0.3 * sin(w * 1.4))
			return V(cos(a) * r, h * tall - 0.48, sin(a) * r), V(-sin(a), 0, cos(a)) * fat, V(cos(a), 0, sin(a)) * fat * 0.5
		end,
		cor = function(f: number, h: number)
			local edge = math.abs(f * 2 - 1)
			return gray(0.3 + 0.45 * edge), smooth(h / 0.15) * (1 - h) * (0.2 + 0.4 * edge)
		end,
	})
end
for i = 1, 5 do
	local turn, high, size, speed = i / 5 * TAU, -0.26 + 0.6 * ((i * 0.618) % 1), rnd(0.055, 0.085), 0.9 + 0.12 * i
	table.insert(luas, {
		lados = 3, linhas = 14,
		linha = function(h: number, t: number)
			local a = turn + t * speed
			local c, s = cos(a), sin(a)
			local at = V(c * 0.43, high + 0.03 * sin(t * 1.7 + i), s * 0.43)
			local side, b = V(-s, 0, c), (h - 0.5) * 4.1 + 0.5 * i + t * 0.8 -- a lua tambem gira em volta de si
			local out = side * cos(b) + V(0, sin(b), 0)
			local fat = 0.3 * size * sin(h * PI)
			return at + out * (size - fat), out * fat, V(c, 0, s) * fat * 0.35
		end,
		cor = function(f: number)
			return gray(if f == 0 or f == 1 then 1 else 0.7), 1
		end,
	})
end
malhas.luas = { vez = 0, tiras = luas }

-- Folhas: sobem em espiral, viradas pelo vento, com poucos talos finos entre elas
local folhas: { Tira } = {}
for i = 1, 18 do
	local turn, start, far, size, spin = rnd(0, TAU), i / 18, rnd(0.3, 0.46), rnd(0.05, 0.085), rnd(2, 4.5)
	table.insert(folhas, {
		lados = 2, linhas = 6,
		linha = function(h: number, t: number)
			local u = (t * 0.2 + start) % 1
			local k = size * smooth(u / 0.15) * smooth((1 - u) / 0.25)
			local a = turn + u * 7.5
			local c, s = cos(a), sin(a)
			local r = far * (1 - 0.35 * u)
			local dir = V(-s, 0.5, c).Unit
			local tip = t * spin + turn
			local side = (V(c, 0, s) * cos(tip) + V(0, 1, 0) * sin(tip))
			local fat = k * 0.34 * sin(math.clamp(h ^ 0.75, 0.02, 0.99) * PI)
			return V(c * r, -0.48 + 0.94 * u + 0.02 * sin(t * 3 + turn), s * r) + dir * (h - 0.5) * k * 1.5 + side * 0.18 * k * sin(h * PI), side * fat, dir:Cross(side) * fat * 0.35
		end,
		cor = function(f: number, h: number)
			return gray(if f == 0.5 then 1 else 0.5 + 0.25 * h), 1
		end,
	})
end
malhas.folhas = { vez = 1, tiras = folhas }

-- O circulo no chao (deitado, visto de cima): dois aros falhados, dentes para fora e riscos para dentro. Duas metades giram ao contrario
local function aro(radius: number, wide: number, from: number, to: number, rows: number, full: number): Tira
	return {
		lados = 2, linhas = rows,
		linha = function(h: number)
			local a = from + (to - from) * h
			local out = V(cos(a), 0, sin(a))
			return out * radius, out * wide * sin(math.clamp(h, 0.02, 0.98) * PI) ^ 0.4, V(0, 0.002, 0)
		end,
		cor = function(f: number, h: number)
			return gray(0.6 + 0.4 * (1 - math.abs(f * 2 - 1))), full * (0.35 + 0.65 * (1 - math.abs(f * 2 - 1))) * sin(math.clamp(h, 0.03, 0.97) * PI) ^ 0.3
		end,
	}
end
local function dente(a: number, from: number, to: number, wide: number, full: number): Tira
	local out, side = V(cos(a), 0, sin(a)), V(-sin(a), 0, cos(a))
	return {
		lados = 2, linhas = 3,
		linha = function(h: number)
			return out * (from + (to - from) * h), side * wide * (if h == 0 then 0.35 else 1.2 * (1 - h)), V(0, 0.002, 0)
		end,
		cor = function(_f: number, h: number)
			return gray(1 - 0.3 * h), full * (1 - 0.6 * h)
		end,
	}
end
local fora: { Tira } = {}
for i = 0, 2 do
	table.insert(fora, aro(0.44, 0.011, i / 3 * TAU + 0.1, (i + 1) / 3 * TAU - 0.1, 18, 0.9))
	table.insert(fora, aro(0.405, 0.004, i / 3 * TAU + 0.5, (i + 1) / 3 * TAU + 0.24, 18, 0.7))
end
for i = 0, 11 do
	local big = i % 4 == 0
	table.insert(fora, dente(i / 12 * TAU, 0.452, if big then 0.5 else 0.474, if big then 0.022 else 0.009, 0.9))
end
malhas.fora = { vez = -1, tiras = fora }
-- a luz que sobe do circulo: um tubo aberto que some antes dos joelhos
malhas.luz = { vez = -1, tiras = { {
	lados = 30, linhas = 4,
	linha = function(h: number)
		local r = 0.42 + 0.06 * h
		return V(0, h - 0.5, 0), V(r, 0, 0), V(0, 0, r)
	end,
	cor = function(_f: number, h: number)
		return gray(1 - 0.3 * h), 0.42 * (1 - h) ^ 2.2
	end,
} } }
local dentro: { Tira } = {}
for i = 0, 3 do
	table.insert(dentro, aro(0.36, 0.007, i / 4 * TAU + 0.14, (i + 1) / 4 * TAU - 0.14, 13, 0.8))
	table.insert(dentro, dente(i / 4 * TAU, 0.345, 0.2, 0.014, 0.8))
end
for i = 0, 23 do
	if i % 6 ~= 0 then
		table.insert(dentro, dente(i / 24 * TAU, 0.345, 0.31, 0.006, 0.6))
	end
end
malhas.dentro = { vez = -1, tiras = dentro }

return { malhas = malhas }
