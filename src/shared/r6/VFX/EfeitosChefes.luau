--!strict
-- O despertar dos chefes na cena de entrada. Cada efeito tem comeco, auge e fim: cresce devagar, estoura no segundo em que o corpo o
-- provoca e some aos poucos, com pouco contraste. Os segundos sao os de ReiDesperta e UivoDesperta (GeradorR6); os planos ficam em Cena.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local util = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local Gelo = (require(script.Parent:WaitForChild("EfeitosGelo") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = util.newAnchor, util.animate, util.easeOut, util.smooth

local V, rgb, TAU, FLAT = Vector3.new, Color3.fromRGB, math.pi * 2, Vector3.new(1, 0, 1)
local SPARK, SMOKE, FIRE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/fire_main.dds"
local EMBER, GLOW, ASH = rgb(255, 92, 40), rgb(255, 206, 140), rgb(46, 34, 40)
local SNOW, ICE = rgb(236, 245, 255), rgb(96, 178, 255)
local random = Random.new()

local Chefes = {}

-- 0 no comeco e no fim; sobe em `up` e desce em `down` (fracoes de x)
local function envelope(x: number, up: number, down: number): number
	return smooth(x / up) * (1 - smooth((x - 1 + down) / down))
end

local function shake(amount: number, at: Vector3)
	local character = Players.LocalPlayer.Character
	local camera = workspace.CurrentCamera
	if character and camera and (camera.CFrame.Position - at).Magnitude < 90 then
		character:SetAttribute("Tremor", amount)
		character:SetAttribute("TremorEm", os.clock())
	end
end

local function emitter(parent: Instance, texture: string, colors: { Color3 }, set: (ParticleEmitter) -> ()): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.LightInfluence = texture, 0, 0
	e.Color = if #colors == 1 then ColorSequence.new(colors[1]) else ColorSequence.new(colors[1], colors[2])
	e.Rotation, e.SpreadAngle = NumberRange.new(0, 360), Vector2.new(180, 180)
	set(e)
	e.Parent = parent
	return e
end
-- some no comeco e no fim da vida; `full` = opacidade no auge
local function veil(full: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 1 - full), NumberSequenceKeypoint.new(0.6, 1 - full * 0.7), NumberSequenceKeypoint.new(1, 1) })
end
-- solta particulas por `time` segundos, em quantidade que sobe e desce
local function flow(e: ParticleEmitter, rate: number, time: number, up: number?, down: number?)
	animate(time, function(_, x: number)
		e.Rate = rate * envelope(x, up or 0.3, down or 0.5)
	end)
	task.delay(time, function()
		e.Rate = 0
	end)
	Debris:AddItem(e, time + e.Lifetime.Max + 0.2)
end

-- fendas de energia que correm pelo chao, pulsam e esfriam
local function cracks(at: Vector3, radius: number, palette: string, grow: number, stay: number)
	local anchor = newAnchor(CFrame.new(at))
	local list = {}
	for i = 1, 8 do
		local turn, from = i / 8 * TAU + random:NextNumber(-0.25, 0.25), at
		for k = 1, 3 do
			turn += random:NextNumber(-0.55, 0.55)
			local to = from + V(math.cos(turn), 0, math.sin(turn)) * radius * random:NextNumber(0.26, 0.4)
			local part = Energia.raio(anchor, palette)
			if part then
				table.insert(list, { part = part, from = from, to = to, k = k, seed = random:NextNumber(0, 50) })
			end
			from = to
		end
	end
	anchor.Parent = workspace
	local total = grow + stay + 1.4
	animate(total, function(t: number)
		local reach = easeOut(t / grow) * 3
		local cool = 1 - smooth((t - grow - stay) / 1.4)
		for _, c in list do
			local u = math.clamp(reach - c.k + 1, 0, 1)
			Energia.esticar(c.part, c.from, c.from:Lerp(c.to, u), (1.9 - 0.4 * c.k) * (0.4 + 0.6 * cool), (if u > 0.02 then 1 else 0) * cool * (0.72 + 0.28 * math.noise(t * 3, c.seed)), Vector3.yAxis)
		end
	end)
	task.delay(total + 0.1, anchor.Destroy, anchor)
end

-- anel de fumaca que corre rente ao chao e um estouro baixo de poeira
local function wave(at: Vector3, reach: number, time: number, color: Color3, thick: number?)
	local full = thick or 1
	local anchor = newAnchor(CFrame.new(at + V(0, 0.4, 0)))
	local part = Energia.peca(anchor, "plano", "anel_fumaca")
	anchor.Parent = workspace
	if part then
		part.Color = color
		animate(time, function(_, x: number)
			local size = reach * 2 * easeOut(x)
			part.Size = V(size, size, 0.05)
			part.CFrame = CFrame.new(at + V(0, 0.35, 0)) * CFrame.Angles(-math.pi / 2, 0, x * 0.5)
			Energia.alpha(part, 0.75 * full * (1 - x) ^ 1.4)
		end)
	end
	local dust = emitter(anchor, SMOKE, { color }, function(e)
		e.Size, e.Transparency = NumberSequence.new(reach * 0.1, reach * 0.3), veil(0.42 * full)
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(time * 0.7, time * 1.3), NumberRange.new(reach * 0.9, reach * 2), 2.6
		e.EmissionDirection, e.SpreadAngle, e.Acceleration = Enum.NormalId.Front, Vector2.new(4, 180), V(0, 1.4, 0)
		e.LightInfluence = 0.7
	end)
	dust:Emit(30 * full)
	Debris:AddItem(anchor, time * 1.4 + 0.2)
end

-- brilho em estrela que abre e fecha num ponto do corpo
local function glint(part: BasePart, offset: Vector3, size: number, palette: string, color: Color3)
	local anchor = newAnchor(part.CFrame)
	local star = Energia.peca(anchor, "plano", "estrela_" .. palette)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = color, size * 5, 0, false, anchor
	anchor.Parent = workspace
	animate(0.9, function(_, x: number)
		local at = part.CFrame:PointToWorldSpace(offset)
		local open = if x < 0.18 then smooth(x / 0.18) else (1 - smooth((x - 0.18) / 0.82)) ^ 1.5
		anchor.CFrame, light.Brightness = CFrame.new(at), 0.9 * open
		if star then
			Energia.encarar(star, at, size * (0.3 + 0.7 * open), 0.5 * x)
			Energia.alpha(star, open)
		end
	end)
	Debris:AddItem(anchor, 1)
end

-- chama `act` uma vez, quando a cena acaba, e pulada ou porque o chefe sumiu
local function atEnd(model: Model, act: () -> ())
	local list: { RBXScriptConnection } = {}
	local over = false
	local function done()
		if over then
			return
		end
		over = true
		for _, c in list do
			c:Disconnect()
		end
		act()
	end
	task.delay(14, done)
	list[1] = model:GetAttributeChangedSignal("Dormindo"):Connect(done)
	list[2] = model.Destroying:Connect(done)
end

-- a luz da sala acompanha a cena: cada passo = { segundo, brilho, contraste, cor, tinta, quanto leva }
local function grade(model: Model, when: (number, () -> ()) -> (), steps: { { any } }, stop: number)
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Name, tone.Parent = "CenaChefe", Lighting
	atEnd(model, function()
		TweenService:Create(tone, TweenInfo.new(0.7), { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	end)
	for _, s in steps do
		when(s[1], function()
			TweenService:Create(tone, TweenInfo.new(s[6], Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Brightness = s[2], Contrast = s[3], Saturation = s[4], TintColor = s[5] }):Play()
		end)
	end
	Debris:AddItem(tone, stop)
end

Chefes.util = { envelope = envelope, emitter = emitter, veil = veil, flow = flow, cracks = cracks, wave = wave, glint = glint } -- EfeitosPoderes tambem usa

---------------------------------------------------------------- Rei Oco

local function king(model: Model, when: (number, () -> ()) -> ())
	local root, torso, head, blade = model:FindFirstChild("HumanoidRootPart") :: BasePart, model:FindFirstChild("Torso") :: BasePart, model:FindFirstChild("Head") :: BasePart, model:FindFirstChild("Espada") :: BasePart
	local k = model:GetScale()
	local floor = root.Position.Y - 3 * k
	local function under(p: Vector3): Vector3
		return V(p.X, floor + 0.12, p.Z)
	end
	local WHITE = Color3.new(1, 1, 1)
	grade(model, when, {
		{ 0, 0.02, 0.06, -0.38, rgb(220, 216, 236), 1 },
		{ 2.3, 0.01, 0.1, -0.22, rgb(255, 236, 228), 1.2 },
		{ 4.2, 0.02, 0.12, -0.16, rgb(255, 240, 230), 0.6 },
		{ 5.6, 0.1, 0.18, -0.05, rgb(255, 232, 214), 0.08 },
		{ 5.75, 0, 0, 0, WHITE, 1.4 },
	}, 9)

	-- brasas espalhadas voltam para o peito e a lamina acende
	when(0.1, function()
		local field = newAnchor(torso.CFrame)
		field.Size = V(11, 9, 11) * k
		field.Parent = workspace
		local e = emitter(field, SPARK, { EMBER, GLOW }, function(p)
			p.Shape, p.ShapeStyle, p.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
			p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.13, 0.06), NumberSequenceKeypoint.new(1, 0) })
			p.Lifetime, p.Speed, p.LightEmission, p.Brightness = NumberRange.new(1.3, 1.9), NumberRange.new(4, 6), 1, 2
			p.SpreadAngle = Vector2.new(24, 24)
		end)
		flow(e, 120, 2.6, 0.45, 0.4)
		-- uma luz baixa que sobe com a brasa: sem ela o plano da espada fica preto
		local low = Instance.new("PointLight")
		low.Color, low.Range, low.Brightness, low.Parent = rgb(255, 150, 104), 14, 0, blade
		animate(3.6, function(_, x: number)
			low.Brightness = 1.5 * envelope(x, 0.35, 0.4)
		end)
		Debris:AddItem(low, 3.7)
		Debris:AddItem(field, 5)
		cracks(under(blade.Position), 5.4 * k, "brasa", 2, 1.7)
		Sons.tocar("carga", torso)
	end)
	-- fumaca fria que escorre do degrau
	when(0, function()
		local low = newAnchor(CFrame.new(under(root.Position)))
		low.Size = V(10, 0.2, 8) * k
		low.Parent = workspace
		flow(emitter(low, SMOKE, { ASH }, function(e)
			e.Size, e.Transparency = NumberSequence.new(2 * k, 4.4 * k), veil(0.34)
			e.Lifetime, e.Speed, e.LightInfluence = NumberRange.new(2, 3.2), NumberRange.new(0.6, 2), 0.8
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(70, 180)
		end), 14, 5, 0.2, 0.5)
		Debris:AddItem(low, 9)
	end)
	-- olhos, depois a coroa
	when(2.1, function()
		for s = -1, 1, 2 do
			glint(head, V(0.34 * s, 0.24, -0.9) * k, 1.9 * k, "ruina", EMBER)
		end
		Sons.tocar("acende", head)
	end)
	when(2.7, function()
		local crown = Instance.new("Attachment")
		crown.Position, crown.Parent = V(0, 1, 0) * k, head
		flow(emitter(crown, FIRE, { GLOW, EMBER }, function(e)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * k), NumberSequenceKeypoint.new(0.35, 1.3 * k, 0.3), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency, e.LightEmission, e.Brightness = veil(0.85), 0.9, 1.6
			e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(0.5, 1), NumberRange.new(2, 5) :: any, V(0, 11, 0)
		end), 60, 1.7, 0.14, 0.7)
		Debris:AddItem(crown, 4)
		Sons.tocar("cargaSol", head)
	end)
	-- a espada sai do chao
	when(3.82, function()
		local at = under(blade.Position)
		wave(at, 9 * k, 1.5, rgb(132, 118, 124))
		shake(1.7, at)
		Sons.tocar("terremoto", at)
		local spot = newAnchor(CFrame.new(at))
		spot.Parent = workspace
		emitter(spot, SPARK, { GLOW, EMBER }, function(e)
			e.Size, e.LightEmission, e.Brightness = NumberSequence.new(0.24, 0), 1, 2.4
			e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.8, 1.7), NumberRange.new(12, 30), 2, V(0, -12, 0)
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(42, 42)
		end):Emit(46)
		Debris:AddItem(spot, 2)
	end)
	-- erguida, ela pega fogo e uma espiral de brasa sobe em volta dele
	when(4.1, function()
		for i, z in { -1.1, -2.2, -3.3, -4.4, -5.3 } do
			local spot = Instance.new("Attachment")
			spot.Position, spot.Parent = V(0, 0, z) * k, blade
			task.delay(0.09 * i, function()
				flow(emitter(spot, FIRE, { GLOW, EMBER }, function(e)
					e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 * k), NumberSequenceKeypoint.new(0.3, 0.95 * k, 0.25), NumberSequenceKeypoint.new(1, 0) })
					e.Transparency, e.LightEmission, e.Brightness = veil(0.9), 0.9, 1.8
					e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(0.3, 0.65), NumberRange.new(0.6, 2.4), V(0, 9, 0)
				end), 44, 2.3, 0.2, 0.55)
			end)
			Debris:AddItem(spot, 4)
		end
		local anchor = newAnchor(root.CFrame)
		local spiral = Energia.peca(anchor, "funil", "fita_brasa")
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = rgb(255, 170, 120), 26, 0, anchor
		anchor.Parent = workspace
		animate(1.9, function(t: number, x: number)
			local up = envelope(x, 0.45, 0.4)
			local high = (5 + 8 * easeOut(x)) * k
			light.Brightness = 1.1 * up
			if spiral then -- larga: passa em volta dele, sem cobrir o rosto
				spiral.Size = V((10 + 5 * x) * k, high, (10 + 5 * x) * k)
				spiral.CFrame = CFrame.new(root.Position.X, floor + high / 2, root.Position.Z) * CFrame.Angles(0, -t * 5, 0)
				Energia.alpha(spiral, 0.24 * up)
			end
		end)
		Debris:AddItem(anchor, 2)
		local room = newAnchor(CFrame.new(under(root.Position)))
		room.Size = V(34, 0.2, 34)
		room.Parent = workspace
		flow(emitter(room, SPARK, { GLOW, EMBER }, function(e)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, 0.17, 0.07), NumberSequenceKeypoint.new(1, 0) })
			e.Lifetime, e.Speed, e.LightEmission, e.Brightness = NumberRange.new(1.6, 3), NumberRange.new(3, 8), 1, 2
			e.EmissionDirection, e.SpreadAngle, e.Acceleration = Enum.NormalId.Top, Vector2.new(20, 20), V(0, 2, 0)
		end), 90, 3, 0.35, 0.5)
		Debris:AddItem(room, 7)
		Sons.tocar("cargaSol", blade)
	end)
	-- o talho: um arco de fogo que se abre e o chao que responde
	when(5.6, function()
		local at = under(root.Position + root.CFrame.LookVector * 4 * k)
		local anchor = newAnchor(root.CFrame)
		anchor.Parent = workspace
		for i, look in { { "fita_brasa", 1, 0.95 }, { "fita_ruina", 1.16, 0.55 } } do
			local arc = Energia.peca(anchor, "arco", look[1] :: string)
			if arc then
				local frame = root.CFrame * CFrame.new(0, 0.6 * k, 0) * CFrame.Angles(0.3, 0, -0.36) * CFrame.Angles(0, 0.5 + 0.2 * i, 0)
				animate(0.62, function(_, x: number)
					local wide = (13 + 7 * easeOut(x)) * k * (look[2] :: number) * 0.8
					arc.Size = V(wide, wide * 0.5, wide)
					arc.CFrame = frame * CFrame.Angles(0, 1.5 * easeOut(x), 0)
					Energia.alpha(arc, (look[3] :: number) * smooth(x / 0.1) * (1 - smooth((x - 0.25) / 0.75)))
				end)
			end
		end
		emitter(anchor, SPARK, { GLOW, EMBER }, function(e)
			e.Size, e.LightEmission, e.Brightness = NumberSequence.new(0.26, 0), 1, 2.4
			e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.8, 2), NumberRange.new(16, 46), 1.8, V(0, -7, 0)
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Front, Vector2.new(36, 60)
		end):Emit(70)
		Debris:AddItem(anchor, 2.2)
		wave(at, 15 * k, 1.8, rgb(150, 126, 120))
		cracks(at, 7 * k, "brasa", 0.25, 0.8)
		shake(2.6, at)
		Sons.tocar("corteForte", at)
		Sons.tocar("erupcao", at)
	end)
end

---------------------------------------------------------------- Skarn, o Uivo Branco

local function howler(model: Model, when: (number, () -> ()) -> ())
	local root, torso, head = model:FindFirstChild("HumanoidRootPart") :: BasePart, model:FindFirstChild("Torso") :: BasePart, model:FindFirstChild("Head") :: BasePart
	local k = model:GetScale()
	local floor = root.Position.Y - 3 * k
	grade(model, when, {
		{ 0, -0.1, 0.26, -0.3, rgb(232, 238, 255), 1 },
		{ 1.9, -0.02, 0.28, -0.22, rgb(236, 242, 255), 0.12 },
		{ 2.1, -0.1, 0.26, -0.25, rgb(232, 238, 255), 1 },
		{ 6.45, 0.02, 0.34, -0.12, rgb(232, 244, 255), 0.14 },
		{ 6.8, -0.08, 0.24, -0.1, rgb(240, 246, 255), 1.2 },
	}, 10)
	-- o ar limpa durante a cena: na nevoa da vila o pelo claro dele sumia no fundo
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		local before = air.Density
		TweenService:Create(air, TweenInfo.new(1.4), { Density = before * 0.62 }):Play()
		atEnd(model, function()
			TweenService:Create(air, TweenInfo.new(1.6), { Density = before }):Play()
		end)
	end

	-- o bafo, mais forte a cada respiracao
	for i, t in { 0.25, 1.55, 2.6, 4.3, 5.95 } do
		when(t, function()
			local mouth = Instance.new("Attachment")
			mouth.CFrame, mouth.Parent = CFrame.new(V(0, -0.5, -1.9) * k), head
			flow(emitter(mouth, SMOKE, { SNOW }, function(e)
				e.Size, e.Transparency = NumberSequence.new(0.5 * k, (1.5 + 0.15 * i) * k), veil(0.3 + 0.04 * i)
				e.Lifetime, e.Speed, e.Drag, e.LightInfluence = NumberRange.new(0.8, 1.5), NumberRange.new(5, 9), 2, 0.5
				e.EmissionDirection, e.SpreadAngle, e.Acceleration = Enum.NormalId.Front, Vector2.new(16, 16), V(0, 1.5, 0)
			end), 26, 0.8, 0.3, 0.6)
			Debris:AddItem(mouth, 3)
		end)
	end
	when(0.2, function()
		Sons.tocar("rosnado", head)
	end)
	-- os olhos abrem
	when(1.35, function()
		for s = -1, 1, 2 do
			glint(head, V(0.5 * s, 0.2, -0.9) * k, 1.5 * k, "lamina", ICE)
		end
		Sons.tocar("acende", head)
	end)
	-- uma garra no gelo, depois a outra
	for i, slam in { { 1.88, "Left Arm" }, { 3.28, "Right Arm" } } do
		when(slam[1] :: number, function()
			local arm = model:FindFirstChild(slam[2] :: string) :: BasePart
			local hand = arm.CFrame:PointToWorldSpace(V(0, -2.2, 0) * k)
			local at = V(hand.X, floor + 0.1, hand.Z)
			Gelo.rachadura(at, (4.6 + 1.6 * i) * k, 2.2)
			cracks(at, (3.4 + i) * k, "lamina", 0.4, 1.1)
			Gelo.chips(at + V(0, 0.6, 0), 10, 0.7, 12, floor)
			wave(at, 6 * k, 1.3, SNOW)
			shake(1.3 + 0.4 * i, at)
			Sons.tocar("congela", at)
			Sons.tocar("batida", at)
		end)
	end
	-- a neve escorre das costas enquanto ele se ergue e voa quando ele se sacode
	when(2.3, function()
		local back = Instance.new("Attachment")
		back.Position, back.Parent = V(0, 0.4, 1) * k, torso
		flow(emitter(back, SMOKE, { SNOW }, function(e)
			e.Size, e.Transparency = NumberSequence.new(0.7 * k, 1.8 * k), veil(0.55)
			e.Lifetime, e.Speed, e.LightInfluence = NumberRange.new(0.9, 1.6), NumberRange.new(1, 4), 0.8
			e.Acceleration = V(0, -13, 0)
		end), 30, 3, 0.5, 0.3)
		flow(emitter(back, SPARK, { SNOW }, function(e)
			e.Size, e.LightInfluence = NumberSequence.new(0.34, 0.1), 0.6
			e.Lifetime, e.Speed, e.Acceleration, e.Drag = NumberRange.new(1, 1.8), NumberRange.new(2, 7), V(0, -16, 0), 0.6
		end), 60, 3, 0.5, 0.3)
		Debris:AddItem(back, 6)
	end)
	when(5.05, function()
		local fur = Instance.new("Attachment")
		fur.Position, fur.Parent = V(0, 0.8, 0.3) * k, torso
		flow(emitter(fur, SMOKE, { SNOW }, function(e)
			e.Size, e.Transparency = NumberSequence.new(0.8 * k, 2.6 * k), veil(0.5)
			e.Lifetime, e.Speed, e.Drag, e.LightInfluence = NumberRange.new(0.6, 1.3), NumberRange.new(12, 24), 3.4, 0.7
			e.Acceleration = V(0, -5, 0)
		end), 110, 0.95, 0.25, 0.4)
		Gelo.chips(torso.Position, 12, 0.6, 14, floor)
		Debris:AddItem(fur, 3)
		Sons.tocar("rosnado", torso)
	end)
	-- o uivo: tres ondas de neve, o gelo brota em volta e a aurora abre no ceu
	when(6.4, function()
		Sons.tocar("uivo", head)
	end)
	when(6.5, function()
		local at = V(root.Position.X, floor + 0.1, root.Position.Z)
		shake(2.6, at)
		for i = 0, 2 do
			task.delay(0.26 * i, wave, at, (12 + 6 * i) * k, 1.7 + 0.3 * i, SNOW, 0.34 - 0.08 * i)
		end
		for i = 1, 9 do
			local a = i / 9 * TAU + random:NextNumber(-0.16, 0.16)
			local out = V(math.cos(a), 0, math.sin(a))
			if out:Dot(root.CFrame.LookVector) < 0.72 then -- a frente fica livre para a camera
				task.delay(0.03 * i, Gelo.ourico, at + out * random:NextNumber(6, 8) * k, random:NextNumber(1.3, 2.1) * k, 2.1, out * 0.7 + Vector3.yAxis, floor)
			end
		end
		local mouth = Instance.new("Attachment")
		mouth.CFrame, mouth.Parent = CFrame.new(V(0, -0.5, -1.9) * k), head
		flow(emitter(mouth, SMOKE, { SNOW, ICE }, function(e)
			e.Size, e.Transparency = NumberSequence.new(0.5 * k, 2 * k), veil(0.32)
			e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.7, 1.4), NumberRange.new(18, 30), 2.2
			e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Front, Vector2.new(15, 15)
		end), 70, 1.5, 0.12, 0.5)
		Debris:AddItem(mouth, 4)
		local sky = newAnchor(CFrame.new(at))
		sky.Parent = workspace
		local side = root.CFrame.RightVector * FLAT
		local back = -(root.CFrame.LookVector * FLAT)
		local beams = {}
		for i, c in { { rgb(96, 255, 214), 30, 24, 46 }, { rgb(92, 170, 255), 38, 18, 60 }, { rgb(164, 126, 255), 46, 30, 74 } } do
			local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
			a.Parent, b.Parent = sky, sky
			local from = at + back * (c[4] :: number) * 0.7 + V(0, c[2] :: number, 0)
			a.WorldCFrame = CFrame.fromMatrix(from - side * 80, (side + back * 0.9 * (-1) ^ i).Unit, Vector3.yAxis)
			b.WorldCFrame = CFrame.fromMatrix(from + side * 80, (side - back * 0.9 * (-1) ^ i).Unit, Vector3.yAxis)
			beam.Attachment0, beam.Attachment1, beam.CurveSize0, beam.CurveSize1 = a, b, 46, 46
			beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = SMOKE, Enum.TextureMode.Stretch, 0.4, 0.05 * (-1) ^ i
			beam.Color = ColorSequence.new(c[1] :: Color3, rgb(150, 210, 255))
			beam.FaceCamera, beam.Segments, beam.LightEmission, beam.LightInfluence, beam.Brightness = true, 30, 1, 0, 1.6
			beam.Transparency = NumberSequence.new(1)
			beam.Parent = sky
			beams[i] = { beam = beam, wide = c[3] :: number }
		end
		animate(5.5, function(t: number, x: number)
			local open = envelope(x, 0.22, 0.5)
			for i, item in beams do
				local alpha = open * (0.5 + 0.12 * math.sin(t * 1.3 + i * 2))
				item.beam.Width0, item.beam.Width1 = item.wide * (0.5 + 0.5 * open), item.wide * (0.6 + 0.4 * open)
				item.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 1 - alpha), NumberSequenceKeypoint.new(0.7, 1 - alpha * 0.8), NumberSequenceKeypoint.new(1, 1) })
			end
		end)
		Debris:AddItem(sky, 5.6)
	end)
end

local SHOWS: { [string]: (Model, (number, () -> ()) -> ()) -> () } = { ReiOco = king, Uivo = howler }

-- from = em que segundo a animacao comeca (a versao curta pula o inicio); pace = ritmo dela
function Chefes.despertar(model: Model, kind: string, from: number, pace: number)
	local show = SHOWS[kind]
	if not show or not model:FindFirstChild("Head") or not model:FindFirstChild("Torso") then
		return
	end
	show(model, function(t: number, act: () -> ())
		if t >= from then
			task.delay((t - from) / pace, function()
				-- pulou a cena, ou o chefe sumiu: o que faltava nao acontece
				if model.Parent and model:GetAttribute("Dormindo") then
					act()
				end
			end)
		end
	end)
end

return Chefes
