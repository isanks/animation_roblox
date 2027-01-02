--!strict
-- Veste o fogo do mundo (tochas, braseiros, fogueira, lanternas, chefes e a tocha na mao) com as chamas de malha de VFX.Fogo.
-- Os emissores continuam sendo criados e ligados por quem ja cuidava deles.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fogo = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("Fogo") :: ModuleScript) :: any

for _, name in { "Castelo", "Nevasca", "Inimigos" } do
	task.spawn(function()
		local root = workspace:WaitForChild(name, 60)
		if root then
			Fogo.vestirTudo(root)
		end
	end)
end

local function adopt(player: Player)
	player.CharacterAdded:Connect(Fogo.vestirTudo)
	if player.Character then
		Fogo.vestirTudo(player.Character)
	end
end
Players.PlayerAdded:Connect(adopt)
for _, player in Players:GetPlayers() do
	adopt(player)
end
