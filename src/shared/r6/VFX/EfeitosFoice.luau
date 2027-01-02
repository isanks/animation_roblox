--!strict
-- VFX da Minguante, a foice. Lua e luaEstoura: a marca que cada golpe acende sobre o alvo e o golpe que a derruba (poder "lua", no
-- modulo Poderes do servidor). Noite Cheia, a final: quatro ceifas acendem as fases, a lua nasce, ele mergulha e ela se parte ao meio.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local cena = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face
local emitter, veil, wave = cena.emitter, cena.veil, cena.wave

local V, rgb, TAU, PI = Vector3.new, Color3.fromRGB, math.pi * 2, math.pi
local FLAT, UP, WHITE = V(1, 0, 1), Vector3.yAxis, Color3.new(1, 1, 1)
local VIOLET, LILAC, INK, DUSK = rgb(138, 62, 255), rgb(222, 196, 255), rgb(12, 5, 28), rgb(92, 54, 168)
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"

local Foice: { [string]: any } = {}

-- faiscas lilases que saem de um ponto
local function dust(parent: Instance, count: number, size: number, speed: number, up: number?)
	local e = emitter(parent, SPARK, { LILAC, VIOLET }, function(e)
		e.Size, e.LightEmission, e.Brightness = NumberSequence.new(size, 0), 1, 2.2
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.35, 0.9), NumberRange.new(speed * 0.4, speed), 3
		e.Acceleration = V(0, up or 0, 0)
	end)
	e:Emit(count)
	Debris:AddItem(e, 1.2)
end
local function veilOf(parent: Instance, count: number, size: number, speed: number)
	local e = emitter(parent, SMOKE, { rgb(58, 28, 112), INK }, function(e)
		e.Size, e.Transparency = NumberSequence.new(size * 0.5, size), veil(0.55)
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.6, 1.1), NumberRange.new(speed * 0.4, speed), 2.5
	end)
	e:Emit(count)
	Debris:AddItem(e, 1.4)
end
-- a meia-lua deitada no plano de um corte que voa para `look`, inclinada `roll`; a barriga vai na frente
local function blade(at: Vector3, look: Vector3, roll: number): CFrame
	local side = look:Cross(UP).Unit
	local y = side * math.cos(roll) + look:Cross(side).Unit * -math.sin(roll)
	return CFrame.fromMatrix(at, -look, y)
end
local function flat(part: MeshPart?, cframe: CFrame, size: number, alpha: number)
	show(part, cframe, V(size, size, 0.05), alpha)
end

---------------------------------------------------------------- o combo

-- A volta inteira solta meias-luas em roda, rente ao chao, com poeira levantada pelo vento da lamina.
function Foice.roda(root: BasePart, count: number)
	local anchor = newAnchor(root.CFrame)
	local moons = {}
	for i = 1, count do
		moons[i] = { part = Energia.peca(anchor, "plano", "corte_lua"), a = i / count * TAU, late = 0.02 + 0.24 * i / count, tilt = rnd(-0.3, 0.3), far = rnd(8.5, 11) }
	end
	anchor.Parent = workspace
	local start = math.atan2(-root.CFrame.LookVector.Z, root.CFrame.LookVector.X) - PI / 2
	local center = root.Position
	task.delay(0.12, function()
		wave(V(center.X, util.groundY(root) + 0.1, center.Z), 8, 0.6, DUSK, 0.45)
	end)
	animate(0.8, function(t: number)
		if root.Parent then
			center = center:Lerp(root.Position, 0.3)
		end
		for _, m in moons do
			local u = math.clamp((t - m.late) / 0.45, 0, 1)
			local dir = CFrame.Angles(0, start + m.a + 0.5 * easeOut(u), 0) * Vector3.xAxis
			local alpha = if u <= 0 then 0 else 0.95 * (1 - smooth((u - 0.35) / 0.65))
			flat(m.part, blade(center + dir * (4 + (m.far - 4) * easeOut(u)) + UP * 0.1, dir, m.tilt), 3 + 2.2 * easeOut(u), alpha)
		end
	end)
	Debris:AddItem(anchor, 0.9)
end

---------------------------------------------------------------- as marcas de lua

local marks: { [Model]: BasePart } = setmetatable({}, { __mode = "k" }) :: any
local function above(model: Model): Vector3?
	local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
	return if head and head:IsA("BasePart") then head.Position + UP * (head.Size.Y * 0.5 + 1.9) else nil
end
local function behind(at: Vector3, far: number): Vector3 -- um pouco para tras, visto da camera
	local camera = workspace.CurrentCamera
	return if camera then at + (at - camera.CFrame.Position).Unit * far else at
end

-- Um acerto: a lua sobre a cabeca do alvo cresce uma fase (1 crescente, 2 meia, 3 cheia).
function Foice.lua(_character: Model, _root: BasePart, model: Model?, count: number)
	local start = model and above(model)
	if not model or not start then
		return
	end
	if marks[model] then
		marks[model]:Destroy()
	end
	local anchor = newAnchor(CFrame.new(start))
	marks[model] = anchor
	local glow, moon, flash = Energia.peca(anchor, "plano", "brilho_lua"), Energia.peca(anchor, "plano", "fase_" .. ({ 1, 2, 4 })[count]), Energia.peca(anchor, "plano", "estrela_vortice")
	anchor.Parent = workspace
	dust(anchor, 5 + 3 * count, 0.24, 9)
	Sons.tocar("lua" .. math.clamp(count, 1, 3), start)
	local gone: number? = nil
	animate(6, function(t: number)
		if marks[model] ~= anchor then
			return
		end
		local at = above(model)
		if not gone and (not at or model:GetAttribute("Derrotado") or t > 5.4) then
			gone = t
		end
		anchor.Position = at or anchor.Position
		local here = anchor.Position + UP * 0.14 * math.sin(t * 2.2)
		local alpha = if gone then 1 - smooth((t - gone) / 0.5) else 1
		local size = (2.3 + 0.35 * count) * easeOut(t / 0.1) * (1 + 0.5 * math.exp(-8 * t) * math.cos(t * 18))
		face(glow, behind(here, 0.4), size * (1.9 + 0.12 * math.sin(t * 3)), 0, 0.55 * alpha)
		face(moon, here, size, 0.42, alpha)
		face(flash, behind(here, -0.3), (2.5 + count) * easeOut(t / 0.1), 0.8 + t * 3, 1 - smooth(t / 0.28))
	end)
	Debris:AddItem(anchor, 6.1)
end

-- O ultimo golpe: a lua desce no alvo e estoura em meias-luas, uma por marca.
function Foice.luaEstoura(_character: Model, _root: BasePart, model: Model?, count: number)
	local start = model and above(model)
	local body = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not start or not body then
		return
	end
	if marks[model] then
		marks[model]:Destroy()
		marks[model] = nil
	end
	local full = count >= 3
	local anchor = newAnchor(CFrame.new(start))
	local glow, moon, star = Energia.peca(anchor, "plano", "brilho_lua"), Energia.peca(anchor, "plano", "fase_" .. ({ 1, 2, 4 })[count]), Energia.peca(anchor, "plano", "estrela_vortice")
	local cuts = {}
	for i = 1, count do
		cuts[i] = { a = Energia.peca(anchor, "plano", "corte_lua"), b = Energia.peca(anchor, "plano", "corte_lua"), roll = i / count * TAU + rnd(-0.3, 0.3), turn = if i % 2 == 0 then 1 else -1 }
	end
	local light = util.newLight(anchor, VIOLET, 22)
	anchor.Parent = workspace
	local hit = false
	local reach = if full then 15 else 7.5 + 1.5 * count
	animate(1, function(t: number)
		local fall = math.clamp(t / 0.18, 0, 1) ^ 2
		local chest = if body.Parent then body.Position else anchor.Position
		if not hit then
			anchor.Position = (start :: Vector3):Lerp(chest, fall)
		end
		local since = t - 0.18
		if since >= 0 and not hit then
			hit = true
			dust(anchor, 12 + 9 * count, 0.36, 20 + 6 * count)
			veilOf(anchor, 4 + 3 * count, 3 + count, 10)
			wave(V(chest.X, util.groundY(body), chest.Z), reach * 0.7, 0.8, DUSK, if full then 0.9 else 0.5)
			Sons.tocar(if full then "luaCheia" else "luaQuebra", chest)
		end
		local before = if since < 0 then 1 else 0
		face(moon, anchor.Position, 3.2 * (1 - 0.3 * fall), 0.42 - 3 * fall, before)
		face(glow, behind(anchor.Position, 0.4), if since < 0 then 6 else reach * (0.5 + 0.6 * easeOut(since / 0.2)), 0, if since < 0 then 0.6 else 0.95 * (1 - smooth(since / 0.5)))
		face(star, behind(anchor.Position, -1), reach * 0.95 * easeOut(since / 0.1), 0.5 + since, if since < 0 then 0 else 1 - smooth(since / 0.3))
		for i, c in cuts do
			local u = math.clamp((since - 0.03 * (i - 1)) / 0.55, 0, 1)
			local alpha = if u <= 0 then 0 else 1 - smooth((u - 0.3) / 0.7)
			face(c.a, anchor.Position, reach * (0.55 + 0.6 * easeOut(u * 1.6)), c.roll + c.turn * 2.1 * easeOut(u * 1.3), alpha)
			face(c.b, behind(anchor.Position, -0.5), reach * (0.35 + 0.35 * easeOut(u * 1.6)), c.roll + PI - c.turn * 1.6 * easeOut(u * 1.3), 0.8 * alpha)
		end
		light.Brightness = if since < 0 then 1 else 2 * (1 - smooth(since / 0.5))
	end)
	Debris:AddItem(anchor, 1.3)
end

---------------------------------------------------------------- Noite Cheia

-- Abertura: a meia-lua corre rente ao chao ate pegar alguem. Alcance e velocidade iguais a Combate.
function Foice.lancar(root: BasePart): () -> ()
	local look = (root.CFrame.LookVector * FLAT).Unit
	local floor = util.groundY(root)
	local start = V(root.Position.X, floor + 1.7, root.Position.Z) + look * 2
	local anchor = newAnchor(CFrame.new(start))
	local waves = {}
	for i, roll in { 0.5, 0.86, 0.68 } do
		waves[i] = { part = Energia.peca(anchor, "plano", "corte_lua"), roll = roll, late = 0.05 * (i - 1) }
	end
	local glow = Energia.peca(anchor, "plano", "brilho_lua")
	local scars = {}
	for i = 1, 7 do
		scars[i] = { part = Energia.raio(anchor, if i % 2 == 0 then "sombra" else "vortice"), from = start + look * 5.2 * (i - 1) - UP * 1.6, to = start + look * 5.2 * i - UP * 1.6, late = 5.2 * (i - 1) / 80 }
	end
	local tip = Instance.new("Attachment")
	tip.Parent = anchor
	local smoke = emitter(tip, SMOKE, { rgb(58, 28, 112), INK }, function(e)
		e.Size, e.Transparency, e.Rate = NumberSequence.new(1, 3.2), veil(0.6), 90
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.4, 0.8), NumberRange.new(1, 6), 2
	end)
	local shine = emitter(tip, SPARK, { LILAC, VIOLET }, function(e)
		e.Size, e.LightEmission, e.Brightness, e.Rate = NumberSequence.new(0.34, 0), 1, 2, 110
		e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(0.3, 0.7), NumberRange.new(3, 12), V(0, 6, 0)
	end)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(1.3, function(t: number)
		now = t
		local far = math.min(36, 80 * math.min(t, stopped or 9))
		if far >= 36 and not stopped then
			stopped = t
		end
		local fade = if stopped then 1 - smooth((t - stopped) / 0.28) else 1
		tip.WorldPosition = start + look * far
		smoke.Enabled, shine.Enabled = not stopped, not stopped
		for _, w in waves do
			local back = math.max(0, far - 80 * w.late)
			flat(w.part, blade(start + look * back, look, w.roll), (5.5 + 3.5 * far / 36) * (1 - 1.6 * w.late), (if t > w.late then 1 else 0) * fade * (1 - 5 * w.late))
		end
		face(glow, start + look * far, 9, 0, 0.5 * fade)
		for _, s in scars do
			local u = math.clamp((math.min(t, stopped or 9) - s.late) / 0.06, 0, 1)
			Energia.esticar(s.part, s.from, s.from:Lerp(s.to, u), 1.7, (if u > 0.05 then 0.9 else 0) * (1 - smooth((t - s.late - 0.35) / 0.5)), UP)
		end
	end)
	Debris:AddItem(anchor, 1.6)
	return function()
		stopped = stopped or now
	end
end

-- segundos da cena, iguais aos da animacao NoiteCheia e dos planos em Cena
local FAR, NIGHT, CUTS = 12, 0.5, { 1.35, 1.7, 2.05, 2.4 }
local GATHER, DIVE, THROUGH, BREAK = 2.58, 4.12, 4.38, 5
local TILT = 0.3 -- inclinacao do ultimo corte, a mesma no alvo e na lua
local MOON, WIDE, EYE = V(0, 25.5, 31), 33, V(0.5, 2.7, -26.5) -- EYE = a camera do plano da silhueta
local DAWN = 6 -- o dia volta junto com o corte para o ultimo plano
-- Com parede ou teto no caminho a lua nasce mais perto e menor: dali ela parece do mesmo tamanho. Devolve a escala.
local function room(stage: CFrame, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore
	local eye, k = stage * EYE, 1
	for _, to in { MOON, MOON + V(WIDE * 0.42, 0, 0), MOON - V(WIDE * 0.42, 0, 0), MOON + V(0, WIDE * 0.42, 0) } do
		local ray = stage * to - eye
		local hit = workspace:Raycast(eye, ray, params)
		if hit then
			k = math.min(k, hit.Distance / ray.Magnitude * 0.92)
		end
	end
	return math.max(k, 0.66)
end
local active: { [Model]: () -> () } = {}
function Foice.noite(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local torso = character:FindFirstChild("Torso") :: BasePart
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local floor = util.groundY(root)
	local ground = V(root.Position.X, floor, root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local near = room(stage, { character, (if victim then victim.Parent else character) :: Instance })
	local spot, sky = stage * V(0, 0, -FAR), stage * EYE:Lerp(MOON, near)
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder
	local shade = Energia.peca(anchor, "plano", "brilho_sombra") -- a noite que se espalha pelo chao
	local shackles = { Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "corte_lua") }
	local discs = {}
	for i, at in CUTS do
		discs[i] = {
			at = at, home = stage * V(({ -9.5, -3.5, 3.5, 9.5 })[i], ({ 8, 11, 11, 8 })[i], -FAR - 5), roll = ({ 0.62, 0.45, 0.9, 1.2 })[i],
			dark = Energia.peca(anchor, "plano", "fase_0"), lit = Energia.peca(anchor, "plano", "fase_" .. i), flash = Energia.peca(anchor, "plano", "estrela_vortice"),
			fly = { Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "corte_lua") },
			slash = { Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "corte_lua") },
		}
	end
	local halves = { Energia.peca(anchor, "meia1", "planeta_lunar"), Energia.peca(anchor, "meia2", "planeta_lunar") }
	local halo, flare, seam = Energia.peca(anchor, "plano", "brilho_lua"), Energia.peca(anchor, "plano", "estouro_vortice"), Energia.peca(anchor, "plano", "brilho_lua")
	local lamp = newAnchor(CFrame.new(stage * (EYE:Lerp(MOON, near) - V(0, 0, 20 * near))))
	lamp.Parent = anchor
	local moonlight, light = util.newLight(lamp, rgb(226, 208, 255), 60), util.newLight(anchor, VIOLET, 34)
	local rush = { Energia.peca(anchor, "tubo", "tubo_vortice"), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local great = { Energia.peca(anchor, "plano", "corte_lua"), Energia.peca(anchor, "plano", "corte_lua") }
	local line = Instance.new("Part") -- o corte que fica no ar
	line.Anchored, line.CanCollide, line.CanQuery, line.CanTouch, line.CastShadow = true, false, false, false, false
	line.Material, line.Color, line.Transparency, line.Size, line.Parent = Enum.Material.Neon, LILAC, 1, V(1, 0.1, 0.1), anchor
	local shards = {}
	for i = 1, 16 do
		local a = i / 16 * TAU + rnd(-0.2, 0.2)
		shards[i] = { part = Energia.peca(anchor, "plano", "corte_lua"), v = stage:VectorToWorldSpace(V(math.cos(a) * rnd(7, 20), rnd(8, 30), math.sin(a) * rnd(4, 12))), spin = rnd(-9, 9), size = rnd(1.4, 4.2), roll = rnd(0, TAU) }
	end
	local motes = Instance.new("Part")
	motes.Size, motes.Transparency, motes.Anchored, motes.CanCollide, motes.CanQuery, motes.CanTouch = V(54, 1, 54), 1, true, false, false, false
	motes.CFrame, motes.Parent = stage * CFrame.new(0, 0.6, -5), anchor
	local rise = emitter(motes, SPARK, { LILAC, VIOLET }, function(e)
		e.Size, e.LightEmission, e.Brightness = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.26), NumberSequenceKeypoint.new(1, 0) }), 1, 1.6
		e.Lifetime, e.Speed, e.EmissionDirection, e.SpreadAngle = NumberRange.new(1.6, 3), NumberRange.new(1.5, 4), Enum.NormalId.Top, Vector2.new(20, 20)
	end)
	local core = newAnchor(CFrame.new(spot + UP * 3))
	core.Parent = anchor
	local shape, stain = Instance.new("Highlight"), Instance.new("Highlight") -- a silhueta diante da lua e o alvo marcado
	shape.FillColor, shape.OutlineColor, shape.FillTransparency, shape.OutlineTransparency, shape.DepthMode, shape.Adornee, shape.Parent = INK, rgb(186, 140, 255), 1, 1, Enum.HighlightDepthMode.Occluded, character, folder
	stain.FillColor, stain.OutlineColor, stain.FillTransparency, stain.OutlineTransparency, stain.DepthMode, stain.Parent = LILAC, WHITE, 1, 1, Enum.HighlightDepthMode.Occluded, folder
	if victim then
		stain.Adornee = victim.Parent :: Model
	end
	local tone = Instance.new("ColorCorrectionEffect")
	local clock = Lighting.ClockTime
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace

	local now, finished, night = 0, false, false
	local struck: number? = nil
	local did: { [string]: boolean } = {}
	local function once(name: string, when: boolean): boolean
		if when and not did[name] then
			did[name] = true
			return true
		end
		return false
	end
	local function dawn()
		if night then
			night = false
			Lighting.ClockTime = clock
		end
	end
	local function finish()
		if not finished then
			finished = true
			dawn()
			tone:Destroy()
			folder:Destroy()
			active[character] = nil
		end
	end
	animate(9, function(t: number)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if since > 2 or (not struck and t > BREAK + 2) then
			finish()
			return
		end
		if mine and t > NIGHT and not night and not struck then
			night = true
			Lighting.ClockTime = 0
		end
		local seen = if victim and victim.Parent and not struck then victim.Position else spot + UP * 3
		local open = smooth((t - 0.1) / 0.7) * (1 - smooth((since - 0.5) / 0.9))
		flat(shade, CFrame.new(ground:Lerp(spot, 0.5) + UP * 0.08) * CFrame.Angles(-PI / 2, 0, 0), 20 + 90 * smooth(t / 0.9), 0.95 * open)
		rise.Rate = 70 * open
		-- 1. meias-luas fecham em volta do alvo e giram, segurando-o
		local grip = smooth(t / 0.12) * (1 - smooth((t - THROUGH) / 0.1))
		for i, part in shackles do
			local wide = 4.6 + 0.9 * i + 9 * (1 - easeOut((t - 0.04 * i) / 0.25))
			flat(part, CFrame.new(seen) * CFrame.Angles(0, t * (if i == 2 then -3.4 else 2.8) + i * 2.1, 0) * CFrame.Angles(PI / 2 + 0.22 * math.cos(i * 2), 0.25 * math.sin(i * 2), 0), wide, 0.85 * grip)
		end
		-- 2. as fases: cada ceifa atravessa o alvo e acende um disco
		local pull = smooth((t - GATHER) / 0.34)
		local jolt = 0
		for i, d in discs do
			local born = smooth((t - 0.75 - 0.09 * i) / 0.3)
			local lit = t - d.at - 0.1
			local at = d.home:Lerp(sky, pull) + UP * 0.25 * math.sin(t * 1.7 + i)
			local size = 5.6 * (1 + 0.45 * math.exp(-9 * math.max(0, lit)) * (if lit > 0 then 1 else 0)) * (1 - 0.3 * pull)
			local there = born * (1 - smooth((pull - 0.7) / 0.3))
			face(d.dark, at, size, 0.42, if lit > 0 then 0 else 0.8 * there)
			face(d.lit, at, size, 0.42, if lit > 0 then there else 0)
			face(d.flash, behind(at, -0.4), 11 * easeOut(lit / 0.1), lit * 2 + i, if lit > 0 then 1 - smooth(lit / 0.35) else 0)
			local go = (t - d.at) / 0.1
			for k, part in d.fly do
				flat(part, blade((stage * V(0, 3, -2.5)):Lerp(seen, math.clamp(go, 0, 1)), look, (if i % 2 == 1 then 1 else -1) * (d.roll + 0.3 * (k - 1))), 8.5, if go > 0 and go < 1.25 then 0.95 else 0)
			end
			for k, part in d.slash do
				local u = math.clamp((lit - 0.03 * (k - 1)) / 0.34, 0, 1)
				local turn = (if i % 2 == 1 then 1 else -1) * (if k == 1 then 1 else -1)
				face(part, behind(seen, -1.5), (13 - 3.5 * k) * (0.75 + 0.35 * easeOut(u)), i * 1.9 + k * PI + turn * 1.5 * easeOut(u), if u <= 0 then 0 else 1 - smooth((u - 0.25) / 0.75))
			end
			if once("corte" .. i, lit > 0) then
				core.Position = seen
				dust(core, 16, 0.34, 24)
				veilOf(core, 4, 3.4, 8)
			end
			if lit > 0 then
				jolt = math.max(jolt, 1 - smooth(lit / 0.2))
			end
		end
		-- 3. a lua nasce atras dele
		local full = easeOut((t - GATHER - 0.2) / 0.5)
		local wide = WIDE * near * (0.2 + 0.8 * full) * (1 + 0.05 * smooth((t - 3) / 2))
		local there = if t > GATHER + 0.2 then smooth((t - GATHER - 0.2) / 0.2) else 0
		local gone = smooth((t - DAWN + 0.3) / 0.3)
		local open2 = easeOut(since / 1.1)
		local facing = CFrame.lookAt(sky, spot + UP * 4) -- o lado inteiro dela olha para o alvo
		local tilt = facing * CFrame.Angles(0, 0, TILT)
		for k, half in halves do
			local s = if k == 1 then 1 else -1
			local slip = if struck then V(s * 7 * open2, s * (0.7 + 4.5 * open2), 0) else Vector3.zero
			show(half, tilt * CFrame.new(slip) * CFrame.Angles(0, 0, s * 0.22 * open2 + PI / 2), Vector3.one * wide, (if there > 0.97 and gone < 0.02 then 1 else there * (1 - gone)))
			if half and there > 0.97 and gone < 0.02 then
				half.Transparency = 0
			end
		end
		flat(halo, facing * CFrame.new(0, 0, 14), wide * 2.5, 0.8 * there * (1 - gone))
		flat(flare, facing * CFrame.new(0, 0, 15) * CFrame.Angles(0, 0, t * 0.1), wide * 1.9, 0.35 * there * (1 - gone))
		show(seam, tilt * CFrame.new(0, 0, -wide * 0.3), V(wide * 2.2, wide * (0.12 + 0.5 * open2), 0.05), if struck then (1 - smooth((since - 0.35) / 0.8)) else 0.9 * smooth((t - THROUGH - 0.08) / 0.1) * (0.35 + 0.1 * math.sin(t * 40)))
		moonlight.Brightness = (3 - 2.3 * smooth((t - THROUGH) / 0.1)) * there * (1 - gone) -- de perto, menos luz para nao estourar
		local dark = smooth((t - 2.9) / 0.25) * (1 - smooth((t - DIVE + 0.02) / 0.12))
		shape.FillTransparency, shape.OutlineTransparency = 1 - 0.9 * dark, 1 - 0.85 * dark
		if once("salto", t > 2.74) then
			wave(ground, 9, 0.9, DUSK, 0.9)
		end
		-- 4. o mergulho por dentro do alvo e a linha que fica
		local dive = smooth((t - DIVE) / 0.08) * (1 - smooth((t - THROUGH - 0.05) / 0.22))
		local high, low = stage * V(0, 15, 0), stage * V(0, 3, -16)
		local tip = high:Lerp(low, math.clamp((t - DIVE) / (THROUGH - DIVE), 0, 1))
		local length = math.max(1, (tip - high).Magnitude)
		for i, part in rush do
			show(part, CFrame.lookAt((high + tip) / 2, tip + (tip - high).Unit * 0.01 + look * 0.01) * CFrame.Angles(0, 0, t * 18 * (3 - 2 * i)), V(2.6 + 1.6 * i, 2.6 + 1.6 * i, length), (1 - 0.35 * (i - 1)) * dive)
		end
		local cutting = t - THROUGH
		for k, part in great do
			local u = math.clamp((cutting - 0.03 * (k - 1)) / 0.42, 0, 1)
			flat(part, blade(seen - look * 3 + look * 5 * easeOut(u), look, TILT + 0.16 * (k - 1)), 19 + 11 * easeOut(u) - 5 * k, if u <= 0 then 0 else 1 - smooth((u - 0.2) / 0.8))
		end
		local strung = if cutting > 0 then easeOut(cutting / 0.12) else 0
		local thin = if struck then 0.5 * math.exp(-9 * since) else 0.05 + 0.3 * math.exp(-12 * math.max(0, cutting))
		line.Size, line.CFrame = V(math.max(0.1, 110 * strung), thin, thin), CFrame.fromMatrix(spot + UP * 3, stage.RightVector, UP) * CFrame.Angles(0, 0, -TILT)
		line.Transparency = if cutting <= 0 or since > 0.3 then 1 else 0
		if once("corteFim", cutting > 0) then
			core.Position = seen
			dust(core, 26, 0.4, 34)
		end
		stain.FillTransparency = 1 - math.max(0.75 * jolt, if cutting > 0 and not struck then 0.35 else 0)
		stain.OutlineTransparency = 1 - math.max(0.6 * jolt, if cutting > 0 and not struck then 0.8 else 0)
		anchor.Position = if t < 2.7 then seen else torso.Position
		light.Brightness = math.max((if t > THROUGH then 0.3 else 1.2) * open * (1 - dark), 4 * jolt, if struck then 3.5 * math.exp(-5 * since) else 0)
		-- 5. cacos de lua
		for _, s in shards do
			local at = spot + UP * 3 + s.v * since - UP * 15 * since * since
			face(s.part, V(at.X, math.max(at.Y, floor + 0.5), at.Z), s.size * (1 - 0.4 * smooth(since / 1.5)), s.roll + s.spin * since, if struck then 1 - smooth((since - 0.7) / 0.8) else 0)
		end
		local cold = smooth(t / 0.6) * (1 - smooth((since - 0.35) / 0.8))
		local hush = smooth((t - THROUGH) / 0.05) * (if struck then 1 - smooth(since / 0.12) else 1)
		local white = (if cutting > 0 then 0.28 * math.exp(-11 * cutting) else 0) + (if struck then 0.34 * math.exp(-5 * since) else 0)
		tone.Brightness, tone.Contrast, tone.Saturation = -0.03 * cold + white, 0.12 * cold + 0.22 * hush, -0.12 * cold - 0.85 * hush
		tone.TintColor = WHITE:Lerp(rgb(224, 208, 255), cold)
		if struck and t > DAWN then
			dawn()
		end
	end)
	active[character] = function()
		if not struck then
			struck = now
			core.Position = spot + UP * 3
			dust(core, 60, 0.5, 52, -8)
			veilOf(core, 16, 7, 22)
			Ataques.pancada(spot + UP * 0.1, 14, "vortice")
			wave(spot, 22, 1.2, DUSK, 1)
		end
	end
	return finish
end
function Foice.partir(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

-- pecas usadas tambem por EfeitosLua, as outras quatro habilidades
Foice.util = { dust = dust, veilOf = veilOf, blade = blade, flat = flat, wave = wave }

return Foice
