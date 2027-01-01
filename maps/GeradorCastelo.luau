-- Constroi o primeiro andar do abismo, o Castelo dos Ocos, em workspace.Castelo. So usa pecas comuns: pode ser copiado para outro jogo.
-- Uso (modo de edicao): require(game.ServerStorage.GeradorCastelo:Clone()).gerar()
-- Eixos no mapa: +X direita, +Y cima, -Z para dentro do castelo. Tudo e medido a partir de ORIGEM.
-- O que a dungeon usa (ver Masmorra): pasta Portoes, pasta Salas (volumes e pontos dos inimigos, que podem ser arrastados no Studio),
-- e as tags Espinhos, Pendulo, Seteira, Alavanca, Bau, Fonte e Tocha.

local CollectionService = game:GetService("CollectionService")

local M = {}
local ORIGEM = CFrame.new(0, -100, -1400)
local V, C, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local Mat = Enum.Material
local PI = math.pi
local function ang(x, y, z)
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end

-- tintas: { cor, material, transparencia }
local PEDRA = { rgb(98, 102, 116), Mat.Cobblestone }
local MURO = { rgb(84, 88, 102), Mat.Brick }
local LISA = { rgb(118, 121, 133), Mat.Slate }
local CLARA = { rgb(146, 148, 158), Mat.Limestone }
local ESCURA = { rgb(44, 46, 56), Mat.Slate }
local ROCHA = { rgb(52, 53, 64), Mat.Rock }
local LAJE = { rgb(106, 108, 120), Mat.Slate }
local MARMORE = { rgb(64, 60, 72), Mat.Marble }
local MARMORE_CLARO = { rgb(150, 144, 150), Mat.Marble }
local TABUA = { rgb(82, 60, 44), Mat.WoodPlanks }
local VIGA = { rgb(56, 41, 32), Mat.Wood }
local FERRO = { rgb(50, 52, 60), Mat.Metal }
local FERRUGEM = { rgb(98, 66, 52), Mat.CorrodedMetal }
local OURO = { rgb(196, 152, 74), Mat.Metal }
local PANO = { rgb(122, 22, 32), Mat.Fabric }
local PANO_ESCURO = { rgb(62, 14, 24), Mat.Fabric }
local FOGO = { rgb(214, 98, 42), Mat.Neon } -- escura de proposito: o neon clareia e puxa para o amarelo
local RUBRO = { rgb(255, 44, 58), Mat.Neon }
local TERRA = { rgb(58, 52, 50), Mat.Ground }
local TELHA = { rgb(38, 40, 54), Mat.Slate }

local zona, rnd

local function P(size, cf, ink, o)
	o = o or {}
	local p = Instance.new(if o.cunha then "WedgePart" else "Part")
	if o.forma then
		p.Shape = o.forma
	end
	local tone = 1 + (if o.igual then 0 else rnd:NextNumber(-0.07, 0.07))
	p.Size, p.CFrame = size, ORIGEM * cf
	p.Color = Color3.new(math.clamp(ink[1].R * tone, 0, 1), math.clamp(ink[1].G * tone, 0, 1), math.clamp(ink[1].B * tone, 0, 1))
	p.Material, p.Transparency = ink[2], ink[3] or 0
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if o.solto then -- enfeite: nao bate em nada
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = size.Magnitude > 5 and ink[2] ~= Mat.Neon
	end
	p.Name = o.nome or "Peca"
	p.Parent = o.pai or zona
	return p
end

local SOLTO = { solto = true }
local CIL = Enum.PartType.Cylinder
-- cilindro em pe: raio, altura, centro
local function cil(r, h, cf, ink, o)
	o = table.clone(o or {})
	o.forma = CIL
	return P(V(h, r * 2, r * 2), cf * ang(0, 0, 90), ink, o)
end
local function cone(r, h, cf, ink, o)
	o = table.clone(o or {})
	local p = P(V(r * 1.4, h, r * 1.4), cf, ink, o)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType, mesh.MeshId = Enum.MeshType.FileMesh, "rbxassetid://1033714"
	mesh.Scale, mesh.Parent = V(r * 2 / 1.75, h / 0.73, r * 2 / 1.75), p
	return p
end

local function novaZona(name, parent)
	zona = Instance.new("Model")
	zona.Name, zona.Parent = name, parent
	return zona
end

-- agrupa o que fn desenhar num modelo proprio
local function grupo(name, fn, tag)
	local before = zona
	local model = Instance.new("Model")
	model.Name, model.Parent = name, before
	zona = model
	fn(model)
	zona = before
	if tag then
		CollectionService:AddTag(model, tag)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- chega inteiro ao cliente
	end
	return model
end

---------------------------------------------------------------- arquitetura

-- Piso com lajes soltas por cima: o de baixo segura, as de cima dao o desenho.
local function piso(x0, x1, z0, z1, y, tile, ink, second, holes)
	local cx, cz, w, d = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, math.abs(z1 - z0)
	if not holes then
		P(V(w, 4, d), C(cx, y - 2, cz), ESCURA, { nome = "Chao" })
	end
	local nx, nz = math.max(1, math.floor(w / tile + 0.5)), math.max(1, math.floor(d / tile + 0.5))
	local tx, tz = w / nx, d / nz
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local pick = if second and (i + k) % 2 == 0 then second else ink
			local x, z = x0 + tx * (i + 0.5), math.min(z0, z1) + tz * (k + 0.5)
			if not (holes and holes(x, z)) then
				P(V(tx - 0.14, 0.3, tz - 0.14), C(x, y - 0.1 + rnd:NextNumber(-0.04, 0.05), z) * ang(rnd:NextNumber(-0.25, 0.25), 0, rnd:NextNumber(-0.25, 0.25)), pick, { solto = true })
			end
		end
	end
end

-- Muro de a ate b (na base). aberturas = { { centro (studs desde a), largura, altura do comeco do arco } }; o = { ink, rodape, cornija, pedras, ameias }
local function muro(a, b, h, t, openings, o)
	o = o or {}
	local tone = rnd:NextNumber(0.94, 1.06) -- a parede inteira tem um tom so
	local ink = table.clone(o.ink or MURO)
	ink[1] = Color3.new(ink[1].R * tone, ink[1].G * tone, ink[1].B * tone)
	local long = (b - a).Magnitude
	local right = (b - a).Unit
	local base = CFrame.fromMatrix(a, right, Vector3.yAxis, right:Cross(Vector3.yAxis))
	local list = openings or {}
	table.sort(list, function(p, q)
		return p[1] < q[1]
	end)
	local at = 0
	local function slab(x0, x1, y0, y1)
		if x1 - x0 > 0.05 and y1 - y0 > 0.05 then
			P(V(x1 - x0, y1 - y0, t), base * C((x0 + x1) / 2, (y0 + y1) / 2, 0), ink, { nome = "Muro", igual = true })
		end
	end
	local function trim(x0, x1)
		if x1 - x0 < 0.3 then
			return
		end
		local x, w = (x0 + x1) / 2, x1 - x0
		if o.rodape ~= false then
			P(V(w, 1.6, t + 1), base * C(x, 0.8, 0), LISA)
			P(V(w, 0.5, t + 0.6), base * C(x, 1.85, 0), CLARA, SOLTO)
		end
		if o.pedras ~= false then -- pedras saltadas quebram a parede lisa
			for _ = 1, math.floor(w * h / 70) do
				local s = V(rnd:NextNumber(1.6, 3.4), rnd:NextNumber(0.8, 1.5), t + rnd:NextNumber(0.12, 0.4))
				if w > s.X + 1 then
					P(s, base * C(x + rnd:NextNumber(-w / 2 + s.X / 2, w / 2 - s.X / 2), rnd:NextNumber(3, h - 2), 0), if rnd:NextNumber() < 0.5 then LISA else PEDRA, SOLTO)
				end
			end
		end
	end
	for _, open in list do
		local x, w, spring = open[1], open[2], open[3]
		local r = w / 2
		slab(at, x - r, 0, h)
		trim(at, x - r)
		local sill = open[4] or 0 -- janela: parede ate o peitoril
		if sill > 0 then
			slab(x - r, x + r, 0, sill)
			P(V(w + 1, 0.5, t + 0.8), base * C(x, sill, 0), CLARA, SOLTO)
		end
		local n = math.max(6, math.floor(w / 1.3))
		for i = 0, n - 1 do -- enche em volta do arco
			local u0, u1 = -r + w * i / n, -r + w * (i + 1) / n
			local inner = math.min(math.abs(u0), math.abs(u1))
			slab(x + u0, x + u1, spring + math.sqrt(math.max(0, r * r - inner * inner)), h)
		end
		local stones = math.max(7, math.floor(w * 0.9))
		if stones % 2 == 0 then
			stones += 1
		end
		for i = 0, stones - 1 do -- aduelas
			local a2 = PI * (i + 0.5) / stones
			local key = i == (stones - 1) / 2
			P(V(if key then 2 else 1.3, PI * (r + 0.6) / stones - 0.08, t + (if key then 1.4 else 0.9)), base * C(x + math.cos(a2) * (r + 0.55), spring + math.sin(a2) * (r + 0.55), 0) * CFrame.Angles(0, 0, a2), CLARA, SOLTO)
		end
		for s = -1, 1, 2 do -- ombreiras
			local y = sill
			local k = 0
			while y < spring - 0.2 do
				local tall = math.min(1.7, spring - y)
				P(V(if k % 2 == 0 then 1.7 else 1.1, tall - 0.08, t + 0.9), base * C(x + s * (r + (if k % 2 == 0 then 0.75 else 0.5)), y + tall / 2, 0), CLARA, SOLTO)
				y += tall
				k += 1
			end
		end
		at = x + r
	end
	slab(at, long, 0, h)
	trim(at, long)
	if o.cornija ~= false then
		P(V(long, 0.9, t + 1.2), base * C(long / 2, h - 0.45, 0), LISA, SOLTO)
		P(V(long, 0.5, t + 1.8), base * C(long / 2, h + 0.2, 0), CLARA, SOLTO)
	end
	if o.ameias then
		local n = math.floor(long / 3.6)
		for i = 0, n do
			for s = -1, 1, 2 do
				if s == 1 or o.ameias == 2 then
					P(V(2, 2.4, 1), base * C(long * i / n, h + 1.6, s * (t / 2 + 0.2)), PEDRA)
				end
			end
		end
	end
	return base
end

-- Arco transversal de pedra, de um lado ao outro do salao (nervura do teto)
local function nervura(x0, x1, y, rise, z, ink, thick)
	local n, w = 12, x1 - x0
	local before
	for i = 0, n do
		local a = PI * i / n
		local p = V((x0 + x1) / 2 - math.cos(a) * w / 2, y + math.sin(a) ^ 0.8 * rise, z)
		if before then
			P(V((p - before).Magnitude + 0.5, thick, thick * 1.1), CFrame.lookAt((p + before) / 2, p) * ang(0, 90, 0), ink, SOLTO)
		end
		before = p
	end
end

local function coluna(x, z, y, h, r, ink)
	ink = ink or LISA
	P(V(r * 3, 1.2, r * 3), C(x, y + 0.6, z), ink)
	P(V(r * 2.7, 0.8, r * 2.7), C(x, y + 1.6, z) * ang(0, 45, 0), CLARA, SOLTO)
	cil(r, h - 4, C(x, y + h / 2, z), ink, { nome = "Coluna" })
	for i = 0, 3 do -- colunetas
		local a = PI / 4 + i * PI / 2
		cil(r * 0.3, h - 4, C(x + math.cos(a) * r, y + h / 2, z + math.sin(a) * r), CLARA, SOLTO)
	end
	cil(r * 1.18, 0.7, C(x, y + h * 0.42, z), CLARA, SOLTO)
	cil(r * 1.25, 0.8, C(x, y + h - 2.3, z), CLARA, SOLTO)
	P(V(r * 2.9, 1, r * 2.9), C(x, y + h - 1.4, z) * ang(0, 45, 0), CLARA, SOLTO)
	P(V(r * 3.2, 1, r * 3.2), C(x, y + h - 0.5, z), ink, SOLTO)
end

-- Escada que sobe para -Z (no espaco de cf). Uma rampa invisivel segura, os degraus so aparecem.
local function escada(cf, w, h, d, ink, rail)
	local n = math.max(2, math.floor(h / 1 + 0.5))
	for i = 1, n do
		local y, z = h * i / n, -d * (i - 0.5) / n
		P(V(w, y, d / n), cf * C(0, y / 2, z), ink or LAJE, SOLTO)
		P(V(w + 0.3, 0.25, d / n + 0.3), cf * C(0, y - 0.1, z + 0.1), CLARA, SOLTO)
	end
	local ramp = P(V(w, h, d), cf * C(0, h / 2, -d / 2) * ang(0, 180, 0), ESCURA, { cunha = true, nome = "Rampa" })
	ramp.Transparency, ramp.CastShadow = 1, false
	if rail then
		for s = -1, 1, 2 do
			local slope = math.atan2(h, d)
			P(V(1, 3.4, math.sqrt(h * h + d * d)), cf * C(s * (w / 2 + 0.5), h / 2 + 1, -d / 2) * CFrame.Angles(slope, 0, 0), LISA)
			P(V(1.5, 0.5, math.sqrt(h * h + d * d) + 0.5), cf * C(s * (w / 2 + 0.5), h / 2 + 2.9, -d / 2) * CFrame.Angles(slope, 0, 0), CLARA, SOLTO)
		end
	end
end

local function torre(x, z, y, r, h, roof)
	cil(r + 1, 3, C(x, y + 1.5, z), LISA)
	cil(r, h, C(x, y + h / 2, z), MURO, { nome = "Torre" })
	for _, k in { 0.3, 0.62 } do
		cil(r + 0.4, 0.9, C(x, y + h * k, z), CLARA, SOLTO)
	end
	for i = 1, math.floor(r * h / 26) do -- pedras saltadas
		local a = rnd:NextNumber(0, 2 * PI)
		P(V(rnd:NextNumber(1.4, 2.6), rnd:NextNumber(0.8, 1.4), 0.9), C(x, y + rnd:NextNumber(4, h - 3), z) * CFrame.Angles(0, a, 0) * C(0, 0, -r + 0.25), if i % 2 == 0 then LISA else PEDRA, SOLTO)
	end
	cil(r + 1.4, 1.4, C(x, y + h, z), LISA)
	cil(r + 1.9, 0.6, C(x, y + h + 0.9, z), CLARA, SOLTO)
	local n = math.floor(r * 1.5)
	for i = 0, n - 1 do
		local turn = C(x, y + h, z) * CFrame.Angles(0, 2 * PI * i / n, 0)
		P(V(2, 2.8, 1), turn * C(0, 2.4, -r - 1), PEDRA, SOLTO)
		P(V(0.9, 1.6, 1.6), turn * C(0, -1.4, -r - 0.5), CLARA, SOLTO) -- misulas
	end
	for i = 0, 2 do -- seteiras com luz la dentro
		local turn = C(x, y + h * (0.28 + 0.24 * i), z) * CFrame.Angles(0, PI + i * 0.9 - 0.9, 0)
		P(V(1.6, 5, 0.6), turn * C(0, 0, -r), ESCURA, SOLTO)
		P(V(0.5, 3.8, 0.3), turn * C(0, 0, -r - 0.25), FOGO, SOLTO)
	end
	if roof then
		cil(r - 0.6, 5, C(x, y + h + 3, z), MURO, SOLTO)
		cone(r + 1.2, roof, C(x, y + h + 5.4 + roof / 2, z), TELHA, SOLTO)
		cil(0.16, 7, C(x, y + h + 5.4 + roof + 2, z), FERRO, SOLTO)
		P(V(0.1, 2.2, 4.4), C(x, y + h + 5.4 + roof + 4, z + 2.3) * ang(0, rnd:NextNumber(-20, 20), 0), PANO, SOLTO)
	end
end

---------------------------------------------------------------- enfeites

local function luz(p, range, bright, color, shadows)
	local l = Instance.new("PointLight")
	-- menos da metade da forca: as luzes se somam e, cheias, estouravam em branco no corredor e no trono
	l.Range, l.Brightness, l.Color, l.Shadows, l.Parent = range, bright * 0.34, color or rgb(255, 178, 112), shadows or false, p
	return l
end

local function chama(p, size, color)
	local e = Instance.new("ParticleEmitter")
	e.Name, e.Texture = "Chama", "rbxasset://textures/particles/fire_main.dds"
	local hot = color or rgb(255, 150, 60)
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hot:Lerp(Color3.new(1, 1, 0.8), 0.5)), ColorSequenceKeypoint.new(0.45, hot), ColorSequenceKeypoint.new(1, hot:Lerp(Color3.new(0.2, 0, 0), 0.6)) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(0.35, size * 1.15), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.3, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(0.4, 0.75), 16, NumberRange.new(size * 1.6, size * 2.6)
	e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(9, 9)
	e.Rotation, e.RotSpeed, e.LightEmission, e.LightInfluence = NumberRange.new(-20, 20), NumberRange.new(-60, 60), 0.9, 0
	e.Parent = p
	local s = Instance.new("ParticleEmitter")
	s.Name, s.Texture, s.Color = "Fagulhas", "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(hot)
	s.Size, s.Lifetime, s.Rate = NumberSequence.new(size * 0.12, 0), NumberRange.new(0.8, 1.6), 3
	s.Speed, s.SpreadAngle, s.Acceleration = NumberRange.new(2, 4), Vector2.new(30, 30), V(0, 2, 0)
	s.LightEmission, s.LightInfluence, s.Parent = 1, 0, p
end

-- Tocha na parede: cf no muro, -Z para dentro da sala
local function tocha(cf, color)
	grupo("Tocha", function()
		P(V(0.9, 2.2, 0.3), cf * C(0, 0, -0.1), FERRO, SOLTO)
		P(V(0.3, 0.3, 1.5), cf * C(0, -0.4, -0.9) * ang(20, 0, 0), FERRO, SOLTO)
		cil(0.28, 1.9, cf * C(0, 0.2, -1.6) * ang(8, 0, 0), VIGA, SOLTO)
		cil(0.5, 0.5, cf * C(0, 1.1, -1.7), FERRO, SOLTO)
		local core = P(V(0.5, 0.6, 0.5), cf * C(0, 1.5, -1.7), if color then { color, Mat.Neon } else FOGO, { solto = true, forma = Enum.PartType.Ball, nome = "Brasa" })
		chama(core, 1.5, color)
		luz(core, 26, 1.5, color)
	end, "Tocha")
end

local function braseiro(x, y, z, big, color)
	grupo("Braseiro", function()
		local k = big or 1
		for i = 0, 2 do
			P(V(0.3, 3.4, 0.3) * k, C(x, y + 1.6 * k, z) * ang(0, i * 120, 0) * C(0, 0, -0.9 * k) * ang(-14, 0, 0), FERRO, SOLTO)
		end
		cil(1.5 * k, 0.9 * k, C(x, y + 3.2 * k, z), FERRO, { nome = "Bacia" })
		cil(1.7 * k, 0.3 * k, C(x, y + 3.7 * k, z), FERRUGEM, SOLTO)
		local core = cil(1.3 * k, 0.35 * k, C(x, y + 3.75 * k, z), if color then { color, Mat.Neon } else FOGO, { solto = true, nome = "Brasa" })
		local spot = P(V(1, 0.2, 1) * k, C(x, y + 4 * k, z), { rgb(255, 255, 255), Mat.SmoothPlastic, 1 }, SOLTO)
		chama(spot, 3 * k, color)
		luz(core, 34, 2, color, k > 1.2)
	end, "Tocha")
end

-- Estandarte pendurado: coroa partida sobre um losango
local function estandarte(cf, w, h, ink)
	ink = ink or PANO
	P(V(w + 1, 0.3, 0.3), cf * C(0, 0.1, 0), FERRO, SOLTO)
	for s = -1, 1, 2 do
		P(V(0.5, 0.5, 0.5), cf * C(s * (w + 1) / 2, 0.1, 0), OURO, SOLTO)
		P(V(0.16, h * 0.45, w / 2), cf * C(s * w / 4, -h * 0.725, 0) * ang(0, -90 * s, 0) * ang(0, 0, 180), ink, { solto = true, cunha = true }) -- ponta
		P(V(0.14, h * 0.5, 0.2), cf * C(s * (w / 2 - 0.2), -h * 0.25, 0), OURO, SOLTO)
	end
	P(V(w, h * 0.5, 0.16), cf * C(0, -h * 0.25, 0), ink, SOLTO)
	local k = w / 5
	P(V(1.5, 1.5, 0.24) * V(k, k, 1), cf * C(0, -h * 0.42, 0) * ang(0, 0, 45), OURO, SOLTO)
	P(V(0.9, 0.9, 0.3) * V(k, k, 1), cf * C(0, -h * 0.42, 0) * ang(0, 0, 45), ink, SOLTO)
	P(V(2.6 * k, 0.4 * k, 0.24), cf * C(0, -h * 0.22, 0), OURO, SOLTO)
	for i = -1, 1 do
		if i ~= 1 then
			P(V(0.4 * k, (1.3 - math.abs(i) * 0.3) * k, 0.24), cf * C(i * 1.05 * k, -h * 0.22 + 0.6 * k, 0) * ang(0, 0, -i * 10), OURO, SOLTO)
		end
	end
	P(V(0.4 * k, 0.5 * k, 0.24), cf * C(1.05 * k, -h * 0.22 + 0.35 * k, 0) * ang(0, 0, 24), OURO, SOLTO)
end

-- Vitral: cacos de vidro aceso dentro de um arco
local function vitral(cf, w, h, color)
	local r = w / 2
	P(V(w + 0.6, h, 0.3), cf * C(0, h / 2, 0.3), ESCURA, SOLTO)
	local nx, ny = 3, math.floor((h + r) / 2.6)
	for i = 0, nx - 1 do
		for k = 0, ny - 1 do
			local x, y = -r + w * (i + 0.5) / nx, (h + r) * (k + 0.5) / ny
			local top = h + math.sqrt(math.max(0, r * r - (math.abs(x) + w / nx / 2 - 0.3) ^ 2))
			if y + 1 < top + 0.9 then
				local tone = rnd:NextNumber()
				local ink = if tone < 0.55 then color elseif tone < 0.8 then color:Lerp(rgb(255, 190, 90), 0.7) else color:Lerp(rgb(40, 30, 80), 0.7)
				P(V(w / nx - 0.24, (h + r) / ny - 0.24, 0.2), cf * C(x, y, 0), { ink, Mat.Neon, 0.25 }, { solto = true, igual = true })
			end
		end
	end
	for i = -1, 1 do
		P(V(0.3, h + math.sqrt(math.max(0, r * r - (i * r * 0.66) ^ 2)), 0.5), cf * C(i * r * 0.66, (h + math.sqrt(math.max(0, r * r - (i * r * 0.66) ^ 2))) / 2, 0), FERRO, SOLTO)
	end
	local glow = P(V(w * 0.8, h * 0.8, 0.1), cf * C(0, h * 0.6, -0.5), { color, Mat.SmoothPlastic, 1 }, SOLTO)
	local s = Instance.new("SurfaceLight")
	s.Face, s.Angle, s.Range, s.Brightness, s.Color, s.Parent = Enum.NormalId.Front, 110, 40, 1.6, color, glow
end

-- Cavaleiro de pedra com a espada fincada, olhando para -Z de cf
local function estatua(cf, k, eyes)
	local function E(size, at, ink, o)
		P(size * k, cf * CFrame.new(at.Position * k) * at.Rotation, ink or CLARA, o or SOLTO)
	end
	P(V(5, 2.4, 5) * k, cf * C(0, 1.2 * k, 0), LISA)
	P(V(5.6, 0.6, 5.6) * k, cf * C(0, 2.5 * k, 0), CLARA)
	P(V(4, 6, 3) * k, cf * C(0, 5.6 * k, 0), { CLARA[1], CLARA[2], 1 }) -- corpo solido
	for s = -1, 1, 2 do
		E(V(1.1, 2.6, 1.2), C(0.6 * s, 4, 0))
		E(V(1.2, 0.5, 1.6), C(0.6 * s, 3, -0.1))
		E(V(1, 2.1, 1.1), C(1.25 * s, 6.5, -0.45) * ang(38, 0, -16 * s))
		E(V(1.7, 0.9, 1.7), C(1.45 * s, 7.55, 0) * ang(0, 0, -14 * s), LISA)
		E(V(0.34, 0.14, 0.1), C(0.24 * s, 8.5, -0.66), if eyes then RUBRO else ESCURA)
	end
	E(V(2.1, 2.5, 1.2), C(0, 6.5, 0))
	E(V(2.3, 0.5, 1.4), C(0, 5.4, 0), LISA)
	E(V(2.4, 4.8, 0.3), C(0, 5.2, 0.8) * ang(-6, 0, 0), LISA)
	E(V(1.2, 1.35, 1.25), C(0, 8.4, 0))
	E(V(0.3, 0.5, 1.5), C(0, 9.2, 0), LISA)
	E(V(0.5, 4.6, 0.2), C(0, 4.9, -1.35), LISA)
	E(V(1.9, 0.3, 0.4), C(0, 6.5, -1.35), LISA)
end

local function barril(x, y, z, side)
	local cf = C(x, y + (if side then 1.3 else 1.6), z) * ang(if side then 90 else 0, rnd:NextNumber(0, 360), 0)
	cil(1.25, 3.2, cf, TABUA, { nome = "Barril" })
	for _, h in { -1.1, 0, 1.1 } do
		cil(1.32, 0.25, cf * C(0, h, 0), FERRUGEM, SOLTO)
	end
end
local function caixa(x, y, z, s)
	local cf = C(x, y + s / 2, z) * ang(0, rnd:NextNumber(-25, 25), 0)
	P(V(s, s, s), cf, TABUA, { nome = "Caixa" })
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			P(V(0.35, s + 0.16, 0.35), cf * C(a * s / 2, 0, b * s / 2), VIGA, SOLTO)
			P(V(s + 0.16, 0.35, 0.35), cf * C(0, a * s / 2, b * s / 2), VIGA, SOLTO)
		end
	end
end

local function corrente(top, bottom)
	local n = math.max(2, math.floor((top - bottom).Magnitude / 1.1))
	for i = 0, n - 1 do
		local p = top:Lerp(bottom, (i + 0.5) / n)
		P(V(0.5, (top - bottom).Magnitude / n + 0.3, 0.16), CFrame.lookAt(p, bottom) * ang(90, 0, 0) * ang(0, i * 90, 0), FERRO, SOLTO)
	end
end

local function lustre(x, y, z, r, drop)
	grupo("Lustre", function()
		corrente(V(x, y + drop, z), V(x, y + 1.6, z))
		local n = 8
		for i = 0, n - 1 do
			local turn = C(x, y, z) * CFrame.Angles(0, 2 * PI * i / n, 0)
			P(V(2 * r * math.tan(PI / n) + 0.3, 0.5, 0.5), turn * C(0, 0, -r), FERRO, SOLTO)
			cil(0.2, 1, turn * C(0, 0.8, -r), { rgb(222, 208, 176), Mat.SmoothPlastic }, SOLTO)
			P(V(0.26, 0.5, 0.26), turn * C(0, 1.5, -r), FOGO, { solto = true, forma = Enum.PartType.Ball })
			if i % 2 == 0 then
				P(V(0.2, 0.2, r + 0.4), turn * C(0, 0.9, -r / 2) * ang(-22, 0, 0), FERRO, SOLTO)
			end
		end
		local core = P(V(0.6, 0.6, 0.6), C(x, y + 1, z), { rgb(255, 190, 110), Mat.SmoothPlastic, 1 }, { solto = true, nome = "Brasa" })
		luz(core, 40, 1.5, rgb(255, 184, 112))
	end, "Tocha")
end

local function mesa(x, y, z, long)
	P(V(5, 0.6, long), C(x, y + 3.2, z), TABUA)
	for s = -1, 1, 2 do
		P(V(4, 2.9, 0.8), C(x, y + 1.45, z + s * (long / 2 - 2)), VIGA)
		P(V(1.6, 0.4, long - 1), C(x + s * 4.2, y + 1.7, z), TABUA)
		for e = -1, 1, 2 do
			P(V(1.2, 1.5, 0.5), C(x + s * 4.2, y + 0.75, z + e * (long / 2 - 2)), VIGA, SOLTO)
		end
	end
	P(V(2.4, 0.06, long + 0.4), C(x, y + 3.54, z), PANO, SOLTO)
	for i = 1, math.floor(long / 2.4) do
		local at = z - long / 2 + 2.4 * i - 1
		local s = if i % 2 == 0 then 1 else -1
		cil(0.7, 0.12, C(x + 1.5 * s, y + 3.6, at), OURO, SOLTO)
		if i % 3 == 0 then
			cil(0.16, 1.1, C(x, y + 4.1, at), OURO, SOLTO)
			cil(0.13, 0.7, C(x, y + 5, at), { rgb(230, 218, 190), Mat.SmoothPlastic }, SOLTO)
			P(V(0.2, 0.4, 0.2), C(x, y + 5.5, at), FOGO, SOLTO)
		else
			cil(0.28, 0.7, C(x + 1.8 * s, y + 3.9, at + 0.9) * ang(if i % 4 == 1 then 90 else 0, 30 * i, 0), OURO, SOLTO)
		end
	end
end

-- Cavalete com armas
local function cavalete(cf)
	P(V(7, 0.4, 0.5), cf * C(0, 3.4, 0), VIGA, SOLTO)
	P(V(7, 0.4, 1.2), cf * C(0, 0.6, 0), VIGA, SOLTO)
	P(V(7, 3.6, 1.4), cf * C(0, 1.8, 0), { rgb(0, 0, 0), Mat.SmoothPlastic, 1 })
	for s = -1, 1, 2 do
		P(V(0.5, 4, 0.5), cf * C(s * 3.4, 2, 0), VIGA, SOLTO)
	end
	for i = -2, 2 do
		local at = cf * C(i * 1.3, 2.6, -0.4) * ang(-8, 0, 0)
		if i % 2 == 0 then
			P(V(0.35, 3.6, 0.12), at, FERRO, SOLTO)
			P(V(1.3, 0.2, 0.3), at * C(0, 1.5, 0), OURO, SOLTO)
			P(V(0.2, 0.9, 0.2), at * C(0, 2.1, 0), VIGA, SOLTO)
		else
			cil(0.12, 6.4, at * C(0, 1.2, 0), VIGA, SOLTO)
			cone(0.3, 1.1, at * C(0, 4.9, 0), FERRO, SOLTO)
		end
	end
end

local function galho(from, way, long, r, level)
	local to = from + way * long
	P(V(r * 2, long + r, r * 2), CFrame.lookAt((from + to) / 2, to) * ang(90, rnd:NextNumber(0, 90), 0), { rgb(44, 38, 40), Mat.Wood }, if level == 0 then {} else SOLTO)
	if level < 3 then
		for _ = 1, if level == 0 then 4 else 2 do
			local bend = V(rnd:NextNumber(-1, 1), rnd:NextNumber(-0.1, 0.7), rnd:NextNumber(-1, 1))
			galho(from + way * long * rnd:NextNumber(0.7, 1), (way * 0.55 + bend * 0.8).Unit, long * rnd:NextNumber(0.5, 0.72), r * 0.55, level + 1)
		end
	end
end

local function entulho(x, y, z, spread, n)
	for _ = 1, n do
		local s = rnd:NextNumber(0.5, 2)
		P(V(s, s * 0.7, s * 1.2), C(x + rnd:NextNumber(-spread, spread), y + s * 0.2, z + rnd:NextNumber(-spread, spread)) * ang(rnd:NextNumber(-30, 30), rnd:NextNumber(0, 360), rnd:NextNumber(-30, 30)), PEDRA, SOLTO)
	end
end

local function rocha(at, size)
	P(size, C(at) * ang(rnd:NextNumber(-16, 16), rnd:NextNumber(0, 360), rnd:NextNumber(-16, 16)), ROCHA, { nome = "Rocha" })
end

local function guardaCorpo(a, b, y)
	local long = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b)
	local top = P(V(1, 0.6, long), cf * C(0, y + 3.2, 0), CLARA)
	P(V(0.8, 0.5, long), cf * C(0, y + 0.3, 0), LISA)
	local wall = P(V(0.8, 3.4, long), cf * C(0, y + 1.7, 0), { rgb(0, 0, 0), Mat.SmoothPlastic, 1 })
	wall.CastShadow = false
	top.CanQuery, wall.CanQuery = false, false -- segura o corpo, mas tiros e mira passam por cima
	local n = math.max(1, math.floor(long / 1.9))
	for i = 0, n do
		cil(0.3, 2.7, cf * C(0, y + 1.7, -long / 2 + long * i / n), LISA, SOLTO)
	end
end

---------------------------------------------------------------- portoes e mecanismos

local portoes, salas

-- Grade de ferro que sobe. A raiz fica ancorada e o resto soldado nela: quem abre so move a raiz.
local function soldar(model, root)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = root, p, p
			p.Anchored, p.Massless = false, true
		end
	end
	model.PrimaryPart = root
end

local function grade(name, cf, w, h)
	local before = zona
	zona = portoes
	local model = grupo(name, function()
		local root = P(V(w, h, 0.9), cf * C(0, h / 2, 0), { rgb(0, 0, 0), Mat.SmoothPlastic, 1 }, { nome = "Raiz" })
		root.CastShadow = false
		local nx, ny = math.floor(w / 1.7), math.floor(h / 2.4)
		for i = 0, nx do
			P(V(0.5, h, 0.4), cf * C(-w / 2 + w * i / nx, h / 2, 0), FERRO, SOLTO)
			cone(0.4, 1.2, cf * C(-w / 2 + w * i / nx, -0.5, 0) * ang(180, 0, 0), FERRO, SOLTO)
		end
		for k = 1, ny do
			P(V(w, 0.45, 0.6), cf * C(0, h * k / ny - 0.4, 0), FERRUGEM, SOLTO)
		end
	end)
	soldar(model, model.Raiz)
	model:SetAttribute("Move", V(0, h + 0.5, 0))
	model:SetAttribute("Tempo", 2.2)
	zona = before
end

-- Portao de duas folhas: cada folha gira na propria dobradica
local function folhas(name, cf, w, h, ink)
	local before = zona
	zona = portoes
	local set = Instance.new("Model")
	set.Name, set.Parent = name, portoes
	for s = -1, 1, 2 do
		local leaf = grupo(if s < 0 then "FolhaE" else "FolhaD", function()
			local hinge = cf * C(s * w / 2, 0, 0)
			P(V(0.6, h, 0.8), hinge * C(0, h / 2, 0), FERRO, { nome = "Raiz" })
			local half = w / 2
			for i = 0, 4 do
				local x = half * (i + 0.5) / 5
				P(V(half / 5 - 0.06, h, 1.1), hinge * C(-s * x, h / 2, 0), ink or TABUA, { nome = "Tabua" })
			end
			for _, k in { 0.12, 0.38, 0.64, 0.9 } do
				P(V(half - 0.1, 0.9, 1.5), hinge * C(-s * half / 2, h * k, 0), FERRO, SOLTO)
				for i = 0, 3 do
					P(V(0.5, 0.5, 1.8), hinge * C(-s * half * (i + 0.5) / 4, h * k, 0) * ang(0, 0, 45), OURO, SOLTO)
				end
			end
			P(V(0.5, 1.8, 2.2), hinge * C(-s * (half - 1), h * 0.48, 0), OURO, SOLTO)
		end)
		soldar(leaf, leaf.Raiz)
		leaf:SetAttribute("Gira", 96 * s)
		leaf.Parent = set
	end
	set:SetAttribute("Tempo", 2.8)
	zona = before
end

-- Parede de energia que fecha a sala durante a luta
local function selo(name, cf, w, h)
	local before = zona
	zona = portoes
	local p = P(V(w, h, 0.4), cf * C(0, h / 2, 0), { rgb(255, 40, 60), Mat.ForceField, 1 }, { nome = name, igual = true })
	p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
	p:SetAttribute("Selo", true)
	zona = before
end

-- Volume da sala com os pontos dos inimigos: { tipo, onda, x, z, y?, olha? }
local function sala(name, x0, x1, z0, z1, y, h, points, attributes)
	local before = zona
	zona = salas
	local box = P(V(x1 - x0, h, math.abs(z1 - z0)), C((x0 + x1) / 2, y + h / 2, (z0 + z1) / 2), { rgb(255, 80, 80), Mat.SmoothPlastic, 1 }, { nome = name })
	box.CanCollide, box.CanQuery, box.CanTouch, box.CastShadow = false, false, false, false
	for k, v in attributes or {} do
		box:SetAttribute(k, v)
	end
	for _, q in points or {} do
		local a = Instance.new("Attachment")
		a.Name = q[1]
		a.Visible = true
		a.Parent = box
		a.WorldCFrame = ORIGEM * C(q[3], (q[5] or y) + 3, q[4]) * ang(0, q[6] or 180, 0)
		a:SetAttribute("Onda", q[2])
	end
	zona = before
end

-- pedestal das gargulas: dormem aqui de estatua ate a onda delas (o ponto na sala fica em y = ALTO)
local ALTO = 4.4
local function pedestal(x, z)
	P(V(5.6, 0.8, 5.6), C(x, 0.4, z), LISA)
	P(V(4.4, 2.8, 4.4), C(x, 2.2, z), PEDRA)
	P(V(5.4, 0.8, 5.4), C(x, 4, z), CLARA)
	for i = 0, 3 do
		P(V(1.1, 1.1, 0.3), C(x, 2.2, z) * ang(0, i * 90, 0) * C(0, 0, -2.25) * ang(0, 0, 45), RUBRO, SOLTO)
	end
end
local function ponto(name, x, y, z, turn)
	local before = zona
	zona = salas
	local p = P(V(4, 1, 4), C(x, y, z) * ang(0, turn or 0, 0), { rgb(90, 200, 255), Mat.SmoothPlastic, 1 }, { nome = name })
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	zona = before
end

local function espinhos(x, y, z, size, phase, period)
	local model = grupo("Espinhos", function()
		P(V(size, 0.4, size), C(x, y - 0.14, z), FERRUGEM, { solto = true, nome = "Placa" })
		local root = P(V(size - 0.6, 0.3, size - 0.6), C(x, y - 3, z), FERRO, { solto = true, nome = "Base" })
		local n = math.floor(size / 1.5)
		for i = 0, n - 1 do
			for k = 0, n - 1 do
				local at = C(x - size / 2 + size * (i + 0.5) / n, 0, z - size / 2 + size * (k + 0.5) / n)
				P(V(0.7, 0.06, 0.7), at * C(0, y + 0.07, 0), { rgb(12, 12, 16), Mat.SmoothPlastic }, SOLTO)
				cone(0.3, 2.9, at * C(0, y - 1.55, 0), { rgb(168, 170, 180), Mat.Metal }, { solto = true, nome = "Ponta" }).Parent = root
			end
		end
		for _, p in root:GetChildren() do
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = root, p, p
			p.Anchored, p.Massless = false, true
		end
	end, "Espinhos")
	model:SetAttribute("Fase", phase)
	model:SetAttribute("Periodo", period)
	model:SetAttribute("Lado", size)
end

local function pendulo(x, y, z, long, phase, period)
	local model = grupo("Pendulo", function(model)
		local pivot = C(x, y, z)
		P(V(2, 1.6, 2.4), pivot * C(0, 0.9, 0), FERRO, SOLTO)
		local root = P(V(0.6, 0.6, 1.6), pivot, FERRO, { solto = true, nome = "Eixo" })
		local arm = Instance.new("Model")
		arm.Name, arm.Parent = "Braco", model
		local before = zona
		zona = arm
		P(V(0.6, long - 3, 0.6), pivot * C(0, -(long - 3) / 2, 0), FERRO, SOLTO)
		P(V(1.5, 2, 1), pivot * C(0, -long + 3, 0), FERRUGEM, SOLTO)
		-- lamina em meia-lua
		for i = -4, 4 do
			local a = math.rad(i * 15)
			P(V(1.9, 2.5 - math.abs(i) * 0.16, 0.35), pivot * C(0, -long + 4.4, 0) * CFrame.Angles(0, 0, a) * C(0, -3.1, 0), { rgb(118, 120, 130), Mat.Metal }, SOLTO)
			P(V(1.8, 0.7, 0.14), pivot * C(0, -long + 4.4, 0) * CFrame.Angles(0, 0, a) * C(0, -4.5 + math.abs(i) * 0.08, 0), { rgb(206, 208, 216), Mat.Metal }, SOLTO)
		end
		zona = before
		for _, p in arm:GetDescendants() do
			if p:IsA("BasePart") then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1, w.Parent = root, p, p
				p.Anchored, p.Massless = false, true
			end
		end
	end, "Pendulo")
	model:SetAttribute("Fase", phase)
	model:SetAttribute("Periodo", period)
	model:SetAttribute("Comprimento", long)
	model:SetAttribute("Angulo", 52)
	model:SetAttribute("Centro", (ORIGEM * C(x, y, z)).Position)
end

-- Cabeca de gargula na parede que cospe flechas para -Z de cf
local function seteira(cf, phase, period, reach)
	local model = grupo("Seteira", function()
		P(V(2.6, 2.8, 0.8), cf * C(0, 0, -0.2), LISA, SOLTO)
		P(V(1.8, 1.7, 1.4), cf * C(0, 0.1, -0.9), CLARA, SOLTO)
		P(V(1, 0.7, 0.3), cf * C(0, -0.35, -1.55), { rgb(8, 8, 10), Mat.SmoothPlastic }, { solto = true, nome = "Boca" })
		for s = -1, 1, 2 do
			P(V(0.35, 0.22, 0.2), cf * C(s * 0.45, 0.5, -1.6) * ang(0, 0, 18 * s), RUBRO, SOLTO)
			cone(0.3, 1.1, cf * C(s * 0.75, 1.2, -0.9) * ang(0, 0, -18 * s), CLARA, SOLTO)
		end
	end, "Seteira")
	model:SetAttribute("Fase", phase)
	model:SetAttribute("Periodo", period)
	model:SetAttribute("Alcance", reach)
	model:SetAttribute("Saida", ORIGEM * cf * C(0, -0.35, -1.8))
end

local function prompt(part, action, object, hold)
	local q = Instance.new("ProximityPrompt")
	q.ActionText, q.ObjectText, q.HoldDuration = action, object, hold or 0.4
	q.MaxActivationDistance, q.RequiresLineOfSight, q.Parent = 11, false, part
	return q
end

local function alavanca(cf, name, label)
	local model = grupo(name, function()
		P(V(2.4, 3.4, 0.7), cf * C(0, 0, -0.2), LISA, SOLTO)
		P(V(0.7, 2.6, 0.5), cf * C(0, 0, -0.55), FERRUGEM, SOLTO)
		local stick = P(V(0.35, 0.35, 2.8), cf * C(0, 0, -0.5) * ang(38, 0, 0) * C(0, 0, -1.2), FERRO, { solto = true, nome = "Cabo" })
		P(V(0.8, 0.8, 0.8), cf * C(0, 0, -0.5) * ang(38, 0, 0) * C(0, 0, -2.7), RUBRO, { solto = true, forma = Enum.PartType.Ball, nome = "Bola" })
		stick:SetAttribute("Eixo", ORIGEM * cf * C(0, 0, -0.5))
		prompt(stick, "Puxar", label)
	end, "Alavanca")
	return model
end

local function bau(x, y, z, turn, name, grand)
	local k = if grand then 1.6 else 1
	local cf = C(x, y, z) * ang(0, turn, 0)
	local model = grupo(name, function(model)
		P(V(4.4, 2, 2.8) * k, cf * C(0, 1 * k, 0), TABUA, { nome = "Caixa" })
		for _, sx in { -1.95, 0, 1.95 } do
			P(V(0.45, 2.08, 2.96) * k, cf * C(sx * k, 1 * k, 0), if grand then OURO else FERRO, SOLTO)
		end
		P(V(4.2, 0.1, 2.6) * k, cf * C(0, 2 * k, 0), { rgb(255, 196, 84), Mat.Neon }, { solto = true, nome = "Brilho" })
		local lid = Instance.new("Model")
		lid.Name, lid.Parent = "Tampa", model
		local before = zona
		zona = lid
		local hinge = P(V(4.4, 0.3, 0.3) * k, cf * C(0, 2.1 * k, 1.35 * k), FERRO, { solto = true, nome = "Dobradica" })
		for i = 0, 4 do -- tampa curva
			local a = PI * (i + 0.5) / 5
			P(V(4.4, 0.92, 0.3) * k, cf * C(0, 2.05 * k + math.sin(a) * 1.3 * k * 0.75, -math.cos(a) * 1.3 * k) * CFrame.Angles(-PI / 2 + a, 0, 0) * ang(0, 0, 0), TABUA, SOLTO)
			for _, sx in { -1.95, 0, 1.95 } do
				P(V(0.45, 0.96, 0.42) * k, cf * C(sx * k, 2.05 * k + math.sin(a) * 1.3 * k * 0.75, -math.cos(a) * 1.3 * k) * CFrame.Angles(-PI / 2 + a, 0, 0), if grand then OURO else FERRO, SOLTO)
			end
		end
		P(V(0.9, 1.1, 0.4) * k, cf * C(0, 2 * k, -1.5 * k), OURO, SOLTO)
		zona = before
		for _, p in lid:GetChildren() do
			if p ~= hinge then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1, w.Parent = hinge, p, p
				p.Anchored, p.Massless = false, true
			end
		end
		local q = prompt(model.Caixa, "Abrir", if grand then "Ba\u{FA} do rei" else "Ba\u{FA}", 0.6)
		q.Enabled = not grand
	end, "Bau")
	model:SetAttribute("Grande", grand or nil)
end

---------------------------------------------------------------- as partes do andar

local Z = {}

-- Beira do abismo: o portal larga o grupo numa ruina, de frente para o castelo
function Z.Beira(root)
	novaZona("1 Beira", root)
	piso(-26, 26, 22, -50, 0, 6, LAJE, PEDRA)
	for i = 1, 46 do -- a rocha que segura a beira
		local a = i / 46 * 2 * PI
		local x, z = math.cos(a) * rnd:NextNumber(26, 32), -14 + math.sin(a) * rnd:NextNumber(36, 42)
		if not (math.abs(x) < 9 and z < -40) then
			rocha(V(x, rnd:NextNumber(-9, -5), z), V(rnd:NextNumber(10, 18), rnd:NextNumber(12, 20), rnd:NextNumber(10, 16)))
		end
	end
	for i = 1, 9 do
		rocha(V(rnd:NextNumber(-14, 14), -16 - i * 9, -14 + rnd:NextNumber(-14, 14)), V(46 - i * 4, 16, 52 - i * 4.5))
	end
	-- portal: arco de pedra com a fenda acesa
	grupo("Portal", function()
		for i = 0, 12 do
			local a = PI * (i / 12) * 1.24 - 0.12 * PI
			P(V(3, 3.4, 3.4), C(math.cos(a) * 9, 8 + math.sin(a) * 9, 17) * CFrame.Angles(0, 0, a), if i % 3 == 0 then LISA else CLARA, SOLTO)
			if i % 3 == 0 then
				P(V(0.5, 1.6, 3.7), C(math.cos(a) * 9, 8 + math.sin(a) * 9, 17) * CFrame.Angles(0, 0, a), RUBRO, SOLTO)
			end
		end
		local gate = cil(7.6, 0.4, C(0, 8, 17) * ang(90, 0, 0), { rgb(120, 20, 46), Mat.Neon, 0.35 }, { solto = true, nome = "Fenda" })
		luz(gate, 34, 1.3, rgb(255, 60, 90))
		escada(C(0, 0, 9), 12, 1, 3, LAJE)
	end)
	for s = -1, 1, 2 do
		estatua(C(s * 15, 0, -30) * ang(0, -24 * s, 0), 1.15)
		braseiro(s * 8, 0, -44)
		for i = 0, 2 do -- colunas de um templo que ja caiu
			local h = ({ 15, 9, 5 })[i + 1] + (if s > 0 then -2 else 0)
			local x, z = s * 21, 10 - i * 15
			P(V(5, 1.4, 5), C(x, 0.7, z), LISA)
			cil(1.7, h, C(x, 1.4 + h / 2, z), CLARA, {})
			cil(1.5, 1.6, C(x, 1.9 + h, z) * ang(7, 40, 5), CLARA, SOLTO)
		end
	end
	cil(1.6, 9, C(13, 1.5, 0) * ang(0, 30, 90), CLARA, {})
	entulho(-12, 0, 4, 8, 16)
	entulho(16, 0, -14, 7, 12)
	galho(V(-18, 0, -12), V(0.12, 1, 0.05).Unit, 9, 0.9, 0)
	ponto("Inicio", 0, 3, 2)
	-- pilares de rocha perdidos na nevoa
	for i = 1, 26 do
		local s = if i % 2 == 0 then 1 else -1
		local x, z = s * rnd:NextNumber(85, 240), rnd:NextNumber(40, -620)
		if math.abs(x) < 130 and z < -150 then
			x = s * (150 + math.abs(x) * 0.5)
		end
		local h, top = rnd:NextNumber(90, 210), rnd:NextNumber(-20, 70)
		for k = 0, 3 do
			rocha(V(x + rnd:NextNumber(-5, 5), top - h * (k + 0.5) / 4, z + rnd:NextNumber(-5, 5)), V(1, 1.3, 1) * V(18 + k * 9, h / 4, 20 + k * 9) * rnd:NextNumber(0.9, 1.2))
		end
	end
end

-- Ponte sobre o abismo. Um trecho caiu: passa-se por um lado so.
function Z.Ponte(root)
	novaZona("2 Ponte", root)
	local function gone(x, z)
		return z < -96 and z > -112 and x > -1
	end
	piso(-8, 8, -48, -160, 0, 4, LAJE, PEDRA, gone)
	P(V(16, 4, 48), C(0, -2, -72), ESCURA)
	P(V(7, 4, 16), C(-4.5, -2, -104), ESCURA)
	P(V(16, 4, 54), C(0, -2, -139), ESCURA)
	for i = 0, 5 do -- arcos de baixo e pilares
		local z = -58 - i * 18
		if i ~= 2 then
			for k = 0, 8 do
				local a = PI * (k + 0.5) / 9
				P(V(if k % 2 == 0 then 15 else 14.4, 3, 1.9), C(0, -13 + math.sin(a) * 9, z - math.cos(a) * 8) * CFrame.Angles(PI / 2 - a, 0, 0) * ang(90, 0, 0), LISA, SOLTO)
			end
		end
		P(V(13, 130, 5), C(0, -70, z - 9), MURO)
		P(V(15, 3, 7), C(0, -12, z - 9), LISA, SOLTO)
	end
	for s = -1, 1, 2 do
		local x = s * 7.5
		if s < 0 then
			guardaCorpo(V(x, 0, -50), V(x, 0, -158), 0)
		else
			guardaCorpo(V(x, 0, -50), V(x, 0, -95), 0)
			guardaCorpo(V(x, 0, -113), V(x, 0, -158), 0)
		end
		for i = 0, 5 do
			local z = -52 - i * 21
			if not (s > 0 and z < -92 and z > -116) then
				P(V(2, 5, 2), C(s * 8, 2.5, z), LISA)
				P(V(2.5, 0.6, 2.5), C(s * 8, 5.2, z), CLARA, SOLTO)
				grupo("Lampiao", function()
					for k = 0, 3 do
						P(V(0.2, 1.9, 0.2), C(s * 8, 6.5, z) * ang(0, k * 90 + 45, 0) * C(0, 0, -0.85), FERRO, SOLTO)
					end
					cone(1.1, 1, C(s * 8, 7.9, z), FERRO, SOLTO)
					luz(P(V(0.8, 1, 0.8), C(s * 8, 6.4, z), FOGO, { solto = true, nome = "Brasa" }), 24, 1.3)
				end, "Tocha")
			end
		end
		corrente(V(s * 9, 6, -122), V(s * 15, 30, -160)) -- correntes da ponte levadica
	end
	entulho(3, 0, -92, 4, 7)
	entulho(3, 0, -116, 4, 7)
	sala("Ponte", -9, 9, -116, -158, -1, 24, { { "Cavaleiro", 1, -3.5, -138 }, { "Cavaleiro", 1, 3.5, -144 } }, { Ordem = 1, Titulo = "A Ponte", Abre = "PortaoCastelo", Aberta = true })
end

-- Muralha, torres e a grade
function Z.Fachada(root)
	novaZona("3 Fachada", root)
	piso(-22, 22, -160, -178, 0, 5, LAJE, PEDRA)
	muro(V(-74, 0, -172), V(74, 0, -172), 38, 8, { { 74, 13, 11 } }, { ameias = 2 })
	-- portal do castelo: corpo avancado entre duas torres
	muro(V(-16, 0, -164), V(16, 0, -164), 46, 7, { { 16, 13, 11 } }, { ameias = 2 })
	P(V(30, 4, 8), C(0, 44, -168), MURO)
	for s = -1, 1, 2 do
		torre(s * 20, -166, -6, 9, 62, 24)
		torre(s * 76, -174, -20, 11, 72, 26)
		torre(s * 48, -172, -14, 6.5, 62, 18)
		estandarte(C(s * 20, 42, -175.4) * ang(0, 180, 0) * C(0, 0, -18.7), 6.5, 20)
		tocha(C(s * 9.6, 9, -160.3) * ang(0, 180, 0))
		estatua(C(s * 14, 0, -158.5) * ang(0, 180, 0), 0.85, true)
		P(V(60, 70, 14), C(s * 46, -35.5, -174), ROCHA)
	end
	for i = 1, 30 do
		local x = rnd:NextNumber(-90, 90)
		if math.abs(x) > 24 then
			rocha(V(x, rnd:NextNumber(-26, -6), rnd:NextNumber(-170, -160)), V(rnd:NextNumber(10, 20), rnd:NextNumber(14, 26), rnd:NextNumber(8, 14)))
		end
	end
	P(V(44, 120, 20), C(0, -64, -172), ROCHA)
	for i = 1, 12 do
		rocha(V(rnd:NextNumber(-60, 60), rnd:NextNumber(-90, -30), -165), V(rnd:NextNumber(20, 34), 30, 20))
	end
	-- coroa partida sobre o portao
	local crown = C(0, 33, -159.9)
	P(V(12, 1.6, 0.8), crown, OURO, SOLTO)
	for i, x in { -5, -2.5, 0, 2.5 } do
		P(V(1.5, 4.4 - math.abs(x) * 0.2, 0.8), crown * C(x, 2.6, 0) * ang(0, 0, -x * 2), OURO, SOLTO)
		P(V(1, 1, 1), crown * C(x * 1.03, 5.3 - math.abs(x) * 0.15, 0) * ang(0, 0, 45), RUBRO, SOLTO)
	end
	P(V(1.5, 1.8, 0.8), crown * C(5, 1.4, 0) * ang(0, 0, 20), OURO, SOLTO)
	grade("PortaoCastelo", C(0, 0, -168), 13, 17.5)
end

-- Patio aberto: luta ao ar livre, com passarelas para os besteiros
function Z.Patio(root)
	novaZona("4 Patio", root)
	piso(-50, 50, -176, -276, 0, 7, LAJE, PEDRA)
	P(V(104, 60, 104), C(0, -34, -226), ROCHA)
	muro(V(50, 0, -176), V(50, 0, -276), 30, 5, nil, { ameias = 2 })
	muro(V(-50, 0, -276), V(-50, 0, -176), 30, 5, { { 30, 7, 7 } }, { ameias = 2 })
	muro(V(-50, 0, -276), V(50, 0, -276), 40, 6, { { 50, 12, 10 } }, { ameias = 2 })
	for s = -1, 1, 2 do
		torre(s * 50, -277, 0, 8, 52, 20)
		-- galeria de arcos ao longo do muro, com passarela em cima
		for i = 0, 5 do
			coluna(s * 38, -186 - i * 16, 0, 13, 1.1)
			if i < 5 then
				local from = V(s * 38, 9, -186 - i * 16)
				for k = 0, 8 do
					local a = PI * (k + 0.5) / 9
					local along = V(0, math.cos(a) * 5.4, -math.sin(a) * 7.2)
					P(V(2, 1.1, 2.6), CFrame.lookAlong(V(s * 38, 7.4 + math.sin(a) * 5.4, from.Z - 8 + math.cos(a) * 7.2), along), CLARA, SOLTO)
				end
			end
		end
		P(V(12, 1.4, 92), C(s * 43.4, 13.7, -226), LISA, { nome = "Passarela" })
		P(V(0.6, 0.6, 92), C(s * 37.2, 13.9, -226), CLARA, SOLTO)
		guardaCorpo(V(s * 37.6, 14.4, -192), V(s * 37.6, 14.4, -271), 0)
		for i = 0, 4 do
			tocha(C(s * 47.3, 7.5, -194 - i * 16) * ang(0, 90 * s, 0))
			estandarte(C(s * 47.2, 28, -194 - i * 16) * ang(0, 90 * s, 0), 4.5, 11)
		end
		braseiro(s * 11, 0, -268)
		estandarte(C(s * 14, 34, -272.6) * ang(0, 180, 0), 6, 18)
		vitral(C(s * 27, 14, -272.8) * ang(0, 180, 0), 6, 12, rgb(200, 40, 60))
	end
	-- uma escada para cada passarela
	for s = -1, 1, 2 do
		escada(C(s * 34, 0, -197.8) * ang(0, 180, 0), 5, 14.4, 17.2, LAJE, false)
		P(V(17, 1.4, 5), C(s * 40.9, 13.7, -178.2), LISA)
	end
	-- poco no centro
	grupo("Poco", function()
		for i = 0, 11 do
			P(V(2.6, 3.2, 1.4), C(0, 1.6, -226) * ang(0, i * 30, 0) * C(0, 0, -4.4), PEDRA)
		end
		cil(3.8, 0.3, C(0, 1.2, -226), { rgb(120, 16, 34), Mat.Neon, 0.35 }, SOLTO)
		for s = -1, 1, 2 do
			P(V(0.7, 8, 0.7), C(s * 4.4, 4, -226), VIGA)
			P(V(5.6, 0.4, 5), C(s * 2.4, 9.2, -226) * ang(0, 0, -s * 30), TELHA, SOLTO)
		end
		cil(0.4, 9, C(0, 7, -226) * ang(0, 0, 90), VIGA, SOLTO)
		corrente(V(0, 7, -226), V(0, 3, -226))
		luz(cil(3.6, 0.1, C(0, 1.5, -226), { rgb(255, 60, 80), Mat.SmoothPlastic, 1 }, SOLTO), 18, 1.4, rgb(255, 50, 70))
	end)
	galho(V(-22, 0, -204), V(0.1, 1, -0.1).Unit, 10, 1.1, 0)
	galho(V(24, 0, -252), V(-0.15, 1, 0.1).Unit, 9, 1, 0)
	for _, at in { V(-22, 0, -204), V(24, 0, -252) } do
		for i = 0, 7 do
			P(V(4.2, 1.4, 1.2), C(at) * ang(0, i * 45, 0) * C(0, 0.7, -4.6), LISA)
		end
		cil(4.4, 1, C(at + V(0, 0.4, 0)), TERRA, SOLTO)
	end
	-- carroca, armas e carga
	P(V(5, 0.5, 9), C(-28, 2.6, -250) * ang(-8, 24, 0), TABUA)
	for s = -1, 1, 2 do
		cil(2, 0.5, C(-28, 2, -249) * ang(0, 24, 0) * C(s * 2.9, 0, 0) * ang(0, 0, 90), VIGA, SOLTO)
		P(V(0.4, 1.6, 9), C(-28, 3.5, -250) * ang(-8, 24, 0) * C(s * 2.4, 0.2, 0), TABUA, SOLTO)
	end
	barril(-34, 0, -258) barril(-31, 0, -261) barril(-31.5, 0, -257.5, true)
	caixa(31, 0, -212, 3.4) caixa(33, 0, -216, 2.6) caixa(31.4, 3.4, -212.4, 2.2)
	cavalete(C(-33, 0, -222) * ang(0, -90, 0))
	cavalete(C(33, 0, -236) * ang(0, 90, 0))
	entulho(18, 0, -190, 8, 12)
	entulho(-16, 0, -262, 7, 10)
	grade("PortaoArmadilhas", C(0, 0, -276), 12, 16)
	selo("SeloPatio", C(0, 0, -172.5), 13, 17)
	pedestal(-21, -267) pedestal(21, -267)
	sala("Patio", -50, 50, -180, -273, -1, 34, {
		{ "Cavaleiro", 1, -14, -236 }, { "Cavaleiro", 1, 14, -236 }, { "Feiticeiro", 1, 0, -250 }, { "Besteiro", 1, 42, -232, 14.4, 130 },
		{ "Gargula", 2, -21, -267, ALTO }, { "Gargula", 2, 21, -267, ALTO }, { "Carrasco", 2, 0, -262 }, { "Cavaleiro", 2, 14, -250 }, { "Besteiro", 2, -42, -222, 14.4, 230 },
	}, { Ordem = 2, Titulo = "O P\u{E1}tio dos Ocos", Abre = "PortaoArmadilhas", Selo = "SeloPatio" })
	ponto("Ponto2", 0, 3, -184)
end

-- Corredor das armadilhas
function Z.Corredor(root)
	novaZona("5 Corredor", root)
	local z0, z1 = -279, -379
	piso(-9, 9, -276, -380, 0, 4.5, LAJE, MARMORE)
	muro(V(9, 0, z0), V(9, 0, z1), 24, 4, nil, {})
	muro(V(-9, 0, z1), V(-9, 0, z0), 24, 4, nil, {})
	P(V(26, 3, 102), C(0, 25.5, -329), ESCURA)
	for i = 0, 6 do
		local z = -284 - i * 15
		for s = -1, 1, 2 do
			P(V(1.4, 15, 2.4), C(s * 8.4, 7.5, z), LISA)
			P(V(2, 1.2, 3), C(s * 8.2, 15, z), CLARA, SOLTO)
		end
		nervura(-8.4, 8.4, 15.5, 7.5, z, CLARA, 1.3)
		if i < 6 then
			local s = if i % 2 == 0 then 1 else -1
			tocha(C(s * 6.9, 9, z - 7.5) * ang(0, 90 * s, 0))
			estandarte(C(-s * 6.8, 17, z - 7.5) * ang(0, -90 * s, 0), 4, 9, PANO_ESCURO)
		end
	end
	-- espinhos em xadrez, depois os pendulos, depois as gargulas
	for k = 0, 2 do
		for i = -1, 1 do
			espinhos(i * 5.4, 0, -292 - k * 6.4, 5, ((i + k) % 2) * 0.5 + k * 0.08, 3)
		end
	end
	for k = 0, 2 do
		pendulo(0, 21.5, -322 - k * 9, 18.6, k / 3, 2.9)
		for s = -1, 1, 2 do -- fenda na parede, por onde a lamina entra
			P(V(0.3, 15, 1.8), C(s * 6.95, 9.5, -322 - k * 9), { rgb(8, 8, 12), Mat.SmoothPlastic }, SOLTO)
			P(V(0.6, 15.6, 0.6), C(s * 6.9, 9.5, -323.2 - k * 9), LISA, SOLTO)
			P(V(0.6, 15.6, 0.6), C(s * 6.9, 9.5, -320.8 - k * 9), LISA, SOLTO)
		end
	end
	for k = 0, 3 do
		local s = if k % 2 == 0 then 1 else -1
		seteira(C(s * 6.9, 3.6, -350 - k * 6) * ang(0, 90 * s, 0), k * 0.25, 2, 15)
	end
	for k = 0, 1 do
		for i = -1, 1, 2 do
			espinhos(i * 4.1, 0, -353 - k * 12, 5, (i + 1) / 4 + k * 0.25, 2.6)
		end
	end
	entulho(-6, 0, -312, 2, 6)
	sala("Corredor", -9, 9, -281, -374, -1, 24, nil, { Titulo = "Corredor das L\u{E2}minas" })
end

-- Cela e cripta: passagem secreta do patio ao salao, sem armadilha e com um bau
function Z.Passagem(root)
	novaZona("6 Passagem", root)
	local low = -12
	-- porta no muro da esquerda do patio, escada que desce
	piso(-66, -47, -242, -250, 0, 4, LAJE)
	muro(V(-66, 0, -250.5), V(-47, 0, -250.5), 14, 2, nil, { cornija = false })
	muro(V(-47, 0, -241.5), V(-66, 0, -241.5), 14, 2, nil, { cornija = false })
	P(V(44, 2, 12), C(-69, 15, -246), ESCURA)
	escada(C(-84, low, -246) * ang(0, -90, 0), 8, 12, 18, LAJE, false)
	muro(V(-84, low, -250.5), V(-66, low, -250.5), 26, 2, nil, { cornija = false, rodape = false })
	muro(V(-66, low, -241.5), V(-84, low, -241.5), 26, 2, nil, { cornija = false, rodape = false })
	tocha(C(-58, 7, -242.6), nil)
	tocha(C(-74, 2, -242.6), nil)
	-- corredor das celas
	piso(-100, -84, -241, -340, low, 5, PEDRA, LAJE)
	muro(V(-84, low, -250), V(-84, low, -340), 13, 3, nil, { cornija = false })
	muro(V(-100, low, -340), V(-100, low, -240), 13, 3, nil, { cornija = false })
	muro(V(-84, low, -240), V(-100, low, -240), 13, 3, nil, { cornija = false })
	P(V(22, 2, 104), C(-92, low + 14, -290), ESCURA)
	for i = 0, 4 do
		local z = -256 - i * 16
		nervura(-98.4, -85.6, low + 8, 4.6, z, LISA, 1)
		tocha(C(if i % 2 == 0 then -85.6 else -98.4, low + 7, z - 8) * ang(0, if i % 2 == 0 then 90 else -90, 0), rgb(120, 190, 255))
		local s = if i % 2 == 0 then -1 else 1 -- nicho com grade e um resto de prisioneiro
		local x = if s < 0 then -98.2 else -85.8
		P(V(0.4, 9, 8), C(x, low + 4.6, z - 8), { rgb(10, 10, 14), Mat.SmoothPlastic }, SOLTO)
		for k = -3, 3 do
			cil(0.16, 9, C(x - s * 0.5, low + 4.6, z - 8 + k * 1.15), FERRUGEM, SOLTO)
		end
		P(V(0.5, 0.6, 8.4), C(x - s * 0.5, low + 9, z - 8), FERRO, SOLTO)
		corrente(V(x - s * 1.4, low + 9, z - 3), V(x - s * 1.4, low + 4, z - 3))
	end
	entulho(-92, low, -300, 6, 14)
	barril(-87, low, -262) caixa(-97, low, -286, 2.8)
	-- cripta com sarcofagos e o bau
	piso(-108, -76, -340, -372, low, 5, MARMORE, LAJE)
	muro(V(-76, low, -340), V(-76, low, -372), 18, 3, { { 24, 7, 6 } }, {})
	muro(V(-108, low, -372), V(-108, low, -340), 18, 3, nil, {})
	muro(V(-76, low, -372), V(-108, low, -372), 18, 3, nil, {})
	muro(V(-108, low, -340), V(-76, low, -340), 18, 3, { { 16, 9, 7 } }, {})
	P(V(36, 2, 36), C(-92, low + 19, -356), ESCURA)
	for s = -1, 1, 2 do
		P(V(4, 2.6, 8.5), C(-92 + s * 9, low + 1.3, -356), LISA)
		P(V(4.6, 0.7, 9.1), C(-92 + s * 9, low + 2.9, -356) * ang(0, s * 4, 0), CLARA)
		P(V(0.5, 0.3, 5.4), C(-92 + s * 9, low + 3.4, -356) * ang(0, s * 4, 0), FERRO, SOLTO)
		P(V(2, 0.3, 0.5), C(-92 + s * 9, low + 3.4, -357.6) * ang(0, s * 4, 0), FERRO, SOLTO)
		braseiro(-92 + s * 5, low, -368, 0.8, rgb(120, 190, 255))
	end
	bau(-92, low, -366.5, 180, "BauSecreto")
	-- volta para cima, ate o salao
	piso(-78, -74, -360, -368, low, 4, LAJE)
	escada(C(-74, low, -364) * ang(0, -90, 0), 7.6, 12, 16, LAJE, false)
	muro(V(-76, low, -368.8), V(-58, low, -368.8), 26, 2, nil, { cornija = false, rodape = false })
	muro(V(-58, low, -359.2), V(-74.6, low, -359.2), 26, 2, nil, { cornija = false, rodape = false })
	P(V(34, 2, 12), C(-61, 15, -364), ESCURA)
	piso(-58, -44, -360, -397, 0, 4, LAJE)
	muro(V(-45, 0, -359.2), V(-58, 0, -359.2), 14, 2, nil, { cornija = false })
	muro(V(-45.5, 0, -381), V(-45.5, 0, -359), 14, 2, nil, { cornija = false })
	muro(V(-58.5, 0, -368), V(-58.5, 0, -398), 14, 2, nil, { cornija = false })
	muro(V(-58.5, 0, -397.5), V(-46, 0, -397.5), 14, 2, nil, { cornija = false })
	P(V(16, 2, 40), C(-52, 15, -379), ESCURA)
	tocha(C(-46.6, 7, -374) * ang(0, 90, 0))
	sala("Passagem", -109, -75, -240, -373, low - 1, 20, { { "Cavaleiro", 1, -90, -312, low }, { "Feiticeiro", 1, -94, -326, low } }, { Titulo = "Celas Esquecidas", Livre = true })
end

-- Salao de banquete, com mezaninos e as duas alavancas
function Z.Salao(root)
	novaZona("7 Salao", root)
	local z0, z1 = -380, -480
	piso(-44, 44, z0, z1, 0, 6, MARMORE, LAJE)
	P(V(92, 60, 104), C(0, -34, -430), ROCHA)
	muro(V(-44, 0, z0), V(44, 0, z0), 40, 5, { { 44, 12, 10 } }, { ink = PEDRA })
	muro(V(44, 0, z0), V(44, 0, z1), 40, 5, { { 20, 7, 27, 19 }, { 40, 7, 27, 19 }, { 60, 7, 27, 19 }, { 80, 7, 27, 19 } }, { ink = PEDRA })
	muro(V(-44, 0, z1), V(-44, 0, z0), 40, 5, { { 20, 7, 27, 19 }, { 40, 7, 27, 19 }, { 60, 7, 27, 19 }, { 88, 7, 7 } }, { ink = PEDRA })
	muro(V(44, 0, z1), V(-44, 0, z1), 40, 5, { { 44, 13, 10 } }, { ink = PEDRA })
	P(V(96, 3, 108), C(0, 46, -430), ESCURA)
	for i = 0, 5 do
		local z = -388 - i * 16.8
		for s = -1, 1, 2 do
			coluna(s * 28, z, 0, 32, 1.8)
			P(V(2, 30, 3), C(s * 41, 15, z), LISA, SOLTO)
		end
		nervura(-28, 28, 31, 13, z, CLARA, 1.8)
		for s = -1, 1, 2 do
			nervura(math.min(s * 28, s * 42), math.max(s * 28, s * 42), 30, 7, z, LISA, 1.3)
		end
	end
	-- mezaninos
	for s = -1, 1, 2 do
		P(V(13.5, 1.6, 73), C(s * 36, 14.2, -443.5), LISA, { nome = "Mezanino" })
		P(V(0.8, 0.8, 73), C(s * 29.2, 14.4, -443.5), CLARA, SOLTO)
		guardaCorpo(V(s * 29.6, 15, -408), V(s * 29.6, 15, if s > 0 then -478 else -472), 0)
		for i = 0, 4 do
			P(V(1, 3, 3.4), C(s * 30.4, 12.2, -409 - i * 16.5) * ang(0, 0, s * 20), LISA, SOLTO)
			P(V(13, 1, 1.2), C(s * 36, 12.9, -409 - i * 16.5), VIGA, SOLTO)
		end
		for i = 0, 3 do
			if not (s < 0 and i == 0) then
				vitral(C(s * 43.4, 19.2, -400 - i * 20) * ang(0, 90 * s, 0), 6.6, 8, if i % 2 == 0 then rgb(214, 46, 66) else rgb(110, 70, 220))
				tocha(C(s * 41.3, 8, -398 - i * 20 - 12) * ang(0, 90 * s, 0))
			end
		end
		estandarte(C(s * 20, 30, z1 + 2.8) * ang(0, 180, 0), 8, 20)
	end
	guardaCorpo(V(-29.6, 15, -407.4), V(-41.4, 15, -407.4), 0)
	-- uma escada na entrada, a direita, e outra no fundo, a esquerda
	escada(C(36, 0, -389), 8, 15, 18.2, LAJE, true)
	escada(C(-21.4, 0, -451), 7, 15, 20.2, LAJE, false)
	P(V(12, 1.6, 7), C(-23.8, 14.2, -474.5), LISA)
	alavanca(C(41.4, 18.6, -470) * ang(0, 90, 0), "AlavancaDireita", "Alavanca do rei")
	alavanca(C(-41.4, 18.6, -412) * ang(0, -90, 0), "AlavancaEsquerda", "Alavanca do rei")
	mesa(-11, 0, -424, 30)
	mesa(11, 0, -424, 30)
	P(V(9, 0.12, 96), C(0, 0.12, -430), PANO, SOLTO)
	for s = -1, 1, 2 do
		P(V(0.6, 0.14, 96), C(s * 4.2, 0.13, -430), OURO, SOLTO)
		braseiro(s * 12, 0, -473, 1.3)
		estatua(C(s * 21, 0, -390) * ang(0, 180, 0), 0.9, true)
	end
	lustre(0, 25, -405, 5.5, 17) lustre(0, 25, -430, 6.5, 17) lustre(0, 25, -455, 5.5, 17)
	-- lareira
	grupo("Lareira", function()
		local f = C(41.2, 0, -446) * ang(0, 90, 0)
		P(V(11, 9, 2.4), f * C(0, 4.5, 0), LISA)
		P(V(7, 5.6, 1), f * C(0, 2.8, -1), { rgb(12, 10, 12), Mat.SmoothPlastic }, SOLTO)
		P(V(12.4, 0.9, 3.4), f * C(0, 9.2, -0.3), CLARA, SOLTO)
		for i = -1, 1 do
			cil(0.5, 5, f * C(0, 0.7 + math.abs(i) * 0.3, -1.6) * ang(0, i * 22, 90), VIGA, SOLTO)
		end
		local core = P(V(4, 0.5, 0.8), f * C(0, 0.9, -1.5), FOGO, { solto = true, nome = "Brasa" })
		chama(core, 3)
		luz(core, 34, 2, nil, true)
	end, "Tocha")
	cavalete(C(-41, 0, -446) * ang(0, -90, 0))
	barril(39, 0, -464) barril(36.4, 0, -466) barril(39.4, 0, -467.4)
	folhas("PortaoEscadaria", C(0, 0, -480), 13, 16)
	selo("SeloSalao", C(0, 0, -381), 12, 16)
	pedestal(-20, -397) pedestal(20, -397) -- acordam nas costas de quem ja entrou
	sala("Salao", -44, 44, -385, -479, -1, 40, {
		{ "Cavaleiro", 1, -18, -446 }, { "Cavaleiro", 1, 18, -446 }, { "Feiticeiro", 1, 0, -456 }, { "Besteiro", 1, 35, -440, 15, 120 }, { "Besteiro", 1, -35, -440, 15, 240 },
		{ "Gargula", 2, -20, -397, ALTO }, { "Gargula", 2, 20, -397, ALTO }, { "Carrasco", 2, 0, -460 }, { "Feiticeiro", 2, 8, -468 }, { "Besteiro", 2, -35, -426, 15, 240 },
	}, { Ordem = 3, Titulo = "Sal\u{E3}o do Banquete", Alavancas = true, Abre = "PortaoEscadaria", Selo = "SeloSalao" })
	ponto("Ponto3", 0, 3, -388)
end

-- Escadaria com a fonte que cura, antes do rei
function Z.Escadaria(root)
	novaZona("8 Escadaria", root)
	piso(-20, 20, -480, -506, 0, 5, LAJE, MARMORE)
	muro(V(20, 0, -482), V(20, 0, -556), 46, 4, nil, { ink = PEDRA })
	muro(V(-20, 0, -556), V(-20, 0, -482), 46, 4, nil, { ink = PEDRA })
	P(V(44, 3, 78), C(0, 47.5, -519), ESCURA)
	P(V(44, 46, 62), C(0, -24, -530), ROCHA)
	escada(C(0, 0, -506), 26, 16, 30, LAJE, true)
	P(V(9, 0.12, 24), C(0, 0.14, -494), PANO, SOLTO)
	piso(-20, 20, -536, -556, 16, 5, MARMORE, LAJE)
	P(V(40, 12, 20), C(0, 6, -546), ESCURA)
	for s = -1, 1, 2 do
		P(V(7, 16, 30), C(s * 16.6, 8, -521), MURO)
		for i = 0, 2 do
			estatua(C(s * 16.6, 16, -510 - i * 11) * ang(0, 90 * s, 0), 0.8, true)
			tocha(C(s * 17.4, 27, -504 - i * 15) * ang(0, 90 * s, 0))
		end
		estandarte(C(s * 17.6, 40, -490) * ang(0, 90 * s, 0), 7, 20)
		braseiro(s * 11, 16, -551, 1.2)
	end
	for i = 0, 4 do
		nervura(-18, 18, 33, 11, -487 - i * 16, CLARA, 1.6)
	end
	-- fonte
	local model = grupo("Fonte", function()
		local f = C(13.5, 0, -492)
		cil(4.2, 1.8, f * C(0, 0.9, 0), LISA)
		cil(4.5, 0.4, f * C(0, 1.9, 0), CLARA, SOLTO)
		cil(3.7, 0.2, f * C(0, 2.02, 0), { rgb(110, 220, 255), Mat.Neon, 0.3 }, { solto = true, nome = "Agua" })
		cil(0.7, 3.6, f * C(0, 3.4, 0), CLARA, SOLTO)
		cil(1.9, 0.5, f * C(0, 5, 0), CLARA, SOLTO)
		local top = cil(1.6, 0.16, f * C(0, 5.3, 0), { rgb(150, 235, 255), Mat.Neon, 0.2 }, { solto = true, nome = "Topo" })
		luz(top, 26, 1.8, rgb(120, 220, 255))
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(rgb(160, 240, 255))
		e.Size, e.Lifetime, e.Rate, e.Speed = NumberSequence.new(0.3, 0), NumberRange.new(0.9, 1.7), 16, NumberRange.new(3, 5)
		e.EmissionDirection, e.SpreadAngle, e.Acceleration, e.LightEmission = Enum.NormalId.Right, Vector2.new(40, 40), V(0, -5, 0), 1
		e.Parent = top
		prompt(P(V(1, 1, 1), f * C(-3, 3, 0), { rgb(0, 0, 0), Mat.SmoothPlastic, 1 }, SOLTO), "Beber", "Fonte da vig\u{ED}lia", 0.8)
	end, "Fonte")
	model:SetAttribute("Usos", 1)
	ponto("Ponto4", 0, 3, -488)
end

-- Sala do trono
function Z.Trono(root)
	novaZona("9 Trono", root)
	local y, z0, z1 = 16, -558, -692
	P(V(124, 60, 142), C(0, y - 34.1, -626), ROCHA)
	piso(-56, 56, -556, z1, y, 7, MARMORE, { rgb(84, 78, 92), Mat.Marble })
	muro(V(-56, y, z0), V(56, y, z0), 62, 5, { { 56, 15, 13 } }, { ink = PEDRA })
	muro(V(56, y, z0), V(56, y, z1), 62, 5, { { 22, 9, 34, 16 }, { 44, 9, 34, 16 }, { 66, 9, 34, 16 }, { 88, 9, 34, 16 }, { 110, 9, 34, 16 } }, { ink = PEDRA })
	muro(V(-56, y, z1), V(-56, y, z0), 62, 5, { { 24, 9, 34, 16 }, { 46, 9, 34, 16 }, { 68, 9, 34, 16 }, { 90, 9, 34, 16 }, { 112, 9, 34, 16 } }, { ink = PEDRA })
	muro(V(56, y, z1), V(-56, y, z1), 62, 5, { { 18, 8, 7 } }, { ink = PEDRA })
	P(V(120, 3, 142), C(0, y + 66, -625), ESCURA)
	for i = 0, 5 do
		local z = -569 - i * 22
		for s = -1, 1, 2 do
			coluna(s * 36, z, y, 46, 2.7, MARMORE)
			cil(3.1, 1.2, C(s * 36, y + 10, z), OURO, SOLTO)
			P(V(3, 46, 4), C(s * 52.6, y + 23, z), LISA, SOLTO)
			nervura(math.min(s * 36, s * 54), math.max(s * 36, s * 54), y + 44, 10, z, LISA, 1.6)
			if i < 5 then
				vitral(C(s * 55.4, y + 16.2, z - 11) * ang(0, 90 * s, 0), 8.6, 18, rgb(222, 40, 62))
				braseiro(s * 29.5, y, z - 11, 1.25)
				estandarte(C(s * 36, y + 40, z + 3.4) * ang(0, 180, 0), 5, 16)
			end
		end
		nervura(-36, 36, y + 45, 18, z, CLARA, 2.3)
	end
	for _, at in { V(-18, 30, -590), V(18, 30, -590), V(-18, 30, -634), V(18, 30, -634) } do
		lustre(at.X, y + at.Y, at.Z, 5.5, 28)
	end
	P(V(12, 0.12, 104), C(0, y + 0.13, -610), PANO, SOLTO)
	for s = -1, 1, 2 do
		P(V(0.8, 0.14, 104), C(s * 5.6, y + 0.14, -610), OURO, SOLTO)
	end
	-- circulo gravado no chao, no centro da luta
	for k, r in { 22, 20.4, 9 } do
		local n = 36
		for i = 0, n - 1 do
			P(V(2 * r * math.tan(PI / n) + 0.1, 0.1, if k == 1 then 0.7 else 0.35), C(0, y + 0.17, -618) * CFrame.Angles(0, 2 * PI * i / n, 0) * C(0, 0, -r), if k == 2 then { rgb(150, 20, 36), Mat.Neon } else OURO, { solto = true, igual = true })
		end
	end
	for i = 0, 7 do
		P(V(0.35, 0.1, 11.2), C(0, y + 0.17, -618) * ang(0, i * 45 + 22.5, 0) * C(0, 0, -14.7), OURO, SOLTO)
	end
	-- estrado e trono
	for i = 0, 3 do
		P(V(44 - i * 6, 1, 26 - i * 4), C(0, y + 0.5 + i, -681 + i * 1.4), if i % 2 == 0 then MARMORE_CLARO else MARMORE, { nome = "Estrado" })
	end
	grupo("Trono", function()
		local t = C(0, y + 4, -686) * ang(0, 180, 0)
		P(V(9, 3, 6), t * C(0, 1.5, 0), FERRO)
		P(V(7, 0.8, 5), t * C(0, 3.3, -0.3), PANO, SOLTO)
		P(V(9, 15, 1.6), t * C(0, 8.5, 3), FERRO)
		P(V(6, 10, 0.5), t * C(0, 8.4, 2), PANO_ESCURO, SOLTO)
		for s = -1, 1, 2 do
			P(V(1.6, 2.6, 6), t * C(s * 4, 4.6, 0), FERRO, SOLTO)
			P(V(1.9, 0.6, 6.4), t * C(s * 4, 6.1, 0), OURO, SOLTO)
			cone(0.9, 2.4, t * C(s * 4, 7.4, -2.6), OURO, SOLTO)
		end
		for i = -4, 4 do -- leque de espadas cravadas atras
			local at = t * C(0, 9, 4) * ang(0, 0, -i * 15)
			P(V(1, 15 - math.abs(i) * 0.9, 0.3), at * C(0, 7.5, 0), { rgb(74, 76, 88), Mat.Metal }, SOLTO)
			cone(0.5, 2, at * C(0, 16 - math.abs(i) * 0.45, 0), { rgb(74, 76, 88), Mat.Metal }, SOLTO)
		end
		P(V(1.6, 1.6, 0.6), t * C(0, 14.4, 2) * ang(0, 0, 45), RUBRO, SOLTO)
	end)
	-- rosacea: a luz vermelha vem por tras do trono
	grupo("Rosacea", function()
		local f = C(0, y + 40, z1 + 2.8) * ang(0, 180, 0)
		cil(15, 0.6, f * C(0, 0, 0.1) * ang(90, 0, 0), { rgb(20, 12, 18), Mat.SmoothPlastic }, SOLTO)
		for ring = 1, 3 do
			local n = ring * 6
			for i = 0, n - 1 do
				local r = ring * 4.2 - 0.6
				local tone = if ring == 2 then rgb(255, 150, 70) elseif i % 2 == 0 then rgb(255, 46, 66) else rgb(150, 24, 60)
				P(V(2 * PI * r / n - 0.4, 3.5, 0.3), f * C(0, 0, -0.3) * CFrame.Angles(0, 0, 2 * PI * i / n) * C(0, r, 0), { tone, Mat.Neon, 0.15 }, { solto = true, igual = true })
			end
		end
		for i = 0, 27 do
			P(V(3.7, 1.8, 1.4), f * CFrame.Angles(0, 0, 2 * PI * i / 28) * C(0, 15, -0.3), CLARA, SOLTO)
		end
		local glow = P(V(20, 20, 0.2), f * C(0, 0, -1), { rgb(255, 60, 70), Mat.SmoothPlastic, 1 }, SOLTO)
		local s = Instance.new("SpotLight")
		s.Face, s.Angle, s.Range, s.Brightness, s.Color, s.Shadows, s.Parent = Enum.NormalId.Front, 80, 60, 5, rgb(255, 60, 70), true, glow
	end)
	for s = -1, 1, 2 do
		estandarte(C(s * 24, y + 46, z1 + 2.8) * ang(0, 180, 0), 10, 30)
		estatua(C(s * 27, y, -684) * ang(0, 180, 0), 1.5, true)
		for i = 0, 1 do -- gaiolas
			local g = V(s * 46, y + 24 + i * 5, -586 - i * 44)
			corrente(g + V(0, 26 - i * 5, 0), g + V(0, 4, 0))
			for k = 0, 7 do
				P(V(0.22, 7, 0.22), C(g) * ang(0, k * 45, 0) * C(0, 0, -2), FERRUGEM, SOLTO)
			end
			cil(2.3, 0.4, C(g - V(0, 3.5, 0)), FERRO, SOLTO)
			cil(2.3, 0.4, C(g + V(0, 3.5, 0)), FERRO, SOLTO)
		end
	end
	entulho(-44, y, -600, 7, 12)
	entulho(45, y, -652, 7, 12)
	folhas("PortaoTrono", C(0, y, z0), 15, 20, { rgb(66, 40, 38), Mat.WoodPlanks })
	grade("PortaoTesouro", C(38, y, z1), 8, 11)
	sala("Trono", -50, 50, -566, -690, y - 1, 60, { { "ReiOco", 1, 0, -672, y + 4 }, { "Cavaleiro", 2, -24, -640 }, { "Cavaleiro", 2, 24, -640 }, { "Cavaleiro", 3, -24, -600 }, { "Cavaleiro", 3, 24, -600 }, { "Besteiro", 3, 0, -676, y + 4 } }, { Ordem = 4, Titulo = "Sala do Trono", Chefe = true, Abre = "PortaoTesouro", Porta = "PortaoTrono" })
	ponto("Ponto5", 0, y + 3, -552)
end

-- Tesouro e o portal de saida
function Z.Tesouro(root)
	novaZona("10 Tesouro", root)
	local y = 16
	piso(18, 58, -692, -734, y, 5, MARMORE, LAJE)
	P(V(44, 30, 44), C(38, y - 19, -714), ROCHA)
	muro(V(58, y, -694), V(58, y, -734), 22, 3, nil, { ink = PEDRA })
	muro(V(18, y, -734), V(18, y, -694), 22, 3, nil, { ink = PEDRA })
	muro(V(58, y, -734), V(18, y, -734), 22, 3, nil, { ink = PEDRA })
	P(V(46, 3, 46), C(38, y + 23.5, -714), ESCURA)
	for s = -1, 1, 2 do
		nervura(20, 56, y + 12, 9, -714 + s * 10, CLARA, 1.4)
		braseiro(38 + s * 15, y, -729)
		tocha(C(38 + s * 18.3, y + 8, -706) * ang(0, 90 * s, 0))
	end
	P(V(14, 1, 9), C(38, y + 0.5, -722), MARMORE_CLARO)
	bau(38, y + 1, -722, 180, "BauDoRei", true)
	-- montes de moedas
	for _, at in { V(27, y, -716), V(50, y, -718), V(29, y, -728), V(47, y, -728) } do
		cone(3.4, 2, C(at + V(0, 1, 0)), OURO, SOLTO)
		for _ = 1, 22 do
			local a, r = rnd:NextNumber(0, 2 * PI), rnd:NextNumber(0.4, 4)
			cil(0.34, 0.1, C(at + V(math.cos(a) * r, math.max(0.1, 2 - r * 0.58) + 0.08, math.sin(a) * r)) * ang(rnd:NextNumber(-30, 30), 0, rnd:NextNumber(-30, 30)), { rgb(236, 190, 84), Mat.Metal }, SOLTO)
		end
	end
	grupo("PortalSaida", function()
		local f = C(22.5, y, -700) * ang(0, -90, 0)
		for i = 0, 10 do
			local a = PI * (i / 10) * 1.2 - 0.1 * PI
			P(V(1.6, 2.1, 2), f * C(math.cos(a) * 5, 5 + math.sin(a) * 5, 0) * CFrame.Angles(0, 0, a), CLARA, SOLTO)
		end
		local gate = cil(4.3, 0.3, f * C(0, 5, 0) * ang(90, 0, 0), { rgb(80, 190, 255), Mat.Neon, 1 }, { solto = true, nome = "Fenda" })
		local l = luz(gate, 26, 2, rgb(110, 200, 255))
		l.Enabled = false
		local q = prompt(P(V(1, 1, 1), f * C(0, 4, -1.4), { rgb(0, 0, 0), Mat.SmoothPlastic, 1 }, { solto = true, nome = "Toque" }), "Voltar", "Portal", 0.5)
		q.Enabled = false
	end)
end

-- Portal do lobby: fica fora do castelo, perto de onde as pessoas nascem
local ENTRADA = CFrame.new(-44, 0, -18) * CFrame.Angles(0, math.rad(65), 0)
function Z.Entrada(root)
	zona = root
	local f = ORIGEM:Inverse() * ENTRADA
	local model = grupo("PortalEntrada", function()
		cil(8.5, 0.8, f * C(0, 0.4, 0), LISA)
		cil(7.2, 0.5, f * C(0, 1, 0), LAJE)
		for i = 0, 12 do
			local a = PI * (i / 12) * 1.24 - 0.12 * PI
			P(V(2.2, 2.6, 2.6), f * C(math.cos(a) * 6.4, 7 + math.sin(a) * 6.4, -2) * CFrame.Angles(0, 0, a), if i % 3 == 0 then ESCURA else LISA, SOLTO)
			if i % 3 == 0 then
				P(V(0.4, 1.2, 2.9), f * C(math.cos(a) * 6.4, 7 + math.sin(a) * 6.4, -2) * CFrame.Angles(0, 0, a), RUBRO, SOLTO)
			end
		end
		local gate = cil(5.4, 0.3, f * C(0, 7, -2) * ang(90, 0, 0), { rgb(120, 20, 46), Mat.Neon, 0.3 }, { solto = true, nome = "Fenda" })
		luz(gate, 26, 1.6, rgb(255, 60, 90))
		for s = -1, 1, 2 do
			estatua(f * C(s * 11, 0, 1) * ang(0, 180 - s * 14, 0), 0.8, true)
		end
		prompt(P(V(1, 1, 1), f * C(0, 4.5, 0), { rgb(0, 0, 0), Mat.SmoothPlastic, 1 }, { solto = true, nome = "Toque" }), "Descer", "Castelo dos Ocos", 0.6)
	end)
	model.WorldPivot = ENTRADA
end

local ORDEM = { "Entrada", "Beira", "Ponte", "Fachada", "Patio", "Corredor", "Passagem", "Salao", "Escadaria", "Trono", "Tesouro" }

function M.gerar(only)
	rnd = Random.new(7)
	local old = workspace:FindFirstChild("Castelo")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Castelo"
	root.Parent = workspace
	portoes, salas = Instance.new("Folder"), Instance.new("Folder")
	portoes.Name, portoes.Parent = "Portoes", root
	salas.Name, salas.Parent = "Salas", root
	root:SetAttribute("Origem", ORIGEM)
	root:SetAttribute("Fundo", ORIGEM.Y - 46) -- quem cai abaixo disso volta ao ultimo ponto
	local lines = {}
	for _, name in ORDEM do
		if not only or table.find(only, name) then
			local before = #root:GetDescendants()
			Z[name](root)
			table.insert(lines, name .. " " .. #root:GetDescendants() - before)
			task.wait()
		end
	end
	return table.concat(lines, ", ")
end

return M
