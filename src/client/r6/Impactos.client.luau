--!strict
-- O que se ve e ouve quando um golpe acerta: reacao do alvo, numero subindo, faiscas, clarao, som,
-- pausa no impacto, tremor de camera e barra de vida. Tambem anima os passos e ataques do boneco.
-- O dano em si e decidido no servidor (Combate).
-- Destino: StarterPlayer.StarterPlayerScripts
-- PROTOTIPO: RegisterKeyframeSequence so funciona no Studio; para publicar, preencha ASSET_IDS.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ASSET_IDS: { [string]: string } = {}
local REACTIONS = 4 -- a ultima e a queda
local ATTACKS = { "BonecoSoco1", "BonecoSoco2", "BonecoForte" }
local HEAVY_WINDUP = 0.62 -- tempo ate o golpe forte do boneco acertar
local AIR_AT, LAND_AT = 0.24, 0.36 -- a queda espera entre os dois, com o corpo se debatendo, ate encostar no chao
local LYING_AT = 0.95 -- instante da queda em que o corpo ja esta parado no chao
-- 1 a 4 = combo, 5 = Eclipse, 6 e 7 = golpe leve e forte do boneco no jogador
type Style = { cor: Color3, tamanho: number, tremor: number, forte: boolean, som: string }
local STYLES: { Style } = {
	{ cor = Color3.fromRGB(255, 255, 255), tamanho = 0.95, tremor = 0.5, forte = false, som = "acerto" },
	{ cor = Color3.fromRGB(255, 240, 170), tamanho = 1.05, tremor = 0.5, forte = false, som = "acerto" },
	{ cor = Color3.fromRGB(255, 205, 90), tamanho = 1.25, tremor = 0.8, forte = false, som = "acerto" },
	{ cor = Color3.fromRGB(255, 120, 60), tamanho = 1.7, tremor = 1.5, forte = true, som = "acertoForte" },
	{ cor = Color3.fromRGB(255, 70, 200), tamanho = 2.3, tremor = 2.4, forte = true, som = "acertoForte" },
	{ cor = Color3.fromRGB(255, 92, 92), tamanho = 0.95, tremor = 0.9, forte = false, som = "ferido" },
	{ cor = Color3.fromRGB(255, 60, 60), tamanho = 1.5, tremor = 2, forte = true, som = "acertoForte" },
	{ cor = Color3.fromRGB(170, 110, 255), tamanho = 2, tremor = 2.2, forte = true, som = "acertoForte" },
	{ cor = Color3.fromRGB(255, 48, 64), tamanho = 2.8, tremor = 3.4, forte = true, som = "acertoForte" }, -- 9 = Ruina
	{ cor = Color3.fromRGB(255, 200, 80), tamanho = 1.3, tremor = 1, forte = true, som = "trava" }, -- 10 = Selo
	{ cor = Color3.fromRGB(150, 230, 255), tamanho = 0.9, tremor = 0.45, forte = false, som = "acerto" }, -- 11 = Laminas
	{ cor = Color3.fromRGB(90, 210, 255), tamanho = 1.8, tremor = 2, forte = true, som = "acertoForte" }, -- 12 = fim das Laminas
	{ cor = Color3.fromRGB(210, 235, 255), tamanho = 0.95, tremor = 0.45, forte = false, som = "acertoFaca" }, -- 13 = lanca
	{ cor = Color3.fromRGB(120, 215, 255), tamanho = 1.6, tremor = 1.5, forte = true, som = "acertoForte" }, -- 14 = lanca forte, Perfurar
	{ cor = Color3.fromRGB(255, 200, 120), tamanho = 1.3, tremor = 1.2, forte = true, som = "acertoPesado" }, -- 15 = machado
	{ cor = Color3.fromRGB(255, 150, 60), tamanho = 2.1, tremor = 2.4, forte = true, som = "acertoPesado" }, -- 16 = machado forte, Terremoto
	{ cor = Color3.fromRGB(255, 150, 120), tamanho = 0.95, tremor = 0.3, forte = false, som = "acertoMagia" }, -- 17 = orbe do cajado
	{ cor = Color3.fromRGB(255, 92, 84), tamanho = 1.7, tremor = 1.4, forte = true, som = "acertoMagiaForte" }, -- 18 = orbe grande, Meteoro
	{ cor = Color3.fromRGB(120, 255, 170), tamanho = 0.95, tremor = 0.2, forte = false, som = "acertoAlma" }, -- 19 = alma, invocados
	{ cor = Color3.fromRGB(90, 255, 150), tamanho = 1.7, tremor = 1.2, forte = true, som = "acertoAlmaForte" }, -- 20 = alma forte, colosso
	{ cor = Color3.fromRGB(255, 156, 92), tamanho = 0.85, tremor = 0.3, forte = false, som = "acertoFaca" }, -- 21 = adagas
	{ cor = Color3.fromRGB(255, 98, 34), tamanho = 1.7, tremor = 1.6, forte = true, som = "acertoForte" }, -- 22 = adagas forte, Cruz Rubra
	{ cor = Color3.fromRGB(176, 230, 255), tamanho = 1, tremor = 0.5, forte = false, som = "acertoGelo" }, -- 23 = Geada
	{ cor = Color3.fromRGB(110, 205, 255), tamanho = 1.8, tremor = 1.6, forte = true, som = "acertoGelo" }, -- 24 = Geada forte, congela
	{ cor = Color3.fromRGB(255, 70, 76), tamanho = 1.2, tremor = 0.8, forte = false, som = "acertoPesado" }, -- 25 = Sentenca
	{ cor = Color3.fromRGB(255, 32, 48), tamanho = 2.1, tremor = 2.2, forte = true, som = "acertoPesado" }, -- 26 = Sentenca forte, executa
	{ cor = Color3.fromRGB(206, 166, 255), tamanho = 1.05, tremor = 0.6, forte = false, som = "acertoFoice" }, -- 27 = Minguante
	{ cor = Color3.fromRGB(154, 76, 255), tamanho = 1.9, tremor = 1.9, forte = true, som = "acertoFoiceForte" }, -- 28 = Minguante forte, a lua
	{ cor = Color3.fromRGB(255, 150, 200), tamanho = 1.05, tremor = 0.6, forte = false, som = "acertoTesoura" }, -- 29 = Atropos
	{ cor = Color3.fromRGB(255, 52, 146), tamanho = 1.9, tremor = 1.9, forte = true, som = "acertoTesouraForte" }, -- 30 = Atropos forte, a linha cortada
	{ cor = Color3.fromRGB(255, 226, 110), tamanho = 1.2, tremor = 1, forte = false, som = "acertoMartelo" }, -- 31 = Trovoada
	{ cor = Color3.fromRGB(255, 206, 36), tamanho = 2.1, tremor = 2.4, forte = true, som = "acertoMarteloForte" }, -- 32 = Trovoada forte, o raio
	{ cor = Color3.fromRGB(150, 242, 236), tamanho = 1.05, tremor = 0.6, forte = false, som = "acertoTridente" }, -- 33 = Mare Alta
	{ cor = Color3.fromRGB(64, 218, 214), tamanho = 1.9, tremor = 2, forte = true, som = "acertoTridenteForte" }, -- 34 = Mare Alta forte, o jato
	{ cor = Color3.fromRGB(255, 150, 72), tamanho = 1.2, tremor = 0.9, forte = false, som = "acertoFogareu" }, -- 35 = Fogareu
	{ cor = Color3.fromRGB(255, 104, 30), tamanho = 2.1, tremor = 2.2, forte = true, som = "acertoFogareuForte" }, -- 36 = Fogareu forte
	{ cor = Color3.fromRGB(255, 128, 48), tamanho = 0.7, tremor = 0, forte = false, som = "queima" }, -- 37 = o fogo que continua queimando
}
-- golpes de lamina: a cor do risco que fica no ponto do acerto (EfeitosCorte). Magia e alma tem os proprios efeitos
local SLASHES: { [number]: string } = {
	"vortice", "vortice", "vortice", "vortice", "eclipse", [7] = "ruina", [8] = "vortice", [9] = "ruina", [11] = "lamina", [12] = "lamina", [13] = "lamina", [14] = "lamina", [15] = "selo", [16] = "selo",
	[21] = "brasa", [22] = "brasa", [23] = "lamina", [24] = "lamina", [25] = "ruina", [26] = "ruina", [27] = "vortice", [28] = "vortice", [29] = "fio", [30] = "fio", [35] = "brasa", [36] = "brasa",
}
local BURN = 37 -- so o numero e o chiado: nao trava, nao treme e nao solta risco
local SLANT = { 0.3, -0.3, 1.25, 1.05 } -- inclinacao do risco na tela, pela reacao: da direita, da esquerda, de baixo, para o alto

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local animationFolder = ReplicatedStorage:WaitForChild("Animacoes")
local impactRemote = ReplicatedStorage:WaitForChild("Combate"):WaitForChild("Impacto") :: RemoteEvent
local attackRemote = ReplicatedStorage:WaitForChild("Combate"):WaitForChild("AtaqueAlvo") :: RemoteEvent
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Inimigos = require(ReplicatedStorage:WaitForChild("Inimigos") :: ModuleScript) :: any
local EfeitosFalcao = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosFalcao") :: ModuleScript) :: any
local EfeitosMontanha = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosMontanha") :: ModuleScript) :: any
local EfeitosRaizes = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosRaizes") :: ModuleScript) :: any
local EfeitosAdagas = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosAdagas") :: ModuleScript) :: any
local EfeitosCeu = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosCeu") :: ModuleScript) :: any
local EfeitosCova = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosCova") :: ModuleScript) :: any
local EfeitosGeada = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosGeada") :: ModuleScript) :: any
local EfeitosTambor = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosTambor") :: ModuleScript) :: any
local EfeitosFogareu = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosFogareu") :: ModuleScript) :: any
local EfeitosLua = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosLua") :: ModuleScript) :: any
local EfeitosCostura = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosCostura") :: ModuleScript) :: any
local EfeitosSentenca = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosSentenca") :: ModuleScript) :: any
local EfeitosGelo = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosGelo") :: ModuleScript) :: any
local Armas = require(ReplicatedStorage:WaitForChild("Armas") :: ModuleScript) :: any
local EfeitosCorte = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local EfeitosTrovao = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosTrovao") :: ModuleScript) :: any
local EfeitosTridente = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosTridente") :: ModuleScript) :: any
local EfeitosAstral = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosAstral") :: ModuleScript) :: any
local EfeitosLanterna = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosLanterna") :: ModuleScript) :: any
local EfeitosTubarao = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosTubarao") :: ModuleScript) :: any
local EfeitosSelo = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosSelo") :: ModuleScript) :: any
local random = Random.new()
task.spawn(Sons.preparar)

local function animate(duration: number, step: (number) -> ())
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		local x = math.min((os.clock() - start) / duration, 1)
		if x >= 1 then
			connection:Disconnect()
		end
		step(x)
	end)
	step(0)
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Alvos ---------------------------------------------------------------------

local animations: { [string]: Animation } = {}
local function animationFor(name: string): Animation
	if not animations[name] then
		local animation = Instance.new("Animation")
		animation.Name = name
		animation.AnimationId = ASSET_IDS[name]
			or KeyframeSequenceProvider:RegisterKeyframeSequence(animationFolder:WaitForChild(name) :: KeyframeSequence)
		animations[name] = animation
	end
	return animations[name]
end

type View = {
	reactions: { AnimationTrack },
	attacks: { [string]: AnimationTrack },
	flight: AnimationTrack, -- se debatendo no ar
	flip: AnimationTrack, -- mortal no comeco do voo
	held: AnimationTrack, -- erguido pela Ruina
	walk: AnimationTrack,
	walkSpeed: number, -- velocidade em que o pe nao desliza
	root: BasePart,
	clean: () -> (),
	token: number,
	kind: any?, -- inimigo da dungeon (modulo Inimigos)
}
local views: { [Instance]: View } = {}

-- Barra de vida com uma faixa clara que desce com atraso.
local function healthBar(model: Model, humanoid: Humanoid, head: BasePart): () -> ()
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Adornee, gui.ResetOnSpawn = "VidaAlvo", head, false
	gui.Size, gui.StudsOffsetWorldSpace = UDim2.fromScale(3.4, 0.34), Vector3.new(0, 1.7 * model:GetScale(), 0)
	gui.Enabled = not model:GetAttribute("Dormindo") -- a estatua nao se entrega
	model:GetAttributeChangedSignal("Dormindo"):Once(function()
		gui.Enabled = true
	end)
	gui.MaxDistance, gui.LightInfluence = 90, 0
	local function bar(color: Color3, z: number): Frame
		local f = Instance.new("Frame")
		f.Size, f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = UDim2.fromScale(1, 1), color, 0, z
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
		f.Parent = gui
		return f
	end
	local back = bar(Color3.fromRGB(22, 24, 32), 1)
	back.BackgroundTransparency = 0.25
	local late, fill = bar(Color3.fromRGB(255, 236, 200), 2), bar(Color3.fromRGB(226, 70, 62), 3)
	local function update(instant: boolean?)
		local defeated = model:GetAttribute("Derrotado") == true
		local size = UDim2.fromScale(if defeated then 0 else math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1), 1)
		if instant then
			fill.Size, late.Size = size, size
			return
		end
		TweenService:Create(fill, TweenInfo.new(0.08), { Size = size }):Play()
		TweenService:Create(late, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.3), { Size = size }):Play()
	end
	update(true)
	local a = humanoid.HealthChanged:Connect(function()
		update()
	end)
	local b = model:GetAttributeChangedSignal("Derrotado"):Connect(function()
		update()
	end)
	gui.Parent = playerGui
	return function()
		a:Disconnect()
		b:Disconnect()
		gui:Destroy()
	end
end

local flash: (model: Model, color: Color3?) -> ()

local function addView(instance: Instance)
	if views[instance] or not instance:IsA("Model") or not instance:IsDescendantOf(workspace) then
		return
	end
	local humanoid = instance:WaitForChild("Humanoid", 10) :: Humanoid?
	local head = instance:WaitForChild("Head", 10) :: BasePart?
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	local root = instance:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humanoid or not head or not animator or not root or views[instance] then
		return
	end
	local function load(name: string): AnimationTrack
		local sequence = animationFolder:WaitForChild(name) :: KeyframeSequence
		local track = animator:LoadAnimation(animationFor(name))
		track.Priority, track.Looped = sequence.Priority, sequence.Loop
		return track
	end
	local kind = Inimigos[instance:GetAttribute("Inimigo") or ""]
	local reactions = {}
	for i = 1, REACTIONS do
		reactions[i] = load("Dano" .. i)
	end
	local attacks = {}
	if kind then
		for name in kind.ataques do
			attacks[name] = load(name)
		end
	else
		for _, name in ATTACKS do
			attacks[name] = load(name)
		end
	end
	local idle, walk = load(if kind then kind.parado else "BonecoParado"), load(if kind then kind.andar else "BonecoAndar")
	idle:Play(0)
	if kind and kind.porte then -- o braco da arma fica por cima do parado e do andar, e por baixo dos golpes
		idle.Priority, walk.Priority = Enum.AnimationPriority.Core, Enum.AnimationPriority.Idle
		local carry = load(kind.porte)
		carry.Priority = Enum.AnimationPriority.Movement
		carry:Play(0)
	end
	if kind and kind.dormindo and instance:GetAttribute("Dormindo") then
		local sleep = load(kind.dormindo)
		sleep.Priority = Enum.AnimationPriority.Action
		sleep:Play(0)
		local wake: AnimationTrack? = nil
		if kind.entrada then -- chefe: acorda devagar, na cena de entrada
			local track = load(kind.entrada.anim)
			wake = track
			instance:GetAttributeChangedSignal("Despertando"):Once(function()
				local from = (instance:GetAttribute("Despertando") or 0) :: number
				track:Play(if from > 0 then 0.5 else 0.25, 1, if from > 0 then kind.entrada.curta[2] else 1)
				track.TimePosition = from
			end)
		end
		instance:GetAttributeChangedSignal("Dormindo"):Once(function()
			sleep:Stop(0.5)
			if wake then
				wake:Stop(0.45)
			end
		end)
	end
	local held, flight, flip = load("BonecoPreso"), load("BonecoVoo"), load("BonecoGiro")
	-- preso pelo raio: no chao, curva o corpo com o choque; no ar (ou quando a descarga o ergue), se debate
	local shock = reactions[3]
	local heldConnection = instance:GetAttributeChangedSignal("Preso"):Connect(function()
		if not instance:GetAttribute("Preso") then
			held:Stop(0.06)
			return
		end
		local view = views[instance]
		if view then
			view.token += 1 -- cancela a queda ou o golpe que estava em andamento
		end
		for _, list in { reactions, attacks, { flight, flip } } :: { any } do
			for _, track in list do
				track:Stop(0.12)
			end
		end
		if instance:GetAttribute("Erguido") then
			held:Play(0.15)
		else
			shock:Play(0.05)
			shock.TimePosition = 0.05
			shock:AdjustSpeed(0.2)
		end
	end)
	local liftConnection = instance:GetAttributeChangedSignal("Erguido"):Connect(function()
		if instance:GetAttribute("Erguido") and instance:GetAttribute("Preso") and not held.IsPlaying then
			shock:Stop(0.12)
			held:Play(0.12)
		end
	end)
	-- pancada no meio de uma cena: pisca, o corpo responde e depois volta a boiar
	local knockConnection = instance:GetAttributeChangedSignal("Pancada"):Connect(function()
		local knock = instance:GetAttribute("Pancada")
		if knock then
			flash(instance)
			reactions[knock]:Play(0.03)
			reactions[knock].TimePosition = 0.03
		end
	end)
	-- acorrentado pelo Selo: de pe, fazendo forca; as reacoes aos golpes tocam por cima
	local chained = load("BonecoTravado")
	local rooted = false -- a raiz murcha com o proprio som, sem o da corrente
	local chainConnection = instance:GetAttributeChangedSignal("Travado"):Connect(function()
		if not instance:GetAttribute("Travado") then
			chained:Stop(0.15)
			held:Stop(0.15)
			if not rooted then
				Sons.tocar("destrava", root.Position)
			end
			return
		end
		rooted = instance:GetAttribute("Travado") == "Raizes"
		local view = views[instance]
		if view then
			view.token += 1 -- cancela a queda ou o golpe que estava em andamento
		end
		for _, list in { reactions, attacks, { flight, flip } } :: { any } do
			for _, track in list do
				track:Stop(0.15)
			end
		end
		if instance:GetAttribute("Travado") == "Bolha" then -- boiando, sem apoio
			held:Play(0.2)
			held:AdjustSpeed(0.55)
			EfeitosCeu.bolha(instance)
			return
		elseif instance:GetAttribute("Travado") == "Mar" then
			held:Play(0.25)
			held:AdjustSpeed(0.45)
			EfeitosTubarao.fundo(instance)
			return
		elseif instance:GetAttribute("Travado") == "Buraco" then -- puxado pelas costas, sem apoio
			held:Play(0.15)
			held:AdjustSpeed(0.8)
			EfeitosAstral.buraco(instance)
			return
		elseif instance:GetAttribute("Travado") == "Lampiao" then -- o pavio da lanterna
			held:Play(0.15)
			held:AdjustSpeed(0.6)
			EfeitosLanterna.lampiao(instance)
			return
		end
		chained:Play(0.12)
		if instance:GetAttribute("Travado") == "Gelo" then
			chained:AdjustSpeed(0) -- duro como gelo
			EfeitosGelo.prender(instance)
		elseif instance:GetAttribute("Travado") == "Lotus" then
			chained:AdjustSpeed(0)
			EfeitosGeada.lotus(instance)
		elseif instance:GetAttribute("Travado") == "Carcere" then
			EfeitosSentenca.carcere(instance)
		elseif instance:GetAttribute("Travado") == "Casulo" then
			EfeitosCostura.casulo(instance)
		elseif instance:GetAttribute("Travado") == "Luar" then
			EfeitosLua.luar(instance)
		elseif instance:GetAttribute("Travado") == "Gaiola" then
			EfeitosTambor.gaiola(instance)
		elseif instance:GetAttribute("Travado") == "Braseiro" then
			EfeitosFogareu.braseiro(instance)
		elseif instance:GetAttribute("Travado") == "Maos" then
			EfeitosCova.maos(instance)
		elseif instance:GetAttribute("Travado") == "Sombra" then
			EfeitosFalcao.sombra(instance)
		elseif instance:GetAttribute("Travado") == "Lajes" then
			EfeitosMontanha.lajes(instance)
		elseif instance:GetAttribute("Travado") == "Facas" then
			EfeitosAdagas.facas(instance)
		elseif instance:GetAttribute("Travado") == "Raizes" then
			EfeitosRaizes.prender(instance)
		else
			EfeitosSelo.prender(instance)
		end
	end)
	local cleanBar = if kind and kind.chefe then function() end else healthBar(instance, humanoid, head) -- a do chefe fica no alto da tela
	views[instance] = {
		reactions = reactions,
		attacks = attacks,
		flight = flight,
		flip = flip,
		held = held,
		walk = walk,
		walkSpeed = (animationFolder:WaitForChild(if kind then kind.andar else "BonecoAndar"):GetAttribute("Velocidade") :: number) * instance:GetScale(),
		kind = kind,
		root = root,
		clean = function()
			heldConnection:Disconnect()
			liftConnection:Disconnect()
			knockConnection:Disconnect()
			chainConnection:Disconnect()
			cleanBar()
		end,
		token = 0,
	}
end

-- Passos do boneco conforme a velocidade do corpo.
RunService.PreAnimation:Connect(function()
	for _, view in views do
		local speed = (view.root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		if speed > 1.5 and not view.held.IsPlaying then
			if not view.walk.IsPlaying then
				view.walk:Play(0.15)
			end
			view.walk:AdjustSpeed(math.min(speed / view.walkSpeed, 2))
		elseif view.walk.IsPlaying then
			view.walk:Stop(0.2)
		end
	end
end)

-- Poeira quando o corpo bate no chao.
local function landingDust(root: BasePart)
	Sons.tocar("queda", root.Position)
	local anchor = Instance.new("Part")
	anchor.Name, anchor.Size, anchor.Transparency = "Efeito", Vector3.one * 0.1, 1
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Position = root.Position - Vector3.new(0, 2.7, 0)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture, dust.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(Color3.fromRGB(214, 214, 222))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	dust.Size, dust.Lifetime = NumberSequence.new(0.8, 2.6), NumberRange.new(0.35, 0.65)
	dust.Speed, dust.Drag, dust.SpreadAngle = NumberRange.new(6, 12), 5, Vector2.new(180, 12)
	dust.EmissionDirection = Enum.NormalId.Front
	dust.Rotation, dust.RotSpeed, dust.Enabled = NumberRange.new(0, 360), NumberRange.new(-50, 50), false
	dust.Parent = anchor
	anchor.Parent = workspace
	dust:Emit(18)
	Debris:AddItem(anchor, 1)
end

-- Espera o corpo subir e voltar ao chao (com limite, caso o voo nao chegue a este cliente).
local function waitLanding(root: BasePart, groundY: number)
	local start, rose = os.clock(), false
	while os.clock() - start < 1.8 do
		local height = root.Position.Y - groundY
		rose = rose or height > 0.8
		if (rose and height < 0.35) or (not rose and os.clock() - start > 0.6) then
			return
		end
		task.wait()
	end
end

local function react(model: Model, view: View, index: number, freeze: number, defeated: boolean, flip: boolean?)
	view.token += 1
	local token = view.token
	local track = view.reactions[index]
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local groundY = if root then root.Position.Y else 0
	if root and flip then
		-- ja estava no ar quando levou o golpe: o chao e medido
		local params = RaycastParams.new()
		params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { model, player.Character :: any }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -30, 0), params)
		groundY = if hit then hit.Position.Y + 3 else groundY
	end
	view.flight:Stop(0.05)
	view.flip:Stop(0.05)
	for _, other in view.reactions do
		other:Stop(if other == track then 0 else 0.05)
	end
	for _, attack in view.attacks do
		attack:Stop(0.05)
	end
	track:Play(0.03)
	track.TimePosition = 0.03
	track:AdjustSpeed(0.15)
	task.wait(freeze)
	if view.token ~= token then
		return
	end
	track:AdjustSpeed(1)
	if index == REACTIONS and root then
		local landed = false
		task.delay(if flip then 0 else math.max(0, AIR_AT - track.TimePosition), function()
			if view.token ~= token or landed then
				return
			end
			track:AdjustSpeed(0)
			if flip then
				view.flip:Play(0.05)
				task.wait(0.5)
				if view.token ~= token or landed then
					return
				end
			end
			view.flight:Play(0.1)
		end)
		waitLanding(root, groundY)
		landed = true
		view.flight:Stop(0.07)
		view.flip:Stop(0.07)
		if view.token ~= token then
			return
		end
		track.TimePosition = math.max(track.TimePosition, LAND_AT)
		track:AdjustSpeed(1)
		task.delay(0.05, landingDust, root)
	end
	if defeated then
		task.wait(math.max(0, LYING_AT - track.TimePosition))
		if view.token ~= token then
			return
		end
		track:AdjustSpeed(0)
		while model.Parent and view.token == token and model:GetAttribute("Derrotado") do
			task.wait()
		end
		if view.token == token then
			track:AdjustSpeed(1)
		end
	end
end

-- Efeitos -------------------------------------------------------------------

local function newAnchor(position: Vector3): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = "Efeito", Vector3.one * 0.1, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Position = position
	return p
end

local function damageNumber(position: Vector3, amount: number, index: number, color: Color3)
	local style = STYLES[index]
	local anchor = newAnchor(position)
	anchor.Parent = workspace -- antes do BillboardGui, senao ele nao aparece
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Adornee, gui.LightInfluence, gui.ResetOnSpawn = "NumeroDano", anchor, 0, false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
	label.Font, label.TextScaled, label.Text = Enum.Font.GothamBlack, true, tostring(amount)
	label.TextColor3, label.Rotation = color, random:NextNumber(-10, 10)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness, stroke.Color = 3, Color3.fromRGB(30, 20, 26)
	stroke.Parent = label
	label.Parent = gui
	gui.Parent = anchor
	local side = random:NextNumber(0.5, 1.5) * (if index % 2 == 0 then 1 else -1)
	local size = style.tamanho
	animate(if style.forte then 1.15 else 0.9, function(x)
		-- estoura grande, assenta e sobe ate sumir
		local pop = if x < 0.1 then 0.4 + 1.1 * x / 0.1 else 1 + 0.5 * (1 - smooth((x - 0.1) / 0.16))
		local rise = 1 - (1 - x) ^ 2.2
		gui.Size = UDim2.fromScale(size * 2 * pop, size * pop)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 1 + 2 * rise, 0)
		gui.StudsOffset = Vector3.new(side * rise, 0, 5) -- puxado para a camera: nenhum corpo cobre o numero
		local fade = smooth((x - 0.6) / 0.4)
		label.TextTransparency, stroke.Transparency = fade, fade
	end)
	Debris:AddItem(anchor, 1.5)
end

-- Riscos de luz que saem do ponto de contato, virados para a camera.
local function sparks(position: Vector3, index: number, color: Color3)
	local anchor = newAnchor(position)
	local camera = workspace.CurrentCamera
	if camera then
		anchor.CFrame = camera.CFrame.Rotation + position
	end
	local strong = STYLES[index].forte
	local streaks = {}
	for i = 1, if strong then 20 else 12 do
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = anchor, anchor
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a, b, true, 1
		beam.LightEmission, beam.LightInfluence = 0.8, 0
		beam.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		beam.Parent = anchor
		local angle = (i + random:NextNumber(-0.4, 0.4)) * 2 * math.pi / (if strong then 20 else 12)
		streaks[i] = {
			a = a, b = b, beam = beam,
			dir = Vector3.new(math.cos(angle), math.sin(angle), random:NextNumber(-0.3, 0.3)),
			reach = random:NextNumber(1.6, 3.4) * (if strong then 1.7 else 1),
			width = random:NextNumber(0.1, 0.26) * (if strong then 1.4 else 1),
		}
	end
	anchor.Parent = workspace
	animate(if strong then 0.42 else 0.3, function(x)
		local front = 1 - (1 - x) ^ 3
		local back = smooth(x) * 0.95
		for _, s in streaks do
			s.a.Position, s.b.Position = s.dir * s.reach * back * front, s.dir * s.reach * front
			s.beam.Width0, s.beam.Width1 = s.width * (1 - x), 0
			s.beam.Transparency = NumberSequence.new(smooth(x), 0.3 + 0.7 * smooth(x))
		end
	end)
	Debris:AddItem(anchor, 0.6)
end

function flash(model: Model, color: Color3?)
	local highlight = Instance.new("Highlight")
	highlight.FillColor, highlight.OutlineTransparency = color or Color3.new(1, 1, 1), 1
	highlight.DepthMode, highlight.Adornee = Enum.HighlightDepthMode.Occluded, model
	highlight.Parent = playerGui
	animate(0.2, function(x)
		highlight.FillTransparency = 0.15 + 0.85 * smooth(x)
	end)
	Debris:AddItem(highlight, 0.3)
end

-- Aviso do golpe forte: o boneco vai ficando vermelho ate bater.
local function warnHeavy(model: Model, view: View)
	local token = view.token
	local highlight = Instance.new("Highlight")
	highlight.FillColor, highlight.OutlineColor = Color3.fromRGB(255, 50, 40), Color3.fromRGB(255, 120, 90)
	highlight.DepthMode, highlight.Adornee = Enum.HighlightDepthMode.Occluded, model
	highlight.Parent = playerGui
	animate(HEAVY_WINDUP + 0.2, function(x)
		local t = x * (HEAVY_WINDUP + 0.2)
		local level = if view.token ~= token then 0 else smooth(t / 0.45) * (1 - smooth((t - HEAVY_WINDUP) / 0.2))
		highlight.FillTransparency, highlight.OutlineTransparency = 1 - 0.6 * level, 1 - 0.9 * level
	end)
	Debris:AddItem(highlight, HEAVY_WINDUP + 0.3)
end

-- Quem bateu sente o impacto: a espada trava por um instante e a camera treme.
local function attackerFeel(index: number, freeze: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not character or not animator then
		return
	end
	character:SetAttribute("Tremor", STYLES[index].tremor)
	character:SetAttribute("TremorEm", os.clock())
	for _, track in animator:GetPlayingAnimationTracks() do
		if track.Animation and (string.match(track.Animation.Name, "Golpe%d$") or track.Animation.Name == "Laminas" and index == 12) then
			track:AdjustSpeed(0.05)
			task.delay(freeze, function()
				track:AdjustSpeed(1)
			end)
		end
	end
end

type Impact = {
	golpe: number,
	reacao: number, -- 0 = nao interrompe a animacao
	dano: number,
	pausa: number,
	derrotado: boolean,
	atacante: Player?,
	ponto: Vector3,
	forte: boolean?,
	giro: boolean?,
	direcao: Vector3?,
}

-- Este jogador apanhou: Movimento anima e empurra, CameraOmbro treme, BarraSkills avermelha a tela.
local function localHurt(character: Model, impact: Impact)
	character:SetAttribute("Tremor", STYLES[impact.golpe].tremor)
	character:SetAttribute("TremorEm", os.clock())
	character:SetAttribute("FeridoForte", impact.forte == true)
	character:SetAttribute("FeridoDirecao", impact.direcao)
	character:SetAttribute("FeridoEm", os.clock()) -- por ultimo: e o que dispara a reacao
end

impactRemote.OnClientEvent:Connect(function(model: Model?, impact: Impact)
	if not model or not model.Parent then
		return -- alvo longe demais para estar carregado neste cliente
	end
	local view = views[model]
	if view and impact.reacao > 0 then
		task.spawn(react, model, view, impact.reacao, impact.pausa, impact.derrotado, impact.giro)
	end
	if model == player.Character then
		localHurt(model, impact)
	end
	local blow = STYLES[impact.golpe]
	if impact.golpe == BURN then
		flash(model, blow.cor)
		Sons.tocar(blow.som, impact.ponto)
		if impact.dano > 0 then
			damageNumber(impact.ponto, impact.dano, BURN, blow.cor)
		end
		return
	end
	flash(model, if view then nil else Color3.fromRGB(255, 70, 70))
	local attacker = impact.atacante and impact.atacante.Character
	local look = Armas.acerto(attacker and attacker:GetAttribute("Estilo"), impact.golpe, blow.forte) -- cor e som de quem bateu
	local color = STYLES[look].cor
	Sons.tocar(if SLASHES[impact.golpe] then STYLES[look].som else blow.som, impact.ponto)
	sparks(impact.ponto, impact.golpe, color)
	if look == 31 or look == 32 then -- martelo: pancada, nao corte
		EfeitosTrovao.acerto(impact.ponto, blow.forte)
	elseif look == 33 or look == 34 then -- tridente: tres furos lado a lado
		EfeitosTridente.acerto(impact.ponto, blow.forte, (SLANT[impact.reacao] or 0.3) + random:NextNumber(-0.2, 0.2))
	elseif SLASHES[impact.golpe] then
		EfeitosCorte.acerto(impact.ponto, SLASHES[look], blow.forte, (SLANT[impact.reacao] or 0.3) + random:NextNumber(-0.2, 0.2), look == 29 or look == 30)
	end
	if impact.golpe == 23 or impact.golpe == 24 then
		EfeitosGelo.acerto(impact.ponto, impact.golpe == 24)
	end
	if impact.dano > 0 then -- quem desaba com o chefe nao levou golpe nenhum
		damageNumber(impact.ponto, impact.dano, impact.golpe, color)
	end
	if impact.atacante == player then
		attackerFeel(impact.golpe, impact.pausa)
	end
end)

attackRemote.OnClientEvent:Connect(function(model: Model?, name: string, _armored: boolean?, pace: number?)
	local view = model and views[model]
	local track = view and view.attacks[name]
	if not model or not view or not track then
		return
	end
	for _, reaction in view.reactions do
		reaction:Stop(0.1)
	end
	if view.kind then
		for _, other in view.attacks do
			if other ~= track then
				other:Stop(0.12)
			end
		end
		view.token += 1
		local token, rate = view.token, pace or 1
		track:Play(0.1, 1, rate)
		if name == view.kind.morte then -- fica caido
			task.delay(3.9, track.AdjustSpeed, track, 0)
		end
		for _, sound in view.kind.ataques[name].sons do
			task.delay(sound[1] / rate, function()
				if view.token == token and view.root.Parent then
					Sons.tocar(sound[2], view.root)
				end
			end)
		end
		return
	end
	track:Play(0.06)
	if name == "BonecoForte" then
		Sons.tocar("aviso", view.root)
		warnHeavy(model, view)
	end
	local token = view.token
	task.delay(if name == "BonecoForte" then HEAVY_WINDUP - 0.08 else 0.25, function()
		if view.token == token then
			Sons.tocar("soco", view.root)
		end
	end)
end)

CollectionService:GetInstanceAddedSignal("Alvo"):Connect(addView)
CollectionService:GetInstanceRemovedSignal("Alvo"):Connect(function(instance)
	local view = views[instance]
	if view then
		views[instance] = nil
		view.token += 1
		view.clean()
	end
end)
for _, instance in CollectionService:GetTagged("Alvo") do
	task.spawn(addView, instance)
end
