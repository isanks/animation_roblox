--!strict
-- Mira automatica do cajado e do necromante. O servidor usa para dar o dano e o cliente para o efeito e a marca:
-- os dois escolhem do mesmo jeito. Destino: ReplicatedStorage

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Mira = {}

local FRONT = 0.25 -- cosseno: pega quem esta ate uns 75 graus para cada lado
local CLOSE = 14 -- tao perto assim vale ate de costas

local function blocked(from: Vector3, to: Vector3): boolean
	local ignore: { Instance } = CollectionService:GetTagged("Alvo")
	for _, name in { "Invocados", "Efeito" } do
		local other = workspace:FindFirstChild(name)
		if other then
			table.insert(ignore, other)
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore
	params.RespectCanCollide = true
	return workspace:Raycast(from, to - from, params) ~= nil
end

-- HumanoidRootPart do melhor alvo ate `reach` studs: perto e na direcao para onde `root` olha, sem parede no meio.
function Mira.alvo(root: BasePart, reach: number): BasePart?
	local look = root.CFrame.LookVector
	local best: BasePart?, lowest = nil, math.huge
	for _, model in CollectionService:GetTagged("Alvo") do
		local part = model:FindFirstChild("HumanoidRootPart")
		if part and part:IsA("BasePart") and not model:GetAttribute("Derrotado") then
			local offset = part.Position - root.Position
			local distance = offset.Magnitude
			local level = offset * Vector3.new(1, 0, 1)
			local facing = if level.Magnitude > 0.1 then level.Unit:Dot(look) else 1
			if distance <= reach and (facing >= FRONT or distance <= CLOSE) then
				local score = distance * (2.2 - facing)
				if score < lowest and not blocked(root.Position + Vector3.yAxis, part.Position + Vector3.yAxis) then
					best, lowest = part, score
				end
			end
		end
	end
	return best
end

return Mira
