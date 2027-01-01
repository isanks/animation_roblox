--!strict
-- O que se ve do puzzle da Vila da Nevasca: medidor do fogo (com a rajada que se aproxima e o abrigo), o tempo que falta a
-- cada lanterna, a porta de gelo derretendo e a Geada que respira luz no pedestal. As regras ficam em Nevasca, no servidor.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Vento = require(ReplicatedStorage:WaitForChild("Vento") :: ModuleScript) :: any

local player = Players.LocalPlayer
local found = workspace:WaitForChild("Nevasca", 20)
if not found then
	return
end
local village = found :: any
local rgb = Color3.fromRGB
local FIRE, LOW, ICE, PALE = rgb(255, 150, 62), rgb(226, 62, 44), rgb(150, 214, 255), rgb(236, 240, 248)
local STAYS_LIT = 120 -- igual ao de Nevasca

---------------------------------------------------------------- medidor

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Parent = "Nevasca", false, true, 3, player:WaitForChild("PlayerGui")
local panel = Instance.new("CanvasGroup")
panel.Name, panel.AnchorPoint, panel.Position, panel.Size = "Fogo", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -128), UDim2.fromOffset(300, 50) -- acima do painel de vida
panel.BackgroundTransparency, panel.GroupTransparency, panel.Visible, panel.Parent = 1, 1, false, gui
local scale = Instance.new("UIScale")
scale.Parent = panel

local function text(align: Enum.TextXAlignment): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size, l.Position = 1, UDim2.new(1, -28, 0, 20), UDim2.fromOffset(28, 0)
	l.FontFace, l.TextSize, l.TextColor3, l.TextXAlignment = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium), 14, PALE, align
	l.TextStrokeTransparency, l.TextStrokeColor3, l.Parent = 0.6, rgb(8, 10, 18), panel
	return l
end
local function bar(y: number, high: number, color: Color3): Frame
	local back, fill = Instance.new("Frame"), Instance.new("Frame")
	back.Size, back.Position, back.BackgroundColor3, back.BackgroundTransparency, back.BorderSizePixel, back.Parent = UDim2.new(1, -28, 0, high), UDim2.fromOffset(28, y), rgb(12, 14, 22), 0.3, 0, panel
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel, fill.Parent = UDim2.fromScale(1, 1), color, 0, back
	for _, f in { back, fill } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius, corner.Parent = UDim.new(0.5, 0), f
	end
	return fill
end
local name, state = text(Enum.TextXAlignment.Left), text(Enum.TextXAlignment.Right)
name.Text = "Fogo"
local fireFill, windFill = bar(24, 9, FIRE), bar(39, 3, PALE)
local gem = Instance.new("Frame")
gem.AnchorPoint, gem.Position, gem.Size, gem.Rotation, gem.BorderSizePixel, gem.BackgroundColor3, gem.Parent = Vector2.new(0.5, 0.5), UDim2.fromOffset(12, 27), UDim2.fromOffset(13, 13), 45, 0, FIRE, panel

local shown = false
local function toggle(on: boolean)
	if shown == on then
		return
	end
	shown = on
	panel.Visible = true
	local tween = TweenService:Create(panel, TweenInfo.new(0.25), { GroupTransparency = if on then 0 else 1 })
	tween.Completed:Once(function()
		panel.Visible = shown
	end)
	tween:Play()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		Sons.tocar(if on then "pegaFogo" else "apagaFogo", root)
	end
end

---------------------------------------------------------------- tempo de cada lanterna: um anel que se esvazia em cima dela

type Ring = { model: Model, gui: BillboardGui, fill: Frame, lit: boolean }
local rings: { Ring } = {}
for i = 1, 4 do
	local model = village:WaitForChild("Lanternas"):WaitForChild("Lanterna" .. i) :: Model
	local board = Instance.new("BillboardGui")
	board.Size, board.StudsOffsetWorldSpace, board.MaxDistance, board.LightInfluence = UDim2.fromScale(3.2, 0.3), Vector3.new(0, 5.2, 0), 120, 0
	board.Enabled, board.Adornee, board.ResetOnSpawn, board.Parent = false, model:WaitForChild("Corpo") :: BasePart, false, gui
	local back, fill = Instance.new("Frame"), Instance.new("Frame")
	back.Size, back.BackgroundColor3, back.BackgroundTransparency, back.BorderSizePixel, back.Parent = UDim2.fromScale(1, 1), rgb(14, 16, 26), 0.35, 0, board
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel, fill.Parent = UDim2.fromScale(1, 1), FIRE, 0, back
	rings[i] = { model = model, gui = board, fill = fill, lit = false }
end

---------------------------------------------------------------- porta e espada

local door = village:WaitForChild("PortaGelo"):WaitForChild("Bloco") :: BasePart
local top = door.CFrame + Vector3.new(0, 5, 1)
village:GetAttributeChangedSignal("PortaAberta"):Connect(function()
	if not village:GetAttribute("PortaAberta") then
		return
	end
	Sons.tocar("derrete", top.Position)
	local steam = Instance.new("Part")
	steam.Size, steam.Transparency, steam.Anchored, steam.CanCollide, steam.CanQuery, steam.CanTouch = Vector3.new(11, 9, 1), 1, true, false, false, false
	steam.CFrame, steam.Parent = door.CFrame + Vector3.new(0, 0, 1.5), workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.Rate, e.LightInfluence = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(rgb(226, 240, 255)), 46, 0.4
	e.Size, e.Transparency = NumberSequence.new(2, 6), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.SpreadAngle, e.RotSpeed, e.Parent = NumberRange.new(1.2, 2.4), NumberRange.new(3, 7), Vector2.new(30, 30), NumberRange.new(-30, 30), steam
	e.EmissionDirection = Enum.NormalId.Top
	task.delay(3.2, function()
		e.Enabled = false
		task.wait(2.5)
		steam:Destroy()
	end)
	local character = player.Character
	if character and player:GetAttribute("NaNevasca") then
		character:SetAttribute("Tremor", 1.2)
		character:SetAttribute("TremorEm", os.clock())
	end
end)

local pedestal = village:WaitForChild("Pedestal")
local blade: BasePart? = nil
local home = CFrame.identity
task.spawn(function()
	local model = pedestal:WaitForChild("Geada", 30) :: BasePart?
	if model then
		blade, home = model, model:GetPivot()
		local at = Instance.new("Attachment")
		at.Position, at.Parent = Vector3.new(0, 0, -2.5), model
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(rgb(190, 234, 255)), 1
		e.Size, e.Lifetime, e.Rate, e.Speed = NumberSequence.new(0.3, 0), NumberRange.new(1, 2.4), 12, NumberRange.new(0.5, 2)
		e.SpreadAngle, e.Acceleration, e.Parent = Vector2.new(180, 180), Vector3.new(0, 1.4, 0), at
	end
end)

---------------------------------------------------------------- braco erguido com a tocha, em quem estiver com fogo

local RAISED = CFrame.Angles(0.32, 0, math.rad(-104))
local lift: { [Player]: number } = {}
RunService.PreSimulation:Connect(function(dt) -- depois da animacao, antes de o corpo ser posto no lugar
	for _, other in Players:GetPlayers() do
		local want = if other:GetAttribute("Fogo") then 1 else 0
		local now = lift[other] or 0
		if want == 0 and now < 0.01 then
			lift[other] = nil
			continue
		end
		now += (want - now) * (1 - math.exp(-12 * dt))
		lift[other] = now
		local torso = other.Character and other.Character:FindFirstChild("Torso")
		local shoulder = torso and torso:FindFirstChild("Left Shoulder") :: Motor6D?
		if shoulder then
			shoulder.Transform = shoulder.Transform:Lerp(RAISED * CFrame.Angles(0, 0, 0.05 * math.sin(os.clock() * 3)), now)
		end
	end
end)

RunService.PreRender:Connect(function()
	local there = player:GetAttribute("NaNevasca") == true
	local fire = player:GetAttribute("Fogo") :: number?
	toggle(fire ~= nil)
	scale.Scale = math.clamp(gui.AbsoluteSize.Y / 720, 0.7, 1.3)
	local clock = workspace:GetServerTimeNow()
	if fire then
		local near, force = Vento.aviso(clock), Vento.forca(clock)
		local safe = player:GetAttribute("Abrigo") == true
		fireFill.Size = UDim2.fromScale(math.clamp(fire, 0, 1), 1)
		fireFill.BackgroundColor3 = LOW:Lerp(FIRE, math.clamp(fire * 2, 0, 1))
		windFill.Size = UDim2.fromScale(near or 0, 1)
		local beat = 1 + 0.16 * math.sin(os.clock() * (if fire < 0.35 then 16 else 7))
		gem.Size, gem.BackgroundColor3 = UDim2.fromOffset(13 * beat, 13 * beat), fireFill.BackgroundColor3
		state.Text = if safe then "Abrigado" elseif force > 0.2 then "Proteja o fogo" elseif near then "O vento vem a\u{ED}" else ""
		state.TextColor3 = if safe then ICE elseif near then rgb(255, 190, 150) else PALE
	else
		state.Text = ""
	end
	for _, ring in rings do
		local till = (ring.model:GetAttribute("AcesaAte") :: number?) or 0
		local on = till > clock
		if on and not ring.lit and there then
			Sons.tocar("pegaFogo", (ring.gui.Adornee :: BasePart).Position)
		end
		ring.lit = on
		ring.gui.Enabled = on and there and till < 1e12
		ring.fill.Size = UDim2.fromScale(math.clamp((till - clock) / STAYS_LIT, 0, 1), 1)
	end
	if blade and there then
		blade:PivotTo(home * CFrame.new(0, 0, 0.25 * math.sin(os.clock() * 1.3)) * CFrame.Angles(0, 0, os.clock() * 0.5))
	end
end)
