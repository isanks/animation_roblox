--!strict
-- VFX da Atropos, a tesoura. Fio e fioCorta: a linha que cada golpe aperta em volta do alvo e o corte que a arrebenta (poder "fio", no
-- modulo Poderes do servidor). Ultimo Fio, a final: a agulha prende, o alvo sobe como marionete, cinco passagens costuram uma estrela em
-- volta dele, uma tesoura gigante se abre no ceu e corta a linha que o segura.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local newArc, setArc = base.newArc, base.setArc
local rnd, show, face = util.rnd, util.show, util.face
local emitter, veil, wave = cena.emitter, cena.veil, cena.wave

local V, rgb, TAU, PI = Vector3.new, Color3.fromRGB, math.pi * 2, math.pi
local FLAT, UP, WHITE = V(1, 0, 1), Vector3.yAxis, Color3.new(1, 1, 1)
local PINK, PALE, WINE, INK = rgb(255, 44, 138), rgb(255, 206, 230), rgb(120, 22, 74), rgb(24, 6, 18)
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local DOWN = CFrame.Angles(0, 0, -PI / 2) -- o eixo X do ponto olha para baixo: e para la que a linha frouxa cai
local PIN = V(0, 0.65, -2.15) -- a dobradica da tesoura, igual ao modelo

local Tesoura: { [string]: any } = {}

local function dust(parent: Instance, count: number, size: number, speed: number, up: number?)
	local e = emitter(parent, SPARK, { PALE, PINK }, function(e)
		e.Size, e.LightEmission, e.Brightness = NumberSequence.new(size, 0), 1, 2.2
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.35, 0.9), NumberRange.new(speed * 0.4, speed), 3
		e.Acceleration = V(0, up or 0, 0)
	end)
	e:Emit(count)
	Debris:AddItem(e, 1.2)
end
local function smoke(parent: Instance, count: number, size: number, speed: number)
	local e = emitter(parent, SMOKE, { WINE, INK }, function(e)
		e.Size, e.Transparency = NumberSequence.new(size * 0.5, size), veil(0.5)
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.6, 1.1), NumberRange.new(speed * 0.4, speed), 2.5
	end)
	e:Emit(count)
	Debris:AddItem(e, 1.4)
end

-- Linha acesa entre dois pontos do mundo: um fio claro dentro de um brilho rosa. sag = quanto a barriga dela cai.
type Thread = { a: Attachment, b: Attachment, core: Beam, glow: Beam }
local function thread(anchor: Part): Thread
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = anchor, anchor
	local beams = {}
	for i, color in { PALE, PINK } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a, b, true, 16
		beam.Color, beam.LightEmission, beam.LightInfluence = ColorSequence.new(color), 1, 0
		beam.Brightness, beam.Transparency, beam.Parent = if i == 1 then 2.4 else 1.6, NumberSequence.new(1), anchor
		beams[i] = beam
	end
	return { a = a, b = b, core = beams[1], glow = beams[2] }
end
local function pull(t: Thread, from: Vector3, to: Vector3, width: number, alpha: number, sag: number?)
	local low = sag or 0
	t.a.WorldCFrame, t.b.WorldCFrame = CFrame.new(from) * DOWN, CFrame.new(to) * DOWN
	for _, beam in { t.core, t.glow } do
		beam.CurveSize0, beam.CurveSize1 = low, -low
	end
	t.core.Width0, t.core.Width1, t.glow.Width0, t.glow.Width1 = width, width, width * 6, width * 6
	t.core.Transparency, t.glow.Transparency = NumberSequence.new(1 - math.clamp(alpha, 0, 1)), NumberSequence.new(1 - math.clamp(alpha * 0.4, 0, 1))
end
-- ponto de costura: um risco curto e aceso no chao
local function stitch(parent: Instance, cframe: CFrame, length: number): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, PINK, 1
	p.Size, p.CFrame, p.Parent = V(0.16, 0.06, length), cframe, parent
	return p
end
local function tube(part: MeshPart?, from: Vector3, to: Vector3, width: number, alpha: number, spin: number?)
	local length = (to - from).Magnitude
	if length > 0.05 then
		show(part, CFrame.lookAt((from + to) / 2, to, if math.abs((to - from).Unit.Y) > 0.98 then Vector3.xAxis else UP) * CFrame.Angles(0, 0, spin or 0), V(width, width, length), alpha)
	else
		show(part, CFrame.new(from), Vector3.one, 0)
	end
end
local function nearer(at: Vector3, far: number): Vector3 -- um pouco para a frente, visto da camera
	local camera = workspace.CurrentCamera
	return if camera then at - (at - camera.CFrame.Position).Unit * far else at
end

---------------------------------------------------------------- o fio que amarra

local ties: { [Model]: BasePart } = setmetatable({}, { __mode = "k" }) :: any
local function girth(model: Model): number
	local size = model:GetExtentsSize()
	return math.clamp(math.min(size.X, size.Z) * 0.62, 1.75, 5)
end
-- uma volta de linha: devolve a funcao que a desenha
local function loop(folder: Instance, tilt: CFrame): (at: Vector3, radius: number, turn: number, alpha: number) -> ()
	local anchor = newAnchor(CFrame.identity)
	local core, glow = newArc(anchor, 6, true), newArc(anchor, 6, true)
	for _, beam in core.beams do
		beam.Color, beam.LightEmission, beam.Brightness = ColorSequence.new(PALE), 1, 2.4
	end
	for _, beam in glow.beams do
		beam.Color, beam.LightEmission, beam.Brightness = ColorSequence.new(PINK), 1, 1.8
	end
	anchor.Parent = folder
	return function(at, radius, turn, alpha)
		anchor.CFrame = CFrame.new(at) * tilt * CFrame.Angles(PI / 2, 0, turn)
		setArc(core, radius, 0, TAU, function()
			return 0.11
		end, function()
			return alpha
		end)
		setArc(glow, radius, 0, TAU, function()
			return 0.55
		end, function()
			return 0.45 * alpha
		end)
	end
end
local LOOPS = { { 0.35, 0.34, 0.1 }, { -0.5, -0.3, 0.3 }, { 1, 0.16, -0.42 } } -- altura e inclinacao de cada volta

-- Um acerto: mais uma volta de linha se fecha em volta do alvo (ate tres).
function Tesoura.fio(_character: Model, _root: BasePart, model: Model?, count: number)
	local body = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not body then
		return
	end
	if ties[model] then
		ties[model]:Destroy()
	end
	local anchor = newAnchor(CFrame.new(body.Position))
	ties[model] = anchor
	local wide, loops = girth(model), {}
	for i = 1, count do
		loops[i] = loop(anchor, CFrame.Angles(LOOPS[i][2], i * 1.3, LOOPS[i][3]))
	end
	local knot, star = Energia.peca(anchor, "plano", "estrela_fio"), Energia.peca(anchor, "plano", "estrela_fio")
	anchor.Parent = workspace
	dust(anchor, 5 + 3 * count, 0.24, 9)
	local gone: number? = nil
	animate(6, function(t: number)
		if ties[model] ~= anchor then
			return
		end
		if not gone and (not body.Parent or model:GetAttribute("Derrotado") or t > 5.3) then
			gone = t
		end
		local alpha = if gone then 1 - smooth((t - gone) / 0.5) else 1
		local at = if body.Parent then body.Position else anchor.Position
		anchor.Position = at
		for i, draw in loops do
			local closing = if i == count then 1 - easeOut(t / 0.2) else 0
			local squeeze = 0.12 * math.exp(-7 * t) * math.cos(t * 30) + 0.03 * math.sin(t * 5 + i)
			draw(at + UP * LOOPS[i][1] * wide / 1.75, wide * (1 + 2.6 * closing - squeeze), 0.5 * t * (if i % 2 == 0 then -1 else 1) + 5 * closing, alpha * (1 - 0.6 * closing))
		end
		face(star, nearer(at, wide + 0.4), (2.6 + count) * easeOut(t / 0.1), 0.6 + 2 * t, (1 - smooth(t / 0.3)) * alpha)
		face(knot, nearer(at + UP * 0.3, wide + 0.3), 0.9 + 0.2 * math.sin(t * 6), 0.3 * math.sin(t * 2), 0.9 * alpha * smooth(t / 0.2))
	end)
	Debris:AddItem(anchor, 6.1)
end

-- O ultimo golpe: a tesoura fecha, as voltas arrebentam e as pontas soltas caem.
function Tesoura.fioCorta(_character: Model, _root: BasePart, model: Model?, count: number)
	local body = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not body then
		return
	end
	if ties[model] then
		ties[model]:Destroy()
		ties[model] = nil
	end
	local wide = girth(model)
	local anchor = newAnchor(CFrame.new(body.Position))
	local loops, loose = {}, {}
	for i = 1, count do
		loops[i] = loop(anchor, CFrame.Angles(LOOPS[i][2], i * 1.3, LOOPS[i][3]))
	end
	for i = 1, 4 + 3 * count do
		local a = rnd(0, TAU)
		local out = V(math.cos(a), 0, math.sin(a))
		loose[i] = { line = thread(anchor), from = out * wide + UP * rnd(-1, 1.4), v = out * rnd(7, 15) + UP * rnd(5, 14), side = V(rnd(-1, 1), rnd(-0.6, 0.6), rnd(-1, 1)).Unit * rnd(0.9, 1.9), sag = rnd(0.5, 1.4) }
	end
	local star, burst = Energia.peca(anchor, "plano", "estrela_fio"), Energia.peca(anchor, "plano", "estouro_fio")
	local blades = { Energia.peca(anchor, "tubo", "tubo_fio"), Energia.peca(anchor, "tubo", "tubo_fio") }
	local light = util.newLight(anchor, PINK, 20)
	anchor.Parent = workspace
	local reach = 5.5 + 1.6 * count
	local hit = false
	animate(1, function(t: number)
		local at = if body.Parent then body.Position else anchor.Position
		local since = t - 0.12
		if since < 0 then
			anchor.Position = at
		elseif not hit then
			hit = true
			dust(anchor, 12 + 8 * count, 0.34, 20 + 5 * count)
			smoke(anchor, 3 + 2 * count, 3, 9)
			wave(V(at.X, util.groundY(body), at.Z), reach * 0.7, 0.7, WINE, 0.45)
			Sons.tocar("fioCorta", at)
		end
		local middle = anchor.Position
		local camera = workspace.CurrentCamera
		local close = 1 - math.clamp(t / 0.12, 0, 1) ^ 2
		for i, blade in blades do -- as duas laminas se juntam em cima do alvo
			local roll = -0.5 + (if i == 1 then 1 else -1) * 0.75 * close
			local dir = if camera then camera.CFrame.RightVector * math.cos(roll) + camera.CFrame.UpVector * math.sin(roll) else Vector3.xAxis
			local long = reach * (1 + 0.5 * easeOut(since / 0.25))
			tube(blade, nearer(middle, wide) - dir * long, nearer(middle, wide) + dir * long, 1.1 * (1 - smooth(since / 0.3)) + 0.1, if since < 0 then 0.9 * smooth(t / 0.05) else 1 - smooth(since / 0.34))
		end
		for i, draw in loops do
			draw(middle + UP * LOOPS[i][1], wide * (if since < 0 then 1 - 0.2 * t / 0.12 else 0.8 + 2.2 * easeOut(since / 0.35)), t * 3, if since < 0 then 1 else 1 - smooth(since / 0.3))
		end
		for _, l in loose do
			local s = math.max(0, since)
			local from = middle + l.from + l.v * s * (1 - 0.3 * s) - UP * 17 * s * s
			pull(l.line, from, from + l.side * 1.3, 0.035, if since < 0 then 0 else 1 - smooth((since - 0.3) / 0.5), l.sag * (1 + s))
		end
		face(star, nearer(middle, wide + 0.5), reach * 1.3 * easeOut(since / 0.08), 0.4 + since, if since < 0 then 0 else 1 - smooth(since / 0.28))
		face(burst, middle, reach * (0.6 + 0.8 * easeOut(since / 0.2)), 1.2, if since < 0 then 0 else 0.9 * (1 - smooth(since / 0.35)))
		light.Brightness = if since < 0 then 0.7 else 1.8 * (1 - smooth(since / 0.45))
	end)
	Debris:AddItem(anchor, 1.3)
end

---------------------------------------------------------------- Ultimo Fio

-- Abertura: a agulha voa com a linha atras e deixa uma costura no chao. Alcance e velocidade iguais a Combate.
function Tesoura.lancar(root: BasePart): () -> ()
	local look = (root.CFrame.LookVector * FLAT).Unit
	local floor = util.groundY(root)
	local arm = root.Parent and root.Parent:FindFirstChild("Left Arm") :: BasePart?
	local start = root.Position + look * 1.5 + UP * 0.3
	local anchor = newAnchor(CFrame.new(start))
	local line = thread(anchor)
	local needle, trail, star = Energia.peca(anchor, "tubo", "tubo_fio"), Energia.peca(anchor, "tubo", "tubo_sombra"), Energia.peca(anchor, "plano", "estrela_fio")
	local seams = {}
	for i = 1, 15 do
		local far = 2.4 * i
		local at = V(start.X, floor + 0.05, start.Z) + look * far
		seams[i] = { part = stitch(anchor, CFrame.lookAt(at, at + look) * CFrame.Angles(0, if i % 2 == 0 then 0.5 else -0.5, 0), 1.5), far = far, seen = nil :: number? }
	end
	local tip = Instance.new("Attachment")
	tip.Parent = anchor
	local shine = emitter(tip, SPARK, { PALE, PINK }, function(e)
		e.Size, e.LightEmission, e.Brightness, e.Rate = NumberSequence.new(0.3, 0), 1, 2, 90
		e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(0.3, 0.6), NumberRange.new(2, 8), V(0, -6, 0)
	end)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(1.3, function(t: number)
		now = t
		local far = math.min(36, 80 * math.min(t, stopped or 9))
		if far >= 36 and not stopped then
			stopped = t
		end
		local fade = if stopped then 1 - smooth((t - stopped) / 0.3) else 1
		local at = start + look * far + UP * 0.4 * math.sin(far * 0.9)
		tip.WorldPosition, shine.Enabled = at, not stopped
		local hand = if arm and arm.Parent then arm.CFrame * V(0, -1.1, 0) else start
		pull(line, hand, at, 0.1, fade, if stopped then 2 * (t - stopped) else 0.9)
		tube(needle, at - look * 2.6, at + look * 1.6, 0.5, fade, t * 20)
		tube(trail, at - look * 6, at + look * 0.5, 1.5, 0.6 * fade, -t * 12)
		face(star, at + look * 1.6, 3 + 0.5 * math.sin(t * 60), t * 6, 0.9 * fade)
		for _, s in seams do
			if not s.seen and far >= s.far then
				s.seen = t
			end
			s.part.Transparency = if s.seen then smooth((t - s.seen - 0.3) / 0.4) else 1
		end
	end)
	Debris:AddItem(anchor, 1.6)
	return function()
		stopped = stopped or now
	end
end

-- segundos e pontas da cena, iguais aos da animacao UltimoFio; os planos ficam em Cena
local GO, LAND, HIGH = { 1.06, 1.4, 1.7, 1.96, 2.2 }, { 1.2, 1.53, 1.82, 2.07, 2.36 }, { 0, 4, 1.4, 4.6, 2, 0 }
local FAR, LIFT, CUT, BREAK = 12, 3.4, 4.38, 5
local function corner(k: number): Vector3
	local a = math.rad(144 * k)
	return V(12 * math.sin(a), HIGH[k + 1] + 3, -FAR + 12 * math.cos(a))
end
-- onde a linha prende: de cada mao, pe e da cabeca do alvo sobe um fio ate o no
local STRINGS = { { "Left Arm", V(0, -0.9, 0), V(-1.5, -0.6, 0) }, { "Right Arm", V(0, -0.9, 0), V(1.5, -0.6, 0) }, { "Left Leg", V(0, -0.6, 0), V(-0.5, -2.4, 0) }, { "Right Leg", V(0, -0.6, 0), V(0.5, -2.4, 0) }, { "Head", V(0, 0.5, 0), V(0, 1.8, 0) } }

-- A tesoura do destino: as pecas da arma de quem ataca, copiadas em tamanho de gigante. Devolve como desenha-la.
local function giant(character: Model, parent: Instance): (frame: CFrame, open: number, scale: number, alpha: number) -> ()
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local half = weapon and weapon:FindFirstChild("Metade") :: BasePart?
	local list = {}
	local model = Instance.new("Model")
	if weapon and half then
		for _, piece in weapon:GetChildren() do
			if piece:IsA("BasePart") and piece ~= half and piece.Transparency < 0.95 and not piece:GetAttribute("Pendulo") then
				local weld = piece:FindFirstChildOfClass("WeldConstraint")
				local dark = weld ~= nil and weld.Part0 == half
				local pin = if dark then half.CFrame else weapon.CFrame * CFrame.new(PIN)
				local copy = piece:Clone()
				copy:ClearAllChildren()
				copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
				copy.Transparency, copy.Parent = 1, model
				table.insert(list, { part = copy, rel = pin:ToObjectSpace(piece.CFrame), size = piece.Size, dark = dark, clear = piece.Transparency })
			end
		end
	end
	local edge = Instance.new("Highlight")
	edge.FillColor, edge.OutlineColor, edge.FillTransparency, edge.OutlineTransparency = PINK, PALE, 1, 1
	edge.DepthMode, edge.Parent, model.Parent = Enum.HighlightDepthMode.Occluded, model, parent
	return function(frame, open, scale, alpha)
		for _, item in list do
			local swing = frame * CFrame.Angles((if item.dark then -0.5 else 0.5) * open, 0, 0)
			item.part.Size = item.size * scale
			item.part.CFrame = swing * (CFrame.new(item.rel.Position * scale) * item.rel.Rotation)
			item.part.Transparency = 1 - (1 - item.clear) * alpha
		end
		edge.FillTransparency, edge.OutlineTransparency = 1 - 0.12 * alpha, 1 - 0.9 * alpha
	end
end

local active: { [Model]: () -> () } = {}
function Tesoura.destino(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local torso = character:FindFirstChild("Torso") :: BasePart
	local arm = character:FindFirstChild("Left Arm") :: BasePart?
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local floor = util.groundY(root)
	local ground = V(root.Position.X, floor, root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local spot = stage * V(0, 0, -FAR)
	local hang = spot + UP * (3 + LIFT)
	local model = victim and victim.Parent :: Model?
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	-- com teto baixo, a tesoura desce e encolhe
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { character, (model or character) :: Instance }
	local roof = workspace:Raycast(spot + UP * 4, UP * 40, params)
	local free = if roof then roof.Distance + 4 else 44
	local big = 3.8 * math.clamp((free - 9) / 14, 0.5, 1)
	local height = math.min(14.6, free - 1.9 * big)
	local sky, knotAt = spot + UP * (free - 0.5), spot + UP * math.min(11.6, height - 1.8)

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(CFrame.new(ground))
	anchor.Parent = folder
	local shade = Energia.peca(anchor, "plano", "brilho_sombra")
	local leash, last = thread(anchor), thread(anchor)
	local strings, chords, glints, rush, slashes = {}, {}, {}, {}, {}
	for i, s in STRINGS do
		strings[i] = { line = thread(anchor), limb = model and model:FindFirstChild(s[1] :: string) :: BasePart?, at = s[2] :: Vector3, rest = s[3] :: Vector3 }
	end
	for k = 1, 5 do
		chords[k] = { line = thread(anchor), from = stage * corner(k - 1), to = stage * corner(k) }
		glints[k] = Energia.peca(anchor, "plano", "estrela_fio")
		rush[k] = { Energia.peca(anchor, "tubo", "tubo_fio"), Energia.peca(anchor, "tubo", "tubo_sombra") }
		slashes[k] = { Energia.peca(anchor, "tubo", "tubo_fio"), Energia.peca(anchor, "tubo", "tubo_fio") }
	end
	local ring = {} -- a costura em volta do palco
	for i = 1, 30 do
		local a = i / 30 * TAU
		ring[i] = stitch(anchor, CFrame.new(spot + V(math.cos(a), 0, math.sin(a)) * 14 + UP * 0.05) * CFrame.Angles(0, -a + (if i % 2 == 0 then 0.35 else -0.35), 0), 1.9)
	end
	local flash, star, halo, snip = Energia.peca(anchor, "plano", "estouro_fio"), Energia.peca(anchor, "plano", "estrela_fio"), Energia.peca(anchor, "plano", "estouro_fio"), Energia.peca(anchor, "plano", "estrela_fio")
	local shears = giant(character, folder)
	local ribbons = {}
	for i = 1, 14 do
		local a = i / 14 * TAU + rnd(-0.2, 0.2)
		ribbons[i] = { part = Energia.peca(anchor, "arco", if i % 4 == 0 then "fita_sombra" else "fita_fio"), v = V(math.cos(a) * rnd(7, 18), rnd(4, 22), math.sin(a) * rnd(7, 18)), spin = V(rnd(-5, 5), rnd(-7, 7), rnd(-5, 5)), size = rnd(1.6, 4) }
	end
	local core = newAnchor(CFrame.new(hang))
	core.Parent = anchor
	local light, above = util.newLight(core, PINK, 30), newAnchor(CFrame.new(spot + UP * height + stage.LookVector * -6))
	above.Parent = anchor
	local lamp = util.newLight(above, rgb(255, 190, 220), 46)
	local stain = Instance.new("Highlight")
	stain.FillColor, stain.OutlineColor, stain.FillTransparency, stain.OutlineTransparency, stain.DepthMode, stain.Parent = PINK, WHITE, 1, 1, Enum.HighlightDepthMode.Occluded, folder
	if model then
		stain.Adornee = model
	end
	local tone = Instance.new("ColorCorrectionEffect")
	local exposure = Lighting.ExposureCompensation
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace

	local now, finished = 0, false
	local struck: number? = nil
	local did: { [string]: boolean } = {}
	local function once(name: string, when: boolean): boolean
		if when and not did[name] then
			did[name] = true
			return true
		end
		return false
	end
	local function finish()
		if not finished then
			finished = true
			if mine then
				Lighting.ExposureCompensation = exposure
			end
			tone:Destroy()
			folder:Destroy()
			active[character] = nil
		end
	end
	local tipX, side = stage.RightVector, CFrame.fromMatrix(Vector3.zero, V(0, 0, -1), UP, Vector3.xAxis) -- a ponta olha para a esquerda de quem ve de frente
	animate(9, function(t: number)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if since > 2 or (not struck and t > BREAK + 2) then
			finish()
			return
		end
		local seen = if victim and victim.Parent and not struck then victim.Position else hang
		local open = smooth((t - 0.05) / 0.6) * (1 - smooth((since - 0.5) / 0.9))
		show(shade, CFrame.new(spot + UP * 0.08) * CFrame.Angles(-PI / 2, 0, 0), V(20 + 80 * smooth(t / 0.9), 20 + 80 * smooth(t / 0.9), 0.05), 0.95 * open)
		local cutting = t - CUT
		local held = if cutting < 0 then 1 else 0
		local slack = math.max(0, cutting)

		-- 1. a linha da mao sobe por cima do alvo e o puxa: marionete
		local hand = if arm and arm.Parent then arm.CFrame * V(0, -1.1, 0) else torso.Position
		pull(leash, hand, seen:Lerp(knotAt, smooth((t - 0.35) / 0.3)), 0.1, 1 - smooth((t - 0.95) / 0.2), 0.3 + math.max(0, 0.3 - t) * 6)
		local knot = knotAt - UP * math.min(26 * slack * slack, 3.4)
		local up = smooth((t - 0.3) / 0.25)
		local shiver = 0.05 * math.sin(t * 47) * smooth((t - 3) / 1) * held
		for i, s in strings do
			local at = if s.limb and s.limb.Parent and not struck then s.limb.CFrame * s.at else seen + stage:VectorToWorldSpace(s.rest)
			pull(s.line, at, at:Lerp(knot, up) + tipX * shiver * i, 0.08, smooth((t - 0.05 * i) / 0.15) * (1 - smooth((since - 0.05) / 0.25)), 1.9 * smooth(slack / 0.3))
		end
		-- a ultima linha: do no ate o ceu; cortada, uma ponta some para cima e a outra cai
		local middle = spot + UP * height
		local ready = smooth((t - 2.7) / 0.8)
		pull(last, if cutting < 0 then knot + tipX * shiver * 2 else middle + UP * (1 + 60 * slack * slack), sky, 0.1 + 0.16 * ready, up * (1 - smooth(slack / 0.35)), 1.5 * smooth(slack / 0.2))

		-- 2. a estrela costurada: cada passagem deixa uma linha esticada
		local jolt = 0
		for k, c in chords do
			local go, land = GO[k], LAND[k]
			local tip = if t < land then torso.Position else c.to
			local gone = smooth((since - 0.03 * k) / 0.1)
			local hum = 0.12 * math.exp(-5 * math.max(0, t - land)) * math.sin(t * 70)
			pull(c.line, c.from, tip + UP * hum, 0.09 + 0.09 * math.exp(-8 * math.max(0, t - land)) + 0.12 * math.exp(-10 * slack) * (1 - held), if t > go then 1 - gone else 0)
			face(glints[k], c.to, (1.7 + 0.35 * math.sin(t * 7 + k)) * easeOut((t - land) / 0.12) + 4 * math.exp(-9 * math.max(0, t - land)), t * 0.8 + k, if t > land then 1 - gone else 0)
			local trail = 1 - smooth((t - land) / 0.26)
			for i, part in rush[k] do
				tube(part, c.from, tip, (1.3 + 1.1 * i) * (0.4 + 0.6 * trail), if t > go then (1 - 0.35 * (i - 1)) * trail else 0, t * 20)
			end
			local cross = t - (go + land) / 2
			if once("passa" .. k, cross > 0) then
				core.Position = seen
				dust(core, 14, 0.32, 24)
				smoke(core, 3, 3, 8)
			end
			if cross > 0 then
				jolt = math.max(jolt, 1 - smooth(cross / 0.2))
			end
		end
		face(star, nearer(seen, 2), 9 * (0.4 + 0.6 * jolt), t * 5, if t < 2.7 then jolt else 0)
		for i, part in ring do
			local born = smooth((t - 0.25 - 0.02 * i) / 0.1)
			part.Transparency = 1 - born * (1 - smooth((since - 0.3) / 0.6)) * (0.75 + 0.25 * math.sin(t * 5 - i * 0.6))
		end

		-- 3. a tesoura no ceu: aparece, escancara em volta da ultima linha e fecha
		local born = smooth((t - 2.72) / 0.5)
		local gape = math.rad(12 + 50 * smooth((t - 2.95) / 0.75) + 6 * smooth((t - 3.9) / 0.4))
		local close = math.clamp((t - CUT + 0.07) / 0.07, 0, 1) ^ 2
		local kick = if cutting > 0 then 0.09 * math.exp(-9 * cutting) * math.cos(cutting * 40) else 0
		local leave = smooth((since - 0.1) / 0.5)
		local pivot = middle + tipX * (1.55 * big + 9 * (1 - easeOut((t - 2.72) / 0.7))) + UP * (0.25 * math.sin(t * 1.6) * (1 - close) + 5 * leave)
		shears(CFrame.new(pivot) * stage.Rotation * side, gape * (1 - close) + kick, big * (0.85 + 0.15 * born), born * (1 - leave))
		face(halo, pivot - stage.LookVector * -5, big * 6.5, 0.1 * t, 0.42 * born * (1 - smooth(slack / 0.25)))
		local spark = if cutting > 0 then math.exp(-5.5 * cutting) else 0
		face(snip, nearer(middle, 3), 20 * (0.5 + 0.5 * spark), 0.4 - 0.3 * cutting, if cutting > 0 then smooth(spark * 2) else 0)
		if once("corta", cutting > 0) then
			above.Position = middle
			dust(above, 46, 0.45, 40, -10)
		end

		-- 4. o silencio acaba: os cinco cortes acontecem de uma vez
		for k, pair in slashes do
			local c = chords[k]
			local u = since - 0.035 * (k - 1)
			local dir = ((c.to - c.from) * V(1, 0.5, 1)).Unit
			for i, part in pair do
				local long = (11 + 9 * easeOut(u / 0.3)) * (if i == 1 then 1 else 0.7)
				tube(part, hang - dir * long, hang + dir * long, (if i == 1 then 1.5 else 3.2) * (1 - smooth(u / 0.42)) + 0.05, if struck and u > 0 then (1 - smooth((u - 0.1) / 0.4)) * (if i == 1 then 1 else 0.6) else 0, t * 14)
			end
		end
		face(flash, hang, 24 * easeOut(since / 0.22), 0.6, if struck then 1 - smooth((since - 0.05) / 0.5) else 0)
		for _, r in ribbons do
			local at = hang + r.v * since * (1 - 0.22 * since) - UP * 11 * since * since
			show(r.part, CFrame.new(at.X, math.max(at.Y, floor + 0.4), at.Z) * CFrame.Angles(r.spin.X * since, r.spin.Y * since, r.spin.Z * since), V(r.size, r.size * 0.45, r.size), if struck then 1 - smooth((since - 0.6) / 0.9) else 0)
		end

		local hush = smooth(cutting / 0.05) * (if struck then 1 - smooth(since / 0.1) else 1)
		stain.FillTransparency = 1 - math.max(0.7 * jolt, if struck then 0.8 * math.exp(-6 * since) else 0)
		stain.OutlineTransparency = 1 - math.max(0.7 * jolt, 0.85 * hush)
		core.Position = if struck then hang else seen
		light.Brightness = math.max(0.8 * open, 2.2 * jolt, if struck then 6 * math.exp(-4 * since) else 0)
		lamp.Brightness = math.max(1.1 * born * (1 - leave), 4 * spark)
		local dark = smooth(t / 0.5) * (1 - smooth((since - 0.3) / 0.9))
		if mine then
			Lighting.ExposureCompensation = exposure - 1.1 * dark
		end
		local white = (if cutting > 0 then 0.22 * math.exp(-11 * cutting) else 0) + (if struck then 0.36 * math.exp(-5 * since) else 0)
		tone.Brightness, tone.Contrast, tone.Saturation = white, 0.14 * dark + 0.24 * hush, 0.06 * dark - 0.95 * hush
		tone.TintColor = WHITE:Lerp(rgb(255, 232, 242), dark * (1 - hush))
	end)
	active[character] = function()
		if not struck then
			struck = now
			core.Position = hang
			dust(core, 64, 0.5, 52, -8)
			smoke(core, 14, 7, 22)
			Ataques.pancada(spot + UP * 0.1, 13, "fio")
			wave(spot, 22, 1.2, WINE, 1)
		end
	end
	return finish
end
function Tesoura.cortar(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

-- pecas usadas tambem por EfeitosCostura, as outras quatro habilidades
Tesoura.util = { thread = thread, pull = pull, stitch = stitch, tube = tube, giant = giant, loop = loop, dust = dust, smoke = smoke, girth = girth, wave = wave }

return Tesoura
