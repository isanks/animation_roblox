--!strict
-- Efeitos do personagem, todos feitos com Beams e particulas: onda de choque do dash e arcos da espada.
-- Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local Efeitos = {}

local WHITE = Color3.new(1, 1, 1)
local COOL = Color3.fromRGB(205, 220, 250)

local function newAnchor(cframe: CFrame): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = "Efeito", Vector3.one * 0.1, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CFrame = cframe
	return p
end

type Arc = { a: { Attachment }, b: { Attachment }, beams: { Beam } }

-- Arco no plano XY da ancora, dividido em pedacos para ficar redondo.
local function newArc(anchor: Part, pieces: number, facing: boolean): Arc
	local arc: Arc = { a = {}, b = {}, beams = {} }
	for i = 1, pieces do
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = anchor, anchor
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera, beam.Segments = facing, 14
		beam.LightEmission, beam.LightInfluence = 0.75, 0
		beam.Color = ColorSequence.new(WHITE)
		beam.Parent = anchor
		arc.a[i], arc.b[i], arc.beams[i] = a, b, beam
	end
	return arc
end

-- width(f) e alpha(f) recebem a posicao no arco: 0 = cauda, 1 = ponta.
local function setArc(arc: Arc, radius: number, from: number, to: number, width: (number) -> number, alpha: (number) -> number)
	local n = #arc.beams
	local delta = (to - from) / n
	local curve = 4 / 3 * math.tan(delta / 4) * radius
	local function place(att: Attachment, angle: number)
		local c, s = math.cos(angle), math.sin(angle)
		att.CFrame = CFrame.fromMatrix(Vector3.new(c, s, 0) * radius, Vector3.new(-s, c, 0), Vector3.new(-c, -s, 0))
	end
	for i, beam in arc.beams do
		place(arc.a[i], from + delta * (i - 1))
		place(arc.b[i], from + delta * i)
		local f0, f1 = (i - 1) / n, i / n
		beam.CurveSize0, beam.CurveSize1 = curve, curve
		beam.Width0, beam.Width1 = width(f0), width(f1)
		beam.Transparency = NumberSequence.new(1 - math.clamp(alpha(f0), 0, 1), 1 - math.clamp(alpha(f1), 0, 1))
	end
end

local function animate(duration: number, step: (number, number) -> ())
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		local t = os.clock() - start
		if t >= duration then
			connection:Disconnect()
		else
			step(t, t / duration)
		end
	end)
	step(0, 0)
end

local function easeOut(x: number): number
	return 1 - (1 - math.clamp(x, 0, 1)) ^ 3
end

-- Some devagar no comeco e no fim, sem corte seco.
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Liga e desliga os rastros do dash aos poucos: a opacidade e a largura descem ate zero.
export type Rastros = { ligar: () -> (), soltar: () -> () }
function Efeitos.rastros(character: Model): Rastros
	local trails = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Trail") and d.Name == "RastroDash" then
			table.insert(trails, { trail = d, transparency = d.Transparency, width = d.WidthScale })
		end
	end
	local level, token = 0, 0
	local function apply()
		for _, item in trails do
			local alpha, width = {}, {}
			for i, k in item.transparency.Keypoints do
				alpha[i] = NumberSequenceKeypoint.new(k.Time, 1 - (1 - k.Value) * level)
			end
			for i, k in item.width.Keypoints do
				width[i] = NumberSequenceKeypoint.new(k.Time, k.Value * (0.25 + 0.75 * level))
			end
			item.trail.Transparency = NumberSequence.new(alpha)
			item.trail.WidthScale = NumberSequence.new(width)
		end
	end
	local function ramp(target: number, duration: number)
		token += 1
		local mine, from = token, level
		animate(duration, function(_, x)
			if token == mine then
				level = from + (target - from) * smooth(x)
				apply()
			end
		end)
		task.delay(duration, function()
			if token ~= mine then
				return
			end
			level = target
			apply()
			if target == 0 then
				for _, item in trails do
					item.trail.Enabled = false
					item.trail:Clear()
				end
			end
		end)
	end
	return {
		ligar = function()
			for _, item in trails do
				item.trail.Enabled = true
			end
			ramp(1, 0.07)
		end,
		soltar = function()
			ramp(0, 0.5)
		end,
	}
end

-- Onda de choque virada para `direction`: aro grosso, aros finos quebrados, raios e nevoa.
function Efeitos.onda(position: Vector3, direction: Vector3)
	local anchor = newAnchor(CFrame.lookAt(position, position + direction))
	-- camadas da mais larga e fraca para a mais fina e forte: a borda fica esfumada
	local layers = { { 1.7, 0.1 }, { 1.15, 0.14 }, { 0.7, 0.22 }, { 0.34, 0.45 }, { 0.12, 0.9 } }
	local bands = {}
	for i in layers do
		bands[i] = newArc(anchor, 8, true)
	end
	local inner, outer = newArc(anchor, 3, true), newArc(anchor, 3, true)
	local turn = math.random() * math.pi * 2

	local spikes = {}
	for i = 1, 34 do
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = anchor, anchor
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera, beam.Segments, beam.LightEmission, beam.LightInfluence = true, 1, 0.75, 0
		beam.Width0, beam.Width1 = 0.04 + math.random() * 0.07, 0
		beam.Parent = anchor
		spikes[i] = { a = a, b = b, beam = beam, angle = (i + math.random() * 1.6) * math.pi / 17, length = 0.3 + math.random() ^ 2 * 1.7 }
	end

	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(COOL)
	mist.LightEmission, mist.LightInfluence = 0.35, 0
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.82),
		NumberSequenceKeypoint.new(0.4, 0.9),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Size = NumberSequence.new(1.5, 3.6)
	mist.Lifetime, mist.Speed = NumberRange.new(0.25, 0.45), NumberRange.new(10, 16)
	mist.SpreadAngle, mist.Drag = Vector2.new(180, 180), 5
	mist.Rotation, mist.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
	mist.Enabled = false
	mist.Parent = anchor
	anchor.Parent = workspace
	mist:Emit(14)

	local full = math.pi * 2
	local base = anchor.CFrame
	animate(0.55, function(_, x)
		local e = easeOut(x)
		-- acompanha um pouco o movimento e apaga antes de encostar na camera
		anchor.CFrame = base + direction * 7 * e
		local camera = workspace.CurrentCamera
		local depth = if camera then -camera.CFrame:PointToObjectSpace(anchor.Position).Z else 20
		local fade = (1 - smooth(x)) * smooth((depth - 3) / 6)
		local r = 1.2 + 3.8 * e
		-- um lado do aro brilha mais que o outro
		local function shine(f: number): number
			return 0.55 + 0.45 * math.cos(f * full)
		end
		for i, layer in layers do
			setArc(bands[i], r, turn, turn + full, function(f)
				return layer[1] * (0.35 + 0.65 * shine(f)) * (1 - 0.6 * smooth(x))
			end, function(f)
				return layer[2] * shine(f) * fade
			end)
		end
		setArc(inner, r * 0.62, turn + 2 + e, turn + 2 + e + math.pi * 1.1, function(f)
			return 0.16 * math.sin(f * math.pi) + 0.03
		end, function()
			return 0.85 * fade
		end)
		setArc(outer, r * 1.16, turn - 1 - e, turn - 1 - e + math.pi * 0.7, function(f)
			return 0.12 * math.sin(f * math.pi) + 0.02
		end, function()
			return 0.7 * fade
		end)
		for _, s in spikes do
			local dir = Vector3.new(math.cos(s.angle), math.sin(s.angle), 0)
			s.a.Position = dir * (r - 0.15)
			s.b.Position = dir * (r + s.length * (0.4 + e))
			s.beam.Transparency = NumberSequence.new(1 - 0.6 * fade * shine((s.angle - turn) / full), 1)
		end
	end)
	Debris:AddItem(anchor, 1)
end

-- Cortes: roll = inclinacao do plano; from/to = angulo (0 direita, 90 frente, 180 esquerda).
local CUTS = {
	{ roll = -6, from = -25, to = 205 },
	{ roll = 7, from = 205, to = -25 },
	{ roll = -36, from = -25, to = 200 },
	{ roll = 86, from = -45, to = 158 },
}
-- Fios do arco: raio, largura, brilho, atraso da cauda. Os dois primeiros sao o brilho esfumado.
local STRANDS = {
	{ 4.7, 1.9, 0.1, 0 },
	{ 4.7, 1.4, 0.2, 0 },
	{ 4.7, 0.8, 0.85, 0 },
	{ 5.35, 0.14, 0.9, 0.02 },
	{ 5.05, 0.1, 0.8, 0.035 },
	{ 4.0, 0.16, 0.75, 0.025 },
	{ 3.6, 0.08, 0.6, 0.045 },
}

-- cor do corte das armas escondidas, pelo atributo Estilo de quem ataca; as outras cortam em branco
local TINTS: { [string]: Color3 } = { Geada = Color3.fromRGB(112, 200, 255), Sentenca = Color3.fromRGB(255, 34, 52), Minguante = Color3.fromRGB(146, 70, 255), Atropos = Color3.fromRGB(255, 46, 142), Trovoada = Color3.fromRGB(255, 204, 36), MareAlta = Color3.fromRGB(56, 206, 206), Fogareu = Color3.fromRGB(255, 104, 30) }
-- index = numero da tabela acima ou um corte proprio, com `escala` para armas maiores e `tempo` para as voltas mais longas
function Efeitos.corte(root: BasePart, index: any)
	local cut: any = if type(index) == "table" then index else CUTS[index]
	local scale, pace = cut.escala or 1, cut.tempo or 0.16
	local late = pace - 0.16
	local plane = CFrame.new(0, 0.1, -0.5)
		* CFrame.Angles(0, 0, math.rad(cut.roll))
		* CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis)
	local anchor = newAnchor(root.CFrame * plane)
	local arcs = {}
	for i in STRANDS do
		arcs[i] = newArc(anchor, 12, false)
	end
	local halo = newArc(anchor, 3, false)
	local tint = TINTS[(root.Parent and root.Parent:GetAttribute("Estilo") or "") :: string]
	local Corte = require(script.Parent:WaitForChild("EfeitosCorte") :: ModuleScript) :: any -- so aqui: ele tambem usa este modulo
	local palette: string? = Corte.paleta(root.Parent)
	if tint then
		for i, arc in arcs do
			for _, beam in arc.beams do
				beam.Color = ColorSequence.new(if i <= 2 then tint elseif i == 3 then tint:Lerp(WHITE, 0.45) else WHITE)
				beam.Brightness = if i <= 2 then 2.4 else 1.4
			end
		end
	end
	anchor.Parent = workspace
	if tint then
		require(script.Parent:WaitForChild("EfeitosGelo") :: ModuleScript).corte(anchor, root, index, cut, tint ~= TINTS.Geada and tint or nil) -- so aqui: ele tambem usa este modulo
	end
	if palette then
		Corte.rasgo(anchor, cut, palette)
	end
	local glare = if palette then 0.45 else 1 -- com a meia-lua pintada, os fios de luz so a acompanham
	local from, to = math.rad(cut.from), math.rad(cut.to)
	animate(0.62 + late, function(t, x)
		anchor.CFrame = root.CFrame * plane
		-- varre rapido e continua deslizando devagar enquanto se dissolve
		local head = from + (to - from) * (0.88 * easeOut(t / pace) + 0.12 * x)
		local fade = 1 - smooth((t - 0.12 - late) / 0.48)
		for i, strand in STRANDS do
			local tail = from + (head - from) * 0.8 * smooth((t - 0.08 - late - strand[4]) / 0.5)
			setArc(arcs[i], (strand[1] + 0.5 * x) * scale, tail, head, function(f)
				-- lua crescente: zero nas duas pontas, mais cheia perto da frente
				return strand[2] * math.sin(math.clamp(f, 0, 1) ^ 1.7 * math.pi) * (0.15 + 0.85 * fade)
			end, function(f)
				return strand[3] * (if i <= 3 then glare else 1) * fade * smooth(f / 0.55) * smooth((1 - f) / 0.18)
			end)
		end
		setArc(halo, 3.2 + 2.6 * easeOut(x), head, head + math.pi * 1.5, function()
			return 0.05
		end, function()
			return 0.22 * (1 - smooth(x * 1.4))
		end)
	end)
	Debris:AddItem(anchor, 0.8 + late)
end

-- pecas usadas tambem por EfeitosEclipse
Efeitos.util = { newAnchor = newAnchor, newArc = newArc, setArc = setArc, animate = animate, easeOut = easeOut, smooth = smooth }

return Efeitos
