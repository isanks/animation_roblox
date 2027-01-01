-- O que cada esqueleto veste por cima dos ossos: Arqueiro, Escudeiro, Explosivo e Cao. GeradorR6 solda as pecas. Destino: ServerStorage
-- Usa o desenho por pontos de ModelosArmas: (f, y), com f para a frente do membro e y para cima.
-- Devolve, por esqueleto, linhas { membro, tamanho, posicao, cor, material, nome, classe, transparencia }.
-- "Nucleo" pulsa no cliente (InvocadosVisual).

local Modelos = require(game:GetService("ServerStorage").ModelosArmas:Clone())
local Neon, Slate, Metal, Wood, Fabric = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Fabric
local rgb, P = Color3.fromRGB, Vector2.new
local BONE, WORN, PIT, SOUL = rgb(226, 219, 196), rgb(190, 180, 156), rgb(22, 20, 28), rgb(90, 255, 150)
local IRON, RUST, EDGE = rgb(92, 96, 112), rgb(104, 88, 80), rgb(150, 154, 172)
local SIDE = CFrame.Angles(0, math.pi / 2, 0) -- o desenho passa a ser visto de frente: f vira a esquerda do membro

local function at(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

-- Um conjunto de desenhos, um por membro.
local function corpo()
	local limbs = {}
	return setmetatable({}, {
		__index = function(_, limb)
			limbs[limb] = limbs[limb] or Modelos.novo()
			return limbs[limb]
		end,
		__call = function()
			local rows = {}
			for limb, drawing in limbs do
				for _, p in drawing.pecas do
					table.insert(rows, { limb, p[2], p[3], p[4], p[5], p[6], p[1], p[7] })
				end
			end
			return rows
		end,
	})
end

-- caveira pequena, olhando para -Z de `where`
local function skull(d, where, size)
	local old = d.giro
	d.giro = old * where
	d:bloco(Vector3.new(0.85, 0.7, 0.6) * size, at(0, 0, 0), BONE)
	d:bloco(Vector3.new(0.5, 0.28, 0.45) * size, at(0, -0.44 * size, -0.06 * size), WORN)
	for _, s in { -1, 1 } do
		d:bloco(Vector3.new(0.25, 0.25, 0.1) * size, at(0.2 * s * size, -0.02, -0.3 * size, 0, 0, 12 * s), PIT)
		d:bloco(Vector3.new(0.13, 0.13, 0.1) * size, at(0.2 * s * size, -0.02, -0.33 * size), SOUL, Neon, "Nucleo")
	end
	d:bloco(Vector3.new(0.1, 0.14, 0.1) * size, at(0, -0.2 * size, -0.3 * size), PIT)
	d.giro = old
end

local M = {}

-- Encapuzado, com manto rasgado, aljava e um arco de osso maior que o tronco
do
	local c, cloth, dark = corpo(), rgb(58, 70, 62), rgb(36, 46, 44)
	local head = c.Head
	head:bloco(Vector3.new(1.3, 0.2, 1.1), at(0, 0.6, 0.06, 6), cloth, Fabric)
	head:bloco(Vector3.new(1.24, 1.1, 0.16), at(0, 0.1, 0.58, -6), dark, Fabric)
	for _, s in { -1, 1 } do
		head:bloco(Vector3.new(0.14, 1.15, 1.05), at(0.62 * s, 0.05, 0.1, 0, 0, -4 * s), cloth, Fabric)
		head:bloco(Vector3.new(0.52, 0.16, 0.2), at(0.34 * s, 0.56, -0.5, 0, 0, -20 * s), dark, Fabric)
		head:bloco(Vector3.new(0.14, 0.7, 0.18), at(0.6 * s, 0.14, -0.48, 0, 0, 6 * s), dark, Fabric)
	end
	head:tri(0.7, P(-0.3, 0.68), P(-0.62, 0.1), P(-1.15, 0.34), cloth, Fabric) -- a ponta do capuz cai para tras
	local torso = c.Torso
	torso:bloco(Vector3.new(2.3, 0.24, 1.3), at(0, 1, 0.05), cloth, Fabric)
	for _, s in { -1, 1 } do
		torso:bloco(Vector3.new(0.85, 0.2, 1.24), at(1.12 * s, 0.84, 0.05, 0, 0, -26 * s), dark, Fabric)
	end
	torso.giro = CFrame.new(0, 0, 0.6) * CFrame.Angles(math.rad(-9), 0, 0) * SIDE
	torso:faixa(0.07, { P(-1.05, 0.95), P(-0.6, 0.98), P(-0.1, 0.98), P(0.35, 0.98), P(0.75, 0.96), P(1.05, 0.95) }, { P(-1.15, -1.2), P(-0.65, -0.75), P(-0.2, -1.5), P(0.3, -0.9), P(0.7, -1.45), P(1.15, -0.8) }, cloth, Fabric)
	torso.giro = CFrame.new(0, 0, 0.68) * CFrame.Angles(math.rad(-12), 0, 0) * SIDE
	torso:faixa(0.06, { P(-0.95, 0.9), P(-0.3, 0.92), P(0.3, 0.92), P(0.95, 0.9) }, { P(-0.9, -0.1), P(-0.35, -0.6), P(0.25, -0.05), P(0.9, -0.45) }, dark, Fabric)
	-- aljava atravessada, com flechas de alma
	torso.giro = at(0.2, 0.25, 0.98, 0, 0, -24)
	torso:bloco(Vector3.new(0.5, 1.5, 0.42), at(0, 0, 0), rgb(92, 62, 46), Wood)
	torso:bloco(Vector3.new(0.58, 0.14, 0.5), at(0, 0.68, 0), BONE)
	torso:bloco(Vector3.new(0.58, 0.14, 0.5), at(0, -0.5, 0), BONE)
	for i = -1, 1 do
		torso:bloco(Vector3.new(0.06, 0.7, 0.06), at(i * 0.15, 1, i * 0.05, 0, 0, i * -5), WORN)
		torso:bloco(Vector3.new(0.05, 0.34, 0.2), at(i * 0.18, 1.3, i * 0.05, 0, i * 30, i * -5), SOUL, Neon, "Nucleo")
	end
	-- arco em pe quando o braco aponta
	local bow = c["Left Arm"]
	for _, s in { -1, 1 } do
		bow:curva(0.17, { P(0, -1.12), P(0.42 * s, -1.26), P(0.95 * s, -1.2), P(1.45 * s, -0.92), P(1.8 * s, -0.52), P(2.12 * s, -0.5) }, { 0.24, 0.1 }, BONE)
		bow:curva(0.2, { P(0.35 * s, -1.24), P(0.95 * s, -1.2), P(1.4 * s, -0.96) }, 0.07, SOUL, Neon, "Nucleo")
		bow:pena(0.1, P(0.8 * s, -1.24), P(1.12 * s, -1.62), 0.2, 0.3, WORN)
		bow:pena(0.1, P(1.3 * s, -1.04), P(1.62 * s, -1.3), 0.17, 0.3, WORN)
		bow:barra(0.04, P(0, -0.52), P(1.84 * s, -0.5), 0.04, SOUL, Neon)
	end
	bow:bloco(Vector3.new(0.28, 0.3, 0.5), at(0, -1.12, 0), rgb(92, 62, 46))
	M.Arqueiro = c()
end

-- Muralha: elmo fechado com chifres, couraca e um escudo de torre com uma caveira no meio
do
	local c, door = corpo(), rgb(84, 58, 44)
	local head = c.Head
	head:bloco(Vector3.new(1.26, 1.15, 1.26), at(0, 0.12, 0), IRON, Metal)
	head:bloco(Vector3.new(1.36, 0.16, 1.36), at(0, 0.36, 0), RUST, Metal)
	head:bloco(Vector3.new(1.34, 0.14, 1.34), at(0, -0.42, 0), RUST, Metal)
	head:bloco(Vector3.new(0.98, 0.15, 0.12), at(0, 0.12, -0.62), PIT)
	head:bloco(Vector3.new(0.78, 0.07, 0.12), at(0, 0.12, -0.65), SOUL, Neon, "Nucleo")
	head:bloco(Vector3.new(0.16, 0.9, 0.12), at(0, 0, -0.68), EDGE, Metal)
	for i = -1, 1 do
		for _, s in { -1, 1 } do
			head:bloco(Vector3.new(0.07, 0.07, 0.06), at(0.32 * s, -0.16 + i * 0.12, -0.65), PIT)
		end
	end
	head:lamina(0.14, { { -0.75, 0.9, 0.5 }, { -0.2, 1.1, 0.6 }, { 0.35, 0.98, 0.62 }, { 0.62, 0.7, 0.6 } }, EDGE, Metal)
	for _, s in { -1, 1 } do
		head.giro = CFrame.new(0, 0, -0.05) * CFrame.Angles(0, -s * math.pi / 2, 0)
		head:curva(0, { P(0.58, 0.34), P(0.95, 0.38), P(1.2, 0.62), P(1.24, 0.98), P(1.1, 1.3) }, { 0.3, 0.11 }, BONE)
	end
	local torso = c.Torso
	torso.giro = CFrame.new(0, 0, -0.66) * SIDE
	torso:lamina(0.2, { { -1.05, 0.95, 0.1 }, { -0.5, 0.9, -0.35 }, { 0, 0.78, -0.55 }, { 0.5, 0.9, -0.35 }, { 1.05, 0.95, 0.1 } }, IRON, Metal)
	torso:lamina(0.26, { { -0.3, 0.44, 0.3 }, { 0, 0.62, 0 }, { 0.3, 0.44, 0.3 } }, SOUL, Neon, "Nucleo")
	torso.giro = CFrame.identity
	torso:bloco(Vector3.new(1.95, 0.3, 1.15), at(0, -0.84, 0), RUST, Metal)
	for i = -1, 1 do -- saiote de placas
		torso:bloco(Vector3.new(0.58, 0.6, 0.12), at(i * 0.62, -1.15, -0.58, 8), if i == 0 then IRON else RUST, Metal)
	end
	for _, s in { -1, 1 } do
		local arm = c[if s < 0 then "Left Arm" else "Right Arm"]
		arm:bloco(Vector3.new(1.35, 0.34, 1.3), at(0.06 * s, 1.08, 0, 0, 0, -12 * s), IRON, Metal)
		arm:bloco(Vector3.new(1.22, 0.28, 1.2), at(0.14 * s, 0.8, 0, 0, 0, -18 * s), RUST, Metal)
		arm.giro = CFrame.Angles(0, -s * math.pi / 2, 0)
		arm:pena(0.24, P(0.1, 1.16), P(0.75, 1.72), 0.36, 0.25, BONE)
		arm.giro = CFrame.identity
	end
	-- o escudo encara -Y do braco; f vai para o alto dele
	local shield = c["Left Arm"]
	local function shape(k)
		return { { -2.3 * k, 0.05 }, { -1.3 * k, 0.95 * k }, { 0.4 * k, 1.36 * k }, { 1.4 * k, 1.36 * k }, { 1.75 * k, 1.05 * k }, { 2 * k, 0.5 * k } }
	end
	local face = CFrame.new(0, -1.25, 0) * CFrame.Angles(0, 0, math.pi / 2)
	shield.giro = face
	shield:lamina(0.18, shape(1), EDGE, Metal)
	shield:lamina(0.27, shape(0.9), door, Wood)
	for i = -1, 1 do -- frestas entre as tabuas
		shield:barra(0.29, P(-1.2 + math.abs(i) * 0.5, i * 0.55), P(1.55, i * 0.55), 0.045, PIT)
	end
	for _, f in { -0.85, 1.05 } do
		shield:barra(0.33, P(f, -1.06 + math.max(0, -f) * 0.2), P(f, 1.06 - math.max(0, -f) * 0.2), 0.24, IRON, Metal)
	end
	shield:curva(0.31, { P(-1.9, 0.02), P(-1.5, -0.14), P(-1.2, 0.1), P(-0.98, 0) }, { 0.05, 0.09 }, SOUL, Neon, "Nucleo")
	shield:curva(0.31, { P(0.5, 0.62), P(0.76, 0.8), P(0.7, 1), P(0.92, 1.12) }, { 0.09, 0.04 }, SOUL, Neon, "Nucleo")
	for _, y in { -0.95, 0, 0.95 } do
		shield:pena(0.16, P(1.6, y), P(if y == 0 then 2.65 else 2.3, y * 1.12), 0.34, 0.3, EDGE, Metal)
	end
	shield.giro = CFrame.new(0, -1.62, -0.12) * CFrame.Angles(-math.pi / 2, 0, 0)
	skull(shield, CFrame.identity, 1.25)
	M.Escudeiro = c()
end

-- Alma presa: uma esfera acesa dentro de costelas abertas, cranio partido em chamas e correntes soltas
do
	local c = corpo()
	local torso = c.Torso
	local heart = CFrame.new(0, 0.12, -0.12)
	torso:peca("Bola", Vector3.one * 1.5, heart, SOUL, Neon, "Nucleo")
	torso:peca("Bola", Vector3.one * 1.95, heart, rgb(150, 255, 190), Enum.Material.Glass, nil, 0.7)
	for i = 0, 7 do -- costelas que incharam ate quase abrir
		local turn = 22.5 + i * 45
		torso.giro = heart * CFrame.Angles(0, math.rad(turn), 0)
		if turn < 90 or turn > 270 then
			torso:curva(0.16, Modelos.arco(0, 0, 1.16, 78, 12, 4), { 0.13, 0.17 }, BONE)
			torso:curva(0.15, Modelos.arco(0, 0, 1.16, -14, -72, 3), { 0.16, 0.11 }, WORN)
			torso:pena(0.1, P(1.1, 0.28), P(1.52, 0.02), 0.18, 0.3, BONE) -- pontas quebradas para fora
		else
			torso:curva(0.17, Modelos.arco(0, 0, 1.14, 76, -72, 6), 0.15, BONE)
		end
	end
	torso.giro = CFrame.identity
	for i = 0, 3 do -- espinhos na coluna
		torso:pena(0.2, P(-0.95, 0.8 - i * 0.48), P(-1.65 + i * 0.1, 1.15 - i * 0.48), 0.32, 0.25, WORN)
	end
	for _, s in { -1, 1 } do -- correntes onde estavam os bracos
		for i = 0, 3 do
			torso:bloco(Vector3.new(0.2, 0.26, 0.08), at(1.12 * s + i * 0.07 * s, 0.72 - i * 0.22, 0, 0, i % 2 * 90, 16 * s), IRON, Metal)
		end
		torso:bloco(Vector3.new(0.3, 0.3, 0.3), at(1.4 * s, -0.24, 0, 0, 0, 45), RUST, Metal)
	end
	local head = c.Head
	head:curva(1.09, { P(0.1, 0.52), P(0.02, 0.3) }, 0.07, PIT)
	for i = 0, 2 do -- chama que sai do cranio
		head.giro = CFrame.new(0, 0.42, 0.05) * CFrame.Angles(0, i * math.pi / 3, 0)
		head:pena(0.14, P(0, 0), P(0.06, 1.15), 0.56, 0.28, SOUL, Neon, "Nucleo")
		head:pena(0.1, P(0.16, 0.02), P(0.42, 0.66), 0.26, 0.3, SOUL, Neon, "Nucleo")
	end
	head.giro = CFrame.new(0, 0, -0.55) * SIDE
	head:curva(0.07, { P(0.02, 0.5), P(-0.1, 0.3), P(0.04, 0.16), P(-0.04, -0.02) }, { 0.08, 0.04 }, SOUL, Neon, "Nucleo")
	for i = 1, 2 do -- pernas rachadas de luz
		local leg = c[if i == 1 then "Left Leg" else "Right Leg"]
		leg:curva(0.3, { P(0.05, 0.75), P(-0.06, 0.55), P(0.05, 0.36) }, 0.05, SOUL, Neon, "Nucleo")
	end
	M.Explosivo = c()
end

-- Cao: costelas curvas, juba de alma, espinhos na coluna, presas, garras e cauda em lamina
do
	local c = corpo()
	local body = c.HumanoidRootPart
	for i = 1, 5 do
		local z, k = -1.1 + i * 0.34, 1 - i * 0.07
		for _, s in { -1, 1 } do
			body.giro = CFrame.new(0, 0, z) * CFrame.Angles(math.rad(-8), 0, 0) * CFrame.Angles(0, s * math.pi / 2, 0)
			body:curva(0.13, { P(0.06, 0.44), P(0.42 * k, 0.44), P(0.68 * k, 0.16), P(0.64 * k, -0.22), P(0.34 * k, -0.5 * k) }, { 0.15, 0.09 }, if i % 2 == 0 then WORN else BONE)
		end
	end
	body.giro = CFrame.identity
	for i = 1, 6 do -- espinhos maiores no ombro, menores na anca
		local f = 1.35 - i * 0.4
		body:tri(0.13, P(f + 0.17, 0.55), P(f - 0.17, 0.55), P(f - 0.3, 1.28 - i * 0.09), BONE)
	end
	for _, s in { -1, 1 } do -- omoplatas
		body.giro = CFrame.new(0.5 * s, 0.34, 0) * CFrame.Angles(0, 0, math.rad(14 * s))
		body:lamina(0.12, { { 0.72, 0.1 }, { 1, 0.36 }, { 1.34, 0.26 }, { 1.48, 0.04 } }, BONE)
		body:lamina(0.12, { { -1.45, 0.06 }, { -1.15, 0.32 }, { -0.8, 0.14 } }, WORN)
	end
	body.giro = CFrame.identity
	body:peca("Bola", Vector3.one * 0.62, at(0, 0, -0.42), SOUL, Neon, "Nucleo")
	-- coleira de ferro com a corrente partida
	body:bloco(Vector3.new(0.74, 0.74, 0.2), at(0, 0.44, -1.36, 20), IRON, Metal)
	for i = 0, 2 do
		body:bloco(Vector3.new(0.18, 0.22, 0.08), at(0, 0, -1.42 - i * 0.02, 0, i % 2 * 90, 0) * CFrame.new(0, -i * 0.18, 0), IRON, Metal)
	end
	local head = c.Head
	for i = -2, 2 do -- juba
		head.giro = CFrame.new(0, 0.1, 0.3) * CFrame.Angles(0, 0, math.rad(i * 34))
		head:pena(0.12, P(0.05, 0.3), P(-1.05 + math.abs(i) * 0.14, 0.92 - math.abs(i) * 0.06), 0.34, 0.3, SOUL, Neon, "Nucleo")
	end
	for _, s in { -1, 1 } do
		head.giro = CFrame.new(0.3 * s, 0, 0) * CFrame.Angles(0, 0, math.rad(-14 * s))
		head:pena(0.15, P(0, 0.4), P(-0.5, 1.05), 0.34, 0.3, PIT) -- orelhas
		head.giro = CFrame.new(0.3 * s, 0, 0)
		head:lamina(0.3, { { -0.1, 0.5, 0.36 }, { 0.36, 0.42, 0.26 }, { 0.52, 0.28, 0.24 } }, WORN) -- sobrancelha pesada
		for i = 0, 2 do -- presas de cima
			local f, long = 1.02 - i * 0.2, 0.4 - i * 0.1
			head.giro = CFrame.new(0.2 * s, 0, 0)
			head:tri(0.08, P(f + 0.07, -0.12), P(f - 0.07, -0.12), P(f + 0.02, -0.12 - long), BONE)
		end
	end
	head.giro = CFrame.identity
	head:tri(0.34, P(0.34, 0.34), P(1.1, 0.17), P(0.34, 0.1), BONE) -- focinho inclinado
	local jaw = c.Mandibula
	for _, s in { -1, 1 } do
		jaw.giro = CFrame.new(0.17 * s, 0, 0)
		for i = 0, 2 do
			local f = 0.5 - i * 0.17
			jaw:tri(0.07, P(f + 0.06, 0.06), P(f - 0.06, 0.06), P(f + 0.02, 0.32 - i * 0.06), BONE)
		end
	end
	local tail = c.Cauda
	for i = 1, 4 do
		local w = 0.25 - i * 0.035
		tail:bloco(Vector3.new(w, w, 0.28), at(0, i * 0.05, -0.85 + i * 0.36), if i % 2 == 0 then WORN else BONE)
		tail:pena(0.08, P(0.9 - i * 0.36, i * 0.05 + 0.06), P(0.68 - i * 0.36, i * 0.05 + 0.38), 0.15, 0.3, BONE)
	end
	tail:lamina(0.1, { { -0.66, 0.3, 0.14 }, { -0.95, 0.46, 0.08 }, { -1.55, 0.44, 0.4 } }, EDGE, Metal)
	for _, name in { "FrenteE", "FrenteD", "TrasE", "TrasD" } do
		local leg = c[name]
		for i = -1, 1 do
			leg.giro = CFrame.new(i * 0.11, 0, 0)
			leg:tri(0.08, P(0.28, -0.82), P(0.28, -0.96), P(0.56, -0.97), PIT)
		end
		leg.giro = CFrame.identity
		leg:bloco(Vector3.new(0.2, 0.14, 0.2), at(0, 0.03, 0), SOUL, Neon, "Nucleo")
		leg:pena(0.12, P(-0.1, 0.12), P(-0.48, 0.34), 0.2, 0.3, WORN) -- espora no joelho
	end
	M.Cao = c()
end

return M
