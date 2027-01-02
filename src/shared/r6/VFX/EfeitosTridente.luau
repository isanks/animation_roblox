--!strict
-- VFX da Mare Alta, o tridente. golpe: a agua que cada passo do combo levanta. acerto: as tres pontas no alvo. prende e jorra: o poder
-- "correnteza" (modulo Poderes do servidor): aneis de agua nas pernas do alvo, que o deixam lento, e o jato que os faz subir. tromba: a
-- Helice na voz dele. Redemoinho, a final: o chao vira mar e gira, o tridente ergue o mar em volta, ele corre pela tromba d'agua ate o
-- alto, mergulha pelo olho, crava o alvo, e o mar se fecha em cima.
-- Tudo gira para o mesmo lado: visto de cima, contra o relogio.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local mare = (require(script.Parent:WaitForChild("EfeitosMare") :: ModuleScript) :: any).util
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face
local mist, newJet, moveJets = mare.mist, mare.newJet, mare.moveJets
local wave = cena.wave

local V, C, rgb, TAU, PI = Vector3.new, CFrame.new, Color3.fromRGB, math.pi * 2, math.pi
local FLAT, UP, WHITE = V(1, 0, 1), Vector3.yAxis, Color3.new(1, 1, 1)
local WATER, FOAM, DEEP, SPLASH = rgb(70, 220, 216), rgb(226, 255, 250), rgb(4, 40, 66), rgb(130, 214, 214)
local LAY, FLIP = CFrame.Angles(-PI / 2, 0, 0), CFrame.Angles(PI, 0, 0) -- FLIP: a ponta cheia do arco vai na frente do giro
local TIP = 6.7 -- da mao a ponta do dente do meio, igual ao modelo

local Tridente: { [string]: any } = {}

-- gotas miudas: grandes, elas parecem neve
local function drops(parent: Instance, size: number, speed: number, set: ((ParticleEmitter) -> ())?): ParticleEmitter
	return mare.drops(parent, size * 0.62, speed, function(e: ParticleEmitter)
		e.Color = ColorSequence.new(rgb(206, 250, 248), rgb(96, 214, 220))
		if set then
			set(e)
		end
	end)
end
local function ahead(root: BasePart): CFrame
	local look = root.CFrame.LookVector * FLAT
	return CFrame.lookAt(root.Position, root.Position + (if look.Magnitude > 0.1 then look.Unit else V(0, 0, -1)))
end
local function shake(character: Instance?, amount: number)
	if character and character == (Players.LocalPlayer :: Player).Character then
		character:SetAttribute("Tremor", amount)
		character:SetAttribute("TremorEm", os.clock())
	end
end
local function nearer(at: Vector3, far: number): Vector3 -- um pouco para a frente, visto da camera
	local camera = workspace.CurrentCamera
	return if camera then at - (at - camera.CFrame.Position).Unit * far else at
end
local function flat(part: MeshPart?, at: Vector3, turn: number, size: number, alpha: number)
	show(part, C(at) * CFrame.Angles(0, turn, 0) * LAY, V(size, size, 0.05), alpha)
end
-- coroa de respingo: sobe de uma vez, abre e cai. t = segundos desde a batida
local function crown(part: MeshPart?, foot: CFrame, wide: number, high: number, t: number, life: number, alpha: number?)
	local u = math.clamp(t / life, 0, 1)
	local tall = high * easeOut(u / 0.3) * (1 - 0.62 * smooth((u - 0.34) / 0.66))
	local open = wide * (0.5 + 0.5 * easeOut(u / 0.8))
	show(part, foot * C(0, tall / 2 - 0.1, 0) * CFrame.Angles(0, t * 0.7, 0), V(open, math.max(tall, 0.05), open), if t > 0 and u < 1 then 0.86 * (alpha or 1) * smooth(u / 0.05) * (1 - smooth((u - 0.45) / 0.55)) else 0)
end
-- jatos em roda em volta de um ponto do chao
local function jets(anchor: Instance, at: Vector3, count: number, radius: number, high: number, out: number, late: number?): { any }
	local list = {}
	for i = 1, count do
		local a = i / count * TAU + rnd(-0.25, 0.25)
		local dir = V(math.cos(a), 0, math.sin(a))
		list[i] = newJet(anchor, at + dir * radius, dir * out * rnd(0.7, 1.3), high * rnd(0.75, 1.15), (late or 0) + rnd(0, 0.06))
	end
	return list
end
local function attachment(anchor: BasePart, at: Vector3): Attachment
	local tip = Instance.new("Attachment")
	tip.Parent = anchor
	tip.WorldPosition = at
	return tip
end
local function billow(anchor: Instance): { MeshPart? } -- uma onda em pe: corpo, fios e espuma
	local layers = {}
	for k, name in { "vaga_corpo", "vaga_fios", "vaga_espuma" } do
		layers[k] = Energia.peca(anchor, if k == 2 then "vagaCorre" else "vaga", name)
	end
	return layers
end
-- duas meias-voltas de agua que giram em volta de um ponto
local function newRing(anchor: Instance): { MeshPart? }
	return { Energia.peca(anchor, "arco", "fita_mare"), Energia.peca(anchor, "arco", "fita_mare") }
end
local function ring(pair: { MeshPart? }, at: Vector3, wide: number, high: number, turn: number, alpha: number)
	for k, part in pair do
		show(part, C(at) * CFrame.Angles(0.07, turn + PI * k, 0) * FLIP, V(wide, high, wide), alpha)
	end
end

-- usadas tambem por EfeitosTubarao
Tridente.util = { drops = drops, nearer = nearer, flat = flat, crown = crown, jets = jets, newRing = newRing, ring = ring }

---------------------------------------------------------------- os golpes

-- 1. a estocada: um jato sai de cada dente, os tres se torcem e furam juntos la na frente
local PRONGS = { V(-0.95, 0.1, 0), V(0, 0.22, 0), V(0.95, 0.1, 0) }
local function thrust(root: BasePart, reach: number, size: number)
	local frame = ahead(root) * C(0.25, 0.35, -2.4)
	local anchor = newAnchor(frame)
	local streams = {}
	for i = 1, 3 do
		streams[i] = { wet = Energia.peca(anchor, "tubo", "correnteza"), lit = Energia.peca(anchor, "tubo", "tubo_mare"), spike = Energia.peca(anchor, "plano", "risco_mare") }
	end
	local tip = frame * V(0, 0, -reach)
	local cup, star, splash = Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "plano", "estrela_mare"), Energia.peca(anchor, "plano", "estouro_mare")
	local hoop = newRing(anchor)
	local hose = newAnchor(CFrame.lookAlong(tip, frame.LookVector))
	hose.Parent = anchor
	local spray = drops(hose, 0.3 * size, 34 * size, function(e)
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Front, Vector2.new(38, 38)
	end)
	local light = util.newLight(hose, WATER, 14)
	anchor.Parent = workspace
	local sprayed = false
	animate(0.5 + 0.12 * size, function(t: number, x: number)
		local head = reach * easeOut(t / 0.11)
		local tail = reach * 0.94 * smooth((t - 0.07) / 0.26)
		local fade = 1 - smooth((x - 0.35) / 0.6)
		local middle, long = (head + tail) / 2, math.max(0.1, head - tail)
		for i, s in streams do
			local turn = CFrame.Angles(0, 0, (i - 2) * 0.5 + 7 * (middle / reach))
			local near = 1 - 0.75 * middle / reach -- longe, os tres ja sao um so
			local at = frame * C(0, 0, -middle) * turn * (PRONGS[i] * size * near)
			local aim = CFrame.lookAt(at, frame * V(0, 0, -head - 2)) * CFrame.Angles(0, 0, t * 15 + i * 2)
			local wide = (0.95 - 0.35 * x) * size
			show(s.wet, aim, V(wide, wide, long), 0.9 * fade)
			show(s.lit, aim, V(wide * 1.35, wide * 1.35, long * 1.04), 0.95 * fade)
			Corte.agulha(s.spike, frame * C(0, 0, -tail) * turn * (PRONGS[i] * size * near), frame * C(0, 0, -head * 1.1) * (PRONGS[i] * 0.2), 1.3 * size * (1 - smooth(x)) + 0.05, 0.9 * fade)
		end
		local since = t - 0.09
		if since > 0 and not sprayed then
			sprayed = true
			spray:Emit(math.floor(34 * size))
		end
		crown(cup, CFrame.lookAlong(tip, frame.LookVector) * LAY, 6 * size, 3.6 * size, since, 0.4, 0.95)
		face(star, tip, 4.6 * size * easeOut(since / 0.05), 0.3 + t * 3, if since > 0 then 1 - smooth(since / 0.2) else 0)
		face(splash, tip, 4 * size * easeOut(since / 0.16), 1, if since > 0 then 0.8 * (1 - smooth(since / 0.28)) else 0)
		for i, part in hoop do -- a agua que gira em volta da haste
			local u = math.clamp((t - 0.03 * i) / 0.34, 0, 1)
			local wide = (1.6 + 2.6 * easeOut(u)) * size
			show(part, frame * C(0, 0, -reach * (0.22 + 0.3 * (i - 1) + 0.2 * u)) * LAY * CFrame.Angles(0, i * 3 - u * 9, 0), V(wide, 1.3 * size, wide), if u > 0 then 0.95 * (1 - smooth((u - 0.45) / 0.55)) else 0)
		end
		light.Brightness = 0.9 * (1 - smooth(t / 0.4))
	end)
	Debris:AddItem(anchor, 1.5)
end

-- 2. a varrida: a agua vem atras dos dentes, e por onde eles passam o chao responde com jatos
local function sweep(root: BasePart)
	local frame = ahead(root)
	local low = util.groundY(root)
	local anchor = newAnchor(frame)
	local from, to, pace, radius = math.rad(204), math.rad(-34), 0.18, 7.6
	local list, trail = {}, {}
	for i = 1, 8 do
		local f = (i - 0.5) / 8
		local a = from + (to - from) * f
		local dir = frame:VectorToWorldSpace(V(math.cos(a), 0, -math.sin(a)))
		local spot = V(frame.X, low, frame.Z) + dir * radius
		list[i] = newJet(anchor, spot, dir * rnd(1.5, 3), rnd(3, 4.6), pace * f)
		if i % 2 == 0 then
			trail[i // 2] = { part = Energia.peca(anchor, "plano", "rastro_mare"), at = spot + UP * (0.08 + 0.01 * i), turn = rnd(0, TAU), late = pace * f }
		end
	end
	local crest = billow(anchor)
	local runner = newAnchor(frame)
	runner.Size = V(1, 1.5, 1)
	runner.Parent = anchor
	local spray = drops(runner, 0.28, 24, function(e)
		e.EmissionDirection, e.SpreadAngle, e.Rate = Enum.NormalId.Front, Vector2.new(35, 35), 240
	end)
	anchor.Parent = workspace
	animate(0.95, function(t: number)
		local f = math.clamp(t / pace, 0, 1)
		local a = from + (to - from) * easeOut(f)
		local dir = frame:VectorToWorldSpace(V(math.cos(a), 0, -math.sin(a)))
		local along = frame:VectorToWorldSpace(V(math.sin(a), 0, math.cos(a)))
		local head = V(frame.X, low, frame.Z) + dir * (radius - 0.6)
		local down = smooth((t - pace) / 0.3)
		local high = 3.8 * easeOut(t / 0.08) * (1 - 0.8 * down)
		for k, part in crest do -- a onda pequena que corre na ponta
			show(part, CFrame.lookAlong(head + along * 2.5 * down + UP * high * 0.46, along) * CFrame.Angles(-0.1 - 0.3 * down, 0, 0), V(5.4, high * (1 + 0.02 * k), 4.4), 0.95 * (1 - smooth((t - pace * 0.8) / 0.3)))
		end
		runner.CFrame = CFrame.lookAlong(head + UP * 2, along)
		spray.Enabled = f < 1
		moveJets(list, t, 0.6)
		for _, p in trail do
			local age = t - p.late
			flat(p.part, p.at, p.turn, 6.5 * (0.6 + 0.4 * easeOut(age / 0.3)), if age > 0 then 0.75 * smooth(age / 0.1) * (1 - smooth((age - 0.2) / 0.55)) else 0)
		end
	end)
	Debris:AddItem(anchor, 1.5)
end

-- 3. a roda: o anel de agua que abre em volta do corpo
local function whirl(root: BasePart)
	local low = util.groundY(root)
	local at = V(root.Position.X, low + 0.1, root.Position.Z)
	local anchor = newAnchor(C(at))
	local pool, lace = Energia.peca(anchor, "plano", "redemoinho"), Energia.peca(anchor, "plano", "rastro_mare")
	local walls = { Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "coroa", "coroa") }
	local ribbons = {}
	for i = 1, 4 do
		ribbons[i] = Energia.peca(anchor, "arco", "fita_mare")
	end
	local spray = drops(attachment(anchor, at + UP), 0.3, 36, function(e)
		e.SpreadAngle = Vector2.new(80, 80)
	end)
	local light = util.newLight(anchor, WATER, 20)
	anchor.Parent = workspace
	local thrown = false
	animate(1.05, function(t: number)
		local grow = easeOut(t / 0.42)
		flat(pool, at, 9 * t, 6 + 15 * grow, 0.85 * smooth(t / 0.08) * (1 - smooth((t - 0.34) / 0.45)))
		flat(lace, at + UP * 0.05, 1 + t, 10 + 14 * grow, 0.7 * smooth((t - 0.12) / 0.15) * (1 - smooth((t - 0.4) / 0.6)))
		for i, part in walls do
			crown(part, C(at) * CFrame.Angles(0, i * 2 + t * 5, 0), 23 + 3 * i, 5.4 - 1.4 * i, t - 0.1 - 0.09 * (i - 1), 0.6, 1)
		end
		for i, part in ribbons do -- o tridente puxa a agua: cada fita esta um quarto de volta atras
			local u = math.clamp((t - 0.05 * (i - 1)) / 0.5, 0, 1)
			local wide = 11 + 2.4 * i + 4 * easeOut(u)
			show(part, C(at + UP * (1.2 + 0.7 * i)) * CFrame.Angles(0.06 * (i - 2), 9.5 * easeOut(u) - 1.5 * i, 0) * FLIP, V(wide, 3.4, wide), if u > 0 then 0.95 * smooth(u / 0.1) * (1 - smooth((u - 0.5) / 0.5)) else 0)
		end
		if t > 0.16 and not thrown then
			thrown = true
			spray:Emit(70)
		end
		light.Brightness = 0.9 * smooth(t / 0.1) * (1 - smooth((t - 0.2) / 0.5))
	end)
	Debris:AddItem(anchor, 1.9)
end

-- 4. o arpao: os tres dentes entram no chao e a agua sai: uma coroa no lugar e um jato na linha de cada dente
local function plant(root: BasePart)
	local frame = ahead(root)
	local level = C(frame.X, util.groundY(root), frame.Z) * frame.Rotation
	local at = (level * C(0, 0.1, -6.6)).Position
	local anchor = newAnchor(C(at))
	local pool, lace = Energia.peca(anchor, "plano", "redemoinho"), Energia.peca(anchor, "plano", "rastro_mare")
	local cups = { Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "coroa", "coroa") }
	local star, splash = Energia.peca(anchor, "plano", "estrela_mare"), Energia.peca(anchor, "plano", "estouro_mare")
	local list, feet = jets(anchor, at, 7, 1.6, 6.4, 2.6), {}
	for i = -1, 1 do -- tres linhas que abrem para a frente, tres jatos em cada
		for k = 1, 3 do
			local spot = (level * C(0, 0, -6.6) * CFrame.Angles(0, -0.36 * i, 0) * C(0, 0, -2.7 * k)).Position
			table.insert(list, newJet(anchor, spot, V(rnd(-0.4, 0.4), 0, rnd(-0.4, 0.4)), 7.6 - 1.3 * k, 0.06 * k))
			table.insert(feet, { part = Energia.peca(anchor, "plano", "rastro_mare"), at = spot + UP * (0.09 + 0.01 * k), turn = rnd(0, TAU), late = 0.06 * k })
		end
	end
	local tip = attachment(anchor, at + UP * 0.5)
	local spray, cloud = drops(tip, 0.34, 46), mist(tip, 5)
	local light = util.newLight(anchor, WATER, 22)
	anchor.Parent = workspace
	spray:Emit(80)
	cloud:Emit(6)
	wave(at, 9, 0.7, SPLASH, 0.7)
	cena.cracks(at + UP * 0.05, 6, "temporal", 0.08, 0.5)
	shake(root.Parent, 1)
	animate(1.15, function(t: number)
		flat(pool, at, 1 + 8 * t, 5 + 8 * easeOut(t / 0.3), 0.9 * smooth(t / 0.05) * (1 - smooth((t - 0.5) / 0.5)))
		flat(lace, at + UP * 0.05, t * 0.5, 8 + 7 * easeOut(t / 0.4), 0.75 * smooth((t - 0.05) / 0.1) * (1 - smooth((t - 0.45) / 0.65)))
		crown(cups[1], C(at), 12, 6.2, t, 0.66, 1)
		crown(cups[2], C(at) * CFrame.Angles(0, 2, 0), 7.5, 5, t - 0.05, 0.6, 0.9)
		moveJets(list, t, 0.75)
		for _, f in feet do
			local age = t - f.late
			flat(f.part, f.at, f.turn, 4.6 * (0.6 + 0.4 * easeOut(age / 0.25)), if age > 0 then 0.7 * smooth(age / 0.08) * (1 - smooth((age - 0.3) / 0.6)) else 0)
		end
		face(star, at + UP * 1.2, 9 * easeOut(t / 0.05), 0.4, 1 - smooth(t / 0.2))
		face(splash, at + UP * 1.2, 7 * easeOut(t / 0.15), 2, 0.7 * (1 - smooth(t / 0.3)))
		light.Brightness = 1.1 * (1 - smooth(t / 0.5))
	end)
	Debris:AddItem(anchor, 2)
end

-- chamado quando os dentes comecam a correr
function Tridente.golpe(root: BasePart, index: number)
	if index == 1 then
		thrust(root, 11.5, 1)
	elseif index == 2 then
		sweep(root)
	elseif index == 3 then
		whirl(root)
	else
		task.delay(0.09, function()
			if root.Parent then
				plant(root)
			end
		end)
	end
end
-- Perfurar: a mesma estocada, maior e mais longe
function Tridente.perfurar(root: BasePart)
	thrust(root, 24, 1.9)
end

-- Tres furos lado a lado, e a agua que salta deles.
function Tridente.acerto(at: Vector3, strong: boolean, roll: number)
	local anchor = newAnchor(C(at))
	local size = if strong then 1.6 else 1
	local holes = {}
	for i = 1, 3 do
		holes[i] = { spike = Energia.peca(anchor, "plano", "risco_mare"), star = Energia.peca(anchor, "plano", "estrela_mare") }
	end
	local splash, hoop = Energia.peca(anchor, "plano", "estouro_mare"), Energia.peca(anchor, "arco", "fita_mare")
	local list = jets(anchor, at - UP * 1.2, if strong then 5 else 3, 0.5, 3.4 * size, 2.4 * size)
	local spray = drops(attachment(anchor, at), 0.26 * size, 30 * size)
	local light = util.newLight(anchor, WATER, if strong then 16 else 10)
	anchor.Parent = workspace
	spray:Emit(if strong then 44 else 22)
	local long = if strong then 0.62 else 0.46
	local spin = rnd(0, TAU)
	animate(long, function(t: number, x: number)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local view = camera.CFrame.Rotation * CFrame.Angles(0, 0, roll)
		local front = nearer(at, 1.5)
		local thin = (1 - smooth((t - 0.1) / (long - 0.12))) ^ 1.3
		for i, h in holes do
			local since = t - 0.018 * math.abs(i - 2)
			local off = view.UpVector * (i - 2) * 0.95 * size
			local half = view.RightVector * (if i == 2 then 3.9 else 2.9) * size * (0.4 + 0.6 * easeOut(since / 0.06))
			Corte.agulha(h.spike, front + off - half, front + off + half, 0.85 * size ^ 0.5 * thin + 0.04, if since > 0 then 1 - smooth((x - 0.45) / 0.55) else 0)
			face(h.star, front + off, 2.7 * size * easeOut(since / 0.05), roll, if since > 0 then 1 - smooth(since / 0.17) else 0)
		end
		face(splash, at, 4.4 * size * (0.5 + 0.5 * easeOut(t / 0.15)), spin, 0.75 * (1 - smooth(x / 0.75)))
		local wide = (3 + 5 * easeOut(t / 0.3)) * size
		show(hoop, C(at) * CFrame.Angles(0.3, spin - 8 * t, 0.2), V(wide, 2 * size, wide), 0.95 * (1 - smooth((x - 0.25) / 0.6)))
		moveJets(list, t, long)
		light.Brightness = (if strong then 1.1 else 0.7) * (1 - smooth(x))
	end)
	Debris:AddItem(anchor, long + 1.2)
end

---------------------------------------------------------------- o poder: correnteza

-- altura de cada anel, medida do meio do corpo, e a largura
local RINGS = { { -2.35, 5.6 }, { -1.45, 5 }, { -0.5, 4.6 } }
local kits: { [Model]: BasePart } = {}
local function scaleOf(body: BasePart): number
	return math.clamp(body.Size.X / 2, 0.8, 3)
end

-- O anel numero `count` fecha nas pernas do alvo; os que ja estavam continuam girando. Duram enquanto o servidor mantiver o atributo Lento.
function Tridente.prende(_character: Model, _root: BasePart, model: Model, count: number)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local old = kits[model]
	local size = scaleOf(body)
	local anchor = newAnchor(C(body.Position))
	kits[model] = anchor
	local list = {}
	for i = 1, count do
		list[i] = newRing(anchor)
	end
	local pool = Energia.peca(anchor, "plano", "redemoinho")
	local drip = drops(attachment(anchor, body.Position - UP * 2 * size), 0.2 * size, 9, function(e)
		e.Rate, e.SpreadAngle = 7 * count, Vector2.new(70, 70)
	end)
	local light = util.newLight(anchor, WATER, 9)
	anchor.Parent = workspace
	if old then
		old:Destroy()
	end
	Sons.tocar("anelAgua" .. math.clamp(count, 1, 3), body)
	local gone: number? = nil
	animate(7, function(t: number)
		if kits[model] ~= anchor then
			return
		end
		if not gone and (not body.Parent or t > 6 or (t > 0.5 and not model:GetAttribute("Lento"))) then
			gone = t
			drip.Enabled = false
		end
		local alpha = if gone then 1 - smooth((t - gone) / 0.35) else 1
		if alpha <= 0 then
			kits[model] = nil
			anchor:Destroy()
			return
		end
		local now, at = os.clock(), body.Position
		anchor.Position = at
		local floor = util.groundY(body)
		for i, pair in list do
			local fresh = if i == count then 1 - easeOut(t / 0.28) else 0 -- o novo chega aberto e aperta
			local seat = RINGS[i]
			local y = at.Y + seat[1] * size + 0.12 * math.sin(now * 3 + i * 2)
			ring(pair, V(at.X, math.max(y, floor + 0.3), at.Z), seat[2] * size * (1 + 1.3 * fresh), 2.1 * size, now * (5 + i), alpha * (1 - 0.7 * fresh))
		end
		local wide = (4.4 + 1.5 * count) * size
		flat(pool, V(at.X, floor + 0.07, at.Z), now * 3.4, wide * (0.7 + 0.3 * easeOut(t / 0.25)), 0.8 * alpha)
		light.Brightness = (0.35 + 0.9 * math.exp(-5 * t)) * alpha
	end)
	Debris:AddItem(anchor, 7.1)
end

-- O ultimo golpe: os aneis sobem pelo corpo, e o jato rompe embaixo. A batida sai em 0.2, igual ao servidor.
local BURST = 0.2
function Tridente.jorra(character: Model, _root: BasePart, model: Model, count: number)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local old = kits[model]
	kits[model] = nil
	local size = scaleOf(body)
	local floor = util.groundY(body)
	local at = V(body.Position.X, floor + 0.1, body.Position.Z)
	local anchor = newAnchor(C(at))
	local list = {}
	for i = 1, count do
		list[i] = newRing(anchor)
	end
	local pool, lace = Energia.peca(anchor, "plano", "redemoinho"), Energia.peca(anchor, "plano", "rastro_mare")
	local column = { Energia.peca(anchor, "tubo", "correnteza"), Energia.peca(anchor, "tubo", "tubo_mare"), Energia.peca(anchor, "tubo", "tubo_mare") }
	local cups = { Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "coroa", "coroa") }
	local star = Energia.peca(anchor, "plano", "estrela_mare")
	local power = (0.55 + 0.25 * count) * size
	local tall = (5 + 4.5 * count) * size
	local spout = jets(anchor, at, 4 + 2 * count, 1.2 * size, (3.5 + 1.8 * count) * size, 3 * power, BURST)
	local tip = attachment(anchor, at + UP)
	local spray = drops(tip, 0.36, 34 + 12 * count, function(e)
		e.SpreadAngle = Vector2.new(28, 28)
	end)
	local cloud = mist(tip, 4 + 1.5 * count)
	local light = util.newLight(tip, WATER, 20)
	anchor.Parent = workspace
	if old then
		old:Destroy()
	end
	Sons.tocar("jorro" .. math.clamp(count, 1, 3), at)
	local burst = false
	animate(1.3, function(t: number)
		local since = t - BURST
		for i, pair in list do
			local seat = RINGS[i]
			local u = math.clamp((t - 0.03 * (i - 1)) / 0.3, 0, 1)
			local y = floor + (3 + seat[1]) * size + (tall * 0.75 + i) * u * u
			ring(pair, V(at.X, y, at.Z), seat[2] * size * (1 - 0.3 * math.sin(math.min(u * 2, 1) * PI) + 0.7 * u * u), (2.1 + 2 * u) * size, os.clock() * 6 + 9 * u, 1 - smooth((u - 0.6) / 0.4))
		end
		if since > 0 and not burst then
			burst = true
			spray:Emit(40 + 26 * count)
			cloud:Emit(4 + 2 * count)
			wave(at, 5 + 3 * count, 0.7, SPLASH, 0.7)
			shake(character, 0.5 + 0.4 * count)
		end
		local rise = easeOut(since / 0.16)
		local drop = smooth((since - 0.3) / 0.45)
		for i, part in column do -- a coluna sobe de uma vez, afina e se desfaz de baixo para cima
			local high = tall * (1 - 0.06 * i) * rise
			local foot = high * 0.75 * drop
			local wide = ({ 1.9, 2.5, 3.5 })[i] * power * (1 - 0.45 * drop)
			show(part, CFrame.lookAt(at + UP * (high + foot) / 2, at + UP * (high + 1), Vector3.xAxis) * CFrame.Angles(0, 0, t * (9 + 4 * i)), V(wide, wide, math.max(0.1, high - foot)), if since > 0 then ({ 0.92, 0.98, 0.7 })[i] * (1 - smooth((since - 0.34) / 0.4)) else 0)
		end
		crown(cups[1], C(at), 8 * power, 3.8 * power, since, 0.62, 0.8)
		crown(cups[2], C(at) * CFrame.Angles(0, 2, 0), 5 * power, 3.2 * power, since - 0.04, 0.56, 0.65)
		moveJets(spout, t, 0.85)
		flat(pool, at, 4 * t + 10 * t * t, (4.4 + 1.5 * count) * size * (1 + 0.5 * easeOut(since / 0.3)), 0.9 * (1 - smooth((since - 0.35) / 0.5)))
		flat(lace, at + UP * 0.05, 1, 12 * power * (0.6 + 0.4 * easeOut(since / 0.35)), if since > 0 then 0.75 * smooth(since / 0.1) * (1 - smooth((since - 0.35) / 0.7)) else 0)
		face(star, at + UP * 2, 9 * power * easeOut(since / 0.05), 0.5, if since > 0 then 1 - smooth(since / 0.2) else 0)
		light.Brightness = if since < 0 then 0.4 else 0.75 * (1 - smooth(since / 0.6)) -- varios alvos podem jorrar juntos
	end)
	Debris:AddItem(anchor, 2.3)
end

---------------------------------------------------------------- a Helice na voz dele: uma tromba d'agua em volta de quem chama

function Tridente.tromba(root: BasePart)
	local at = V(root.Position.X, util.groundY(root) + 0.1, root.Position.Z)
	local anchor = newAnchor(C(at))
	local layers = { Energia.peca(anchor, "tromba", "correnteza"), Energia.peca(anchor, "tromba", "tubo_mare"), Energia.peca(anchor, "tromba", "fita_mare") }
	local pool, lace = Energia.peca(anchor, "plano", "redemoinho"), Energia.peca(anchor, "plano", "rastro_mare")
	local cups, bands = { Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "coroa", "coroa") }, {}
	for i = 1, 5 do
		bands[i] = Energia.peca(anchor, "arco", "fita_mare")
	end
	local list = jets(anchor, at, 9, 6, 6, 3, 0.04)
	local crest = newAnchor(C(at + UP * 11))
	crest.Size = V(9, 1, 9)
	crest.Parent = anchor
	local spray = drops(crest, 0.32, 20, function(e)
		e.Rate, e.SpreadAngle = 120, Vector2.new(85, 85)
	end)
	local foot = attachment(anchor, at + UP)
	local burst = drops(foot, 0.36, 44)
	local light = util.newLight(foot, WATER, 24)
	anchor.Parent = workspace
	burst:Emit(90)
	wave(at, 13, 0.9, SPLASH, 0.9)
	animate(1.35, function(t: number)
		local up, gone = easeOut(t / 0.3), smooth((t - 0.8) / 0.5)
		for i, part in layers do
			local wide, high = (11.5 + 1.1 * i) * (0.55 + 0.45 * up) * (1 + 0.5 * gone), (13 + 0.4 * i) * up * (1 - 0.25 * gone)
			show(part, C(at + UP * high / 2) * CFrame.Angles(0, t * (9 + 3 * i), 0), V(wide, high, wide), ({ 0.8, 0.95, 0.7 })[i] * smooth(t / 0.06) * (1 - gone))
		end
		flat(pool, at, 8 * t, 9 + 12 * up, 0.9 * smooth(t / 0.06) * (1 - gone))
		flat(lace, at + UP * 0.05, 2 * t, 15 + 9 * easeOut(t / 0.7), 0.8 * smooth((t - 0.1) / 0.15) * (1 - smooth((t - 0.6) / 0.7)))
		crown(cups[1], C(at), 21, 5, t, 0.8, 1)
		crown(cups[2], C(at) * CFrame.Angles(0, 2, 0), 13, 7, t - 0.06, 0.7, 0.9)
		for i, part in bands do
			local u = math.clamp((t - 0.07 * i) / 0.7, 0, 1)
			local wide = (7 + 1.9 * i) * (0.7 + 0.5 * easeOut(u))
			show(part, C(at + UP * (0.6 + 2.3 * i * easeOut(u))) * CFrame.Angles(0.1, t * 12 + i * 1.3, 0.08) * FLIP, V(wide, 2.6, wide), if u > 0 then 0.95 * (1 - smooth((u - 0.5) / 0.5)) else 0)
		end
		moveJets(list, t, 0.8)
		spray.Enabled = t < 0.8
		light.Brightness = 1.1 * smooth(t / 0.1) * (1 - gone)
	end)
	Debris:AddItem(anchor, 2.4)
end

---------------------------------------------------------------- a final: Redemoinho

-- Abertura: do pe do cabo sai uma crista que corre pelo chao, abrindo jatos dos dois lados. Alcance e velocidade iguais a Combate.
function Tridente.lancar(root: BasePart): () -> ()
	local look = (root.CFrame.LookVector * FLAT).Unit
	local side = look:Cross(UP)
	local start = V(root.Position.X, util.groundY(root) + 0.1, root.Position.Z) + look * 2
	local anchor = newAnchor(C(start))
	local crest = { billow(anchor), billow(anchor) }
	local posts = {}
	for i = 1, 7 do
		local spot = start + look * 5 * i
		posts[i] = { far = 5 * i, lace = Energia.peca(anchor, "plano", "rastro_mare"), at = spot, turn = rnd(0, TAU), seen = nil :: number?, list = { newJet(anchor, spot + side * 2, side * 2, rnd(4, 6), 0), newJet(anchor, spot - side * 2, side * -2, rnd(4, 6), 0.03) } }
	end
	local stomp, pool = Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "plano", "redemoinho")
	local nose = newAnchor(C(start))
	nose.Size = V(5, 0.5, 0.5)
	nose.Parent = anchor
	local spray = drops(nose, 0.32, 26, function(e)
		e.Rate = 260
	end)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(1.5, function(t: number)
		now = t
		local far = math.min(36, 80 * math.min(t, stopped or 9))
		if far >= 36 and not stopped then
			stopped = t
		end
		local fall = if stopped then smooth((t - stopped) / 0.35) else 0
		for i, layers in crest do -- a da frente e uma menor atras, como a barbatana e o rastro
			local at = start + look * math.max(0, far - 4.5 * (i - 1) + 2 * fall)
			local high = (5.6 - 1.8 * i) * easeOut(t / 0.1) * (1 - 0.8 * fall)
			for k, part in layers do
				show(part, CFrame.lookAlong(at + UP * (high * 0.46 - 0.1), look) * CFrame.Angles(-0.12 - 0.3 * fall, 0, 0), V(8.4 - 2 * i, high * (1 + 0.02 * k), 5.4 * (1 + 0.5 * fall)), 0.95 * (1 - smooth((fall - 0.2) / 0.8)))
			end
		end
		nose.CFrame = CFrame.lookAlong(start + look * far + UP * 2.4, look)
		spray.Enabled = not stopped
		for _, p in posts do
			if not p.seen and far >= p.far then
				p.seen = t
			end
			local age = if p.seen then t - p.seen else -1
			moveJets(p.list, age, 0.6)
			flat(p.lace, p.at + UP * 0.002 * p.far, p.turn, 7.5 * (0.6 + 0.4 * easeOut(age / 0.25)), if age > 0 then 0.8 * smooth(age / 0.08) * (1 - smooth((age - 0.3) / 0.6)) else 0)
		end
		crown(stomp, C(start), 8, 3.6, t, 0.5, 1)
		flat(pool, start, 7 * t, 4 + 6 * easeOut(t / 0.3), 0.85 * (1 - smooth((t - 0.3) / 0.5)))
	end)
	Debris:AddItem(anchor, 2.6)
	return function()
		stopped = stopped or now
	end
end

-- segundos da cena, iguais aos da animacao Redemoinho e dos planos em Cena
local FAR, LIFT, DRAW, FULL, RIDE, HANG, DIVE, HIT, SHUT = 12, 0.95, 1.3, 1.95, 2.3, 3.66, 4.2, 4.4, 5
local WALLS, EDGE, TALL = 10, 20.5, 22 -- ondas em volta, raio do mar e altura da tromba

local active: { [Model]: () -> () } = {}
function Tridente.mar(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local torso = character:FindFirstChild("Torso") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local ground = V(root.Position.X, util.groundY(root), root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local spot = stage * V(0, 0, -FAR)
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder
	-- o mar: o disco que gira no chao, a espuma por cima dele e as ondas em pe na beirada
	local sea, eye = Energia.peca(anchor, "plano", "redemoinho"), Energia.peca(anchor, "plano", "redemoinho")
	local lace = {}
	for i = 1, 6 do
		lace[i] = { part = Energia.peca(anchor, "plano", "rastro_mare"), a = i / 6 * TAU + rnd(-0.3, 0.3), r = if i == 6 then 0 else rnd(7, 12), size = rnd(15, 20), turn = rnd(0, TAU) }
	end
	local walls = {}
	for i = 1, WALLS do
		walls[i] = { layers = billow(anchor), a = i / WALLS * TAU, high = 9.6 + 1.3 * math.sin(i * 2.4), late = 0.03 * (i % 3) }
	end
	local spin = { Energia.peca(anchor, "tromba", "correnteza"), Energia.peca(anchor, "tromba", "tubo_mare"), Energia.peca(anchor, "tromba", "fita_mare") }
	local skirt = Energia.peca(anchor, "coroa", "coroa")
	-- a esteira de quem corre pela tromba: a onda debaixo dos pes e as fitas que ela deixa
	local board, wake = billow(anchor), {}
	for i = 1, 4 do
		wake[i] = { part = Energia.peca(anchor, "arco", "fita_mare"), a = 0, y = 0, wide = 1, born = -9 }
	end
	local held = { newRing(anchor), newRing(anchor), newRing(anchor) } -- a agua que segura o alvo no alto
	local rays = {} -- luz do sol entrando pelo olho
	for i = 1, 7 do
		local a = i / 7 * TAU
		local s = util.newStreak(anchor, rgb(214, 255, 250), rgb(90, 220, 220))
		s.beam.Width0, s.beam.Width1 = 1.4, rnd(2.6, 5)
		rays[i] = { s = s, top = V(math.cos(a) * 1.5, TALL + 12, math.sin(a) * 1.5), foot = V(math.cos(a) * rnd(3, 7), 0, math.sin(a) * rnd(3, 7)), phase = rnd(0, TAU) }
	end
	local lances = {}
	for i = 1, 3 do
		lances[i] = { lit = Energia.peca(anchor, "tubo", "tubo_mare"), spike = Energia.peca(anchor, "plano", "risco_mare") }
	end
	-- a batida e o mar que se fecha
	local star, splash = Energia.peca(anchor, "plano", "estrela_mare"), Energia.peca(anchor, "plano", "estouro_mare")
	local cups = {}
	for i = 1, 4 do
		cups[i] = Energia.peca(anchor, "coroa", "coroa")
	end
	local column = { Energia.peca(anchor, "tubo", "correnteza"), Energia.peca(anchor, "tubo", "tubo_mare"), Energia.peca(anchor, "tubo", "tubo_mare") }
	local pins, spouts = jets(anchor, spot, 8, 1.5, 8, 3), jets(anchor, spot, 9, 5, 15, 7)
	for _, j in jets(anchor, spot, 6, 2, 22, 3, 0.05) do
		table.insert(spouts, j)
	end

	local air = newAnchor(C(spot + UP * 14))
	air.Size = V(26, 18, 26)
	air.Parent = anchor
	local rain = drops(air, 0.3, 7, function(e) -- as gotas que param no ar
		e.SpreadAngle, e.Lifetime = Vector2.new(180, 180), NumberRange.new(1.1, 1.7)
	end)
	local crest = newAnchor(C(spot + UP * TALL * 0.9))
	crest.Size = V(12, 1, 12)
	crest.Parent = anchor
	local spray = drops(crest, 0.34, 22, function(e)
		e.SpreadAngle = Vector2.new(85, 85)
	end)
	local foot = attachment(anchor, spot + UP)
	local burst = drops(foot, 0.42, 62, function(e)
		e.SpreadAngle = Vector2.new(50, 50)
	end)
	local cloud = mist(foot, 11)
	local heels = attachment(anchor, ground)
	local foam = drops(heels, 0.3, 20)
	local core = newAnchor(C(spot + UP * 5))
	core.Parent = anchor
	local light, lamp = util.newLight(core, WATER, 34), util.newLight(crest, rgb(170, 246, 240), 46)
	local shape = Instance.new("Highlight") -- o alvo continua a vista dentro da agua
	shape.FillColor, shape.OutlineColor, shape.FillTransparency, shape.OutlineTransparency, shape.DepthMode = DEEP, FOAM, 1, 1, Enum.HighlightDepthMode.Occluded
	if victim then
		shape.Adornee = victim.Parent :: Model
	end
	shape.Parent = folder
	local tone = Instance.new("ColorCorrectionEffect")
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
			tone:Destroy()
			folder:Destroy()
			active[character] = nil
		end
	end
	local turned, laid, last = 0, 0, 0
	local before, heading = torso.Position, look
	animate(9, function(t: number)
		if finished then
			return
		end
		local step = t - last
		now, last = t, t
		local since = if struck then t - struck else 0
		if since > 2.3 or (not struck and t > SHUT + 2) then
			finish()
			return
		end
		-- la no alto o tempo quase para: as ondas, a tromba e as gotas
		local hush = smooth((t - HANG) / 0.1) * (1 - smooth((t - DIVE) / 0.06))
		local pace = 1 - 0.94 * hush
		turned += step * pace
		rain.TimeScale, spray.TimeScale = pace, pace
		local seen = if victim and victim.Parent then victim.Position else spot + UP * 3
		local tip = if weapon and weapon.Parent then weapon.CFrame * V(0, 0, -TIP) else torso.Position
		local gone = smooth((since - 1.2) / 0.9)

		-- 1. o chao vira mar e gira
		local open = easeOut((t - 0.08) / 0.75)
		local wide = 2 * (EDGE + 3) * open * (1 + 0.25 * easeOut(since / 0.5))
		flat(sea, spot + UP * 0.1, turned * 2.6, wide, smooth(t / 0.12) * (1 - gone))
		flat(eye, spot + UP * 0.16, turned * 5.4, wide * 0.52, 0.9 * smooth(t / 0.12) * (1 - smooth(since / 0.2)))
		if once("abre", t > 0.1) then
			wave(spot, 14, 0.9, SPLASH, 0.9)
		end
		for i, l in lace do
			local a = l.a - turned * 1.3
			local at = spot + V(math.cos(a), 0, math.sin(a)) * l.r * (1 + 0.5 * easeOut(since / 0.5))
			flat(l.part, at + UP * (0.2 + 0.012 * i), l.turn - a, l.size * open * (1 + 0.3 * easeOut(since / 0.6)), 0.55 * open * (1 - gone) + (if struck then 0.4 * (1 - smooth((since - 0.5) / 1.5)) else 0))
		end

		-- 2. o tridente puxa o mar para cima; no fim ele se fecha, e depois volta para fora
		local shut = math.clamp((t - HIT - 0.12) / (SHUT - HIT - 0.12), 0, 1) ^ 2.2
		for _, w in walls do
			local up = easeOut((t - DRAW - w.late) / (FULL - DRAW))
			local a = w.a - turned * 0.55
			local dir = V(math.cos(a), 0, math.sin(a))
			local high = w.high * up * (1 + 0.05 * math.sin(turned * 5 + w.a * 3)) * (1 + 0.45 * shut)
			local far = EDGE * (1.18 - 0.18 * up) * (1 - 0.8 * shut)
			local lean, alpha, facing = 0.3 - 0.35 * up - 0.3 * shut, if t > DRAW + w.late then smooth(up / 0.2) else 0, -dir
			if struck then -- a agua que bateu no meio corre de volta, baixa e larga
				local run = easeOut(since / 1.1)
				far, high, facing = 4 + 25 * run, w.high * (1.1 - 0.95 * run), dir
				lean, alpha = -0.2 - 0.25 * run, 1 - smooth((run - 0.45) / 0.5)
			end
			local arc = math.clamp(far * TAU / WALLS * 2.1, 8, 28) -- cada onda entra na vizinha: uma parede so, e nao picos
			local frame = CFrame.lookAlong(spot + dir * far + UP * (high * 0.47 - 0.2), facing) * CFrame.Angles(lean, 0, 0)
			for k, part in w.layers do
				show(part, frame * C(0, 0.06 * k, -0.16 * (k - 1)), V(arc, -- os fios e a espuma na frente do corpo, para aparecerem de baixo
					 high * (1 + 0.02 * k), high * 0.8), ({ 0.97, 0.95, 0.6 })[k] * alpha)
			end
		end
		if once("ergue", t > DRAW) then
			foam:Emit(50)
			rain.Rate = 46
		end

		-- 3. a tromba sobe com o alvo dentro
		local tall = TALL * easeOut((t - LIFT) / (FULL - LIFT + 0.2)) * (1 - 0.9 * smooth((t - DIVE - 0.1) / 0.34))
		local slack = smooth((t - HANG) / 0.5)
		for i, part in spin do
			local broad = (14.5 + 1.2 * i) * (0.45 + 0.55 * easeOut((t - LIFT) / 0.9)) * (1 + 0.25 * slack + 0.9 * smooth((t - DIVE - 0.05) / 0.3))
			show(part, C(spot + UP * tall / 2) * CFrame.Angles(0, turned * (6 + 2.4 * i), 0), V(broad, math.max(tall, 0.1), broad), ({ 0.72, 0.95, 0.6 })[i] * smooth((t - LIFT) / 0.15) * (1 - 0.55 * slack) * (1 - smooth((t - HIT + 0.06) / 0.16)))
		end
		show(skirt, C(spot + UP * 1.6) * CFrame.Angles(0, turned * 4, 0), V(11, 3.4 + 0.5 * math.sin(t * 9), 11), 0.9 * smooth((t - LIFT) / 0.3) * (1 - smooth((t - HIT + 0.1) / 0.1)))
		crest.Position = spot + UP * tall * 0.86
		spray.Rate = if t > FULL and t < HANG then 150 else 0
		local hold = smooth((t - LIFT) / 0.2) * (1 - smooth((t - HIT) / 0.12))
		for i, pair in held do
			ring(pair, seen + UP * (i * 1.5 - 3.2), 5.6 - 0.5 * i, 2, turned * (7 + i), hold)
		end
		shape.FillTransparency, shape.OutlineTransparency = 1 - 0.3 * hold, 1 - 0.8 * hold

		-- 4. ele corre em volta dela, com uma onda debaixo dos pes
		local at = torso.Position
		local out = (at - spot) * FLAT
		if (at - before).Magnitude > 0.02 then
			heading = (at - before).Unit
		end
		before = at
		local angle = math.atan2(out.Z, out.X)
		local riding = if out.Magnitude > 1 then smooth((t - RIDE) / 0.1) * (1 - smooth((t - 3.56) / 0.12)) else 0
		local level = if riding > 0 then CFrame.lookAlong(at - UP * 2.8 - out.Unit * 0.6, heading) else stage
		for k, part in board do
			show(part, level * CFrame.Angles(0.1, 0, 0) * C(0, -0.3, -0.12 * (k - 1)), V(8.5, 2.8 + 0.1 * k, 6), ({ 0.8, 0.95, 0.9 })[k] * riding)
		end
		heels.WorldPosition = at - UP * 2.6
		foam.Rate = if riding > 0 then 200 else 0
		if riding > 0 and t - laid > 0.24 then -- uma fita nova a cada quarto de volta, que continua girando onde ele passou
			laid = t
			local w = table.remove(wake, 1) :: any
			w.born = t
			table.insert(wake, w)
		end
		for _, w in wake do
			local age = t - w.born
			if age < 0.24 and riding > 0 then
				w.a, w.y, w.wide = angle, at.Y - 2.2, 2 * out.Magnitude + 2.6
			else
				w.a -= 2.5 * step * pace
			end
			local size = w.wide + 1.5 * age -- a ponta cheia do arco fica em 4.4 rad
			show(w.part, C(spot.X, w.y, spot.Z) * CFrame.Angles(0, -w.a - 4.4, 0) * FLIP, V(size, 4.6, size), if age >= 0 and age < 1 then 0.98 * (1 - smooth((age - 0.3) / 0.6)) else 0)
		end

		-- 5. o silencio la em cima: luz entrando pelo olho
		local sun = smooth((t - 2.9) / 0.7) * (1 - smooth((t - HIT) / 0.2))
		for _, r in rays do
			r.s.a.WorldPosition, r.s.b.WorldPosition = spot + r.top, spot + r.foot
			local glow = sun * (0.07 + 0.04 * math.sin(t * 2.2 + r.phase))
			util.fadeTo(r.s.beam, glow * 1.5, glow * 0.5)
		end
		if once("gotas", t > HANG - 0.5) then
			rain:Emit(110)
		end
		if once("para", t > HANG) then
			rain.Rate = 0
		end

		-- 6. o mergulho e os tres dentes no fundo
		local dive = smooth((t - DIVE - 0.02) / 0.05) * (1 - smooth((t - HIT - 0.04) / 0.16))
		local top = spot + UP * (TALL + 2)
		for i, l in lances do
			local off = stage:VectorToWorldSpace(V((i - 2) * 1.5, 0, 0))
			local a, b = top + off * 2.2, tip + off * 0.6
			show(l.lit, CFrame.lookAt((a + b) / 2, b + look * 0.01) * CFrame.Angles(0, 0, t * 22 + i), V(1.7, 1.7, math.max(0.1, (b - a).Magnitude)), dive)
			Corte.agulha(l.spike, a, b - UP, 1.6, dive)
		end
		local hit = t - HIT
		if once("crava", hit > 0) then
			burst:Emit(80)
			cloud:Emit(6)
			wave(spot, 13, 0.7, SPLASH, 1)
			cena.cracks(spot + UP * 0.2, 9, "temporal", 0.08, 0.5)
		end
		local flash = if struck then since else hit
		face(star, nearer(spot + UP * 2, 3), (if struck then 46 else 24) * easeOut(flash / 0.06), 0.3, if hit > 0 then 1 - smooth(flash / 0.3) else 0)
		face(splash, nearer(spot + UP * (if struck then 6 else 2), 2), (if struck then 30 else 14) * easeOut(flash / 0.16), 1.2, if hit > 0 then 0.85 * (1 - smooth((flash - 0.03) / 0.32)) else 0)
		moveJets(pins, hit, 0.6)
		if not struck then
			crown(cups[1], C(spot), 11, 4.6, hit, 0.6, 1)
			crown(cups[2], C(spot), 7, 4.4, hit - 0.04, 0.5, 0.8)
		else
			-- 7. o mar se fecha: tudo sobe de uma vez
			crown(cups[1], C(spot), 38, 13, since, 1.15, 1)
			crown(cups[2], C(spot) * CFrame.Angles(0, 1, 0), 28, 15, since - 0.03, 1.1, 0.9)
			crown(cups[3], C(spot) * CFrame.Angles(0, 2, 0), 19, 15, since - 0.06, 1.05, 0.85)
			crown(cups[4], C(spot) * CFrame.Angles(0, 3, 0), 52, 7, since - 0.12, 1.2, 0.9)
			moveJets(spouts, since, 1.35)
			local rise, fall = easeOut(since / 0.2), smooth((since - 0.45) / 0.6)
			for i, part in column do
				local high = (31 - 2 * i) * rise
				local lift = high * 0.7 * fall
				local thick = ({ 6, 8, 11 })[i] * (1 - 0.5 * fall)
				show(part, CFrame.lookAt(spot + UP * (high + lift) / 2, spot + UP * (high + 1), look) * CFrame.Angles(0, 0, t * (7 + 4 * i)), V(thick, thick, math.max(0.1, high - lift)), ({ 0.95, 0.98, 0.75 })[i] * (1 - smooth((since - 0.5) / 0.55)))
			end
		end

		-- luz e cor: cada vez mais fundo, ate o mar se fechar
		core.Position = if t < DIVE then seen else spot + UP * 4
		light.Brightness = math.max(0.5 * open * (1 - gone), if hit > 0 then 1.5 * math.exp(-7 * hit) else 0, if struck then 2.3 * math.exp(-3.5 * since) else 0)
		lamp.Brightness = 0.9 * sun
		local deep = smooth((t - 0.1) / 0.7) * (1 - smooth((since - 0.1) / 0.6))
		local under = smooth((t - HIT - 0.1) / 0.45) * (if struck then 1 - smooth(since / 0.1) else 1)
		tone.Brightness = -0.03 * deep + 0.05 * hush - 0.12 * under + (if hit > 0 then 0.16 * math.exp(-11 * hit) else 0) + (if struck then 0.26 * math.exp(-5 * since) else 0)
		tone.Contrast, tone.Saturation = 0.1 * deep + 0.1 * hush, 0.06 * deep - 0.45 * hush
		tone.TintColor = WHITE:Lerp(rgb(206, 240, 246), deep):Lerp(rgb(120, 196, 214), under)
	end)
	active[character] = function()
		if not struck then
			struck = now
			burst:Emit(200)
			cloud:Emit(26)
			wave(spot, 30, 1.3, SPLASH, 1.1)
			air.CFrame, air.Size = C(spot + UP * 22), V(40, 1, 40)
			rain.Speed, rain.Rate = NumberRange.new(2, 9), 190 -- o que subiu cai como chuva
			task.delay(1.1, function()
				rain.Rate = 0
			end)
		end
	end
	return finish
end
function Tridente.fechar(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

return Tridente
