--!strict
-- O desenho de um corte e o de um acerto, na cor de cada arma.
-- rasgo: meia-lua pintada que varre, para e se desfaz em fiapos. acerto: risco afiado, clarao e respingo no ponto em que a lamina pega.
-- fecha: dois riscos que se cruzam e fecham como uma tesoura. Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any
local base = (require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any).util
local util = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util
local newAnchor, animate, easeOut, smooth = base.newAnchor, base.animate, base.easeOut, base.smooth
local rnd, show, face = util.rnd, util.show, util.face

local V, PI, WHITE = Vector3.new, math.pi, Color3.new(1, 1, 1)
-- paleta do corte de cada modelo de arma; quem nao esta aqui (cajados) nao corta
local PALETTES: { [string]: string } = {
	Espada = "vortice", Sentenca = "ruina", Geada = "lamina", Lanca = "lamina", Machado = "selo", Minguante = "vortice", Atropos = "fio", Trovoada = "trovao", MareAlta = "mare", Adagas = "brasa", Fogareu = "brasa",
}
local COLORS: { [string]: Color3 } = {
	vortice = Color3.fromRGB(150, 84, 255), ruina = Color3.fromRGB(255, 52, 62), lamina = Color3.fromRGB(80, 205, 255), selo = Color3.fromRGB(255, 180, 60),
	fio = Color3.fromRGB(255, 56, 146), brasa = Color3.fromRGB(255, 100, 34), eclipse = Color3.fromRGB(255, 70, 190), trovao = Color3.fromRGB(255, 212, 44), mare = Color3.fromRGB(64, 218, 214),
}
-- o arco da malha fica deitado em XZ; estes giros o deitam no plano do corte (X direita, Y frente), para um lado e para o outro
local LAY_E = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis)
local LAY_D = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, Vector3.zAxis, -Vector3.yAxis)
-- camadas: tamanho, atraso em radianos, brilho, inclinacao, etapa que ja comeca comida
local LAYERS = {
	{ 1.07, 0.16, 0.6, 0.05, 0, "breu" },
	{ 1, 0, 0.98, 0, 0 },
	{ 0.8, 0.34, 0.6, -0.1, 1 },
}

local Corte = {}

function Corte.paleta(character: Instance?): string?
	return PALETTES[(character and character:GetAttribute("Estilo") or "") :: string]
end

-- anchor = plano do corte, que acompanha quem bate (Efeitos.corte o move); cut = { roll, from, to, escala, tempo }
function Corte.rasgo(anchor: BasePart, cut: any, palette: string)
	local left = cut.to > cut.from
	local from, to, pace, scale = math.rad(cut.from), math.rad(cut.to), cut.tempo or 0.16, cut.escala or 1
	local short = math.abs(to - from) < 2.3
	local arc = (if short then Energia.TALHO_CURTO else Energia.TALHO) :: number
	local folder = newAnchor(anchor.CFrame)
	local parts, names = {}, {}
	for i, layer in LAYERS do
		names[i] = (layer[6] or palette) :: string
		parts[i] = Energia.peca(folder, (if short then "talhoCurto" else "talho") .. (if left then "E" else "D"), `rasgo{layer[5]}_{names[i]}`)
	end
	if not parts[2] then
		folder:Destroy()
		return
	end
	local color = COLORS[palette]
	local light = util.newLight(folder, color, 12 * scale)
	-- lascas de luz que se soltam do fio e seguem na direcao do corte
	local chips = {}
	for i = 1, 9 do
		local f = rnd(0.25, 0.95)
		chips[i] = { s = util.newStreak(folder, if i % 2 == 0 then WHITE else color, color), a = from + (to - from) * f, late = pace * (1 - (1 - f) ^ (1 / 3)), reach = rnd(1.5, 4.5) * scale, width = rnd(0.08, 0.22), lift = rnd(-0.6, 0.9) }
	end
	folder.Parent = workspace
	local stage = -1
	local long = pace + 0.36
	animate(long, function(t: number, x: number)
		local swept = 0.9 * easeOut(t / pace) + 0.1 * x
		local head = from + (to - from) * swept
		local now = math.clamp(math.floor((t - pace * 0.75) / 0.085), 0, 2)
		if now ~= stage then
			stage = now
			for i, part in parts do
				Energia.trocar(part, `rasgo{math.min(2, now + LAYERS[i][5])}_{names[i]}`)
			end
		end
		local alpha = smooth((swept - 0.25) / 0.4) * (1 - smooth((t - pace - 0.1) / 0.26))
		local wide = 10.6 * scale * (1 + 0.07 * x)
		for i, layer in LAYERS do
			local at = head - layer[2] * (if left then 1 else -1) * (if short then 0.5 else 1)
			local turn = if left then CFrame.Angles(0, 0, at - arc) * LAY_E else CFrame.Angles(0, 0, at + arc) * LAY_D
			local size = wide * layer[1]
			show(parts[i], anchor.CFrame * CFrame.Angles(layer[4], 0, 0) * turn, V(size, size, size), layer[3] * alpha)
		end
		for _, c in chips do
			local u = math.clamp((t - c.late) / 0.3, 0, 1)
			local out = V(math.cos(c.a), math.sin(c.a), 0)
			local along = (V(-math.sin(c.a), math.cos(c.a), 0) * (if left then 1 else -1) + out * 0.5).Unit
			local start = out * 5.1 * scale
			local ahead, back = easeOut(u), easeOut(u) * smooth(u)
			c.s.a.WorldPosition = anchor.CFrame * (start + along * c.reach * back + Vector3.zAxis * c.lift * back)
			c.s.b.WorldPosition = anchor.CFrame * (start + along * c.reach * ahead + Vector3.zAxis * c.lift * ahead)
			c.s.beam.Width0, c.s.beam.Width1 = 0, c.width * (1 - u)
			util.fadeTo(c.s.beam, 0.2, if u <= 0 then 0 else 0.95 * (1 - smooth(u)))
		end
		folder.Position = anchor.Position + anchor.CFrame.YVector * 3 * scale
		light.Brightness = 0.7 * alpha
	end)
	Debris:AddItem(folder, long + 0.1)
end

-- fuso de um ponto a outro do mundo, girado no proprio eixo ate olhar para a camera
local function needle(part: MeshPart?, from: Vector3, to: Vector3, wide: number, alpha: number)
	local camera = workspace.CurrentCamera
	local long, middle = (to - from).Magnitude, (from + to) / 2
	local up = if camera then (camera.CFrame.Position - middle):Cross(to - from) else Vector3.zero
	if part and long > 0.05 and up.Magnitude > 1e-3 then
		show(part, CFrame.fromMatrix(middle, (to - from).Unit, up.Unit), V(long, wide, 0.05), alpha)
	end
end
Corte.agulha = needle

-- fuso virado para a camera
local function streak(part: MeshPart?, at: Vector3, roll: number, long: number, wide: number, alpha: number)
	local camera = workspace.CurrentCamera
	if camera then
		show(part, camera.CFrame.Rotation * CFrame.Angles(0, 0, roll) + at, V(long, wide, 0.05), alpha)
	end
end

-- roll = inclinacao do risco na tela; cross = um segundo risco cruza o primeiro
function Corte.acerto(at: Vector3, palette: string, strong: boolean, roll: number, cross: boolean?)
	local anchor = newAnchor(CFrame.new(at))
	local first = Energia.peca(anchor, "plano", "risco_" .. palette)
	if not first then
		anchor:Destroy()
		return
	end
	local second = if cross or strong then Energia.peca(anchor, "plano", "risco_" .. palette) else nil
	local star, splash = Energia.peca(anchor, "plano", "estrela_" .. palette), Energia.peca(anchor, "plano", "estouro_" .. palette)
	local light = util.newLight(anchor, COLORS[palette], if strong then 16 else 10)
	anchor.Parent = workspace
	local size, spin = if strong then 1.65 else 1, rnd(0, PI)
	local long = if strong then 0.46 else 0.34
	animate(long, function(t: number, x: number)
		local grow = 0.45 + 0.55 * easeOut(t / 0.07)
		local thin = (1 - smooth((t - 0.09) / (long - 0.1))) ^ 1.3
		streak(first, at, roll, 10 * size * grow * (1 + 0.25 * x), 2.7 * size * thin + 0.05, 1 - smooth((x - 0.5) / 0.5))
		local since = t - 0.035
		if second and since > 0 then
			streak(second, at, roll + (if cross then 1.15 else 1.5), (if cross then 9 else 6.5) * size * (0.45 + 0.55 * easeOut(since / 0.07)), 2.2 * size * thin + 0.05, 1 - smooth((x - 0.5) / 0.5))
		end
		face(star, at, 4.4 * size * (0.5 + 0.5 * easeOut(t / 0.06)), roll + 0.4, 0.95 * (1 - smooth(t / 0.16)))
		face(splash, at, 3.4 * size * (0.5 + 0.6 * easeOut(t / 0.16)), spin, 0.8 * (1 - smooth(t / (long * 0.8))))
		light.Brightness = (if strong then 1.1 else 0.7) * (1 - smooth(x))
	end)
	Debris:AddItem(anchor, long + 0.1)
end

-- Mordida da tesoura: duas linhas de luz no desenho das laminas, abertas `open` radianos, que se fecham em `shut` segundos.
-- follow = funcao que devolve o CFrame de quem bate, olhando para a frente; reach = distancia do ponto de encontro
function Corte.fecha(follow: () -> CFrame, reach: number, palette: string, open: number, shut: number)
	local anchor = newAnchor(follow())
	local jaws = { Energia.peca(anchor, "plano", "risco_" .. palette), Energia.peca(anchor, "plano", "risco_" .. palette) }
	if not jaws[1] then
		anchor:Destroy()
		return
	end
	anchor.Parent = workspace
	animate(shut + 0.3, function(t: number)
		local frame = follow()
		local k = math.clamp(t / shut, 0, 1) ^ 2
		local since = t - shut
		local alpha = smooth(t / 0.03) * (1 - smooth(since / 0.24))
		local wide = (2.2 + 1.2 * k) * (1 - smooth(since / 0.26)) + 0.05
		for i, part in jaws do
			local side = if i == 1 then 1 else -1
			local angle = side * (open * (1 - k) + 0.05)
			local long = reach * (1.25 + 0.5 * easeOut(since / 0.15))
			local jaw = frame * CFrame.new(0, 0.3, 0.5) * CFrame.Angles(0, angle, 0) -- o pivo, perto das maos
			needle(part, jaw.Position, jaw * V(0, 0.05 * side, -long), wide, 0.98 * alpha)
		end
	end)
	Debris:AddItem(anchor, shut + 0.4)
end

return Corte
