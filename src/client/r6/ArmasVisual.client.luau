--!strict
-- A arma viva: nucleo que pulsa, halo, particulas, pedras em orbita e um rastro quando a lamina corre.
-- Nas laminas a energia escorre do cabo para a ponta; nos cajados duas fitas de luz giram em volta da cabeca.
-- Vale para todos os jogadores. Guardada, a arma quase se apaga; ao sacar ou trocar, acende de uma vez.
-- Os pontos (Brilho, FioA, FioB) e as pecas "Nucleo", "Halo", "Pedra" e "Mandibula" vem do modulo ModelosArmas.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local Brasa = (require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosFogareu") :: ModuleScript) :: any).util

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local FAR = 90 -- alem disso, so as pedras giram
local SWING = 42 -- velocidade da ponta, em relacao ao corpo, que liga o rastro

-- sobe: aceleracao das faiscas; nevoa: cor da fumaca, se houver
-- quente: a cor do nucleo com o calor no maximo (atributo Calor); a lamina tambem pega fogo e risca o chao
type Style = { cor: Color3, paleta: string, halo: number, taxa: number, tamanho: number, sobe: number, nevoa: Color3?, ritmo: number, giro: number?, quente: Color3? }
local STYLES: { [string]: Style } = {
	Espada = { cor = rgb(124, 108, 255), paleta = "vortice", halo = 1, taxa = 3, tamanho = 0.16, sobe = 0.6, ritmo = 1.6 },
	Sentenca = { cor = rgb(255, 52, 58), paleta = "ruina", halo = 1.5, taxa = 7, tamanho = 0.17, sobe = 2.2, nevoa = rgb(48, 12, 18), ritmo = 1.2 },
	Geada = { cor = rgb(128, 214, 255), paleta = "lamina", halo = 1.2, taxa = 6, tamanho = 0.15, sobe = -1.4, nevoa = rgb(206, 236, 255), ritmo = 1.3 },
	Lanca = { cor = rgb(96, 214, 255), paleta = "lamina", halo = 1.1, taxa = 3, tamanho = 0.14, sobe = 0, nevoa = rgb(214, 240, 255), ritmo = 2 },
	Machado = { cor = rgb(255, 176, 48), paleta = "selo", halo = 1.9, taxa = 7, tamanho = 0.16, sobe = 3.2, ritmo = 1.1 },
	Minguante = { cor = rgb(146, 66, 255), paleta = "vortice", halo = 1.5, taxa = 7, tamanho = 0.17, sobe = 1.4, nevoa = rgb(52, 24, 104), ritmo = 1 },
	Trovoada = { cor = rgb(255, 206, 40), paleta = "trovao", halo = 1.6, taxa = 7, tamanho = 0.16, sobe = -0.8, nevoa = rgb(70, 72, 130), ritmo = 1.7 },
	MareAlta = { cor = rgb(72, 220, 216), paleta = "mare", halo = 1.5, taxa = 8, tamanho = 0.15, sobe = -2.2, nevoa = rgb(60, 150, 164), ritmo = 1.1 },
	Atropos = { cor = rgb(255, 52, 146), paleta = "fio", halo = 1.2, taxa = 6, tamanho = 0.15, sobe = -0.5, nevoa = rgb(70, 16, 46), ritmo = 1.5 },
	Cajado = { cor = rgb(255, 46, 74), paleta = "ruina", halo = 2.8, taxa = 8, tamanho = 0.16, sobe = 0.8, ritmo = 1.4, giro = 1.5 },
	Astral = { cor = rgb(255, 196, 84), paleta = "astral", halo = 2.9, taxa = 8, tamanho = 0.2, sobe = -0.8, ritmo = 1.2, giro = 1.8 },
	Necromante = { cor = rgb(90, 255, 150), paleta = "alma", halo = 1.4, taxa = 9, tamanho = 0.15, sobe = 2, nevoa = rgb(70, 190, 120), ritmo = 0.9 },
	Lanterna = { cor = rgb(90, 255, 150), paleta = "alma", halo = 1.7, taxa = 6, tamanho = 0.15, sobe = 2.4, nevoa = rgb(70, 190, 120), ritmo = 1.3 },
	Fogareu = { cor = rgb(255, 110, 36), paleta = "brasa", halo = 1.5, taxa = 7, tamanho = 0.17, sobe = 2.4, nevoa = rgb(40, 16, 14), ritmo = 1.2, quente = rgb(255, 176, 156) },
	Adagas = { cor = rgb(255, 96, 28), paleta = "brasa", halo = 0.9, taxa = 3, tamanho = 0.12, sobe = 0.8, nevoa = rgb(34, 16, 26), ritmo = 2.2 },
}

type Blade = {
	handle: BasePart, style: Style, glow: Attachment, light: PointLight, halo: MeshPart?,
	sparks: { ParticleEmitter }, trail: Trail?, tip: Attachment?, last: Vector3?, cores: { [BasePart]: Color3 }, stones: { [Weld]: CFrame },
	halos: { [BasePart]: number }, jaws: { Motor6D }, flow: { Beam }, ribbons: { { a: Attachment, b: Attachment, trail: Trail } },
	lit: number, flash: number, drawn: boolean, rush: number,
	heat: number, fire: ((number, number) -> ())?, nest: Folder?, scratch: ParticleEmitter?,
	hung: { Motor6D }, bob: Vector3?, bobSpeed: Vector3, -- o que pende da arma e a ponta do pendulo no mundo
}
local blades: { [BasePart]: Blade } = {}
local folder = Instance.new("Folder")
folder.Name = "BrilhoArmas"
folder.Parent = workspace

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function point(handle: BasePart, name: string, at: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Name, a.Position, a.Parent = name, at, handle
	return a
end

local function newSparks(parent: Attachment, style: Style, rate: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color = SPARK, ColorSequence.new(style.cor:Lerp(WHITE, 0.55), style.cor)
	e.LightEmission, e.LightInfluence, e.Brightness = 1, 0, 2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, style.tamanho, style.tamanho * 0.4), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.6, 1.3), NumberRange.new(0.5, 1.8), 1.5
	e.SpreadAngle, e.Rotation, e.RotSpeed = Vector2.new(180, 180), NumberRange.new(0, 360), NumberRange.new(-90, 90)
	e.Acceleration, e.Rate, e.Enabled, e.Parent = Vector3.yAxis * style.sobe, rate * 2, false, parent
	return e
end

local function newMist(parent: Attachment, color: Color3): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "Nevoa"
	e.Texture, e.Color, e.LightInfluence = SMOKE, ColorSequence.new(color), 0.4
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1.1) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.72), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.7, 1.2), NumberRange.new(0.2, 0.7), Vector2.new(180, 180)
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-50, 50)
	e.Acceleration, e.Rate, e.Enabled, e.Parent = Vector3.yAxis * 0.7, 4, false, parent
	return e
end

-- fumaca de luz que corre pela lamina, do cabo para a ponta
local function newFlow(from: Attachment, to: Attachment, style: Style, width: number, speed: number, clear: number): Beam
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1, b.FaceCamera = from, to, true
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = SMOKE, Enum.TextureMode.Stretch, 1.4, speed
	b.Color = ColorSequence.new(style.cor:Lerp(WHITE, 0.35), style.cor)
	b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 1.6
	b.Width0, b.Width1 = width, width * 0.55
	b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, clear), NumberSequenceKeypoint.new(0.7, clear + 0.08), NumberSequenceKeypoint.new(1, 1) })
	b.Enabled, b.Parent = false, from
	return b
end

local RIBBON = { raio = 1.35, largura = 0.07, tempo = 0.5, calma = 9 } -- calma: acima desta velocidade a fita some, para nao virar risco
local function wake(handle: BasePart, style: Style): Blade
	local center = (handle:GetAttribute("Brilho") :: Vector3?) or Vector3.new(0, 0, -1)
	local from, to = handle:GetAttribute("FioA") :: Vector3?, handle:GetAttribute("FioB") :: Vector3?
	local glow = point(handle, "Brilho", center)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = style.cor, 7, 0, false, glow
	local blade: Blade = { handle = handle, style = style, glow = glow, light = light, halo = nil, sparks = {}, cores = {}, stones = {}, halos = {}, jaws = {}, flow = {}, ribbons = {}, lit = 0, flash = 1, drawn = false, rush = 0, heat = 0, hung = {}, bob = nil, bobSpeed = Vector3.zero }
	if from and to then
		for i = 0, 2 do -- faiscas ao longo do fio
			table.insert(blade.sparks, newSparks(point(handle, "Faisca", from:Lerp(to, 0.1 + i * 0.4)), style, style.taxa / 3 * 1.4))
		end
		local a, tip = point(handle, "FioA", from), point(handle, "FioB", to)
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.MinLength = a, tip, 0.22, 0.05
		trail.Color, trail.LightEmission, trail.LightInfluence = ColorSequence.new(style.cor:Lerp(WHITE, 0.6), style.cor), 0.8, 0
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.4, 0.6), NumberSequenceKeypoint.new(1, 1) })
		trail.Texture, trail.TextureMode = SMOKE, Enum.TextureMode.Stretch -- bordas macias
		trail.Enabled, trail.Parent = false, handle
		blade.trail, blade.tip = trail, tip
		if (from - to).Magnitude < 3 and math.abs(from.Y) > 0.5 then -- machado: o calor sai do sol para as pontas da lua
			blade.flow = { newFlow(glow, a, style, 1.5, 0.5, 0.72), newFlow(glow, tip, style, 1.5, 0.5, 0.72) }
		else
			blade.flow = { newFlow(glow, tip, style, style.halo * 0.62, 0.9, 0.7), newFlow(glow, tip, style, style.halo * 0.34, 1.5, 0.6) }
		end
	else
		table.insert(blade.sparks, newSparks(glow, style, style.taxa))
		for i = 1, 2 do
			local a, b = point(handle, "FitaA", center), point(handle, "FitaB", center)
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.MinLength = a, b, RIBBON.tempo, 0.02
			trail.Color, trail.LightEmission, trail.LightInfluence, trail.FaceCamera = ColorSequence.new(style.cor:Lerp(WHITE, 0.25), style.cor), 1, 0, true
			trail.Transparency, trail.WidthScale = NumberSequence.new(0.25, 1), NumberSequence.new(1, 0.1)
			trail.Enabled, trail.Parent = false, handle
			blade.ribbons[i] = { a = a, b = b, trail = trail }
		end
	end
	if style.nevoa then
		table.insert(blade.sparks, newMist(glow, style.nevoa))
	end
	local function adopt(piece: Instance)
		if piece:GetAttribute("Pendulo") then
			local hinge = piece:WaitForChild("Motor6D", 5)
			if hinge and hinge:IsA("Motor6D") then
				table.insert(blade.hung, hinge)
			end
		end
		if piece:IsA("BasePart") and piece.Name == "Nucleo" then
			blade.cores[piece] = piece.Color
		elseif piece:IsA("BasePart") and piece.Name == "Halo" then
			blade.halos[piece] = piece.Transparency
		elseif piece.Name == "Mandibula" then
			local hinge = piece:WaitForChild("Motor6D", 5)
			if hinge and hinge:IsA("Motor6D") then
				table.insert(blade.jaws, hinge)
			end
		elseif piece.Name == "Pedra" then
			local weld = piece:WaitForChild("Weld", 5)
			if weld and weld:IsA("Weld") then
				blade.stones[weld] = weld.C0
			end
		end
	end
	handle.ChildAdded:Connect(adopt)
	for _, piece in handle:GetChildren() do
		task.spawn(adopt, piece)
	end
	blades[handle] = blade
	handle.Destroying:Once(function()
		blades[handle] = nil
		if blade.halo then
			blade.halo:Destroy()
		end
		if blade.nest then
			blade.nest:Destroy()
		end
	end)
	return blade
end

-- A lanterna pende sempre para baixo e balanca com o movimento. Devolve para onde foi o centro da luz.
local PENDULUM = { fio = 1, peso = 70, atrito = 2.6, limite = 26 }
local function sway(blade: Blade, center: Vector3, dt: number): Vector3
	local pivot = blade.hung[1].C0.Position
	local anchor = blade.handle.CFrame * pivot
	local bob = blade.bob or anchor - Vector3.yAxis * PENDULUM.fio
	if (bob - anchor).Magnitude > 8 then -- mudou de lugar de uma vez
		bob, blade.bobSpeed = anchor - Vector3.yAxis * PENDULUM.fio, Vector3.zero
	end
	local speed = (blade.bobSpeed - Vector3.yAxis * PENDULUM.peso * dt) * math.exp(-PENDULUM.atrito * dt)
	local way = bob + speed * dt - anchor
	local new = anchor + (if way.Magnitude > 0.05 then way.Unit else -Vector3.yAxis) * PENDULUM.fio
	speed = (new - bob) / math.max(dt, 1 / 240)
	blade.bobSpeed = if speed.Magnitude > PENDULUM.limite then speed.Unit * PENDULUM.limite else speed
	blade.bob = new
	local down = blade.handle.CFrame:VectorToObjectSpace((new - anchor).Unit) -- no desenho ela pende para +Z
	local axis = Vector3.zAxis:Cross(down)
	local turn = if axis.Magnitude > 0.001 then CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(down.Z, -1, 1))) else CFrame.identity
	for _, hinge in blade.hung do
		hinge.Transform = turn
	end
	return pivot + turn * (center - pivot)
end

local turns, nextPulse = 0, 0
-- A lamina de brasa: o calor acumulado vira chama ao longo do fio, e a ponta arrastada na corrida solta faisca do chao.
local function smoulder(blade: Blade, character: Model, root: BasePart, drawn: boolean, dt: number)
	local scene = character:GetAttribute("CalorCena") :: number?
	local goal = if not drawn then 0 else math.max((character:GetAttribute("Calor") :: number?) or 0, scene or 0)
	blade.heat += (goal - blade.heat) * (1 - math.exp(-6 * dt))
	local tip = blade.tip
	if not tip or not Energia.pronta then
		return
	end
	if not blade.fire then
		local nest = Instance.new("Folder")
		nest.Parent = folder
		blade.nest, blade.fire = nest, Brasa.bladeFire(character, nest, 6)
		blade.scratch = Brasa.embers(tip, 130, 17)
	end
	local power = if scene or not drawn then 0 else smooth((blade.heat - 0.12) / 0.7)
	;(blade.fire :: any)(power, os.clock() % 1000)
	local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local scratch = blade.scratch
	if scratch then
		scratch.Enabled = drawn and not scene and v.Magnitude > 15 and tip.WorldPosition.Y < root.Position.Y - 2.2
	end
end
-- Trocar a cor de uma peca do boneco obriga o Roblox a remontar ele inteiro (20 ms com armadura completa): so troca quando a diferenca se ve.
local function repaint(piece: BasePart, color: Color3)
	local now = piece.Color
	if math.abs(now.R - color.R) + math.abs(now.G - color.G) + math.abs(now.B - color.B) > 0.15 then
		piece.Color = color
	end
end
local function update(blade: Blade, character: Model, root: BasePart, drawn: boolean, dt: number, pulse: boolean)
	local handle, style = blade.handle, blade.style
	if style.quente then
		smoulder(blade, character, root, drawn, dt)
	end
	for weld, base in blade.stones do
		-- cada pedra sobe e desce um pouco enquanto gira
		local drift = math.min(1, Vector2.new(base.X, base.Y).Magnitude) -- aneis centrados no cabo so giram
		weld.C0 = CFrame.new(0, 0, math.sin(turns * 1.7 + base.X * 3) * 0.14 * drift) * CFrame.Angles(0, 0, turns * (style.giro or 1)) * base
	end
	local camera = workspace.CurrentCamera
	local near = camera ~= nil and (camera.CFrame.Position - handle.Position).Magnitude < FAR
	local shown = near and handle.LocalTransparencyModifier < 0.5
	if drawn and not blade.drawn and shown then
		blade.flash = 1
		for _, e in blade.sparks do
			e:Emit(if e.Name == "Nevoa" then 3 else 7)
		end
	end
	blade.drawn = drawn
	if shown then
		local center = (handle:GetAttribute("Brilho") :: Vector3?) or Vector3.zero
		if #blade.hung > 0 then
			center = sway(blade, center, math.min(dt, 1 / 30))
			blade.glow.Position = center
		end
		for i, ribbon in blade.ribbons do -- cada fita sobe e desce no seu tempo
			local angle = turns * (4.2 + i * 0.7) * (if i == 1 then 1 else -1) + i * math.pi
			local at = center + Vector3.new(math.cos(angle) * RIBBON.raio, math.sin(angle) * RIBBON.raio, math.sin(turns * 2.3 + i * 2) * 0.6)
			ribbon.a.Position, ribbon.b.Position = at + Vector3.zAxis * RIBBON.largura / 2, at - Vector3.zAxis * RIBBON.largura / 2
		end
		local bite = (turns % 3.1) * 11 -- a caveira bate os dentes tres vezes e para; no clarao, escancara
		for _, hinge in blade.jaws do
			hinge.Transform = CFrame.Angles(-0.04 - (if bite < math.pi * 3 then 0.28 * math.abs(math.sin(bite)) else 0) - 0.6 * blade.flash, 0, 0)
		end
	end
	local goal = if not shown then 0 elseif drawn then 1 else 0.25
	blade.lit += (goal - blade.lit) * math.min(1, dt * 9)
	blade.flash = math.max(0, blade.flash - dt * 2.2)

	local rushing = 0
	if blade.tip then
		local at = root.CFrame:PointToObjectSpace(blade.tip.WorldPosition)
		local speed = if blade.last then (at - blade.last).Magnitude / math.max(dt, 1 / 240) else 0
		blade.last = at
		rushing = math.clamp((speed - SWING) / 60, 0, 1)
		if blade.trail then
			blade.trail.Enabled = drawn and shown and speed > SWING
		end
	end
	if #blade.ribbons > 0 then
		local at = root.CFrame:PointToObjectSpace(blade.glow.WorldPosition)
		local speed = if blade.last then (at - blade.last).Magnitude / math.max(dt, 1 / 240) else 0
		blade.last = at
		local calm = drawn and shown and speed < RIBBON.calma and not character:GetAttribute("Cena")
		for _, ribbon in blade.ribbons do
			if ribbon.trail.Enabled and not calm then
				ribbon.trail:Clear()
			end
			ribbon.trail.Enabled = calm
		end
	end
	blade.rush += (rushing - blade.rush) * math.min(1, dt * (if rushing > blade.rush then 25 else 5))

	local beat = 0.5 + 0.5 * math.sin(os.clock() * style.ritmo * 2)
	local power = blade.lit * (0.55 + 0.45 * beat) + blade.flash * blade.lit + blade.rush * 0.8
	if not blade.halo and Energia.pronta then -- as texturas ficam prontas uns segundos depois de entrar
		blade.halo = Energia.peca(folder, "plano", "estrela_" .. style.paleta)
	end
	local halo = blade.halo
	if halo then
		local visible = power * (if character:GetAttribute("Cena") then 0 else 0.8)
		Energia.alpha(halo, math.min(visible, 0.9))
		if visible > 0.01 and camera then
			local at = blade.glow.WorldPosition
			local toward = camera.CFrame.Position - at
			Energia.encarar(halo, at + toward.Unit * 0.45, style.halo * (0.85 + 0.2 * beat + blade.flash * 1.1 + blade.rush * 0.4), os.clock() * 0.35)
		end
	end
	if pulse then
		blade.light.Brightness = power * 0.35
		local visible = drawn and shown and not character:GetAttribute("Cena")
		for _, beam in blade.flow do
			beam.Enabled = visible
			beam.Brightness = 1.2 + 1.2 * beat + 3 * (blade.flash + blade.rush)
		end
		local steady = blade.lit * 0.8 + blade.flash * blade.lit + blade.rush * 0.8 -- sem a batida: quem pulsa o tempo todo e o brilho de fora
		for piece, base in blade.halos do
			local value = math.clamp(base + (1 - base) * 0.6 * (1 - math.min(steady, 1)) - 0.2 * blade.flash, 0, 1)
			if math.abs(piece.Transparency - value) > 0.06 then
				piece.Transparency = value
			end
		end
		for _, e in blade.sparks do
			e.Enabled = drawn and shown
		end
		for core, base in blade.cores do
			local color = if style.quente then base:Lerp(style.quente, 0.85 * blade.heat) else base
			repaint(core, color:Lerp(Color3.new(), 0.45 * (1 - math.min(steady, 1))):Lerp(WHITE, math.clamp(blade.flash * 0.6 + blade.rush * 0.3, 0, 0.7)))
		end
	end
end

RunService.PreRender:Connect(function(dt)
	turns += dt
	local now = os.clock()
	local pulse = now >= nextPulse
	if pulse then
		nextPulse = now + 0.05
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local handle = character and character:FindFirstChild("Espada")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local arm = character and character:FindFirstChild("Right Arm")
		local grip = arm and arm:FindFirstChild("Punho")
		if character and handle and handle:IsA("BasePart") and root and root:IsA("BasePart") and grip and grip:IsA("Motor6D") then
			local style = STYLES[(character:GetAttribute("Estilo") :: string?) or "Espada"]
			for _, piece in { handle, handle:FindFirstChild("Esquerda") } :: { Instance } do
				if piece:IsA("BasePart") and style then
					update(blades[piece] or wake(piece, style), character, root, grip.Enabled, dt, pulse)
				end
			end
		end
	end
end)
