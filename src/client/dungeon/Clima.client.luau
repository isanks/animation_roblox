--!strict
-- O ar de cada lugar: luz, ceu, neblina, foco da camera e o que cai do ceu. AREAS diz como e cada um e quando se esta nele;
-- fora delas volta a luz normal do lugar. Tambem apaga as luzes que estao longe (tag Luz).
-- Destino: StarterPlayer.StarterPlayerScripts

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Vento = require(ReplicatedStorage:WaitForChild("Vento") :: ModuleScript) :: any

local rgb = Color3.fromRGB
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local WIND = "rbxassetid://9113203785"
local LIGHT_RANGE = 105

local function effect(class: string): any
	local e = Lighting:FindFirstChildOfClass(class)
	if not e then
		e = Instance.new(class :: any)
		;(e :: any).Parent = Lighting
	end
	return e
end
local sky, bloom = effect("Atmosphere"), effect("BloomEffect")
local grade = Instance.new("ColorCorrectionEffect")
grade.Name, grade.Parent = "Clima", Lighting
local depth = Instance.new("DepthOfFieldEffect")
depth.Name, depth.FarIntensity, depth.NearIntensity, depth.Parent = "Clima", 0, 0, Lighting
local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")

type Area = { dentro: (Vector3) -> boolean, luz: any, ceu: any, brilho: any, cor: any, foco: any, neve: number?, cinza: number?, nevoa: Color3? }
local AREAS: { [string]: Area } = {}

local castle, village = workspace:FindFirstChild("Castelo"), workspace:FindFirstChild("Nevasca")
if castle then
	local at = (castle:GetAttribute("Origem") :: CFrame).Position
	AREAS.castelo = {
		dentro = function(p)
			return p.Y < at.Y + 95 and p.Z < at.Z + 120 and p.X < at.X + 400
		end,
		luz = { Ambient = rgb(102, 102, 148), OutdoorAmbient = rgb(118, 124, 194), Brightness = 2.4, ClockTime = 0.3, ExposureCompensation = 0.14, EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.8 },
		ceu = { Density = 0.38, Offset = 0, Color = rgb(74, 76, 138), Decay = rgb(50, 26, 58), Glare = 0, Haze = 2.2 },
		brilho = { Intensity = 0.35 },
		cor = { Contrast = 0.1, Saturation = 0.08, TintColor = rgb(255, 246, 244) },
		foco = { FarIntensity = 0.12, FocusDistance = 30, InFocusRadius = 60 },
		cinza = 14, nevoa = rgb(104, 100, 170),
	}
end
if village then
	local at = village:GetAttribute("Origem") :: CFrame
	AREAS.nevasca = {
		dentro = function(p)
			local q = at:PointToObjectSpace(p)
			return math.abs(q.X) < 150 and q.Y > -30 and q.Y < 110 and q.Z > -330 and q.Z < 110
		end,
		luz = { Ambient = rgb(54, 68, 118), OutdoorAmbient = rgb(66, 88, 156), Brightness = 1.5, ClockTime = 5.2, ExposureCompensation = 0.25, EnvironmentDiffuseScale = 0.4, EnvironmentSpecularScale = 0.5 },
		ceu = { Density = 0.43, Offset = 0, Color = rgb(64, 92, 170), Decay = rgb(20, 34, 84), Glare = 0, Haze = 2.2 },
		brilho = { Intensity = 0.5, Size = 30, Threshold = 1.4 },
		cor = { Contrast = 0.08, Saturation = 0.1, TintColor = rgb(248, 250, 255) },
		foco = { FarIntensity = 0.3, FocusDistance = 24, InFocusRadius = 46 },
		neve = 150, nevoa = rgb(170, 196, 246),
	}
end

local NORMAL: { [string]: any } = { luz = {}, ceu = {}, brilho = {}, cor = { Contrast = 0, Saturation = 0, TintColor = rgb(255, 255, 255) }, foco = { FarIntensity = 0, FocusDistance = 24, InFocusRadius = 50 } }
for key, object in { luz = Lighting, ceu = sky, brilho = bloom } :: { [string]: any } do
	for _, area in AREAS do
		for name in (area :: any)[key] do
			NORMAL[key][name] = object[name]
		end
	end
end

local current: string? = nil
local function enter(name: string?)
	current = name
	local area: any = if name then AREAS[name] else NORMAL
	local info = TweenInfo.new(0.35)
	for key, object in { luz = Lighting, ceu = sky, brilho = bloom, cor = grade, foco = depth } :: { [string]: any } do
		local goal = table.clone(NORMAL[key])
		for k, v in area[key] do
			goal[k] = v
		end
		TweenService:Create(object, info, goal):Play()
	end
	if rays then
		rays.Enabled = name == nil
	end
end

---------------------------------------------------------------- o que cai do ceu: uma caixa de particulas que anda com a camera

local box = Instance.new("Part")
box.Name, box.Size, box.Transparency = "Clima", Vector3.new(84, 1, 84), 1
box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.CastShadow = true, false, false, false, false
box.Parent = workspace

local function fall(set: (ParticleEmitter) -> ()): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Enabled, e.EmissionDirection = SMOKE, false, Enum.NormalId.Bottom
	e.Rotation, e.LightInfluence = NumberRange.new(0, 360), 0.3
	set(e)
	e.Parent = box
	return e
end
local FADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.05), NumberSequenceKeypoint.new(0.85, 0.15), NumberSequenceKeypoint.new(1, 1) })
local snow = fall(function(e)
	e.Color, e.Transparency = ColorSequence.new(rgb(232, 240, 255)), FADE
	e.Size, e.Lifetime, e.Speed, e.SpreadAngle = NumberSequence.new(0.34, 0.34), NumberRange.new(5, 7), NumberRange.new(5, 8), Vector2.new(20, 20)
end)
local near = fall(function(e) -- flocos grandes, perto
	e.Color, e.Transparency = ColorSequence.new(rgb(244, 248, 255)), FADE
	e.Size, e.Lifetime, e.Speed, e.SpreadAngle = NumberSequence.new(0.6, 0.6), NumberRange.new(5, 6), NumberRange.new(4, 6), Vector2.new(30, 30)
end)
local dust = fall(function(e) -- cinza do castelo
	e.Color, e.Transparency = ColorSequence.new(rgb(255, 150, 96), rgb(150, 120, 120)), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Size, e.Lifetime, e.Speed, e.SpreadAngle, e.LightEmission = NumberSequence.new(0.14), NumberRange.new(5, 9), NumberRange.new(0.5, 2), Vector2.new(180, 180), 0.6
end)

-- nevoa rente ao chao, em volta de quem joga
local floor = box:Clone()
floor:ClearAllChildren()
floor.Name, floor.Size, floor.Parent = "Nevoa", Vector3.new(110, 1, 110), workspace
local mist = Instance.new("ParticleEmitter")
mist.Texture, mist.LightInfluence, mist.Rate, mist.Enabled, mist.EmissionDirection = SMOKE, 0.5, 5, false, Enum.NormalId.Top
mist.Size, mist.Lifetime, mist.Speed = NumberSequence.new(11, 17), NumberRange.new(6, 9), NumberRange.new(0.1, 0.5)
mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.88), NumberSequenceKeypoint.new(1, 1) })
mist.Rotation, mist.RotSpeed, mist.Acceleration, mist.Parent = NumberRange.new(0, 360), NumberRange.new(-6, 6), Vector3.new(-0.3, 0, 0), floor

-- a rajada: riscos brancos que atravessam a tela, vindos do lado do vento
local wall = Instance.new("Part")
wall.Name, wall.Size, wall.Transparency = "Rajada", Vector3.new(1, 26, 70), 1
wall.Anchored, wall.CanCollide, wall.CanQuery, wall.CanTouch, wall.CastShadow = true, false, false, false, false
wall.Parent = workspace
local gusts = {}
for i, spec in { { 0.16, 90, 1.1, 0.35, 8 }, { 3.4, 60, 1.3, 0.86, 1 } } do -- riscos finos e a neve levantada
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightInfluence, e.Enabled = SMOKE, ColorSequence.new(rgb(236, 244, 255)), 0.3, false
	e.Size, e.Speed, e.Lifetime = NumberSequence.new(spec[1]), NumberRange.new(spec[2] * 0.8, spec[2] * 1.2), NumberRange.new(spec[3] * 0.7, spec[3])
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, spec[4]), NumberSequenceKeypoint.new(0.8, spec[4] + 0.04), NumberSequenceKeypoint.new(1, 1) })
	e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Left, Vector2.new(4, 4)
	if i == 1 then
		e.Orientation, e.Squash = Enum.ParticleOrientation.VelocityParallel, NumberSequence.new(3)
	end
	e.Parent = wall
	gusts[i] = e
end

local howl = Instance.new("AudioPlayer")
howl.Name, howl.Asset, howl.Looping, howl.Volume, howl.Parent = "VentoFrio", WIND, true, 0, SoundService
local out, wire = Instance.new("AudioDeviceOutput"), Instance.new("Wire")
out.Parent, wire.SourceInstance, wire.TargetInstance, wire.Parent = howl, howl, out, howl

RunService.PreRender:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera or not current then
		howl.Volume = 0
		return
	end
	local at = camera.CFrame.Position
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	box.CFrame = CFrame.new(at + look * 16 + Vector3.new(0, if current == "castelo" then 8 else 22, 0))
	local character = Players.LocalPlayer.Character
	if character then
		floor.CFrame = CFrame.new(character:GetPivot().Position - Vector3.new(0, 2, 0))
	end
	if current == "nevasca" then
		local force = Vento.forca(workspace:GetServerTimeNow())
		local push = Vento.DIRECAO * (2 + 34 * force)
		snow.Acceleration, near.Acceleration = push, push
		wall.CFrame = CFrame.new(at + look * 20 - Vento.DIRECAO * 44 + Vector3.new(0, 4, 0))
		gusts[1].Rate, gusts[2].Rate = 150 * force, 26 * force
		howl.Volume += ((0.16 + 0.75 * force) - howl.Volume) * math.min(1, dt * 4)
	else
		howl.Volume = 0
	end
end)

---------------------------------------------------------------- onde estou

while true do
	local camera = workspace.CurrentCamera
	if camera then
		local at = camera.CFrame.Position
		local found: string? = nil
		for name, area in AREAS do
			if area.dentro(at) then
				found = name
			end
		end
		if found ~= current then
			enter(found)
			Players.LocalPlayer:SetAttribute("Lugar", found) -- a Musica escuta
			local area = if found then AREAS[found] else nil
			local white, ash = area and area.neve or 0, area and area.cinza or 0
			snow.Rate, near.Rate, dust.Rate = white, white * 0.16, ash
			snow.Enabled, near.Enabled, dust.Enabled = white > 0, white > 0, ash > 0
			mist.Enabled = area ~= nil and area.nevoa ~= nil
			if area and area.nevoa then
				mist.Color = ColorSequence.new(area.nevoa)
			end
			for _, e in gusts do
				e.Rate, e.Enabled = 0, white > 0
			end
			if white > 0 then
				howl:Play()
			else
				howl:Stop()
			end
		end
		for _, lamp in CollectionService:GetTagged("Luz") do
			local close = (lamp :: BasePart).Position ~= nil and ((lamp :: BasePart).Position - at).Magnitude < LIGHT_RANGE
			for _, light in lamp:GetChildren() do
				if light:IsA("Light") then
					light.Enabled = close
				end
			end
		end
	end
	task.wait(0.3)
end
