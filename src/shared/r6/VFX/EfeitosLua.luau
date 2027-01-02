--!strict
-- VFX das habilidades da Minguante, a foice: Crescente (a foice voa girando, volta e traz o alvo), Lua Nova (o chao vira noite e uma volta
-- inteira estoura quatro luas), Luar (a lua prende o alvo num feixe de luz) e Quatro Fases (tres ceifas que crescem e a lamina enorme que
-- cai). As marcas de lua e a final ficam em EfeitosFoice.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Foice = require(script.Parent:WaitForChild("EfeitosFoice") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face
local dust, veilOf, blade, flat, wave = Foice.util.dust, Foice.util.veilOf, Foice.util.blade, Foice.util.flat, Foice.util.wave

local Lua = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local VIOLET, LILAC, DUSK = Color3.fromRGB(138, 62, 255), Color3.fromRGB(222, 196, 255), Color3.fromRGB(92, 54, 168)

local function others(): { Instance }
	local list: { Instance } = CollectionService:GetTagged("Alvo")
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end
-- o chao debaixo de um ponto, sem contar os personagens
local function floorFinder(fallback: number): (Vector3) -> Vector3
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, others(), true
	return function(at)
		local hit = workspace:Raycast(V(at.X, fallback + 4, at.Z), V(0, -12, 0), params)
		return V(at.X, if hit then hit.Position.Y else fallback, at.Z)
	end
end
-- peca em pe, esticada, de frente para a camera
local function pillar(part: MeshPart?, foot: Vector3, wide: number, tall: number, alpha: number)
	local camera = workspace.CurrentCamera
	if part and camera then
		local way = (camera.CFrame.Position - foot) * FLAT
		local at = foot + UP * tall * 0.5
		show(part, CFrame.lookAt(at, at - (if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis)), V(wide, tall, 0.05), alpha)
	end
end

-- Meias-luas que se fecham na lamina e o luar que ela junta. Devolve como interromper.
local function gather(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local anchor = newAnchor(root.CFrame)
	local glow, star = Energia.peca(anchor, "plano", "brilho_lua"), Energia.peca(anchor, "plano", "estrela_vortice")
	local moons, streams = {}, {}
	for i = 1, 4 do
		moons[i] = { part = Energia.peca(anchor, "plano", "corte_lua"), roll = i * 1.7, late = (i - 1) * 0.16 }
	end
	for i = 1, 14 do
		streams[i] = { s = util.newStreak(anchor, LILAC, VIOLET), a = rnd(0, TAU), r = rnd(4, 9), y = rnd(-2.6, 5), late = rnd(0, duration * 0.5), width = rnd(0.06, 0.18) }
	end
	local light = util.newLight(anchor, VIOLET, 20)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration + 0.2, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1 - smooth((t - duration) / 0.15)
		local goal = if weapon and weapon.Parent then weapon.CFrame * V(0, -3.2, -3) else root.Position
		anchor.Position = goal
		local full = smooth(t / duration)
		face(glow, goal, 4 + 5 * full, 0, 0.6 * full * fade)
		face(star, goal, 1.5 + 3 * full + 0.4 * math.sin(t * 40), t * 2, 0.8 * full * fade)
		for _, m in moons do
			local u = ((t / duration - m.late) / 0.5)
			face(m.part, goal, 7.5 - 5.5 * easeOut(u), m.roll + 3 * u, if u > 0 and u < 1.2 then 0.9 * smooth(u / 0.2) * (1 - smooth((u - 0.7) / 0.5)) * fade else 0)
		end
		for _, item in streams do
			local u = (t - item.late) / (duration * 0.5)
			local from = root.Position + V(math.cos(item.a) * item.r, item.y, math.sin(item.a) * item.r)
			item.s.a.WorldPosition, item.s.b.WorldPosition = from:Lerp(goal, math.clamp(u, 0, 1) ^ 1.5), from:Lerp(goal, math.clamp(u - 0.25, 0, 1) ^ 1.5)
			item.s.beam.Width0, item.s.beam.Width1 = item.width, 0
			util.fadeTo(item.s.beam, if u > 0 and u < 1.1 then 0.9 * fade else 0, 0)
		end
		light.Brightness = 1.3 * full * fade
	end)
	task.delay(duration + 0.6, anchor.Destroy, anchor)
	return function()
		stopped = now
	end
end
Lua.junta = gather

-- A lua que estoura: clarao, anel, meias-luas em roda e fios de luz. k = 1: uns 7 studs
local function burst(at: Vector3, k: number, high: number, count: number?)
	local anchor = newAnchor(C(at))
	local glow, star, splash = Energia.peca(anchor, "plano", "brilho_lua"), Energia.peca(anchor, "plano", "estrela_vortice"), Energia.peca(anchor, "plano", "estouro_vortice")
	local moons, rise = {}, {}
	local many = count or 7
	for i = 1, many do
		local a = i / many * TAU + rnd(-0.15, 0.15)
		moons[i] = { part = Energia.peca(anchor, "plano", "corte_lua"), dir = V(math.cos(a), 0, math.sin(a)), tilt = rnd(-0.5, 0.5), lift = rnd(0, 2.5) * k, far = rnd(6, 11) * k, size = rnd(2.6, 4.4) * k }
	end
	for i = 1, math.floor(14 * k) do
		local a, r = rnd(0, TAU), rnd(0.5, 6) * k
		rise[i] = { s = util.newStreak(anchor, LILAC, VIOLET), at = V(math.cos(a) * r, -high, math.sin(a) * r), late = rnd(0, 0.18), width = rnd(0.07, 0.24), tall = rnd(8, 20) * k }
	end
	local light = util.newLight(anchor, LILAC, 28 * k)
	anchor.Parent = workspace
	dust(anchor, math.floor(30 * k), 0.42, 30 * k, -4)
	veilOf(anchor, math.floor(8 * k), 5 * k, 15 * k)
	wave(at - UP * high, 11 * k, 0.85, DUSK, 0.8)
	local turn = rnd(0, TAU)
	animate(1.1, function(t)
		face(glow, at, 15 * k * easeOut(t / 0.15), 0, 0.42 * (1 - smooth(t / 0.5)))
		face(star, at, 14 * k * easeOut(t / 0.08), 0.5 + t, 0.85 * (1 - smooth((t - 0.04) / 0.22)))
		face(splash, at, k * (6 + 9 * easeOut(t / 0.3)), turn, 0.75 * (1 - smooth((t - 0.04) / 0.34)))
		for _, m in moons do
			local u = math.clamp(t / 0.6, 0, 1)
			flat(m.part, blade(at + m.dir * m.far * easeOut(u) + UP * m.lift * u, m.dir, m.tilt), m.size * (0.5 + 0.7 * easeOut(u)), smooth(u / 0.08) * (1 - smooth((u - 0.4) / 0.6)))
		end
		for _, r in rise do
			local u = math.clamp((t - r.late) / 0.5, 0, 1)
			r.s.a.WorldPosition, r.s.b.WorldPosition = at + r.at + UP * r.tall * easeOut(u) * smooth(u), at + r.at + UP * r.tall * easeOut(u)
			r.s.beam.Width0, r.s.beam.Width1 = 0, r.width
			util.fadeTo(r.s.beam, 0.2, if u <= 0 then 0 else 0.95 * (1 - smooth(u)))
		end
		light.Brightness = 1.1 * (1 - smooth(t / 0.6))
	end)
	task.delay(1.8, anchor.Destroy, anchor)
end

-- Crescente -------------------------------------------------------------------

-- segundos depois de soltar: chega ao fim, para um instante, volta; iguais a Combate
local OUT, STAY, BACK, FAR = 0.4, 0.06, 0.36, 30
local PIVOT = V(0, -1.4, -1.6) -- o meio da foice, em torno do qual ela gira

-- a arma de quem ataca, copiada: draw(onde, tamanho, opacidade)
local function copyOf(weapon: BasePart, parent: Instance): (CFrame, number, number) -> ()
	local model, list = Instance.new("Model"), {}
	for _, piece in weapon:GetDescendants() do
		if piece:IsA("BasePart") and piece.Transparency < 0.95 then
			local p = piece:Clone()
			p:ClearAllChildren()
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Transparency, p.Parent = 1, model
			table.insert(list, { part = p, rel = weapon.CFrame:ToObjectSpace(piece.CFrame), size = piece.Size, clear = piece.Transparency })
		end
	end
	local edge = Instance.new("Highlight")
	edge.FillColor, edge.OutlineColor, edge.FillTransparency, edge.OutlineTransparency = VIOLET, LILAC, 1, 1
	edge.DepthMode, edge.Parent, model.Parent = Enum.HighlightDepthMode.Occluded, model, parent
	return function(frame, scale, alpha)
		for _, item in list do
			item.part.Size = item.size * scale
			item.part.CFrame = frame * (C((item.rel.Position - PIVOT) * scale) * item.rel.Rotation)
			item.part.Transparency = 1 - (1 - item.clear) * alpha
		end
		edge.OutlineTransparency = 1 - 0.9 * alpha
	end
end
local function hide(weapon: BasePart?, value: number)
	if weapon then
		for _, piece in weapon:GetDescendants() do
			if piece:IsA("BasePart") then
				piece.LocalTransparencyModifier = value
			end
		end
	end
end

function Lua.crescente(root: BasePart)
	local character = root.Parent :: Model
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	if not weapon then
		return
	end
	local look = (root.CFrame.LookVector * FLAT).Unit
	local low = util.groundY(root)
	local start = root.Position + look * 2.5 + UP * 0.3
	local params = RaycastParams.new() -- para antes da parede
	params.FilterType, params.FilterDescendantsInstances, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, others(), true
	local wall = workspace:Raycast(start, look * (FAR + 3), params)
	local reach = if wall then math.max(4, wall.Distance - 3) else FAR
	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(C(start))
	anchor.Parent = folder
	local draw = copyOf(weapon, folder)
	local wheel = {}
	for i, texture in { "rasgo0_breu", "rasgo0_vortice", "rasgo0_vortice", "rasgo0_lamina" } do
		wheel[i] = Energia.peca(anchor, if i == 3 then "talhoCurtoE" else "talhoE", texture)
	end
	local halo, glow = { Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "corte_lua") }, Energia.peca(anchor, "plano", "brilho_lua")
	local ghosts = {} -- meias-luas que ficam para tras e se apagam
	for i = 1, 12 do
		ghosts[i] = { part = Energia.peca(anchor, "plano", "corte_lua"), at = nil :: CFrame?, born = 0 }
	end
	local scars, floorAt = {}, floorFinder(low)
	for i = 1, 6 do -- o vento dela risca o chao
		scars[i] = { part = Energia.raio(anchor, if i % 2 == 0 then "sombra" else "vortice"), from = floorAt(start + look * reach * (i - 1) / 6), to = floorAt(start + look * reach * i / 6), when = OUT * (i - 1) / 6 }
	end
	local core = newAnchor(C(start))
	core.Parent = anchor
	local light = util.newLight(core, VIOLET, 26)
	folder.Parent = workspace
	dust(core, 16, 0.34, 20)
	hide(weapon, 1)
	local total, left, caught = OUT + STAY + BACK, 0, false
	animate(total + 0.7, function(t)
		local back = math.clamp((t - OUT - STAY) / BACK, 0, 1)
		local at = start + look * reach * easeOut(t / OUT)
		if back > 0 then
			at = (start + look * reach):Lerp(if root.Parent then root.Position + UP * 0.2 else start, back ^ 1.6)
		end
		local flying = t < total
		if flying then
			hide(weapon, 1)
		elseif not caught then
			caught = true
			hide(weapon, 0)
			dust(core, 20, 0.34, 16)
		end
		local fade = if flying then 1 else 1 - smooth((t - total) / 0.12)
		local spin = t * 27
		local tilt = C(at) * CFrame.lookAt(Vector3.zero, look).Rotation * A(0.12, 0, 0.3 * (1 - 2 * smooth((t - OUT) / 0.1)))
		draw(tilt * A(0, -spin, 0) * A(0, 0, PI / 2), 1.3, if flying then smooth(t / 0.04) else 0)
		for i, part in wheel do
			local size = ({ 15.5, 14, 11.5, 9 })[i]
			show(part, tilt * A(0, -spin - i * 0.35 + (if i == 3 then PI else 0), 0), V(size, size * 0.5, size), ({ 0.5, 0.95, 0.9, 0.5 })[i] * fade * smooth(t / 0.06))
		end
		for i, part in halo do
			flat(part, tilt * A(PI / 2, 0, 0) * A(0, 0, spin * 0.6 + i * PI), 9.5, 0.7 * fade)
		end
		face(glow, at, 15, 0, 0.5 * fade)
		if flying and t > left then
			left = t + 0.055
			local oldest = ghosts[1]
			for _, g in ghosts do
				if g.born < oldest.born then
					oldest = g
				end
			end
			oldest.at, oldest.born = blade(at, if back > 0 then -look else look, rnd(-0.5, 0.5)), t
		end
		for _, g in ghosts do
			if g.at then
				local age = (t - g.born) / 0.4
				flat(g.part, g.at, 7.5 + 2.5 * age, if age < 1 then 0.6 * (1 - age) else 0)
			end
		end
		for _, s in scars do
			local age = t - s.when
			Energia.esticar(s.part, s.from + UP * 0.08, s.to + UP * 0.08, 2.4, if age > 0.04 then 0.85 * (1 - smooth((age - 0.45) / 0.6)) else 0, UP)
		end
		core.Position = at
		light.Brightness = 1.1 * fade
	end)
	task.delay(total + 1.2, function()
		hide(weapon, 0)
		folder:Destroy()
	end)
end

-- Lua Nova --------------------------------------------------------------------

local NIGHT, SWEEP = 14, 0.38 -- raio da noite e segundos da volta
local nights: { [Model]: () -> () } = {}

function Lua.novaCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local stop = gather(character, duration)
	local low = util.groundY(root)
	local floorAt = floorFinder(low)
	local center = V(root.Position.X, low, root.Position.Z)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local right = look:Cross(UP)
	local anchor = newAnchor(C(center + UP))
	local dark = { Energia.peca(anchor, "plano", "brilho_sombra"), Energia.peca(anchor, "plano", "brilho_sombra"), Energia.peca(anchor, "plano", "fase_0") }
	local corona = Energia.peca(anchor, "plano", "anel_fumaca")
	if corona then
		corona.Color = VIOLET
	end
	local rim = {}
	for i = 1, 24 do
		local function at(k: number): Vector3
			local a = k / 24 * TAU
			return floorAt(center + V(math.cos(a), 0, math.sin(a)) * (NIGHT - 0.6)) + UP * 0.16
		end
		rim[i] = { from = at(i), to = at(i + 1), parts = { Energia.raio(anchor, "vortice"), Energia.raio(anchor, if i % 2 == 0 then "lamina" else "vortice") } }
	end
	local swirl = { Energia.peca(anchor, "arco", "fita_vortice"), Energia.peca(anchor, "arco", "fita_sombra") }
	local moons = {}
	for k = 1, 4 do
		local a = math.rad(-135 + 90 * k) -- a volta passa por elas nesta ordem
		local f = k / 4 - 0.125
		moons[k] = { glow = Energia.peca(anchor, "plano", "brilho_lua"), disc = Energia.peca(anchor, "plano", "fase_" .. k), at = center + (right * math.cos(a) + look * math.sin(a)) * (NIGHT - 3) + UP * 5, late = duration * (0.12 + 0.2 * (k - 1)), hit = SWEEP * (1 - (1 - f) ^ (1 / 3)), done = false }
	end
	local field = Instance.new("Part")
	field.Size, field.Transparency, field.Anchored, field.CanCollide, field.CanQuery, field.CanTouch = V(NIGHT * 1.7, 0.2, NIGHT * 1.7), 1, true, false, false, false
	field.CFrame, field.Parent = C(center + UP * 0.3), anchor
	local stars = Instance.new("ParticleEmitter")
	stars.Texture, stars.Color, stars.LightEmission, stars.LightInfluence, stars.Brightness = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(LILAC, VIOLET), 1, 0, 2
	stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.3, 0.15), NumberSequenceKeypoint.new(1, 0) })
	stars.Lifetime, stars.Speed, stars.EmissionDirection, stars.SpreadAngle, stars.Rate = NumberRange.new(0.8, 1.8), NumberRange.new(2, 7), Enum.NormalId.Top, Vector2.new(12, 12), 90
	stars.Parent = field
	local light = util.newLight(anchor, VIOLET, 44)
	anchor.Parent = workspace
	local now, finished = 0, false
	local struck: number? = nil
	local function finish()
		if not finished then
			finished = true
			nights[character] = nil
			anchor:Destroy()
		end
	end
	animate(duration + 2.6, function(t)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if (struck and since > 1.3) or (not struck and t > duration + 1) then
			finish()
			return
		end
		local open = easeOut(t / (duration * 0.9)) * (1 - smooth((since - 0.75) / 0.4)) -- abre, e no fim se fecha sobre si
		local alpha = smooth(t / 0.15) * (1 - smooth((since - 0.95) / 0.3))
		for i, part in dark do
			local wide = ({ 46, 38, 23 })[i] * open
			show(part, C(center + UP * (0.06 + 0.03 * i)) * A(PI / 2, 0, t * (if i == 2 then 0.6 else -0.4)), V(wide, wide, 0.05), ({ 0.95, 0.95, 0.75 })[i] * alpha)
		end
		local flare = if struck then math.exp(-4 * since) else 0
		show(corona, C(center + UP * 0.2) * A(PI / 2, 0, t * 0.9), V(1, 1, 0) * (NIGHT * 2.35 + 3 * flare) * open + V(0, 0, 0.05), (0.75 + 0.2 * flare) * alpha)
		for i, r in rim do
			local on = if t / duration > i / 24 * 0.8 then 1 else 0
			local from, to = center:Lerp(r.from, open), center:Lerp(r.to, open)
			for k, part in r.parts do
				Energia.esticar(part, from + UP * 0.03 * k, to + UP * 0.03 * k, ({ 3, 1.3 })[k] * (1 + 0.8 * flare), on * alpha * ({ 0.9, 0.8 })[k], UP)
			end
		end
		for i, part in swirl do
			local wide = (NIGHT * 2 + 2) * (if i == 1 then 1 else 0.62) * open
			show(part, C(center + UP * 0.5) * A(0, t * (if i == 1 then 3.6 else -4.8) + i, 0), V(wide, 2.4, wide), 0.75 * smooth(t / duration) * (1 - smooth((since - 0.3) / 0.4)))
		end
		for _, m in moons do
			local s = t - m.late
			local size = 4.6 * easeOut(s / 0.16) * (1 + 0.4 * math.exp(-9 * math.max(0, s)) * math.cos(s * 20))
			local here = m.at + UP * 0.25 * math.sin(t * 5 + m.late * 9) - UP * 1.5 * (1 - easeOut(s / 0.3))
			if struck and since >= m.hit and not m.done then
				m.done = true
				burst(here, 0.62, 4, 4)
			end
			local live = if s > 0 and not m.done then 1 else 0
			face(m.glow, here, size * 2.1, 0, 0.6 * live)
			face(m.disc, here, size, 0.42, 0.98 * live)
		end
		stars.Enabled = since < 0.7
		light.Brightness = (if struck then 0.8 * flare + 0.4 else 0.6 * smooth(t / duration)) * alpha
	end)
	nights[character] = function()
		if struck or finished then
			return
		end
		struck = now
		local lay = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis)
		for i, size in { 2.55, 1.75 } do -- a ceifa do tamanho da noite, e outra por dentro
			task.delay(0.07 * (i - 1), function()
				if not finished then
					local plane = newAnchor(CFrame.lookAt(center + UP * (1.8 + 1.1 * i), center + UP * (1.8 + 1.1 * i) + look) * lay)
					plane.Parent = anchor
					Corte.rasgo(plane, { roll = 0, from = -90, to = 270, escala = size, tempo = SWEEP }, "vortice")
				end
			end)
		end
		burst(center + UP * 2.5, 0.85, 2.5, 8)
	end
	return function()
		stop()
		if not struck then
			finish()
		end
	end
end
function Lua.nova(root: BasePart)
	local strike = nights[root.Parent :: Model]
	if strike then
		strike()
	end
end

-- Luar ------------------------------------------------------------------------

-- ate onde vai o que corre pelo chao: o primeiro alvo no caminho, ou o fim do alcance
local function reachOf(root: BasePart): number
	local look = (root.CFrame.LookVector * FLAT).Unit
	local reach = 34
	for _, model in CollectionService:GetTagged("Alvo") do
		local body = model:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and not model:GetAttribute("Derrotado") then
			local to = (body.Position - root.Position) * FLAT
			local ahead = to:Dot(look)
			if ahead > 0 and ahead < reach and (to - look * ahead).Magnitude < 4 then
				reach = ahead
			end
		end
	end
	return reach
end
function Lua.busca(root: BasePart) -- a meia-lua rasteira
	task.delay(reachOf(root) / 80, Foice.lancar(root))
end
-- usadas tambem por EfeitosTambor
Lua.util = { others = others, floorFinder = floorFinder, reachOf = reachOf }

function Lua.luar(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local k = model:GetScale()
	local low = util.groundY(body)
	local at = V(body.Position.X, low, body.Position.Z)
	local tall = math.max(5, (body.Position.Y - low) * 1.75)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, others()
	local roof = workspace:Raycast(at + UP * tall, UP * 12 * k, params)
	local high = tall + math.min(5.2 * k, if roof then roof.Distance - 1.5 else 99)
	local anchor = newAnchor(C(at + UP * tall * 0.5))
	local moon, halo, dark = Energia.peca(anchor, "plano", "fase_4"), Energia.peca(anchor, "plano", "brilho_lua"), Energia.peca(anchor, "plano", "brilho_sombra")
	local beams = { Energia.peca(anchor, "plano", "brilho_lua"), Energia.peca(anchor, "plano", "brilho_lua") }
	local tubes = { Energia.peca(anchor, "tubo", "tubo_vortice"), Energia.peca(anchor, "tubo", "tubo_lamina") }
	local pool, shade = Energia.peca(anchor, "plano", "brilho_lua"), Energia.peca(anchor, "plano", "anel_fumaca")
	if shade then
		shade.Color = VIOLET
	end
	local cage = {}
	for i = 1, 6 do -- seis meias-luas em tres alturas, girando em sentidos trocados
		cage[i] = { part = Energia.peca(anchor, "plano", "corte_lua"), a = i * PI + math.ceil(i / 2) * 0.9, y = tall * (0.2 + 0.27 * (math.ceil(i / 2) - 1)), way = if math.ceil(i / 2) % 2 == 0 then -1 else 1, late = 0.04 * i }
	end
	local motes = {}
	for i = 1, 12 do
		motes[i] = { s = util.newStreak(anchor, LILAC, VIOLET), a = rnd(0, TAU), r = rnd(0.6, 2.6) * k, speed = rnd(0.5, 1.1), late = rnd(0, 1), width = rnd(0.05, 0.13) }
	end
	local light = util.newLight(anchor, LILAC, 17 * k)
	anchor.Parent = workspace
	dust(anchor, 20, 0.3, 14)
	Sons.tocar("luaNasce", at + UP * high)
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Luar" or t > 11) then
			freeAt = t
			burst(at + UP * high, 0.55, high, 5)
			Sons.tocar("luaQuebra", at + UP * high)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.5 then
			finished = true
			anchor:Destroy()
			return
		end
		local live = 1 - smooth(since / 0.35)
		local born = easeOut(t / 0.16)
		local top = at + UP * (high + 0.2 * math.sin(t * 2.4))
		local size = 4.4 * k * born * (1 + 0.35 * math.exp(-8 * t) * math.cos(t * 18))
		face(dark, top, size * 3.4, 0, 0.7 * live)
		face(halo, top, size * (2.3 + 0.12 * math.sin(t * 3)), 0, 0.75 * live)
		face(moon, top, size, 0.42, if freeAt then 0 else 0.98)
		local shine = smooth((t - 0.06) / 0.14) * live * (1 + 0.1 * math.sin(t * 11))
		pillar(beams[1], at - UP * 1.5, 8 * k, high + 4, 0.5 * shine)
		pillar(beams[2], at - UP * 1, 3.8 * k, high + 3, 0.3 * shine)
		for i, part in tubes do
			local w = ({ 6.6, 5 })[i] * k * (1 + 0.05 * math.sin(t * 7 + i))
			show(part, C(at + UP * high * 0.5) * A(-PI / 2, 0, 0) * A(0, 0, t * (if i == 1 then 1.6 else -2.3)), V(w, w, high), ({ 0.13, 0.08 })[i] * shine)
		end
		show(pool, C(at + UP * 0.14) * A(PI / 2, 0, 0), V(10 * k, 10 * k, 0.05), 0.75 * shine)
		local wide = (8.4 + 0.5 * math.sin(t * 4)) * k * (0.5 + 0.5 * born)
		show(shade, C(at + UP * 0.2) * A(PI / 2, 0, t * 1.4), V(wide, wide, 0.05), 0.9 * shine)
		for _, c in cage do
			local close = easeOut((t - c.late) / 0.24)
			local r = (2.3 + 6 * (1 - close) + 5 * easeOut(since / 0.35)) * k
			local a = c.a + t * 2.6 * c.way + 2 * close * c.way
			local dir = V(math.cos(a), 0, math.sin(a))
			flat(c.part, blade(at + dir * r + UP * (c.y + 0.25 * math.sin(t * 5 + c.a)), dir, 0.16 * c.way), 4.6 * k, (if t > c.late then 0.95 else 0) * live)
		end
		for _, m in motes do
			local u = (t * m.speed + m.late) % 1
			local foot = at + V(math.cos(m.a) * m.r, 0, math.sin(m.a) * m.r)
			m.s.a.WorldPosition, m.s.b.WorldPosition = foot + UP * high * u, foot + UP * (high * u + 1.1)
			m.s.beam.Width0, m.s.beam.Width1 = 0, m.width
			util.fadeTo(m.s.beam, 0, 0.9 * math.sin(u * PI) * shine)
		end
		light.Brightness = (0.55 + 0.8 * math.exp(-5 * t)) * shine
	end)
end

-- Quatro Fases ----------------------------------------------------------------

-- segundos depois de soltar; iguais a Combate (rajada), Habilidades (marcas) e a animacao
local REAPS = {
	{ em = 0.02, cut = { roll = -5, from = -40, to = 222, escala = 1.6 }, roll = -0.1, size = 7, far = 10 },
	{ em = 0.28, cut = { roll = 6, from = 222, to = -40, escala = 1.8 }, roll = 0.18, size = 8.5, far = 12 },
	{ em = 0.54, cut = { roll = -14, from = -50, to = 232, escala = 2 }, roll = -0.3, size = 10.5, far = 14 },
}
local FALL = 1.06

function Lua.fases(root: BasePart)
	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(root.CFrame)
	anchor.Parent = folder
	-- a lua atras de quem ceifa muda de fase a cada golpe
	local back, phases = Energia.peca(anchor, "plano", "brilho_lua"), {}
	for i = 1, 4 do
		phases[i] = Energia.peca(anchor, "plano", "fase_" .. i)
	end
	local list = {}
	for i in REAPS do
		list[i] = { from = nil :: CFrame?, parts = { Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "corte_lua") } }
	end
	local great = { Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "brilho_lua") }
	local light = util.newLight(anchor, VIOLET, 26)
	folder.Parent = workspace
	local low = util.groundY(root)
	local struck = false
	animate(FALL + 0.8, function(t)
		if not root.Parent then
			return
		end
		local frame = root.CFrame
		local look = (frame.LookVector * FLAT).Unit
		anchor.Position = root.Position
		local stage = 1
		for i, r in REAPS do
			local s, item = t - r.em, list[i]
			if s > 0 then
				stage = i + 1
			end
			if s > 0 and not item.from then
				item.from = frame
				local lay = C(0, 0.1, -0.5) * A(0, 0, math.rad(r.cut.roll)) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis)
				local plane = newAnchor(frame * lay)
				plane.Parent = anchor
				Corte.rasgo(plane, r.cut, "vortice")
				animate(0.5, function()
					plane.CFrame = root.CFrame * lay
				end)
			end
			if item.from then -- a meia-lua que o corte solta
				local u = math.clamp((s - 0.05) / 0.3, 0, 1)
				local way = (item.from.LookVector * FLAT).Unit
				for k, part in item.parts do
					flat(part, blade(item.from.Position + way * (2 + (r.far - 1.5 * k) * easeOut(u)) + UP * 0.2, way, r.roll * (if k == 1 then 1 else -1.6)), r.size * (0.8 + 0.4 * u) * (if k == 1 then 1 else 0.7), smooth((s - 0.04) / 0.05) * (1 - smooth((u - 0.5) / 0.5)))
				end
			end
		end
		local shown = smooth(t / 0.1) * (1 - smooth((t - FALL + 0.08) / 0.1))
		local hang = root.Position - look * 2.5 + UP * 5.5
		local beat = if stage > 1 then math.exp(-9 * (t - REAPS[stage - 1].em)) else 0
		face(back, hang, 9 + 3 * beat, 0, 0.7 * shown)
		for i, part in phases do
			face(part, hang, 4.2 + 1.6 * beat, 0.42, if i == stage then 0.98 * shown else 0)
		end
		-- a lamina enorme: nasce atras, no alto, e desce em arco ate o chao
		local fall = math.clamp((t - FALL + 0.16) / 0.16, 0, 1)
		local form = smooth((t - 0.72) / 0.18)
		local angle = math.rad(128 - 118 * fall ^ 1.7)
		local pivot = root.Position * FLAT + UP * (low + 2)
		local dir = look * math.cos(angle) + UP * math.sin(angle)
		local at = pivot + dir * 8.5
		local over = 1 - smooth((t - FALL - 0.05) / 0.35)
		for k = 1, 2 do
			local tangent = (look * math.sin(angle) - UP * math.cos(angle)) -- para onde a lamina cai
			flat(great[k], CFrame.fromMatrix(at, -tangent, dir), ({ 19, 15 })[k] * (0.6 + 0.4 * form), ({ 0.98, 0.7 })[k] * form * over)
		end
		face(great[3], at, 18 * form, 0, 0.3 * form * over)
		if t >= FALL and not struck then
			struck = true
			local spot = floorFinder(low)(root.Position + look * 6.5)
			burst(spot + UP * 1.6, 1, 1.6, 9)
			Pedras.cratera(spot, 6, 0.5)
		end
		light.Brightness = 0.5 * shown + 0.5 * form * over
	end)
	task.delay(FALL + 1.6, folder.Destroy, folder)
end

return Lua
