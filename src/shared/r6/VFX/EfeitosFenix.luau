--!strict
-- Voo da Fenix, a final do espadao Sentenca: tres cortes de fogo erguem o alvo, as chamas se juntam na lamina e viram uma fenix, que
-- da a volta no ceu, passa por cima de quem usa e atravessa o alvo. Cena pergunta a Fenix.lugar onde ela esta.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local Fenix = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local WHITE, GOLD, ORANGE, RED = Color3.new(1, 1, 1), Color3.fromRGB(255, 208, 96), Color3.fromRGB(255, 120, 30), Color3.fromRGB(190, 24, 8)
local FIRE, SPARK = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local random = Random.new()

-- segundos desde o acerto; iguais a Combate (cena e rota), Habilidades (marcas), Cena e a animacao
local GATHER, FORM, OPEN, LAUNCH, HIT = 2.35, 3, 3.45, 4.68, 7.3
local FAR = 14
-- os tres cortes: instante em que a lamina sai, desenho dele e inclinacao da meia-lua que voa
local CUTS = {
	{ em = 0.72, cut = { roll = -5, from = -40, to = 222, escala = 1.7 }, roll = -0.15 },
	{ em = 1.22, cut = { roll = 5, from = 222, to = -40, escala = 1.7 }, roll = 0.2 },
	{ em = 1.86, cut = { roll = -62, from = -50, to = 175, escala = 1.7 }, roll = -1.1 },
}
local REST = V(0, 12, 6) -- onde ela espera, atras e acima de quem usa
local REAR = V(0, 1.2, -1).Unit -- empinada, de peito para o alvo: as asas abertas aparecem inteiras
-- a volta: sobe pela esquerda, contorna o alvo por tras, desce pela direita e passa por cima de quem usa
local PATH = {
	{ t = LAUNCH, at = REST }, { t = 5.08, at = V(-7, 17, -3) }, { t = 5.52, at = V(-14, 23, -18) }, { t = 5.97, at = V(2, 22, -32) },
	{ t = 6.38, at = V(17, 17, -18) }, { t = 6.76, at = V(14, 15, 3) }, { t = 7.03, at = V(3, 13.5, 10) },
}

-- Onde ela esta no segundo `t`, no espaco da cena: origem no chao, debaixo de quem usa; -Z para o alvo, que esta em `seen`.
function Fenix.lugar(t: number, seen: Vector3): Vector3
	if t <= LAUNCH then
		return V(0, 3.5, 1.5):Lerp(REST, smooth((t - FORM) / 1.1)) + V(0, 0.35 * math.sin(t * 3), 0)
	elseif t >= HIT then
		local since = t - HIT
		return seen + V(0, 34 * since ^ 1.15, -9 * since)
	end
	local n = #PATH + 1
	local function key(i: number): (number, Vector3)
		if i >= n then
			return HIT, seen
		end
		return PATH[i].t, PATH[i].at
	end
	local function speed(i: number): Vector3
		local t0, a = key(math.max(1, i - 1))
		local t1, b = key(math.min(n, i + 1))
		return (b - a) / (t1 - t0)
	end
	local i = 1
	while i < n - 1 and key(i + 1) < t do
		i += 1
	end
	local t0, a = key(i)
	local t1, b = key(i + 1)
	local h = t1 - t0
	local s = (t - t0) / h
	local s2, s3 = s * s, s * s * s
	return a * (2 * s3 - 3 * s2 + 1) + speed(i) * h * (s3 - 2 * s2 + s) + b * (3 * s2 - 2 * s3) + speed(i + 1) * h * (s3 - s2)
end

local function flames(parent: Instance, rate: number, size: number, speed: number, life: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color = FIRE, ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.35, ORANGE), ColorSequenceKeypoint.new(1, RED) })
	e.LightEmission, e.LightInfluence, e.Brightness = 1, 0, 2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(0.25, size, size * 0.3), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Rate = NumberRange.new(life * 0.5, life), NumberRange.new(speed * 0.4, speed), rate
	e.Rotation, e.RotSpeed, e.EmissionDirection = NumberRange.new(0, 360), NumberRange.new(-120, 120), Enum.NormalId.Back
	e.SpreadAngle, e.Enabled, e.Parent = Vector2.new(25, 25), false, parent
	return e
end
local function embers(parent: Instance, rate: number, speed: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Brightness = SPARK, ColorSequence.new(GOLD, ORANGE), 1, 0, 2.5
	e.Size, e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55, 0.3), NumberSequenceKeypoint.new(1, 0) }), NumberSequence.new(0, 0.5)
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.7, 1.9), NumberRange.new(speed * 0.3, speed), Vector2.new(180, 180)
	e.Drag, e.Acceleration, e.Rate, e.Enabled, e.Parent = 1.6, V(0, 3, 0), rate, false, parent
	return e
end

-- lingua de fogo em pe, de frente para a camera
local function tongue(part: MeshPart?, foot: Vector3, wide: number, tall: number, alpha: number)
	local camera = workspace.CurrentCamera
	if part and camera then
		local way = (camera.CFrame.Position - foot) * FLAT
		local at = foot + UP * tall * 0.46
		show(part, CFrame.lookAt(at, at - (if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis)), V(wide, math.max(tall, 0.05), 0.05), alpha)
	end
end

-- A ave. draw(frame, size, flap, open, alpha): frame no meio do corpo, olhando para a frente; flap = -1 (asas embaixo) a 1, com a ponta
-- atrasada em `late`; open: 0 = asas recolhidas para tras, 1 = abertas.
local NEAR, TIPS, CHORD, LONG = 6, 7.4, 7.2, 9
local function newBird(parent: Instance): (CFrame, number, number, number, number, number) -> ()
	local body, aura = Energia.peca(parent, "ave", "peito_fenix"), { Energia.peca(parent, "tubo", "tubo_brasa"), Energia.peca(parent, "tubo", "tubo_brasa") }
	local core = newAnchor(C())
	core.Size, core.Parent = V(2, 2, 5), parent
	local light = util.newLight(core, Color3.fromRGB(255, 176, 92), 46)
	local fires = { flames(core, 70, 2.6, 9, 0.6), embers(core, 50, 7) }
	local wings = {}
	for k, side in { "E", "D" } do
		wings[k] = { s = k * 2 - 3, near = Energia.peca(parent, "asa1" .. side, "asa_fenix"), far = Energia.peca(parent, "asa2" .. side, "asa_fenix") }
		for _, part in { wings[k].near, wings[k].far } do
			if part then
				table.insert(fires, flames(part, 46, 2, 8, 0.5))
			end
		end
	end
	local crest, tails, eyes, trails = {}, {}, {}, {}
	for i = 1, 4 do
		crest[i] = Energia.peca(parent, "plano", "labareda")
	end
	for i = 1, 6 do
		tails[i] = Energia.peca(parent, "plano", "labareda")
	end
	for i = 1, 2 do
		local eye = Instance.new("Part")
		eye.Shape, eye.Material, eye.Color, eye.Anchored, eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.CastShadow = Enum.PartType.Ball, Enum.Material.Neon, WHITE, true, false, false, false, false
		eye.Transparency, eye.Parent = 1, parent
		eyes[i] = eye
	end
	for i = 1, 5 do -- tres fitas na cauda e uma em cada ponta de asa
		local a, b, trail = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
		a.Parent, b.Parent = core, core
		trail.Attachment0, trail.Attachment1, trail.FaceCamera, trail.LightEmission, trail.LightInfluence, trail.Brightness = a, b, true, 1, 0, 1
		trail.Lifetime, trail.MinLength = if i <= 3 then 0.6 else 0.35, 0.05
		trail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.3, ORANGE), ColorSequenceKeypoint.new(1, RED) })
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.45), NumberSequenceKeypoint.new(0.5, 0.65), NumberSequenceKeypoint.new(1, 1) })
		trail.WidthScale, trail.Enabled, trail.Parent = NumberSequence.new(1, 0), false, core
		trails[i] = { a = a, b = b, trail = trail }
	end
	return function(frame, size, flap, late, open, alpha)
		local on, L = alpha > 0.35, LONG * size
		core.CFrame, light.Brightness = frame, 1.1 * alpha
		show(body, frame, Vector3.one * L, alpha)
		local clock = os.clock()
		for i, part in aura do
			local w = L * (0.34 + 0.16 * i)
			show(part, frame * C(0, 0.02 * L, L * (0.12 + 0.12 * i)) * A(0, 0, clock * (if i == 1 then 5 else -4)), V(w, w, L * (1 + 0.3 * i)), (0.6 - 0.18 * i) * alpha)
		end
		for k, w in wings do
			local s = w.s
			local fold = 1 - open
			local near, tips, chord = NEAR * size, TIPS * size, CHORD * size
			local shoulder = frame * C(0.07 * L * s, 0.06 * L, -0.1 * L) * A(0, -(0.12 + 1.05 * fold) * s, 0) * A(0, 0, (0.16 + 0.62 * flap + 0.5 * fold) * s)
			local joint = shoulder * C(near * s, 0, 0) * A(0, 0, (-0.12 + 0.6 * late + 0.4 * fold) * s) * A(0, -0.5 * fold * s, 0)
			local wide = 0.45 + 0.55 * open
			show(w.near, shoulder * C(near / 2 * s, 0, chord * 0.3), V(near, chord * 0.42, chord * wide), alpha)
			show(w.far, joint * C(tips / 2 * s, 0, chord * 0.3), V(tips, chord * 0.42, chord * wide), alpha)
			local tip = joint * C(tips * 0.94 * s, chord * 0.1, chord * 0.1)
			trails[3 + k].a.WorldPosition, trails[3 + k].b.WorldPosition = tip.Position, tip * V(0, 0, 0.5 * size)
		end
		for i, part in crest do
			local tall = L * (0.3 - 0.03 * i) * (1 + 0.1 * math.sin(clock * 17 + i * 2))
			show(part, frame * C(0, 0.235 * L, -0.35 * L + 0.03 * L * i) * A(0.75 + 0.17 * i, 0, 0) * A(0, if i % 2 == 0 then PI / 2 else 0, 0) * C(0, tall * 0.42, 0), V(0.14 * L, tall, 0.05), 0.95 * alpha)
		end
		for i, part in tails do
			local lane = math.ceil(i / 2) - 2
			local tall = L * (if lane == 0 then 1.15 else 0.85) * (1 + 0.07 * math.sin(clock * 13 + i))
			show(part, frame * C(0.05 * L * lane, 0, 0.36 * L) * A(0, 0.3 * lane, 0) * A(PI / 2 + 0.06 * math.sin(clock * 6 + lane), 0, 0) * A(0, if i % 2 == 0 then PI / 2 else 0, 0) * C(0, tall * 0.42, 0), V(0.3 * L, tall, 0.05), 0.9 * alpha)
		end
		for i, eye in eyes do
			eye.Size, eye.Position, eye.Transparency = Vector3.one * 0.03 * L, frame * V(0.043 * L * (i * 2 - 3), 0.205 * L, -0.385 * L), if on then 0 else 1
		end
		for i = 1, 3 do
			local at = frame * C(0.09 * L * (i - 2) + 0.05 * L * math.sin(clock * 8 + i * 2), 0.05 * L * math.sin(clock * 7 + i), (if i == 2 then 1.1 else 0.85) * L)
			trails[i].a.WorldPosition, trails[i].b.WorldPosition = at * V(-0.022 * L, 0, 0), at * V(0.022 * L, 0, 0)
		end
		for _, item in trails do
			item.trail.Enabled = on
		end
		for _, e in fires do
			e.Enabled = on
		end
	end
end
Fenix.ave = newBird

-- Abertura: a espada entra no chao e o fogo corre ate o alvo. Devolve a funcao que para.
function Fenix.lancar(root: BasePart): () -> ()
	local look = (root.CFrame.LookVector * FLAT).Unit
	local start = V(root.Position.X, util.groundY(root), root.Position.Z) + look * 2.6
	local reach, speed = 36, 75
	for _, model in CollectionService:GetTagged("Alvo") do
		local body = model:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and not model:GetAttribute("Derrotado") then
			local to = (body.Position - start) * FLAT
			local ahead = to:Dot(look)
			if ahead > 0 and ahead < reach and (to - look * ahead).Magnitude < 4 then
				reach = ahead
			end
		end
	end
	local anchor = newAnchor(C(start))
	local list = {}
	for i = 1, math.ceil(reach / 0.8) do
		list[i] = { part = Energia.peca(anchor, "plano", "labareda"), far = i * 0.8, at = start + look * i * 0.8 + look:Cross(UP) * math.sin(i * 2.1) * 0.8, tall = rnd(1.8, 4.2), phase = rnd(0, TAU) }
	end
	local flare, splash = Energia.peca(anchor, "plano", "estrela_brasa"), Energia.peca(anchor, "plano", "estouro_brasa")
	local tip = newAnchor(C(start))
	tip.Parent = anchor
	local light, spray = util.newLight(tip, ORANGE, 20), embers(tip, 120, 12)
	spray.Enabled = true
	anchor.Parent = workspace
	animate(1.5, function(t)
		local far = math.min(reach, speed * t)
		local live = 1 - smooth((t - reach / speed - 0.05) / 0.25)
		tip.Position = start + look * far + UP
		spray.Enabled, light.Brightness = far < reach, 2.4 * live
		face(flare, tip.Position, 4.4, t * 7, live)
		face(splash, tip.Position, 3.6, -t * 9, live)
		for _, f in list do
			local since = t - f.far / speed
			local up = easeOut(since / 0.1) * (1 - 0.6 * smooth((since - 0.25) / 0.5))
			tongue(f.part, f.at, 2.3 + 0.2 * math.sin(t * 20 + f.phase), f.tall * up * (1 + 0.12 * math.sin(t * 25 + f.phase)), if since > 0 then 1 - smooth((since - 0.3) / 0.45) else 0)
		end
	end)
	task.delay(3, anchor.Destroy, anchor)
	return function()
		spray.Enabled = false
	end
end

local active: { [Model]: () -> () } = {}

function Fenix.voo(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local ground = V(root.Position.X, util.groundY(root), root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder
	local bird = newBird(folder)
	-- o fogo que sobe pela lamina
	local wrap = { Energia.peca(anchor, "tubo", "tubo_brasa"), Energia.peca(anchor, "tubo", "tubo_brasa"), Energia.peca(anchor, "tubo", "tubo_selo") }
	local edge = newAnchor(stage)
	edge.Parent = anchor
	local lick, glint = flames(edge, 90, 1.5, 4, 0.45), Energia.peca(anchor, "plano", "estrela_selo")
	lick.EmissionDirection = Enum.NormalId.Top
	local lamp = util.newLight(edge, ORANGE, 24)
	-- as meias-luas que voam ate o alvo
	local moons = {}
	for i in CUTS do
		moons[i] = { Energia.peca(anchor, "talhoCurtoE", "rasgo0_breu"), Energia.peca(anchor, "talhoCurtoE", "rasgo0_brasa"), Energia.peca(anchor, "talhoCurtoE", "rasgo0_selo") }
	end
	-- as chamas que correm para a lamina
	local streams = {}
	for i = 1, 44 do
		streams[i] = { s = util.newStreak(anchor, if i % 3 == 0 then WHITE else GOLD, if i % 2 == 0 then ORANGE else RED), a = rnd(0, TAU), r = rnd(6, 14), y = rnd(0.2, 9), late = rnd(0, 0.9), width = rnd(0.05, 0.2) }
	end
	local ring = {}
	for i = 1, 20 do -- so atras e dos lados, para nao tapar quem usa
		ring[i] = { part = Energia.peca(anchor, "plano", "labareda"), a = PI * (1.12 * i / 20 - 0.06) + rnd(-0.06, 0.06), r = rnd(5.5, 9), tall = rnd(2.4, 5), phase = rnd(0, TAU) }
	end
	-- fagulhas subindo por toda a volta enquanto esta noite
	local field = newAnchor(stage * C(0, 0.5, -10))
	field.Size, field.Parent = V(54, 1, 54), anchor
	local rising = embers(field, 75, 5)
	rising.Lifetime, rising.EmissionDirection, rising.SpreadAngle = NumberRange.new(2, 3.6), Enum.NormalId.Top, Vector2.new(20, 20)
	rising.Drag, rising.Acceleration, rising.Size = 0.4, V(0, 4, 0), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3, 0.15), NumberSequenceKeypoint.new(1, 0) })
	-- o rastro no chao, debaixo do mergulho
	local wake = {}
	for i = 1, 22 do
		local f = i / 22
		wake[i] = { part = Energia.peca(anchor, "plano", "labareda"), at = V((if i % 2 == 0 then 1 else -1) * (0.8 + 2.4 * f), 0, -1 - 12.5 * f), em = 7.1 + 0.2 * f, tall = rnd(2.4, 4.6), phase = rnd(0, TAU) }
	end
	local shape = Instance.new("Highlight") -- o contorno em brasa de quem usa, com a ave atras
	shape.FillTransparency, shape.OutlineColor, shape.OutlineTransparency = 1, GOLD, 1
	shape.DepthMode, shape.Adornee, shape.Parent = Enum.HighlightDepthMode.Occluded, character, folder
	local tone = Instance.new("ColorCorrectionEffect")
	local clock = Lighting.ClockTime
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace

	local finished, night, now = false, false, 0
	local struck: number? = nil
	local did: { [any]: boolean } = {}
	local function once(name: any, when: boolean): boolean
		if when and not did[name] then
			did[name] = true
			return true
		end
		return false
	end
	local function finish()
		if not finished then
			finished = true
			if night then
				Lighting.ClockTime = clock
			end
			tone:Destroy()
			folder:Destroy()
			active[character] = nil
		end
	end
	animate(HIT + 4, function(t: number)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if since > 1.7 or (not struck and t > HIT + 2) then
			finish()
			return
		end
		local seen = if victim and victim.Parent and not struck then stage:PointToObjectSpace(victim.Position) else V(0, 4, -FAR)
		local target = stage * seen
		if mine and not night and t > GATHER then
			night = true
			Lighting.ClockTime = 0
		end
		-- a lamina
		local heat = (if t < GATHER then 0.45 + 0.2 * smooth((t - 1.2) / 0.3) else 0.65 + 0.35 * smooth((t - GATHER) / 1)) * smooth((t - 0.3) / 0.3) * (1 - 0.7 * smooth((t - LAUNCH) / 0.25)) * (1 - smooth(since / 0.5))
		local a, b = stage * V(0, 4, -1), stage * V(0, 8, -1)
		if weapon and weapon.Parent then
			a, b = weapon.CFrame * (weapon:GetAttribute("FioA") or V(0, 0, -1)), weapon.CFrame * (weapon:GetAttribute("FioB") or V(0, 0, -6))
		end
		local long, middle = (b - a).Magnitude, (a + b) / 2
		local along = CFrame.lookAt(middle, b + V(0, 0.001, 0.002))
		edge.Size, edge.CFrame = V(0.5, 0.5, long), along
		lick.Enabled, lamp.Brightness = heat > 0.2, 1.3 * heat
		rising.Enabled = t > GATHER and not struck
		for i, part in wrap do
			local w = ({ 2.5, 1.7, 1 })[i] * (0.8 + 0.5 * heat)
			show(part, along * C(0, 0, -0.5) * A(0, 0, t * (7 + 2 * i)), V(w, w, long * 1.3), ({ 0.55, 0.8, 0.9 })[i] * heat)
		end
		local swell = smooth((t - GATHER) / 1.6) * (1 - smooth((t - LAUNCH) / 0.15))
		face(glint, b, 2 + 7 * swell, t * 2, if t < GATHER then 0 else swell)
		-- os tres cortes e as meias-luas
		for i, c in CUTS do
			local s = t - c.em
			if once(i, s > 0) then
				local plane = newAnchor(root.CFrame * C(0, 0.1, -0.5) * A(0, 0, math.rad(c.cut.roll)) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis))
				plane.Parent = folder
				Corte.rasgo(plane, c.cut, "brasa")
			end
			local u = math.clamp((s - 0.06) / 0.13, 0, 1)
			if once(-i, s > 0.17) then
				Corte.acerto(target, "brasa", true, c.roll)
			end
			local spread = Energia.TALHO_CURTO / 2 + PI / 2
			local from, to = V(0, 3.2, -2), V(seen.X, seen.Y, seen.Z + 1)
			for k, part in moons[i] do
				local size = ({ 11.5, 10.5, 8 })[k] * (0.7 + 0.5 * u)
				show(part, stage * C(from:Lerp(to, u) + V(0, 0, size * 0.42)) * A(0, 0, c.roll) * A(0, spread, 0), V(size, size * 0.8, size), if s < 0.06 then 0 else ({ 0.6, 0.98, 0.7 })[k] * (1 - smooth((s - 0.19) / 0.14)))
			end
		end
		-- o fogo se junta na lamina
		for _, item in streams do
			local from = t - GATHER - item.late
			local u = from % 0.75 / 0.75
			local alive = if from > 0 and t - u * 0.75 < LAUNCH - 0.7 then 1 else 0
			local function spot(x: number): Vector3
				x = math.clamp(x, 0, 1)
				local angle, far = item.a + 2.6 * x, item.r * (1 - x) ^ 0.8
				return (stage * V(math.cos(angle) * far, item.y, math.sin(angle) * far)):Lerp(middle, x ^ 1.6)
			end
			item.s.a.WorldPosition, item.s.b.WorldPosition = spot(easeOut(u) * 0.3 + 0.7 * u * u), spot(easeOut(u) * 0.3 + 0.7 * u * u - 0.16)
			item.s.beam.Width0, item.s.beam.Width1 = item.width * (1 - 0.6 * u), 0
			util.fadeTo(item.s.beam, alive * smooth(u / 0.15), 0)
		end
		local blaze = smooth((t - GATHER - 0.2) / 0.7) * (1 - smooth((t - LAUNCH - 0.5) / 0.7))
		for _, f in ring do
			local wave = 1 + 0.16 * math.sin(t * 19 + f.phase)
			tongue(f.part, stage * V(math.cos(f.a) * f.r, 0, math.sin(f.a) * f.r), 2.6, f.tall * blaze * wave * (if t < LAUNCH then 1 else 1.3), 0.95 * blaze)
		end
		shape.OutlineTransparency = 1 - 0.9 * blaze
		-- a ave: nasce da lamina, abre as asas, espera e voa
		if t > FORM then
			local at = Fenix.lugar(t, seen)
			local ahead, back = Fenix.lugar(t + 0.03, seen), Fenix.lugar(t - 0.03, seen)
			local dir, bank = REAR, UP
			local size = 1.2 * (0.2 + 0.8 * easeOut((t - FORM) / 1)) - 0.25 * smooth((t - LAUNCH) / 0.6)
			local open, beat = smooth((t - OPEN) / 0.5), 0.45 * math.sin((t - OPEN) * 4)
			local late = 0.45 * math.sin((t - OPEN) * 4 - 0.9)
			local alpha = smooth((t - FORM) / 0.5)
			if struck then
				dir, bank = V(0, 1, -0.28).Unit, V(0, 0.28, 1).Unit
				size, open, beat, late = 0.95 + 0.5 * easeOut(since / 0.5), 1, 0.9 - 1.5 * smooth((since - 0.1) / 0.35), 0.9 - 1.5 * smooth((since - 0.2) / 0.4)
				alpha = 1 - smooth((since - 0.45) / 0.5)
			elseif t > LAUNCH then
				dir = REAR:Lerp((ahead - back).Unit, smooth((t - LAUNCH) / 0.3)).Unit
				local turn = Fenix.lugar(t + 0.1, seen) + Fenix.lugar(t - 0.1, seen) - 2 * at
				bank = (UP + turn * 0.9 * smooth((t - LAUNCH) / 0.3) * (1 - smooth((t - 6.95) / 0.15))).Unit
				local glide = smooth((t - 6.72) / 0.2)
				beat = math.sin((t - LAUNCH) * 11 + 1.9) * (1 - glide) + 0.35 * glide
				late = math.sin((t - LAUNCH) * 11 + 0.9) * (1 - glide) + 0.1 * glide
			end
			bird(stage * CFrame.lookAt(at, at + dir, bank), size, beat, late, open, alpha)
		else
			bird(stage * C(0, 3, 1), 0.1, 0, 0, 0, 0)
		end
		for _, f in wake do
			local s = t - f.em
			local up = easeOut(s / 0.12) * (1 - 0.5 * smooth((s - 0.5) / 0.9))
			tongue(f.part, stage * f.at, 2.2, f.tall * up * (1 + 0.15 * math.sin(t * 21 + f.phase)), if s > 0 then 1 - smooth((s - 0.7) / 0.8) else 0)
		end
		local dark = smooth((t - GATHER) / 0.4)
		if struck then -- amanhece
			local dawn = 1 - smooth((since - 0.5) / 1.1)
			tone.Brightness, tone.Saturation, tone.TintColor = 0.14 * (1 - smooth(since / 0.5)), 0.25 * dawn, WHITE:Lerp(Color3.fromRGB(255, 206, 158), dawn)
		else
			tone.Brightness, tone.Contrast, tone.TintColor = -0.02 * dark, 0.12 * dark, WHITE:Lerp(Color3.fromRGB(255, 226, 206), dark)
		end
	end)
	active[character] = function()
		if not struck then
			struck = now
			if night then
				Lighting.ClockTime = 6.35
			end
			Fenix.estouro(stage * V(0, 0, -FAR), look)
		end
	end
	return finish
end

-- O golpe: coluna de fogo, aneis, chao partido em brasa e fagulhas que demoram a cair.
function Fenix.estouro(at: Vector3, look: Vector3)
	local anchor = newAnchor(C(at))
	local column = { Energia.peca(anchor, "tubo", "tubo_brasa"), Energia.peca(anchor, "tubo", "tubo_brasa"), Energia.peca(anchor, "tubo", "tubo_selo") }
	local dark, splash, star = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_brasa"), Energia.peca(anchor, "plano", "estrela_selo")
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local crown, rocks = {}, {}
	for i = 1, 26 do
		local a = i / 26 * TAU
		crown[i] = { part = Energia.peca(anchor, "plano", "labareda"), dir = V(math.cos(a), 0, math.sin(a)), far = rnd(4, 11), tall = rnd(3.5, 8), late = rnd(0, 0.12), phase = rnd(0, TAU) }
	end
	for i = 1, 18 do
		local a, s = rnd(0, TAU), rnd(0.5, 1.5)
		rocks[i] = { part = Pedras.solta(anchor, V(s, s * 0.8, s * 0.9), nil, if i % 3 == 0 then ORANGE else Color3.fromRGB(52, 40, 42), i % 3 == 0), v = V(math.cos(a) * rnd(6, 20), rnd(20, 42), math.sin(a) * rnd(6, 20)) + look * 8, spin = random:NextUnitVector() * 8 }
	end
	local source = newAnchor(C(at + UP * 4))
	source.Size, source.Parent = V(6, 6, 6), anchor
	local light = util.newLight(source, Color3.fromRGB(255, 190, 110), 60)
	local rain, fire = embers(source, 0, 34), flames(source, 0, 5, 18, 0.9)
	fire.SpreadAngle = Vector2.new(180, 180)
	anchor.Parent = workspace
	rain:Emit(160)
	fire:Emit(60)
	Pedras.cratera(at, 9, 0.5)
	animate(2, function(t: number)
		local tall = 34 * easeOut(t / 0.3)
		for i, part in column do
			local w = ({ 11, 7.5, 4 })[i] * (0.5 + 0.5 * easeOut(t / 0.15)) * (1 - 0.55 * smooth((t - 0.3) / 0.6))
			show(part, C(at + UP * (tall / 2 - 1)) * A(PI / 2, 0, 0) * A(0, 0, t * (5 + 2 * i)), V(w, w, tall + 0.1), ({ 0.7, 0.9, 0.95 })[i] * (1 - smooth((t - 0.3) / 0.55)))
		end
		local middle = at + UP * 4
		face(dark, middle, 20 + 14 * easeOut(t / 0.5), 0.6, 0.8 * (1 - smooth(t / 0.55)))
		face(splash, middle, 15 + 15 * easeOut(t / 0.5), 1.4, 1 - smooth((t - 0.08) / 0.5))
		face(star, middle, 42 * easeOut(t / 0.1), 0.3 + t, 1 - smooth((t - 0.06) / 0.35))
		for i, ring in rings do
			local u = math.clamp((t - 0.08 * (i - 1)) / 0.9, 0, 1)
			local wide = 8 + (46 - 12 * i) * easeOut(u)
			show(ring, C(at + UP * (0.25 + 3 * (i - 1))) * A(PI / 2, 0, i + t), V(wide, wide, 0.05), if u <= 0 then 0 else 0.95 * (1 - smooth(u)))
		end
		for _, f in crown do
			local s = t - f.late
			local up = easeOut(s / 0.14) * (1 - 0.65 * smooth((s - 0.4) / 1))
			tongue(f.part, at + f.dir * (1.5 + f.far * easeOut(s / 0.4)), f.tall * 0.55, f.tall * up * (1 + 0.14 * math.sin(t * 20 + f.phase)), if s > 0 then 1 - smooth((s - 0.6) / 0.9) else 0)
		end
		for _, r in rocks do
			local go = r.v * t - UP * 30 * t * t
			r.part.CFrame = C(at + V(go.X, math.max(go.Y, 0.2), go.Z)) * A(r.spin.X * t, r.spin.Y * t, r.spin.Z * t)
			r.part.Transparency = smooth((t - 1.2) / 0.6)
		end
		light.Brightness = 6 * (1 - smooth(t / 1))
	end)
	task.delay(3.4, anchor.Destroy, anchor)
end
function Fenix.golpe(root: BasePart)
	local strike = active[root.Parent :: Model]
	if strike then
		strike()
	end
end

return Fenix
