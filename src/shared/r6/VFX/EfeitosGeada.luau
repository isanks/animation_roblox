--!strict
-- VFX das habilidades da Geada: Sopro Branco, Lua Branca, Lotus (prende), Dragao de Neve e Asas do Inverno, a final.
-- As pecas de gelo vem de ReplicatedStorage.PecasGeada (ModelosGeada). Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Gelo = require(script.Parent:WaitForChild("EfeitosGelo") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local inLine = (require(script.Parent:WaitForChild("EfeitosFalcao") :: ModuleScript) :: any).naLinha
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo
local puff, chips, piece, ourico, rachadura = Gelo.util.puff, Gelo.util.chips, Gelo.util.piece, Gelo.util.ourico, Gelo.util.rachadura

local Geada = {}

local V = Vector3.new
local FLAT, UP, TAU, PI = V(1, 0, 1), Vector3.yAxis, math.pi * 2, math.pi
local WHITE, ICE, SNOW = Color3.new(1, 1, 1), Color3.fromRGB(120, 210, 255), Color3.fromRGB(226, 240, 252)
local FROZEN = Color3.fromRGB(128, 168, 206) -- chao congelado: mais claro que isto estoura em branco com as luzes
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"

local function ahead(root: BasePart): CFrame
	return CFrame.lookAt(root.Position, root.Position + root.CFrame.LookVector * FLAT)
end

-- altura do chao em varios pontos, sem contar quem esta em cima dele
local function floorFinder(root: BasePart?, fallback: number): (Vector3) -> number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list: { Instance } = CollectionService:GetTagged("Alvo")
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	params.FilterDescendantsInstances = list
	return function(at)
		local hit = workspace:Raycast(V(at.X, fallback + 4, at.Z), V(0, -12, 0), params)
		return if hit then hit.Position.Y else fallback
	end
end

-- placa de neve e gelo no chao
local function frost(parent: Instance): (Vector3, number, number) -> ()
	local p = Instance.new("Part")
	p.Shape, p.Color, p.Material = Enum.PartType.Cylinder, FROZEN, Enum.Material.Snow
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Parent = 1, parent
	local turn = rnd(0, TAU)
	return function(at, size, alpha)
		p.Size = V(0.08, size, size)
		p.CFrame = CFrame.new(at + UP * 0.03) * CFrame.Angles(0, turn, PI / 2)
		p.Transparency = 1 - alpha
	end
end

-- neve que nasce sem parar em volta de um ponto
local function snowfall(parent: Instance, rate: number, speed: number, lift: number, size: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Brightness = SPARK, ColorSequence.new(WHITE, ICE), 0.6, 0.1, 1.5
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, size, size * 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime, e.Speed, e.SpreadAngle, e.Drag = NumberRange.new(0.6, 1.5), NumberRange.new(speed * 0.4, speed), Vector2.new(180, 180), 1
	e.Acceleration, e.Rotation, e.Rate = V(0, lift, 0), NumberRange.new(0, 360), rate
	e.Parent = parent
	return e
end

local function burst(at: Vector3, power: number)
	local anchor = newAnchor(CFrame.new(at))
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local flash = Energia.peca(anchor, "plano", "estouro_lamina")
	local light = util.newLight(anchor, ICE, 10 + power * 2)
	anchor.Parent = workspace
	puff(anchor, SMOKE, 10 + power, function(e: ParticleEmitter)
		e.Size, e.Transparency = NumberSequence.new(0.35 * power, 0.9 * power), NumberSequence.new(0.55, 1)
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.6, 1.3), NumberRange.new(power, power * 3), 4, Vector2.new(180, 40)
	end)
	puff(anchor, SPARK, 14 + power * 2, function(e: ParticleEmitter)
		e.LightEmission, e.Brightness = 0.8, 1.8
		e.Size, e.Transparency = NumberSequence.new(0.5, 0), NumberSequence.new(0, 0.6)
		e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.5, 1.2), NumberRange.new(power, power * 4), 2.5, V(0, -14, 0)
	end)
	animate(0.8, function(t)
		for i, ring in rings do
			local u = math.clamp((t - 0.09 * (i - 1)) / 0.6, 0, 1)
			local wide = power * 2.6 * easeOut(u)
			show(ring, CFrame.new(at + UP * 0.25 * i) * CFrame.Angles(PI / 2, 0, i + t), V(wide, wide, 0.05), if u <= 0 then 0 else 0.9 * (1 - smooth(u)))
		end
		face(flash, at + UP * power * 0.15, power * 1.5 * easeOut(t / 0.12), 0.4, 1 - smooth((t - 0.05) / 0.22))
		light.Brightness = 3 * (1 - smooth(t / 0.6))
	end)
	task.delay(1.5, anchor.Destroy, anchor)
end

-- Carga comum: um floco gira no chao, o ar frio e lascas de gelo correm para a lamina ---------------------
function Geada.carga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local weapon = character:FindFirstChild("Espada")
	local anchor = newAnchor(root.CFrame)
	local flake = piece(anchor, "floco")
	local snow = frost(anchor)
	local lines = {}
	for i = 1, 16 do
		lines[i] = { s = util.newStreak(anchor, WHITE, ICE), dir = V(rnd(-1, 1), rnd(-0.4, 1), rnd(-1, 1)).Unit, phase = rnd(0, 1), width = rnd(0.04, 0.12) }
	end
	local bits = {}
	for i = 1, 9 do
		bits[i] = { put = piece(anchor, if i % 3 == 0 then "caco2" else "caco1"), turn = i * 2.4, tilt = rnd(-0.9, 0.9), phase = i / 9, size = rnd(0.35, 0.8) }
	end
	local flare = Energia.peca(anchor, "plano", "estrela_lamina")
	local cold = snowfall(anchor, 40, 4, -5, 0.25)
	anchor.Parent = workspace
	local floor = util.groundY(root)
	local now = 0
	local stopped: number? = nil
	animate(duration + 0.35, function(t)
		now = t
		local fade = (1 - smooth((t - duration) / 0.25)) * (if stopped then 1 - smooth((t - stopped) / 0.1) else 1)
		local at = V(root.Position.X, floor, root.Position.Z)
		local open = easeOut(t / duration)
		flake(CFrame.new(at + UP * 0.12) * CFrame.Angles(0, t * 1.6, 0), 0.6 + 3.4 * open, fade * smooth(t / 0.1))
		snow(at, 1 + 6.6 * open, 0.55 * fade)
		local tip = if weapon and weapon:IsA("BasePart") then weapon.CFrame * ((weapon:GetAttribute("Brilho") :: Vector3?) or V(0, 0, -3)) else root.Position
		anchor.CFrame = CFrame.new(tip)
		for _, l in lines do
			local u = (t * 2.6 + l.phase) % 1
			local far = 5 * (1 - u)
			l.s.a.WorldPosition, l.s.b.WorldPosition = tip + l.dir * (far + 1.1), tip + l.dir * far
			l.s.beam.Width0, l.s.beam.Width1 = 0, l.width
			fadeTo(l.s.beam, 0, 0.9 * u * fade)
		end
		for _, b in bits do -- lascas em espiral, cada vez mais perto
			local u = (t * 1.5 + b.phase) % 1
			local a = b.turn + 7 * u
			b.put(CFrame.new(tip) * CFrame.Angles(b.tilt, a, 0) * CFrame.new(0, 0, -4.2 * (1 - u) - 0.3) * CFrame.Angles(t * 9, a, 0), b.size * (1 - 0.6 * u), fade * smooth(u / 0.25) * (1 - smooth((u - 0.85) / 0.15)))
		end
		face(flare, tip, 1.5 + 2.2 * open, t * 5, 0.8 * open * fade)
		cold.Enabled = fade > 0.5
	end)
	task.delay(duration + 1.4, anchor.Destroy, anchor)
	return function()
		stopped = now
	end
end

-- Sopro Branco: uma onda de gelo corre para a frente, cresce e congela quebrando; no fim ela se despedaca ------------------------
local function rise(t: number, late: number, life: number): (number, number) -- quanto saiu do chao e a opacidade
	local u = (t - late) / 0.13
	if u <= 0 then
		return 0, 0
	end
	local up = if u < 1 then 1.14 * smooth(u) else 1 + 0.14 * math.exp(-5 * (u - 1))
	local gone = smooth((t - late - life) / 0.3)
	return up * (1 - 0.35 * gone), 1 - gone
end
function Geada.sopro(root: BasePart)
	local frame = ahead(root)
	local low = util.groundY(root)
	local floorAt = floorFinder(root, low)
	local anchor = newAnchor(frame)
	local spikes, plates = {}, {}
	local reach, speed = 34, 92
	for row = 0, 9 do
		local far = 3.4 + row * 3.4
		local wide = 1.4 + far * 0.15
		for k = -1, 1, 2 do -- leque dos dois lados, tombado para fora e para a frente
			local at = (frame * CFrame.new(k * wide, 0, -far - rnd(-0.8, 0.8))).Position
			at = V(at.X, floorAt(at), at.Z)
			table.insert(spikes, { put = piece(anchor, "lasca"), at = CFrame.lookAt(at, at + frame.LookVector + frame.RightVector * k * 0.9) * CFrame.Angles(-rnd(0.45, 0.8), 0, 0) * CFrame.Angles(0, rnd(0, TAU), 0), size = (1.5 + far * 0.08) * rnd(0.75, 1.25), late = far / speed + rnd(0, 0.04), pos = at })
		end
		local at = (frame * CFrame.new(0, 0, -far)).Position
		plates[row + 1] = { put = frost(anchor), at = V(at.X, floorAt(at), at.Z), size = 3.4 + far * 0.3, late = far / speed }
	end
	-- a onda que corre e, no caminho, as que ficaram para tras ja congeladas
	local function swell(far: number): Vector3
		return V(2 + far * 0.115, 1.5 + far * 0.115, 2 + far * 0.07)
	end
	local waves = { { put = piece(anchor, "onda"), far = 11 }, { put = piece(anchor, "onda"), far = 22 }, { put = piece(anchor, "onda"), far = reach } }
	local crest = { Energia.peca(anchor, "arco", "fita_lamina"), Energia.peca(anchor, "arco", "fita_sombra") }
	local streaks = {}
	for i = 1, 22 do
		streaks[i] = { s = util.newStreak(anchor, WHITE, ICE), x = rnd(-1, 1), y = rnd(0.2, 5), late = rnd(0, 0.16), width = rnd(0.06, 0.22) }
	end
	local head = Instance.new("Part")
	head.Size, head.Transparency, head.Anchored, head.CanCollide, head.CanQuery, head.CanTouch = V(5, 2, 1), 1, true, false, false, false
	head.CFrame, head.Parent = frame, anchor
	local mist = Instance.new("ParticleEmitter")
	mist.Texture, mist.Color, mist.LightInfluence = SMOKE, ColorSequence.new(SNOW), 0.4
	mist.Size, mist.Transparency = NumberSequence.new(2, 5.5), NumberSequence.new(0.6, 1)
	mist.Lifetime, mist.Speed, mist.SpreadAngle = NumberRange.new(0.5, 0.9), NumberRange.new(3, 9), Vector2.new(60, 180)
	mist.Rate, mist.Rotation, mist.Parent = 120, NumberRange.new(0, 360), head
	local spray = snowfall(head, 160, 18, -10, 0.4)
	anchor.Parent = workspace
	local broken = false
	for _, far in { 7, 19, 31 } do
		task.delay(far / speed, rachadura, (frame * CFrame.new(0, low - frame.Y, -far)).Position, 4 + far * 0.13, 0.9)
	end
	animate(1.5, function(t)
		local far = math.min(reach, speed * t)
		head.CFrame = frame * CFrame.new(0, low - frame.Y + 1.2, -far)
		mist.Enabled, spray.Enabled = far < reach, far < reach
		for _, s in spikes do
			local up, alpha = rise(t, s.late, 0.62)
			s.put(s.at, V(s.size, s.size * math.max(up, 0.05), s.size), alpha)
		end
		local whole = 1 - smooth((t - 0.9) / 0.07)
		for i, w in waves do
			local last = i == #waves
			local there = if last then math.max(far, 0.5) else w.far
			local since = t - w.far / speed
			-- a de tras nasce quando a da frente passa; a ultima incha um pouco ao parar
			local tall = if last then 1 + 0.16 * smooth(since / 0.06) * math.exp(-7 * math.max(since, 0)) else easeOut(since / 0.1)
			local size = swell(there) * (if last then 1 else 0.8)
			w.put(frame * CFrame.new(0, low - frame.Y, -there), V(size.X, size.Y * math.max(tall, 0.05), size.Z), (if last or since > 0 then 1 else 0) * whole)
		end
		for _, p in plates do
			p.put(p.at, p.size * easeOut((t - p.late) / 0.2), (if t > p.late then 0.75 else 0) * (1 - smooth((t - 1) / 0.45)))
		end
		local live = 1 - smooth((t - 0.3) / 0.16)
		for i, part in crest do -- a crista da onda
			local wide = 5 + far * 0.34 + i
			show(part, frame * CFrame.new(0, low - frame.Y + 1.2 * i + far * 0.05, -far + wide * 0.3) * CFrame.Angles(0.5, PI + (i - 2) * 0.2 + t, 0), V(wide, 2.4, wide), (if i == 2 then 0.35 else 0.6) * live)
		end
		for _, l in streaks do
			local u = math.clamp((t - l.late) / 0.36, 0, 1)
			local z = reach * easeOut(u)
			local x = l.x * (1 + z * 0.14)
			l.s.a.WorldPosition, l.s.b.WorldPosition = frame * V(x * 0.8, low - frame.Y + l.y, -z * 0.7), frame * V(x, low - frame.Y + l.y * 0.8, -z)
			l.s.beam.Width0, l.s.beam.Width1 = 0, l.width
			fadeTo(l.s.beam, 0, if u <= 0 then 0 else 0.9 * (1 - smooth(u)))
		end
		if t > 0.9 and not broken then
			broken = true
			Sons.tocar("quebraGelo", (frame * CFrame.new(0, 0, -14)).Position)
			for i, w in waves do
				local size = swell(w.far)
				for k = -1, 1 do
					chips((frame * CFrame.new(k * size.X * 0.6, low - frame.Y + size.Y * 0.55, -w.far)).Position, 5 + i, 0.7 + 0.3 * i, 9, low)
				end
			end
		end
	end)
	task.delay(2, anchor.Destroy, anchor)
end

-- Lua Branca: o circulo se abre, o chao vira gelo e racha, uma coroa de cristais o cerca e lancas de gelo caem do ceu ---------------
local MOON = 13
function Geada.luaCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local at = V(root.Position.X, util.groundY(root), root.Position.Z)
	local stop = Geada.carga(character, duration)
	local anchor = newAnchor(CFrame.new(at))
	local flake, halo = piece(anchor, "floco"), Energia.peca(anchor, "plano", "anel_fumaca")
	anchor.Parent = workspace
	local now = 0
	local stopped: number? = nil
	animate(duration + 0.1, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		local open = easeOut((t - 0.1) / (duration - 0.1))
		flake(CFrame.new(at + UP * 0.16) * CFrame.Angles(0, -t * 1.1, 0), 0.3 + MOON * open, 0.85 * open * fade)
		show(halo, CFrame.new(at + UP * 0.2) * CFrame.Angles(PI / 2, 0, t), V(1, 1, 0) * MOON * 2.3 * open + V(0, 0, 0.05), 0.6 * open * fade)
	end)
	task.delay(duration + 0.12, anchor.Destroy, anchor)
	return function()
		stopped = now
		stop()
	end
end
function Geada.lua(root: BasePart)
	local low = util.groundY(root)
	local at = V(root.Position.X, low, root.Position.Z)
	local floorAt = floorFinder(root, low)
	local anchor = newAnchor(CFrame.new(at))
	local disc = Instance.new("Part")
	disc.Shape, disc.Color, disc.Material, disc.Reflectance = Enum.PartType.Cylinder, Color3.fromRGB(70, 124, 178), Enum.Material.Ice, 0.06
	disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch, disc.CastShadow = true, false, false, false, false
	disc.CFrame, disc.Transparency, disc.Parent = CFrame.new(at + UP * 0.04) * CFrame.Angles(0, 0, PI / 2), 1, anchor
	local column = disc:Clone()
	column.Color, column.Material, column.Reflectance, column.Parent = Color3.fromRGB(206, 240, 255), Enum.Material.Neon, 0, anchor
	local flake = piece(anchor, "floco")
	local crown = {}
	for i = 1, 26 do -- altos e baixos se revezam; os baixos tombam mais para fora
		local a, tall = (i + rnd(-0.25, 0.25)) / 26 * TAU, i % 2 == 0
		local out = V(math.cos(a), 0, math.sin(a))
		local spot = at + out * (MOON - (if tall then 1 else 0.2))
		spot = V(spot.X, floorAt(spot), spot.Z)
		crown[i] = { put = piece(anchor, "lasca"), at = CFrame.lookAt(spot, spot + out) * CFrame.Angles(if tall then -0.22 else -0.7, 0, 0) * CFrame.Angles(0, rnd(0, TAU), 0), size = if tall then rnd(4.6, 7.4) else rnd(2.4, 3.6), late = 0.06 + rnd(0, 0.1), pos = spot }
	end
	local lances = {}
	for i = 1, 9 do
		local a, r = i * 2.4 + rnd(-0.3, 0.3), 2.6 + 8 * math.sqrt(i / 9)
		local spot = at + V(math.cos(a), 0, math.sin(a)) * r
		lances[i] = { put = piece(anchor, "lanca"), spot = V(spot.X, floorAt(spot), spot.Z), way = V(rnd(-0.3, 0.3), -1, rnd(-0.3, 0.3)).Unit, size = rnd(5, 7), late = 0.05 + i * 0.045, hit = false }
	end
	rachadura(at, MOON, 1.9)
	local lines = {}
	for i = 1, 34 do
		local a, r = rnd(0, TAU), rnd(1, MOON)
		lines[i] = { s = util.newStreak(anchor, WHITE, ICE), at = at + V(math.cos(a), 0, math.sin(a)) * r, late = rnd(0, 0.5), width = rnd(0.06, 0.2), high = rnd(10, 24) }
	end
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "estouro_lamina") }
	local field = Instance.new("Part")
	field.Size, field.Transparency, field.Anchored, field.CanCollide, field.CanQuery, field.CanTouch = V(MOON * 1.7, 0.2, MOON * 1.7), 1, true, false, false, false
	field.CFrame, field.Parent = CFrame.new(at + UP * 0.3), anchor
	local drift = snowfall(field, 90, 2.5, 5, 0.34)
	local light = util.newLight(anchor, ICE, 34)
	anchor.Parent = workspace
	puff(field, SMOKE, 40, function(e: ParticleEmitter)
		e.Size, e.Transparency = NumberSequence.new(2, 5), NumberSequence.new(0.6, 1)
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.7, 1.4), NumberRange.new(4, 12), 3, Vector2.new(70, 70)
	end)
	local LIFE, broken = 2.2, false -- dura o mesmo que o gelo nos alvos (Combate)
	animate(LIFE + 0.7, function(t)
		local gone = smooth((t - LIFE) / 0.4)
		local open = easeOut(t / 0.18)
		disc.Size, disc.Transparency = V(0.12, MOON * 2 * open, MOON * 2 * open), 0.22 + 0.78 * gone
		flake(CFrame.new(at + UP * 0.14) * CFrame.Angles(0, -0.66 - t * 0.12, 0), MOON * (0.98 + 0.05 * open), (1 - gone) * (0.3 + 0.7 * math.exp(-4 * t)))
		local beam = 1 - smooth((t - 0.06) / 0.34)
		local tall = 46 * easeOut(t / 0.14)
		column.Size = V(tall, MOON * 1.9 * (1 - 0.25 * smooth(t / 0.4)), MOON * 1.9 * (1 - 0.25 * smooth(t / 0.4)))
		column.CFrame, column.Transparency = CFrame.new(at + UP * tall / 2) * CFrame.Angles(0, 0, PI / 2), 1 - 0.42 * beam
		for _, s in crown do
			local up, alpha = rise(t, s.late, LIFE - s.late)
			s.put(s.at, V(s.size, s.size * math.max(up, 0.05), s.size), alpha)
		end
		for _, l in lances do -- caem, cravam e tremem
			local u = (t - l.late) / 0.13
			local shake = if u > 1 then 0.07 * math.exp(-1.1 * (u - 1)) * math.sin(u * 9) else 0
			local p = l.spot - l.way * (0.56 * l.size - 1.1 + 34 * (1 - math.clamp(u, 0, 1)))
			l.put(CFrame.lookAt(p, p + l.way, Vector3.zAxis) * CFrame.Angles(shake, 0, 0), l.size, (if u > 0 then 1 else 0) * (1 - smooth((t - LIFE) / 0.08)))
			if u >= 1 and not l.hit then
				l.hit = true
				chips(l.spot, 4, 0.6, 8, l.spot.Y)
			end
		end
		for _, l in lines do
			local u = math.clamp((t - l.late) / 0.6, 0, 1)
			l.s.a.WorldPosition, l.s.b.WorldPosition = l.at + UP * l.high * u * u, l.at + UP * l.high * easeOut(u)
			l.s.beam.Width0, l.s.beam.Width1 = 0, l.width
			fadeTo(l.s.beam, 0, if u <= 0 then 0 else 0.9 * (1 - smooth(u)))
		end
		for i, ring in rings do
			local u = math.clamp((t - 0.08 * (i - 1)) / 0.6, 0, 1)
			local wide = MOON * (if i == 3 then 1.5 else 2.5) * easeOut(u)
			show(ring, CFrame.new(at + UP * 0.25 * i) * CFrame.Angles(PI / 2, 0, i + t * 0.5), V(wide, wide, 0.05), if u <= 0 then 0 else 0.9 * (1 - smooth(u)))
		end
		light.Brightness = 0.5 * (1 - gone) + 1.8 * math.exp(-6 * t)
		drift.Enabled = t < LIFE
		if t >= LIFE and not broken then
			broken = true
			Sons.tocar("quebraGelo", at)
			for i = 1, #crown, 4 do
				chips(crown[i].pos + UP * 2, 5, 1, 9, crown[i].pos.Y)
			end
			for _, l in lances do
				chips(l.spot + UP * 2.4, 4, 1, 9, l.spot.Y)
			end
		end
	end)
	task.delay(LIFE + 1.6, anchor.Destroy, anchor)
end

-- Lotus: a geada corre pelo chao ate o alvo e uma flor de gelo se fecha nele ---------------------------
function Geada.semente(root: BasePart)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local low = util.groundY(root)
	local floorAt = floorFinder(root, low)
	local start = V(root.Position.X, low, root.Position.Z) + look * 2
	local target = inLine(root, look, 34)
	local goal = if target then target.Position * FLAT + UP * low else start + look * 30
	local span = (goal - start).Magnitude
	local speed = 88
	local anchor = newAnchor(CFrame.new(start))
	local flowers = {}
	local count = math.max(3, math.floor(span / 2.4))
	for i = 1, count do
		local at = start:Lerp(goal, i / count) + look:Cross(UP) * math.sin(i * 1.9) * 0.9
		at = V(at.X, floorAt(at), at.Z)
		local petals = {}
		for k = 1, 4 do
			petals[k] = piece(anchor, "petala")
		end
		flowers[i] = { petals = petals, plate = frost(anchor), at = at, turn = rnd(0, TAU), size = rnd(0.7, 1.15), late = span * i / count / speed }
	end
	local flare = Energia.peca(anchor, "plano", "estrela_lamina")
	local seed = Instance.new("Attachment")
	seed.Parent = anchor
	local trail = snowfall(seed, 130, 7, -6, 0.3)
	anchor.Parent = workspace
	local total = span / speed + 1
	animate(total, function(t)
		local head = start:Lerp(goal, math.min(1, t * speed / math.max(span, 0.1)))
		seed.WorldPosition = head + UP * 0.5
		trail.Enabled = t * speed < span
		face(flare, head + UP * 0.5, 2.6, t * 8, 1 - smooth((t * speed - span) / 8))
		for _, f in flowers do
			local u = t - f.late
			local open, alpha = easeOut(u / 0.22), (if u > 0 then 1 else 0) * (1 - smooth((u - 0.5) / 0.35))
			f.plate(f.at, 2.6 * f.size * open, 0.7 * alpha)
			for k, petal in f.petals do
				petal(CFrame.new(f.at) * CFrame.Angles(0, f.turn + k / 4 * TAU, 0) * CFrame.new(0, 0, 0.12) * CFrame.Angles(0.25 + 0.75 * open, 0, 0), 1.25 * f.size * math.max(open, 0.05), alpha)
			end
		end
	end)
	task.delay(total + 0.8, anchor.Destroy, anchor)
end
-- a flor em volta do alvo, enquanto o atributo Travado durar
function Geada.lotus(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local k = model:GetScale()
	local at = V(body.Position.X, util.groundY(body), body.Position.Z)
	local anchor = newAnchor(CFrame.new(at + UP * 0.5))
	local skin = Instance.new("Highlight")
	skin.FillColor, skin.OutlineColor, skin.DepthMode = Color3.fromRGB(150, 214, 255), WHITE, Enum.HighlightDepthMode.Occluded
	skin.FillTransparency, skin.OutlineTransparency, skin.Adornee, skin.Parent = 1, 1, model, model
	local petals = {}
	for ring = 1, 3 do
		local count = 4 + ring * 2
		for i = 1, count do
			table.insert(petals, { put = piece(anchor, "petala"), turn = (i + ring * 0.5) / count * TAU, ring = ring, late = (3 - ring) * 0.05 + i * 0.008, sway = rnd(0, TAU) })
		end
	end
	local flake, plate = piece(anchor, "floco"), frost(anchor)
	local cold = snowfall(anchor, 26, 3, -3, 0.26)
	local light = util.newLight(anchor, ICE, 13 * k)
	anchor.Parent = workspace
	puff(anchor, SMOKE, 14, function(e: ParticleEmitter)
		e.Size, e.Transparency = NumberSequence.new(1.4 * k, 3.6 * k), NumberSequence.new(0.55, 1)
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.6, 1.1), NumberRange.new(4, 10), 4, Vector2.new(180, 25)
	end)
	Sons.tocar("congela", at)
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Lotus" or t > 11) then
			freeAt = t
			cold.Enabled = false
			Sons.tocar("quebraGelo", at)
			chips(at + UP * 2 * k, 16, 0.9 * k, 13, at.Y)
			burst(at + UP * 0.3, 5 * k)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.45 then
			finished = true
			skin:Destroy()
			anchor:Destroy()
			return
		end
		local live = 1 - smooth(since / 0.4)
		for _, p in petals do
			local up = easeOut((t - p.late) / 0.2)
			local close = smooth((t - 0.16 - p.late) / 0.28)
			-- abertas em flor, as de dentro se fecham sobre o corpo; no fim estouram para fora
			local open = ({ 0.34, 0.62, 1.0 })[p.ring] + 0.5 * (1 - close)
			local lean = open - ({ 0.42, 0.28, 0.06 })[p.ring] * close + 0.02 * math.sin(t * 2.4 + p.sway) + 1.3 * easeOut(since / 0.35)
			local size = k * ({ 4.7, 4.3, 3.6 })[p.ring]
			p.put(CFrame.new(at + UP * 0.05 * since) * CFrame.Angles(0, p.turn + 0.3 * (1 - close), 0) * CFrame.new(0, 0, ({ 1, 1.3, 1.5 })[p.ring] * k + 2.5 * easeOut(since / 0.4)) * CFrame.Angles(lean, 0, 0), V(size, size * math.max(up, 0.05), size), live * (if t > p.late then 1 else 0))
		end
		flake(CFrame.new(at + UP * 0.1) * CFrame.Angles(0, t * 0.5, 0), 3.6 * k * easeOut(t / 0.25), 0.9 * live)
		plate(at, 7 * k * easeOut(t / 0.25), 0.7 * live)
		skin.FillTransparency, skin.OutlineTransparency = 1 - 0.5 * smooth(t / 0.25) * live, 1 - 0.6 * live
		light.Brightness = (1.1 + 0.4 * math.sin(t * 5)) * live
	end)
end

-- O dragao -------------------------------------------------------------------

-- Trilho: curva por uma lista de pontos, medida em studs. at(s) devolve o lugar; fora das pontas, segue reto.
type Rail = { at: (number) -> Vector3, size: number }
local function rail(points: { Vector3 }): Rail
	local line, far = {}, { 0 }
	for i = 1, #points - 1 do
		local a, b, c, d = points[math.max(1, i - 1)], points[i], points[i + 1], points[math.min(#points, i + 2)]
		for k = 0, 9 do
			local t = k / 10
			table.insert(line, (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * (t * t) + (b * 3 - a - c * 3 + d) * (t * t * t)) * 0.5)
		end
	end
	table.insert(line, points[#points])
	for i = 2, #line do
		far[i] = far[i - 1] + (line[i] - line[i - 1]).Magnitude
	end
	local size = far[#far]
	return {
		size = size,
		at = function(s)
			if s <= 0 then
				return line[1] + (line[2] - line[1]).Unit * s
			elseif s >= size then
				return line[#line] + (line[#line] - line[#line - 1]).Unit * (s - size)
			end
			local low, high = 1, #line
			while high - low > 1 do
				local mid = (low + high) // 2
				if far[mid] <= s then
					low = mid
				else
					high = mid
				end
			end
			return line[low]:Lerp(line[high], (s - far[low]) / math.max(far[high] - far[low], 1e-4))
		end,
	}
end

-- Dragao inteiro com `count` gomos. Devolve a funcao que o poe no trilho: head = onde esta a cabeca; from e to = trecho do
-- trilho em que ele aparece (sai de um portal, some no ceu); jaw = boca, de 0 a 1.
type Dragon = (Rail, number, number, number, number, number, number) -> CFrame
local function newDragon(parent: Instance, count: number): Dragon
	local head, jaw, tail = piece(parent, "cabeca"), piece(parent, "queixo"), piece(parent, "cauda")
	local body, paws = {}, {}
	for i = 1, count do
		body[i] = piece(parent, "corpo")
	end
	for i, where in { 4, math.floor(count * 0.66) } do
		paws[where] = { piece(parent, "pataD"), piece(parent, "pataE") }
	end
	local glow = Instance.new("Attachment")
	glow.Parent = parent
	return function(line, at, size, from, to, open, alpha)
		local function frame(s: number, roll: number): CFrame
			local p, way = line.at(s), line.at(s + 0.5) - line.at(s - 0.5)
			return CFrame.lookAt(p, p + way, if math.abs(way.Unit.Y) > 0.95 then -parent:GetAttribute("Frente") :: any else UP) * CFrame.Angles(0, 0, roll)
		end
		local function seen(s: number): number
			return alpha * smooth((s - from) / 2) * (1 - smooth((s - to) / 5))
		end
		local face = frame(at, 0)
		head(face, size, seen(at))
		jaw(face * CFrame.new(0, -0.3 * size, 0.6 * size) * CFrame.Angles(-0.75 * open, 0, 0), size, seen(at))
		for i = 1, count do
			local s = at - (1.3 + (i - 0.5) * 1.1) * size
			local wave = 0.12 * math.sin(s * 0.5)
			local place = frame(s, wave)
			local u = i / count
			local wide = size * (if i < 5 then 0.74 + 0.07 * i else 1.1 - 0.85 * math.max(0, u - 0.35) ^ 1.25)
			body[i](place, V(wide, wide, size * 1.04), seen(s))
			if paws[i] then
				local run = 0.5 * math.sin(s * 0.45)
				paws[i][1](place * CFrame.Angles(run, 0, 0), wide, seen(s))
				paws[i][2](place * CFrame.Angles(-run, 0, 0), wide, seen(s))
			end
		end
		local s = at - (1.3 + count * 1.1 + 0.3) * size
		tail(frame(s, 0), size * 0.62, seen(s))
		return face
	end
end

-- Dragao de Neve: um floco se abre atras de quem chama e o dragao sai dele
local function gate(root: BasePart): CFrame
	return ahead(root) * CFrame.new(0, 4.4, 5)
end
function Geada.dragaoCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local stop = Geada.carga(character, duration)
	local anchor = newAnchor(root.CFrame)
	local flakes = { piece(anchor, "floco"), piece(anchor, "floco") }
	local swirl = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "estouro_lamina") }
	local cold = snowfall(anchor, 50, 11, 0, 0.24)
	anchor.Parent = workspace
	local now = 0
	local stopped: number? = nil
	animate(duration + 0.9, function(t)
		now = t
		local at = gate(root)
		anchor.CFrame = at
		local open = easeOut((t - 0.1) / (duration - 0.15))
		local fade = (1 - smooth((t - duration - 0.5) / 0.35)) * (if stopped then 1 - smooth((t - stopped) / 0.1) else 1)
		for i, flake in flakes do
			flake(at * CFrame.new(0, 0, 0.5 * i) * CFrame.Angles(PI / 2, 0, 0) * CFrame.Angles(0, t * (if i == 1 then 2.2 else -1.4), 0), (if i == 1 then 4.6 else 6) * math.max(open, 0.02), open * fade * (if i == 1 then 1 else 0.5))
		end
		show(swirl[1], at * CFrame.new(0, 0, 0.3) * CFrame.Angles(0, 0, -t * 3), V(1, 1, 0) * 11 * open + V(0, 0, 0.05), 0.8 * open * fade)
		show(swirl[2], at * CFrame.new(0, 0, 0.6) * CFrame.Angles(0, 0, t * 2), V(1, 1, 0) * 7 * open + V(0, 0, 0.05), 0.7 * open * fade)
		cold.Enabled = fade > 0.5
	end)
	task.delay(duration + 1.6, anchor.Destroy, anchor)
	return function()
		stopped = now
		stop()
	end
end
function Geada.dragao(root: BasePart)
	local frame = ahead(root)
	local low = util.groundY(root) - frame.Y
	local floorAt = floorFinder(root, util.groundY(root))
	local start = gate(root)
	local points = { start.Position, (frame * CFrame.new(1.6, 3.6, -1)).Position }
	for i = 0, 5 do -- serpenteia rente ao chao
		table.insert(points, (frame * CFrame.new(math.sin(i * 1.7 + 0.9) * 2.6, low + 4.2 + math.cos(i * 1.7) * 1.6, -7 - i * 5.6)).Position)
	end
	for _, p in { V(-1, 5, -41), V(-4, 13, -43), V(-3, 23, -38), V(3, 34, -36), V(6, 48, -42) } do -- e sobe para o ceu
		table.insert(points, (frame * CFrame.new(p.X, low + p.Y, p.Z)).Position)
	end
	local line = rail(points)
	local anchor = newAnchor(frame)
	anchor:SetAttribute("Frente", frame.LookVector)
	local dragon = newDragon(anchor, 17)
	local mouth = Instance.new("Part")
	mouth.Size, mouth.Transparency, mouth.Anchored, mouth.CanCollide, mouth.CanQuery, mouth.CanTouch = V(2, 2, 2), 1, true, false, false, false
	mouth.CFrame, mouth.Parent = start, anchor
	local spray = snowfall(mouth, 70, 9, -8, 0.26)
	local mist = Instance.new("ParticleEmitter")
	mist.Texture, mist.Color, mist.LightInfluence = SMOKE, ColorSequence.new(SNOW), 0.4
	mist.Size, mist.Transparency = NumberSequence.new(2, 5), NumberSequence.new(0.62, 1)
	mist.Lifetime, mist.Speed, mist.SpreadAngle = NumberRange.new(0.5, 1), NumberRange.new(1, 5), Vector2.new(180, 180)
	mist.Rate, mist.Rotation, mist.Parent = 70, NumberRange.new(0, 360), mouth
	local light = util.newLight(mouth, ICE, 22)
	local plates = {}
	for i = 1, 9 do
		local at = (frame * CFrame.new(rnd(-0.8, 0.8), 0, -3 - i * 3.8)).Position
		at = V(at.X, floorAt(at), at.Z)
		local spikes = {}
		for s = -1, 1, 2 do
			local spot = (CFrame.lookAt(at, at + frame.LookVector) * CFrame.new(s * rnd(2.6, 3.6), 0, rnd(-1, 1))).Position
			spikes[#spikes + 1] = { put = piece(anchor, "lasca"), at = CFrame.lookAt(spot, spot + frame.LookVector + frame.RightVector * s * 1.2) * CFrame.Angles(-rnd(0.3, 0.8), 0, 0), size = rnd(1.6, 2.9) }
		end
		plates[i] = { put = frost(anchor), at = at, size = rnd(5, 7), spikes = spikes, far = 8 + i * 3.8 }
	end
	local tail = { Energia.peca(anchor, "tubo", "tubo_lamina"), Energia.peca(anchor, "tubo", "tubo_sombra") }
	anchor.Parent = workspace
	local SPEED = 44 -- `corre` em Combate
	local total = (line.size + 34) / SPEED
	local roared, left = false, false
	animate(total, function(t)
		local at = SPEED * t
		local open = 0.45 + 0.4 * math.sin(t * 9) + 0.3 * math.exp(-4 * t)
		local head = dragon(line, at, 1.5, 0, line.size - 12, math.clamp(open, 0.05, 1), 1)
		mouth.CFrame = head * CFrame.new(0, 0, 3)
		local flying = at < line.size - 6
		spray.Enabled, mist.Enabled = flying, flying
		light.Brightness = if flying then 2.2 else 0
		for i, part in tail do -- o ar que ele arrasta
			show(part, head * CFrame.new(0, 0, 14) * CFrame.Angles(0, 0, t * 14 * (3 - 2 * i)), V(4.8 + i, 4.8 + i, 18), (0.4 - 0.14 * i) * smooth(at / 14) * (1 - smooth((at - 46) / 10)))
		end
		for _, p in plates do
			local late = p.far / SPEED
			p.put(p.at, p.size * easeOut((t - late) / 0.25), (if t > late then 0.75 else 0) * (1 - smooth((t - 1.75) / 0.4)))
			for _, s in p.spikes do
				local up, alpha = rise(t, late + 0.03, 1.7 - late)
				s.put(s.at, V(s.size, s.size * math.max(up, 0.05), s.size), alpha)
			end
		end
		if at > 40 and not roared then -- na subida leva quem foi pego
			roared = true
			local spot = (frame * CFrame.new(0, low, -38)).Position
			burst(spot + UP * 0.3, 9)
			rachadura(spot, 9, 0.8)
			ourico(spot, 6.5, 0.5, nil, spot.Y)
		end
		if not flying and not left then
			left = true
			burst(line.at(line.size - 8), 7)
		end
	end)
	task.delay(total + 1, anchor.Destroy, anchor)
end

-- Asas do Inverno, a final -----------------------------------------------------------
-- segundos desde o acerto; iguais a Combate, Cena e a animacao
local WING, LIFT, CALL, DIVE, CRUSH, TURN, BREAK = 0.95, 2.05, 2.7, 3.72, 4.15, 4.5, 5.3
local FAR, HIGH = 12, 9

-- Duas asas presas as costas. open: 0 = fechadas junto do corpo, 1 = abertas; flap: batida, de -1 a 1; grow = tamanho.
local function newWings(parent: Instance): (CFrame, number, number, number, number) -> ()
	local sides = {}
	for k = 1, 2 do
		local feathers = {}
		for i = 0, 11 do
			feathers[i + 1] = piece(parent, "pena")
		end
		sides[k] = { s = k * 2 - 3, arm = piece(parent, "osso"), hand = piece(parent, "osso"), feathers = feathers }
	end
	return function(torso, open, flap, grow, alpha)
		for _, w in sides do
			local s = w.s
			local body = torso * CFrame.new(0.42 * s, 0.55, 0.55)
			local first = body * CFrame.Angles(0.35, 0, -(0.1 + 0.9 * open - 0.4 * flap) * s)
			local long = 3.5 * grow
			w.arm(first, V(4, math.max(long, 0.05), 4), alpha)
			local bend = (2.7 - 2.2 * open - 0.7 * flap) * s
			local second = CFrame.new(first * V(0, long, 0.05)) * torso.Rotation * CFrame.Angles(0.25, 0, -bend)
			local more = 3.3 * grow
			w.hand(second, V(3.4, math.max(more, 0.05), 3.4), alpha)
			for i, feather in w.feathers do
				local u = (i - 1) / 11
				local at = if u < 0.45 then first * V(0, long * (0.15 + 0.85 * u / 0.45), 0.1) else second * V(0, more * (u - 0.45) / 0.55, 0.1)
				local own = math.clamp(open * 1.5 - u * 0.5, 0, 1)
				local fan = math.rad(172 - (26 + 118 * u ^ 0.9) * own) - 0.55 * flap * (0.4 + u)
				local size = (3.1 + 3.9 * u) * grow * (0.35 + 0.65 * own)
				feather(CFrame.new(at) * torso.Rotation * CFrame.Angles(0.14 + 0.1 * flap * u, 0, -fan * s) * CFrame.new(0, 0, 0.03 * i) * (if s < 0 then CFrame.Angles(0, PI, 0) else CFrame.identity), V(size * 1.15, math.max(size, 0.05), 4), alpha)
			end
		end
	end
end

-- Abertura: a espada entra no chao e o gelo corre ate o alvo. Devolve a funcao que para.
function Geada.lancar(root: BasePart): () -> ()
	local look = (root.CFrame.LookVector * FLAT).Unit
	local low = util.groundY(root)
	local floorAt = floorFinder(root, low)
	local start = V(root.Position.X, low, root.Position.Z) + look * 2
	local target = inLine(root, look, 40)
	local reach = if target then ((target.Position - start) * FLAT).Magnitude - 1 else 36
	local speed = 80
	local anchor = newAnchor(CFrame.new(start))
	local spikes = {}
	for i = 1, math.max(3, math.floor(reach / 1.5)) do
		local at = start + look * (i * 1.5) + look:Cross(UP) * math.sin(i * 2.2) * 0.7
		at = V(at.X, floorAt(at), at.Z)
		spikes[i] = { put = piece(anchor, "lasca"), plate = frost(anchor), at = CFrame.lookAt(at, at + look) * CFrame.Angles(-rnd(0.3, 0.75), 0, rnd(-0.45, 0.45)) * CFrame.Angles(0, rnd(0, TAU), 0), size = rnd(1.5, 2.6) + 1.4 * i * 1.5 / reach, late = i * 1.5 / speed }
	end
	local flare = Energia.peca(anchor, "plano", "estrela_lamina")
	local tip = Instance.new("Attachment")
	tip.Parent = anchor
	local spray = snowfall(tip, 160, 12, -12, 0.36)
	anchor.Parent = workspace
	animate(1.5, function(t)
		local far = math.min(reach, speed * t)
		tip.WorldPosition = start + look * far + UP
		spray.Enabled = far < reach
		face(flare, tip.WorldPosition, 3.4, t * 7, 1 - smooth((speed * t - reach) / 10))
		for _, s in spikes do
			local up, alpha = rise(t, s.late, 0.75)
			s.put(s.at, V(s.size, s.size * math.max(up, 0.05), s.size), alpha)
			s.plate(s.at.Position, 2.8 * easeOut((t - s.late) / 0.15), (if t > s.late then 0.7 else 0) * alpha)
		end
	end)
	task.delay(2, anchor.Destroy, anchor)
	return function()
		spray.Enabled = false
	end
end

local active: { [Model]: () -> () } = {}
function Geada.asas(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local torso = character:FindFirstChild("Torso") :: BasePart
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local floor = util.groundY(root)
	local ground = V(root.Position.X, floor, root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local spot = stage * V(0, 0, -FAR)
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor:SetAttribute("Frente", look)
	anchor.Parent = folder
	local wings = newWings(anchor)
	local gateFlakes = { piece(anchor, "floco"), piece(anchor, "floco") }
	local groundFlake, plate = piece(anchor, "floco"), frost(anchor)
	local grip = {} -- o gelo que sobe pelas pernas do alvo
	for i = 1, 5 do
		local a = i / 5 * TAU
		grip[i] = { put = piece(anchor, if i % 2 == 0 then "espinho1" else "espinho2"), a = a, size = rnd(0.4, 0.56), late = 0.05 * i }
	end
	local flower = piece(anchor, "pilar")
	local outer = {}
	for i = 1, 9 do
		local a = (i + rnd(-0.2, 0.2)) / 9 * TAU
		outer[i] = { put = piece(anchor, if i % 2 == 0 then "espinho1" else "espinho2"), at = CFrame.lookAt(spot + V(math.cos(a), 0, math.sin(a)) * rnd(5.5, 7.5), spot + V(math.cos(a), 0, math.sin(a)) * 20), size = rnd(0.6, 0.95), late = rnd(0.03, 0.14) }
	end
	local dragon = newDragon(anchor, 20)
	-- o dragao: sai do floco atras dele, da uma volta em torno do corpo, encara e mergulha no alvo
	local sky = HIGH + 3
	local points = { stage * V(0, sky + 1.5, 11), stage * V(-1.5, sky + 1.8, 7) }
	for i = 0, 5 do -- volta larga: esquerda, frente, direita e costas
		local a = math.rad(215 - i * 62)
		table.insert(points, stage * V(math.cos(a) * 6.6, sky - 1.2 - 2.4 * math.sin(i * 0.75) + i * 0.75, math.sin(a) * -6.6))
	end
	for _, p in { V(-5, sky + 6.5, 3.5), V(-3, sky + 7.5, -1.5), V(0.4, sky + 5, -5.5), V(1, sky - 1.5, -9), V(0.4, 4.6, -FAR + 1), V(0, -2, -FAR) } do
		table.insert(points, stage * p)
	end
	local line = rail(points)
	local stop = line.size - 14 -- onde a cabeca espera antes do mergulho
	local storm = Instance.new("Part")
	storm.Size, storm.Transparency, storm.Anchored, storm.CanCollide, storm.CanQuery, storm.CanTouch = V(50, 1, 50), 1, true, false, false, false
	storm.CFrame, storm.Parent = stage * CFrame.new(0, 24, -6), anchor
	local fall = snowfall(storm, 130, 10, -7, 0.5)
	fall.EmissionDirection, fall.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(30, 30)
	fall.Lifetime, fall.Enabled = NumberRange.new(2, 3), false
	local back = Instance.new("Attachment")
	back.Parent = anchor
	local shed = snowfall(back, 50, 7, -4, 0.34)
	shed.Enabled = false
	local flare, moon = Energia.peca(anchor, "plano", "estrela_lamina"), Energia.peca(anchor, "plano", "anel_fumaca")
	local rush = { Energia.peca(anchor, "tubo", "tubo_lamina"), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local light = util.newLight(back, ICE, 26)
	local glass = Instance.new("Highlight") -- o alvo dentro do cristal
	glass.FillColor, glass.OutlineColor, glass.DepthMode = Color3.fromRGB(140, 210, 255), WHITE, Enum.HighlightDepthMode.Occluded
	glass.FillTransparency, glass.OutlineTransparency = 1, 1
	if victim then
		glass.Adornee = victim.Parent :: Model
	end
	glass.Parent = folder
	local tone = Instance.new("ColorCorrectionEffect")
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace
	Sons.tocar("congela", if victim then victim.Position else spot)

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
	animate(9, function(t)
		if finished then
			return
		end
		now = t
		local since = if struck then t - struck else 0
		if since > 2 or (not struck and t > BREAK + 2) then
			finish()
			return
		end
		local seen = if victim and victim.Parent then victim.Position else spot + UP * 3
		-- 1. o gelo segura o alvo
		local free = 1 - smooth((t - CRUSH) / 0.1)
		for _, g in grip do
			local up = easeOut((t - g.late) / 0.16)
			local at = V(seen.X, floor, seen.Z) + V(math.cos(g.a), 0, math.sin(g.a)) * 1.7
			g.put(CFrame.lookAt(at, V(seen.X, floor, seen.Z)) * CFrame.Angles(0.1, 0, 0) * CFrame.new(0, -2 * (1 - up), 0), g.size, free * (if t > g.late then 1 else 0))
		end
		if once("gelo", t > 0.05) then
			chips(V(seen.X, floor + 1, seen.Z), 8, 0.7, 10, floor)
		end
		-- 2. as asas
		local body = torso.CFrame
		back.WorldPosition = body * V(0, 0.5, 0.8)
		local born = easeOut((t - WING) / 0.4)
		local open = smooth((t - WING - 0.12) / 0.55) * (1 - 0.8 * smooth((t - TURN - 0.12) / 0.4))
		local beat = 0
		if t > LIFT - 0.2 and t < LIFT + 0.5 then -- a batida que o tira do chao
			beat = math.sin((t - LIFT + 0.2) / 0.7 * TAU)
		elseif t > LIFT + 0.5 and t < TURN then
			beat = 0.28 * math.sin((t - LIFT) * 6.5)
		end
		local fading = smooth((since - 0.9) / 0.5)
		wings(body, open, beat, if t > WING then born else 0.02, (if t > WING then 1 else 0) * (1 - fading))
		if once("asas", t > WING) then
			burst(body * V(0, 0.5, 1), 6)
			fall.Enabled, shed.Enabled = true, true
		end
		if once("voo", t > LIFT + 0.05) then
			burst(ground + UP * 0.2, 9)
		end
		face(flare, body * V(0, 0.6, 1), 9 * easeOut((t - WING) / 0.15), t, (if t > WING then 1 else 0) * (1 - smooth((t - WING - 0.1) / 0.4)))
		light.Brightness = (if t > WING then 1.8 else 0) * (1 - fading)
		shed.Enabled = did.asas and not did.fecha
		if once("fecha", t > TURN + 0.3) then
			chips(body * V(0, 0.5, 1.5), 12, 0.5, 8, floor)
		end
		-- circulos: no chao sob ele e no ceu atras dele
		local sign = smooth((t - WING) / 0.5) * (1 - smooth((t - CRUSH) / 0.4))
		groundFlake(CFrame.new(ground + UP * 0.12) * CFrame.Angles(0, t * 0.5, 0), 9 * math.max(sign, 0.02), sign)
		plate(ground, 17 * math.max(sign, 0.02), 0.6 * sign)
		local door = stage * CFrame.new(0, sky + 1.5, 8)
		local gateOpen = easeOut((t - LIFT - 0.2) / 0.45) * (1 - smooth((t - CRUSH) / 0.3))
		for i, flake in gateFlakes do
			flake(door * CFrame.new(0, 0, i * 0.6) * CFrame.Angles(-PI / 2, 0, 0) -- virado para quem olha de frente
				 * CFrame.Angles(0, t * (if i == 1 then 0.9 else -0.6), 0), (if i == 1 then 9 else 12.5) * math.max(gateOpen, 0.01), gateOpen * (if i == 1 then 1 else 0.55))
		end
		show(moon, door * CFrame.new(0, 0, 0.4) * CFrame.Angles(0, 0, t * 0.5), V(1, 1, 0) * 23 * gateOpen + V(0, 0, 0.05), 0.8 * gateOpen)
		-- 3. o dragao
		local at = if t < DIVE then stop * smooth((t - CALL) / (DIVE - CALL)) ^ 0.9 else stop + (line.size + 34 - stop) * ((t - DIVE) / 0.62) ^ 1.25
		local there = t > CALL and t < DIVE + 0.75
		local roar = smooth((t - 3.1) / 0.15) * (1 - smooth((t - DIVE + 0.05) / 0.1)) + smooth((t - DIVE - 0.1) / 0.1)
		local head = dragon(line, if t > CALL then at else 0, 1.25, 1, line.size - 1, math.clamp(0.12 + roar, 0, 1.1), if there then 1 else 0)
		local dive = smooth((t - DIVE) / 0.1) * (1 - smooth((t - CRUSH) / 0.15))
		for i, part in rush do
			show(part, head * CFrame.new(0, 0, 8) * CFrame.Angles(0, 0, t * 20 * (3 - 2 * i)), V(4.5 + i, 4.5 + i, 18), (0.8 - 0.25 * i) * dive)
		end
		-- 4. o cristal fecha o alvo
		local up = if t > CRUSH then easeOut((t - CRUSH) / 0.16) else 0
		local whole = if struck then 0 else 1
		flower(CFrame.new(spot - UP * 5 * (1 - up)) * CFrame.Angles(0, 0.4, 0), V(1, math.max(up, 0.05), 1), whole * (if t > CRUSH then 1 else 0))
		for _, o in outer do
			local grow, alpha = rise(t, CRUSH + o.late, 3)
			o.put(o.at * CFrame.new(0, -3 * o.size * (1 - math.min(grow, 1)), 0), V(o.size, o.size * math.max(grow, 0.05), o.size), alpha * whole)
		end
		local inside = smooth((t - CRUSH) / 0.1) * (1 - smooth(since / 0.2))
		glass.FillTransparency, glass.OutlineTransparency = 1 - 0.55 * inside, 1 - 0.7 * inside
		if once("cristal", t > CRUSH) then
			burst(spot + UP * 0.3, 14)
			rachadura(spot, 15, BREAK - CRUSH + 0.4)
			chips(spot + UP * 2, 18, 1.1, 17, floor)
		end
		local white = math.exp(-9 * math.max(0, t - CRUSH)) * (if t > CRUSH then 1 else 0)
		local cold = smooth((t - WING) / 0.5) * (1 - smooth((since - 0.3) / 0.8))
		local hush = smooth((t - TURN) / 0.3) * (if struck then 1 - smooth(since / 0.15) else 1)
		tone.Brightness, tone.Contrast, tone.Saturation = -0.05 * cold + 0.16 * white, 0.12 * cold, -0.3 * cold - 0.35 * hush
		tone.TintColor = WHITE:Lerp(Color3.fromRGB(206, 228, 255), cold)
		fall.Enabled = did.asas and since < 0.6
	end)
	active[character] = function()
		if not struck then
			struck = now
			burst(spot + UP * 3, 16)
			ourico(spot + UP * 3, 12, 0.14, nil, floor)
			for i = 0, 3 do
				chips(spot + UP * (1 + i * 2.4), 12, 2.2 - 0.3 * i, 20, floor)
			end
			for _, o in outer do
				chips(o.at.Position + UP, 4, 0.9, 11, floor)
			end
		end
	end
	return finish
end
function Geada.estilhacar(root: BasePart)
	local hit = active[root.Parent :: Model]
	if hit then
		hit()
	end
end

return Geada
