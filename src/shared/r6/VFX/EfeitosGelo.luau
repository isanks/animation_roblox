--!strict
-- VFX da Geada: lascas de gelo que saltam do corte e o alvo congelado, com cristais que nascem do chao e se quebram no fim.
-- Os cristais sao copias de ReplicatedStorage.PecasGelo (feitas por Nevasca, no servidor). Destino: ReplicatedStorage.VFX

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Efeitos = require(script.Parent:WaitForChild("Efeitos") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local util = Efeitos.util

local Gelo = {}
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

-- pedacos que voam e caem
local function chips(at: Vector3, count: number, size: number, speed: number, floor: number)
	local folder = util.newAnchor(CFrame.new(at))
	local list = {}
	for i = 1, count do
		local p = Instance.new("Part")
		local s = size * rnd(0.4, 1)
		p.Size = Vector3.new(s * 0.5, s * 0.4, s)
		p.Color, p.Material, p.Transparency = ICE:Lerp(WHITE, rnd(0, 0.8)), Enum.Material.Ice, 0.15
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = folder
		local a = rnd(0, 2 * math.pi)
		list[i] = { p = p, v = Vector3.new(math.cos(a) * speed * rnd(0.3, 1), speed * rnd(0.5, 1.3), math.sin(a) * speed * rnd(0.3, 1)), spin = Vector3.new(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)), from = at + Vector3.new(rnd(-0.8, 0.8), rnd(-1, 1), rnd(-0.8, 0.8)) }
	end
	folder.Parent = workspace
	util.animate(0.95, function(t: number, x: number)
		for _, c in list do
			local q = c.from + c.v * t - Vector3.new(0, 34 * t * t, 0)
			c.p.CFrame = CFrame.new(q.X, math.max(floor + 0.1, q.Y), q.Z) * CFrame.Angles(c.spin.X * t, c.spin.Y * t, c.spin.Z * t)
			c.p.Transparency = 0.15 + 0.85 * util.smooth((x - 0.6) / 0.4)
		end
	end)
	Debris:AddItem(folder, 1)
	return folder
end

-- poeira de gelo no caminho do corte; com `ember`, fagulhas dessa cor que sobem (Sentenca)
function Gelo.corte(anchor: BasePart, ember: Color3?)
	for i = -1, 1 do
		local a = Instance.new("Attachment")
		a.Position, a.Parent = Vector3.new(i * 3, 3.6 - math.abs(i) * 1.4, 0), anchor
		puff(a, SPARK, 7, function(e)
			e.LightEmission, e.Brightness = 0.8, 1.6
			e.Size, e.Transparency = NumberSequence.new(0.34, 0), NumberSequence.new(0, 0.7)
			e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.3, 0.8), NumberRange.new(3, 9), 3, Vector3.new(0, if ember then 8 else -9, 0)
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
end

-- O alvo vira gelo enquanto o atributo Travado durar.
function Gelo.prender(model: Model)
	local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not body then
		return
	end
	local scale = model:GetScale()
	local floor = util.groundY and util.groundY(body) or body.Position.Y - 3 * scale
	local foot = Vector3.new(body.Position.X, floor, body.Position.Z)
	local skin = Instance.new("Highlight")
	skin.FillColor, skin.OutlineColor, skin.DepthMode = Color3.fromRGB(120, 200, 255), WHITE, Enum.HighlightDepthMode.Occluded
	skin.FillTransparency, skin.OutlineTransparency, skin.Adornee, skin.Parent = 1, 1, model, model
	TweenService:Create(skin, TweenInfo.new(0.12), { FillTransparency = 0.38, OutlineTransparency = 0.25 }):Play()
	local anchor = util.newAnchor(CFrame.new(foot + Vector3.new(0, 0.5, 0)))
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = ICE, 12 * scale, 2.4, anchor
	local shards = {}
	local source = ReplicatedStorage:FindFirstChild("PecasGelo")
	local kinds = if source then source:GetChildren() else {}
	for i = 1, if #kinds > 0 then 7 else 0 do
		local a = i / 7 * 2 * math.pi + rnd(-0.3, 0.3)
		local away = Vector3.new(math.cos(a), 0, math.sin(a))
		local size = scale * (if i % 2 == 0 then rnd(0.3, 0.42) else rnd(0.5, 0.66))
		-- os de tras sobem mais, para o corpo continuar a vista
		local copy = Instance.new("Model")
		for _, piece in kinds[random:NextInteger(1, #kinds)]:GetChildren() do
			if piece:IsA("BasePart") then
				piece:Clone().Parent = copy
			end
		end
		copy.WorldPivot = CFrame.identity
		copy.Parent = anchor
		copy:ScaleTo(size)
		local at = CFrame.new(foot + away * 1.9 * scale) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -rnd(0.15, 0.5))
		table.insert(shards, { model = copy, at = at, deep = 3 * size, late = i * 0.012 })
	end
	anchor.Parent = workspace
	puff(anchor, SMOKE, 16, function(e)
		e.Size, e.Transparency = NumberSequence.new(1.6 * scale, 4 * scale), NumberSequence.new(0.5, 1)
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.6, 1.2), NumberRange.new(4, 11), 4, Vector2.new(180, 25)
	end)
	chips(foot + Vector3.new(0, 1, 0), 8, 0.6 * scale, 11, floor)
	Sons.tocar("congela", foot)
	local done = false
	util.animate(12, function(t: number)
		if done then
			return
		end
		for _, s in shards do
			local up = util.easeOut((t - s.late) / 0.16)
			if up < 1 or not s.set then
				s.model:PivotTo(s.at * CFrame.new(0, -s.deep * (1 - up), 0))
				s.set = up >= 1
			end
		end
		if not model.Parent or model:GetAttribute("Travado") ~= "Gelo" or t > 11 then
			done = true
			skin:Destroy()
			anchor:Destroy()
			Sons.tocar("quebraGelo", foot)
			local core = chips(foot + Vector3.new(0, 2.4 * scale, 0), 20, 1 * scale, 15, floor)
			puff(core, SPARK, 26, function(e)
				e.LightEmission, e.Brightness = 0.8, 1.6
				e.Size, e.Transparency = NumberSequence.new(0.5, 0), NumberSequence.new(0, 0.7)
				e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(0.4, 0.9), NumberRange.new(8, 20), 3, Vector3.new(0, -12, 0)
			end)
		end
	end)
end

Gelo.util = { puff = puff, chips = chips } -- usadas tambem por EfeitosGeada

return Gelo
