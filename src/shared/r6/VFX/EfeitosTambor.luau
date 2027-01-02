--!strict
-- VFX das habilidades da Trovoada, o martelo: Ribombo (bate num tambor gigante e o som corre pelo chao), Para-raios (crava o martelo e os
-- raios caem em roda), Gaiola (quatro tambores prendem o alvo entre raios) e Rufar (tres batidas acendem tambores, a quarta descarrega
-- todos). O raio, a onda e o tambor sao os de EfeitosTrovao, onde ficam o poder e a final.
-- Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Trovao = require(script.Parent:WaitForChild("EfeitosTrovao") :: ModuleScript) :: any
local chao = (require(script.Parent:WaitForChild("EfeitosLua") :: ModuleScript) :: any).util
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local wave = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util.wave
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, face = util.rnd, util.face
local dust, smoke, flat, solid, nearer = Trovao.util.dust, Trovao.util.smoke, Trovao.util.flat, Trovao.util.solid, Trovao.util.nearer
local newBolt, newDrum, roof, HEAD = Trovao.util.newBolt, Trovao.util.newDrum, Trovao.util.roof, Trovao.util.HEAD

local Tambor = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local YELLOW, STORM = Color3.fromRGB(255, 210, 40), Color3.fromRGB(104, 104, 146)
local LAY = A(-PI / 2, 0, 0) -- deita no chao

-- Raios finos saltam do chao e do ar para a cabeca do martelo. Devolve como interromper.
local function gather(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local low = util.groundY(root)
	local anchor = newAnchor(root.CFrame)
	local glow, star = Energia.peca(anchor, "plano", "brilho_trovao"), Energia.peca(anchor, "plano", "estrela_trovao")
	local rings = { Energia.peca(anchor, "plano", "onda_trovao"), Energia.peca(anchor, "plano", "onda_trovao") }
	local arcs = {}
	for i = 1, 4 do
		arcs[i] = { draw = newBolt(anchor, 1), from = root.Position, again = 0 }
	end
	local light = util.newLight(anchor, YELLOW, 18)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration + 0.15, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1 - smooth((t - duration) / 0.12)
		local goal = if weapon and weapon.Parent then weapon.CFrame * V(0, 0, -HEAD) else root.Position
		local full = smooth(t / duration)
		anchor.Position = goal
		face(glow, goal, 4 + 4 * full, 0, 0.5 * full * fade)
		face(star, nearer(goal, 1.2), 2 + 3 * full + 0.6 * math.sin(t * 50), t * 3, 0.85 * full * fade)
		for i, ring in rings do -- aneis que se fecham na cabeca
			local u = (t * 3.4 + i * 0.5) % 1
			face(ring, goal, 7.5 * (1 - u), t * 4, 0.8 * math.sin(u * PI) * full * fade)
		end
		for i, arc in arcs do
			if t > arc.again then
				arc.again = t + rnd(0.06, 0.13)
				local a, r = rnd(0, TAU), rnd(3, 7)
				arc.from = V(root.Position.X + math.cos(a) * r, if i % 2 == 0 then low + 0.1 else low + rnd(5, 9), root.Position.Z + math.sin(a) * r)
			end
			arc.draw(arc.from, goal, 1 + 0.8 * full, 0.9 * full * fade)
		end
		light.Brightness = 0.6 * full * fade
	end)
	task.delay(duration + 0.5, anchor.Destroy, anchor)
	return function()
		stopped = now
	end
end
Tambor.junta = gather

-- a pancada de som: aneis que saem de `from` para `dir`, clarao e farpas de raio
local function boom(from: Vector3, dir: Vector3, size: number)
	local anchor = newAnchor(C(from))
	local frame = CFrame.lookAlong(from, dir, if math.abs(dir.Y) > 0.9 then Vector3.xAxis else UP)
	local rings = { Energia.peca(anchor, "plano", "onda_trovao"), Energia.peca(anchor, "plano", "onda_trovao"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local star, splash = Energia.peca(anchor, "plano", "estrela_trovao"), Energia.peca(anchor, "plano", "estouro_trovao")
	local arms = {}
	for i = 1, 7 do
		local a = i / 7 * TAU + rnd(-0.3, 0.3)
		arms[i] = { part = Energia.raio(anchor, if i % 3 == 0 then "temporal" else "trovao"), to = frame:VectorToWorldSpace(V(math.cos(a), math.sin(a), rnd(-0.8, 0.1)) * rnd(3, 5) * size) }
	end
	local light = util.newLight(anchor, YELLOW, 16 * size)
	anchor.Parent = workspace
	dust(anchor, math.floor(14 * size), 0.3, 24 * size)
	local turn = rnd(0, TAU)
	animate(0.55, function(t)
		for i, part in rings do
			local u = math.clamp((t - 0.05 * (i - 1)) / 0.4, 0, 1)
			flat(part, frame * C(0, 0, -3 * size * easeOut(u)) * A(0, 0, i + u), (2 + 8 * easeOut(u)) * size * (1.1 - 0.12 * i), if u <= 0 then 0 else (if i == 3 then 0.55 else 0.95) * (1 - smooth((u - 0.15) / 0.85)))
		end
		face(star, nearer(from, 1), 8 * size * easeOut(t / 0.05), 0.4 + t, 1 - smooth(t / 0.2))
		face(splash, from, 6 * size * easeOut(t / 0.1), turn, 0.85 * (1 - smooth(t / 0.24)))
		for _, arm in arms do
			Energia.esticar(arm.part, from, from + arm.to * easeOut(t / 0.06), 1.5, 1 - smooth((t - 0.04) / 0.2))
		end
		light.Brightness = 0.9 * (1 - smooth(t / 0.28))
	end)
	task.delay(1.2, anchor.Destroy, anchor)
end

-- Ribombo ---------------------------------------------------------------------

local RUN, REACH = 0.42, 34 -- segundos e studs da onda; iguais a Combate
local DRUM, SKIN = V(0, 1.5, -5.6), V(0, 0.7, 0.71) -- o tambor inclinado na frente dele, e para onde a pele olha
local drums: { [Model]: () -> () } = {}

function Tambor.ribomboCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local stop = gather(character, duration)
	local anchor = newAnchor(root.CFrame)
	local drum = newDrum(anchor, false)
	local ring = Energia.peca(anchor, "plano", "onda_trovao")
	anchor.Parent = workspace
	local now, finished, place = 0, false, root.CFrame
	local struck: number? = nil
	local function finish()
		if not finished then
			finished = true
			drums[character] = nil
			anchor:Destroy()
		end
	end
	animate(duration + 1.4, function(t)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if since > 0.5 or not struck and t > duration + 0.6 then
			finish()
			return
		end
		if not struck and root.Parent then
			place = root.CFrame
		end
		local s = math.max(0, t - 0.1)
		local size = 5.2 * easeOut(s / 0.2) * (1 + 0.25 * math.exp(-10 * s) * math.cos(s * 24))
		if struck then
			size *= 1 + 0.2 * math.exp(-9 * since) * math.cos(since * 45)
		end
		local at = place * (DRUM + V(0, -0.5, -1.6) * easeOut(since / 0.15))
		local frame = CFrame.lookAlong(at, place:VectorToWorldSpace(SKIN))
		drum.desenha(frame, size, (if t > 0.1 then 0.98 else 0) * (1 - smooth((since - 0.14) / 0.3)), if struck then 1.5 * math.exp(-5 * since) else 0.35 * smooth(t / duration))
		flat(ring, frame, size * (1.9 - 0.7 * smooth(s / duration)), if struck then 0 else 0.7 * smooth(s / 0.2))
	end)
	drums[character] = function()
		if not struck and not finished then
			struck = now
			drum.acende()
			boom(place * (DRUM + SKIN * 2.1), place:VectorToWorldSpace(SKIN), 1)
		end
	end
	return function()
		stop()
		if not struck then
			finish()
		end
	end
end

function Tambor.ribombo(root: BasePart)
	local strike = drums[root.Parent :: Model]
	if strike then
		strike()
	end
	local look = (root.CFrame.LookVector * FLAT).Unit
	local right = look:Cross(UP)
	local low = util.groundY(root)
	local start = root.Position + look * 4 + UP * 0.8
	local params = RaycastParams.new() -- para antes da parede
	params.FilterType, params.FilterDescendantsInstances, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, chao.others(), true
	local wall = workspace:Raycast(start, look * REACH, params)
	local reach = if wall then math.max(4, wall.Distance - 1) else REACH
	local floorAt = chao.floorFinder(low)
	local anchor = newAnchor(C(start))
	local rings, rim, tracks = {}, {}, {}
	for i = 1, 5 do
		rings[i] = { part = Energia.peca(anchor, "plano", if i == 2 or i == 5 then "anel_fumaca" else "onda_trovao"), late = 0.055 * (i - 1) }
	end
	for i = 1, 5 do -- raios que correm pela borda da onda da frente
		rim[i] = { draw = newBolt(anchor, 1), a = i / 5 * TAU }
	end
	for k = -1, 1 do
		local function at(j: number): Vector3
			return floorAt(start + look * reach * j / 6 + right * k * (1 + 4.4 * j / 6)) + UP * 0.12
		end
		for i = 1, 6 do
			table.insert(tracks, { dark = Energia.raio(anchor, "temporal"), lit = Energia.raio(anchor, "trovao"), from = at(i - 1), to = at(i), when = RUN * (i - 1) / 6 })
		end
	end
	local glow = Energia.peca(anchor, "plano", "brilho_trovao")
	local core = newAnchor(C(start))
	core.Parent = anchor
	local light = util.newLight(core, YELLOW, 24)
	anchor.Parent = workspace
	local passed, over = 0, false
	local frame = CFrame.lookAlong(start, look)
	animate(RUN + 0.7, function(t)
		local far = math.clamp(t / RUN, 0, 1)
		local front = start + look * reach * far
		local fade = 1 - smooth((t - RUN + 0.02) / 0.22)
		for i, r in rings do
			local u = math.clamp((t - r.late) / RUN, 0, 1)
			flat(r.part, frame * C(0, 0, -reach * u) * A(0, 0, i * 1.3 + u * 1.5), (5 + 9 * u) * (1 - 0.06 * i), (if u > 0 then smooth(u / 0.06) else 0) * (if i == 2 or i == 5 then 0.6 else 0.95) * (1 - smooth((t - r.late - RUN + 0.04) / 0.2)))
		end
		for _, r in rim do
			local a, wide = r.a + t * 9, (5 + 9 * far) * 0.46
			local p = front + right * math.cos(a) * wide + UP * math.sin(a) * wide
			local q = front + right * math.cos(a + 1.1) * wide + UP * math.sin(a + 1.1) * wide
			r.draw(p, q, 1.9, fade)
		end
		for _, s in tracks do
			local u = math.clamp((t - s.when) / (RUN / 6), 0, 1)
			local alpha = (if u > 0.05 then 1 else 0) * (1 - smooth((t - s.when - 0.3) / 0.45))
			Energia.esticar(s.dark, s.from, s.from:Lerp(s.to, u), 3, 0.8 * alpha, UP)
			Energia.esticar(s.lit, s.from, s.from:Lerp(s.to, u), 2.1, alpha, UP)
		end
		face(glow, front, 10 + 5 * far, 0, 0.4 * fade)
		core.Position = front
		light.Brightness = 0.9 * fade
		local step = math.floor(far * 4)
		if step > passed then
			passed = step
			wave(floorAt(front), 5 + 1.5 * step, 0.7, STORM, 0.7)
			smoke(core, 3, 3 + step, 10)
			dust(core, 8, 0.3, 24)
		end
		if far >= 1 and not over then
			over = true
			boom(front, look, 1.7)
		end
	end)
	task.delay(RUN + 1.2, anchor.Destroy, anchor)
end

-- Para-raios ------------------------------------------------------------------

local RADIUS, RODS = 14.5, 6
local storms: { [Model]: () -> () } = {}

function Tambor.raiosCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local stop = gather(character, duration)
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local center = V(root.Position.X, low, root.Position.Z)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local nail = center + look * 4.6 -- onde a cabeca do martelo crava
	local others = chao.others()
	local anchor = newAnchor(C(center + UP))
	local dark, plate = Energia.peca(anchor, "plano", "brilho_temporal"), Energia.peca(anchor, "plano", "onda_trovao")
	local rim = {}
	for i = 1, 20 do
		local function at(k: number): Vector3
			local a = k / 20 * TAU
			return floorAt(center + V(math.cos(a), 0, math.sin(a)) * (RADIUS - 0.6)) + UP * 0.16
		end
		rim[i] = { from = at(i), to = at(i + 1), dark = Energia.raio(anchor, "temporal"), lit = Energia.raio(anchor, "trovao") }
	end
	local space = roof(root.Position, 20, others)
	local sky = center + UP * (space + root.Position.Y - low - 2.5)
	local puffs = {}
	if space > 11 then -- com teto baixo nao ha nuvem, so os raios
		for i = 1, 7 do
			local a, r = i / 6 * TAU, if i == 7 then 0 else 7
			puffs[i] = { part = Energia.peca(anchor, "nuvem", "nuvem"), at = V(math.cos(a) * r, rnd(-0.6, 0.6), math.sin(a) * r), size = V(rnd(11, 14), rnd(4.4, 5.6), rnd(10, 12)), turn = rnd(0, TAU), lit = false }
		end
	end
	local rods = {}
	for i = 1, RODS do
		local a = (i - 0.5) / RODS * TAU
		local spot = floorAt(center + (look * math.cos(a) + look:Cross(UP) * math.sin(a)) * 9.4)
		rods[i] = { at = spot, mark = Energia.peca(anchor, "plano", "estrela_trovao"), glow = Energia.peca(anchor, "plano", "brilho_trovao"), thread = Energia.raio(anchor, "trovao"), run = Energia.raio(anchor, "trovao"), late = duration * (0.2 + 0.1 * i) }
	end
	local light = util.newLight(anchor, YELLOW, 40)
	anchor.Parent = workspace
	local now, finished = 0, false
	local struck: number? = nil
	local function finish()
		if not finished then
			finished = true
			storms[character] = nil
			anchor:Destroy()
		end
	end
	animate(duration + 2.4, function(t)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if since > 1.3 or not struck and t > duration + 0.8 then
			finish()
			return
		end
		local open = easeOut(t / (duration * 0.85))
		local flare = if struck then math.exp(-4 * since) else 0
		local ground = smooth(t / 0.12) * (1 - smooth((since - 0.55) / 0.5))
		flat(dark, C(center + UP * 0.08) * LAY, 44 * open, 0.9 * ground)
		flat(plate, C(center + UP * 0.14) * LAY * A(0, 0, t * 0.8), RADIUS * 2.15 * open, (0.45 + 0.5 * flare) * ground)
		for i, r in rim do
			local on = if t / duration > i / 20 * 0.75 then ground else 0
			local from, to = center:Lerp(r.from, open), center:Lerp(r.to, open)
			Energia.esticar(r.dark, from, to, 3.4, 0.8 * on, UP)
			Energia.esticar(r.lit, from, to, 2 + 1.6 * flare, on, UP)
		end
		local blink = math.max(flare * 1.4, if math.noise(t * 9, 4.2) > 0.18 then 0.8 * smooth(t / duration) else 0)
		for i, p in puffs do
			local born = easeOut((t - 0.02 * i) / (duration * 0.7))
			local gone = easeOut((since - 0.5) / 0.7)
			local spin = A(0, t * 0.5 + 1.4 * (1 - born), 0)
			solid(p.part, C(sky + spin * (p.at * (1.5 - 0.5 * born + 0.7 * gone)) + UP * 2 * gone) * A(0, p.turn + t * 0.3, 0), p.size * (0.2 + 0.8 * born), smooth((t - 0.02 * i) / 0.16) * (1 - smooth((since - 0.5) / 0.6)))
			local lit = blink * (0.7 + 0.9 * math.noise(t * 8, i * 3.1)) > 0.4
			if lit ~= p.lit then
				p.lit = lit
				Energia.trocar(p.part, if lit then "nuvem_acesa" else "nuvem")
			end
		end
		for i, r in rods do
			local s = t - r.late
			local wait = if struck then 0 else smooth(s / 0.1)
			flat(r.mark, C(r.at + UP * 0.2) * LAY * A(0, 0, t * 2 + i), 4.5 + 0.8 * math.sin(t * 30 + i), 0.9 * wait)
			flat(r.glow, C(r.at + UP * 0.16) * LAY, 7, 0.6 * wait)
			Energia.esticar(r.thread, r.at, r.at:Lerp(V(r.at.X, sky.Y, r.at.Z), smooth(s / 0.15)), 0.7, 0.75 * wait * (if math.noise(t * 14, i * 2.3) > -0.1 then 1 else 0.2))
			Energia.esticar(r.run, nail + UP * 0.2, (nail + UP * 0.2):Lerp(r.at + UP * 0.2, easeOut(since / 0.07)), 2.4, if struck then 1 - smooth((since - 0.16) / 0.3) else 0, UP)
		end
		light.Brightness = (if struck then 0.7 * flare + 0.2 else 0.4 * smooth(t / duration)) * ground
	end)
	storms[character] = function()
		if struck or finished then
			return
		end
		struck = now
		Ataques.pancada(nail + UP * 0.1, 8, "trovao")
		boom(nail + UP * 1.2, UP, 1.2)
		Trovao.raio(nail + UP * 1.4, low, 1.1, others, 0.5)
		for i, r in rods do
			task.delay(0.03 * i, function()
				Trovao.raio(r.at + UP * 0.6, r.at.Y, 0.95, others, 0.25)
			end)
		end
		task.delay(0.14, function()
			wave(center, RADIUS + 1, 0.8, STORM, 1)
		end)
	end
	return function()
		stop()
		if not struck then
			finish()
		end
	end
end
function Tambor.raios(root: BasePart)
	local strike = storms[root.Parent :: Model]
	if strike then
		strike()
	end
end

-- Gaiola ----------------------------------------------------------------------

function Tambor.busca(root: BasePart) -- o raio que corre pelo chao
	task.delay(math.max(0, chao.reachOf(root) - 4) / 80, Trovao.lancar(root))
end

function Tambor.gaiola(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local k = model:GetScale()
	local low = util.groundY(body)
	local at = V(body.Position.X, low, body.Position.Z)
	local tall = math.max(5, (body.Position.Y - low) * 1.9)
	local anchor = newAnchor(C(at + UP * tall * 0.5))
	local posts = {}
	local ahead = (body.CFrame.LookVector * FLAT).Unit
	for i = 1, 4 do -- quatro tambores baixos, a pele virada para o alvo; o vao fica para onde ele olha, e de la se ve quem esta preso
		local a = i / 4 * TAU + PI / 4
		posts[i] = { drum = newDrum(anchor, true), dir = ahead * math.cos(a) + ahead:Cross(UP) * math.sin(a), late = 0.05 * (i - 1), side = newBolt(anchor, 1), low = newBolt(anchor, 1), top = newBolt(anchor, 1), zap = Energia.raio(anchor, "trovao"), to = Vector3.zero, again = 0, hot = 0 }
	end
	local pool, ring, crown = Energia.peca(anchor, "plano", "brilho_trovao"), Energia.peca(anchor, "plano", "onda_trovao"), Energia.peca(anchor, "plano", "estrela_trovao")
	local light = util.newLight(anchor, YELLOW, 16 * k)
	anchor.Parent = workspace
	dust(anchor, 22, 0.3, 18)
	Sons.tocar("gaiolaFecha", at + UP * tall * 0.5)
	wave(at, 6 * k, 0.6, STORM, 0.6)
	local freeAt: number?, finished, beat = nil, false, 0
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Gaiola" or t > 11) then
			freeAt = t
			boom(at + UP * tall * 0.6, UP, 1.1 * k)
			Sons.tocar("gaiolaAbre", at + UP * tall * 0.5)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.45 then
			finished = true
			anchor:Destroy()
			return
		end
		local live = 1 - smooth(since / 0.3)
		local turn = math.floor(t / 0.32) -- a cada passo um dos tambores toca sozinho
		local peak = at + UP * (tall + 2.2 * k)
		local spots = {}
		for i, p in posts do
			local born = easeOut((t - p.late) / 0.16)
			local r = (3.9 + 2.5 * easeOut(since / 0.3)) * k
			spots[i] = at + p.dir * r + UP * (1.5 * k * born + 0.15 * math.sin(t * 3 + i) + 2 * easeOut(since / 0.3))
			p.hot = if turn % 4 == i - 1 then math.exp(-7 * (t - turn * 0.32)) else 0
			p.drum.desenha(CFrame.lookAlong(spots[i], (UP * 0.35 - p.dir).Unit), 2.3 * k * born * (1 + 0.14 * p.hot), (if t > p.late then 0.98 else 0) * live, 0.25 + 0.85 * p.hot)
		end
		local on = smooth((t - 0.14) / 0.08) * live
		for i, p in posts do
			local near = spots[i % 4 + 1]
			p.side(spots[i] + UP * 2.2 * k - p.dir * 0.6, near + UP * 2.2 * k - posts[i % 4 + 1].dir * 0.6, 1.5 * k, 0.9 * on)
			p.low(spots[i], near, 1.5 * k, on)
			p.top(spots[i] + UP * k, peak, 1.5 * k, on)
			if t > p.again then -- a pele acerta o alvo com um fio de raio
				p.again = t + rnd(0.05, 0.1)
				p.to = at + UP * tall * rnd(0.25, 0.8) + V(rnd(-0.5, 0.5), 0, rnd(-0.5, 0.5)) * k
			end
			Energia.esticar(p.zap, spots[i], p.to, 1.1 * k, on * (if p.hot > 0.25 then 1 else 0))
		end
		flat(pool, C(at + UP * 0.14) * LAY, 12 * k, 0.5 * on)
		flat(ring, C(at + UP * 0.2) * LAY * A(0, 0, t * 1.6), 9.4 * k * (1 + 0.04 * math.sin(t * 9)), 0.9 * on)
		face(crown, peak, (2.6 + 0.6 * math.sin(t * 37)) * k, t * 2, on)
		if turn > beat and not freeAt then
			beat = turn
			if turn % 2 == 0 then
				Sons.tocar("raioSalta", at + UP * tall * 0.5)
			end
		end
		light.Brightness = (0.45 + 0.6 * math.exp(-5 * t)) * on
	end)
end

-- Rufar -----------------------------------------------------------------------

-- segundos depois de soltar; iguais a Combate (rajada), Habilidades (marcas) e a animacao
local BEATS = {
	{ em = 0.06, cut = { roll = -5, from = -40, to = 222, escala = 1.55 }, size = 1 },
	{ em = 0.3, cut = { roll = 6, from = 222, to = -40, escala = 1.7 }, size = 1.15 },
	{ em = 0.54, cut = { roll = -10, from = -45, to = 228, escala = 1.85 }, size = 1.3 },
}
local FALL = 1
local SEATS = { V(-5.2, 5.6, -1.6), V(0, 7.6, -2.6), V(5.2, 5.6, -1.6) } -- em arco por cima, para nao tapar a luta

function Tambor.rufar(root: BasePart)
	local low = util.groundY(root)
	local anchor = newAnchor(root.CFrame)
	local row = {}
	for i, seat in SEATS do
		row[i] = { drum = newDrum(anchor, false), seat = seat, link = newBolt(anchor, 2), up = newBolt(anchor, 1), lit = false }
	end
	local light = util.newLight(anchor, YELLOW, 24)
	anchor.Parent = workspace
	local spot: Vector3? = nil
	animate(FALL + 0.9, function(t)
		if not root.Parent then
			return
		end
		local frame = root.CFrame
		local look = (frame.LookVector * FLAT).Unit
		anchor.Position = root.Position
		if t >= FALL and not spot then
			local at = chao.floorFinder(low)(root.Position + look * 5.4)
			spot = at
			Ataques.pancada(at + UP * 0.1, 9, "trovao")
			boom(at + UP * 1.4, UP, 1.5)
			Trovao.raio(at + UP * 1.2, at.Y, 1.6, chao.others(), 0.6)
		end
		local since = t - FALL
		for i, d in row do
			local beat = BEATS[i]
			local s = t - beat.em
			if s >= 0 and not d.lit then -- a batida: o corte, a onda de som e o tambor que acende
				d.lit = true
				d.drum.acende()
				boom(root.Position + look * 4.6 + UP * 0.2, look, beat.size)
				local lay = C(0, 0.1, -0.5) * A(0, 0, math.rad(beat.cut.roll)) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis)
				local plane = newAnchor(frame * lay)
				plane.Parent = anchor
				Corte.rasgo(plane, beat.cut, "trovao")
			end
			local born = easeOut((t + 0.12 - 0.02 * i) / 0.18)
			local hit = if s >= 0 then math.exp(-7 * s) else 0
			local goal = frame * (d.seat + UP * 0.15 * math.sin(t * 4 + i * 2))
			local gone = smooth((since - 0.12) / 0.3)
			d.drum.desenha(CFrame.lookAlong(goal, frame:VectorToWorldSpace(V(0.1 * d.seat.X, -0.5, 1)).Unit), 2.7 * born * (1 + 0.25 * hit), 0.98 * smooth(born / 0.3) * (1 - gone), if d.lit then 0.35 + 0.9 * hit + 1.2 * (if since > 0 then math.exp(-6 * since) else 0) else 0)
			-- aceso, ele solta faiscas para cima; no golpe final descarrega no chao
			d.up(goal, goal + V(math.sin(t * 31 + i), 2.6, math.cos(t * 23 + i)), 1.2, if d.lit and since < 0 then 0.9 * hit + 0.25 else 0)
			if spot then
				d.link(goal, spot + UP * 1.2, 2.6, 1 - smooth((since - 0.1) / 0.25))
			end
		end
		light.Brightness = if since < 0 then 0.35 else 0.5 * math.exp(-5 * since)
	end)
	task.delay(FALL + 1.4, anchor.Destroy, anchor)
end

return Tambor
