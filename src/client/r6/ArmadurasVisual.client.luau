--!strict
-- As armaduras vivas: as capas e abas balancam com o andar, as gemas pulsam e cada conjunto solta a sua particula.
-- Vale para todos os jogadores. As pecas "Pano" (numa dobradica) e "Nucleo" vem de ModelosArmaduras; Mochila as veste.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local EfeitosRaizes = require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosRaizes") :: ModuleScript) :: any

local rgb, WHITE = Color3.fromRGB, Color3.new(1, 1, 1)
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local FAR = 110

-- o que sai de cada conjunto: em que membro e onde, cor, quantas por segundo, para onde vao, e a luz
type Fx = { membro: string, em: Vector3, cor: Color3, taxa: number, tamanho: number, sobe: number, luz: number, nevoa: Color3?, fumo: { { any } }? } -- fumo = { membro, onde }: de onde sobe fumaca
local FX: { [string]: Fx } = {
	coracao = { membro = "Torso", em = Vector3.new(0, 0.36, -0.9), cor = rgb(255, 58, 52), taxa = 5, tamanho = 0.15, sobe = 2.6, luz = 0.9 },
	nevasca = { membro = "Torso", em = Vector3.new(0, 0.6, 0), cor = rgb(150, 226, 255), taxa = 7, tamanho = 0.13, sobe = -1.6, luz = 0.5, nevoa = rgb(220, 240, 255) },
	chama = { membro = "Left Arm", em = Vector3.new(-0.8, -0.6, 0), cor = rgb(255, 92, 48), taxa = 6, tamanho = 0.13, sobe = 3, luz = 0.5 },
	sombra = { membro = "Torso", em = Vector3.new(0, -0.3, 0), cor = rgb(138, 76, 255), taxa = 6, tamanho = 0.15, sobe = 1.4, luz = 0.5, nevoa = rgb(62, 44, 96) },
	alvorada = { membro = "Torso", em = Vector3.new(0, 0.4, 0), cor = rgb(255, 206, 110), taxa = 8, tamanho = 0.15, sobe = 1.8, luz = 0.7 },
	rubra = { membro = "Torso", em = Vector3.new(0, 0, 0), cor = rgb(255, 84, 40), taxa = 7, tamanho = 0.14, sobe = 3, luz = 0.5 },
	ordem = { membro = "Torso", em = Vector3.new(0, 0.2, 0), cor = rgb(255, 60, 66), taxa = 5, tamanho = 0.14, sobe = 0.9, luz = 0.5 },
	vespera = { membro = "Torso", em = Vector3.new(0, 0.1, 0), cor = rgb(150, 70, 255), taxa = 9, tamanho = 0.16, sobe = 2.4, luz = 0.5, nevoa = rgb(44, 22, 84) },
	forja = { membro = "Torso", em = Vector3.new(0, 0.5, -0.95), cor = rgb(255, 110, 30), taxa = 10, tamanho = 0.15, sobe = 3.4, luz = 0.9, fumo = { { "Left Arm", Vector3.new(-0.7, 2.2, 0.5) }, { "Left Arm", Vector3.new(-0.08, 2, 0.7) } } },
	elmoforja = { membro = "Head", em = Vector3.new(0, 1.1, 0), cor = rgb(255, 130, 40), taxa = 6, tamanho = 0.13, sobe = 4, luz = 0.3 },
	mare = { membro = "Torso", em = Vector3.new(0, 0.4, -0.95), cor = rgb(70, 226, 214), taxa = 7, tamanho = 0.16, sobe = 2, luz = 0.7 },
	elmomare = { membro = "Head", em = Vector3.new(0, 0.86, -1.75), cor = rgb(150, 255, 240), taxa = 5, tamanho = 0.12, sobe = 0.8, luz = 0.8 }, -- a isca ilumina o caminho
	espinheiro = { membro = "Torso", em = Vector3.new(0, 0.36, -1), cor = rgb(186, 255, 92), taxa = 6, tamanho = 0.15, sobe = 1.2, luz = 0.6 }, -- o polen da rosa
	elmoespinheiro = { membro = "Head", em = Vector3.new(0, 1.3, 0), cor = rgb(255, 226, 120), taxa = 4, tamanho = 0.12, sobe = -0.9, luz = 0.25 },
	tempestade = { membro = "Torso", em = Vector3.new(0, 0.34, -1), cor = rgb(255, 200, 60), taxa = 7, tamanho = 0.14, sobe = 1.6, luz = 0.7, nevoa = rgb(40, 44, 82) },
	elmotempestade = { membro = "Head", em = Vector3.new(0, 1.2, 0.6), cor = rgb(255, 216, 90), taxa = 4, tamanho = 0.12, sobe = 2.6, luz = 0.25 },
	mantorei = { membro = "Torso", em = Vector3.new(0, 0.64, -0.95), cor = rgb(255, 74, 60), taxa = 1.5, tamanho = 0.12, sobe = 1.5, luz = 0 },
}

type Cloth = { hinge: Motor6D, front: boolean, side: number, angle: number, speed: number, roll: number, phase: number }
type Worn = { model: Instance, cloths: { Cloth }, cores: { [BasePart]: { copia: BasePart, cor: Color3 } }, light: PointLight?, emitters: { ParticleEmitter }, rates: { number }, power: number, heat: number }
local worn: { [Instance]: Worn } = {}

-- Mudar a cor de uma peca vestida obriga o Roblox a remontar o boneco inteiro: com a armadura completa, 20 ms de cada vez. Por isso quem
-- pulsa e uma copia, presa no mesmo lugar mas fora do boneco; a original fica invisivel e as telas que copiam o boneco a mostram de novo.
local outside = Instance.new("Folder")
outside.Name, outside.Parent = "NucleosVivos", workspace
local function lift(piece: BasePart): BasePart?
	local joint = piece:WaitForChild("WeldConstraint", 5)
	local limb = joint and joint:IsA("WeldConstraint") and joint.Part0
	if not limb then
		return nil
	end
	local copy = piece:Clone()
	copy:ClearAllChildren()
	copy.Anchored = false
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0, weld.Parent = limb, copy, limb.CFrame:ToObjectSpace(piece.CFrame), copy
	copy.Parent = outside
	piece.Transparency = 1
	piece:SetAttribute("NucleoFora", true)
	return copy
end

local function wear(model: Instance): Worn
	local w: Worn = { model = model, cloths = {}, cores = {}, light = nil, emitters = {}, rates = {}, power = 0, heat = 0 }
	worn[model] = w
	model.Destroying:Once(function()
		worn[model] = nil
		for _, core in w.cores do
			core.copia:Destroy()
		end
	end)
	local function adopt(piece: Instance)
		if piece:IsA("BasePart") and piece.Name == "Nucleo" and not w.cores[piece] then
			local copy = lift(piece)
			if copy and worn[model] == w then
				w.cores[piece] = { copia = copy, cor = piece.Color }
			elseif copy then
				copy:Destroy()
			end
		elseif piece:IsA("BasePart") and piece.Name == "Pano" then
			local hinge = piece:WaitForChild("Motor6D", 5)
			if hinge and hinge:IsA("Motor6D") then
				local at = hinge.C0.Position
				table.insert(w.cloths, { hinge = hinge, front = at.Z < 0, side = at.X, angle = 0, speed = 0, roll = 0, phase = at.X * 1.9 })
			end
		end
	end
	model.DescendantAdded:Connect(adopt)
	for _, d in model:GetDescendants() do
		task.spawn(adopt, d)
	end
	if model:GetAttribute("Item") == "espinheiro" then
		EfeitosRaizes.preparar()
	end
	local fx = FX[(model:GetAttribute("Item") :: string?) or ""]
	local limb = fx and model:WaitForChild(fx.membro, 5)
	if fx and limb then
		local a = Instance.new("Attachment")
		a.Name, a.Position, a.Parent = "Vida", fx.em, limb
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Brightness = SPARK, ColorSequence.new(fx.cor:Lerp(WHITE, 0.5), fx.cor), 1, 0, 2
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, fx.tamanho, fx.tamanho * 0.4), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.7, 1.5), NumberRange.new(0.6, 2.2), 1.2, Vector2.new(180, 180)
		e.Acceleration, e.Rate, e.Parent = Vector3.yAxis * fx.sobe, fx.taxa, a
		table.insert(w.emitters, e)
		if fx.nevoa then
			local m = Instance.new("ParticleEmitter")
			m.Texture, m.Color, m.LightInfluence = SMOKE, ColorSequence.new(fx.nevoa), 0.5
			m.Size = NumberSequence.new(0.6, 2)
			m.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.84), NumberSequenceKeypoint.new(1, 1) })
			m.Lifetime, m.Speed, m.SpreadAngle = NumberRange.new(1, 1.8), NumberRange.new(0.5, 1.4), Vector2.new(180, 180)
			m.Acceleration, m.Rate, m.Parent = -Vector3.yAxis * 1.6, 4, a
			table.insert(w.emitters, m)
		end
		for _, q in fx.fumo or {} do
			local from = model:WaitForChild(q[1], 5)
			if from then
				local mouth = Instance.new("Attachment")
				mouth.Name, mouth.Position, mouth.Parent = "Vida", q[2], from
				local s = Instance.new("ParticleEmitter")
				s.Texture, s.Color, s.LightInfluence = SMOKE, ColorSequence.new(rgb(96, 62, 50), rgb(46, 42, 46)), 0.6
				s.Size, s.Rotation, s.RotSpeed = NumberSequence.new(0.35, 1.7), NumberRange.new(0, 360), NumberRange.new(-40, 40)
				s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 1) })
				s.Lifetime, s.Speed, s.SpreadAngle = NumberRange.new(0.9, 1.6), NumberRange.new(1.5, 3), Vector2.new(14, 14)
				s.Acceleration, s.Rate, s.Parent = Vector3.yAxis * 2.5, 7, mouth
				table.insert(w.emitters, s)
			end
		end
		if fx.luz > 0 then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = fx.cor, 7, 0, false, a
			w.light, w.power = l, fx.luz
		end
		for i, each in w.emitters do
			w.rates[i] = each.Rate
		end
	end
	return w
end

-- Cada tira e uma mola: o vento de quem anda a levanta, e ela volta com atraso. Presa embaixo da arma guardada, quase nao sobe.
local STIFF, DRAG = 70, 7
local function sway(w: Worn, root: BasePart, held: boolean, dt: number)
	local v = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local clock = os.clock()
	local pace = math.sqrt(v.X * v.X + v.Z * v.Z)
	local step = math.min(dt, 1 / 30)
	for _, c in w.cloths do
		local flutter = math.sin(clock * (2.2 + pace * 0.42) + c.phase) * (0.02 + math.min(pace, 30) * 0.0045)
		local goal
		if c.front then -- a da frente so abre para fora, batida pelas pernas
			goal = math.clamp(v.Z * 0.03, 0, 0.5) + math.abs(math.sin(clock * pace * 0.36)) * math.min(pace, 20) * 0.014
		else
			goal = math.clamp(-v.Z * 0.036 - math.min(0, v.Y) * 0.016, -0.05, 1.15) + math.abs(v.X) * 0.008
			if held then
				goal = math.min(goal, 0.2)
			end
		end
		c.speed += ((goal + flutter - c.angle) * STIFF - c.speed * DRAG) * step
		c.angle = math.clamp(c.angle + c.speed * step, -0.08, 1.4)
		c.roll += (math.clamp(-v.X * 0.012, -0.3, 0.3) + flutter * 0.4 - c.roll) * math.min(1, step * 8)
		local open = if c.front then 0 else c.side * 0.1 * math.min(1, math.max(0, c.angle)) -- levantada, a capa se abre em leque
		c.hinge.Transform = CFrame.Angles(if c.front then c.angle else -c.angle, 0, c.roll + open)
	end
end

local nextPulse = 0
RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	local pulse = now >= nextPulse
	if pulse then
		nextPulse = now + 0.05
	end
	local camera = workspace.CurrentCamera
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local torso = character and character:FindFirstChild("Torso")
		if not character or not root or not root:IsA("BasePart") or not torso or not camera then
			continue
		end
		local near = (camera.CFrame.Position - root.Position).Magnitude < FAR
		local sheath = torso:FindFirstChild("Bainha")
		local held = sheath ~= nil and sheath:IsA("Weld") and sheath.Enabled
		for _, model in character:GetChildren() do
			if not model:IsA("Model") or not model:GetAttribute("Item") then
				continue
			end
			local w = worn[model]
			if not w then
				task.spawn(wear, model)
				continue
			end
			if near and #w.cloths > 0 then
				sway(w, root, held and model.Name ~= "VesteCoroa", dt) -- o penacho fica acima da arma guardada
			end
			if pulse then
				-- quanto mais perto de um poder que se enche (PoderCarga, 0 a 1), mais a armadura esquenta
				local charge = (character:GetAttribute("PoderCarga") :: number?) or 0
				w.heat += (charge - w.heat) * 0.16
				local heat = w.heat
				local beat = 0.5 + 0.5 * math.sin(now * (if charge > 0.6 then 7 else 2.6))
				for piece, core in w.cores do
					core.copia.Color = core.cor:Lerp(Color3.new(), 0.3 * (1 - beat)):Lerp(WHITE, 0.12 * beat + 0.42 * heat)
					core.copia.LocalTransparencyModifier = piece.LocalTransparencyModifier -- some junto quando uma cena esconde o boneco
				end
				if w.light then
					w.light.Brightness = w.power * (0.55 + 0.45 * beat) * (1 + 1.2 * heat)
					w.light.Range = 7 + 3 * heat
				end
				for i, e in w.emitters do
					e.Enabled = near
					e.Rate = (w.rates[i] or e.Rate) * (1 + 2.5 * heat)
				end
			end
		end
	end
end)
