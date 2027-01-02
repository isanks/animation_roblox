--!strict
-- O sol do Juizo da Montanha, a final do machado: nasce na palma erguida, cresce, desce devagar ate o alvo, o engole e e partido ao
-- meio. EfeitosMontanha cuida do resto da cena; Cena pergunta a Sol.lugar onde ele esta.
-- Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local Fogo = require(script.Parent:WaitForChild("Fogo") :: ModuleScript) :: any
local solid = (require(script.Parent:WaitForChild("EfeitosCeu") :: ModuleScript) :: any).util.solid
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local UP, TAU = Vector3.yAxis, math.pi * 2
local PALE, ORANGE = Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 122, 20)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local random = Random.new()

-- segundos desde o acerto; iguais a EfeitosMontanha, Combate, Cena e a animacao
local Sol = { NASCE = 4.2, CHEIO = 6, LANCA = 6.25, ENCOSTA = 7.75 }
local FULL, TIGHT = 14, 10.2 -- diametro quando cheio e quando se fecha no alvo

-- Centro e diametro no segundo `t`, no espaco da cena: origem no chao, debaixo de quem usa; -Z para o alvo, que esta em `seen`.
function Sol.lugar(t: number, seen: Vector3): (Vector3, number)
	local size = 0.9 + (FULL - 0.9) * smooth((t - Sol.NASCE) / (Sol.CHEIO - Sol.NASCE)) ^ 1.3
	local rest = V(-0.5, 13.5 + size / 2 + 0.15 * math.sin(t * 2.4), -4.8)
	if t <= Sol.LANCA then
		return rest, size
	end
	local u = math.clamp((t - Sol.LANCA) / (Sol.ENCOSTA - Sol.LANCA), 0, 1)
	local f = 0.5 * smooth(u) + 0.5 * u * u
	local high = V(0, 24, -11.5) -- passa por cima e cai de pe
	local at = rest:Lerp(high, f):Lerp(high:Lerp(seen + UP * FULL * 0.42, f), f)
	local sink = smooth((t - Sol.ENCOSTA) / 0.5)
	return at:Lerp(seen + UP * 0.8, sink), FULL - (FULL - TIGHT) * sink
end

local function embers(parent: Instance): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence, e.Brightness = SPARK, ColorSequence.new(PALE, ORANGE), 1, 0, 2.5
	e.Size, e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3, 0.14), NumberSequenceKeypoint.new(1, 0) }), NumberSequence.new(0, 0.5)
	e.Lifetime, e.Speed, e.SpreadAngle, e.Drag, e.Acceleration = NumberRange.new(0.8, 2.2), NumberRange.new(10, 44), Vector2.new(180, 180), 1.8, V(0, -6, 0)
	e.Rate, e.Enabled, e.Parent = 0, false, parent
	return e
end

-- O sol inteiro: a bola e as labaredas que saem dela para todos os lados. draw(centro, diametro, tempo, opacidade)
local FLARES = 38
function Sol.novo(parent: Instance): (Vector3, number, number, number) -> ()
	local ball: BasePart = Energia.peca(parent, "planeta", "sol") or solid(parent, Enum.PartType.Ball, Vector3.one, ORANGE, Enum.Material.Neon)
	local rim = solid(parent, Enum.PartType.Ball, Vector3.one, PALE, Enum.Material.ForceField) -- a borda clara
	local haze, glow = Energia.peca(parent, "plano", "corona_2"), Energia.peca(parent, "plano", "brilho_brasa")
	local flares = {}
	for i = 1, FLARES do -- espalhadas por igual em volta da bola
		local y, a = 1 - (2 * i - 1) / FLARES, i * 2.39996
		local r = math.sqrt(1 - y * y)
		flares[i] = { draw = Fogo.lingua(parent, false, true), dir = V(math.cos(a) * r, y, math.sin(a) * r), tall = rnd(0.38, 0.78), wide = rnd(0.19, 0.3), pace = rnd(2.2, 4.4), phase = rnd(0, TAU) }
	end
	local source = solid(parent, Enum.PartType.Ball, Vector3.one, ORANGE, Enum.Material.SmoothPlastic)
	source.Transparency = 1
	local light = util.newLight(source, Color3.fromRGB(255, 182, 104), 60)
	return function(at, size, t, alpha)
		local pulse = 1 + 0.02 * math.sin(t * 11) + 0.02 * math.sin(t * 7.3)
		show(ball, C(at) * A(0.35, 0, 0.2) * A(0, t * 0.3, 0), Vector3.one * size, alpha)
		rim.Size, rim.Position, rim.Transparency = Vector3.one * size * 1.03, at, 1 - 0.85 * alpha
		face(haze, at, size * 2.2 / pulse, -t * 0.22, 0.3 * alpha)
		local eye, spin = (workspace.CurrentCamera.CFrame.Position - at).Unit, A(0.35, 0, 0.2) * A(0, t * 0.3, 0)
		for _, f in flares do -- as que apontam para a camera encolhem, para a bola nao sumir atras do fogo
			local dir = spin * f.dir
			local edge = smooth((0.45 - dir:Dot(eye)) / 0.4)
			local lean = (dir + spin.UpVector:Cross(dir) * 0.55).Unit -- todas penteadas para o mesmo lado, como num redemoinho
			f.draw(CFrame.lookAlong(at + dir * size * 0.43, lean), size * f.wide, size * f.tall * (0.72 + 0.28 * math.sin(t * f.pace + f.phase)) * edge, alpha * edge)
		end
		face(glow, at, size * 4.4, 0, 0.5 * alpha)
		source.Size, source.Position = Vector3.one * size * 0.94, at
		light.Brightness = 1.2 * alpha * smooth(size / 8)
	end
end

-- Partido ao meio: as metades se afastam para os lados, a luz enche tudo, um anel corre pelo chao e sobram labaredas e fagulhas.
-- frame: o centro do sol, com -Z na direcao do golpe; floor: altura do chao
function Sol.partir(frame: CFrame, size: number, floor: number)
	local center = frame.Position
	local ground = V(center.X, floor, center.Z)
	local anchor = newAnchor(C(center))
	local halves = { Energia.peca(anchor, "meia1", "sol"), Energia.peca(anchor, "meia2", "sol") }
	local shock = Energia.peca(anchor, "plano", "anel_fumaca")
	local core = solid(anchor, Enum.PartType.Ball, Vector3.one, PALE, Enum.Material.Neon)
	local star = Energia.peca(anchor, "plano", "estrela_selo")
	local rays = { Energia.peca(anchor, "plano", "corona_1"), Energia.peca(anchor, "plano", "corona_2") }
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local tongues, rocks = {}, {}
	for i = 1, 30 do
		local a = i / 30 * TAU + rnd(-0.1, 0.1)
		tongues[i] = { draw = Fogo.chama(anchor, false, i % 3 == 0), dir = V(math.cos(a), 0, math.sin(a)), far = rnd(5, 15), tall = rnd(3, 7.5), late = rnd(0, 0.16), phase = rnd(0, TAU) }
	end
	for i = 1, 20 do
		local a, s = rnd(0, TAU), rnd(0.6, 1.7)
		rocks[i] = { part = Pedras.solta(anchor, V(s, s * 0.8, s * 0.9), nil, if i % 3 == 0 then ORANGE else Color3.fromRGB(112, 92, 82), i % 3 == 0), v = V(math.cos(a) * rnd(8, 26), rnd(18, 40), math.sin(a) * rnd(8, 26)), spin = random:NextUnitVector() * 8 }
	end
	local source = solid(anchor, Enum.PartType.Ball, Vector3.one * size * 0.8, ORANGE, Enum.Material.SmoothPlastic)
	source.Position, source.Transparency = center, 1
	local light = util.newLight(source, Color3.fromRGB(255, 196, 120), 60)
	local rain = embers(source)
	anchor.Parent = workspace
	Fogo.estouro(center, 2, frame.LookVector * 0.4)
	Fogo.estouro(ground + UP * 2, 1.3)
	rain:Emit(220)
	Pedras.cratera(ground, 11, 0.55)
	animate(2.2, function(t: number)
		local open = easeOut(t / 0.6)
		for i, part in halves do
			local s = i * 2 - 3
			show(part, frame * C(-s * size * (0.04 + 0.85 * open), size * 0.12 * open - 9 * t * t, 0) * A(0, 0, s * 0.75 * open), Vector3.one * size, 1 - smooth((t - 0.22) / 0.4))
		end
		face(shock, center, size * (0.9 + 4.6 * easeOut(t / 0.8)), t, 1 - smooth(t / 0.75))
		local heart = size * 0.75 * (1 - smooth((t - 0.05) / 0.35))
		core.Size, core.Position, core.Transparency = Vector3.one * math.max(heart, 0.05), center, if heart > 0.06 then 0.05 else 1
		face(star, center, size * 5 * easeOut(t / 0.1), 0.2, 1 - smooth((t - 0.08) / 0.4))
		for i, part in rays do
			face(part, center, size * (2.3 + (1.6 + i) * open), (3 - 2 * i) * t, 0.9 * (1 - smooth(t / 0.55)))
		end
		for i, ring in rings do
			local u = math.clamp((t - 0.09 * (i - 1)) / 0.95, 0, 1)
			local w = 8 + (62 - 13 * i) * easeOut(u)
			show(ring, C(ground + UP * (0.25 + 2.4 * (i - 1))) * A(math.pi / 2, 0, i + t), V(w, w, 0.05), if u <= 0 then 0 else 0.95 * (1 - smooth(u)))
		end
		for _, f in tongues do
			local s = t - f.late
			local tall = f.tall * easeOut(s / 0.15) * (1 - 0.65 * smooth((s - 0.45) / 1.1)) * (1 + 0.14 * math.sin(t * 20 + f.phase))
			f.draw(ground + f.dir * (2 + f.far * easeOut(s / 0.45)), 0.42 * tall + 0.06 * f.tall, tall, if s > 0 then 1 - smooth((s - 0.7) / 1) else 0)
		end
		for _, r in rocks do
			local go = r.v * t - UP * 30 * t * t
			r.part.CFrame = C(ground + V(go.X, math.max(go.Y, 0.2), go.Z)) * A(r.spin.X * t, r.spin.Y * t, r.spin.Z * t)
			r.part.Transparency = smooth((t - 1.3) / 0.7)
		end
		light.Brightness = 6 * (1 - smooth(t / 1.1))
	end)
	task.delay(3.4, anchor.Destroy, anchor)
end

return Sol
