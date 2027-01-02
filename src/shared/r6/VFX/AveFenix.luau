--!strict
-- A forma da fenix, so geometria: asas com osso e quatro fileiras de penas, corpo liso com penugem, crista, cauda de fitas que acabam em
-- olho de pavao. Energia monta as duas malhas ("fenix_asas" e "fenix_corpo") e as mexe a cada quadro; EfeitosFenix diz a pose.
-- Frente em -Z, asas em X. A envergadura aberta ocupa quase o cubo inteiro da malha.
-- Destino: ReplicatedStorage.VFX

local V = Vector3.new
local TAU = math.pi * 2
local UP = Vector3.yAxis

type Tira = { lados: number, linhas: number, linha: (number, number) -> (Vector3, Vector3, Vector3), cor: (number, number) -> Color3 }

local Ave = {}
-- bate: -1 (asas embaixo) a 1; atrasa: o mesmo, na ponta, que chega depois; abre: 0 recolhida para tras, 1 aberta;
-- vira: quanto as penas caem da borda da frente, em radianos (vista de frente, a asa vira uma cortina)
Ave.pose = { bate = 0.25, atrasa = 0.1, abre = 1, vira = 0 }
Ave.OLHO = V(0.0168, 0.0935, -0.25) * 0.6 -- um de cada lado
local pose = Ave.pose
local K = 0.6 -- do desenho para o cubo da malha

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local rgb = Color3.fromRGB
local CORES = { rgb(255, 226, 140), rgb(255, 176, 60), rgb(255, 122, 22), rgb(244, 70, 6), rgb(190, 26, 0), rgb(88, 2, 0) }
local function calor(x: number): Color3
	local f = math.clamp(x, 0, 1) * (#CORES - 1)
	local i = math.min(math.floor(f), #CORES - 2)
	return CORES[i + 1]:Lerp(CORES[i + 2], f - i)
end

-- O osso da asa direita, em N trechos, recalculado uma vez por quadro
local N = 12
local bone: { Vector3 }, along: { Vector3 }, over: { Vector3 } = {}, {}, {}
local last = -1
local function pull(t: number)
	if t == last then
		return
	end
	last = t
	local at, open = V(0.03, 0.05, -0.1), pose.abre
	for i = 0, N do
		local s = i / N
		local lift = 0.1 + (pose.bate + (pose.atrasa - pose.bate) * s) * 0.85 + 0.35 * s * s - 0.12 * (1 - open)
		local sweep = (-0.42 + 1.1 * smooth((s - 0.3) / 0.7)) * open + (0.8 + 0.72 * s) * (1 - open)
		bone[i + 1], along[i + 1] = at, V(math.cos(lift) * math.cos(sweep), math.sin(lift), math.cos(lift) * math.sin(sweep))
		over[i + 1] = V(-math.sin(lift), math.cos(lift), 0)
		at += along[i + 1] * (0.42 / N)
	end
end
local function spot(s: number): (Vector3, Vector3, Vector3)
	local f = math.clamp(s, 0, 1) * N
	local i = math.min(math.floor(f), N - 1)
	return bone[i + 1]:Lerp(bone[i + 2], f - i), along[i + 1]:Lerp(along[i + 2], f - i).Unit, over[i + 1]:Lerp(over[i + 2], f - i).Unit
end

local MIRROR = V(-1, 1, 1)
-- Ponto da borda de tras da asa, em `s` (0 ombro, 1 ponta), e para onde a pena aponta ali: de onde sai o fogo. No cubo da malha
function Ave.borda(s: number, left: boolean): (Vector3, Vector3)
	if last < 0 then
		pull(0)
	end
	local at, d, normal = spot(s)
	local back = d:Cross(normal).Unit
	if back.Z < 0 then
		back = -back
	end
	local dir = (back * math.cos(pose.vira) - normal * math.sin(pose.vira) + d * (0.2 + 1.4 * s * s)).Unit
	at += dir * (0.1 + 0.05 * s)
	return (if left then at * MIRROR else at) * K, if left then dir * MIRROR else dir
end
-- pena presa no osso em `s`, aberta `fan` radianos para a ponta; tone: calor na raiz
local function pena(s: number, long: number, wide: number, fan: number, up: number, tone: number, i: number, left: boolean, rows: number): Tira
	local base, dir, side, n = Vector3.zero, Vector3.zAxis, Vector3.xAxis, UP
	return {
		lados = 2, linhas = rows,
		linha = function(h: number, t: number)
			if h == 0 then
				pull(t)
				local at, d, normal = spot(s)
				local back = d:Cross(normal).Unit
				if back.Z < 0 then
					back = -back
				end
				local x, y = math.cos(pose.vira), math.sin(pose.vira)
				n, back = normal * x + back * y, back * x - normal * y
				dir = (back * math.cos(fan) + d * math.sin(fan)).Unit
				side, base = dir:Cross(n).Unit, at + n * up
			end
			local c = base + dir * long * h + n * (0.013 * math.sin(t * 9 - h * 4 + i * 1.3) * h - long * 0.12 * h * (1 - h) + long * 0.13 * h * h)
			local a, b = side * wide * (0.55 + 0.95 * h - 0.3 * h * h) * (1 - h ^ 3.4) ^ 0.8, n * wide * 0.42 * (1 - h)
			if left then
				c, a, b = c * MIRROR, a * MIRROR, b * MIRROR
			end
			return c * K, a * K, b * K
		end,
		cor = function(f: number, h: number)
			return calor(tone + 0.5 * h ^ 1.4 + 0.27 * math.abs(f * 2 - 1) * (1 - 0.45 * h))
		end,
	}
end

local asas: { Tira } = {}
for _, left in { false, true } do
	for i = 0, 11 do -- as longas, da ponta, em leque
		local u = i / 11
		table.insert(asas, pena(0.48 + 0.52 * u, 0.27 + 0.1 * math.sin(u * 2.5), 0.024, 0.12 + 1.15 * u ^ 1.15, -0.006 - 0.0006 * i, 0.22 + 0.16 * u, i, left, 5))
	end
	for i = 0, 10 do -- as do braco
		local u = i / 10
		table.insert(asas, pena(0.02 + 0.47 * u, 0.22 + 0.05 * u, 0.029, -0.16 + 0.3 * u, -0.003, 0.12 + 0.1 * u, i + 20, left, 5))
	end
	for i = 0, 13 do -- as que cobrem
		local u = i / 13
		table.insert(asas, pena(0.02 + 0.93 * u, 0.135 + 0.03 * u, 0.0235, -0.05 + 0.95 * u ^ 1.4, 0.006, 0.05 + 0.14 * u, i + 40, left, 4))
	end
	for i = 0, 15 do
		local u = i / 15
		table.insert(asas, pena(0.01 + 0.95 * u, 0.07, 0.0172, 0.95 * u ^ 1.4, 0.013, -0.04 + 0.12 * u, i + 60, left, 3))
	end
	table.insert(asas, { -- a borda da frente
		lados = 6, linhas = 12,
		linha = function(h: number, t: number)
			pull(t)
			local at, d, n = spot(h)
			local r = 0.0115 * (1 - 0.75 * h) + 0.002
			local c, a, b = at + n * 0.008, n * r, d:Cross(n).Unit * r * 1.3
			if left then
				c, a, b = c * MIRROR, a * MIRROR, b * MIRROR
			end
			return c * K, a * K, b * K
		end,
		cor = function(f: number, h: number)
			return calor(0.2 + 0.34 * h + 0.16 * math.sin(f * TAU))
		end,
	})
end
Ave.asas = asas

-- O corpo, da cauda ao bico: { z, altura, meia largura, meia altura, calor }
local CORPO = {
	{ 0.2, 0, 0.006, 0.005, 0.62 }, { 0.15, -0.002, 0.022, 0.017, 0.5 }, { 0.07, -0.006, 0.04, 0.036, 0.42 }, { -0.01, -0.006, 0.05, 0.05, 0.34 }, { -0.08, 0.006, 0.046, 0.05, 0.28 },
	{ -0.13, 0.03, 0.033, 0.036, 0.24 }, { -0.17, 0.058, 0.022, 0.024, 0.2 }, { -0.205, 0.078, 0.0175, 0.0185, 0.18 }, { -0.232, 0.089, 0.0195, 0.02, 0.16 }, { -0.258, 0.089, 0.0165, 0.0165, 0.24 },
	{ -0.276, 0.083, 0.0095, 0.0115, 0.04 }, { -0.296, 0.075, 0.0055, 0.0075, 0 }, { -0.312, 0.06, 0.0015, 0.0025, 0.14 },
}
local function secao(h: number): { number }
	local f = h * (#CORPO - 1)
	local i = math.min(math.floor(f), #CORPO - 2)
	local u = f - i
	local a, b, p, q = CORPO[i + 1], CORPO[i + 2], CORPO[math.max(1, i)], CORPO[math.min(#CORPO, i + 3)]
	local out = {}
	for k = 1, 5 do
		out[k] = 0.5 * (2 * a[k] + (b[k] - p[k]) * u + (2 * p[k] - 5 * a[k] + 4 * b[k] - q[k]) * u * u + (3 * a[k] - p[k] - 3 * b[k] + q[k]) * u ^ 3)
	end
	return out
end
local corpo: { Tira } = {}
do
	local rows = 30
	local cut: { { number } } = {}
	for j = 0, rows do
		cut[j] = secao(j / rows)
	end
	table.insert(corpo, {
		lados = 12, linhas = rows,
		linha = function(h: number)
			local o = cut[math.floor(h * rows + 0.5)]
			return V(0, o[2], o[1]) * K, V(math.max(o[3], 0.0008), 0, 0) * K, V(0, math.max(o[4], 0.0008), 0) * K
		end,
		cor = function(f: number, h: number)
			local o = cut[math.floor(h * rows + 0.5)]
			return calor(o[5] + 0.06 - 0.16 * math.sin(f * TAU)) -- a barriga mais escura que o dorso
		end,
	})
end
-- folha solta: crista, gola e penugem. out = para fora do corpo
local function folha(at: Vector3, way: Vector3, long: number, wide: number, out: Vector3, tone: number, bend: number, i: number, rows: number, sway: number): Tira
	local d = way.Unit
	local side = d:Cross(out).Unit
	local n = side:Cross(d).Unit
	return {
		lados = 2, linhas = rows,
		linha = function(h: number, t: number)
			local c = at + d * long * h + n * (bend * long * h * h + sway * math.sin(t * 10 - h * 5 + i) * h)
			return c * K, side * wide * (0.5 + 1.1 * h - 0.3 * h * h) * (1 - h ^ 3) ^ 0.8 * K, n * wide * 0.35 * (1 - h) * K
		end,
		cor = function(f: number, h: number)
			return calor(tone + 0.5 * h + 0.26 * math.abs(f * 2 - 1) * (1 - 0.5 * h))
		end,
	}
end
for r = 0, 7 do -- penugem em escamas, do pescoco para tras
	local z = -0.205 + r * 0.045
	local near, ring = math.huge, CORPO[1]
	for k = 0, 80 do
		local o = secao(k / 80)
		if math.abs(o[1] - z) < near then
			near, ring = math.abs(o[1] - z), o
		end
	end
	local count = if r < 2 then 8 else 10
	for i = 0, count - 1 do
		local a = (i + (r % 2) * 0.5) / count * TAU
		local out = V(math.cos(a), math.sin(a), 0)
		table.insert(corpo, folha(V(out.X * ring[3] * 0.93, ring[2] + out.Y * ring[4] * 0.93, z), V(out.X * 0.4, out.Y * 0.4, 1), 0.05 + 0.005 * r, 0.0125 * (0.6 + ring[3] * 10), out, 0.06 + 0.035 * r, -0.12, i + r, 3, 0.004))
	end
end
for i = -3, 3 do -- a crista
	local k = math.abs(i)
	table.insert(corpo, folha(V(i * 0.0045, 0.106 - 0.002 * k, -0.236 + k * 0.007), V(i * 0.2, 0.62 - 0.1 * k, 0.9), 0.15 - 0.018 * k, 0.0085, V(0, 1, -0.5), 0.02, -0.4, i, 5, 0.014))
end
for i = -4, 4 do -- a cauda
	local k = math.abs(i)
	local long = 0.62 - 0.07 * k
	table.insert(corpo, {
		lados = 2, linhas = 18,
		linha = function(h: number, t: number)
			local w = t * 6 - h * 6.5 + i * 0.8
			local c = V(i * 0.008 + i * 0.055 * h + 0.022 * h * math.sin(w * 0.8 + i), -0.02 * h + 0.04 * h * math.sin(w), 0.16 + long * h)
			local wide = (0.008 + 0.016 * smooth(h * 2) * (1 - 0.55 * smooth((h - 0.35) / 0.3)) + 0.026 * math.exp(-((h - 0.84) / 0.09) ^ 2)) * (1 - h ^ 14)
			local tilt = 0.5 * math.sin(w + 1)
			return c * K, V(math.cos(tilt), math.sin(tilt), 0) * wide * K, V(0, wide * 0.3, 0) * K
		end,
		cor = function(f: number, h: number)
			local eye = math.exp(-((h - 0.84) / 0.05) ^ 2) * (1 - math.abs(f * 2 - 1))
			return calor(0.16 + 0.55 * h + 0.24 * math.abs(f * 2 - 1) - 0.8 * eye)
		end,
	})
end
Ave.corpo = corpo

return Ave
