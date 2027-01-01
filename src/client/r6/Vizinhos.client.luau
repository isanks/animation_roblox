--!strict
-- Mostra neste cliente o que os outros jogadores por perto fazem: cortes, dash, cargas e skills, com som.
-- O servidor (Combate) avisa depois de validar; quem usou ja viu o proprio efeito em Movimento.
-- A cena da Ruina (camera e faixas pretas) continua so de quem usa: quem esta perto ve o raio, a carga e o golpe.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VFX = ReplicatedStorage:WaitForChild("VFX")
local Efeitos = require(VFX:WaitForChild("Efeitos") :: ModuleScript) :: any
local Habilidades = require(VFX:WaitForChild("Habilidades") :: ModuleScript) :: any
local Ataques = require(VFX:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Armas = require(ReplicatedStorage:WaitForChild("Armas") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local remote = ReplicatedStorage:WaitForChild("Combate"):WaitForChild("Efeito") :: RemoteEvent

local DASH_TIME = 0.3
local SHAKE_NEAR, SHAKE_FAR = 12, 70 -- a camera de quem esta perto tambem treme, cada vez menos com a distancia

-- por personagem: o que interromper se ele morrer ou sair
local running: { [Model]: { carga: (() -> ())?, abertura: (() -> ())?, token: number } } = {}

local function stateOf(character: Model)
	local state = running[character]
	if state then
		return state
	end
	local new: { carga: (() -> ())?, abertura: (() -> ())?, token: number } = { token = 0 }
	running[character] = new
	local function stop()
		new.token += 1
		if new.carga then
			new.carga()
		end
		if new.abertura then
			new.abertura()
		end
		new.carga, new.abertura = nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Once(stop)
	end
	character.Destroying:Once(function()
		stop()
		running[character] = nil
	end)
	return new
end

local function tremble(from: BasePart, amount: number)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") or character:GetAttribute("Cena") then
		return
	end
	local near = 1 - math.clamp(((root.Position - from.Position).Magnitude - SHAKE_NEAR) / (SHAKE_FAR - SHAKE_NEAR), 0, 1)
	if near > 0 then
		character:SetAttribute("Tremor", amount * near)
		character:SetAttribute("TremorEm", os.clock())
	end
end

local HANDLERS: { [string]: (Model, BasePart, any, any) -> () } = {
	golpe = function(character, root, index)
		local blow = Armas.combo(Armas[character:GetAttribute("Arma") or "Espada"], character:GetAttribute("Estilo"))[index]
		Ataques.golpe(root, blow.visual)
		Sons.tocar(blow.som, root)
	end,
	dash = function(character, root, direction)
		local trails = Efeitos.rastros(character)
		trails.ligar()
		Sons.tocar("dash", root)
		Efeitos.onda(root.Position - Vector3.new(0, 0.6, 0) + direction * 1.5, direction)
		task.wait(DASH_TIME)
		trails.soltar()
	end,
	-- a espada sobe para o golpe de abertura
	prepara = function(_, root, name)
		Sons.tocar(Habilidades[name].abertura.somCarga, root)
	end,
	abertura = function(character, root, name)
		local opening = Habilidades[name].abertura
		Sons.tocar(opening.somSolta, root)
		tremble(root, 0.8)
		stateOf(character).abertura = opening.lancar(root)
	end,
	fim = function(character)
		local state = stateOf(character)
		if state.abertura then
			state.abertura()
			state.abertura = nil
		end
	end,
	carga = function(character, root, name, victim)
		local skill = Habilidades[name]
		local state = stateOf(character)
		state.token += 1
		local token = state.token
		local body = victim and victim:FindFirstChild("HumanoidRootPart")
		Sons.tocar(skill.somCarga, root)
		state.carga = skill.carregar(character, skill.carga, body)
		for _, mark in skill.marcas or {} do
			task.delay(mark.em, function()
				if state.token == token then
					Sons.tocar(mark.som, if mark.noAlvo and body then body.Position else root)
					if mark.tremor then
						tremble(root, mark.tremor)
					end
				end
			end)
		end
	end,
	solta = function(character, root, name)
		local skill = Habilidades[name]
		stateOf(character).carga = nil
		Sons.tocar(skill.somSolta, root)
		tremble(root, skill.tremor or 1.6)
		skill.soltar(root)
	end,
}

remote.OnClientEvent:Connect(function(character: Model?, kind: string, a: any, b: any)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local handler = HANDLERS[kind]
	if character and root and root:IsA("BasePart") and handler then
		handler(character, root, a, b)
	end
end)
