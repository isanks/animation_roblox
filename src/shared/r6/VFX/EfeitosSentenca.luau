--!strict
-- VFX das habilidades da Sentenca, o espadao: Veredito (a lamina vira fogo e racha o chao em linha), Tribunal (sete espadoes caem em
-- volta), Carcere (laminas brotam do chao e prendem o alvo) e Pena Tripla (tres cortes que crescem). A final e o EfeitosFenix.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local Sentenca = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local GOLD, ORANGE, RED, CRIMSON = Color3.fromRGB(255, 208, 96), Color3.fromRGB(255, 120, 30), Color3.fromRGB(190, 24, 8), Color3.fromRGB(255, 52, 40)
local FIRE, SPARK, SMOKE = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local random = Random.new()

local function flames(parent: Instance, rate: number, size: number, speed: number, life: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color = FIRE, ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.35, ORANGE), ColorSequenceKeypoint.new(1, RED) })
	e.LightEmission, e.LightInfluence, e.Brightness = 1, 0, 2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(0.25, size, size * 0.3), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Rate = NumberRange.new(life * 0.5, life), NumberRange.new(speed * 0.4, speed), rate
	e.Rotation, e.RotSpeed, e.EmissionDirection = NumberRange.new(0, 360), NumberRange.new(-120, 120), Enum.NormalId.Top
	e.SpreadAngle, e.Enabled, e.Parent = Vector2.new(25, 25), false, parent
	return e
end
local function embers(parent: Instance, rate: number, speed: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Brightness = SPARK, ColorSequence.new(GOLD, ORANGE), 1, 0, 2.5
	e.Size, e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5, 0.25), NumberSequenceKeypoint.new(1, 0) }), NumberSequence.new(0, 0.5)
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.7, 1.8), NumberRange.new(speed * 0.3, speed), Vector2.new(180, 180)
	e.Drag, e.Acceleration, e.Rate, e.Enabled, e.Parent = 1.6, V(0, 3, 0), rate, false, parent
	return e
end
local function dust(parent: Instance, count: number, size: number, speed: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightInfluence = SMOKE, ColorSequence.new(Color3.fromRGB(96, 70, 66), Color3.fromRGB(40, 32, 36)), 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, size * 1.6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.7, 1.4), NumberRange.new(speed * 0.4, speed), 3, Vector2.new(80, 80)
	e.Rotation, e.RotSpeed, e.Rate, e.Parent = NumberRange.new(0, 360), NumberRange.new(-40, 40), 0, parent
	e:Emit(count)
end

-- o chao debaixo de um ponto, sem contar os personagens
local function floorFinder(fallback: number): (Vector3) -> number
	local params = RaycastParams.new()
	local list: { Instance } = CollectionService:GetTagged("Alvo")
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	params.FilterType, params.FilterDescendantsInstances, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, list, true
	return function(at)
		local hit = workspace:Raycast(V(at.X, fallback + 4, at.Z), V(0, -12, 0), params)
		return if hit then hit.Position.Y else fallback
	end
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

-- O proprio espadao em outro tamanho; bare = sem a guarda, para as laminas que brotam do chao. put(foot, alpha): foot fica na ponta da lamina e o Y dele aponta para o cabo.
type Blade = { put: (CFrame, number) -> (), tall: number }
local function greatsword(parent: Instance, scale: number, bare: boolean?): Blade
	local source = ReplicatedStorage:WaitForChild("ArmasModelos"):FindFirstChild("Sentenca") :: BasePart?
	local tall = (if source then -(source:GetAttribute("FioB") :: Vector3).Z else 6.7) * scale
	local list = {}
	for _, piece in if source then source:GetChildren() else {} do
		if source and piece:IsA("MeshPart") and not (bare and piece.Size.Y > 2) then
			local p = piece:Clone()
			p:ClearAllChildren()
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = true, false, false, false, false, true
			p.Size, p.Transparency, p.Parent = piece.Size * scale, 1, parent
			local off = source.CFrame:ToObjectSpace(piece.CFrame)
			table.insert(list, { p = p, off = off.Rotation + off.Position * scale })
		end
	end
	local stand = C(0, tall, 0) * A(-PI / 2, 0, 0)
	return {
		tall = tall,
		put = function(foot, alpha)
			local at = foot * stand
			for _, item in list do
				item.p.CFrame, item.p.Transparency = at * item.off, 1 - alpha
			end
		end,
	}
end
local function rim(model: Instance, parent: Instance): Highlight
	local h = Instance.new("Highlight")
	h.FillColor, h.FillTransparency, h.OutlineColor, h.OutlineTransparency = ORANGE, 1, ORANGE, 1
	h.DepthMode, h.Adornee, h.Parent = Enum.HighlightDepthMode.Occluded, model, parent
	return h
end

-- A lamina de fogo que cresce do fio e vai aonde a espada for. draw(comprimento, largura, brilho, segundo)
local function fireBlade(character: Model, parent: Instance): (number, number, number, number) -> ()
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local leaves, cores, wraps = {}, {}, {}
	for i = 1, 3 do
		leaves[i] = Energia.peca(parent, "plano", "labareda")
	end
	for i = 1, 2 do
		cores[i], wraps[i] = Energia.peca(parent, "plano", "risco_selo"), Energia.peca(parent, "tubo", "tubo_brasa")
	end
	local edge = newAnchor(C())
	edge.Parent = parent
	local lick, rain, lamp = flames(edge, 110, 1.6, 5, 0.45), embers(edge, 70, 6), util.newLight(edge, ORANGE, 26)
	return function(long, wide, alpha, t)
		if not weapon or not weapon.Parent then
			return
		end
		local a = weapon.CFrame * ((weapon:GetAttribute("FioA") or V(0, 0, -2.6)) :: Vector3)
		local b = weapon.CFrame * ((weapon:GetAttribute("FioB") or V(0, 0, -6.7)) :: Vector3)
		local frame = CFrame.lookAt(a, b + V(0, 0.001, 0.002))
		for i, part in leaves do
			local beat = 1 + 0.1 * math.sin(t * 31 + i * 2)
			show(part, frame * A(0, 0, i / 3 * PI + 0.25 * math.sin(t * 9 + i)) * C(0, 0, -long * 0.44) * A(-PI / 2, 0, 0), V(wide * beat, long * 1.1, 0.05), 0.92 * alpha)
		end
		for i, part in cores do
			show(part, frame * A(0, 0, i * PI / 2) * C(0, 0, -long * 0.46) * A(0, PI / 2, 0), V(long, wide * 0.4, 0.05), 0.95 * alpha)
		end
		for i, part in wraps do
			local w = wide * (0.5 + 0.28 * i)
			show(part, frame * C(0, 0, -long * 0.42) * A(0, 0, t * (if i == 1 then 11 else -8)), V(w, w, long * 0.95), (0.75 - 0.2 * i) * alpha)
		end
		edge.Size, edge.CFrame = V(0.5, 0.5, long), frame * C(0, 0, -long / 2)
		lick.Enabled, rain.Enabled, lamp.Brightness = alpha > 0.35, alpha > 0.35, 1.6 * alpha
	end
end

-- estouro de fogo no chao, do tamanho `k` (1 = uns 7 studs de raio)
local function blast(at: Vector3, look: Vector3, k: number)
	local anchor = newAnchor(C(at))
	local column = { Energia.peca(anchor, "tubo", "tubo_brasa"), Energia.peca(anchor, "tubo", "tubo_selo") }
	local dark, splash, star = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_brasa"), Energia.peca(anchor, "plano", "estrela_selo")
	local ring = Energia.peca(anchor, "plano", "anel_fumaca")
	local crown, rocks = {}, {}
	for i = 1, 16 do
		local a = i / 16 * TAU + rnd(-0.1, 0.1)
		crown[i] = { part = Energia.peca(anchor, "plano", "labareda"), dir = V(math.cos(a), 0, math.sin(a)), far = rnd(2.5, 6.5) * k, tall = rnd(2.4, 5.4) * k, late = rnd(0, 0.1), phase = rnd(0, TAU) }
	end
	for i = 1, 12 do
		local a, s = rnd(0, TAU), rnd(0.4, 1.1) * k
		rocks[i] = { part = Pedras.solta(anchor, V(s, s * 0.8, s * 0.9), nil, if i % 3 == 0 then ORANGE else nil, i % 3 == 0), v = V(math.cos(a) * rnd(5, 15), rnd(16, 32), math.sin(a) * rnd(5, 15)) + look * 6, spin = random:NextUnitVector() * 8 }
	end
	local source = newAnchor(C(at + UP * 2))
	source.Size, source.Parent = V(3, 2, 3) * k, anchor
	local light = util.newLight(source, Color3.fromRGB(255, 176, 96), 40)
	local rain, fire = embers(source, 0, 26), flames(source, 0, 3.6 * k, 14, 0.8)
	fire.SpreadAngle = Vector2.new(180, 180)
	anchor.Parent = workspace
	rain:Emit(math.floor(80 * k))
	fire:Emit(math.floor(34 * k))
	dust(source, math.floor(12 * k), 4 * k, 22)
	Pedras.cratera(at, 5.5 * k, 0.5)
	animate(1.7, function(t: number)
		local tall = 15 * k * easeOut(t / 0.22)
		for i, part in column do
			local w = ({ 6, 3 })[i] * k * (0.5 + 0.5 * easeOut(t / 0.12)) * (1 - 0.6 * smooth((t - 0.2) / 0.45))
			show(part, C(at + UP * (tall / 2 - 0.6)) * A(PI / 2, 0, 0) * A(0, 0, t * (6 + 3 * i)), V(w, w, tall + 0.1), ({ 0.75, 0.9 })[i] * (1 - smooth((t - 0.18) / 0.42)))
		end
		local middle = at + UP * 2.4 * k
		face(dark, middle, (12 + 8 * easeOut(t / 0.4)) * k, 0.6, 0.75 * (1 - smooth(t / 0.45)))
		face(splash, middle, (9 + 9 * easeOut(t / 0.4)) * k, 1.4, 1 - smooth((t - 0.06) / 0.4))
		face(star, middle, 24 * k * easeOut(t / 0.08), 0.3 + t, 1 - smooth((t - 0.05) / 0.28))
		local wide = (5 + 20 * easeOut(t / 0.8)) * k
		show(ring, C(at + UP * 0.3) * A(PI / 2, 0, t), V(wide, wide, 0.05), 0.9 * (1 - smooth(t / 0.8)))
		for _, f in crown do
			local s = t - f.late
			local up = easeOut(s / 0.13) * (1 - 0.65 * smooth((s - 0.35) / 0.9))
			tongue(f.part, at + f.dir * (k + f.far * easeOut(s / 0.35)), f.tall * 0.6, f.tall * up * (1 + 0.14 * math.sin(t * 21 + f.phase)), if s > 0 then 1 - smooth((s - 0.5) / 0.8) else 0)
		end
		for _, r in rocks do
			local go = r.v * t - UP * 32 * t * t
			r.part.CFrame = C(at + V(go.X, math.max(go.Y, 0.2), go.Z)) * A(r.spin.X * t, r.spin.Y * t, r.spin.Z * t)
			r.part.Transparency = smooth((t - 1) / 0.5)
		end
		light.Brightness = 4.5 * (1 - smooth(t / 0.9))
	end)
	task.delay(2.8, anchor.Destroy, anchor)
end

-- meia-lua de fogo que viaja: put(cframe olhando para onde ela vai, tamanho, inclinacao, brilho)
local function moon(parent: Instance): (CFrame, number, number, number) -> ()
	local parts = { Energia.peca(parent, "talhoCurtoE", "rasgo0_breu"), Energia.peca(parent, "talhoCurtoE", "rasgo0_brasa"), Energia.peca(parent, "talhoCurtoE", "rasgo0_selo") }
	local spread = Energia.TALHO_CURTO / 2 + PI / 2
	return function(at, size, roll, alpha)
		for k, part in parts do
			local s = size * ({ 1, 0.92, 0.7 })[k]
			show(part, at * C(0, 0, s * 0.42) * A(0, 0, roll) * A(0, spread, 0), V(s, s * 0.8, s), ({ 0.6, 0.98, 0.7 })[k] * alpha)
		end
	end
end

-- Veredito -------------------------------------------------------------------

local REACH = 34

function Sentenca.vereditoCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local anchor = newAnchor(root.CFrame)
	local draw = fireBlade(character, anchor)
	local streams = {}
	for i = 1, 22 do
		streams[i] = { s = util.newStreak(anchor, GOLD, if i % 2 == 0 then ORANGE else RED), a = rnd(0, TAU), r = rnd(4, 9), y = rnd(-2.5, 5), late = rnd(0, 0.3), width = rnd(0.06, 0.2) }
	end
	anchor.Parent = workspace
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local now, stopped = 0, nil :: number?
	animate(duration + 0.3, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		local grow = smooth((t - 0.1) / (duration * 0.62))
		draw(4.6 + 11.5 * grow, 1.5 + 2.7 * grow, smooth(t / 0.12) * (1 - smooth((t - duration - 0.06) / 0.2)) * fade, t)
		local goal = if weapon and weapon.Parent then weapon.CFrame * V(0, 0, -5) else root.Position
		for _, item in streams do
			local u = (t - item.late) / 0.3
			local from = root.Position + V(math.cos(item.a) * item.r, item.y, math.sin(item.a) * item.r)
			item.s.a.WorldPosition, item.s.b.WorldPosition = from:Lerp(goal, math.clamp(u, 0, 1) ^ 1.5), from:Lerp(goal, math.clamp(u - 0.25, 0, 1) ^ 1.5)
			item.s.beam.Width0, item.s.beam.Width1 = item.width, 0
			util.fadeTo(item.s.beam, if u > 0 and u < 1.1 then 0.9 * fade else 0, 0)
		end
	end)
	task.delay(duration + 1, anchor.Destroy, anchor)
	return function()
		stopped = now
	end
end

function Sentenca.veredito(root: BasePart)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local right, low = look:Cross(UP), util.groundY(root)
	local floorAt = floorFinder(low)
	local start = V(root.Position.X, low, root.Position.Z) + look * 2.5
	local function spot(far: number, side: number): Vector3
		local at = start + look * far + right * side
		return V(at.X, floorAt(at), at.Z)
	end
	local anchor = newAnchor(C(start))
	local wave = moon(anchor)
	local PACE = 130 -- studs por segundo
	-- a fenda: o chao se parte em ziguezague, com a brasa aparecendo embaixo
	local points = { spot(0, 0) }
	for i = 1, 9 do
		points[i + 1] = spot(REACH * i / 9, if i == 9 then 0 else rnd(-0.9, 0.9))
	end
	local cracks = {}
	for i = 1, 9 do
		cracks[i] = { Energia.raio(anchor, "ruina"), Energia.raio(anchor, "brasa"), Energia.raio(anchor, "selo") }
	end
	local slabs, fires, rocks = {}, {}, {}
	for i = 1, 11 do
		for side = -1, 1, 2 do
			local far = REACH * (i - 0.5 + rnd(-0.25, 0.25)) / 11
			local size = V(rnd(2.4, 3.6), rnd(0.5, 0.9), rnd(1.5, 2.3))
			local at = spot(far, side * (1.1 + size.Z / 2))
			table.insert(slabs, { part = Pedras.solta(anchor, size, "laje"), at = CFrame.lookAt(at, at + right * side) * A(0, rnd(-0.25, 0.25), 0), tilt = rnd(0.35, 0.75), up = rnd(0.25, 0.7), late = far / PACE, out = 0.75 + far / PACE * 2 + rnd(0, 0.2), tall = size.Y })
		end
	end
	for i = 1, 30 do
		local far = REACH * i / 30
		fires[i] = { part = Energia.peca(anchor, "plano", "labareda"), at = spot(far, rnd(-1.1, 1.1)), late = far / PACE + rnd(0, 0.03), tall = rnd(4, 7.5) * (1 + 0.5 * i / 30), wide = rnd(2, 3.2), phase = rnd(0, TAU) }
	end
	for i = 1, 16 do
		local far, s = rnd(2, REACH), rnd(0.35, 1)
		rocks[i] = { part = Pedras.solta(anchor, V(s, s * 0.8, s * 0.9), nil, if i % 3 == 0 then ORANGE else nil, i % 3 == 0), at = spot(far, 0), v = right * rnd(-12, 12) + UP * rnd(16, 30) + look * rnd(0, 10), spin = random:NextUnitVector() * 9, late = far / PACE }
	end
	local flare, splash = Energia.peca(anchor, "plano", "estrela_selo"), Energia.peca(anchor, "plano", "estouro_brasa")
	local head = newAnchor(C(start))
	head.Size, head.Parent = V(2, 1, 2), anchor
	local light, rain = util.newLight(head, ORANGE, 34), embers(head, 260, 20)
	rain.Enabled = true
	anchor.Parent = workspace
	dust(anchor, 12, 4, 18)
	animate(2.3, function(t)
		local far = math.min(REACH, PACE * t)
		local run = math.clamp(PACE * t / REACH, 0, 1.25)
		local at = spot(far, 0)
		head.Position = at + UP * 1.5
		rain.Enabled, light.Brightness = t < 0.34, 4 * (1 - smooth((t - 0.15) / 0.9))
		wave(CFrame.lookAt(at + UP * 4.2, at + UP * 4.2 + look), 11 + 4 * run, -PI / 2, smooth(run / 0.1) * (1 - smooth((run - 0.95) / 0.3)))
		face(flare, start + UP * 2, 20 * easeOut(t / 0.07), 0.4 + t, 1 - smooth((t - 0.04) / 0.25))
		face(splash, start + UP * 1.6, 8 + 8 * easeOut(t / 0.3), 2, 1 - smooth((t - 0.05) / 0.32))
		for i, set in cracks do
			local from, to = points[i], points[i + 1]
			local s = t - (i - 1) / 9 * REACH / PACE
			local cool = smooth((s - 0.5) / 1.1)
			for k, part in set do
				local value = if s < 0 then 0 else ({ 0.95, 0.98, 0.85 })[k] * (1 - (if k == 1 then smooth((s - 1.3) / 0.6) else cool))
				Energia.esticar(part, from + UP * (0.06 + 0.03 * k), to + UP * (0.06 + 0.03 * k), ({ 5, 3.4, 1.6 })[k], value, UP)
			end
		end
		for _, s in slabs do
			local u = t - s.late
			local rise = easeOut(u / 0.16)
			local sink = smooth((t - s.out) / 0.55)
			s.part.CFrame = s.at * C(0, s.up * rise - s.tall * (0.5 + 1.1 * (1 - rise)) - (s.tall + s.up) * 1.3 * sink, 0) * A(-s.tilt * rise * (1 - 0.5 * sink), 0, 0)
			s.part.Transparency = if u < 0 then 1 else smooth((t - s.out - 0.3) / 0.3)
		end
		for _, f in fires do
			local s = t - f.late
			local up = easeOut(s / 0.1) * (1 - 0.72 * smooth((s - 0.22) / 0.7))
			tongue(f.part, f.at, f.wide, f.tall * up * (1 + 0.14 * math.sin(t * 22 + f.phase)), if s > 0 then 1 - smooth((s - 0.55) / 0.75) else 0)
		end
		for _, r in rocks do
			local s = math.max(0, t - r.late)
			local go = r.v * s - UP * 32 * s * s
			r.part.CFrame = C(r.at + V(go.X, math.max(go.Y, 0.2), go.Z)) * A(r.spin.X * s, r.spin.Y * s, r.spin.Z * s)
			r.part.Transparency = if t < r.late then 1 else smooth((s - 1) / 0.5)
		end
	end)
	task.delay(3.2, anchor.Destroy, anchor)
end

-- Tribunal -------------------------------------------------------------------

local COURT, RADIUS, GIANT = 7, 10, 1.7
local trials: { [Model]: () -> () } = {}

-- Os espadoes ja caem durante a carga, para cravar no instante do golpe.
function Sentenca.tribunalCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local low = util.groundY(root)
	local floorAt = floorFinder(low)
	local center = V(root.Position.X, low, root.Position.Z)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local face0 = math.atan2(look.Z, look.X)
	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor, hall = newAnchor(C(center)), Instance.new("Model")
	anchor.Parent, hall.Parent = folder, folder
	local outline = rim(hall, folder)
	local swords = {}
	for i = 1, COURT do
		local a = face0 + (i - 0.5) / COURT * TAU -- nenhum bem a frente: o alvo continua visivel
		local dir = V(math.cos(a), 0, math.sin(a))
		local foot = center + dir * RADIUS
		foot = V(foot.X, floorAt(foot), foot.Z)
		swords[i] = {
			blade = greatsword(hall, GIANT), foot = foot, late = 0.05 * (i * 3 % COURT) / COURT,
			at = CFrame.lookAt(foot - UP * 2.2, foot - UP * 2.2 + dir) * A(rnd(-0.14, 0), 0, rnd(-0.1, 0.1)) * A(0, PI / 2, 0), -- a face da lamina para dentro
			tail = { Energia.peca(anchor, "tubo", "tubo_brasa"), Energia.peca(anchor, "tubo", "tubo_selo") },
			splash = Energia.peca(anchor, "plano", "estouro_brasa"), fires = {}, phase = rnd(0, TAU),
		}
		for k = 1, 4 do
			swords[i].fires[k] = { part = Energia.peca(anchor, "plano", "labareda"), off = V(rnd(-1.3, 1.3), 0, rnd(-1.3, 1.3)), tall = rnd(2, 4.2), phase = rnd(0, TAU) }
		end
	end
	-- o desenho no chao: um circulo e a estrela de sete pontas que liga as laminas
	local star, circle = {}, {}
	for i = 1, COURT do
		local from, to = swords[i].foot, swords[(i + 2) % COURT + 1].foot
		star[i] = { from = from, to = to, parts = { Energia.raio(anchor, "ruina"), Energia.raio(anchor, "brasa"), Energia.raio(anchor, "selo") } }
	end
	for i = 1, 21 do
		local function rimAt(k: number): Vector3
			local a = k / 21 * TAU
			local at = center + V(math.cos(a), 0, math.sin(a)) * (RADIUS + 1.6)
			return V(at.X, floorAt(at), at.Z)
		end
		circle[i] = { from = rimAt(i), to = rimAt(i + 1), part = Energia.raio(anchor, if i % 3 == 0 then "selo" else "brasa") }
	end
	local swirl = { Energia.peca(anchor, "arco", "fita_brasa"), Energia.peca(anchor, "arco", "fita_brasa") }
	local wall = {}
	for i = 1, 34 do
		local a = i / 34 * TAU + rnd(-0.06, 0.06)
		local at = center + V(math.cos(a), 0, math.sin(a)) * (RADIUS + rnd(0.6, 2.8))
		wall[i] = { part = Energia.peca(anchor, "plano", "labareda"), at = V(at.X, floorAt(at), at.Z), tall = rnd(3.5, 7.5), wide = rnd(2.2, 3.6), late = rnd(0, 0.1), phase = rnd(0, TAU) }
	end
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local flare, burst = Energia.peca(anchor, "plano", "estrela_selo"), Energia.peca(anchor, "plano", "estouro_brasa")
	local field = newAnchor(C(center + UP * 0.5))
	field.Size, field.Parent = V(RADIUS * 2, 1, RADIUS * 2), anchor
	local rising, light = embers(field, 90, 9), util.newLight(field, ORANGE, 44)
	rising.EmissionDirection, rising.SpreadAngle = Enum.NormalId.Top, Vector2.new(30, 30)
	folder.Parent = workspace

	local STAY = 1.15
	local now, finished = 0, false
	local struck: number? = nil
	local function finish()
		if not finished then
			finished = true
			trials[character] = nil
			folder:Destroy()
		end
	end
	animate(duration + STAY + 2.2, function(t)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if (struck and since > STAY + 1) or (not struck and t > duration + 1) then
			finish()
			return
		end
		local drawn = smooth(t / duration)
		local gone = if struck then smooth((since - STAY) / 0.55) else 0
		local pulse = if struck then math.exp(-3.5 * since) + 0.55 * math.exp(-30 * (since - 0.45) ^ 2) else 0 -- o segundo clarao, mais fraco
		rising.Enabled = struck ~= nil and since < STAY + 0.2
		light.Brightness = (0.6 * drawn + 4 * pulse) * (1 - gone)
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame else C(center + UP * 99)
		for i, s in swords do
			-- o que fica entre a camera e quem luta some, para nao tampar a cena
			local away = (s.foot - eye.Position) * FLAT
			local before = ((center - eye.Position) * FLAT).Magnitude - RADIUS * 0.35
			local clear = math.max(smooth((away.Magnitude - 9) / 5), smooth((away.Magnitude - before) / 4))
			local from, land = duration * 0.28 + s.late, duration - 0.05 + s.late * 0.7
			local fall = math.clamp((t - from) / (land - from), 0, 1)
			local high = 52 * (1 - fall ^ 2.1)
			local since2 = t - land
			local sway = if since2 > 0 then 0.07 * math.exp(-7 * since2) * math.sin(since2 * 42) else 0
			s.blade.put(s.at * A(0, 0, sway) + UP * (high - 1.5 * gone), smooth((t - from) / 0.08) * (1 - gone) * clear)
			local length = s.blade.tall * 1.9
			for k, part in s.tail do -- o rastro da queda, acima do cabo
				local w = ({ 4.4, 2.2 })[k]
				show(part, C(s.foot + UP * (high + length * 0.5)) * A(-PI / 2, 0, 0) * A(0, 0, t * 9 + i), V(w, w, length), (if fall > 0 then ({ 0.7, 0.9 })[k] else 0) * (1 - smooth(since2 / 0.22)) * clear)
			end
			face(s.splash, s.foot + UP * 1.4, 5 + 6 * easeOut(since2 / 0.3), s.phase, if since2 > 0 then 1 - smooth((since2 - 0.05) / 0.35) else 0)
			for _, f in s.fires do
				local up = easeOut(since2 / 0.12) * (0.55 + 0.45 * math.exp(-4 * since2) + 0.3 * gone)
				tongue(f.part, s.foot + f.off, f.tall * 0.6, f.tall * up * (1 + 0.15 * math.sin(t * 20 + f.phase)), if since2 > 0 then 1 - smooth((since - STAY - 0.1) / 0.45) else 0)
			end
		end
		outline.OutlineTransparency, outline.FillTransparency = 1 - 0.85 * (1 - gone) * smooth((t - duration * 0.3) / 0.2), 1 - 0.55 * math.min(1, pulse) * (1 - gone)
		for i, line in star do
			local reach = smooth((t - duration * 0.3) / (duration * 0.6))
			local to = line.from:Lerp(line.to, math.max(reach, 0.01))
			for k, part in line.parts do
				local value = ({ 0.85, 0.7, 0.45 })[k] * reach + (if k > 1 then 0.5 * pulse else 0)
				Energia.esticar(part, line.from + UP * (0.06 + 0.03 * k), to + UP * (0.06 + 0.03 * k), ({ 3.2, 2.2, 1.1 })[k] * (1 + 0.5 * pulse), value * (1 - gone), UP)
			end
		end
		for i, line in circle do
			Energia.esticar(line.part, line.from + UP * 0.12, line.to + UP * 0.12, 1.9 * (1 + 0.5 * pulse), (if drawn > i / 21 then 0.9 else 0) * (1 - gone), UP)
		end
		for i, part in swirl do
			local size = (RADIUS * 2 + 3) * (if i == 1 then 1 else 0.62) * (1.25 - 0.25 * drawn)
			show(part, C(center + UP * 0.3) * A(0, t * (if i == 1 then 3.4 else -4.6) + i, 0), V(size, 2.4, size), 0.7 * drawn * (1 - smooth(since / 0.5)))
		end
		for _, f in wall do
			local s = since - f.late
			local up = easeOut(s / 0.12) * (1 - 0.6 * smooth((s - 0.25) / 0.7)) + 0.35 * math.exp(-30 * (s - 0.5) ^ 2)
			tongue(f.part, f.at, f.wide, f.tall * up * (1 + 0.14 * math.sin(t * 21 + f.phase)), if struck and s > 0 then 1 - smooth((s - 0.75) / 0.6) else 0)
		end
		for i, ring in rings do
			local u = math.clamp((since - 0.1 * (i - 1)) / 0.9, 0, 1)
			local wide = 6 + (44 - 10 * i) * easeOut(u)
			show(ring, C(center + UP * (0.3 + 1.6 * (i - 1))) * A(PI / 2, 0, i + t), V(wide, wide, 0.05), if not struck or u <= 0 then 0 else 0.9 * (1 - smooth(u)))
		end
		face(flare, center + UP * 2.4, 30 * easeOut(since / 0.08), 0.5 + t, if struck then 1 - smooth((since - 0.05) / 0.3) else 0)
		face(burst, center + UP * 2, 12 + 12 * easeOut(since / 0.4), 1, if struck then 0.9 * (1 - smooth((since - 0.05) / 0.4)) else 0)
	end)
	trials[character] = function()
		if struck or finished then
			return
		end
		struck = now
		rising.Enabled = true
		rising:Emit(90)
		dust(field, 26, 5, 26)
		for _, s in swords do
			Pedras.cratera(s.foot, 2.6, 0.9)
		end
	end
	return function()
		if not struck then
			finish()
		end
	end
end
function Sentenca.tribunal(root: BasePart)
	local strike = trials[root.Parent :: Model]
	if strike then
		strike()
	end
end

-- Carcere --------------------------------------------------------------------

function Sentenca.carcereCarga(character: Model, duration: number): () -> ()
	local anchor = newAnchor(C())
	local draw = fireBlade(character, anchor)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration + 0.4, function(t) -- a chama corre para a ponta e se solta com o golpe
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		draw(4.4 + 2 * smooth(t / duration), 1.9, smooth(t / 0.14) * (1 - smooth((t - duration) / 0.28)) * fade, t)
	end)
	task.delay(duration + 1.2, anchor.Destroy, anchor)
	return function()
		stopped = now
	end
end

-- a lamina com a ponta para cima: tip = ponta, way = da ponta para o cabo
local function upright(tip: Vector3, way: Vector3, side: Vector3): CFrame
	return CFrame.fromMatrix(tip, side, way)
end

function Sentenca.semente(root: BasePart)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local right, low = look:Cross(UP), util.groundY(root)
	local floorAt = floorFinder(low)
	local start = V(root.Position.X, low, root.Position.Z) + look * 2.4
	local reach, PACE = 32, 80 -- a velocidade do raio em Combate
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
	local folder = Instance.new("Model")
	folder.Name = "Efeito"
	local anchor = newAnchor(C(start))
	anchor.Parent = folder
	local fins, fires = {}, {}
	for i = 1, math.clamp(math.floor((reach - 2) / 3.4), 1, 8) do -- barbatanas de lamina que sobem e afundam
		local far = i * 3.4
		local at = start + look * far + right * (if i % 2 == 0 then 0.7 else -0.7)
		fins[i] = { blade = greatsword(folder, 0.5 + 0.03 * i, true), at = V(at.X, floorAt(at), at.Z), late = far / PACE, lean = (UP * -1 - look * 0.45 + right * rnd(-0.25, 0.25)).Unit }
	end
	for i = 1, math.ceil(reach / 1.1) do
		local at = start + look * i * 1.1 + right * math.sin(i * 2.1) * 0.8
		fires[i] = { part = Energia.peca(anchor, "plano", "labareda"), at = V(at.X, floorAt(at), at.Z), late = i * 1.1 / PACE, tall = rnd(1.4, 3.2), phase = rnd(0, TAU) }
	end
	local flare = Energia.peca(anchor, "plano", "estrela_brasa")
	local tip = newAnchor(C(start))
	tip.Parent = anchor
	local light, spray = util.newLight(tip, ORANGE, 20), embers(tip, 130, 12)
	spray.Enabled = true
	folder.Parent = workspace
	animate(1.3, function(t)
		local far = math.min(reach, PACE * t)
		local live = 1 - smooth((t - reach / PACE - 0.03) / 0.2)
		tip.Position = start + look * far + UP
		spray.Enabled, light.Brightness = far < reach, 2.4 * live
		face(flare, tip.Position, 4, t * 7, live)
		for _, f in fins do
			local s = t - f.late
			local up = easeOut(s / 0.09) * (1 - smooth((s - 0.28) / 0.3))
			f.blade.put(upright(f.at - f.lean * (f.blade.tall * 0.72 * up - 0.2), f.lean, look:Cross(f.lean).Unit), if s > 0 then 1 - smooth((s - 0.45) / 0.15) else 0)
		end
		for _, f in fires do
			local s = t - f.late
			local up = easeOut(s / 0.1) * (1 - 0.6 * smooth((s - 0.2) / 0.4))
			tongue(f.part, f.at, 2, f.tall * up * (1 + 0.12 * math.sin(t * 25 + f.phase)), if s > 0 then 1 - smooth((s - 0.25) / 0.4) else 0)
		end
	end)
	task.delay(1.9, folder.Destroy, folder)
end

-- a jaula em volta do alvo, enquanto o atributo Travado durar
function Sentenca.carcere(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local k = model:GetScale()
	local at = V(body.Position.X, util.groundY(body), body.Position.Z)
	local folder, cage = Instance.new("Folder"), Instance.new("Model")
	folder.Name = "Efeito"
	local anchor = newAnchor(C(at + UP * 0.4))
	anchor.Parent, cage.Parent = folder, folder
	local outline = rim(cage, folder)
	local blades, links = {}, {}
	local turn = rnd(0, TAU)
	for i = 1, 8 do -- metade inclinada para cada lado: vistas de qualquer ponto, formam uma grade de X em volta do corpo
		local lean = if i % 2 == 0 then 1 else -1
		local a = turn + math.ceil(i / 2) / 4 * TAU
		local function out(angle: number): Vector3
			return V(math.cos(angle), 0, math.sin(angle))
		end
		local far = (3.1 + 0.25 * lean) * k -- as de um lado passam por fora das outras
		local foot, tip = at + out(a - 0.6 * lean) * far, at + out(a + 0.6 * lean) * far + UP * (6.6 + 0.35 * lean) * k
		local way, dir = (foot - tip).Unit, out(a)
		blades[i] = { blade = greatsword(cage, 1.6 * k, true), tip = tip, way = way, side = way:Cross(dir).Unit:Cross(way).Unit, out = dir, foot = foot, late = 0.02 * i, fire = Energia.peca(anchor, "plano", "labareda"), phase = rnd(0, TAU) }
	end
	for i = 1, 18 do -- a corrente em brasa que aperta a cintura
		links[i] = Energia.elo(anchor, if i % 2 == 0 then ORANGE else CRIMSON)
	end
	local swirl = { Energia.peca(anchor, "arco", "fita_brasa"), Energia.peca(anchor, "arco", "fita_brasa") }
	local splash, star = Energia.peca(anchor, "plano", "estouro_brasa"), Energia.peca(anchor, "plano", "estrela_selo")
	local heat, light = embers(anchor, 34, 6), util.newLight(anchor, ORANGE, 15 * k)
	folder.Parent = workspace
	heat.Enabled = true
	heat:Emit(40)
	dust(anchor, 10, 2.6 * k, 14)
	Pedras.cratera(at, 3.6 * k, 2.8)
	Sons.tocar("carcereFecha", at)
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Carcere" or t > 11) then
			freeAt = t
			heat.Enabled = false
			heat:Emit(60)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.5 then
			finished = true
			folder:Destroy()
			return
		end
		local live = 1 - smooth((since - 0.08) / 0.34)
		local strain = 0.02 * math.sin(t * 27) * (if t > 0.3 then 1 else 0) -- o alvo forca a jaula
		for i, b in blades do
			local up = easeOut((t - b.late) / 0.13)
			local tip = b.tip + b.way * b.blade.tall * (1 - up) + b.out * (strain * (if i % 2 == 0 then 1 else -1) + 2.2 * k * easeOut(since / 0.4))
			b.blade.put(upright(tip, b.way, b.side), (if t > b.late then 1 else 0) * live)
			tongue(b.fire, b.foot, 1.6 * k, (1.7 + 0.4 * math.sin(t * 17 + b.phase) + 1.6 * math.exp(-5 * t)) * k, 0.95 * up * live)
		end
		local tight = (2.9 - 1.15 * easeOut((t - 0.12) / 0.22)) * k
		for i, link in links do
			if link then
				local a = i / #links * TAU + t * 0.5
				local spot = at + V(math.cos(a) * tight, (2.7 + 0.5 * math.sin(a * 2 + t)) * k, math.sin(a) * tight)
				link.Size = V(0.3, 0.5, TAU * tight / #links / k * 1.35) * k
				link.CFrame = CFrame.lookAt(spot, spot + V(-math.sin(a), 0, math.cos(a))) * A(0, 0, if i % 2 == 0 then PI / 2 else 0)
				link.Transparency = 1 - smooth((t - 0.1) / 0.12) * live
			end
		end
		for i, part in swirl do
			local size = (if i == 1 then 9 else 5.6) * k
			show(part, C(at + UP * 0.25) * A(0, t * (if i == 1 then 2.6 else -3.4) + i * 2, 0), V(size, 1.6 * k, size), 0.8 * smooth(t / 0.15) * live)
		end
		face(splash, at + UP * 2.4 * k, (6 + 6 * easeOut(t / 0.3)) * k, turn, 1 - smooth((t - 0.05) / 0.3))
		face(star, at + UP * 2.4 * k, 13 * k * easeOut(t / 0.07), turn + t, 1 - smooth((t - 0.05) / 0.22))
		outline.OutlineTransparency = 1 - 0.9 * live
		light.Brightness = (1.2 + 0.4 * math.sin(t * 9) + 2 * math.exp(-5 * t)) * live
	end)
end

-- Pena Tripla ----------------------------------------------------------------

-- segundos depois de soltar; iguais a Combate (rajada), Habilidades (marcas) e a animacao
local CUTS = {
	{ em = 0.02, cut = { roll = -5, from = -40, to = 222, escala = 1.7 }, roll = -0.12, far = 9, size = 11 },
	{ em = 0.44, cut = { roll = 6, from = 222, to = -40, escala = 1.95 }, roll = 0.2, far = 11, size = 14 },
	{ em = 1, cut = { roll = 86, from = 175, to = -8, escala = 2.1 }, roll = -PI / 2, far = 13, size = 16 },
}
local SLAM = 1.06

function Sentenca.penaCarga(character: Model, duration: number): () -> ()
	local anchor = newAnchor(C())
	local draw = fireBlade(character, anchor)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	local total = duration + SLAM + 0.35
	animate(total, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		local s = t - duration
		-- a chama cresce um pouco a cada corte
		local long = 4.6 + 1.6 * smooth(t / duration) + 2.6 * smooth((s - 0.2) / 0.2) + 5 * smooth((s - 0.6) / 0.3)
		draw(long, 1.3 + long * 0.13, smooth(t / 0.15) * (1 - smooth((s - SLAM - 0.05) / 0.2)) * fade, t)
	end)
	task.delay(total + 0.8, anchor.Destroy, anchor)
	return function()
		stopped = now
	end
end

function Sentenca.pena(root: BasePart)
	local anchor = newAnchor(root.CFrame)
	local list = {}
	for i, c in CUTS do
		list[i] = { put = moon(anchor), from = nil :: CFrame? }
	end
	anchor.Parent = workspace
	local low = util.groundY(root)
	local slammed = false
	animate(SLAM + 0.6, function(t)
		if not root.Parent then
			return
		end
		for i, c in CUTS do
			local s = t - c.em
			local item = list[i]
			if s > 0 and not item.from then
				item.from = root.CFrame
				local plane = newAnchor(root.CFrame)
				plane.Parent = anchor
				local lay = C(0, 0.1, -0.5) * A(0, 0, math.rad(c.cut.roll)) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis)
				plane.CFrame = root.CFrame * lay
				Corte.rasgo(plane, c.cut, "brasa")
				animate(0.5, function() -- o corte acompanha o passo
					plane.CFrame = root.CFrame * lay
				end)
			end
			local from = item.from
			if from then
				local u = math.clamp((s - 0.04) / 0.26, 0, 1)
				item.put(from * C(0, if i == 3 then 2.4 else 0.2, -2.5 - c.far * easeOut(u)), c.size * (0.75 + 0.35 * u), c.roll, smooth((s - 0.03) / 0.05) * (1 - smooth((u - 0.55) / 0.45)))
			end
		end
		if t >= SLAM and not slammed then
			slammed = true
			local look = (root.CFrame.LookVector * FLAT).Unit
			local at = root.Position + look * 7
			blast(V(at.X, floorFinder(low)(at), at.Z), look, 1.15)
		end
	end)
	task.delay(SLAM + 1.4, anchor.Destroy, anchor)
end

return Sentenca
