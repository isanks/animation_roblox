--!strict
-- Losango sobre o inimigo que o cajado vai acertar, enquanto a arma esta na mao. Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Armas = require(ReplicatedStorage:WaitForChild("Armas") :: ModuleScript) :: any
local Mira = require(ReplicatedStorage:WaitForChild("Mira") :: ModuleScript) :: any

local player = Players.LocalPlayer
local COLORS: { [string]: Color3 } = { Cajado = Color3.fromRGB(255, 110, 100), Necromante = Color3.fromRGB(90, 255, 150) }

local gui = Instance.new("BillboardGui")
gui.Name, gui.ResetOnSpawn, gui.StudsOffset = "Mira", false, Vector3.new(0, 0, 2.5) -- na frente do corpo
gui.Size, gui.Enabled, gui.LightInfluence = UDim2.new(2.6, 14, 2.6, 14), false, 0
local diamond = Instance.new("Frame")
diamond.AnchorPoint, diamond.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
diamond.Size, diamond.Rotation, diamond.BackgroundTransparency = UDim2.fromScale(0.62, 0.62), 45, 1
diamond.Parent = gui
local lines: { Frame } = {}
for i, edge in { { 0.5, 0, 1, 0 }, { 0.5, 1, 1, 0 }, { 0, 0.5, 0, 1 }, { 1, 0.5, 0, 1 } } do
	local line = Instance.new("Frame")
	line.AnchorPoint, line.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(edge[1], edge[2])
	line.Size, line.BorderSizePixel = UDim2.new(edge[3], 3, edge[4], 3), 0
	line.Parent = diamond
	lines[i] = line
end
gui.Enabled = true
local playerGui = player:WaitForChild("PlayerGui")

while true do
	task.wait(0.08)
	local character = player.Character
	local name = character and character:GetAttribute("Arma") :: string?
	local reach = name and Armas[name].mira
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local arm = character and character:FindFirstChild("Right Arm")
	local grip = arm and arm:FindFirstChild("Punho")
	local target = nil
	if reach and root and not (character :: Model):GetAttribute("Cena") and root:IsA("BasePart") and grip and grip:IsA("Motor6D") and grip.Enabled then
		target = Mira.alvo(root, reach)
		for _, line in lines do
			line.BackgroundColor3 = COLORS[name :: string] or Color3.new(1, 1, 1)
		end
	end
	if gui.Adornee ~= target then
		gui.Parent = nil -- so aparece se entrar na tela ja com o alvo definido
		gui.Adornee = target
		gui.Parent = if target then playerGui else nil
	end
end
