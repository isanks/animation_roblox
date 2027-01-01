--!strict
-- As rajadas da Vila da Nevasca, pelo relogio do servidor: todos veem e sentem a mesma.
-- Destino: ReplicatedStorage

local Vento = {}

Vento.DIRECAO = Vector3.new(-1, 0, 0) -- para onde sopra
local PERIODO = 11
local AVISO, SOPRA, PARA = 6.6, 8.4, 10.8 -- dentro de cada periodo

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 0 = calmo, 1 = rajada cheia
function Vento.forca(clock: number): number
	local t = clock % PERIODO
	return smooth((t - SOPRA) / 0.35) * (1 - smooth((t - PARA + 0.5) / 0.5))
end

-- de 0 a 1 enquanto a rajada se aproxima; 1 enquanto sopra; nil quando ha tempo de sobra
function Vento.aviso(clock: number): number?
	local t = clock % PERIODO
	if t < AVISO or t > PARA then
		return nil
	end
	return math.min(1, (t - AVISO) / (SOPRA - AVISO))
end

return Vento
