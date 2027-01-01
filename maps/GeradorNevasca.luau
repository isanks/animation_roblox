-- Constroi o comeco do segundo andar do abismo, a Vila da Nevasca, em workspace.Nevasca, e o chao de neve no Terrain.
-- Uso (modo de edicao): require(game.ServerStorage.GeradorNevasca:Clone()).gerar()
-- Eixos: +X direita (de onde vem o vento), -Z para o santuario. Tudo e medido a partir de ORIGEM. Construcoes olham para -Z do seu cframe.
-- O que o puzzle usa (ver Nevasca): Fogueira, Lanternas, PortaGelo, Marcas, Pedestal e os portais. Luzes levam a tag Luz (ver Clima).
-- Atras da gruta fica o covil do Uivo Branco: ParedeFundo fecha a passagem; Covil tem Selo, Bau e PortalCovil.
-- Destino: ServerStorage

local CollectionService = game:GetService("CollectionService")
local Mapa = require(game:GetService("ServerStorage").ModelosMapa:Clone())

local M = {}
local ORIGEM = CFrame.new(1400, -100, -1500)
local V, C, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local Mat, Forma = Enum.Material, Enum.PartType
local PI = math.pi
local function ang(x, y, z)
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end

-- tintas: { cor, material, transparencia }
local TABUA, TABUA2 = { rgb(132, 88, 54), Mat.Wood }, { rgb(104, 68, 44), Mat.Wood }
local VIGA = { rgb(72, 48, 34), Mat.Wood }
local CLARA = { rgb(176, 128, 82), Mat.Wood }
local BRANCA = { rgb(206, 212, 224), Mat.Wood }
local PEDRA, PEDRA2 = { rgb(108, 112, 124), Mat.Slate }, { rgb(82, 86, 98), Mat.Cobblestone }
local FERRO = { rgb(44, 46, 54), Mat.Metal }
local RUBRO = { rgb(168, 44, 34), Mat.Wood }
local PRETO = { rgb(34, 32, 38), Mat.Wood }
local GELO = { rgb(150, 206, 244), Mat.Ice, 0.12 }
local QUENTE = { rgb(214, 98, 42), Mat.Neon } -- escuras de proposito: o neon clareia e puxa para o amarelo
local JANELA = { rgb(196, 88, 36), Mat.Neon, 0.12 }
local NADA = { rgb(0, 0, 0), Mat.SmoothPlastic, 1 }
local FOGO, FRIO = rgb(255, 162, 78), rgb(130, 200, 255)

local pai, rnd

local function P(size, cf, ink, o)
	o = o or {}
	local p = Instance.new(if o.cunha then "WedgePart" else "Part")
	if o.forma then
		p.Shape = o.forma
	end
	local tone = 1 + (if o.igual then 0 else rnd:NextNumber(-0.1, 0.1))
	p.Size, p.CFrame = size, ORIGEM * cf
	p.Color = Color3.new(math.min(1, ink[1].R * tone), math.min(1, ink[1].G * tone), math.min(1, ink[1].B * tone))
	p.Material, p.Transparency, p.Anchored = ink[2], ink[3] or 0, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if o.solto then -- enfeite: nao bate em nada
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = size.Magnitude > 3 and ink[2] ~= Mat.Neon
	end
	p.Name, p.Parent = o.nome or "Peca", o.pai or pai
	return p
end
local SOLTO = { solto = true }
-- cilindro em pe: raio, altura, centro
local function cil(r, h, cf, ink, o)
	o = table.clone(o or {})
	o.forma = Forma.Cylinder
	return P(V(h, r * 2, r * 2), cf * ang(0, 0, 90), ink, o)
end
local function bola(size, cf, ink, o)
	o = table.clone(o or SOLTO)
	o.forma = Forma.Ball
	return P(V(size, size, size), cf, ink, o)
end
local function liso(name, cf, o)
	return Mapa.por(name, ORIGEM * cf, pai, o)
end
local function neve(w, l, h, cf) -- almofada de neve com o centro da base em cf
	liso(string.format("Neve:%.1f:%.1f:%.2f:%d", w, l, h, rnd:NextInteger(1, 4)), cf)
end
local function monte(x, z, r, h)
	liso(string.format("Monte:%d:%.1f:%d", r, h, rnd:NextInteger(1, 3)), C(x, -0.2, z) * ang(0, rnd:NextNumber(0, 360), 0))
end

local SEMPRE = { Lanterna1 = true, Lanterna2 = true, Lanterna3 = true, Lanterna4 = true, PortaGelo = true, Pedestal = true } -- o cliente precisa deles de qualquer distancia
local function grupo(name, fn, tag)
	local before, model = pai, Instance.new("Model")
	model.Name = name
	if SEMPRE[name] then
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
	pai = model
	local out = fn(model)
	pai = before
	if tag then
		CollectionService:AddTag(model, tag)
	end
	model.Parent = before
	return model, out
end

local function luz(p, range, bright, color, shadows)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color, l.Shadows, l.Parent = range, bright * 0.34, color or FOGO, shadows or false, p -- elas se somam: cheias, estouram na neve
	CollectionService:AddTag(p, "Luz")
	return l
end

local function chama(p, size, rate)
	local e = Instance.new("ParticleEmitter")
	e.Name, e.Texture = "Chama", "rbxasset://textures/particles/fire_main.dds"
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 236, 170)), ColorSequenceKeypoint.new(0.4, rgb(255, 158, 58)), ColorSequenceKeypoint.new(1, rgb(170, 36, 10)) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.8), NumberSequenceKeypoint.new(0.35, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.3, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(0.4, 0.8), rate or 16, NumberRange.new(size * 1.5, size * 2.6)
	e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(10, 10)
	e.Rotation, e.RotSpeed, e.LightEmission, e.LightInfluence = NumberRange.new(-20, 20), NumberRange.new(-60, 60), 0.9, 0
	e.Parent = p
	local s = Instance.new("ParticleEmitter")
	s.Name, s.Texture, s.Color = "Fagulhas", "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(rgb(255, 190, 90))
	s.Size, s.Lifetime, s.Rate = NumberSequence.new(size * 0.1, 0), NumberRange.new(1, 2.4), (rate or 16) / 4
	s.Speed, s.SpreadAngle, s.Acceleration = NumberRange.new(2, 5), Vector2.new(25, 25), V(-1.5, 2, 0)
	s.LightEmission, s.LightInfluence, s.Parent = 1, 0, p
end

local function prompt(part, action, object, hold)
	local q = Instance.new("ProximityPrompt")
	q.ActionText, q.ObjectText, q.HoldDuration = action, object, hold or 0.4
	q.MaxActivationDistance, q.RequiresLineOfSight, q.Parent = 11, false, part
	return q
end

-- fio de lampadas com barriga, de `a` ate `b`
local function varal(a, b, belly, step, each)
	local n = math.max(2, math.ceil((b - a).Magnitude / (step or 1.5)))
	local last = a
	for i = 0, n do
		local t = i / n
		local at = a:Lerp(b, t) - V(0, belly * (1 - (2 * t - 1) ^ 2), 0)
		if i > 0 then
			P(V(0.07, 0.07, (at - last).Magnitude), CFrame.lookAt((at + last) / 2, at), PRETO, SOLTO)
		end
		if i > 0 and i < n then
			local bulb = bola(0.36, C(at - V(0, 0.24, 0)), QUENTE)
			if i % (each or 4) == 2 then
				luz(bulb, 13, 0.9)
			end
		end
		last = at
	end
end

-- parede de tabuas em pe, no plano XY do cf; buraco = { x, y, largura, altura }
local function tabuas(cf, w, h, each, ink, hole)
	local n = math.floor(w / each + 0.5)
	local wide = w / n
	for i = 0, n - 1 do
		local x = (i + 0.5) * wide - w / 2
		local at = cf * C(x, 0, rnd:NextNumber(-0.04, 0.04))
		if hole and math.abs(x - hole[1]) < hole[3] / 2 + wide * 0.4 then
			local low, high = hole[2] - hole[4] / 2, hole[2] + hole[4] / 2
			if low > 0.1 then
				P(V(wide - 0.07, low, 0.35), at * C(0, low / 2, 0), ink)
			end
			P(V(wide - 0.07, h - high, 0.35), at * C(0, (h + high) / 2, 0), ink)
		else
			P(V(wide - 0.07, h, 0.35), at * C(0, h / 2, 0), ink)
		end
	end
end

-- telhado de duas aguas: cumeeira em X. cf = centro, na altura do beiral
local function telhado(cf, w, d, rise, snow)
	local slope = math.atan2(rise, d / 2)
	local long = math.sqrt(rise ^ 2 + (d / 2) ^ 2)
	for s = -1, 1, 2 do
		local plane = cf * C(0, rise / 2, s * d / 4) * CFrame.Angles(s * slope, 0, 0)
		local rows = math.ceil(long / 1.3)
		for i = 0, rows - 1 do
			P(V(w + rnd:NextNumber(-0.25, 0.25), 0.3, long / rows + 0.25), plane * C(0, 0.12 * (i % 2), ((i + 0.5) / rows - 0.5) * long) * ang(s * 3, 0, 0), TABUA2)
		end
		neve(w - 0.3, long - 0.5, snow or 1, plane * C(0, 0.24, -s * 0.1))
		P(V(w + 0.5, 0.7, 0.35), cf * C(0, -0.15, s * (d / 2 + 0.05)), VIGA)
		liso(string.format("Pingentes:%d:%d:1.5:%d", math.floor(w), math.floor(w * 1.5), rnd:NextInteger(1, 3)), cf * C(0, -0.4, s * (d / 2 + 0.1)))
		for e = -1, 1, 2 do -- tabua da empena
			P(V(0.35, 0.7, long + 0.4), plane * C(e * (w / 2 + 0.1), 0, 0), VIGA)
		end
	end
	P(V(w + 0.6, 0.5, 0.7), cf * C(0, rise + 0.15, 0), VIGA)
	neve(w + 0.2, 1.6, 0.6, cf * C(0, rise + 0.3, 0))
end

local POTES = { rgb(196, 58, 46), rgb(54, 96, 128), rgb(224, 214, 190), rgb(74, 112, 74), rgb(206, 150, 66) }
-- mercadoria de uma prateleira: fileira ao longo de X
local function prateleira(cf, w, kind)
	local x = -w / 2 + 0.4
	while x < w / 2 - 0.3 do
		local roll, ink = rnd:NextInteger(1, 4), { POTES[rnd:NextInteger(1, #POTES)], Mat.SmoothPlastic }
		if kind == 1 or roll <= 2 then -- caneca ou pote
			local r, h = rnd:NextNumber(0.2, 0.28), rnd:NextNumber(0.5, 0.75)
			cil(r, h, cf * C(x, h / 2, 0), ink, SOLTO)
			cil(r * 0.8, 0.06, cf * C(x, h + 0.02, 0), TABUA2, SOLTO)
			x += r * 2 + 0.16
		elseif roll == 3 then -- caixa com fita
			local s = rnd:NextNumber(0.6, 0.95)
			local at = cf * C(x + s / 2 - 0.2, s * 0.35, 0) * ang(0, rnd:NextNumber(-14, 14), 0)
			P(V(s, s * 0.7, s * 0.8), at, ink, SOLTO)
			P(V(0.12, s * 0.72, s * 0.82), at, CLARA, SOLTO)
			P(V(s * 1.02, s * 0.72, 0.12), at, CLARA, SOLTO)
			x += s + 0.15
		else -- vela acesa
			cil(0.12, 0.5, cf * C(x, 0.25, 0), { rgb(240, 232, 212), Mat.SmoothPlastic }, SOLTO)
			bola(0.16, cf * C(x, 0.6, 0), QUENTE)
			x += 0.5
		end
	end
end

-- lampiao pendurado
local function lampiao(cf, range)
	P(V(0.06, 0.8, 0.06), cf * C(0, -0.4, 0), FERRO, SOLTO)
	cil(0.42, 0.16, cf * C(0, -0.85, 0), FERRO, SOLTO)
	cil(0.3, 0.7, cf * C(0, -1.25, 0), { rgb(255, 214, 150), Mat.Glass, 0.55 }, SOLTO)
	local core = bola(0.34, cf * C(0, -1.25, 0), QUENTE)
	cil(0.4, 0.12, cf * C(0, -1.66, 0), FERRO, SOLTO)
	luz(core, range or 16, 1.3)
end

-- barraca de madeira aberta para a frente
local function barraca(cf, color)
	grupo("Barraca", function()
		local w, d = 13, 7
		P(V(w + 1, 0.6, d + 1), cf * C(0, 0.2, 0), TABUA2)
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				P(V(0.7, 9.4, 0.7), cf * C(sx * w / 2, 4.9, sz * d / 2), VIGA)
			end
			P(V(0.5, 0.6, d), cf * C(sx * w / 2, 9.2, 0), VIGA)
			tabuas(cf * C(sx * w / 2, 0.5, 0) * ang(0, 90, 0), d - 0.7, 8.6, 0.95, TABUA)
			for sz = -1, 1, 2 do -- mao-francesa
				P(V(0.35, 2.2, 0.35), cf * C(sx * (w / 2 - 0.75), 8.5, sz * d / 2) * ang(0, 0, sx * 45), VIGA, SOLTO)
			end
			-- empena do telhado
			for i = 0, 4 do
				local high = 3.1 * (1 - math.abs(i - 2) / 2.9)
				P(V(0.3, high, 1.45), cf * C(sx * w / 2, 9.4 + high / 2, (i - 2) * 1.5), TABUA)
			end
		end
		tabuas(cf * C(0, 0.5, d / 2), w - 0.7, 8.8, 1.05, TABUA2)
		-- balcao
		tabuas(cf * C(0, 0.5, -d / 2), w - 0.7, 3, 0.95, TABUA)
		P(V(w + 1, 0.4, 2.2), cf * C(0, 3.75, -d / 2 - 0.1), CLARA)
		P(V(w + 0.6, 0.35, 0.3), cf * C(0, 3.35, -d / 2 - 0.5), VIGA, SOLTO)
		varal((cf * C(-w / 2, 3.4, -d / 2 - 1.1)).Position, (cf * C(w / 2, 3.4, -d / 2 - 1.1)).Position, 0.5, 0.8, 99)
		P(V(w, 0.6, 0.6), cf * C(0, 9.3, -d / 2), VIGA)
		prateleira(cf * C(1.6, 3.95, -d / 2 - 0.4), 7.5, 1)
		local box = cf * C(-3.9, 3.95, -d / 2 - 0.1)
		P(V(2.3, 1.5, 1.6), box * C(0, 0.75, 0) * ang(0, 8, 0), { rgb(176, 40, 44), Mat.Fabric }, SOLTO)
		P(V(0.3, 1.54, 1.64), box * C(0, 0.75, 0) * ang(0, 8, 0), CLARA, SOLTO)
		P(V(1.6, 1.1, 1.2), box * C(-0.1, 2.05, 0) * ang(0, -10, 0), { rgb(44, 92, 72), Mat.Fabric }, SOLTO)
		P(V(0.24, 1.14, 1.24), box * C(-0.1, 2.05, 0) * ang(0, -10, 0), { rgb(196, 58, 46), Mat.Fabric }, SOLTO)
		for i = 1, 3 do -- prateleiras do fundo
			P(V(w - 1.2, 0.2, 1.1), cf * C(0, 2.6 + i * 1.5, d / 2 - 0.75), CLARA, SOLTO)
			prateleira(cf * C(0, 2.72 + i * 1.5, d / 2 - 0.75), w - 1.6)
		end
		telhado(cf * C(0, 9.5, 0), w + 2.4, d + 4.4, 3.6, 1.1)
		-- beiral: cortina, ramos e luzes
		local edge = -d / 2 - 2.3
		liso(string.format("Guirlanda:%d:0.5:%d", w + 1, rnd:NextInteger(1, 2)), cf * C(0, 9.15, edge))
		for k = -1, 1 do
			varal((cf * C(k * 4.9 - 2.45, 9.1, edge - 0.15)).Position, (cf * C(k * 4.9 + 2.45, 9.1, edge - 0.15)).Position, 0.7, 0.62, if k == 0 then 4 else 99)
		end
		local tone = color or rgb(46, 72, 132)
		liso(string.format("Pano:%d:1.6:6:%d:%d:%d", w - 2, tone.R * 255, tone.G * 255, tone.B * 255), cf * C(0, 8.9, -d / 2 - 0.35))
		lampiao(cf * C(-3.4, 8.8, -0.6), 20)
		lampiao(cf * C(3.4, 8.8, -0.6), 20)
		neve(w - 3, 1.3, 0.35, cf * C(1, 3.95, -d / 2 - 1.1))
	end)
	local at = cf.Position
	monte(at.X + 4, at.Z + 8.4, 4, 1.6) monte(at.X - 3, at.Z - 8.2, 4, 1.4)
end

-- janela acesa: caixilho, vidro quente e peitoril com neve
local function janela(cf, w, h)
	P(V(w, h, 0.2), cf, JANELA, SOLTO)
	for s = -1, 1, 2 do
		P(V(0.3, h + 0.5, 0.5), cf * C(s * w / 2, 0, -0.1), VIGA, SOLTO)
		P(V(w + 0.6, 0.3, 0.5), cf * C(0, s * h / 2, -0.1), VIGA, SOLTO)
		P(V(w * 0.42, h + 0.2, 0.16), cf * C(s * w * 0.74, 0, -0.25) * ang(0, s * -12, 0), { rgb(58, 84, 92), Mat.Wood }, SOLTO)
	end
	P(V(0.14, h, 0.3), cf * C(0, 0, -0.12), VIGA, SOLTO)
	P(V(w, 0.14, 0.3), cf * C(0, h * 0.12, -0.12), VIGA, SOLTO)
	P(V(w + 1, 0.25, 0.9), cf * C(0, -h / 2 - 0.25, -0.45), CLARA, SOLTO)
	neve(w + 0.8, 0.9, 0.35, cf * C(0, -h / 2 - 0.14, -0.45))
	local glow = P(V(0.4, 0.4, 0.4), cf * C(0, 0, -1.6), NADA, SOLTO)
	luz(glow, 15, 1.1)
end

-- casa fechada, com a porta para -Z
local function casa(cf, w, d, h)
	grupo("Casa", function()
		P(V(w + 1.2, 1.6, d + 1.2), cf * C(0, 0.2, 0), PEDRA2)
		P(V(w - 0.4, h, d - 0.4), cf * C(0, 1 + h / 2, 0), { rgb(60, 42, 32), Mat.Wood })
		local door, side = -w * 0.22, w * 0.24
		tabuas(cf * C(0, 1, -d / 2), w, h, 1.15, TABUA)
		tabuas(cf * C(0, 1, d / 2), w, h, 1.15, TABUA2)
		for s = -1, 1, 2 do
			tabuas(cf * C(s * w / 2, 1, 0) * ang(0, 90, 0), d, h, 1.15, TABUA)
			janela(cf * C(s * (w / 2 + 0.3), 1 + h * 0.52, 0.5) * ang(0, s * -90, 0), 2.6, 3)
			for sz = -1, 1, 2 do
				P(V(0.9, h + 0.4, 0.9), cf * C(s * w / 2, 1 + h / 2, sz * d / 2), VIGA)
			end
			P(V(0.6, 0.7, d + 0.4), cf * C(s * w / 2, 1 + h, 0), VIGA)
			P(V(0.45, 0.5, d), cf * C(s * (w / 2 + 0.05), 1 + h * 0.2, 0), VIGA)
			local rise = d * 0.36
			local n = math.floor(d / 1.2)
			for i = 0, n - 1 do -- empena
				local z = ((i + 0.5) / n - 0.5) * d
				local high = rise * (1 - math.abs(z) / (d / 2)) + 0.3
				P(V(0.4, high, d / n - 0.07), cf * C(s * (w / 2 - 0.05), 1 + h + high / 2, z), TABUA2)
			end
		end
		for sz = -1, 1, 2 do
			P(V(w + 0.4, 0.7, 0.6), cf * C(0, 1 + h, sz * d / 2), VIGA)
			P(V(w, 0.5, 0.5), cf * C(0, 1 + h * 0.2, sz * (d / 2 + 0.05)), VIGA)
		end
		janela(cf * C(side, 1 + h * 0.52, -d / 2 - 0.3), 3.2, 3)
		-- porta, degraus e lampiao
		P(V(3.4, 6.2, 0.4), cf * C(door, 4.1, -d / 2 - 0.25), { rgb(92, 44, 38), Mat.WoodPlanks })
		for s = -1, 1, 2 do
			P(V(0.45, 6.7, 0.7), cf * C(door + s * 1.85, 4.3, -d / 2 - 0.3), VIGA)
			P(V(1.8, 0.3, 0.15), cf * C(door - 0.6, 4.1 + s * 1.9, -d / 2 - 0.5), FERRO, SOLTO)
		end
		P(V(4.6, 0.5, 0.9), cf * C(door, 7.5, -d / 2 - 0.35), VIGA)
		neve(4.4, 0.9, 0.35, cf * C(door, 7.74, -d / 2 - 0.4))
		bola(0.3, cf * C(door + 1.1, 4, -d / 2 - 0.6), FERRO)
		P(V(4.6, 0.6, 1.6), cf * C(door, 0.5, -d / 2 - 1.4), PEDRA)
		P(V(5.2, 0.35, 1.4), cf * C(door, 0.1, -d / 2 - 2.6), PEDRA)
		P(V(0.2, 0.2, 1.4), cf * C(door + 2.9, 8, -d / 2 - 0.8), FERRO, SOLTO)
		lampiao(cf * C(door + 2.9, 8, -d / 2 - 1.3), 16)
		telhado(cf * C(0, 1.3 + h, 0), w + 3, d + 3.6, (d + 3.6) * 0.36, 1.2)
		-- chamine com fumaca
		local top = cf * C(w * 0.28, 1 + h + d * 0.34, d * 0.12)
		P(V(2, d * 0.34 + 2.4, 2), top, PEDRA2)
		P(V(2.5, 0.5, 2.5), top * C(0, d * 0.17 + 1.3, 0), PEDRA)
		neve(2.4, 2.4, 0.35, top * C(0, d * 0.17 + 1.5, 0))
		local smoke = P(V(1, 0.2, 1), top * C(0, d * 0.17 + 1.8, 0), NADA, SOLTO)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(rgb(150, 160, 186))
		e.Size, e.Transparency = NumberSequence.new(1.4, 7), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.72), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime, e.Rate, e.Speed = NumberRange.new(4, 6.5), 3, NumberRange.new(2.5, 4)
		e.Acceleration, e.RotSpeed, e.SpreadAngle, e.Parent = V(-0.9, 0.2, 0), NumberRange.new(-12, 12), Vector2.new(8, 8), smoke
	end)
end

-- lenha empilhada com neve em cima: abrigo contra o vento. Comprida em X
local function lenha(cf, w)
	grupo("Lenha", function()
		for j = 0, 4 do
			for i = 0, math.floor(w / 1.1) - 1 - j % 2 do
				local r = rnd:NextNumber(0.5, 0.58)
				local at = cf * C((i + 0.5 + j % 2 * 0.5) * 1.1 - w / 2, 0.5 + j * 0.95, rnd:NextNumber(-0.15, 0.15)) * ang(90, 0, 0)
				cil(r, 3, at, if rnd:NextNumber() < 0.5 then TABUA2 else VIGA)
				cil(r * 0.8, 3.04, at, CLARA, SOLTO)
			end
		end
		P(V(w - 0.6, 5, 2.6), cf * C(0, 2.5, 0), { rgb(50, 36, 28), Mat.Wood })
		for s = -1, 1, 2 do
			P(V(0.35, 6, 0.35), cf * C(s * (w / 2 + 0.25), 2.8, 1.2), VIGA)
			P(V(0.35, 6, 0.35), cf * C(s * (w / 2 + 0.25), 2.8, -1.2), VIGA)
		end
		neve(w + 0.4, 3.5, 0.9, cf * C(0, 5, 0))
	end)
end

local function cerca(a, b)
	local n = math.max(1, math.floor((b - a).Magnitude / 5 + 0.5))
	for i = 0, n do
		local at = a:Lerp(b, i / n)
		local cf = CFrame.lookAt(at, at + (b - a) * V(1, 0, 1))
		P(V(0.7, 4.2, 0.7), cf * C(0, 1.9, 0), BRANCA)
		P(V(1, 0.3, 1), cf * C(0, 4.1, 0), BRANCA)
		neve(1, 1, 0.32, cf * C(0, 4.24, 0))
		if i < n then
			local to = a:Lerp(b, (i + 1) / n)
			local long = (to - at).Magnitude
			for _, y in { 1.5, 3.1 } do
				P(V(0.3, 0.6, long), CFrame.lookAt((at + to) / 2 + V(0, y, 0), to + V(0, y, 0)), BRANCA)
			end
			neve(0.5, long - 0.8, 0.22, CFrame.lookAt((at + to) / 2 + V(0, 3.38, 0), to + V(0, 3.38, 0)))
		end
	end
end

local function poste(x, z)
	P(V(0.9, 13, 0.9), C(x, 6.3, z), VIGA)
	P(V(1.5, 1, 1.5), C(x, 0.3, z), PEDRA)
	P(V(1.3, 0.35, 1.3), C(x, 12.9, z), VIGA)
	neve(1.3, 1.3, 0.45, C(x, 13.05, z))
	monte(x, z, 3, 1.2)
	return V(x, 12.3, z)
end

-- portal de santuario
local function torii(cf, k)
	grupo("Torii", function()
		for s = -1, 1, 2 do
			cil(1.5 * k, 1 * k, cf * C(s * 7 * k, 0.4 * k, 0), PEDRA)
			cil(1.02 * k, 2.2 * k, cf * C(s * 7 * k, 1.8 * k, 0), PRETO)
			cil(0.85 * k, 13.6 * k, cf * C(s * 6.85 * k, 7.4 * k, 0) * ang(0, 0, s * 1.2), RUBRO)
		end
		P(V(16.6, 1, 0.9) * k, cf * C(0, 11 * k, 0), RUBRO)
		P(V(1, 2.2, 0.8) * k, cf * C(0, 12.6 * k, 0), RUBRO)
		P(V(1.9, 2.5, 0.3) * k, cf * C(0, 12.6 * k, -0.6 * k), PRETO, SOLTO)
		P(V(1.1, 1.7, 0.34) * k, cf * C(0, 12.6 * k, -0.62 * k), { rgb(206, 158, 72), Mat.Metal }, SOLTO)
		-- viga de cima curva
		for i = -4, 4 do
			local x = i * 2.35
			local lift, tilt = 0.055 * i * i, i * 2.7
			P(V(2.5, 1, 1.3) * k, cf * C(x * k, (14.1 + lift) * k, 0) * ang(0, 0, tilt), RUBRO)
			P(V(2.6, 0.6, 1.9) * k, cf * C(x * k, (14.85 + lift) * k, 0) * ang(0, 0, tilt), PRETO)
			neve(2.9 * k, 2 * k, 0.75 * k, cf * C(x * k, (15.1 + lift) * k, 0) * ang(0, 0, tilt))
		end
		neve(12.4 * k, 1 * k, 0.4 * k, cf * C(0, 11.45 * k, 0))
		liso(string.format("Corda:%d:1:0.34", math.floor(12.4 * k)), cf * C(0, 10.3 * k, -0.7 * k))
	end)
end

---------------------------------------------------------------- chao de neve

local LAGO, RAIO = V(-33, 0, -98), 15
local MIRANTE = V(39, 4, -62)
local COVIL, RAIO_COVIL = V(0, 5.2, -222), 42 -- o chao do covil, na altura da gruta
local function dentro(x, z) -- quanto se esta para fora da area de jogo
	return math.max(math.abs(x) - 44, -134 - z, z - 14, 0)
end
local function altura(x, z)
	local out = dentro(x, z)
	local n = math.noise(x * 0.045, z * 0.045, 4.2)
	local y = 0.5 * n + 0.35 * math.noise(x * 0.16, z * 0.16, 1.7) + 0.15
	local road = math.abs(x - 2.5 * math.sin(z * 0.05))
	if road < 9 and z > -116 or (Vector2.new(x, z + 58).Magnitude < 17) then
		-- bem abaixo das pedras: de longe o Terrain e desenhado mais grosso e cobria a rua
		local plaza = Vector2.new(x, z + 58).Magnitude
		local edge = math.min(if z > -116 then road - 6 else 99, plaza - 14)
		y = math.min(y, -2.6 + math.max(0, edge) * 0.95)
	end
	local lake = (V(x, 0, z) - LAGO).Magnitude
	y += (-2.4 - y) * (1 - math.clamp((lake - RAIO + 2) / 5, 0, 1))
	local hill = ((V(x, 0, z) - V(MIRANTE.X, 0, MIRANTE.Z)).Magnitude - 7) / 11
	y += (MIRANTE.Y - y) * math.clamp(1 - hill, 0, 1)
	local up = math.clamp(out / 34, 0, 1)
	y += 30 * up * up * (3 - 2 * up) + out * 0.12 * (1 + 2 * n)
	if z < -131 and math.abs(x) < 46 then -- encosta atras do santuario
		local from = if math.abs(x) < 17 then -140 else -131 -- o patamar fica livre
		y = math.max(if from == -140 then math.min(y, 2) else y, 27 * math.clamp((from - z) / 6, 0, 1) * (1 - math.clamp((math.abs(x) - 22) / 24, 0, 1)) + 2 * n)
	end
	local pit = Vector2.new(x - COVIL.X, z - COVIL.Z).Magnitude + 3 * math.noise(x * 0.06, z * 0.06, 8.1) -- cratera do covil, de paredes altas
	if pit < RAIO_COVIL + 26 then
		local wall = math.clamp((pit - RAIO_COVIL) / 11, 0, 1)
		y = math.max(y, 40 + 4 * n)
		y = 2.6 + (y - 2.6) * wall * wall * (3 - 2 * wall)
	end
	return y
end
M.altura = altura

local function chao()
	local terrain = workspace.Terrain
	local base = ORIGEM.Position
	local low, high = V(-112, -12, -312), V(112, 64, 88)
	local region = Region3.new(base + low, base + high)
	local nx, ny, nz = (high.X - low.X) / 4, (high.Y - low.Y) / 4, (high.Z - low.Z) / 4
	local mats, fill = {}, {}
	for i = 1, nx do
		mats[i], fill[i] = {}, {}
		for j = 1, ny do
			mats[i][j], fill[i][j] = table.create(nz, Mat.Air), table.create(nz, 0)
		end
		for k = 1, nz do
			local x, z = low.X + (i - 0.5) * 4, low.Z + (k - 0.5) * 4
			local h = altura(x, z) - 2 -- a superficie do Terrain sai meia celula acima do que se pede
			local cave = math.abs(x) < 11 and z < -137 and z > -170
			local hall = math.abs(x) < 7 and z <= -170 and z > -192 -- a passagem da gruta ao covil
			for j = 1, ny do
				local y = low.Y + (j - 1) * 4
				local part = math.clamp((h - y) / 4, 0, 1)
				if part > 0 and not (cave and y >= 4 and y < 20) and not (hall and y >= 4 and y < 16) then
					mats[i][j][k], fill[i][j][k] = if cave or hall then Mat.Glacier else Mat.Snow, part
				end
			end
		end
		if i % 14 == 0 then
			task.wait()
		end
	end
	terrain:WriteVoxels(region, 4, mats, fill)
	terrain:SetMaterialColor(Mat.Snow, rgb(188, 200, 224))
end

---------------------------------------------------------------- partes do mapa

local portal -- mais abaixo

local Z = {}

function Z.Rua()
	-- calcamento pedra por pedra; a neve do chao cobre pedacos
	for z = -113, 9, 2.15 do
		local mid = 2.5 * math.sin(z * 0.05)
		local shift = rnd:NextNumber(0, 1.4)
		local near = math.abs(z + 58)
		local wide = if near < 15 then math.sqrt(15 ^ 2 - near ^ 2) else 0
		wide = math.max(wide, 6)
		for x = mid - wide + shift, mid + wide, 2.5 do
			if (V(x, 0, z + 58)).Magnitude > 3.6 then
				local tone = rnd:NextNumber(0.8, 1.12)
				P(V(2.34 + rnd:NextNumber(-0.25, 0.1), 0.8, 1.98), C(x, -0.2 + rnd:NextNumber(-0.06, 0.06), z) * ang(rnd:NextNumber(-1.5, 1.5), rnd:NextNumber(-3, 3), 0), { rgb(96 * tone, 99 * tone, 112 * tone), Mat.Slate })
			end
		end
	end
	P(V(40, 2, 128), C(0, -1.42, -52), { rgb(176, 188, 214), Mat.Snow }, { igual = true })
	for _ = 1, 46 do -- neve acumulada em cima das pedras
		local z = rnd:NextNumber(-112, 8)
		local x = 2.5 * math.sin(z * 0.05) + rnd:NextNumber(3.4, 6.4) * (if rnd:NextNumber() < 0.5 then -1 else 1)
		neve(rnd:NextNumber(2, 4.5), rnd:NextNumber(2.5, 7), rnd:NextNumber(0.3, 0.55), C(x, 0.14, z) * ang(0, rnd:NextNumber(-25, 25), 0))
	end
	cerca(V(-9, 0, 7), V(-9, 0, -14)) cerca(V(9, 0, 7), V(9, 0, -14))
	torii(C(0, 0, -17), 0.92)
	-- varais atravessando a rua
	local a, b, c, d = poste(-9.5, -38), poste(9.5, -41), poste(-9, -78), poste(10.5, -80)
	varal(a, b, 2.4, 1.5)
	varal(c, d, 2.4, 1.5)
	varal(b, V(13.5, 11.5, -48), 1, 1.5)
	varal(a, V(-13, 11, -33), 1, 1.5)
	varal(a, V(-20, 10.5, -53), 2, 1.5)
	varal(d, V(24, 10, -88), 1.6, 1.5)
end

function Z.Casas()
	barraca(C(-18, 0, -29) * ang(0, -90, 0), rgb(46, 72, 132))
	barraca(C(19, 0, -52) * ang(0, 90, 0), rgb(150, 42, 46))
	casa(C(24, 0, -25) * ang(0, 90, 0), 16, 13, 9)
	casa(C(-30, 0, -62) * ang(0, -90, 0), 17, 14, 10)
	casa(C(31, 0, -92) * ang(0, 90, 0), 15, 13, 9)
	-- abrigos no caminho
	lenha(C(-14, 0, -83) * ang(0, 90, 0), 8)
	lenha(C(18, 0, -73) * ang(0, 82, 0), 7)
	lenha(C(14, 0, -104) * ang(0, 96, 0), 8)
	lenha(C(-33, 0, -45) * ang(0, 90, 0), 6)
	for _, at in { V(-41, 0, -72), V(15, 0, -116), V(-16, 0, -112), V(40, 0, -42) } do
		liso(string.format("Rocha:%d:%d", rnd:NextInteger(5, 8), rnd:NextInteger(1, 3)), C(at) * ang(0, rnd:NextNumber(0, 360), 0))
	end
	for _, q in { { -10, -30, 3 }, { 11, -66, 4 }, { -19, -74, 4 }, { 24, -101, 4 }, { -24, -51, 3 }, { 12, -34, 3 }, { -12, -98, 4 }, { 30, -79, 5 } } do
		monte(q[1], q[2], q[3], rnd:NextNumber(1, 2))
	end
	-- caixotes e barris com neve
	for _, q in { { -11, -37, 2.6 }, { -11.6, -40.2, 2 }, { 12.4, -61, 2.4 }, { 21, -82, 2.8 } } do
		local s = q[3]
		local cf = C(q[1], s / 2, q[2]) * ang(0, rnd:NextNumber(-20, 20), 0)
		P(V(s, s, s), cf, TABUA)
		for _, e in { -1, 1 } do
			for _, f in { -1, 1 } do
				P(V(0.3, s + 0.1, 0.3), cf * C(e * s / 2, 0, f * s / 2), VIGA, SOLTO)
				P(V(s + 0.1, 0.3, 0.3), cf * C(0, e * s / 2, f * s / 2), VIGA, SOLTO)
			end
		end
		neve(s, s, 0.6, cf * C(0, s / 2, 0))
	end
end

function Z.Fogueira()
	grupo("Fogueira", function()
		for i = 0, 10 do
			local a = i / 11 * PI * 2
			P(V(1.5, 1.3, 1.1), C(math.cos(a) * 3, 0.5, -58 + math.sin(a) * 3) * CFrame.Angles(0, -a + PI / 2, 0) * ang(rnd:NextNumber(-8, 8), rnd:NextNumber(-10, 10), 0), PEDRA)
		end
		cil(2.5, 0.5, C(0, 0.35, -58), { rgb(30, 24, 24), Mat.Ground }, SOLTO)
		for i = 0, 5 do
			cil(0.34, 3.6, C(0, 1.5, -58) * ang(0, i * 60, 0) * C(0, 0, 1) * ang(-34, 0, 0), if i % 2 == 0 then VIGA else TABUA2, SOLTO)
		end
		cil(1.5, 0.3, C(0, 0.66, -58), { rgb(216, 74, 22), Mat.Neon }, { solto = true, nome = "Brasa" })
		local fire = P(V(1.8, 0.4, 1.8), C(0, 1.3, -58), NADA, { solto = true, nome = "Fogo" })
		chama(fire, 4.2, 26)
		luz(P(V(1, 1, 1), C(0, 4, -58), NADA, SOLTO), 42, 3, FOGO, true)
		prompt(P(V(1, 1, 1), C(0, 2.5, -58), NADA, { solto = true, nome = "Toque" }), "Pegar fogo", "Fogueira", 0.4)
	end)
	for i, a in { 30, 150, 265 } do -- bancos de tronco
		local cf = C(0, 0, -58) * ang(0, a, 0) * C(0, 0.8, -7.4) * ang(0, rnd:NextNumber(-10, 10), 90)
		P(V(1.5, 5, 1.5), cf, VIGA, { forma = Forma.Cylinder })
		local log = C(0, 0, -58) * ang(0, a, 0) * C(0, 0, -7.4)
		cil(0.8, 4.6, log * C(0, 0.75, 0) * ang(0, 0, 90), TABUA2)
		neve(4.2, 1.2, 0.4, log * C(0, 1.45, 0))
	end
	-- placa com a dica
	grupo("Placa", function()
		local cf = C(-8.5, 0, -49.5) * ang(0, 212, 0)
		for s = -1, 1, 2 do
			P(V(0.5, 6, 0.5), cf * C(s * 2.9, 2.8, 0), VIGA)
		end
		local board = P(V(6.6, 3, 0.4), cf * C(0, 4, -0.1), CLARA)
		P(V(7.4, 0.35, 1.3), cf * C(0, 6, 0), VIGA)
		neve(7.2, 1.3, 0.5, cf * C(0, 6.15, 0))
		local gui, text = Instance.new("SurfaceGui"), Instance.new("TextLabel")
		gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence, gui.Parent = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 0.6, board
		text.Size, text.BackgroundTransparency, text.TextColor3, text.TextScaled = UDim2.fromScale(0.9, 0.84), 1, rgb(52, 28, 18), true
		text.Position, text.FontFace = UDim2.fromScale(0.05, 0.08), Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
		text.Text, text.Parent = "Quatro lanternas dormem.\nLeve o fogo sem correr\ne proteja-o do vento.", gui
	end)
end

function Z.Lanternas()
	local list = Instance.new("Folder")
	list.Name, list.Parent = "Lanternas", pai
	for i, at in { V(-38, 0, -31), MIRANTE, LAGO + V(0, -0.1, 0), V(25, 0, -117) } do
		local before = pai
		pai = list
		grupo("Lanterna" .. i, function(model)
			local cf = C(at) * ang(0, rnd:NextNumber(0, 60), 0)
			liso("Toro", cf)
			P(V(2, 6, 2), cf * C(0, 3, 0), NADA, { nome = "Corpo" })
			local core = bola(0.95, cf * C(0, 4.1, 0), { rgb(222, 106, 40), Mat.Neon, 1 }, { solto = true, nome = "Chama" })
			chama(core, 1.3, 14)
			for _, e in core:GetChildren() do
				e.Enabled = false
			end
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Color, l.Enabled, l.Parent = 24, 1.2, FOGO, false, core
			prompt(P(V(1, 1, 1), cf * C(0, 3, 0), NADA, { solto = true, nome = "Toque" }), "Acender", "Lanterna de pedra", 0.5)
		end)
		pai = before
		if i ~= 3 then
			monte(at.X + 2, at.Z + 1.6, 3, 1)
		end
	end
end

function Z.Lago()
	local ice = cil(RAIO + 2, 0.5, C(LAGO) * C(0, -0.85, 0), { rgb(128, 178, 216), Mat.Ice, 0.08 }, { nome = "Gelo", igual = true })
	ice.Reflectance = 0.12
	ice.CustomPhysicalProperties = PhysicalProperties.new(0.9, 0.12, 0, 4, 1)
	for i = 1, 9 do -- rachaduras
		local from, turn = LAGO + V(0, -0.58, 0), i / 9 * PI * 2
		for _ = 1, 4 do
			turn += rnd:NextNumber(-0.5, 0.5)
			local to = from + V(math.cos(turn), 0, math.sin(turn)) * rnd:NextNumber(2, 3.6)
			P(V(0.09, 0.06, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), { rgb(226, 242, 255), Mat.SmoothPlastic, 0.25 }, SOLTO)
			from = to
		end
	end
	monte(LAGO.X, LAGO.Z, 4, 0.9)
	-- cais de madeira do lado da vila
	for i = 0, 6 do
		P(V(1.2, 0.35, 5), C(-14.6 - i * 1.3, 0.35, -96) * ang(0, rnd:NextNumber(-3, 3), 0), TABUA)
	end
	for _, x in { -15, -22.5 } do
		for s = -1, 1, 2 do
			cil(0.4, 4.6, C(x, 0.4, -96 + s * 2.7), VIGA)
			neve(0.8, 0.8, 0.3, C(x, 2.7, -96 + s * 2.7))
		end
	end
	lampiao(C(-22.5, 5.6, -99.6), 18)
	P(V(0.35, 6, 0.35), C(-22.5, 2.9, -100.4), VIGA)
	P(V(0.3, 0.3, 1.3), C(-22.5, 5.7, -99.9), VIGA)
	for i = 1, 14 do -- junco congelado
		local a = rnd:NextNumber(0, PI * 2)
		local at = LAGO + V(math.cos(a), 0, math.sin(a)) * (RAIO + rnd:NextNumber(0, 1.5))
		if at.X < -24 or math.abs(at.Z + 96) > 5 then
			for _ = 1, 4 do
				P(V(0.1, rnd:NextNumber(1.6, 3.2), 0.1), C(at + V(rnd:NextNumber(-0.7, 0.7), 0.6, rnd:NextNumber(-0.7, 0.7))) * ang(rnd:NextNumber(-14, 14), 0, rnd:NextNumber(-4, 20)), { rgb(168, 150, 112), Mat.Fabric }, SOLTO)
			end
		end
	end
end

function Z.Santuario()
	-- escada e patamar
	for i = 0, 9 do
		P(V(15 - i * 0.1, 0.7 + i * 0.5, 1.5), C(0, (0.7 + i * 0.5) / 2 - 0.3, -117 - i * 1.25), PEDRA)
		if i % 3 == 1 then
			neve(3.4, 1, 0.3, C(-5.4, 0.4 + i * 0.5, -117.2 - i * 1.25))
			neve(2.6, 1, 0.3, C(5.8, 0.4 + i * 0.5, -117.2 - i * 1.25))
		end
	end
	P(V(30, 6, 11), C(0, 2, -134), PEDRA2)
	P(V(30.6, 0.5, 11.4), C(0, 5, -134), PEDRA)
	for s = -1, 1, 2 do
		P(V(1.6, 6.4, 13), C(s * 8.4, 1.6, -122.5) * ang(-21, 0, 0) * C(0, -1.4, 0), PEDRA)
		neve(1.7, 12, 0.5, C(s * 8.4, 4.1, -122.2) * ang(22, 0, 0))
		for _, z in { -130.5, -138 } do
			cil(0.85, 12.4, C(s * 8.6, 11.4, z), RUBRO)
			cil(1.15, 0.7, C(s * 8.6, 5.5, z), PEDRA)
			cil(1.02, 0.8, C(s * 8.6, 17, z), PRETO)
		end
		P(V(0.9, 1, 10), C(s * 8.6, 17.6, -134), RUBRO)
		lampiao(C(s * 5.4, 17, -129.6), 20)
		liso("Cristais:3:7:" .. (if s > 0 then 1 else 2), C(s * 12, 5, -137))
		monte(s * 12, -124, 5, 3)
		neve(4.5, 9, 0.7, C(s * 12.4, 5.2, -134))
	end
	P(V(19, 1.1, 1), C(0, 17.4, -130.5), RUBRO)
	P(V(19, 1.1, 1), C(0, 17.4, -138), RUBRO)
	P(V(17, 0.7, 0.7), C(0, 15.4, -130.5), RUBRO)
	liso("Corda:16:1.2:0.45", C(0, 15, -131))
	liso("Telhado:27:17:6.5", C(0, 18.2, -134))
	-- batente de pedra da porta
	for s = -1, 1, 2 do
		P(V(3, 14, 4), C(s * 7.4, 12, -139.6), PEDRA2)
	end
	P(V(18, 3.4, 4), C(0, 18, -139.6), PEDRA2)
	local marks = Instance.new("Folder")
	marks.Name, marks.Parent = "Marcas", pai
	for i = 1, 4 do -- uma chama de pedra por lanterna acesa
		local at = C((i - 2.5) * 2.6, 17, -137.4)
		cil(0.85, 0.3, at * ang(90, 0, 0), PEDRA, SOLTO)
		local m = P(V(0.75, 0.75, 0.3), at * C(0, 0, 0.15) * ang(0, 0, 45), { rgb(70, 76, 92), Mat.Slate }, { solto = true, nome = "Marca" .. i, pai = marks, igual = true })
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color, l.Enabled, l.Parent = 9, 1.6, FOGO, false, m
	end
	grupo("PortaGelo", function()
		P(V(11.8, 11.4, 2.4), C(0, 10.9, -139.4), GELO, { nome = "Bloco", igual = true })
		for i = 1, 12 do
			local from = V(rnd:NextNumber(-5, 5), rnd:NextNumber(6, 16), -138.16)
			for _ = 1, 3 do
				local to = V(math.clamp(from.X + rnd:NextNumber(-2, 2), -5.7, 5.7), math.clamp(from.Y + rnd:NextNumber(-2.4, 2.4), 5.4, 16.4), from.Z)
				P(V(0.08, 0.06, (to - from).Magnitude + 0.05), CFrame.lookAt((from + to) / 2, to), { rgb(232, 246, 255), Mat.SmoothPlastic, 0.2 }, SOLTO)
				from = to
			end
		end
		liso("Pingentes:10:16:3:2", C(0, 16.4, -138))
		local glow = P(V(1, 1, 1), C(0, 10, -136.6), NADA, SOLTO)
		luz(glow, 16, 1, FRIO)
	end)
end

-- gruta da arma: so se chega pela porta de gelo
function Z.Gruta()
	P(V(22, 1, 34), C(0, 4.7, -155), { rgb(120, 168, 204), Mat.Ice })
	for i = 1, 15 do
		local a = math.rad(200 + i * 20)
		local x, z = math.cos(a) * 8.6, -156 + math.sin(a) * 11.5
		if z < -143 and not (math.abs(x) < 5 and z < -160) then -- o fundo fica livre para a passagem
			liso(string.format("Cristais:3:%d:%d", rnd:NextInteger(5, 9), rnd:NextInteger(1, 3)), C(x, 5, z) * ang(0, rnd:NextNumber(0, 360), 0))
		end
	end
	for i = 1, 5 do
		liso("Pingentes:10:16:3:" .. (i % 3 + 1), C(rnd:NextNumber(-3, 3), 19.6, -142 - i * 4.6) * ang(0, rnd:NextNumber(-30, 30), 0), { escala = 1.5 })
	end
	for _, q in { { -7, 9, -150 }, { 7, 9, -150 }, { 0, 12, -166 } } do
		luz(P(V(1, 1, 1), C(q[1], q[2], q[3]), NADA, SOLTO), 20, 0.5, FRIO) -- o gelo devolve a luz: pouca ja basta
	end
	grupo("Pedestal", function()
		for i = 0, 2 do
			cil(4.4 - i * 0.9, 0.7, C(0, 5.5 + i * 0.6, -158), if i == 1 then PEDRA2 else PEDRA)
		end
		liso("Cristais:2:4:3", C(0, 7, -158), { escala = 0.7 })
		local spot = P(V(0.4, 0.4, 0.4), C(0, 11.4, -158), NADA, { solto = true, nome = "Lugar" })
		luz(spot, 22, 1, FRIO, true)
		local beam = P(V(11, 3, 3), C(0, 12.5, -158) * ang(0, 0, 90), { rgb(120, 180, 230), Mat.Neon, 0.94 }, { solto = true, forma = Forma.Cylinder, nome = "Feixe" })
		beam.CastShadow = false
		local q = prompt(P(V(1, 1, 1), C(0, 8.5, -156), NADA, { solto = true, nome = "Toque" }), "Pegar", "Geada", 0.8)
		q.Enabled = false
	end)
end

-- o covil do chefe: um lago congelado numa cratera, com os ossos do que ele comeu e as oferendas que a vila deixava
function Z.Covil()
	local before = pai
	pai = before.Parent -- a parede da gruta fica fora da pasta
	grupo("ParedeFundo", function()
		P(V(16, 13, 2.2), C(0, 11, -171), GELO, { nome = "Bloco", igual = true })
		for i = 1, 9 do
			local from = V(rnd:NextNumber(-5, 5), rnd:NextNumber(6, 15), -169.86)
			for _ = 1, 3 do
				local to = V(math.clamp(from.X + rnd:NextNumber(-2, 2), -6.5, 6.5), math.clamp(from.Y + rnd:NextNumber(-2.4, 2.4), 5.4, 16), from.Z)
				P(V(0.1, 0.06, (to - from).Magnitude + 0.05), CFrame.lookAt((from + to) / 2, to), { rgb(232, 246, 255), Mat.SmoothPlastic, 0.2 }, SOLTO)
				from = to
			end
		end
	end)
	pai = before
	P(V(17, 1, 24), C(0, 4.7, -182), { rgb(104, 150, 192), Mat.Ice })
	local grip = PhysicalProperties.new(0.9, 0.7, 0, 4, 1)
	local ice = cil(RAIO_COVIL + 4, 1, C(COVIL) * C(0, -0.5, 0), { rgb(44, 48, 62), Mat.Ice }, { nome = "Gelo", igual = true }) -- escuro: o chefe e os avisos aparecem bem em cima
	ice.CustomPhysicalProperties, ice.Reflectance = grip, 0.1
	for _, q in { { 30, 0, 9 }, { 16, 5, 5 }, { 11, -14, 12 }, { 13, 20, -12 }, { 9, -24, -6 } } do -- manchas mais claras no gelo
		cil(q[1] / 2, 0.06, C(COVIL + V(q[2], 0.02, q[3])), { rgb(84, 92, 112), Mat.Ice, 0.6 }, SOLTO)
	end
	for i = 1, 15 do -- rachaduras que saem do meio
		local from, turn = COVIL + V(0, 0.05, 0), i / 15 * PI * 2
		for k = 1, 7 do
			turn += rnd:NextNumber(-0.42, 0.42)
			local to = from + V(math.cos(turn), 0, math.sin(turn)) * rnd:NextNumber(3.6, 7)
			if (to - COVIL).Magnitude < RAIO_COVIL - 1 then
				P(V(0.34 - k * 0.035, 0.06, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), { rgb(150, 204, 246), Mat.SmoothPlastic, 0.45 }, SOLTO)
			end
			from = to
		end
	end
	-- parede invisivel em roda: a investida bate nela
	for i = 0, 27 do
		local a = i / 28 * PI * 2
		if math.sin(a) < 0.985 then
			P(V(11, 60, 2), C(COVIL) * CFrame.Angles(0, -a, 0) * C(RAIO_COVIL + 3, 28, 0) * ang(0, 90, 0), NADA, { nome = "Limite" })
		end
	end
	local function roda(degrees, r, y) -- 0 = entrada; cresce para a direita de quem entra
		local a = math.rad(degrees)
		return C(COVIL + V(math.sin(a) * r, y or 0, math.cos(a) * r)) * CFrame.Angles(0, a, 0)
	end
	for i, deg in { 26, 52, 78, 104, 128, 232, 256, 282, 308, 334 } do
		if i % 2 == 1 then
			liso(string.format("Agulha:%d:%d", ({ 15, 19, 12 })[i % 3 + 1], i % 4 + 1), roda(deg, RAIO_COVIL + 1, -0.6) * ang(0, rnd:NextNumber(-30, 30), 0))
		else
			liso(string.format("Cristais:3:7:%d", i % 3 + 1), roda(deg, RAIO_COVIL - 0.5, -0.4), { escala = 1.5 })
		end
		monte(roda(deg + 11, RAIO_COVIL + 2).X, roda(deg + 11, RAIO_COVIL + 2).Z, 5, 2)
	end
	for _, p in pai:GetChildren() do -- os montes foram postos no nivel da vila
		if p.Name == "Neve" and p.Position.Y < ORIGEM.Y + 4 then
			p.Position += V(0, 5.2, 0)
		end
	end
	-- a carcaca: uma nave de costelas no fundo, atras da cama dele
	for i = 0, 5 do
		local z = -250 - i * 4.6
		for s = -1, 1, 2 do
			local tall = 15 - math.abs(i - 2) * 1.3
			if not (i == 4 and s == 1) then -- uma partiu
				liso(string.format("Costela:%d:%d", math.floor(tall), i % 3 + 1), C(s * 8.6, 4.8, z) * ang(0, if s > 0 then 180 else 0, 0) * ang(rnd:NextNumber(-5, 5), 0, 0))
			else
				liso("Costela:9:2", C(13, 5.6, z + 2) * ang(0, 30, -86))
			end
			P(V(1.6, 9, 1.6), C(s * 9.2, 9.5, z), NADA)
		end
	end
	-- o torii da entrada, lanternas de pedra com fogo frio e as oferendas
	torii(C(0, 5.2, -187), 0.78)
	for _, deg in { 40, 90, 140, 220, 270, 320 } do
		local at = roda(deg, RAIO_COVIL - 5)
		liso("Toro", at)
		P(V(2, 6, 2), at * C(0, 3, 0), NADA, { nome = "Corpo" })
		local core = bola(0.95, at * C(0, 4.1, 0), { rgb(70, 160, 255), Mat.Neon }, { solto = true, nome = "FogoFrio" })
		chama(core, 1.3, 12)
		for _, e in core:GetChildren() do
			e.Color = ColorSequence.new(rgb(206, 238, 255), rgb(40, 120, 240))
		end
		luz(core, 30, 0.9, FRIO)
		local stick = roda(deg + 9, RAIO_COVIL - 3) * ang(rnd:NextNumber(-9, 9), 0, rnd:NextNumber(-9, 9))
		cil(0.22, 9, stick * C(0, 4, 0), VIGA, SOLTO)
		for k = 0, 2 do -- tiras de pano vermelho
			P(V(0.5, 3 - k * 0.6, 0.06), stick * C(0.3 + k * 0.1, 7 - k * 0.9, 0) * ang(0, k * 50, -16 - k * 6), { rgb(150, 34, 42), Mat.Fabric }, SOLTO)
		end
	end
	local moon = P(V(1, 1, 1), C(COVIL + V(0, 34, 0)), NADA, SOLTO)
	luz(moon, 60, 1.1, rgb(190, 208, 255))
	-- a parede que fecha a luta
	grupo("Selo", function()
		local block = P(V(16, 12.4, 1.6), C(0, 11, -184), GELO, { nome = "Bloco", igual = true })
		block.Transparency, block.CanCollide = 1, false
	end)
	-- o tesouro, preso num bloco de gelo no fundo da carcaca
	grupo("Bau", function(model)
		local k, cf = 1.5, C(0, 5.2, -256) * ang(0, 180, 0)
		P(V(4.4, 2, 2.8) * k, cf * C(0, k, 0), TABUA2, { nome = "Caixa" })
		for _, sx in { -1.95, 0, 1.95 } do
			P(V(0.45, 2.08, 2.96) * k, cf * C(sx * k, k, 0), BRANCA, SOLTO)
		end
		P(V(4.2, 0.1, 2.6) * k, cf * C(0, 2 * k, 0), { rgb(90, 176, 255), Mat.Neon }, { solto = true, nome = "Brilho" })
		local lid, out = Instance.new("Model"), pai
		lid.Name, lid.Parent = "Tampa", model
		pai = lid
		local hinge = P(V(4.4, 0.3, 0.3) * k, cf * C(0, 2.1 * k, 1.35 * k), FERRO, { solto = true, nome = "Dobradica" })
		for i = 0, 4 do
			local a = PI * (i + 0.5) / 5
			local at = cf * C(0, 2.05 * k + math.sin(a) * 0.975 * k, -math.cos(a) * 1.3 * k) * CFrame.Angles(-PI / 2 + a, 0, 0)
			P(V(4.4, 0.92, 0.3) * k, at, TABUA2, SOLTO)
			for _, sx in { -1.95, 0, 1.95 } do
				P(V(0.45, 0.96, 0.42) * k, at * C(sx * k, 0, 0), BRANCA, SOLTO)
			end
		end
		pai = out
		for _, p in lid:GetChildren() do
			if p ~= hinge then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1, w.Parent = hinge, p, p
				p.Anchored, p.Massless = false, true
			end
		end
		P(V(9, 7, 7), cf * C(0, 3.2, 0) * ang(4, 8, -3), { rgb(150, 206, 244), Mat.Ice, 0.35 }, { nome = "Gelo", igual = true })
		local q = prompt(P(V(1, 1, 1), cf * C(0, 3.4, -3.4), NADA, { solto = true, nome = "Toque" }), "Abrir", "Ba\u{FA} do covil", 0.6)
		q.Enabled = false
	end)
	local back = portal("PortalCovil", roda(205, RAIO_COVIL - 8) * ang(0, 0, 0), "Voltar", "Portal")
	back.Toque:FindFirstChildOfClass("ProximityPrompt").Enabled = false
	back.Fenda.Transparency = 1 -- apagado ate a vitoria
	back.Fenda:FindFirstChildOfClass("PointLight").Enabled = false
end

function Z.Mata()
	local count = 0
	for _ = 1, 900 do
		local x, z = rnd:NextNumber(-92, 92), rnd:NextNumber(-196, 66)
		local out = dentro(x, z)
		local shrine = math.abs(x) < 17 and z < -112 and z > -182 or Vector2.new(x - COVIL.X, z - COVIL.Z).Magnitude < RAIO_COVIL + 14
		if out > 2 and out < 46 and not shrine and count < 120 then
			count += 1
			local tall = ({ 18, 23, 28 })[rnd:NextInteger(1, 3)]
			liso(string.format("Pinheiro:%d:%d", tall, rnd:NextInteger(1, 2)), C(x, altura(x, z) - 0.5, z) * ang(rnd:NextNumber(-3, 3), rnd:NextNumber(0, 360), rnd:NextNumber(-3, 3)), { escala = rnd:NextNumber(0.85, 1.25) })
		end
	end
	for _, q in { { -14, -50, 0.5 }, { 27, -62, 0.6 }, { -40, -84, 0.7 }, { 41, -106, 0.8 }, { -26, -115, 0.75 }, { 36, -12, 0.8 }, { -36, -10, 0.85 }, { -24, -14, 0.6 }, { 22, -8, 0.6 }, { -41, -50, 0.7 } } do
		liso("Pinheiro:18:" .. rnd:NextInteger(1, 2), C(q[1], altura(q[1], q[2]) - 0.4, q[2]) * ang(0, rnd:NextNumber(0, 360), 0), { escala = q[3] })
		P(V(1, 6, 1), C(q[1], 3, q[2]), NADA)
	end
	-- limites invisiveis
	for _, q in { { V(2, 70, 190), V(60, 30, -60) }, { V(2, 70, 190), V(-60, 30, -60) }, { V(124, 70, 2), V(0, 30, 30) } } do
		P(q[1], C(q[2]), NADA, { nome = "Limite" })
	end
	P(V(38, 70, 2), C(-41, 30, -142), NADA, { nome = "Limite" })
	P(V(38, 70, 2), C(41, 30, -142), NADA, { nome = "Limite" })
end

-- portal redondo de gelo: `f` no chao, olhando para -Z
function portal(name, f, action, object)
	return grupo(name, function()
		cil(6.5, 0.7, f * C(0, 0.3, 0), PEDRA)
		cil(5.4, 0.5, f * C(0, 0.8, 0), PEDRA2)
		for i = 0, 12 do
			local a = PI * (i / 12) * 1.24 - 0.12 * PI
			local at = f * C(math.cos(a) * 5, 6 + math.sin(a) * 5, 0) * CFrame.Angles(0, 0, a)
			P(V(1.7, 2, 2), at, if i % 3 == 0 then GELO else PEDRA, SOLTO)
		end
		local gate = cil(4.2, 0.3, f * C(0, 6, 0) * ang(90, 0, 0), { rgb(96, 178, 240), Mat.Neon, 0.35 }, { solto = true, nome = "Fenda", igual = true })
		luz(gate, 24, 1.6, FRIO)
		liso("Cristais:2:5:1", f * C(-5.6, 0.4, 1))
		liso("Cristais:2:5:2", f * C(5.6, 0.4, 1))
		prompt(P(V(1, 1, 1), f * C(0, 4, -1), NADA, { solto = true, nome = "Toque" }), action, object, 0.5)
	end)
end

local ENTRADA = CFrame.new(44, 0, -18) * CFrame.Angles(0, math.rad(112), 0)
function Z.Portais()
	local back = portal("PortalSaida", C(0, 0, 9), "Voltar", "Portal")
	back.WorldPivot = ORIGEM * C(0, 0, 9)
	local entry = portal("PortalEntrada", ORIGEM:Inverse() * ENTRADA, "Descer", "Vila da Nevasca")
	entry.WorldPivot = ENTRADA
	P(V(4, 1, 4), C(0, 1.5, 0) * ang(0, 0, 0), NADA, { solto = true, nome = "Inicio" })
end

local ORDEM = { "Rua", "Casas", "Fogueira", "Lanternas", "Lago", "Santuario", "Gruta", "Covil", "Mata", "Portais" }

function M.gerar()
	-- em aparelho fraco, corta a distancia e nao as luzes: sem elas a vila fica toda azul. So da para ligar no modo de edicao
	local Lighting = game:GetService("Lighting")
	Lighting.LightingStyle, Lighting.PrioritizeLightingQuality = Enum.LightingStyle.Realistic, true
	rnd = Random.new(11)
	local old = workspace:FindFirstChild("Nevasca")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Nevasca"
	root:SetAttribute("Origem", ORIGEM)
	root.Parent = workspace
	chao()
	local lines = {}
	for _, name in ORDEM do
		local before = #root:GetDescendants()
		pai = root
		if name ~= "Lanternas" and name ~= "Fogueira" and name ~= "Santuario" and name ~= "Gruta" and name ~= "Portais" then
			pai = Instance.new("Folder")
			pai.Name, pai.Parent = name, root
		end
		Z[name]()
		table.insert(lines, name .. " " .. #root:GetDescendants() - before)
		task.wait()
	end
	return table.concat(lines, ", ")
end

return M
