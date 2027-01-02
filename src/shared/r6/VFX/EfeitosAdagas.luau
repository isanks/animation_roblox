--!strict
-- VFX das adagas: Cruz Rubra (X que voa), Roda de Facas, Alfinetar (facas e fios), Danca das Sombras (clones) e
-- Sete Sombras, a final. Preto com carmesim; os clones sao malhas lisas (CorpoSombra) envoltas em fogo negro, posados por codigo.
-- Destino: ReplicatedStorage.VFX

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Falcao = require(script.Parent:WaitForChild("EfeitosFalcao") :: ModuleScript) :: any
local Eclipse = require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any
local Fogo = require(script.Parent:WaitForChild("Fogo") :: ModuleScript) :: any
local LADO = (require(script.Parent:WaitForChild("CorpoSombra") :: ModuleScript) :: any).LADO
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = Eclipse.util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo

local Adagas = {}

local FLAT, UP, TAU = Vector3.new(1, 0, 1), Vector3.yAxis, math.pi * 2
local WHITE, BLACK, RED = Color3.new(1, 1, 1), Color3.new(), Color3.fromRGB(255, 88, 24)
local STEEL, GRIP = Color3.fromRGB(226, 228, 240), Color3.fromRGB(44, 30, 42)
local random = Random.new()

local function block(parent: Instance, size: Vector3, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = size, color, if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Parent = parent
	return p
end
local function ahead(root: BasePart): CFrame
	return CFrame.lookAt(root.Position, root.Position + root.CFrame.LookVector * FLAT)
end
local function ori(x: number, y: number, z: number): CFrame
	return CFrame.fromOrientation(math.rad(x), math.rad(y), math.rad(z))
end

type Place = (CFrame, number) -> ()
-- faca solta, com a ponta para -Z
local function newKnife(parent: Instance, size: number): Place
	local list = {
		{ part = block(parent, Vector3.new(0.16, 0.2, 0.7) * size, GRIP), off = CFrame.new(Vector3.new(0, 0, 0.5) * size) },
		{ part = block(parent, Vector3.new(0.18, 0.6, 0.14) * size, RED, true), off = CFrame.new(Vector3.new(0, 0, 0.1) * size) },
		{ part = block(parent, Vector3.new(0.1, 0.34, 1.1) * size, STEEL), off = CFrame.new(Vector3.new(0, 0, -0.5) * size) },
		{ part = block(parent, Vector3.new(0.09, 0.24, 0.24) * size, STEEL), off = CFrame.new(Vector3.new(0, 0, -1.05) * size) * CFrame.Angles(math.pi / 4, 0, 0) },
		{ part = block(parent, Vector3.new(0.12, 0.06, 1) * size, RED, true), off = CFrame.new(Vector3.new(0, 0, -0.5) * size) },
	}
	return function(at, alpha)
		for _, p in list do
			p.part.CFrame, p.part.Transparency = at * p.off, 1 - alpha
		end
	end
end

-- Corte parado no ar: faixa preta, fio carmesim e nucleo branco.
local function newCut(anchor: Part): (Vector3, Vector3, number, number) -> ()
	local layers = { { util.newStreak(anchor, BLACK), 1, 0.75 }, { util.newStreak(anchor, RED), 0.5, 0.95 }, { util.newStreak(anchor, WHITE), 0.14, 1 } }
	return function(from, to, width, alpha)
		for _, l in layers do
			local s = l[1]
			s.a.WorldPosition, s.b.WorldPosition = from, to
			s.beam.Width0, s.beam.Width1 = width * l[2] * 0.25, width * l[2]
			fadeTo(s.beam, 0.5 * l[3] * alpha, l[3] * alpha)
		end
	end
end

-- Faiscas carmesim a partir de `at`. Devolve a funcao que as move.
local function newSparks(anchor: Part, count: number, reach: number): (Vector3, number) -> ()
	local list = {}
	for i = 1, count do
		list[i] = { s = util.newStreak(anchor, if i % 3 == 0 then WHITE else RED, RED), dir = random:NextUnitVector(), reach = rnd(0.4, 1) * reach, width = rnd(0.06, 0.2), life = rnd(0.25, 0.55) }
	end
	return function(at, t)
		for _, p in list do
			local u = math.clamp(t / p.life, 0, 1)
			local out = easeOut(u)
			p.s.a.WorldPosition, p.s.b.WorldPosition = at + p.dir * p.reach * out * smooth(u), at + p.dir * p.reach * out
			p.s.beam.Width0, p.s.beam.Width1 = 0, p.width * (1 - u)
			fadeTo(p.s.beam, 0, if t < 0 then 0 else 1 - smooth((u - 0.3) / 0.7))
		end
	end
end

-- Carga: as duas laminas acendem.
function Adagas.carga(character: Model, duration: number): () -> ()
	local right = Ataques.carga("brasa", 1.7)(character, duration)
	local left = Ataques.carga("brasa", 1.7, "Esquerda")(character, duration)
	return function()
		right()
		left()
	end
end

-- Cruz Rubra ---------------------------------------------------------------------

local CROSS_REACH, CROSS_TIME = 22, 0.3 -- alcance igual a caixa em Combate
-- cor, largura, brilho, recuo
local CROSS_LAYERS = { { BLACK, 2.6, 0.7, 0.3 }, { RED, 1.7, 0.85, 0.1 }, { RED, 3.4, 0.2, 0.4 }, { WHITE, 0.4, 1, 0 } }
function Adagas.cruz(root: BasePart)
	local frame = ahead(root)
	local look, right = frame.LookVector, frame.RightVector
	local floor = util.groundY(root)
	local holder = newAnchor(frame)
	local blades = {}
	for i = 1, 2 do
		local chord = (right * (i * 2 - 3) + UP * 0.85).Unit
		local anchor = newAnchor(frame)
		anchor.Parent = holder
		local arcs = {}
		for k, layer in CROSS_LAYERS do
			arcs[k] = base.newArc(anchor, 6, true)
			util.dimArc(arcs[k], layer[1])
		end
		blades[i] = { anchor = anchor, chord = chord, arcs = arcs }
	end
	local scar = { newCut(holder), newCut(holder) }
	local wind = {}
	for i = 1, 18 do
		local a = rnd(0, TAU)
		wind[i] = { s = util.newStreak(holder, if i % 3 == 0 then WHITE else RED, RED), off = (right * math.cos(a) + UP * math.sin(a)) * rnd(0.5, 4), late = rnd(0, 4), width = rnd(0.05, 0.16), long = rnd(2, 6) }
	end
	local dust = {}
	for i = 1, 4 do
		dust[i] = Energia.peca(holder, "plano", "anel_fumaca")
	end
	local flare, sparks = Energia.peca(holder, "plano", "estrela_brasa"), newSparks(holder, 20, 7)
	local light = util.newLight(holder, RED, 20)
	holder.Parent = workspace
	animate(CROSS_TIME + 0.55, function(t)
		local u = math.clamp(t / CROSS_TIME, 0, 1)
		local far = 2 + (CROSS_REACH - 2) * (1 - (1 - u) ^ 1.6)
		local since = t - CROSS_TIME
		local fade = smooth(t / 0.04) * (1 - smooth(since / 0.22))
		local at = frame.Position + look * far
		holder.Position = at
		local radius = 4.2 + 1.3 * u
		for _, b in blades do
			for k, layer in CROSS_LAYERS do
				b.anchor.CFrame = CFrame.fromMatrix(at - look * radius, b.chord, look)
				base.setArc(b.arcs[k], radius - layer[4], math.pi / 2 - 1.1, math.pi / 2 + 1.1, function(f)
					return layer[2] * math.sin(math.clamp(f, 0, 1) * math.pi)
				end, function(f)
					return layer[3] * fade * smooth(math.sin(math.clamp(f, 0, 1) * math.pi) * 1.6)
				end)
			end
		end
		-- a marca do X fica no ar onde ele saiu
		local open = easeOut(t / 0.08)
		for i, draw in scar do
			local c = blades[i].chord * 3.6 * open
			local middle = frame.Position + look * 2.6
			draw(middle - c, middle + c, 0.7 * (1 - 0.8 * smooth(t / 0.5)), 1 - smooth((t - 0.1) / 0.4))
		end
		for _, w in wind do
			local h = math.max(0, far - w.late)
			w.s.a.WorldPosition, w.s.b.WorldPosition = frame.Position + w.off + look * math.max(0, h - w.long), frame.Position + w.off + look * h
			w.s.beam.Width0, w.s.beam.Width1 = 0, w.width
			fadeTo(w.s.beam, 0, 0.9 * fade)
		end
		for i, ring in dust do
			local spot = CROSS_REACH * i / 4.4
			local x = math.clamp((far - spot) / 12 + math.max(0, since) * 2, 0, 1)
			local wide = 2 + 7 * easeOut(x)
			show(ring, CFrame.new(frame.X + look.X * spot, floor + 0.2, frame.Z + look.Z * spot) * CFrame.Angles(math.pi / 2, 0, i), Vector3.new(wide, wide, 0.05), if x <= 0 then 0 else 0.6 * (1 - smooth(x)))
		end
		face(flare, at, 5 + 5 * easeOut(since / 0.1), t * 5, if since < 0 then 0.35 * fade else 1 - smooth(since / 0.25))
		sparks(at, since)
		light.Brightness = 1.6 * fade
	end)
	task.delay(CROSS_TIME + 0.6, holder.Destroy, holder)
end

-- Roda de Facas --------------------------------------------------------------------

local WHEEL = 10
-- facas sobem do chao em volta e giram; ao soltar, o anel abre ate 10.5 studs
local function wheel(root: BasePart, from: number, duration: number, opening: boolean): () -> ()
	local floor = util.groundY(root)
	local anchor = newAnchor(root.CFrame)
	local knives = {}
	for i = 1, WHEEL do
		knives[i] = newKnife(anchor, 1.25)
	end
	local ring = newAnchor(root.CFrame)
	ring.Parent = anchor
	local arcs = { base.newArc(ring, 12, false), base.newArc(ring, 12, false), base.newArc(ring, 12, false) }
	util.dimArc(arcs[1], BLACK)
	util.dimArc(arcs[2], RED)
	util.dimArc(arcs[3], WHITE)
	local strokes = { Energia.peca(anchor, "arco", "fita_sombra"), Energia.peca(anchor, "arco", "fita_brasa") }
	local puffs = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local light = util.newLight(anchor, RED, 24)
	anchor.Parent = workspace
	local stoppedAt: number?, now = nil, 0
	animate(duration, function(t)
		now = t
		local center = Vector3.new(root.Position.X, floor, root.Position.Z)
		local u = t / duration
		local live = if stoppedAt then 0 elseif opening then 1 - smooth((u - 0.5) / 0.5) else 1
		local open = if opening then easeOut(t / 0.3) else 0
		local radius = if opening then 3.2 + 7.3 * open else 3.2
		local high = if opening then 3 - 0.6 * open else -1.4 + 4.4 * easeOut(t / (duration * 0.6))
		local spin = from + (if opening then 15 * t - 5 * t * t else 14 * t * t)
		for i, place in knives do
			local a = spin + i / WHEEL * TAU
			local out = Vector3.new(math.cos(a), 0, -math.sin(a))
			local at = center + out * radius + UP * (high + 0.3 * math.sin(a * 2))
			local tangent = Vector3.new(-math.sin(a), 0, -math.cos(a))
			local dir = if opening then (tangent + out * 0.5).Unit else (UP * (1 - u) + tangent * u + out * 0.01).Unit
			place(CFrame.lookAt(at, at + dir, out) * CFrame.Angles(0, 0, math.pi / 2), live)
		end
		ring.CFrame = CFrame.fromMatrix(center + UP * high, Vector3.xAxis, -Vector3.zAxis)
		for k, arc in arcs do
			local wide, bright = ({ 1.6, 0.9, 0.16 })[k], ({ 0.45, 0.6, 0.9 })[k]
			base.setArc(arc, radius, spin, spin + TAU, function()
				return wide
			end, function(f)
				return bright * live * (0.35 + 0.65 * ((f * WHEEL / 2) % 1)) * (if opening then 1 else smooth(u * 2))
			end)
		end
		for i, part in strokes do
			local wide = radius * (2.3 + 0.25 * i)
			show(part, CFrame.new(center + UP * (high - 0.4 + 0.4 * i)) * CFrame.Angles(0, spin * (1.1 - 0.15 * i), 0), Vector3.new(wide, 2.6, wide), 0.85 * live * (if opening then 1 else smooth(u * 2 - 0.6)))
		end
		for i, puff in puffs do
			local x = math.clamp((t - 0.08 * i) / 0.6, 0, 1)
			local wide = (if opening then 8 + 18 * easeOut(x) else 8 - 3 * x)
			show(puff, CFrame.new(center + UP * 0.2 * i) * CFrame.Angles(math.pi / 2, 0, i * 2 + t), Vector3.new(wide, wide, 0.05), if x <= 0 or stoppedAt then 0 else 0.8 * (1 - smooth(x)))
		end
		light.Brightness = 1.3 * live
	end)
	task.delay(duration + 0.02, anchor.Destroy, anchor)
	return function()
		stoppedAt = now
	end
end
local SPUN = 3.5 -- onde o giro da carga termina (14 * 0.5 ^ 2)
function Adagas.erguer(character: Model, duration: number): () -> ()
	return wheel(character:FindFirstChild("HumanoidRootPart") :: BasePart, 0, duration, false)
end
function Adagas.roda(root: BasePart)
	wheel(root, SPUN, 0.85, true)
	local anchor = newAnchor(root.CFrame)
	local sparks = newSparks(anchor, 34, 13)
	anchor.Parent = workspace
	animate(0.6, function(t)
		sparks(root.Position, t)
	end)
	task.delay(0.65, anchor.Destroy, anchor)
end

-- Alfinetar --------------------------------------------------------------------------

-- Facas em linha reta. count = quantas; a do meio vai no alvo.
local function throwKnives(root: BasePart, reach: number, speed: number, count: number): () -> ()
	local frame = ahead(root)
	local look = frame.LookVector
	local target: BasePart? = Falcao.naLinha(root, look, reach)
	local from = frame * Vector3.new(0.6, 0.8, -2)
	local gap = if target then ((target.Position - root.Position) * FLAT).Magnitude else reach
	local arrive = math.max(0.05, gap / speed)
	local anchor = newAnchor(CFrame.new(from))
	local list = {}
	for i = 1, count do
		local side = i - (count + 1) / 2
		list[i] = { place = newKnife(anchor, 1.3), cut = newCut(anchor), off = frame.RightVector * side * 1.1 + UP * (0.5 - math.abs(side) * 0.6), late = 0.02 * math.abs(side) }
	end
	local flare, sparks = Energia.peca(anchor, "plano", "estrela_brasa"), newSparks(anchor, 16, 4.5)
	anchor.Parent = workspace
	animate(arrive + 0.5, function(t)
		local goal = if target and target.Parent then target.Position else from + look * (reach - 2)
		for _, k in list do
			local u = math.clamp((t - k.late) / arrive, 0, 1)
			local at = from:Lerp(goal + k.off, u)
			local dir = (goal + k.off - from).Unit
			local live = if u < 1 then 1 else 0
			k.place(CFrame.lookAt(at, at + dir) * CFrame.Angles(0, 0, t * 26), live)
			local back = math.min((at - from).Magnitude, 9)
			k.cut(at - dir * back, at, 0.42, (if u < 1 then 0.9 else 1 - smooth((t - arrive) / 0.3)))
		end
		local since = t - arrive
		face(flare, goal, 2 + 4 * easeOut(since / 0.1), t * 6, if since < 0 or not target then 0 else 1 - smooth(since / 0.25))
		sparks(goal, if target then since else -1)
	end)
	task.delay(arrive + 0.55, anchor.Destroy, anchor)
	return function() end -- termina sozinha
end
function Adagas.alfinetar(root: BasePart)
	throwKnives(root, 34, 95, 5)
end
function Adagas.lancar(root: BasePart): () -> ()
	return throwKnives(root, 36, 90, 1)
end

-- Seis facas no chao em volta do alvo, com fios esticados ate o corpo, enquanto ele esta Travado.
local PINS = { { "Torso", 0.9, 0.4 }, { "Torso", -0.9, 0.5 }, { "Right Arm", 0, -0.7 }, { "Left Arm", 0, -0.7 }, { "Right Leg", 0, -0.3 }, { "Left Leg", 0, -0.3 } }
function Adagas.facas(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local floor = util.groundY(body)
	local foot = Vector3.new(body.Position.X, floor, body.Position.Z)
	local anchor = newAnchor(CFrame.new(foot))
	local list = {}
	for i, pin in PINS do
		local a = (i + rnd(-0.2, 0.2)) / #PINS * TAU
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local wires = { util.newStreak(anchor, RED), util.newStreak(anchor, WHITE) }
		list[i] = { place = newKnife(anchor, 1.5), at = foot + out * rnd(4, 5), out = out, late = 0.03 * i, wires = wires, limb = model:FindFirstChild(pin[1]) :: BasePart?, off = Vector3.new(pin[2], pin[3], 0), phase = rnd(0, TAU) }
	end
	local ring, sparks = Energia.peca(anchor, "plano", "anel_fumaca"), newSparks(anchor, 22, 5)
	anchor.Parent = workspace
	local endedAt: number? = nil
	local finished = false
	animate(12, function(t)
		if finished then
			return
		end
		if not endedAt and (not model.Parent or not model:GetAttribute("Travado") or t > 11) then
			endedAt = t
		end
		local since = if endedAt then t - endedAt else -1
		if since > 0.6 then
			finished = true
			anchor:Destroy()
			return
		end
		for _, k in list do
			local u = math.clamp((t - k.late) / 0.09, 0, 1)
			-- cai do alto, crava e treme; no fim o fio arrebenta e a faca salta
			local tug = math.max(0, math.sin(t * 4.2 + k.phase)) ^ 4
			local tip = k.at + UP * (7 * (1 - u)) + (k.out * 2.2 + UP * 5) * math.max(0, since) - UP * 12 * math.max(0, since) ^ 2
			local dir = (-UP + k.out * -0.55).Unit
			local shake = 0.3 * math.exp(-9 * math.max(0, t - k.late - 0.09)) * math.sin(t * 80) + 0.06 * tug * math.sin(t * 60)
			k.place(CFrame.lookAt(tip - dir * 1.1, tip) * CFrame.Angles(shake + 7 * math.max(0, since), 0, 0), (if t > k.late then 1 else 0) * (1 - smooth((since - 0.2) / 0.35)))
			local hold = if k.limb and k.limb.Parent then k.limb.CFrame * k.off else foot + UP * 3
			local eye = tip - dir * 2
			local reach = easeOut((t - k.late - 0.05) / 0.08)
			for w, wire in k.wires do
				wire.a.WorldPosition, wire.b.WorldPosition = eye, eye:Lerp(hold, reach * (1 - easeOut(since / 0.2)))
				wire.beam.Width0 = if w == 1 then 0.14 + 0.1 * tug else 0.04
				wire.beam.Width1 = wire.beam.Width0
				local alpha = (if w == 1 then 0.75 else 0.5 + 0.5 * tug) * (1 - smooth(since / 0.25))
				fadeTo(wire.beam, alpha, alpha)
			end
		end
		local u = math.clamp((t - 0.05) / 0.55, 0, 1)
		show(ring, CFrame.new(foot + UP * 0.2) * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(4 + 9 * easeOut(u), 4 + 9 * easeOut(u), 0.05), 0.8 * (1 - u))
		sparks(foot + UP * 3, if endedAt then since else t - 0.08)
	end)
end

-- Clones ------------------------------------------------------------------------------

type Pose = { torso: CFrame, ra: CFrame, la: CFrame, rl: CFrame, ll: CFrame, head: CFrame }
local READY: Pose = { torso = ori(-32, 0, 0), ra = ori(-30, 0, 34), la = ori(-30, 0, -34), rl = ori(-24, 0, 6), ll = ori(66, 0, -6), head = ori(28, 0, 0) }
local STRIKE: Pose = { torso = ori(-58, -24, 0), ra = ori(96, 0, 26), la = ori(-64, 0, -30), rl = ori(-34, 0, 4), ll = ori(78, 0, -4), head = ori(46, 20, 0) }
local DONE: Pose = { torso = ori(-38, 48, 0), ra = ori(64, 0, -40), la = ori(-50, 0, -44), rl = ori(-40, 0, 6), ll = ori(74, 0, -6), head = ori(30, -40, 0) }
local function blend(a: Pose, b: Pose, u: number): Pose
	return { torso = a.torso:Lerp(b.torso, u), ra = a.ra:Lerp(b.ra, u), la = a.la:Lerp(b.la, u), rl = a.rl:Lerp(b.rl, u), ll = a.ll:Lerp(b.ll, u), head = a.head:Lerp(b.head, u) }
end

-- Sombra do jogador: corpo liso e preto, olhos e laminas acesos. `at` = centro do corpo, 3 studs acima do chao.
-- Ao sumir (alpha < 1) ela nao fica transparente: o corpo encolhe para dentro do fogo negro, que cresce no lugar.
local function newClone(parent: Instance, glow: Color3): (CFrame, Pose, number) -> ()
	local function piece(name: string, color: Color3?): MeshPart?
		local part = Energia.viva(parent, "sombra_" .. name)
		if part and color then
			part.Color = color
		end
		return part
	end
	local torso, hood, cloak = piece("tronco"), piece("capuz"), piece("manto")
	local arms, legs, blades, eyes = {}, {}, {}, {}
	for i = 1, 2 do
		arms[i], legs[i], blades[i], eyes[i] = piece("braco"), piece("perna"), piece("faca", glow), piece("olho", glow)
	end
	local smoke = { Fogo.chama(parent, "negro", true), Fogo.chama(parent, "negro", true), Fogo.chama(parent, "negro", true) }
	return function(at, pose, alpha)
		local k = smooth(alpha)
		local size = Vector3.new(0.3 + 0.7 * k, 0.45 + 0.55 * k, 0.3 + 0.7 * k) * LADO
		local hips = at * CFrame.new(0, -1, 0)
		local body = hips * pose.torso * CFrame.new(0, 1, 0)
		local function put(part: MeshPart?, cframe: CFrame, scale: Vector3?)
			if part then
				part.Transparency = if k > 0.06 then 0 else 1
				part.Size, part.CFrame = scale or size, cframe + ((body.Position - cframe.Position) * 0.6 + UP * 0.8) * (1 - k)
			end
		end
		local skull = body * CFrame.new(0, 1.05, 0) * pose.head * CFrame.new(0, 0.62, 0)
		put(torso, body)
		put(hood, skull)
		put(cloak, body)
		for i = 1, 2 do
			local s = i * 2 - 3
			local arm = body * CFrame.new(s * 1.14, 0.6, 0) * (if s > 0 then pose.ra else pose.la) * CFrame.new(0, -0.6, 0)
			put(arms[i], arm)
			put(legs[i], hips * CFrame.new(s * 0.4, 0, 0) * (if s > 0 then pose.rl else pose.ll) * CFrame.new(0, -1, 0))
			put(blades[i], arm * CFrame.new(0, -0.95, -0.9), Vector3.one * LADO * math.max(k, 0.05))
			-- o esquerdo e o mesmo olho virado, para os dois cairem para o meio do rosto
			put(eyes[i], skull * CFrame.new(s * 0.235, 0.02, -0.545) * CFrame.Angles(0, if s > 0 then -0.3 else math.pi + 0.3, 0), Vector3.one * LADO * 1.35 * math.max(k, 0.05))
		end
		local burn = if alpha > 0.02 then 1 else 0
		local grow = 1 + 0.45 * (1 - k)
		smoke[1](body * Vector3.new(0, 0.1 - 1.2 * (1 - k), 0.45), 2 * grow, 2.7 * grow, burn * smooth(alpha / 0.3), UP * 2 + body.LookVector * -1.2)
		smoke[2](at * Vector3.new(-0.5, -2.6, 0.5), 1.2, 1.5 * grow, burn)
		smoke[3](at * Vector3.new(0.5, -2.7, -0.2), 1, 1.2 * grow, burn)
	end
end

-- Danca das Sombras ---------------------------------------------------------------------

local DANCE, BEAT, LAST = 7, 0.13, 1.05 -- golpes, intervalo e fim iguais a rajada em Combate
function Adagas.danca(root: BasePart)
	local frame = ahead(root)
	local target: BasePart? = Falcao.naLinha(root, frame.LookVector, 14)
	local floor = util.groundY(root)
	local spot = if target then target.Position else frame * Vector3.new(0, 0, -6)
	local center = Vector3.new(spot.X, floor + 3, spot.Z)
	local anchor = newAnchor(CFrame.new(center))
	local clones = {}
	for i = 1, DANCE do
		local a = i * 2.4 + 0.7 -- angulo aureo: nunca vem duas vezes do mesmo lado
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		clones[i] = { draw = newClone(anchor, RED), cut = newCut(anchor), sparks = newSparks(anchor, 7, 4), dir = dir, high = rnd(-1, 1.3), tilt = rnd(-0.25, 0.25), hit = (i - 1) * BEAT, puff = Energia.peca(anchor, "plano", "anel_fumaca") }
	end
	local scar, flare = { newCut(anchor), newCut(anchor) }, Energia.peca(anchor, "plano", "estrela_brasa")
	local burst = newSparks(anchor, 24, 8)
	anchor.Parent = workspace
	animate(LAST + 0.6, function(t)
		for _, c in clones do
			local since = t - c.hit
			-- cruza o alvo em since = 0 e para do outro lado
			local along = if since < 0.09 then since * 85 else 7.65 + 1.2 * easeOut((since - 0.09) / 0.2)
			local at = center + c.dir * along
			local alpha = smooth((since + 0.12) / 0.05) * (1 - smooth((since - 0.16) / 0.22))
			c.draw(CFrame.lookAt(at, at + c.dir), if since < 0.05 then STRIKE else blend(STRIKE, DONE, smooth((since - 0.05) / 0.08)), alpha)
			local reach = math.clamp((since + 0.06) / 0.12, 0, 1)
			local side = c.dir * 6.5 + UP * 6.5 * c.tilt
			local middle = center + UP * c.high
			c.cut(middle - side, middle - side + side * 2 * reach, 0.75 * (1 - 0.6 * smooth(since / 0.4)), if since < -0.06 then 0 else 1 - smooth((since - 0.08) / 0.34))
			c.sparks(middle, since)
			local x = math.clamp((since + 0.1) / 0.45, 0, 1)
			face(c.puff, center - c.dir * 7, 2.5 + 3 * x, x + c.hit * 9, if x <= 0 then 0 else 0.7 * (1 - smooth(x)))
		end
		local since = t - LAST
		for i, draw in scar do
			local chord = (frame.RightVector * (i * 2 - 3) + UP * 0.85).Unit * 5.5 * easeOut(since / 0.06)
			draw(center - chord, center + chord, 1.4 * (1 - 0.8 * smooth(since / 0.45)), if since < 0 then 0 else 1 - smooth((since - 0.12) / 0.4))
		end
		face(flare, center, 4 + 8 * easeOut(since / 0.1), t * 4, if since < 0 then 0 else 1 - smooth(since / 0.3))
		burst(center, since)
	end)
	task.delay(LAST + 0.65, anchor.Destroy, anchor)
end

-- Sete Sombras -----------------------------------------------------------------------------
-- segundos desde o acerto; iguais a Combate, Cena e a animacao
local VANISH, NIGHT, RISE, DASHES, BACK, CLICK = 0.3, 0.35, 0.9, 2.1, 3.45, 4.5
local FAR, CIRCLE, SEVEN = 10, 8.5, 7
local active: { [Model]: () -> () } = {}

local function setHidden(item: Instance, value: number)
	for _, p in item:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then
			(p :: any).LocalTransparencyModifier = value
		end
	end
end

function Adagas.sete(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local floor = util.groundY(root)
	local ground = Vector3.new(root.Position.X, floor, root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local hub = stage * Vector3.new(0, 3, -FAR)
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder
	local shades = {}
	for i = 1, SEVEN do
		local a = i * TAU / SEVEN + 0.35
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		shades[i] = {
			draw = newClone(folder, WHITE), cut = newCut(anchor), sparks = newSparks(anchor, 9, 5), puff = Energia.peca(anchor, "plano", "anel_fumaca"),
			out = out, rise = RISE + 0.14 * (i - 1), dash = DASHES + 0.17 * ((i * 3) % SEVEN), high = rnd(-1.4, 1.8), tilt = rnd(-0.3, 0.3), turn = CFrame.Angles(0, rnd(-0.25, 0.25), 0),
		}
	end
	-- fumaca onde o jogador some e reaparece
	local smoke = {}
	for i = 1, 3 do
		smoke[i] = { ring = Energia.peca(anchor, "plano", "anel_fumaca"), dark = Energia.peca(anchor, "plano", "estouro_sombra"), at = ({ VANISH, BACK, 5.72 })[i], where = stage * Vector3.new(0, 3, if i == 1 then 0 else -16) }
	end
	local star, burst = Energia.peca(anchor, "plano", "estrela_brasa"), newSparks(anchor, 46, 14)
	local tone = Instance.new("ColorCorrectionEffect")
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace

	local now, finished = 0, false
	local struck: number? = nil
	local function finish()
		if not finished then
			finished = true
			setHidden(character, 0)
			tone:Destroy()
			folder:Destroy()
			active[character] = nil
		end
	end
	animate(8, function(t)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else -1
		if since > 1.8 or (not struck and t > CLICK + 2) then
			finish()
			return
		end
		-- o jogador some, reaparece atras do alvo e no fim volta para o lugar dele
		local gone = smooth((t - VANISH) / 0.1) * (1 - smooth((t - BACK) / 0.08)) + smooth((t - 5.68) / 0.06) * (1 - smooth((t - 5.84) / 0.1))
		setHidden(character, gone)
		for _, s in smoke do
			local u = math.clamp((t - s.at) / 0.55, 0, 1)
			face(s.dark, s.where, 3.5 + 5 * easeOut(u), t * 3, if u <= 0 then 0 else 0.9 * (1 - smooth(u)))
			face(s.ring, s.where, 3 + 7 * easeOut(u), -t * 2, if u <= 0 then 0 else 0.8 * (1 - smooth(u)))
		end
		-- o mundo fica carmesim ate o clique; os clones aparecem como silhueta contra o ceu
		local night = if since >= 0 then 0 else smooth((t - NIGHT) / 0.35)
		tone.Saturation, tone.Contrast, tone.Brightness = -night, 0.3 * night, -0.02 * night
		tone.TintColor = WHITE:Lerp(Color3.fromRGB(255, 96, 52), night)
		for _, s in shades do
			local up = easeOut((t - s.rise) / 0.3)
			local run = t - s.dash -- cruza o alvo em run = 0.07
			local from, to = hub + s.out * CIRCLE, hub - s.out * (CIRCLE - 1)
			local at = from:Lerp(to, math.clamp(run / 0.14, 0, 1)) - UP * 5 * (1 - up)
			local pose = if run < -0.12 then READY elseif run < 0.06 then blend(READY, STRIKE, smooth((run + 0.12) / 0.1)) else blend(STRIKE, DONE, smooth((run - 0.06) / 0.1))
			local breath = if run < -0.12 then CFrame.new(0, 0.06 * math.sin(t * 5 + s.rise * 20), 0) * s.turn else CFrame.identity
			s.draw(CFrame.lookAt(at, at - s.out) * breath, pose, (if up > 0 then 1 else 0) * (1 - smooth((run - 0.32) / 0.3)) * (1 - smooth((t - 3.28) / 0.14)))
			local x = math.clamp((t - s.rise) / 0.6, 0, 1)
			show(s.puff, CFrame.new(from - UP * 2.8) * CFrame.Angles(math.pi / 2, 0, s.rise * 9), Vector3.new(2 + 6 * easeOut(x), 2 + 6 * easeOut(x), 0.05), if x <= 0 then 0 else 0.8 * (1 - smooth(x)))
			-- o corte fica parado no ar ate o clique
			local side = -s.out * 9 + UP * 9 * s.tilt
			local middle = hub + UP * s.high
			local reach = math.clamp((run + 0.01) / 0.14, 0, 1)
			local wait = 0.3 + 0.05 * math.sin(t * 9 + s.rise * 30) + 0.25 * smooth((t - 4.1) / 0.4)
			local width = if since >= 0 then 2.6 * (1 - easeOut(since / 0.5)) else wait + 0.8 * (1 - smooth(run / 0.25))
			s.cut(middle - side, middle - side + side * 2 * reach, width, if run < 0 then 0 elseif since >= 0 then 1 - smooth((since - 0.1) / 0.45) else 0.95)
			s.sparks(middle, run - 0.06)
		end
		face(star, hub, 6 + 14 * easeOut(since / 0.12), t * 3, if since < 0 then 0 else 1 - smooth(since / 0.4))
		burst(hub, since)
	end)
	active[character] = function()
		if not struck then
			struck = now
			Ataques.pancada(Vector3.new(hub.X, floor + 0.1, hub.Z), 11, "brasa")
			if mine then
				Eclipse.quadroImpacto()
			end
		end
	end
	return finish
end
function Adagas.clique(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

return Adagas
