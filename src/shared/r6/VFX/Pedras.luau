--!strict
-- Pedras de malha para todos os efeitos de chao: pedacos que voam, a coroa de lajes que levanta em volta de uma pancada e as pecas
-- grandes do machado. Cada uma pega a cor do chao onde o golpe bateu. Modelos em ReplicatedStorage.PecasPedra (ModelosPedras).
-- Sem as malhas (API desligada), saem blocos simples. Destino: ReplicatedStorage.VFX

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Pedras = {}

local V, C, A, UP, TAU = Vector3.new, CFrame.new, CFrame.Angles, Vector3.yAxis, math.pi * 2
local EARTH, STONE = Color3.fromRGB(150, 116, 88), Color3.fromRGB(176, 168, 164)
local random = Random.new()

local function rnd(a: number, b: number): number
	return random:NextNumber(a, b)
end
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- passa do ponto e volta
local function spring(x: number): number
	return if x <= 0 then 0 else 1 - math.exp(-6 * x) * math.cos(x * 8)
end

local function source(name: string): Instance?
	local folder = ReplicatedStorage:FindFirstChild("PecasPedra")
	local model = folder and folder:FindFirstChild(name)
	return model and model:FindFirstChild("Base")
end
local function plain(parent: Instance): Part
	local p = Instance.new("Part")
	p.Material = Enum.Material.Slate
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end
local function copy(item: MeshPart, parent: Instance): MeshPart
	local p = item:Clone()
	p:ClearAllChildren()
	p.Anchored, p.CastShadow, p.Name = true, false, "Pedra"
	p.Parent = parent
	return p
end

-- A malha so e carregada quando a primeira copia aparece. Uma copia invisivel de cada peca fica sempre em cena, longe de tudo.
if RunService:IsClient() and RunService:IsRunning() then
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("PecasPedra", 60)
		if not folder then
			return
		end
		local alive = Instance.new("Folder")
		alive.Name, alive.Parent = "PedrasVivas", workspace
		local function keep(item: Instance)
			if item:IsA("MeshPart") then
				local p = copy(item, alive)
				p.Transparency, p.Size, p.CFrame = 1, Vector3.one * 0.05, C(0, -400, 0)
			end
		end
		folder.DescendantAdded:Connect(keep) -- o servidor pode ainda estar fazendo as pecas
		for _, item in folder:GetDescendants() do
			keep(item)
		end
	end)
end

-- O chao debaixo de um ponto, sem contar os personagens.
local function under(at: Vector3, high: number, deep: number): RaycastResult?
	local skip: { Instance } = CollectionService:GetTagged("Alvo")
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, skip
	return workspace:Raycast(at + UP * high, -UP * (high + deep), params)
end
-- A cor da pedra que sai dali: grama vira terra, e o resto fica mais claro, porque a malha ja traz as sombras.
function Pedras.chao(at: Vector3): Color3
	local hit = under(at, 2, 14)
	if not hit then
		return STONE
	end
	local color = if hit.Instance:IsA("Terrain") then workspace.Terrain:GetMaterialColor(hit.Material) else hit.Instance.Color
	local material = hit.Material
	if material == Enum.Material.Grass or material == Enum.Material.LeafyGrass or (color.G > color.R * 1.12 and color.G > color.B * 1.12) then
		return EARTH
	end
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s * 0.85, math.clamp(v * 1.3 + 0.1, 0.34, 1))
end
local known: { [Instance]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
local function around(anchor: BasePart): Color3
	local color = known[anchor]
	if not color then
		local at = anchor.Position
		if at.Magnitude < 0.1 and workspace.CurrentCamera then -- ancora ainda sem lugar: vale o chao que a camera olha
			at = workspace.CurrentCamera.Focus.Position
		end
		color = Pedras.chao(at)
		known[anchor] = color
	end
	return color
end

-- Uma pedra solta, usada como qualquer peca. kind: "pedra", "lasca" ou "laje"; sem cor, a do chao; hot = em brasa.
function Pedras.solta(anchor: BasePart, size: Vector3, kind: string?, color: Color3?, hot: boolean?): BasePart
	local group = kind or "pedra"
	local base = source(group .. random:NextInteger(1, if group == "pedra" then 4 elseif group == "lasca" then 2 else 3))
	local item = base and base:FindFirstChildWhichIsA("MeshPart")
	local p: BasePart = if item then copy(item :: MeshPart, anchor) else plain(anchor)
	p.Size, p.Color = size, color or around(anchor)
	if hot then
		p.Material = Enum.Material.Neon
	elseif not color then
		local h, s, v = p.Color:ToHSV()
		p.Color = Color3.fromHSV(h, s, math.clamp(v * rnd(0.84, 1.1), 0, 1))
	end
	return p
end

-- Uma peca grande (bloco, coluna, parede, mao), com as quinas em brasa. Devolve place(cframe, opacidade, brilho da brasa?).
type Place = (CFrame, number, number?) -> ()
function Pedras.grupo(parent: Instance, name: string, scale: number, color: Color3, ember: Color3): Place
	local base = source(name)
	local list = {}
	for _, item in if base then base:GetChildren() else {} do
		if item:IsA("MeshPart") then
			local p = copy(item, parent)
			local hot = item.Name == "Veio"
			p.Size, p.Color, p.Transparency = item.Size * scale, if hot then ember else color, 1
			table.insert(list, { p = p, off = C((base :: BasePart).CFrame:PointToObjectSpace(item.Position) * scale), hot = hot })
		end
	end
	if #list == 0 then
		local p = plain(parent)
		p.Size, p.Color, p.Transparency = Vector3.one * scale, color, 1
		table.insert(list, { p = p :: any, off = C(), hot = false })
	end
	return function(at, alpha, glow)
		for _, e in list do
			e.p.CFrame, e.p.Transparency = at * e.off, 1 - alpha
			if e.hot and glow then
				e.p.Color = color:Lerp(ember, glow)
			end
		end
	end
end

-- A coroa da cratera: o chao se parte em lajes que levantam pela borda de fora, ficam `hold` segundos e afundam.
-- So acontece se houver chao logo abaixo de `at`.
function Pedras.cratera(at: Vector3, radius: number, hold: number?)
	local hit = under(at, 1, 1.6)
	if not hit or hit.Normal.Y < 0.7 then
		return
	end
	local floor = hit.Position
	local stay = hold or 0.6
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.Transparency = true, false, false, false, 1
	anchor.Name, anchor.Size, anchor.CFrame = "Cratera", Vector3.one * 0.1, C(floor)
	local slabs = {}
	local function ring(r: number, count: number, lean: number, high: number)
		local turn = rnd(0, TAU)
		for i = 1, count do
			local a = turn + (i + rnd(-0.22, 0.22)) / count * TAU
			local wide = TAU * r / count * rnd(0.84, 1.12)
			local far = r * rnd(0.9, 1.1)
			local size = V(wide, math.clamp(wide * 0.5, 0.35, 1.7), wide * rnd(0.72, 1))
			local spot = floor + V(math.cos(a), 0, math.sin(a)) * far
			table.insert(slabs, {
				part = Pedras.solta(anchor, size, "laje"), at = CFrame.lookAt(spot, floor) * A(0, rnd(-0.25, 0.25), 0),
				lean = lean * rnd(0.75, 1.25), roll = rnd(-0.16, 0.16), up = high * size.Z, tall = size.Y, late = 0.02 + 0.05 * r / radius + rnd(0, 0.03), out = stay + rnd(0, 0.25),
			})
		end
	end
	ring(radius, math.clamp(math.floor(6 + radius * 0.75), 7, 14), 0.62, 0.2)
	if radius > 3.5 then
		ring(radius * 0.56, math.clamp(math.floor(4 + radius * 0.5), 5, 9), 0.34, 0.05)
	end
	anchor.Parent = workspace
	local start = os.clock()
	local link: RBXScriptConnection
	link = RunService.PreRender:Connect(function()
		local t = os.clock() - start
		if t > stay + 0.95 then
			link:Disconnect()
			anchor:Destroy()
			return
		end
		for _, s in slabs do
			local rise = spring((t - s.late) / 0.3)
			local sink = smooth((t - s.out) / 0.6)
			s.part.CFrame = s.at * C(0, s.up * rise - s.tall * (0.5 + 1.1 * (1 - math.min(rise, 1))) - (s.tall + s.up) * 1.3 * sink, 0) * A(-s.lean * rise * (1 - 0.5 * sink), 0, s.roll * rise)
			s.part.Transparency = if t < s.late then 1 else smooth((t - s.out - 0.35) / 0.3)
		end
	end)
end

return Pedras
