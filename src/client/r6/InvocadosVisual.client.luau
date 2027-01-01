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

local ATTACKS: { [string]: { string } } = { Guerreiro = { "GuerreiroGolpe1", "GuerreiroGolpe2" }, Arqueiro = { "ArqueiroTiro" }, Colosso = { "ColossoGolpe" }, Escudeiro = { "EscudoGolpe" }, Explosivo = { "ExplosivoGolpe" } }
local CARRY: { [string]: string } = { Escudeiro = "PorteEscudo", Guerreiro = "PorteArrasto" }
-- cada um tem as suas animacoes de ficar parado e de andar: <Tipo>Parado e <Tipo>Andar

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

-- A alma de cada um: o nucleo pulsa, sobe fumaca e faisca, os olhos deixam rastro e a mandibula bate.
-- No ataque tudo clareia. As pecas sao achadas pelo atributo Parte (ModelosEsqueletos).
local SOUL, BRIGHT = Color3.fromRGB(50, 235, 110), Color3.fromRGB(150, 255, 150)
type Aura = { ritmo: number, faiscas: number, fumaca: number, luz: number, olhos: { Vector3 }, rastro: number }
local AURA: { [string]: Aura } = {
	Guerreiro = { ritmo = 2, faiscas = 3, fumaca = 4, luz = 0.5, olhos = { Vector3.new(0.215, 0.1, -0.5), Vector3.new(-0.215, 0.1, -0.5) }, rastro = 0.35 },
	Arqueiro = { ritmo = 2.4, faiscas = 4, fumaca = 5, luz = 0.5, olhos = { Vector3.new(0.215, 0.1, -0.5), Vector3.new(-0.215, 0.1, -0.5) }, rastro = 0.5 },
	Escudeiro = { ritmo = 1.6, faiscas = 4, fumaca = 4, luz = 0.6, olhos = { Vector3.new(0.215, 0.1, -0.5), Vector3.new(-0.215, 0.1, -0.5) }, rastro = 0.3 },
	Explosivo = { ritmo = 7, faiscas = 18, fumaca = 14, luz = 1.7, olhos = { Vector3.new(0.215, 0.1, -0.5), Vector3.new(-0.215, 0.1, -0.5) }, rastro = 0.3 },
	Cao = { ritmo = 3, faiscas = 7, fumaca = 8, luz = 0.6, olhos = { Vector3.new(0.3, 0.17, -0.66), Vector3.new(-0.3, 0.17, -0.66) }, rastro = 0.55 },
	Colosso = { ritmo = 1.3, faiscas = 12, fumaca = 12, luz = 1.5, olhos = { Vector3.new(0.215, 0.1, -0.5), Vector3.new(-0.215, 0.1, -0.5) }, rastro = 0.45 },
}

local function emitter(parent: Instance, texture: string, rate: number, size: NumberSequence, alpha: NumberSequence): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Size, e.Transparency = texture, rate, size, alpha
	e.LightEmission, e.LightInfluence = 1, 0
	e.Parent = parent
	return e
end

local function aura(model: Model, root: BasePart, kind: string, scale: number)
	local set = AURA[kind]
	local cores: { [BasePart]: Color3 }, halos: { [BasePart]: number }, jaws: { Motor6D } = {}, {}, {}
	local head = model:FindFirstChild("Head") :: BasePart?
	local chest = (model:FindFirstChild("Torso") or root) :: BasePart
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local name = part:GetAttribute("Parte")
			if name == "Nucleo" then
				cores[part] = part.Color
			elseif name == "Halo" then
				halos[part] = part.Transparency
			elseif name == "Mandibula" then
				local hinge = part:FindFirstChildOfClass("Motor6D")
				if hinge then
					table.insert(jaws, hinge)
				end
			end
		end
	end
	local function sized(list: { { number } }): NumberSequence
		local keys = {}
		for i, k in list do
			keys[i] = NumberSequenceKeypoint.new(k[1], k[2] * scale, (k[3] or 0) * scale)
		end
		return NumberSequence.new(keys)
	end
	local sparks = emitter(chest, "rbxasset://textures/particles/sparkles_main.dds", set.faiscas, sized({ { 0, 0 }, { 0.2, 0.2, 0.08 }, { 1, 0 } }), NumberSequence.new(0))
	sparks.Color, sparks.Brightness = ColorSequence.new(BRIGHT, SOUL), 2
	sparks.Lifetime, sparks.Speed, sparks.SpreadAngle = NumberRange.new(0.7, 1.4), NumberRange.new(0.3, 1.4), Vector2.new(180, 180)
	sparks.Acceleration = Vector3.yAxis * 2.4
	local smoke = emitter(chest, "rbxasset://textures/particles/smoke_main.dds", set.fumaca * 0.6, sized({ { 0, 0.35 }, { 0.4, 0.9, 0.3 }, { 1, 1.5, 0.4 } }), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.8), NumberSequenceKeypoint.new(1, 1) }))
	smoke.Color, smoke.Lifetime, smoke.Speed = ColorSequence.new(SOUL, Color3.fromRGB(8, 70, 50)), NumberRange.new(0.9, 1.6), NumberRange.new(0.4, 1.2)
	smoke.Rotation, smoke.RotSpeed, smoke.Acceleration = NumberRange.new(0, 360), NumberRange.new(-50, 50), Vector3.yAxis * 2
	-- nevoa de cova que se arrasta pelo chao em volta dos pes
	local feet = Instance.new("Attachment")
	feet.Position, feet.Parent = Vector3.yAxis * ((if kind == "Cao" then -1.5 else -2.7) * scale), root
	local mist = emitter(feet, "rbxasset://textures/particles/smoke_main.dds", 5, sized({ { 0, 1 }, { 0.5, 2.4, 0.5 }, { 1, 3.2, 0.6 } }), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.78), NumberSequenceKeypoint.new(1, 1) }))
	mist.Color, mist.Lifetime, mist.Speed = ColorSequence.new(SOUL, Color3.fromRGB(10, 90, 50)), NumberRange.new(1.6, 2.6), NumberRange.new(0.6, 1.5)
	mist.EmissionDirection, mist.SpreadAngle = Enum.NormalId.Front, Vector2.new(5, 180)
	mist.Rotation, mist.RotSpeed, mist.LightEmission = NumberRange.new(0, 360), NumberRange.new(-30, 30), 0.6
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Shadows, light.Brightness, light.Parent = SOUL, 5.5 * scale, false, 0, chest
	local trails: { Trail } = {}
	if head then
		for _, eye in set.olhos do
			local ends = {}
			for i, s in { 1, -1 } do
				local a = Instance.new("Attachment")
				a.Position, a.Parent = (eye + Vector3.yAxis * 0.07 * s) * scale, head
				ends[i] = a
			end
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = ends[1], ends[2]
			trail.Color, trail.LightEmission, trail.LightInfluence, trail.FaceCamera = ColorSequence.new(BRIGHT, SOUL), 1, 0, true
			trail.Transparency, trail.WidthScale = NumberSequence.new(0.25, 1), NumberSequence.new(1, 0)
			trail.Lifetime, trail.MinLength, trail.Parent = set.rastro, 0.05, head
			table.insert(trails, trail)
		end
	end
	local phase, hurry, struck, clack, painted = math.random() * 6, 1, -10, os.clock() + math.random() * 3, 0
	local connections: { RBXScriptConnection } = {}
	table.insert(connections, model:GetAttributeChangedSignal("Ataque"):Connect(function()
		struck = os.clock()
		hurry = if kind == "Explosivo" then 4 else 1
		sparks:Emit(if kind == "Colosso" then 24 else 10)
	end))
	table.insert(connections, RunService.PreSimulation:Connect(function(dt)
		local now = os.clock()
		local since = now - struck
		phase += dt * set.ritmo * hurry
		if now > clack + 0.4 then
			clack = now + 1.6 + math.random() * 3.5
		end
		-- bate os dentes de vez em quando; escancara no ataque
		local open = 0.04 + (if now > clack then 0.3 * math.abs(math.sin((now - clack) * 23.6)) else 0) + (if since < 0.6 then 0.7 * math.sin(math.min(1, since / 0.25) * math.pi / 2) * (1 - math.max(0, since - 0.3) / 0.3) else 0)
		for _, hinge in jaws do
			hinge.Transform = CFrame.Angles(-open, 0, 0)
		end
		if now - painted < 0.05 then
			return
		end
		painted = now
		local beat = 0.5 + 0.5 * math.sin(phase)
		local flash = math.clamp(1 - since / 0.7, 0, 1)
		light.Brightness = set.luz * 0.45 * (0.5 + 0.5 * beat) + 0.9 * flash
		for core, color in cores do
			core.Color = color:Lerp(Color3.new(), 0.4 * (1 - beat) * (1 - flash)):Lerp(BRIGHT, 0.7 * flash)
		end
		for halo, base in halos do
			halo.Transparency = base + (1 - base) * (0.55 * (1 - beat) * (1 - flash)) - 0.25 * flash * base
		end
	end))
	local function stop()
		for _, connection in connections do
			connection:Disconnect()
		end
		sparks.Enabled, smoke.Enabled, light.Enabled = false, false, false
		for _, trail in trails do
			trail.Enabled = false
		end
	end
	table.insert(connections, model:GetAttributeChangedSignal("Fim"):Once(stop))
	table.insert(connections, model.Destroying:Once(stop))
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
	aura(model, root, "Cao", 1)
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
		turn("FrenteD", math.sin(phase - 0.5) * swing * 0.35 + 0.6 * gait + jump * 0.9) -- essa pata nao apoia: galopa em tres
		turn("TrasE", math.sin(phase + 2.7) * swing - jump * 0.9)
		turn("TrasD", math.sin(phase + 2.2) * swing - jump * 0.9)
		local breath = math.sin(now * 2.6) * 0.05 * (1 - gait)
		-- na mordida sacode a cabeca
		local shake = if t > 0.28 and t < 1 then math.sin(t * 34) * 0.4 * (1 - t) else 0
		turn("Head", breath + math.sin(phase) * 0.2 * gait + jump * 0.25, shake)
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
	local idle, walk, rise = load(animator, kind .. "Parado"), load(animator, kind .. "Andar"), load(animator, "InvocadoSurgir")
	local attacks = {}
	for i, name in ATTACKS[kind] do
		attacks[i] = load(animator, name)
	end
	local pace = ((animations:WaitForChild(kind .. "Andar") :: Instance):GetAttribute("Velocidade") :: number?) or 8
	idle:Play(0)
	if CARRY[kind] then
		load(animator, CARRY[kind]):Play(0.5)
	end
	rise:Play(0)
	Ataques.surgir(root, scale)
	aura(model, root, kind, scale)
	Sons.tocar("invocar", root)

	local function arrow(hidden: number) -- a costela que ele tira do peito
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part:GetAttribute("Parte") == "Flecha" then
				part.Transparency = hidden
			end
		end
	end
	local dust: ParticleEmitter?
	local foot = 0
	if kind == "Colosso" then -- poeira a cada passo
		local ground = Instance.new("Attachment")
		ground.Position, ground.Parent = Vector3.new(0, -3 * scale + 0.3, -1), root
		local d = emitter(ground, "rbxasset://textures/particles/smoke_main.dds", 0, NumberSequence.new(1, 4), NumberSequence.new(0.55, 1))
		d.LightEmission, d.LightInfluence, d.Color = 0, 1, ColorSequence.new(Color3.fromRGB(150, 145, 140))
		d.Lifetime, d.Speed, d.SpreadAngle, d.Drag = NumberRange.new(0.6, 1), NumberRange.new(4, 9), Vector2.new(85, 85), 4
		dust = d
	end
	local connections: { RBXScriptConnection } = {}
	table.insert(connections, RunService.PreRender:Connect(function()
		if dust and walk.IsPlaying and walk.Length > 0 then
			local step = math.floor(walk.TimePosition / walk.Length * 2)
			if step ~= foot then
				foot = step
				dust:Emit(7)
			end
		end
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
			task.wait(0.15)
			arrow(0)
			task.wait(0.27)
			arrow(1)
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
