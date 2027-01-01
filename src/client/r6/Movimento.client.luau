--!strict
-- Andar, correr (Shift), dash (Q) e combo de espada (clique) do personagem R6.
-- Destino: StarterPlayer.StarterCharacterScripts
-- PROTOTIPO: RegisterKeyframeSequence so funciona dentro do Studio. Para publicar, envie as
-- animacoes ao Roblox e preencha ASSET_IDS. Os golpes ainda nao causam dano.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local WALK_SPEED, RUN_SPEED, ATTACK_SPEED = 8, 18, 4
local DASH_SPEED, DASH_TIME, DASH_COOLDOWN = 70, 0.3, 0.45
local COMBO_SIZE, COMBO_RESET = 4, 0.7
local ASSET_IDS: { [string]: string } = {}

local Efeitos = require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any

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

local idle = load("Parado")
local air = load("Ar")
local walk, run = loadGait("Andar"), loadGait("Correr")
local dashes = { Frente = load("DashFrente"), Frente2 = load("DashFrente2"), Tras = load("DashTras"), Esq = load("DashEsq"), Dir = load("DashDir") }
local slashes: { AnimationTrack } = {}
for i = 1, COMBO_SIZE do
	slashes[i] = load("Golpe" .. i)
end
idle:Play(0.2)

-- Estado --------------------------------------------------------------------

local sprinting, dashing, attacking, queued = false, false, false, false
local comboIndex, lastAttack, lastDash, dashCount = 0, 0, 0, 0
local activeGait: Gait? = nil

local function updateSpeed()
	humanoid.WalkSpeed = if attacking then ATTACK_SPEED elseif sprinting then RUN_SPEED else WALK_SPEED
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
			track:Stop(0.15)
		end
	end
	if gait then
		for i, track in gait.tracks do
			track:Play(0.15, 0.001)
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
	if airborne and not air.IsPlaying then
		air:Play(0.12)
	elseif not airborne and air.IsPlaying then
		air:Stop(0.1)
	end

	local v = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local speed = math.sqrt(v.X * v.X + v.Z * v.Z)
	-- o impulso do golpe nao conta como passo
	local lunging = attacking and humanoid.MoveDirection.Magnitude < 0.1
	if airborne or dashing or lunging or speed < 0.7 then
		setGait(nil)
		character:SetAttribute("Passo", 0)
		return
	end
	local gait = if not attacking and speed > (WALK_SPEED + RUN_SPEED) / 2 then run else walk
	setGait(gait)

	local forward, right = -v.Z / speed, v.X / speed
	local sign = if forward < -0.2 then -1 else 1
	right *= sign
	local target = { math.abs(forward), math.max(0, -right), math.max(0, right) }
	local total = target[1] + target[2] + target[3]
	local alpha = 1 - math.exp(-14 * dt)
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
	character:SetAttribute("Passo", if gait == run then 1 else 0.4)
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
	if dashing or os.clock() - lastDash < DASH_COOLDOWN or humanoid.Health <= 0 then
		return
	end
	dashing, lastDash, queued = true, os.clock(), false
	local move = humanoid.MoveDirection
	local direction = if move.Magnitude > 0.1 then move.Unit else root.CFrame.LookVector
	direction = (direction * Vector3.new(1, 0, 1)).Unit
	local v = root.CFrame:VectorToObjectSpace(direction)
	local track = if math.abs(v.X) > math.abs(v.Z) + 0.1
		then (if v.X > 0 then dashes.Dir else dashes.Esq)
		elseif v.Z > 0.1 then dashes.Tras
		else (if dashCount % 2 == 0 then dashes.Frente else dashes.Frente2)
	dashCount += 1
	for _, slash in slashes do
		slash:Stop(0.05)
	end
	track:Play(0.04)
	dashTrails.ligar()
	Efeitos.onda(root.Position - Vector3.new(0, 0.6, 0) + direction * 1.5, direction)
	character:SetAttribute("Dash", os.clock())
	impulse(direction, DASH_SPEED, DASH_TIME)
	task.wait(DASH_TIME)
	dashTrails.soltar()
	dashing = false
	if track == dashes.Frente or track == dashes.Frente2 then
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

local function attack()
	if attacking then
		queued = true
		return
	end
	if dashing or humanoid.Health <= 0 then
		return
	end
	attacking = true
	updateSpeed()
	repeat
		queued = false
		if os.clock() - lastAttack > COMBO_RESET then
			comboIndex = 0
		end
		comboIndex = comboIndex % COMBO_SIZE + 1
		local index = comboIndex
		local track = slashes[index]
		local sequence = folder:FindFirstChild("Golpe" .. index) :: KeyframeSequence
		local cutStart = sequence:GetAttribute("CorteInicio") :: number
		local cutEnd = sequence:GetAttribute("CorteFim") :: number
		for i, other in slashes do
			if i ~= index then
				other:Stop(0.06)
			end
		end
		track:Play(0.06)
		task.wait(cutStart)
		if dashing then
			break
		end
		Efeitos.corte(root, index)
		impulse(root.CFrame.LookVector, if index == COMBO_SIZE then 34 else 20, 0.14)
		character:SetAttribute("Golpe", index)
		character:SetAttribute("GolpeEm", os.clock())
		task.wait(cutEnd - cutStart)
		task.wait(math.max(0, (if index == COMBO_SIZE then 0.62 else 0.38) - cutEnd))
		lastAttack = os.clock()
		if not queued then
			track:Stop(0.18)
		end
	until not queued or dashing
	attacking, queued = false, false
	updateSpeed()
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
table.insert(connections, action("Dash").Pressed:Connect(dash))
table.insert(connections, action("Atacar").Pressed:Connect(attack))
table.insert(connections, RunService.PreAnimation:Connect(updateGait))

script.Destroying:Connect(function()
	for _, connection in connections do
		connection:Disconnect()
	end
end)

updateSpeed()
