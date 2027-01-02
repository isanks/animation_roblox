--!strict
-- VFX da lanca: Helice, Cravar (sombra presa), Mil Agulhas e Queda do Falcao, a final. Vento, penas e linhas finas.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo

local Falcao = {}

local FLAT, UP, TAU = Vector3.new(1, 0, 1), Vector3.yAxis, math.pi * 2
local WHITE, WIND = Color3.new(1, 1, 1), Color3.fromRGB(150, 220, 255)

local function solid(parent: Instance, size: Vector3, color: Color3, material: Enum.Material, round: boolean?): Part
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = size, color, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	if round then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
	end
	p.Parent = parent
	return p
end
local function newFeather(parent: Instance, size: number, color: Color3?): Part
	return solid(parent, Vector3.new(0.32, 0.05, 1.3) * size, if math.random() < 0.3 then color or WIND else WHITE, Enum.Material.Neon, true)
end
-- as habilidades na cor da arma (o tridente): paleta, a tinta escura que vai por baixo e a cor viva. owner = personagem ou nome da arma
local function colors(owner: any): (string, string, Color3)
	local own = Ataques.tom(owner, "lamina")
	if own == "lamina" then
		return own, "sombra", WIND
	end
	return own, Energia.escura(own), Ataques.CORES[own]:Lerp(WHITE, 0.3)
end

-- Lanca de vento: haste fina, ponta de folha e duas penas no cabo. Aponta para -Z.
type Spear = (CFrame, number) -> ()
local function newWindSpear(parent: Instance, owner: any?): Spear
	local tint, _, color = colors(owner)
	local shaft = solid(parent, Vector3.new(0.13, 0.13, 6), WHITE, Enum.Material.Neon)
	local tip = solid(parent, Vector3.new(0.6, 0.14, 1.9), color, Enum.Material.Neon, true)
	local wings = { newFeather(parent, 0.9, color), newFeather(parent, 0.9, color) }
	local glow = Energia.peca(parent, "tubo", "tubo_" .. tint)
	return function(at, alpha)
		shaft.CFrame, tip.CFrame = at, at * CFrame.new(0, 0, -3.5)
		shaft.Transparency, tip.Transparency = 1 - 0.85 * alpha, 1 - alpha
		for i, wing in wings do
			local side = i * 2 - 3
			wing.CFrame, wing.Transparency = at * CFrame.new(0.3 * side, 0, 2.4) * CFrame.Angles(0, 0.4 * side, 0), 1 - 0.8 * alpha
		end
		show(glow, at, Vector3.new(0.9, 0.9, 7), 0.6 * alpha)
	end
end
-- Copia da lanca que esta na mao.
local function newSpear(parent: Instance, character: Instance?): Spear
	local weapon = character and character:FindFirstChild("Espada")
	if not weapon or not weapon:IsA("BasePart") then
		return newWindSpear(parent)
	end
	local parts = {}
	local function add(item: Instance)
		if item:IsA("BasePart") then
			local p = item:Clone()
			p:ClearAllChildren()
			for _, child in item:GetChildren() do
				if child:IsA("DataModelMesh") then
					child:Clone().Parent = p
				end
			end
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.LocalTransparencyModifier = true, false, false, false, 0
			p.Parent = parent
			table.insert(parts, { part = p, off = weapon.CFrame:ToObjectSpace(item.CFrame), solid = item.Transparency })
		end
	end
	add(weapon)
	for _, item in weapon:GetDescendants() do
		add(item)
	end
	return function(at, alpha)
		for _, p in parts do
			p.part.CFrame, p.part.Transparency = at * p.off, 1 - (1 - p.solid) * alpha
		end
	end
end

local function setHidden(item: Instance?, value: number)
	if not item then
		return
	end
	if item:IsA("BasePart") then
		item.LocalTransparencyModifier = value
	end
	for _, p in item:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then
			(p :: any).LocalTransparencyModifier = value
		end
	end
end
local function hideWeapon(character: Instance?, duration: number)
	local weapon = character and character:FindFirstChild("Espada")
	animate(duration + 0.2, function(t)
		if weapon and weapon.Parent then
			setHidden(weapon, 1 - smooth((t - duration) / 0.15))
		end
	end)
end

-- Penas que saem de `at` e caem balancando.
local function feathers(at: Vector3, count: number, reach: number)
	local anchor = newAnchor(CFrame.new(at))
	local list = {}
	for i = 1, count do
		local a = rnd(0, TAU)
		list[i] = { part = newFeather(anchor, rnd(0.6, 1.1)), dir = Vector3.new(math.cos(a), rnd(-0.3, 1), math.sin(a)) * reach * rnd(0.3, 1), spin = rnd(-6, 6), a = a, life = rnd(0.7, 1.3) }
	end
	local puff = Energia.peca(anchor, "plano", "anel_fumaca")
	anchor.Parent = workspace
	animate(1.35, function(t)
		for _, f in list do
			local u = t / f.life
			f.part.CFrame = CFrame.new(at + f.dir * easeOut(u) - UP * 2.2 * t * t) * CFrame.Angles(math.sin(t * 5 + f.a), f.a + f.spin * t, math.cos(t * 4 + f.a))
			f.part.Transparency = smooth((u - 0.4) / 0.6)
		end
		face(puff, at, reach * 1.3 * easeOut(t / 0.4), t, 0.7 * (1 - smooth(t / 0.5)))
	end)
	task.delay(1.4, anchor.Destroy, anchor)
end

-- Sem mira automatica: a lanca para no primeiro alvo que estiver na linha.
local function inLine(root: BasePart, look: Vector3, reach: number): BasePart?
	local best: BasePart?, nearest = nil, reach
	for _, model in CollectionService:GetTagged("Alvo") do
		local part = model:FindFirstChild("HumanoidRootPart")
		if part and part:IsA("BasePart") and not model:GetAttribute("Derrotado") then
			local offset = (part.Position - root.Position) * FLAT
			local along = offset:Dot(look)
			if along > 0 and along <= nearest and (offset - look * along).Magnitude < 4 then
				best, nearest = part, along
			end
		end
	end
	return best
end

Falcao.naLinha = inLine

-- Arremesso. low = mira a sombra, no chao. Devolve a funcao que apaga a lanca.
local function throw(root: BasePart, reach: number, speed: number, low: boolean): () -> ()
	local look = (root.CFrame.LookVector * FLAT).Unit
	local from = root.Position + look * 2 + UP * 0.8 + root.CFrame.RightVector * 0.8
	local target = inLine(root, look, reach)
	local floor = util.groundY(root)
	local anchor = newAnchor(CFrame.new(from))
	local spear = newSpear(anchor, root.Parent)
	local tint, shade = colors(root.Parent)
	local tail, dark = Energia.peca(anchor, "tubo", "tubo_" .. tint), Energia.peca(anchor, "tubo", "tubo_" .. shade)
	local flare = Energia.peca(anchor, "plano", "estrela_" .. tint)
	local rings = {}
	for i = 1, 4 do
		rings[i] = Energia.peca(anchor, "plano", "anel_fumaca")
	end
	anchor.Parent = workspace
	local stopped: number? = nil
	local total = reach / speed + 0.45
	hideWeapon(root.Parent, if low then 0.45 else total)
	animate(total, function(t)
		local goal = if target and target.Parent then target.Position else from + look * reach
		if low then
			goal = Vector3.new(goal.X, floor + 0.4, goal.Z)
		end
		local span = math.max((goal - from).Magnitude, 1)
		local far = math.min(span, speed * t)
		if not stopped and far >= span then
			stopped = t
			if low and target then
				Ataques.pancada(goal, 3, tint)
			end
		end
		local since = if stopped then t - stopped else 0
		local live = 1 - smooth(since / (if target then 0.08 else 0.3))
		local dir = (goal - from).Unit
		local at = from + dir * far
		local frame = CFrame.lookAt(at, at + dir)
		spear(frame * CFrame.Angles(0, 0, t * 22), live)
		local length = math.max(math.min(far, 9), 0.1)
		show(tail, frame * CFrame.new(0, 0, length / 2) * CFrame.Angles(0, 0, t * 20), Vector3.new(1.1, 1.1, length), 0.8 * live)
		show(dark, frame * CFrame.new(0, 0, length / 2) * CFrame.Angles(0, 0, -t * 15), Vector3.new(1.6, 1.6, length), 0.5 * live)
		face(flare, at + dir * 4, 2.4, t * 6, live)
		for i, ring in rings do -- aneis de ar que ficam pelo caminho
			local u = (far - span * i / 5) / speed + since
			local wide = 1 + 3.5 * easeOut(u / 0.4)
			show(ring, CFrame.lookAt(from + dir * span * i / 5, goal), Vector3.new(wide, wide, 0.05), if u <= 0 then 0 else 0.8 * (1 - smooth(u / 0.4)))
		end
	end)
	task.delay(total + 0.05, anchor.Destroy, anchor)
	return function()
		anchor:Destroy()
	end
end
function Falcao.cravar(root: BasePart)
	throw(root, 34, 85, true)
end
function Falcao.lancar(root: BasePart): () -> ()
	return throw(root, 38, 80, false)
end

-- Coluna de vento e penas; quem esta perto sobe com ela.
function Falcao.helice(root: BasePart)
	local at = Vector3.new(root.Position.X, util.groundY(root), root.Position.Z)
	local anchor = newAnchor(CFrame.new(at))
	local list, bands, lines = {}, {}, {}
	for i = 1, 44 do
		list[i] = { part = newFeather(anchor, rnd(0.8, 1.5)), a = rnd(0, TAU), r = rnd(2.5, 9), late = rnd(0, 0.3), speed = rnd(7, 12), high = rnd(9, 19) }
	end
	for i = 1, 7 do
		bands[i] = Energia.peca(anchor, "arco", if i % 3 == 0 then "fita_sombra" else "fita_lamina")
	end
	for i = 1, 16 do
		lines[i] = { s = util.newStreak(anchor, WHITE, WIND), a = rnd(0, TAU), r = rnd(3, 9), late = rnd(0, 0.35), width = rnd(0.06, 0.18) }
	end
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	anchor.Parent = workspace
	animate(1.25, function(t, x)
		local fade = 1 - smooth((x - 0.5) / 0.5)
		for _, f in list do
			local u = math.max(0, t - f.late)
			local up, a = f.high * easeOut(u / 0.8), f.a + f.speed * u
			local r = f.r * (0.5 + 0.7 * easeOut(u / 0.6))
			f.part.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * r, up + 0.3, math.sin(a) * r)) * CFrame.Angles(0.5, -a, 0.6 * math.sin(t * 8 + f.a))
			f.part.Transparency = if u <= 0 then 1 else 1 - fade
		end
		for i, part in bands do
			local u = math.clamp((t - 0.06 * i) / 0.7, 0, 1)
			local wide = (8 + 2.2 * i) * (0.5 + 0.7 * easeOut(u))
			show(part, CFrame.new(at + UP * (0.5 + 2.1 * i * easeOut(u))) * CFrame.Angles(0.12, t * 13 + i, 0.1), Vector3.new(wide, 1.6, wide), if u <= 0 then 0 else 0.85 * (1 - smooth((u - 0.4) / 0.6)))
		end
		for _, l in lines do
			local u = math.clamp((t - l.late) / 0.5, 0, 1)
			local a = l.a + 5 * u
			local foot = at + Vector3.new(math.cos(a), 0, math.sin(a)) * l.r
			l.s.a.WorldPosition, l.s.b.WorldPosition = foot + UP * 15 * u * u, foot + UP * 15 * easeOut(u)
			l.s.beam.Width0, l.s.beam.Width1 = 0, l.width
			fadeTo(l.s.beam, 0, 0.9 * (if u <= 0 then 0 else 1 - smooth(u)))
		end
		for i, ring in rings do
			local u = math.clamp((t - 0.12 * (i - 1)) / 0.7, 0, 1)
			local wide = 24 * easeOut(u)
			show(ring, CFrame.new(at + UP * 0.2 * i) * CFrame.Angles(math.pi / 2, 0, i + t), Vector3.new(wide, wide, 0.05), if u <= 0 then 0 else 0.85 * (1 - smooth(u)))
		end
	end)
	task.delay(1.3, anchor.Destroy, anchor)
end

-- A sombra do alvo fica pregada por uma lanca de vento; fios escuros seguram o corpo.
local LIMBS = { "Left Arm", "Right Arm", "Left Leg", "Right Leg", "Torso" }
function Falcao.sombra(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local floor = util.groundY(body)
	local at = Vector3.new(body.Position.X, floor, body.Position.Z)
	local nail = at + Vector3.new(1.7, 0.1, 2.6)
	local anchor = newAnchor(CFrame.new(nail))
	local shades = {}
	for i, size in { Vector3.new(0.06, 3.4, 3), Vector3.new(0.05, 2.2, 5.4), Vector3.new(0.05, 4.6, 1.4) } do -- corpo, comprimento e bracos da sombra
		local p = solid(anchor, size, Color3.new(), Enum.Material.SmoothPlastic)
		p.Shape = Enum.PartType.Cylinder
		p.Shape = Enum.PartType.Block
		shades[i] = { part = p, size = size }
	end
	local flow = CFrame.lookAt(at, nail * FLAT + UP * floor)
	local owner = model:GetAttribute("TravadoPor") -- a arma de quem prendeu
	local spear = newWindSpear(anchor, owner)
	local threads = {}
	for i in LIMBS do
		threads[i] = { Energia.raio(anchor, "sombra"), Energia.raio(anchor, "lamina") }
	end
	local ring, flare = Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "estrela_" .. colors(owner))
	anchor.Parent = workspace
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or not model:GetAttribute("Travado") or t > 11) then
			freeAt = t
			feathers(nail + UP * 2, 10, 4)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.35 then
			finished = true
			anchor:Destroy()
			return
		end
		local live = smooth(t / 0.12) * (1 - smooth(since / 0.3))
		for i, s in shades do
			local stretch = 1 + 0.05 * math.sin(t * 9 + i)
			s.part.Size = Vector3.new(s.size.Y * stretch, 0.04, s.size.Z)
			s.part.CFrame = flow * CFrame.new(0, 0.03 + 0.01 * i, ({ -0.6, -2.4, -1.8 })[i])
			s.part.Transparency = 1 - 0.75 * live
		end
		local shake = math.sin(t * 60) * 0.05 * math.exp(-6 * t)
		spear(CFrame.lookAt(nail + Vector3.new(0.9, 2.8, 1.2) + UP * 5 * easeOut(since / 0.3), nail - UP * 0.5) * CFrame.Angles(shake, 0, 0), live)
		for i, name in LIMBS do
			local limb = model:FindFirstChild(name)
			if limb and limb:IsA("BasePart") then
				for k, part in threads[i] do
					Energia.esticar(part, nail, limb.Position, if k == 1 then 1.1 else 0.45, (if k == 1 then 0.9 else 0.7 + 0.3 * math.sin(t * 12 + i)) * live)
				end
			end
		end
		local u = (t * 0.9) % 1
		show(ring, CFrame.new(nail + UP * 0.1) * CFrame.Angles(math.pi / 2, 0, t), Vector3.new(6 * u, 6 * u, 0.05), 0.5 * (1 - u) * live)
		face(flare, nail + UP * 0.3, 2 + 0.4 * math.sin(t * 14), t * 2, live)
	end)
end

-- Mil Agulhas: as mesmas oito linhas, apagadas enquanto ele estoca e acesas todas juntas no fim.
local NEEDLES, REACH = 8, 25
local function needle(frame: CFrame, i: number): (Vector3, Vector3)
	local a = i * 2.4
	local out = Vector3.new(math.cos(a), math.sin(a) * 0.8, 0)
	return frame * (out * 0.5 + Vector3.new(0.4, 0.3, -2.5)), frame * (out * (1.5 + i * 0.22) + Vector3.new(0, 0.3, -REACH))
end
local function ahead(root: BasePart): CFrame
	return CFrame.lookAt(root.Position, root.Position + root.CFrame.LookVector * FLAT)
end
function Falcao.agulhasCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local anchor = newAnchor(root.CFrame)
	local lines = {}
	local tint, _, color = colors(character)
	for i = 1, NEEDLES do
		lines[i] = { thin = solid(anchor, Vector3.one * 0.05, color, Enum.Material.Neon), flare = Energia.peca(anchor, "plano", "estrela_" .. tint) }
	end
	anchor.Parent = workspace
	local stopped: number? = nil
	local now = 0
	animate(duration + 0.2, function(t)
		now = t
		local frame = ahead(root)
		local fade = (1 - smooth((t - duration) / 0.15)) * (if stopped then 1 - smooth((t - stopped) / 0.1) else 1)
		for i, l in lines do
			local since = t - 0.1 * i
			local a, b = needle(frame, i)
			local tip = a:Lerp(b, easeOut(since / 0.1))
			local on = if since > 0 then fade else 0
			l.thin.Size = Vector3.new(0.06, 0.06, math.max((tip - a).Magnitude, 0.05))
			l.thin.CFrame, l.thin.Transparency = CFrame.lookAt((a + tip) / 2, tip + UP * 0.001), 1 - 0.55 * on
			face(l.flare, a:Lerp(b, 0.25), 2.5, i, on * (1 - smooth(since / 0.15)))
		end
	end)
	task.delay(duration + 0.25, anchor.Destroy, anchor)
	return function()
		stopped = now
	end
end
function Falcao.agulhas(root: BasePart)
	local frame = ahead(root)
	local anchor = newAnchor(frame)
	local lines = {}
	local tint, shade, color = colors(root.Parent)
	for i = 1, NEEDLES do
		lines[i] = { spear = newWindSpear(anchor, root.Parent), glow = Energia.peca(anchor, "tubo", "tubo_" .. tint), dark = Energia.peca(anchor, "tubo", "tubo_" .. shade), flare = Energia.peca(anchor, "plano", "estrela_" .. tint), ring = Energia.peca(anchor, "plano", "anel_fumaca") }
	end
	local light = util.newLight(anchor, color, 24)
	anchor.Parent = workspace
	animate(0.75, function(t)
		for i, l in lines do
			local since = t - 0.035 * (i - 1)
			local a, b = needle(frame, i)
			local line = CFrame.lookAt(a, b)
			local length = (b - a).Magnitude
			local on = if since > 0 then 1 - smooth((since - 0.12) / 0.35) else 0
			local wide = 0.5 + 1.3 * (1 - smooth(since / 0.3))
			local middle = line * CFrame.new(0, 0, -length / 2) * CFrame.Angles(0, 0, t * 18 + i)
			show(l.dark, middle, Vector3.new(wide * 1.6, wide * 1.6, length), 0.6 * on)
			show(l.glow, middle, Vector3.new(wide, wide, length), on)
			l.spear(line * CFrame.new(0, 0, -length * easeOut(since / 0.14)), on)
			face(l.flare, b, 4.5 * easeOut(since / 0.1), i + t * 3, on)
			local open = math.clamp(since / 0.4, 0, 1)
			show(l.ring, line * CFrame.new(0, 0, -length * 0.8), Vector3.new(4 * easeOut(open), 4 * easeOut(open), 0.05), if open <= 0 then 0 else 0.7 * (1 - open))
		end
		light.Brightness = 2.5 * (1 - smooth(t / 0.5))
	end)
	task.delay(0.8, anchor.Destroy, anchor)
	feathers(frame * Vector3.new(0, 1, -3), 10, 5)
end

-- Queda do Falcao ---------------------------------------------------------------
-- segundos desde o acerto; iguais a Combate, Cena e a animacao
local GONE, BACK, RISE, WINGS, DIVE, HIT = 0.4, 0.62, 0.85, 2.3, 3.6, 4.25
local FAR, HIGH = 12, 15
local active: { [Model]: () -> () } = {}

function Falcao.queda(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local torso = character:FindFirstChild("Torso") :: BasePart
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local floor = util.groundY(root)
	local ground = Vector3.new(root.Position.X, floor, root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder
	local thrown = newSpear(folder, character)
	local wings = {}
	for i = 1, 6 do
		wings[i] = newWindSpear(folder)
	end
	local sun, rays = solid(folder, Vector3.one * 13, Color3.fromRGB(255, 226, 160), Enum.Material.Neon, true), Energia.peca(anchor, "plano", "estrela_astral")
	local shades = {} -- os dois viram silhueta contra o sol
	for i, model in { character, victim and victim.Parent } :: { any } do
		local h = Instance.new("Highlight")
		h.FillColor, h.FillTransparency, h.OutlineTransparency = Color3.fromRGB(8, 8, 20), 1, 1
		h.Adornee, h.Parent = model, folder
		shades[i] = h
	end
	local drag, trail = Energia.peca(anchor, "tubo", "tubo_lamina"), { Energia.peca(anchor, "tubo", "tubo_lamina"), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local rushing = {}
	for i = 1, 30 do
		rushing[i] = { s = util.newStreak(anchor, WHITE, WIND), a = rnd(0, TAU), r = rnd(1.5, 9), phase = rnd(0, 1), width = rnd(0.05, 0.16) }
	end
	local drifting = {}
	for i = 1, 24 do
		drifting[i] = { part = newFeather(folder, rnd(0.6, 1.2)), at = Vector3.new(rnd(-12, 12), rnd(-5, 8), rnd(-9, 9)), a = rnd(0, TAU) }
	end
	local tone = Instance.new("ColorCorrectionEffect")
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace

	local now, finished, left, back = 0, false, false, false
	local struck: number? = nil
	local landed = 0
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
		local since = if struck then t - struck else 0
		if since > 2 or (not struck and t > HIT + 2) then
			finish()
			return
		end
		local seen = if victim and victim.Parent then victim.Position else stage * Vector3.new(0, 3, -FAR)
		if t < BACK then -- a lanca leva o alvo; o dono some em penas
			if t >= GONE and not left then
				left = true
				feathers(torso.Position, 26, 6)
			end
			setHidden(if left then character else character:FindFirstChild("Espada"), 1)
		elseif not back then
			back = true
			setHidden(character, 0)
			feathers(torso.Position, 22, 5)
		end
		local out = 1 - smooth((t - BACK) / 0.06)
		thrown(CFrame.lookAt(seen + UP * 0.4 - look * 1.6, seen + UP * 0.3) * CFrame.Angles(0, 0, t * 8), out)
		show(drag, CFrame.lookAt(seen - look * 5, seen) * CFrame.Angles(0, 0, t * 20), Vector3.new(1.6, 1.6, 9), 0.8 * out)
		-- contra o sol: disco claro atras dos dois e a imagem escurece
		local dusk = smooth((t - RISE - 0.1) / 0.3) * (1 - smooth((t - WINGS + 0.15) / 0.1))
		local above = seen + (seen - stage * Vector3.new(1.5, 0.5, -7)).Unit * 16 -- na linha da camera
		sun.Position, sun.Transparency = above, 1 - dusk
		face(rays, above, 34, -t * 0.3, 0.9 * dusk)
		for _, h in shades do
			h.FillTransparency = 1 - dusk
		end
		local calm = smooth((t - WINGS) / 0.4) * (1 - smooth((t - DIVE) / 0.15))
		tone.Brightness, tone.Contrast, tone.Saturation = -0.06 * dusk, 0.1 * dusk, -0.35 * calm
		-- vento: para baixo na subida, para cima no mergulho, parado no alto
		local diving = smooth((t - DIVE) / 0.12) * (if struck then 1 - smooth(since / 0.15) else 1)
		local climbing = smooth((t - RISE) / 0.2) * (1 - smooth((t - 1.9) / 0.3))
		local wind = math.max(diving, climbing)
		for _, r in rushing do
			local u = (t * 2.6 + r.phase) % 1
			local y = (if diving > climbing then u * 2 - 1 else 1 - u * 2) * 11
			local p = seen + Vector3.new(math.cos(r.a) * r.r, y, math.sin(r.a) * r.r)
			r.s.a.WorldPosition, r.s.b.WorldPosition = p - UP * 2.5, p + UP * 2.5
			r.s.beam.Width0, r.s.beam.Width1 = r.width, r.width * 0.3
			local on = 0.8 * wind * math.sin(u * math.pi)
			fadeTo(r.s.beam, on, on * 0.4)
		end
		for i, part in trail do
			show(part, CFrame.lookAt(seen + UP * 7, seen + Vector3.new(0, 0, 0.01)) * CFrame.Angles(0, 0, t * 22 * (3 - 2 * i)), Vector3.new(2 + i, 2 + i, 15), (0.9 - 0.25 * i) * diving)
		end
		local sky = stage * CFrame.new(0, HIGH + 3, -FAR)
		for _, d in drifting do
			d.part.CFrame = sky * CFrame.new(d.at - UP * 0.5 * (t - WINGS)) * CFrame.Angles(math.sin(t * 1.5 + d.a), d.a + t * 0.5, math.cos(t * 1.3 + d.a))
			d.part.Transparency = 1 - 0.95 * calm
		end
		-- seis lancas abrem como asas; no fim caem em roda, uma por uma
		for i, place in wings do
			local side = if i <= 3 then -1 else 1
			local k = (i - 1) % 3 -- 0 a 2, de cima para baixo
			local open = easeOut((t - WINGS - 0.12 * k) / 0.35)
			local a = math.rad(28 + 36 * k) * side * open
			local hub = stage * CFrame.new(0, HIGH + 4.5, -FAR + 5)
			local wing = hub * CFrame.Angles(0, 0, -a) * CFrame.new(0, 5.5, 0) * CFrame.Angles(math.pi / 2, 0, 0)
			if not struck then
				place(wing * CFrame.new(0, 0, 0.25 * math.sin(t * 3 + i)), if open <= 0 then 0 else open * (1 - smooth((t - DIVE - 0.25) / 0.15)))
			else
				local fall = since - 0.3 - 0.13 * i
				local ring = i / 6 * TAU
				local spot = stage * Vector3.new(math.cos(ring) * 7, 0, math.sin(ring) * 7 - FAR)
				local tilt = Vector3.new(math.cos(ring), 0, math.sin(ring)) * 1.4
				local tip = spot + (UP * 26 + tilt * 5) * (1 - math.clamp(fall / 0.14, 0, 1))
				place(CFrame.lookAt(tip + UP * 3.2 + tilt, tip), (if fall > 0 then 1 else 0) * (1 - smooth((since - 1.55) / 0.35)))
				if fall >= 0.14 and landed < i then
					landed = i
					Ataques.pancada(spot + UP * 0.1, 3.5, "lamina")
				end
			end
		end
	end)
	active[character] = function()
		if not struck then
			struck = now
			local at = stage * Vector3.new(0, 0.1, -FAR)
			Ataques.pancada(at, 13, "lamina")
			feathers(at + UP * 2, 40, 13)
		end
	end
	return finish
end
function Falcao.bater(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

return Falcao
