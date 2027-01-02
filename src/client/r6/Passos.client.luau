--!strict
-- Passos, pulo e queda de quem esta perto, pessoas e inimigos: cada pe soa quando pisa, no som do chao que pisou.
-- Os sons padrao do Roblox (RbxCharacterSounds) saem do caminho.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any

task.spawn(function()
	local default = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("RbxCharacterSounds", 30)
	if default then
		(default :: LocalScript).Enabled = false
	end
end)
local function hush(sound: Instance)
	if sound:IsA("Sound") then
		sound.Volume = 0
	end
end

local FLAT = Vector3.new(1, 0, 1)
local RANGE, MOST = 55, 6 -- ate onde se ouvem passos e de quantos corpos ao mesmo tempo
local GROUND: { [Enum.Material]: string } = {}
for sound, list in {
	passoNeve = { "Snow", "Ice", "Glacier" },
	passoTerra = { "Grass", "LeafyGrass", "Ground", "Mud", "Sand", "Sandstone", "Fabric", "Carpet" },
	passoMadeira = { "Wood", "WoodPlanks" },
} do
	for _, name in list do
		GROUND[(Enum.Material :: any)[name]] = sound
	end
end
local PLATED = { Cavaleiro = true, Carrasco = true, Congelado = true, ReiOco = true } -- inimigos de armadura
local GIANTS = { ReiOco = 1, Uivo = 0.8, Golem = 0.9 } -- o chao sente o peso

type Body = { model: Model, root: BasePart, legs: { { part: BasePart, at: number, up: boolean, last: number } }, scale: number, kind: string?, owner: Player? }
local bodies: { Body } = {}
local known: { [Model]: Body } = setmetatable({}, { __mode = "k" }) :: any

local function body(model: Model, owner: Player?): Body?
	if known[model] then
		return known[model]
	end
	local root, left, right = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChild("Left Leg"), model:FindFirstChild("Right Leg")
	if not root or not left or not right then
		return nil
	end
	local new: Body = { model = model, root = root :: BasePart, legs = {}, scale = model:GetScale(), kind = model:GetAttribute("Inimigo") :: string?, owner = owner }
	if owner then
		for _, child in root:GetChildren() do
			hush(child)
		end
		root.ChildAdded:Connect(hush)
	end
	for i, leg in { left, right } do
		new.legs[i] = { part = leg :: BasePart, at = 0, up = false, last = 0 }
	end
	known[model] = new
	return new
end

-- quem esta perto, do mais perto ao mais longe
task.spawn(function()
	while true do
		local eye = workspace.CurrentCamera.CFrame.Position
		local near: { { any } } = {}
		local function add(model: Model?, owner: Player?)
			local b = model and body(model, owner)
			local far = b and (b.root.Position - eye).Magnitude
			if b and far and far < RANGE then
				table.insert(near, { b, if owner == Players.LocalPlayer then 0 else far })
			end
		end
		for _, other in Players:GetPlayers() do
			add(other.Character, other)
		end
		local folder = workspace:FindFirstChild("Inimigos")
		for _, model in if folder then folder:GetChildren() else {} do
			if model:IsA("Model") then
				add(model)
			end
		end
		table.sort(near, function(a, b)
			return a[2] < b[2]
		end)
		local list: { Body } = {}
		for i = 1, math.min(MOST, #near) do
			list[i] = near[i][1]
		end
		bodies = list
		task.wait(0.5)
	end
end)

local params = RaycastParams.new()
params.FilterType, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
local function ground(b: Body): string?
	params.FilterDescendantsInstances = { b.model }
	local hit = workspace:Raycast(b.root.Position, Vector3.new(0, -4.4 * b.scale, 0), params)
	return if hit then GROUND[hit.Material] or "passoPedra" else nil
end

local function plated(b: Body): boolean
	return if b.owner then b.owner:GetAttribute("Usa_Couraca") ~= nil else PLATED[b.kind or ""] == true
end

local function step(b: Body, leg: BasePart, speed: number)
	local sound = ground(b)
	if not sound then
		return
	end
	local force = math.clamp(0.35 + speed / 28, 0.5, 1.1) * (if b.owner == Players.LocalPlayer then 1 else 0.8) * b.scale ^ 0.8
	local low = b.scale ^ -0.55 -- corpo grande, passo grave
	Sons.tocar(sound, leg, force, low)
	if plated(b) then
		Sons.tocar("passoPlaca", leg, force, low)
	end
	local giant = GIANTS[b.kind or ""]
	if giant then
		Sons.tocar("passoGigante", leg, giant, 1)
	end
end

-- o pe pisa quando para de ir para a frente e comeca a voltar
RunService.PreRender:Connect(function()
	local now = os.clock()
	for _, b in bodies do
		local moving = b.root.AssemblyLinearVelocity * FLAT
		local speed = moving.Magnitude
		if speed > 2.5 and b.model.Parent then
			local way = moving / speed
			for _, leg in b.legs do
				local foot = leg.part.CFrame * Vector3.new(0, -leg.part.Size.Y / 2, 0)
				local at = (foot - b.root.Position):Dot(way)
				if at > leg.at + 0.004 then
					leg.up = true
				elseif at < leg.at - 0.004 and leg.up then
					leg.up = false
					if at > 0.15 * b.scale and now - leg.last > 0.2 then
						leg.last = now
						step(b, leg.part, speed)
					end
				end
				leg.at = at
			end
		end
	end
end)

---------------------------------------------------------------- pular, cair e morrer: so da propria pessoa

local function own(character: Model)
	local humanoid, root = character:WaitForChild("Humanoid", 20) :: Humanoid?, character:WaitForChild("HumanoidRootPart", 20) :: BasePart?
	if not humanoid or not root then
		return
	end
	local fall = 0
	humanoid.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Jumping then
			Sons.tocar("pulo", root)
		elseif state == Enum.HumanoidStateType.Freefall then
			fall = 0
		elseif state == Enum.HumanoidStateType.Landed then
			local b = body(character, Players.LocalPlayer)
			local force = math.clamp(fall / 55, 0.35, 1.5)
			Sons.tocar("pouso", root, force)
			local sound = b and ground(b)
			if b and sound then
				Sons.tocar(sound, root, force * 1.3, 0.9)
				if plated(b) then
					Sons.tocar("passoPlaca", root, force * 1.6, 0.9)
				end
			end
		elseif state == Enum.HumanoidStateType.Dead then
			Sons.tocar("queda", root.Position)
		end
	end)
	while character.Parent do
		if humanoid:GetState() == Enum.HumanoidStateType.Freefall then
			fall = math.max(fall, -root.AssemblyLinearVelocity.Y)
		end
		task.wait()
	end
end
Players.LocalPlayer.CharacterAdded:Connect(own)
if Players.LocalPlayer.Character then
	task.spawn(own, Players.LocalPlayer.Character)
end
