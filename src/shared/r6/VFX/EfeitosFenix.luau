--!strict
-- Voo da Fenix, a final do espadao Sentenca: tres cortes de fogo erguem o alvo; a espada vai para tras e puxa o fogo todo para a lamina;
-- a fenix abre as asas atras de quem usa; um golpe largo a manda para a frente, rente ao chao, e ela leva o alvo embora e explode.
-- A forma da ave esta em AveFenix. Cena pergunta a Fenix.lugar onde ela esta.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Ave = require(script.Parent:WaitForChild("AveFenix") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Fogo = require(script.Parent:WaitForChild("Fogo") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local Sentenca = require(script.Parent:WaitForChild("EfeitosSentenca") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local Fenix = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local WHITE, GOLD, ORANGE = Color3.new(1, 1, 1), Color3.fromRGB(255, 208, 96), Color3.fromRGB(255, 120, 30)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local random = Random.new()

-- segundos desde o acerto; iguais a Combate (cena e rota), Habilidades (marcas), Cena e a animacao.
-- GATHER: a espada vai para tras; FORM: a ave nasce; LAUNCH: o golpe a solta; CATCH: pega o alvo; HIT: explode
local GATHER, FORM, LAUNCH, CATCH, HIT = 2.35, 3.2, 4.6, 6.5, 7.3
local FAR = 14
local SPAN = 30 -- lado do cubo da malha: a envergadura, em studs
-- os tres cortes: instante em que a lamina sai, desenho dele e inclinacao da meia-lua que voa
local CUTS = {
	{ em = 0.72, cut = { roll = -5, from = -40, to = 222, escala = 1.7 }, roll = -0.15 },
	{ em = 1.22, cut = { roll = 5, from = 222, to = -40, escala = 1.7 }, roll = 0.2 },
	{ em = 1.86, cut = { roll = -62, from = -50, to = 175, escala = 1.7 }, roll = -1.1 },
}
local SWING = { em = 4.72, cut = { roll = -4, from = -45, to = 225, escala = 1.9 } } -- o golpe que a solta
local REST = V(0, 11.6, 7) -- onde ela abre as asas, atras de quem usa
local REAR = V(0, 1.15, -1).Unit -- empinada, de peito para o alvo: as asas abertas aparecem inteiras

-- Onde ela esta no segundo `t`, no espaco da cena: origem no chao, debaixo de quem usa; -Z para o alvo, que esta em `seen`.
function Fenix.lugar(t: number, seen: Vector3): Vector3
	if t <= LAUNCH then
		return V(1.5, 3, 4):Lerp(REST, smooth((t - FORM) / 1)) + V(0, 0.35 * math.sin(t * 3), 0)
	elseif t >= HIT then
		local since = t - HIT
		return seen + V(0, 3 + 21 * since, -3 * since)
	elseif t >= CATCH then
		return seen + V(0, 0.6, 2.6)
	end
	-- passa por cima do ombro junto com a lamina; dali segue rente ao chao, devagar, e acelera
	local goal = seen + V(0, 0.6, 2.6)
	local keys = { { t = LAUNCH, at = REST }, { t = 4.82, at = V(0, 7.4, 1.5) }, { t = 5.05, at = V(0, 5, -4) }, { t = 5.75, at = V(0, 4, -4):Lerp(V(goal.X, 4, goal.Z), 0.4) }, { t = CATCH, at = goal } }
	local function speed(i: number): Vector3
		if i == #keys then
			return (keys[i].at - keys[i - 1].at) / (keys[i].t - keys[i - 1].t) * 1.15
		end
		local a, b = keys[math.max(1, i - 1)], keys[i + 1]
		return (b.at - a.at) / (b.t - a.t)
	end
	local i = 1
	while i < #keys - 1 and keys[i + 1].t < t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local h = b.t - a.t
	local s = (t - a.t) / h
	local s2, s3 = s * s, s * s * s
	return a.at * (2 * s3 - 3 * s2 + 1) + speed(i) * h * (s3 - 2 * s2 + s) + b.at * (3 * s2 - 2 * s3) + speed(i + 1) * h * (s3 - s2)
end

local function embers(parent: Instance, rate: number, speed: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Brightness = SPARK, ColorSequence.new(GOLD, ORANGE), 1, 0, 2.5
	e.Size, e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28, 0.14), NumberSequenceKeypoint.new(1, 0) }), NumberSequence.new(0, 0.5)
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.7, 1.9), NumberRange.new(speed * 0.3, speed), Vector2.new(180, 180)
	e.Drag, e.Acceleration, e.Rate, e.Enabled, e.Parent = 1.6, V(0, 3, 0), rate, false, parent
	return e
end

-- A ave ------------------------------------------------------------------------
-- draw(quadro, tamanho, bate, atrasa, abre, vira, brilho, dt): quadro no peito, olhando para a frente; tamanho 1 = SPAN studs de asa a asa.
-- bate, atrasa, abre e vira: ver AveFenix
type Draw = (CFrame, number, number, number, number, number, number, number) -> ()
local SEATS = { 0.3, 0.55, 0.78, 0.97 } -- onde a asa solta fogo
local function newBird(parent: Instance): Draw
	local wings, body = Energia.viva(parent, "fenix_asas"), Energia.viva(parent, "fenix_corpo")
	local core = newAnchor(C())
	core.Size, core.Parent = V(2, 2, 5), parent
	local light = util.newLight(core, Color3.fromRGB(255, 168, 84), 50)
	local dust, flakes = embers(core, 60, 8), Fogo.lascas(parent, 46)
	local fires = {}
	for k = 1, 2 do
		for i, s in SEATS do
			table.insert(fires, { draw = Fogo.lingua(parent, false, i % 2 == 1, Color3.fromRGB(255, 132, 92)), s = s, left = k == 1, phase = rnd(0, TAU) })
		end
	end
	local back = { Fogo.lingua(parent), Fogo.lingua(parent, false, true), Fogo.lingua(parent, false, true) }
	local eyes = {}
	for i = 1, 2 do
		local eye = Instance.new("Part")
		eye.Shape, eye.Material, eye.Color, eye.Anchored, eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.CastShadow = Enum.PartType.Ball, Enum.Material.Neon, Color3.fromRGB(40, 0, 0), true, false, false, false, false
		eye.Transparency, eye.Parent = 1, parent
		eyes[i] = eye
	end
	local before, wind, debt = Vector3.zero, Vector3.zero, 0
	return function(frame, size, beat, late, open, turn, alpha, dt)
		local on, L = alpha > 0.35, SPAN * size
		local pose = Ave.pose
		if on then
			pose.bate, pose.atrasa, pose.abre, pose.vira = beat, late, open, turn
		end
		wind = wind:Lerp(if before == Vector3.zero then Vector3.zero else (frame.Position - before) / math.max(dt, 1 / 240), 1 - math.exp(-10 * dt))
		before = frame.Position
		core.CFrame, light.Brightness, dust.Enabled = frame, 1.5 * alpha, on
		for _, part in { wings, body } do
			if part then
				part.Size, part.CFrame, part.Transparency = Vector3.one * L, frame, 1 - math.clamp(alpha, 0, 1)
			end
		end
		local clock, drag = os.clock(), -wind * 0.05
		for _, f in fires do -- o fogo sai da borda de tras das asas e o vento o deita
			local at, way = Ave.borda(f.s, f.left)
			local from = frame * (at * L)
			local dir = (frame:VectorToWorldSpace(way) + drag + UP * 0.35).Unit
			local wave = 1 + 0.18 * math.sin(clock * 15 + f.phase)
			f.draw(CFrame.lookAt(from, from + dir), L * 0.075, L * (0.15 + 0.07 * f.s) * wave, if on then alpha else 0)
		end
		for i, draw in back do -- e das costas, por cima da cauda
			local from = frame * V((i - 1) % 3 * 0.02 * L * (if i == 2 then 1 else -1), 0.02 * L, 0.03 * L)
			local dir = (frame:VectorToWorldSpace(V(0.12 * math.sin(clock * 5 + i), 0.25, 1)) + drag).Unit
			draw(CFrame.lookAt(from, from + dir), L * (if i == 1 then 0.1 else 0.07), L * (0.34 - 0.06 * i) * (1 + 0.1 * math.sin(clock * 13 + i * 2)), if on then alpha else 0)
		end
		for i, eye in eyes do
			local o = Ave.OLHO * L
			eye.Size, eye.Position, eye.Transparency = Vector3.one * 0.0068 * L, frame * V(o.X * (i * 2 - 3), o.Y, o.Z), if on then 0 else 1
		end
		debt = if on then debt + dt * 46 else 0
		while debt > 1 do
			debt -= 1
			local at = Ave.borda(rnd(0.1, 1), random:NextNumber() < 0.5)
			flakes.solta(frame * (at * L), wind * 0.25 + random:NextUnitVector() * 5, rnd(0.6, 1.3), rnd(0.4, 1.1) * (0.4 + 0.6 * size))
		end
		flakes.anda(dt)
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
	for i = 1, math.ceil(reach / 1.3) do
		list[i] = { draw = Fogo.chama(anchor, false, i % 2 == 0), far = i * 1.3, at = start + look * i * 1.3 + look:Cross(UP) * math.sin(i * 2.1) * 0.8, tall = rnd(2.2, 4.6), phase = rnd(0, TAU) }
	end
	local head, flakes = { Fogo.lingua(anchor), Fogo.lingua(anchor, false, true) }, Fogo.lascas(anchor, 24)
	local tip = newAnchor(C(start))
	tip.Parent = anchor
	local light, spray = util.newLight(tip, ORANGE, 20), embers(tip, 90, 12)
	spray.Enabled = true
	anchor.Parent = workspace
	local before = 0
	animate(1.5, function(t)
		local dt = t - before
		before = t
		local far = math.min(reach, speed * t)
		local live = 1 - smooth((t - reach / speed - 0.05) / 0.25)
		tip.Position = start + look * far + UP
		spray.Enabled, light.Brightness = far < reach, 2.4 * live
		for i, draw in head do -- a cabeca da onda, com a cauda para tras
			draw(CFrame.lookAt(tip.Position + look, tip.Position - look * 2 + UP * (0.3 + 0.5 * i)), 2.6 / i, 6.5 - i, live)
		end
		if far < reach then
			flakes.solta(tip.Position, look * 14 + random:NextUnitVector() * 9 + UP * 6, rnd(0.5, 1), rnd(0.4, 0.9))
		end
		flakes.anda(dt)
		for _, f in list do
			local since = t - f.far / speed
			local up = easeOut(since / 0.1) * (1 - 0.6 * smooth((since - 0.25) / 0.5))
			f.draw(f.at, 2.1, f.tall * up * (1 + 0.12 * math.sin(t * 25 + f.phase)), if since > 0 then 1 - smooth((since - 0.35) / 0.45) else 0)
		end
	end)
	task.delay(3, anchor.Destroy, anchor)
	return function()
		spray.Enabled = false
	end
end

local active: { [Model]: () -> () } = {}
Fenix.onde = nil :: Vector3? -- onde foi a ultima explosao; a camera olha para la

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
	local bird: Draw, blade = newBird(folder), Sentenca.laminaEmFogo(character, folder)
	-- as meias-luas que voam ate o alvo
	local moons = {}
	for i in CUTS do
		moons[i] = { Energia.peca(anchor, "talhoCurtoE", "rasgo0_breu"), Energia.peca(anchor, "talhoCurtoE", "rasgo0_brasa"), Energia.peca(anchor, "talhoCurtoE", "rasgo0_selo") }
	end
	-- o fogo que corre em espiral para a lamina: lascas e, entre elas, riscos finos
	local streams = {}
	for i = 1, 34 do
		streams[i] = { part = Energia.viva(anchor, "petala"), a = rnd(0, TAU), r = rnd(6, 15), y = rnd(0.2, 9), late = rnd(0, 0.9), size = rnd(0.7, 1.7), spin = rnd(0, TAU), ray = if i % 2 == 0 then util.newStreak(anchor, GOLD, ORANGE) else nil }
	end
	local ring = {}
	for i = 1, 13 do -- so atras e dos lados, para nao tapar quem usa
		ring[i] = { draw = Fogo.chama(anchor, false, i % 2 == 0), a = PI * (1.12 * i / 13 - 0.06) + rnd(-0.06, 0.06), r = rnd(6, 9.5), tall = rnd(2.6, 5.4), phase = rnd(0, TAU) }
	end
	-- fagulhas subindo por toda a volta enquanto esta noite
	local field = newAnchor(stage * C(0, 0.5, -14))
	field.Size, field.Parent = V(50, 1, 62), anchor
	local rising = embers(field, 75, 5)
	rising.Lifetime, rising.EmissionDirection, rising.SpreadAngle = NumberRange.new(2, 3.6), Enum.NormalId.Top, Vector2.new(20, 20)
	rising.Drag, rising.Acceleration, rising.Size = 0.4, V(0, 4, 0), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22, 0.1), NumberSequenceKeypoint.new(1, 0) })
	-- o chao pega fogo por onde ela passa
	local wake = {}
	for i = 1, 30 do
		wake[i] = { draw = Fogo.chama(anchor, false, i % 3 > 0), side = (if i % 2 == 0 then 1 else -1) * rnd(1.2, 4.6), far = 3 + i * 1.05, em = nil :: number?, tall = rnd(2, 4.8), phase = rnd(0, TAU) }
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
	local where = V(0, 4, -FAR) -- o ultimo lugar do alvo; depois do golpe, o da explosao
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
	local function slash(cut: any)
		local plane = newAnchor(root.CFrame * C(0, 0.1, -0.5) * A(0, 0, math.rad(cut.roll)) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis))
		plane.Parent = folder
		Corte.rasgo(plane, cut, "brasa")
	end
	animate(HIT + 4, function(t: number)
		if finished then
			return
		end
		local dt = t - now
		now = t
		local since = if struck then t - struck else 0
		if since > 1.9 or (not struck and t > HIT + 2) then
			finish()
			return
		end
		if victim and victim.Parent and not struck then
			where = stage:PointToObjectSpace(victim.Position)
		end
		local seen = where
		local target = stage * seen
		if mine and not night and t > GATHER then
			night = true
			Lighting.ClockTime = 0
		end
		-- a lamina: brasa nos cortes, uma labareda enorme com a espada para tras, e apaga quando a ave sai
		local charge = smooth((t - GATHER) / 1.8)
		local off = smooth((t - LAUNCH - 0.3) / 0.35)
		blade(5.5 + 5.5 * charge, 1.5 + 2.1 * charge, smooth((t - 0.3) / 0.3) * (1 - off), t)
		local middle = if weapon and weapon.Parent then weapon.CFrame * V(0, 0, -4.5) else stage * V(0, 3, 2)
		rising.Enabled = t > GATHER and not struck
		-- os tres cortes e as meias-luas
		for i, c in CUTS do
			local s = t - c.em
			if once(i, s > 0) then
				slash(c.cut)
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
		if once("golpe", t > SWING.em) then
			slash(SWING.cut)
		end
		-- o fogo corre para a lamina
		for _, item in streams do
			local from = t - GATHER - item.late
			local u = from % 0.8 / 0.8
			local alive = if from > 0 and t - u * 0.8 < LAUNCH - 0.75 then 1 else 0
			local function spot(x: number): Vector3
				x = math.clamp(x, 0, 1)
				local angle, far = item.a + 3 * x, item.r * (1 - x) ^ 0.8
				return (stage * V(math.cos(angle) * far, item.y, math.sin(angle) * far)):Lerp(middle, x ^ 1.6)
			end
			local x = easeOut(u) * 0.3 + 0.7 * u * u
			if item.part then
				local at, nextAt, k = spot(x), spot(x + 0.05), item.size * smooth(u / 0.15) * (1 - 0.6 * u) * alive
				item.part.Transparency = if k > 0.03 then 0 else 1
				item.part.Size, item.part.CFrame = V(k * 0.7, k * 2.4, k * 0.7), CFrame.lookAt(at, nextAt + V(0, 0.001, 0)) * A(-PI / 2, item.spin + t * 6, 0)
			end
			if item.ray then
				item.ray.a.WorldPosition, item.ray.b.WorldPosition = spot(x + 0.08), spot(x - 0.12)
				item.ray.beam.Width0, item.ray.beam.Width1 = 0.07, 0
				util.fadeTo(item.ray.beam, alive * smooth(u / 0.15), 0)
			end
		end
		local blaze = smooth((t - GATHER - 0.3) / 0.9) * (1 - smooth((t - LAUNCH - 0.7) / 0.7))
		for _, f in ring do
			local wave = 1 + 0.12 * math.sin(t * 9 + f.phase)
			f.draw(stage * V(math.cos(f.a) * f.r, 0, math.sin(f.a) * f.r), 2.7, f.tall * blaze * wave * (if t < LAUNCH then 1 else 1.3), blaze)
		end
		shape.OutlineTransparency = 1 - 0.9 * blaze
		-- a ave: nasce da lamina, abre as asas, espera o golpe e voa
		if t > FORM then
			local at = Fenix.lugar(t, seen)
			local dir, bank = REAR, UP
			local size = 0.94 * (0.12 + 0.88 * easeOut((t - FORM) / 1.05))
			local open = smooth((t - FORM - 0.35) / 0.6)
			local rise = t - FORM - 0.5
			local beat, late, turn = 0.28 + 0.3 * math.sin(rise * 3.6), 0.3 + 0.34 * math.sin(rise * 3.6 - 0.8), 0.1
			local alpha = smooth((t - FORM) / 0.3)
			if struck then -- sobe da explosao, abre as asas no alto e some
				dir, bank = V(0, 1, 0.1).Unit, V(1, 0, 0) -- de lado para a camera, asas abertas
				size, open, turn = 1.05 + 0.25 * easeOut(since / 0.5), 1, 0.1
				beat, late = 0.9 - 1.3 * smooth((since - 0.1) / 0.4), 0.9 - 1.3 * smooth((since - 0.2) / 0.45)
				alpha = 1 - smooth((since - 0.9) / 0.5)
			elseif t > LAUNCH then
				local s = t - LAUNCH
				local ahead, behind = Fenix.lugar(t + 0.03, seen), Fenix.lugar(t - 0.03, seen)
				local go = if t > CATCH - 0.04 then V(0, 0.05, -1) else ahead - behind
				if go.Magnitude > 0.01 then
					dir = REAR:Lerp(go.Unit, smooth(s / 0.32)).Unit
				end
				local tuck = smooth(s / 0.16) * (1 - smooth((s - 0.34) / 0.3)) -- fecha as asas para passar por ele e abre na frente
				local grab = smooth((t - CATCH + 0.12) / 0.22)
				local wave = (s - 0.35) * 7.2
				open = 1 - 0.72 * tuck
				beat = (0.22 + 0.62 * math.sin(wave)) * (1 - grab) + 0.55 * grab
				late = (0.25 + 0.7 * math.sin(wave - 0.9)) * (1 - grab) - 0.1 * grab
				turn = 0.1 + 0.5 * smooth((s - 0.4) / 0.4) + 0.3 * grab
				size = 0.94 - 0.2 * tuck + 0.14 * smooth((s - 0.5) / 1)
			end
			bird(stage * CFrame.lookAt(at, at + dir, bank), size, beat, late, open, turn, alpha, dt)
			for _, f in wake do
				if not f.em and t > LAUNCH + 0.35 and -at.Z > f.far - 3 then
					f.em = t
				end
			end
		else
			bird(stage * C(0, 3, 1), 0.1, 0, 0, 0, 0, 0, dt)
		end
		for _, f in wake do
			local s = if f.em then t - f.em else -1
			local up = easeOut(s / 0.16) * (1 - 0.5 * smooth((s - 0.6) / 1))
			f.draw(stage * V(f.side, 0, -f.far), 2.2, f.tall * up * (1 + 0.12 * math.sin(t * 11 + f.phase)), if s > 0 then 1 - smooth((s - 1) / 1) else 0)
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
			Fenix.onde = stage * where
			Fenix.estouro(stage * V(where.X, 0, where.Z), look)
		end
	end
	return finish
end

-- O golpe: clarao, coluna de fogo que gira, coroa de chamas, chao partido em brasa e fagulhas que demoram a cair.
function Fenix.estouro(at: Vector3, look: Vector3)
	local anchor = newAnchor(C(at))
	local star = Energia.peca(anchor, "plano", "estrela_selo")
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local crown, rocks = {}, {}
	for i = 1, 20 do
		local a = i / 20 * TAU
		crown[i] = { draw = Fogo.chama(anchor, false, i % 2 == 0), dir = V(math.cos(a), 0, math.sin(a)), far = rnd(5, 12), tall = rnd(4, 9), late = rnd(0, 0.12), phase = rnd(0, TAU) }
	end
	for i = 1, 18 do
		local a, s = rnd(0, TAU), rnd(0.5, 1.5)
		rocks[i] = { part = Pedras.solta(anchor, V(s, s * 0.8, s * 0.9), nil, if i % 3 == 0 then ORANGE else Color3.fromRGB(52, 40, 42), i % 3 == 0), v = V(math.cos(a) * rnd(6, 20), rnd(20, 42), math.sin(a) * rnd(6, 20)) + look * 8, spin = random:NextUnitVector() * 8 }
	end
	local source = newAnchor(C(at + UP * 4))
	source.Size, source.Parent = V(6, 6, 6), anchor
	local light = util.newLight(source, Color3.fromRGB(255, 190, 110), 60)
	local rain = embers(source, 0, 34)
	anchor.Parent = workspace
	rain:Emit(120)
	Pedras.cratera(at, 9, 0.5)
	Fogo.estouro(at + UP * 4, 2.5, look * 0.3)
	Fogo.coluna(at, 6.5, 21, 1.5)
	animate(2.2, function(t: number)
		face(star, at + UP * 4, 30 * easeOut(t / 0.1), 0.3 + t, 1 - smooth((t - 0.04) / 0.2))
		for i, ring in rings do
			local u = math.clamp((t - 0.08 * (i - 1)) / 0.9, 0, 1)
			local wide = 8 + (46 - 12 * i) * easeOut(u)
			show(ring, C(at + UP * (0.25 + 3 * (i - 1))) * A(PI / 2, 0, i + t), V(wide, wide, 0.05), if u <= 0 then 0 else 0.95 * (1 - smooth(u)))
		end
		for _, f in crown do
			local s = t - f.late
			local up = easeOut(s / 0.14) * (1 - 0.6 * smooth((s - 0.5) / 1.1))
			f.draw(at + f.dir * (1.5 + f.far * easeOut(s / 0.4)), f.tall * 0.5, f.tall * up * (1 + 0.1 * math.sin(t * 12 + f.phase)), if s > 0 then 1 - smooth((s - 0.9) / 0.9) else 0)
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
