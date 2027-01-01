--!strict
-- As regras da dungeon: portal, salas com ondas de inimigos, portoes, alavancas, armadilhas, baus, itens e volta ao ultimo ponto.
-- O mapa vem de GeradorCastelo; tudo aqui le nomes, atributos e tags dele, entao outro andar funciona com o mesmo codigo.
-- Atributos de uma sala: Ordem, Titulo, Selo (parede que fecha durante a luta), Abre (portao que abre no fim), Alavancas, Chefe, Porta.
-- Combate chama iniciar() uma vez. Destino: ServerScriptService

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Cerebro = require(script.Parent:WaitForChild("CerebroInimigos") :: ModuleScript) :: any
local Inimigos = require(ReplicatedStorage:WaitForChild("Inimigos") :: ModuleScript) :: any
local Itens = require(ReplicatedStorage:WaitForChild("Itens") :: ModuleScript) :: any

local Masmorra = {}

local HEALTH_PER_PLAYER = 0.6 -- vida a mais dos inimigos por pessoa alem da primeira
local ORB_CHANCE, ORB_HEAL = 0.4, 20
local DROP_CHANCE = 0.12
local FALL_DAMAGE, SPIKE_DAMAGE, BLADE_DAMAGE, DART_DAMAGE = 25, 18, 24, 12

local api: any
local event: RemoteEvent
local castle: Instance?
local random = Random.new()
local enemies: Folder

type Room = { box: BasePart, state: string, wave: number, waves: number, alive: { [any]: boolean }, pulled: number, token: number, lonely: number }
local rooms: { [string]: Room } = {}
local inside: { [Player]: boolean } = {}
local checkpoint = 1
local points: { BasePart } = {}
local running = false
local finished = false

local function flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

local function tell(kind: string, ...: any)
	for player in inside do
		event:FireClient(player, kind, ...)
	end
end

-- margin: folga para quem foi empurrado um pouco para fora durante a luta
local function within(box: BasePart, p: Vector3, margin: number?): boolean
	local at, half = box.CFrame:PointToObjectSpace(p), box.Size / 2 + Vector3.one * (margin or 0)
	return math.abs(at.X) <= half.X and math.abs(at.Y) <= half.Y and math.abs(at.Z) <= half.Z
end

local function countInside(): number
	local n = 0
	for _ in inside do
		n += 1
	end
	return n
end

---------------------------------------------------------------- portoes

local function gate(name: string?): Instance?
	return if name and castle then (castle :: any).Portoes:FindFirstChild(name) else nil
end

local function swing(root: BasePart, goal: CFrame, time: number, style: Enum.EasingStyle)
	if time <= 0 then
		root.CFrame = goal
	else
		TweenService:Create(root, TweenInfo.new(time, style, Enum.EasingDirection.InOut), { CFrame = goal }):Play()
	end
end

local function moveGate(name: string?, open: boolean, instant: boolean?)
	local model = gate(name)
	if not model or model:GetAttribute("Aberto") == open then
		return
	end
	model:SetAttribute("Aberto", open)
	local time = if instant then 0 else (model:GetAttribute("Tempo") or 2) :: number
	local function home(root: BasePart): CFrame
		local at = root:GetAttribute("Fechado") :: CFrame?
		if not at then
			at = root.CFrame
			root:SetAttribute("Fechado", at)
		end
		return at :: CFrame
	end
	local root = model:FindFirstChild("Raiz") :: BasePart?
	if root then
		local at = home(root)
		swing(root, if open then at + model:GetAttribute("Move") :: Vector3 else at, time, Enum.EasingStyle.Quad)
	else
		for _, leaf in model:GetChildren() do
			local hinge = leaf:FindFirstChild("Raiz") :: BasePart
			local at = home(hinge)
			swing(hinge, if open then at * CFrame.Angles(0, math.rad(leaf:GetAttribute("Gira") :: number), 0) else at, time, Enum.EasingStyle.Sine)
		end
	end
	if not instant then
		tell("portao", model, open)
	end
end

local function seal(name: string?, on: boolean)
	local wall = gate(name) :: BasePart?
	if wall then
		wall.CanCollide = on
		wall:SetAttribute("Ligado", on)
	end
end

---------------------------------------------------------------- inimigos

local function spawnEnemy(room: string, at: Attachment, asleep: boolean?): Model
	local kind = at.Name
	local spec = Inimigos[kind]
	local model = ReplicatedStorage.InimigosModelos[kind]:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local health = math.round(spec.vida * (1 + HEALTH_PER_PLAYER * math.max(0, countInside() - 1)))
	humanoid.MaxHealth, humanoid.Health = health, health
	model:SetAttribute("Inimigo", kind)
	model:SetAttribute("Sala", room)
	model:SetAttribute("Dormindo", asleep or nil)
	model:SetAttribute("Fixo", if kind == "Besteiro" and at.Position.Y > -((at.Parent :: BasePart).Size.Y / 2) + 9 then true else nil)
	model.PrimaryPart = model.HumanoidRootPart
	model:PivotTo(at.WorldCFrame + Vector3.new(0, 3 * (spec.escala or 1) - 2.9, 0))
	model.Parent = enemies
	CollectionService:AddTag(model, "Alvo")
	if not asleep then
		tell("nasce", at.WorldPosition - Vector3.new(0, 3, 0), spec.escala or 1)
	end
	return model
end

local function startWave(name: string, room: Room, wave: number)
	room.wave = wave
	for _, at in room.box:GetChildren() do
		if at:IsA("Attachment") and at:GetAttribute("Onda") == wave and not (Inimigos[at.Name].chefe) then
			room.alive[spawnEnemy(name, at)] = true
			task.wait(0.12)
		end
	end
end

local function clearRoom(room: Room)
	room.token += 1
	for model in room.alive do
		model:Destroy()
	end
	room.alive = {}
end

local function prompts(on: boolean)
	for _, lever in CollectionService:GetTagged("Alavanca") do
		local q = lever:FindFirstChildWhichIsA("ProximityPrompt", true)
		if q then
			q.Enabled = on and not lever:GetAttribute("Puxada")
		end
	end
end

local function goal(text: string?)
	if castle then
		castle:SetAttribute("Objetivo", text)
	end
end

local function openWay(room: Room)
	room.state = "vencida"
	seal(room.box:GetAttribute("Selo") :: string?, false)
	moveGate(room.box:GetAttribute("Abre") :: string?, true)
	if not room.box:GetAttribute("Livre") then
		tell("aviso", "O caminho se abriu")
		goal(if room.box:GetAttribute("Chefe") then "Abra o ba\u{FA} do rei" else "Siga em frente")
	end
end

local function startRoom(name: string, room: Room)
	room.state, room.pulled = "luta", 0
	room.token += 1
	local token = room.token
	tell("titulo", room.box:GetAttribute("Titulo"), nil)
	if room.box:GetAttribute("Livre") then
		startWave(name, room, 1)
		return
	end
	goal(if room.box:GetAttribute("Chefe") then "Derrote o Rei Oco" else "Derrote os ocos")
	task.wait(if room.box:GetAttribute("Selo") or room.box:GetAttribute("Porta") then 1.6 else 0.3)
	if room.token ~= token then
		return
	end
	-- quem ficou para tras entra junto
	local wall = gate(room.box:GetAttribute("Selo") :: string? or room.box:GetAttribute("Porta") :: string?)
	if wall then
		local first = room.box.CFrame * CFrame.new(0, -room.box.Size.Y / 2 + 4, room.box.Size.Z / 2 - 6)
		for player in inside do
			local root = api.living(player)
			if root and not within(room.box, root.Position) then
				local character = player.Character :: Model
				character:PivotTo(first)
			end
		end
	end
	seal(room.box:GetAttribute("Selo") :: string?, true)
	moveGate(room.box:GetAttribute("Porta") :: string?, false)
	if room.box:GetAttribute("Chefe") then
		for model in room.alive do
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local health = math.round(Inimigos.ReiOco.vida * (1 + HEALTH_PER_PLAYER * math.max(0, countInside() - 1)))
			humanoid.MaxHealth, humanoid.Health = health, health
			tell("chefe", model, Inimigos[model:GetAttribute("Inimigo")].nome)
			task.wait(2.6)
			if room.token == token then
				model:SetAttribute("Dormindo", nil)
			end
		end
	else
		startWave(name, room, 1)
	end
end

local function roomWon(name: string, room: Room)
	if room.wave < room.waves and not room.box:GetAttribute("Chefe") then
		local token = room.token
		room.state = "pausa"
		tell("aviso", "Mais deles se levantam")
		task.wait(1.8)
		if room.token == token then
			startWave(name, room, room.wave + 1)
			room.state = "luta"
		end
	elseif room.box:GetAttribute("Alavancas") then
		room.state = "alavancas"
		seal(room.box:GetAttribute("Selo") :: string?, false)
		prompts(true)
		tell("aviso", "Duas alavancas destrancam o port\u{E3}o")
		goal("Puxe as alavancas nos mezaninos (0/2)")
	else
		openWay(room)
	end
end

---------------------------------------------------------------- itens

local bags: { [Player]: { [string]: any } } = {}

local function applyBag(player: Player)
	local dano, vida, guarda, furto = 0, 0, 0, 0
	for _, item in bags[player] or {} do
		dano += item.dano or 0
		vida += item.vida or 0
		guarda += item.guarda or 0
		furto += item.furto or 0
	end
	player:SetAttribute("BonusDano", dano)
	player:SetAttribute("BonusGuarda", guarda)
	player:SetAttribute("BonusFurto", furto)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local extra = math.max(0, 100 + vida - humanoid.MaxHealth)
		humanoid.MaxHealth = 100 + vida
		if humanoid.Health > 0 then
			humanoid.Health += extra
		end
	end
end

local function give(player: Player, item: any)
	local bag = bags[player] or {}
	bags[player] = bag
	local old = bag[item.onde]
	local better = not old or item.raridade > old.raridade
	if better then
		bag[item.onde] = item
		applyBag(player)
	else
		local _, humanoid = api.living(player)
		if humanoid then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 30)
		end
	end
	event:FireClient(player, "item", item.id, better)
end

local function dropOrb(at: Vector3)
	local orb = Instance.new("Part")
	orb.Shape, orb.Size, orb.Position = Enum.PartType.Ball, Vector3.one * 1.1, at
	orb.Color, orb.Material = Color3.fromRGB(255, 84, 104), Enum.Material.Neon
	orb.Anchored, orb.CanCollide, orb.CanQuery, orb.CanTouch = true, false, false, false
	orb.Name = "Orbe"
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = orb.Color, 10, 1.6, orb
	orb.Parent = enemies
	CollectionService:AddTag(orb, "Orbe")
	task.delay(25, orb.Destroy, orb)
end

-- Combate avisa que um inimigo caiu de vez.
function Masmorra.morreu(target: any, killer: Player?)
	local model: Model = target.model
	local name = model:GetAttribute("Sala") :: string
	local room = rooms[name]
	local boss = target.kind.chefe
	task.delay(if boss then 5.2 else 2.6, model.Destroy, model)
	if killer then
		local steal = killer:GetAttribute("BonusFurto") :: number? or 0
		local _, humanoid = api.living(killer)
		if humanoid and steal > 0 then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + steal)
		end
		if random:NextNumber() < DROP_CHANCE and not boss then
			give(killer, Itens.sortear(random, { 80, 20, 0, 0 }))
		end
	end
	if random:NextNumber() < ORB_CHANCE and not boss then
		dropOrb(target.root.Position - Vector3.new(0, 1, 0))
	end
	if not room then
		return
	end
	room.alive[model] = nil
	if boss then
		finished = true
		for other in room.alive do -- sem o rei, a guarda desaba
			api.derrubar(other)
		end
		room.alive = {}
		tell("chefe", nil)
		task.delay(3.4, function()
			tell("titulo", "Rei Oco derrotado", "o tesouro est\u{E1} aberto")
			openWay(room)
		end)
	elseif next(room.alive) == nil and room.state == "luta" then
		task.spawn(roomWon, name, room)
	end
end

---------------------------------------------------------------- entrar, cair, voltar

local function spotOf(index: number): CFrame
	return points[index].CFrame
end

local function place(player: Player, at: CFrame)
	local root = api.living(player)
	if not root then
		return
	end
	event:FireClient(player, "escurece")
	root.Anchored = true
	pcall(player.RequestStreamAroundAsync, player, at.Position, 4)
	if api.living(player) == root then
		(player.Character :: Model):PivotTo(at + Vector3.new(random:NextNumber(-3, 3), 0.5, random:NextNumber(-2, 2)))
	end
	root.Anchored = false
end

local function setup()
	-- tudo de volta ao comeco
	finished, checkpoint = false, 1
	for _, room in rooms do
		clearRoom(room)
		room.state, room.wave = "espera", 0
		seal(room.box:GetAttribute("Selo") :: string?, false)
	end
	enemies:ClearAllChildren()
	for _, model in (castle :: any).Portoes:GetChildren() do
		if model:IsA("Model") then
			moveGate(model.Name, model.Name == "PortaoTrono", true)
		end
	end
	for _, lever in CollectionService:GetTagged("Alavanca") do
		lever:SetAttribute("Puxada", nil)
	end
	prompts(false)
	for _, chest in CollectionService:GetTagged("Bau") do
		chest:SetAttribute("Aberto", nil)
		local hinge = (chest :: any).Tampa.Dobradica :: BasePart
		if hinge:GetAttribute("Fechado") then
			hinge.CFrame = hinge:GetAttribute("Fechado") :: CFrame
		end
		local q = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
		if q then
			q.Enabled = true
		end
	end
	for _, fountain in CollectionService:GetTagged("Fonte") do
		fountain:SetAttribute("Usada", nil)
		local q = fountain:FindFirstChildWhichIsA("ProximityPrompt", true)
		if q then
			q.Enabled = true
		end
	end
	castle:SetAttribute("SaidaAberta", false)
	goal("Atravesse a ponte")
end

local function throne()
	for name, room in rooms do
		if room.box:GetAttribute("Chefe") and next(room.alive) == nil and not finished then
			for _, at in room.box:GetChildren() do
				if at:IsA("Attachment") and Inimigos[at.Name].chefe then
					room.alive[spawnEnemy(name, at, true)] = true
				end
			end
		end
	end
end

function Masmorra.entrar(player: Player)
	if not castle or inside[player] or not api.living(player) then
		return
	end
	if not running then
		running = true
		setup()
	end
	inside[player] = true
	player:SetAttribute("NaMasmorra", true)
	throne()
	place(player, spotOf(checkpoint))
	event:FireClient(player, "titulo", "Castelo dos Ocos", "1\u{BA} andar do abismo")
end

local function leave(player: Player)
	inside[player] = nil
	player:SetAttribute("NaMasmorra", nil)
	if next(inside) == nil then
		running = false
	end
end

function Masmorra.sair(player: Player)
	if not inside[player] then
		return
	end
	local exit = (castle :: any):FindFirstChild("PortalEntrada")
	leave(player)
	local at = if exit then exit:GetPivot() * CFrame.new(0, 3, 9) else CFrame.new(0, 5, 0)
	place(player, at)
end

-- Onda chamada pelo chefe.
local function summon(boss: Model, wave: number)
	local name = boss:GetAttribute("Sala") :: string
	local room = rooms[name]
	if room then
		task.spawn(startWave, name, room, wave)
	end
end

---------------------------------------------------------------- armadilhas: o relogio e o do servidor, igual para todos (ver MasmorraVisual)

local hitAt: { [Player]: { [Instance]: number } } = {}
local function trapHit(player: Player, trap: Instance, damage: number, direction: Vector3, heavy: boolean)
	local list = hitAt[player] or {}
	hitAt[player] = list
	if os.clock() - (list[trap] or 0) > 1 then
		if api.ferir(player, damage, if heavy then 7 else 6, heavy, direction) then
			list[trap] = os.clock()
		end
	end
end

local darts: { [Instance]: number } = {}
local function traps()
	local clock = workspace:GetServerTimeNow()
	local people: { { Player | BasePart } } = {}
	for player in inside do
		local root = api.living(player)
		if root then
			table.insert(people, { player, root })
		end
	end
	if #people == 0 then
		return
	end
	for _, trap in CollectionService:GetTagged("Espinhos") do
		local t = (clock / (trap:GetAttribute("Periodo") :: number) + (trap:GetAttribute("Fase") :: number)) % 1
		if t > 0.66 and t < 0.9 then
			local plate = trap:FindFirstChild("Placa") :: BasePart
			for _, p in people do
				local at = plate.CFrame:PointToObjectSpace((p[2] :: BasePart).Position)
				if math.abs(at.X) < plate.Size.X / 2 + 0.3 and math.abs(at.Z) < plate.Size.Z / 2 + 0.3 and at.Y > 0 and at.Y < 5 then
					trapHit(p[1] :: Player, trap, SPIKE_DAMAGE, -flat((p[2] :: BasePart).CFrame.LookVector).Unit, false)
				end
			end
		end
	end
	for _, trap in CollectionService:GetTagged("Pendulo") do
		local phase = 2 * math.pi * (clock / (trap:GetAttribute("Periodo") :: number) + (trap:GetAttribute("Fase") :: number))
		local a = math.rad(trap:GetAttribute("Angulo") :: number) * math.sin(phase)
		local long = (trap:GetAttribute("Comprimento") :: number) - 1.4
		local blade = (trap:GetAttribute("Centro") :: Vector3) + Vector3.new(math.sin(a), -math.cos(a), 0) * long
		for _, p in people do
			local gap = (p[2] :: BasePart).Position - blade
			if math.abs(gap.Z) < 1.5 and math.abs(gap.X) < 3.6 and math.abs(gap.Y) < 4.5 then
				trapHit(p[1] :: Player, trap, BLADE_DAMAGE, Vector3.new(math.sign(math.cos(phase)), 0, 0), true)
			end
		end
	end
	for _, trap in CollectionService:GetTagged("Seteira") do
		local turn = math.floor(clock / (trap:GetAttribute("Periodo") :: number) + (trap:GetAttribute("Fase") :: number))
		if darts[trap] ~= turn then
			local first = darts[trap] == nil
			darts[trap] = turn
			local from = trap:GetAttribute("Saida") :: CFrame
			if not first and (people[1][2] :: BasePart).Position.Z < from.Z + 90 then
				Masmorra.flecha(from.Position, from.LookVector, 60, trap:GetAttribute("Alcance") :: number, DART_DAMAGE, 6)
			end
		end
	end
end

-- Flecha: o servidor anda com ela e fere quem ela encosta; os clientes so desenham.
function Masmorra.flecha(from: Vector3, dir: Vector3, speed: number, reach: number, damage: number, blow: number)
	tell("flecha", from, dir, speed, reach)
	task.spawn(function()
		local gone = 0
		while gone < reach do
			local step = speed * RunService.Heartbeat:Wait()
			for player in inside do
				local root = api.living(player)
				if root then
					local offset = root.Position - from
					local along = math.clamp(offset:Dot(dir), gone, gone + step)
					local gap = offset - dir * along
					if flat(gap).Magnitude < 1.5 and math.abs(gap.Y) < 2.8 and api.ferir(player, damage, blow, false, if flat(dir).Magnitude > 0.1 then flat(dir).Unit else Vector3.zAxis) then
						tell("flechaFim", from + dir * along)
						return
					end
				end
			end
			gone += step
		end
	end)
end

---------------------------------------------------------------- ligar tudo

function Masmorra.puxar(lever: Instance)
	local room = rooms.Salao
	if lever:GetAttribute("Puxada") or not room or room.state ~= "alavancas" then
		return
	end
	lever:SetAttribute("Puxada", true)
	prompts(true)
	room.pulled += 1
	if room.pulled >= 2 then
		openWay(room)
	else
		goal("Puxe as alavancas nos mezaninos (1/2)")
		tell("aviso", "Falta uma")
	end
end

function Masmorra.abrirBau(chest: Instance)
	local q = chest:FindFirstChildWhichIsA("ProximityPrompt", true) :: ProximityPrompt
	if chest:GetAttribute("Aberto") or (chest:GetAttribute("Grande") and not finished) then
		return
	end
	chest:SetAttribute("Aberto", true)
	q.Enabled = false
	local hinge = (chest :: any).Tampa.Dobradica :: BasePart
	hinge:SetAttribute("Fechado", hinge.CFrame)
	TweenService:Create(hinge, TweenInfo.new(0.9, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = hinge.CFrame * CFrame.Angles(math.rad(105), 0, 0) }):Play()
	tell("bau", chest)
	task.wait(0.7)
	for player in inside do -- cada pessoa recebe o seu
		if chest:GetAttribute("Grande") then
			give(player, Itens.sortear(random, { 0, 15, 55, 30 }))
			task.delay(1.2, give, player, Itens.sortear(random, { 0, 60, 40, 0 }))
		else
			give(player, Itens.sortear(random, { 0, 75, 25, 0 }))
		end
	end
	if chest:GetAttribute("Grande") then
		goal("Volte pelo portal")
		local root = castle :: Instance
		root:SetAttribute("SaidaAberta", true)
	end
end

function Masmorra.iniciar(given: any)
	api = given
	event = given.evento
	enemies = Instance.new("Folder")
	enemies.Name, enemies.Parent = "Inimigos", workspace
	castle = workspace:FindFirstChild("Castelo")
	if not castle then
		return
	end
	given.flecha = Masmorra.flecha
	given.avisar = tell
	given.onda = summon
	given.naSala = function(name: string?, p: Vector3): boolean
		local room = name and rooms[name]
		return if room then within((room :: Room).box, p, 12) else false
	end
	Cerebro.iniciar(given)
	for _, box in (castle :: any).Salas:GetChildren() do
		if string.match(box.Name, "^Ponto%d") or box.Name == "Inicio" then
			points[if box.Name == "Inicio" then 1 else tonumber(string.match(box.Name, "%d+")) :: number] = box
		else
			local waves = 0
			for _, at in box:GetChildren() do
				waves = math.max(waves, at:GetAttribute("Onda") or 0)
				if at:IsA("Attachment") then
					at.Visible = false -- a marca verde serve so para arrastar no modo de edicao
				end
			end
			rooms[box.Name] = { box = box, state = "espera", wave = 0, waves = waves, alive = {}, pulled = 0, token = 0, lonely = 0 }
		end
	end
	for _, lever in CollectionService:GetTagged("Alavanca") do
		local q = lever:FindFirstChildWhichIsA("ProximityPrompt", true) :: ProximityPrompt
		q.Triggered:Connect(function()
			Masmorra.puxar(lever)
		end)
	end
	for _, chest in CollectionService:GetTagged("Bau") do
		local q = chest:FindFirstChildWhichIsA("ProximityPrompt", true) :: ProximityPrompt
		q.Triggered:Connect(function()
			Masmorra.abrirBau(chest)
		end)
	end
	for _, fountain in CollectionService:GetTagged("Fonte") do
		local q = fountain:FindFirstChildWhichIsA("ProximityPrompt", true) :: ProximityPrompt
		q.Triggered:Connect(function()
			if fountain:GetAttribute("Usada") then
				return
			end
			fountain:SetAttribute("Usada", true)
			q.Enabled = false
			for player in inside do
				local _, humanoid = api.living(player)
				if humanoid then
					humanoid.Health = humanoid.MaxHealth
				end
			end
			tell("cura")
		end)
	end
	local entry, exit = (castle :: Instance):FindFirstChild("PortalEntrada"), (castle :: Instance):FindFirstChild("PortalSaida", true)
	for model, act in { [entry or castle] = Masmorra.entrar, [exit or enemies] = Masmorra.sair } :: { [any]: any } do
		local q = model ~= castle and model:FindFirstChildWhichIsA("ProximityPrompt", true)
		if q then
			q.Triggered:Connect(act)
		end
	end
	(castle :: Instance):GetAttributeChangedSignal("SaidaAberta"):Connect(function()
		local q = exit and exit:FindFirstChildWhichIsA("ProximityPrompt", true)
		if q then
			q.Enabled = (castle :: Instance):GetAttribute("SaidaAberta") == true
		end
	end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("HumanoidRootPart")
			task.wait(0.2)
			applyBag(player)
			local _, humanoid = api.living(player)
			if humanoid then
				humanoid.Health = humanoid.MaxHealth
			end
			if inside[player] then
				place(player, spotOf(checkpoint))
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		bags[player], hitAt[player] = nil, nil
		if inside[player] then
			leave(player)
		end
	end)

	RunService.Heartbeat:Connect(function()
		if next(inside) then
			traps()
		end
	end)
	local depth = (castle :: Instance):GetAttribute("Fundo") :: number
	task.spawn(function()
		while true do
			task.wait(0.25)
			for player in inside do
				local root, humanoid = api.living(player)
				if not root or not humanoid then
					continue
				end
				if root.Position.Y < depth then
					humanoid.Health = math.max(0, humanoid.Health - FALL_DAMAGE)
					if humanoid.Health > 0 then
						root.AssemblyLinearVelocity = Vector3.zero
						task.spawn(place, player, spotOf(checkpoint))
					end
					continue
				end
				for i, point in points do -- ponto de volta: avanca quando alguem chega perto
					if i > checkpoint and (root.Position - point.Position).Magnitude < 14 then
						checkpoint = i
						tell("ponto")
					end
				end
				for _, orb in CollectionService:GetTagged("Orbe") do
					if (orb :: BasePart).Position ~= nil and ((orb :: BasePart).Position - root.Position).Magnitude < 5 and humanoid.Health < humanoid.MaxHealth then
						humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + ORB_HEAL)
						event:FireClient(player, "orbe", (orb :: BasePart).Position)
						orb:Destroy()
					end
				end
			end
			for name, room in rooms do
				local someone, around = false, false
				for player in inside do
					local root = api.living(player)
					if root then
						someone = someone or within(room.box, root.Position)
						around = around or within(room.box, root.Position, 24)
					end
				end
				if room.state == "espera" and someone then
					if room.waves > 0 then
						task.spawn(startRoom, name, room)
					else
						room.state = "vencida"
						tell("titulo", room.box:GetAttribute("Titulo"), nil)
					end
				elseif (room.state == "luta" or room.state == "pausa") and not finished then
					room.lonely = if around then 0 else room.lonely + 0.25
					if room.lonely > 2.5 then -- todos cairam: a sala recomeca
						room.lonely = 0
						clearRoom(room)
						room.state = "espera"
						seal(room.box:GetAttribute("Selo") :: string?, false)
						moveGate(room.box:GetAttribute("Porta") :: string?, true)
						if room.box:GetAttribute("Chefe") then
							tell("chefe", nil)
							throne()
						end
					end
				end
			end
		end
	end)
end

Masmorra.pensar = Cerebro.pensar
Masmorra.quebrar = Cerebro.quebrar

return Masmorra
