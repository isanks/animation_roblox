--!strict
-- VFX da skill Vortice: um redemoinho pequeno junta energia nos pes, explode em pinceladas que se abrem
-- pelo chao e se desmancha em aneis finos. Detalhe em Energia, brilho em Beams.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local tinta = (require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any).tinta
local newAnchor, newArc, setArc = base.newAnchor, base.newArc, base.setArc
local animate, easeOut, smooth = base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo

local Vortice = {}

local FULL = math.pi * 2
local RADIUS = 13 -- perto da metade da caixa de dano em Combate
local WHITE = Color3.new(1, 1, 1)
local LILAC, VIOLET, BLUE = Color3.fromRGB(215, 180, 255), Color3.fromRGB(135, 60, 255), Color3.fromRGB(80, 70, 255)

local random = Random.new()

-- Carga: textura, raio, voltas por segundo, brilho
local GATHER = {
	{ "arco", "fita_sombra", 5, 1.2, 0.9 },
	{ "arco", "fita_vortice", 4.6, 1.5, 1 },
	{ "arco", "fita_vortice", 3.4, 2.1, 1 },
	{ "espiral", "fita_vortice", 4.4, 1.1, 0.95 },
	{ "espiral", "fita_sombra", 3.6, 1.6, 0.8 },
}

local function dye(texture: string, tint: string): string
	return (texture:gsub("vortice", tint))
end

-- Devolve uma funcao que interrompe a carga (apaga em 0.15 s).
function Vortice.carga(character: Model, duration: number): () -> ()
	local tint, LILAC, VIOLET, BLUE = tinta(character, "vortice", LILAC, VIOLET, BLUE)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local sword = character:FindFirstChild("Espada") :: BasePart
	local floorY = util.groundY(root) + 0.1
	local origin = root.Position
	local air = newAnchor(CFrame.new(origin))
	local strokes = {}
	for i, g in GATHER do
		strokes[i] = { part = Energia.peca(air, g[1], dye(g[2], tint)), turn = rnd(0, FULL) }
	end
	local wrap = { Energia.peca(air, "tubo", "tubo_" .. tint), Energia.peca(air, "tubo", "tubo_" .. tint) }
	local flare = Energia.peca(air, "plano", "estrela_" .. tint)
	local bolts, goals = {}, {}
	for i = 1, 4 do
		bolts[i] = Energia.raio(air, if i == 4 then "sombra" else tint)
	end
	-- fios puxados para o centro, rente ao chao
	local pulled = {}
	for i = 1, 26 do
		pulled[i] = { s = util.newStreak(air, if i % 3 == 0 then WHITE else LILAC, if i % 2 == 0 then VIOLET else BLUE), angle = rnd(0, FULL), height = rnd(0.1, 2.6), reach = rnd(6, 11), phase = rnd(0, 1), width = rnd(0.05, 0.13) }
	end
	local light = util.newLight(air, VIOLET, 20)
	air.Parent = workspace

	local stoppedAt: number? = nil
	local nextJitter = 0
	animate(duration + 0.16, function(t)
		local x = math.min(t / duration, 1)
		local level = smooth(t / 0.15) * (1 - smooth((t - duration) / 0.12))
		if stoppedAt then
			level *= 1 - smooth((t - stoppedAt) / 0.15)
		elseif not root.Parent or not sword.Parent then
			stoppedAt = t
		end
		local ground = CFrame.new(root.Position.X, floorY, root.Position.Z)
		local size = (1.5 - 0.5 * easeOut(t / 0.3)) * (1 - 0.45 * smooth((x - 0.75) / 0.25))
		for i, g in GATHER do
			local wide = (g[3] :: number) * 2 * size
			show(strokes[i].part, ground * CFrame.new(0, wide * 0.13, 0) * CFrame.Angles(0, strokes[i].turn - FULL * (g[4] :: number) * t * (1 + x), 0), Vector3.new(wide, wide * 0.5, wide), (g[5] :: number) * level)
		end
		local hilt = sword.CFrame * CFrame.new(0, 0, -0.7)
		for i, part in wrap do
			local wide = if i == 1 then 1.3 else 0.8
			show(part, hilt * CFrame.new(0, 0, -2.3) * CFrame.Angles(0, 0, t * 10 + i * 2), Vector3.new(wide, wide, 5.2), 0.95 * level)
		end
		face(flare, hilt * Vector3.new(0, 0, -4.4), 1.5 + 4.5 * x * x, -t * 2, level * smooth((x - 0.25) / 0.3))
		for _, p in pulled do
			local u = (t * 2.4 + p.phase) % 1
			local function at(f: number): Vector3
				local angle, radius = p.angle - 2.2 * f, p.reach * (1 - f) + 0.6
				return ground.Position - origin + Vector3.new(math.cos(angle) * radius, p.height * (1 - 0.5 * f), math.sin(angle) * radius)
			end
			p.s.a.Position, p.s.b.Position = at(easeOut(u)), at(u * 0.75)
			p.s.beam.Width0, p.s.beam.Width1 = p.width, 0
			fadeTo(p.s.beam, 0.8 * level * smooth(u / 0.3) * (1 - smooth((u - 0.7) / 0.3)), 0)
		end
		if t >= nextJitter then
			nextJitter = t + util.FLICKER
			for i = 1, 4 do
				local angle, radius = rnd(0, FULL), rnd(2.5, 5)
				goals[i] = Vector3.new(math.cos(angle) * radius, 0.1, math.sin(angle) * radius)
			end
		end
		for i = 1, 4 do
			Energia.esticar(bolts[i], hilt * Vector3.new(0, 0, -3), ground.Position + goals[i], 2.4, level * smooth((x - 0.3) / 0.3))
		end
		light.Brightness = 1.5 * level * (0.4 + 0.6 * x)
	end)
	Debris:AddItem(air, duration + 0.3)
	local start = os.clock()
	return function()
		stoppedAt = stoppedAt or os.clock() - start
	end
end

-- Explosao: malha, textura, raio final, voltas, atraso, vida, altura
local WAVES = {
	{ "espiral", "fita_sombra", 1, 1.1, 0, 0.95, 0.5 },
	{ "espiral", "fita_vortice", 1.02, 1.3, 0, 0.9, 0.55 },
	{ "espiral", "fita_vortice", 0.72, 1.7, 0.03, 0.8, 0.6 },
	{ "arco", "fita_vortice", 1.15, 0.9, 0.02, 0.85, 0.7 },
	{ "arco", "fita_sombra", 1.05, 0.95, 0.04, 0.95, 0.7 },
	{ "arco", "fita_vortice", 0.85, 1.25, 0.05, 0.8, 0.9 },
	{ "arco", "fita_vortice", 0.6, 1.7, 0, 0.7, 1.1 },
	{ "arco", "fita_vortice", 1.35, 0.7, 0.08, 1, 0.5 },
}

function Vortice.explosao(root: BasePart)
	local tint, LILAC, VIOLET, BLUE = tinta(root.Parent, "vortice", LILAC, VIOLET, BLUE)
	local floorY = util.groundY(root) + 0.1
	local center = Vector3.new(root.Position.X, floorY, root.Position.Z)
	local ground = CFrame.new(center)
	local anchor = newAnchor(ground * CFrame.new(0, 1.5, 0))
	local flat = newAnchor(ground * CFrame.Angles(-math.pi / 2, 0, 0))

	local waves = {}
	for i, w in WAVES do
		waves[i] = { part = Energia.peca(anchor, w[1], dye(w[2], tint)), turn = rnd(0, FULL), tilt = CFrame.Angles(rnd(-0.1, 0.1), 0, rnd(-0.1, 0.1)) }
	end
	-- funis: textura, diametro, altura, brilho
	local FUNNELS = { { "tubo_sombra", 15, 10, 0.7 }, { "tubo_vortice", 13, 11, 0.95 }, { "tubo_vortice", 8, 13, 0.95 } }
	local funnels = {}
	for i, f in FUNNELS do
		funnels[i] = Energia.peca(anchor, "funil", dye(f[1] :: string, tint))
	end
	local splashes = {}
	for i, s in { { "sombra", 24, 0.5 }, { tint, 21, 0.42 }, { tint, 12, 0.5 } } do
		splashes[i] = { part = Energia.peca(anchor, "plano", "estouro_" .. s[1]), size = s[2] :: number, life = s[3] :: number, roll = rnd(0, FULL) }
	end
	local smoke = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }

	-- raios que sobem em volta e rachaduras no chao
	local risers = {}
	for i = 1, 9 do
		risers[i] = { bolt = Energia.raio(anchor, if i % 3 == 0 then "sombra" else tint), angle = i / 9 * FULL + rnd(-0.3, 0.3), from = rnd(1.5, 4), to = rnd(6, 11), height = rnd(4, 10), life = rnd(0.35, 0.65) }
	end
	local cracks = {}
	for i = 1, 10 do
		local angle = i / 10 * FULL + rnd(-0.2, 0.2)
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		cracks[i] = { bolt = Energia.raio(anchor, if i % 2 == 0 then "sombra" else tint), from = center + dir * 0.8 + Vector3.new(0, i * 0.008, 0), to = center + dir * rnd(8, 13) + Vector3.new(0, i * 0.008, 0) }
	end
	local sparks = {}
	for i = 1, 46 do
		local angle, rise = rnd(0, FULL), rnd(0.05, 1.1)
		local color = ({ WHITE, LILAC, VIOLET, BLUE })[(i - 1) % 4 + 1]
		sparks[i] = { s = util.newStreak(anchor, color, if color == WHITE then LILAC else color), dir = Vector3.new(math.cos(angle) * math.cos(rise), math.sin(rise), math.sin(angle) * math.cos(rise)), reach = rnd(8, 19), width = rnd(0.08, 0.32), life = rnd(0.4, 0.85) }
	end
	local halo = { newArc(flat, 8, false), newArc(flat, 8, false) }
	util.dimArc(halo[1], VIOLET)
	util.dimArc(halo[2], LILAC)
	local rocks = {}
	for i = 1, 18 do
		local angle = rnd(0, FULL)
		rocks[i] = { part = util.rock(anchor), dir = Vector3.new(math.cos(angle), 0, math.sin(angle)), speed = rnd(7, 17), up = rnd(12, 25), spin = random:NextUnitVector() * 9 }
	end
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(160, 156, 170):Lerp(VIOLET, 0.2), Color3.fromRGB(70, 64, 90))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(1, 1) })
	dust.Size, dust.Lifetime = NumberSequence.new(2, 6), NumberRange.new(0.8, 1.5)
	dust.Speed, dust.Drag, dust.SpreadAngle = NumberRange.new(14, 26), 4, Vector2.new(180, 8)
	dust.Rotation, dust.RotSpeed, dust.Enabled = NumberRange.new(0, 360), NumberRange.new(-40, 40), false
	dust.EmissionDirection = Enum.NormalId.Front
	dust.Parent = anchor
	local light = util.newLight(anchor, VIOLET, 30)
	anchor.Parent, flat.Parent = workspace, workspace
	dust:Emit(40)

	local nextJitter = 0
	animate(1.9, function(t)
		for i, w in WAVES do
			local wave = waves[i]
			local since = t - (w[5] :: number)
			local u = math.clamp(since / (w[6] :: number), 0, 1)
			local wide = (w[3] :: number) * RADIUS * 2 * (0.22 + 0.78 * easeOut(since / 0.38) + 0.1 * u)
			local tall = wide * (w[7] :: number) * (1 - 0.55 * u)
			local spin = wave.turn - FULL * (w[4] :: number) * (0.75 * easeOut(since / 0.5) + 0.35 * t)
			show(wave.part, ground * wave.tilt * CFrame.new(0, tall * 0.24, 0) * CFrame.Angles(0, spin, 0), Vector3.new(wide, tall, wide), (if since < 0 then 0 else smooth(since / 0.04)) * (1 - smooth((u - 0.35) / 0.65)))
		end
		for i, f in FUNNELS do
			local u = math.clamp(t / 0.95, 0, 1)
			local wide = (f[2] :: number) * (0.35 + 0.65 * easeOut(t / 0.3)) * (1 + 0.35 * u)
			local tall = (f[3] :: number) * easeOut(t / 0.22) + 0.1
			show(funnels[i], ground * CFrame.new(0, tall / 2 + 2 * u, 0) * CFrame.Angles(0, -t * (9 - i) + i * 2, 0), Vector3.new(wide, tall, wide), (f[4] :: number) * smooth(t / 0.05) * (1 - smooth((t - 0.2 - i * 0.06) / 0.5)))
		end
		for _, s in splashes do
			local u = math.clamp(t / s.life, 0, 1)
			face(s.part, center + Vector3.new(0, 2.5, 0), s.size * (0.3 + 0.7 * easeOut(u * 1.4)), s.roll + 0.3 * u, 1 - smooth((u - 0.2) / 0.8))
		end
		-- a fumaca fica por ultimo e se abre devagar
		for i, part in smoke do
			local since = t - 0.06 - i * 0.14
			local u = math.clamp(since / 1.5, 0, 1)
			local wide = RADIUS * 2 * (0.4 + (1 + 0.2 * i) * easeOut(u))
			show(part, ground * CFrame.new(0, 0.15 + 0.5 * i * u, 0) * CFrame.Angles(0, -i - 0.7 * easeOut(u), 0) * CFrame.Angles(-math.pi / 2, 0, 0), Vector3.new(wide, wide, 0.05), 0.95 * smooth(since / 0.1) * (1 - smooth((u - 0.45) / 0.55)))
		end
		if t >= nextJitter then
			nextJitter = t + util.FLICKER
			for _, r in risers do
				r.angle -= 0.16
			end
		end
		for _, r in risers do
			local dir = Vector3.new(math.cos(r.angle), 0, math.sin(r.angle))
			local reach = easeOut(t / 0.2)
			Energia.esticar(r.bolt, center + dir * r.from, center + dir * (r.from + (r.to - r.from) * reach) + Vector3.new(0, r.height * reach, 0), 3.6, 1 - smooth((t - r.life * 0.5) / (r.life * 0.6)))
		end
		local heat = smooth(t / 0.08) * (1 - smooth((t - 0.45) / 1.3))
		for _, c in cracks do
			Energia.esticar(c.bolt, c.from, c.from:Lerp(c.to, easeOut(t / 0.16)), 3.2, heat, Vector3.yAxis)
		end
		for _, s in sparks do
			local u = math.clamp(t / s.life, 0, 1)
			local out = easeOut(u)
			s.s.a.Position, s.s.b.Position = s.dir * s.reach * out * smooth(u) * 0.9, s.dir * s.reach * out
			s.s.beam.Width0, s.s.beam.Width1 = s.width * (1 - smooth(u)), 0
			fadeTo(s.s.beam, 0.95 * (1 - smooth((u - 0.35) / 0.65)), 0.4 * (1 - smooth(u)))
		end
		for i, arc in halo do
			local u = math.clamp(t / 0.8, 0, 1)
			setArc(arc, RADIUS * (0.25 + 0.85 * easeOut(u)), -t * 3, FULL - t * 3, function()
				return (if i == 1 then 5 else 1.6) * (1 - 0.6 * u)
			end, function(f: number)
				return (if i == 1 then 0.22 else 0.3) * (1 - smooth(u)) * (0.6 + 0.4 * math.cos(f * FULL))
			end)
		end
		for _, r in rocks do
			local at = r.dir * (1.5 + r.speed * t) + Vector3.new(0, math.max(0, r.up * t - 26 * t * t), 0)
			r.part.CFrame = ground * CFrame.new(at) * CFrame.Angles(r.spin.X * t, r.spin.Y * t, r.spin.Z * t)
			r.part.Transparency = smooth((t - 1) / 0.7)
		end
		light.Brightness = 2 * (1 - smooth(t / 0.9))
	end)
	Debris:AddItem(anchor, 2)
	Debris:AddItem(flat, 2)
end

return Vortice
