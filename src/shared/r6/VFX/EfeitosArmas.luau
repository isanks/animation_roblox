--!strict
-- VFX da lanca, do machado e dos cajados: estocada, orbe, pancada no chao e as skills Perfurar, Terremoto e Meteoro.
-- Armas.golpe(root, visual) escolhe o efeito de um golpe do combo (ver `visual` no modulo Armas).
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mira = require(ReplicatedStorage:WaitForChild("Mira") :: ModuleScript) :: any
local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Efeitos = require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any
local Pedras = require(script.Parent:WaitForChild("Pedras") :: ModuleScript) :: any
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local base = Efeitos.util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face, fadeTo = util.rnd, util.show, util.face, util.fadeTo

local Ataques = {}

local WHITE = Color3.new(1, 1, 1)
local COLORS: { [string]: Color3 } = {
	lamina = Color3.fromRGB(80, 205, 255), selo = Color3.fromRGB(255, 180, 60), ruina = Color3.fromRGB(255, 60, 60), brasa = Color3.fromRGB(255, 100, 34),
	fio = Color3.fromRGB(255, 56, 146), vortice = Color3.fromRGB(170, 110, 255), alma = Color3.fromRGB(90, 255, 150), astral = Color3.fromRGB(255, 205, 100),
	trovao = Color3.fromRGB(255, 212, 44), mare = Color3.fromRGB(64, 218, 214),
}
-- Armas que trocam a cor das habilidades da familia pela propria: rubi na Lua de Rubi, dourado no Astral, violeta na Minguante, rosa na Atropos, amarelo na Trovoada, agua na Mare Alta
local TONES: { [string]: { [string]: string } } = { Cajado = { lamina = "ruina" }, Astral = { lamina = "astral" }, Minguante = { selo = "vortice" }, Trovoada = { selo = "trovao" }, MareAlta = { lamina = "mare" }, Atropos = { selo = "fio", lamina = "fio", vortice = "fio" } }
-- owner = personagem ou o nome da arma
local function tone(owner: any, palette: string): string
	local style = if typeof(owner) == "Instance" then owner:GetAttribute("Estilo") else owner
	local own = TONES[if type(style) == "string" then style else ""]
	return own and own[palette] or palette
end
-- Paleta e tres cores (clara, viva e escura) de uma habilidade na cor da arma; sem troca, devolve as da propria habilidade.
function Ataques.tinta(owner: any, palette: string, light: Color3, vivid: Color3, dark: Color3): (string, Color3, Color3, Color3)
	local own = tone(owner, palette)
	if own == palette then
		return palette, light, vivid, dark
	end
	local color = COLORS[own]
	return own, color:Lerp(WHITE, 0.6), color, color:Lerp(Color3.new(), 0.3)
end
-- a alma sai da gaiola do Lanterna e volta depois de `duration`
local function freeSoul(character: Instance?, duration: number)
	local weapon = character and character:FindFirstChild("Espada")
	for _, part in if weapon then weapon:GetChildren() else {} do
		if part.Name == "Alma" and part:IsA("BasePart") then
			animate(duration + 0.3, function(t)
				part.Transparency = 1 - smooth((t - duration) / 0.3)
			end)
		end
	end
end
Ataques.soltarAlma, Ataques.tom, Ataques.CORES = freeSoul, tone, COLORS
local random = Random.new()

local function ahead(root: BasePart): CFrame
	return CFrame.lookAt(root.Position, root.Position + root.CFrame.LookVector * Vector3.new(1, 0, 1))
end

-- Faiscas a partir de `center` (mundo). Devolve a funcao que as move.
local function burst(anchor: Part, count: number, color: Color3, reach: number, up: number)
	local list = {}
	for i = 1, count do
		local dir = (random:NextUnitVector() + Vector3.yAxis * up).Unit
		list[i] = { s = util.newStreak(anchor, if i % 3 == 0 then WHITE else color, color), dir = dir, reach = rnd(0.4, 1) * reach, width = rnd(0.07, 0.24), life = rnd(0.25, 0.55) }
	end
	return function(center: Vector3, t: number)
		for _, p in list do
			local u = math.clamp(t / p.life, 0, 1)
			local out = easeOut(u)
			p.s.a.WorldPosition, p.s.b.WorldPosition = center + p.dir * p.reach * out * smooth(u) * 0.9, center + p.dir * p.reach * out
			p.s.beam.Width0, p.s.beam.Width1 = p.width * (1 - u), 0
			local shown = if t < 0 then 0 else 1 - smooth((u - 0.3) / 0.7)
			fadeTo(p.s.beam, 0.95 * shown, 0.35 * shown)
		end
	end
end

-- Riscos finos que correm pela linha da lanca e um anel de ar na ponta. power > 1 = Perfurar.
function Ataques.estocada(root: BasePart, reach: number, power: number?)
	local size = power or 1
	local frame = ahead(root) * CFrame.new(0.4, 0.3, 0)
	local anchor = newAnchor(frame)
	local lines = {}
	for i = 1, 12 * size do
		local angle = rnd(0, math.pi * 2)
		lines[i] = { s = util.newStreak(anchor, if i % 3 == 0 then WHITE else Color3.fromRGB(190, 225, 255), COLORS.lamina), off = Vector3.new(math.cos(angle), math.sin(angle), 0) * rnd(0, 0.8) * size, from = rnd(0, 4), width = rnd(0.06, 0.24) * size, late = rnd(0, 0.05) }
	end
	local cores = { Energia.peca(anchor, "tubo", "tubo_sombra"), Energia.peca(anchor, "tubo", "tubo_lamina"), Energia.peca(anchor, "tubo", "tubo_lamina") }
	local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any
	local spike = Energia.peca(anchor, "plano", "risco_lamina")
	local flare = Energia.peca(anchor, "plano", "estrela_lamina")
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local sparkle = burst(anchor, 10 * size, COLORS.lamina, 4 * size, 0)
	anchor.Parent = workspace
	local tip = frame * Vector3.new(0, 0, -reach)
	animate(0.3 + 0.2 * size, function(t, x)
		local head = reach * easeOut(t / 0.12)
		local tail = reach * 0.9 * smooth((t - 0.06) / (0.2 + 0.1 * size))
		local fade = 1 - smooth((x - 0.25) / 0.75)
		for _, l in lines do
			local h = math.max(l.from, head - l.late * 40)
			l.s.a.Position, l.s.b.Position = l.off + Vector3.new(0, 0, -math.min(h, l.from + tail)), l.off * 0.25 + Vector3.new(0, 0, -h)
			l.s.beam.Width0, l.s.beam.Width1 = 0, l.width * (1 - 0.7 * x)
			fadeTo(l.s.beam, 0, 0.9 * fade)
		end
		local length = math.max(0.1, head - tail)
		Corte.agulha(spike, frame * Vector3.new(0, 0, -tail * 0.9), frame * Vector3.new(0, 0, -head * 1.12), 2.4 * size * (1 - smooth(x)) + 0.05, 0.95 * fade)
		for i, core in cores do
			local wide = ({ 1.5, 1.1, 0.6 })[i] * size * (1 - 0.5 * x)
			show(core, frame * CFrame.new(0, 0, -(head + tail) / 2) * CFrame.Angles(0, 0, t * 20 + i), Vector3.new(wide, wide, length), 0.9 * fade)
		end
		face(flare, tip, 3.5 * size, t * 6, (if t < 0.07 then 0 else 1) * (1 - smooth((t - 0.1) / 0.18)))
		for i, ring in rings do
			local open = math.clamp((t - 0.05 * i) / 0.35, 0, 1)
			local wide = (1 + 3.2 * easeOut(open)) * size
			show(ring, frame * CFrame.new(0, 0, -reach * (1.05 - 0.35 * i)), Vector3.new(wide, wide, 0.05), if open <= 0 then 0 else 0.8 * (1 - smooth(open)))
		end
		sparkle(tip, t - 0.08)
	end)
	Debris:AddItem(anchor, 0.6 + 0.2 * size)
end

-- Pancada no chao: rachaduras, pedras, poeira e claroes. size = raio aproximado. As fortes partem o chao em lajes (Pedras.cratera).
function Ataques.pancada(at: Vector3, size: number, color: string)
	local anchor = newAnchor(CFrame.new(at))
	if size >= 5 then
		Pedras.cratera(at, size * 0.55, 0.35 + size * 0.04)
	end
	local cracks = {}
	for i = 1, 9 do
		local angle = (i + rnd(-0.3, 0.3)) / 9 * math.pi * 2
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local middle = at + dir * size * rnd(0.4, 0.55) + dir:Cross(Vector3.yAxis) * rnd(-0.8, 0.8)
		cracks[i] = { a = Energia.raio(anchor, if i % 3 == 0 then Energia.escura(color) else color), b = Energia.raio(anchor, color), middle = middle, tip = at + dir * size * rnd(0.8, 1.1) }
	end
	local splash, dark = Energia.peca(anchor, "plano", "estouro_" .. color), Energia.peca(anchor, "plano", "estouro_" .. Energia.escura(color))
	local rings = { Energia.peca(anchor, "plano", "anel_fumaca"), Energia.peca(anchor, "plano", "anel_fumaca") }
	local rocks = {}
	for i = 1, math.floor(8 + size) do
		local angle = rnd(0, math.pi * 2)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		rocks[i] = { part = util.rock(anchor), from = out * rnd(0.5, size * 0.6), speed = out * rnd(3, 9) + Vector3.yAxis * rnd(14, 26) * (0.6 + size / 24), spin = random:NextUnitVector() * 9 }
	end
	local sparkle = burst(anchor, math.floor(14 + size), COLORS[color], size * 0.8, 0.7)
	local light = util.newLight(anchor, COLORS[color], size * 1.6)
	anchor.Parent = workspace
	animate(1.1, function(t)
		local grow = easeOut(t / 0.16)
		local fade = 1 - smooth((t - 0.45) / 0.6)
		for _, c in cracks do
			Energia.esticar(c.a, at, at:Lerp(c.middle, grow), 2, fade, Vector3.yAxis)
			Energia.esticar(c.b, c.middle, c.middle:Lerp(c.tip, easeOut((t - 0.06) / 0.18)), 1.6, if t < 0.06 then 0 else fade, Vector3.yAxis)
		end
		local pop = 1 - smooth((t - 0.06) / 0.32)
		face(dark, at + Vector3.yAxis, size * (0.5 + 0.8 * grow), 0.4, 0.8 * pop)
		face(splash, at + Vector3.yAxis, size * (0.4 + 0.7 * grow), 1, pop)
		for i, ring in rings do
			local open = math.clamp((t - 0.07 * (i - 1)) / 0.8, 0, 1)
			local wide = size * (0.6 + 1.9 * easeOut(open)) * (1.1 - 0.15 * i)
			show(ring, CFrame.new(at + Vector3.yAxis * (0.15 + 0.5 * open)) * CFrame.Angles(math.pi / 2, 0, i * 2 + open), Vector3.new(wide, wide, 0.05), 0.85 * (1 - smooth(open)))
		end
		for _, r in rocks do
			local p = r.from + r.speed * t - Vector3.yAxis * 32 * t * t
			r.part.CFrame = CFrame.new(at + Vector3.new(p.X, math.max(p.Y, 0.1), p.Z)) * CFrame.Angles(r.spin.X * t, r.spin.Y * t, r.spin.Z * t)
			r.part.Transparency = smooth((t - 0.7) / 0.35)
		end
		sparkle(at, t)
		light.Brightness = 1 - smooth(t / 0.5)
	end)
	Debris:AddItem(anchor, 1.3)
end

-- Tiro do cajado: sai da ponta, persegue o alvo da mira e estoura nele no mesmo tempo que Combate (sem alvo, some no fim).
local ORB_REACH, ORB_SPEED = 48, 75
function Ataques.orbe(root: BasePart, palette: string, size: number)
	local color = COLORS[palette]
	local texture = if palette == "alma" then "alma" else palette
	local frame = ahead(root)
	local weapon = root.Parent and root.Parent:FindFirstChild("Espada")
	local from = if weapon and weapon:IsA("BasePart") then weapon.CFrame * Vector3.new(0, 0, -3) else frame * Vector3.new(0.5, 1, -2)
	local anchor = newAnchor(CFrame.new(from))
	local halo, core = Energia.peca(anchor, "plano", "estouro_" .. texture), Energia.peca(anchor, "plano", "estrela_" .. texture)
	local dark = Energia.peca(anchor, "plano", "estouro_sombra")
	local tail = { Energia.peca(anchor, "tubo", "tubo_" .. texture), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local ball = Instance.new("Part")
	ball.Shape, ball.Size, ball.Color, ball.Material = Enum.PartType.Ball, Vector3.one * 0.9 * size, color:Lerp(WHITE, 0.5), Enum.Material.Neon
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
	ball.Parent = anchor
	local stars = {} -- so no Astral: estrelinhas girando em volta
	for i = 1, if palette == "astral" then 5 else 0 do
		stars[i] = Energia.peca(anchor, "plano", "estrela_astral")
	end
	local sparkle = burst(anchor, math.floor(14 * size), color, 4.5 * size, 0.2)
	local light = util.newLight(anchor, color, 12 * size)
	anchor.Parent = workspace
	local body: BasePart? = Mira.alvo(root, ORB_REACH)
	local endAt = (if body then (body.Position - root.Position).Magnitude else ORB_REACH) / ORB_SPEED
	local goal = frame * Vector3.new(0, 0.3, -ORB_REACH)
	local bend = frame:VectorToWorldSpace(Vector3.new(rnd(-3, 3), rnd(0.5, 2.5), 0)) -- curva leve
	local function path(time: number): Vector3
		local u = math.clamp(time / endAt, 0, 1)
		return from:Lerp(goal, u) + bend * math.sin(u * math.pi)
	end
	animate(ORB_REACH / ORB_SPEED + 0.5, function(t)
		if body and body.Parent then
			goal = body.Position + Vector3.yAxis * 0.3
		end
		local at = path(t)
		local since = t - endAt
		local live = smooth(t / 0.05) * (if since < 0 then 1 else 0)
		local pulse = 1 + 0.15 * math.sin(t * 60)
		anchor.Position, ball.Position = at, at
		ball.Transparency = if live > 0 then 0 else 1
		local boom = if since < 0 then 0 else 1 - smooth(since / 0.35)
		face(dark, at, size * (if since < 0 then 3.2 else 3.5 + 5 * easeOut(since / 0.25)), t * 7, 0.7 * (live + (if body then boom else 0)))
		face(halo, at, size * (if since < 0 then 2.5 * pulse else 3 + 4 * easeOut(since / 0.25)), -t * 9, live + (if body then boom else 0))
		face(core, at, size * (if palette == "astral" then 4.2 else 2.8) * pulse, t * 4, live + 0.6 * boom)
		for i, star in stars do
			local a = i / #stars * math.pi * 2 + t * 13
			local out = size * (1.5 + 5 * (if since > 0 then easeOut(since / 0.35) else 0))
			face(star, at + frame:VectorToWorldSpace(Vector3.new(math.cos(a), math.sin(a), 0)) * out, size * 1.5, -t * 8, live + boom)
		end
		local back = at - path(math.max(0, t - 5 * size / ORB_SPEED))
		for i, part in tail do
			local wide = (1.3 + 0.5 * i) * size
			if back.Magnitude > 0.2 then
				show(part, CFrame.lookAt(at - back / 2, at) * CFrame.Angles(0, 0, t * 16 * (3 - 2 * i)), Vector3.new(wide, wide, back.Magnitude), 0.75 * live)
			end
		end
		sparkle(at, if body then since else -1)
		light.Brightness = 1.4 * math.max(live, boom)
	end)
	Debris:AddItem(anchor, ORB_REACH / ORB_SPEED + 0.6)
end

-- Fita pintada que corre junto com o arco do corte (mesmos angulos de Efeitos.corte), com uma sombra logo atras.
local HEAD = 4.4 -- angulo em que a fita da malha "arco" termina
function Ataques.fita(root: BasePart, cut: any, palette: string)
	local anchor = newAnchor(root.CFrame)
	local parts = { Energia.peca(anchor, "arco", "fita_" .. Energia.escura(palette)), Energia.peca(anchor, "arco", "fita_" .. palette), Energia.peca(anchor, "arco", "fita_" .. palette) }
	anchor.Parent = workspace
	local from, to, pace = math.rad(cut.from), math.rad(cut.to), cut.tempo or 0.16
	local left = to > from
	animate(pace + 0.3, function(t, x)
		local head = from + (to - from) * (0.9 * easeOut(t / pace) + 0.1 * x)
		local frame = root.CFrame * CFrame.new(0, 0.1, -0.5) * CFrame.Angles(0, 0, math.rad(cut.roll))
		local alpha = smooth(t / 0.05) * (1 - smooth((t - pace * 0.8) / (pace * 0.2 + 0.3)))
		for i, part in parts do
			local at = head + (if left then -0.14 else 0.14) * (i - 1)
			local turn = if left then CFrame.Angles(math.pi, HEAD - at, 0) else CFrame.Angles(0, HEAD + at, 0)
			local wide = (9.9 + 0.9 * x - 0.9 * i) * (cut.escala or 1)
			show(part, frame * turn, Vector3.new(wide, wide * (0.3 + 0.1 * i), wide), ({ 0.25, 0.4, 0.3 })[i] * alpha)
		end
	end)
	Debris:AddItem(anchor, pace + 0.4)
end

-- Tesoura: as duas laminas se juntam no mesmo ponto (em SHUT) e dali o corte segue reto para a frente
local SHUT = 0.08
function Ataques.mordida(root: BasePart, reach: number, palette: string)
	local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any -- so aqui: ele carrega depois deste
	Corte.fecha(function()
		return ahead(root)
	end, reach * 1.35, palette, 0.85, SHUT)
	local anchor = newAnchor(root.CFrame)
	local star, splash = Energia.peca(anchor, "plano", "estrela_" .. palette), Energia.peca(anchor, "plano", "estouro_" .. palette)
	local line = { Energia.peca(anchor, "tubo", "tubo_" .. palette), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local sparkle = burst(anchor, math.floor(8 + reach), COLORS[palette], reach * 0.8, 0.3)
	local light = util.newLight(anchor, COLORS[palette], 14)
	anchor.Parent = workspace
	animate(0.7, function(t)
		local since = t - SHUT
		local frame = ahead(root)
		local at = frame * Vector3.new(0, 0.1, -reach)
		anchor.Position = at
		local shown = if since < 0 then 0 else 1
		face(star, at, reach * easeOut(since / 0.07), 0.5 + since * 2, shown * (1 - smooth(since / 0.24)))
		face(splash, at, reach * (0.4 + 0.5 * easeOut(since / 0.15)), 1, 0.8 * shown * (1 - smooth(since / 0.3)))
		local long = reach * (0.5 + 1.1 * easeOut(since / 0.18))
		for i, part in line do
			local wide = (0.35 + 0.6 * i) * (1 - smooth(since / 0.4)) + 0.05
			show(part, frame * CFrame.new(0, 0.1, -reach * 0.5 - long / 2) * CFrame.Angles(0, 0, t * 16), Vector3.new(wide, wide, long), shown * (1 - 0.35 * (i - 1)) * (1 - smooth((since - 0.05) / 0.3)))
		end
		sparkle(at, since)
		light.Brightness = 1.2 * shown * (1 - smooth(since / 0.3))
	end)
	Debris:AddItem(anchor, 0.9)
end

function Ataques.golpe(root: BasePart, visual: any)
	if visual.corte then
		Efeitos.corte(root, visual.corte)
	end
	if visual.fita then
		Ataques.fita(root, visual.corte, visual.fita)
	end
	if visual.corte2 then
		Efeitos.corte(root, visual.corte2)
		if visual.fita then
			Ataques.fita(root, visual.corte2, visual.fita)
		end
	end
	if visual.mordida then
		Ataques.mordida(root, visual.mordida, visual.fita)
	end
	if visual.estocada then
		Ataques.estocada(root, visual.estocada)
	end
	if visual.batida then -- a onda que sai da cabeca do martelo
		local Trovao = require(script.Parent:WaitForChild("EfeitosTrovao") :: ModuleScript) :: any
		Trovao.batida(root, visual.batida)
	end
	if visual.agua then -- o que o tridente levanta
		local Tridente = require(script.Parent:WaitForChild("EfeitosTridente") :: ModuleScript) :: any
		Tridente.golpe(root, visual.agua)
	end
	if visual.brasas then -- o fogo do espadao de brasa
		local Fogareu = require(script.Parent:WaitForChild("EfeitosFogareu") :: ModuleScript) :: any
		Fogareu.golpe(root, visual.brasas)
	end
	if visual.luas then -- meias-luas que saem em roda (a foice)
		local Foice = require(script.Parent:WaitForChild("EfeitosFoice") :: ModuleScript) :: any
		Foice.roda(root, visual.luas)
	end
	if visual.orbe then
		Ataques.orbe(root, tone(root.Parent, visual.orbe), visual.tamanho)
		freeSoul(root.Parent, 0.2)
	end
	if visual.chao then
		task.delay(0.08, function()
			local at = ahead(root) * Vector3.new(0, 0, -5)
			Ataques.pancada(Vector3.new(at.X, util.groundY(root) + 0.1, at.Z), 5, tone(root.Parent, if type(visual.chao) == "string" then visual.chao else "selo"))
		end)
	end
end

-- Skills ----------------------------------------------------------------------

-- Carga comum: energia puxada para a ponta da arma. `tip` = distancia da mao ate a ponta. piece = outra peca que nao a
-- principal ("Esquerda" nas adagas).
function Ataques.carga(given: string, tip: number, piece: string?): (Model, number) -> (() -> ())
	return function(character, duration)
		local palette = tone(character, given)
		local main = character:FindFirstChild("Espada") :: BasePart
		local weapon = (if piece then main:FindFirstChild(piece) or main else main) :: BasePart
		local air = newAnchor(CFrame.identity)
		local color = COLORS[palette]
		local flare, halo = Energia.peca(air, "plano", "estrela_" .. palette), Energia.peca(air, "plano", "estouro_" .. palette)
		local wrap = { Energia.peca(air, "tubo", "tubo_" .. palette), Energia.peca(air, "tubo", "tubo_" .. Energia.escura(palette)) }
		local pulled = {}
		for i = 1, 22 do
			pulled[i] = { s = util.newStreak(air, if i % 3 == 0 then WHITE else color, color), dir = random:NextUnitVector(), phase = rnd(0, 1), reach = rnd(3, 7), width = rnd(0.05, 0.14) }
		end
		local light = util.newLight(air, color, 16)
		air.Parent = workspace
		local stoppedAt: number? = nil
		animate(duration + 0.15, function(t)
			local x = math.min(t / duration, 1)
			local level = smooth(t / 0.1) * (1 - smooth((t - duration) / 0.14))
			if stoppedAt then
				level *= 1 - smooth((t - stoppedAt) / 0.12)
			elseif not weapon.Parent then
				stoppedAt = t
			end
			local at = weapon.CFrame * Vector3.new(0, 0, -tip)
			air.Position = at
			face(halo, at, 1 + 2.6 * x, -t * 8, 0.9 * level)
			face(flare, at, 1.5 + 4 * x, t * 4, level)
			for i, part in wrap do
				local wide = 0.7 + 0.5 * i
				show(part, weapon.CFrame * CFrame.new(0, 0, -tip * 0.6) * CFrame.Angles(0, 0, t * 12 * (3 - 2 * i)), Vector3.new(wide, wide, tip * 0.9), 0.8 * level * x)
			end
			for _, p in pulled do
				local u = (t * 3 + p.phase) % 1
				p.s.a.Position, p.s.b.Position = p.dir * p.reach * (1 - easeOut(u)), p.dir * p.reach * (1 - u * 0.6)
				p.s.beam.Width0, p.s.beam.Width1 = p.width, 0
				fadeTo(p.s.beam, 0.85 * level * smooth(u / 0.25) * (1 - smooth((u - 0.7) / 0.3)), 0)
			end
			light.Brightness = 1.6 * level * x
		end)
		Debris:AddItem(air, duration + 0.3)
		local start = os.clock()
		return function()
			stoppedAt = stoppedAt or os.clock() - start
		end
	end
end

function Ataques.perfurar(root: BasePart)
	Ataques.estocada(root, 28, 2.4)
	Efeitos.onda(root.Position + root.CFrame.LookVector * 2, root.CFrame.LookVector)
end

function Ataques.terremoto(root: BasePart)
	local at = ahead(root) * Vector3.new(0, 0, -3)
	local center = Vector3.new(at.X, util.groundY(root) + 0.1, at.Z)
	local palette = tone(root.Parent, "selo")
	Ataques.pancada(center, 14, palette)
	for i = 1, 6 do
		task.delay(0.05 + 0.02 * i, function()
			local angle = i / 6 * math.pi * 2
			Ataques.pancada(center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 9, 4, palette)
		end)
	end
end

-- Bola que desce do ceu em FALL segundos sobre o alvo da mira; sem alvo, `METEOR_AT` studs a frente.
-- Os tres numeros sao iguais a `distancia`, `atraso` e `mira` em Combate.
local METEOR_AT, FALL, METEOR_REACH = 15, 0.35, 48
function Ataques.meteoro(root: BasePart)
	local target: BasePart? = Mira.alvo(root, METEOR_REACH)
	local ahead15 = ahead(root) * Vector3.new(0, 0, -METEOR_AT)
	local function ground(): Vector3
		if target and target.Parent then
			return Vector3.new(target.Position.X, util.groundY(target) + 0.1, target.Position.Z)
		end
		return Vector3.new(ahead15.X, util.groundY(root) + 0.1, ahead15.Z)
	end
	local center = ground()
	local from = center + Vector3.new(0, 46, 0) - root.CFrame.LookVector * 22
	local palette = tone(root.Parent, "lamina")
	local longest = if palette == "astral" then 38 else 20
	local anchor = newAnchor(CFrame.new(from))
	local halo, dark, star = Energia.peca(anchor, "plano", "estouro_" .. palette), Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estrela_" .. palette)
	local tail = { Energia.peca(anchor, "tubo", "tubo_" .. palette), Energia.peca(anchor, "tubo", "tubo_" .. palette), Energia.peca(anchor, "tubo", "tubo_sombra") }
	local light = util.newLight(anchor, COLORS[palette], 40)
	anchor.Parent = workspace
	animate(FALL + 0.15, function(t)
		local u = math.clamp(t / FALL, 0, 1)
		if u < 1 then
			center = ground()
		end
		local p = from:Lerp(center, u * u)
		local live = 1 - smooth((t - FALL) / 0.12)
		anchor.Position = p
		face(dark, p, 13, t * 9, 0.8 * live)
		face(halo, p, 9, -t * 11, live)
		face(star, p, 12, t * 5, live)
		local length = math.max(0.5, math.min((p - from).Magnitude, longest))
		local dir = (center - from).Unit
		for i, part in tail do
			local wide = 2 + 1.5 * i
			show(part, CFrame.lookAt(p - dir * length / 2, p) * CFrame.Angles(0, 0, t * 15 * (2 - i)), Vector3.new(wide, wide, length), 0.9 * live)
		end
		light.Brightness = 2 * live
	end)
	Debris:AddItem(anchor, FALL + 0.3)
	task.delay(FALL, function()
		Ataques.pancada(center, 12, palette)
	end)
end

-- Necromante ------------------------------------------------------------------

-- Coluna de alma por onde o esqueleto sai do chao.
function Ataques.surgir(root: BasePart, scale: number)
	local at = Vector3.new(root.Position.X, util.groundY(root) + 0.1, root.Position.Z)
	if math.abs(at.Y - root.Position.Y) > 12 * scale then
		at = root.Position + Vector3.new(0, 3 * scale, 0)
	end
	Ataques.pancada(at, 4 * scale, "alma")
	local anchor = newAnchor(CFrame.new(at))
	local column = { Energia.peca(anchor, "tubo", "tubo_sombra"), Energia.peca(anchor, "tubo", "tubo_alma"), Energia.peca(anchor, "tubo", "tubo_alma") }
	anchor.Parent = workspace
	animate(1, function(t, x)
		local tall = (2 + 6 * easeOut(t / 0.4)) * scale
		local fade = smooth(t / 0.1) * (1 - smooth((x - 0.35) / 0.65))
		for i, part in column do
			local wide = (5 - i) * scale * (1 - 0.35 * x)
			show(part, CFrame.new(at + Vector3.new(0, tall / 2, 0)) * CFrame.Angles(math.pi / 2, 0, t * 9 * (2 - i) + i), Vector3.new(wide, wide, tall), 0.75 * fade)
		end
	end)
	Debris:AddItem(anchor, 1.1)
end

-- A luz apaga primeiro e sobe; depois os ossos se soltam, caem e somem.
function Ataques.desfazer(model: Model, center: Vector3, scale: number)
	local anchor = newAnchor(CFrame.new(center))
	local bones = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Osso" then
			local copy = part:Clone()
			copy:ClearAllChildren()
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch = true, false, false, false
			copy.CFrame, copy.Parent = part.CFrame, anchor
			table.insert(bones, { part = copy, from = part.CFrame, base = part.Transparency, soul = part.Material == Enum.Material.Neon, speed = (part.Position - center) * 2.2 + random:NextUnitVector() * 4 + Vector3.yAxis * rnd(4, 11), spin = random:NextUnitVector() * 7 })
			part.Transparency = 1
		end
	end
	local floor = center.Y - ((model:GetAttribute("Altura") :: number?) or 3 * scale) + 0.2
	local dark, glow = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_alma")
	local sparkle = burst(anchor, 20, COLORS.alma, 5 * scale, 1.2)
	anchor.Parent = workspace
	animate(1.5, function(now)
		local t = math.max(0, now - 0.2)
		for _, b in bones do
			if b.soul then
				local x = now / 0.45
				b.part.CFrame = b.from + Vector3.yAxis * 2.6 * x * x * scale
				b.part.Transparency = 1 - (1 - b.base) * (1 - smooth(x))
				continue
			end
			local p = b.from.Position + b.speed * t - Vector3.yAxis * 40 * t * t
			b.part.CFrame = CFrame.new(p.X, math.max(p.Y, floor), p.Z) * CFrame.Angles(b.spin.X * t, b.spin.Y * t, b.spin.Z * t) * b.from.Rotation
			b.part.Transparency = 1 - (1 - b.base) * (1 - smooth((t - 0.6) / 0.6))
		end
		local pop = 1 - smooth(t / 0.5)
		face(dark, center, 6 * scale * (0.5 + easeOut(t / 0.4)), t * 2, 0.8 * pop)
		face(glow, center + Vector3.yAxis * 3 * t, 4.5 * scale * (0.5 + easeOut(t / 0.4)), -t * 3, pop)
		sparkle(center, t)
	end)
	Debris:AddItem(anchor, 1.7)
end

-- O Explosivo incha de luz antes de estourar.
function Ataques.pavio(root: BasePart, duration: number)
	local anchor = newAnchor(root.CFrame)
	local dark, glow, star = Energia.peca(anchor, "plano", "estouro_sombra"), Energia.peca(anchor, "plano", "estouro_alma"), Energia.peca(anchor, "plano", "estrela_alma")
	local light = util.newLight(anchor, COLORS.alma, 18)
	anchor.Parent = workspace
	animate(duration, function(t, x)
		local at = root.Position
		local blink = 0.65 + 0.35 * math.sin(t * t * 160)
		anchor.Position = at
		face(dark, at, 3 + 5 * x, t * 9, 0.7 * x)
		face(glow, at, 2 + 4 * x, -t * 12, blink)
		face(star, at, 2 + 7 * x, t * 6, blink * x)
		light.Brightness = 2 * blink * x
	end)
	Debris:AddItem(anchor, duration + 0.05)
end

-- Almas que giram em volta de quem usa e voam em curva ate o alvo. Os tempos sao os mesmos de Combate.
local SOULS, SOUL_FIRST, SOUL_STEP, SOUL_REACH = 5, 0.5, 0.12, 48
function Ataques.almas(root: BasePart)
	freeSoul(root.Parent, 1.3)
	local frame = ahead(root)
	local target: BasePart? = Mira.alvo(root, SOUL_REACH)
	local lost = frame * Vector3.new(0, 4, -22)
	local anchor = newAnchor(frame)
	local souls = {}
	for i = 1, SOULS do
		local angle = (i - 1) / (SOULS - 1) * math.pi
		souls[i] = {
			from = frame * Vector3.new(math.cos(angle) * 4, 1 + math.sin(angle) * 4, 1.5), side = frame * Vector3.new(math.cos(angle) * 15, 3 + math.sin(angle) * 11, -7),
			arrive = SOUL_FIRST + SOUL_STEP * i, phase = rnd(0, 6), sparkle = burst(anchor, 9, COLORS.alma, 4, 0.3),
			dark = Energia.peca(anchor, "plano", "estouro_sombra"), halo = Energia.peca(anchor, "plano", "estouro_alma"), star = Energia.peca(anchor, "plano", "estrela_alma"),
			tail = { Energia.raio(anchor, "alma"), Energia.raio(anchor, "sombra") },
		}
	end
	local light = util.newLight(anchor, COLORS.alma, 20)
	anchor.Parent = workspace
	local total = SOUL_FIRST + SOUL_STEP * SOULS + 0.45
	animate(total, function(t, x)
		local goal = if target and target.Parent then target.Position else lost
		for _, s in souls do
			local function at(time: number): Vector3
				local u = math.clamp((time - 0.12) / (s.arrive - 0.12), 0, 1) ^ 1.5
				return s.from:Lerp(s.side, u):Lerp(s.side:Lerp(goal, u), u) + Vector3.new(0, math.sin(time * 22 + s.phase) * 0.35 * (1 - u), 0)
			end
			local p, since = at(t), t - s.arrive
			local live = if since < 0 then smooth(t / 0.1) else 0
			local boom = if since < 0 then 0 else 1 - smooth(since / 0.35)
			local grow = if since < 0 then 0 else easeOut(since / 0.25)
			face(s.dark, p, 3.2 + 3 * grow, t * 7 + s.phase, 0.8 * (live + boom))
			face(s.halo, p, 2.2 + 3.2 * grow, -t * 9, live + boom)
			face(s.star, p, 2.4, t * 5, live)
			for i, part in s.tail do
				local back = at(math.max(t - 0.07 - 0.04 * i, 0))
				if (back - p).Magnitude > 0.1 then
					Energia.esticar(part, p, back, 1.5, 0.9 * live)
				end
			end
			s.sparkle(p, since)
		end
		light.Brightness = 1.2 * (1 - x)
	end)
	Debris:AddItem(anchor, total + 0.1)
end

function Ataques.chamado(root: BasePart)
	freeSoul(root.Parent, 0.9)
	local at = ahead(root) * Vector3.new(0.8, 0, -2.2)
	Ataques.pancada(Vector3.new(at.X, util.groundY(root) + 0.1, at.Z), 6, "alma")
end

return Ataques
