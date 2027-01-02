--!strict
-- VFX do cajado: Orbita, Sem Peso (bolha), Constelacao. Os planetas daqui servem tambem a final (EfeitosPlanetas).
-- Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mira = require(ReplicatedStorage:WaitForChild("Mira") :: ModuleScript) :: any
local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local Ceu = {}

local FLAT, UP, TAU = Vector3.new(1, 0, 1), Vector3.yAxis, math.pi * 2
local GOLD, PALE = Color3.fromRGB(255, 205, 110), Color3.fromRGB(255, 244, 220)
-- pele = textura pintada em Energia; ar = cor da atmosfera
local PLANETS = {
	{ pele = "planeta_mar", ar = Color3.fromRGB(110, 190, 255), lua = true },
	{ pele = "planeta_gas", ar = Color3.fromRGB(255, 190, 120), anel = true },
	{ pele = "planeta_lua", ar = Color3.fromRGB(190, 140, 255), anel = true },
	{ pele = "planeta_lava", ar = Color3.fromRGB(255, 96, 40), lua = true },
}

local function solid(parent: Instance, shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Color, p.Material = shape, size, color, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

-- Planeta: superficie pintada, atmosfera que acende na borda e, conforme o planeta, aneis ou uma lua.
local function newPlanet(parent: Instance, kind: { pele: string, ar: Color3, anel: boolean?, lua: boolean? }, tilt: CFrame?): (Vector3, number, number, number) -> ()
	local ball: BasePart = Energia.peca(parent, "planeta", kind.pele) or solid(parent, Enum.PartType.Ball, Vector3.one, kind.ar, Enum.Material.SmoothPlastic)
	local air = solid(parent, Enum.PartType.Ball, Vector3.one, kind.ar, Enum.Material.ForceField)
	local glow = Energia.peca(parent, "plano", "estouro_astral")
	local ring = if kind.anel then Energia.peca(parent, "disco", "aneis") else nil
	local moon = if kind.lua then solid(parent, Enum.PartType.Ball, Vector3.one, Color3.fromRGB(196, 190, 184), Enum.Material.Slate) else nil
	return function(at, size, turn, alpha)
		size = math.max(size, 0.05)
		local axis = CFrame.new(at) * (tilt or CFrame.Angles(0.4, 0, 0.35))
		local clear = if alpha > 0.97 then 0 else 1 - alpha
		ball.Size, ball.CFrame, ball.Transparency = Vector3.one * size, axis * CFrame.Angles(0, turn * 0.35, 0), clear
		air.Size, air.Position, air.Transparency = Vector3.one * size * 1.1, at, 1 - 0.75 * alpha
		if ring then
			show(ring, axis * CFrame.Angles(0, turn * 0.15, 0), Vector3.new(size * 2.5, 0.05, size * 2.5), alpha)
		end
		if moon then
			local a = turn * 0.9
			moon.Size, moon.Transparency = Vector3.one * size * 0.2, clear
			moon.Position = axis * Vector3.new(math.cos(a) * size * 0.95, 0, math.sin(a) * size * 0.95)
		end
		face(glow, at, size * 2.1, turn * 0.2, 0.22 * alpha)
	end
end

local function toward(root: BasePart, reach: number): (Vector3, BasePart?)
	local target: BasePart? = Mira.alvo(root, reach)
	local way = (if target then target.Position - root.Position else root.CFrame.LookVector) * FLAT
	return if way.Magnitude > 0.1 then way.Unit else root.CFrame.LookVector, target
end

-- Tres planetas em aneis que se abrem em volta do mago.
function Ceu.orbita(root: BasePart)
	local at = Vector3.new(root.Position.X, util.groundY(root), root.Position.Z)
	local tint = Ataques.tom(root.Parent, "lamina")
	local anchor = newAnchor(CFrame.new(at))
	local planets = {}
	for i = 1, 3 do
		planets[i] = { move = newPlanet(anchor, PLANETS[i]), trail = { Energia.peca(anchor, "arco", "fita_" .. tint), Energia.peca(anchor, "arco", "fita_sombra") }, tilt = CFrame.Angles(({ 0.18, -0.24, 0.1 })[i], 0, ({ -0.2, 0.12, 0.28 })[i]), speed = ({ 11, -8.5, 7 })[i] }
	end
	local flare = Energia.peca(anchor, "plano", "estrela_" .. tint)
	local halo = Energia.peca(anchor, "plano", "anel_fumaca")
	local light = util.newLight(anchor, GOLD, 24)
	anchor.Parent = workspace
	Ataques.pancada(at + UP * 0.1, 7, tint)
	animate(1.15, function(t, x)
		local live = smooth(t / 0.06) * (1 - smooth((x - 0.55) / 0.45))
		for i, p in planets do
			local radius = (2 + (4.5 + 2.6 * i) * easeOut(t / 0.5))
			local a = i * TAU / 3 + p.speed * (t + 0.35 * easeOut(t / 0.3))
			local plane = CFrame.new(at + UP * 2.8) * p.tilt
			p.move(plane * Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius), 2.6 - 0.3 * i, t * 5, live)
			for k, part in p.trail do
				show(part, plane * CFrame.Angles(0, -a + k * 0.3, 0), Vector3.new(radius * 2.1, 1.6 + 0.5 * k, radius * 2.1), 0.85 * live)
			end
		end
		face(flare, at + UP * 3, 12 * easeOut(t / 0.15), t * 3, 1 - smooth(t / 0.4))
		local wide = 26 * easeOut(t / 0.55)
		show(halo, CFrame.new(at + UP * 0.2) * CFrame.Angles(math.pi / 2, 0, t), Vector3.new(wide, wide, 0.05), 0.8 * (1 - smooth(t / 0.7)))
		light.Brightness = 2.5 * live
	end)
	task.delay(1.2, anchor.Destroy, anchor)
end

-- Estrela que anda devagar ate o alvo. Devolve a funcao que a apaga.
local function star(root: BasePart, reach: number, speed: number, size: number): () -> ()
	local look, target = toward(root, reach)
	local tint = Ataques.tom(root.Parent, "lamina")
	local from = root.Position
	local anchor = newAnchor(CFrame.new(from))
	local dark, halo, core = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_" .. tint), Energia.peca(anchor, "plano", "estrela_astral")
	local tail, dust = Energia.peca(anchor, "tubo", "tubo_" .. tint), {}
	for i = 1, 10 do
		dust[i] = { part = Energia.peca(anchor, "plano", "estrela_astral"), off = Vector3.new(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * size, far = i / 10 * reach }
	end
	local light = util.newLight(anchor, GOLD, 16)
	anchor.Parent = workspace
	local far, stopped = 0, nil :: number?
	local total = reach / speed + 0.6
	animate(total, function(t)
		if not stopped then
			far = math.min(reach, 1.5 + speed * t)
			if far >= reach or (target and target.Parent and ((target.Position - from) * FLAT):Dot(look) - far < 0.8) then
				stopped = t
			end
		end
		local since = if stopped then t - stopped else 0
		local live = smooth(t / 0.08) * (1 - smooth(since / 0.18)) -- chega e simplesmente apaga
		local high = if target and target.Parent then target.Position.Y - from.Y else 0
		local function spot(d: number): Vector3
			return from + look * d + UP * (high * smooth(d / 12) + 0.35 * math.sin(d * 0.6))
		end
		local at = spot(far)
		anchor.Position = at
		face(dark, at, 3.4 * size, t * 5, 0.7 * live)
		face(halo, at, 2.6 * size, -t * 6, live)
		face(core, at, (4 + 0.5 * math.sin(t * 20)) * size, t * 2.5, live)
		local length = math.min(far, 5 * size)
		show(tail, CFrame.lookAt(at - look * length / 2, at) * CFrame.Angles(0, 0, t * 12), Vector3.new(1.5 * size, 1.5 * size, math.max(length, 0.1)), 0.7 * live)
		for _, d in dust do -- o caminho fica salpicado
			local u = (far - d.far) / speed + since
			face(d.part, spot(d.far) + d.off - UP * u, 1.1 * size, t * 3, if d.far <= far and u > 0 then 1 - smooth(u / 0.5) else 0)
		end
		light.Brightness = 2 * live
	end)
	task.delay(total + 0.05, anchor.Destroy, anchor)
	return function()
		if not stopped then
			stopped = math.max(0, (far - 1.5) / speed)
		end
	end
end
function Ceu.leve(root: BasePart)
	star(root, 36, 75, 0.7)
end
function Ceu.estrela(root: BasePart): () -> ()
	return star(root, 40, 45, 1.3)
end

-- O alvo boia numa bolha que balanca a cada golpe, ate "Travado" sumir.
function Ceu.bolha(model: Model)
	local body, humanoid = model:FindFirstChild("HumanoidRootPart") :: BasePart?, model:FindFirstChildOfClass("Humanoid")
	if not body or not humanoid then
		return
	end
	local floor = util.groundY(body)
	local anchor = newAnchor(CFrame.new(body.Position))
	local shell = solid(anchor, Enum.PartType.Ball, Vector3.one, Color3.fromRGB(255, 176, 160), Enum.Material.ForceField)
	local inner = solid(anchor, Enum.PartType.Ball, Vector3.one, Color3.fromRGB(255, 206, 196), Enum.Material.Glass)
	local bands = { Energia.peca(anchor, "arco", "fita_ruina"), Energia.peca(anchor, "arco", "fita_astral") }
	local shadow = Energia.peca(anchor, "plano", "anel_fumaca")
	local motes, rocks = {}, {}
	for i = 1, 9 do
		motes[i] = { part = Energia.peca(anchor, "plano", "estrela_astral"), a = rnd(0, TAU), b = rnd(-1, 1), v = rnd(0.6, 1.6) }
		rocks[i] = { part = util.rock(anchor), a = rnd(0, TAU), r = rnd(2, 4.5), v = rnd(0.8, 2) }
	end
	local light = util.newLight(anchor, Color3.fromRGB(255, 170, 140), 14)
	anchor.Parent = workspace
	local health, hit = humanoid.Health, -10
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or not model:GetAttribute("Travado") or t > 11) then
			freeAt = t
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.4 then
			finished = true
			anchor:Destroy()
			return
		end
		if humanoid.Health < health then
			hit = t
		end
		health = humanoid.Health
		local at = if freeAt then anchor.Position else body.Position
		anchor.Position = at
		local wobble = math.sin((t - hit) * 28) * math.exp(-5 * (t - hit)) * 0.9
		local live, size = smooth(t / 0.15) * (1 - smooth(since / 0.3)), 7.4 * easeOut(t / 0.25) * (1 + 0.5 * easeOut(since / 0.3))
		shell.Size, shell.Position, shell.Transparency = Vector3.one * (size + wobble), at, 1 - live
		inner.Size, inner.Position, inner.Transparency = Vector3.one * (size + wobble) * 0.97, at, 1 - 0.18 * live
		for i, part in bands do
			local wide = size * (1.06 + 0.06 * i) + wobble * 1.5
			show(part, CFrame.new(at) * CFrame.Angles(0.5 * (i * 2 - 3), t * (if i == 1 then 2.4 else -1.8), 0.35), Vector3.new(wide, 1, wide), 0.7 * live)
		end
		show(shadow, CFrame.new(at.X, floor + 0.12, at.Z) * CFrame.Angles(math.pi / 2, 0, t * 0.7), Vector3.new(8, 8, 0.05), 0.55 * live)
		for _, m in motes do
			local a = m.a + t * m.v
			face(m.part, at + Vector3.new(math.cos(a), m.b * 0.8, math.sin(a)) * size * 0.56, 0.9 + 0.4 * math.sin(t * 7 + m.a), t, live)
		end
		for _, r in rocks do -- o chao em volta tambem perde o peso
			local up = (1 - math.exp(-t * r.v)) * 4 * (1 - smooth(since / 0.3))
			r.part.CFrame = CFrame.new(at.X + math.cos(r.a + t * 0.3) * r.r, floor + up + 0.15 * math.sin(t * 2 + r.a), at.Z + math.sin(r.a + t * 0.3) * r.r) * CFrame.Angles(t * r.v, t, 0)
			r.part.Transparency = 1 - live
		end
		light.Brightness = 1.3 * live
	end)
end

-- Seis estrelas cercam o alvo; cada linha que as liga e um golpe (tempos de Combate: 0.5 + 0.12 por golpe).
function Ceu.constelacao(root: BasePart)
	local target: BasePart? = Mira.alvo(root, 48)
	local lost = root.Position + root.CFrame.LookVector * 18
	local weapon = root.Parent and root.Parent:FindFirstChild("Espada")
	local from = if weapon and weapon:IsA("BasePart") then weapon.CFrame * Vector3.new(0, 0, -3) else root.Position + UP * 2
	local tint = Ataques.tom(root.Parent, "lamina")
	local anchor = newAnchor(CFrame.new(from))
	local points, lines = {}, {}
	for i = 1, 6 do
		local a = i / 6 * TAU
		points[i] = { star = Energia.peca(anchor, "plano", "estrela_astral"), halo = Energia.peca(anchor, "plano", "estouro_" .. tint), off = Vector3.new(math.cos(a) * 5, math.sin(a * 2) * 2.2 + 0.8, math.sin(a) * 5) }
		lines[i] = { thin = solid(anchor, Enum.PartType.Block, Vector3.one, PALE, Enum.Material.Neon), bolt = Energia.raio(anchor, tint), cut = Energia.peca(anchor, "plano", "estrela_" .. tint) }
	end
	local order = { 1, 4, 6, 3, 5, 2, 1 } -- cada linha atravessa o alvo
	local light = util.newLight(anchor, GOLD, 18)
	anchor.Parent = workspace
	animate(1.8, function(t)
		local center = if target and target.Parent then target.Position else lost
		anchor.Position = center
		local fade = 1 - smooth((t - 1.35) / 0.4)
		local function spot(i: number): Vector3
			local late = (i - 1) * 0.05
			local u = smooth((t - late) / 0.24)
			return from:Lerp(center + points[i].off, u) + UP * math.sin(u * math.pi) * 2.5
		end
		for i, p in points do
			local on = smooth((t - (i - 1) * 0.05) / 0.06) * fade
			face(p.halo, spot(i), 1.8, t * 4, 0.8 * on)
			face(p.star, spot(i), 2.6 + 0.5 * math.sin(t * 18 + i), -t * 3, on)
		end
		for i, l in lines do
			local since = t - (0.5 + 0.12 * i - 0.03)
			local a, b = spot(order[i]), spot(order[i + 1])
			local tip = a:Lerp(b, easeOut(since / 0.08))
			local on = if since > 0 then 1 else 0
			local length = math.max((tip - a).Magnitude, 0.05)
			l.thin.Size = Vector3.new(1, 1, 0) * (0.1 + 0.25 * (1 - smooth(since / 0.2))) + Vector3.zAxis * length
			l.thin.CFrame, l.thin.Transparency = CFrame.lookAt((a + tip) / 2, tip + UP * 0.001), 1 - on * fade
			if length > 0.2 then
				Energia.esticar(l.bolt, a, tip, 2.4, on * (1 - smooth((since - 0.05) / 0.25)))
			end
			face(l.cut, center, 7 * easeOut(since / 0.1), i, on * (1 - smooth(since / 0.2)))
		end
		light.Brightness = 1.8 * fade
	end)
	task.delay(1.85, anchor.Destroy, anchor)
end

-- a final, Fim do Ceu, fica em EfeitosPlanetas
Ceu.util = { newPlanet = newPlanet, PLANETS = PLANETS, solid = solid, toward = toward }

return Ceu
