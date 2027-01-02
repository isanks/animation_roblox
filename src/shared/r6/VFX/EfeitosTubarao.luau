--!strict
-- VFX das habilidades proprias da Mare Alta, o tridente: Fundo do Mar (uma bola de agua que voa, sobe do chao em volta do alvo e o deixa
-- boiando la dentro) e Tubarao (tres barbatanas cortam o alvo e o bicho, todo de agua, salta debaixo dele com a boca aberta). Perfurar e
-- Helice na voz dele, o poder e a final ficam em EfeitosTridente.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local agua = (require(script.Parent:WaitForChild("EfeitosTridente") :: ModuleScript) :: any).util
local mare = (require(script.Parent:WaitForChild("EfeitosMare") :: ModuleScript) :: any).util
local chao = (require(script.Parent:WaitForChild("EfeitosLua") :: ModuleScript) :: any).util
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local wave = (require(script.Parent:WaitForChild("EfeitosChefes") :: ModuleScript) :: any).util.wave
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face
local drops, flat, crown, jets, newRing, ring, nearer = agua.drops, agua.flat, agua.crown, agua.jets, agua.newRing, agua.ring, agua.nearer

local Tubarao = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local WATER, SPLASH = Color3.fromRGB(70, 220, 216), Color3.fromRGB(130, 214, 214)

-- peca cheia, sem a transparencia da textura
local function solid(part: MeshPart?, cframe: CFrame, size: Vector3, alpha: number)
	show(part, cframe, size, alpha)
	if part and alpha > 0.96 then
		part.Transparency = 0
	end
end

-- uma bola de agua: a massa, os fios que correm por cima e o contorno, sempre de frente para a camera
local function newBall(anchor: Instance): (Vector3, number, number, number, number) -> ()
	local core, skin, rim = Energia.peca(anchor, "planeta", "correnteza"), Energia.peca(anchor, "planeta", "tubo_mare"), Energia.peca(anchor, "plano", "bolha")
	return function(at, wide, squash, turn, alpha)
		local size = V(wide * (1 + squash), wide * (1 - squash), wide * (1 + squash))
		show(core, C(at) * A(0.3, turn, 0.2), size * 0.97, 0.3 * alpha)
		show(skin, C(at) * A(0.5, -turn * 1.4, 0.3), size, 0.5 * alpha)
		face(rim, at, wide * 1.09, 0.06 * math.sin(turn * 3), alpha)
	end
end

-- Fios de agua sobem do chao e se juntam nos dentes do tridente, numa bola que cresce. Devolve como interromper.
function Tubarao.junta(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local weapon = character:FindFirstChild("Espada") :: BasePart?
	local low = util.groundY(root)
	local anchor = newAnchor(root.CFrame)
	local ball = newBall(anchor)
	local hoops = { newRing(anchor), newRing(anchor) }
	local pool = Energia.peca(anchor, "plano", "redemoinho")
	local threads = {}
	for i = 1, 5 do
		threads[i] = { part = Energia.peca(anchor, "tubo", "correnteza"), a = i / 5 * TAU + rnd(-0.3, 0.3), r = rnd(2.4, 4), late = 0.03 * i }
	end
	local drip = drops(anchor, 0.24, 10, function(e)
		e.Rate, e.SpreadAngle = 50, Vector2.new(80, 80)
	end)
	local light = util.newLight(anchor, WATER, 14)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration + 0.15, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1 - smooth((t - duration) / 0.1)
		local goal = if weapon and weapon.Parent then weapon.CFrame * V(0, 0, -5.9) else root.Position
		local full = smooth(t / duration)
		anchor.Position = goal
		ball(goal, 0.3 + 2.5 * full, 0.05 * math.sin(t * 30), t * 9, full * fade)
		for i, pair in hoops do
			local u = (t * 2.6 + i * 0.5) % 1
			ring(pair, goal + UP * (0.5 - u), 6 * (1 - u) + 1.4, 1.1, t * 14 + i, 0.8 * math.sin(u * PI) * full * fade)
		end
		for _, s in threads do -- cada fio sai do chao e se estica ate a ponta
			local u = math.clamp((t - s.late) / math.max(0.1, duration - 0.1), 0, 1)
			local foot = V(root.Position.X + math.cos(s.a + 2 * u) * s.r, low, root.Position.Z + math.sin(s.a + 2 * u) * s.r)
			local head, tail = foot:Lerp(goal, easeOut(u / 0.6)), foot:Lerp(goal, smooth((u - 0.35) / 0.65))
			local long = (head - tail).Magnitude
			if s.part and long > 0.1 then
				show(s.part, CFrame.lookAt((head + tail) / 2, head) * A(0, 0, t * 12), V(0.34, 0.34, long), 0.9 * smooth(u / 0.1) * fade)
			else
				show(s.part, C(goal), Vector3.one * 0.05, 0)
			end
		end
		flat(pool, V(root.Position.X, low + 0.1, root.Position.Z), t * 7, 4 + 5 * full, 0.75 * full * fade)
		drip.Enabled = t < duration and not stopped
		light.Brightness = 0.7 * full * fade
	end)
	task.delay(duration + 1.4, anchor.Destroy, anchor)
	return function()
		stopped = stopped or now
	end
end

-- Fundo do Mar ---------------------------------------------------------------

function Tubarao.lanca(root: BasePart) -- a bola atravessa o campo rente ao chao, molhando o caminho
	local look = (root.CFrame.LookVector * FLAT).Unit
	local floorAt = chao.floorFinder(util.groundY(root))
	local start = root.Position + look * 3 + UP * 0.6
	local reach = math.max(1, chao.reachOf(root) - 3)
	local anchor = newAnchor(CFrame.lookAlong(start, look))
	local ball = newBall(anchor)
	local tails = { Energia.peca(anchor, "tubo", "correnteza"), Energia.peca(anchor, "tubo", "tubo_mare"), Energia.peca(anchor, "tubo", "tubo_mare") }
	local hoops = { newRing(anchor), newRing(anchor) }
	local laces = {}
	for i = 1, 6 do
		local far = reach * (i - 0.3) / 6
		laces[i] = { part = Energia.peca(anchor, "plano", "rastro_mare"), at = floorAt(start + look * far) + UP * (0.1 + 0.004 * i), far = far, turn = rnd(0, TAU) }
	end
	local nose = newAnchor(anchor.CFrame)
	nose.Parent = anchor
	local spray = drops(nose, 0.3, 16, function(e)
		e.Rate, e.SpreadAngle = 240, Vector2.new(60, 60)
	end)
	local light = util.newLight(nose, WATER, 16)
	anchor.Parent = workspace
	local arrive = reach / 80
	animate(arrive + 0.9, function(t)
		local far = math.min(reach, 80 * t)
		local at = start + look * far
		local gone = smooth((t - arrive) / 0.08)
		nose.CFrame = CFrame.lookAlong(at, look)
		ball(at, 3.1, 0.06 * math.sin(t * 60), t * 14, 1 - gone)
		for i, part in tails do -- a cauda de agua que ela arrasta
			local long = math.min(far, 5.5 + 1.5 * i) * (1 - gone)
			local wide = 1.5 + 0.5 * i
			show(part, CFrame.lookAlong(at - look * long * 0.5, look) * A(0, 0, t * (14 + 5 * i)), V(wide, wide, math.max(long, 0.1)), (0.95 - 0.15 * i) * (1 - gone))
		end
		for i, pair in hoops do
			local part = at - look * (1.6 * i)
			for k, piece in pair do
				show(piece, CFrame.lookAlong(part, look) * A(-PI / 2, 0, 0) * A(0, t * 22 + k * PI + i, 0), V(4.6 - 0.7 * i, 1.2, 4.6 - 0.7 * i), 0.9 * (1 - gone))
			end
		end
		for _, l in laces do
			local age = t - l.far / 80
			flat(l.part, l.at, l.turn, 5.5 * (0.6 + 0.4 * easeOut(age / 0.2)), if age > 0 then 0.75 * smooth(age / 0.06) * (1 - smooth((age - 0.25) / 0.5)) else 0)
		end
		spray.Enabled = t < arrive
		light.Brightness = 0.7 * (1 - gone)
	end)
	task.delay(arrive + 1.8, anchor.Destroy, anchor)
end

local RISE = 0.3 -- quanto a agua leva para se fechar
function Tubarao.fundo(model: Model)
	local body, humanoid = model:FindFirstChild("HumanoidRootPart") :: BasePart?, model:FindFirstChildOfClass("Humanoid")
	if not body or not humanoid then
		return
	end
	local k = math.max(1, model:GetScale())
	local low = util.groundY(body)
	local foot = V(body.Position.X, low + 0.1, body.Position.Z)
	local anchor = newAnchor(C(body.Position))
	local ball = newBall(anchor)
	local hoops = { newRing(anchor), newRing(anchor), newRing(anchor) }
	local pool, lace = Energia.peca(anchor, "plano", "redemoinho"), Energia.peca(anchor, "plano", "rastro_mare")
	local cups = { Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "coroa", "coroa") }
	local columns = { Energia.peca(anchor, "tromba", "correnteza"), Energia.peca(anchor, "tromba", "tubo_mare") }
	local air = {}
	for i = 1, 11 do -- o ar que ele solta
		air[i] = { part = Energia.peca(anchor, "plano", "bolha"), a = rnd(0, TAU), r = rnd(0.3, 2.3), late = rnd(0, 1), pace = rnd(0.55, 1.1), size = rnd(0.3, 0.85) }
	end
	local spray = drops(anchor, 0.34, 34, function(e)
		e.SpreadAngle = Vector2.new(180, 180)
	end)
	local drip = drops(anchor, 0.22, 4, function(e)
		e.Rate, e.SpreadAngle, e.EmissionDirection = 26, Vector2.new(40, 40), Enum.NormalId.Bottom
	end)
	local light = util.newLight(anchor, WATER, 18 * k)
	anchor.Parent = workspace
	local burst: { any }? = nil
	Sons.tocar("fundoFecha", foot + UP * 3)
	wave(foot, 7 * k, 0.7, SPLASH, 0.7)
	local health, hit = humanoid.Health, -10
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Mar" or t > 11) then
			freeAt = t
			burst = jets(anchor, foot, 9, 2 * k, 6 * k, 5 * k)
			spray:Emit(90)
			drip.Enabled = false
			wave(foot, 10 * k, 0.8, SPLASH, 0.8)
			Sons.tocar("fundoAbre", anchor.Position)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 1.1 then
			finished = true
			anchor:Destroy()
			return
		end
		if humanoid.Health < health then -- cada golpe de fora faz a agua tremer
			hit = t
			spray:Emit(12)
		end
		health = humanoid.Health
		local at = if freeAt then anchor.Position else body.Position
		anchor.Position = at
		local born, live = easeOut((t - 0.12) / RISE), 1 - smooth(since / 0.14)
		local jolt = math.sin((t - hit) * 30) * math.exp(-6 * (t - hit)) * 0.14
		local wide = 8.2 * k * born * (1 + 0.45 * easeOut(since / 0.16))
		ball(at, wide, 0.035 * math.sin(t * 5.2) + jolt, t * 0.9, smooth((t - 0.1) / 0.12) * live)
		for i, pair in hoops do -- correntes que dao a volta por fora, cada uma numa altura
			local fresh = 1 - easeOut((t - 0.06 * i) / 0.35)
			local up = (i - 2) * 1.9 * k + 0.4 * math.sin(t * 2.2 + i * 2)
			local around = math.sqrt(math.max(0.2, 1 - (up / (4.3 * k)) ^ 2)) * 9.4 * k
			ring(pair, at + UP * up, around * (1 + 0.8 * fresh), 1.7 * k, t * (4.4 + 0.9 * i) + i * 2, 0.9 * (1 - fresh) * live)
		end
		-- a agua sobe do chao e se fecha por cima dele
		for i, part in columns do
			local high = (at.Y - low + 4.6 * k) * easeOut(t / 0.2)
			show(part, C(foot + UP * high * 0.5) * A(0, t * (11 + 4 * i), 0), V((6.2 + i) * k, high, (6.2 + i) * k), 0.85 * smooth(t / 0.05) * (1 - smooth((t - 0.2) / 0.28)))
		end
		crown(cups[1], C(foot), 11 * k, 5.4 * k, t, 0.6, 0.95)
		crown(cups[2], C(foot), 13 * k, 5 * k, since, 0.7, 1)
		for _, b in air do
			local u = (t * b.pace + b.late) % 1
			local a = b.a + 2.2 * t
			local spot = at + V(math.cos(a) * b.r, -2.9 + 5.9 * u, math.sin(a) * b.r) * k
			face(b.part, nearer(spot, 0.4), b.size * k * (0.5 + 0.7 * u), 0, smooth(u / 0.15) * (1 - smooth((u - 0.82) / 0.18)) * smooth((t - 0.3) / 0.2) * live)
		end
		local calm = 1 - smooth((since - 0.2) / 0.7)
		flat(pool, foot, t * 3.2, 11 * k * (0.5 + 0.5 * easeOut(t / 0.3)) * (1 + 0.5 * easeOut(since / 0.4)), 0.9 * smooth(t / 0.08) * calm)
		flat(lace, foot + UP * 0.05, 1 + t * 0.4, 14 * k * (1 + 0.3 * easeOut(since / 0.4)), 0.65 * smooth((t - 0.1) / 0.2) * calm)
		if burst then
			mare.moveJets(burst, since, 0.9)
		end
		light.Brightness = (0.5 + 0.5 * math.exp(-4 * t)) * smooth(t / 0.1) * live
	end)
end

-- Tubarao --------------------------------------------------------------------

-- barbatanas: { onde nascem, giro, espessura-altura-corda, se vao no rabo }, em fracoes do comprimento
local FINS = {
	{ seat = V(0, 0.105, -0.01), turn = A(0, 0, 0), size = V(0.034, 0.2, 0.2), rear = false, flap = 0 },
	{ seat = V(0.085, -0.05, -0.12), turn = A(0, 0, math.rad(-114)), size = V(0.03, 0.27, 0.15), rear = false, flap = -0.9 },
	{ seat = V(-0.085, -0.05, -0.12), turn = A(0, 0, math.rad(114)), size = V(0.03, 0.27, 0.15), rear = false, flap = 0.9 },
	{ seat = V(0, 0.055, 0.27), turn = A(0, 0, 0), size = V(0.014, 0.055, 0.075), rear = true, flap = 0 },
	{ seat = V(0, 0.005, 0.44), turn = A(math.rad(30), 0, 0), size = V(0.022, 0.29, 0.13), rear = true, flap = 0 },
	{ seat = V(0, -0.005, 0.44), turn = A(math.rad(-34), 0, 0) * A(0, 0, PI), size = V(0.022, 0.19, 0.11), rear = true, flap = 0 },
}
-- devolve desenha(onde, comprimento, boca aberta, curva do rabo, quanto aparece); o focinho aponta para -Z
local function newShark(anchor: Instance): (CFrame, number, number, number, number) -> ()
	local body, tail, jaw = Energia.peca(anchor, "tubarao", "tubarao"), Energia.peca(anchor, "rabo", "tubarao"), Energia.peca(anchor, "mandibula", "tubarao")
	local upper, lower = Energia.peca(anchor, "dentes", "dentes"), Energia.peca(anchor, "dentes", "dentes")
	local fins = {}
	for i = 1, #FINS do
		fins[i] = Energia.peca(anchor, "barbatana", "nadadeira")
	end
	return function(at, long, open, sway, alpha)
		local cube = Vector3.one * long
		local behind = at * C(0, 0, 0.08 * long) * A(0, sway, 0) * C(0, 0, -0.08 * long)
		local mouth = at * C(0, -0.03 * long, -0.2 * long) * A(-open, 0, 0) * C(0, 0.03 * long, 0.2 * long)
		solid(body, at, cube, alpha)
		solid(tail, behind, cube, alpha)
		solid(jaw, mouth, cube, alpha)
		show(upper, at, cube, alpha)
		show(lower, mouth * C(0, -0.062 * long, 0) * A(0, 0, PI), V(0.95 * long, long, long), alpha)
		for i, fin in FINS do
			local size = fin.size * long
			show(fins[i], (if fin.rear then behind else at) * C(fin.seat * long) * fin.turn * A(0, 0, fin.flap * sway) * C(0, size.Y * 0.46, 0), size, alpha)
		end
	end
end

-- o primeiro alvo a frente, dentro da caixa do golpe
local function prey(root: BasePart, reach: number, wide: number): BasePart?
	local look = (root.CFrame.LookVector * FLAT).Unit
	local best: BasePart? = nil
	for _, model in CollectionService:GetTagged("Alvo") do
		local body = model:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and not model:GetAttribute("Derrotado") then
			local to = (body.Position - root.Position) * FLAT
			local ahead = to:Dot(look)
			if ahead > -1 and ahead < reach and (to - look * ahead).Magnitude < wide then
				best, reach = body, ahead
			end
		end
	end
	return best
end
Tubarao.util = { prey = prey } -- usada tambem por EfeitosAstral

-- segundos depois de soltar; iguais a Combate (rajada), Habilidades (marcas) e a animacao
local BEATS, BITE = { 0.14, 0.4, 0.66 }, 1.14
local PULL, SPEED, TURN = 105, 46, 0.13 -- queda e subida do salto; quanto cada barbatana leva para atravessar
local LANE = 8.5

function Tubarao.tubarao(root: BasePart)
	local look = (root.CFrame.LookVector * FLAT).Unit
	local side = look:Cross(UP)
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local target = prey(root, 23, 6.5)
	local k = if target and target.Parent then math.clamp((target.Parent :: Model):GetScale(), 1, 2) else 1
	local spot = floorAt(if target then target.Position else root.Position + look * 9) + UP * 0.1
	local anchor = newAnchor(C(spot))
	local pool, lace = Energia.peca(anchor, "plano", "redemoinho"), Energia.peca(anchor, "plano", "rastro_mare")
	local fins = {}
	for i, em in BEATS do
		local a = ({ 2.5, 0.35, 4.2 })[i] -- de onde cada uma vem, em volta do alvo
		local nose = newAnchor(C(spot))
		nose.Parent = anchor
		fins[i] = {
			em = em, a = a, out = look * math.sin(a) + side * math.cos(a), part = Energia.peca(anchor, "barbatana", "nadadeira"), cup = Energia.peca(anchor, "coroa", "coroa"), star = Energia.peca(anchor, "plano", "estrela_mare"),
			line = Energia.peca(anchor, "plano", "risco_mare"), crest = Energia.peca(anchor, "vaga", "vaga_espuma"), nose = nose, hit = false, spray = drops(nose, 0.3, 24, function(e)
				e.Rate = 150
			end),
		}
	end
	local draw = newShark(anchor)
	local cups = { Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "coroa", "coroa"), Energia.peca(anchor, "coroa", "coroa") }
	local columns = { Energia.peca(anchor, "tubo", "correnteza"), Energia.peca(anchor, "tubo", "tubo_mare") }
	local star, splat = Energia.peca(anchor, "plano", "estrela_mare"), Energia.peca(anchor, "plano", "estouro_mare")
	local wet = newAnchor(C(spot))
	wet.Size = V(3, 3, 3)
	wet.Parent = anchor
	local rain = drops(wet, 0.34, 9, function(e)
		e.Rate, e.SpreadAngle = 260, Vector2.new(180, 180)
	end)
	rain.Enabled = false
	local burst = drops(anchor, 0.38, 52, function(e)
		e.SpreadAngle = Vector2.new(38, 38)
	end)
	local cloud = mare.mist(anchor, 6)
	local light = util.newLight(anchor, WATER, 26)
	anchor.Parent = workspace

	local out: { any }?, back: { any }? = nil, nil
	local land, landed = spot, false
	local drift = side * 10 + look * 4
	local long = 15 * k
	local fall = 2 * SPEED / PULL + 0.03 -- quando o focinho volta ao chao
	animate(BITE + 2, function(t)
		if target and target.Parent and t < BITE - 0.25 then -- acompanha o alvo ate o bote
			local at = target.Position
			spot = V(at.X, spot.Y, at.Z)
			anchor.Position = spot
		end
		local since = t - BITE
		-- a agua no chao gira cada vez mais depressa, e se abre quando ele sai
		local near = smooth((t - 0.66) / 0.45)
		local calm = 1 - smooth((since - 0.5) / 0.9)
		flat(pool, spot, 4 * t + 9 * t * t, (12 * easeOut(t / 0.3) + 5 * near + 4 * easeOut(since / 0.3)) * k, 0.95 * smooth(t / 0.1) * calm)
		flat(lace, spot + UP * 0.06, t, 24 * k * (0.5 + 0.5 * easeOut(since / 0.5)), if since > 0 then 0.8 * smooth(since / 0.1) * calm else 0)
		for i, f in fins do
			local u = (t - f.em) / TURN -- de -1 a 1 ela cruza o alvo
			local seen = smooth((t - 0.02 * i) / 0.12) * (1 - smooth((u - 1.2) / 1.3))
			local place, way = -f.out * LANE * k * (if u < 1 then u else 1 + 0.55 * (1 - math.exp(-(u - 1) * 1.4))), -f.out
			if u < -1 then -- ronda antes de atacar
				local a = f.a + 3.4 * (t - f.em + TURN)
				place, way = (look * math.sin(a) + side * math.cos(a)) * LANE * k, look * math.cos(a) - side * math.sin(a)
			end
			local tall = 3.9 * k
			local rise = tall * (-0.5 + easeOut((t - 0.02 * i) / 0.16) * 0.94 - 0.9 * smooth((u - 1.1) / 1.2))
			local at = spot + place
			show(f.part, CFrame.lookAlong(at + UP * rise, way) * A(0, 0, 0.14 * math.sin(t * 16 + i)), V(0.62 * k, tall, 3.7 * k), 0.98 * smooth(seen / 0.4))
			show(f.crest, CFrame.lookAlong(at + UP * 0.6 * k - way * 0.5, way), V(3, 1.5, 3.4) * k, 0.85 * seen)
			f.nose.CFrame = C(at)
			f.spray.Enabled = seen > 0.3
			local s = t - f.em
			if s >= 0 and not f.hit then -- passou pelo alvo: a agua abre e corta
				f.hit = true
				burst:Emit(16)
				local plane = newAnchor(CFrame.lookAlong(spot + UP * 2.6 * k, way) * A(0, 0, math.rad(({ 62, -58, 74 })[i])) * C(0, 0, 1.6))
				plane.Parent = anchor
				Corte.rasgo(plane, { roll = 0, from = -50, to = 215, escala = 1.05 * k }, "mare")
			end
			crown(f.cup, C(spot) * A(0, i * 2, 0), 9 * k, 4 * k, s, 0.45, 0.9)
			face(f.star, nearer(spot + UP * 2.6 * k, 2), 7 * k * easeOut(s / 0.05), i + 0.4, if s > 0 then 1 - smooth(s / 0.18) else 0)
			Energia.esticar(f.line, spot + f.out * LANE * k + UP * 0.16, spot - f.out * LANE * k * math.clamp(u, -1, 1) + UP * 0.16, 2.4 * k, if u > -1 then 0.9 * (1 - smooth((u - 0.4) / 2)) else 0, UP)
		end

		-- o bote: sai debaixo do alvo, morde na subida, faz o arco de lado e volta para a agua
		crown(cups[1], C(spot), 12 * k, 2.4 * k, since + 0.34, 0.5, 0.9)
		if since > -0.24 and not out then
			out = jets(anchor, spot, 10, 3 * k, 9 * k, 6 * k)
			burst:Emit(110)
			cloud:Emit(9)
		end
		if out then
			mare.moveJets(out, since + 0.16, 0.95)
		end
		crown(cups[2], C(spot), 17 * k, 7.5 * k, since + 0.12, 0.8, 1)
		for i, part in columns do -- a coluna que sobe com ele e fica para tras
			local high = 13 * k * easeOut((since + 0.14) / 0.24)
			local foot = high * 0.8 * smooth((since - 0.12) / 0.4)
			show(part, CFrame.lookAt(spot + UP * (high + foot) * 0.5, spot + UP * (high + 1), side) * A(0, 0, t * (8 + 5 * i)), V((4.4 + i) * k, (4.4 + i) * k, math.max(0.1, high - foot)), if since > -0.14 then 0.8 * (1 - smooth((since - 0.05) / 0.35)) else 0)
		end
		local climb = SPEED - PULL * since -- ainda subindo, parado no alto, caindo
		local goal = spot + UP * 2.8 * k + drift * since + UP * (SPEED * since - PULL * since * since / 2) * k
		local way = (drift + UP * climb).Unit
		-- na subida o lombo fica do lado de fora da curva; no alto, para cima
		local spine = UP * 0.35 - side * math.clamp(climb / SPEED, -1, 1)
		local across = way:Cross(spine).Unit
		local pose = CFrame.fromMatrix(Vector3.zero, across, across:Cross(way), -way) * A(0, 0, 0.42 * math.cos(since * 2.4))
		local open = 0.95 * smooth((since + 0.3) / 0.12) * (1 - smooth((since + 0.01) / 0.05)) + 0.05 + 0.12 * math.exp(-5 * math.max(0, since)) * math.abs(math.sin(since * 30))
		draw(pose + (goal - pose:VectorToWorldSpace(V(0, -0.02, -0.33)) * long), long, open, 0.42 * math.sin(since * 11 + 0.6), if since > -0.3 and since < fall + 0.42 then 1 else 0)
		wet.CFrame = C(goal - way * long * 0.35)
		rain.Enabled = since > -0.1 and since < fall
		face(star, nearer(spot + UP * 3 * k, 4), 15 * k * easeOut(since / 0.05), 0.4, if since > 0 then 1 - smooth(since / 0.2) else 0)
		face(splat, nearer(spot + UP * 3 * k, 3), 12 * k * easeOut(since / 0.14), 1.3, if since > 0 then 0.75 * (1 - smooth(since / 0.3)) else 0)
		if since > fall and not landed then
			landed = true
			land = floorAt(V(goal.X, low, goal.Z)) + UP * 0.1
			back = jets(anchor, land, 8, 2.4 * k, 7 * k, 5 * k)
			anchor.Position = land
			burst:Emit(80)
			cloud:Emit(6)
			wave(land, 12 * k, 0.8, SPLASH, 0.8)
			Sons.tocar("tubaraoCai", land)
		end
		if back then
			mare.moveJets(back, since - fall, 0.9)
		end
		crown(cups[3], C(land), 14 * k, 6 * k, if landed then since - fall else -1, 0.75, 1)
		light.Brightness = if since < 0 then 0.35 + 0.3 * near else 1.1 * math.exp(-4 * since)
	end)
	task.delay(BITE + 0.01, wave, spot, 15 * k, 0.8, SPLASH, 0.9)
	task.delay(BITE + 3.2, anchor.Destroy, anchor)
end

return Tubarao
