--!strict
-- Fim do Ceu, a final do cajado: a noite cai, os planetas param em fila atras de quem usa e vao um a um ate o alvo. O ultimo, o
-- maior, encosta nele devagar e o leva ate o chao. Cena pergunta a Planetas.lugar onde esta cada um, para a camera ir junto.
-- Destino: ReplicatedStorage.VFX

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local ceu = (require(script.Parent:WaitForChild("EfeitosCeu") :: ModuleScript) :: any).util
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local Planetas = {}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local FLAT, UP, TAU = V(1, 0, 1), Vector3.yAxis, math.pi * 2
local GOLD, PALE, WHITE = Color3.fromRGB(255, 205, 110), Color3.fromRGB(255, 244, 220), Color3.new(1, 1, 1)
local random = Random.new()

-- segundos desde o acerto; iguais a Combate (cena e rota), Habilidades (marcas), Cena e a animacao
local FALL, ALIGN, SNAP = 0.9, 1.85, 8.2
local FAR, LAST = 15, 4
-- Do menor ao maior. casa = onde aparece no ceu; fila = atras da pessoa; curva = por onde passa; sai e chega = segundos.
-- O ultimo cresce no caminho, chega antes do golpe e empurra o alvo para baixo ate o SNAP.
local LIST = {
	{ kind = ceu.PLANETS[4], palette = "brasa", casa = V(-8, 23, -14), fila = V(-7.5, 8.5, 5), curva = V(-15, 10, -5), size = 3.8, sai = 2.95, chega = 4 },
	{ kind = ceu.PLANETS[2], palette = "selo", casa = V(14, 7, -19), fila = V(8, 10, 7), curva = V(17, 12, -9), size = 5.2, sai = 4, chega = 4.9 },
	{ kind = ceu.PLANETS[3], palette = "vortice", casa = V(18, 21, -30), fila = V(-5.5, 17, 11), curva = V(-4, 36, -13), size = 6.8, sai = 4.95, chega = 5.8 },
	{ kind = ceu.PLANETS[1], palette = "lamina", casa = V(-17, 13, -24), fila = V(5, 20, 20), curva = V(0, 38, 4), size = 9, sai = 5.95, chega = 7.5 },
}
local BIG = 20

-- Onde o planeta `i` esta no segundo `t`, e o tamanho. Tudo no espaco da cena: origem no chao, debaixo da pessoa; -Z para o alvo.
function Planetas.lugar(i: number, t: number, seen: Vector3): (Vector3, number)
	local p = LIST[i]
	local line = smooth((t - ALIGN - 0.07 * i) / 0.6)
	local rest = p.casa:Lerp(p.fila, line) + V(0, 0.4 * math.sin(t * 1.3 + i), 0)
	local u = math.clamp((t - p.sai) / (p.chega - p.sai), 0, 1)
	if i < LAST then
		local f = u ^ 2
		return rest:Lerp(p.curva, f):Lerp(p.curva:Lerp(seen, f), f), p.size
	end
	local size = p.size + (BIG - p.size) * smooth((t - p.sai) / 1.1)
	local push = V(0, 0.8, 0.6):Lerp(V(0, 1, 0.16), smooth((t - p.chega) / (SNAP - p.chega))).Unit
	local goal = seen + push * (size / 2 + 0.9)
	local f = smooth(u) ^ 1.25
	return rest:Lerp(p.curva, f):Lerp(p.curva:Lerp(goal, f), f), size
end

-- O planeta se parte no alvo: as duas metades se abrem, pedacos dele voam e um anel corre na direcao da pancada.
local function breakApart(at: Vector3, way: Vector3, size: number, p: any, big: boolean?)
	local anchor = newAnchor(C(at))
	local frame = CFrame.lookAt(at, at + way, if math.abs(way.Y) > 0.9 then Vector3.xAxis else UP)
	local halves = { Energia.peca(anchor, "meia1", p.kind.pele), Energia.peca(anchor, "meia2", p.kind.pele) }
	local dark, splash, star = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_" .. p.palette), Energia.peca(anchor, "plano", "estrela_" .. p.palette)
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local chunks = {}
	for i = 1, if big then 34 else 20 do
		local dir = random:NextUnitVector()
		local s = size * rnd(0.07, 0.19)
		chunks[i] = { part = Pedras.solta(anchor, V(s, s * 0.85, s * 0.9), nil, p.kind.ar:Lerp(Color3.fromRGB(70, 60, 74), rnd(0.15, 0.7)), i % 5 == 0), dir = dir, from = at + dir * size * 0.3, v = dir * size * rnd(0.9, 2.4) + way * size * rnd(0.4, 1.6), spin = random:NextUnitVector() * rnd(3, 9) }
	end
	local light = util.newLight(anchor, p.kind.ar, size * 4)
	anchor.Parent = workspace
	local life = if big then 1.9 else 1.25
	animate(life, function(t: number, x: number)
		local open, gone = easeOut(t / (0.5 * life)), smooth((x - 0.2) / 0.45)
		for i, part in halves do
			local s = i * 2 - 3
			show(part, frame * C(-s * size * (0.08 + 0.55 * open), -size * 0.1 * open, size * 0.12 * open) * A(0, 0, s * 0.7 * open) * A(0, s * 0.5 * open, 0), Vector3.one * size * (1 - 0.12 * x), 1 - gone)
		end
		face(dark, at, size * (1.2 + 1.5 * open), 0.5, 0.85 * (1 - smooth(t / 0.5)))
		face(splash, at, size * (0.9 + 1.6 * open), 1.4, 1 - smooth((t - 0.05) / 0.45))
		face(star, at, size * 4.5 * easeOut(t / 0.12), t, 1 - smooth((t - 0.05) / 0.3))
		for i, ring in rings do
			local u = math.clamp((t - 0.06 * (i - 1)) / (0.6 * life), 0, 1)
			local wide = size * (1 + (3.4 - 0.6 * i) * easeOut(u))
			show(ring, frame * C(0, 0, -size * 0.3 * i * u) * A(0, 0, i + t), V(wide, wide, 0.05), if u <= 0 then 0 else 0.95 * (1 - smooth(u)))
		end
		for _, c in chunks do -- la em cima quase nao ha peso: os pedacos flutuam
			local slow = (1 - math.exp(-2.2 * t)) / 2.2
			c.part.CFrame = C(c.from + c.v * slow * 1.6 - UP * (if big then 14 else 3.5) * t * t) * A(c.spin.X * slow, c.spin.Y * slow, c.spin.Z * slow)
			c.part.Transparency = smooth((x - 0.6) / 0.4)
		end
		light.Brightness = 4 * (1 - smooth(t / 0.5))
	end)
	task.delay(life + 0.1, anchor.Destroy, anchor)
end

Planetas.util = { breakApart = breakApart } -- usada tambem por EfeitosAstral

local active: { [Model]: () -> () } = {}

function Planetas.fim(character: Model, _duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local way = ((if victim then victim.Position else root.Position + root.CFrame.LookVector * FAR) - root.Position) * FLAT
	local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
	local ground = V(root.Position.X, util.groundY(root), root.Position.Z)
	local stage = CFrame.lookAt(ground, ground + look)
	local mine = Players:GetPlayerFromCharacter(character) == Players.LocalPlayer
	local tint = Ataques.tom(character, "lamina")

	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local anchor = newAnchor(stage)
	anchor.Parent = folder
	-- o chao vira ceu: um disco escuro com estrelas; a noite so cai para quem usa
	local disc = ceu.solid(folder, Enum.PartType.Cylinder, V(0.1, 1, 1), Color3.fromRGB(6, 8, 30), Enum.Material.SmoothPlastic)
	local stars = {}
	for i = 1, 110 do
		local a, r, size = rnd(0, TAU), 4 + 70 * math.sqrt(rnd(0, 1)), rnd(0.12, 0.4)
		stars[i] = { part = ceu.solid(folder, Enum.PartType.Ball, Vector3.one * size, if i % 4 == 0 then GOLD else PALE, Enum.Material.Neon), at = V(math.cos(a) * r, if i % 3 == 0 then 0.1 else rnd(1, 34), math.sin(a) * r), far = r, size = size }
	end
	local planets = {}
	for i, p in LIST do
		planets[i] = {
			move = ceu.newPlanet(folder, p.kind, if i == LAST then stage.Rotation * A(1.2, 0, 0) else nil), hit = false, -- o ultimo, com os polos fora da vista
			tail = { Energia.peca(anchor, "tubo", "tubo_" .. p.palette), Energia.peca(anchor, "tubo", "tubo_sombra"), Energia.peca(anchor, "tubo", "tubo_" .. p.palette) },
			bow = Energia.peca(anchor, "plano", "estouro_" .. p.palette),
		}
	end
	local sparks = {}
	for i = 1, 26 do -- poeira acesa que fica para tras do planeta em voo
		sparks[i] = { s = util.newStreak(anchor, if i % 3 == 0 then WHITE else GOLD, GOLD), a = rnd(0, TAU), r = rnd(0.3, 0.62), phase = rnd(0, 1), width = rnd(0.08, 0.24) }
	end
	local gusts = {}
	for i = 1, 5 do -- o ar espremido entre o ultimo planeta e o chao
		gusts[i] = Energia.peca(anchor, "plano", "anel_fumaca")
	end
	local halo = Energia.peca(anchor, "plano", "estrela_" .. tint)
	local shell = ceu.solid(folder, Enum.PartType.Ball, Vector3.one, WHITE, Enum.Material.Neon)
	local light = util.newLight(anchor, GOLD, 60)
	local tone = Instance.new("ColorCorrectionEffect")
	local clock = Lighting.ClockTime
	if mine then
		tone.Parent = Lighting
	end
	folder.Parent = workspace

	local finished, night = false, false
	local snapped: number? = nil
	local now = 0
	local function day()
		if night then
			night = false
			Lighting.ClockTime = clock
		end
	end
	local function finish()
		if not finished then
			finished = true
			day()
			tone:Destroy()
			folder:Destroy()
			active[character] = nil
		end
	end
	animate(SNAP + 4, function(t: number)
		if finished then
			return
		end
		now = t
		local since = if snapped then t - snapped else 0
		if since > 1.4 or (not snapped and t > SNAP + 2) then
			finish()
			return
		end
		if t > FALL and mine and not night and not snapped then
			night = true
			Lighting.ClockTime = 0
		end
		local seen = if victim and victim.Parent and not snapped then stage:PointToObjectSpace(victim.Position) else V(0, if snapped then 3 else 10, -FAR)
		local open = easeOut((t - FALL) / 0.5)
		local sky = if snapped then 1 - smooth(since / 0.35) else 1
		local wide = math.max(0.1, 160 * open)
		disc.Size, disc.CFrame = V(0.1, wide, wide), C(ground + UP * 0.06) * A(0, 0, math.pi / 2)
		disc.Transparency = if t < FALL then 1 else 1 - sky
		for i, s in stars do
			s.part.Position = stage * s.at
			s.part.Transparency = if t > FALL and s.far < wide / 2 then 1 - sky * (0.6 + 0.4 * math.sin(t * 3 + i)) else 1
		end
		local flying = 0
		for i, item in planets do
			local p = LIST[i]
			local at, size = Planetas.lugar(i, t, seen)
			local spot = stage * at
			if i < LAST and t >= p.chega and not item.hit then
				item.hit = true
				local before = Planetas.lugar(i, p.chega - 0.06, seen)
				breakApart(stage * seen, stage:VectorToWorldSpace((seen - before).Unit), size, p)
			end
			local alive = if item.hit or snapped then 0 else 1
			local born = easeOut((t - FALL - 0.1 * i) / 0.6)
			item.move(spot, size * born, t * 0.8 + i, if t > FALL + 0.1 * i then alive else 0)
			-- cauda e a frente que queima, so em voo
			local gone = if i == LAST then smooth((t - p.chega + 0.25) / 0.4) else 0
			local fly = smooth((t - p.sai - 0.1) / 0.25) * alive * (1 - gone)
			local back = Planetas.lugar(i, t - 0.05, seen)
			local step = spot - stage * back
			local dir = if step.Magnitude > 0.01 then step.Unit else look
			local length = math.clamp(step.Magnitude * 9, size * 1.2, size * 4.5)
			for k, part in item.tail do
				local thick = size * (0.95 + 0.17 * k)
				show(part, CFrame.lookAt(spot - dir * (length / 2 - size * 0.34), spot + dir * 0.1) * A(0, 0, t * 7 * (2 - k) + k), V(thick, thick, length), 0.8 * fly)
			end
			face(item.bow, spot + dir * size * 0.3, size * 1.75, t * 5, 0.5 * fly)
			if fly > 0.02 then
				flying = i
				for _, s in sparks do
					local u = (t * 2.6 + s.phase) % 1
					local side = CFrame.lookAt(spot, spot + dir) * A(0, 0, s.a) * V(s.r * size, 0, 0)
					s.s.a.WorldPosition, s.s.b.WorldPosition = side - dir * length * u, side - dir * (length * u + size * 0.5)
					s.s.beam.Width0, s.s.beam.Width1 = s.width, 0
					util.fadeTo(s.s.beam, fly * (1 - u), 0)
				end
			end
			if i == LAST then
				-- encostou: brilha por dentro ate estourar
				local press = smooth((t - p.chega - 0.15) / (SNAP - p.chega - 0.15))
				shell.Position, shell.Size = spot, Vector3.one * size * (1.015 + 0.03 * press)
				shell.Color = p.kind.ar:Lerp(WHITE, 0.5 + 0.5 * press)
				shell.Transparency = if snapped then 1 else 1 - 0.75 * press ^ 3
				face(halo, stage * seen + UP, size * 1.5 * press, t * 2, if snapped then 0 else 0.9 * press)
			end
		end
		if flying == 0 then
			for _, s in sparks do
				util.fadeTo(s.s.beam, 0, 0)
			end
		end
		for i, part in gusts do
			local u = (t - 6.9 - 0.26 * i) / 0.75
			local r = 10 + 34 * easeOut(u)
			show(part, stage * C(0, 0.2 + 0.1 * i, -FAR) * A(math.pi / 2, 0, i), V(r, r, 0.05), if u <= 0 or u >= 1 then 0 else 0.8 * (1 - smooth(u)))
		end
		local boom = if snapped then 1 - smooth(since / 0.7) else 0
		anchor.Position = if flying > 0 then stage * Planetas.lugar(flying, t, seen) else stage * seen
		local pressing = t > LIST[LAST].chega - 0.4
		light.Color = if flying > 0 or pressing then LIST[if flying > 0 then flying else LAST].kind.ar:Lerp(WHITE, 0.4) else GOLD
		light.Brightness = if snapped then 6 * boom elseif flying == LAST or pressing then 1.2 else 2.2 * open
		if t < FALL then
			tone.Brightness, tone.Saturation = -0.3 * smooth(t / 0.3), -0.7 * smooth(t / 0.3)
		else
			tone.Brightness, tone.Saturation = 0.25 * boom, 0.12 * sky
		end
	end)
	active[character] = function()
		if not snapped then
			snapped = now
			day()
			local spot = stage * V(0, 0.1, -FAR)
			breakApart(spot + UP * BIG * 0.5, -UP, BIG, LIST[LAST], true)
			Pedras.cratera(spot, 12, 0.5)
			Ataques.pancada(spot, 15, tint)
		end
	end
	return finish
end
function Planetas.estalo(root: BasePart)
	local snap = active[root.Parent :: Model]
	if snap then
		snap()
	end
end

return Planetas
