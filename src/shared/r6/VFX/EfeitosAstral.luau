--!strict
-- VFX das habilidades proprias do Cajado Astral: Saturno (o planeta rola como uma serra e se parte no alvo), Supernova (a estrela encolhe,
-- puxa tudo e explode), Buraco Negro (prende o alvo na beira dele) e Sagitario (um arco feito de estrelas). A final, Fim do Ceu, fica em
-- EfeitosPlanetas; as do cajado comum, em EfeitosArmas e EfeitosCeu.
-- Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Ataques = require(script.Parent:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
local Planetas = require(script.Parent:WaitForChild("EfeitosPlanetas") :: ModuleScript) :: any
local ceu = (require(script.Parent:WaitForChild("EfeitosCeu") :: ModuleScript) :: any).util
local chao = (require(script.Parent:WaitForChild("EfeitosLua") :: ModuleScript) :: any).util
local caca = (require(script.Parent:WaitForChild("EfeitosTubarao") :: ModuleScript) :: any).util
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face, newStreak, fadeTo = util.rnd, util.show, util.face, util.newStreak, util.fadeTo
local solid, newPlanet, SATURN = ceu.solid, ceu.newPlanet, ceu.PLANETS[2]

local Astral = {}

local V, C, A, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
local FLAT, UP = V(1, 0, 1), Vector3.yAxis
local GOLD, PALE, WHITE, VIOLET = Color3.fromRGB(255, 205, 110), Color3.fromRGB(255, 244, 220), Color3.new(1, 1, 1), Color3.fromRGB(150, 110, 255)
local LAY = A(PI / 2, 0, 0) -- deita no chao
local random = Random.new()

local function nearer(at: Vector3, far: number): Vector3 -- um pouco para a frente, visto da camera
	local camera = workspace.CurrentCamera
	return if camera then at - (at - camera.CFrame.Position).Unit * far else at
end

-- riscos de luz que correm para dentro de um ponto (ou para fora dele)
local function newRush(anchor: BasePart, count: number, reach: number, wide: number, outward: boolean?): (number, number) -> ()
	local list = {}
	for i = 1, count do
		list[i] = { s = newStreak(anchor, if i % 3 == 0 then WHITE else GOLD, if i % 2 == 0 then VIOLET else GOLD), dir = random:NextUnitVector(), phase = rnd(0, 1), reach = reach * rnd(0.6, 1.2), width = wide * rnd(0.5, 1.3) }
	end
	return function(t, alpha)
		for _, p in list do
			local u = (t + p.phase) % 1
			local near, far = 1 - easeOut(u), 1 - u * 0.62
			if outward then
				near, far = easeOut(u) * 0.7, easeOut(u)
			end
			p.s.a.Position, p.s.b.Position = p.dir * p.reach * near, p.dir * p.reach * far
			p.s.beam.Width0, p.s.beam.Width1 = if outward then 0 else p.width, if outward then p.width else 0
			fadeTo(p.s.beam, 0.9 * alpha * smooth(u / 0.2) * (1 - smooth((u - 0.65) / 0.35)), 0)
		end
	end
end

-- Saturno --------------------------------------------------------------------

local HIGH, WIDE = 5.4, 4.8 -- onde ele se forma, acima da pessoa, e o tamanho
local ROLL, REACH = 52, 44 -- iguais a Combate (raio)
-- o eixo aponta para o lado: os aneis ficam em pe, como a lamina de uma serra, um pouco tombados para dar para ver
local function wheel(look: Vector3): CFrame
	return CFrame.fromMatrix(Vector3.zero, look, look:Cross(UP), look:Cross(look:Cross(UP))) * A(0.42, 0, 0)
end

function Astral.saturnoCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local anchor = newAnchor(C(root.Position + UP * HIGH))
	local planet = newPlanet(anchor, SATURN, wheel((root.CFrame.LookVector * FLAT).Unit))
	local star = Energia.peca(anchor, "plano", "estrela_astral")
	local bands = { Energia.peca(anchor, "arco", "fita_astral"), Energia.peca(anchor, "arco", "fita_selo"), Energia.peca(anchor, "arco", "fita_astral") }
	local rush = newRush(anchor, 22, 9, 0.16)
	local light = util.newLight(anchor, GOLD, 22)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration, function(t) -- a poeira gira, se junta e vira o planeta
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		local grown = smooth((t - 0.1) / (duration - 0.1))
		local at = root.Position + UP * (HIGH - 1.4 * (1 - grown))
		anchor.Position = at
		planet(at, WIDE * grown, -14 * t, smooth(grown / 0.4) * fade)
		face(star, nearer(at, 3), 5 * (1 - grown) + 2 * math.sin(t * 40) * (1 - grown), t * 4, (1 - 0.8 * grown) * smooth(t / 0.08) * fade)
		for i, part in bands do
			local wide = (13 - 2.4 * i) * (1 - 0.5 * grown)
			show(part, C(at) * A(0.3 * (i - 2), t * (9 + 3 * i) + i * 2, 0.2 * i), V(wide, 1.3, wide), 0.85 * smooth(t / 0.12) * (1 - smooth((grown - 0.75) / 0.25)) * fade)
		end
		rush(t * 2.6, fade * (1 - smooth((grown - 0.85) / 0.15)))
		light.Brightness = 1.2 * grown * fade
	end)
	task.delay(duration + 0.02, anchor.Destroy, anchor)
	return function()
		stopped = stopped or now
	end
end

function Astral.saturno(root: BasePart)
	local look, target = ceu.toward(root, REACH)
	local low = util.groundY(root)
	local floorAt = chao.floorFinder(low)
	local from = root.Position
	local anchor = newAnchor(C(from + UP * HIGH))
	local planet = newPlanet(anchor, SATURN, wheel(look))
	local cuts = { Energia.peca(anchor, "plano", "risco_selo"), Energia.peca(anchor, "plano", "risco_brasa") }
	local tail = { Energia.peca(anchor, "tubo", "tubo_astral"), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local contact = newAnchor(C(from))
	contact.Parent = anchor
	local sparks = {}
	for i = 1, 14 do
		sparks[i] = { s = newStreak(contact, WHITE, GOLD), phase = rnd(0, 1), dir = (-look * rnd(0.6, 1.4) + UP * rnd(0.5, 1.5) + look:Cross(UP) * rnd(-0.7, 0.7)).Unit, far = rnd(4, 9) }
	end
	local chunks = {}
	for i = 1, 18 do -- lascas do chao que o anel levanta
		chunks[i] = { part = util.rock(anchor), far = i / 18 * REACH, v = -look * rnd(2, 9) + UP * rnd(13, 24) + look:Cross(UP) * rnd(-7, 7), spin = random:NextUnitVector() * rnd(4, 12) }
		chunks[i].part.Transparency = 1
	end
	local light = util.newLight(anchor, GOLD, 24)
	anchor.Parent = workspace
	local far, stopped = 1.5, nil :: number?
	local broke = false
	local start = floorAt(from + look * 2.5) + UP * 0.14
	local total = REACH / ROLL
	animate(total + 1.1, function(t)
		if not stopped then
			far = math.min(REACH, 1.5 + ROLL * t)
			if far >= REACH or (target and target.Parent and ((target.Position - from) * FLAT):Dot(look) - far < 1) then
				stopped = t
			end
		end
		local since = if stopped then t - stopped else -1
		local ground = floorAt(from + look * far)
		local drop = smooth(t / 0.16) -- desce de cima da cabeca ate morder o chao
		local at = V(ground.X, from.Y + HIGH + (ground.Y + 3.5 - from.Y - HIGH) * drop * drop, ground.Z)
		anchor.Position, contact.Position = at, ground + UP * 0.3
		planet(at, WIDE, -8.5 - far * 1.25, if since < 0 then 1 else 0)
		if since >= 0 and not broke then
			broke = true
			Planetas.util.breakApart(at, look, WIDE * 1.25, { kind = SATURN, palette = "selo" })
			Ataques.pancada(ground + UP * 0.1, 8, "astral")
		end
		local cut = smooth((t - 0.1) / 0.06)
		local cool = 1 - smooth((since - 0.1) / 0.8)
		local reached = ground + UP * 0.14
		if far > 4 then -- o sulco que ele deixa, quente
			Energia.esticar(cuts[1], start, reached, 1.5, 0.95 * cut * cool, UP)
			Energia.esticar(cuts[2], start + UP * 0.02, reached + UP * 0.02, 3.4, 0.7 * cut * cool, UP)
		end
		local long = math.min(far, 8)
		for i, part in tail do
			show(part, CFrame.lookAt(at - look * long * 0.5, at) * A(0, 0, t * (9 - 4 * i)), V(WIDE * (0.8 + 0.25 * i), WIDE * (0.8 + 0.25 * i), long), if since < 0 then 0.5 * cut else 0)
		end
		for _, p in sparks do
			local u = (t * 4 + p.phase) % 1
			p.s.a.Position, p.s.b.Position = p.dir * p.far * u * 0.5, p.dir * p.far * u - UP * 2 * u * u
			p.s.beam.Width0, p.s.beam.Width1 = 0.05, 0.24 * (1 - u)
			fadeTo(p.s.beam, 0, if since < 0 then cut * (1 - u) else 0)
		end
		for _, c in chunks do
			local age = t - (c.far - 1.5) / ROLL
			if age > 0 and c.far <= far then
				c.part.CFrame = C(floorAt(from + look * c.far) + c.v * age - UP * 42 * age * age) * A(c.spin.X * age, c.spin.Y * age, c.spin.Z * age)
				c.part.Transparency = smooth((age - 0.35) / 0.25)
			end
		end
		light.Brightness = if since < 0 then 1.2 else 0
	end)
	task.delay(total + 1.2, anchor.Destroy, anchor)
end

-- Supernova ------------------------------------------------------------------

local BURST, FIELD = 0.14, 14.5 -- quanto depois de soltar ela rompe (atraso em Combate) e ate onde vai
local ABOVE = 5.6
local function newStar(anchor: Instance): (Vector3, number, number, number) -> ()
	local ball = Energia.peca(anchor, "planeta", "sol") or solid(anchor, Enum.PartType.Ball, Vector3.one, GOLD, Enum.Material.Neon)
	local rays = { Energia.peca(anchor, "plano", "corona_1"), Energia.peca(anchor, "plano", "corona_2") }
	local glow = Energia.peca(anchor, "plano", "estrela_astral")
	return function(at, size, turn, alpha)
		show(ball :: any, C(at) * A(0.3, turn, 0.2), Vector3.one * size, alpha)
		if alpha > 0.97 then
			(ball :: any).Transparency = 0
		end
		for i, part in rays do
			face(part, at, size * (2.2 + 0.12 * i + 0.1 * math.sin(turn * 9 + i * 2)), turn * (1.2 - 0.8 * i), 0.9 * alpha)
		end
		face(glow, nearer(at, size * 0.7), size * 2.6, -turn * 1.5, 0.5 * alpha)
	end
end

function Astral.supernovaCarga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local low = util.groundY(root)
	local anchor = newAnchor(C(root.Position + UP * ABOVE))
	local star = newStar(anchor)
	local rush = newRush(anchor, 34, 15, 0.22)
	local hoops = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local rocks = {}
	for i = 1, 14 do -- o chao em volta comeca a subir
		rocks[i] = { part = util.rock(anchor), a = rnd(0, TAU), r = rnd(4, 12), v = rnd(0.6, 1.3) }
	end
	local light = util.newLight(anchor, GOLD, 34)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration + BURST, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		local at = root.Position + UP * ABOVE
		anchor.Position = at
		-- acende, respira uma vez e desaba sobre si mesma
		local fall = smooth((t - 0.34) / (duration + BURST - 0.34))
		local size = 4.6 * easeOut(t / 0.18) * (1 + 0.12 * math.sin(t * 26)) * (1 - 0.88 * fall ^ 1.4)
		star(at, size, t * (1.5 + 9 * fall), smooth(t / 0.06) * fade)
		rush(t * (1.4 + 1.6 * fall), (0.4 + 0.6 * fall) * fade)
		for i, ring in hoops do -- a beirada do que ela vai alcancar se fecha sobre a pessoa
			local wide = FIELD * 2 * (1 - 0.93 * smooth((t - 0.1 * i) / (duration + BURST - 0.1)))
			show(ring, C(root.Position.X, low + 0.1 + 0.03 * i, root.Position.Z) * LAY * A(0, 0, t * 3 * (3 - 2 * i)), V(wide, wide, 0.05), 0.8 * smooth(t / 0.1) * fade)
		end
		for _, r in rocks do
			local near = r.r * (1 - 0.55 * fall)
			local a = r.a + 2.4 * fall
			r.part.CFrame = C(root.Position.X + math.cos(a) * near, low + 0.2 + 4.2 * r.v * smooth((t - 0.15) / duration) ^ 2, root.Position.Z + math.sin(a) * near) * A(t * 3 * r.v, t * 2, r.a)
			r.part.Transparency = 1 - fade
		end
		light.Brightness = (0.6 + 1.4 * fall) * smooth(t / 0.1) * fade
	end)
	task.delay(duration + BURST, anchor.Destroy, anchor)
	return function()
		stopped = stopped or now
	end
end

function Astral.supernova(root: BasePart)
	local low = util.groundY(root)
	local ground = V(root.Position.X, low + 0.1, root.Position.Z)
	local at = root.Position + UP * ABOVE
	local anchor = newAnchor(C(at))
	local shells = { solid(anchor, Enum.PartType.Ball, Vector3.one, PALE, Enum.Material.ForceField), solid(anchor, Enum.PartType.Ball, Vector3.one, VIOLET, Enum.Material.ForceField), solid(anchor, Enum.PartType.Ball, Vector3.one, GOLD, Enum.Material.ForceField) }
	local flare, heart = Energia.peca(anchor, "plano", "estrela_selo"), Energia.peca(anchor, "plano", "estrela_astral")
	local rays = { Energia.peca(anchor, "plano", "corona_1"), Energia.peca(anchor, "plano", "corona_2") }
	local hoops = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local clouds = {}
	for i = 1, 12 do -- a nebulosa que sobra
		local a = i / 12 * TAU
		clouds[i] = { part = Energia.peca(anchor, "plano", if i % 2 == 0 then "estouro_vortice" else "estouro_astral"), dir = V(math.cos(a), rnd(-0.28, 0.45), math.sin(a)).Unit, far = rnd(7, 13), size = rnd(6, 10), roll = rnd(0, TAU), late = rnd(0, 0.05) }
	end
	local motes = {}
	for i = 1, 20 do
		motes[i] = { part = Energia.peca(anchor, "plano", "estrela_astral"), dir = random:NextUnitVector(), far = rnd(6, 17), size = rnd(0.7, 1.9) }
	end
	local rush = newRush(anchor, 30, 19, 0.5, true)
	local light = util.newLight(anchor, GOLD, 46)
	anchor.Parent = workspace
	for _, shell in shells do
		shell.Transparency = 1
	end
	local gone = false
	animate(BURST + 1.7, function(t)
		local since = t - BURST
		if since < 0 then
			return
		end
		if not gone then
			gone = true
			Ataques.pancada(ground, 12, "astral")
		end
		for i, shell in shells do -- cascas de gas, uma dentro da outra
			local u = math.clamp((since - 0.05 * (i - 1)) / (0.42 + 0.1 * i), 0, 1)
			shell.Size = Vector3.one * math.max(0.1, FIELD * 2 * (1.06 - 0.12 * i) * easeOut(u))
			shell.Position = at - UP * (ABOVE - 2) * easeOut(u)
			shell.Transparency = if u > 0 then 0.1 + 0.9 * smooth((u - 0.25) / 0.75) else 1
		end
		face(flare, nearer(at, 5), 34 * easeOut(since / 0.07), 0.3, 1 - smooth((since - 0.05) / 0.25))
		face(heart, nearer(at, 2), 3 + 3 * math.exp(-3 * since) + 0.5 * math.sin(since * 50), since * 5, 1 - smooth((since - 0.7) / 0.6)) -- fica uma estrela pequenina
		for i, part in rays do
			face(part, at, 8 + 22 * easeOut(since / 0.35), since * (1.5 - i), 0.9 * (1 - smooth((since - 0.05) / 0.4)))
		end
		for i, ring in hoops do
			local u = math.clamp((since - 0.07 * (i - 1)) / 0.6, 0, 1)
			local wide = FIELD * 2.1 * easeOut(u)
			show(ring, if i == 3 then C(at) * A(1.2, 0, 0.35) else C(ground + UP * 0.1 * i) * LAY * A(0, 0, i + since), V(wide, wide, 0.05), if u > 0 then 0.95 * (1 - smooth((u - 0.3) / 0.7)) else 0)
		end
		for _, c in clouds do
			local age = since - c.late
			local open = easeOut(age / 0.7)
			face(c.part, at - UP * 2.4 * open + c.dir * c.far * open, c.size * (0.4 + 0.8 * open), c.roll + age * 0.5, if age > 0 then 0.72 * smooth(age / 0.05) * (1 - smooth((age - 0.35) / 1)) else 0)
		end
		for i, m in motes do
			local open = easeOut(since / 1.1)
			face(m.part, at + m.dir * m.far * open - UP * 1.5 * since, m.size * (1 + 0.4 * math.sin(since * 20 + i)), since * 2, 1 - smooth((since - 0.5) / 0.9))
		end
		rush(since * 2.2 + 0.1, math.exp(-4 * since))
		light.Brightness = 3.2 * math.exp(-4.5 * since)
	end)
	task.delay(BURST + 1.8, anchor.Destroy, anchor)
end

-- Buraco Negro ---------------------------------------------------------------

-- desenha(onde, tamanho da sombra, giro, quanto aparece)
local function newHole(anchor: Instance): (Vector3, number, number, number) -> ()
	local ball = solid(anchor, Enum.PartType.Ball, Vector3.one, Color3.new(), Enum.Material.Neon)
	local halo = Energia.peca(anchor, "plano", "horizonte")
	local disks = { Energia.peca(anchor, "disco", "acrecao"), Energia.peca(anchor, "disco", "acrecao"), Energia.peca(anchor, "disco", "acrecao") }
	return function(at, size, turn, alpha)
		size = math.max(size, 0.05)
		ball.Size, ball.Position, ball.Transparency = Vector3.one * size, at, if alpha > 0.5 then 0 else 1
		face(halo, at, size / 0.53, 0.05 * math.sin(turn), alpha)
		for i, disk in disks do -- a materia gira mais depressa perto do centro
			local wide = size * ({ 1.95, 2.5, 3.1 })[i]
			show(disk, C(at) * A(0.3, 0, 0.24) * A(0, turn * ({ -2.6, -1.7, -1 })[i] + i, 0), V(wide, 0.05, wide), ({ 0.95, 0.85, 0.6 })[i] * alpha)
		end
	end
end

function Astral.buracoLanca(root: BasePart)
	local look, target = ceu.toward(root, 36)
	local from = root.Position + UP * 0.6
	local anchor = newAnchor(C(from))
	local hole = newHole(anchor)
	local tail = { Energia.peca(anchor, "tubo", "tubo_astral"), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local rush = newRush(anchor, 12, 4, 0.12)
	local light = util.newLight(anchor, GOLD, 12)
	anchor.Parent = workspace
	local far, stopped = 1.5, nil :: number?
	animate(36 / 75 + 0.3, function(t)
		if not stopped then
			far = math.min(36, 1.5 + 75 * t)
			if far >= 36 or (target and target.Parent and ((target.Position - from) * FLAT):Dot(look) - far < 1) then
				stopped = t
			end
		end
		local live = smooth(t / 0.05) * (1 - smooth((if stopped then t - stopped else 0) / 0.12))
		local rise = if target and target.Parent then (target.Position.Y - from.Y) * smooth(far / 14) else 0
		local at = from + look * far + UP * rise
		anchor.Position = at
		hole(at, 1.25 * live, t * 9, live)
		local long = math.min(far, 7)
		for i, part in tail do
			show(part, CFrame.lookAt(at - look * long * 0.5, at) * A(0, 0, t * (15 - 6 * i)), V(0.9 + 0.6 * i, 0.9 + 0.6 * i, long), 0.75 * live)
		end
		rush(t * 5, live)
		light.Brightness = 0.8 * live
	end)
	task.delay(36 / 75 + 0.4, anchor.Destroy, anchor)
end

local LIMBS = { "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "Torso" }
function Astral.buraco(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local k = math.max(1, model:GetScale())
	local low = util.groundY(body)
	local away = -(body.CFrame.LookVector * FLAT).Unit -- ele olha para quem o prendeu: o buraco abre nas costas dele
	local anchor = newAnchor(C(body.Position))
	local hole = newHole(anchor)
	local rush = newRush(anchor, 26, 11 * k, 0.2)
	local star, pool = Energia.peca(anchor, "plano", "estrela_astral"), Energia.peca(anchor, "plano", "anel_fumaca")
	local hoop = Energia.peca(anchor, "plano", "anel_fumaca")
	local threads, rocks = {}, {}
	for i, name in LIMBS do -- a luz do corpo escorre para dentro
		threads[i] = { limb = model:FindFirstChild(name), a = newStreak(anchor, WHITE, GOLD), b = newStreak(anchor, GOLD, VIOLET) }
	end
	for i = 1, 16 do
		rocks[i] = { part = util.rock(anchor), a = rnd(0, TAU), late = i / 16, pace = rnd(0.45, 0.7), high = rnd(-1, 1.2) }
	end
	local light = util.newLight(anchor, GOLD, 20 * k)
	anchor.Parent = workspace
	Sons.tocar("buracoAbre", body)
	local freeAt: number?, finished = nil, false
	animate(12, function(t)
		if finished then
			return
		end
		if not freeAt and (not model.Parent or model:GetAttribute("Travado") ~= "Buraco" or t > 11) then
			freeAt = t
			Sons.tocar("buracoFecha", anchor.Position)
		end
		local since = if freeAt then t - freeAt else 0
		if since > 0.7 then
			finished = true
			anchor:Destroy()
			return
		end
		local at = if freeAt then anchor.Position else body.Position + away * 4.6 * k + UP * 1.2 * k
		anchor.Position = at
		local open = easeOut(t / 0.3) * (1 + 0.25 * math.sin(math.min(t / 0.5, 1) * PI)) * (1 - smooth(since / 0.16))
		local live = 1 - smooth(since / 0.16)
		hole(at, (6.2 + 0.12 * math.sin(t * 7)) * k * open, 1.6 * t + 2 * easeOut(t / 0.5), smooth(t / 0.08) * live)
		rush(t * 1.5, 0.8 * smooth(t / 0.2) * live)
		for i, p in threads do
			if p.limb and p.limb:IsA("BasePart") then
				local start = p.limb.Position - at
				for j, s in { p.a, p.b } do
					local wave = V(math.sin(t * 9 + i * 2 + j), math.cos(t * 7 + i + j * 2), math.sin(t * 8 + i)) * 0.5 * k
					s.a.Position, s.b.Position = start, start:Lerp(Vector3.zero, 0.72) + wave
					s.beam.Width0, s.beam.Width1 = (if j == 1 then 0.5 else 0.9) * k, 0.06
					fadeTo(s.beam, (if j == 1 then 0.55 else 0.35) * smooth((t - 0.1) / 0.2) * live, 0.9 * live)
				end
			end
		end
		for _, r in rocks do -- pedras do chao giram em volta e somem na sombra
			local u = (t * r.pace + r.late) % 1
			local far = (10.5 * (1 - u) ^ 0.7 + 1.5) * k
			local a = r.a - 5 * u ^ 1.6 - t * 0.6
			local spot = at + V(math.cos(a) * far, 0, math.sin(a) * far) + UP * r.high * (1 - u) * k
			r.part.CFrame = C(spot.X, (low + 0.2) + (spot.Y - low - 0.2) * smooth(u / 0.35), spot.Z) * A(t * 4, r.a, t * 3)
			r.part.Transparency = 1 - smooth(u / 0.1) * (1 - smooth((u - 0.85) / 0.15)) * smooth(t / 0.2) * live
		end
		local wide = 17 * k * (1 - 0.15 * ((t * 0.8) % 1))
		show(pool, C(at.X, low + 0.12, at.Z) * LAY * A(0, 0, t * 1.4), V(wide, wide, 0.05), 0.6 * smooth(t / 0.2) * live)
		-- ao fechar: um estalo de luz e a onda que volta
		face(star, nearer(at, 2), 15 * k * easeOut(since / 0.06), 0.3, if since > 0.08 then 1 - smooth((since - 0.12) / 0.3) else 0)
		face(hoop, at, 20 * k * easeOut((since - 0.1) / 0.4), 0, if since > 0.1 then 0.9 * (1 - smooth((since - 0.15) / 0.45)) else 0)
		light.Brightness = (0.7 + 0.8 * math.exp(-5 * t)) * live
	end)
end

-- Sagitario ------------------------------------------------------------------

-- segundos depois de soltar em que cada flecha sai, e quanto ela leva no ar; iguais a Combate, Habilidades e a animacao
local SHOTS, FLY = { 0.05, 0.3, 0.55 }, 0.07
local LAST, LAST_FLY = 1.05, 0.09
local POINTS = { -1, -0.72, -0.38, 0, 0.38, 0.72, 1 }

local function newLine(anchor: Instance): (Vector3, Vector3, number, number) -> () -- um fio claro com a luz dourada em volta
	local thin, glow = solid(anchor, Enum.PartType.Block, Vector3.one, PALE, Enum.Material.Neon), Energia.peca(anchor, "plano", "risco_selo")
	return function(a, b, wide, alpha)
		local long = (b - a).Magnitude
		if long < 0.05 then
			thin.Transparency = 1
			return
		end
		thin.Size, thin.CFrame, thin.Transparency = V(wide * 0.16, wide * 0.16, long), CFrame.lookAt((a + b) / 2, b), 1 - alpha
		Corte.agulha(glow, a, b, wide, 0.8 * alpha)
	end
end
-- desenha(pessoa, direcao, quanto ja se formou, quanto a corda foi puxada, brilho, quanto aparece); devolve o encaixe e o centro
local function newBow(anchor: Instance): (Vector3, Vector3, number, number, number, number) -> (Vector3, Vector3)
	local stars, lines, string = {}, {}, { newLine(anchor), newLine(anchor) }
	for i = 1, #POINTS do
		stars[i] = Energia.peca(anchor, "plano", "estrela_astral")
		lines[i] = if i > 1 then newLine(anchor) else nil
	end
	local haze = Energia.peca(anchor, "plano", "estouro_vortice")
	return function(from, look, form, pull, heat, alpha)
		local limb = (look:Cross(UP) * 0.9 + UP * 0.44).Unit -- deitado, um pouco tombado: de tras se ve a curva inteira
		local center = from + UP * 2.9 + look * (1.6 + 0.3 * heat)
		local bend = 2.3 + 1.1 * pull
		local spots = {}
		for i, s in POINTS do
			local tip = s ^ 6 -- as pontas viram para a frente
			spots[i] = center + limb * s * (6.6 - 0.5 * pull) + look * (bend * (1 - s * s) + 0.9 * tip)
			local born = smooth((form * 1.5 - math.abs(s) * 0.5) / 0.4)
			face(stars[i], nearer(spots[i], 0.4), (if i == 4 then 2.6 elseif i == 1 or i == 7 then 2.2 else 1.6) * (1 + 0.5 * heat) * (1 + 0.15 * math.sin(os.clock() * 23 + i * 2)), os.clock() * 1.5 + i, born * alpha)
			if lines[i] then
				lines[i](spots[i - 1], spots[i], 0.62 * (1 + heat), smooth((form - 0.35) / 0.4) * alpha)
			end
		end
		local nock = center - look * (0.2 + 3.4 * pull)
		for i, draw in string do
			draw(spots[if i == 1 then 1 else #POINTS], nock, 0.3 * (1 + heat), 0.9 * smooth((form - 0.6) / 0.3) * alpha)
		end
		face(haze, center + look * 2, 13, os.clock() * 0.4, 0.3 * form * alpha)
		return nock, center
	end
end
local function newArrow(anchor: Instance): (Vector3, Vector3, number, number) -> ()
	local shaft, head, coil = newLine(anchor), Energia.peca(anchor, "plano", "estrela_astral"), Energia.peca(anchor, "tubo", "tubo_astral")
	return function(tail, tip, size, alpha)
		shaft(tail, tip, 0.9 * size, alpha)
		face(head, tip, 2.6 * size, os.clock() * 6, alpha)
		local long = (tip - tail).Magnitude
		if long > 0.1 then
			show(coil, CFrame.lookAt((tail + tip) / 2, tip) * A(0, 0, os.clock() * 16), V(0.9 * size, 0.9 * size, long), 0.6 * alpha)
		else
			show(coil, C(tip), Vector3.one * 0.05, 0)
		end
	end
end

function Astral.arco(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local anchor = newAnchor(C(root.Position))
	local bow, arrow = newBow(anchor), newArrow(anchor)
	local light = util.newLight(anchor, GOLD, 16)
	anchor.Parent = workspace
	local now, stopped = 0, nil :: number?
	animate(duration, function(t)
		now = t
		local fade = if stopped then 1 - smooth((t - stopped) / 0.1) else 1
		local look = (root.CFrame.LookVector * FLAT).Unit
		local pull = smooth((t / duration - 0.45) / 0.55)
		local nock = bow(root.Position, look, t / duration, pull, 0, fade)
		anchor.Position = nock
		arrow(nock, nock + look * 6.5, 0.8, smooth((t / duration - 0.5) / 0.3) * fade)
		light.Brightness = 0.9 * t / duration * fade
	end)
	task.delay(duration + 0.02, anchor.Destroy, anchor)
	return function()
		stopped = stopped or now
	end
end

-- o signo que se acende no alvo: a flecha e o traco que a cruza
local SIGN = { { V(-3, -3, 0), V(3, 3, 0) }, { V(3, 3, 0), V(0.5, 3, 0) }, { V(3, 3, 0), V(3, 0.5, 0) }, { V(-2.2, 0.2, 0), V(0.2, -2.2, 0) } }

function Astral.sagitario(root: BasePart)
	local anchor = newAnchor(C(root.Position))
	local bow = newBow(anchor)
	local look0 = (root.CFrame.LookVector * FLAT).Unit
	local low = util.groundY(root)
	local target: BasePart? = caca.prey(root, 34, 6)
	local lost = root.Position + look0 * 20
	local shots = {}
	for i = 1, 4 do
		local last = i == 4
		shots[i] = {
			em = if last then LAST else SHOTS[i], fly = if last then LAST_FLY else FLY, size = if last then 2.3 else 1, draw = newArrow(anchor), from = nil :: Vector3?,
			star = Energia.peca(anchor, "plano", "estrela_astral"), splash = Energia.peca(anchor, "plano", "estouro_astral"), dark = Energia.peca(anchor, "plano", "estouro_vortice"), hoop = Energia.peca(anchor, "plano", "anel_fumaca"), hit = nil :: Vector3?,
		}
	end
	local sign, lamps = {}, {}
	for i, piece in SIGN do
		sign[i] = newLine(anchor)
		lamps[i] = { Energia.peca(anchor, "plano", "estrela_astral"), Energia.peca(anchor, "plano", "estrela_astral") }
	end
	local orbit = {}
	for i = 1, 5 do
		orbit[i] = Energia.peca(anchor, "plano", "estrela_astral")
	end
	local light = util.newLight(anchor, GOLD, 26)
	anchor.Parent = workspace
	animate(LAST + 1.3, function(t)
		if not root.Parent then
			return
		end
		local look = (root.CFrame.LookVector * FLAT).Unit
		local goal = if target and target.Parent then target.Position else lost
		-- a corda: solta em cada tiro e volta a ser puxada para o proximo; a ultima vai ate o fim
		local pull, heat, nextShot = 0, 0, nil :: any
		for i, s in shots do
			if t < s.em then
				local before = if i > 1 then shots[i - 1].em else s.em - 0.2
				pull = smooth((t - before - 0.05) / (s.em - before - 0.09)) * (if i == 4 then 1.35 else 1)
				heat = if i == 4 then smooth((t - before) / (s.em - before)) else 0
				nextShot = s
				break
			end
		end
		local rest = smooth((t - LAST - 0.15) / 0.4)
		local ring = 0 -- a corda treme depois de cada tiro
		for _, s in shots do
			if t >= s.em then
				ring = math.exp(-14 * (t - s.em)) * math.sin((t - s.em) * 90) * 0.12
			end
		end
		local nock, center = bow(root.Position, look, 1, pull + ring, heat, 1 - rest)
		anchor.Position = nock
		for i, s in shots do
			local since = t - s.em
			local long = 6.5 * (if i == 4 then 1.5 else 1)
			local way = (goal - nock).Unit
			if since < 0 then
				if s == nextShot then -- encaixada na corda
					local ready = smooth((pull - 0.1) / 0.4)
					s.draw(nock, nock + way * long, 0.8 * (if i == 4 then 1 + 1.3 * heat else 1), ready)
				else
					s.draw(nock, nock, 1, 0)
				end
			elseif since < s.fly then
				s.from = s.from or nock
				local start = s.from :: Vector3
				local tip = start:Lerp(goal, since / s.fly)
				s.draw(start:Lerp(goal, math.max(0, since / s.fly - 0.5)), tip, s.size, 1)
			else
				local start = s.from or nock
				if not s.hit then
					s.hit = goal
					if i == 4 then
						Ataques.pancada(chao.floorFinder(low)(goal) + UP * 0.1, 9, "astral")
					end
				end
				local at, age = s.hit :: Vector3, since - s.fly
				s.draw(start:Lerp(at, 0.5 + 0.5 * smooth(age / 0.16)), at, s.size * (1 - 0.6 * smooth(age / 0.2)), 1 - smooth(age / 0.2)) -- o rastro se recolhe no alvo
				face(s.star, nearer(at, 2), 8 * s.size * easeOut(age / 0.05), i, 1 - smooth((age - 0.03) / 0.2))
				face(s.dark, at, 6.5 * s.size * easeOut(age / 0.2), i * 2, 0.7 * (1 - smooth((age - 0.05) / 0.35)))
				face(s.splash, nearer(at, 1), 5 * s.size * easeOut(age / 0.15), i * 3, 1 - smooth((age - 0.03) / 0.3))
				local wide = 7.5 * s.size * easeOut(age / 0.35)
				show(s.hoop, CFrame.lookAt(at, at + way), V(wide, wide, 0.05), 0.9 * (1 - smooth(age / 0.4)))
			end
		end
		for i, part in orbit do -- as estrelas que a ultima flecha junta enquanto a corda vai ate o fim
			local a = i / 5 * TAU + t * 9
			local wide = 4.5 * (1 - 0.75 * heat)
			local side = look:Cross(UP)
			face(part, nock + look * (4 + i) + (side * math.cos(a) + UP * math.sin(a)) * wide, 1.5, t * 4, heat * smooth(heat / 0.2))
		end
		local last = shots[4]
		local age = t - LAST - LAST_FLY
		local camera = workspace.CurrentCamera
		if last.hit and camera and age > 0 then -- o signo aceso no alvo
			local plane = camera.CFrame.Rotation + nearer(last.hit :: Vector3, 2.5)
			local size = 1.25 * (0.7 + 0.3 * easeOut(age / 0.2)) + 0.15 * age
			for i, piece in SIGN do
				local u = math.clamp((age - 0.04 * (i - 1)) / 0.1, 0, 1)
				local a, b = plane * ((piece[1] :: Vector3) * size), plane * ((piece[2] :: Vector3) * size)
				local glow = 1 - smooth((age - 0.45) / 0.5)
				sign[i](a, a:Lerp(b, u), 1.1, if u > 0 then glow else 0)
				face(lamps[i][1], a, 2.4, age * 3 + i, if u > 0 then glow else 0)
				face(lamps[i][2], b, 2.4, age * 3 - i, if u >= 1 then glow else 0)
			end
		end
		light.Brightness = if age > 0 then 2 * math.exp(-5 * age) else 0.6 + 0.8 * heat
	end)
	task.delay(LAST + 1.4, anchor.Destroy, anchor)
end

return Astral
