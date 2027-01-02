--!strict
-- VFX do Fogareu, o espadao de brasa. golpe: o rastro de fogo de cada passo do combo. queima, alastra e brancaEstoura: o poder "brasa" (modulo
-- Poderes do servidor). Rastilho: a ponta risca o chao como um fosforo, a faisca corre e a linha toda entra em erupcao. Fogueira: a espada
-- cravada vira o meio de uma fogueira gigante. Braseiro: um carvao arremessado e as costelas de ferro que fecham em volta do alvo.
-- Girandola: tres voltas que soltam faisca como roda de fogos e o salto. Todo o fogo e malha (VFX.Fogo), nunca imagem.
-- A final, Dia em Chamas, fica em EfeitosDia. Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local Fogo = require(script.Parent:WaitForChild("Fogo") :: ModuleScript) :: any
local chao = (require(script.Parent:WaitForChild("EfeitosLua") :: ModuleScript) :: any).util
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local Fogareu: { [string]: any } = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local HOT, ORANGE, LAVA, SOOT = Color3.fromRGB(255, 196, 120), Color3.fromRGB(255, 104, 32), Color3.fromRGB(244, 78, 14), Color3.fromRGB(44, 34, 34)
local IRON, CHAR = Color3.fromRGB(58, 50, 54), Color3.fromRGB(112, 90, 82)
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local random = Random.new()

-- ferramentas -------------------------------------------------------------------

-- fagulhas miudas que caem
local function embers(parent: Instance, rate: number, speed: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Brightness = SPARK, ColorSequence.new(HOT, ORANGE), 1, 0, 2.4
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2, 0.1), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.5, 1.3), NumberRange.new(speed * 0.3, speed), Vector2.new(180, 180)
	e.Drag, e.Acceleration, e.Rate, e.Enabled, e.Parent = 1.4, V(0, -13, 0), rate, false, parent
	return e
end
local function soot(parent: Instance, count: number, size: number, speed: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightInfluence = SMOKE, ColorSequence.new(Color3.fromRGB(92, 62, 54), Color3.fromRGB(34, 27, 29)), 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, size * 1.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.78), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.7, 1.3), NumberRange.new(speed * 0.4, speed), 3, Vector2.new(80, 80)
	e.Rotation, e.RotSpeed, e.Rate, e.Parent = NumberRange.new(0, 360), NumberRange.new(-40, 40), 0, parent
	e:Emit(count)
	task.delay(1.5, e.Destroy, e)
end
local function lookOf(root: BasePart): Vector3
	return (root.CFrame.LookVector * FLAT).Unit
end
local function heatOf(character: Instance?): number
	return (character and character:GetAttribute("Calor") or 0) :: number
end
-- o fogo que fica entre a camera e quem luta encolhe, para nao tapar a cena
local function clear(at: Vector3, center: Vector3): number
	local camera = workspace.CurrentCamera
	local out = (at - center) * FLAT
	if not camera or out.Magnitude < 0.5 then
		return 1
	end
	local eye = (camera.CFrame.Position - center) * FLAT
	return if eye.Magnitude < 0.5 then 1 else 1 - 0.72 * smooth((out.Unit:Dot(eye.Unit) - 0.05) / 0.5)
end

-- uma chama com hora para nascer e morrer; burn(lista, t) desenha todas
type Flame = { draw: any, at: Vector3, wide: number, tall: number, late: number, life: number, lean: Vector3?, phase: number }
local function flame(parent: Instance, at: Vector3, wide: number, tall: number, late: number, life: number, thin: boolean?, lean: Vector3?): Flame
	return { draw = Fogo.chama(parent, false, thin), at = at, wide = wide, tall = tall, late = late, life = life, lean = lean, phase = rnd(0, TAU) }
end
local function burn(list: { Flame }, t: number, trim: ((Vector3) -> number)?)
	for _, f in list do
		local s = t - f.late
		if s <= 0 or s >= f.life then
			f.draw(f.at, 0, 0, 0)
		else
			local up = easeOut(s / 0.12) * (1 - 0.7 * smooth((s / f.life - 0.25) / 0.7)) * (if trim then trim(f.at) else 1)
			f.draw(f.at, f.wide * (0.6 + 0.4 * up), f.tall * up * (1 + 0.14 * math.sin(t * 21 + f.phase)), 1 - smooth((s / f.life - 0.62) / 0.38), f.lean)
		end
	end
end

-- O fogo que corre pela lamina: nasce ao longo do fio e fica para tras quando ela corta. draw(forca de 0 a 1, t)
local function bladeFire(character: Model, parent: Instance, count: number): (number, number) -> ()
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local list = {}
	for i = 1, count do
		list[i] = { draw = Fogo.chama(parent, false, i % 2 == 0), f = (i - 0.4) / count, last = nil :: Vector3?, v = Vector3.zero, phase = rnd(0, TAU) }
	end
	local before = 0
	return function(power, t)
		local dt = math.clamp(t - before, 1 / 240, 0.1)
		before = t
		local from, to = weapon and weapon:GetAttribute("FioA") :: Vector3?, weapon and weapon:GetAttribute("FioB") :: Vector3?
		if not weapon or not weapon.Parent or not from or not to then
			for _, f in list do
				f.draw(Vector3.zero, 0, 0, 0)
			end
			return
		end
		local edge = -weapon.CFrame.YVector
		for _, f in list do
			local at = weapon.CFrame * from:Lerp(to, f.f)
			f.v = f.v:Lerp((at - (f.last or at)) / dt, 1 - math.exp(-20 * dt))
			f.last = at
			local wind = f.v * 0.07
			wind = if wind.Magnitude > 3 then wind.Unit * 3 else wind
			local tall = (0.9 + 1.7 * power) * (0.8 + 0.4 * f.f) * (1 + 0.16 * math.sin(t * 19 + f.phase)) * (1 + 0.22 * wind.Magnitude)
			f.draw(at - edge * 0.25, 0.4 + 0.45 * power, tall, power, UP + edge * 0.3 - wind)
		end
	end
end

-- labaredas que vem de longe e entram na espada. draw(t, forca, para onde)
local function gatherFire(parent: Instance, count: number, center: Vector3, low: number, radius: number): (number, number, Vector3) -> ()
	local list = {}
	for i = 1, count do
		local a = i / count * TAU + rnd(-0.3, 0.3)
		list[i] = { draw = Fogo.lingua(parent, false, true), from = V(center.X + math.cos(a) * radius * rnd(0.7, 1), low + rnd(0.2, 3), center.Z + math.sin(a) * radius * rnd(0.7, 1)), phase = i * 0.37 % 1 }
	end
	return function(t, power, goal)
		for _, f in list do
			local u = (t * 2.3 + f.phase) % 1
			local bend = UP * 2.2 * math.sin(u * PI)
			local at = f.from:Lerp(goal, u ^ 1.6) + bend
			local way = goal - at
			if way.Magnitude < 0.6 then
				f.draw(C(at), 0, 0, 0)
			else
				f.draw(CFrame.lookAt(at, at - way - bend * 0.2 + V(0.001, 0, 0.002)), 0.42 * math.sin(u * PI) ^ 0.5, math.min(2.4, way.Magnitude) * math.sin(u * PI), if power > 0.05 then power else 0)
			end
		end
	end
end

-- meia-lua de fogo que viaja: put(quadro olhando para onde ela vai, tamanho, giro, brilho)
local function moon(parent: Instance): (CFrame, number, number, number) -> ()
	local parts = { Energia.peca(parent, "talhoCurtoE", "rasgo0_breu"), Energia.peca(parent, "talhoCurtoE", "rasgo0_brasa"), Energia.peca(parent, "talhoCurtoE", "rasgo0_selo") }
	local tongues = {}
	for i = 1, 5 do
		tongues[i] = { draw = Fogo.chama(parent, false, true), a = (i - 3) * 0.42, phase = rnd(0, TAU) }
	end
	local spread = Energia.TALHO_CURTO / 2 + PI / 2
	return function(at, size, roll, alpha)
		for k, part in parts do
			local s = size * ({ 1, 0.92, 0.7 })[k]
			show(part, at * C(0, 0, s * 0.42) * A(0, 0, roll) * A(0, spread, 0), V(s, s * 0.8, s), ({ 0.6, 0.98, 0.7 })[k] * alpha)
		end
		local plane = at * A(0, 0, roll)
		for _, f in tongues do -- as pontas ardem para tras
			local spot = plane * V(math.sin(f.a) * size * 0.46, 0, size * 0.42 - math.cos(f.a) * size * 0.46)
			f.draw(spot, size * 0.13, size * (0.3 + 0.05 * math.sin(alpha * 40 + f.phase)), alpha, -at.LookVector + UP * 0.25)
		end
	end
end

-- o chao que se parte com o peso da espada: cratera, rachaduras em brasa, clarao e uma coroa de chamas que corre para fora
local function slam(at: Vector3, look: Vector3, k: number)
	Pedras.cratera(at, 4.6 * k, 0.6)
	cena.cracks(at + UP * 0.12, 9 * k, "brasa", 0.12, 0.6)
	cena.wave(at, 9 * k, 0.7, Color3.fromRGB(116, 78, 62), 0.8)
	Fogo.estouro(at + UP * 1.1 * k, 0.72 * k, look * 0.4)
	local anchor = newAnchor(C(at))
	local crown: { Flame } = {}
	local count = math.floor(9 + 4 * k)
	for i = 1, count do
		local a = i / count * TAU + rnd(-0.15, 0.15)
		local dir = V(math.cos(a), 0, math.sin(a))
		crown[i] = flame(anchor, at + dir * rnd(3, 5.4) * k, rnd(1.3, 2) * k, rnd(2, 3.8) * k, rnd(0.02, 0.1), rnd(0.55, 0.95), i % 2 == 0, UP + dir * 0.4)
	end
	local light = util.newLight(anchor, ORANGE, 22 * k)
	local rain = embers(anchor, 0, 26 * k)
	anchor.Position = at + UP * 1.5
	anchor.Parent = workspace
	rain:Emit(math.floor(36 * k))
	soot(anchor, math.floor(7 * k), 3.4 * k, 18)
	animate(1.1, function(t)
		burn(crown, t)
		light.Brightness = 1.1 * (1 - smooth(t / 0.7))
	end)
	task.delay(1.8, anchor.Destroy, anchor)
end

-- os golpes ---------------------------------------------------------------------

-- o encontrao: o ombro estoura em brasas e os pes deixam fogo no chao
local function ram(root: BasePart, look: Vector3, heat: number)
	local low = util.groundY(root)
	local anchor = newAnchor(root.CFrame)
	local steps: { Flame } = {}
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local light = util.newLight(anchor, ORANGE, 16)
	anchor.Parent = workspace
	local last: Vector3? = nil
	local hit = false
	local spot = root.Position
	animate(0.95, function(t)
		if t < 0.3 and root.Parent then
			local at = V(root.Position.X, low, root.Position.Z)
			if not last or (at - last).Magnitude > 1.3 then
				last = at
				for side = -1, 1, 2 do
					local foot = at + look:Cross(UP) * 0.5 * side
					table.insert(steps, flame(anchor, foot, 0.7 + 0.5 * heat, rnd(1, 1.7) * (1 + 0.8 * heat), t, rnd(0.4, 0.6), true, UP - look * 0.5))
				end
			end
		end
		if t > 0.05 and not hit then
			hit = true
			spot = root.Position + look * 2.4 + UP * 0.5
			anchor.Position = spot
			Fogo.estouro(spot, 0.42 + 0.34 * heat, look * 1.3)
			soot(anchor, 5, 2.6, 14)
		end
		burn(steps, t)
		for i, ring in rings do -- o ar empurrado
			local u = math.clamp((t - 0.05 - 0.06 * (i - 1)) / 0.36, 0, 1)
			local wide = (2 + 7 * easeOut(u)) * (1.15 - 0.15 * i)
			show(ring, CFrame.lookAlong(spot + look * 2 * easeOut(u), look) * A(0, 0, i + u), V(wide, wide, 0.05), if u > 0 then 0.75 * (1 - smooth((u - 0.1) / 0.9)) else 0)
		end
		light.Brightness = if hit then 0.9 * (1 - smooth((t - 0.05) / 0.4)) else 0
	end)
	task.delay(1.4, anchor.Destroy, anchor)
end

local ROLL = { 28, 26, 0, 86 } -- o mesmo giro dos cortes em Armas
function Fogareu.golpe(root: BasePart, index: number)
	local character = root.Parent :: Model
	local heat, look = heatOf(character), lookOf(root)
	if index == 3 then
		ram(root, look, heat)
		return
	end
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local anchor = newAnchor(root.CFrame)
	-- linguas que ficam no ar por onde a lamina passou
	local pool = {}
	for i = 1, 9 + math.floor(7 * heat) do
		pool[i] = { draw = Fogo.chama(anchor, false, i % 2 == 0), at = Vector3.zero, born = -9, tall = 1, wide = 1, lean = UP }
	end
	local flakes = Fogo.lascas(anchor, 12)
	local half = if heat >= 0.5 then moon(anchor) else nil -- quente, o corte se solta da lamina
	local light = util.newLight(anchor, ORANGE, 15)
	anchor.Parent = workspace
	local before, last, k = 0, nil :: Vector3?, 0
	local start = root.CFrame
	animate(0.85, function(t)
		local dt = t - before
		before = t
		flakes.anda(dt)
		if t < 0.26 and weapon and weapon.Parent then
			local tip = weapon.CFrame * V(0, -0.6, -6)
			local way = if last then tip - last else Vector3.zero
			last = tip
			if way.Magnitude / math.max(dt, 1 / 240) > 40 then -- parada, no alto do preparo, ela nao larga fogo
				tip = weapon.CFrame * V(0, -0.6, -rnd(3.6, 7))
				k = k % #pool + 1
				local dir = if way.Magnitude > 0.1 then way.Unit else Vector3.zero
				local p = pool[k]
				p.at, p.born, p.tall, p.wide, p.lean = tip, t, rnd(2, 3.2) * (1 + 0.8 * heat), rnd(0.6, 0.9) * (1 + 0.5 * heat), UP * 0.3 - dir -- deitada no caminho do corte
				flakes.solta(tip, dir * rnd(4, 12) + UP * rnd(1, 5), rnd(0.45, 0.9), rnd(0.35, 0.7))
			end
			anchor.Position = tip
		end
		for _, p in pool do
			local s = (t - p.born) / 0.42
			if s < 1 then
				p.draw(p.at + UP * 0.8 * s * s, p.wide * (1 - 0.5 * s), p.tall * easeOut(s / 0.16) * (1 - 0.75 * smooth(s)), 1 - smooth((s - 0.55) / 0.45), p.lean)
			else
				p.draw(p.at, 0, 0, 0)
			end
		end
		if half then
			local u = math.clamp((t - 0.06) / 0.4, 0, 1)
			local at = start.Position + look * (2.5 + (7 + 9 * heat) * easeOut(u)) + UP * (if index == 4 then 1.4 else 0.2)
			half(CFrame.lookAt(at, at + look), (if index == 4 then 9 else 8) + 3 * heat, if index == 2 then PI + math.rad(-ROLL[2]) else math.rad(-ROLL[index]), if u > 0 then smooth(u / 0.12) * (1 - smooth((u - 0.45) / 0.55)) else 0)
		end
		light.Brightness = (0.5 + 0.5 * heat) * (1 - smooth((t - 0.2) / 0.3))
	end)
	task.delay(1, anchor.Destroy, anchor)
	if index == 4 then
		task.delay(0.1, function()
			if root.Parent then
				slam(chao.floorFinder(util.groundY(root))(root.Position + look * 5.6), look, 0.85 + 0.35 * heat)
			end
		end)
	end
end

-- o poder -----------------------------------------------------------------------

-- quem esta pegando fogo: chamas presas ao corpo ate `seconds`; outro golpe so estica o tempo
local burning: { [Model]: { till: number } } = {}
function Fogareu.queima(_character: Model, _root: BasePart, model: Model?, seconds: number)
	local body = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not body then
		return
	end
	local now = burning[model]
	if now then
		now.till = os.clock() + seconds
		return
	end
	local entry = { till = os.clock() + seconds }
	burning[model] = entry
	local size = model:GetScale()
	local anchor = newAnchor(body.CFrame)
	local list = {}
	for i, q in { { V(0, -0.5, 0.45), 1.1, 2.1 }, { V(-0.95, 0.35, 0), 0.75, 1.6 }, { V(0.95, 0.1, 0.1), 0.75, 1.7 }, { V(0, 1.5, 0.15), 0.8, 1.7 }, { V(0.3, -1.9, -0.2), 0.7, 1.3 } } do
		list[i] = { draw = Fogo.chama(anchor, false, i > 2), off = q[1] :: Vector3, wide = q[2] :: number, tall = q[3] :: number, phase = rnd(0, TAU) }
	end
	local flakes = Fogo.lascas(anchor, 6)
	local light = util.newLight(anchor, ORANGE, 11 * size)
	anchor.Parent = workspace
	local start, last, v, nextFlake = os.clock(), body.Position, Vector3.zero, 0
	local link: RBXScriptConnection
	link = RunService.PreRender:Connect(function(dt)
		local t, left = os.clock() - start, entry.till - os.clock()
		if not model.Parent or not body.Parent or left < -0.4 then
			link:Disconnect()
			burning[model] = nil
			anchor:Destroy()
			return
		end
		v = v:Lerp((body.Position - last) / math.max(dt, 1 / 240), 1 - math.exp(-12 * dt))
		last = body.Position
		local wind = v * 0.05
		wind = if wind.Magnitude > 2 then wind.Unit * 2 else wind
		local power = smooth(t / 0.18) * smooth((left + 0.4) / 0.5)
		for _, f in list do
			f.draw(body.CFrame * (f.off * size), f.wide * size, f.tall * size * (1 + 0.2 * math.sin(t * 17 + f.phase)) * (1 + 0.2 * wind.Magnitude), power, UP - wind)
		end
		if t > nextFlake and left > 0 then
			nextFlake = t + 0.16
			flakes.solta(body.CFrame * (V(rnd(-1, 1), rnd(-1, 1.6), rnd(-0.5, 0.5)) * size), UP * rnd(3, 7), rnd(0.5, 0.9), rnd(0.3, 0.5) * size)
		end
		flakes.anda(dt)
		anchor.Position = body.Position
		light.Brightness = (0.45 + 0.12 * math.sin(t * 23)) * power
	end)
end

-- quem caiu em chamas estoura e o fogo pula para os outros
function Fogareu.alastra(_character: Model, _root: BasePart, from: Vector3, models: { Model })
	Fogo.estouro(from, 0.5)
	Sons.tocar("queimaPega", from)
	local anchor = newAnchor(C(from))
	local list = {}
	for i, model in models do
		local body = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if body then
			list[i] = { body = body, tail = Fogo.lingua(anchor, false), high = rnd(2, 4) }
		end
	end
	if next(list) == nil then
		anchor:Destroy()
		return
	end
	anchor.Parent = workspace
	animate(0.42, function(t)
		local u = math.clamp(t / 0.3, 0, 1)
		for _, f in list do
			local function path(x: number): Vector3
				return from:Lerp(f.body.Position, x) + UP * f.high * math.sin(x * PI)
			end
			local at, back = path(u), path(math.max(0, u - 0.22))
			f.tail(CFrame.lookAt(at, back + V(0.001, 0, 0.002)), 1.1, math.max(0.6, (at - back).Magnitude), 1 - smooth((t - 0.3) / 0.1))
		end
	end)
	task.delay(0.6, anchor.Destroy, anchor)
end

-- a lamina branca: o ultimo golpe do combo estoura em volta do alvo
function Fogareu.brancaEstoura(character: Model, _root: BasePart, at: Vector3)
	local ground = chao.floorFinder(at.Y - 3)(at)
	Sons.tocar("brasaBranca", at)
	task.delay(0.1, function()
		slam(ground, lookOf(character:FindFirstChild("HumanoidRootPart") :: BasePart), 1.5)
	end)
	local anchor = newAnchor(C(at))
	local ring: { Flame } = {}
	for i = 1, 16 do
		local a = i / 16 * TAU
		local dir = V(math.cos(a), 0, math.sin(a))
		ring[i] = flame(anchor, ground + dir * 10.5, 2, rnd(3.4, 5), 0.24 + rnd(0, 0.05), 0.7, i % 2 == 0, UP + dir * 0.5)
	end
	local star = Energia.peca(anchor, "plano", "estrela_selo")
	local waves = { Energia.peca(anchor, "arco", "fita_brasa"), Energia.peca(anchor, "arco", "fita_brasa") }
	anchor.Parent = workspace
	animate(1, function(t)
		local s = t - 0.1
		burn(ring, t)
		face(star, at, if s < 0 then 3 + 20 * t else 24 * easeOut(s / 0.08), 0.4 + t, if s < 0 then t / 0.1 else 1 - smooth((s - 0.04) / 0.26))
		for i, part in waves do
			local u = math.clamp((s - 0.04 * (i - 1)) / 0.42, 0, 1)
			local wide = 24 * (0.15 + 0.85 * easeOut(u))
			show(part, C(ground + UP * 1.2) * A(0, i * 2.6 + 4 * u * (3 - 2 * i), 0), V(wide, 4.4, wide), if u > 0 then 0.9 * (1 - smooth((u - 0.25) / 0.75)) else 0)
		end
	end)
	task.delay(1.2, anchor.Destroy, anchor)
	if character == (game:GetService("Players").LocalPlayer :: Player).Character then
		character:SetAttribute("Tremor", 2.2)
		character:SetAttribute("TremorEm", os.clock())
	end
end

-- a carga comum: o fogo vem de volta e sobe pela lamina -----------------------------

local function charge(count: number, radius: number, more: ((number, number, BasePart) -> ())?): (Model, number) -> (() -> ())
	return function(character, duration)
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
		local weapon = character:FindFirstChild("Espada") :: BasePart?
		local anchor = newAnchor(root.CFrame)
		local blaze = bladeFire(character, anchor, 5)
		local gather = gatherFire(anchor, count, root.Position, util.groundY(root), radius)
		local light = util.newLight(anchor, ORANGE, 18)
		anchor.Parent = workspace
		local now, stopped = 0, nil :: number?
		animate(duration + 0.3, function(t)
			now = t
			local fade = if stopped then 1 - smooth((t - stopped) / 0.12) else 1 - smooth((t - duration - 0.05) / 0.22)
			local full = smooth(t / duration)
			local goal = if weapon and weapon.Parent then weapon.CFrame * V(0, -0.2, -4) else root.Position
			blaze(full * fade, t)
			gather(t, smooth(t / 0.1) * (if t < duration then fade else 0), goal)
			anchor.Position = goal
			light.Brightness = 0.8 * full * fade
			if more then
				more(t, fade, anchor)
			end
		end)
		task.delay(duration + 0.8, anchor.Destroy, anchor)
		return function()
			stopped = now
		end
	end
end
Fogareu.junta = charge(6, 7)

-- Rastilho ------------------------------------------------------------------------

local RUN, ERUPT, REACH = 0.36, 0.46, 34 -- iguais a Combate

-- a ponta ja raspa o chao antes de soltar, e faisca
function Fogareu.risca(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local low = util.groundY(root)
	local tip = newAnchor(root.CFrame)
	tip.Parent = workspace
	local shower, flakes, before = embers(tip, 220, 24), Fogo.lascas(tip, 12), 0
	animate(duration + 0.9, function(t)
		if weapon and weapon.Parent and t < duration + 0.1 then
			tip.Position = weapon.CFrame * V(0, -0.5, -7.1)
		end
		local scratching = t > duration * 0.55 and t < duration + 0.08 and tip.Position.Y < low + 1.3
		shower.Enabled = scratching
		if scratching then
			flakes.solta(tip.Position, V(rnd(-5, 5), rnd(4, 11), rnd(-5, 5)), rnd(0.4, 0.8), rnd(0.3, 0.6))
		end
		flakes.anda(t - before)
		before = t
	end)
	task.delay(duration + 1.6, tip.Destroy, tip)
	return Fogareu.junta(character, duration)
end

function Fogareu.rastilho(root: BasePart)
	local look = lookOf(root)
	local right, floorAt = look:Cross(UP), chao.floorFinder(util.groundY(root))
	local start = root.Position + look * 3
	local function spot(far: number, side: number): Vector3
		return floorAt(start + look * far + right * side)
	end
	local anchor = newAnchor(C(spot(0, 0)))
	local points = {}
	for i = 0, 10 do
		points[i + 1] = spot(REACH * i / 10, if i == 0 or i == 10 then 0 else rnd(-0.7, 0.7))
	end
	local seams = {}
	for i = 1, 10 do
		seams[i] = { Energia.raio(anchor, "ruina"), Energia.raio(anchor, "brasa"), Energia.raio(anchor, "selo") }
	end
	local fuse: { Flame } = {} -- o pavio: chamas baixas atras da faisca
	for i = 1, 12 do
		local far = REACH * (i - 0.5) / 12
		fuse[i] = flame(anchor, spot(far, rnd(-0.2, 0.2)), 0.6, rnd(0.8, 1.3), RUN * far / REACH, 0.5, true)
	end
	local wall: { Flame } = {} -- a erupcao
	for i = 1, 13 do
		local far = REACH * (i - 0.5) / 13
		wall[#wall + 1] = flame(anchor, spot(far, rnd(-0.3, 0.3)) - UP * 0.3, rnd(2.3, 3.2), rnd(6.5, 10.5), ERUPT + rnd(0, 0.05), rnd(0.8, 1.15))
		for side = -1, 1, 2 do
			wall[#wall + 1] = flame(anchor, spot(far + rnd(-1, 1), side * rnd(1.3, 2.3)) - UP * 0.2, rnd(1.2, 1.9), rnd(2.4, 5), ERUPT + rnd(0.03, 0.12), rnd(0.6, 1), true, UP + right * side * 0.35)
		end
	end
	local slabs, lumps = {}, {}
	for i = 1, 18 do
		local side = if i % 2 == 0 then 1 else -1
		local far, size = REACH * (i - 0.5 + rnd(-0.3, 0.3)) / 18, V(rnd(1.9, 3), rnd(0.45, 0.8), rnd(1.3, 2))
		local at = spot(far, side * (0.9 + size.Z / 2))
		slabs[i] = { part = Pedras.solta(anchor, size, "laje"), at = CFrame.lookAt(at, at + right * side) * A(0, rnd(-0.3, 0.3), 0), tilt = rnd(0.5, 1), up = rnd(0.5, 1.1), tall = size.Y, late = ERUPT + rnd(0, 0.04), out = ERUPT + rnd(0.9, 1.3) }
	end
	for i = 1, 16 do -- gotas de lava e pedras que voam
		local s = rnd(0.35, 0.9)
		lumps[i] = { part = Pedras.solta(anchor, V(s, s * 0.8, s), nil, if i % 3 == 0 then nil else LAVA, i % 3 ~= 0), at = spot(rnd(1, REACH), 0), v = right * rnd(-11, 11) + UP * rnd(18, 34) + look * rnd(-3, 7), spin = random:NextUnitVector() * rnd(4, 12) }
	end
	local head = { ball = Fogo.bola(anchor), tail = Fogo.lingua(anchor, false) }
	local flakes = Fogo.lascas(anchor, 30)
	local light = util.newLight(anchor, ORANGE, 26)
	local shower = embers(anchor, 260, 22)
	shower.Enabled = true
	anchor.Parent = workspace
	local before, blown = 0, false
	animate(2.2, function(t)
		local run = math.clamp(t / RUN, 0, 1)
		local at = spot(REACH * run, 0) + UP * 0.5
		local s = t - ERUPT
		anchor.Position = if s < 0 then at else spot(REACH * 0.5, 0) + UP * 3
		shower.Enabled = run < 1
		head.ball(at, 1.3 + 0.2 * math.sin(t * 60), 1, if run < 1 then 1 else 0, t * 20)
		head.tail(CFrame.lookAt(at, at - look + UP * 0.12), 0.9, 4.2, if run < 1 then 1 else 0)
		if s >= 0 and not blown then
			blown = true
			Sons.tocar("rastilhoSobe", spot(REACH * 0.4, 0) + UP * 2)
			for k = 1, 3 do
				Fogo.estouro(spot(REACH * (k - 0.5) / 3, 0) + UP, 0.55)
			end
			for i = 1, 30 do
				flakes.solta(spot(REACH * i / 30, 0) + UP, right * rnd(-6, 6) + UP * rnd(14, 30), rnd(0.8, 1.5), rnd(0.6, 1.2))
			end
			cena.wave(spot(REACH * 0.5, 0), 12, 0.8, Color3.fromRGB(116, 78, 62), 0.8)
			local character = root.Parent
			if character and character == (game:GetService("Players").LocalPlayer :: Player).Character then
				character:SetAttribute("Tremor", 3)
				character:SetAttribute("TremorEm", os.clock())
			end
		end
		flakes.anda(t - before)
		before = t
		burn(fuse, t)
		burn(wall, t)
		for i, set in seams do -- fina enquanto a faisca corre; quando a linha cede, abre e depois esfria
			local from, to = points[i], points[i + 1]
			local shown = math.clamp(run * 10 - i + 1, 0, 1)
			local open = easeOut(s / 0.1)
			local cool = smooth((s - 0.45) / 1.1)
			for k, part in set do
				local wide = ({ 1.5, 1, 0.5 })[k] * (1 + 3.4 * open)
				Energia.esticar(part, from + UP * (0.05 + 0.03 * k), from:Lerp(to, shown) + UP * (0.05 + 0.03 * k), wide, if shown > 0.03 then ({ 0.95, 1, 0.85 })[k] * (1 - (if k == 1 then smooth((s - 1.1) / 0.6) else cool)) else 0, UP)
			end
		end
		for _, slab in slabs do
			local rise, sink = easeOut((t - slab.late) / 0.14), smooth((t - slab.out) / 0.5)
			slab.part.CFrame = slab.at * C(0, slab.up * rise - slab.tall * (0.5 + 1.1 * (1 - rise)) - (slab.tall + slab.up) * 1.4 * sink, 0) * A(-slab.tilt * rise * (1 - 0.4 * sink), 0, 0)
			slab.part.Transparency = if t < slab.late then 1 else smooth((t - slab.out - 0.25) / 0.3)
		end
		for _, r in lumps do
			local f = math.max(0, s)
			local go = r.v * f - UP * 34 * f * f
			r.part.CFrame = C(r.at + V(go.X, math.max(go.Y, 0.2), go.Z)) * A(r.spin.X * f, r.spin.Y * f, r.spin.Z * f)
			r.part.Transparency = if s < 0 then 1 else smooth((f - 0.9) / 0.5)
		end
		light.Brightness = if s < 0 then 0.7 else 1.2 * (1 - smooth((s - 0.15) / 0.9))
	end)
	task.delay(2.9, anchor.Destroy, anchor)
end

-- Fogueira ------------------------------------------------------------------------

Fogareu.fogueiraCarga = charge(12, 12)
function Fogareu.fogueira(root: BasePart)
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local center = floorAt(root.Position)
	local anchor = newAnchor(C(center + UP * 3))
	local function trim(at: Vector3): number
		return clear(at, center)
	end
	local logs, flames = {}, {} :: { Flame }
	local turn = rnd(0, TAU)
	for i = 1, 9 do -- as toras carbonizadas, apoiadas umas nas outras
		local a = turn + i / 9 * TAU
		local dir = V(math.cos(a), 0, math.sin(a))
		local foot = floorAt(center + dir * 7.4)
		local size = rnd(0.9, 1.1)
		logs[i] = {
			put = Pedras.grupo(anchor, "tora" .. (i % 2 + 1), size, CHAR, LAVA), tall = 10 * size, late = 0.03 + 0.012 * i, foot = foot,
			at = CFrame.fromMatrix(foot, dir:Cross(UP), UP) * A(0.58 + rnd(-0.06, 0.06), 0, rnd(-0.08, 0.08)) * A(0, rnd(0, TAU), 0),
		}
		table.insert(flames, flame(anchor, foot - dir * 1.5 + UP * 0.6, 2.1, rnd(7, 9), 0.1 + 0.012 * i, 1.15, i % 2 == 0, UP - dir * 0.72)) -- sobe por dentro, encostada na tora
	end
	for ring, q in { { 5, 7, 5 }, { 10.4, 12, 5.4 }, { 14, 15, 4 } } do -- a onda de fogo que corre para fora
		for i = 1, q[2] do
			local a = (i + 0.5 * ring) / q[2] * TAU + rnd(-0.1, 0.1)
			local dir = V(math.cos(a), 0, math.sin(a))
			table.insert(flames, flame(anchor, floorAt(center + dir * q[1]), rnd(1.7, 2.5), q[3] * rnd(0.75, 1.15), 0.02 + 0.11 * (ring - 1) + rnd(0, 0.03), rnd(0.75, 1.05), ring == 3 or i % 2 == 0, UP + dir * 0.35))
		end
	end
	local heart = { Fogo.bola(anchor), Fogo.bola(anchor) } -- o miolo, no alto, onde as toras se encontram, e a labareda que passa por cima
	local crown = {}
	for i = 1, 6 do
		crown[i] = { draw = Fogo.chama(anchor, false, i > 2), a = i / 5 * TAU, r = if i == 1 then 0 else 1.1, tall = if i == 1 then 12 else rnd(5, 9), phase = rnd(0, TAU) }
	end
	local flakes = Fogo.lascas(anchor, 34)
	local light = util.newLight(anchor, ORANGE, 40)
	local rising = embers(anchor, 120, 16)
	rising.Acceleration, rising.Enabled = V(0, 9, 0), true
	anchor.Parent = workspace
	Pedras.cratera(center, 3.4, 1.1)
	cena.cracks(center + UP * 0.12, 15, "brasa", 0.2, 0.9)
	cena.wave(center, 17, 0.9, Color3.fromRGB(116, 78, 62), 1)
	soot(anchor, 12, 5, 26)
	for i = 1, 34 do
		local a = i * 2.4
		flakes.solta(center + V(math.cos(a), 0, math.sin(a)) * rnd(3, 9) + UP * rnd(1, 4), V(math.cos(a) * rnd(1, 6), rnd(12, 26), math.sin(a) * rnd(1, 6)), rnd(1, 1.9), rnd(0.6, 1.3))
	end
	local before = 0
	animate(1.9, function(t)
		flakes.anda(t - before)
		before = t
		rising.Enabled = t < 0.9
		for _, log in logs do
			local rise, sink = easeOut((t - log.late) / 0.16), smooth((t - 1.15) / 0.5)
			local k = clear(log.foot, center)
			log.put(log.at * C(0, -log.tall * (1.12 * (1 - rise) + 1.15 * sink + 0.5 * (1 - k)), 0), if t < log.late then 0 else 1 - smooth((t - 1.5) / 0.2), 1 - smooth((t - 0.8) / 0.7))
		end
		burn(flames, t, trim)
		local up, off = easeOut((t - 0.1) / 0.18), smooth((t - 0.6) / 0.6)
		for i, draw in heart do
			draw(center + UP * (6.9 + 0.9 * i), (3.7 - 0.9 * i) * up * (1 - off) * (1 + 0.08 * math.sin(t * 24 + i)), 1 - off, if t > 0.1 and off < 0.96 then 1 else 0, t * 6 * (3 - 2 * i))
		end
		for _, f in crown do
			local a = f.a + t * 7
			f.draw(center + V(math.cos(a) * f.r * 0.8, 7.5 - 1.2 * off, math.sin(a) * f.r * 0.8), (if f.r == 0 then 2.3 else 1.5) * (1 - 0.5 * off), f.tall * up * (1 - 0.7 * off) * (1 + 0.1 * math.sin(t * 20 + f.phase)), if t > 0.1 then 1 - off else 0)
		end
		light.Brightness = 1.2 * smooth(t / 0.05) * (1 - smooth((t - 0.5) / 0.9))
	end)
	task.delay(2.6, anchor.Destroy, anchor)
end

-- Braseiro ------------------------------------------------------------------------

function Fogareu.arremessa(root: BasePart) -- o carvao em brasa
	local look, floorAt = lookOf(root), chao.floorFinder(util.groundY(root))
	local far = math.max(1, chao.reachOf(root) - 2)
	local time = far / 72
	local from = root.Position + look * 2 + UP * 0.8
	local goal = floorAt(from + look * far) + UP * 0.9
	local anchor = newAnchor(C(from))
	local coal = Pedras.solta(anchor, V(1.7, 1.4, 1.6), "pedra", LAVA, true)
	local shell = {}
	for i = 1, 4 do
		shell[i] = { part = Pedras.solta(anchor, V(0.9, 0.7, 0.8), "pedra", SOOT), at = C(random:NextUnitVector() * 0.55) * A(rnd(0, 6), rnd(0, 6), 0) }
	end
	local tail, small = Fogo.lingua(anchor, false), Fogo.lingua(anchor, false, true)
	local drops: { Flame } = {}
	for i = 1, math.max(1, math.floor(far / 3)) do
		local u = i * 3 / far
		drops[i] = flame(anchor, floorAt(from + look * far * u), 0.8, rnd(1, 1.9), time * u, 0.5, true, UP - look * 0.3)
	end
	local light, shower = util.newLight(anchor, ORANGE, 15), embers(anchor, 150, 10)
	shower.Enabled = true
	anchor.Parent = workspace
	local landed = false
	animate(time + 0.6, function(t)
		local u = math.clamp(t / time, 0, 1)
		local at = from:Lerp(goal, u) + UP * 1.6 * math.sin(u * PI)
		local shown = if t < time then 1 else 0
		local roll = C(at) * A(-t * 22, 0, t * 6)
		coal.CFrame, coal.Transparency = roll, 1 - shown
		for _, c in shell do
			c.part.CFrame, c.part.Transparency = roll * c.at, 1 - shown
		end
		tail(CFrame.lookAt(at, at - look + UP * 0.1), 1.5, 5, shown)
		small(CFrame.lookAt(at, at - look + UP * 0.5), 0.9, 3, shown)
		anchor.Position = at
		burn(drops, t)
		shower.Enabled = t < time
		light.Brightness = 0.8 * (1 - smooth((t - time) / 0.3))
		if t >= time and not landed then
			landed = true
			Fogo.estouro(goal, 0.38, look * 0.5)
		end
	end)
	task.delay(time + 1.2, anchor.Destroy, anchor)
end

local RIBS = 7
function Fogareu.braseiro(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local k = model:GetScale()
	local low = util.groundY(body)
	local at = V(body.Position.X, low, body.Position.Z)
	local size = math.max(1.02, (body.Position.Y - low + 2.6) / 5.3) -- as costelas passam por cima da cabeca
	local anchor = newAnchor(C(at + UP * 3 * k))
	local ribs, coals, flames = {}, {}, {}
	local ahead = (body.CFrame.LookVector * FLAT).Unit
	for i = 1, RIBS do
		local a = (i + 0.5) / RIBS * TAU -- o vao maior fica na frente dele
		local dir = ahead * math.cos(a) + ahead:Cross(UP) * math.sin(a)
		ribs[i] = { put = Pedras.grupo(anchor, "costela", size, IRON, ORANGE), dir = dir, late = 0.03 * i }
		coals[i] = { part = Pedras.solta(anchor, V(rnd(0.8, 1.3), rnd(0.6, 0.9), rnd(0.8, 1.2)) * k, "pedra", if i % 3 == 0 then SOOT else LAVA, i % 3 ~= 0), at = C(at + dir * rnd(1, 1.9) * k + UP * 0.2) * A(rnd(0, 6), rnd(0, 6), 0) }
		flames[i] = { draw = Fogo.chama(anchor, false, i % 2 == 0), at = at + dir * rnd(1.5, 2.1) * k, tall = rnd(1.5, 2.5) * k, phase = rnd(0, TAU), dir = dir }
	end
	local top = { Fogo.chama(anchor), Fogo.chama(anchor, false, true) }
	local flakes = Fogo.lascas(anchor, 12)
	local light = util.newLight(anchor, ORANGE, 17 * k)
	anchor.Parent = workspace
	Sons.tocar("braseiroFecha", at + UP * 2)
	cena.cracks(at + UP * 0.12, 6 * k, "brasa", 0.12, 1.4)
	soot(anchor, 5, 3 * k, 12)
	local peak = at + UP * 5.7 * size
	local freeAt: number?, finished, before, puff = nil, false, 0, 0
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Braseiro" or t > 11) then
			freeAt = t
			Fogo.estouro(at + UP * 2.4 * k, 0.75 * k)
			Sons.tocar("braseiroAbre", at + UP * 2)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.7 then
			finished = true
			anchor:Destroy()
			return
		end
		local live = if freeAt then 1 - smooth(since / 0.35) else 1
		local beat = (t - 0.3) / 0.62 -- o fole sopra: as brasas clareiam e o fogo cresce
		local blow = if beat > 0 then math.exp(-3.4 * (beat % 1)) else 0
		if math.floor(beat) > puff and not freeAt then
			puff = math.floor(beat)
			Sons.tocar("foleSopra", at + UP * 2)
			for _ = 1, 4 do
				flakes.solta(at + V(rnd(-1.4, 1.4), 1, rnd(-1.4, 1.4)) * k, UP * rnd(8, 14), rnd(0.6, 1), rnd(0.4, 0.8) * k)
			end
		end
		for _, rib in ribs do
			local u = (t - rib.late) / 0.3
			local close = if u <= 0 then 0 else 1 - math.exp(-6 * u) * math.cos(u * 7) -- passa do ponto e volta
			local open = 1.15 * (1 - close) + 1.5 * easeOut(since / 0.5)
			local foot = at + rib.dir * (2.9 * size + 1.4 * since) - UP * (5.2 * size * (1 - easeOut(u / 0.7)) + 7 * since * since)
			rib.put(CFrame.fromMatrix(foot, -rib.dir, UP) * A(0, 0, open), if u > 0 then 1 - smooth((since - 0.35) / 0.3) else 0, 0.35 + 0.65 * blow)
		end
		local born = smooth((t - 0.1) / 0.2) * live
		for i, c in coals do
			c.part.CFrame, c.part.Transparency = c.at - UP * 1.2 * (1 - born), 1 - born
			if i % 3 ~= 0 then
				c.part.Color = LAVA:Lerp(HOT, 0.6 * blow)
			end
		end
		for _, f in flames do
			f.draw(f.at, 1.05 * k, f.tall * (0.8 + 0.7 * blow) * (1 + 0.14 * math.sin(t * 19 + f.phase)), born, UP - f.dir * 0.25)
		end
		top[1](peak, 1.2 * size, (1.9 + 1.6 * blow) * size, smooth((t - 0.34) / 0.15) * live)
		top[2](peak + V(0.3, 0.1, -0.2), 0.8 * size, (1.3 + blow) * size, smooth((t - 0.38) / 0.15) * live)
		flakes.anda(t - before)
		before = t
		light.Brightness = (0.5 + 0.5 * blow) * born
	end)
end

-- Girandola -----------------------------------------------------------------------

-- segundos depois de soltar; iguais a Combate (rajada), Habilidades (marcas) e a animacao
local SPINS = {
	{ em = 0.05, cut = { roll = -5, from = -70, to = 290, escala = 1.6, tempo = 0.26 }, far = 6 },
	{ em = 0.35, cut = { roll = 5, from = -70, to = 290, escala = 1.75, tempo = 0.26 }, far = 8 },
	{ em = 0.63, cut = { roll = -3, from = -70, to = 290, escala = 1.9, tempo = 0.26 }, far = 10 },
}
local FALL = 1.14
function Fogareu.girandola(root: BasePart)
	local character = root.Parent :: Model
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local anchor = newAnchor(root.CFrame)
	local blaze = bladeFire(character, anchor, 7)
	local tip = newAnchor(root.CFrame)
	tip.Parent = anchor
	local shower = embers(tip, 320, 26)
	local light = util.newLight(tip, ORANGE, 22)
	local flakes = Fogo.lascas(anchor, 34)
	local rings: { Flame } = {}
	local lit = {}
	anchor.Parent = workspace
	local before, last, down = 0, root.Position, false
	animate(FALL + 1.1, function(t)
		if not root.Parent then
			return
		end
		local dt = t - before
		before = t
		local feet = V(root.Position.X, low, root.Position.Z)
		for i, spin in SPINS do
			if t >= spin.em and not lit[i] then
				lit[i] = true
				local plane = newAnchor(root.CFrame * C(0, 0.1, -0.5) * A(0, 0, math.rad(spin.cut.roll)) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis))
				plane.Parent = anchor
				Corte.rasgo(plane, spin.cut, "brasa")
				for k = 1, 11 do -- o chao pega fogo na ordem em que a lamina passa
					local a = math.rad(-70 + 360 * k / 11)
					local dir = root.CFrame:VectorToWorldSpace(V(math.cos(a), 0, -math.sin(a)))
					table.insert(rings, flame(anchor, floorAt(feet + dir * spin.far), rnd(1.1, 1.6), rnd(1.9, 2.9) + 0.5 * i, t + 0.24 * k / 11, rnd(0.5, 0.75), k % 2 == 0, UP + dir * 0.5))
				end
			end
		end
		local spinning = t > 0.03 and t < 0.92
		if weapon and weapon.Parent and t < FALL + 0.1 then
			local at = weapon.CFrame * V(0, -0.5, -7)
			local v = (at - last) / math.max(dt, 1 / 240)
			if spinning and v.Magnitude > 12 then -- a roda de fogos: as lascas saem na direcao em que a ponta corre
				flakes.solta(at, v.Unit * rnd(12, 24) + UP * rnd(1, 6), rnd(0.5, 1), rnd(0.5, 1))
			end
			last = at
			tip.Position = at
		end
		shower.Enabled = spinning
		flakes.anda(dt)
		blaze(if t < FALL then smooth(t / 0.06) else 1 - smooth((t - FALL) / 0.4), t)
		burn(rings, t)
		if t >= FALL and not down then
			down = true
			local look = lookOf(root)
			slam(floorAt(root.Position + look * 5.4), look, 1.45)
		end
		light.Brightness = if t < FALL then 0.8 else 0.8 * (1 - smooth((t - FALL) / 0.4))
	end)
	task.delay(FALL + 1.6, anchor.Destroy, anchor)
end

-- usadas tambem por EfeitosDia (a final) e ArmasVisual (a lamina quente)
Fogareu.util = { embers = embers, soot = soot, flame = flame, burn = burn, bladeFire = bladeFire, slam = slam, lookOf = lookOf, clear = clear, HOT = HOT, ORANGE = ORANGE, LAVA = LAVA, SOOT = SOOT }

return Fogareu
