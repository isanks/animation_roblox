--!strict
-- A mochila: o personagem com os cinco lugares de item, o que ele ganha com eles, e duas abas: Itens (tudo o que existe no
-- andar; o que falta aparece apagado) e Armas (as escondidas ficam em silhueta, com a dica). Tecla I, Select ou o botao ao
-- lado da vida. Aberta, solta o mouse e desliga as teclas de luta. Quem guarda e confere tudo e Mochila, no servidor.
-- Destino: StarterPlayer.StarterPlayerScripts

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Armas = require(ReplicatedStorage:WaitForChild("Armas") :: ModuleScript) :: any
local Itens = require(ReplicatedStorage:WaitForChild("Itens") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any

local player = Players.LocalPlayer
local inputs = ReplicatedStorage:WaitForChild("Inputs")
local play, menu = inputs:WaitForChild("PlayContext") :: InputContext, inputs:WaitForChild("MenuContext") :: InputContext
local remote = ReplicatedStorage:WaitForChild("Combate"):WaitForChild("Mochila") :: RemoteEvent
local models = ReplicatedStorage:WaitForChild("ArmasModelos")
local clothes = ReplicatedStorage:WaitForChild("ArmadurasModelos")

local rgb = Color3.fromRGB
local DARK, CELL, LIGHT, SOFT = rgb(13, 14, 19), rgb(27, 29, 38), rgb(244, 245, 249), rgb(164, 168, 182)
local GOOD, BAD = "rgb(120,226,150)", "rgb(240,104,92)"
local SERIF = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
local BOLD, PLAIN = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold), Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
local W, H = 980, 580

---------------------------------------------------------------- pecas de tela

local function frame(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, clear: number?): Frame
	local f = Instance.new("Frame")
	f.Position, f.Size, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.Parent = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), color, clear or 0, 0, parent
	return f
end
local function round(instance: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, radius), instance
end
local function stroke(instance: Instance, color: Color3, thick: number, clear: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency, s.ApplyStrokeMode, s.Parent = color, thick, clear, Enum.ApplyStrokeMode.Border, instance
	return s
end
local function text(parent: Instance, x: number, y: number, w: number, h: number, content: string, height: number, font: Font, color: Color3, align: Enum.TextXAlignment?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size, l.Text, l.TextSize, l.FontFace = 1, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), content, height, font
	l.TextColor3, l.TextXAlignment, l.RichText, l.Parent = color, align or Enum.TextXAlignment.Left, true, parent
	return l
end
local function button(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, clear: number?): TextButton
	local b = Instance.new("TextButton")
	b.Text, b.AutoButtonColor, b.Position, b.Size, b.BackgroundColor3, b.BackgroundTransparency, b.BorderSizePixel, b.Parent = "", false, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), color, clear or 0, 0, parent
	return b
end
-- janela 3D; devolve a janela, a camera e o que gira dentro dela
local function window(parent: Instance, x: number, y: number, w: number, h: number): (ViewportFrame, Camera)
	local v, c = Instance.new("ViewportFrame"), Instance.new("Camera")
	v.Position, v.Size, v.BackgroundTransparency = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), 1
	v.Ambient, v.LightColor, v.LightDirection = rgb(132, 136, 156), rgb(255, 250, 242), Vector3.new(-0.7, -1, -0.8)
	c.FieldOfView, c.Parent, v.CurrentCamera, v.Parent = 26, v, c, parent
	return v, c
end

---------------------------------------------------------------- miniaturas dos itens, montadas com pecas

local TAU = 2 * math.pi
local Mat = Enum.Material
-- cor do corpo e cor da luz de cada um
local LOOK: { [string]: { Color3 } } = {
	lasca = { rgb(150, 154, 166), rgb(210, 216, 230) }, fiorubro = { rgb(120, 40, 48), rgb(255, 70, 70) }, gume = { rgb(196, 200, 216), rgb(196, 110, 255) },
	fivela = { rgb(128, 116, 100), rgb(190, 180, 160) }, peitoral = { rgb(108, 120, 146), rgb(120, 190, 255) }, coracao = { rgb(64, 52, 78), rgb(214, 90, 255) },
	anelferro = { rgb(126, 130, 142), rgb(190, 196, 208) }, anelbrasa = { rgb(108, 70, 54), rgb(226, 78, 20) }, chama = { rgb(214, 160, 70), rgb(255, 60, 70) },
	manto = { rgb(118, 34, 44), rgb(200, 180, 150) }, mantorei = { rgb(70, 40, 104), rgb(190, 104, 30) }, coroa = { rgb(232, 178, 76), rgb(255, 60, 70) },
}
local function miniature(item: any): Model
	local model, look = Instance.new("Model"), LOOK[item.id] or { rgb(160, 160, 170), LIGHT }
	local function p(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?, wedge: boolean?)
		local part = Instance.new(if wedge then "WedgePart" else "Part") :: any
		if shape then
			part.Shape = shape
		end
		part.Size, part.CFrame, part.Color, part.Material, part.Anchored, part.Parent = size, cf, color, material or Mat.Metal, true, model
	end
	local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
	local body, glow = look[1], look[2]
	local deep = body:Lerp(Color3.new(), 0.45)
	if item.onde == "Fio" then
		local tilt = A(0, 0, -0.6)
		p(V(0.62, 2.3, 0.14), tilt * C(0, 0.3, 0), body)
		p(V(0.16, 2.3, 0.17), tilt * C(0, 0.3, 0), deep)
		p(V(0.14, 0.9, 0.62), tilt * C(0, 1.9, 0) * A(0, math.pi / 2, 0), body, nil, nil, true)
		p(V(0.07, 2.5, 0.1), tilt * C(0.34, 0.35, 0), glow, Mat.Neon)
		if item.raridade > 1 then
			p(V(1.5, 0.22, 0.34), tilt * C(0, -0.9, 0), deep)
			p(V(0.2, 1, 0.2), tilt * C(0, -1.5, 0), rgb(70, 48, 40), Mat.Fabric)
			p(V(0.36, 0.36, 0.36), tilt * C(0, -0.9, 0.1), glow, Mat.Neon, Enum.PartType.Ball)
		else
			p(V(0.14, 0.5, 0.62), tilt * C(0, -1.05, 0) * A(math.pi, math.pi / 2, 0), body, nil, nil, true) -- quebrada embaixo
		end
	elseif item.onde == "Couraca" then
		p(V(1.9, 1.5, 0.8), C(0, 0.3, 0), body)
		p(V(1.4, 0.8, 0.7), C(0, -0.8, 0), deep)
		for s = -1, 1, 2 do
			p(V(0.86, 1.3, 0.3), C(0.48 * s, 0.35, -0.42) * A(0, -0.24 * s, 0), body:Lerp(LIGHT, 0.14))
			p(V(0.95, 0.95, 0.95), C(1.22 * s, 0.85, 0), deep, nil, Enum.PartType.Ball)
			p(V(0.5, 0.2, 0.9), C(1.3 * s, 1.1, 0) * A(0, 0, -0.5 * s), body)
			p(V(0.55, 0.9, 0.3), C(0.4 * s, -0.85, -0.3) * A(0, 0, 0.1 * s), body)
		end
		p(V(0.42, 0.42, 0.3), C(0, 0.4, -0.55) * A(0, 0, math.pi / 4), glow, Mat.Neon)
		p(V(1.5, 0.2, 0.8), C(0, -0.42, -0.04), rgb(92, 66, 48), Mat.Fabric)
	elseif item.onde == "Manto" then
		for i = -3, 3 do
			local long = 2.5 - 0.1 * i * i + (if i % 2 == 0 then 0.2 else 0)
			p(V(0.46, long, 0.12), C(0.37 * i, 0.8 - long / 2, 0.12 * math.abs(i) - 0.2) * A(0.06, 0.12 * i, 0.055 * i), body:Lerp(Color3.new(), if i % 2 == 0 then 0.1 else 0.32), Mat.Fabric)
		end
		p(V(2.1, 0.5, 0.7), C(0, 0.95, 0), deep, Mat.Fabric)
		for s = -1, 1, 2 do
			p(V(0.75, 0.75, 0.75), C(0.95 * s, 0.95, 0), deep:Lerp(glow, 0.25), Mat.Fabric, Enum.PartType.Ball)
		end
		p(V(0.4, 0.4, 0.2), C(0, 0.85, -0.4) * A(0, 0, math.pi / 4), glow, Mat.Neon)
	else -- anel e coroa: aros feitos de gomos
		local crown = item.onde == "Coroa"
		local r, n = if crown then 1.15 else 0.95, 22
		local lean = if crown then A(0.3, 0, 0.12) * C(0, -0.35, 0) else A(1.15, 0, 0.35)
		for i = 0, n - 1 do
			local at = lean * A(0, i / n * TAU, 0) * C(0, 0, -r)
			p(V(TAU * r / n * 1.12, if crown then 0.5 else 0.42, 0.2), at, body)
			if crown then
				p(V(TAU * r / n * 1.14, 0.12, 0.28), at * C(0, -0.22, 0), deep)
				if i % 4 == 0 and i ~= 12 then -- uma ponta se partiu
					for s = -1, 1, 2 do
						p(V(0.16, if i == 0 then 1.1 else 0.8, 0.24), at * C(0.12 * s, if i == 0 then 0.75 else 0.6, 0) * A(0, -s * math.pi / 2, 0), body:Lerp(LIGHT, 0.15), nil, nil, true)
					end
					p(V(0.24, 0.24, 0.24), at * C(0, 0.02, -0.1), glow, Mat.Neon, Enum.PartType.Ball)
				end
			end
		end
		if not crown then
			local top = lean * C(0, 0, -r - 0.18)
			p(V(0.62, 0.62, 0.34), top, deep)
			p(V(0.44, 0.44, 0.5), top * C(0, 0, -0.1) * A(0, 0, math.pi / 4), glow, if item.raridade > 1 then Mat.Neon else Mat.Metal)
		end
	end
	return model
end

-- armadura, capa ou coroa de verdade; enquanto as malhas nao ficam prontas, a miniatura. Fios e aneis sao sempre miniatura
local function wearable(item: any): (Model, CFrame, boolean)
	local turn = CFrame.Angles(0, math.pi - 0.35, 0) * CFrame.Angles(-0.2, 0, 0)
	local source = clothes:FindFirstChild(item.id)
	if not source or item.onde == "Anel" or not source:GetAttribute("Pronta") then
		return miniature(item), turn, source == nil or item.onde == "Anel" or source:GetAttribute("Espera") == true -- Espera: ninguem tem ainda
	end
	local copy = Instance.new("Model") -- so as malhas: o bloco invisivel de cada membro tiraria a peca do centro
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local piece = d:Clone()
			piece:ClearAllChildren()
			piece.Anchored, piece.Parent = true, copy
		end
	end
	if item.onde == "Manto" then -- a capa se ve de costas
		turn = CFrame.Angles(0, 0.45, 0) * CFrame.Angles(-0.15, 0, 0)
	end
	return copy, turn, true
end
-- quanto chegar perto: a caixa das armaduras tem folga nos cantos
local CLOSE: { [string]: number } = { Couraca = 0.62, Manto = 0.7 }

-- poe `model` na janela, com a camera na distancia certa. `turn` = de que lado se olha
local function show(v: ViewportFrame, c: Camera, model: Model, turn: CFrame, close: number)
	model.Parent = v
	local at, size = model:GetBoundingBox()
	local far = size.Magnitude / 2 / math.tan(math.rad(c.FieldOfView / 2)) * close
	c.CFrame = CFrame.new(at.Position) * turn * CFrame.new(0, 0, far)
end

---------------------------------------------------------------- a janela

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled, gui.ZIndexBehavior = "Mochila", false, true, 8, false, Enum.ZIndexBehavior.Sibling
local veil = frame(gui, 0, 0, 0, 0, rgb(4, 5, 9), 0.5)
veil.Size = UDim2.fromScale(1, 1)
local panel = Instance.new("CanvasGroup")
panel.Name, panel.AnchorPoint, panel.Position, panel.Size = "Painel", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(W, H)
panel.BackgroundColor3, panel.BackgroundTransparency, panel.BorderSizePixel, panel.Parent = DARK, 0.06, 0, gui
round(panel, 12)
stroke(panel, LIGHT, 1, 0.82)
local scale = Instance.new("UIScale")
scale.Parent = panel
local blur = Instance.new("BlurEffect")
blur.Name, blur.Size, blur.Enabled, blur.Parent = "Mochila", 0, false, Lighting

-- esquerda: o personagem
local left = frame(panel, 0, 0, 322, H, rgb(20, 21, 29), 0.15)
local fade = Instance.new("UIGradient")
fade.Color, fade.Rotation, fade.Parent = ColorSequence.new(rgb(255, 255, 255), rgb(150, 156, 190)), 90, left
text(left, 26, 20, 240, 30, "Mochila", 25, SERIF, LIGHT)
local stand = frame(left, 96, 404, 130, 10, rgb(0, 0, 0), 0.55) -- sombra no chao
round(stand, 6)
local body, bodyCamera = window(left, 0, 56, 322, 400)
bodyCamera.FieldOfView = 22
local figure: Model? = nil
local function dress()
	local character = player.Character
	if figure then
		figure:Destroy()
		figure = nil
	end
	if not character then
		return
	end
	character.Archivable = true
	local copy = character:Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Highlight") or d:IsA("Light") or d.Name == "Tocha" then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			if d:GetAttribute("NucleoFora") then -- no boneco ela fica escondida: quem aparece e a copia que pulsa (ArmadurasVisual)
				d.Transparency = 0
			end
		end
	end
	copy.PrimaryPart = copy:FindFirstChild("Torso") :: BasePart? -- gira pelo peito
	copy:PivotTo(CFrame.identity)
	copy.Parent = body
	figure = copy
	bodyCamera.CFrame = CFrame.lookAt(Vector3.new(0, 1.4, -25.5), Vector3.new(0, 0.45, 0))
end

type Slot = { where: any, button: TextButton, edge: UIStroke, view: ViewportFrame, camera: Camera, label: TextLabel, item: any? }
local slots: { Slot } = {}
for i, where in Itens.LUGARES do
	local right = i > 3
	local b = button(left, if right then 244 else 22, 84 + (if right then i - 4 else i - 1) * 88, 56, 56, CELL, 0.1)
	round(b, 8)
	local v, c = window(b, 2, 2, 52, 52)
	slots[i] = { where = where, button = b, edge = stroke(b, LIGHT, 1.2, 0.75), view = v, camera = c, label = text(b, -12, 57, 80, 16, where.nome, 12, PLAIN, SOFT, Enum.TextXAlignment.Center) }
end
local stats: { TextLabel } = {}
for i, name in { "Dano", "Vida", "Guarda", "Cura" } do
	local x = 22 + (i - 1) * 70
	stats[i] = text(left, x, 490, 68, 24, "", 18, BOLD, LIGHT, Enum.TextXAlignment.Center)
	text(left, x, 514, 68, 18, name, 12, PLAIN, SOFT, Enum.TextXAlignment.Center)
end

-- direita: abas, grade e detalhes
local tabs: { [string]: { button: TextButton, label: TextLabel, line: Frame } } = {}
for i, name in { "Itens", "Armas" } do
	local b = button(panel, 350 + (i - 1) * 96, 18, 86, 36, DARK, 1)
	b.Name = name
	local line = frame(b, 0, 34, 86, 2, LIGHT)
	tabs[name] = { button = b, label = text(b, 0, 0, 86, 32, name, 16, BOLD, LIGHT, Enum.TextXAlignment.Center), line = line }
end
local counter = text(panel, 560, 20, 330, 32, "", 13, PLAIN, SOFT, Enum.TextXAlignment.Right)
local close = button(panel, W - 62, 18, 36, 36, CELL, 0.1)
round(close, 8)
local closeText = text(close, 0, 0, 36, 36, "\u{D7}", 24, BOLD, LIGHT, Enum.TextXAlignment.Center)
local grid = Instance.new("ScrollingFrame")
grid.Position, grid.Size, grid.BackgroundTransparency, grid.BorderSizePixel = UDim2.fromOffset(346, 68), UDim2.fromOffset(614, 348), 1, 0
grid.ScrollBarThickness, grid.AutomaticCanvasSize, grid.CanvasSize, grid.Parent = 4, Enum.AutomaticSize.Y, UDim2.new(), panel
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingTop, pad.PaddingRight, pad.PaddingBottom, pad.Parent = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 6), UDim.new(0, 4), grid
local layout = Instance.new("UIGridLayout")
layout.CellSize, layout.CellPadding, layout.SortOrder, layout.Parent = UDim2.fromOffset(141, 104), UDim2.fromOffset(11, 11), Enum.SortOrder.LayoutOrder, grid

local info = frame(panel, 350, 430, 604, 126, CELL, 0.35)
round(info, 10)
local infoEdge = frame(info, 0, 14, 3, 98, LIGHT)
local infoKind = text(info, 22, 14, 400, 16, "", 12, PLAIN, SOFT)
local infoName = text(info, 22, 32, 420, 30, "", 22, SERIF, LIGHT)
local infoText = text(info, 22, 66, 420, 46, "", 14, PLAIN, SOFT)
infoText.TextWrapped, infoText.TextYAlignment = true, Enum.TextYAlignment.Top
local act = button(info, 452, 42, 132, 42, LIGHT)
act.Name, info.Name, grid.Name, close.Name = "Agir", "Detalhes", "Grade", "Fechar"
round(act, 8)
local actText = text(act, 0, 0, 132, 42, "", 15, BOLD, DARK, Enum.TextXAlignment.Center)

---------------------------------------------------------------- celas

type Cell = { kind: string, id: string, item: any?, weapon: string?, button: TextButton, edge: UIStroke, view: ViewportFrame, camera: Camera, label: TextLabel, mark: Frame, base: CFrame, hidden: boolean }
local cells: { Cell } = {}
local tab, selected = "Itens", nil :: Cell?
local refresh: () -> ()

local function weaponName(style: string, weapon: string): string
	return Armas.NOMES[style] or Armas[weapon].nome
end

local function newCell(kind: string, id: string, order: number): Cell
	local b = button(grid, 0, 0, 0, 0, CELL, 0.15)
	b.LayoutOrder, b.Name = order, id
	round(b, 8)
	local v, c = window(b, 6, 4, 129, 74)
	local mark = frame(b, 122, 10, 9, 9, LIGHT)
	mark.Rotation = 45
	local cell: Cell = { kind = kind, id = id, item = nil, weapon = nil, button = b, edge = stroke(b, LIGHT, 1.4, 0.8), view = v, camera = c, label = text(b, 6, 79, 129, 20, "", 12, PLAIN, LIGHT, Enum.TextXAlignment.Center), mark = mark, base = CFrame.identity, hidden = false }
	cell.label.TextTruncate = Enum.TextTruncate.AtEnd
	b.Activated:Connect(function()
		if selected == cell then
			return
		end
		selected = cell
		Sons.tocar("guarda", (workspace.CurrentCamera :: Camera).CFrame.Position)
		refresh()
	end)
	table.insert(cells, cell)
	return cell
end
for i, item in Itens.LISTA do
	local cell = newCell("Itens", item.id, i)
	cell.item = item
end
local order = 0
for _, weapon in Armas.ORDEM do
	for _, style in Armas[weapon].estilos or { weapon } do
		order += 1
		newCell("Armas", style, order).weapon = weapon
	end
end

-- So copia as armas quando alguem abre a mochila. Logo que o jogo comeca elas ainda estao sendo montadas: devolve se falta alguma.
local function fillWeapons(): boolean
	local missing = false
	for _, cell in cells do
		local source = cell.item and clothes:FindFirstChild(cell.id)
		if source and cell.button:GetAttribute("Feita") == "vulto" and not source:GetAttribute("Espera") then
			cell.button:SetAttribute("Feita", nil) -- alguem ganhou o item: a peca de verdade toma o lugar do vulto
		end
		if cell.item and not cell.button:GetAttribute("Feita") then
			local model, turn, final = wearable(cell.item)
			local old = cell.view:FindFirstChildOfClass("Model")
			if old then
				old:Destroy()
			end
			show(cell.view, cell.camera, model, turn, CLOSE[cell.item.onde] or 0.82)
			cell.button:SetAttribute("Feita", if not final then nil elseif source and source:GetAttribute("Espera") then "vulto" else true)
			missing = missing or not final
		end
		if cell.kind == "Armas" and not cell.view:FindFirstChildOfClass("Model") then
			local source = models:FindFirstChild(cell.id)
			if source and source:GetAttribute("Pronta") then
				local model = Instance.new("Model")
				local copy = source:Clone() :: BasePart
				for _, d in copy:GetDescendants() do
					if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Highlight") or d:IsA("Light") or d:IsA("SelectionBox") then
						d:Destroy()
					elseif d:IsA("BasePart") then
						d.Anchored = true
					end
				end
				copy.Anchored, copy.Parent = true, model
				show(cell.view, cell.camera, model, CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, -0.42), 0.64)
			else
				missing = true
			end
		end
	end
	return missing
end

-- o que falta vira um vulto; a arma escondida deixa ver um pouco da cor
local function tint(cell: Cell, hidden: boolean)
	cell.view.ImageColor3 = if not hidden then rgb(255, 255, 255) elseif cell.weapon then rgb(62, 84, 120) else rgb(0, 0, 0)
	cell.view.ImageTransparency = if hidden then 0.3 else 0
end

---------------------------------------------------------------- mostrar o estado

local STATS = { { "dano", "dano", "%", 100 }, { "vida", "vida", "", 1 }, { "guarda", "guarda", "%", 100 }, { "furto", "cura por inimigo", "", 1 } }
local function inUse(where: string): any?
	local id = player:GetAttribute("Usa_" .. where)
	for _, item in Itens.LISTA do
		if item.id == id then
			return item
		end
	end
	return nil
end

function refresh()
	local have, total = 0, 0
	local style = (player:GetAttribute("Estilo") :: string?) or "Espada"
	for _, cell in cells do
		cell.button.Visible = cell.kind == tab
		local color, owned, using = LIGHT, true, false
		if cell.item then
			owned, using = player:GetAttribute("Tem_" .. cell.id) == true, player:GetAttribute("Usa_" .. cell.item.onde) == cell.id
			color = Itens.RARIDADES[cell.item.raridade].cor
			cell.label.Text = if owned then cell.item.nome else "?"
		elseif cell.weapon then
			owned, using = Armas.liberada(player, cell.id), style == cell.id
			color = if Armas.ESCONDIDAS[cell.id] then Armas.ESCONDIDAS[cell.id].cor else LIGHT
			cell.label.Text = if owned then weaponName(cell.id, cell.weapon) else "Arma escondida"
		end
		if cell.kind == tab then
			total += 1
			have += if owned then 1 else 0
		end
		cell.hidden = not owned
		tint(cell, not owned)
		cell.mark.Visible, cell.mark.BackgroundColor3 = using, color
		cell.edge.Color, cell.edge.Transparency = color, if cell == selected then 0 elseif owned then 0.55 else 0.88
		cell.edge.Thickness = if cell == selected then 2.4 else 1.4
		cell.label.TextColor3 = if not owned then rgb(104, 108, 122) elseif cell.item and cell.item.raridade > 1 then color else LIGHT
		cell.button.BackgroundColor3 = if cell == selected then CELL:Lerp(color, 0.16) else CELL
	end
	counter.Text = have .. " de " .. total
	for name, t in tabs do
		t.line.Visible, t.label.TextTransparency = name == tab, if name == tab then 0 else 0.45
	end

	for _, slot in slots do
		local item = inUse(slot.where.id)
		if slot.item ~= item then
			slot.item = item
			slot.view:ClearAllChildren()
			if item then
				local c = Instance.new("Camera")
				c.FieldOfView, c.Parent, slot.view.CurrentCamera, slot.camera = 26, slot.view, c, c
				local model, turn = wearable(item)
				show(slot.view, c, model, turn, (CLOSE[item.onde] or 0.85))
			end
		end
		slot.edge.Color, slot.edge.Transparency = if item then Itens.RARIDADES[item.raridade].cor else LIGHT, if item then 0.15 else 0.78
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	stats[1].Text = string.format("+%d%%", ((player:GetAttribute("BonusDano") :: number?) or 0) * 100 + 0.5)
	stats[2].Text = tostring(humanoid and math.round(humanoid.MaxHealth) or 100)
	stats[3].Text = string.format("%d%%", ((player:GetAttribute("BonusGuarda") :: number?) or 0) * 100 + 0.5)
	stats[4].Text = tostring(player:GetAttribute("BonusFurto") or 0)

	-- detalhes
	local cell = selected
	info.Visible = cell ~= nil and cell.kind == tab
	if not cell or not info.Visible then
		return
	end
	act.Visible = not cell.hidden
	if cell.item then
		local item, tier = cell.item, Itens.RARIDADES[cell.item.raridade]
		local where = item.onde
		for _, place in Itens.LUGARES do
			where = if place.id == item.onde then place.nome else where
		end
		infoEdge.BackgroundColor3, infoKind.TextColor3 = tier.cor, tier.cor
		infoKind.Text = tier.nome .. "  \u{B7}  " .. where
		if cell.hidden then
			infoName.Text, infoText.Text = "Ainda n\u{E3}o encontrado", item.dica or "Procure nos ba\u{FA}s e nos inimigos do Castelo dos Ocos."
			return
		end
		infoName.Text = item.nome
		local old = inUse(item.onde)
		local parts = { Itens.descrever(item) }
		if item.frase then
			table.insert(parts, '<font color="#' .. tier.cor:ToHex() .. '">' .. item.frase .. "</font>")
		end
		if old and old ~= item then -- o que muda ao trocar
			local changes = {}
			for _, s in STATS do
				local gap = ((item[s[1]] or 0) - (old[s[1]] or 0)) * s[4]
				if math.abs(gap) > 0.01 then
					table.insert(changes, string.format('<font color="%s">%s%d%s %s</font>', if gap > 0 then GOOD else BAD, if gap > 0 then "+" else "-", math.abs(gap) + 0.5, s[3], s[2]))
				end
			end
			table.insert(parts, "Trocando " .. old.nome .. ":  " .. table.concat(changes, "   "))
		end
		infoText.Text = table.concat(parts, "\n")
		actText.Text = if old == item then "Tirar" else "Equipar"
	elseif cell.weapon then
		local weapon = Armas[cell.weapon]
		local secret = Armas.ESCONDIDAS[cell.id]
		local color = if secret then secret.cor else LIGHT
		infoEdge.BackgroundColor3, infoKind.TextColor3 = color, color
		infoKind.Text = (if secret then "Arma escondida" else "Arma") .. "  \u{B7}  " .. weapon.nome
		if cell.hidden then
			infoName.Text, infoText.Text = "Ainda n\u{E3}o encontrada", secret.dica
			return
		end
		infoName.Text = weaponName(cell.id, cell.weapon)
		local names = {}
		for _, skill in Armas.habilidades(weapon, cell.id) do
			table.insert(names, Armas.NOMES_SKILLS[skill] or skill)
		end
		infoText.Text = (if secret then secret.efeito .. "\n" else "") .. table.concat(names, ", ")
		actText.Text = if style == cell.id then "Em uso" else "Usar"
	end
	local busy = actText.Text == "Em uso" or actText.Text == "Tirar"
	act.BackgroundColor3, act.BackgroundTransparency, actText.TextColor3 = if busy then CELL else LIGHT, 0, if busy then LIGHT else DARK
end

act.Activated:Connect(function()
	local cell = selected
	if not cell or cell.hidden then
		return
	end
	if cell.item then
		local old = inUse(cell.item.onde)
		if old == cell.item then
			remote:FireServer("tirar", cell.item.onde)
		else
			remote:FireServer("usar", cell.id)
		end
		Sons.tocar("trava", (workspace.CurrentCamera :: Camera).CFrame.Position)
	elseif cell.weapon and actText.Text ~= "Em uso" then
		player:SetAttribute("PedeArma", cell.weapon .. "/" .. cell.id)
	end
end)

local function pick(name: string)
	tab, selected = name, nil
	for _, cell in cells do -- comeca pelo que esta em uso; senao, pelo primeiro
		if cell.kind == name then
			local using = if cell.item then player:GetAttribute("Usa_" .. cell.item.onde) == cell.id else ((player:GetAttribute("Estilo") :: string?) or "Espada") == cell.id
			if not selected or using then
				selected = cell
				if using then
					break
				end
			end
		end
	end
	refresh()
end
for name, t in tabs do
	t.button.Activated:Connect(function()
		pick(name)
	end)
end
for _, slot in slots do
	slot.button.Activated:Connect(function()
		tab = "Itens"
		for _, cell in cells do
			if cell.item and cell.item == slot.item then
				selected = cell
			end
		end
		refresh()
	end)
end

---------------------------------------------------------------- abrir e fechar

local open, token = false, 0
local function setOpen(on: boolean)
	local character = player.Character
	if open == on or on and (not character or character:GetAttribute("Cena")) then
		return
	end
	open = on
	token += 1
	local mine = token
	play.Enabled = not on
	player:SetAttribute("MenuAberto", on or nil)
	Sons.tocar(if on then "saca" else "guarda", (workspace.CurrentCamera :: Camera).CFrame.Position)
	if on then
		gui.Enabled, blur.Enabled = true, true
		panel.GroupTransparency, panel.Position, veil.BackgroundTransparency = 1, UDim2.fromScale(0.5, 0.53), 1
		task.spawn(function()
			while token == mine and fillWeapons() do
				task.wait(0.5)
			end
		end)
		dress()
		pick(tab)
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and selected then
			GuiService.SelectedObject = selected.button
		end
	else
		GuiService.SelectedObject = nil
	end
	local slide = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(panel, slide, { GroupTransparency = if on then 0 else 1, Position = UDim2.fromScale(0.5, if on then 0.5 else 0.53) }):Play()
	TweenService:Create(veil, slide, { BackgroundTransparency = if on then 0.5 else 1 }):Play()
	TweenService:Create(blur, slide, { Size = if on then 14 else 0 }):Play()
	if not on then
		task.delay(0.24, function()
			if token == mine then
				gui.Enabled, blur.Enabled = false, false
			end
		end)
	end
end
(menu:WaitForChild("Mochila") :: InputAction).Pressed:Connect(function()
	setOpen(not open)
end)
;(menu:WaitForChild("Fechar") :: InputAction).Pressed:Connect(function()
	setOpen(false)
end)
close.Activated:Connect(function()
	setOpen(false)
end)

-- mudou qualquer coisa: redesenha no proximo quadro, uma vez so
local dirty = false
player.AttributeChanged:Connect(function(name: string)
	if open and (string.match(name, "^Tem_") or string.match(name, "^Usa_") or string.match(name, "^Bonus") or name == "Estilo") then
		dirty = true
	end
end)
local function born(character: Model)
	-- trocou de arma ou de roupa: o personagem da tela troca junto
	local waiting = false
	local function changed(child: Instance)
		if open and not waiting and (child.Name == "Espada" or string.match(child.Name, "^Veste")) then
			waiting = true
			task.wait(0.15)
			waiting = false
			dress()
		end
	end
	character.ChildAdded:Connect(changed)
	character.ChildRemoved:Connect(changed)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.Died:Connect(function()
			setOpen(false)
		end)
	end
end
player.CharacterAdded:Connect(born)
if player.Character then
	task.spawn(born, player.Character)
end

gui.Parent = player:WaitForChild("PlayerGui")
RunService.PreRender:Connect(function(dt)
	if not open then
		return
	end
	if dirty then
		dirty = false
		refresh()
	end
	local size = gui.AbsoluteSize
	scale.Scale = math.clamp(math.min(size.X / (W + 60), size.Y / (H + 50)), 0.4, 1.6)
	local clock = os.clock()
	if figure then
		figure:PivotTo(CFrame.Angles(0, 0.35 + 0.5 * math.sin(clock * 0.5), 0))
	end
	for _, cell in cells do
		if cell == selected and not cell.hidden then
			local model = cell.view:FindFirstChildOfClass("Model")
			if model then
				local at = model:GetBoundingBox()
				local spin = if cell.weapon then CFrame.Angles(0, 0, dt * 1.2) else CFrame.Angles(0, dt * 1.2, 0) -- as armas giram em volta do cabo
				model:PivotTo(CFrame.new(at.Position) * spin * CFrame.new(-at.Position) * model:GetPivot())
			end
		end
	end
end)
