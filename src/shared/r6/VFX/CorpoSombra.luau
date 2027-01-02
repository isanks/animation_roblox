--!strict
-- O corpo dos clones das adagas, so geometria: tronco, capuz com a ponta caida para tras, bracos e pernas que se afinam ate virar
-- fiapo, manto em tiras que ondula, lamina curva e olho rasgado. Energia monta uma malha de cada; EfeitosAdagas poe na pose.
-- As medidas sao do R6, em studs; cada malha cabe num cubo de LADO studs, com o centro onde ficava o bloco do corpo.
-- Destino: ReplicatedStorage.VFX

local V = Vector3.new
local TAU = math.pi * 2

type Tira = { lados: number, linhas: number, linha: (number, number) -> (Vector3, Vector3, Vector3), cor: (number, number) -> Color3 }
type Malha = { vez: number, neon: boolean, tiras: { Tira } }

local Corpo = { LADO = 6 }
local K = 1 / Corpo.LADO
local DEEP, EDGE = Color3.fromRGB(9, 5, 12), Color3.fromRGB(44, 20, 50)
local WHITE = Color3.new(1, 1, 1)

-- curva que passa por todas as secoes: devolve a lista interpolada em h (0 a 1)
local function along(cuts: { { number } }, h: number): { number }
	local f = h * (#cuts - 1)
	local i = math.min(math.floor(f), #cuts - 2)
	local u = f - i
	local a, b, p, q = cuts[i + 1], cuts[i + 2], cuts[math.max(1, i)], cuts[math.min(#cuts, i + 3)]
	local out = {}
	for k = 1, #a do
		out[k] = 0.5 * (2 * a[k] + (b[k] - p[k]) * u + (2 * p[k] - 5 * a[k] + 4 * b[k] - q[k]) * u * u + (3 * a[k] - p[k] - 3 * b[k] + q[k]) * u ^ 3)
	end
	return out
end
-- tubo liso de baixo para cima: { altura, meia largura, meia fundura, recuo }
local function tubo(cuts: { { number } }, sides: number, rows: number): Tira
	return {
		lados = sides, linhas = rows,
		linha = function(h: number)
			local o = along(cuts, h)
			return V(0, o[1], o[4] or 0) * K, V(math.max(o[2], 0.004), 0, 0) * K, V(0, 0, math.max(o[3], 0.004)) * K
		end,
		cor = function(f: number, h: number)
			return DEEP:Lerp(EDGE, 0.35 * math.abs(math.cos(f * TAU)) ^ 3 + 0.25 * h) -- os flancos um pouco mais claros, para o volume aparecer
		end,
	}
end
-- fiapo que pende e ondula: sai de `at`, anda `way` e termina em ponta
local function fiapo(at: Vector3, way: Vector3, back: number, wide: number, i: number, rows: number, sway: number): Tira
	return {
		lados = 2, linhas = rows,
		linha = function(h: number, t: number)
			local w = t * 7 - h * 5 + i * 1.7
			local c = at + way * h + V(sway * h * math.sin(w), 0.06 * h * math.sin(w * 1.3), back * h * h + sway * h * math.cos(w * 0.8))
			local tilt = 0.5 * math.sin(w * 0.7 + i)
			local fat = wide * (0.75 + 0.7 * h - 0.5 * h * h) * (1 - h ^ 2.2)
			return c * K, V(math.cos(tilt), 0, math.sin(tilt)) * fat * K, V(0, 0, fat * 0.4) * K
		end,
		cor = function(f: number, h: number)
			return DEEP:Lerp(EDGE, 0.15 + 0.6 * h + 0.25 * math.abs(f * 2 - 1))
		end,
	}
end

local manto: { Tira } = {}
for i = -4, 4 do
	local k = math.abs(i)
	table.insert(manto, fiapo(V(i * 0.27, 1.06 - 0.03 * k, 0.3 - 0.06 * k), V(i * 0.2, -2.7 + 0.3 * (i % 3), 0.3 - 0.05 * k), 0.95 - 0.1 * k, 0.27, i, 9, 0.16))
end
for i = -2, 2 do -- uma segunda camada, mais curta
	table.insert(manto, fiapo(V(i * 0.3, 1.1, 0.36), V(i * 0.16, -1.5 + 0.2 * (i % 2), 0.42), 0.55, 0.27, i + 9, 7, 0.12))
end
local perna: { Tira } = { tubo({ { -1.25, 0.01, 0.01, 0.1 }, { -0.9, 0.13, 0.15, 0.02 }, { -0.5, 0.25, 0.27, 0.03 }, { -0.1, 0.3, 0.31, -0.02 }, { 0.35, 0.4, 0.42, -0.02 }, { 0.8, 0.46, 0.46, 0 }, { 1.1, 0.3, 0.3, 0 }, { 1.2, 0.02, 0.02, 0 } }, 9, 14) }
for i = 1, 4 do
	local a = i / 4 * TAU
	table.insert(perna, fiapo(V(math.cos(a) * 0.16, -0.55, math.sin(a) * 0.16), V(math.cos(a) * 0.2, -0.85, math.sin(a) * 0.2 + 0.2), 0.35, 0.11, i, 5, 0.1))
end

Corpo.malhas = {
	tronco = { vez = -1, neon = false, tiras = { tubo({ { -1.25, 0.2, 0.18 }, { -1.05, 0.5, 0.34 }, { -0.6, 0.5, 0.33 }, { -0.2, 0.52, 0.35 }, { 0.3, 0.76, 0.45 }, { 0.7, 0.98, 0.47 }, { 0.98, 0.88, 0.42 }, { 1.14, 0.46, 0.32 }, { 1.4, 0.24, 0.25 }, { 1.5, 0.02, 0.02 } }, 14, 20) } },
	capuz = { vez = -1, neon = false, tiras = { tubo({ { -0.78, 0.02, 0.02, 0 }, { -0.66, 0.26, 0.28, 0 }, { -0.4, 0.42, 0.46, 0 }, { -0.05, 0.52, 0.56, 0 }, { 0.28, 0.5, 0.57, 0.04 }, { 0.56, 0.36, 0.46, 0.14 }, { 0.82, 0.19, 0.27, 0.36 }, { 0.96, 0.09, 0.13, 0.7 }, { 0.92, 0.01, 0.01, 1.15 } }, 14, 20) } },
	braco = { vez = -1, neon = false, tiras = { tubo({ { -1.18, 0.01, 0.01 }, { -1.02, 0.15, 0.13 }, { -0.75, 0.16, 0.16 }, { -0.4, 0.23, 0.23 }, { -0.05, 0.21, 0.22 }, { 0.4, 0.28, 0.29 }, { 0.8, 0.36, 0.37 }, { 1.06, 0.26, 0.26 }, { 1.16, 0.02, 0.02 } }, 10, 16) } },
	perna = { vez = 1, neon = false, tiras = perna },
	manto = { vez = 0, neon = false, tiras = manto },
	faca = { vez = -1, neon = true, tiras = {
		{ -- o fio, curvo como uma garra
			lados = 4, linhas = 12,
			linha = function(h: number)
				local wide = 0.19 * (1 - h ^ 2.6) ^ 0.9 * (0.75 + 0.5 * math.sin(h * math.pi))
				return V(0, 0.34 * h * h - 0.06 * math.sin(h * math.pi), 0.75 - 1.95 * h) * K, V(0, math.max(wide, 0.004), 0) * K, V(0.045 * (1 - 0.8 * h), 0, 0) * K
			end,
			cor = function(): Color3
				return WHITE
			end,
		},
		{ -- a guarda
			lados = 4, linhas = 4,
			linha = function(h: number)
				local wide = 0.075 * math.sin(h * math.pi) + 0.004
				return V(0, (h - 0.5) * 0.8, 0.76 - 0.2 * math.abs(h * 2 - 1)) * K, V(wide, 0, 0) * K, V(0, 0, wide) * K
			end,
			cor = function(): Color3
				return WHITE
			end,
		},
	} },
	olho = { vez = -1, neon = true, tiras = { {
		lados = 6, linhas = 8,
		linha = function(h: number)
			local fat = math.sin(h ^ 0.8 * math.pi)
			return V((h - 0.5) * 0.44, 0.05 * math.sin(h * math.pi) + 0.1 * h * h, -0.03 * fat + 0.06 * h) * K, V(0, 0.055 * fat + 0.003, 0) * K, V(0, 0, 0.05 * fat + 0.003) * K
		end,
		cor = function(): Color3
			return WHITE
		end,
	} } },
} :: { [string]: Malha }

return Corpo
