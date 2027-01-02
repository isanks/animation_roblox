--!strict
-- O que se ve e ouve da dungeon: a luz do castelo, as armadilhas em movimento, os avisos no chao, flechas, ondas, paredes de energia,
-- titulos, objetivo, barra do chefe e itens. Os golpes dos inimigos da vila tambem passam por aqui.
-- O dano e as regras ficam no servidor (Masmorra e CerebroInimigos).
-- Destino: StarterPlayer.StarterPlayerScripts

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local combat = ReplicatedStorage:WaitForChild("Combate")
local event = combat:WaitForChild("Masmorra") :: RemoteEvent
local attackRemote = combat:WaitForChild("AtaqueAlvo") :: RemoteEvent
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any
local Inimigos = require(ReplicatedStorage:WaitForChild("Inimigos") :: ModuleScript) :: any
local Itens = require(ReplicatedStorage:WaitForChild("Itens") :: ModuleScript) :: any
local Gelo = (require(ReplicatedStorage:WaitForChild("VFX"):WaitForChild("EfeitosGelo") :: ModuleScript) :: any).util
local Pedras = require(ReplicatedStorage.VFX:WaitForChild("Pedras") :: ModuleScript) :: any
local Energia = require(ReplicatedStorage:WaitForChild("Energia") :: ModuleScript) :: any

local rgb = Color3.fromRGB
local RED, HOT, BONE, GOLD = rgb(255, 44, 62), rgb(255, 150, 96), rgb(236, 232, 226), rgb(255, 196, 96)
local random = Random.new()
local castle = workspace:WaitForChild("Castelo", 20)

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- chama step(0..1) a cada quadro por `duration` segundos
local function animate(duration: number, step: (number) -> (), done: (() -> ())?)
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		local x = math.min((os.clock() - start) / duration, 1)
		step(x)
		if x >= 1 then
			connection:Disconnect()
			if done then
				done()
			end
		end
	end)
	step(0)
end

local function piece(size: Vector3, cf: CFrame, color: Color3, alpha: number, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Transparency = "Efeito", size, cf, color, alpha
	p.Material, p.Anchored, p.CastShadow = Enum.Material.Neon, true, false
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	if shape then
		p.Shape = shape
	end
	p.Parent = workspace
	return p
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local function disc(center: Vector3, radius: number, high: number, color: Color3, alpha: number): Part
	return piece(Vector3.new(high, radius * 2, radius * 2), CFrame.new(center) * FLAT, color, alpha, Enum.PartType.Cylinder)
end

local function shake(amount: number, at: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if character and root then
		local near = 1 - math.clamp(((root.Position - at).Magnitude - 10) / 60, 0, 1)
		if near > 0 then
			character:SetAttribute("Tremor", amount * near)
			character:SetAttribute("TremorEm", os.clock())
		end
	end
end

-- particulas de uma vez so, num ponto
local function burst(at: Vector3, count: number, set: (ParticleEmitter) -> ())
	local p = piece(Vector3.one * 0.2, CFrame.new(at), RED, 1)
	local e = Instance.new("ParticleEmitter")
	e.Enabled, e.LightInfluence = false, 0
	set(e)
	e.Parent = p
	e:Emit(count)
	Debris:AddItem(p, 3)
end

---------------------------------------------------------------- tela

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ZIndexBehavior = "Masmorra", false, true, 4, Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local SERIF, PLAIN = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold), Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)

local function label(text: string, size: number, font: Font, color: Color3, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Text, l.TextSize, l.FontFace, l.TextColor3 = 1, text, size, font, color
	l.TextStrokeTransparency, l.TextStrokeColor3 = 0.55, rgb(8, 6, 10)
	l.Parent = parent
	return l
end

local black = Instance.new("Frame")
black.Size, black.BackgroundColor3, black.BackgroundTransparency, black.BorderSizePixel, black.ZIndex, black.Parent = UDim2.fromScale(1, 1), rgb(4, 3, 6), 1, 0, 9, gui

-- A tela preta das viagens: fecha quando o servidor comeca a mover a pessoa e abre quando ela chegou. Ao entrar num andar
-- espera mais: as luzes e texturas de um lugar novo levam alguns segundos para aparecer.
local arriving, arrivedAt, trip = false, 0, 0
local visited: { [string]: boolean } = {}
local spark = Instance.new("Frame") -- pulsa enquanto carrega
spark.Size, spark.Position, spark.AnchorPoint, spark.Rotation = UDim2.fromOffset(12, 12), UDim2.fromScale(0.5, 0.86), Vector2.new(0.5, 0.5), 45
spark.BackgroundColor3, spark.BorderSizePixel, spark.Visible, spark.Parent = RED, 0, false, black
TweenService:Create(spark, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.85, Size = UDim2.fromOffset(7, 7) }):Play()
local function open(token: number)
	if trip == token and arriving then
		arriving, arrivedAt, spark.Visible = false, os.clock(), false
		TweenService:Create(black, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	end
end
local function close()
	trip += 1
	arriving, black.BackgroundTransparency = true, 0
	task.delay(14, open, trip) -- se o aviso de chegada se perder
end
local function arrive(floor: string?) -- floor: qual andar, so quando se acabou de entrar nele
	local token, start, calm = trip, os.clock(), 0
	task.wait(0.5)
	if floor then
		spark.Visible = trip == token
		local least = if visited[floor] then 3.4 else 5
		visited[floor] = true
		while trip == token and os.clock() - start < (if least > 4 then 8 else least) do
			calm = if ContentProvider.RequestQueueSize <= 1 then calm + 0.1 else 0
			if calm > 0.4 and os.clock() - start > least then
				break
			end
			task.wait(0.1)
		end
	end
	open(token)
end

-- titulo da sala: nome entre duas linhas finas
local title = Instance.new("CanvasGroup")
title.Size, title.Position, title.AnchorPoint = UDim2.fromOffset(620, 96), UDim2.fromScale(0.5, 0.24), Vector2.new(0.5, 0.5)
title.BackgroundTransparency, title.GroupTransparency, title.Visible, title.ZIndex, title.Parent = 1, 1, false, 10, gui -- na frente da tela preta
local titleText = label("", 34, SERIF, BONE, title)
titleText.Size, titleText.Position = UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 14)
local subText = label("", 15, PLAIN, GOLD, title)
subText.Size, subText.Position = UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 66)
local lines = {}
for i, y in { 8, 62 } do
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.BackgroundColor3, f.BorderSizePixel, f.Parent = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, y), RED, 0, title
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = f
	lines[i] = f
end
local titleToken = 0
local function showTitle(text: string, sub: string?, low: boolean?) -- low = embaixo, na entrada de um chefe
	titleToken += 1
	local token = titleToken
	title.Position, titleText.TextSize = UDim2.fromScale(0.5, if low then 0.77 else 0.24), if low then 42 else 34
	titleText.Text, subText.Text = text, sub or ""
	local start, leaving = os.clock(), nil :: number?
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		if titleToken ~= token then
			connection:Disconnect()
			return
		end
		local now = os.clock()
		local t = now - start
		if not leaving and t > (if low then 1.5 else 2.7) and not arriving and now - arrivedAt > 1.4 then -- fica enquanto a tela esta preta
			leaving = now
		end
		local out = if leaving then smooth((now - leaving) / 0.7) else 0
		title.GroupTransparency = 1 - smooth(t / 0.5) * (1 - out)
		title.Visible = title.GroupTransparency < 0.99 -- um CanvasGroup transparente continua na tela
		for _, f in lines do
			f.Size = UDim2.fromOffset(520 * smooth(t / 0.8), 2)
		end
		if out >= 1 then
			connection:Disconnect()
		end
	end)
end

local notice = label("", 19, PLAIN, BONE, gui)
notice.Size, notice.Position, notice.AnchorPoint, notice.TextTransparency, notice.TextStrokeTransparency = UDim2.fromOffset(600, 26), UDim2.fromScale(0.5, 0.33), Vector2.new(0.5, 0.5), 1, 1
local noticeToken = 0
local function showNotice(text: string, color: Color3?)
	noticeToken += 1
	local token = noticeToken
	notice.Text, notice.TextColor3 = text, color or BONE
	animate(2.4, function(x)
		if noticeToken == token then
			local shown = smooth(x * 8) * (1 - smooth((x - 0.75) / 0.25))
			notice.TextTransparency, notice.TextStrokeTransparency = 1 - shown, 1 - 0.5 * shown
		end
	end)
end

-- objetivo, no canto
local goal = label("", 16, PLAIN, BONE, gui)
goal.Size, goal.Position, goal.TextXAlignment, goal.Visible = UDim2.fromOffset(420, 22), UDim2.fromOffset(34, 92), Enum.TextXAlignment.Left, false
local dot = Instance.new("Frame")
dot.Size, dot.Position, dot.Rotation, dot.BackgroundColor3, dot.BorderSizePixel, dot.Parent = UDim2.fromOffset(8, 8), UDim2.new(0, -17, 0.5, -4), 45, RED, 0, goal

-- barra do chefe: vida e, embaixo, a postura
local bossFrame = Instance.new("CanvasGroup")
bossFrame.Size, bossFrame.Position, bossFrame.AnchorPoint = UDim2.new(0.5, 0, 0, 58), UDim2.new(0.5, 0, 0, 46), Vector2.new(0.5, 0)
bossFrame.BackgroundTransparency, bossFrame.GroupTransparency, bossFrame.Visible, bossFrame.Parent = 1, 1, false, gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize, limit.Parent = Vector2.new(760, 58), bossFrame
local bossName = label("", 21, SERIF, BONE, bossFrame)
bossName.Size = UDim2.new(1, 0, 0, 26)
local function bar(y: number, high: number, color: Color3): (Frame, Frame)
	local back = Instance.new("Frame")
	back.Size, back.Position, back.BackgroundColor3, back.BackgroundTransparency, back.BorderSizePixel, back.Parent = UDim2.new(1, -4, 0, high), UDim2.fromOffset(2, y), rgb(14, 10, 14), 0.25, 0, bossFrame
	local late = Instance.new("Frame")
	late.Size, late.BackgroundColor3, late.BorderSizePixel, late.Parent = UDim2.fromScale(1, 1), rgb(255, 226, 200), 0, back
	local fill = Instance.new("Frame")
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel, fill.ZIndex, fill.Parent = UDim2.fromScale(1, 1), color, 0, 2, back
	return fill, late
end
local lifeFill, lifeLate = bar(30, 12, rgb(196, 26, 44))
local poiseFill, poiseLate = bar(46, 5, GOLD)
poiseLate.Visible = false
for _, x in { 0.33, 0.66 } do -- marcas das fases
	local mark = Instance.new("Frame")
	mark.Size, mark.Position, mark.BackgroundColor3, mark.BorderSizePixel, mark.ZIndex, mark.Parent = UDim2.new(0, 2, 1, 0), UDim2.fromScale(x, 0), rgb(14, 10, 14), 0, 3, lifeFill.Parent
end
local bossClean: (() -> ())? = nil
local function setBoss(model: Model?, name: string?)
	if bossClean then
		bossClean()
		bossClean = nil
	end
	local humanoid = model and model:WaitForChild("Humanoid", 5) :: Humanoid?
	if not model or not humanoid then
		local fade = TweenService:Create(bossFrame, TweenInfo.new(1.2), { GroupTransparency = 1 })
		fade.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				bossFrame.Visible = false -- como no titulo
			end
		end)
		fade:Play()
		return
	end
	bossName.Text, bossFrame.Visible = name or "", true
	lifeFill.Size, lifeLate.Size, poiseFill.Size = UDim2.fromScale(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(0, 1)
	TweenService:Create(bossFrame, TweenInfo.new(0.6), { GroupTransparency = 0 }):Play()
	TweenService:Create(lifeFill, TweenInfo.new(1.6, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
	local a = humanoid.HealthChanged:Connect(function()
		local size = UDim2.fromScale(if model:GetAttribute("Derrotado") then 0 else humanoid.Health / humanoid.MaxHealth, 1)
		TweenService:Create(lifeFill, TweenInfo.new(0.1), { Size = size }):Play()
		TweenService:Create(lifeLate, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.35), { Size = size }):Play()
	end)
	local b = model:GetAttributeChangedSignal("Postura"):Connect(function()
		TweenService:Create(poiseFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(model:GetAttribute("Postura") or 0, 1) }):Play()
	end)
	local c = model:GetAttributeChangedSignal("Derrotado"):Connect(function()
		TweenService:Create(lifeFill, TweenInfo.new(0.2), { Size = UDim2.fromScale(0, 1) }):Play()
	end)
	local d = model:GetAttributeChangedSignal("Tonto"):Connect(function()
		if model:GetAttribute("Tonto") then
			showNotice("Guarda quebrada: bata agora", GOLD)
		end
	end)
	bossClean = function()
		a:Disconnect()
		b:Disconnect()
		c:Disconnect()
		d:Disconnect()
	end
end

-- A entrada de um chefe: a camera vai para a cena, o nome aparece no fim e quem quiser pode pular
local skip = Instance.new("TextButton")
skip.BackgroundTransparency, skip.AutoButtonColor, skip.Text, skip.TextSize, skip.FontFace, skip.TextColor3 = 1, false, "Pular   [Espa\u{E7}o]", 15, PLAIN, BONE
skip.AnchorPoint, skip.Position, skip.Size = Vector2.new(1, 1), UDim2.new(1, -34, 0.9, -10), UDim2.fromOffset(170, 30)
skip.TextXAlignment, skip.TextTransparency, skip.Visible, skip.ZIndex, skip.Parent = Enum.TextXAlignment.Right, 1, false, 10, gui
local showing = 0
local stack = Instance.new("Frame") -- os cartoes de item; ver showItem
local function veilGoal(on: boolean) -- o objetivo e os cartoes somem durante a cena
	stack.Visible = not on
	local alpha = if on then 1 else 0
	goal.TextTransparency, goal.TextStrokeTransparency, dot.BackgroundTransparency = alpha, if on then 1 else 0.55, alpha
end
local function leaveScene()
	if skip.Visible then
		skip.Visible = false
		event:FireServer("pular")
	end
end
skip.Activated:Connect(leaveScene)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		leaveScene()
	end
end)
local function bossEntrance(model: Model?, begins: boolean)
	showing += 1
	local token = showing
	skip.Visible = false
	veilGoal(false)
	local character = player.Character
	local module = character and character:FindFirstChild("Cena")
	if not module or not module:IsA("ModuleScript") then
		return
	end
	local Cena = require(module) :: any
	if not begins or not model then
		Cena.parar()
		return
	end
	local kind = model:GetAttribute("Inimigo") :: string
	local show = Inimigos[kind].entrada
	Cena.apresentar(model, kind)
	veilGoal(true)
	task.delay(show.fim, function()
		if showing == token then
			veilGoal(false)
		end
	end)
	task.delay(1, function()
		if showing == token then
			skip.TextTransparency, skip.Visible = 1, true
			TweenService:Create(skip, TweenInfo.new(0.5), { TextTransparency = 0.35 }):Play()
		end
	end)
	task.delay(show.nome, function()
		if showing == token then
			skip.Visible = false
			showTitle(Inimigos[kind].nome, show.sub, true)
		end
	end)
end

-- cartao de item, um embaixo do outro
stack.Size, stack.Position, stack.AnchorPoint, stack.BackgroundTransparency, stack.Parent = UDim2.fromOffset(300, 320), UDim2.new(0, 26, 0.5, 0), Vector2.new(0, 0.5), 1, gui -- a esquerda: a direita fica a lista de skills
local list = Instance.new("UIListLayout")
list.Padding, list.VerticalAlignment, list.HorizontalAlignment, list.Parent = UDim.new(0, 10), Enum.VerticalAlignment.Center, Enum.HorizontalAlignment.Left, stack
local RESULTS: { [string]: string } = { usando = "", novo = "  (guardado na mochila)", repetido = "  (repetido: virou cura)" }
local function showItem(id: string, result: string)
	local item
	for _, other in Itens.LISTA do
		item = if other.id == id then other else item
	end
	if not item then
		return
	end
	local tier = Itens.RARIDADES[item.raridade]
	local card = Instance.new("CanvasGroup")
	card.Size, card.BackgroundColor3, card.BackgroundTransparency, card.GroupTransparency, card.BorderSizePixel, card.Parent = UDim2.fromOffset(300, 78), rgb(16, 13, 18), 0.12, 1, 0, stack
	local edge = Instance.new("Frame")
	edge.Size, edge.BackgroundColor3, edge.BorderSizePixel, edge.Parent = UDim2.new(0, 4, 1, 0), tier.cor, 0, card
	for i, row in { { tier.nome .. (RESULTS[result] or ""), 13, PLAIN, tier.cor }, { item.nome, 20, SERIF, BONE }, { Itens.descrever(item), 14, PLAIN, rgb(196, 192, 198) } } :: { any } do
		local l = label(row[1], row[2], row[3], row[4], card)
		l.Size, l.Position, l.TextXAlignment, l.TextStrokeTransparency = UDim2.new(1, -28, 0, 22), UDim2.fromOffset(18, 5 + (i - 1) * 23), Enum.TextXAlignment.Left, 1
	end
	TweenService:Create(card, TweenInfo.new(0.3), { GroupTransparency = 0 }):Play()
	Sons.tocar(if item.raridade >= 3 then "sino" else "guarda", (workspace.CurrentCamera :: Camera).CFrame.Position)
	task.delay(6, function()
		TweenService:Create(card, TweenInfo.new(0.5), { GroupTransparency = 1 }):Play()
		task.wait(0.5)
		card:Destroy()
	end)
end

---------------------------------------------------------------- avisos no chao e efeitos

-- circulo que enche ate a hora do golpe
local function warnCircle(at: Vector3, radius: number, time: number, follow: (() -> Vector3?)?)
	local base, fill = disc(at + Vector3.new(0, 0.22, 0), radius, 0.08, RED, 0.72), disc(at + Vector3.new(0, 0.28, 0), 0.5, 0.08, HOT, 0.55)
	local n = 28
	local rim = {}
	for i = 1, n do
		rim[i] = piece(Vector3.new(2 * radius * math.tan(math.pi / n) + 0.1, 0.16, 0.28), CFrame.new(at), RED, 0.1)
	end
	local center = at
	animate(time, function(x)
		local moved = follow and follow()
		center = moved or center
		base.CFrame = CFrame.new(center + Vector3.new(0, 0.22, 0)) * FLAT
		local r = radius * 2 * x
		fill.Size, fill.CFrame = Vector3.new(0.08, r, r), CFrame.new(center + Vector3.new(0, 0.28, 0)) * FLAT
		for i, p in rim do
			p.CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 2 * math.pi * i / n, 0) * CFrame.new(0, 0, -radius)
		end
	end, function()
		base:Destroy()
		fill:Destroy()
		for _, p in rim do
			p:Destroy()
		end
	end)
end

-- faixa a frente de quem vai investir ou estocar
local function warnLine(root: BasePart, low: number, wide: number, long: number, time: number, lock: number, turn: number)
	local base, fill = piece(Vector3.new(wide, 0.08, long), root.CFrame, RED, 0.72), piece(Vector3.new(wide, 0.08, 0.1), root.CFrame, HOT, 0.5)
	local from = root.CFrame
	animate(time, function(x)
		if root.Parent and x * time < lock then
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			if look.Magnitude > 0.1 then
				from = CFrame.lookAt(root.Position, root.Position + look) * CFrame.Angles(0, turn, 0)
			end
		end
		base.CFrame = from * CFrame.new(0, 0.24 - low, -long / 2)
		fill.Size = Vector3.new(wide, 0.08, math.max(0.1, long * x))
		fill.CFrame = from * CFrame.new(0, 0.3 - low, -long * x / 2)
	end, function()
		base:Destroy()
		fill:Destroy()
	end)
end

-- pedras que voam de um ponto. set(i) devolve o tamanho, de onde sai, a velocidade e a queda
local function stones(at: Vector3, count: number, life: number, fall: number, set: (number) -> (Vector3, Vector3, Vector3))
	local anchor = piece(Vector3.one * 0.1, CFrame.new(at), RED, 1)
	local list = {}
	for i = 1, count do
		local size, from, speed = set(i)
		list[i] = { part = Pedras.solta(anchor, size), from = from, speed = speed, turn = CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0), spin = random:NextUnitVector() * random:NextNumber(4, 10) }
	end
	animate(life, function(x)
		local t = x * life
		for _, s in list do
			s.part.CFrame = CFrame.new(s.from + s.speed * t - Vector3.new(0, fall * t * t, 0)) * CFrame.Angles(s.spin.X * t, s.spin.Y * t, s.spin.Z * t) * s.turn
			s.part.Transparency = smooth((x - 0.75) / 0.25)
		end
	end, function()
		anchor:Destroy()
	end)
end

-- o chao racha: as lajes levantam, fendas acesas correm entre elas, pedras e poeira
local function crack(at: Vector3, radius: number)
	shake(2.6, at)
	local glow = disc(at + Vector3.new(0, 0.2, 0), radius * 0.4, 0.1, HOT, 0.2)
	animate(0.4, function(x)
		local r = radius * (0.8 + 1.3 * (1 - (1 - x) ^ 3))
		glow.Size, glow.Transparency = Vector3.new(0.1, r, r), 0.2 + 0.8 * x
	end, function()
		glow:Destroy()
	end)
	Pedras.cratera(at + Vector3.new(0, 0.3, 0), math.clamp(radius * 0.62, 2.5, 9), 0.9)
	local anchor = piece(Vector3.one * 0.1, CFrame.new(at), RED, 1)
	local lines = {}
	for i = 1, 9 do
		local from, turn = at + Vector3.new(0, 0.22, 0), i / 9 * 2 * math.pi + random:NextNumber(-0.25, 0.25)
		for k = 1, 3 do
			turn += random:NextNumber(-0.5, 0.5)
			local to = from + Vector3.new(math.cos(turn), 0, math.sin(turn)) * radius * random:NextNumber(0.24, 0.38)
			table.insert(lines, { part = Energia.raio(anchor, if i % 3 == 0 then "sombra" else "ruina"), from = from, to = to, late = (k - 1) * 0.06, wide = 2.6 - 0.5 * k })
			from = to
		end
	end
	animate(1.3, function(x)
		for _, l in lines do
			local grow = math.clamp((x * 1.3 - l.late) / 0.08, 0, 1)
			Energia.esticar(l.part, l.from, l.from:Lerp(l.to, grow), l.wide, if grow <= 0 then 0 else 1 - smooth((x - 0.45) / 0.55), Vector3.yAxis)
		end
	end, function()
		anchor:Destroy()
	end)
	stones(at, 14, 0.85, 32, function()
		local a, s = random:NextNumber(0, 2 * math.pi), random:NextNumber(0.5, 1.5)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		return Vector3.new(s, s * 0.8, s * 1.1), at + out * radius * random:NextNumber(0.3, 0.9), out * random:NextNumber(3, 9) + Vector3.new(0, random:NextNumber(12, 24), 0)
	end)
	burst(at + Vector3.new(0, 0.5, 0), 22, function(e)
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(rgb(120, 112, 124))
		e.Size, e.Transparency = NumberSequence.new(2, 5), NumberSequence.new(0.6, 1)
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.5, 1), NumberRange.new(radius, radius * 2.4), 4, Vector2.new(180, 10)
		e.EmissionDirection = Enum.NormalId.Front
	end)
end

-- pilar de fogo rubro
local function pillar(at: Vector3, radius: number)
	shake(1.2, at)
	Sons.tocar("erupcao", at)
	local outer, core = disc(at, radius * 0.5, 1, RED, 0.35), disc(at, radius * 0.3, 1, rgb(255, 224, 190), 0.05)
	animate(0.55, function(x)
		local high, thin = 26 * (1 - (1 - math.min(1, x * 3)) ^ 3) + 0.1, 1 - smooth((x - 0.35) / 0.65)
		for p, k in { [outer] = 1.7, [core] = 0.8 } do
			local r = radius * k * thin + 0.05
			p.Size, p.CFrame = Vector3.new(high, r, r), CFrame.new(at + Vector3.new(0, high / 2, 0)) * FLAT
		end
	end, function()
		outer:Destroy()
		core:Destroy()
	end)
	burst(at + Vector3.new(0, 1, 0), 26, function(e)
		e.Texture, e.Color = "rbxasset://textures/particles/fire_main.dds", ColorSequence.new(HOT, RED)
		e.Size, e.Transparency = NumberSequence.new(2.4, 0), NumberSequence.new(0.1, 1)
		e.Lifetime, e.Speed, e.SpreadAngle, e.LightEmission = NumberRange.new(0.35, 0.8), NumberRange.new(14, 34), Vector2.new(28, 28), 0.9
	end)
end

-- onda baixa que corre pelo chao; a do gelo e azul
local ICE, FROST = rgb(70, 160, 255), rgb(214, 240, 255)
local function ring(at: Vector3, speed: number, reach: number, icy: boolean?)
	local n = 40
	local parts = {}
	for i = 1, n do
		local low = piece(Vector3.one, CFrame.new(at), if icy then ICE else RED, 0.15)
		local high = piece(Vector3.one, CFrame.new(at), if icy then FROST else HOT, 0.35)
		parts[i] = { low, high }
	end
	animate(reach / speed, function(x)
		local r, fade = math.max(0.5, reach * x), smooth((x - 0.8) / 0.2)
		local wide = 2 * r * math.tan(math.pi / n) + 0.2
		for i, pair in parts do
			local turn = CFrame.new(at) * CFrame.Angles(0, 2 * math.pi * i / n, 0)
			local wave = 1 + 0.45 * math.sin(i * 2.4 + x * 30)
			pair[1].Size, pair[1].CFrame = Vector3.new(wide, 1.7 * wave, 0.5), turn * CFrame.new(0, 0.85 * wave, -r)
			pair[2].Size, pair[2].CFrame = Vector3.new(wide, 0.5, 1.6), turn * CFrame.new(0, 0.3, -r + 0.8)
			pair[1].Transparency, pair[2].Transparency = 0.15 + 0.85 * fade, 0.35 + 0.65 * fade
		end
	end, function()
		for _, pair in parts do
			pair[1]:Destroy()
			pair[2]:Destroy()
		end
	end)
end

-- um oco se levanta: circulo aceso e fumaca rubra que sobe. Os da vila rompem o chao com gelo
local function rise(at: Vector3, scale: number, icy: boolean?)
	if icy then
		Sons.tocar("congela", at)
		Gelo.rachadura(at, 4.5 * scale, 0.9)
		Gelo.ourico(at, 3.2 * scale, 0.3, nil, at.Y)
		return
	end
	Sons.tocar("erguer", at)
	local mark = disc(at + Vector3.new(0, 0.2, 0), 2.6 * scale, 0.1, RED, 0.1)
	local beam = disc(at, 1.4 * scale, 9 * scale, RED, 0.5)
	beam.CFrame += Vector3.new(0, 4.5 * scale, 0)
	animate(0.9, function(x)
		mark.Transparency = 0.1 + 0.9 * x
		local r = 2.8 * scale * (1 - smooth(x))
		beam.Size, beam.Transparency = Vector3.new(9 * scale, r, r), 0.45 + 0.5 * x
	end, function()
		mark:Destroy()
		beam:Destroy()
	end)
	burst(at + Vector3.new(0, 0.5, 0), 24, function(e)
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(rgb(150, 24, 40), rgb(30, 10, 16))
		e.Size, e.Transparency = NumberSequence.new(1.6 * scale, 3.4 * scale), NumberSequence.new(0.35, 1)
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.6, 1.3), NumberRange.new(3, 11), Vector2.new(50, 50)
	end)
end

-- o que voa: a flecha do besteiro, a brasa do feiticeiro e a lanca da dama. `flying` guarda como parar cada uma
local flying: { [number]: () -> () } = {}
local function arrow(from: Vector3, dir: Vector3, speed: number, reach: number, shape: string?, id: number)
	local ember, lance = shape == "brasa", shape == "gelo"
	local frame = CFrame.lookAt(from, from + dir)
	local shaft = if ember then piece(Vector3.one * 0.95, frame, RED, 0.15, Enum.PartType.Ball) else piece(Vector3.new(0.14, 0.14, 3), frame, rgb(255, 96, 84), if lance then 1 else 0)
	local half, long = if ember then 0.42 elseif lance then 0.3 else 0.22, if shape then 0.3 else 0.16
	local a, b, trail = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
	a.Position, b.Position = Vector3.new(0, half, if ember then 0 else 1), Vector3.new(0, -half, if ember then 0 else 1)
	trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.LightEmission, trail.FaceCamera = a, b, long, 1, true
	trail.Color, trail.Transparency = if lance then ColorSequence.new(FROST, ICE) else ColorSequence.new(HOT, RED), NumberSequence.new(0.2, 1)
	trail.WidthScale = NumberSequence.new(1, if shape then 0 else 1)
	a.Parent, b.Parent, trail.Parent = shaft, shaft, shaft
	local heart: Part? = nil
	local put: ((CFrame, number, number) -> ())? = nil
	if shape then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = if lance then ICE else RED, 9, 2, false, shaft
		local e = Instance.new("ParticleEmitter")
		e.Texture = if lance then "rbxasset://textures/particles/sparkles_main.dds" else "rbxasset://textures/particles/fire_main.dds"
		e.Color, e.LightEmission, e.LightInfluence = if lance then ColorSequence.new(FROST, ICE) else ColorSequence.new(HOT, rgb(120, 10, 24)), 0.9, 0
		e.Size, e.Transparency = if lance then NumberSequence.new(0.3, 0) else NumberSequence.new(1.1, 0), NumberSequence.new(0.25, 1)
		e.Lifetime, e.Rate, e.Speed, e.SpreadAngle = NumberRange.new(0.2, 0.45), 46, NumberRange.new(0.4, 2), Vector2.new(180, 180)
		e.Rotation, e.Parent = NumberRange.new(0, 360), shaft
	end
	if ember then
		heart = piece(Vector3.one * 0.5, frame, rgb(255, 220, 190), 0, Enum.PartType.Ball)
	elseif lance then
		put = Gelo.piece(shaft, "lanca")
	end
	local at, over = from, false
	local function stop(hit: boolean?)
		if over then
			return
		end
		over, flying[id] = true, nil
		if ember then
			burst(at, 16, function(e)
				e.Texture, e.Color, e.LightEmission = "rbxasset://textures/particles/fire_main.dds", ColorSequence.new(HOT, RED), 1
				e.Size, e.Transparency = NumberSequence.new(1.5, 0), NumberSequence.new(0.1, 1)
				e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.2, 0.45), NumberRange.new(6, 15), Vector2.new(180, 180)
			end)
		elseif lance then
			Gelo.chips(at, 6, 0.55, 8, at.Y - 3)
		end
		if heart then
			heart:Destroy()
		end
		Debris:AddItem(shaft, if hit or shape then 0 else 0.5) -- a flecha fica cravada um instante
	end
	flying[id] = function()
		stop(true)
	end
	animate(reach / speed, function(x)
		if over then
			return
		end
		at = from + dir * reach * x
		shaft.CFrame = frame + dir * reach * x
		if heart then
			heart.CFrame = shaft.CFrame
			shaft.Size = Vector3.one * (0.95 + 0.14 * math.sin(os.clock() * 40))
		elseif put then
			put(shaft.CFrame * CFrame.Angles(0, 0, x * reach * 0.3), 3.6, 1)
		end
	end, stop)
end

-- cristais que rompem o chao: nascem num tranco, seguram e afundam. list = { { onde, para onde apontam, tamanho, atraso } }
local function thorns(list: { { any } }, hold: number)
	local folder = Instance.new("Folder")
	folder.Name = "Efeito"
	local last = 0
	local crystals = {}
	for i, q in list do
		local way = q[2].Unit
		local side = way:Cross(if math.abs(way.Z) > 0.9 then Vector3.xAxis else Vector3.zAxis).Unit
		crystals[i] = { put = Gelo.piece(folder, "lasca"), at = CFrame.fromMatrix(q[1], side, way) * CFrame.Angles(0, random:NextNumber(0, 6), 0), size = q[3], late = q[4] }
		last = math.max(last, q[4])
	end
	folder.Parent = workspace
	local total = last + hold + 0.4
	animate(total, function(x)
		for _, c in crystals do
			local u = x * total - c.late
			if u > 0 then
				local up = if u < 0.07 then 1.18 * smooth(u / 0.07) else 1 + 0.18 * math.exp(-18 * (u - 0.07))
				local gone = smooth((u - hold) / 0.35)
				local thick = c.size * (1.25 - 0.3 * gone)
				c.put(c.at * CFrame.new(0, -c.size * 0.5 * gone, 0), Vector3.new(thick, c.size * math.max(0.05, up), thick), 1 - gone)
			end
		end
	end, function()
		folder:Destroy()
	end)
end

-- fila de espinhos que corre pelo chao (os passos sao os de CerebroInimigos)
local function spikes(from: Vector3, dir: Vector3, long: number)
	local side = dir:Cross(Vector3.yAxis)
	local list = {}
	for i = 1, 8 do
		local at, late = from + dir * (long * i / 8), (i - 1) * 0.055
		for k = -1, 1 do
			local spot = at + side * (k * random:NextNumber(1.6, 2.6)) + dir * random:NextNumber(-1, 1)
			table.insert(list, { spot, dir * 0.55 + side * k * 0.4 + Vector3.yAxis, (if k == 0 then 6.4 else 4) * random:NextNumber(0.85, 1.2), late + random:NextNumber(0, 0.03) })
		end
		task.delay(late, function()
			shake(1.1, at)
			if i % 2 == 0 then
				Gelo.rachadura(at, 4.5, 0.7)
				Gelo.chips(at + Vector3.yAxis, 4, 0.6, 9, from.Y)
			end
		end)
	end
	thorns(list, 0.75)
end

-- o gelo brota em roda: uma coroa de cristais virada para fora e o chao rachado
local function freeze(at: Vector3, radius: number)
	shake(2.2, at)
	local list = {}
	local many = math.floor(radius * 1.7)
	for i = 1, many do
		local a = i / many * 2 * math.pi + random:NextNumber(-0.12, 0.12)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local tall = i % 2 == 0
		table.insert(list, { at + out * radius * (if tall then 0.78 else 0.6), out * (if tall then 0.7 else 0.45) + Vector3.yAxis, radius * (if tall then 0.58 else 0.4) * random:NextNumber(0.85, 1.15), 0.05 + random:NextNumber(0, 0.05) })
		if i % 3 == 0 then
			table.insert(list, { at + out * radius * 0.34, out * 0.3 + Vector3.yAxis, radius * 0.34, random:NextNumber(0, 0.03) })
		end
	end
	thorns(list, 0.7)
	Gelo.rachadura(at, radius, 0.9)
	Gelo.chips(at + Vector3.yAxis, 12, 0.8, 14, at.Y)
	burst(at + Vector3.new(0, 0.6, 0), 26, function(e)
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(FROST)
		e.Size, e.Transparency = NumberSequence.new(2, 5), NumberSequence.new(0.55, 1)
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.5, 1), NumberRange.new(radius, radius * 2.2), 4, Vector2.new(180, 10)
		e.EmissionDirection = Enum.NormalId.Front
	end)
end

-- lanca de gelo que cai do ceu e se parte no chao; `time` = quando ela chega
local function lance(at: Vector3, radius: number, time: number)
	local drop = 0.34
	task.delay(math.max(0, time - drop), function()
		local folder = Instance.new("Folder")
		folder.Name = "Efeito"
		local put = Gelo.piece(folder, "lanca")
		local trail = piece(Vector3.new(0.5, 22, 0.5), CFrame.new(at), FROST, 0.6)
		folder.Parent = workspace
		local lean = Vector3.new(random:NextNumber(-7, 7), 48, random:NextNumber(-7, 7))
		local aim = CFrame.lookAt(at + lean, at, Vector3.xAxis)
		animate(drop, function(x)
			local spot = aim.Rotation + at + lean * (1 - x * x)
			put(spot, 11, 1)
			trail.CFrame = spot * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, 15, 0)
		end, function()
			folder:Destroy()
			trail:Destroy()
			shake(1.3, at)
			Sons.tocar("quebraGelo", at)
			local list = {}
			for i = 1, 6 do
				local a = i / 6 * 2 * math.pi + random:NextNumber(-0.3, 0.3)
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				table.insert(list, { at + out * radius * 0.45, out * 0.8 + Vector3.yAxis, radius * random:NextNumber(0.55, 0.85), random:NextNumber(0, 0.04) })
			end
			thorns(list, 0.45)
			Gelo.rachadura(at, radius, 0.7)
			Gelo.chips(at + Vector3.yAxis, 7, 0.7, 12, at.Y)
		end)
	end)
end

-- a estatua racha e acorda
local function awaken(at: Vector3)
	shake(1.6, at)
	Sons.tocar("batida", at)
	Sons.tocar("rugido", at)
	burst(at, 22, function(e)
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(rgb(150, 146, 156))
		e.Size, e.Transparency = NumberSequence.new(1.6, 4), NumberSequence.new(0.4, 1)
		e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.5, 1.1), NumberRange.new(5, 13), 3, Vector2.new(180, 180)
	end)
	stones(at, 16, 0.9, 27, function()
		local s, dir = random:NextNumber(0.3, 0.9), random:NextUnitVector() * random:NextNumber(4, 11)
		return Vector3.new(s, s * 0.7, s), at + dir * 0.3, dir * 1.1 + Vector3.new(0, 10, 0)
	end)
end

local function heal(at: Vector3)
	burst(at, 18, function(e)
		e.Texture, e.Color, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(rgb(255, 130, 140)), 1
		e.Size, e.Lifetime, e.Speed, e.SpreadAngle = NumberSequence.new(0.6, 0), NumberRange.new(0.5, 1), NumberRange.new(4, 9), Vector2.new(180, 180)
	end)
end

-- os golpes com aviso: a area aparece presa ao corpo ate ele parar de mirar
attackRemote.OnClientEvent:Connect(function(model: Model?, name: string, _armored: boolean?, pace: number?)
	local kind = model and Inimigos[model:GetAttribute("Inimigo") or ""]
	local attack = kind and kind.ataques[name]
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not attack or not attack.aviso or not root then
		return
	end
	local low, time = 3 * (kind.escala or 1), attack.acerto / (pace or 1)
	if attack.circulo then
		local last: Vector3? = nil
		local start = os.clock()
		warnCircle(root.Position, attack.circulo[1], time, function()
			-- o circulo segue o corpo ate ele parar de mirar
			if root.Parent and (os.clock() - start < time - 0.15 or not last) then
				last = (root.CFrame * CFrame.new(0, -low, -attack.circulo[2])).Position
			end
			return last
		end)
	else
		local wide, long = if attack.faixa then attack.faixa[1] else attack.caixa.X, if attack.faixa then attack.faixa[2] else attack.caixa.Z
		local fan = if attack.leque and ((model :: Model):GetAttribute("Fase") or 1) :: number >= 2 then attack.leque else { 1, 0 }
		for k = 1, fan[1] do
			warnLine(root, low, wide, long, time, time - 0.18, math.rad(fan[2] * (k - (fan[1] + 1) / 2)))
		end
	end
end)

local EVENTS: { [string]: (...any) -> () } = {
	titulo = showTitle,
	aviso = function(text)
		showNotice(text)
	end,
	ponto = function()
		showNotice("Ponto de retorno", GOLD)
	end,
	item = showItem,
	chefe = setBoss,
	entrada = bossEntrance,
	nasce = rise,
	racha = function(at, radius, icy)
		if icy then
			freeze(at, radius)
		else
			crack(at, radius)
		end
	end,
	anel = ring,
	flecha = arrow,
	flechaFim = function(id)
		if flying[id] then
			flying[id]()
		end
	end,
	espinhos = spikes,
	geada = freeze,
	desperta = awaken,
	pilar = function(at, radius, time, quiet, icy)
		warnCircle(at, radius, time)
		if quiet then
			return
		elseif icy then
			lance(at, radius, time)
		else
			task.delay(time, pillar, at, radius)
		end
	end,
	rugido = function(at, icy)
		shake(3, at)
		if icy then -- a neve levanta em volta dele
			burst(at - Vector3.new(0, 4, 0), 44, function(e)
				e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(rgb(232, 244, 255))
				e.Size, e.Transparency = NumberSequence.new(3, 9), NumberSequence.new(0.5, 1)
				e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.8, 1.6), NumberRange.new(24, 46), 2.4, Vector2.new(180, 14)
				e.EmissionDirection = Enum.NormalId.Front
			end)
		end
		for i = 0, 2 do
			task.delay(i * 0.14, function()
				local ball = piece(Vector3.one, CFrame.new(at), if icy then ICE else RED, 0.6, Enum.PartType.Ball)
				ball.Material = Enum.Material.ForceField
				animate(0.6, function(x)
					ball.Size, ball.Transparency = Vector3.one * (6 + 64 * (1 - (1 - x) ^ 2)), 0.3 + 0.7 * x
				end, function()
					ball:Destroy()
				end)
			end)
		end
	end,
	orbe = function(at)
		heal(at)
		Sons.tocar("acende", at)
	end,
	cura = function()
		showNotice("Vida restaurada", rgb(150, 230, 255))
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			heal(root.Position)
			Sons.tocar("acende", root.Position)
		end
	end,
	portao = function(model: Instance?, open)
		local part = model and model:FindFirstChildWhichIsA("BasePart", true)
		if part then
			Sons.tocar(if open then "terremoto" else "caixaoFecha", part.Position)
			shake(if open then 0.8 else 1.6, part.Position)
		end
	end,
	bau = function(chest: Model?)
		if chest then
			local at = chest:GetPivot().Position
			Sons.tocar("caixaoFecha", at)
			burst(at + Vector3.new(0, 2, 0), 40, function(e)
				e.Texture, e.Color, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(GOLD), 1
				e.Size, e.Lifetime, e.Speed = NumberSequence.new(0.5, 0), NumberRange.new(0.8, 1.8), NumberRange.new(8, 18)
				e.SpreadAngle, e.Acceleration = Vector2.new(40, 40), Vector3.new(0, -14, 0)
			end)
		end
	end,
	escurece = close,
	clareia = arrive,
}
event.OnClientEvent:Connect(function(kind: string, ...)
	local act = EVENTS[kind]
	if act then
		act(...)
	end
end)

if not castle then
	return
end

---------------------------------------------------------------- objetivo, paredes de energia, alavancas, portal de saida

-- cada andar guarda o seu objetivo; aparece o de onde a pessoa esta
local village = workspace:FindFirstChild("Nevasca")
local function showGoal()
	local where = if player:GetAttribute("NaMasmorra") then castle elseif player:GetAttribute("NaNevasca") then village else nil
	local text = where and where:GetAttribute("Objetivo")
	if text and where == village and player:GetAttribute("Fogo") then -- com o fogo na mao, o que falta e leva-lo
		text = string.gsub(text :: string, "^Pegue fogo.*", "Leve o fogo \u{E0}s lanternas de pedra (0/4)")
	end
	if goal.Text ~= (text or "") then
		goal.Text = text or ""
	end
	goal.Visible = text ~= nil
end
castle:GetAttributeChangedSignal("Objetivo"):Connect(showGoal)
if village then
	village:GetAttributeChangedSignal("Objetivo"):Connect(showGoal)
	player:GetAttributeChangedSignal("NaNevasca"):Connect(showGoal)
	player:GetAttributeChangedSignal("Fogo"):Connect(showGoal)
end
player:GetAttributeChangedSignal("NaMasmorra"):Connect(function()
	showGoal()
	if not player:GetAttribute("NaMasmorra") then
		setBoss(nil)
	end
end)

local function watchSeal(wall: Instance)
	if wall:IsA("BasePart") and wall:GetAttribute("Selo") then
		wall.Transparency = if wall:GetAttribute("Ligado") then -0.6 else 1
		wall:GetAttributeChangedSignal("Ligado"):Connect(function()
			local on = wall:GetAttribute("Ligado")
			TweenService:Create(wall, TweenInfo.new(0.5), { Transparency = if on then -0.6 else 1 }):Play()
			if on then
				Sons.tocar("trava", wall.Position)
			end
		end)
	end
end
local gates = castle:WaitForChild("Portoes")
gates.ChildAdded:Connect(watchSeal)
for _, wall in gates:GetChildren() do
	watchSeal(wall)
end

local function watchLever(lever: Instance)
	local stick, ball = lever:WaitForChild("Cabo") :: BasePart, lever:WaitForChild("Bola") :: BasePart
	local axis = stick:GetAttribute("Eixo") :: CFrame
	local offsets = { [stick] = axis:ToObjectSpace(stick.CFrame), [ball] = axis:ToObjectSpace(ball.CFrame) }
	lever:GetAttributeChangedSignal("Puxada"):Connect(function()
		local down = lever:GetAttribute("Puxada") == true
		if down then
			Sons.tocar("destrava", stick.Position)
		end
		animate(0.5, function(x)
			local a = math.rad(-76) * (if down then smooth(x) else 1 - smooth(x))
			for p, offset in offsets do
				p.CFrame = axis * CFrame.Angles(a, 0, 0) * offset
			end
		end)
		ball.Color = if down then rgb(110, 255, 170) else RED
	end)
end
CollectionService:GetInstanceAddedSignal("Alavanca"):Connect(watchLever)
for _, lever in CollectionService:GetTagged("Alavanca") do
	task.spawn(watchLever, lever)
end

-- conferido de tempos em tempos, porque o portal so chega ao cliente quando se esta perto
local function showExit()
	local room = castle:FindFirstChild("10 Tesouro")
	local portal = room and room:FindFirstChild("PortalSaida")
	local gate = portal and portal:FindFirstChild("Fenda") :: BasePart?
	if gate then
		local on = castle:GetAttribute("SaidaAberta") == true
		gate.Transparency = if on then 0.25 else 1
		local light = gate:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = on
		end
	end
end

---------------------------------------------------------------- armadilhas: posicao pelo relogio do servidor

local homes: { [BasePart]: CFrame } = {}
local heard: { [Instance]: number } = {}
local function home(part: BasePart): CFrame
	homes[part] = homes[part] or part.CFrame
	return homes[part]
end

local nearTraps: { Instance } = {}
RunService.PreRender:Connect(function()
	if #nearTraps == 0 then
		return
	end
	local clock = workspace:GetServerTimeNow()
	for _, trap in nearTraps do
		local period, phase = trap:GetAttribute("Periodo") :: number, trap:GetAttribute("Fase") :: number
		local spikes, axis = trap:FindFirstChild("Base") :: BasePart?, trap:FindFirstChild("Eixo") :: BasePart?
		if spikes then
			-- quietos; as pontas espiam e tremem; sobem de vez; descem
			local turn = clock / period + phase
			local t = turn % 1
			local up = if t < 0.44 then 0 elseif t < 0.64 then 0.16 + 0.03 * math.sin(clock * 50) elseif t < 0.68 then 0.16 + 0.84 * (t - 0.64) / 0.04 elseif t < 0.9 then 1 else 1 - (t - 0.9) / 0.1
			spikes.CFrame = home(spikes) + Vector3.new(0, 2.95 * up, 0)
			local n = math.floor(turn + 0.36)
			if heard[trap] ~= n then
				if heard[trap] then
					Sons.tocar("corteFaca", spikes.Position)
				end
				heard[trap] = n
			end
		elseif axis then
			local angle = math.rad(trap:GetAttribute("Angulo") :: number) * math.sin(2 * math.pi * (clock / period + phase))
			axis.CFrame = home(axis) * CFrame.Angles(0, 0, angle)
			local n = math.floor((clock / period + phase) * 2 + 0.12)
			if heard[trap] ~= n then
				if heard[trap] then
					Sons.tocar("machado", (axis.CFrame * CFrame.new(0, -14, 0)).Position)
				end
				heard[trap] = n
			end
		end
	end
end)

---------------------------------------------------------------- o que esta longe fica apagado

local depth = (castle:GetAttribute("Origem") :: CFrame).Position
while true do
	local camera = workspace.CurrentCamera
	if camera then
		local at = camera.CFrame.Position
		local below = at.Y < depth.Y + 95 and at.Z < depth.Z + 120 and at.X < depth.X + 400
		showExit()
		table.clear(nearTraps)
		if below then
			for _, tag in { "Espinhos", "Pendulo" } do
				for _, trap in CollectionService:GetTagged(tag) do
					local part = trap:FindFirstChildWhichIsA("BasePart", true)
					if part and (part.Position - at).Magnitude < 130 then
						table.insert(nearTraps, trap)
					end
				end
			end
		end
		for _, torch in CollectionService:GetTagged("Tocha") do
			local core = torch:FindFirstChild("Brasa") :: BasePart?
			if core then
				local close = below and (core.Position - at).Magnitude < 125
				for _, light in core:GetChildren() do
					if light:IsA("Light") then
						light.Enabled = close
					end
				end
			end
		end
	end
	task.wait(0.4)
end
