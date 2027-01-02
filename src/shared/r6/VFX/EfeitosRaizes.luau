--!strict
-- Espinheiro: a raiz que corre pelo chao ate quem bateu na pessoa, as espirais de espinho que se enrolam nele (Travado = "Raizes") com uma rosa
-- no peito, e as flores que nascem em volta da pessoa enquanto ela se cura. As raizes saem da terra girando como um parafuso, entao parecem
-- crescer; no fim murcham e voltam pelo mesmo caminho. Pecas em ReplicatedStorage.PecasRaizes (ModelosRaizes). Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local util = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local pecas = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local piece = (require(script.Parent:WaitForChild("EfeitosGelo") :: ModuleScript) :: any).util.piece
local newAnchor, animate, easeOut, smooth = util.newAnchor, util.animate, util.easeOut, util.smooth
local emitter, veil, wave = cena.emitter, cena.veil, cena.wave
local rnd, groundY, show = pecas.rnd, pecas.groundY, pecas.show

local V, C, A, rgb, TAU, UP, FLAT = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.pi * 2, Vector3.yAxis, Vector3.new(1, 0, 1)
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local SAP, GOLD, DUST = rgb(168, 255, 74), rgb(255, 226, 120), rgb(132, 108, 82)
local WHITE, DEAD = Color3.new(1, 1, 1), rgb(96, 78, 66)

local HIGH, TURNS = 4.7, 1.3 -- iguais a ALTURA e VOLTAS de ModelosRaizes

local Raizes = {}

-- A malha so e carregada quando a primeira copia aparece, e o alvo ficava preso por nada durante um segundo. Uma copia invisivel de cada peca
-- fica sempre em cena, longe de tudo, desde que alguem veste a armadura (ArmadurasVisual chama).
local ready = false
function Raizes.preparar()
	local source = ReplicatedStorage:FindFirstChild("PecasRaizes")
	if ready or not source then
		return
	end
	ready = true
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "RaizesVivas", workspace
	local function keep(item: Instance)
		if item:IsA("MeshPart") then
			local p = item:Clone()
			p:ClearAllChildren()
			p.Anchored, p.CastShadow, p.Transparency, p.Size, p.CFrame = true, false, 1, Vector3.one * 0.05, CFrame.new(0, -400, 0)
			p.Parent = folder
		end
	end
	source.DescendantAdded:Connect(keep) -- o servidor pode ainda estar fazendo as pecas
	for _, item in source:GetDescendants() do
		keep(item)
	end
end

-- passa do ponto e volta: 0 a 1
local function spring(x: number): number
	if x <= 0 then
		return 0
	end
	return 1 - math.exp(-6.5 * x) * math.cos(x * 7.5)
end
-- o chao debaixo de um ponto, sem contar os personagens
local function newFloor(low: number): (Vector3) -> Vector3
	local params = RaycastParams.new()
	local skip: { Instance } = CollectionService:GetTagged("Alvo")
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, skip
	return function(at: Vector3): Vector3
		local hit = workspace:Raycast(V(at.X, low + 4, at.Z), V(0, -10, 0), params)
		return V(at.X, if hit then hit.Position.Y else low, at.Z)
	end
end
local function dust(parent: Instance, size: number, count: number)
	local e = emitter(parent, SMOKE, { DUST, rgb(86, 72, 58) }, function(e)
		e.Size, e.Transparency = NumberSequence.new(size * 0.45, size), veil(0.5)
		e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.6, 1.2), NumberRange.new(4, 11), 3.4, V(0, 1.5, 0)
		e.SpreadAngle, e.LightInfluence = Vector2.new(180, 30), 0.8
	end)
	e:Emit(count)
end
local function motes(parent: Instance, set: ((ParticleEmitter) -> ())?): ParticleEmitter
	return emitter(parent, SPARK, { GOLD, SAP }, function(e)
		e.LightEmission, e.Brightness = 1, 2
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.32, 0.12), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.8, 1.6), NumberRange.new(1, 4), 1.4, V(0, 2.4, 0)
		if set then
			set(e)
		end
	end)
end

-- Coisas que voam de um ponto: folhas e petalas planam; torroes caem e quicam.
type Throw = { nomes: { string }, quantos: number, tamanho: number, fora: number, cima: number, pesa: number, freio: number, vida: number, largo: number? }
local function joga(at: Vector3, floor: number, o: Throw)
	local folder = newAnchor(C(at))
	local list = {}
	for i = 1, o.quantos do
		local a, out = rnd(0, TAU), rnd(0.3, 1)
		list[i] = {
			put = piece(folder, o.nomes[i % #o.nomes + 1]), size = o.tamanho * rnd(0.6, 1.25), phase = rnd(0, TAU), life = o.vida * rnd(0.65, 1),
			at = at + V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * (o.largo or 0.5), v = V(math.cos(a) * o.fora * out, o.cima * rnd(0.5, 1.2), math.sin(a) * o.fora * out),
			turn = A(rnd(0, 6), rnd(0, 6), 0), spin = V(rnd(-8, 8), rnd(-5, 5), rnd(-8, 8)),
		}
	end
	folder.Parent = workspace
	local last = 0
	local light = o.pesa < 20
	animate(o.vida, function(t: number)
		local dt = math.min(t - last, 0.05)
		last = t
		local slow = math.exp(-o.freio * dt)
		for _, c in list do
			local sway = if light then V(math.sin(t * 4.2 + c.phase), 0, math.cos(t * 3.6 + c.phase)) * 5 * dt else Vector3.zero
			c.v = V(c.v.X * slow, c.v.Y * (if light then slow else 1) - o.pesa * dt, c.v.Z * slow) + sway
			c.at += c.v * dt
			if c.at.Y < floor + 0.08 and c.v.Y < 0 then
				c.at, c.v, c.spin = V(c.at.X, floor + 0.08, c.at.Z), if light then Vector3.zero else c.v * V(0.5, -0.3, 0.5), c.spin * 0.3
			end
			c.turn *= A(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt)
			local small = 1 - smooth((t / c.life - 0.72) / 0.28)
			c.put(C(c.at) * c.turn.Rotation, math.max(c.size * small, 0.02), if small > 0.02 then 1 else 0)
		end
	end)
	Debris:AddItem(folder, o.vida + 0.1)
end
local function folhas(at: Vector3, floor: number, count: number, out: number, up: number, petals: boolean?)
	joga(at, floor, { nomes = if petals then { "petalaRosa", "petalaRosa", "folha" } else { "folha", "folha", "petalaRosa" }, quantos = count, tamanho = 1.15, fora = out, cima = up, pesa = 7, freio = 1.9, vida = 2, largo = 0.8 })
end
local function torroes(at: Vector3, floor: number, count: number, size: number)
	joga(at, floor, { nomes = { "torrao" }, quantos = count, tamanho = size, fora = 11, cima = 17, pesa = 52, freio = 1.2, vida = 1 })
end

-- a raiz sai dos pes da pessoa e corre ate o alvo, entrando e saindo da terra
function Raizes.corre(_character: Model, root: BasePart, at: Vector3)
	local low = groundY(root)
	local floor = newFloor(low)
	local feet = V(root.Position.X, low, root.Position.Z)
	local way = (at - feet) * FLAT
	local far = way.Magnitude
	local look = if far > 0.5 then way.Unit else root.CFrame.LookVector
	local side = look:Cross(UP)
	local anchor = newAnchor(C(feet + UP * 0.5))
	local arches = {}
	local count = math.clamp(math.floor((far - 1.4) / 2.7), 1, 6)
	for i = 1, count do
		local along = 1.6 + (far - 3.2) * (i - 0.5) / count
		local spot = floor(feet + look * along + side * 0.5 * math.sin(i * 2.2))
		arches[i] = { put = piece(anchor, "lombo"), at = spot, turn = rnd(-0.24, 0.24) + (if i % 2 == 0 then math.pi else 0), size = rnd(0.78, 1) * (if count < 2 then 0.8 else 1), when = 0.03 * (i - 1), dusted = false }
	end
	anchor.Parent = workspace
	Sons.tocar("raizCorre", feet)
	folhas(root.Position, low, 12, 12, 9)
	local lamp = pecas.newLight(anchor, SAP, 10)
	local frame = CFrame.lookAlong(Vector3.zero, look)
	animate(1.5, function(t: number)
		for i, arch in arches do
			local age = t - arch.when
			local sink = smooth((age - 0.62 - 0.05 * i) / 0.5)
			local up = spring(age / 0.26) * (1 - sink)
			arch.put(C(arch.at - UP * (1.5 * sink + 0.1)) * frame * A(0, arch.turn, 0), V(0.8 + 0.2 * math.min(up, 1), math.max(up, 0.03), 1) * arch.size, if age > 0 and sink < 1 then 1 else 0)
			if age > 0 and not arch.dusted then
				arch.dusted = true
				local spot = newAnchor(C(arch.at + UP * 0.3))
				spot.Parent = workspace
				dust(spot, 2.6, 5)
				torroes(arch.at + UP * 0.3, arch.at.Y, 4, 0.34)
				Debris:AddItem(spot, 1.4)
			end
		end
		lamp.Brightness = 0.5 * math.exp(-4 * t)
	end)
	Debris:AddItem(anchor, 1.6)
end

-- o alvo preso: dura enquanto o atributo Travado for "Raizes"
function Raizes.prender(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local k = model:GetScale()
	local floor = groundY(body)
	local foot = V(body.Position.X, floor, body.Position.Z)
	local anchor = newAnchor(C(foot + UP * 0.5))
	local camera = workspace.CurrentCamera
	local toward = if camera then (camera.CFrame.Position - foot) * FLAT else Vector3.zAxis
	toward = if toward.Magnitude > 0.1 then toward.Unit else Vector3.zAxis
	local view = math.atan2(toward.X, toward.Z) -- a rosa abre do lado de quem olha
	local BLOOM = 0.62 -- em que altura da primeira espiral ela nasce
	local strands = {}
	for i, q in { { "espiral1", view - BLOOM * TURNS * TAU, 0.1, 1 }, { "espiral2", view - BLOOM * TURNS * TAU + 2.2, 0.15, 0.92 }, { "espiral2", view - BLOOM * TURNS * TAU + 4.3, 0.19, 0.72 } } do
		strands[i] = { put = piece(anchor, q[1] :: string), turn = q[2] :: number, when = q[3] :: number, high = q[4] :: number }
	end
	local claws = {}
	for i = 1, 5 do
		claws[i] = { put = piece(anchor, "garra"), turn = view + 0.6 + i / 5 * TAU + rnd(-0.2, 0.2), when = 0.05 + 0.025 * i, size = rnd(0.62, 0.86), out = rnd(2.5, 2.9) }
	end
	local web, rose = piece(anchor, "teia"), piece(anchor, "rosa")
	local parts: { BasePart } = {}
	for _, p in anchor:GetDescendants() do
		if p:IsA("MeshPart") then
			table.insert(parts, p)
		end
	end
	anchor.Parent = workspace
	dust(anchor, 4 * k, 16)
	torroes(foot + UP * 0.3, floor, 12, 0.5 * k)
	wave(foot, 6.5 * k, 0.7, DUST, 0.6)
	local pollen = motes(anchor, function(e)
		e.Speed = NumberRange.new(2, 6)
	end)
	pollen.Rate = 20
	local lamp = pecas.newLight(anchor, SAP, 8 * k)
	Sons.tocar("raizSobe", foot)

	local web_turn = rnd(0, TAU)
	local freeAt: number?, bloomed, finished = nil, false, false
	animate(12, function(t: number)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Raizes" or t > 11) then
			freeAt = t
			pollen.Enabled = false
			Sons.tocar("raizSolta", foot)
			folhas(foot + UP * 2.6 * k, floor, 16, 9, 8, true)
			dust(anchor, 3 * k, 8)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.95 then
			finished = true
			anchor:Destroy()
			return
		end
		if since > 0 then -- murcha
			local tint = WHITE:Lerp(DEAD, smooth(since / 0.3))
			for _, p in parts do
				p.Color = tint
			end
		end
		-- aperta quando termina de subir, e depois range com a forca de quem esta preso
		local squeeze = 1 + 0.26 * (1 - smooth((t - 0.34) / 0.16)) + 0.012 * math.sin(t * 19) * math.clamp(math.sin(t * 3.1), 0, 1)
		local back = smooth((since - 0.12) / 0.75) ^ 1.6
		for i, s in strands do
			local under = math.max(1 - easeOut((t - s.when) / 0.34), back)
			local wide = (squeeze + 0.3 * back) * (1 + 0.05 * (i - 1))
			s.put(C(foot - UP * under * (HIGH + 0.3) * s.high * k) * A(0, s.turn - under * TURNS * TAU, 0), V(wide, s.high, wide) * k, if t > s.when and under < 1 then 1 else 0)
		end
		for _, c in claws do
			local up = spring((t - c.when) / 0.3) * (1 - back)
			local lean = 0.5 * (1 - smooth((t - 0.3) / 0.2)) -- abertas, e fecham junto do aperto
			c.put(C(foot) * A(0, c.turn, 0) * C(0, -0.2 - 1.5 * back, c.out * k) * A(lean, 0, 0), V(1, math.max(up, 0.03), 1) * c.size * k, if t > c.when and back < 1 then 1 else 0)
		end
		local spread = easeOut(t / 0.3)
		web(C(foot + UP * (0.06 - 0.5 * back)) * A(0, web_turn, 0), V(spread, 1, spread) * 0.95 * k, if back < 1 then 1 else 0)
		-- a rosa abre no peito
		local open = spring((t - 0.46) / 0.34) * (1 - smooth(since / 0.25))
		if open > 0 and not bloomed then
			bloomed = true
			local at = Instance.new("Attachment")
			at.Parent = anchor
			at.WorldPosition = foot + UP * BLOOM * HIGH * k + toward * 1.9 * k
			motes(at, function(e)
				e.Speed, e.Drag = NumberRange.new(5, 12), 4
			end):Emit(26)
		end
		local size = math.max(open, 0.02) * 1.15 * k
		rose(CFrame.lookAlong(foot + UP * (BLOOM * HIGH * k + 0.03 * math.sin(t * 5)) + toward * 1.9 * squeeze * k, toward + UP * 0.2) * A(0, 0, 0.4 * (1 - open)), size, if open > 0.02 then 1 else 0)
		lamp.Brightness = (0.4 + 0.12 * math.sin(t * 6)) * smooth(t / 0.3) * (1 - smooth(since / 0.5))
	end)
end

-- a cura: a cada segundo nascem flores em volta dos pes, que murcham sozinhas; `first` = ela acabou de comecar
function Raizes.floresce(_character: Model, root: BasePart, first: boolean)
	local low = groundY(root)
	local floor = newFloor(low)
	local anchor = newAnchor(C(root.Position.X, low + 0.5, root.Position.Z))
	local sprouts = {}
	local from = rnd(0, TAU)
	local count = if first then 7 else 4
	for i = 1, count do
		local a, far = from + i / count * TAU + rnd(-0.4, 0.4), rnd(1.3, 3.5)
		sprouts[i] = { put = piece(anchor, if i % 2 == 0 then "broto2" else "broto1"), at = floor(root.Position + V(math.cos(a), 0, math.sin(a)) * far), turn = rnd(0, TAU), size = rnd(1.1, 1.7), when = rnd(0, 0.35), phase = rnd(0, TAU) }
	end
	anchor.Parent = workspace
	local shine = motes(root, function(e)
		e.Lifetime, e.Speed, e.SpreadAngle, e.EmissionDirection = NumberRange.new(0.8, 1.5), NumberRange.new(0.5, 2), Vector2.new(180, 180), Enum.NormalId.Top
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Volume
		e.Acceleration = V(0, 4, 0)
	end)
	shine.Rate = 24
	task.delay(0.9, function()
		shine.Rate = 0
	end)
	Debris:AddItem(shine, 2.6)
	local lamp = pecas.newLight(anchor, SAP, 10)
	local ribbons = {}
	if first then -- duas fitas de seiva sobem em volta do corpo
		for i = 1, 2 do
			ribbons[i] = Energia.peca(anchor, "arco", "fita_seiva")
		end
		folhas(root.Position, low, 12, 7, 9, true)
		Sons.tocar("floresce", root)
	end
	animate(2.9, function(t: number)
		for _, s in sprouts do
			local age = t - s.when
			local gone = smooth((age - 1.7) / 0.7)
			local up = spring(age / 0.42) * (1 - gone)
			s.put(C(s.at - UP * 0.04) * A(0.09 * math.sin(t * 2.6 + s.phase) + 0.9 * gone, s.turn, 0.07 * math.cos(t * 2.2 + s.phase)), V(0.5 + 0.5 * math.min(up, 1), math.max(up, 0.03), 0.5 + 0.5 * math.min(up, 1)) * s.size, if age > 0 and gone < 1 then 1 else 0)
		end
		for i, ribbon in ribbons do
			local u = math.clamp((t - 0.14 * (i - 1)) / 1.1, 0, 1)
			local wide = 5.4 - 1.2 * u
			show(ribbon, C(root.Position.X, low + 0.6 + 5 * u, root.Position.Z) * A(0.12, i * 3.1 - 7.5 * u, 0), V(wide, 2.6, wide), math.sin(u * math.pi) ^ 0.6 * 0.85)
		end
		lamp.Brightness = 0.4 * smooth(t / 0.3) * (1 - smooth((t - 0.7) / 0.9))
	end)
	Debris:AddItem(anchor, 3)
end

return Raizes
