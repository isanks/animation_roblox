--!strict
-- O que faz os inimigos dos andares parecerem vivos: a brasa pulsa, panos, asas e cauda balancam, cada um solta a sua particula,
-- a estatua fica apagada ate acordar e o corpo vencido se desfaz (em gelo, os da vila).
-- O chefe acorda aos poucos (atributo Despertando): cada membro acende no seu segundo, a neve cai das costas do Skarn e a coroa quebrada
-- se junta atras do rei; os claroes e a poeira ficam em EfeitosChefes.
-- No chefe, cada fase acende mais (atributo Fase): o nucleo clareia e novas labaredas pegam; com a guarda quebrada ele quase apaga.
-- As pecas sao achadas pelo atributo Parte, que vem da tinta em ModelosInimigos, ModelosMobs, ModelosMobsGelo e ModelosChefes.
-- Destino: StarterPlayer.StarterPlayerScripts

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Inimigos = require(ReplicatedStorage:WaitForChild("Inimigos") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Gelo = (require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosGelo") :: ModuleScript) :: any).util
local Chefes = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosChefes") :: ModuleScript) :: any

local V, rgb, WHITE = Vector3.new, Color3.fromRGB, Color3.new(1, 1, 1)
local SPARK, SMOKE, FIRE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/fire_main.dds"
local FAR = 130

-- de onde sai (membro e ponto, no tamanho 1), cor, faiscas por segundo, para onde vao, luz, e a nevoa que escorre da barra
-- fogos = labaredas do chefe: { membro, ponto, tamanho, por segundo na fase 1, na 2 e na 3 }; quente = para onde o nucleo clareia
type Look = { membro: string, em: Vector3, cor: Color3, taxa: number, sobe: number, luz: number, alcance: number, nevoa: Color3?, fogos: { { any } }?, quente: Color3? }
local LOOK: { [string]: Look } = {
	Feiticeiro = { membro = "Espada", em = V(0, 0, -3.15), cor = rgb(255, 52, 48), taxa = 14, sobe = 4, luz = 1.5, alcance = 13, nevoa = rgb(70, 18, 30) },
	Gargula = { membro = "Head", em = V(0, -0.3, -0.9), cor = rgb(255, 84, 44), taxa = 5, sobe = 3, luz = 0, alcance = 0 },
	Dama = { membro = "Torso", em = V(0, 0.4, 0.5), cor = rgb(150, 214, 255), taxa = 12, sobe = -1.6, luz = 0.9, alcance = 12, nevoa = rgb(206, 230, 250) },
	Congelado = { membro = "Left Arm", em = V(-0.4, 1, 0), cor = rgb(160, 220, 255), taxa = 5, sobe = -1.4, luz = 0.4, alcance = 8, nevoa = rgb(206, 230, 250) },
	Golem = { membro = "Torso", em = V(0, 0.3, -1), cor = rgb(120, 200, 255), taxa = 9, sobe = -2, luz = 1.3, alcance = 14, nevoa = rgb(206, 230, 250) },
	ReiOco = { membro = "Torso", em = V(0, 0.5, -0.75), cor = rgb(255, 92, 44), taxa = 12, sobe = 6, luz = 0.7, alcance = 16, -- luz forte tinge a armadura toda de laranja
		 nevoa = rgb(66, 16, 26), quente = rgb(255, 176, 92), fogos = {
		{ "Head", V(0, 1.1, 0), 1.1, 9, 16, 26 }, { "Espada", V(0, 0, -1.6), 0.8, 0, 12, 20 }, { "Espada", V(0, 0, -3.2), 0.9, 0, 12, 22 }, { "Espada", V(0, 0, -4.8), 0.7, 0, 9, 18 },
		{ "Left Arm", V(-0.6, 1.2, 0), 0.9, 0, 0, 12 }, { "Right Arm", V(0.6, 1.2, 0), 0.9, 0, 0, 12 },
	} },
	Uivo = { membro = "Torso", em = V(0, 0.4, -0.9), cor = rgb(72, 160, 255), taxa = 14, sobe = -1.4, luz = 0.8, alcance = 16, nevoa = rgb(206, 230, 250), quente = rgb(196, 232, 255), fogos = {
		{ "Head", V(-0.5, 0.25, -0.85), 0.34, 10, 16, 24 }, { "Head", V(0.5, 0.25, -0.85), 0.34, 10, 16, 24 }, { "Torso", V(0, 1.5, 1), 0.8, 0, 8, 16 },
		{ "Left Arm", V(-0.5, -1.9, 0.1), 0.6, 0, 10, 18 }, { "Right Arm", V(0.5, -1.9, 0.1), 0.6, 0, 10, 18 },
	} },
}

-- segundo da animacao de despertar em que cada membro acende; fogo = labaredas e particulas, halo = a coroa das costas, neve = ela cai
local WAKE: { [string]: { [string]: number } } = {
	ReiOco = { Espada = 0.5, ["Right Arm"] = 1.3, ["Left Arm"] = 1.3, Torso = 1.5, Head = 2, fogo = 2.6, halo = 2.9 },
	Uivo = { Head = 1.3, Torso = 2.2, ["Left Arm"] = 1.8, ["Right Arm"] = 3.2, ["Left Leg"] = 4, ["Right Leg"] = 4, fogo = 1.6, neve = 3.9 },
}
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

type Hinge = { motor: Motor6D, part: string, side: number, front: boolean, angle: number, speed: number, phase: number }
type Body = { model: Model, root: BasePart, icy: boolean, hinges: { Hinge }, cores: { [BasePart]: Color3 }, skins: { BasePart }, grown: { BasePart }, emitters: { ParticleEmitter }, rates: { [ParticleEmitter]: { number } }, hot: Color3?, light: PointLight?, power: number, spread: number, glow: number, gone: boolean,
	limbs: { [BasePart]: string }, lit: { [string]: number }, halo: { { motor: Motor6D, part: BasePart } }, turn: number, open: number, snow: { BasePart }, wake: number?, pace: number, order: { [string]: number }? }
local bodies: { [Instance]: Body } = {}

local function emitter(parent: Instance, texture: string, color: Color3, rate: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.Rate, e.SpreadAngle = texture, ColorSequence.new(color), rate, Vector2.new(180, 180)
	e.Rotation, e.Parent = NumberRange.new(0, 360), parent
	return e
end

-- O corpo caido some: os da vila estouram em gelo, os do castelo viram cinza com brasa
local function dissolve(b: Body)
	if b.gone or not b.root.Parent then
		return
	end
	b.gone = true
	local torso = b.model:FindFirstChild("Torso") :: BasePart?
	local at, scale = (torso or b.root).Position, b.model:GetScale()
	for _, e in b.emitters do
		e.Enabled = false
	end
	if b.light then
		b.light.Enabled = false
	end
	if b.icy then
		local floor = at.Y - 0.8 * scale
		Gelo.ourico(at, 3.4 * scale, 0.05, nil, floor)
		Gelo.chips(at, 14, 1.2 * scale, 12, floor)
		Sons.tocar("quebraGelo", at)
	elseif torso then
		local ash, ember = emitter(torso, SMOKE, rgb(34, 24, 32), 0), emitter(torso, SPARK, rgb(255, 84, 52), 0)
		ash.Size, ash.Transparency = NumberSequence.new(1.4 * scale, 3 * scale), NumberSequence.new(0.35, 1)
		ash.Lifetime, ash.Speed, ash.Acceleration = NumberRange.new(0.7, 1.3), NumberRange.new(1, 4), V(0, 5, 0)
		ember.Size, ember.LightEmission, ember.LightInfluence = NumberSequence.new(0.35, 0), 1, 0
		ember.Lifetime, ember.Speed, ember.Acceleration = NumberRange.new(0.8, 1.5), NumberRange.new(1, 5), V(0, 7, 0)
		ash:Emit(16)
		ember:Emit(26)
		Sons.tocar("desfazer", at)
	end
	local time = TweenInfo.new(if b.icy then 0.05 else 0.7)
	for _, p in b.model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			TweenService:Create(p, time, { Transparency = 1 }):Play()
		end
	end
end

local function adopt(model: Instance)
	local kind = model:GetAttribute("Inimigo") :: string?
	local root = kind and model:WaitForChild("HumanoidRootPart", 10)
	if not kind or not root or not root:IsA("BasePart") or not model:IsA("Model") or bodies[model] then
		return
	end
	local scale = model:GetScale()
	local spec = Inimigos[kind]
	local b: Body = { model = model, root = root, icy = spec.gelo == true, hinges = {}, cores = {}, skins = {}, grown = {}, emitters = {}, rates = {}, hot = nil, light = nil, power = 0, spread = 0, glow = 0, gone = false,
		limbs = {}, lit = {}, halo = {}, turn = 0, open = 0, snow = {}, wake = nil, pace = 1, order = WAKE[kind] }
	bodies[model] = b
	model.Destroying:Once(function()
		bodies[model] = nil
	end)
	local function look(piece: Instance)
		if not piece:IsA("BasePart") or piece.Name ~= "Osso" then
			return
		end
		local part = piece:GetAttribute("Parte")
		if part == "Nucleo" or spec.chefe and piece.Material == Enum.Material.Neon then -- no chefe, ate os olhos das caveiras dormem
			b.cores[piece] = piece.Color
		elseif piece.Material ~= Enum.Material.Neon then
			table.insert(b.skins, piece)
		end
		if part == "Fase2" then -- o que so cresce na segunda fase
			table.insert(b.grown, piece)
			piece.Transparency = if (model:GetAttribute("Fase") or 1) :: number >= 2 then 0 else 1
		end
		if part == "Neve" then
			table.insert(b.snow, piece)
			piece.Transparency = if model:GetAttribute("Dormindo") then 0 else 1
		end
		local held = piece:FindFirstChildWhichIsA("JointInstance") or piece:FindFirstChildOfClass("WeldConstraint")
		local limb = held and (held :: any).Part0 :: BasePart?
		b.limbs[piece] = if limb then limb.Name else "Torso"
		local motor = piece:FindFirstChildOfClass("Motor6D")
		if motor and part == "Halo" then
			table.insert(b.halo, { motor = motor, part = piece })
		end
		if motor and (part == "Pano" or part == "Asa" or part == "Cauda") then
			local at = motor.C0.Position
			table.insert(b.hinges, { motor = motor, part = part, side = math.sign(at.X), front = at.Z < 0, angle = 0, speed = 0, phase = at.X * 1.9 + at.Y })
		end
	end
	for _, piece in model:GetChildren() do
		look(piece)
	end
	model.ChildAdded:Connect(look)

	local set = LOOK[kind]
	local limb = set and model:WaitForChild(set.membro, 5)
	if set and limb then
		local a = Instance.new("Attachment")
		a.Name, a.Position, a.Parent = "Vida", set.em * scale, limb
		local e = emitter(a, SPARK, set.cor, set.taxa)
		e.Color, e.LightEmission, e.LightInfluence, e.Brightness = ColorSequence.new(set.cor:Lerp(WHITE, 0.4), set.cor), 1, 0, 2
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.22 * scale, 0.08), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.6, 1.4), NumberRange.new(0.8, 2.6), 1.2, V(0, set.sobe, 0)
		table.insert(b.emitters, e)
		if set.luz > 0 then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = set.cor, set.alcance, 0, false, a
			b.light, b.power = l, set.luz
		end
		b.hot = set.quente
		for _, q in set.fogos or {} do
			local from = model:WaitForChild(q[1], 5)
			if from then
				local spot = Instance.new("Attachment")
				spot.Name, spot.Position, spot.Parent = "Fogo", q[2] * scale, from
				local f = emitter(spot, FIRE, set.cor, q[4])
				local size = q[3] * scale
				f.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, set.quente or WHITE), ColorSequenceKeypoint.new(0.35, set.cor), ColorSequenceKeypoint.new(1, set.cor:Lerp(Color3.new(), 0.7)) })
				f.LightEmission, f.LightInfluence, f.Brightness = 0.9, 0, 1.6
				f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(0.3, size, size * 0.2), NumberSequenceKeypoint.new(1, 0) })
				f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(1, 1) })
				f.Lifetime, f.Speed, f.Acceleration, f.RotSpeed = NumberRange.new(0.35, 0.75), NumberRange.new(0.5, 2), V(0, 9, 0), NumberRange.new(-60, 60)
				b.rates[f] = { q[4], q[5], q[6] }
				table.insert(b.emitters, f)
			end
		end
		if set.nevoa then
			local hem = Instance.new("Attachment")
			hem.Name, hem.Position, hem.Parent = "Barra", V(0, -2.5 * scale, 0), root
			local m = emitter(hem, SMOKE, set.nevoa, 9)
			m.LightInfluence = 0.6
			m.Size = NumberSequence.new(1 * scale, 3 * scale)
			m.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.72), NumberSequenceKeypoint.new(1, 1) })
			m.Lifetime, m.Speed = NumberRange.new(1, 1.9), NumberRange.new(0.6, 2)
			m.EmissionDirection, m.SpreadAngle = Enum.NormalId.Front, Vector2.new(5, 180)
			table.insert(b.emitters, m)
		end
	end

	if model:GetAttribute("Dormindo") and spec.estatua then -- pedra apagada
		for _, p in b.skins do
			p.Color = rgb(150, 150, 156)
		end
		model:GetAttributeChangedSignal("Dormindo"):Once(function()
			for _, p in b.skins do
				TweenService:Create(p, TweenInfo.new(0.5), { Color = WHITE }):Play()
			end
		end)
	end
	if spec.entrada and model:GetAttribute("Dormindo") then
		model:GetAttributeChangedSignal("Despertando"):Once(function()
			local from = (model:GetAttribute("Despertando") or 0) :: number
			b.pace = if from > 0 then spec.entrada.curta[2] else 1
			b.wake = os.clock() - from / b.pace
			if (workspace.CurrentCamera :: Camera).CFrame.Position:FuzzyEq(root.Position, 1) or ((workspace.CurrentCamera :: Camera).CFrame.Position - root.Position).Magnitude < FAR then
				Chefes.despertar(model, kind, from, b.pace)
			end
		end)
	end
	if spec.chefe then
		model:GetAttributeChangedSignal("Fase"):Connect(function()
			local phase = math.clamp(model:GetAttribute("Fase") or 1, 1, 3)
			for f, rate in b.rates do
				f.Rate = rate[phase]
				f:Emit(rate[phase])
			end
			b.power *= 1.4
			for _, p in if phase == 2 then b.grown else {} do
				TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 0 }):Play()
				Gelo.chips(p.Position, 5, 0.5 * scale, 11, root.Position.Y - 3 * scale)
			end
		end)
	end
	if not spec.chefe or b.icy then
		model:GetAttributeChangedSignal("Derrotado"):Connect(function()
			if model:GetAttribute("Derrotado") then
				task.delay(if spec.chefe then 3.7 else 1.25, dissolve, b)
			end
		end)
	end
end

local folder = workspace:WaitForChild("Inimigos")
folder.ChildAdded:Connect(adopt)
for _, model in folder:GetChildren() do
	task.spawn(adopt, model)
end

local STIFF, DRAG = 60, 6.5
local nextPulse = 0
RunService.PreSimulation:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera or next(bodies) == nil then
		return
	end
	local now = os.clock()
	local step = math.min(dt, 1 / 30)
	local pulse = now >= nextPulse
	if pulse then
		nextPulse = now + 0.05
	end
	for model, b in bodies do
		if not b.root.Parent or b.gone then
			continue
		end
		local near = (camera.CFrame.Position - b.root.Position).Magnitude < FAR
		local asleep = model:GetAttribute("Dormindo") ~= nil
		local order = b.order
		-- quanto do despertar ja passou para quem acende em `name`: 0 dormindo, 1 aceso
		local function risen(name: string, time: number): number
			return if b.wake and order then smooth(((now - b.wake) * b.pace - (order[name] or 2)) / time) else 0
		end
		if pulse then
			local out = b.hot and (model:GetAttribute("Derrotado") or model:GetAttribute("Tonto"))
			asleep = asleep or out and model:GetAttribute("Derrotado") ~= nil
			local dead = model:GetAttribute("Derrotado") ~= nil
			b.glow += ((if asleep then (if dead then 0 else risen("Torso", 0.9)) elseif out then 0.3 else 1) - b.glow) * 0.12
			if order then
				for _, name in b.limbs do
					b.lit[name] = -1
				end
				for name in b.lit do
					b.lit[name] = if asleep and not dead then risen(name, 0.9) else b.glow
				end
				if #b.snow > 0 and (b.snow[1].Transparency < 1) then
					for i, p in b.snow do -- solta aos pedacos
						p.Transparency = if asleep then smooth(risen("neve", 1.6) * 1.5 - 0.5 * (i - 1) / #b.snow) else 1
					end
				end
			end
			local phase = if b.hot then math.clamp(model:GetAttribute("Fase") or 1, 1, 3) else 1
			local beat = 0.5 + 0.5 * math.sin(now * (2.8 + 1.4 * (phase - 1)) + b.root.Position.X)
			for core, color in b.cores do
				if b.hot then
					color = color:Lerp(b.hot, 0.22 * (phase - 1))
				end
				core.Color = rgb(44, 38, 46):Lerp(color:Lerp(Color3.new(), 0.28 * (1 - beat)):Lerp(WHITE, 0.14 * beat), if order then b.lit[b.limbs[core]] or b.glow else b.glow)
			end
			if b.light then
				b.light.Brightness = b.power * b.glow * (0.6 + 0.4 * beat)
			end
			for _, e in b.emitters do
				e.Enabled = near and (not asleep or not dead and risen("fogo", 0.5) > 0.5)
			end
		end
		if #b.halo > 0 then -- junta-se girando depressa, depois gira devagar; cada fase acelera
			local dim = model:GetAttribute("Derrotado") or model:GetAttribute("Tonto")
			local goal = if dim then 0 elseif model:GetAttribute("Dormindo") then risen("halo", 1.4) else 1
			b.open += (goal - b.open) * math.min(1, step * 5)
			b.turn += step * (0.3 + 0.35 * (((model:GetAttribute("Fase") or 1) :: number) - 1) + 6 * (1 - b.open))
			local frame = CFrame.new(0, (0.07 * math.sin(now * 1.4) - 1.1 * (1 - b.open)) * model:GetScale(), 0) * CFrame.Angles(0, 0, b.turn)
			for _, h in b.halo do
				h.motor.Transform = frame
				h.part.Transparency = 1 - b.open
			end
		end
		if not near then
			continue
		end
		local v = b.root.CFrame:VectorToObjectSpace(b.root.AssemblyLinearVelocity)
		local pace = math.sqrt(v.X * v.X + v.Z * v.Z)
		local flying = math.abs(v.Y) > 7
		b.spread += ((if flying then 1 else 0) - b.spread) * math.min(1, step * 12)
		for _, h in b.hinges do
			if h.part == "Asa" then
				-- fechada no sono, meio aberta no chao, toda aberta e batendo no ar
				local fold = if asleep then 1.05 else 0.5 - 0.1 * math.sin(now * 2) - 0.75 * b.spread
				local flap = if asleep then -0.28 else 0.07 * math.sin(now * 2 + 1) + math.min(pace, 16) * 0.012 * math.sin(now * 9) + 0.55 * b.spread * math.sin(now * 19)
				h.angle += (fold - h.angle) * math.min(1, step * 10)
				h.speed += (flap - h.speed) * math.min(1, step * 22)
				h.motor.Transform = CFrame.Angles(0, -h.side * h.angle, h.side * h.speed)
			elseif h.part == "Cauda" then
				h.motor.Transform = if asleep then CFrame.Angles(0.25, 0.5, 0) else CFrame.Angles(0.08 * math.sin(now * 1.7) + 0.5 * b.spread, 0.3 * math.sin(now * 1.3) + 0.2 * math.sin(now * 6) * math.min(1, pace / 10), 0)
			else
				local flutter = math.sin(now * (1.7 + pace * 0.3) + h.phase) * (0.05 + math.min(pace, 20) * 0.005)
				local goal = if h.front then math.clamp(v.Z * 0.03, 0, 0.5) else math.clamp(-v.Z * 0.04 - math.min(0, v.Y) * 0.016, -0.05, 1)
				h.speed += ((goal + flutter - h.angle) * STIFF - h.speed * DRAG) * step
				h.angle = math.clamp(h.angle + h.speed * step, -0.1, 1.2)
				h.motor.Transform = CFrame.Angles(if h.front then h.angle else -h.angle, 0, flutter * 0.5)
			end
		end
	end
end)
