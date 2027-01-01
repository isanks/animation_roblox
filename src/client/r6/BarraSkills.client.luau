--!strict
-- Interface do combate: lista de skills na lateral (nome e tecla; a recarga aparece na propria tecla), vida do
-- jogador embaixo e bordas vermelhas ao apanhar. So mostra; quem decide e Movimento e Combate.
-- Destino: StarterPlayer.StarterPlayerScripts
-- As skills mostradas sao as da arma atual (modulo Armas); nomes com acento em NOMES.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local context = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("PlayContext")

-- restante() devolve quantos segundos faltam e a recarga total
type Skill = { acao: string, nome: string, tecla: string, controle: string, restante: () -> (number, number) }

local DARK, LIGHT = Color3.fromRGB(14, 14, 18), Color3.fromRGB(245, 245, 248)

local function round(instance: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = radius, instance
end

local function frame(parent: Instance, position: UDim2, size: UDim2, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Position, f.Size, f.BackgroundColor3, f.BorderSizePixel = position, size, color, 0
	f.Parent = parent
	return f
end

local function text(parent: Instance, position: UDim2, size: UDim2, content: string, height: number, align: Enum.TextXAlignment): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Position, label.Size = 1, position, size
	label.Font, label.TextSize, label.Text = Enum.Font.GothamMedium, height, content
	label.TextColor3, label.TextXAlignment = LIGHT, align
	label.Parent = parent
	return label
end

-- le a recarga que Movimento grava no jogador
local function cooldownOf(name: string): () -> (number, number)
	return function()
		return ((player:GetAttribute(name .. "Ate") :: number?) or 0) - os.clock(), (player:GetAttribute(name .. "Tempo") :: number?) or 1
	end
end

local Armas = require(ReplicatedStorage:WaitForChild("Armas") :: ModuleScript) :: any
local NOMES: { [string]: string } = { Vortice = "Vórtice", Laminas = "Lâminas", Ruina = "Ruína", MaosDaCova = "Mãos da Cova", Orbita = "Órbita", SemPeso = "Sem Peso", Constelacao = "Constelação", FimDoCeu = "Fim do Céu", Helice = "Hélice", MilAgulhas = "Mil Agulhas", QuedaDoFalcao = "Queda do Falcão", Mordaca = "Mordaça", JuizoDaMontanha = "Juízo da Montanha", CruzRubra = "Cruz Rubra", RodaDeFacas = "Roda de Facas", DancaDasSombras = "Dança das Sombras", SeteSombras = "Sete Sombras" }
local SLOTS = 5
local function empty(): (number, number)
	return 0, 1
end
local SKILLS: { Skill } = {
	{ acao = "Skill1", nome = "", tecla = "Z", controle = "Y", restante = empty },
	{ acao = "Skill2", nome = "", tecla = "X", controle = "X", restante = empty },
	{ acao = "Skill3", nome = "", tecla = "C", controle = "RB", restante = empty },
	{ acao = "Skill4", nome = "", tecla = "V", controle = "LB", restante = empty },
	{ acao = "Skill5", nome = "", tecla = "G", controle = "▲", restante = empty },
	{
		acao = "Dash", nome = "Dash", tecla = "Q", controle = "B",
		restante = function()
			local at = player.Character and player.Character:GetAttribute("Dash") :: number?
			return 0.45 - (os.clock() - (at or -10)), 0.45
		end,
	},
}

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "BarraSkills", false
gui.ZIndexBehavior, gui.IgnoreGuiInset = Enum.ZIndexBehavior.Sibling, true

-- Lista lateral ---------------------------------------------------------------

local KEY = 32 -- lado do quadrado da tecla
local list = frame(gui, UDim2.new(1, -18, 0.5, 0), UDim2.fromOffset(130, 0), DARK)
list.Name, list.AnchorPoint, list.BackgroundTransparency = "Skills", Vector2.new(1, 0.5), 1
list.AutomaticSize = Enum.AutomaticSize.Y
local layout = Instance.new("UIListLayout")
layout.Padding, layout.SortOrder, layout.Parent = UDim.new(0, 8), Enum.SortOrder.LayoutOrder, list
local scale = Instance.new("UIScale")
scale.Parent = list

local title = text(list, UDim2.new(), UDim2.new(1, 0, 0, 20), "", 14, Enum.TextXAlignment.Right)
title.TextTransparency, title.LayoutOrder = 0.35, 0

type Row = { button: TextButton, skill: Skill, name: TextLabel, key: TextLabel, box: Frame, cover: Frame, label: string, ready: boolean }
local rows: { Row } = {}

for i, skill in SKILLS do
	-- a linha inteira e um botao, para tocar no celular
	local button = Instance.new("TextButton")
	button.Name, button.Text, button.AutoButtonColor, button.LayoutOrder = skill.acao, "", false, i
	button.Size, button.BackgroundTransparency = UDim2.new(1, 0, 0, KEY), 1
	local name = text(button, UDim2.new(), UDim2.new(1, -KEY - 10, 1, 0), skill.nome, 16, Enum.TextXAlignment.Right)
	local outline = Instance.new("UIStroke")
	outline.Color, outline.Thickness, outline.Transparency, outline.Parent = DARK, 1.5, 0.5, name

	local box = frame(button, UDim2.new(1, -KEY, 0, 0), UDim2.fromOffset(KEY, KEY), DARK)
	box.BackgroundTransparency = 0.35
	round(box, UDim.new(0, 7))
	-- enche de baixo para cima enquanto recarrega
	local cover = frame(box, UDim2.fromScale(0, 1), UDim2.fromScale(1, 0), LIGHT)
	cover.AnchorPoint, cover.BackgroundTransparency = Vector2.new(0, 1), 0.78
	round(cover, UDim.new(0, 7))
	local key = text(box, UDim2.new(), UDim2.fromScale(1, 1), skill.tecla, 16, Enum.TextXAlignment.Center)
	key.Font, key.ZIndex = Enum.Font.GothamBold, 2
	button.Parent = list

	local binding = Instance.new("InputBinding")
	binding.Name, binding.UIButton = "BotaoNaTela", button
	binding.Parent = context:WaitForChild(skill.acao)

	rows[i] = { button = button, skill = skill, name = name, key = key, box = box, cover = cover, label = skill.tecla, ready = true }
end

-- troca os nomes e recargas quando a arma muda
local function showWeapon()
	local weapon = Armas[(player:GetAttribute("Arma") :: string?) or "Espada"]
	title.Text = Armas.NOMES[(player:GetAttribute("Estilo") :: string?) or ""] or weapon.nome
	for i = 1, SLOTS do
		local name, row = weapon.skills[i], rows[i]
		row.button.Visible = name ~= nil
		row.ready = true
		if name then
			row.name.Text, row.skill.restante = NOMES[name] or name, cooldownOf(name)
		end
	end
end
player:GetAttributeChangedSignal("Arma"):Connect(showWeapon)
player:GetAttributeChangedSignal("Estilo"):Connect(showWeapon)
showWeapon()

local touch = false
local function updateKeys()
	local input = UserInputService.PreferredInput
	touch = input == Enum.PreferredInput.Touch
	for _, row in rows do
		row.label = if touch then "•" elseif input == Enum.PreferredInput.Gamepad then row.skill.controle else row.skill.tecla
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateKeys)
updateKeys()

-- Vida do jogador ---------------------------------------------------------------

local lifeBack = frame(gui, UDim2.new(0.5, 0, 1, -26), UDim2.fromOffset(300, 10), DARK)
lifeBack.Name, lifeBack.AnchorPoint, lifeBack.BackgroundTransparency = "Vida", Vector2.new(0.5, 1), 0.35
round(lifeBack, UDim.new(0.5, 0))
local lifeLate = frame(lifeBack, UDim2.new(), UDim2.fromScale(1, 1), Color3.fromRGB(255, 236, 200))
round(lifeLate, UDim.new(0.5, 0))
local lifeFill = frame(lifeBack, UDim2.new(), UDim2.fromScale(1, 1), Color3.fromRGB(86, 204, 120))
round(lifeFill, UDim.new(0.5, 0))
local lifeScale = Instance.new("UIScale")
lifeScale.Parent = lifeBack

local edges = {}
for _, left in { true, false } do
	local edge = frame(gui, if left then UDim2.new() else UDim2.fromScale(0.75, 0), UDim2.fromScale(0.25, 1), Color3.fromRGB(200, 20, 30))
	edge.BackgroundTransparency, edge.ZIndex = 1, 0
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = if left then NumberSequence.new(0, 1) else NumberSequence.new(1, 0)
	gradient.Parent = edge
	table.insert(edges, edge)
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local function update()
		local ratio = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
		local size = UDim2.fromScale(ratio, 1)
		TweenService:Create(lifeFill, TweenInfo.new(0.1), { Size = size, BackgroundColor3 = Color3.fromRGB(226, 70, 62):Lerp(Color3.fromRGB(86, 204, 120), math.clamp(ratio * 1.6 - 0.3, 0, 1)) }):Play()
		TweenService:Create(lifeLate, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.3), { Size = size }):Play()
	end
	humanoid.HealthChanged:Connect(update)
	character:GetAttributeChangedSignal("FeridoEm"):Connect(function()
		for _, edge in edges do
			edge.BackgroundTransparency = if character:GetAttribute("FeridoForte") then 0.35 else 0.6
			TweenService:Create(edge, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		end
	end)
	update()
end
player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end

gui.Parent = player:WaitForChild("PlayerGui")
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)

RunService.PreRender:Connect(function()
	local inScene = player.Character ~= nil and player.Character:GetAttribute("Cena") == true
	list.Visible, lifeBack.Visible = not inScene, not inScene
	local size = math.clamp(gui.AbsoluteSize.Y / 720, 0.65, 1.3)
	scale.Scale, lifeScale.Scale = size * (if touch then 1.4 else 1), size
	for _, row in rows do
		local left, total = row.skill.restante()
		local ratio = math.clamp(left / total, 0, 1)
		local ready = ratio <= 0
		row.cover.Size = UDim2.fromScale(1, if ready then 0 else 1 - ratio)
		row.key.Text = if left > 0 and total > 1 then tostring(math.ceil(left)) else row.label
		row.key.TextTransparency, row.name.TextTransparency = if ready then 0 else 0.35, if ready then 0 else 0.5
		if ready and not row.ready and total > 1 then
			-- pisca quando fica pronta
			row.box.BackgroundColor3 = LIGHT
			TweenService:Create(row.box, TweenInfo.new(0.4), { BackgroundColor3 = DARK }):Play()
		end
		row.ready = ready
	end
end)
