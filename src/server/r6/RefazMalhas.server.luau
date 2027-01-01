--!strict
-- As malhas lisas sao criadas por codigo e nao ficam no arquivo do lugar: quando ele e aberto de novo, o servidor as refaz aqui.
-- No jogo publicado precisa de Allow Mesh / Image APIs (Game Settings > Security). Destino: ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Malhas = require(ServerStorage:WaitForChild("Malhas") :: ModuleScript) :: any
local Esqueletos = require(ServerStorage:WaitForChild("ModelosEsqueletos") :: ModuleScript) :: any

local Armas = require(ServerStorage:WaitForChild("ModelosArmas") :: ModuleScript) :: any

-- a arma e, nas adagas, a peca da outra mao
local function rearm(handle: Instance, name: string)
	local second = handle:FindFirstChild("Esquerda")
	for _, piece in { handle, second } :: { Instance } do
		local ok, why = pcall(Armas.montar, piece, name)
		if not ok then
			warn("Malhas: nao consegui refazer " .. name .. ": " .. tostring(why))
		end
	end
end

local starter = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacter")
local first = starter and starter:FindFirstChild("Espada")
if first and Malhas.falta(first) then
	rearm(first, "Espada")
	for _, player in Players:GetPlayers() do -- quem entrou antes de ficar pronto
		local held = player.Character and player.Character:FindFirstChild("Espada")
		if held then
			rearm(held, (player.Character :: Model):GetAttribute("Estilo") or "Espada")
		end
	end
end
-- cada modelo na sua tarefa: quase todo o tempo e espera do Roblox, entao juntos levam metade. Pronta = ja se pode copiar
for _, handle in ReplicatedStorage:WaitForChild("ArmasModelos"):GetChildren() do
	task.spawn(function()
		if Malhas.falta(handle) then
			rearm(handle, handle.Name)
		end
		handle:SetAttribute("Pronta", true)
	end)
end

-- as armaduras; enquanto uma nao fica pronta, Mochila espera por ela. Os conjuntos completos sao pesados (memoria e
-- tempo): cada um so e feito quando alguem ganha o item (Mochila marca Pedida), um de cada vez
local Armaduras = require(ServerStorage:WaitForChild("ModelosArmaduras") :: ModuleScript) :: any
local heavy: { Instance } = {}
local function remake(model: Instance)
	if Malhas.falta(model) then
		local ok, why = pcall(Armaduras.montar, model)
		if not ok then
			warn("Malhas: nao consegui refazer " .. model.Name .. ": " .. tostring(why))
		end
	end
	model:SetAttribute("Pronta", true)
end
for _, model in ReplicatedStorage:WaitForChild("ArmadurasModelos"):GetChildren() do
	if table.find(Armaduras.PESADAS, model.Name) then
		model:SetAttribute("Espera", true)
		local function ask()
			if not model:GetAttribute("Pedida") or not model:GetAttribute("Espera") then
				return
			end
			model:SetAttribute("Espera", nil)
			table.insert(heavy, model)
			if #heavy == 1 then -- ninguem trabalhando na fila
				task.spawn(function()
					while heavy[1] do
						remake(heavy[1])
						task.wait(0.2)
						table.remove(heavy, 1)
					end
				end)
			end
		end
		model:GetAttributeChangedSignal("Pedida"):Connect(ask)
		ask()
	else
		task.spawn(remake, model)
	end
end

-- as pecas de gelo das habilidades da Geada
local Gelos = require(ServerStorage:WaitForChild("ModelosGeada") :: ModuleScript) :: any
for _, model in ReplicatedStorage:WaitForChild("PecasGeada"):GetChildren() do
	task.spawn(function()
		if Malhas.falta(model) then
			local ok, why = pcall(Gelos.montar, model)
			if not ok then
				warn("Malhas: nao consegui refazer " .. model.Name .. ": " .. tostring(why))
			end
		end
	end)
end

-- as pecas lisas da Vila da Nevasca (neve, pinheiros, pingentes)
task.spawn(function()
	local village = workspace:FindFirstChild("Nevasca")
	if village then
		local Mapa = require(ServerStorage:WaitForChild("ModelosMapa") :: ModuleScript) :: any
		local ok, why = pcall(Mapa.refazer, village)
		if not ok then
			warn("Malhas: nao consegui refazer a vila: " .. tostring(why))
		end
	end
end)

local Ocos = require(ServerStorage:WaitForChild("ModelosInimigos") :: ModuleScript) :: any
for folder, maker in { InvocadosModelos = Esqueletos, InimigosModelos = Ocos } :: { [string]: any } do
	for _, model in ReplicatedStorage:WaitForChild(folder):GetChildren() do
		task.spawn(function()
			if Malhas.falta(model) then
				local ok, why = pcall(maker.vestir, model)
				if not ok then
					warn("Malhas: nao consegui refazer " .. model.Name .. ": " .. tostring(why))
				end
			end
		end)
	end
end
