--!strict
-- Anima os esqueletos do necromante e mostra seus efeitos: nascer, andar, atacar e se desfazer.
-- Quem decide o que eles fazem e o servidor (modulo Invocados), pelos atributos do modelo.
-- Destino: StarterPlayer.StarterPlayerScripts

local CollectionService = game:GetService("CollectionService")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ASSET_IDS: { [string]: string } = {} -- para publicar, como em Impactos
local animations = ReplicatedStorage:WaitForChild("Animacoes")
local VFX = ReplicatedStorage:WaitForChild("VFX")
local Ataques = require(VFX:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Efeitos = require(VFX:WaitForChild("Efeitos") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any

local ATTACKS: { [string]: { string } } = { Guerreiro = { "GuerreiroGolpe1", "GuerreiroGolpe2" }, Arqueiro = { "InvocadoTiro" }, Colosso = { "ColossoGolpe" }, Escudeiro = { "EscudoGolpe" }, Explosivo = { "InvocadoSurgir" } }
local CARRY: { [string]: string } = { Escudeiro = "PorteEscudo", Guerreiro = "PorteArrasto" }
local IDLE: { [string]: string } = { Guerreiro = "GuerreiroParado", Colosso = "ColossoParado" }
local WALK: { [string]: string } = { Guerreiro = "GuerreiroAndar", Colosso = "ColossoAndar" }

local cache: { [string]: Animation } = {}
local function load(animator: Animator, name: string): AnimationTrack
	local animation = cache[name]
	if not animation then
		animation = Instance.new("Animation")
		animation.Name = name
		animation.AnimationId = ASSET_IDS[name] or KeyframeSequenceProvider:RegisterKeyframeSequence(animations:WaitForChild(name) :: KeyframeSequence)
		cache[name] = animation
	end
	return animator:LoadAnimation(animation)
end

-- O nucleo de alma pulsa e solta faiscas enquanto o esqueleto vive. O Explosivo pulsa rapido, e mais ainda ao atacar.
local SOUL = Color3.fromRGB(90, 255, 150)
local AURA: { [string]: { number } } = { Explosivo = { 7, 14, 1.6 }, Cao = { 3, 7, 0.5 }, Arqueiro = { 2, 4, 0.3 }, Escudeiro = { 1.6, 5, 0.5 } } -- ritmo, faiscas por segundo, luz
local function aura(model: Model, root: BasePart, kind: string)
	local set = AURA[kind]
	if not set then
		return
	end
	local cores: { BasePart } = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute("Parte") == "Nucleo" then
			table.insert(cores, part)
		end
	end
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture, sparks.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(SOUL:Lerp(Color3.new(1, 1, 1), 0.5), SOUL)
	sparks.LightEmission, sparks.LightInfluence, sparks.Brightness = 1, 0, 2
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.2, 0.08), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime, sparks.Speed, sparks.SpreadAngle = NumberRange.new(0.7, 1.4), NumberRange.new(0.3, 1.4), Vector2.new(180, 180)
	sparks.Acceleration, sparks.Rate, sparks.Parent = Vector3.yAxis * 2.4, set[2], root
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Shadows, light.Brightness, light.Parent = SOUL, 8, false, 0, root
	local phase, hurry = math.random() * 6, 1
	local alarm = model:GetAttributeChangedSignal("Ataque"):Connect(function()
		hurry = if kind == "Explosivo" then 4 else 1
	end)
	task.spawn(function()
		while model.Parent and not model:GetAttribute("Fim") do
			local dt = task.wait(0.05)
			phase += dt * set[1] * hurry
			local beat = 0.5 + 0.5 * math.sin(phase)
			light.Brightness = set[3] * (0.5 + 0.5 * beat)
			for _, core in cores do
				core.Color = SOUL:Lerp(Color3.new(), 0.45 * (1 - beat))
			end
		end
		alarm:Disconnect()
		sparks.Enabled, light.Enabled = false, false
	end)
end

-- Cao de ossos: trote, galope, respiracao e bote direto nas juntas.
local function watchHound(model: Model)
	local root = model:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if not root then
		return
	end
	local joints: { [string]: Motor6D } = {}
	for _, joint in model:GetDescendants() do
		if joint:IsA("Motor6D") then
			joints[joint.Name] = joint
		end
	end
	Ataques.surgir(root, 0.9)
	aura(model, root, "Cao")
	Sons.tocar("invocar", root)
	local born, phase, gait, bite = os.clock(), 0, 0, -10
	local function turn(name: string, pitch: number, yaw: number?)
		if joints[name] then
			joints[name].Transform = CFrame.Angles(pitch, yaw or 0, 0)
		end
	end
	local connections: { RBXScriptConnection } = {}
	table.insert(connections, RunService.PreSimulation:Connect(function(dt)
		local now = os.clock()
		local speed = if root.Anchored then 0 else (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		gait += (math.clamp(speed / 20, 0, 1) - gait) * math.min(1, dt * 10)
		phase += dt * (5 + speed * 0.62)
		local t = now - bite
		local jump = if t < 0.5 then math.sin(t / 0.5 * math.pi) else 0
		local swing = 0.75 * gait
		-- galope: as de tras empurram juntas, as da frente alcancam
		turn("FrenteE", math.sin(phase) * swing + jump * 1.1)
		turn("FrenteD", math.sin(phase - 0.5) * swing + jump * 1.1)
		turn("TrasE", math.sin(phase + 2.7) * swing - jump * 0.9)
		turn("TrasD", math.sin(phase + 2.2) * swing - jump * 0.9)
		local breath = math.sin(now * 2.6) * 0.05 * (1 - gait)
		-- na mordida sacode a cabeca
		local shake = if t > 0.28 and t < 1 then math.sin(t * 34) * 0.4 * (1 - t) else 0
		turn("Head", breath + math.sin(phase * 2) * 0.09 * gait + jump * 0.25, shake)
		turn("Mandibula", -(0.06 + 0.06 * gait + (if t < 0.28 then 0.75 * math.sin(t / 0.28 * math.pi / 2) else 0)))
		turn("Cauda", 0.25 + math.sin(phase) * 0.15 * gait, math.sin(now * (if now - born < 1.5 then 18 else 5)) * 0.35)
	end))
	table.insert(connections, model:GetAttributeChangedSignal("Ataque"):Connect(function()
		bite = os.clock()
		task.wait(0.26)
		if root.Parent and not model:GetAttribute("Fim") then
			Ataques.estocada(root, 4, 0.8)
			Sons.tocar("estocada", root)
		end
	end))
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		for _, connection in connections do
			connection:Disconnect()
		end
		if model.Parent then
			Ataques.desfazer(model, root.Position, 0.9)
			Sons.tocar("desfazer", root)
		end
	end
	table.insert(connections, model:GetAttributeChangedSignal("Fim"):Connect(finish))
	table.insert(connections, model.Destroying:Connect(finish))
end

local function watch(model: Instance)
	if not model:IsA("Model") or not model:IsDescendantOf(workspace) then
		return
	end
	if model:GetAttribute("Tipo") == "Cao" then
		watchHound(model)
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	local humanoid = model:WaitForChild("Humanoid", 5) :: Humanoid?
	local kind = model:GetAttribute("Tipo") :: string
	if not root or not humanoid or not ATTACKS[kind] then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local scale = model:GetScale()
	local idle, walk, rise = load(animator, IDLE[kind] or "ParadoLivre"), load(animator, WALK[kind] or "BonecoAndar"), load(animator, "InvocadoSurgir")
	local attacks = {}
	for i, name in ATTACKS[kind] do
		attacks[i] = load(animator, name)
	end
	local pace = ((animations:FindFirstChild(WALK[kind] or "BonecoAndar") :: Instance):GetAttribute("Velocidade") :: number?) or 8
	idle:Play(0)
	if CARRY[kind] then
		load(animator, CARRY[kind]):Play(0.5)
	end
	rise:Play(0)
	Ataques.surgir(root, scale)
	aura(model, root, kind)
	Sons.tocar("invocar", root)

	local connections: { RBXScriptConnection } = {}
	table.insert(connections, RunService.PreRender:Connect(function()
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		if speed > 1 and not root.Anchored then
			if not walk.IsPlaying then
				walk:Play(0.15)
			end
			walk:AdjustSpeed(speed / pace / scale)
		elseif walk.IsPlaying then
			walk:Stop(0.15)
		end
	end))
	table.insert(connections, model:GetAttributeChangedSignal("Ataque"):Connect(function()
		local count = model:GetAttribute("Ataque") :: number
		attacks[count % #attacks + 1]:Play(0.05)
		if kind == "Guerreiro" then
			task.wait(0.24)
			Efeitos.corte(root, count % 2 + 1)
			Sons.tocar("corte", root)
		elseif kind == "Arqueiro" then
			task.wait(0.42)
			if root.Parent and not model:GetAttribute("Fim") then
				Ataques.orbe(root, "alma", 0.6)
				Sons.tocar("orbe", root)
			end
		elseif kind == "Escudeiro" then
			task.wait(0.2)
			if root.Parent and not model:GetAttribute("Fim") then
				Efeitos.onda(root.Position + root.CFrame.LookVector * 3, root.CFrame.LookVector)
				Sons.tocar("machado", root)
			end
		elseif kind == "Explosivo" then
			Ataques.pavio(root, 0.5)
			Sons.tocar("cargaLaminas", root)
			task.wait(0.48)
			if root.Parent then
				local at = root.Position - Vector3.new(0, 2.9, 0)
				Ataques.pancada(at, 11, "alma")
				Sons.tocar("terremoto", at)
			end
		else
			task.wait(0.58)
			if root.Parent and not model:GetAttribute("Fim") then
				local at = root.CFrame * Vector3.new(0, -3 * scale + 0.1, -5)
				Ataques.pancada(at, 8, "alma")
				Sons.tocar("terremoto", at)
			end
		end
	end))
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		for _, connection in connections do
			connection:Disconnect()
		end
		if model.Parent then
			Ataques.desfazer(model, root.Position, scale)
			Sons.tocar("desfazer", root)
		end
	end
	table.insert(connections, model:GetAttributeChangedSignal("Fim"):Connect(finish))
	table.insert(connections, model.Destroying:Connect(finish))
end

CollectionService:GetInstanceAddedSignal("Invocado"):Connect(watch)
for _, model in CollectionService:GetTagged("Invocado") do
	task.spawn(watch, model)
end
