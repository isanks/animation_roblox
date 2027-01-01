--!strict
-- VFX da skill Ruina. raio(): a abertura, que corre pelo chao ate pegar alguem. carga(): a descarga segue o mesmo
-- caminho, explode embaixo do alvo e o joga para cima; a lamina acende, a energia vira uma lamina gigante.
-- golpe(): ela desce abrindo o chao. Os tempos sao os mesmos de Cena. Detalhe em Energia, brilho em Beams.
-- Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo

local Ruina = {}

local FULL = math.pi * 2
local SURGE, LAUNCH, IGNITE, BURST, GROW = 0.08, 0.6, 1.4, 2.2, 3.6
local RAY_REACH, RAY_SPEED, RAY_WIDTH = 38, 70, 6 -- iguais aos de Combate
local RAY_START = 2.6 -- onde a ponta da espada toca o chao, a frente do corpo
local STEP = 3.6 -- comprimento de cada pedaco do raio
local BLADE, GIANT = 5, 19 -- comprimento da energia na espada, antes e depois de crescer
local REACH = 36 -- ate onde o golpe abre o chao
local WHITE = Color3.new(1, 1, 1)
local ROSE, RED, WINE = Color3.fromRGB(255, 170, 170), Color3.fromRGB(255, 45, 60), Color3.fromRGB(150, 10, 60)

local random = Random.new()

-- Alvos que o servidor ergueu para o dono deste personagem.
local function heldBy(character: Model): { Model }
	local owner = Players:GetPlayerFromCharacter(character)
	local list = {}
	for _, model in CollectionService:GetTagged("Alvo") do
		if owner and model:IsA("Model") and model:GetAttribute("Preso") == owner.UserId then
			table.insert(list, model)
		end
	end
	return list
end

-- poe uma peca atras de outra no mesmo lugar: o miolo do estouro escuro nao pode cobrir o claro
local function behind(position: Vector3, distance: number): Vector3
	local camera = workspace.CurrentCamera
	return if camera then position + camera.CFrame.LookVector * distance else position
end

-- Raio correndo rente ao chao, de `from` na direcao `look`. find(distancia) diz se ha um corpo ali: nele o raio
-- para, salta do chao e fica preso. Devolve a funcao que encerra o efeito.
local function runBolt(from: Vector3, look: Vector3, reach: number, speed: number, power: number, find: ((number) -> BasePart?)?): () -> ()
	local anchor = newAnchor(CFrame.new(from))
	local front = newAnchor(CFrame.new(from))
	local light = util.newLight(front, RED, 16 * power)
	local side = look:Cross(Vector3.yAxis)
	local count = math.ceil(reach / STEP)
	local points, segments = { [0] = from }, {}
	for i = 1, count do
		points[i] = from + look * math.min(i * STEP, reach) + side * rnd(-0.9, 0.9) * power
		segments[i] = { flat = Energia.raio(anchor, if i % 3 == 0 then "sombra" else "ruina"), tall = Energia.raio(anchor, "ruina"), lift = 0 }
	end
	-- faiscas que saltam do chao em volta da cabeca do raio
	local arcs, arcAt = {}, {}
	for i = 1, 5 do
		arcs[i], arcAt[i] = Energia.raio(anchor, if i == 3 then "sombra" else "ruina"), { Vector3.zero, Vector3.zero }
	end
	local leaps = {}
	for i = 1, 3 do
		leaps[i] = Energia.raio(anchor, if i == 2 then "sombra" else "ruina")
	end
	local dark, splash, flare = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_ruina"), Energia.peca(anchor, "plano", "estrela_ruina")
	local sparks = {}
	for i = 1, 24 do
		local at = reach * (i - rnd(0, 1)) / 24
		local color = ({ WHITE, RED, ROSE })[i % 3 + 1]
		sparks[i] = { s = util.newStreak(anchor, color, RED), from = look * at + side * rnd(-0.6, 0.6), dir = (look * rnd(-0.3, 0.7) + side * rnd(-0.9, 0.9) + Vector3.yAxis * rnd(0.5, 1.3)).Unit, reach = rnd(2, 5.5) * power, width = rnd(0.07, 0.2) * power, at = at, life = rnd(0.3, 0.6) }
	end
	local rocks = {}
	for i = 1, 9 do
		local at = reach * (i - 0.4) / 9
		rocks[i] = { part = util.rock(anchor), from = look * at + side * rnd(-1, 1), speed = side * rnd(-5, 5) + look * rnd(0, 6) + Vector3.yAxis * rnd(8, 15) * power, at = at, spin = random:NextUnitVector() * 9 }
	end
	anchor.Parent, front.Parent = workspace, workspace

	local body: BasePart? = nil
	local stopAt, caughtAt = reach, math.huge
	local endedAt = math.huge
	local nextJitter = 0
	local length = reach / speed + 1.3
	animate(length, function(t)
		local now = math.min(speed * t, stopAt)
		if not body and find and now < reach then
			body = find(now)
			if body then
				stopAt, caughtAt = now, t
			end
		end
		local head = from + look * now
		front.Position = head + Vector3.yAxis
		local arrived = stopAt / speed
		-- a cabeca do raio some quando chega ao fim; presa num corpo, espera a cena
		local live = if body then 1 - smooth((t - math.min(endedAt, caughtAt + 0.9)) / 0.15) else 1 - smooth((t - arrived) / 0.18)
		if t >= nextJitter then
			nextJitter = t + util.FLICKER
			for _, s in segments do
				s.lift = rnd(0.2, 1.1) * power
			end
			for i in arcAt do
				local start = head - look * rnd(0, 4)
				arcAt[i] = { start, start + side * rnd(-3, 3) * power + look * rnd(-1.5, 2.5) + Vector3.yAxis * rnd(0, 2.6) * power }
			end
		end
		for i, s in segments do
			local near = (i - 1) * STEP
			local shown = if now > near then 1 - smooth((t - near / speed - 0.25) / 0.45) else 0
			local a = points[i - 1]
			local b = a:Lerp(points[i], math.clamp((now - near) / STEP, 0, 1))
			Energia.esticar(s.flat, a, b, 3.6 * power, shown, Vector3.yAxis)
			Energia.esticar(s.tall, a + Vector3.yAxis * s.lift * 0.5, b + Vector3.yAxis * s.lift, 2.2 * power, shown)
		end
		for i, arc in arcs do
			Energia.esticar(arc, arcAt[i][1], arcAt[i][2], 1.7 * power, live)
		end
		local pulse = 1 + 0.18 * math.sin(t * 70)
		face(dark, behind(head + Vector3.yAxis * 1.1, 1), 6.5 * power * pulse, t * 9, 0.8 * live)
		face(splash, head + Vector3.yAxis * 1.1, 5 * power * pulse, -t * 12, live)
		face(flare, head + Vector3.yAxis * 1.1, 4.2 * power * pulse, t * 5, live)
		for i, leap in leaps do
			if body then
				Energia.esticar(leap, head + side * (i - 2) * 1.2, body.Position + Vector3.yAxis * rnd(-0.8, 0.8), 2.8, live)
			end
		end
		for _, s in sparks do
			local u = math.clamp((t - s.at / speed) / s.life, 0, 1)
			local shown = if now < s.at then 0 else 1 - smooth((u - 0.3) / 0.7)
			local out = easeOut(u)
			s.s.a.Position, s.s.b.Position = s.from + s.dir * s.reach * out * smooth(u) * 0.9, s.from + s.dir * s.reach * out
			s.s.beam.Width0, s.s.beam.Width1 = s.width * (1 - u), 0
			fadeTo(s.s.beam, 0.95 * shown, 0.3 * shown)
		end
		for _, r in rocks do
			local u = math.max(0, t - r.at / speed)
			local at = r.from + r.speed * u - Vector3.yAxis * 24 * u * u
			r.part.CFrame = CFrame.new(from + Vector3.new(at.X, math.max(at.Y, 0), at.Z)) * CFrame.Angles(r.spin.X * u, r.spin.Y * u, r.spin.Z * u)
			r.part.Transparency = if now < r.at then 1 else smooth((u - 0.5) / 0.4)
		end
		light.Brightness = 2 * power * live
	end)
	Debris:AddItem(anchor, length + 0.1)
	Debris:AddItem(front, length + 0.1)
	local start = os.clock()
	return function()
		endedAt = math.min(endedAt, os.clock() - start)
	end
end

-- Abertura: corre para onde o personagem olha. onCatch roda quando o raio encosta em alguem (so visual: quem
-- decide se pegou e o servidor).
function Ruina.raio(root: BasePart, onCatch: (Vector3) -> ()): () -> ()
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local frame = CFrame.lookAt(root.Position, root.Position + look)
	local from = Vector3.new(root.Position.X, util.groundY(root) + 0.15, root.Position.Z) + look * RAY_START
	local params = RaycastParams.new()
	local ignore: { Instance } = { root.Parent :: Instance }
	for _, model in CollectionService:GetTagged("Alvo") do
		table.insert(ignore, model)
	end
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, ignore
	local wall = workspace:Raycast(root.Position - Vector3.new(0, 1.5, 0), look * RAY_REACH, params)
	local reach = (if wall then wall.Distance else RAY_REACH) - RAY_START
	return runBolt(from, look, math.max(1, reach), RAY_SPEED, 1.25, function(distance)
		for _, model in CollectionService:GetTagged("Alvo") do
			local body = model:FindFirstChild("HumanoidRootPart")
			if body and body:IsA("BasePart") and not model:GetAttribute("Derrotado") then
				local v = frame:PointToObjectSpace(body.Position)
				if math.abs(v.X) < RAY_WIDTH / 2 + 1 and v.Y > -4 and v.Y < 17 and v.Z < 0 and -v.Z < distance + RAY_START + 1 then
					onCatch(body.Position)
					return body
				end
			end
		end
		return nil
	end)
end

-- O chao explode embaixo do alvo e o joga para cima.
local function erupt(at: Vector3, height: number, body: BasePart)
	local anchor = newAnchor(CFrame.new(at))
	local tubes = {}
	for i, c in { { "tubo_sombra", 6.5, 0.8 }, { "tubo_ruina", 5.2, 0.95 }, { "tubo_ruina", 3, 1 } } do
		tubes[i] = { part = Energia.peca(anchor, "tubo", c[1]), wide = c[2] :: number, tall = height * (c[3] :: number) }
	end
	local dark, splash = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_ruina")
	local ring = Energia.peca(anchor, "plano", "anel_fumaca")
	local crown = { Energia.peca(anchor, "arco", "fita_ruina"), Energia.peca(anchor, "arco", "fita_sombra") }
	local cracks = {}
	for i = 1, 7 do
		local angle = (i + rnd(-0.3, 0.3)) / 7 * FULL
		cracks[i] = { part = Energia.raio(anchor, if i % 3 == 0 then "sombra" else "ruina"), goal = at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rnd(4.5, 8) }
	end
	local sparks = {}
	for i = 1, 30 do
		local angle = rnd(0, FULL)
		sparks[i] = { s = util.newStreak(anchor, ({ WHITE, RED, ROSE })[i % 3 + 1], RED), dir = Vector3.new(math.cos(angle) * 0.45, rnd(0.7, 1.5), math.sin(angle) * 0.45).Unit, reach = rnd(6, height), width = rnd(0.1, 0.32), life = rnd(0.4, 0.85) }
	end
	local rocks = {}
	for i = 1, 16 do
		local angle = rnd(0, FULL)
		rocks[i] = { part = util.rock(anchor), speed = Vector3.new(math.cos(angle) * rnd(3, 10), rnd(18, 32), math.sin(angle) * rnd(3, 10)), spin = random:NextUnitVector() * 8 }
	end
	local light = util.newLight(anchor, RED, 34)
	anchor.Parent = workspace
	animate(1.7, function(t)
		for i, tube in tubes do
			-- a coluna empurra o corpo por baixo, sem cobri-lo
			local tall = math.min(tube.tall * easeOut(t / 0.16), math.max(1, body.Position.Y - at.Y - 1.5)) + 0.1
			local wide = tube.wide * (0.45 + 0.55 * easeOut(t / 0.2)) * (1 - 0.5 * smooth((t - 0.3) / 0.6))
			show(tube.part, CFrame.new(at + Vector3.yAxis * (tall / 2 - 0.4)) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, 0, t * 6 + i), Vector3.new(wide, wide, tall), 0.95 * (1 - smooth((t - 0.2 - 0.08 * i) / 0.5)))
		end
		local u = math.clamp(t / 0.55, 0, 1)
		face(dark, behind(at + Vector3.yAxis * 2, 2), 17 * (0.3 + 0.7 * easeOut(u * 1.4)), 1 + 0.3 * u, 1 - smooth((u - 0.2) / 0.8))
		face(splash, at + Vector3.yAxis * 2, 14 * (0.3 + 0.7 * easeOut(u * 1.4)), 2 - 0.3 * u, 1 - smooth((u - 0.2) / 0.8))
		for i, part in crown do
			local wide = (6 + 8 * easeOut(t / 0.35)) * (if i == 1 then 1 else 1.15)
			show(part, CFrame.new(at + Vector3.yAxis * wide * 0.13) * CFrame.Angles(0, t * (if i == 1 then 8 else 6) + i * 2, 0), Vector3.new(wide, wide * 0.5, wide), 0.95 * (1 - smooth((t - 0.2) / 0.45)))
		end
		local spread = math.clamp(t / 1.3, 0, 1)
		local wide = 5 + 18 * easeOut(spread)
		show(ring, CFrame.new(at + Vector3.yAxis * 0.15) * CFrame.Angles(0, spread, 0) * CFrame.Angles(-math.pi / 2, 0, 0), Vector3.new(wide, wide, 0.05), 0.9 * (1 - smooth((spread - 0.3) / 0.7)))
		for _, c in cracks do
			Energia.esticar(c.part, at, at:Lerp(c.goal, easeOut(t / 0.15)), 3, 1 - smooth((t - 0.7) / 0.9), Vector3.yAxis)
		end
		for _, s in sparks do
			local x = math.clamp(t / s.life, 0, 1)
			local out = easeOut(x)
			local shown = 1 - smooth((x - 0.35) / 0.65)
			s.s.a.Position, s.s.b.Position = s.dir * s.reach * out * smooth(x) * 0.9, s.dir * s.reach * out
			s.s.beam.Width0, s.s.beam.Width1 = s.width * (1 - x), 0
			fadeTo(s.s.beam, 0.95 * shown, 0.35 * shown)
		end
		for _, r in rocks do
			local go = r.speed * t - Vector3.yAxis * 26 * t * t
			r.part.CFrame = CFrame.new(at + Vector3.new(go.X, math.max(go.Y, 0), go.Z)) * CFrame.Angles(r.spin.X * t, r.spin.Y * t, r.spin.Z * t)
			r.part.Transparency = smooth((t - 1.1) / 0.55)
		end
		light.Brightness = 2.4 * (1 - smooth(t / 0.9))
	end)
	Debris:AddItem(anchor, 1.8)
end

-- pinceladas em volta do personagem: textura, raio, voltas por segundo, brilho, altura
local STROKES = {
	{ "fita_sombra", 7.4, 0.7, 0.9, 0 },
	{ "fita_ruina", 6.6, 0.95, 1, 0 },
	{ "fita_ruina", 4.8, 1.3, 0.95, 0.1 },
	{ "fita_sombra", 4, 1.5, 0.8, 1.8 },
	{ "fita_ruina", 3.6, -1.2, 0.9, 3.4 },
}
-- coluna: malha, textura, diametro, altura, brilho, giro
local COLUMN = {
	{ "funil", "tubo_sombra", 9, 17, 0.6, 3 },
	{ "funil", "tubo_ruina", 7.5, 20, 0.85, 4.5 },
	{ "funil", "tubo_ruina", 4.6, 23, 0.9, 7 },
}

-- victim = quem o raio pegou. Devolve uma funcao que interrompe a carga (apaga em 0.15 s).
function Ruina.carga(character: Model, duration: number, victim: BasePart?): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local sword = character:FindFirstChild("Espada") :: BasePart
	local floorY = util.groundY(root) + 0.1
	local origin = root.Position
	local air = newAnchor(CFrame.new(origin)) -- sem rotacao: posicoes locais = mundo menos a origem

	local wrap = {}
	for i, w in { { "tubo_sombra", 1.5 }, { "tubo_ruina", 1.15 }, { "tubo_ruina", 0.65 } } do
		wrap[i] = { part = Energia.peca(air, "tubo", w[1]), wide = w[2] :: number }
	end
	local flare = Energia.peca(air, "plano", "estrela_ruina")
	local crawl, crawlAt = {}, {}
	for i = 1, 4 do
		crawl[i] = Energia.raio(air, if i == 2 then "sombra" else "ruina")
		crawlAt[i] = { 0, 0.5 }
	end
	local strokes, column = {}, {}
	for i, s in STROKES do
		strokes[i] = { part = Energia.peca(air, "arco", s[1]), turn = rnd(0, FULL), tilt = CFrame.Angles(rnd(-0.08, 0.08), 0, rnd(-0.08, 0.08)) }
	end
	for i, c in COLUMN do
		column[i] = Energia.peca(air, c[1], c[2])
	end
	local burst = { Energia.peca(air, "plano", "estouro_sombra"), Energia.peca(air, "plano", "estouro_ruina") }
	local ring = Energia.peca(air, "plano", "anel_fumaca")
	local bolts, goals = {}, {}
	for i = 1, 6 do
		bolts[i] = Energia.raio(air, if i % 3 == 0 then "sombra" else "ruina")
		goals[i] = Vector3.zero
	end
	-- fios que sobem do chao; antes da explosao sao poucos e fracos
	local risers = {}
	for i = 1, 30 do
		local color = ({ WHITE, RED, WINE })[(i - 1) % 3 + 1]
		risers[i] = { s = util.newStreak(air, color, if color == WHITE then RED else color), angle = rnd(0, FULL), radius = rnd(1.4, 7), phase = rnd(0, 1), height = rnd(4, 13), width = rnd(0.05, 0.2), early = i <= 8 }
	end
	local rocks = {}
	for i = 1, 14 do
		rocks[i] = { part = util.rock(air), angle = rnd(0, FULL), radius = rnd(3, 8.5), rise = rnd(1.5, 7), delay = rnd(0, 0.4), spin = random:NextUnitVector() * 3 }
	end
	-- o que prende o alvo: dois aneis girando e raios que o ligam ao chao
	local grips: { [Model]: any } = {}
	local function grip(model: Model): any
		if not grips[model] then
			local g = { rings = {}, bolts = {}, feet = {} }
			for i = 1, 3 do
				g.rings[i] = Energia.peca(air, "arco", if i == 2 then "fita_sombra" else "fita_ruina")
				g.bolts[i] = Energia.raio(air, if i == 2 then "sombra" else "ruina")
				g.feet[i] = Vector3.zero
			end
			grips[model] = g
		end
		return grips[model]
	end
	local light = util.newLight(air, RED, 26)
	air.Parent = workspace

	local stoppedAt: number? = nil
	local nextJitter = 0
	-- a descarga chega embaixo do alvo na hora de LAUNCH
	local under = Vector3.zero
	local surged, launched = false, false
	animate(duration + 0.2, function(t)
		local level = 1 - smooth((t - duration) / 0.18)
		if stoppedAt then
			level *= 1 - smooth((t - stoppedAt) / 0.15)
		elseif not root.Parent or not sword.Parent then
			stoppedAt = t
		end
		if victim and not stoppedAt then
			if not surged and t >= SURGE then
				surged = true
				under = Vector3.new(victim.Position.X, floorY, victim.Position.Z)
				local foot = Vector3.new(root.Position.X, floorY, root.Position.Z)
				local way = under - foot
				local look = if way.Magnitude > 0.5 then way.Unit else root.CFrame.LookVector
				local length = math.max(1, way.Magnitude - RAY_START)
				runBolt(foot + look * RAY_START, look, length, length / (LAUNCH - SURGE), 1.7)
			elseif not launched and t >= LAUNCH then
				launched = true
				erupt(under, math.max(19, victim.Position.Y - floorY + 9), victim)
			end
		end
		local since = t - BURST -- segundos desde a explosao
		local power = smooth(since / 0.12) * level
		local gather = smooth((t - GROW) / 0.65) -- a energia sobe para a lamina
		local center = Vector3.new(root.Position.X, floorY, root.Position.Z)
		local ground = CFrame.new(center)

		-- a energia corre do punho ate a ponta, com um brilho na frente
		local hilt = sword.CFrame * CFrame.new(0, 0, -0.7)
		local lit = smooth((t - IGNITE) / 0.55)
		local blade = BLADE * lit + (GIANT - BLADE) * gather
		for i, w in wrap do
			local wide = w.wide * (0.72 + 0.6 * power + 2.1 * gather) * (1 + 0.06 * math.sin(t * 50 + i))
			show(w.part, hilt * CFrame.new(0, 0, -blade / 2 + 0.3) * CFrame.Angles(0, 0, t * 9 + i * 2), Vector3.new(wide, wide, math.max(0.1, blade)), (if i == 1 then 0.75 else 0.95) * lit * level)
		end
		local tip = hilt * Vector3.new(0, 0, -blade * (if gather > 0 then 0.9 else 1))
		local glint = smooth((t - IGNITE) / 0.15) * (1 - 0.75 * smooth((t - 1.95) / 0.2)) + 0.6 * smooth(since / 0.1)
		face(flare, tip, 1.6 + 1.6 * smooth((t - 1.7) / 0.3) + 6 * gather, t * 1.4, math.min(1, glint) * level)

		if t >= nextJitter then
			nextJitter = t + util.FLICKER
			for i in goals do
				local angle, radius = rnd(0, FULL), rnd(3, 8)
				goals[i] = Vector3.new(math.cos(angle) * radius, 0.05, math.sin(angle) * radius)
			end
			for i in crawlAt do
				local from = rnd(0, 0.7)
				crawlAt[i] = { from, from + rnd(0.25, 0.4) }
			end
			for _, g in grips do
				for i in g.feet do
					g.feet[i] = Vector3.new(rnd(-3, 3), 0, rnd(-3, 3))
				end
			end
		end
		for i, bolt in crawl do
			Energia.esticar(bolt, hilt * Vector3.new(0, 0, -blade * crawlAt[i][1]), hilt * Vector3.new(0, 0, -blade * crawlAt[i][2]), 1.8 + 3.5 * gather, lit * level)
		end

		-- explosao: as pinceladas abrem de uma vez e a coluna sobe
		local size = (0.5 + 0.6 * easeOut(since / 0.3)) * (1 - 0.35 * gather)
		for i, s in STROKES do
			local wide = (s[2] :: number) * 2 * size
			show(strokes[i].part, ground * strokes[i].tilt * CFrame.new(0, wide * 0.12 + (s[5] :: number), 0) * CFrame.Angles(0, strokes[i].turn - FULL * (s[3] :: number) * t, 0), Vector3.new(wide, wide * 0.5, wide), (s[4] :: number) * power * (1 - 0.8 * smooth((t - GROW + 0.15) / 0.25)))
		end
		for i, c in COLUMN do
			local tall = (c[4] :: number) * easeOut((since - 0.03 * i) / 0.4) + 0.1
			local wide = (c[3] :: number) * (0.6 + 0.4 * easeOut(since / 0.3)) * (1 - 0.6 * gather) * (1 + 0.05 * math.sin(t * 31 + i * 2))
			show(column[i], ground * CFrame.new(0, tall / 2, 0) * CFrame.Angles(0, -t * (c[6] :: number) + i, 0), Vector3.new(wide, tall, wide), (c[5] :: number) * power * (1 - 0.35 * smooth((since - 0.3) / 0.5)) * (1 - gather))
		end
		for i, part in burst do
			local u = math.clamp(since / 0.5, 0, 1)
			face(part, behind(center + Vector3.new(0, 2.5, 0), if i == 1 then 2 else 0), (if i == 1 then 24 else 20) * (0.3 + 0.7 * easeOut(u * 1.4)), i + 0.3 * u, if since < 0 then 0 else (1 - smooth((u - 0.15) / 0.85)) * level)
		end
		local spread = math.clamp(since / 1.1, 0, 1)
		local wide = 8 + 30 * easeOut(spread)
		show(ring, ground * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, -spread, 0) * CFrame.Angles(-math.pi / 2, 0, 0), Vector3.new(wide, wide, 0.05), if since < 0 then 0 else (1 - smooth((spread - 0.3) / 0.7)) * level)

		local from = hilt * Vector3.new(0, 0, -math.min(blade, 4))
		for i, bolt in bolts do
			Energia.esticar(bolt, from, center + goals[i], 3.2, power * (1 - 0.4 * gather))
		end
		for _, r in risers do
			local u = (t * (if since > 0 then 2 else 1.1) + r.phase) % 1
			local strength = if r.early then math.max(0.55 * smooth((t - 0.8) / 0.5), smooth(since / 0.1)) else smooth(since / 0.1)
			local foot = center - origin + Vector3.new(math.cos(r.angle), 0, math.sin(r.angle)) * r.radius
			local height = r.height * (if since > 0 then 1 else 0.45)
			r.s.a.Position, r.s.b.Position = foot + Vector3.new(0, height * smooth(u) * 0.8, 0), foot + Vector3.new(0, height * easeOut(u), 0)
			r.s.beam.Width0, r.s.beam.Width1 = r.width * (1 - u), 0
			fadeTo(r.s.beam, 0.9 * strength * level * (1 - smooth(u)), 0.2 * strength * level * (1 - u))
		end
		for _, r in rocks do
			local u = math.max(0, since - r.delay)
			r.part.CFrame = CFrame.new(center + Vector3.new(math.cos(r.angle + 0.25 * u) * r.radius, -0.4 + r.rise * easeOut(u / 1.4), math.sin(r.angle + 0.25 * u) * r.radius)) * CFrame.Angles(r.spin.X * u, r.spin.Y * u, r.spin.Z * u)
			r.part.Transparency = 1 - smooth(u / 0.1) * level
		end

		for _, model in heldBy(character) do
			local g = grip(model)
			g.seenAt = t
			if model:GetAttribute("Erguido") then
				g.upAt = g.upAt or t -- os aneis so fecham em volta de quem ja saiu do chao
			end
		end
		for model, g in grips do
			local body = model:FindFirstChild("Torso") :: BasePart?
			local held = if body then smooth(t / 0.1) * (1 - smooth((t - g.seenAt) / 0.15)) * level else 0
			local wrapped = if g.upAt then held * smooth((t - g.upAt - 0.15) / 0.3) else 0
			local at = if body then body.Position else center
			for i = 1, 3 do
				local across = 5.4 - i * 0.7 + 0.3 * math.sin(t * 9 + i)
				show(g.rings[i], CFrame.new(at + Vector3.new(0, 1.9 - i, 0)) * CFrame.Angles(0.35 * math.sin(t * 2 + i * 2), t * (if i == 2 then -6 else 7) + i * 2, 0.3 * math.cos(t * 2.3 + i)), Vector3.new(across, across * 0.45, across), 0.95 * wrapped)
				Energia.esticar(g.bolts[i], Vector3.new(at.X, floorY, at.Z) + g.feet[i], at + Vector3.new(0, rnd(-0.6, 0.6), 0), 2.4, held)
			end
		end
		light.Brightness = (0.5 * lit + 1.6 * power) * level
	end)
	Debris:AddItem(air, duration + 0.4)
	local start = os.clock()
	return function()
		stoppedAt = stoppedAt or os.clock() - start
	end
end

function Ruina.golpe(root: BasePart)
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local floorY = util.groundY(root) + 0.1
	local origin = Vector3.new(root.Position.X, floorY, root.Position.Z)
	local frame = CFrame.lookAt(origin, origin + look) -- -Z segue o golpe, Y = 0 no chao
	local anchor = newAnchor(frame)

	-- crescentes em pe que correm para a frente: textura, tamanho, atraso
	local crescents = {}
	for i, c in { { "fita_sombra", 19, 0 }, { "fita_ruina", 17.5, 0 }, { "fita_ruina", 14, 0.03 }, { "fita_ruina", 20, 0.06 } } do
		crescents[i] = { part = Energia.peca(anchor, "arco", c[1]), size = c[2] :: number, delay = c[3] :: number, lean = rnd(-0.16, 0.16), turn = rnd(-0.25, 0.25) }
	end
	-- o rastro da lamina gigante deitada no chao
	local trail = {}
	for i, c in { { "tubo_sombra", 6 }, { "tubo_ruina", 4.8 }, { "tubo_ruina", 2.8 } } do
		trail[i] = { part = Energia.peca(anchor, "tubo", c[1]), wide = c[2] :: number }
	end
	-- o chao explode em fila
	local pillars = {}
	for i = 1, 6 do
		pillars[i] = {
			tubes = { Energia.peca(anchor, "tubo", "tubo_sombra"), Energia.peca(anchor, "tubo", "tubo_ruina") },
			splash = Energia.peca(anchor, "plano", if i % 3 == 2 then "estouro_sombra" else "estouro_ruina"),
			z = -3 - i * 5.3, side = rnd(-1.3, 1.3), delay = 0.02 + i * 0.05, tall = 10 + i * 1.9 + rnd(-1.5, 1.5), wide = rnd(5, 6.5) + i * 0.3, lean = CFrame.Angles(rnd(-0.2, 0.05), 0, rnd(-0.22, 0.22)), roll = rnd(0, FULL),
		}
	end
	local splashes = {}
	for i, s in { { "sombra", 30, 0, 0.75 }, { "ruina", 26, 0, 0.65 }, { "ruina", 15, 0.05, 0.6 } } do
		splashes[i] = { part = Energia.peca(anchor, "plano", "estouro_" .. s[1]), size = s[2] :: number, delay = s[3] :: number, life = s[4] :: number, roll = rnd(0, FULL) }
	end
	local rings = {}
	for i = 1, 2 do
		rings[i] = Energia.peca(anchor, "plano", "anel_fumaca")
	end
	local cracks = {}
	for i = 1, 5 do
		local side, parts, points = (i - 3) * 1.5, {}, {}
		for k = 0, 3 do
			points[k + 1] = frame * Vector3.new(side * (0.3 + k * 0.45) + rnd(-0.8, 0.8), i * 0.012, -2 - k / 3 * (REACH - 3))
		end
		for k = 1, 3 do
			parts[k] = Energia.raio(anchor, if i % 2 == 0 then "sombra" else "ruina")
		end
		cracks[i] = { parts = parts, points = points }
	end
	local sparks = {}
	for i = 1, 46 do
		local color = ({ WHITE, RED, ROSE, WINE })[(i - 1) % 4 + 1]
		local z = -rnd(3, REACH - 4)
		sparks[i] = { s = util.newStreak(anchor, color, if color == WHITE then RED else color), from = Vector3.new(0, 0.3, z), dir = Vector3.new(rnd(-0.9, 0.9), rnd(0.3, 1.2), rnd(-1, 0.1)).Unit, reach = rnd(7, 19), width = rnd(0.1, 0.38), delay = -z / REACH * 0.25, life = rnd(0.5, 0.95) }
	end
	-- brasas que sobem devagar e fecham a cena
	local embers = {}
	for i = 1, 26 do
		embers[i] = { s = util.newStreak(anchor, if i % 3 == 0 then ROSE else RED), at = Vector3.new(rnd(-5, 5), rnd(0.2, 3), -rnd(1, REACH)), rise = rnd(3, 8), sway = rnd(0, FULL), life = rnd(1.1, 2), width = rnd(0.05, 0.13) }
	end
	local rocks = {}
	for i = 1, 24 do
		local z = -rnd(3, REACH - 3)
		rocks[i] = { part = util.rock(anchor), from = Vector3.new(rnd(-1.5, 1.5), 0, z), speed = Vector3.new(rnd(-10, 10), rnd(14, 28), -rnd(0, 9)), delay = -z / REACH * 0.28, spin = random:NextUnitVector() * 8 }
	end
	local dustBox = newAnchor(frame * CFrame.new(0, 0.3, -REACH / 2))
	dustBox.Size = Vector3.new(5, 0.3, REACH - 2)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(160, 104, 112), Color3.fromRGB(62, 52, 60))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.3, 0.78), NumberSequenceKeypoint.new(1, 1) })
	dust.Size, dust.Lifetime = NumberSequence.new(1.6, 6), NumberRange.new(0.9, 1.9)
	dust.Speed, dust.Drag, dust.SpreadAngle = NumberRange.new(4, 12), 3, Vector2.new(75, 75)
	dust.Rotation, dust.RotSpeed, dust.Enabled = NumberRange.new(0, 360), NumberRange.new(-40, 40), false
	dust.Parent = dustBox
	local light = util.newLight(dustBox, RED, 40)
	anchor.Parent, dustBox.Parent = workspace, workspace
	dust:Emit(56)

	animate(2.3, function(t)
		for _, c in crescents do
			local since = t - c.delay
			local u = math.clamp(since / 0.75, 0, 1)
			local size = c.size * (0.55 + 0.45 * easeOut(since / 0.16))
			-- o arco fica em pe, com a barriga para a frente
			local at = frame * CFrame.new(0, size * 0.3, -2 - 27 * easeOut(u)) * CFrame.Angles(0, 0, math.pi / 2 + c.lean)
			show(c.part, at * CFrame.Angles(0, 3.77 + c.turn - 0.9 * u, 0), Vector3.new(size, size * 0.5, size), if since < 0 then 0 else 1 - smooth((u - 0.3) / 0.7))
		end
		local front = REACH * easeOut(t / 0.16)
		for i, c in trail do
			local wide = c.wide * (1 + 0.4 * (1 - smooth(t / 0.2))) * (1 - 0.5 * smooth((t - 0.3) / 0.6))
			show(c.part, frame * CFrame.new(0, 0.9, -front / 2) * CFrame.Angles(0, 0, t * (4 + i) + i), Vector3.new(wide, wide, math.max(0.1, front)), 0.95 * (1 - smooth((t - 0.2 - i * 0.08) / 0.55)))
		end
		for _, p in pillars do
			local since = t - p.delay
			local tall = p.tall * easeOut(since / 0.2) + 0.1
			for i, tube in p.tubes do
				local wide = p.wide * (if i == 1 then 1.1 else 0.85) * (0.5 + 0.5 * easeOut(since / 0.25))
				-- o tubo corre ao longo de -Z: girado, ele nasce no chao e sobe
				show(tube, frame * CFrame.new(p.side, 0, p.z) * p.lean * CFrame.new(0, tall / 2 - 0.5, 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, 0, t * 5 + i), Vector3.new(wide, wide, tall), if since < 0 then 0 else 0.95 * (1 - smooth((since - 0.12 - i * 0.08) / 0.5)))
			end
			local u = math.clamp(since / 0.5, 0, 1)
			face(p.splash, frame * Vector3.new(p.side, 1.2, p.z), p.wide * 2 * (0.35 + 0.65 * easeOut(u * 1.4)), p.roll + 0.3 * u, if since < 0 then 0 else 1 - smooth((u - 0.2) / 0.8))
		end
		for i, s in splashes do
			local u = math.clamp((t - s.delay) / s.life, 0, 1)
			face(s.part, behind(frame * Vector3.new(0, 4, -13), if i == 1 then 2.5 else 0), s.size * (0.35 + 0.65 * easeOut(u * 1.3)), s.roll + 0.25 * u, if t < s.delay then 0 else 1 - smooth((u - 0.2) / 0.8))
		end
		for i, part in rings do
			local u = math.clamp((t - 0.05 - i * 0.12) / 1.5, 0, 1)
			local wide = 10 + (22 + 6 * i) * easeOut(u)
			show(part, frame * CFrame.new(0, 0.1 + 0.4 * i * u, -13) * CFrame.Angles(0, -i - 0.6 * u, 0) * CFrame.Angles(-math.pi / 2, 0, 0), Vector3.new(wide, wide, 0.05), 0.9 * smooth(u / 0.06) * (1 - smooth((u - 0.4) / 0.6)))
		end
		local heat = smooth(t / 0.08) * (1 - smooth((t - 0.7) / 1.5))
		for _, c in cracks do
			for k, bolt in c.parts do
				Energia.esticar(bolt, c.points[k], c.points[k + 1], 3.6, heat * smooth((front - (k - 1) * REACH / 3) / 6), Vector3.yAxis)
			end
		end
		for _, s in sparks do
			local u = math.clamp((t - s.delay) / s.life, 0, 1)
			local out = easeOut(u)
			s.s.a.Position, s.s.b.Position = s.from + s.dir * s.reach * out * smooth(u) * 0.9, s.from + s.dir * s.reach * out
			s.s.beam.Width0, s.s.beam.Width1 = s.width * (1 - smooth(u)), 0
			local shown = if t < s.delay then 0 else 1 - smooth((u - 0.35) / 0.65)
			fadeTo(s.s.beam, 0.95 * shown, 0.4 * shown)
		end
		for _, e in embers do
			local u = math.clamp((t - 0.25) / e.life, 0, 1)
			local at = e.at + Vector3.new(0.5 * math.sin(e.sway + t * 3), e.rise * u, 0)
			e.s.a.Position, e.s.b.Position = at, at + Vector3.new(0, 0.5, 0)
			e.s.beam.Width0, e.s.beam.Width1 = e.width, e.width * 0.4
			fadeTo(e.s.beam, 0.9 * smooth((t - 0.25) / 0.2) * (1 - smooth((u - 0.4) / 0.6)), 0)
		end
		for _, r in rocks do
			local u = math.max(0, t - r.delay)
			local at = r.from + r.speed * u - Vector3.new(0, 26 * u * u, 0)
			r.part.CFrame = frame * CFrame.new(at.X, math.max(at.Y, 0), at.Z) * CFrame.Angles(r.spin.X * u, r.spin.Y * u, r.spin.Z * u)
			r.part.Transparency = if t < r.delay then 1 else smooth((t - 1.4) / 0.8)
		end
		light.Brightness = 2 * (1 - smooth(t / 1.1))
	end)
	Debris:AddItem(anchor, 2.4)
	Debris:AddItem(dustBox, 2.6)
end

return Ruina
