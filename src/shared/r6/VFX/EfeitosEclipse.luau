--!strict
-- VFX da skill Eclipse: carga, quadro de impacto e feixe. O detalhe (fios, raios, estouros) vem de Energia;
-- os Beams daqui fazem so o brilho macio em volta.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local util = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local newAnchor, newArc, setArc = util.newAnchor, util.newArc, util.setArc
local animate, easeOut, smooth = util.animate, util.easeOut, util.smooth

local Eclipse = {}

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.fromRGB(12, 2, 18)
local PINK, MAGENTA = Color3.fromRGB(255, 150, 235), Color3.fromRGB(255, 50, 190)
local VIOLET, RED = Color3.fromRGB(125, 45, 255), Color3.fromRGB(255, 25, 60)
local FULL = math.pi * 2
local LENGTH = 36 -- igual a caixa de dano em Combate
local DARK_BRIGHTNESS, DARK_CONTRAST = -0.22, 0.45
local FLICKER = 0.045 -- de quanto em quanto tempo os raios mudam de lugar

local random = Random.new()
local function rnd(a: number, b: number): number
	return random:NextNumber(a, b)
end

type Streak = { a: Attachment, b: Attachment, beam: Beam }

-- preto nao pode somar luz, senao some
local function paint(beam: Beam, from: Color3, to: Color3?)
	beam.Color = ColorSequence.new(from, to or from)
	beam.LightEmission = if from == BLACK then 0 else 0.85
	beam.ZOffset = if from == BLACK then -0.2 else 0
end

local function newStreak(anchor: Part, from: Color3, to: Color3?): Streak
	local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a.Parent, b.Parent = anchor, anchor
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera, beam.Segments, beam.LightInfluence = true, 1, 0
	paint(beam, from, to)
	beam.Parent = anchor
	return { a = a, b = b, beam = beam }
end

local function fadeTo(beam: Beam, alpha0: number, alpha1: number)
	beam.Transparency = NumberSequence.new(1 - math.clamp(alpha0, 0, 1), 1 - math.clamp(alpha1, 0, 1))
end

local function dimArc(arc: any, color: Color3)
	for _, beam in arc.beams do
		paint(beam, color)
	end
end

local function newLight(parent: Instance, color: Color3, range: number): PointLight
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, range, 0, false
	light.Parent = parent
	return light
end

local function rock(anchor: Part): Part
	local p = Instance.new("Part")
	p.Size = Vector3.new(rnd(0.2, 0.7), rnd(0.2, 0.55), rnd(0.2, 0.7))
	p.Color, p.Material = Color3.fromRGB(62, 54, 74), Enum.Material.Slate
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = anchor
	return p
end

local function groundY(root: BasePart): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), params)
	return if hit then hit.Position.Y else root.Position.Y - 3
end

-- Peca de Energia que pode nao existir (texturas ainda carregando): nesse caso nada acontece.
local function show(part: MeshPart?, cframe: CFrame, size: Vector3, alpha: number)
	if part then
		part.CFrame, part.Size = cframe, size
		Energia.alpha(part, alpha)
	end
end
local function face(part: MeshPart?, position: Vector3, size: number, roll: number, alpha: number)
	if part then
		Energia.encarar(part, position, size, roll)
		Energia.alpha(part, alpha)
	end
end

-- pecas usadas tambem por EfeitosVortice
Eclipse.util = { rnd = rnd, newStreak = newStreak, fadeTo = fadeTo, dimArc = dimArc, newLight = newLight, rock = rock, groundY = groundY, show = show, face = face, FLICKER = FLICKER }

-- Carga ---------------------------------------------------------------------

-- raio, largura, brilho, voltas por segundo, abertura (fracao do circulo), cor
local RINGS = {
	{ 5.4, 2.2, 0.16, 0.5, 0.85, VIOLET },
	{ 5.4, 1.1, 0.3, 0.5, 0.8, MAGENTA },
	{ 3.3, 0.9, 0.25, -0.9, 0.6, MAGENTA },
	{ 6.8, 0.1, 0.7, 0.9, 0.35, PINK },
	{ 7.3, 0.06, 0.6, -0.6, 0.5, WHITE },
}
-- pinceladas no chao: textura, raio, voltas por segundo, brilho
local STROKES = {
	{ "fita_sombra", 6.4, 0.75, 0.9 },
	{ "fita_eclipse", 5.9, 0.9, 1 },
	{ "fita_eclipse", 4.6, 1.25, 0.95 },
	{ "fita_sombra", 3.7, 1.5, 0.8 },
	{ "fita_eclipse", 3.1, 1.7, 0.9 },
}

-- Devolve uma funcao que interrompe a carga (apaga em 0.15 s).
function Eclipse.carga(character: Model, duration: number): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local sword = character:FindFirstChild("Espada") :: BasePart
	local floorY = groundY(root) + 0.08
	local floor = newAnchor(CFrame.identity)
	local air = newAnchor(CFrame.new(root.Position)) -- sem rotacao: posicoes locais = mundo menos a origem
	local origin = root.Position

	local rings = {}
	for i, r in RINGS do
		rings[i] = newArc(floor, 8, false)
		dimArc(rings[i], r[6])
	end
	local strokes = {}
	for i, s in STROKES do
		strokes[i] = { part = Energia.peca(air, "arco", s[1]), turn = rnd(0, FULL), tilt = CFrame.Angles(rnd(-0.07, 0.07), 0, rnd(-0.07, 0.07)) }
	end

	-- energia enrolada na lamina
	local wrap = { Energia.peca(air, "tubo", "tubo_sombra"), Energia.peca(air, "tubo", "tubo_eclipse"), Energia.peca(air, "tubo", "tubo_eclipse") }
	local wrapSize = { 1.5, 1.15, 0.7 }
	local crawl = { Energia.raio(air, "eclipse"), Energia.raio(air, "sombra"), Energia.raio(air, "eclipse") }
	local crawlAt = {}
	local flare = Energia.peca(air, "plano", "estrela_eclipse")
	local glow = { newStreak(air, VIOLET), newStreak(air, MAGENTA), newStreak(air, PINK) }
	local glowWidth, glowAlpha = { 3, 1.8, 0.5 }, { 0.12, 0.22, 0.6 }

	local pillars = {}
	for i = 1, 12 do
		local color = ({ WHITE, MAGENTA, VIOLET, PINK })[(i - 1) % 4 + 1]
		pillars[i] = { s = newStreak(air, color, if color == WHITE then MAGENTA else color), angle = rnd(0, FULL), radius = rnd(1.8, 6), phase = rnd(0, 1), height = rnd(3, 8), width = rnd(0.04, 0.16) }
	end
	local gather = {}
	for i = 1, 18 do
		gather[i] = { s = newStreak(air, PINK, if i % 2 == 0 then MAGENTA else VIOLET), dir = random:NextUnitVector(), phase = rnd(0, 1), reach = rnd(3.5, 6), width = rnd(0.04, 0.1) }
	end
	local bolts, goals = {}, {}
	for i, palette in { "eclipse", "sombra", "eclipse", "eclipse", "sombra" } do
		bolts[i] = Energia.raio(air, palette)
	end
	local rocks = {}
	for i = 1, 9 do
		rocks[i] = { part = rock(air), angle = rnd(0, FULL), radius = rnd(2.5, 6), rise = rnd(1.5, 4.5), delay = rnd(0, 0.4), spin = random:NextUnitVector() * 4 }
	end
	local light = newLight(air, MAGENTA, 24)
	floor.Parent, air.Parent = workspace, workspace

	local stoppedAt: number? = nil
	local nextJitter = 0
	animate(duration + 0.16, function(t)
		local x = math.min(t / duration, 1)
		local level = smooth(t / 0.18) * (1 - smooth((t - duration) / 0.15))
		if stoppedAt then
			level *= 1 - smooth((t - stoppedAt) / 0.15)
		elseif not root.Parent or not sword.Parent then
			stoppedAt = t
		end
		local center = root.Position
		-- os aneis chegam abertos, giram e se fecham no instante do disparo
		local ground = CFrame.new(center.X, floorY, center.Z)
		floor.CFrame = ground * CFrame.Angles(-math.pi / 2, 0, 0)
		local size = (1.7 - 0.7 * easeOut(t / 0.35)) * (1 - 0.55 * smooth((x - 0.82) / 0.18))
		for i, r in RINGS do
			local turn = i * 1.3 + FULL * r[4] * t * (1 + 1.2 * x)
			setArc(rings[i], r[1] * size, turn, turn + FULL * r[5], function(f: number)
				return r[2] * (0.12 + 0.88 * math.sin(f ^ 1.5 * math.pi))
			end, function(f: number)
				return r[3] * level * smooth(f / 0.5) * smooth((1 - f) / 0.15)
			end)
		end
		for i, s in STROKES do
			local wide = s[2] * 2 * size
			show(strokes[i].part, ground * strokes[i].tilt * CFrame.new(0, wide * 0.12, 0) * CFrame.Angles(0, strokes[i].turn - FULL * s[3] * t * (1 + x), 0), Vector3.new(wide, wide * 0.5, wide), s[4] * level)
		end

		local hilt = (sword.CFrame * CFrame.new(0, 0, -0.7))
		local blade = 5.4 * smooth(t / 0.3)
		for i, part in wrap do
			local wide = wrapSize[i] * (0.8 + 0.5 * x)
			show(part, hilt * CFrame.new(0, 0, -blade / 2 + 0.3) * CFrame.Angles(0, 0, t * 9 + i * 2), Vector3.new(wide, wide, math.max(0.1, blade)), (if i == 1 then 0.75 else 0.95) * level)
		end
		for i, s in glow do
			s.a.Position, s.b.Position = hilt.Position - origin, hilt * Vector3.new(0, 0, -blade - 0.4) - origin
			s.beam.Width0, s.beam.Width1 = glowWidth[i] * (0.5 + 0.5 * x), glowWidth[i] * 0.25
			fadeTo(s.beam, glowAlpha[i] * level, glowAlpha[i] * level * 0.4)
		end
		local tip = hilt * Vector3.new(0, 0, -blade)
		face(flare, tip, (1.5 + 5 * smooth((x - 0.35) / 0.65)) * (0.85 + 0.15 * math.sin(t * 60)), t * 1.5, level * smooth((x - 0.2) / 0.3))

		local base = Vector3.new(center.X, floorY, center.Z)
		for _, p in pillars do
			local u = (t * 2.3 + p.phase) % 1
			local foot = base - origin + Vector3.new(math.cos(p.angle), 0, math.sin(p.angle)) * p.radius * size
			p.s.a.Position = foot + Vector3.new(0, p.height * smooth(u) * 0.8, 0)
			p.s.b.Position = foot + Vector3.new(0, p.height * easeOut(u), 0)
			p.s.beam.Width0, p.s.beam.Width1 = p.width * (1 - u), 0
			fadeTo(p.s.beam, 0.9 * level * (1 - smooth(u)), 0.2 * level * (1 - u))
		end
		local core = hilt * Vector3.new(0, 0, -1.5)
		for _, g in gather do
			local u = (t * 2.6 + g.phase) % 1
			g.s.a.Position = core - origin + g.dir * g.reach * (1 - easeOut(u) * 0.97)
			g.s.b.Position = core - origin + g.dir * g.reach * (1 - u * 0.6)
			g.s.beam.Width0, g.s.beam.Width1 = g.width, 0
			fadeTo(g.s.beam, 0.85 * level * smooth(u / 0.25) * (1 - smooth((u - 0.7) / 0.3)), 0)
		end
		if t >= nextJitter then
			nextJitter = t + FLICKER
			for i = 1, 5 do
				local angle, radius = rnd(0, FULL), rnd(2.5, 6)
				goals[i] = Vector3.new(math.cos(angle) * radius, rnd(0, 1), math.sin(angle) * radius)
			end
			for i = 1, 3 do
				crawlAt[i] = { rnd(-0.3, 0.25), rnd(0.75, 1.15) }
			end
		end
		for i = 1, 5 do
			Energia.esticar(bolts[i], core, base + goals[i], 2.6, level * smooth((x - 0.15) / 0.25))
		end
		for i = 1, 3 do
			Energia.esticar(crawl[i], hilt * Vector3.new(0, 0, -blade * crawlAt[i][1]), hilt * Vector3.new(0, 0, -blade * crawlAt[i][2]), 2.4 + 1.2 * x, level)
		end
		for _, r in rocks do
			local u = math.max(0, t - r.delay)
			local lift = r.rise * smooth(u / 0.7)
			r.part.CFrame = CFrame.new(Vector3.new(center.X + math.cos(r.angle) * r.radius, floorY - 0.3 + lift, center.Z + math.sin(r.angle) * r.radius))
				* CFrame.Angles(r.spin.X * u, r.spin.Y * u, r.spin.Z * u)
			r.part.Transparency = 1 - level
		end
		light.Brightness = 1.6 * level * (0.4 + 0.6 * x)
	end)
	Debris:AddItem(floor, duration + 0.3)
	Debris:AddItem(air, duration + 0.3)
	local start = os.clock()
	return function()
		stoppedAt = stoppedAt or os.clock() - start
	end
end

-- Quadro de impacto --------------------------------------------------------------

-- A cena escurece durante a carga, para a energia saltar. Dura ate o quadro de impacto.
function Eclipse.escurecer(duration: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local correction = Instance.new("ColorCorrectionEffect")
	correction.Parent = camera
	animate(duration, function(t)
		local level = smooth(t / 0.3)
		correction.Brightness, correction.Contrast, correction.Saturation = DARK_BRIGHTNESS * level, DARK_CONTRAST * level, -0.15 * level
	end)
	Debris:AddItem(correction, duration)
end

-- Os filtros de cor se somam e, passando de -1 de saturacao, as cores invertem. Por isso, durante o instante em
-- preto e branco, so o dele fica ligado.
local FLASH = 0.08
local muted: { [ColorCorrectionEffect]: boolean } = {}
local flashes = 0
local function onlyMine(camera: Camera, mine: Instance)
	flashes += 1
	for _, place in { camera :: Instance, game:GetService("Lighting") } do
		for _, other in place:GetChildren() do
			if other:IsA("ColorCorrectionEffect") and other ~= mine and other.Enabled then
				other.Enabled = false
				muted[other] = true
			end
		end
	end
	task.delay(FLASH, function()
		flashes -= 1
		if flashes == 0 then
			for other in muted do
				other.Enabled = true
			end
			table.clear(muted)
		end
	end)
end

-- Um unico instante em preto e branco; depois a cena segue escura, tingida, e clareia devagar.
-- breve = so o instante em preto e branco (para o meio de uma cena).
function Eclipse.quadroImpacto(breve: boolean?)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if breve then
		local flash = Instance.new("ColorCorrectionEffect")
		flash.Saturation, flash.Contrast, flash.Brightness = -1, 2, 0.15
		flash.Parent = camera
		onlyMine(camera, flash)
		task.delay(FLASH, flash.Destroy, flash)
		return
	end
	local correction, bloom = Instance.new("ColorCorrectionEffect"), Instance.new("BloomEffect")
	bloom.Size, bloom.Threshold, bloom.Intensity = 30, 0.9, 0
	correction.Parent, bloom.Parent = camera, camera
	onlyMine(camera, correction)
	animate(1.5, function(t)
		local tint = 1 - smooth((t - 0.45) / 1)
		if t < FLASH then
			correction.Saturation, correction.Contrast, correction.Brightness = -1, 2.5, -0.05
			correction.TintColor = WHITE
		else
			correction.Saturation, correction.Contrast = 0.1 * tint, DARK_CONTRAST * tint
			correction.Brightness = DARK_BRIGHTNESS * tint
			correction.TintColor = WHITE:Lerp(Color3.fromRGB(246, 232, 255), tint)
		end
		bloom.Intensity = 0.45 * tint
	end)
	Debris:AddItem(correction, 1.52)
	Debris:AddItem(bloom, 1.52)
end

-- Feixe ---------------------------------------------------------------------

-- brilho macio em volta e nucleo: largura, brilho, cor
local LAYERS = {
	{ 12.5, 0.03, VIOLET },
	{ 9.6, 0.06, VIOLET },
	{ 7, 0.1, MAGENTA },
	{ 2.4, 0.55, PINK },
	{ 1.1, 0.95, WHITE },
}
-- pedacos do feixe: inicio, fim, largura e brilho nas pontas
local PIECES = {
	{ 0, 3, 0.12, 0.6, 1, 1 },
	{ 3, 9, 0.6, 1, 1, 1 },
	{ 9, 20, 1, 0.9, 1, 0.75 },
	{ 20, LENGTH, 0.9, 0.1, 0.75, 0 },
}
-- tubos texturizados: textura, diametro, brilho, giro
local TUBES = {
	{ "tubo_sombra", 6.6, 0.85, 2 },
	{ "tubo_eclipse", 5.6, 0.95, -3 },
	{ "tubo_eclipse", 4.1, 0.98, 4 },
	{ "tubo_eclipse", 2.6, 0.98, -6 },
}

function Eclipse.feixe(root: BasePart)
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local origin = root.Position + look * 3 + Vector3.new(0, 0.4, 0)
	local frame = CFrame.lookAt(origin, origin + look)
	local floorY = groundY(root) - origin.Y + 0.1
	local anchor = newAnchor(frame) -- -Z segue o feixe

	local core = {}
	for i, layer in LAYERS do
		core[i] = {}
		for k in PIECES do
			core[i][k] = newStreak(anchor, layer[3])
		end
	end
	local tubes = {}
	for i, tube in TUBES do
		tubes[i] = Energia.peca(anchor, "tubo", tube[1])
	end

	-- pinceladas que correm em volta do feixe
	local strokes = {}
	for i = 1, 9 do
		strokes[i] = { part = Energia.peca(anchor, "arco", if i % 3 == 0 then "fita_sombra" else "fita_eclipse"), z = -1.5 - (i - 1) * 3.8, delay = (i - 1) * 0.02, turn = rnd(0, FULL), spin = if i % 2 == 0 then -7 else 7, wide = rnd(0.85, 1.2), tilt = CFrame.Angles(rnd(-0.35, 0.35), 0, rnd(-0.35, 0.35)) }
	end

	-- raios em tres trechos que se emendam ao longo do feixe
	local bolts, points = {}, {}
	for i, palette in { "eclipse", "sombra", "eclipse", "eclipse", "sombra" } do
		bolts[i] = { Energia.raio(anchor, palette), Energia.raio(anchor, palette), Energia.raio(anchor, palette) }
	end

	-- estouro na ponta da espada e no fim do feixe
	local splashes = {}
	for i, s in {
		{ "sombra", 0, 9, 0, 0.34 }, { "eclipse", 0, 8, 0, 0.3 },
		{ "sombra", -LENGTH * 0.8, 27, 0.07, 0.75 }, { "eclipse", -LENGTH * 0.8, 23, 0.07, 0.65 }, { "eclipse", -LENGTH * 0.8, 13, 0.12, 0.6 },
	} do
		splashes[i] = { part = Energia.peca(anchor, "plano", "estouro_" .. s[1]), z = s[2] :: number, size = s[3] :: number, delay = s[4] :: number, life = s[5] :: number, roll = rnd(0, FULL) }
	end
	local burst = {}
	for i = 1, 30 do
		local color = ({ WHITE, MAGENTA, VIOLET })[(i - 1) % 3 + 1]
		local angle, spread = rnd(0, FULL), rnd(0.35, 1.25)
		burst[i] = {
			s = newStreak(anchor, color, if color == WHITE then MAGENTA else color),
			from = Vector3.new(0, 0, -LENGTH * rnd(0.72, 0.9)),
			dir = Vector3.new(math.cos(angle) * math.sin(spread), math.abs(math.sin(angle)) * math.sin(spread) - 0.1, -math.cos(spread)),
			reach = rnd(9, 22),
			width = rnd(0.1, 0.4),
			delay = rnd(0.06, 0.14),
			life = rnd(0.55, 0.95),
		}
	end

	-- farpas finas que escapam do feixe para a frente
	local barbs = {}
	for i = 1, 30 do
		local color = ({ MAGENTA, WHITE, VIOLET, PINK })[(i - 1) % 4 + 1]
		local angle = rnd(0, FULL)
		barbs[i] = { s = newStreak(anchor, color, if color == WHITE then PINK else color), out = Vector3.new(math.cos(angle), math.sin(angle), 0), z = rnd(1, LENGTH - 8), phase = rnd(0, 1), length = rnd(3, 8), lean = rnd(0.2, 0.5), width = rnd(0.08, 0.3) }
	end

	-- energia que fica no ar e se desfaz
	local wisps = {}
	for i = 1, 9 do
		local angle = rnd(0, FULL)
		wisps[i] = { bolt = Energia.raio(anchor, if i % 3 == 0 then "sombra" else "eclipse"), at = Vector3.new(math.cos(angle) * rnd(0.6, 2.6), math.sin(angle) * rnd(0.6, 2), -rnd(1, LENGTH - 6)), drift = Vector3.new(math.cos(angle) * 1.6, rnd(0.6, 2.6), -rnd(2, 6)), length = rnd(4, 9), life = rnd(0.9, 1.5) }
	end

	-- rachaduras acesas no chao
	local cracks = {}
	for i = 1, 4 do
		local side = if i % 2 == 0 then 1 else -1
		local list, parts = {}, {}
		for k = 0, 3 do
			list[k + 1] = frame * Vector3.new(side * (if i <= 2 then 0.8 else 2.8) + rnd(-0.9, 0.9), floorY + i * 0.015, -k / 3 * (LENGTH - 3) + rnd(-1, 1))
		end
		for k = 1, 3 do
			parts[k] = Energia.raio(anchor, if i <= 2 then "eclipse" else "sombra")
		end
		cracks[i] = { parts = parts, points = list }
	end

	local rocks = {}
	for i = 1, 20 do
		local side = if i % 2 == 0 then 1 else -1
		local z = -rnd(1, LENGTH - 4)
		rocks[i] = { part = rock(anchor), from = Vector3.new(side * rnd(1, 2.4), floorY, z), speed = Vector3.new(side * rnd(4, 11), rnd(13, 24), -rnd(2, 12)), delay = -z / 36 * 0.1, spin = random:NextUnitVector() * 9 }
	end

	local dustBox = newAnchor(frame * CFrame.new(0, floorY + 0.3, -LENGTH / 2))
	dustBox.Size = Vector3.new(4, 0.3, LENGTH - 2)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(190, 120, 190), Color3.fromRGB(70, 60, 84))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.3, 0.78), NumberSequenceKeypoint.new(1, 1) })
	dust.Size, dust.Lifetime = NumberSequence.new(1.4, 5), NumberRange.new(0.8, 1.6)
	dust.Speed, dust.Drag, dust.SpreadAngle = NumberRange.new(3, 9), 3, Vector2.new(70, 70)
	dust.Rotation, dust.RotSpeed, dust.Enabled = NumberRange.new(0, 360), NumberRange.new(-40, 40), false
	dust.Parent = dustBox

	local near, far = newLight(anchor, MAGENTA, 20), newLight(dustBox, RED, 26)
	anchor.Parent, dustBox.Parent = workspace, workspace
	dust:Emit(46)

	local nextJitter = 0
	animate(1.9, function(t)
		-- o feixe abre de uma vez, pulsa e afina ate sumir
		local front = LENGTH * easeOut(t / 0.11)
		local swell = if t < 0.09 then 0.3 + 1.05 * t / 0.09 else 1 + 0.35 * (1 - smooth((t - 0.09) / 0.16))
		local close = 1 - smooth((t - 0.5) / 0.7)
		local pulse = 1 + 0.07 * math.sin(t * 70)
		-- o brilho liso some antes dos fios: no fim sobra so a energia com detalhe
		local glow = 1 - smooth((t - 0.2) / 0.4)
		for i, layer in LAYERS do
			for k, piece in PIECES do
				local s = core[i][k]
				s.a.Position = Vector3.new(0, 0, -math.min(piece[1], front))
				s.b.Position = Vector3.new(0, 0, -math.min(piece[2], front))
				local width = layer[1] * swell * pulse * (0.3 + 0.7 * glow)
				s.beam.Width0, s.beam.Width1 = width * piece[3], width * piece[4]
				local alpha = layer[2] * glow
				fadeTo(s.beam, alpha * piece[5], alpha * piece[6])
			end
		end
		for i, tube in TUBES do
			-- cada camada se desfaz num momento, de fora para dentro
			local fade = 1 - smooth((t - 0.42 - i * 0.07) / 0.5)
			local wide = tube[2] * swell * (0.35 + 0.65 * close) * (1 + 0.05 * math.sin(t * 55 + i * 2))
			show(tubes[i], frame * CFrame.new(0, 0, -front / 2) * CFrame.Angles(0, 0, tube[4] * t + i), Vector3.new(wide, wide, math.max(0.1, front)), tube[3] * fade)
		end

		for _, b in barbs do
			local u = (t * 3.2 + b.phase) % 1
			local from = b.out * math.min(1.9, b.z * 0.4) * close - Vector3.new(0, 0, b.z + 5 * u)
			local reach = b.length * easeOut(u)
			b.s.a.Position = from
			b.s.b.Position = from + b.out * reach * b.lean - Vector3.new(0, 0, reach)
			b.s.beam.Width0, b.s.beam.Width1 = b.width * (1 - u) * close, 0
			fadeTo(b.s.beam, if b.z < front then 0.9 * close * (1 - smooth(u)) else 0, 0)
		end

		for _, r in strokes do
			local u = math.clamp((t - r.delay) / 0.85, 0, 1)
			local wide = (5.5 + 7.5 * easeOut(u)) * r.wide
			local fade = (if t < r.delay then 0 else 1) * (1 - smooth(u))
			show(r.part, frame * CFrame.new(0, 0, r.z - 5 * easeOut(u)) * r.tilt * CFrame.Angles(math.pi / 2, r.turn + r.spin * easeOut(u), 0), Vector3.new(wide, wide * 0.8, wide), fade)
		end

		if t >= nextJitter then
			nextJitter = t + FLICKER
			for i in bolts do
				local angle, list = rnd(0, FULL), {}
				for k = 0, 3 do
					angle += rnd(-1, 1.3)
					local radius = if k == 0 then 0.2 else rnd(1.4, 3.4)
					list[k + 1] = Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, -k / 3 * LENGTH)
				end
				points[i] = list
			end
		end
		for i, chain in bolts do
			for k, bolt in chain do
				local reached = -points[i][k + 1].Z <= front + 0.1
				Energia.esticar(bolt, frame * points[i][k], frame * points[i][k + 1], 4.6, if reached then close else 0)
			end
		end

		for _, s in splashes do
			local u = math.clamp((t - s.delay) / s.life, 0, 1)
			face(s.part, frame * Vector3.new(0, 0, s.z), s.size * (0.35 + 0.65 * easeOut(u * 1.3)), s.roll + 0.25 * u, if t < s.delay then 0 else 1 - smooth((u - 0.25) / 0.75))
		end
		for _, b in burst do
			local u = math.clamp((t - b.delay) / b.life, 0, 1)
			local out = easeOut(u)
			b.s.a.Position = b.from + b.dir * b.reach * out * smooth(u) * 0.9
			b.s.b.Position = b.from + b.dir * b.reach * out
			b.s.beam.Width0, b.s.beam.Width1 = b.width * (1 - smooth(u)), 0
			local shown = if t < b.delay then 0 else 1 - smooth((u - 0.35) / 0.65)
			fadeTo(b.s.beam, 0.95 * shown, 0.5 * shown)
		end

		for _, w in wisps do
			local u = math.clamp((t - 0.35) / w.life, 0, 1)
			local at = w.at + w.drift * easeOut(u)
			Energia.esticar(w.bolt, frame * at, frame * (at - Vector3.new(0, 0, w.length)), 2.6 * (1 - 0.5 * u), 0.9 * smooth((t - 0.3) / 0.2) * (1 - smooth(u)))
		end

		local heat = smooth(t / 0.1) * (1 - smooth((t - 0.5) / 1.35))
		for _, c in cracks do
			for k, bolt in c.parts do
				Energia.esticar(bolt, c.points[k], c.points[k + 1], 3.4, heat * smooth((front - (k - 1) * LENGTH / 3) / 6), Vector3.yAxis)
			end
		end
		for _, r in rocks do
			local u = math.max(0, t - r.delay)
			local at = r.from + r.speed * u - Vector3.new(0, 26 * u * u, 0)
			r.part.CFrame = frame * CFrame.new(at.X, math.max(at.Y, floorY), at.Z) * CFrame.Angles(r.spin.X * u, r.spin.Y * u, r.spin.Z * u)
			r.part.Transparency = if t < r.delay then 1 else smooth((t - 1.1) / 0.7)
		end
		near.Brightness, far.Brightness = 1 * close, 0.8 * close
	end)
	Debris:AddItem(anchor, 2)
	Debris:AddItem(dustBox, 2.2)
end

return Eclipse
