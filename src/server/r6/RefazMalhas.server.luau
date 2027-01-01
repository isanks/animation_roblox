--!strict
-- As malhas lisas sao criadas por codigo e nao ficam no arquivo do lugar: quando ele e aberto de novo, o servidor as refaz aqui.
-- No jogo publicado precisa de Allow Mesh / Image APIs (Game Settings > Security). Destino: ServerScriptService

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Malhas = require(ServerStorage:WaitForChild("Malhas") :: ModuleScript) :: any
local Esqueletos = require(ServerStorage:WaitForChild("ModelosEsqueletos") :: ModuleScript) :: any

for _, model in ReplicatedStorage:WaitForChild("InvocadosModelos"):GetChildren() do
	if Malhas.falta(model) then
		local ok, why = pcall(Esqueletos.vestir, model)
		if not ok then
			warn("Malhas: nao consegui refazer " .. model.Name .. ": " .. tostring(why))
		end
	end
end
