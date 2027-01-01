--!strict
-- VFX do necromante ligados a cova: a alma que rasteja, as maos de osso que prendem o alvo (MaosDaCova) e o Cortejo,
-- a final: caixao, marcha dos mortos e o Colosso que crava o caixao no chao.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mira = require(ReplicatedStorage:WaitForChild("Mira") :: ModuleScript) :: any
local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local Cova = {}

local BONE, OLD_BONE = Color3.fromRGB(226, 219, 196), Color3.fromRGB(190, 180, 158)
local SOUL = Color3.fromRGB(90, 255, 150)
local WOOD, DARK_WOOD, IRON = Color3.fromRGB(150, 104, 74), Color3.fromRGB(116, 78, 58), Color3.fromRGB(120, 122, 140) -- claras: a cena escurece
local FLAT = Vector3.new(1, 0, 1)

local function piece(parent: Instance, size: Vector3, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = size, color, if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = parent
	return p
end

local function rows(t: number, from: number, to: number): number
	return smooth((t - from) / (to - from))
end

-- Braco de osso de `from` ate `to`, com mao. grip: 0 = aberta, 1 = fechada. size 0 esconde.
local function newArm(parent: Instance, size: number): (Vector3, Vector3, number, number) -> ()
	local shafts = { piece(parent, Vector3.one, BONE), piece(parent, Vector3.one, OLD_BONE) }
	local wrist, palm = piece(parent, Vector3.one, SOUL, true), piece(parent, Vector3.one, BONE)
	local fingers = {}
	for i = 1, 8 do
		fingers[i] = piece(parent, Vector3.one, if i % 2 == 0 then OLD_BONE else BONE)
	end
	return function(from, to, grip, alpha)
		local dir = to - from
		local length = math.max(dir.Magnitude, 0.1)
		local cf = CFrame.lookAt(from, from + (if dir.Magnitude > 0.05 then dir else Vector3.yAxis), if math.abs(dir.Unit.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis)
		local hidden = 1 - alpha
		for i, shaft in shafts do
			shaft.Size = Vector3.new(0.2, 0.2, length) * Vector3.new(size, size, 1)
			shaft.CFrame, shaft.Transparency = cf * CFrame.new((i - 1.5) * 0.3 * size, 0, -length / 2), hidden
		end
		wrist.Size, wrist.CFrame, wrist.Transparency = Vector3.new(0.4, 0.26, 0.2) * size, cf * CFrame.new(0, 0, -length), hidden
		local hand = cf * CFrame.new(0, 0, -length - 0.32 * size)
		palm.Size, palm.CFrame, palm.Transparency = Vector3.new(0.72, 0.24, 0.55) * size, hand, hidden
		for i = 1, 4 do
			local thumb = i == 4
			local root = hand * (if thumb then CFrame.new(0.4 * size, 0, 0.1 * size) * CFrame.Angles(0, -0.9, 0) else CFrame.new((i - 2) * 0.26 * size, 0, -0.27 * size))
			local first = root * CFrame.Angles(-1.1 * grip - 0.1, 0, 0) * CFrame.new(0, 0, -0.2 * size)
			local second = first * CFrame.new(0, 0, -0.2 * size) * CFrame.Angles(-1.2 * grip - 0.1, 0, 0) * CFrame.new(0, 0, -0.17 * size)
			local a, b = fingers[i * 2 - 1], fingers[i * 2]
			a.Size, b.Size = Vector3.new(0.17, 0.17, 0.42) * size, Vector3.new(0.14, 0.14, 0.38) * size
			a.CFrame, b.CFrame, a.Transparency, b.Transparency = first, second, hidden, hidden
		end
	end
end

-- A alma rasteja pelo chao ate o alvo da mira (ou ate o fim do alcance), levantando terra. Devolve a funcao que a para.
local function crawl(root: BasePart, reach: number, speed: number, size: number): () -> ()
	local target: BasePart? = Mira.alvo(root, reach)
	local way = (if target then target.Position - root.Position else root.CFrame.LookVector) * FLAT
	local look = if way.Magnitude > 0.1 then way.Unit else root.CFrame.LookVector
	local from = Vector3.new(root.Position.X, util.groundY(root), root.Position.Z)
	local side = look:Cross(Vector3.yAxis)
	local anchor = newAnchor(CFrame.new(from))
	local dark, glow, star = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_alma"), Energia.peca(anchor, "plano", "estrela_alma")
	local tails = { Energia.raio(anchor, "sombra"), Energia.raio(anchor, "alma"), Energia.raio(anchor, "alma") }
	local clods = {}
	for i = 1, math.floor(reach / 0.9) do
		local clod = util.rock(anchor)
		clod.Size *= size
		clod.Transparency = 1
		clods[i] = { part = clod, far = i * 0.9 + 1, side = rnd(-0.8, 0.8) * size, high = rnd(0.5, 1.6) * size, turn = CFrame.Angles(rnd(0, 6), rnd(0, 6), 0) }
	end
	local light = util.newLight(anchor, SOUL, 14)
	anchor.Parent = workspace
	local function spot(far: number): Vector3
		return from + look * far + side * math.sin(far * 0.9) * 0.9 * size
	end
	local stopped: number? = nil
	local total = reach / speed + 0.8
	local far = 0
	animate(total, function(t)
		if not stopped then
			far = math.min(reach, 1 + t * speed)
			local gap = if target and target.Parent then ((target.Position - from) * FLAT):Dot(look) - far else 9
			if far >= reach or gap < 1 then
				stopped = t
			end
		end
		local since = if stopped then t - stopped else 0
		local live = 1 - smooth(since / 0.3)
		local at = spot(far) + Vector3.yAxis * (0.7 * size + 2 * easeOut(since / 0.3))
		anchor.Position = at
		face(dark, at, 3.6 * size, t * 9, 0.8 * live)
		face(glow, at, 2.6 * size * (1 + since * 4), -t * 11, live)
		face(star, at, 3 * size, t * 6, 0.9 * live)
		for i, tail in tails do
			local back = spot(math.max(far - 2.5 - i * 1.6, 0)) + Vector3.yAxis * 0.25
			if (back - at).Magnitude > 0.2 then
				Energia.esticar(tail, at, back, (2.6 - 0.5 * i) * size, 0.9 * live)
			end
		end
		for _, clod in clods do
			local u = (far - clod.far) / speed + since
			if u > 0 and clod.far <= far then
				local up = math.sin(math.min(u / 0.35, 1) * math.pi * 0.85) * clod.high
				clod.part.CFrame = CFrame.new(spot(clod.far) + side * clod.side + Vector3.yAxis * (up - 0.15)) * clod.turn
				clod.part.Transparency = smooth((u - 0.3) / 0.3)
			end
		end
		light.Brightness = 1.6 * live
	end)
	task.delay(total + 0.05, anchor.Destroy, anchor)
	return function()
		if not stopped then
			stopped = math.max(0, (far - 1) / speed)
		end
	end
end

-- Os mesmos alcances e velocidades de Combate.
function Cova.rasteiro(root: BasePart)
	crawl(root, 34, 75, 0.8)
end
function Cova.alma(root: BasePart): () -> ()
	Ataques.soltarAlma(root.Parent, 1.2)
	return crawl(root, 34, 60, 1.35)
end

-- Seis maos saem da terra e agarram pernas, bracos e cintura, ate o atributo "Travado" sumir.
function Cova.maos(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local floor = util.groundY(body)
	local anchor = newAnchor(CFrame.new(body.Position.X, floor, body.Position.Z))
	local hands = {}
	for i, row in { { 0.6, -1.9, 0.9 }, { -0.6, -1.9, 0.9 }, { 1.5, -0.3, 1.25 }, { -1.5, -0.3, 1.25 }, { 0.5, 0.1, 1.1 }, { -0.4, -1.2, 1 } } do
		local angle = ({ 0.5, 2.6, -0.3, 3.5, -1.3, 1.6 })[i]
		hands[i] = { move = newArm(anchor, row[3]), grab = Vector3.new(row[1], row[2], 0), root = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (1.7 + 0.5 * row[3]), late = (i - 1) * 0.035, phase = i * 1.7 }
	end
	local mound = {}
	for i = 1, 20 do
		local clod = util.rock(anchor)
		clod.Size *= 1.5
		local owner = hands[(i - 1) % 6 + 1]
		mound[i] = { part = clod, at = owner.root + Vector3.new(rnd(-0.7, 0.7), 0, rnd(-0.7, 0.7)), turn = CFrame.Angles(rnd(0, 6), rnd(0, 6), 0), late = owner.late }
	end
	local halo, mist = Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "estouro_alma")
	local light = util.newLight(anchor, SOUL, 13)
	anchor.Parent = workspace
	Ataques.pancada(anchor.Position + Vector3.yAxis * 0.1, 4, "alma")
	local LIMIT, SINK = 12, 0.55
	local freeAt: number? = nil
	local finished = false
	animate(LIMIT, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or not model:GetAttribute("Travado") or t > LIMIT - 1) then
			freeAt = t
		end
		local since = if freeAt then t - freeAt else 0
		if since > SINK then
			finished = true
			anchor:Destroy()
			return
		end
		if not freeAt then
			anchor.Position = Vector3.new(body.Position.X, floor, body.Position.Z)
		end
		local center = anchor.Position
		local sink = smooth(since / SINK)
		local pull = math.sin(t * 21) * math.max(0, math.sin(t * 2.6)) * 0.12
		for _, hand in hands do
			local rise = easeOut((t - hand.late) / 0.22) * (1 - sink)
			local from = center + hand.root - Vector3.yAxis * (0.5 + 2.5 * sink)
			local goal = body.CFrame * hand.grab
			local open = center + hand.root * 1.15 + Vector3.yAxis * (2.2 + math.sin(t * 9 + hand.phase) * 0.3)
			-- primeiro sobem abertas, depois fecham no corpo; ao soltar abrem e afundam
			local close = rows(t, 0.12 + hand.late, 0.3 + hand.late) * (1 - smooth(since / 0.15))
			local tip = from:Lerp(open:Lerp(goal, close) + Vector3.new(0, pull, 0), math.max(rise, 0.02))
			local dir = tip - from
			hand.move(from, tip - dir.Unit * math.min(0.45, dir.Magnitude * 0.3), 0.15 + 0.75 * close, 1)
		end
		for _, clod in mound do
			local up = easeOut((t - clod.late) / 0.15) * (1 - sink)
			clod.part.CFrame = CFrame.new(center + clod.at + Vector3.yAxis * (0.35 * up - 0.3)) * clod.turn
		end
		local live = smooth(t / 0.15) * (1 - sink)
		show(halo, CFrame.new(center + Vector3.yAxis * 0.12) * CFrame.Angles(math.pi / 2, 0, t * 0.8), Vector3.new(8, 8, 0.05), 0.55 * live)
		face(mist, center + Vector3.yAxis * 0.8, 5.5, t, 0.35 * live)
		light.Brightness = (1.2 + 0.3 * math.sin(t * 7)) * live
	end)
end

-- Cortejo ---------------------------------------------------------------------

-- segundos desde o acerto; o golpe sai em 4.7, igual a Combate, Habilidades e a animacao
local RISE, SHUT, SINK, MARCH, TAKE, TOP, SLAM = 0.1, 0.93, 1.05, 1.3, 3.1, 3.9, 4.7
local STAGE = 12 -- distancia do jogador ate onde o caixao e cravado
local LYING, CARRIED = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, Vector3.xAxis, Vector3.yAxis), 6.3 -- deitado, pe para tras, tampa para cima

local cache: { [string]: Animation } = {}
local function load(model: Model, name: string): AnimationTrack
	local animation = cache[name]
	if not animation then
		animation = Instance.new("Animation")
		animation.AnimationId = KeyframeSequenceProvider:RegisterKeyframeSequence(ReplicatedStorage.Animacoes:WaitForChild(name) :: KeyframeSequence)
		cache[name] = animation
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	return animator:LoadAnimation(animation)
end

-- Esqueleto de cena: sem fisica, so neste cliente.
local function actor(kind: string, parent: Instance, armed: boolean): (Model, BasePart)
	local model = ReplicatedStorage.InvocadosModelos[kind]:Clone() :: Model
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide, item.CanQuery, item.CanTouch = false, false, false
			if not armed and item:GetAttribute("Parte") == "Espada" then
				item:Destroy()
			end
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	;(model:FindFirstChildOfClass("Humanoid") :: Humanoid).EvaluateStateMachine = false
	model.Parent = parent
	return model, root
end

local function halfWidth(y: number): number
	return if y > 1.5 then 1.75 - (y - 1.5) / 1.8 * 0.75 else 1.05 + (y + 3.3) / 4.8 * 0.7
end

-- Caixao de tabuas, 6.6 de altura; o eixo Y vai do pe a cabeca e a tampa fica em +Z.
-- Devolve (posicao, abertura da tampa, transparencia, posicao da tampa solta).
local function newCoffin(parent: Instance): (CFrame, number, number, CFrame?) -> ()
	local box, lid = {}, {}
	local function add(list: any, size: Vector3, at: CFrame, color: Color3, neon: boolean?)
		local p = piece(parent, size, color, neon)
		if not neon then
			p.Material = if color == IRON then Enum.Material.Metal else Enum.Material.WoodPlanks
		end
		table.insert(list, { part = p, at = at })
	end
	for i = 0, 10 do
		local y = -3 + i * 0.6
		local wide = halfWidth(y) * 2
		local tint = if i % 2 == 0 then WOOD else DARK_WOOD
		add(box, Vector3.new(wide, 0.57, 0.18), CFrame.new(0, y, -0.9), tint)
		add(lid, Vector3.new(wide + 0.15, 0.57, 0.2), CFrame.new(0, y, 1), tint)
	end
	for _, s in { -1, 1 } do
		for _, seg in { { Vector2.new(1.05, -3.3), Vector2.new(1.75, 1.5) }, { Vector2.new(1.75, 1.5), Vector2.new(1, 3.3) } } do
			local a, b = seg[1], seg[2]
			local mid, d = (a + b) / 2, b - a
			local side = CFrame.new(s * mid.X, mid.Y, 0) * CFrame.Angles(0, 0, -s * math.atan2(d.X, d.Y))
			add(box, Vector3.new(0.2, d.Magnitude + 0.1, 1.9), side, WOOD)
			add(box, Vector3.new(0.1, d.Magnitude - 0.3, 0.1), side * CFrame.new(s * 0.1, 0, 0.55), SOUL, true) -- a alma vaza pelas frestas
			add(box, Vector3.new(0.08, d.Magnitude + 0.1, 0.3), side * CFrame.new(s * 0.1, 0, -0.6), IRON)
		end
		add(box, Vector3.new(2, 0.2, 1.9), CFrame.new(0, s * 3.3, 0), DARK_WOOD)
		add(box, Vector3.new(1.4, 0.1, 0.1), CFrame.new(0, s * 3.38, 0.55), SOUL, true)
	end
	for _, y in { -2.2, 2 } do
		add(lid, Vector3.new(halfWidth(y) * 2 + 0.3, 0.22, 0.3), CFrame.new(0, y, 1.02), IRON)
	end
	-- caveira e frestas acesas na tampa
	add(lid, Vector3.new(0.95, 0.8, 0.3), CFrame.new(0, 1, 1.15), BONE)
	add(lid, Vector3.new(0.6, 0.35, 0.28), CFrame.new(0, 0.48, 1.13), BONE)
	add(lid, Vector3.new(0.22, 0.24, 0.1), CFrame.new(0.22, 1, 1.3), SOUL, true)
	add(lid, Vector3.new(0.22, 0.24, 0.1), CFrame.new(-0.22, 1, 1.3), SOUL, true)
	add(lid, Vector3.new(0.14, 2, 0.1), CFrame.new(0, -1, 1.1), SOUL, true)
	return function(cf, open, hidden, loose)
		for _, p in box do
			p.part.CFrame, p.part.Transparency = cf * p.at, hidden
		end
		local hinge = loose or cf * CFrame.new(-1.6, 0, 0.9) * CFrame.Angles(0, -open, 0) * CFrame.new(1.6, 0, -0.9)
		for _, p in lid do
			p.part.CFrame, p.part.Transparency = hinge * p.at, hidden
		end
	end
end

local function setHidden(model: Model, value: number)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			(item :: any).LocalTransparencyModifier = value
		end
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, gui in if playerGui then playerGui:GetChildren() else {} do
		if gui:IsA("BillboardGui") and gui.Adornee and gui.Adornee:IsDescendantOf(model) then -- barra de vida
			gui.Enabled = value == 0
		end
	end
end

local active: { [Model]: { slam: () -> () } } = {}

function Cova.cortejo(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local seen = if victim then victim.Position else root.Position + root.CFrame.LookVector * STAGE
	local way = (seen - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local floor = util.groundY(root)
	local stage = CFrame.lookAt(Vector3.new(root.Position.X, floor, root.Position.Z), Vector3.new(root.Position.X, floor, root.Position.Z) + look)
	local grave = stage.Rotation + Vector3.new(seen.X, floor, seen.Z) + look * 1.7

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(grave)
	anchor.Parent = folder
	local place = newCoffin(folder)
	place(grave * CFrame.new(0, -8, 0), 2.4, 0)
	local arms = {}
	for i = 1, 4 do
		arms[i] = newArm(folder, 1.15)
	end
	local spirals = {}
	for i = 1, 3 do
		spirals[i] = { dark = Energia.peca(anchor, "plano", "estouro_sombra"), glow = Energia.peca(anchor, "plano", "estouro_alma") }
	end
	local column = { Energia.peca(anchor, "tubo", "tubo_sombra"), Energia.peca(anchor, "tubo", "tubo_alma"), Energia.peca(anchor, "tubo", "tubo_alma") }
	local flare = Energia.peca(anchor, "plano", "estrela_alma")
	local ghosts = {}
	for i = 1, 9 do
		ghosts[i] = { head = Energia.peca(anchor, "plano", "estouro_alma"), tail = Energia.raio(anchor, "alma"), angle = i * 2.4, late = i * 0.05, wide = rnd(1.5, 4.5) }
	end
	local light = util.newLight(anchor, SOUL, 26)
	folder.Parent = workspace
	Ataques.pancada(grave.Position + Vector3.yAxis * 0.1, 5, "alma")

	local hidden: { Model } = {}
	local owner = Players:GetPlayerFromCharacter(character)
	local function reveal()
		for _, model in hidden do
			setHidden(model, 0)
		end
		table.clear(hidden)
	end

	-- seis carregam, o Colosso espera enterrado
	local bearers, brute, bruteRoot = {}, nil :: Model?, nil :: BasePart?
	local crush: AnimationTrack? = nil
	local finished, buried, taken, gone = false, false, false, false
	local slammed: number? = nil
	local clock = 0
	local function finish()
		if not finished then
			finished = true
			reveal()
			active[character] = nil
			folder:Destroy()
		end
	end
	local function spawnActors()
		for i = 1, 6 do
			local model, body = actor("Guerreiro", folder, false)
			local walk = load(model, "GuerreiroAndar")
			walk:Play(0)
			walk:AdjustSpeed(1.05)
			walk.TimePosition = (i % 2) * 0.39
			load(model, "PorteCaixao"):Play(0)
			bearers[i] = { root = body, model = model, x = (math.ceil(i / 2) - 2) * 2.35, z = if i % 2 == 0 then 1.3 else -1.3 }
		end
		local model, body = actor("Colosso", folder, true)
		load(model, "ColossoParado"):Play(0)
		crush = load(model, "ColossoCrava")
		brute, bruteRoot = model, body
	end
	spawnActors()
	-- para quem ve a cena, os esqueletos de verdade saem do quadro ate o golpe
	local minions = workspace:FindFirstChild("Invocados")
	for _, model in if minions and owner == Players.LocalPlayer then minions:GetChildren() else {} do
		if model:IsA("Model") then
			table.insert(hidden, model)
			setHidden(model, 1)
		end
	end

	local mark = stage * CFrame.new(0, 0, -STAGE)
	local back = CFrame.Angles(0, math.pi, 0)
	local upright = mark * CFrame.new(0, 3.05, 0)
	local knocks = { 1.62, 1.95, 2.3, 2.5, 2.92, 3.5, 4.1 }
	local LIMIT = 9
	animate(LIMIT, function(t)
		if finished then
			return
		end
		clock = t
		local since = if slammed then t - slammed else 0
		if since > 2.6 or (not slammed and t > SLAM + 2) or t > LIMIT - 0.1 then
			finish()
			return
		end
		-- batidas de quem esta la dentro
		local jolt = 0
		for _, at in knocks do
			if t > at then
				jolt += math.exp(-14 * (t - at)) * math.sin((t - at) * 60)
			end
		end
		local cf: CFrame
		if t < MARCH then
			local up = easeOut((t - RISE) / 0.3)
			local down = rows(t, SINK, MARCH - 0.02)
			cf = grave * CFrame.new(0, 3.35 - 7.6 * (1 - up) - 8 * down, 0) * CFrame.Angles(0, 0, 0.03 * math.sin(t * 40) * (1 - up))
			local shut = math.clamp((t - 0.76) / (SHUT - 0.76), 0, 1) ^ 2
			place(cf, 2.4 * (1 - shut), 0)
			-- a alma sobe em espiral pelas pernas
			local body = if victim and victim.Parent and t < SHUT then victim.Position else cf.Position
			for i, s in spirals do
				local a = t * 13 + i * math.pi * 2 / 3
				local p = body + Vector3.new(math.cos(a) * 1.7, -2.6 + 5 * smooth(t / 0.6) - i * 0.3, math.sin(a) * 1.7)
				local live = smooth(t / 0.08) * (1 - rows(t, 0.55, 0.85))
				face(s.dark, p, 2.4, t * 8, 0.8 * live)
				face(s.glow, p, 1.7, -t * 8, live)
			end
			for i, move in arms do
				local s, high = if i % 2 == 0 then 1 else -1, if i <= 2 then 1.4 else -0.9
				local from = cf * Vector3.new(s * 1.2, high, -0.7)
				local wild = cf * Vector3.new(s * 2.3, high + 0.8 + math.sin(t * 20 + i) * 0.3, 2.4)
				local grab = body + cf:VectorToWorldSpace(Vector3.new(s * 0.9, high * 0.6, 0.55))
				local out = rows(t, 0.26 + i * 0.03, 0.42 + i * 0.03)
				local tip = from:Lerp(wild:Lerp(grab, rows(t, 0.4, 0.54)), math.max(0.03, out))
				move(from, tip, 0.9 * rows(t, 0.42, 0.54), if out > 0 and t < SHUT then 1 else 0)
			end
			if t > SHUT and not buried then
				buried = true
				for _, model in CollectionService:GetTagged("Alvo") do
					if owner and model:GetAttribute("Preso") == owner.UserId then
						table.insert(hidden, model)
						setHidden(model, 1)
					end
				end
			end
		elseif t < TAKE then
			local x = -13 * (1 - (t - MARCH) / (TAKE - MARCH))
			local bob = math.abs(math.sin((t - MARCH) * math.pi / 0.37)) * 0.18
			cf = stage * CFrame.new(x, CARRIED + bob + 0.12 * jolt, -STAGE) * LYING * CFrame.Angles(0, 0.06 * jolt, 0.05 * math.sin(t * 8.5))
			place(cf, 0.16 * math.abs(jolt), 0)
		elseif not slammed then
			local start, top = stage * CFrame.new(0, CARRIED, -STAGE) * LYING, stage * CFrame.new(0, 12.3, -STAGE - 4.5) * LYING
			if t < SLAM - 0.24 then
				cf = start:Lerp(top, rows(t, TAKE + 0.1, TOP)) * CFrame.new(0, 0, 0.12 * jolt) * CFrame.Angles(0, 0.05 * math.sin(t * 30) * rows(t, TOP, SLAM), 0)
			else
				local u = math.clamp((t - SLAM + 0.24) / 0.24, 0, 1)
				cf = top:Lerp(upright, u * u)
			end
			place(cf, 0.14 * math.abs(jolt), 0)
		else
			cf = upright * CFrame.new(0, -5 * smooth((since - 1.3) / 1), 0) * CFrame.Angles(0.05 * math.sin(since * 40) * math.exp(-7 * since), 0, 0)
			-- a tampa voa girando
			local fly = upright * CFrame.new(1.5 * since, 24 * since - 22 * since * since, 9 * since) * CFrame.Angles(-7 * since, 2 * since, 3 * since)
			place(cf, 0, smooth((since - 1) / 0.9), fly)
		end
		anchor.CFrame = CFrame.new(cf.Position)

		for _, b in bearers do
			local x = -13 * (1 - math.clamp((t - MARCH) / (TAKE - MARCH), 0, 1)) + b.x
			local sink = if t < MARCH then 12 else 9 * rows(t, TAKE + 0.2, TAKE + 0.85)
			if t > TAKE + 0.9 and b.model.Parent then
				b.model:Destroy()
			elseif b.model.Parent then
				b.root.CFrame = stage * CFrame.new(x, 3 - sink, -STAGE + b.z) * CFrame.Angles(0, -math.pi / 2, 0)
			end
		end
		if bruteRoot and brute and not gone then
			local up = easeOut((t - 2.45) / 0.6)
			bruteRoot.CFrame = mark * CFrame.new(0, 5.1 - 14 * (1 - up), -5.2) * back
			if t > TAKE and crush and not taken then
				taken = true
				crush:Play(0.1)
			end
			if since > 0.45 then -- cedo, para nao tapar a queda do alvo
				gone = true
				Ataques.desfazer(brute, bruteRoot.Position, 1.7)
				brute:Destroy()
			end
		end
		-- coluna de almas
		local burst = if slammed then 1 - smooth((since - 0.5) / 0.7) else 0
		local tall = 30 * easeOut(since / 0.25) + 0.1
		for i, part in column do
			local wide = (9 - 2 * i) * (1 - 0.5 * smooth(since / 1.2))
			show(part, mark * CFrame.new(0, tall / 2, 0) * CFrame.Angles(math.pi / 2, 0, since * 11 * (2 - i) + i), Vector3.new(wide, wide, tall), 0.85 * burst)
		end
		face(flare, mark.Position + Vector3.yAxis * 3, 16 * easeOut(since / 0.2), since * 3, if slammed then 1 - smooth(since / 0.4) else 0)
		for _, g in ghosts do
			local u = (since - g.late) / 1.3
			local function at(v: number): Vector3
				local a = g.angle + v * 7
				return mark.Position + Vector3.new(math.cos(a) * g.wide * (0.4 + v), 1 + 21 * v, math.sin(a) * g.wide * (0.4 + v))
			end
			local live = if slammed and u > 0 and u < 1 then smooth(u / 0.1) * (1 - smooth((u - 0.6) / 0.4)) else 0
			u = math.clamp(u, 0, 1)
			face(g.head, at(u), 2.2, t * 7, live)
			Energia.esticar(g.tail, at(u), at(math.max(0, u - 0.12)) - Vector3.yAxis * 0.1, 1.5, 0.9 * live)
		end
		light.Brightness = if slammed then 4 * burst else 1.2 + 0.4 * math.sin(t * 9)
	end)

	active[character] = {
		slam = function()
			if finished or slammed then
				return
			end
			slammed = clock
			reveal()
			Ataques.pancada(mark.Position + Vector3.yAxis * 0.1, 14, "alma")
		end,
	}
	return finish
end

function Cova.cravar(root: BasePart)
	local scene = active[root.Parent :: Model]
	if scene then
		scene.slam()
	end
end

return Cova
