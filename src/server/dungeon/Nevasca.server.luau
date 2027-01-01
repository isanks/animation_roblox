--!strict
-- O puzzle "Fogo na Nevasca": a pessoa pega fogo na fogueira e leva ate quatro lanternas de pedra. Correr gasta a chama e a
-- rajada a apaga, a nao ser atras de alguma coisa. Cada lanterna fica acesa por um tempo; com as quatro juntas, a porta de
-- gelo derrete e a gruta entrega a Geada, a arma escondida do andar. Quando todos saem, o lugar volta ao comeco.
-- Cada lanterna tem quem a guarde (BANDOS): eles saem do gelo quando alguem chega perto, e apanhar gasta a chama.
-- O mapa vem de GeradorNevasca (workspace.Nevasca). Atributos para os clientes: no jogador, NaNevasca, Fogo (0 a 1) e
-- Abrigo; na lanterna, AcesaAte (relogio do servidor); na vila, Objetivo e PortaAberta.
-- Destino: ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Vento = require(ReplicatedStorage:WaitForChild("Vento") :: ModuleScript) :: any
local Itens = require(ReplicatedStorage:WaitForChild("Itens") :: ModuleScript) :: any
local Mochila = require(script.Parent:WaitForChild("Mochila") :: ModuleScript) :: any
local Masmorra = require(script.Parent:WaitForChild("Masmorra") :: ModuleScript) :: any

local STAYS_LIT = 120 -- segundos que uma lanterna fica acesa
local STILL, WALK, RUN, DASH = 1 / 45, 1 / 17, 1 / 2.4, 1 / 1.1 -- quanto da chama se perde por segundo em cada passo
local GUST = 1 / 0.9 -- e na rajada, sem abrigo
local SHELTER = 15 -- distancia de um abrigo, do lado de onde vem o vento
local TICK = 0.1
local HIT_COST = 0.3 -- quanto da chama some a cada golpe levado
local WAKE, CHASE = 24, 50 -- distancia do centro em que o bando surge e ate onde ele persegue; maior, tres bandos se juntam na praca

-- quem guarda cada lugar (x e z na vila). Sem `chama`, surge quando alguem chega perto. O Golem so vem quando a porta derrete
type Band = { centro: Vector3, chama: string?, quem: { { any } } }
local BANDOS: { [string]: Band } = {
	Lanterna1 = { centro = Vector3.new(-36, 0, -33), quem = { { "Congelado", -30, -36 }, { "Congelado", -28, -26 } } },
	Mirante = { centro = Vector3.new(38, 4, -64), quem = { { "Congelado", 33, -64 }, { "Dama", 42, -72 } } },
	Lago = { centro = Vector3.new(-33, 0, -98), quem = { { "Dama", -40, -110 }, { "Dama", -24, -106 } } },
	Lanterna4 = { centro = Vector3.new(20, 0, -112), quem = { { "Congelado", 22, -106 }, { "Congelado", 28, -107 }, { "Dama", 31, -112 } } },
	Santuario = { centro = Vector3.new(0, 0, -106), chama = "porta", quem = { { "Golem", 0, -110 }, { "Congelado", -9, -104 }, { "Dama", 7, -99 } } },
}
local FIRE, COLD = Color3.fromRGB(220, 96, 36), Color3.fromRGB(70, 76, 92)

local found = workspace:FindFirstChild("Nevasca")
if not found then
	return
end
local village = found :: any
local event = ReplicatedStorage:WaitForChild("Combate"):WaitForChild("Masmorra") :: RemoteEvent
local origin = village:GetAttribute("Origem") :: CFrame

local inside: { [Player]: boolean } = {}
local torches: { [Player]: Model } = {}
local door = village.PortaGelo.Bloco :: BasePart
local doorHome = door.CFrame
local lanterns: { Model } = {}
for i = 1, 4 do
	lanterns[i] = village.Lanternas["Lanterna" .. i]
end
local opened = false
local blade = village.Pedestal
local bladePrompt = blade.Toque:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt

local function living(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if humanoid and humanoid.Health > 0 and root then root :: BasePart else nil
end

local function tell(kind: string, ...: any)
	for player in inside do
		event:FireClient(player, kind, ...)
	end
end

---------------------------------------------------------------- quem guarda a vila

local ground = RaycastParams.new()
ground.FilterType, ground.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { village, workspace.Terrain }
local awake: { [string]: { [Model]: boolean } } = {} -- bandos que ja surgiram e quem resta deles
local round = 0 -- muda quando a vila volta ao comeco

local function summon(name: string)
	local band, mine = BANDOS[name], round
	awake[name] = {}
	tell("aviso", if band.chama then "Algo acordou na neve" else "O gelo se mexe")
	local crowd = 0
	for _ in inside do
		crowd += 1
	end
	for i, who in band.quem do
		task.delay(0.35 * (i - 1), function()
			if mine ~= round then
				return
			end
			local above = origin * Vector3.new(who[2], 24, who[3])
			local hit = workspace:Raycast(above, Vector3.new(0, -40, 0), ground)
			local at = if hit then hit.Position else above - Vector3.new(0, 24, 0)
			local foe = (origin * band.centro - at) * Vector3.new(1, 0, 1)
			awake[name][Masmorra.nascer(who[1], "Vila" .. name, if foe.Magnitude > 0.5 then CFrame.lookAlong(at, foe) else CFrame.new(at), crowd)] = true
		end)
	end
end

for name, band in BANDOS do
	local center = origin * band.centro
	Masmorra.lugares["Vila" .. name] = {
		dentro = function(p: Vector3): boolean
			return ((p - center) * Vector3.new(1, 0, 1)).Magnitude < CHASE and math.abs(p.Y - center.Y) < 30
		end,
		caiu = function(model: Model)
			local left = awake[name]
			if left and left[model] then
				left[model] = nil
				if next(left) == nil then
					tell("aviso", "O caminho est\u{E1} livre")
				end
			end
		end,
	}
end

local function dismiss()
	round += 1
	for _, left in awake do
		for model in left do
			model:Destroy()
		end
	end
	awake = {}
end

---------------------------------------------------------------- fogo nas maos

local function drop(player: Player, why: string?)
	player:SetAttribute("Fogo", nil)
	player:SetAttribute("Abrigo", nil)
	if torches[player] then
		torches[player]:Destroy()
		torches[player] = nil
	end
	if why then
		event:FireClient(player, "aviso", why)
	end
end

local function take(player: Player)
	local root = living(player)
	local arm = root and (root.Parent :: Instance):FindFirstChild("Left Arm") :: BasePart?
	if not arm then
		return
	end
	drop(player)
	local model = Instance.new("Model")
	model.Name = "Tocha"
	local function part(size: Vector3, off: CFrame, color: Color3, material: Enum.Material, clear: number?): Part
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Transparency = size, color, material, clear or 0
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.CFrame = (arm :: BasePart).CFrame * off
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = arm, p, p
		p.Parent = model
		return p
	end
	local hand = CFrame.new(0, -0.9, -0.1) * CFrame.Angles(math.rad(-78), 0, 0) -- em pe com o braco erguido (NevascaVisual ergue)
	part(Vector3.new(0.3, 2.4, 0.3), hand * CFrame.new(0, 0.7, 0), Color3.fromRGB(92, 60, 38), Enum.Material.Wood)
	part(Vector3.new(0.5, 0.6, 0.5), hand * CFrame.new(0, 1.9, 0), Color3.fromRGB(58, 40, 34), Enum.Material.Fabric)
	local flame = part(Vector3.new(0.5, 0.3, 0.5), hand * CFrame.new(0, 2.3, 0), FIRE, Enum.Material.Neon, 1)
	flame.Name = "Chama"
	for _, e in (lanterns[1] :: any).Chama:GetChildren() do
		if e:IsA("ParticleEmitter") then
			local copy = e:Clone()
			copy.Rate *= 2.2
			copy.Enabled, copy.Parent = true, flame
		end
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = Color3.fromRGB(255, 162, 78), 24, 0.8, true, flame
	model.Parent = player.Character
	torches[player] = model
	player:SetAttribute("Fogo", 1)
end

---------------------------------------------------------------- lanternas e porta

local function lit(model: Model): boolean
	return ((model:GetAttribute("AcesaAte") :: number?) or 0) > workspace:GetServerTimeNow()
end

local function showLantern(i: number, on: boolean)
	local core = (lanterns[i] :: any).Chama :: BasePart
	core.Transparency = if on then 0.1 else 1
	for _, e in core:GetChildren() do
		if e:IsA("ParticleEmitter") or e:IsA("Light") then
			e.Enabled = on
		end
	end
	local mark = village.Marcas["Marca" .. i] :: BasePart -- a chama de pedra em cima da porta
	mark.Material = if on then Enum.Material.Neon else Enum.Material.Slate
	mark.Color = if on then FIRE else COLD
	local light = mark:FindFirstChildOfClass("PointLight")
	if light then
		light.Enabled = on
	end
	local prompt = (lanterns[i] :: any).Toque:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = not on
	end
end

local function count(): number
	local n = 0
	for _, model in lanterns do
		n += if lit(model) then 1 else 0
	end
	return n
end

local function goal()
	local n = count()
	village:SetAttribute("Objetivo", if opened then "A porta do santu\u{E1}rio derreteu" elseif n == 0 then "Pegue fogo na fogueira da pra\u{E7}a" else "Acenda as lanternas de pedra (" .. n .. "/4)")
end

local function moveDoor(open: boolean)
	opened = open
	village:SetAttribute("PortaAberta", open)
	bladePrompt.Enabled = open
	if not open then
		door.CFrame, door.Transparency, door.CanCollide = doorHome, 0.12, true
		for _, other in village.PortaGelo:GetChildren() do
			if other ~= door and other:IsA("BasePart") and other:GetAttribute("Era") then
				other.Transparency = other:GetAttribute("Era") :: number
			end
		end
		return
	end
	tell("titulo", "O gelo cedeu", "algo brilha dentro da gruta")
	local info = TweenInfo.new(3.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(door, info, { CFrame = doorHome - Vector3.new(0, 11.6, 0), Transparency = 0.6 }):Play()
	for _, other in village.PortaGelo:GetChildren() do
		if other ~= door and other:IsA("BasePart") then
			other:SetAttribute("Era", other.Transparency)
			TweenService:Create(other, TweenInfo.new(1), { Transparency = 1 }):Play()
		end
	end
	task.delay(3.4, function()
		if opened then
			door.CanCollide, door.Transparency = false, 1
		end
	end)
end

local function light(player: Player, i: number)
	if not inside[player] or lit(lanterns[i]) then
		return
	end
	if not player:GetAttribute("Fogo") then
		event:FireClient(player, "aviso", "Est\u{E1} fria. Falta fogo")
		return
	end
	drop(player)
	lanterns[i]:SetAttribute("AcesaAte", workspace:GetServerTimeNow() + STAYS_LIT)
	showLantern(i, true)
	if count() == #lanterns then
		for _, model in lanterns do
			model:SetAttribute("AcesaAte", math.huge)
		end
		moveDoor(true)
		task.delay(1.6, summon, "Santuario")
	else
		tell("aviso", "A lanterna acendeu (" .. count() .. "/4)")
	end
	goal()
end

local function reset()
	dismiss()
	for i, model in lanterns do
		model:SetAttribute("AcesaAte", nil)
		showLantern(i, false)
	end
	moveDoor(false)
	goal()
end

---------------------------------------------------------------- entrar e sair

local function place(player: Player, at: CFrame, floor: string?) -- floor: nome do andar, quando acabou de entrar
	local root = living(player)
	if not root then
		return
	end
	event:FireClient(player, "escurece")
	root.Anchored = true
	pcall(player.RequestStreamAroundAsync, player, at.Position, 4)
	if living(player) == root then
		(player.Character :: Model):PivotTo(at)
	end
	root.Anchored = false
	event:FireClient(player, "clareia", floor)
end
local START = origin * CFrame.new(0, 3.4, -4)

local function enter(player: Player)
	if inside[player] or not living(player) then
		return
	end
	if next(inside) == nil then
		reset()
	end
	inside[player] = true
	player:SetAttribute("NaNevasca", true)
	place(player, START, "nevasca")
	event:FireClient(player, "titulo", "Vila da Nevasca", "2\u{BA} andar do abismo")
end

local function leave(player: Player)
	inside[player] = nil
	drop(player)
	player:SetAttribute("NaNevasca", nil)
	if next(inside) == nil then
		dismiss()
	end
end

village.PortalEntrada.Toque:FindFirstChildOfClass("ProximityPrompt").Triggered:Connect(enter)
Masmorra.liberar(village.PortalEntrada.Toque:FindFirstChildOfClass("ProximityPrompt"))
village.PortalSaida.Toque:FindFirstChildOfClass("ProximityPrompt").Triggered:Connect(function(player: Player)
	if inside[player] then
		leave(player)
		place(player, village.PortalEntrada:GetPivot() * CFrame.new(0, 3.4, -8))
	end
end)
village.Fogueira.Toque:FindFirstChildOfClass("ProximityPrompt").Triggered:Connect(function(player: Player)
	if inside[player] then
		take(player)
	end
end)
for i in lanterns do
	(lanterns[i] :: any).Toque:FindFirstChildOfClass("ProximityPrompt").Triggered:Connect(function(player: Player)
		light(player, i)
	end)
end

---------------------------------------------------------------- a arma escondida

task.spawn(function()
	local source = ReplicatedStorage:WaitForChild("ArmasModelos"):WaitForChild("Geada")
	while not source:GetAttribute("Pronta") do -- ver RefazMalhas
		source:GetAttributeChangedSignal("Pronta"):Wait()
	end
	local shown = source:Clone()
	shown.Name, shown.Anchored = "Geada", true
	local outline = shown:FindFirstChild("Contorno")
	if outline then
		outline:Destroy() -- aparecia atraves da porta
	end
	for _, piece in shown:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.Anchored = true
		end
	end
	shown:PivotTo(CFrame.new(blade.Lugar.Position + Vector3.new(0, 2.6, 0)) * CFrame.Angles(math.rad(-90), 0, 0)) -- de ponta para baixo; PivotTo leva as pecas junto
	shown.Parent = blade
end)
bladePrompt.Triggered:Connect(function(player: Player)
	if not inside[player] or not opened then
		return
	end
	if player:GetAttribute("Tem_Geada") then
		event:FireClient(player, "aviso", "A Geada j\u{E1} est\u{E1} na sua mochila")
		return
	end
	player:SetAttribute("Tem_Geada", true)
	event:FireClient(player, "titulo", "Geada", "arma escondida da Vila da Nevasca")
	player:SetAttribute("PedeArma", "Espada/Geada") -- Movimento troca a arma e apaga o pedido
	task.delay(1, player.SetAttribute, player, "PedeArma", nil)
	task.delay(2.5, function() -- a armadura que estava com ela
		for _, item in Itens.LISTA do
			if item.id == "nevasca" then
				event:FireClient(player, "item", item.id, Mochila.dar(player, item))
			end
		end
	end)
end)

---------------------------------------------------------------- vento e chama

local params = RaycastParams.new()
params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { village, workspace.Terrain }
local function sheltered(root: BasePart): boolean
	local from, way = root.Position + Vector3.new(0, 0.5, 0), -Vento.DIRECAO * SHELTER
	for _ = 1, 4 do
		local hit = workspace:Raycast(from, way, params)
		if not hit then
			return false
		end
		if (hit.Instance :: BasePart).Transparency < 0.9 then -- as paredes invisiveis nao seguram o vento
			return true
		end
		local left = way.Magnitude - hit.Distance - 0.3
		if left <= 0 then
			return false
		end
		from, way = hit.Position + way.Unit * 0.3, way.Unit * left
	end
	return false
end

-- cada golpe levado come um pedaco da chama
local function burnByHits(player: Player, character: Instance)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local health = humanoid.Health
	humanoid.HealthChanged:Connect(function(now)
		local fire = player:GetAttribute("Fogo") :: number?
		if fire and now < health - 1 then
			if fire > HIT_COST then
				player:SetAttribute("Fogo", fire - HIT_COST)
			else
				drop(player, "O golpe apagou o fogo")
			end
		end
		health = now
	end)
end

local function watch(player: Player)
	if player.Character then
		task.spawn(burnByHits, player, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		drop(player)
		character:WaitForChild("HumanoidRootPart")
		burnByHits(player, character)
		task.wait(0.3)
		if inside[player] then
			place(player, START)
		end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end
Players.PlayerRemoving:Connect(leave)

reset()
while true do
	task.wait(TICK)
	if next(inside) == nil then
		continue
	end
	local force = Vento.forca(workspace:GetServerTimeNow())
	for player in inside do
		local fire = player:GetAttribute("Fogo") :: number?
		local root = living(player)
		if root then
			local at = origin:PointToObjectSpace(root.Position)
			for name, band in BANDOS do
				if not awake[name] and not band.chama and ((at - band.centro) * Vector3.new(1, 0, 1)).Magnitude < WAKE then
					summon(name)
				end
			end
		end
		if fire and not root then
			drop(player)
		elseif fire and root then
			local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			local safe = sheltered(root)
			local loss = if speed > 30 then DASH elseif speed > 11 then RUN elseif speed > 1 then WALK else STILL
			if not safe then
				loss += GUST * force
			end
			fire -= loss * TICK
			if fire <= 0 then
				drop(player, if force > 0.3 then "O vento apagou o fogo" else "O fogo se apagou")
			else
				player:SetAttribute("Fogo", fire)
				player:SetAttribute("Abrigo", safe)
				local flame = torches[player] and torches[player]:FindFirstChild("Chama")
				local glow = flame and flame:FindFirstChildOfClass("PointLight")
				if glow then
					glow.Brightness, glow.Range = 0.2 + 0.6 * fire, 12 + 12 * fire
				end
			end
		end
	end
	if not opened then
		for i, model in lanterns do
			if model:GetAttribute("AcesaAte") and not lit(model) then
				model:SetAttribute("AcesaAte", nil)
				showLantern(i, false)
				tell("aviso", "Uma lanterna se apagou")
				goal()
			end
		end
	end
end
