--!strict
-- Acende a aura de cada pessoa (VFX.Aura) pelo que ela usa: a arma lendaria na mao, a couraca lendaria no corpo. O elmo e o manto do
-- mesmo conjunto a deixam mais forte; a arma e a armadura que combinam a levam ao maximo. Some na cena de uma final, com a arma
-- guardada (a da arma), de longe e com a camera dentro do corpo.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Aura = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("Aura") :: ModuleScript) :: any

local FAR = 130
local ARMA: { [string]: string } = { Fogareu = "brasa", Sentenca = "ruina", Trovoada = "trovao", MareAlta = "mare", Minguante = "lua", Atropos = "fio", Geada = "gelo" }
-- pela couraca; o elmo e o manto do conjunto levam o nome dela
local COURACA: { [string]: string } = { forja = "brasa", ordem = "ruina", tempestade = "trovao", mare = "mare", vespera = "lua", espinheiro = "seiva", nevasca = "gelo", alvorada = "ouro" }
local DRAWN, CHEST, PIECE = 0.5, 0.34, 0.12

type Entry = { auras: { [string]: any }, goals: { [string]: number }, feet: number, grounded: boolean, look: number, seen: string }
local people: { [Model]: Entry } = {}
local params = RaycastParams.new()
params.FilterType, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, true

local function forget(character: Model)
	local entry = people[character]
	if entry then
		people[character] = nil
		for _, aura in entry.auras do
			aura.fim()
		end
	end
end

-- quanto cada tema pede agora
local function wanted(character: Model): { [string]: number }
	local goals: { [string]: number } = {}
	if character:GetAttribute("Cena") then
		return goals
	end
	local arm = character:FindFirstChild("Right Arm")
	local grip = arm and arm:FindFirstChild("Punho")
	if grip and grip:IsA("Motor6D") and grip.Enabled then
		local tema = ARMA[(character:GetAttribute("Estilo") :: string?) or ""]
		if tema then
			goals[tema] = DRAWN + 0.15 * ((character:GetAttribute("Calor") :: number?) or 0) -- a lamina quente alimenta a aura
		end
	end
	local chest = character:FindFirstChild("VesteCouraca")
	local set = chest and chest:GetAttribute("Item") :: string?
	local tema = COURACA[set or ""]
	if tema and set then
		local k = CHEST + 0.2 * ((character:GetAttribute("PoderCarga") :: number?) or 0)
		for _, name in { "VesteCoroa", "VesteManto" } do
			local piece = character:FindFirstChild(name)
			local item = piece and piece:GetAttribute("Item") :: string?
			if item and string.find(item, set, 1, true) then
				k += PIECE
			end
		end
		goals[tema] = math.min(1.15, (goals[tema] or 0) + k)
	end
	return goals
end

RunService.PreRender:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	local here: { [Model]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not root or not root:IsA("BasePart") or not humanoid then
			continue
		end
		here[character] = true
		local entry = people[character]
		if not entry then
			entry = { auras = {}, goals = {}, feet = root.Position.Y - 3, grounded = true, look = 0, seen = "" }
			people[character] = entry
		end
		local away = (camera.CFrame.Position - root.Position).Magnitude
		if now >= entry.look then
			entry.look = now + 0.1
			entry.goals = if humanoid.Health > 0 and away < FAR and away > 2.5 then wanted(character) else {}
			for tema, goal in entry.goals do
				if not entry.auras[tema] then
					entry.auras[tema] = Aura.nova(tema)
					if entry.auras[tema] and goal >= 0.3 then
						entry.auras[tema].surge()
					end
				elseif goal > (entry.auras[tema].goal or 0) + 0.3 then -- sacou a arma com a armadura ja acesa
					entry.auras[tema].surge()
				end
			end
		end
		if next(entry.auras) == nil then
			continue
		end
		-- os pes: o chao logo abaixo; no ar, a aura sobe com a pessoa
		params.FilterDescendantsInstances = { character }
		local hit = workspace:Raycast(root.Position, Vector3.yAxis * -5.5, params)
		local low = root.Position.Y - 3
		entry.grounded = hit ~= nil and hit.Position.Y > low - 1.2
		local want = if hit then math.max(hit.Position.Y, low - 0.4) else low
		entry.feet = if math.abs(want - entry.feet) > 6 then want else entry.feet + (want - entry.feet) * (1 - math.exp(-24 * dt))
		local feet = Vector3.new(root.Position.X, entry.feet, root.Position.Z)
		local top = 0
		for _, goal in entry.goals do
			top = math.max(top, goal)
		end
		for tema, aura in entry.auras do
			local goal = entry.goals[tema] or 0
			aura.goal = goal
			aura.idle = if goal > 0 then 0 else (aura.idle or 0) + dt
			if aura.idle > 1.2 then
				aura.fim()
				entry.auras[tema] = nil
			else
				aura.anda(feet, entry.grounded, root.AssemblyLinearVelocity, goal, dt, goal > 0 and goal < top)
			end
		end
	end
	for character in people do
		if not here[character] then
			forget(character)
		end
	end
end)
