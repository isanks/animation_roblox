--!strict
-- Painel do jogador: retrato, nome, vida com numero e os cinco lugares de item, na cor da raridade de cada um. O botao ao
-- lado abre a mochila. Embaixo a esquerda; no celular vai para cima, longe do controle de andar.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Itens = require(ReplicatedStorage:WaitForChild("Itens") :: ModuleScript) :: any

local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local DARK, LIGHT, GOOD, BAD = rgb(14, 15, 20), rgb(245, 245, 248), rgb(94, 208, 128), rgb(226, 64, 56)
local BOLD, PLAIN = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold), Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ZIndexBehavior = "Vida", false, true, 2, Enum.ZIndexBehavior.Sibling

local function frame(parent: Instance, position: UDim2, size: UDim2, color: Color3, clear: number?): Frame
	local f = Instance.new("Frame")
	f.Position, f.Size, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.Parent = position, size, color, clear or 0, 0, parent
	return f
end
local function round(instance: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = radius, instance
end
local function stroke(instance: Instance, color: Color3, thick: number, clear: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency, s.ApplyStrokeMode, s.Parent = color, thick, clear, Enum.ApplyStrokeMode.Border, instance
	return s
end
local function text(parent: Instance, position: UDim2, size: UDim2, content: string, height: number, font: Font, align: Enum.TextXAlignment): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size, l.Text, l.TextSize, l.FontFace = 1, position, size, content, height, font
	l.TextColor3, l.TextXAlignment, l.TextTruncate, l.Parent = LIGHT, align, Enum.TextTruncate.AtEnd, parent
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency, s.Parent = DARK, 1.2, 0.45, l
	return l
end

local panel = frame(gui, UDim2.new(0, 26, 1, -26), UDim2.fromOffset(372, 88), DARK, 1)
panel.Name, panel.AnchorPoint = "Painel", Vector2.new(0, 1)
local scale = Instance.new("UIScale")
scale.Parent = panel

-- retrato: o proprio personagem, do peito para cima
local face = frame(panel, UDim2.new(), UDim2.fromOffset(88, 88), rgb(44, 48, 62))
face.ZIndex = 2
round(face, UDim.new(0.5, 0))
local shade = Instance.new("UIGradient")
shade.Color, shade.Rotation, shade.Parent = ColorSequence.new(rgb(255, 255, 255), rgb(90, 94, 110)), 90, face
local view = Instance.new("ViewportFrame")
view.Size, view.BackgroundTransparency, view.Ambient, view.LightColor, view.LightDirection, view.Parent = UDim2.fromScale(1, 1), 1, rgb(150, 154, 172), rgb(255, 250, 240), Vector3.new(-0.6, -0.8, 1), face
round(view, UDim.new(0.5, 0))
local camera = Instance.new("Camera")
camera.FieldOfView, camera.Parent = 28, view
view.CurrentCamera = camera
local ringFrame = frame(panel, UDim2.new(), UDim2.fromOffset(88, 88), DARK, 1)
ringFrame.ZIndex = 3
round(ringFrame, UDim.new(0.5, 0))
local ring = stroke(ringFrame, LIGHT, 3, 0.1)

local function portrait(character: Model)
	character.Archivable = true
	local copy = character:Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Highlight") or d:IsA("Light") then
			d:Destroy()
		elseif d:IsA("BasePart") and d:GetAttribute("NucleoFora") then -- escondida no boneco (ArmadurasVisual); aqui aparece
			d.Transparency = 0
		end
	end
	local weapon = copy:FindFirstChild("Espada")
	if weapon then
		weapon:Destroy()
	end
	local head = copy:FindFirstChild("Head") :: BasePart?
	if head then
		local old = view:FindFirstChildOfClass("Model")
		if old then
			old:Destroy()
		end
		copy.Parent = view
		camera.CFrame = CFrame.lookAt((head.CFrame * CFrame.new(-1.3, 0.35, -5)).Position, (head.CFrame * CFrame.new(0, -0.3, 0)).Position)
	end
end

-- nome, numero e barra
local name = text(panel, UDim2.fromOffset(102, 6), UDim2.fromOffset(170, 20), player.DisplayName, 16, BOLD, Enum.TextXAlignment.Left)
local number = text(panel, UDim2.fromOffset(262, 7), UDim2.fromOffset(108, 20), "", 14, PLAIN, Enum.TextXAlignment.Right)
local back = frame(panel, UDim2.fromOffset(72, 31), UDim2.fromOffset(300, 17), DARK, 0.25)
round(back, UDim.new(0, 5))
local outline = stroke(back, LIGHT, 1, 0.75)
local inner = frame(back, UDim2.fromOffset(28, 2), UDim2.new(1, -30, 1, -4), DARK, 1)
local late, fill = frame(inner, UDim2.new(), UDim2.fromScale(1, 1), rgb(255, 236, 200)), frame(inner, UDim2.new(), UDim2.fromScale(1, 1), GOOD)
for _, f in { late, fill } do
	round(f, UDim.new(0, 3))
end
local gloss = Instance.new("UIGradient")
gloss.Color, gloss.Rotation, gloss.Parent = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 255, 255)), ColorSequenceKeypoint.new(0.45, rgb(226, 226, 226)), ColorSequenceKeypoint.new(1, rgb(150, 150, 158)) }), 90, fill
local ticks = frame(inner, UDim2.new(), UDim2.fromScale(1, 1), DARK, 1)
ticks.ZIndex = 2

-- lugares dos itens: losangos
local byId: { [string]: any } = {}
for _, item in Itens.LISTA do
	byId[item.id] = item
end
for i, where in Itens.LUGARES do
	local gem = frame(panel, UDim2.fromOffset(112 + (i - 1) * 27, 67), UDim2.fromOffset(13, 13), DARK, 0.35)
	gem.AnchorPoint, gem.Rotation = Vector2.new(0.5, 0.5), 45
	local edge = stroke(gem, LIGHT, 1.2, 0.55)
	local function update()
		local item = byId[(player:GetAttribute("Usa_" .. where.id) :: string?) or ""]
		local color = item and Itens.RARIDADES[item.raridade].cor
		TweenService:Create(gem, TweenInfo.new(0.3), { BackgroundColor3 = color or DARK, BackgroundTransparency = if color then 0 else 0.35 }):Play()
		edge.Transparency = if color then 0.1 else 0.55
	end
	player:GetAttributeChangedSignal("Usa_" .. where.id):Connect(update)
	update()
end

-- botao da mochila
local bag = Instance.new("TextButton")
bag.Name, bag.Text, bag.AutoButtonColor, bag.BackgroundTransparency = "Mochila", "", false, 1
bag.Position, bag.Size, bag.Parent = UDim2.fromOffset(252, 54), UDim2.fromOffset(120, 28), panel
local key = frame(bag, UDim2.new(1, -26, 0, 1), UDim2.fromOffset(26, 26), DARK, 0.35)
round(key, UDim.new(0, 6))
local keyText = text(key, UDim2.new(), UDim2.fromScale(1, 1), "I", 14, BOLD, Enum.TextXAlignment.Center)
text(bag, UDim2.new(), UDim2.new(1, -34, 1, 0), "Mochila", 14, PLAIN, Enum.TextXAlignment.Right)
task.spawn(function()
	local action = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("MenuContext"):WaitForChild("Mochila")
	local binding = Instance.new("InputBinding")
	binding.Name, binding.UIButton, binding.Parent = "BotaoNaTela", bag, action
end)

local touch = false
local function updateInput()
	local input = UserInputService.PreferredInput
	touch = input == Enum.PreferredInput.Touch
	keyText.Text = if touch then "\u{2022}" elseif input == Enum.PreferredInput.Gamepad then "\u{29C9}" else "I"
	panel.AnchorPoint = Vector2.new(0, if touch then 0 else 1)
	panel.Position = if touch then UDim2.fromOffset(16, 62) else UDim2.new(0, 26, 1, -26)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateInput)
updateInput()

---------------------------------------------------------------- vida

local ratio, shakeAt = 1, 0
local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local before = humanoid.Health
	local function update()
		local max = math.max(1, humanoid.MaxHealth)
		ratio = math.clamp(humanoid.Health / max, 0, 1)
		number.Text = math.ceil(humanoid.Health) .. " / " .. math.round(max)
		local size = UDim2.fromScale(ratio, 1)
		TweenService:Create(fill, TweenInfo.new(0.12), { Size = size, BackgroundColor3 = BAD:Lerp(GOOD, math.clamp(ratio * 1.6 - 0.35, 0, 1)) }):Play()
		TweenService:Create(late, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.3), { Size = size }):Play()
		if humanoid.Health < before - 0.5 then
			shakeAt = os.clock()
		end
		before = humanoid.Health
	end
	local function marks() -- um risco a cada 25 de vida
		ticks:ClearAllChildren()
		for i = 1, math.ceil(humanoid.MaxHealth / 25) - 1 do
			frame(ticks, UDim2.fromScale(i * 25 / humanoid.MaxHealth, 0), UDim2.new(0, 1, 1, 0), DARK, 0.55)
		end
		update()
	end
	humanoid.HealthChanged:Connect(update)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(marks)
	marks()
	local function again()
		if character.Parent and character:FindFirstChild("Head") then
			portrait(character)
		end
	end
	for _, late in { 0.6, 4 } do -- a roupa chega um pouco depois do corpo
		task.delay(late, again)
	end
	local waiting = false
	local function changed(child: Instance) -- vestiu ou tirou uma armadura
		if not waiting and string.match(child.Name, "^Veste") then
			waiting = true
			task.wait(0.3)
			waiting = false
			again()
		end
	end
	character.ChildAdded:Connect(changed)
	character.ChildRemoved:Connect(changed)
end
player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end
gui.Parent = player:WaitForChild("PlayerGui")

RunService.PreRender:Connect(function()
	local character = player.Character
	panel.Visible = not (character and character:GetAttribute("Cena")) and not player:GetAttribute("MenuAberto")
	scale.Scale = math.clamp(gui.AbsoluteSize.Y / 720, 0.6, 1.3)
	local hurt = math.max(0, 1 - (os.clock() - shakeAt) / 0.3)
	face.Position = UDim2.fromOffset(5 * hurt * math.sin(os.clock() * 70), 4 * hurt * math.cos(os.clock() * 58))
	local low = if ratio < 0.3 then 0.5 + 0.5 * math.sin(os.clock() * 7) else 0
	ring.Color = LIGHT:Lerp(BAD, math.max(hurt, low))
	outline.Color = ring.Color
end)
