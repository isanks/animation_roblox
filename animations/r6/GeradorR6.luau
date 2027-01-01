-- Gera o personagem R6 com espada e as animacoes em ReplicatedStorage.Animacoes.
-- Uso (barra de comando do Studio): require(game.ServerStorage.GeradorR6:Clone()).gerar()
-- Eixos: +X direita, +Y cima, -Z frente. Angulos em graus.
-- Perna/braco: pitch positivo = para a frente. Tronco: pitch negativo = inclina para a frente; yaw positivo = esquerda.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local FPS = 30
local GROUND = -3 -- chao em relacao ao centro do HumanoidRootPart
local M = {}

local function ori(x, y, z)
	return CFrame.fromOrientation(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end

---------------------------------------------------------------- personagem

local function part(name, size, color, material, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = name, size, color, material
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function addSword(character)
	local arm = character["Right Arm"]
	local handle = part("Espada", Vector3.new(0.22, 0.24, 1.3), Color3.fromRGB(45, 48, 60), Enum.Material.SmoothPlastic, character)
	local function piece(name, size, offset, color, material)
		local p = part(name, size, color, material, handle)
		p.CFrame = handle.CFrame * offset
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = handle, p, p
		return p
	end
	local function wedge(name, size, offset, color)
		local p = Instance.new("WedgePart")
		p.Name, p.Size, p.Color, p.Material = name, size, color, Enum.Material.SmoothPlastic
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CFrame, p.Parent = handle.CFrame * offset, handle
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = handle, p, p
	end
	local steel, trim = Color3.fromRGB(238, 241, 250), Color3.fromRGB(200, 207, 226)
	local smooth = Enum.Material.SmoothPlastic
	-- lamina afunilada de dois gumes: nucleo reto + cunhas nos dois lados
	piece("Lamina", Vector3.new(0.13, 0.34, 3.5), CFrame.new(0, 0, -2.5), steel, smooth)
	piece("Vinco", Vector3.new(0.17, 0.05, 3.3), CFrame.new(0, 0, -2.4), trim, smooth)
	for _, flip in { 0, math.pi } do
		local side = CFrame.Angles(0, 0, flip)
		wedge("Gume", Vector3.new(0.1, 0.17, 3.5), side * CFrame.new(0, 0.255, -2.5), steel)
		wedge("Ponta", Vector3.new(0.13, 0.17, 0.9), side * CFrame.new(0, 0.085, -4.7), steel)
		-- guarda em forma de chifres voltados para a lamina
		wedge("Guarda", Vector3.new(0.24, 0.3, 0.8), side * CFrame.new(0, 0.3, -0.72) * CFrame.Angles(math.rad(62), 0, 0), trim)
		wedge("GuardaPonta", Vector3.new(0.18, 0.2, 0.55), side * CFrame.new(0, 0.5, -0.95) * CFrame.Angles(math.rad(25), 0, 0), trim)
		wedge("Pomo", Vector3.new(0.24, 0.18, 0.5), side * CFrame.new(0, 0.09, 0.85) * CFrame.Angles(0, math.pi, 0), trim)
	end
	piece("Gema", Vector3.new(0.34, 0.3, 0.3), CFrame.new(0, 0, -0.72) * CFrame.Angles(math.rad(45), 0, 0), Color3.fromRGB(92, 104, 190), Enum.Material.Neon)
	local outline = Instance.new("Highlight")
	outline.Name, outline.FillTransparency, outline.OutlineTransparency = "Contorno", 1, 0.25
	outline.OutlineColor, outline.DepthMode = Color3.fromRGB(40, 44, 62), Enum.HighlightDepthMode.Occluded
	outline.Adornee, outline.Parent = handle, handle

	local joint = Instance.new("Motor6D")
	joint.Name, joint.Part0, joint.Part1 = "Punho", arm, handle
	joint.C0, joint.C1 = CFrame.new(0, -0.85, 0), CFrame.new(0, 0, 0.1)
	joint.Parent = arm
end

local function addLimbTrails(character)
	for _, name in { "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local limb = character[name]
		-- feixe: um rastro largo e macio + fios finos e fortes
		local function strand(x, z, width, lifetime, transparency)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Name, a.Position, a.Parent = "DashA", Vector3.new(x - width / 2, -0.95, z), limb
			b.Name, b.Position, b.Parent = "DashB", Vector3.new(x + width / 2, -0.95, z), limb
			local t = Instance.new("Trail")
			t.Name, t.Attachment0, t.Attachment1 = "RastroDash", a, b
			t.Lifetime, t.LightEmission, t.LightInfluence = lifetime, 0.7, 0
			t.FaceCamera, t.Enabled, t.MinLength = true, false, 0.05
			t.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, transparency),
				NumberSequenceKeypoint.new(0.4, transparency + (1 - transparency) * 0.35),
				NumberSequenceKeypoint.new(0.75, transparency + (1 - transparency) * 0.8),
				NumberSequenceKeypoint.new(1, 1),
			})
			-- afina nas duas pontas
			t.WidthScale = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35),
				NumberSequenceKeypoint.new(0.18, 1),
				NumberSequenceKeypoint.new(0.6, 0.6),
				NumberSequenceKeypoint.new(1, 0),
			})
			t.Parent = limb
		end
		strand(0, 0, 0.95, 0.34, 0.86)
		strand(0, 0, 0.62, 0.38, 0.68)
		strand(0, 0, 0.24, 0.46, 0.12)
		strand(-0.36, 0.3, 0.06, 0.55, 0.3)
		strand(0.38, -0.25, 0.06, 0.5, 0.3)
		strand(0.16, 0.42, 0.04, 0.6, 0.35)
	end
end

local function buildCharacter()
	local d = Instance.new("HumanoidDescription")
	local white = Color3.fromRGB(236, 238, 244)
	d.HeadColor, d.TorsoColor = white, white
	d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = white, white, white, white
	local c = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R6)
	c.Name = "StarterCharacter"
	local animate = c:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local roblox = c.Torso:FindFirstChild("roblox")
	if roblox then
		roblox:Destroy()
	end
	addSword(c)
	addLimbTrails(c)
	local old = StarterPlayer:FindFirstChild("StarterCharacter")
	if old then
		old:Destroy()
	end
	c.Parent = StarterPlayer
	return c
end

---------------------------------------------------------------- pose -> Transform

-- Braco que aponta para `dir`, com a frente voltada para `hint` (espaco do tronco).
local function armTo(dir, hint)
	local y = -dir.Unit
	local z = -(hint - y * hint:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end

local function rotOf(cf)
	return cf - cf.Position
end

local joints = {}

local function readJoints(c)
	joints = {}
	for _, j in c:GetDescendants() do
		if j:IsA("Motor6D") then
			joints[j.Part1.Name] = { c0 = j.C0, c1 = j.C1 }
		end
	end
end

-- D: movimento desejado em torno do pivo, nos eixos do pai.
local function transform(name, D)
	local r = rotOf(joints[name].c0)
	return r:Inverse() * D * r
end

local function legMotion(torsoRot, rot, lift, side)
	local D = torsoRot:Inverse() * rot
	local v = Vector3.new(-side * 0.5, 0, 0) -- gira pelo centro do topo da perna
	return CFrame.new(v - D * v + torsoRot:Inverse() * lift) * D
end

local function legPart(torso, name, D)
	local j = joints[name]
	return torso * j.c0 * transform(name, D) * j.c1:Inverse()
end

local function lowest(cf)
	local low = math.huge
	for _, x in { -0.5, 0.5 } do
		for _, z in { -0.5, 0.5 } do
			low = math.min(low, (cf * Vector3.new(x, -1, z)).Y)
		end
	end
	return low
end

-- P: torso (CFrame), head/ll/rl (rotacao no mundo), la/ra (no tronco), blade (direcao no tronco), liftL/liftR
local function solve(P)
	local tr = rotOf(P.torso)
	local dl = legMotion(tr, P.ll, P.liftL or Vector3.zero, -1)
	local dr = legMotion(tr, P.rl, P.liftR or Vector3.zero, 1)
	local left, right = legPart(P.torso, "Left Leg", dl), legPart(P.torso, "Right Leg", dr)
	local ba = P.ra:VectorToObjectSpace(P.blade)
	return {
		low = math.min(lowest(left), lowest(right)),
		left = left,
		right = right,
		motions = {
			Torso = P.torso,
			Head = tr:Inverse() * P.head,
			["Left Arm"] = P.la,
			["Right Arm"] = P.ra,
			["Left Leg"] = dl,
			["Right Leg"] = dr,
			Espada = CFrame.Angles(math.atan2(ba.Y, -ba.Z), 0, 0),
		},
	}
end

local function newPose(name, cf, weight, parent)
	local p = Instance.new("Pose")
	p.Name, p.CFrame, p.Weight = name, cf, weight
	p.EasingStyle = Enum.PoseEasingStyle.Linear
	p.Parent = parent
	return p
end

-- def: length, loop, priority, fn(t) -> P, ground ("follow" | "clamp"), air(t), attrs
local function bake(name, def)
	local n = math.floor(def.length * FPS + 0.5)
	local poses, shift = {}, {}
	for i = 0, n do
		local P = def.fn(if def.loop and i == n then 0 else i / FPS)
		local s = solve(P)
		poses[i] = P
		local need = GROUND - s.low
		shift[i] = if def.ground == "clamp" then math.max(0, need) else need + P.torso.Y
	end
	local smooth = {}
	for i = 0, n do
		local function at(k)
			return shift[if def.loop then k % n else math.clamp(k, 0, n)]
		end
		smooth[i] = math.max(at(i), (at(i - 1) + at(i) + at(i + 1)) / 3)
	end
	local ks = Instance.new("KeyframeSequence")
	ks.Name, ks.Loop, ks.Priority, ks.AuthoredHipHeight = name, def.loop, def.priority, 0
	local report = { low = math.huge, high = -math.huge }
	for i = 0, n do
		local P = poses[i]
		local air = if def.air then def.air((i / n) % 1) else 0
		P.torso = CFrame.new(0, smooth[i] + air, 0) * P.torso
		local s = solve(P)
		report.low, report.high = math.min(report.low, s.low - GROUND), math.max(report.high, s.low - GROUND)
		local kf = Instance.new("Keyframe")
		kf.Time = i / FPS
		local root = newPose("HumanoidRootPart", CFrame.identity, 0, kf)
		local torso = newPose("Torso", transform("Torso", s.motions.Torso), 1, root)
		for _, limb in { "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
			local pose = newPose(limb, transform(limb, s.motions[limb]), 1, torso)
			if limb == "Right Arm" then
				newPose("Espada", transform("Espada", s.motions.Espada), 1, pose)
			end
		end
		kf.Parent = ks
	end
	for k, v in def.attrs or {} do
		ks:SetAttribute(k, v)
	end
	return ks, report
end

---------------------------------------------------------------- andar e correr

local V = Vector3.new
local TAU = 2 * math.pi

-- Fase 0 = pe toca o chao a frente. Devolve pitch e quanto a perna sobe.
local function leg(ph, amp, duty, lift)
	ph %= 1
	local a = math.rad(amp)
	if ph < duty then
		return math.deg(math.asin(math.sin(a) * (1 - 2 * ph / duty))), 0
	end
	local u = (ph - duty) / (1 - duty)
	local s = u * u * (3 - 2 * u)
	return -amp + 2 * amp * s - 12 * math.sin(math.pi * u) * (1 - u) + 9 * math.sin(math.pi * u) * u, lift * math.sin(math.pi * u)
end

-- Perna da corrida: chuta alto para tras, recolhe junto ao corpo e estica para a frente.
local KICK = { { 0, 0, 0 }, { 0.25, -30, 0.3 }, { 0.52, 40, 0.85 }, { 0.8, 100, 0.55 }, { 1, 84, 0 } }
local function kickLeg(ph, amp, duty)
	ph %= 1
	if ph < duty then
		return leg(ph, amp, duty, 0)
	end
	local u = (ph - duty) / (1 - duty)
	local i = 1
	while i < #KICK - 1 and KICK[i + 1][1] < u do
		i += 1
	end
	local function value(k, c)
		return KICK[k][c]
	end
	local function slope(k, c)
		if k == 1 or k == #KICK then
			return if c == 2 then -amp * 1.6 else 0
		end
		return (value(k + 1, c) - value(k - 1, c)) / (KICK[k + 1][1] - KICK[k - 1][1])
	end
	local h = KICK[i + 1][1] - KICK[i][1]
	local s = (u - KICK[i][1]) / h
	local s2, s3 = s * s, s * s * s
	local function at(c)
		return value(i, c) * (2 * s3 - 3 * s2 + 1) + slope(i, c) * h * (s3 - 2 * s2 + s) + value(i + 1, c) * (3 * s2 - 2 * s3) + slope(i + 1, c) * h * (s3 - s2)
	end
	return -amp + at(2) * amp / 42, math.max(0, at(3))
end

-- o: amp, duty, lift, lean, twist, armL, sword {arm, blade}, torsoYaw, legYaw, headYaw, roll
local function gait(o)
	-- de lado o tronco gira, mas a espada continua apontando para a direita
	local swordArm = ori(0, -(o.torsoYaw or 0) * 0.4, 0) * o.sword.arm
	local swordBlade = ori(0, -(o.torsoYaw or 0) * 0.85, 0) * o.sword.blade
	return function(t)
		local p = t / o.cycle
		local c, s2 = math.cos(TAU * p), math.cos(2 * TAU * (p - 0.1))
		local step = if o.kick then kickLeg else leg
		local lp, ll = step(p, o.amp, o.duty, o.lift)
		local rp, rl = step(p + 0.5, o.amp, o.duty, o.lift)
		local legYaw = ori(0, o.legYaw or 0, 0)
		local swing = math.cos(TAU * (p - 0.03))
		local armPitch = (o.swordSwing or 6) * swing
		local armRot = ori(armPitch, 0, 0)
		-- a inclinacao acompanha a direcao do movimento
		local lean = legYaw * ori(o.lean - 2.5 * s2, 0, 0) * legYaw:Inverse()
		local yaw = (o.torsoYaw or 0) - o.twist * c
		return {
			torso = lean * ori(0, yaw, 1.8 * math.sin(TAU * p)),
			head = lean:Lerp(CFrame.identity, 0.65) * ori(0, o.headYaw or 0, 0),
			la = ori(0, 0, -(o.armOut or 10) - (o.armFlare or 0) * math.max(0, swing)) * ori(-o.armL * swing + (o.armBase or 0), 0, 0),
			ra = armRot * armTo(swordArm, swordBlade),
			blade = armRot * swordBlade,
			ll = legYaw * ori(lp, 0, 0),
			rl = legYaw * ori(rp, 0, 0),
			liftL = V(0, ll, 0),
			liftR = V(0, rl, 0),
		}
	end
end

local function gaitDef(o)
	local fn = gait(o)
	-- velocidade em que o pe de apoio nao desliza
	local dir = ori(0, o.legYaw or 0, 0) * V(0, 0, -1)
	local function foot(t)
		return (solve(fn(t)).left * V(0, -1, 0)):Dot(dir)
	end
	local t0, t1 = o.cycle * o.duty * 0.15, o.cycle * o.duty * 0.85
	local speed = (foot(t0) - foot(t1)) / (t1 - t0)
	local mid = (o.duty + 0.5) / 2
	return {
		length = o.cycle,
		loop = true,
		priority = Enum.AnimationPriority.Movement,
		fn = fn,
		ground = "follow",
		air = o.air and function(p)
			return o.air * math.max(0, math.cos(TAU * 2 * (p - mid))) ^ 1.5
		end,
		attrs = { Velocidade = speed },
	}
end

local SIDE_SWORD = { arm = V(0.62, -0.78, 0.05), blade = V(0.86, 0.12, -0.5) }
-- na corrida a espada fica firme ao lado: compensa a inclinacao do tronco
local RUN_SWORD = { arm = V(0.7, -0.68, 0.2), blade = V(0.9, 0.22, -0.3) }

local function variant(base, extra)
	local o = table.clone(base)
	for k, v in extra do
		o[k] = v
	end
	return gaitDef(o)
end

local WALK = { cycle = 0.6, amp = 34, duty = 0.5, lift = 0.28, lean = -7, twist = 9, armL = 34, sword = SIDE_SWORD }
local RUN = { cycle = 0.7, kick = true, amp = 42, duty = 0.24, lift = 0, lean = -28, twist = 13, armL = 70, armBase = -14, armOut = 20, armFlare = 22, swordSwing = 4, sword = RUN_SWORD, air = 0.4 }

---------------------------------------------------------------- golpes e dash

-- Interpola chaves { t=, tp=, ty=, tr=, off=, arm=, blade=, la=, ll=, rl=, hy= } com curvas suaves.
local function keyed(keys)
	local function interp(get, t)
		local n = #keys
		if t <= keys[1].t then
			return get(keys[1])
		elseif t >= keys[n].t then
			return get(keys[n])
		end
		local i = 1
		while keys[i + 1].t < t do
			i += 1
		end
		local a, b = keys[i], keys[i + 1]
		local h = b.t - a.t
		local function slope(k)
			if k == 1 or k == n then
				return get(keys[1]) * 0
			end
			return (get(keys[k + 1]) - get(keys[k - 1])) / (keys[k + 1].t - keys[k - 1].t)
		end
		local u = (t - a.t) / h
		local u2, u3 = u * u, u * u * u
		return get(a) * (2 * u3 - 3 * u2 + 1) + slope(i) * (h * (u3 - 2 * u2 + u)) + get(b) * (3 * u2 - 2 * u3) + slope(i + 1) * (h * (u3 - u2))
	end
	return function(t)
		local function vec(k, default)
			return interp(function(key)
				return key[k] or default
			end, t)
		end
		local tor, arm, blade = vec("torso"), vec("arm").Unit, vec("blade").Unit
		local la, ll, rl, hd = vec("la"), vec("ll"), vec("rl"), vec("head", V(0, 0, 0))
		local function e(v)
			return ori(v.X, v.Y, v.Z)
		end
		return {
			torso = CFrame.new(vec("off", V(0, 0, 0))) * e(tor),
			head = e(hd),
			la = ori(0, 0, la.Z) * ori(la.X, 0, 0),
			ra = armTo(arm, blade),
			blade = blade,
			ll = e(ll),
			rl = e(rl),
		}
	end
end

local function action(keys, cutStart, cutEnd, ground)
	return {
		length = keys[#keys].t,
		loop = false,
		priority = Enum.AnimationPriority.Action,
		fn = keyed(keys),
		ground = ground or "follow",
		attrs = { CorteInicio = cutStart or 0, CorteFim = cutEnd or 0 },
	}
end

-- torso/head/ll/rl = V(pitch, yaw, roll); la = V(pitch, 0, abre com valor negativo)
local G1 = {
	{ t = 0, torso = V(-4, -40, 0), arm = V(0.8, -0.35, 0.5), blade = V(0.8, 0.3, 0.5), la = V(25, 0, -20), ll = V(18, 10, 0), rl = V(-20, -25, 0) },
	{ t = 0.1, torso = V(-3, -68, 4), arm = V(0.8, 0, 0.6), blade = V(0.4, 0.3, 0.87), la = V(50, 0, -25), ll = V(28, 5, 0), rl = V(-30, -35, 0) },
	{ t = 0.17, torso = V(-12, -5, 0), arm = V(0.6, -0.1, -0.8), blade = V(0.95, 0, -0.3), la = V(0, 0, -40), ll = V(30, 5, 0), rl = V(-34, -30, 0) },
	{ t = 0.23, torso = V(-15, 42, -4), arm = V(-0.1, -0.15, -0.98), blade = V(-0.4, -0.05, -0.9), la = V(-35, 0, -45), ll = V(32, 10, 0), rl = V(-38, -20, 0) },
	{ t = 0.3, torso = V(-14, 66, -5), arm = V(-0.6, -0.2, -0.77), blade = V(-0.97, -0.05, 0.2), la = V(-50, 0, -40), ll = V(33, 15, 0), rl = V(-40, -15, 0) },
	{ t = 0.44, torso = V(-11, 70, -4), arm = V(-0.65, -0.28, -0.7), blade = V(-0.93, -0.1, 0.35), la = V(-45, 0, -35), ll = V(30, 15, 0), rl = V(-36, -15, 0) },
}
local G2 = {
	{ t = 0, torso = V(-11, 68, -4), arm = V(-0.65, -0.25, -0.7), blade = V(-0.93, -0.1, 0.35), la = V(-45, 0, -35), ll = V(28, 15, 0), rl = V(-32, -15, 0) },
	{ t = 0.08, torso = V(-8, 76, 0), arm = V(-0.7, -0.05, -0.7), blade = V(-0.75, 0.1, 0.65), la = V(-50, 0, -30), ll = V(10, 15, 0), rl = V(-8, -5, 0) },
	{ t = 0.15, torso = V(-12, 20, 4), arm = V(-0.1, 0, -1), blade = V(-0.85, 0.05, -0.5), la = V(-10, 0, -40), ll = V(-20, 20, 0), rl = V(24, -5, 0) },
	{ t = 0.21, torso = V(-14, -28, 5), arm = V(0.5, 0, -0.85), blade = V(0.5, 0.05, -0.87), la = V(35, 0, -35), ll = V(-34, 25, 0), rl = V(32, -8, 0) },
	{ t = 0.28, torso = V(-10, -58, 6), arm = V(0.9, 0.05, -0.3), blade = V(0.95, 0.15, 0.4), la = V(55, 0, -25), ll = V(-38, 25, 0), rl = V(34, -12, 0) },
	{ t = 0.42, torso = V(-8, -62, 5), arm = V(0.93, -0.05, 0), blade = V(0.8, 0.2, 0.6), la = V(50, 0, -22), ll = V(-34, 25, 0), rl = V(30, -12, 0) },
}
local G3 = {
	{ t = 0, torso = V(-8, -60, 5), arm = V(0.9, -0.25, 0.1), blade = V(0.8, 0.1, 0.6), la = V(50, 0, -22), ll = V(-30, 25, 0), rl = V(28, -12, 0) },
	{ t = 0.1, torso = V(-22, -62, 10), arm = V(0.65, -0.72, 0.3), blade = V(0.45, -0.45, 0.77), la = V(60, 0, -25), ll = V(16, 10, 0), rl = V(-14, -30, 0) },
	{ t = 0.17, torso = V(-14, -8, 4), arm = V(0.35, -0.6, -0.75), blade = V(0.6, -0.6, -0.55), la = V(10, 0, -45), ll = V(32, 5, 0), rl = V(-34, -30, 0) },
	{ t = 0.23, torso = V(2, 34, -5), arm = V(-0.05, 0.35, -0.94), blade = V(-0.25, 0.75, -0.6), la = V(-35, 0, -45), ll = V(30, 8, 0), rl = V(-38, -20, 0) },
	{ t = 0.3, torso = V(8, 52, -8), arm = V(-0.35, 0.85, -0.4), blade = V(-0.65, 0.5, 0.57), la = V(-50, 0, -40), ll = V(26, 12, 0), rl = V(-34, -15, 0) },
	{ t = 0.44, torso = V(7, 48, -7), arm = V(-0.3, 0.9, -0.3), blade = V(-0.5, 0.45, 0.74), la = V(-45, 0, -35), ll = V(24, 12, 0), rl = V(-30, -15, 0) },
}
local G4 = {
	{ t = 0, torso = V(6, 40, -6), arm = V(-0.2, 0.92, -0.3), blade = V(-0.3, 0.5, 0.8), la = V(-35, 0, -35), ll = V(22, 10, 0), rl = V(-26, -15, 0) },
	{ t = 0.14, torso = V(16, -18, 4), off = V(0, 0.7, 0), arm = V(0.3, 0.95, 0.15), blade = V(0.1, 0.25, 0.96), la = V(120, 0, -20), ll = V(-15, 5, 0), rl = V(-35, -10, 0) },
	{ t = 0.22, torso = V(-10, 0, 0), off = V(0, 0.5, 0), arm = V(0.2, 0.55, -0.8), blade = V(0.05, 0.8, -0.6), la = V(60, 0, -35), ll = V(25, 5, 0), rl = V(-35, -15, 0) },
	{ t = 0.28, torso = V(-34, 14, 0), arm = V(0.1, -0.3, -0.95), blade = V(0, -0.1, -1), la = V(-20, 0, -45), ll = V(44, 5, 0), rl = V(-46, -18, 0) },
	{ t = 0.34, torso = V(-42, 20, 0), arm = V(0, -0.72, -0.7), blade = V(-0.05, -0.3, -0.95), la = V(-60, 0, -40), ll = V(48, 5, 0), rl = V(-50, -18, 0) },
	{ t = 0.5, torso = V(-38, 18, 0), arm = V(0, -0.75, -0.66), blade = V(-0.05, -0.3, -0.95), la = V(-55, 0, -38), ll = V(46, 5, 0), rl = V(-48, -18, 0) },
	{ t = 0.68, torso = V(-10, -8, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(0, 0, -12), ll = V(14, 5, 0), rl = V(-16, -14, 0) },
}

local REST = { arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade }
local function dash(peak, endLL, endRL)
	local mid = table.clone(peak)
	peak.t, mid.t = 0.07, 0.25
	return action({
		{ t = 0, torso = peak.torso * 0.25, arm = REST.arm, blade = REST.blade, la = V(0, 0, -15), ll = peak.ll * 0.4, rl = peak.rl * 0.4 },
		peak,
		mid,
		{ t = 0.4, torso = peak.torso * 0.15, arm = REST.arm, blade = REST.blade, la = V(0, 0, -12), ll = endLL or V(20, 0, 0), rl = endRL or V(-22, 0, 0) },
	}, 0, 0, "clamp")
end

-- Mergulho: corpo quase na horizontal. armW/bladeW sao direcoes no mundo no pico e na saida.
local function dive(o)
	local function side(torso, armW, bladeW)
		local r = ori(torso.X, torso.Y, torso.Z)
		return r:VectorToObjectSpace(armW).Unit, r:VectorToObjectSpace(bladeW).Unit
	end
	local a1, b1 = side(o.torso, o.arm, o.blade)
	local a2, b2 = side(o.out, o.armOut, o.bladeOut)
	local low = V(0, o.low or -0.9, 0)
	local peak = { t = 0.06, torso = o.torso, head = o.head, off = low, arm = a1, blade = b1, la = o.la, ll = o.ll, rl = o.rl }
	local hold = table.clone(peak)
	hold.t = 0.2
	return action({
		{ t = 0, torso = o.torso * 0.45, head = o.head * 0.5, off = low * 0.4, arm = a1, blade = b1, la = o.la * 0.6, ll = o.ll * 0.5, rl = o.rl * 0.5 },
		peak,
		hold,
		{ t = 0.34, torso = o.out, head = V(-4, 0, 0), off = V(0, -0.25, 0), arm = a2, blade = b2, la = o.laOut, ll = o.llOut, rl = o.rlOut },
		{ t = 0.46, torso = V(-16, 0, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(-10, 0, -20), ll = V(22, 0, 0), rl = V(-26, 0, 0) },
	}, 0, 0, "clamp")
end

-- Arrancada: impulso, uma pose aberta segurada, apoio do pe da frente e a outra perna passa a frente.
-- lead = "ll" ou "rl" (perna lancada primeiro). Cada chave: { t, inclinacao, altura, perna da frente, perna de tras, braco esquerdo, braco da espada, lamina }
local function stride(lead, yaw, rows)
	local trail = if lead == "ll" then "rl" else "ll"
	local keys = {}
	for i, r in rows do
		local torso = V(r[2], yaw * math.clamp(-r[2] / 46, 0, 1), 0)
		local inv = ori(torso.X, torso.Y, torso.Z)
		keys[i] = {
			t = r[1], torso = torso, head = V(r[2] * 0.25, 0, 0), off = V(0, r[3], 0),
			[lead] = V(r[4], 0, 0), [trail] = V(r[5], 0, 0), la = r[6],
			arm = inv:VectorToObjectSpace(r[7]).Unit, blade = inv:VectorToObjectSpace(r[8]).Unit,
		}
	end
	return action(keys, 0, 0, "clamp")
end

local DEFS = {
	Parado = {
		length = 2,
		loop = true,
		priority = Enum.AnimationPriority.Idle,
		ground = "follow",
		fn = function(t)
			local b = math.sin(TAU * t / 2)
			local arm = ori(1.5 * b, 0, 2 * b)
			return {
				torso = ori(-4 - 1.2 * b, -16, 0),
				head = ori(1 * b, 0, 0),
				la = ori(0, 0, -12 - 2 * b) * ori(8 + 3 * b, 0, 0),
				ra = arm * armTo(REST.arm, REST.blade),
				blade = arm * REST.blade,
				ll = ori(13, 4, -3),
				rl = ori(-14, -24, 4),
			}
		end,
	},
	Ar = {
		length = 0.8,
		loop = true,
		priority = Enum.AnimationPriority.Movement,
		ground = "clamp",
		fn = function(t)
			local b = math.sin(TAU * t / 0.8)
			return {
				torso = ori(-8, -8, 0),
				head = ori(-4, 0, 0),
				la = ori(0, 0, -58 - 4 * b) * ori(20, 0, 0),
				ra = armTo(V(0.9, 0.1, 0.3), V(0.5, 0.5, 0.7)),
				blade = V(0.5, 0.5, 0.7).Unit,
				ll = ori(34 + 3 * b, 0, 0),
				rl = ori(-26 - 3 * b, 0, 0),
				liftL = V(0, 0.45, 0),
			}
		end,
	},
}

function M.definicoes()
	local d = table.clone(DEFS)
	d.Andar = variant(WALK, {})
	d.AndarEsq = variant(WALK, { torsoYaw = 42, legYaw = 82, amp = 27, lean = -5 })
	d.AndarDir = variant(WALK, { torsoYaw = -42, legYaw = -82, amp = 27, lean = -5 })
	d.Correr = variant(RUN, {})
	d.CorrerEsq = variant(RUN, { torsoYaw = 55, legYaw = 84, amp = 38, lean = -24, headYaw = 12, twist = 9 })
	d.CorrerDir = variant(RUN, { torsoYaw = -55, legYaw = -84, amp = 38, lean = -24, headYaw = -12, twist = 9 })
	-- frente: 1 lanca a perna esquerda com a espada a frente; 2 lanca a direita com a espada atras
	d.DashFrente = stride("ll", 8, {
		{ 0, -24, -0.2, 24, -46, V(-20, 0, -22), V(0.6, -0.7, -0.2), V(0.8, 0.1, -0.6) },
		{ 0.06, -48, -0.6, 42, -90, V(-46, 0, -22), V(0.5, -0.55, -0.67), V(0.5, 0.1, -0.86) },
		{ 0.24, -44, -0.55, 24, -84, V(-42, 0, -22), V(0.5, -0.57, -0.65), V(0.55, 0.1, -0.83) },
		{ 0.34, -34, -0.3, 0, -34, V(4, 0, -20), V(0.62, -0.72, -0.3), V(0.8, 0.12, -0.6) },
		{ 0.43, -27, -0.2, -32, 40, V(64, 0, -18), V(0.7, -0.68, 0.15), V(0.88, 0.15, -0.45) },
		{ 0.56, -18, 0, -24, 26, V(40, 0, -18), V(0.66, -0.74, 0.1), V(0.86, 0.12, -0.5) },
	})
	d.DashFrente2 = stride("rl", -8, {
		{ 0, -24, -0.2, 24, -46, V(40, 0, -20), V(0.65, -0.7, 0.3), V(0.9, 0.1, -0.2) },
		{ 0.06, -48, -0.6, 42, -90, V(96, 0, -16), V(0.62, -0.2, 0.76), V(0.82, 0.25, 0.5) },
		{ 0.24, -44, -0.55, 24, -84, V(90, 0, -16), V(0.64, -0.25, 0.73), V(0.84, 0.22, 0.45) },
		{ 0.34, -34, -0.3, 0, -34, V(40, 0, -20), V(0.68, -0.62, 0.35), V(0.95, 0.15, 0) },
		{ 0.43, -27, -0.2, -32, 40, V(-26, 0, -24), V(0.66, -0.74, -0.1), V(0.86, 0.14, -0.5) },
		{ 0.56, -18, 0, -24, 26, V(-16, 0, -20), V(0.64, -0.77, 0), V(0.86, 0.12, -0.5) },
	})
	d.DashTras = dash({ torso = V(26, -12, 0), head = V(-4, 0, 0), off = V(0, -0.4, 0), arm = V(0.7, -0.4, -0.6), blade = V(0.5, 0.1, -0.86), la = V(60, 0, -30), ll = V(52, 0, 0), rl = V(18, 0, 0) }, V(-18, 0, 0), V(20, 0, 0))
	-- de lado mergulha de cabeca na direcao do movimento
	d.DashEsq = dive({
		torso = V(-68, 66, 0), head = V(-14, 34, 0),
		arm = V(0.75, 0.3, 0.45), blade = V(0.78, 0.6, -0.1), la = V(30, 0, -40), ll = V(-84, 72, -8), rl = V(-60, 60, 8),
		out = V(-34, 46, 12), armOut = V(0.75, -0.3, 0.4), bladeOut = V(0.75, 0.62, -0.2), laOut = V(30, 0, -35), llOut = V(20, 40, 0), rlOut = V(-46, 50, 0),
	})
	d.DashDir = dive({
		torso = V(-68, -66, 0), head = V(-14, -34, 0),
		arm = V(0.8, -0.5, -0.1), blade = V(0.12, 0.97, -0.15), la = V(-30, 0, -34), ll = V(-60, -60, -8), rl = V(-84, -72, 8),
		out = V(-34, -44, -10), armOut = V(0.75, -0.62, 0), bladeOut = V(0.3, 0.92, -0.2), laOut = V(-40, 0, -40), llOut = V(-46, -50, 0), rlOut = V(20, -40, 0),
	})
	d.Golpe1 = action(G1, 0.11, 0.29)
	d.Golpe2 = action(G2, 0.08, 0.27)
	d.Golpe3 = action(G3, 0.11, 0.29)
	d.Golpe4 = action(G4, 0.16, 0.35)
	return d
end

-- Controles (Input Action System) em ReplicatedStorage.Inputs.PlayContext
local function buildInputs()
	local K = Enum.KeyCode
	local folder = ReplicatedStorage:FindFirstChild("Inputs") or Instance.new("Folder")
	folder.Name = "Inputs"
	local old = folder:FindFirstChild("PlayContext")
	if old then
		old:Destroy()
	end
	local context = Instance.new("InputContext")
	context.Name = "PlayContext"
	local function add(name, kind, bindings)
		local a = Instance.new("InputAction")
		a.Name, a.Type = name, kind
		for _, b in bindings do
			local binding = Instance.new("InputBinding")
			binding.Name, binding.KeyCode = b[1].Name, b[1]
			if b[2] then
				binding.Scale = b[2]
			end
			binding.Parent = a
		end
		a.Parent = context
	end
	local T = Enum.InputActionType
	add("Correr", T.Bool, { { K.LeftShift }, { K.ButtonL3 } })
	add("Dash", T.Bool, { { K.Q }, { K.ButtonB } })
	add("Atacar", T.Bool, { { K.MouseLeftButton }, { K.ButtonR2 } })
	add("SoltarMouse", T.Bool, { { K.LeftAlt } })
	add("CameraAnalogico", T.Direction2D, { { K.Thumbstick2 } })
	context.Parent = folder
	folder.Parent = ReplicatedStorage
end

function M.gerar()
	buildInputs()
	local character = buildCharacter()
	readJoints(character)
	local folder = ReplicatedStorage:FindFirstChild("Animacoes") or Instance.new("Folder")
	folder.Name = "Animacoes"
	folder:ClearAllChildren()
	local lines = {}
	for name, def in M.definicoes() do
		local ks, r = bake(name, def)
		ks.Parent = folder
		table.insert(lines, string.format("%s %.2fs pe %.3f..%.3f vel %s", name, def.length, r.low, r.high, tostring(ks:GetAttribute("Velocidade") and math.round(ks:GetAttribute("Velocidade") * 10) / 10)))
	end
	folder.Parent = ReplicatedStorage
	table.sort(lines)
	return table.concat(lines, "\n")
end

return M
