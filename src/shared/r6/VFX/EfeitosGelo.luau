--!strict
-- Gelo usado por todos: lascas que voam e quicam, ourico de cristais, rachaduras acesas no chao, a trilha congelada do corte da
-- Geada, o acerto e o bloco que prende o alvo. As pecas vem de ReplicatedStorage.PecasGeada. Destino: ReplicatedStorage.VFX

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Efeitos = require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any
local groundY = (require(script.Parent:WaitForChild("EfeitosEclipse") :: ModuleScript) :: any).util.groundY
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local util = Efeitos.util
local newAnchor, animate, easeOut, smooth = util.newAnchor, util.animate, util.easeOut, util.smooth

local Gelo = {}
local V, UP, FLAT, TAU, PI = Vector3.new, Vector3.yAxis, Vector3.new(1, 0, 1), math.pi * 2, math.pi
local ICE, WHITE = Color3.fromRGB(140, 214, 255), Color3.fromRGB(232, 248, 255)
local SPARK, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local random = Random.new()

local function rnd(a: number, b: number): number
	return random:NextNumber(a, b)
end

local function puff(parent: Instance, texture: string, count: number, set: (ParticleEmitter) -> ())
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.Rate, e.LightInfluence = texture, ColorSequence.new(WHITE, ICE), 0, 0.2
	e.Rotation, e.SpreadAngle = NumberRange.new(0, 360), Vector2.new(180, 180)
	set(e)
	e.Parent = parent
	e:Emit(count)
end

-- Copia uma peca de gelo (ou de raiz, para EfeitosRaizes). Devolve a funcao que a poe num lugar, com um tamanho e uma opacidade.
type Place = (CFrame, number | Vector3, number) -> ()
local function piece(parent: Instance, name: string): Place
	local model: Instance? = nil
	for _, place in { "PecasGeada", "PecasRaizes" } do
		local source = ReplicatedStorage:FindFirstChild(place)
		model = model or (source and source:FindFirstChild(name))
	end
	local core = model and model:FindFirstChild("Base")
	local list = {}
	for _, item in if core then core:GetChildren() else {} do
		if item:IsA("MeshPart") then
			local p = item:Clone()
			p:ClearAllChildren()
			p.Anchored, p.CastShadow = true, false
			p.Transparency = 1
			p.Parent = parent
			table.insert(list, { p = p, at = (core :: BasePart).CFrame:PointToObjectSpace(item.Position), size = item.Size, solid = item.Transparency })
		end
	end
	local last, seen = Vector3.zero, 0
	return function(frame, size, alpha)
		if alpha <= 0.001 and seen <= 0.001 then
			return
		end
		local wide = if typeof(size) == "Vector3" then size else Vector3.one * (size :: number)
		local resized = (wide - last).Magnitude > 0.002
		for _, e in list do
			if resized then
				e.p.Size = e.size * wide
			end
			e.p.CFrame = frame * CFrame.new(e.at * wide)
			if alpha ~= seen then
				e.p.Transparency = 1 - (1 - e.solid) * math.clamp(alpha, 0, 1)
			end
		end
		last, seen = wide, alpha
	end
end

-- Lascas: saem rapido, o ar as freia, caem e quicam uma vez ou duas.
local function chips(at: Vector3, count: number, size: number, speed: number, floor: number)
	local folder = newAnchor(CFrame.new(at))
	local list = {}
	for i = 1, count do
		local a, out = rnd(0, TAU), rnd(0.35, 1)
		list[i] = {
			put = piece(folder, if i % 3 == 0 then "caco2" else "caco1"),
			size = size * (if i % 4 == 0 then rnd(0.9, 1.3) else rnd(0.35, 0.75)),
			v = V(math.cos(a) * speed * 1.7 * out, speed * rnd(0.5, 1.5), math.sin(a) * speed * 1.7 * out),
			at = at + V(rnd(-0.8, 0.8), rnd(-1, 1), rnd(-0.8, 0.8)),
			turn = CFrame.Angles(rnd(0, 6), rnd(0, 6), 0),
			spin = V(rnd(-14, 14), rnd(-14, 14), rnd(-14, 14)),
		}
	end
	folder.Parent = workspace
	local last = 0
	animate(1.15, function(t: number, x: number)
		local dt = math.min(t - last, 0.05)
		last = t
		local gone = smooth((x - 0.62) / 0.38)
		for _, c in list do
			c.v = V(c.v.X * math.exp(-2.6 * dt), c.v.Y - 46 * dt, c.v.Z * math.exp(-2.6 * dt))
			c.at += c.v * dt
			local rest = floor + 0.12 * c.size
			if c.at.Y < rest and c.v.Y < 0 then
				c.at, c.v, c.spin = V(c.at.X, rest, c.at.Z), c.v * V(0.55, -0.34, 0.55), c.spin * 0.45
			end
			c.turn *= CFrame.Angles(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt)
			c.put(CFrame.new(c.at) * c.turn.Rotation, c.size, 1 - gone)
		end
	end)
	task.delay(1.3, folder.Destroy, folder)
	return folder
end

-- Estouro em ourico: abre de uma vez, segura `hold` segundos e se quebra. `way` = para onde a parte de cima aponta.
local function ourico(at: Vector3, size: number, hold: number, way: Vector3?, floor: number?)
	local anchor = newAnchor(CFrame.new(at))
	local put = piece(anchor, "ourico")
	local frame = (if way then CFrame.lookAt(at, at + way) * CFrame.Angles(-PI / 2, 0, 0) else CFrame.new(at)) * CFrame.Angles(0, rnd(0, TAU), 0)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Parent = ICE, 5 + size * 3, anchor
	anchor.Parent = workspace
	local broken = false
	animate(hold + 0.22, function(t: number)
		local u = t / 0.065
		local open = if u < 1 then 0.2 + 0.98 * smooth(u) else 1 + 0.18 * math.exp(-1.6 * (u - 1))
		local gone = smooth((t - hold) / 0.16)
		put(frame, size * open * (1 + 0.15 * gone), 1 - gone)
		light.Brightness = 3.2 * math.exp(-5 * t) * (1 - gone)
		if t >= hold and not broken then
			broken = true
			chips(at + UP * size * 0.3, math.clamp(math.floor(4 + size * 2), 5, 18), 0.25 + 0.16 * size, 6 + 2 * size, floor or at.Y)
		end
	end)
	task.delay(hold + 0.3, anchor.Destroy, anchor)
end

-- Rede de rachaduras acesas que corre pelo chao a partir de um ponto.
local function rachadura(at: Vector3, size: number, life: number)
	local anchor = newAnchor(CFrame.new(at))
	local put = piece(anchor, "rachadura")
	local turn = rnd(0, TAU)
	anchor.Parent = workspace
	animate(life + 0.45, function(t: number)
		local open = size * (0.12 + 0.88 * easeOut(t / 0.2))
		put(CFrame.new(at + UP * 0.12) * CFrame.Angles(0, turn, 0), V(open, 1, open), (1 - smooth((t - life) / 0.4)) * (0.78 + 0.22 * math.cos(t * 21)))
	end)
	task.delay(life + 0.5, anchor.Destroy, anchor)
end

-- Corte da Geada: por onde a lamina passa fica uma crista de cristais no ar, que se solta e se desfaz. O golpe do alto racha o
-- chao. Com `ember` (Sentenca) saem so fagulhas dessa cor, que sobem.
local RADIUS, SWING = 4.5, 0.16 -- iguais aos do arco de Efeitos.corte
function Gelo.corte(anchor: BasePart, root: BasePart, index: any, cut: any, ember: Color3?)
	for i = -1, 1 do
		local a = Instance.new("Attachment")
		a.Position, a.Parent = V(i * 3, 3.6 - math.abs(i) * 1.4, 0), anchor
		puff(a, SPARK, 7, function(e)
			e.LightEmission, e.Brightness = 0.8, 1.6
			e.Size, e.Transparency = NumberSequence.new(0.34, 0), NumberSequence.new(0, 0.7)
			e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.3, 0.8), NumberRange.new(3, 9), 3, V(0, if ember then 8 else -9, 0)
			if ember then
				e.Color = ColorSequence.new(ember:Lerp(Color3.fromRGB(255, 214, 150), 0.6), ember)
			end
		end)
		puff(a, SMOKE, 3, function(e)
			if ember then
				e.Color = ColorSequence.new(ember:Lerp(Color3.new(), 0.45), Color3.fromRGB(24, 8, 12))
			end
			e.Size, e.Transparency = NumberSequence.new(0.8, 2.4), NumberSequence.new(0.78, 1)
			e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.4, 0.7), NumberRange.new(1, 4), 3
		end)
	end
	if ember then
		return
	end
	local strong = index == 4
	local frame, folder = anchor.CFrame, newAnchor(anchor.CFrame)
	local from, to = math.rad(cut.from), math.rad(cut.to)
	local count, big = if strong then 7 elseif index == 3 then 12 else 9, if strong or index == 3 then 1.25 else 0.95
	local shards = {}
	for i = 1, count do
		local f = i / (count + 1)
		local a = from + (to - from) * f
		local out, along = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0) * math.sign(to - from)
		local way = (out + along * rnd(0.5, 1.1) + V(0, 0, rnd(-0.4, 0.4))).Unit -- aponta para fora e para onde a lamina foi
		local right = way:Cross(Vector3.zAxis).Unit
		shards[i] = {
			put = piece(folder, "lasca"),
			at = frame * CFrame.fromMatrix(out * RADIUS * rnd(0.9, 1.05), right, way) * CFrame.Angles(0, rnd(0, TAU), 0),
			size = big * (0.7 + 1.5 * math.sin(f * PI)) * rnd(0.8, 1.2),
			late = SWING * (1 - (1 - math.min(1, f / 0.88)) ^ (1 / 3)),
		}
	end
	folder.Parent = workspace
	animate(0.66, function(t: number)
		for _, s in shards do
			local u = t - s.late
			local grow = if u <= 0 then 0 else 1 + 0.25 * math.exp(-9 * u) - math.exp(-45 * u) * 1.25
			local gone = smooth((u - 0.17) / 0.24)
			s.put(s.at * CFrame.new(0, 2.6 * gone, 0) * CFrame.Angles(0, 2.5 * gone, 0), V(s.size, s.size * math.max(grow, 0.05), s.size) * (1 - 0.5 * gone), if u <= 0 then 0 else 1 - gone)
		end
	end)
	task.delay(0.7, folder.Destroy, folder)
	local floor = groundY(root)
	if strong then
		task.delay(0.1, function()
			local spot = root.Position + root.CFrame.LookVector * FLAT * 5
			spot = V(spot.X, floor, spot.Z)
			rachadura(spot, 5, 0.5)
			ourico(spot, 2.6, 0.24, nil, floor)
		end)
	end
end

-- Onde a Geada acerta: estrela de cristais virada para quem olha; no golpe comum, so lascas.
function Gelo.acerto(at: Vector3, strong: boolean)
	local floor = at.Y - 2.5
	if strong then
		local camera = workspace.CurrentCamera
		ourico(at, 2.1, 0.1, if camera then camera.CFrame.Position - at else nil, floor)
	else
		chips(at, 4, 0.5, 8, floor)
	end
end

-- O alvo fecha dentro de um bloco de gelo enquanto o atributo Travado durar.
function Gelo.prender(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local scale = model:GetScale()
	local floor = groundY(body)
	local foot = V(body.Position.X, floor, body.Position.Z)
	local skin = Instance.new("Highlight")
	skin.FillColor, skin.OutlineColor, skin.DepthMode = Color3.fromRGB(120, 200, 255), WHITE, Enum.HighlightDepthMode.Occluded
	skin.FillTransparency, skin.OutlineTransparency, skin.Adornee, skin.Parent = 1, 1, model, model
	TweenService:Create(skin, TweenInfo.new(0.12), { FillTransparency = 0.45, OutlineTransparency = 0.3 }):Play()
	local anchor = newAnchor(CFrame.new(foot + V(0, 0.5, 0)))
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = ICE, 12 * scale, 2.4, anchor
	-- o lado baixo do bloco fica para a camera, e o corpo continua a vista
	local camera = workspace.CurrentCamera
	local way = if camera then (camera.CFrame.Position - foot) * FLAT else Vector3.zAxis
	local frame = CFrame.lookAt(foot, foot + (if way.Magnitude > 0.1 then way else Vector3.zAxis))
	local block, cracks = piece(anchor, "bloco"), piece(anchor, "rachadura")
	anchor.Parent = workspace
	puff(anchor, SMOKE, 16, function(e)
		e.Size, e.Transparency = NumberSequence.new(1.6 * scale, 4 * scale), NumberSequence.new(0.5, 1)
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.6, 1.2), NumberRange.new(4, 11), 4, Vector2.new(180, 25)
	end)
	chips(foot + V(0, 1, 0), 8, 0.6 * scale, 9, floor)
	Sons.tocar("congela", foot)
	local done = false
	animate(12, function(t: number)
		if done then
			return
		end
		local u = t / 0.13
		local up = if u < 1 then 1.1 * smooth(u) else 1 + 0.1 * math.exp(-2.5 * (u - 1))
		if t < 1 then
			block(frame, V(0.8 + 0.2 * up, math.max(up, 0.05), 0.8 + 0.2 * up) * scale, 1)
		end
		local wide = 6 * scale * easeOut(t / 0.25)
		cracks(CFrame.new(foot + UP * 0.1), V(wide, 1, wide), 0.75 + 0.25 * math.sin(t * 5))
		if not model.Parent or model:GetAttribute("Travado") ~= "Gelo" or t > 11 then
			done = true
			skin:Destroy()
			anchor:Destroy()
			Sons.tocar("quebraGelo", foot)
			ourico(foot + UP * 2 * scale, 4.2 * scale, 0.07, nil, floor)
			local core = chips(foot + V(0, 2.8 * scale, 0), 14, 1.3 * scale, 13, floor)
			puff(core, SPARK, 26, function(e)
				e.LightEmission, e.Brightness = 0.8, 1.6
				e.Size, e.Transparency = NumberSequence.new(0.5, 0), NumberSequence.new(0, 0.7)
				e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.4, 0.9), NumberRange.new(8, 20), 3, V(0, -12, 0)
			end)
		end
	end)
end

Gelo.util = { puff = puff, chips = chips, piece = piece, ourico = ourico, rachadura = rachadura } -- usadas tambem por EfeitosGeada

return Gelo
