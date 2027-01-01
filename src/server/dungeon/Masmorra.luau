--!strict
-- As regras da dungeon: portal, salas com ondas de inimigos, portoes, alavancas, armadilhas, baus, itens e volta ao ultimo ponto.
-- O mapa vem de GeradorCastelo; tudo aqui le nomes, atributos e tags dele, entao outro andar funciona com o mesmo codigo.
-- Atributos de uma sala: Ordem, Titulo, Selo (parede que fecha durante a luta), Abre (portao que abre no fim), Alavancas, Chefe, Porta.
-- Outro lugar com inimigos (a vila, em Nevasca) usa nascer() e lugares; avisos no chao, flechas e orbes valem para os dois.
-- Combate chama iniciar() uma vez. Destino: ServerScriptService

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Cerebro = require(script.Parent:WaitForChild("CerebroInimigos") :: ModuleScript) :: any
local Inimigos = require(ReplicatedStorage:WaitForChild("Inimigos") :: ModuleScript) :: any
local Itens = require(ReplicatedStorage:WaitForChild("Itens") :: ModuleScript) :: any
local Armas = require(ReplicatedStorage:WaitForChild("Armas") :: ModuleScript) :: any
local Mochila = require(script.Parent:WaitForChild("Mochila") :: ModuleScript) :: any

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

-- asleep: estatuas que esperam a onda delas
type Room = { box: BasePart, state: string, wave: number, waves: number, alive: { [any]: boolean }, asleep: { [Attachment]: Model }, pulled: number, token: number, lonely: number }
local rooms: { [string]: Room } = {}
-- lugares fora do castelo, pelo atributo Sala do inimigo: dentro(ponto) = ate onde ele persegue; caiu(modelo) = morreu;
-- onda(n) = o chefe de la chamou ajuda
local places: { [string]: { dentro: (Vector3) -> boolean, caiu: (Model) -> (), onda: ((number) -> ())? } } = {}
Masmorra.lugares = places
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

-- quem esta em algum andar; os efeitos das lutas vao para todos eles
local function people(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("NaMasmorra") or player:GetAttribute("NaNevasca") then
			table.insert(list, player)
		end
	end
	return list
end
local function shout(kind: string, ...: any)
	for _, player in people() do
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

local function toughen(model: Model, kind: string, crowd: number)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local health = math.round(Inimigos[kind].vida * (1 + HEALTH_PER_PLAYER * math.max(0, crowd - 1)))
	humanoid.MaxHealth, humanoid.Health = health, health
end

-- a vida de um inimigo que ja estava de pe, para quantas pessoas chegaram
function Masmorra.reforcar(model: Model, crowd: number)
	toughen(model, model:GetAttribute("Inimigo") :: string, crowd)
end

-- derruba alguem sem ninguem ter batido
function Masmorra.derrubar(model: Model)
	api.derrubar(model)
end

-- O portal de um andar so responde quando RefazMalhas terminou os inimigos: copiados antes, sairiam pequenos e sem armadura
function Masmorra.liberar(prompt: ProximityPrompt)
	prompt.Enabled = false
	task.spawn(function()
		for _, model in ReplicatedStorage:WaitForChild("InimigosModelos"):GetChildren() do
			while not model:GetAttribute("Pronta") do
				task.wait(0.2)
			end
		end
		prompt.Enabled = true
	end)
end

-- Poe um inimigo de pe em `floor` (o chao). crowd = quantas pessoas ele vai enfrentar.
function Masmorra.nascer(kind: string, place: string, floor: CFrame, crowd: number, asleep: boolean?, fixed: boolean?): Model
	local spec = Inimigos[kind]
	local model = ReplicatedStorage.InimigosModelos[kind]:Clone()
	toughen(model, kind, crowd)
	model:SetAttribute("Inimigo", kind)
	model:SetAttribute("Sala", place)
	model:SetAttribute("Dormindo", asleep or nil)
	model:SetAttribute("Fixo", fixed or nil)
	model.PrimaryPart = model.HumanoidRootPart
	model:PivotTo(floor + Vector3.new(0, 3 * (spec.escala or 1) + 0.1, 0))
	model.Parent = enemies
	CollectionService:AddTag(model, "Alvo")
	if not asleep then
		shout("nasce", floor.Position, spec.escala or 1, spec.gelo)
	end
	return model
end

-- A entrada de um chefe. Se alguem em `list` ainda nao a viu, todos assistem a cena inteira (podem pular juntos); se todos ja viram,
-- ele so acorda mais depressa. `valid` diz se a luta ainda e a mesma. Devolve true quando ele pode comecar a lutar.
local seen: { [Player]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any
local skipped: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Masmorra.entrada(model: Model, kind: string, list: { Player }, valid: () -> boolean): boolean
	local show = Inimigos[kind].entrada
	local full = false
	for _, player in list do
		seen[player] = seen[player] or {}
		full = full or not seen[player][kind]
		seen[player][kind], skipped[player] = true, nil
	end
	local function rest(time: number): boolean -- true = todos pediram para pular
		local stop = os.clock() + time
		while os.clock() < stop and valid() and model.Parent do
			local left = false
			for _, player in list do
				left = left or player.Parent ~= nil and not skipped[player]
			end
			if not left then
				return true
			end
			task.wait(0.05)
		end
		return false
	end
	local function say(...: any)
		for _, player in list do
			if player.Parent then
				event:FireClient(player, ...)
			end
		end
	end
	if full then
		say("entrada", model, true)
		local jump = rest(show.acorda)
		if valid() and not jump then
			model:SetAttribute("Despertando", 0)
			jump = rest(show.fim - show.acorda)
		end
		if jump then
			say("entrada", model, false)
			task.wait(0.5)
		end
	else
		say("titulo", Inimigos[kind].nome, show.sub)
		model:SetAttribute("Despertando", show.curta[1])
		task.wait((show.fim - show.acorda - show.curta[1]) / show.curta[2])
	end
	if not valid() or not model.Parent then
		say("entrada", model, false)
		return false
	end
	say("chefe", model, Inimigos[kind].nome)
	model:SetAttribute("Dormindo", nil)
	return true
end

local function spawnEnemy(room: string, at: Attachment, asleep: boolean?): Model
	local high = at.Position.Y > -((at.Parent :: BasePart).Size.Y / 2) + 9
	return Masmorra.nascer(at.Name, room, at.WorldCFrame - Vector3.new(0, 3, 0), countInside(), asleep, at.Name == "Besteiro" and high)
end

-- as estatuas ficam no lugar desde o comeco
local function lull(name: string, room: Room)
	for _, at in room.box:GetChildren() do
		if at:IsA("Attachment") and Inimigos[at.Name].estatua and not room.asleep[at] then
			room.asleep[at] = spawnEnemy(name, at, true)
		end
	end
end

local function startWave(name: string, room: Room, wave: number)
	room.wave = wave
	local woken = 0
	for _, at in room.box:GetChildren() do
		if at:IsA("Attachment") and at:GetAttribute("Onda") == wave and not (Inimigos[at.Name].chefe) then
			local statue = room.asleep[at]
			if statue and statue.Parent then
				room.asleep[at], room.alive[statue] = nil, true
				toughen(statue, at.Name, countInside())
				task.delay(woken * 1.5, function() -- uma por vez: dois mergulhos juntos nao dao chance
					if statue.Parent then
						statue:SetAttribute("Dormindo", nil)
						shout("desperta", at.WorldPosition)
					end
				end)
				woken += 1
			else
				room.alive[spawnEnemy(name, at)] = true
			end
			task.wait(0.12)
		end
	end
end

local function clearRoom(room: Room)
	room.token += 1
	for model in room.alive do
		model:Destroy()
	end
	for _, statue in room.asleep do
		statue:Destroy()
	end
	room.alive, room.asleep = {}, {}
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
	if not room.box:GetAttribute("Chefe") then
		tell("titulo", room.box:GetAttribute("Titulo"), nil)
	end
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
		local king = next(room.alive)
		if king then
			toughen(king, "ReiOco", countInside())
			local list = {}
			for player in inside do
				table.insert(list, player)
			end
			Masmorra.entrada(king, "ReiOco", list, function()
				return room.token == token
			end)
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

local function give(player: Player, item: any)
	local result = Mochila.dar(player, item)
	if result == "repetido" then
		local _, humanoid = api.living(player)
		if humanoid then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 30)
		end
	end
	event:FireClient(player, "item", item.id, result)
end
Masmorra.dar = give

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
	if places[name] then
		places[name].caiu(model)
		return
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

local function place(player: Player, at: CFrame, floor: string?) -- floor: nome do andar, quando acabou de entrar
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
	event:FireClient(player, "clareia", floor)
end

local function setup()
	-- tudo de volta ao comeco
	finished, checkpoint = false, 1
	for _, room in rooms do
		clearRoom(room)
		room.state, room.wave = "espera", 0
		seal(room.box:GetAttribute("Selo") :: string?, false)
	end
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
	for name, room in rooms do
		if room.state == "espera" then
			lull(name, room)
		end
	end
	place(player, spotOf(checkpoint), "castelo")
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
	local room, other = rooms[name], places[name]
	if room then
		task.spawn(startWave, name, room, wave)
	elseif other and other.onda then
		other.onda(wave)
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

-- Flecha: o servidor anda com ela e fere quem ela encosta; os clientes so desenham. shape = "brasa" ou "gelo" para os feiticos.
local arrows = 0
function Masmorra.flecha(from: Vector3, dir: Vector3, speed: number, reach: number, damage: number, blow: number, shape: string?)
	arrows += 1
	local id = arrows
	shout("flecha", from, dir, speed, reach, shape, id)
	task.spawn(function()
		local gone = 0
		while gone < reach do
			local step = speed * RunService.Heartbeat:Wait()
			for _, player in people() do
				local root = api.living(player)
				if root then
					local offset = root.Position - from
					local along = math.clamp(offset:Dot(dir), gone, gone + step)
					local gap = offset - dir * along
					if flat(gap).Magnitude < 1.5 and math.abs(gap.Y) < 2.8 and api.ferir(player, damage, blow, false, if flat(dir).Magnitude > 0.1 then flat(dir).Unit else Vector3.zAxis) then
						shout("flechaFim", id)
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

-- O bau de um chefe pode trazer uma arma da colecao que a pessoa ainda nao tem. Devolve o nome dela.
local RELIC = 0.6
function Masmorra.reliquia(player: Player): string?
	local list = {}
	for _, name in Armas.COLECAO do
		if not player:GetAttribute("Tem_" .. name) then
			table.insert(list, name)
		end
	end
	if #list == 0 or random:NextNumber() > RELIC then
		return nil
	end
	local name = list[random:NextInteger(1, #list)]
	player:SetAttribute("Tem_" .. name, true)
	event:FireClient(player, "titulo", Armas.NOMES[name] or name, "arma lend\u{E1}ria do abismo")
	return name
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
			task.delay(7, Masmorra.reliquia, player)
			if not player:GetAttribute("Tem_Sentenca") then -- a espada do rei, ate a sala secreta do castelo existir
				task.delay(3, function()
					player:SetAttribute("Tem_Sentenca", true)
					event:FireClient(player, "titulo", "Senten\u{E7}a", "arma escondida do Castelo dos Ocos")
					player:SetAttribute("PedeArma", "Espada/Sentenca")
					task.delay(1, player.SetAttribute, player, "PedeArma", nil)
				end)
			end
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
	event.OnServerEvent:Connect(function(player: Player, what: unknown)
		if what == "pular" then -- so vale durante uma entrada: Masmorra.entrada limpa antes de comecar
			skipped[player] = true
		end
	end)
	enemies = Instance.new("Folder")
	enemies.Name, enemies.Parent = "Inimigos", workspace
	castle = workspace:FindFirstChild("Castelo")
	if not castle then
		return
	end
	given.flecha = Masmorra.flecha
	given.avisar = shout
	given.onda = summon
	given.naSala = function(name: string?, p: Vector3): boolean
		local other = name and places[name]
		if other then
			return other.dentro(p)
		end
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
			rooms[box.Name] = { box = box, state = "espera", wave = 0, waves = waves, alive = {}, asleep = {}, pulled = 0, token = 0, lonely = 0 }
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
			if model == entry then
				Masmorra.liberar(q)
			end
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
			Mochila.aplicar(player)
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
		hitAt[player] = nil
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
			end
			for _, player in people() do
				local root, humanoid = api.living(player)
				for _, orb in if root and humanoid then CollectionService:GetTagged("Orbe") else {} do
					if ((orb :: BasePart).Position - root.Position).Magnitude < 5 and humanoid.Health < humanoid.MaxHealth then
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
						lull(name, room)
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
