--!strict
-- Andar, correr (Shift), dash (Q), combo (clique), trocar de arma (1 a 6), guardar e sacar (R) e skills (Z, X, C, V, G)
-- do personagem R6. Golpes e skills de cada arma em Armas; tempos e efeitos das skills em VFX.Habilidades.
-- Destino: StarterPlayer.StarterCharacterScripts
-- PROTOTIPO: RegisterKeyframeSequence so funciona dentro do Studio. Para publicar, envie as
-- animacoes ao Roblox e preencha ASSET_IDS. O dano e decidido no servidor (Combate).

local CollectionService = game:GetService("CollectionService")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local WALK_SPEED, RUN_SPEED, ATTACK_SPEED, CAST_SPEED = 8, 18, 4, 1.5
local DASH_SPEED, DASH_TIME, DASH_COOLDOWN = 70, 0.3, 0.45
local COMBO_RESET = 0.7
local ASSET_IDS: { [string]: string } = {}

local VFX = ReplicatedStorage:WaitForChild("VFX")
local Efeitos = require(VFX:WaitForChild("Efeitos") :: ModuleScript) :: any
local EfeitosEclipse = require(VFX:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any
local SKILLS = require(VFX:WaitForChild("Habilidades") :: ModuleScript) :: any
local Ataques = require(VFX:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Armas = require(ReplicatedStorage:WaitForChild("Armas") :: ModuleScript) :: any
local Cena = require(script.Parent:WaitForChild("Cena") :: ModuleScript) :: any
local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
task.spawn(Energia.preparar)

local player = Players.LocalPlayer

local character = script.Parent :: Model
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local animator = humanoid:WaitForChild("Animator") :: Animator
local folder = ReplicatedStorage:WaitForChild("Animacoes")
local context = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("PlayContext")

local connections: { RBXScriptConnection } = {}

-- Animacoes -----------------------------------------------------------------

local function load(name: string): AnimationTrack
	local sequence = folder:WaitForChild(name) :: KeyframeSequence
	local animation = Instance.new("Animation")
	animation.Name = name
	animation.AnimationId = ASSET_IDS[name] or KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)
	local track = animator:LoadAnimation(animation)
	track.Priority = sequence.Priority
	track.Looped = sequence.Loop
	return track
end

type Gait = { tracks: { AnimationTrack }, weights: { number }, speeds: { number } }

local function loadGait(name: string): Gait
	local gait: Gait = { tracks = {}, weights = { 0, 0, 0 }, speeds = {} }
	for i, suffix in { "", "Esq", "Dir" } do
		gait.tracks[i] = load(name .. suffix)
		gait.speeds[i] = folder:WaitForChild(name .. suffix):GetAttribute("Velocidade") :: number
	end
	return gait
end

-- com a arma guardada, parado, andar e correr sao outros: os dois bracos ficam livres
type Stance = { idle: AnimationTrack, air: AnimationTrack, walk: Gait, run: Gait }
local function loadStance(suffix: string): Stance
	return { idle = load("Parado" .. suffix), air = load("Ar" .. suffix), walk = loadGait("Andar" .. suffix), run = loadGait("Correr" .. suffix) }
end
local unarmed = loadStance("Livre")
-- com a arma na mao: "" = uma mao; as outras sao as posturas proprias (campo `postura` em Armas.ESCONDIDAS)
local stances: { [string]: Stance } = { [""] = loadStance("") }
for _, hidden in Armas.ESCONDIDAS do
	if hidden.postura and not stances[hidden.postura] then
		stances[hidden.postura] = loadStance(hidden.postura)
	end
end
local armed = stances[""]
local stance = unarmed -- o personagem nasce com a espada nas costas
character:SetAttribute("MaosLivres", true) -- a camera vira o corpo para onde ele anda
local draws: { [string]: { AnimationTrack } } = { [""] = { load("Sacar"), load("Guardar") } } -- sacar e guardar; as adagas tem as proprias
local function loadDashes(suffix: string): { [string]: AnimationTrack }
	local list = {}
	for _, side in { "Frente", "Frente2", "Tras", "Esq", "Dir" } do
		list[side] = load("Dash" .. side .. suffix)
	end
	return list
end
local dashes: { [string]: { [string]: AnimationTrack } } = {}
for posture in stances do
	dashes[posture] = loadDashes(posture)
end
local weapon = Armas.Espada -- a arma atual
local slashes: { [string]: AnimationTrack } = {} -- golpes de todas as armas
local carries: { [any]: AnimationTrack } = {} -- como cada arma e carregada
for _, name in Armas.ORDEM do
	for _, blow in Armas[name].golpes do
		slashes[blow.anim] = slashes[blow.anim] or load(blow.anim)
	end
	if Armas[name].porte then
		carries[Armas[name]] = load(Armas[name].porte)
	end
	if Armas[name].saque then
		draws[Armas[name].saque] = { load("Sacar" .. Armas[name].saque), load("Guardar" .. Armas[name].saque) }
	end
end
for _, hidden in Armas.ESCONDIDAS do
	if hidden.porte then
		carries[hidden] = load(hidden.porte)
	end
	for _, blow in hidden.combo or {} do
		slashes[blow.anim] = load(blow.anim)
	end
end
local hurts = { load("Dano1"), load("Dano2"), load("Dano3") }
local skillTracks: { [string]: AnimationTrack } = {}
for name in SKILLS do
	skillTracks[name] = load(name)
end
local openingTracks = { Ruina = load("RuinaRaio"), VooDaFenix = load("FenixAbre"), Cortejo = load("CortejoAbre"), FimDoCeu = load("CeuAbre"), QuedaDoFalcao = load("FalcaoAbre"), JuizoDaMontanha = load("MontanhaAbre"), SeteSombras = load("SombrasAbre"), AsasDoInverno = load("AsasAbre"), NoiteCheia = load("NoiteAbre"), UltimoFio = load("FioAbre"), BigornaDoCeu = load("BigornaAbre"), DiaEmChamas = load("DiaAbre"), Redemoinho = load("RedemoinhoAbre") }
-- as skills refeitas para a pegada de cada postura: o nome de sempre com a postura no fim
local postured: { [AnimationTrack]: { [string]: AnimationTrack } } = {}
for _, list in { skillTracks, openingTracks } :: { { [string]: AnimationTrack } } do
	for _, track in list do
		for posture in stances do
			if posture ~= "" and folder:FindFirstChild(track.Name .. posture) then
				postured[track] = postured[track] or {}
				postured[track][posture] = load(track.Name .. posture)
			end
		end
	end
end
local function posture(): string
	local hidden = Armas.ESCONDIDAS[(character:GetAttribute("Estilo") :: string?) or ""]
	return hidden and hidden.postura or ""
end
local function gripped(track: AnimationTrack): AnimationTrack
	return postured[track] and postured[track][posture()] or track
end
stance.idle:Play(0.2)

-- Estado --------------------------------------------------------------------

local sprinting, dashing, attacking, queued = false, false, false, false
local casting, stunUntil, hurtCount = false, 0, 0
local comboIndex, lastAttack, lastDash, dashCount = 0, 0, 0, 0
local activeGait: Gait? = nil

local function updateSpeed()
	humanoid.WalkSpeed = if Cena.ativa() then 0 elseif casting then CAST_SPEED elseif attacking then ATTACK_SPEED elseif sprinting then RUN_SPEED else WALK_SPEED
end

-- o golpe em andamento para se a pessoa da dash, usa a skill ou apanha
local function interrupted(): boolean
	return dashing or casting or os.clock() < stunUntil
end

local function setGait(gait: Gait?)
	if activeGait == gait then
		return
	end
	local phase = 0
	if activeGait then
		local first = activeGait.tracks[1]
		phase = if first.Length > 0 then first.TimePosition / first.Length else 0
		for _, track in activeGait.tracks do
			track:Stop(if gait then 0.22 else 0.28) -- parar e mudar de passo sem corte; o Molejo da o tranco do corpo
		end
	end
	if gait then
		for i, track in gait.tracks do
			track:Play(0.2, 0.001)
			track.TimePosition = phase * track.Length
			gait.weights[i] = 0
		end
	end
	activeGait = gait
end

-- Mistura frente/esquerda/direita; para tras, o mesmo ciclo toca ao contrario.
local function updateGait(dt: number)
	local state = humanoid:GetState()
	local airborne = state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping
	local air = stance.air
	if airborne and not air.IsPlaying then
		air:Play(0.12)
	elseif not airborne and air.IsPlaying then
		air:Stop(0.1)
	end

	local v = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local speed = math.sqrt(v.X * v.X + v.Z * v.Z)
	-- o impulso do golpe nao conta como passo
	local lunging = casting or os.clock() < stunUntil or (attacking and humanoid.MoveDirection.Magnitude < 0.1)
	if airborne or dashing or lunging or speed < 0.7 then
		setGait(nil)
		character:SetAttribute("Passo", 0)
		return
	end
	local gait = if not attacking and speed > (WALK_SPEED + RUN_SPEED) / 2 then stance.run else stance.walk
	setGait(gait)

	local forward, right = -v.Z / speed, v.X / speed
	local sign = if forward < -0.2 and stance == armed then -1 else 1 -- de maos livres o corpo esta so virando
	right *= sign
	local target = { math.abs(forward), math.max(0, -right), math.max(0, right) }
	local total = target[1] + target[2] + target[3]
	local alpha = 1 - math.exp(-11 * dt)
	local natural = 0
	for i = 1, 3 do
		gait.weights[i] += (target[i] / total - gait.weights[i]) * alpha
		natural += target[i] / total * gait.speeds[i]
	end
	for i, track in gait.tracks do
		track:AdjustWeight(math.max(0.001, gait.weights[i]), 0)
		track:AdjustSpeed(sign * speed / natural)
	end
	local first = gait.tracks[1]
	if first.Length > 0 then
		character:SetAttribute("Fase", first.TimePosition / first.Length)
	end
	character:SetAttribute("Passo", if gait == stance.run then 1 else 0.4)
end

-- Guardar e sacar -------------------------------------------------------------

local function sendToServer(name: string, value: any, extra: any?)
	local combat = ReplicatedStorage:FindFirstChild("Combate")
	local remote = combat and combat:FindFirstChild(name)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(value, extra)
	end
end

local grip = character:WaitForChild("Right Arm"):WaitForChild("Punho") :: Motor6D
local sheath = character:WaitForChild("Torso"):WaitForChild("Bainha") :: Weld
-- segunda lamina (adagas)
local leftGrip = character:WaitForChild("Left Arm"):WaitForChild("PunhoE") :: Motor6D
local leftSheath = character:WaitForChild("Torso"):WaitForChild("BainhaE") :: Weld
local HAND_AT = 0.22 -- quando a mao chega ao cabo, nas animacoes Sacar e Guardar
local drawToken = 0

local function updateCarry()
	local style = (character:GetAttribute("Estilo") :: string?) or ""
	local hidden = Armas.ESCONDIDAS[style]
	local holding = if hidden and (hidden.porte or hidden.postura) and table.find(weapon.estilos or {}, style) then hidden else weapon
	for owner, track in carries do
		if owner == holding and grip.Enabled then
			if not track.IsPlaying then
				track:Play(0.15)
			end
		else
			track:Stop(0.15)
		end
	end
end

local function holdSword(drawn: boolean)
	grip.Enabled, sheath.Enabled = drawn, not drawn
	leftGrip.Enabled, leftSheath.Enabled = drawn, not drawn
	updateCarry()
	sendToServer("Arma", drawn)
end

-- fast = vai direto para a mao, no meio do golpe que ja comecou
local function setDrawn(drawn: boolean, fast: boolean?)
	local new = if drawn then armed else unarmed
	if stance == new or humanoid.Health <= 0 then
		if fast and drawn and not grip.Enabled then
			drawToken += 1 -- estava no meio do gesto de sacar
			holdSword(true)
		end
		return
	end
	stance.idle:Stop(0.25)
	stance.air:Stop(0.15)
	stance = new
	character:SetAttribute("MaosLivres", not drawn)
	local aim = character:GetAttribute("Rumo") :: number?
	if drawn and aim and not Cena.ativa() then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, aim, 0) -- o golpe sai para a mira, nao para onde andava
	end
	new.idle:Play(0.25)
	drawToken += 1
	local token = drawToken
	for _, pair in draws do
		pair[1]:Stop(0.1)
		pair[2]:Stop(0.1)
	end
	Sons.tocar(if drawn then "saca" else "guarda", root)
	if not fast then
		local track = draws[weapon.saque or ""][if drawn then 1 else 2]
		track:Play(0.08)
		task.wait(HAND_AT)
	end
	if drawToken == token then
		holdSword(drawn)
	end
end

-- trocou de arma: cada uma com a sua postura
local function regrip()
	local new = stances[posture()]
	if new == armed then
		return
	end
	local drawn = stance == armed
	armed = new
	if drawn then
		stance.idle:Stop(0.2)
		stance.air:Stop(0.15)
		stance = new
		new.idle:Play(0.2)
	end
end

-- ha outro modelo desta arma para mostrar?
local function another(name: string): boolean
	local free = 0
	for _, style in Armas[name].estilos or {} do
		free += if Armas.liberada(player, style) then 1 else 0
	end
	return free > 1
end

-- Troca de arma: o servidor troca o modelo e avisa pelo atributo Arma. style = um modelo certo dela, pedido pela mochila.
local function equip(name: string?, style: string?)
	if not name or not Armas[name] or (Armas[name] == weapon and not style and not another(name)) or attacking or casting or dashing or humanoid.Health <= 0 then
		return
	end
	weapon, comboIndex = Armas[name], 0
	player:SetAttribute("Arma", name) -- para a barra, e para continuar com ela depois de renascer
	sendToServer("Arma", name, style)
	Sons.tocar("saca", root)
	updateCarry()
end

-- Empurrao e efeitos ---------------------------------------------------------

local push = Instance.new("LinearVelocity")
push.Attachment0 = root:WaitForChild("RootAttachment") :: Attachment
push.RelativeTo = Enum.ActuatorRelativeTo.World
push.ForceLimitMode = Enum.ForceLimitMode.PerAxis
push.MaxAxesForce = Vector3.new(60000, 0, 60000)
push.Enabled = false
push.Parent = root
local pushToken = 0

local function impulse(direction: Vector3, speed: number, duration: number)
	pushToken += 1
	local token = pushToken
	push.VectorVelocity = direction * speed
	push.Enabled = true
	TweenService:Create(push, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		VectorVelocity = direction * speed * 0.3,
	}):Play()
	task.delay(duration, function()
		if pushToken == token then
			push.Enabled = false
		end
	end)
end

local dashTrails = Efeitos.rastros(character)

-- Dash ----------------------------------------------------------------------

local function dash()
	if interrupted() or os.clock() - lastDash < DASH_COOLDOWN or humanoid.Health <= 0 then
		return
	end
	dashing, lastDash, queued = true, os.clock(), false
	local move = humanoid.MoveDirection
	local direction = if move.Magnitude > 0.1 then move.Unit else root.CFrame.LookVector
	direction = (direction * Vector3.new(1, 0, 1)).Unit
	local v = root.CFrame:VectorToObjectSpace(direction)
	local set = dashes[if grip.Enabled then posture() else ""]
	local track = if math.abs(v.X) > math.abs(v.Z) + 0.1
		then (if v.X > 0 then set.Dir else set.Esq)
		elseif v.Z > 0.1 then set.Tras
		else (if dashCount % 2 == 0 then set.Frente else set.Frente2)
	dashCount += 1
	for _, slash in slashes do
		slash:Stop(0.05)
	end
	track:Play(0.04)
	dashTrails.ligar()
	Sons.tocar("dash", root)
	Efeitos.onda(root.Position - Vector3.new(0, 0.6, 0) + direction * 1.5, direction)
	character:SetAttribute("Dash", os.clock())
	sendToServer("Dash", direction)
	impulse(direction, DASH_SPEED, DASH_TIME)
	task.wait(DASH_TIME)
	dashTrails.soltar()
	dashing = false
	if track == set.Frente or track == set.Frente2 then
		-- segura ate a segunda perna passar a frente; um golpe interrompe antes
		local limit = os.clock() + 0.13
		while os.clock() < limit and not attacking do
			task.wait()
		end
		track:Stop(if attacking then 0.06 else 0.16)
	else
		track:Stop(0.28)
	end
end

-- Combo ---------------------------------------------------------------------

-- Golpe com volta (o fim da animacao leva a arma ate a guarda): termina sozinho se a pessoa fica parada; andar o solta.
local function recover(track: AnimationTrack)
	while track.IsPlaying and not attacking and track.TimePosition < track.Length - 0.05 do
		if humanoid.MoveDirection.Magnitude > 0.1 or stance ~= armed then
			track:Stop(0.3)
			return
		end
		task.wait()
	end
end

-- O avanco do golpe para antes de entrar no corpo do alvo.
local LUNGE_TIME, TARGET_GAP = 0.14, 3.6
local function lungeSpeed(speed: number): number
	local travel = speed * LUNGE_TIME * 0.77 -- distancia percorrida por impulse()
	for _, target in CollectionService:GetTagged("Alvo") do
		local body = target:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") then
			local v = root.CFrame:PointToObjectSpace(body.Position)
			if math.abs(v.X) < 2.5 and math.abs(v.Y) < 4 and v.Z < 0 then
				travel = math.min(travel, math.max(0, -v.Z - TARGET_GAP))
			end
		end
	end
	return travel / (LUNGE_TIME * 0.77)
end

local function attack()
	if attacking then
		queued = true
		return
	end
	if interrupted() or humanoid.Health <= 0 then
		return
	end
	attacking = true
	setDrawn(true, true)
	updateSpeed()
	for _, hurt in hurts do
		hurt:Stop(0.08)
	end
	repeat
		queued = false
		if os.clock() - lastAttack > COMBO_RESET then
			comboIndex = 0
		end
		local combo = Armas.combo(weapon, character:GetAttribute("Estilo"))
		comboIndex = comboIndex % #combo + 1
		local index = comboIndex
		local blow = combo[index]
		local track = slashes[blow.anim]
		local sequence = folder:FindFirstChild(blow.anim) :: KeyframeSequence
		local cutStart = sequence:GetAttribute("CorteInicio") :: number
		local cutEnd = sequence:GetAttribute("CorteFim") :: number
		local fade = if sequence:GetAttribute("Volta") then 0.1 else 0.06
		for i, other in slashes do
			if i ~= blow.anim then
				other:Stop(fade)
			end
		end
		track:Play(fade)
		task.wait(cutStart)
		if interrupted() then
			break
		end
		Ataques.golpe(root, blow.visual)
		Sons.tocar(blow.som, root)
		task.delay(0.04, sendToServer, "Golpe", index) -- quando a lamina chega na frente do corpo
		if blow.avanco > 0 then
			impulse(root.CFrame.LookVector, lungeSpeed(blow.avanco), LUNGE_TIME)
		end
		character:SetAttribute("Golpe", index)
		character:SetAttribute("GolpeEm", os.clock())
		task.wait(cutEnd - cutStart)
		task.wait(math.max(0, blow.dura - cutEnd))
		lastAttack = os.clock()
		if not queued then
			if sequence:GetAttribute("Volta") and not interrupted() then
				task.defer(recover, track)
			else
				track:Stop(0.22)
			end
		end
	until not queued or interrupted()
	attacking, queued = false, false
	updateSpeed()
end

-- Skills ---------------------------------------------------------------------

local function tremble(amount: number)
	character:SetAttribute("Tremor", amount)
	character:SetAttribute("TremorEm", os.clock())
end

local function setCooldown(name: string, duration: number)
	-- no jogador e nao no personagem: a recarga continua depois de renascer
	player:SetAttribute(name .. "Tempo", duration)
	player:SetAttribute(name .. "Ate", os.clock() + duration)
end

-- resposta do servidor sobre a skill que precisa acertar
local result: { hit: boolean, model: Model? }? = nil
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("Combate"):WaitForChild("Resultado") :: RemoteEvent
	table.insert(connections, remote.OnClientEvent:Connect(function(name: string, hit: boolean, model: Model?)
		if SKILLS[name].abertura then
			result = { hit = hit, model = model }
		elseif hit then
			setCooldown(name, SKILLS[name].recarga)
		end
	end))
end)

-- Golpe de abertura. Devolve se pegou alguem e o corpo de quem foi pego.
local function open(name: string, opening: any): (boolean, BasePart?)
	local track = gripped(openingTracks[name])
	result = nil
	track:Play(0.05)
	Sons.tocar(opening.somCarga, root)
	task.wait(opening.solta)
	if humanoid.Health <= 0 then
		return false
	end
	Sons.tocar(opening.somSolta, root)
	tremble(1.1)
	local stop = opening.lancar(root)
	local limit = os.clock() + 3
	while not result and humanoid.Health > 0 and os.clock() < limit do
		task.wait()
	end
	stop()
	local answer = result
	if answer and answer.hit then
		track:Stop(0.1)
		return true, answer.model and answer.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	task.wait(opening.volta)
	track:Stop(0.25)
	return false
end

local function ready(name: string): boolean
	return os.clock() >= ((player:GetAttribute(name .. "Ate") :: number?) or 0)
end

local wanted: string? = nil -- skill apertada enquanto outra ainda termina

local function cast(name: string)
	local skill = SKILLS[name]
	if casting and ready(name) then
		wanted = name -- emenda: sai assim que a skill anterior soltar
	end
	-- apertou apanhando ou no dash: guarda o comando ate o personagem se recuperar
	local limit = os.clock() + 0.5
	while (not casting or wanted == name) and interrupted() and os.clock() < limit do
		task.wait()
	end
	local now = os.clock()
	if wanted == name then
		wanted = nil
	end
	if interrupted() or humanoid.Health <= 0 or not ready(name) then
		return
	end
	local opening = skill.abertura
	if opening and humanoid.FloorMaterial == Enum.Material.Air then
		return -- a espada precisa bater no chao
	end
	casting, queued = true, false
	updateSpeed()
	setCooldown(name, skill.erro or skill.recarga)
	sendToServer("Habilidade", name)
	task.spawn(setDrawn, true, true)
	for _, slash in slashes do
		slash:Stop(0.08)
	end
	local victim: BasePart? = nil
	if opening then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		local hit
		hit, victim = open(name, opening)
		if not hit then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			casting = false
			updateSpeed()
			return
		end
		now = os.clock()
		setCooldown(name, skill.recarga)
		Cena.iniciar(root, victim, name)
		updateSpeed()
	end
	local track = gripped(skillTracks[name])
	track:Play(0.08)
	character:SetAttribute("Skill", name) -- a camera escolhe o enquadramento por aqui
	character:SetAttribute("CargaEm", now)
	local voice = character:GetAttribute("Estilo") :: string?
	Sons.tocar(Armas.som(voice, skill.somCarga), root)
	if skill.quadro then
		EfeitosEclipse.escurecer(skill.carga)
	end
	local stop = skill.carregar(character, skill.carga, victim)
	local busy = now -- antes disso outra skill nao pode cortar esta
	for _, marca in skill.marcas or {} do
		busy = math.max(busy, now + marca.em + 0.12)
		task.delay(marca.em, function()
			if humanoid.Health <= 0 then
				return
			end
			Sons.tocar(Armas.som(voice, marca.som), if marca.noAlvo and victim then victim.Position else root)
			if marca.quadro then
				EfeitosEclipse.quadroImpacto(true)
			end
			if marca.tremor then
				tremble(marca.tremor)
			end
			if marca.avanca then
				impulse(root.CFrame.LookVector, lungeSpeed(marca.avanca[1]), marca.avanca[2])
			end
		end)
	end
	while os.clock() - now < skill.carga and humanoid.Health > 0 do
		task.wait()
	end
	if humanoid.Health <= 0 then
		stop()
		Cena.parar()
		casting = false
		return
	end
	character:SetAttribute("SoltaEm", os.clock())
	tremble(skill.tremor or 2)
	Sons.tocar(Armas.som(voice, skill.somSolta), root)
	if skill.quadro then
		EfeitosEclipse.quadroImpacto()
	end
	skill.soltar(root)
	if skill.impulso then
		local speed, duration = skill.impulso[1], skill.impulso[2]
		impulse(root.CFrame.LookVector, if speed > 0 then lungeSpeed(speed) else speed, duration)
	end
	local free = os.clock() + skill.volta
	while os.clock() < free and (opening or not wanted or os.clock() < busy) do
		task.wait()
	end
	if opening then
		task.delay(0.4, function()
			track:Stop(0.25)
		end)
		while Cena.ativa() and humanoid.Health > 0 do
			task.wait()
		end
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
	else
		track:Stop(0.25)
	end
	casting = false
	updateSpeed()
end

-- Apanhar: atributos postos por Impactos. A skill nao e interrompida.
local function onHurt()
	if casting or humanoid.Health <= 0 then
		return
	end
	local heavy = character:GetAttribute("FeridoForte") == true
	stunUntil, queued = os.clock() + (if heavy then 0.45 else 0.22), false
	for _, slash in slashes do
		slash:Stop(0.05)
	end
	for _, hurt in hurts do
		hurt:Stop(0.05)
	end
	hurtCount += 1
	hurts[if heavy then 3 else hurtCount % 2 + 1]:Play(0.04)
	local direction = character:GetAttribute("FeridoDirecao") :: Vector3?
	if direction then
		impulse(direction, if heavy then 42 else 14, if heavy then 0.3 else 0.14)
	end
end

-- Controles -----------------------------------------------------------------

local function action(name: string): InputAction
	return context:WaitForChild(name) :: InputAction
end

table.insert(connections, action("Correr").Pressed:Connect(function()
	sprinting = true
	updateSpeed()
end))
table.insert(connections, action("Correr").Released:Connect(function()
	sprinting = false
	updateSpeed()
end))
-- durante a entrada de um chefe a pessoa so assiste
local function unlessWatching(act: () -> ()): () -> ()
	return function()
		if not Cena.assistindo() then
			act()
		end
	end
end
table.insert(connections, character:GetAttributeChangedSignal("Cena"):Connect(function()
	updateSpeed()
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not Cena.assistindo())
end))
table.insert(connections, action("Dash").Pressed:Connect(unlessWatching(dash)))
table.insert(connections, action("Atacar").Pressed:Connect(unlessWatching(attack)))
for i = 1, 5 do
	table.insert(connections, action("Skill" .. i).Pressed:Connect(function()
		local name = Armas.habilidades(weapon, character:GetAttribute("Estilo"))[i]
		if name and not Cena.assistindo() then
			cast(name)
		end
	end))
end
for i in Armas.ORDEM do
	table.insert(connections, action("Arma" .. i).Pressed:Connect(function()
		equip(Armas.ORDEM[i])
	end))
end
-- a mochila e o servidor pedem uma arma por este atributo: "Espada/Geada"
table.insert(connections, player:GetAttributeChangedSignal("PedeArma"):Connect(function()
	local asked = player:GetAttribute("PedeArma") :: string?
	if asked then
		local parts = string.split(asked, "/")
		equip(parts[1], parts[2])
		player:SetAttribute("PedeArma", nil)
	end
end))
table.insert(connections, action("ProximaArma").Pressed:Connect(function()
	for i, name in Armas.ORDEM do
		if Armas[name] == weapon then
			equip(Armas.ORDEM[i % #Armas.ORDEM + 1])
			return
		end
	end
end))
task.spawn(function()
	ReplicatedStorage:WaitForChild("Combate"):WaitForChild("Arma")
	equip(player:GetAttribute("Arma") :: string?)
end)
table.insert(connections, action("Guardar").Pressed:Connect(function()
	if not attacking and not interrupted() and not Cena.assistindo() then
		setDrawn(stance == unarmed)
	end
end))
table.insert(connections, character:GetAttributeChangedSignal("Estilo"):Connect(function()
	regrip()
	updateCarry()
end))
regrip()
table.insert(connections, character:GetAttributeChangedSignal("FeridoEm"):Connect(onHurt))
table.insert(connections, RunService.PreAnimation:Connect(updateGait))

script.Destroying:Connect(function()
	for _, connection in connections do
		connection:Disconnect()
	end
end)

updateSpeed()
