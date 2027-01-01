--!strict
-- Mostra os poderes das armaduras, de quem quer que esteja perto. O servidor (modulo Poderes) manda o nome e os lugares pelo
-- RemoteEvent Combate.Poder; o desenho de cada um fica em VFX.EfeitosPoderes.
-- Destino: StarterPlayer.StarterPlayerScripts

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Efeitos = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosPoderes") :: ModuleScript) :: any
local remote = ReplicatedStorage:WaitForChild("Combate"):WaitForChild("Poder") :: RemoteEvent
local FAR = 160

remote.OnClientEvent:Connect(function(character: Model?, name: string, ...: any)
	local root, camera = character and character:FindFirstChild("HumanoidRootPart"), workspace.CurrentCamera
	if character and root and root:IsA("BasePart") and camera and Efeitos[name] and (camera.CFrame.Position - root.Position).Magnitude < FAR then
		Efeitos[name](character, root, ...)
	end
end)
