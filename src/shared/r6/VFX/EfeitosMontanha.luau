--!strict
-- VFX do machado: Arranque (bloco arrancado do chao), Mordaca (lajes), Moinho (rastro que esquenta) e Juizo da
-- Montanha, a final, com o sol de EfeitosSol. Pedra, poeira e brasa nas rachaduras.
-- Destino: ReplicatedStorage.VFX

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Falcao = require(script.Parent:WaitForChild("EfeitosFalcao") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local Sol = require(script.Parent:WaitForChild("EfeitosSol") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo

local Montanha = {}

local FLAT, UP, TAU = Vector3.new(1, 0, 1), Vector3.yAxis, math.pi * 2
local WHITE, EMBER = Color3.new(1, 1, 1), Color3.fromRGB(255, 132, 44)
-- a brasa das rachaduras acompanha a cor da arma; cada habilidade chama hue() antes de criar as pecas e guarda o nome da paleta
local function hue(character: Instance?): string
	local palette = Ataques.tom(character, "selo")
	EMBER = if palette == "selo" then Color3.fromRGB(255, 132, 44) else Ataques.CORES[palette]
	return palette
end
local STONES = { Color3.fromRGB(176, 164, 156), Color3.fromRGB(150, 140, 138), Color3.fromRGB(196, 184, 172) }
local random = Random.new()

local function stone(): Color3
	return STONES[random:NextInteger(1, #STONES)]
end
local function block(parent: Instance, size: Vector3, color: Color3, hot: boolean?, kind: string?): BasePart
	local p = Pedras.solta(parent, size, kind, color, hot)
	p.Transparency = 1
	return p
end
local function tumble(): CFrame
	return CFrame.Angles(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU))
end
local function ahead(root: BasePart): CFrame
	return CFrame.lookAt(root.Position, root.Position + root.CFrame.LookVector * FLAT)
end

type Place = (CFrame, number) -> () -- lugar e opacidade
-- pedra irregular com brasa nas quinas
local function newBoulder(parent: Instance, size: number): Place
	return Pedras.grupo(parent, "bloco", size, stone(), EMBER)
end

-- Lascas que voam de `at`, quicam uma vez e assentam antes de sumir.
local function shatter(at: Vector3, floor: number, count: number, size: number, push: Vector3, warm: boolean?)
	local anchor = newAnchor(CFrame.new(at))
	local list = {}
	for i = 1, count do
		local s = size * rnd(0.25, 1)
		local hot = warm and i % 5 == 0
		list[i] = { part = block(anchor, Vector3.new(s, s * rnd(0.5, 0.9), s * rnd(0.6, 1)), if hot then EMBER else stone(), hot), from = at + random:NextUnitVector() * size, v = push * rnd(0.3, 1) + random:NextUnitVector() * 9 + UP * rnd(7, 20), turn = tumble(), spin = random:NextUnitVector() * rnd(4, 11), half = s * 0.3 }
	end
	local puffs = {}
	for i = 1, 3 do
		puffs[i] = Energia.peca(anchor, "plano", "anel_fumaca")
	end
	anchor.Parent = workspace
	animate(1.7, function(t)
		for _, r in list do
			local low = floor + r.half
			local y = r.from.Y + r.v.Y * t - 34 * t * t
			local land = (r.v.Y + math.sqrt(math.max(0, r.v.Y ^ 2 + 136 * math.max(0.1, r.from.Y - low)))) / 68
			local since = t - land
			local slide = math.min(t, land) + (if since > 0 then 0.3 * easeOut(since / 0.5) else 0)
			if since > 0 then
				y = low + math.max(0, 6 * since - 34 * since * since)
			end
			r.part.CFrame = CFrame.new(r.from.X + r.v.X * slide, y, r.from.Z + r.v.Z * slide) * CFrame.Angles(r.spin.X * slide, r.spin.Y * slide, r.spin.Z * slide) * r.turn
			r.part.Transparency = smooth((t - 1.15) / 0.5)
		end
		for i, puff in puffs do
			local u = math.clamp((t - 0.06 * i) / 0.8, 0, 1)
			face(puff, at + UP * i * 0.7 * u, size * (2 + 5 * easeOut(u)), i * 2 + t, if u <= 0 then 0 else 0.7 * (1 - smooth(u)))
		end
	end)
	task.delay(1.75, anchor.Destroy, anchor)
end

-- Arranque ---------------------------------------------------------------------

local BLOCK_AT, BLOCK_HIGH, BLOCK_REACH, BLOCK_SPEED = 5, 2.8, 42, 70 -- alcance e velocidade iguais a Combate
-- o machado crava (0.2), faz alavanca e o bloco sai do chao
function Montanha.alavanca(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local tint = hue(character)
	local stopGlow = Ataques.carga("selo", 2.4)(character, duration)
	local floor = util.groundY(root)
	local anchor = newAnchor(root.CFrame)
	local boulder = newBoulder(anchor, 4.2)
	local crumbs = {}
	for i = 1, 14 do
		crumbs[i] = { part = block(anchor, Vector3.one * rnd(0.2, 0.6), stone()), a = rnd(0, TAU), r = rnd(1.4, 3), late = rnd(0, 0.15), v = rnd(5, 11) }
	end
	anchor.Parent = workspace
	local stoppedAt: number?, now, bitten = nil, 0, false
	local spot = CFrame.identity
	animate(duration + 0.02, function(t)
		now = t
		if t >= 0.2 and not bitten then
			bitten = true
			local at = ahead(root) * Vector3.new(0, 0, -BLOCK_AT)
			spot = CFrame.lookAt(Vector3.new(at.X, floor, at.Z), Vector3.new(at.X, floor, at.Z) + root.CFrame.LookVector * FLAT)
			Ataques.pancada(spot.Position + UP * 0.1, 5, tint)
		end
		local rise = smooth((t - 0.28) / (duration - 0.28))
		local on = if bitten and not stoppedAt then 1 else 0
		local shake = 0.06 * (1 - rise) * math.sin(t * 90)
		boulder(spot * CFrame.new(shake, -2.5 + (2.5 + BLOCK_HIGH) * rise ^ 1.6, 0) * CFrame.Angles(0.9 * rise, 0, shake), on)
		for _, c in crumbs do
			local u = t - 0.32 - c.late
			c.part.CFrame = spot * CFrame.new(math.cos(c.a) * (c.r + u * 2), math.max(0.1, c.v * u - 24 * u * u), math.sin(c.a) * (c.r + u * 2)) * CFrame.Angles(u * 8, c.a, u * 6)
			c.part.Transparency = if u > 0 and on == 1 then 0 else 1
		end
	end)
	task.delay(duration + 0.03, anchor.Destroy, anchor)
	return function()
		stoppedAt = now
		stopGlow()
	end
end
function Montanha.bloco(root: BasePart)
	local tint = hue(root.Parent)
	local frame = ahead(root)
	local look, floor = frame.LookVector, util.groundY(root)
	local target: BasePart? = Falcao.naLinha(root, look, BLOCK_REACH)
	local start = frame * Vector3.new(0, 0, -BLOCK_AT)
	local from = Vector3.new(start.X, floor + BLOCK_HIGH, start.Z)
	local anchor = newAnchor(CFrame.new(from))
	local boulder = newBoulder(anchor, 4.2)
	local tails = { Energia.peca(anchor, "tubo", "tubo_" .. tint), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local flare = Energia.peca(anchor, "plano", "estouro_" .. tint)
	local rings = {}
	for i = 1, 3 do
		rings[i] = Energia.peca(anchor, "plano", "anel_fumaca")
	end
	anchor.Parent = workspace
	Ataques.pancada(Vector3.new(from.X, floor + 0.1, from.Z), 6, tint)
	local goal = from + look * (BLOCK_REACH - BLOCK_AT) - UP * (BLOCK_HIGH - 1)
	local arrive = math.max(0.08, (if target then ((target.Position - root.Position) * FLAT).Magnitude else BLOCK_REACH) / BLOCK_SPEED)
	local broken = false
	animate(arrive + 0.5, function(t)
		if target and target.Parent and not broken then
			goal = target.Position
		end
		local u = math.clamp(t / arrive, 0, 1)
		local at = from:Lerp(goal, u) + UP * 1.6 * math.sin(u * math.pi)
		local dir = (goal - from).Unit
		local live = if u < 1 then 1 else 0
		boulder(CFrame.lookAt(at, at + dir) * CFrame.Angles(0.9 - t * 15, 0, t * 3), live)
		local length = math.max(0.2, math.min((at - from).Magnitude, 11))
		local tail = CFrame.lookAt(at - dir * length / 2, at)
		for i, part in tails do
			show(part, tail * CFrame.Angles(0, 0, t * 14 * (3 - 2 * i)), Vector3.new(3.4 + i, 3.4 + i, length), 0.5 * live)
		end
		face(flare, at, 6.5, -t * 8, 0.45 * live)
		for i, ring in rings do
			local since = t - arrive * i / 4
			local wide = 4 + 5 * easeOut(since / 0.4)
			show(ring, CFrame.lookAt(from:Lerp(goal, i / 4), goal), Vector3.new(wide, wide, 0.05), if since <= 0 then 0 else 0.7 * (1 - smooth(since / 0.4)))
		end
		if u >= 1 and not broken then
			broken = true
			shatter(goal, floor, 34, 1.7, look * 14, true)
			Ataques.pancada(if target then goal else Vector3.new(goal.X, floor + 0.1, goal.Z), 7, tint)
		end
	end)
	task.delay(arrive + 0.55, anchor.Destroy, anchor)
end

-- Rachadura: corre em linha reta, com lascas de pedra que levantam dos dois lados. Abertura da Mordaca e do Juizo.
local function crack(root: BasePart, reach: number, speed: number, size: number): () -> ()
	local tint = hue(root.Parent)
	local frame = ahead(root)
	local look, floor = frame.LookVector, util.groundY(root) + 0.06
	local target: BasePart? = Falcao.naLinha(root, look, reach)
	local from = Vector3.new(root.Position.X, floor, root.Position.Z) + look * 2
	local span = (if target then ((target.Position - root.Position) * FLAT).Magnitude else reach) - 2
	local way = if target then ((target.Position - root.Position) * FLAT).Unit else look
	local line = CFrame.lookAt(from, from + way)
	local anchor = newAnchor(line)
	local joints, bolts = { from }, {}
	local count = math.max(2, math.ceil(span / 4))
	for i = 1, count do
		joints[i + 1] = line * Vector3.new(if i == count then 0 else rnd(-0.9, 0.9), 0, -span * i / count)
		bolts[i] = { Energia.raio(anchor, "sombra"), Energia.raio(anchor, tint) }
	end
	local shards = {}
	for i = 1, math.floor(span / 1.1) do
		local side = if i % 2 == 0 then 1 else -1
		local s = size * rnd(0.6, 1.2)
		shards[i] = { part = block(anchor, Vector3.new(s * 1.1, s * 1.9, s * 0.7), stone(), false, "lasca"), far = i * 1.1, off = CFrame.new(side * rnd(0.4, 0.9), 0, 0) * CFrame.Angles(rnd(-0.3, 0.3), rnd(-0.6, 0.6), -side * rnd(0.3, 0.7)), tall = s * 1.7 }
	end
	local head = Energia.peca(anchor, "plano", "estouro_" .. tint)
	local light = util.newLight(anchor, EMBER, 16)
	anchor.Parent = workspace
	local total = span / speed + 1
	animate(total, function(t)
		local far = math.min(span, speed * t)
		local fade = 1 - smooth((t - span / speed - 0.45) / 0.5)
		for i, pair in bolts do
			local reached = math.clamp((far - span * (i - 1) / count) / (span / count), 0, 1)
			for k, part in pair do
				Energia.esticar(part, joints[i], joints[i]:Lerp(joints[i + 1], reached), (4 - 1.3 * k) * size, if reached <= 0 then 0 else fade, UP)
			end
		end
		for _, s in shards do
			local since = t - s.far / speed
			local up = easeOut(since / 0.1) * (1 - smooth((since - 0.4) / 0.4))
			s.part.CFrame = line * CFrame.new(0, s.tall * (up - 0.75), -s.far) * s.off
			s.part.Transparency = if since > 0 and up > 0.01 then 0 else 1
		end
		local at = line * Vector3.new(0, 1, -far)
		anchor.Position = at
		local run = 1 - smooth((t - span / speed) / 0.15)
		face(head, at, 4 * size, t * 9, run)
		light.Brightness = 1.6 * run
	end)
	task.delay(total + 0.05, anchor.Destroy, anchor)
	return function() end -- segue ate o fim sozinha
end
function Montanha.pisada(root: BasePart)
	local at = ahead(root) * Vector3.new(0.5, 0, -2)
	Ataques.pancada(Vector3.new(at.X, util.groundY(root) + 0.1, at.Z), 4, hue(root.Parent))
	crack(root, 30, 80, 0.9)
end
function Montanha.fenda(root: BasePart): () -> ()
	local at = ahead(root) * Vector3.new(0, 0, -3.5)
	Ataques.pancada(Vector3.new(at.X, util.groundY(root) + 0.1, at.Z), 6, "selo")
	return crack(root, 30, 70, 1.4)
end

-- Duas lajes fecham nas pernas do alvo enquanto ele esta Travado.
function Montanha.lajes(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local floor = util.groundY(body)
	local foot = Vector3.new(body.Position.X, floor, body.Position.Z)
	local flat = body.CFrame.LookVector * FLAT
	local frame = CFrame.lookAt(foot, foot + (if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis))
	local anchor = newAnchor(frame)
	local slabs = {}
	for i = 1, 2 do
		slabs[i] = Pedras.grupo(anchor, "parede", 1, stone(), EMBER)
	end
	local ring, glow = Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "estouro_selo")
	anchor.Parent = workspace
	local finished, slammed = false, false
	animate(12, function(t)
		if finished then
			return
		end
		if not model.Parent or not model:GetAttribute("Travado") or t > 11 then
			finished = true
			for _, s in { -1, 1 } do
				shatter(frame * Vector3.new(s * 1.7, 1.6, 0), floor, 16, 1.3, frame.RightVector * s * 10, true)
			end
			anchor:Destroy()
			return
		end
		local up, shut = easeOut(t / 0.13), smooth((t - 0.08) / 0.09)
		if shut >= 1 and not slammed then
			slammed = true
			shatter(frame * Vector3.new(0, 2.6, 0), floor, 10, 0.6, Vector3.zero)
		end
		-- ele faz forca e as lajes cedem um pouco
		local strain = math.max(0, math.sin(t * 4.2)) ^ 3 * 0.09 + 0.12 * math.exp(-9 * math.max(0, t - 0.17)) * math.sin(t * 70) * shut
		for i, place in slabs do
			local s = i * 2 - 3
			place(frame * CFrame.new(s * (1.75 + strain + 2.2 * (1 - shut)), -2.2 + 3.5 * up, 0) * CFrame.Angles(0, if s < 0 then math.pi else 0, 0.16 + 0.5 * (1 - shut) * -1), 1)
		end
		local u = math.clamp((t - 0.15) / 0.6, 0, 1)
		show(ring, CFrame.new(foot + UP * 0.2) * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(4 + 10 * easeOut(u), 4 + 10 * easeOut(u), 0.05), if u <= 0 then 0 else 0.9 * (1 - u))
		face(glow, foot + UP * 0.8, 5 + 0.6 * math.sin(t * 8), t, 0.35 * smooth(t / 0.15))
	end)
end

-- Moinho -----------------------------------------------------------------------

-- O rastro segue a lamina de verdade e vai de cinza a laranja, como ferro esquentando.
-- raio, largura, brilho, comprimento (radianos)
local BANDS = { { 4.6, 2.8, 0.16, 2.6 }, { 4.5, 1.9, 0.4, 2.1 }, { 4.9, 0.7, 0.9, 2.3 }, { 5.5, 0.14, 0.9, 3 }, { 3.5, 0.2, 0.8, 1.8 } }
local COLD = Color3.fromRGB(150, 146, 150)
function Montanha.moinho(root: BasePart)
	local tint = hue(root.Parent)
	local ember = EMBER
	local weapon = root.Parent and root.Parent:FindFirstChild("Espada")
	if not weapon or not weapon:IsA("BasePart") then
		return
	end
	local anchor = newAnchor(root.CFrame)
	local arcs = {}
	for i in BANDS do
		arcs[i] = base.newArc(anchor, 8, false)
	end
	local strokes = { Energia.peca(anchor, "arco", "fita_sombra"), Energia.peca(anchor, "arco", "fita_" .. tint), Energia.peca(anchor, "arco", "fita_" .. tint) }
	local sparks = {}
	for i = 1, 30 do
		sparks[i] = { s = util.newStreak(anchor, if i % 3 == 0 then WHITE else EMBER, EMBER), phase = rnd(0, 1), tilt = rnd(-0.2, 0.8), width = rnd(0.06, 0.16) }
	end
	local rings = {}
	for i, at in { 0.12, 0.4, 0.62, 0.79, 0.95 } do
		rings[i] = { part = Energia.peca(anchor, "plano", "anel_fumaca"), at = at }
	end
	local light = util.newLight(anchor, EMBER, 20)
	anchor.Parent = workspace
	local floor, ended = util.groundY(root), false
	animate(1.5, function(t)
		local tip = weapon.CFrame * Vector3.new(0, 0, -2.6) - root.Position
		local head = math.atan2(-tip.Z, tip.X)
		local heat = smooth(t / 0.9)
		local live = smooth(t / 0.08) * (1 - smooth((t - 1) / 0.25))
		local color = COLD:Lerp(ember, heat)
		local center = root.Position + UP * math.clamp(tip.Y, -1.5, 2)
		anchor.CFrame = CFrame.fromMatrix(center, Vector3.xAxis, -Vector3.zAxis)
		for i, b in BANDS do
			for _, beam in arcs[i].beams do
				beam.Color = ColorSequence.new(if i >= 3 then color:Lerp(WHITE, 0.45 * heat) else color)
			end
			base.setArc(arcs[i], b[1], head - b[4] * (0.5 + 0.5 * heat), head, function(f)
				return b[2] * math.sin(math.clamp(f, 0, 1) ^ 1.6 * math.pi)
			end, function(f)
				return b[3] * live * smooth(f / 0.6) * smooth((1 - f) / 0.12)
			end)
		end
		for i, part in strokes do
			local wide = ({ 12.5, 11.5, 9 })[i]
			show(part, CFrame.new(center + UP * (0.3 * i - 0.4)) * CFrame.Angles(0, head + 0.2 * i, 0), Vector3.new(wide, 2.4, wide), live * (if i == 1 then 0.6 else 0.95 * heat))
		end
		local blade = center + Vector3.new(tip.X, 0, tip.Z)
		local tangent = UP:Cross(Vector3.new(tip.X, 0, tip.Z)).Unit
		for _, s in sparks do
			local u = (t * 4 + s.phase) % 1
			local dir = (tangent + UP * s.tilt + Vector3.new(tip.X, 0, tip.Z).Unit * (0.3 + s.phase)).Unit
			s.s.a.WorldPosition, s.s.b.WorldPosition = blade + dir * 5 * u, blade + dir * (5 * u + 1.4)
			s.s.beam.Width0, s.s.beam.Width1 = 0, s.width
			fadeTo(s.s.beam, 0, 0.95 * live * heat * (1 - u))
		end
		for i, ring in rings do
			local u = math.clamp((t - ring.at) / 0.45, 0, 1)
			local wide = 7 + (8 + i) * easeOut(u)
			show(ring.part, CFrame.new(root.Position.X, floor + 0.2, root.Position.Z) * CFrame.Angles(math.pi / 2, 0, i), Vector3.new(wide, wide, 0.05), if u <= 0 then 0 else 0.75 * (1 - smooth(u)))
		end
		light.Brightness = 1.8 * live * heat
		if t >= 0.95 and not ended then
			ended = true
			local at = ahead(root) * Vector3.new(0, 0, -4)
			Ataques.pancada(Vector3.new(at.X, floor + 0.1, at.Z), 8, tint)
		end
	end)
	task.delay(1.55, anchor.Destroy, anchor)
end

-- Juizo da Montanha --------------------------------------------------------------
-- segundos desde o acerto; iguais a Combate, Cena e a animacao
local CLOSE, RISE, TOP, WALK, EDGE, HEAT, SLASH, OPEN = 0.5, 0.95, 1.6, 1.8, 3.8, 7.55, 8.5, 9.1
local STEPS = { { 2.14, 0.5, -0.9 }, { 2.7, -0.5, -2.1 }, { 3.25, 0.5, -3.2 }, { 3.8, -0.5, -4.5 } } -- quando e onde cada pe pisa em cima do bloco
local FAR, HIGH = 12, 7
local active: { [Model]: () -> () } = {}

-- Mao de pedra: o punho sai do chao e os dedos fecham para +X. curl de 0 (aberta) a 1 (fechada)
local function newHand(parent: Instance): (CFrame, number, number) -> ()
	local color = stone()
	local place = Pedras.grupo(parent, "palma", 1, color, EMBER)
	local fingers = {}
	for k = 1, 5 do
		local thumb = k == 5
		fingers[k] = {
			at = if thumb then CFrame.new(0.2, 2.2, 1.9) * CFrame.Angles(0.35, 0, -0.3) else CFrame.new(0.05, 3.55, (k - 2.5) * 0.85),
			late = 0.07 * (if k % 2 == 0 then k else 0),
			a = Pedras.grupo(parent, "dedo", 1, color, EMBER), b = Pedras.grupo(parent, "garra", 1, color, EMBER),
		}
	end
	return function(at, curl, alpha)
		place(at, alpha)
		for _, f in fingers do
			local c = smooth(curl * (1 + f.late) - f.late)
			local one = at * f.at * CFrame.Angles(0, 0, 0.35 - 1.25 * c)
			local two = one * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, 0.1 - 1.15 * c)
			f.a(one * CFrame.new(0, 0.72, 0), alpha)
			f.b(two * CFrame.new(0, 0.7, 0), alpha)
		end
	end
end

-- Um quadro desenhado em preto e branco que se parte no lugar do golpe: as metades escorregam e voltam. O sol vira um disco atras deles.
local function splitFrame(actors: { Instance }, scenery: { Instance }, cut: Vector3, sun: Vector3, wide: number)
	local camera = workspace.CurrentCamera
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not camera or not playerGui then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Partido", true, false, 4
	local view = Instance.new("Camera")
	view.CFrame, view.FieldOfView, view.Parent = camera.CFrame, camera.FieldOfView, gui
	local point = camera:WorldToViewportPoint(cut)
	local line = math.clamp(point.X / camera.ViewportSize.X, 0.2, 0.8)
	local copies = {}
	local function copy(item: Instance, ink: Color3?)
		if item:IsA("BasePart") and item.Transparency < 0.5 and item.LocalTransparencyModifier < 0.5 and item.Name ~= "HumanoidRootPart" and item.Name ~= "Energia" then
			local p = item:Clone()
			for _, child in p:GetChildren() do
				if child:IsA("SpecialMesh") then
					child.TextureId = ""
				elseif not child:IsA("DataModelMesh") then
					child:Destroy()
				end
			end
			local shade = item.Color
			p.Anchored, p.Material = true, Enum.Material.SmoothPlastic
			p.Color = ink or (if item.Material == Enum.Material.Neon then Color3.new() else WHITE:Lerp(Color3.new(), 0.75 - shade.G * 0.9))
			table.insert(copies, p)
		end
	end
	for _, actor in actors do
		for _, item in actor:GetDescendants() do
			copy(item, Color3.new())
		end
	end
	for _, item in scenery do
		copy(item)
	end
	for i = 1, 2 do -- o contorno preto e, na frente dele, o disco cinza
		local disc = Instance.new("Part")
		local away = sun - camera.CFrame.Position
		disc.Shape, disc.Size, disc.Anchored, disc.Material = Enum.PartType.Ball, Vector3.one * wide * (if i == 1 then 1.44 else 1.3), true, Enum.Material.SmoothPlastic
		disc.Position, disc.Color = sun + away.Unit * wide * (if i == 1 then 1.15 else 1), if i == 1 then Color3.new() else Color3.fromRGB(206, 206, 206)
		table.insert(copies, disc)
	end
	local ports = {}
	for i = 0, 1 do
		local wide = if i == 0 then line else 1 - line
		local frame, port = Instance.new("Frame"), Instance.new("ViewportFrame")
		frame.Size, frame.Position = UDim2.fromScale(wide, 1), UDim2.fromScale(if i == 0 then 0 else line, 0)
		frame.BackgroundColor3, frame.BorderSizePixel, frame.ClipsDescendants = WHITE, 0, true
		port.Size, port.Position = UDim2.fromScale(1 / wide, 1), UDim2.fromScale(if i == 0 then 0 else -line / wide, 0)
		port.BackgroundColor3, port.BorderSizePixel, port.CurrentCamera = WHITE, 0, view
		port.Ambient, port.LightColor = WHITE, Color3.new()
		for _, p in copies do
			p:Clone().Parent = port
		end
		port.Parent, frame.Parent = frame, gui
		ports[i + 1] = { port = port, x = port.Position.X.Scale }
	end
	local blade = Instance.new("Frame")
	blade.AnchorPoint, blade.Position, blade.BackgroundColor3, blade.BorderSizePixel, blade.ZIndex = Vector2.new(0.5, 0), UDim2.fromScale(line, 0), EMBER, 0, 3
	blade.Parent = gui
	gui.Parent = playerGui
	local length = OPEN - SLASH
	animate(length, function(t)
		local apart = easeOut((t - 0.1) / 0.1) * (1 - smooth((t - length + 0.17) / 0.12))
		for i, item in ports do
			local s = i * 2 - 3
			item.port.Position = UDim2.fromScale(item.x + s * 0.012 * apart, s * (0.1 + 0.02 * t) * apart)
		end
		blade.Size = UDim2.new(0, if t < 0.1 then 5 else 2 + 12 * (1 - easeOut((t - 0.1) / 0.3)), 1, 0)
		blade.BackgroundTransparency = smooth((t - 0.3) / 0.2)
	end)
	task.delay(length, gui.Destroy, gui)
end

function Montanha.juizo(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local floor = util.groundY(root)
	local ground = Vector3.new(root.Position.X, floor, root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder
	local rocks = Instance.new("Folder")
	rocks.Parent = folder
	local hands = { newHand(rocks), newHand(rocks) }
	-- pilar comprido: o topo e plano no meio, por onde ele anda
	local columns = {}
	for ix = -1, 1 do
		for iz = 0, 4 do
			local drop = if ix == 0 then 0 else rnd(0.1, 1.4)
			local off = CFrame.new(ix * 2 + (if ix == 0 then 0 else rnd(-0.2, 0.2)), 0, 2 - iz * 2) * CFrame.Angles(0, if ix == 0 then 0 else rnd(-0.25, 0.25), 0)
			table.insert(columns, { place = Pedras.grupo(rocks, "coluna" .. random:NextInteger(1, 3), 1, stone(), EMBER), off = off, drop = drop })
		end
	end
	local weapon = character:FindFirstChild("Espada") :: BasePart
	local hot = {} -- a lamina em brasa, por cima da de aco
	for _, p in weapon:GetChildren() do
		if p:IsA("BasePart") and weapon.CFrame:PointToObjectSpace(p.Position).Z < -2 and p.Size.Z < 3.5 and p.Transparency < 0.3 then
			local copy = p:Clone() -- mantem o formato da lamina
			copy:ClearAllChildren()
			copy.Size, copy.Color, copy.Material = p.Size + Vector3.one * 0.03, EMBER, Enum.Material.Neon
			copy.Anchored, copy.CastShadow, copy.Transparency, copy.Parent = true, false, 1, folder
			table.insert(hot, { part = copy, off = weapon.CFrame:ToObjectSpace(p.CFrame) })
		end
	end
	local halo, star = Energia.peca(anchor, "plano", "estouro_selo"), Energia.peca(anchor, "plano", "estrela_selo")
	local sparks, embers = {}, {}
	for i = 1, 22 do
		sparks[i] = { s = util.newStreak(anchor, if i % 3 == 0 then WHITE else EMBER, EMBER), phase = rnd(0, 1), dir = (Vector3.new(rnd(-0.7, 0.7), rnd(0.3, 1.2), rnd(0.4, 1.4))).Unit, width = rnd(0.06, 0.15) }
	end
	for i = 1, 30 do -- brasas subindo em volta do pilar
		embers[i] = { part = block(folder, Vector3.one * rnd(0.08, 0.2), EMBER, true), at = Vector3.new(rnd(-9, 9), 0, rnd(-16, 4)), phase = rnd(0, 1), sway = rnd(0, TAU) }
	end
	local slash = block(folder, Vector3.new(0.1, 18, 5), WHITE, true)
	local light = util.newLight(anchor, EMBER, 26)
	local sun = Sol.novo(folder)
	local streams = {} -- o calor em volta corre para a palma
	for i = 1, 40 do
		streams[i] = { s = util.newStreak(anchor, if i % 3 == 0 then WHITE else EMBER, EMBER), a = rnd(0, TAU), r = rnd(9, 22), y = rnd(-4, 26), late = rnd(0, 0.9), width = rnd(0.06, 0.22) }
	end
	local tone = Instance.new("ColorCorrectionEffect")
	-- o ceu fica laranja enquanto ele existe
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	local made = not air
	local sky: Atmosphere = air or Instance.new("Atmosphere")
	if made then
		sky.Density, sky.Haze, sky.Glare = 0, 0, 0
	end
	local was = { Density = sky.Density, Haze = sky.Haze, Glare = sky.Glare, Color = sky.Color, Decay = sky.Decay }
	if mine then
		tone.Parent, sky.Parent = Lighting, Lighting
	end
	folder.Parent = workspace

	local now, finished = 0, false
	local struck: number? = nil
	local burst, raised, fallen, split, crushed, stepped = false, false, false, false, false, 0
	local function finish()
		if not finished then
			finished = true
			tone:Destroy()
			if made then
				sky:Destroy()
			elseif mine then
				for name, value in was :: any do
					(sky :: any)[name] = value
				end
			end
			folder:Destroy()
			active[character] = nil
		end
	end
	local sunAt, sunSize = stage * Vector3.new(0, 5, -FAR), 10
	animate(OPEN + 3, function(t)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if since > 1.9 or (not struck and t > OPEN + 2) then
			finish()
			return
		end
		local seen = if victim and victim.Parent then victim.Position else stage * Vector3.new(0, 5, -FAR)
		local hub = if struck then stage * Vector3.new(0, 0, -FAR) else Vector3.new(seen.X, floor, seen.Z)
		if not burst then
			burst = true
			Ataques.pancada(hub + UP * 0.1, 6, "selo")
		end
		-- as maos sobem abertas e fecham; no fim tombam para os lados e se desfazem
		local up, curl = easeOut((t - 0.05) / 0.25), smooth((t - 0.28) / (CLOSE - 0.28))
		if curl >= 1 and not crushed then
			crushed = true
			shatter(hub + UP * 4, floor, 12, 0.7, Vector3.zero)
		end
		local squeeze = 0.05 * math.sin(t * 5) + (if t > SLASH then 0 else 0.03 * math.sin(t * 41))
		local fall = smooth(since / 0.5)
		for i, place in hands do
			local s = i * 2 - 3
			local at = CFrame.lookAt(hub, hub + look) * CFrame.new(s * (2.15 + 1.2 * (1 - curl) + squeeze + 1.5 * fall), -4.6 * (1 - up) - 3.5 * smooth((since - 0.45) / 0.6), 0)
			place(at * CFrame.Angles(0, if s > 0 then math.pi else 0, 0.25 * (1 - curl) + 1.25 * fall), curl * (1 - 0.8 * fall), if t < 0.05 then 0 else 1 - smooth((since - 0.7) / 0.4))
		end
		-- pilar
		local lift = smooth((t - RISE) / (TOP - RISE)) * (1 - smooth((t - OPEN - 0.1) / 0.6))
		if t > RISE and not raised then
			raised = true
			Ataques.pancada(ground + UP * 0.1, 9, "selo")
		end
		if t > OPEN + 0.1 and not fallen then
			fallen = true
			shatter(stage * Vector3.new(0, 3, -2), floor, 24, 1.5, Vector3.zero, true)
		end
		local quake = if lift > 0.01 and lift < 0.99 then 0.07 * math.sin(t * 80) else 0
		for _, c in columns do
			c.place(stage * c.off * CFrame.new(quake, HIGH * lift - 5 - c.drop - 0.02, 0), if lift > 0.005 then 1 else 0)
		end
		local step = STEPS[stepped + 1]
		if step and t >= step[1] then -- cada pisada trinca a pedra
			stepped += 1
			local foot = stage * Vector3.new(step[2], HIGH + 0.15, step[3] - 0.3)
			shatter(foot, floor, 5, 0.32, Vector3.zero)
			local dust = newAnchor(CFrame.new(foot))
			local ring = Energia.peca(dust, "plano", "anel_fumaca")
			dust.Parent = folder
			animate(0.5, function(s)
				local wide = 1.2 + 2.6 * easeOut(s / 0.45)
				show(ring, CFrame.new(foot) * CFrame.Angles(math.pi / 2, 0, stepped), Vector3.new(wide, wide, 0.05), 0.7 * (1 - smooth(s / 0.45)))
			end)
			task.delay(0.6, dust.Destroy, dust)
		end
		-- faiscas do machado arrastado e a lamina esquentando
		local tip = weapon.CFrame * Vector3.new(0, 0, -2.9)
		local drag = smooth((t - WALK) / 0.1) * (1 - smooth((t - EDGE) / 0.1))
		for _, s in sparks do
			local u = (t * 4.5 + s.phase) % 1
			local dir = stage:VectorToWorldSpace(s.dir)
			local from = tip + dir * 2.6 * u - UP * 3 * u * u
			s.s.a.WorldPosition, s.s.b.WorldPosition = from, from + dir * 0.6
			s.s.beam.Width0, s.s.beam.Width1 = 0, s.width * 0.6
			fadeTo(s.s.beam, 0, drag * (1 - u))
		end
		local heat = smooth((t - HEAT) / 0.5) * (1 - smooth((t - OPEN - 0.3) / 0.6))
		for _, h in hot do
			h.part.CFrame, h.part.Transparency = weapon.CFrame * h.off, 1 - heat
		end
		local pulse = 1 + 0.08 * math.sin(t * 30)
		anchor.Position = tip
		face(halo, tip, 4.5 * heat * pulse, t * 2, 0.5 * heat)
		face(star, tip, 7.5 * heat * pulse, t * 0.6, 0.8 * heat * (1 - smooth((t - SLASH) / 0.2)))
		light.Brightness = 0.8 * heat + 0.35 * drag
		-- o sol
		if not struck then
			local at, size = Sol.lugar(t, stage:PointToObjectSpace(seen))
			sunAt, sunSize = stage * at, size
		end
		sun(sunAt, sunSize, t, if struck then 0 else smooth((t - Sol.NASCE) / 0.25))
		for _, item in streams do
			local from = t - Sol.NASCE + 0.1 - item.late
			local u = from % 0.7 / 0.7
			local function spot(x: number): Vector3
				x = math.clamp(x, 0, 1)
				local far = item.r * (1 - x) ^ 0.8
				return sunAt + Vector3.new(math.cos(item.a + 2 * x) * far, (item.y - 10) * (1 - x), math.sin(item.a + 2 * x) * far)
			end
			local x = 0.3 * easeOut(u) + 0.7 * u * u
			item.s.a.WorldPosition, item.s.b.WorldPosition = spot(x), spot(x - 0.15)
			item.s.beam.Width0, item.s.beam.Width1 = item.width * (1 - 0.5 * u), 0
			fadeTo(item.s.beam, if from > 0 and t - u * 0.7 < Sol.CHEIO - 0.6 then smooth(u / 0.15) else 0, 0)
		end
		local dark = smooth((t - Sol.NASCE) / 1.2) * (1 - smooth((since - 0.3) / 1.3))
		tone.Brightness, tone.Contrast, tone.Saturation = (if struck then 0.22 * (1 - smooth(since / 0.6)) else -0.08 * dark), 0.16 * dark, 0.1 * dark
		tone.TintColor = WHITE:Lerp(Color3.fromRGB(255, 220, 186), dark)
		if mine then
			sky.Density, sky.Haze, sky.Glare = was.Density + (math.max(was.Density, 0.38) - was.Density) * dark, was.Haze + (2.6 - was.Haze) * dark, was.Glare + (0.4 - was.Glare) * dark
			sky.Color, sky.Decay = was.Color:Lerp(Color3.fromRGB(255, 142, 62), dark), was.Decay:Lerp(Color3.fromRGB(150, 34, 6), dark)
		end
		for _, e in embers do
			local u = (t * 0.45 + e.phase) % 1
			e.part.CFrame = stage * CFrame.new(e.at + Vector3.new(math.sin(t * 2 + e.sway), 13 * u, 0))
			e.part.Transparency = 1 - dark * math.sin(u * math.pi)
		end
		-- o golpe
		local cut = t - SLASH
		slash.CFrame = stage * CFrame.new(0, 7, -FAR + 1)
		slash.Size = Vector3.new(0.5 * (1 - smooth(cut / 0.5)) + 0.02, 20, 6)
		slash.Transparency = if cut < 0 then 1 else smooth(cut / 0.5)
		if cut >= 0.03 and not split then
			split = true
			if mine then
				splitFrame({ character, victim and victim.Parent } :: any, rocks:GetDescendants(), stage * Vector3.new(0, 4, -FAR), sunAt, sunSize)
			end
		end
	end)
	active[character] = function()
		if not struck then
			struck = now
			local at = stage * Vector3.new(0, 0.1, -FAR)
			Ataques.pancada(at, 14, "selo")
			Sol.partir(CFrame.lookAt(sunAt, sunAt + look), sunSize, floor)
			for _, s in { -1, 1 } do
				shatter(at + stage.RightVector * s * 2 + UP * 3, floor, 20, 1.7, stage.RightVector * s * 16, true)
			end
		end
	end
	return finish
end
function Montanha.partir(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

return Montanha
