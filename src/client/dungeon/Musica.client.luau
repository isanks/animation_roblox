--!strict
-- A mesa de som: a musica de cada lugar e de cada chefe, o fundo, os sons soltos ao longe e o eco. O que toca onde fica em Trilhas;
-- o lugar vem do Clima (atributo Lugar da pessoa). A musica baixa e abafa nas cenas das finais e volta depois.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Trilhas = require(ReplicatedStorage:WaitForChild("Trilhas") :: ModuleScript) :: any

local player = Players.LocalPlayer
local random = Random.new()

---------------------------------------------------------------- os fios

local desk = Instance.new("Folder")
desk.Name, desk.Parent = "Mesa", SoundService
local function put(class: string, name: string): any
	local piece = Instance.new(class :: any) :: any
	piece.Name, piece.Parent = name, desk
	return piece
end
local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = from, to, from
end

local exit, limit = put("AudioDeviceOutput", "Saida"), put("AudioLimiter", "Limite")
limit.MaxLevel, limit.Release = -0.5, 0.1
wire(limit, exit)
-- o que se ouve do mundo: ouvido, abafador (pancada forte), eco do lugar e um limitador so dele. Numa luta cheia os golpes somam
-- mais de duas vezes o maximo: sem ele estouram, e com um so para tudo a musica sumiria junto
local stun, echo, cap = put("AudioEqualizer", "Abafa"), put("AudioReverb", "Eco"), put("AudioLimiter", "LimiteMundo")
cap.MaxLevel, cap.Release = -3, 0.18
echo.DryLevel, echo.EarlyDelayTime, echo.LateDelayTime, echo.Diffusion, echo.Density, echo.Bypass = 0, 0.02, 0.03, 0.9, 1, true
wire(stun, echo)
wire(echo, cap)
wire(cap, limit)
-- a musica: nao passa pelo eco
local tone, fader = put("AudioEqualizer", "TomMusica"), put("AudioFader", "VolumeMusica")
wire(tone, fader)
wire(fader, limit)

task.spawn(function()
	local ear = workspace.CurrentCamera:WaitForChild("AudioListener", 30) :: AudioListener?
	if ear then
		local wires = ear:GetConnectedWires("Output") :: { Wire }
		for _, w in wires do
			w.TargetInstance = stun
		end
		if #wires == 0 then
			wire(ear, stun)
		end
	end
end)

---------------------------------------------------------------- a musica

-- uma musica tocando: suas camadas, o volume de cada uma e o quanto ela ja entrou (0 a 1)
type Deck = { players: { AudioPlayer }, gains: { number }, want: { number }, level: number, goal: number, fade: number, delays: { number } }
local decks: { [Deck]: boolean } = {}

local function play(layers: { any }, gains: { number }, from: number, loop: { number }?, fade: number): Deck
	local deck: Deck = { players = {}, gains = table.clone(gains), want = gains, level = 0, goal = 1, fade = fade, delays = {} }
	for i, layer in layers do
		local p = put("AudioPlayer", "Musica") :: AudioPlayer
		p.Asset, p.Volume, p.TimePosition = layer.id, 0, from + (layer.atraso or 0)
		if loop then
			p.Looping, p.LoopRegion = true, NumberRange.new(loop[1] + (layer.atraso or 0), loop[2] + (layer.atraso or 0))
		end
		wire(p, tone)
		deck.players[i], deck.delays[i] = p, layer.atraso or 0
	end
	decks[deck] = true
	task.spawn(function() -- as camadas so comecam quando todas chegaram
		local t0 = os.clock()
		for _, p in deck.players do
			while not p.IsReady and os.clock() - t0 < 20 do
				task.wait()
			end
		end
		if decks[deck] then
			for _, p in deck.players do
				p:Play()
			end
		end
	end)
	return deck
end

local function stop(deck: Deck?, fade: number)
	if deck then
		deck.goal, deck.fade = 0, fade
	end
end

local quiet, dull = 1, 0 -- quanto a musica esta baixa e quanto esta abafada agora
local duck, muffle = 1, 0 -- e para onde vao
RunService.Heartbeat:Connect(function(dt)
	for deck in decks do
		local step = dt / math.max(deck.fade, 0.05)
		deck.level = if deck.goal > deck.level then math.min(deck.goal, deck.level + step) else math.max(deck.goal, deck.level - step)
		for i, p in deck.players do
			deck.gains[i] += (deck.want[i] - deck.gains[i]) * math.min(1, dt * 1.6)
			p.Volume = deck.gains[i] * deck.level ^ 1.5
		end
		if deck.goal == 0 and deck.level == 0 then
			decks[deck] = nil
			for _, p in deck.players do
				p:Destroy()
			end
		end
	end
	quiet += (duck - quiet) * math.min(1, dt * (if duck < quiet then 9 else 1.3))
	dull += (muffle - dull) * math.min(1, dt * (if muffle > dull then 9 else 1.6))
	fader.Volume = quiet * Trilhas.VOLUME
	tone.HighGain, tone.MidGain = -26 * dull, -7 * dull
end)

---------------------------------------------------------------- o que tocar agora

-- o chefe acordado mais perto
local function nearBoss(at: Vector3): (Model?, string?)
	local folder = workspace:FindFirstChild("Inimigos")
	for _, model in if folder then folder:GetChildren() else {} do
		local kind = model:GetAttribute("Inimigo")
		if kind and Trilhas.CHEFES[kind] and (not model:GetAttribute("Dormindo") or model:GetAttribute("Despertando")) then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and ((model :: Model):GetPivot().Position - at).Magnitude < Trilhas.PERTO then
				return model :: Model, kind
			end
		end
	end
	return nil, nil
end

local place: string? = nil
local turn: { [string]: number } = {} -- em que musica da lista cada lugar parou
local deck: Deck? = nil
local boss: Model? = nil
local phase = 0
local rest = os.clock() + 2 -- silencio ate este segundo

-- o fundo continuo de cada lugar
local beds: { [string]: AudioPlayer } = {}
local function bed(name: string)
	for other, p in beds do
		if other ~= name then
			TweenService:Create(p, TweenInfo.new(1.5), { Volume = 0 }):Play()
		end
	end
	local spec = Trilhas.LUGARES[name].fundo
	if spec then
		if not beds[name] then
			local p = put("AudioPlayer", "Fundo") :: AudioPlayer
			p.Asset, p.Looping, p.Volume = spec.id, true, 0
			wire(p, limit)
			p:Play()
			beds[name] = p
		end
		TweenService:Create(beds[name], TweenInfo.new(2.5), { Volume = spec.volume }):Play()
	end
end

local function arrive(name: string)
	place = name
	bed(name)
	local eco = Trilhas.LUGARES[name].eco
	echo.Bypass = eco == nil
	if eco then
		echo.WetLevel, echo.DecayTime, echo.DecayRatio, echo.HighCutFrequency = eco[1], eco[2], eco[3], eco[4]
	end
	if not boss then
		stop(deck, 2.5)
		deck, rest = nil, os.clock() + 1.5
	end
end

local function fight(model: Model, kind: string)
	local song = Trilhas.CHEFES[kind]
	local now = math.clamp((model:GetAttribute("Fase") :: number?) or 1, 1, #song.fases)
	if boss ~= model then
		boss, phase = model, now
		stop(deck, 0.5)
		local part = song.fases[now]
		deck = play(song.camadas, part.ganho, part.de or part.laco[1], part.laco, 0.4)
	elseif phase ~= now then
		phase = now
		local part = song.fases[now]
		if part.de then -- outro trecho: troca por cima do rugido
			stop(deck, 0.9)
			deck = play(song.camadas, part.ganho, part.de, part.laco, 0.35)
		elseif deck then
			deck.want = part.ganho
		end
	end
end

task.spawn(function()
	while true do
		local camera = workspace.CurrentCamera
		local name = (player:GetAttribute("Lugar") :: string?) or "superficie"
		if name ~= place then
			arrive(name)
		end
		local model, kind = nearBoss(camera.CFrame.Position)
		if model and kind then
			fight(model, kind)
		elseif boss then -- acabou: a musica se apaga e o lugar fica quieto um pouco
			local humanoid = boss:FindFirstChildOfClass("Humanoid")
			local won = humanoid ~= nil and humanoid.Health <= 0
			stop(deck, if won then 3.5 else 1.5)
			boss, deck, rest = nil, nil, os.clock() + (if won then 9 else 3)
		end
		local list = Trilhas.LUGARES[name].musica
		if not boss then
			local first = if deck then deck.players[1] else nil
			if first and first.IsReady and first.TimePosition > first.TimeLength - 0.6 then
				stop(deck, 0.5)
				deck, rest = nil, os.clock() + random:NextNumber(table.unpack(Trilhas.LUGARES[name].pausa))
			elseif not deck and os.clock() > rest then
				turn[name] = (turn[name] or 0) % #list + 1
				local song = list[turn[name]]
				deck = play({ song }, { song.volume }, song.inicio or 0, nil, 2)
			end
		end
		-- finais: a musica sai da frente; na apresentacao do chefe, so enquanto ele ainda dorme. Com a mochila aberta, baixa um pouco
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local waking = boss ~= nil and boss:GetAttribute("Dormindo") ~= nil
		if humanoid and humanoid.Health <= 0 then
			duck, muffle = 0.35, 1
		elseif character and character:GetAttribute("Cena") and not waking then
			duck, muffle = 0.3, 0.8
		elseif player:GetAttribute("MenuAberto") then
			duck, muffle = 0.6, 0.35
		else
			duck, muffle = 1, 0
		end
		task.wait(0.15)
	end
end)

---------------------------------------------------------------- sons soltos ao longe

task.spawn(function()
	while true do
		local spec = Trilhas.LUGARES[place or "superficie"]
		task.wait(if spec.soltos then random:NextNumber(spec.espera[1], spec.espera[2]) else 3)
		local character = player.Character
		if spec.soltos and spec == Trilhas.LUGARES[place or "superficie"] and not (character and character:GetAttribute("Cena")) then
			local turned = random:NextNumber(0, math.pi * 2)
			local away = Vector3.new(math.cos(turned), 0.15, math.sin(turned)) * random:NextNumber(26, 52)
			Sons.tocar(spec.soltos[random:NextInteger(1, #spec.soltos)], workspace.CurrentCamera.CFrame.Position + away)
		end
	end
end)

---------------------------------------------------------------- pancada forte: por um instante o mundo fica surdo

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 20) :: Humanoid?
	if not humanoid then
		return
	end
	local last = humanoid.Health
	humanoid.HealthChanged:Connect(function(health)
		local lost = (last - health) / math.max(humanoid.MaxHealth, 1)
		last = health
		if lost > 0.18 and health > 0 then
			stun.HighGain, stun.MidGain = -24, -8
			TweenService:Create(stun, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { HighGain = 0, MidGain = 0 }):Play()
		end
	end)
end
player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end
