--!strict
-- Energia com detalhe para os VFX: texturas pintadas por codigo (fios, raios, estouros, aneis de fumaca)
-- aplicadas em malhas, com a textura correndo pela superficie. Nenhuma imagem externa.
-- Beam nao aceita EditableImage; MeshPart.TextureContent aceita.
-- Para publicar o jogo: ligue Experience Settings > Security > Allow Mesh / Image APIs.
-- Destino: ReplicatedStorage

local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

local Energia = { pronta = false }

local TAU = math.pi * 2
local noise, clamp = math.noise, math.clamp

-- fundo, meio e nucleo de cada paleta
local PALETAS: { [string]: { Color3 } } = {
	eclipse = { Color3.fromRGB(105, 0, 150), Color3.fromRGB(255, 55, 185), Color3.fromRGB(255, 245, 253) },
	vortice = { Color3.fromRGB(84, 34, 190), Color3.fromRGB(176, 112, 255), Color3.fromRGB(252, 246, 255) },
	ruina = { Color3.fromRGB(120, 0, 34), Color3.fromRGB(255, 42, 62), Color3.fromRGB(255, 246, 240) },
	selo = { Color3.fromRGB(150, 70, 0), Color3.fromRGB(255, 184, 40), Color3.fromRGB(255, 252, 226) },
	lamina = { Color3.fromRGB(0, 70, 140), Color3.fromRGB(70, 205, 255), Color3.fromRGB(244, 254, 255) },
	astral = { Color3.fromRGB(30, 40, 150), Color3.fromRGB(255, 196, 84), Color3.fromRGB(255, 250, 232) },
	alma = { Color3.fromRGB(0, 84, 50), Color3.fromRGB(60, 240, 140), Color3.fromRGB(240, 255, 246) },
	sombra = { Color3.fromRGB(6, 0, 14), Color3.fromRGB(26, 4, 44), Color3.fromRGB(150, 40, 200) },
	fumaca = { Color3.fromRGB(120, 112, 140), Color3.fromRGB(190, 182, 210), Color3.fromRGB(245, 240, 255) },
}

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Pinturas: recebem (u, v) de 0 a 1 e devolvem calor (0 = fundo, 1 = nucleo) e opacidade -----------------

type Pintura = (number, number) -> (number, number)

-- pinceladas ao longo de u, que se repete sem emenda; some nas bordas de v
local function fita(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU) * 0.6, math.sin(u * TAU) * 0.6
	local w = v + noise(c * 2, s * 2, v * 2.5) * 0.28
	local broad = noise(c * 1.5 + 7, s * 1.5, w * 7)
	local fine = noise(c * 3, s * 3 + 4, w * 26)
	local line = clamp(1 - math.abs(broad + 0.45 * fine) * 3.4, 0, 1)
	local edge = math.sin(v * math.pi) ^ 0.8
	-- a borda e comida pelo ruido, como pincel seco
	local body = smooth((edge * 1.25 + broad * 1.3 + fine * 0.5 - 0.35) / 0.55)
	return line ^ 2 * edge + 0.24 * body, clamp(line ^ 2 * 0.95 + body * 0.62, 0, 1) * smooth(edge * 2.2)
end

-- fios que se repetem nos dois sentidos, para tubos
local function tubo(u: number, v: number): (number, number)
	local c, s = math.cos(u * TAU) * 0.55, math.sin(u * TAU) * 0.55
	local c2, s2 = math.cos(v * TAU) * 1.5, math.sin(v * TAU) * 1.5
	local warp = noise(c * 2 + c2 * 0.5, s * 2, s2 * 0.5) * 0.8
	local broad = noise(c * 1.6 + c2, s * 1.6 + s2, warp + c2 * 0.4)
	local fine = noise(c * 2.4 + c2 * 3, s * 2.4 + s2 * 3, warp * 2)
	local line = clamp(1 - math.abs(broad + 0.5 * fine) * 3.2, 0, 1)
	local body = smooth((broad * 1.6 + fine * 0.6 + 0.12) / 0.5)
	return line ^ 1.8 + 0.2 * body, clamp(line ^ 2 * 0.95 + body * 0.55, 0, 1)
end

-- mancha radial de pontas irregulares
local function estouro(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r = math.sqrt(x * x + y * y)
	local c, s = x / math.max(r, 1e-4), y / math.max(r, 1e-4)
	local big = noise(c * 3.1, s * 3.1, 2.2)
	local thin = noise(c * 11, s * 11, 5.1)
	local reach = 0.34 + clamp(big * 0.9 + 0.12, 0, 0.5) + clamp(thin, 0, 1) ^ 1.3 * 0.75
	local rays = clamp(0.55 + noise(c * 17, s * 17, r * 1.5) * 1.5, 0, 1)
	local inside = smooth((reach - r) / 0.16)
	local core = smooth(1 - r / 0.42)
	return core + (1 - r) * rays * 0.55, clamp(inside * (0.35 + 0.65 * rays) + core, 0, 1) * smooth((1 - r) / 0.12)
end

-- aneis finos e falhados, para a onda que sobra no ar
local function anel(u: number, v: number): (number, number)
	local x, y = u * 2 - 1, v * 2 - 1
	local r = math.sqrt(x * x + y * y)
	local c, s = x / math.max(r, 1e-4), y / math.max(r, 1e-4)
	local bent = r + noise(c * 1.7, s * 1.7, 3) * 0.06
	local alpha = 0
	for i, ring in { 0.93, 0.86, 0.8, 0.66, 0.52 } do
		local broken = clamp(0.45 + noise(c * 2.2, s * 2.2, i * 3.7) * 1.9, 0, 1)
		alpha += broken * clamp(1 - math.abs(bent - ring) / (0.008 + 0.012 * broken), 0, 1) * (1 - i * 0.12)
	end
	local mist = clamp(noise(c * 2 + r * 5, s * 2, r * 7) + 0.12, 0, 1) * smooth((r - 0.45) / 0.35) * smooth((0.97 - r) / 0.12)
	return alpha, clamp(alpha + mist * 0.5, 0, 1)
end

-- clarao de quatro pontas
local function estrela(u: number, v: number): (number, number)
	local x, y = math.abs(u * 2 - 1), math.abs(v * 2 - 1)
	local r = math.sqrt(x * x + y * y)
	local fade = smooth((1 - r) / 0.8)
	local arms = (math.exp(-x * 26) * math.exp(-y * 1.6) + math.exp(-y * 26) * math.exp(-x * 1.6)) * fade
	local core = math.exp(-r * r * 60)
	local halo = math.exp(-r * 5) * 0.55 * fade
	return arms + core + halo * 0.5, clamp(arms * 1.2 + core + halo, 0, 1)
end

-- Atlas de 8 raios: tronco tremido, com halo e galhos que se abrem dele
local BOLTS, BOLT_MESHES = 8, 3
local FLICKER = 0.045 -- de quanto em quanto tempo os raios mudam de forma
local function makeBolts(): Pintura
	local random = Random.new(41)
	type Path = { from: number, to: number, y: { number }, width: number }
	local rows: { { Path } } = {}
	local STEPS = 48
	for row = 1, BOLTS do
		local seed = random:NextNumber(0, 90)
		local trunk: Path = { from = 0, to = 1, y = {}, width = 1 }
		for i = 0, STEPS do
			local f = i / STEPS
			local pinned = math.min(1, f * 7, (1 - f) * 7) -- as pontas ficam no meio, para emendar
			trunk.y[i + 1] = 0.5 + pinned * (noise(f * 4.5, seed) * 0.36 + noise(f * 13, seed + 5) * 0.24 + random:NextNumber(-0.035, 0.035))
		end
		rows[row] = { trunk }
		for k = 1, 5 do
			local from = random:NextNumber(0.06, 0.78)
			local branch: Path = { from = from, to = math.min(0.99, from + random:NextNumber(0.1, 0.26)), y = {}, width = 0.5 }
			local at = trunk.y[math.floor(from * STEPS) + 1]
			local slope = (if k % 2 == 0 then 1 else -1) * random:NextNumber(0.16, 0.36)
			for i = 0, 12 do
				branch.y[i + 1] = clamp(at + slope * i / 12 + (if i > 0 then random:NextNumber(-0.035, 0.035) else 0), 0.07, 0.93)
			end
			table.insert(rows[row], branch)
		end
	end
	return function(u, v)
		local row = math.min(BOLTS, math.floor(v * BOLTS) + 1)
		local y = v * BOLTS - (row - 1)
		local core, halo = 0, 0
		for _, p in rows[row] do
			if u >= p.from and u <= p.to then
				local f = (u - p.from) / (p.to - p.from)
				local x = f * (#p.y - 1)
				local i = math.min(math.floor(x), #p.y - 2)
				local y0, y1 = p.y[i + 1], p.y[i + 2]
				local rise = (y1 - y0) * (#p.y - 1) / (p.to - p.from) / 8
				local d = math.abs(y - (y0 + (y1 - y0) * (x - i))) / math.sqrt(1 + rise * rise)
				local width = p.width * (if p.width == 1 then 0.75 + 0.5 * noise(u * 9, row) else 1 - f)
				core = math.max(core, clamp(1.35 - d / (0.034 * width + 0.004), 0, 1))
				halo = math.max(halo, math.exp(-d / 0.075) * (0.35 + 0.65 * width) * 0.62)
			end
		end
		local edge = smooth(y / 0.1) * smooth((1 - y) / 0.1) * smooth(u / 0.03) * smooth((1 - u) / 0.03)
		return core + halo * 0.45, clamp(core + halo, 0, 1) * edge
	end
end

-- Cria a imagem em fatias, para nao travar um quadro.
local function paint(width: number, height: number, palette: { Color3 }, fn: Pintura): Content
	local pixels = buffer.create(width * height * 4)
	local deep, mid, hot = palette[1], palette[2], palette[3]
	for y = 0, height - 1 do
		for x = 0, width - 1 do
			local heat, alpha = fn((x + 0.5) / width, (y + 0.5) / height)
			heat = clamp(heat, 0, 1)
			local a, b, f = deep, mid, heat * 2
			if heat > 0.5 then
				a, b, f = mid, hot, heat * 2 - 1
			end
			local o = (y * width + x) * 4
			buffer.writeu8(pixels, o, (a.R + (b.R - a.R) * f) * 255)
			buffer.writeu8(pixels, o + 1, (a.G + (b.G - a.G) * f) * 255)
			buffer.writeu8(pixels, o + 2, (a.B + (b.B - a.B) * f) * 255)
			buffer.writeu8(pixels, o + 3, alpha * 255)
		end
		if y % 12 == 11 then
			task.wait()
		end
	end
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(width, height) })
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(width, height), pixels)
	return Content.fromObject(image)
end

-- Malhas: todas cabem num cubo de lado 1, para Size ser o tamanho real -------------------------------------

type Ponto = { at: Vector3, uv: Vector2, alpha: number }
-- flow = quanto a textura corre por segundo; salto = linha do atlas em que a malha de raio comeca
type Malha = { part: MeshPart, mesh: EditableMesh, uvs: { { id: number, uv: Vector2 } }, flow: Vector2, salto: number?, emCena: number }
local malhas: { [string]: Malha } = {}
local texturas: { [string]: Content } = {}

-- fn(i/n, j/m) devolve o ponto da superficie.
local function build(name: string, n: number, m: number, flow: Vector2, fn: (number, number) -> Ponto, salto: number?)
	local mesh = AssetService:CreateEditableMesh()
	local vertices, uvIds, colors = {}, {}, {}
	local function add(p: Ponto): number
		local k = #vertices + 1
		vertices[k], uvIds[k], colors[k] = mesh:AddVertex(p.at), mesh:AddUV(p.uv), mesh:AddColor(Color3.new(1, 1, 1), p.alpha)
		return k
	end
	local function triangle(a: number, b: number, c: number)
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		mesh:SetFaceUVs(face, { uvIds[a], uvIds[b], uvIds[c] })
		mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
	end
	for j = 0, m do
		for i = 0, n do
			add(fn(i / n, j / m))
		end
	end
	for j = 0, m - 1 do
		for i = 1, n do
			local a = j * (n + 1) + i
			triangle(a, a + 1, a + n + 2)
			triangle(a, a + n + 2, a + n + 1)
		end
	end
	-- dois triangulos invisiveis nos cantos: sem eles a peca giraria em volta do meio do desenho
	for _, side in { -0.5, 0.5 } do
		local corner = Vector3.one * side
		local list = {}
		for k, shift in { Vector3.zero, Vector3.new(-side * 0.004, 0, 0), Vector3.new(0, 0, -side * 0.004) } do
			list[k] = add({ at = corner + shift, uv = Vector2.zero, alpha = 0 })
		end
		triangle(list[1], list[2], list[3])
	end
	-- a copia de tamanho fixo gasta muito menos do limite de memoria de malhas editaveis
	local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	local uvs = {}
	for k, id in fixed:GetUVs() do
		uvs[k] = { id = id, uv = fixed:GetUV(id) :: Vector2 }
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(fixed), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = "Energia", true, false, false, false, false
	part.DoubleSided, part.Material, part.Transparency = true, Enum.Material.SmoothPlastic, 1
	malhas[name] = { part = part, mesh = fixed, uvs = uvs, flow = flow, salto = salto, emCena = 0 }
end

local function buildAll()
	-- meia-lua no chao, borda de fora mais alta; u segue o arco
	build("arco", 40, 4, Vector2.new(-0.9, 0), function(f, g)
		local width = 0.17 * math.sin(f ^ 1.5 * math.pi)
		local radius = 0.5 - width * (1 - g)
		local angle = f * 4.4
		return { at = Vector3.new(math.cos(angle) * radius, g * width * 2.6 - 0.22, math.sin(angle) * radius), uv = Vector2.new(f, g), alpha = smooth(f / 0.3) * smooth((1 - f) / 0.12) }
	end)
	-- fita que sai do centro e se abre
	build("espiral", 64, 4, Vector2.new(-0.7, 0), function(f, g)
		local width = 0.19 * math.sin(f ^ 0.9 * math.pi)
		local radius = 0.04 + 0.46 * f - width * (1 - g) * 0.8
		local angle = f * TAU * 1.55
		return { at = Vector3.new(math.cos(angle) * radius, g * width * 1.5 - 0.3, math.sin(angle) * radius), uv = Vector2.new(f * 2, g), alpha = smooth(f / 0.15) * smooth((1 - f) / 0.2) }
	end)
	-- tubo ao longo de -Z: comeca em ponta, engrossa e abre no fim
	build("tubo", 16, 16, Vector2.new(-2.6, 0.35), function(g, f)
		local angle = g * TAU
		local radius = 0.5 * smooth(f / 0.3 + 0.08) * (1 - 0.3 * smooth((f - 0.72) / 0.28))
		return { at = Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, 0.5 - f), uv = Vector2.new(f * 2, g * 2 + f * 0.6), alpha = smooth(f / 0.06) * smooth((1 - f) / 0.3) }
	end)
	-- funil em pe, com os fios subindo em helice
	build("funil", 28, 12, Vector2.new(-1.3, 0.5), function(g, f)
		local angle = g * TAU
		local radius = 0.17 + 0.33 * f ^ 1.5
		return { at = Vector3.new(math.cos(angle) * radius, f - 0.5, math.sin(angle) * radius), uv = Vector2.new(g * 2 + f * 0.9, f * 1.2), alpha = smooth(f / 0.12) * smooth((1 - f) / 0.5) }
	end)
	-- quadrado em pe (estouro, estrela) ou deitado (anel)
	build("plano", 1, 1, Vector2.zero, function(f, g)
		return { at = Vector3.new(f - 0.5, 0.5 - g, 0), uv = Vector2.new(f, g), alpha = 1 }
	end)
	-- elo de corrente, comprido em Z; sem textura, pintado pela cor da peca
	build("elo", 16, 6, Vector2.zero, function(f, g)
		local a, b = f * TAU, g * TAU
		local out = Vector3.new(0, math.sin(a), math.cos(a))
		local path = Vector3.new(0, out.Y * 0.36, out.Z * 0.42)
		return { at = path + out * math.cos(b) * 0.08 + Vector3.xAxis * math.sin(b) * 0.16, uv = Vector2.new(f, g), alpha = 1 }
	end)
	for k = 1, BOLT_MESHES do
		-- comprimento em -Z, largura em Y. Cada malha pula de uma forma para outra do atlas, e o raio treme
		build("raio" .. k, 1, 1, Vector2.zero, function(f, g)
			return { at = Vector3.new(0, 0.5 - g, 0.5 - f), uv = Vector2.new(f, g / BOLTS), alpha = 1 }
		end, k * 3)
	end
end

-- Uso ---------------------------------------------------------------------

local started = false
-- Prepara tudo uma vez por partida. Ate terminar (ou se a API estiver desligada), os efeitos saem sem a textura.
function Energia.preparar()
	if started then
		return
	end
	started = true
	local ok, problem = pcall(function()
		buildAll()
		local bolts = makeBolts()
		for _, name in { "eclipse", "vortice", "sombra", "ruina", "selo", "lamina", "alma", "astral" } do
			local palette = PALETAS[name]
			texturas["fita_" .. name] = paint(512, 128, palette, fita)
			texturas["tubo_" .. name] = paint(256, 256, palette, tubo)
			texturas["raio_" .. name] = paint(512, 512, palette, bolts)
			texturas["estouro_" .. name] = paint(256, 256, palette, estouro)
		end
		for _, name in { "eclipse", "vortice", "ruina", "selo", "lamina", "alma", "astral" } do
			texturas["estrela_" .. name] = paint(128, 128, PALETAS[name], estrela)
		end
		texturas.anel_fumaca = paint(512, 512, PALETAS.fumaca, anel)
	end)
	Energia.pronta = ok
	if not ok then
		warn("Energia: texturas indisponiveis, efeitos simplificados:", problem)
	end
end

-- A textura so corre nas malhas que tem alguma peca em cena.
local alive = 0
local flowing: RBXScriptConnection? = nil
local function track(part: MeshPart, malha: Malha)
	alive += 1
	malha.emCena += 1
	part.Destroying:Once(function()
		alive -= 1
		malha.emCena -= 1
		if alive == 0 and flowing then
			flowing:Disconnect()
			flowing = nil
		end
	end)
	if flowing then
		return
	end
	local start, lastFrame = os.clock(), -1
	flowing = RunService.PreRender:Connect(function()
		local t = os.clock() - start
		local frame = math.floor(t / FLICKER)
		for _, item in malhas do
			if item.emCena > 0 and (item.flow ~= Vector2.zero or (item.salto and frame ~= lastFrame)) then
				local shift = item.flow * t
				shift = Vector2.new(shift.X % 1, if item.salto then (item.salto + frame * 3) % BOLTS / BOLTS else shift.Y % 1)
				for _, entry in item.uvs do
					item.mesh:SetUV(entry.id, entry.uv + shift)
				end
			end
		end
		lastFrame = frame
	end)
end

-- Peca texturizada, invisivel ate receber alpha(). Exemplo: peca(ancora, "arco", "fita_vortice").
function Energia.peca(parent: Instance, mesh: string, texture: string): MeshPart?
	if not Energia.pronta then
		return nil
	end
	local part = malhas[mesh].part:Clone()
	part.TextureContent = texturas[texture]
	track(part, malhas[mesh])
	part.Parent = parent
	return part
end

-- 0 = invisivel. O maximo fica abaixo de 1: peca opaca perde a transparencia da textura.
function Energia.alpha(part: MeshPart, value: number)
	part.Transparency = 1 - clamp(value, 0, 0.98)
end

-- Vira um plano para a camera, girado `roll` radianos.
function Energia.encarar(part: MeshPart, position: Vector3, size: number, roll: number)
	local camera = workspace.CurrentCamera
	if camera then
		part.Size = Vector3.new(size, size, 0.05)
		part.CFrame = camera.CFrame.Rotation * CFrame.Angles(0, 0, roll) + position
	end
end

-- Raio com detalhe, que treme sozinho.
function Energia.raio(parent: Instance, palette: string): MeshPart?
	return Energia.peca(parent, "raio" .. math.random(1, BOLT_MESHES), "raio_" .. palette)
end

-- Elo de corrente aceso.
function Energia.elo(parent: Instance, color: Color3): MeshPart?
	if not Energia.pronta then
		return nil
	end
	local part = malhas.elo.part:Clone()
	part.Color, part.Material = color, Enum.Material.Neon
	part.Parent = parent
	return part
end

-- Estica o raio entre dois pontos do mundo. flatNormal deita o raio num plano (rachadura no chao).
function Energia.esticar(part: MeshPart?, from: Vector3, to: Vector3, width: number, value: number, flatNormal: Vector3?)
	local camera = workspace.CurrentCamera
	local length = (to - from).Magnitude
	if not part then
		return
	elseif not camera or length < 0.05 or value < 0.01 then
		part.Transparency = 1
		return
	end
	local middle = (from + to) / 2
	local up = (to - from):Cross(flatNormal or (camera.CFrame.Position - middle))
	part.Size = Vector3.new(0.05, width, length)
	if up.Magnitude > 1e-3 then
		part.CFrame = CFrame.lookAt(middle, to, up)
	end
	Energia.alpha(part, value)
end

return Energia
