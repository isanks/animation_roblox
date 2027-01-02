-- Gera o personagem R6 com espada e as animacoes em ReplicatedStorage.Animacoes.
-- Uso (barra de comando do Studio): require(game.ServerStorage.GeradorR6:Clone()).gerar()
-- Eixos: +X direita, +Y cima, -Z frente. Angulos em graus.
-- Perna/braco: pitch positivo = para a frente. Tronco: pitch negativo = inclina para a frente; yaw positivo = esquerda.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

-- o desenho das armas; este modulo e clonado para rodar, entao o outro e buscado pelo lugar
local Modelos = require(game:GetService("ServerStorage").ModelosArmas:Clone())
local Trajes = require(game:GetService("ServerStorage").ModelosEsqueletos:Clone())
local Ocos = require(game:GetService("ServerStorage").ModelosInimigos:Clone())
local Armaduras = require(game:GetService("ServerStorage").ModelosArmaduras:Clone())
local Gelos = require(game:GetService("ServerStorage").ModelosGeada:Clone())

local FPS = 30
local GROUND = -3 -- chao em relacao ao centro do HumanoidRootPart
local M = {}

local function ori(x, y, z)
	return CFrame.fromOrientation(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end

---------------------------------------------------------------- personagem

local function part(name, size, color, material, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = name, size, color, material
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function addSword(character)
	local arm = character["Right Arm"]
	local handle = part("Espada", Vector3.new(0.16, 0.16, 0.6), Modelos.Espada.cor, Enum.Material.SmoothPlastic, character)
	Modelos.montar(handle, "Espada")
	local outline = Instance.new("Highlight")
	outline.Name, outline.FillTransparency, outline.OutlineTransparency = "Contorno", 1, 0.25
	outline.OutlineColor, outline.DepthMode = Color3.fromRGB(40, 44, 62), Enum.HighlightDepthMode.Occluded
	outline.Adornee, outline.Parent = handle, handle

	local joint = Instance.new("Motor6D")
	joint.Name, joint.Part0, joint.Part1 = "Punho", arm, handle
	joint.C0, joint.C1 = CFrame.new(0, -0.85, 0), CFrame.new(0, 0, 0.1)
	joint.Parent = arm
	-- guardada nas costas: cabo sobre o ombro direito, ponta para o quadril esquerdo. So uma das juntas fica ligada.
	local down = Vector3.new(-0.55, -0.83, 0).Unit
	local sheath = Instance.new("Weld")
	sheath.Name, sheath.Part0, sheath.Part1 = "Bainha", character.Torso, handle
	sheath.C0 = CFrame.fromMatrix(Vector3.new(0, 0, 0.62) - down * 2, Vector3.zAxis, (-down):Cross(Vector3.zAxis), -down)
	sheath.Parent = character.Torso
	joint.Enabled = false -- comeca guardada; Movimento saca
	-- juntas da segunda lamina: sem peca, a nao ser com as adagas (Combate liga a peca "Esquerda")
	local second, holster = joint:Clone(), sheath:Clone()
	second.Name, second.Part0, second.Part1, second.Parent = "PunhoE", character["Left Arm"], nil, character["Left Arm"]
	holster.Name, holster.Part1, holster.Parent = "BainhaE", nil, character.Torso
end

local blankR6 -- definida mais abaixo

-- Cao: nao e R6. As juntas tem o nome da peca que movem e InvocadosVisual as anima por codigo.
local function hound()
	local c = Instance.new("Model")
	c.Name = "Cao"
	local function mover(name, size, parent, at, pivot)
		local p = part(name, size, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, c)
		p.Transparency, p.Anchored = 1, false
		if parent then
			p.CFrame = parent.CFrame * at * pivot:Inverse()
			local j = Instance.new("Motor6D")
			j.Name, j.Part0, j.Part1, j.C0, j.C1, j.Parent = name, parent, p, at, pivot, parent
		end
		return p
	end
	local root = mover("HumanoidRootPart", Vector3.new(1.4, 1, 2.6))
	root.CanCollide, root.Massless = true, false
	c.PrimaryPart = root
	local head = mover("Head", Vector3.new(0.8, 0.7, 0.9), root, CFrame.new(0, 0.5, -1.45), CFrame.new(0, -0.1, 0.45))
	mover("Mandibula", Vector3.new(0.4, 0.2, 0.9), head, CFrame.new(0, -0.28, -0.2), CFrame.new(0, 0, 0.45))
	mover("Cauda", Vector3.new(0.2, 0.2, 1.4), root, CFrame.new(0, 0.4, 1.4), CFrame.new(0, 0, -0.7))
	for _, s in { -1, 1 } do
		for _, front in { true, false } do
			mover((if front then "Frente" else "Tras") .. (if s < 0 then "E" else "D"), Vector3.new(0.3, 1.9, 0.4), root, CFrame.new(s * 0.52, 0, if front then -1.05 else 1.1), CFrame.new(0, 0.9, 0))
		end
	end
	Trajes.vestir(c)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType, humanoid.HipHeight = Enum.HumanoidRigType.R15, 1.45
	humanoid.RequiresNeck, humanoid.BreakJointsOnDeath = false, false
	humanoid.DisplayDistanceType, humanoid.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = c
	c.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return c
end

-- Invocados do necromante: o corpo R6 fica invisivel e os ossos (ModelosEsqueletos) vao soldados em cada membro.
local function skeleton(name)
	local c = blankR6(name, Color3.new(1, 1, 1), Color3.new(1, 1, 1))
	for _, p in c:GetDescendants() do
		if p:IsA("BasePart") then
			p.Transparency = 1
		end
	end
	local humanoid = c.Humanoid
	humanoid.DisplayDistanceType, humanoid.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	c.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	Trajes.vestir(c)
	return c
end

local function buildMinions()
	local old = ReplicatedStorage:FindFirstChild("InvocadosModelos")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "InvocadosModelos"
	for _, name in { "Guerreiro", "Arqueiro", "Escudeiro", "Explosivo", "Colosso" } do
		local c = skeleton(name)
		if name == "Colosso" then
			c:ScaleTo(1.7)
		end
		c.Parent = folder
	end
	hound().Parent = folder
	folder.Parent = ReplicatedStorage
end

-- Inimigos da dungeon: corpo R6 com armadura por cima e a arma na junta Punho, como no personagem. Masmorra os copia.
-- `only` = nome de um so, e os outros ficam como estao.
function M.inimigos(only)
	local folder = ReplicatedStorage:FindFirstChild("InimigosModelos")
	if folder and not only then
		folder:Destroy()
		folder = nil
	end
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "InimigosModelos"
	end
	for name, spec in Ocos.LISTA do
		if only and name ~= only then
			continue
		end
		local old = folder:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		local c = blankR6(name, spec.corpo, spec.corpo)
		local humanoid = c.Humanoid
		humanoid.DisplayDistanceType, humanoid.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath, humanoid.AutoRotate, humanoid.RequiresNeck = false, false, false
		c.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local arm = c["Right Arm"]
		local handle = part("Espada", Vector3.new(0.16, 0.16, 0.6), spec.corpo, Enum.Material.SmoothPlastic, c)
		local joint = Instance.new("Motor6D")
		joint.Name, joint.Part0, joint.Part1 = "Punho", arm, handle
		joint.C0, joint.C1, joint.Parent = CFrame.new(0, -0.85, 0), CFrame.new(0, 0, 0.1), arm
		handle.CFrame = arm.CFrame * joint.C0 * joint.C1:Inverse()
		Ocos.vestir(c)
		if spec.escala then
			c:ScaleTo(spec.escala)
		end
		c.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

-- Guarda um modelo de cada arma em ReplicatedStorage.ArmasModelos; Combate copia para o personagem.
local function buildWeapons(character)
	local old = ReplicatedStorage:FindFirstChild("ArmasModelos")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "ArmasModelos"
	local sword = character.Espada:Clone()
	sword:SetAttribute("Bainha", character.Torso.Bainha.C0)
	sword.Name, sword.Parent = "Espada", folder
	-- a peca principal de toda arma se chama "Espada" no personagem: e o nome que as animacoes movem na junta Punho
	for _, name in Modelos.NOMES do
		if name == "Espada" then
			continue
		end
		local spec = Modelos[name]
		local handle = part(name, Vector3.new(0.14, 0.14, 0.6), spec.cor, Enum.Material.SmoothPlastic, folder)
		Modelos.montar(handle, name)
		if spec.duas then -- o mesmo desenho na peca "Esquerda", da outra mao
			local second = part("Esquerda", handle.Size, handle.Color, handle.Material, handle)
			second.CFrame = handle.CFrame * CFrame.new(-2, 0, 0)
			Modelos.montar(second, name)
			handle:SetAttribute("BainhaE", spec.bainhaE)
		end
		local outline = character.Espada.Contorno:Clone()
		outline.Adornee, outline.Parent = handle, handle
		handle:SetAttribute("Bainha", spec.bainha or character.Torso.Bainha.C0) -- sem lugar proprio: nas costas, como a espada
	end
	folder.Parent = ReplicatedStorage
end

-- Guarda cada armadura, capa, coroa e anel em ReplicatedStorage.ArmadurasModelos; Mochila copia para quem usa.
local function buildArmors()
	local old = ReplicatedStorage:FindFirstChild("ArmadurasModelos")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "ArmadurasModelos"
	for _, name in Armaduras.NOMES do
		local model = Instance.new("Model")
		model.Name, model.Parent = name, folder
		Armaduras.montar(model)
	end
	folder.Parent = ReplicatedStorage
end
M.armaduras = buildArmors

-- As pecas que os efeitos copiam: em ReplicatedStorage, as pedras (PecasPedra), o gelo da Geada (PecasGeada) e as raizes do Espinheiro (PecasRaizes).
local function buildPieces(place, maker)
	local old = ReplicatedStorage:FindFirstChild(place)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = place
	for _, name in maker.NOMES do
		local model = Instance.new("Model")
		model.Name, model.Parent = name, folder
		maker.montar(model)
		task.wait()
	end
	folder.Parent = ReplicatedStorage
end
local function buildFrost()
	buildPieces("PecasGeada", Gelos)
end
local function buildRoots()
	buildPieces("PecasRaizes", require(game:GetService("ServerStorage").ModelosRaizes:Clone()))
end
local function buildStones()
	buildPieces("PecasPedra", require(game:GetService("ServerStorage").ModelosPedras:Clone()))
end
M.gelos, M.raizes, M.pedras = buildFrost, buildRoots, buildStones

local function addLimbTrails(character)
	for _, name in { "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local limb = character[name]
		-- feixe: um rastro largo e macio + fios finos e fortes
		local function strand(x, z, width, lifetime, transparency)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Name, a.Position, a.Parent = "DashA", Vector3.new(x - width / 2, -0.95, z), limb
			b.Name, b.Position, b.Parent = "DashB", Vector3.new(x + width / 2, -0.95, z), limb
			local t = Instance.new("Trail")
			t.Name, t.Attachment0, t.Attachment1 = "RastroDash", a, b
			t.Lifetime, t.LightEmission, t.LightInfluence = lifetime, 0.7, 0
			t.FaceCamera, t.Enabled, t.MinLength = true, false, 0.05
			t.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, transparency),
				NumberSequenceKeypoint.new(0.4, transparency + (1 - transparency) * 0.35),
				NumberSequenceKeypoint.new(0.75, transparency + (1 - transparency) * 0.8),
				NumberSequenceKeypoint.new(1, 1),
			})
			-- afina nas duas pontas
			t.WidthScale = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35),
				NumberSequenceKeypoint.new(0.18, 1),
				NumberSequenceKeypoint.new(0.6, 0.6),
				NumberSequenceKeypoint.new(1, 0),
			})
			t.Parent = limb
		end
		strand(0, 0, 0.95, 0.34, 0.86)
		strand(0, 0, 0.62, 0.38, 0.68)
		strand(0, 0, 0.24, 0.46, 0.12)
		strand(-0.36, 0.3, 0.06, 0.55, 0.3)
		strand(0.38, -0.25, 0.06, 0.5, 0.3)
		strand(0.16, 0.42, 0.04, 0.6, 0.35)
	end
end

function blankR6(name, limbs, torso)
	local d = Instance.new("HumanoidDescription")
	d.HeadColor, d.TorsoColor = limbs, torso
	d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = limbs, limbs, limbs, limbs
	local c = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R6)
	c.Name = name
	local animate = c:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local smile = c.Head:FindFirstChildOfClass("Decal") -- sem rosto: ele vem da skin do jogador
	if smile then
		smile:Destroy()
	end
	local roblox = c.Torso:FindFirstChild("roblox")
	if roblox then
		roblox:Destroy()
	end
	return c
end

-- Boneco de treino. Duplique no Workspace para ter mais de um; o que vale e a tag "Alvo".
local function buildDummy()
	local old = workspace:FindFirstChild("BonecoTreino")
	local pivot = if old then old:GetPivot() else CFrame.new(0, 3, -18) * CFrame.Angles(0, math.pi, 0)
	if old then
		old:Destroy()
	end
	local c = blankR6("BonecoTreino", Color3.fromRGB(214, 170, 120), Color3.fromRGB(176, 74, 62))
	local humanoid = c.Humanoid
	humanoid.MaxHealth, humanoid.Health = 200, 200
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath, humanoid.AutoRotate = false, false
	c.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	c:PivotTo(pivot)
	CollectionService:AddTag(c, "Alvo")
	c.Parent = workspace
end

local function buildCharacter()
	local white = Color3.fromRGB(236, 238, 244)
	local c = blankR6("StarterCharacter", white, white)
	addSword(c)
	addLimbTrails(c)
	local old = StarterPlayer:FindFirstChild("StarterCharacter")
	if old then
		old:Destroy()
	end
	c.Parent = StarterPlayer
	return c
end

---------------------------------------------------------------- pose -> Transform

-- Braco que aponta para `dir`, com a frente voltada para `hint` (espaco do tronco).
local function armTo(dir, hint)
	local y = -dir.Unit
	local z = -(hint - y * hint:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end

local function rotOf(cf)
	return cf - cf.Position
end

local joints = {}

local function readJoints(c)
	joints = {}
	for _, j in c:GetDescendants() do
		if j.Name == "PunhoE" then
			joints.Esquerda = { c0 = j.C0, c1 = j.C1 }
		elseif j:IsA("Motor6D") then
			joints[j.Part1.Name] = { c0 = j.C0, c1 = j.C1 }
		end
	end
end

-- D: movimento desejado em torno do pivo, nos eixos do pai.
local function transform(name, D)
	local r = rotOf(joints[name].c0)
	return r:Inverse() * D * r
end

local function legMotion(torsoRot, rot, lift, side)
	local D = torsoRot:Inverse() * rot
	local v = Vector3.new(-side * 0.5, 0, 0) -- gira pelo centro do topo da perna
	return CFrame.new(v - D * v + torsoRot:Inverse() * lift) * D
end

local function legPart(torso, name, D)
	local j = joints[name]
	return torso * j.c0 * transform(name, D) * j.c1:Inverse()
end

local function lowest(cf)
	local low = math.huge
	for _, x in { -0.5, 0.5 } do
		for _, z in { -0.5, 0.5 } do
			low = math.min(low, (cf * Vector3.new(x, -1, z)).Y)
		end
	end
	return low
end

-- Espadao: as duas maos no cabo. grip = onde a palma direita segura, blade = para onde a lamina aponta, edge = para onde o fio
-- vira (nos eixos do tronco). O braco R6 nao dobra: o ombro anda um pouco (no maximo REACH) para a palma chegar ao cabo.
local PALM = Vector3.new(0.5, -1.35, 0)
local SPREAD, REACH = 0.78, 0.7
local missed = 0 -- maior distancia entre a mao esquerda e o cabo; aparece no relatorio
local function armAt(side, target)
	local shoulder = Vector3.new(side, 0.5, 0)
	local to = target - shoulder
	local aim = armTo(to, Vector3.xAxis:Cross(to)) * CFrame.Angles(0, 0, -side * math.atan2(PALM.X, -PALM.Y))
	local palm = aim * Vector3.new(side * PALM.X, PALM.Y, 0)
	local gap = to - palm
	if gap.Magnitude > REACH then
		missed = math.max(missed, gap.Magnitude - REACH)
		gap = gap.Unit * REACH
	end
	return CFrame.new(gap) * aim, shoulder + gap + palm
end
local function hands(P, grip, blade, edge)
	blade = blade.Unit
	local at
	P.ra, at = armAt(1, grip)
	P.la = armAt(-1, at - blade * SPREAD)
	P.blade = blade
	local y = (edge - blade * edge:Dot(blade)).Unit
	P.cabo = rotOf(P.ra):Inverse() * CFrame.fromMatrix(Vector3.zero, y:Cross(-blade), y, -blade) * CFrame.new(0, 0, 0.3)
	return P
end

-- P: torso (CFrame), head/ll/rl (rotacao no mundo), la/ra (no tronco), blade (direcao no tronco), liftL/liftR;
-- bladeL = direcao da adaga da mao esquerda, so nas animacoes delas
local function solve(P)
	local tr = rotOf(P.torso)
	local dl = legMotion(tr, P.ll, P.liftL or Vector3.zero, -1)
	local dr = legMotion(tr, P.rl, P.liftR or Vector3.zero, 1)
	local left, right = legPart(P.torso, "Left Leg", dl), legPart(P.torso, "Right Leg", dr)
	local ba = P.ra:VectorToObjectSpace(P.blade)
	local bl = P.bladeL and P.la:VectorToObjectSpace(P.bladeL)
	return {
		low = math.min(lowest(left), lowest(right)),
		left = left,
		right = right,
		motions = {
			Torso = P.torso,
			Head = tr:Inverse() * P.head,
			["Left Arm"] = P.la,
			["Right Arm"] = P.ra,
			["Left Leg"] = dl,
			["Right Leg"] = dr,
			Espada = P.cabo or CFrame.Angles(math.atan2(ba.Y, -ba.Z), 0, 0),
			Esquerda = bl and CFrame.Angles(math.atan2(bl.Y, -bl.Z), 0, 0),
		},
	}
end

local function newPose(name, cf, weight, parent)
	local p = Instance.new("Pose")
	p.Name, p.CFrame, p.Weight = name, cf, weight
	p.EasingStyle = Enum.PoseEasingStyle.Linear
	p.Parent = parent
	return p
end

-- Altura do corpo nas passadas: em vez de seguir o pe quadro a quadro, que da trancos na troca de perna, segue uma onda
-- com os mesmos altos e baixos (dois por ciclo). Devolve a altura de cada quadro.
local function wave(want, n)
	local a0, terms = 0, {}
	for i = 0, n - 1 do
		a0 += want[i] / n
	end
	for _, k in { 2, 4 } do
		local a, b = 0, 0
		for i = 0, n - 1 do
			a += want[i] * math.cos(2 * math.pi * k * i / n) * 2 / n
			b += want[i] * math.sin(2 * math.pi * k * i / n) * 2 / n
		end
		terms[k] = { a, b }
	end
	local out, over = {}, 0
	for i = 0, n do
		local y = a0
		for k, c in terms do
			local x = 2 * math.pi * k * i / n
			y += (c[1] * math.cos(x) + c[2] * math.sin(x)) * (if k == 4 then 0.5 else 1)
		end
		out[i] = y
		over = math.max(over, y - want[i])
	end
	for i = 0, n do
		out[i] -= over * 0.85 -- o pe de apoio fica no chao; a perna recolhe a diferenca
	end
	return out
end

-- def: length, loop, priority, fn(t) -> P, ground ("follow" | "clamp" | "dado": fn ja poe os pes no chao), air(t), attrs, so (partes que ela move),
-- liso (passada com altura em onda), fps
local function bake(name, def)
	local FPS = def.fps or FPS
	local n = math.floor(def.length * FPS + 0.5)
	local poses, shift = {}, {}
	for i = 0, n do
		local P = def.fn(if def.loop and i == n then 0 else i / FPS)
		local s = solve(P)
		poses[i] = P
		local need = GROUND - s.low
		shift[i] = if def.ground == "dado" then 0 elseif def.ground == "clamp" then math.max(0, need) else (need + P.torso.Y) * (1 - (P.firme or 0)) -- firme: aqui a pose ja poe os pes no chao
	end
	local smooth = {}
	for i = 0, n do
		local function at(k)
			return shift[if def.loop then k % n else math.clamp(k, 0, n)]
		end
		smooth[i] = math.max(at(i), (at(i - 1) + at(i) + at(i + 1)) / 3)
	end
	if def.liso then
		for i = 0, n do
			smooth[i] = shift[i] + (if def.air then def.air((i / n) % 1) else 0)
		end
		smooth = wave(smooth, n)
	end
	local ks = Instance.new("KeyframeSequence")
	ks.Name, ks.Loop, ks.Priority, ks.AuthoredHipHeight = name, def.loop, def.priority, 0
	local report = { low = math.huge, high = -math.huge }
	for i = 0, n do
		local P = poses[i]
		local air = if def.air and not def.liso then def.air((i / n) % 1) else 0
		P.torso = CFrame.new(0, smooth[i] + air, 0) * P.torso
		local s = solve(P)
		if def.liso then
			-- a perna que passaria do chao recolhe para dentro do quadril
			P.liftL = (P.liftL or Vector3.zero) + Vector3.new(0, math.max(0, GROUND - lowest(s.left)), 0)
			P.liftR = (P.liftR or Vector3.zero) + Vector3.new(0, math.max(0, GROUND - lowest(s.right)), 0)
			s = solve(P)
		end
		report.low, report.high = math.min(report.low, s.low - GROUND), math.max(report.high, s.low - GROUND)
		local kf = Instance.new("Keyframe")
		kf.Time = i / FPS
		local root = newPose("HumanoidRootPart", CFrame.identity, 0, kf)
		local function weight(name)
			return if def.so and not table.find(def.so, name) then 0 else 1
		end
		local torso = newPose("Torso", transform("Torso", s.motions.Torso), weight("Torso"), root)
		for _, limb in { "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
			local pose = newPose(limb, transform(limb, s.motions[limb]), weight(limb), torso)
			if limb == "Right Arm" then
				local weapon = newPose("Espada", transform("Espada", s.motions.Espada), if def.soEsquerda then 0 else 1, pose)
				if P.metade then -- a outra metade da tesoura gira no pino
					newPose("Metade", CFrame.Angles(-math.rad(P.metade), 0, 0), 1, weapon)
				end
			elseif limb == "Left Arm" and s.motions.Esquerda then
				newPose("Esquerda", transform("Esquerda", s.motions.Esquerda), 1, pose)
			end
		end
		kf.Parent = ks
	end
	for k, v in def.attrs or {} do
		ks:SetAttribute(k, v)
	end
	return ks, report
end

---------------------------------------------------------------- andar e correr

local V = Vector3.new
local TAU = 2 * math.pi

-- Fase 0 = pe toca o chao a frente. Devolve pitch e quanto a perna sobe.
local function leg(ph, amp, duty, lift)
	ph %= 1
	local a = math.rad(amp)
	if ph < duty then
		return math.deg(math.asin(math.sin(a) * (1 - 2 * ph / duty))), 0
	end
	local u = (ph - duty) / (1 - duty)
	local s = u * u * (3 - 2 * u)
	return -amp + 2 * amp * s - 12 * math.sin(math.pi * u) * (1 - u) + 9 * math.sin(math.pi * u) * u, lift * math.sin(math.pi * u)
end

-- Perna da corrida: chuta alto para tras, recolhe junto ao corpo e estica para a frente.
local KICK = { { 0, 0, 0 }, { 0.25, -30, 0.3 }, { 0.52, 40, 0.85 }, { 0.8, 100, 0.55 }, { 1, 84, 0 } }
local function kickLeg(ph, amp, duty)
	ph %= 1
	if ph < duty then
		return leg(ph, amp, duty, 0)
	end
	local u = (ph - duty) / (1 - duty)
	local i = 1
	while i < #KICK - 1 and KICK[i + 1][1] < u do
		i += 1
	end
	local function value(k, c)
		return KICK[k][c]
	end
	local function slope(k, c)
		if k == 1 or k == #KICK then
			return if c == 2 then -amp * 1.6 else 0
		end
		return (value(k + 1, c) - value(k - 1, c)) / (KICK[k + 1][1] - KICK[k - 1][1])
	end
	local h = KICK[i + 1][1] - KICK[i][1]
	local s = (u - KICK[i][1]) / h
	local s2, s3 = s * s, s * s * s
	local function at(c)
		return value(i, c) * (2 * s3 - 3 * s2 + 1) + slope(i, c) * h * (s3 - 2 * s2 + s) + value(i + 1, c) * (3 * s2 - 2 * s3) + slope(i + 1, c) * h * (s3 - s2)
	end
	return -amp + at(2) * amp / 42, math.max(0, at(3))
end

-- o: amp, duty, lift, lean, twist, armL, sword {arm, blade}, torsoYaw, legYaw, headYaw, roll, livre (sem a espada na mao),
-- cabo {grip, blade} (as duas maos no espadao; a lamina fica parada no mundo, sem seguir o tronco)
local function gait(o)
	-- de lado o tronco gira, mas a espada continua apontando para a direita
	local swordArm = ori(0, -(o.torsoYaw or 0) * 0.4, 0) * o.sword.arm
	local swordBlade = ori(0, -(o.torsoYaw or 0) * 0.85, 0) * o.sword.blade
	return function(t)
		local p = t / o.cycle
		local c, s2 = math.cos(TAU * p), math.cos(2 * TAU * (p - 0.1))
		local step = if o.kick then kickLeg else leg
		local lp, ll = step(p, o.amp, o.duty, o.lift)
		local rp, rl = step(p + 0.5, o.amp, o.duty, o.lift)
		local legYaw = ori(0, o.legYaw or 0, 0)
		local swing = math.cos(TAU * (p - 0.03))
		local armPitch = (o.swordSwing or 6) * swing
		local armRot = ori(armPitch, 0, 0)
		-- a inclinacao acompanha a direcao do movimento
		local lean = legYaw * ori(o.lean - 2.5 * s2, 0, 0) * legYaw:Inverse()
		local yaw = (o.torsoYaw or 0) - o.twist * c
		-- sem espada o braco direito balanca como o esquerdo, no outro tempo
		local free = o.livre and ori(0, 0, (o.armOut or 10) + (o.armFlare or 0) * math.max(0, -swing)) * ori(o.armL * swing + (o.armBase or 0), 0, 0)
		local P = {
			torso = lean * ori(0, yaw, 1.8 * math.sin(TAU * p)),
			head = lean:Lerp(CFrame.identity, 0.65) * ori(0, o.headYaw or 0, 0),
			la = ori(0, 0, -(o.armOut or 10) - (o.armFlare or 0) * math.max(0, swing)) * ori(-o.armL * swing + (o.armBase or 0), 0, 0),
			ra = free or armRot * armTo(swordArm, swordBlade),
			blade = if free then free * V(0, 0, -1) else armRot * swordBlade,
			ll = legYaw * ori(lp, 0, 0),
			rl = legYaw * ori(rp, 0, 0),
			liftL = V(0, ll, 0),
			liftR = V(0, rl, 0),
		}
		if o.cabo then
			local sway = ori(2.5 * s2, 3 * c, 0)
			hands(P, o.cabo.grip + V(0.05 * c, 0.06 * s2, 0), P.torso:VectorToObjectSpace(sway * o.cabo.blade), P.torso:VectorToObjectSpace(Vector3.yAxis))
		end
		return P
	end
end

local function gaitDef(o, fn)
	fn = fn or gait(o)
	-- velocidade em que o pe de apoio nao desliza
	local dir = ori(0, o.legYaw or 0, 0) * V(0, 0, -1)
	local function foot(t)
		return (solve(fn(t)).left * V(0, -1, 0)):Dot(dir)
	end
	local t0, t1 = o.cycle * o.duty * 0.15, o.cycle * o.duty * 0.85
	local speed = (foot(t0) - foot(t1)) / (t1 - t0)
	local mid = (o.duty + 0.5) / 2
	return {
		length = o.cycle,
		loop = true,
		priority = Enum.AnimationPriority.Movement,
		fn = fn,
		ground = "follow",
		air = o.air and function(p)
			return o.air * math.max(0, math.cos(TAU * 2 * (p - mid))) ^ 1.5
		end,
		attrs = { Velocidade = speed },
	}
end

local SIDE_SWORD = { arm = V(0.62, -0.78, 0.05), blade = V(0.86, 0.12, -0.5) }
-- na corrida a espada fica firme ao lado: compensa a inclinacao do tronco
local RUN_SWORD = { arm = V(0.7, -0.68, 0.2), blade = V(0.9, 0.22, -0.3) }

local function variant(base, extra)
	local o = table.clone(base)
	for k, v in extra do
		o[k] = v
	end
	return gaitDef(o)
end

local WALK = { cycle = 0.6, amp = 34, duty = 0.5, lift = 0.28, lean = -7, twist = 9, armL = 34, sword = SIDE_SWORD }
local RUN = { cycle = 0.7, kick = true, amp = 42, duty = 0.24, lift = 0, lean = -28, twist = 13, armL = 70, armBase = -14, armOut = 20, armFlare = 22, swordSwing = 4, sword = RUN_SWORD, air = 0.4 }

---------------------------------------------------------------- andar e correr de maos livres

-- Curva suave por chaves { u, valor }, com inclinacao dada nas pontas.
local function curve(keys, u, first, last)
	local n, i = #keys, 1
	while i < n - 1 and keys[i + 1][1] < u do
		i += 1
	end
	local function slope(k)
		if k == 1 then
			return first
		elseif k == n then
			return last
		end
		return (keys[k + 1][2] - keys[k - 1][2]) / (keys[k + 1][1] - keys[k - 1][1])
	end
	local a, b = keys[i], keys[i + 1]
	local h = b[1] - a[1]
	local s = (u - a[1]) / h
	local s2, s3 = s * s, s * s * s
	return a[2] * (2 * s3 - 3 * s2 + 1) + slope(i) * h * (s3 - 2 * s2 + s) + b[2] * (3 * s2 - 2 * s3) + slope(i + 1) * h * (s3 - s2)
end

-- o: cycle, duty, front e back (angulo do pe ao tocar e ao sair do chao), chute e joelho (sobra do balanco atras e na frente),
-- sobe (quanto a perna recolhe ao passar), cede (o corpo afunda no apoio), lean, twist, roll, peso (desvio para o pe de apoio),
-- braco e bracoBase (balanco), cruza (mao entra na frente do peito), abre, torsoYaw, legYaw, headYaw, air,
-- atraso (os bracos chegam depois do tronco). Com arma: espada {arm, blade} numa mao, ou cabo {grip, blade} no espadao; a lamina
-- afunda e sobe (sobe, em graus) um pouco depois do corpo e balanca de lado (giro), como algo que pesa
local function hang(x) -- demora nas pontas do balanco
	return x * (1.25 - 0.25 * x * x)
end
local function tip(blade, up, side) -- levanta a ponta `up` graus e a leva `side` graus para a esquerda
	blade = blade.Unit
	return ori(0, side, 0) * CFrame.fromAxisAngle(blade:Cross(Vector3.yAxis).Unit, math.rad(up)) * blade
end
-- Armas compridas: cada mao segura um ponto da arma, longe uma da outra. Medidas nos eixos do tronco; pontos nos eixos da arma.
-- o = { mao = ponto na palma direita, outra = ponto na esquerda, solta = 0 a 1 (1: a esquerda fica onde P.la a deixou),
-- abre = graus entre as duas metades da tesoura, corpo = { de, ate } trecho do cabo que nao pode atravessar o peito }
local LONG = PALM.Magnitude + 0.5
local PINO = V(0, 0.65, -2.15) -- onde as metades da tesoura se cruzam (igual ao modelo Atropos)
local function grasp(blade, edge, o) -- giro da arma e o vetor da palma direita ate a esquerda
	blade = blade.Unit
	local y = (edge - blade * edge:Dot(blade)).Unit
	local open = math.rad(o.abre or 0)
	local rot = CFrame.fromMatrix(Vector3.zero, y:Cross(-blade), y, -blade) * CFrame.Angles(open / 2, 0, 0)
	local other = PINO + CFrame.Angles(-open, 0, 0) * (o.outra - PINO)
	return rot, rot * (other - o.mao)
end
local function haft(P, grip, blade, edge, o)
	local rot, across = grasp(blade, edge, o)
	local both = 1 - (o.solta or 0)
	local function short(side, target) -- quanto falta para o braco alcancar
		local to = target - V(side, 0.5, 0)
		return to.Unit * math.max(0, to.Magnitude - LONG)
	end
	for _ = 1, 16 do
		grip -= short(1, grip) * 0.6 + short(-1, grip + across) * 0.6 * both
		if o.corpo then
			local push = 0
			for k = 0, 10 do
				local q = grip + rot * (V(0, 0, -(o.corpo[1] + (o.corpo[2] - o.corpo[1]) * k / 10)) - o.mao)
				if q.Z < 0.7 then
					push = math.max(push, math.min(q.Z + 0.68, (1.12 - math.abs(q.X)) * 2, (q.Y + 1.1) * 2, (2.15 - q.Y) * 2))
				end
			end
			grip -= V(0, 0, push * 0.6)
		end
	end
	-- ainda longe: a mao esquerda corre pelo cabo ate onde alcanca
	if both == 1 and not o.abre then
		for _ = 1, 24 do
			if short(-1, grip + across).Magnitude < 0.2 then
				break
			end
			across *= 0.97
		end
	end
	local before = missed
	local left = armAt(-1, grip + across)
	if both < 1 then
		missed = before -- a esquerda esta solta, ou a caminho
	end
	P.ra = armAt(1, grip)
	P.la = if both >= 1 then left elseif both <= 0 then P.la else P.la:Lerp(left, both)
	P.blade = blade.Unit
	P.cabo = rotOf(P.ra):Inverse() * rot * CFrame.new(V(0, 0, 0.1) - o.mao)
	P.metade = o.abre
	return P
end
-- Foice: center = meio do caminho entre as maos; tip = para onde a lamina curva aponta; slide = lugar da mao direita no cabo;
-- spread = distancia entre as maos
local SCYTHE = { 0.85, 1.95 }
local function scythe(P, center, blade, tip, slide, spread)
	slide, spread = slide or SCYTHE[1], spread or SCYTHE[2]
	return haft(P, center + blade.Unit * spread / 2, blade, -tip, { mao = V(0, 0, -slide), outra = V(0, 0, spread - slide), corpo = { -3, 1.8 } })
end

local function freeGait(o)
	local swingTime = 1 - o.duty
	local rate = -(o.front + o.back) / o.duty * swingTime -- a perna sai do chao na mesma velocidade em que vinha
	local function step(ph)
		ph %= 1
		if ph < o.duty then
			local u = ph / o.duty
			local a, b = math.sin(math.rad(o.front)), -math.sin(math.rad(o.back))
			return math.deg(math.asin(a + (b - a) * u)), o.cede * math.sin(math.pi * u)
		end
		local u = (ph - o.duty) / swingTime
		local pitch = curve({ { 0, -o.back }, { 0.2, -o.back - o.chute }, { 0.52, 4 }, { 0.8, o.front + o.joelho }, { 1, o.front } }, u, rate * 0.5, rate * 0.35)
		local lift = curve({ { 0, 0 }, { 0.22, o.sobe * 0.55 }, { 0.5, o.sobe }, { 0.8, o.sobe * 0.4 }, { 1, 0 } }, u, o.sobe * 2, -o.sobe)
		return pitch, math.max(0, lift)
	end
	local legs = ori(0, o.legYaw or 0, 0)
	return function(t)
		local p = t / o.cycle
		local lp, ll = step(p)
		local rp, rl = step(p + 0.5)
		local late = o.atraso or 0.07
		local trunk = math.cos(TAU * (p - 0.02)) -- o tronco gira primeiro
		local arms = hang(math.cos(TAU * (p - late))) -- positivo: braco direito na frente, junto da perna esquerda
		local support = math.cos(TAU * (p - o.duty / 2)) -- positivo: peso na perna esquerda
		local dip = math.cos(2 * TAU * (p - o.duty / 2 - 0.03)) -- afunda no meio de cada apoio
		local lean = legs * ori(o.lean - (o.aceno or 2.5) * dip, 0, 0) * legs:Inverse()
		local function arm(side, swing)
			return ori(0, side * o.cruza, side * (o.abre + 4 * math.max(0, -swing))) * ori(o.bracoBase + o.braco * swing + 3 * dip, 0, 0)
		end
		local right = arm(1, arms)
		local P = {
			torso = CFrame.new(legs * V(-o.peso * support, 0, 0)) * lean * ori(0, (o.torsoYaw or 0) + o.twist * trunk, o.roll * support),
			head = lean:Lerp(CFrame.identity, 0.75) * ori(2 * math.cos(2 * TAU * (p - o.duty / 2 - 0.1)), (o.headYaw or 0) + o.twist * 0.15 * arms, -o.roll * 0.3 * support),
			la = arm(-1, -arms),
			ra = right,
			blade = right * V(0, 0, -1),
			ll = legs * ori(lp, 0, 0),
			rl = legs * ori(rp, 0, 0),
			liftL = V(0, ll, 0),
			liftR = V(0, rl, 0),
		}
		local sink = math.cos(2 * TAU * (p - o.duty / 2 - 0.13)) -- a arma afunda depois do corpo
		local side = math.cos(TAU * (p - 0.12))
		if o.longa then -- postura propria da arma
			return o.longa(P, sink, side, arms)
		elseif o.cabo then
			local blade = tip(o.cabo.blade, -(o.sobe2 or 5) * sink, (o.giro or 7) * side)
			local k = o.solto or 1
			return hands(P, o.cabo.grip + V(0.09 * side, -0.1 * sink, 0.07 * side) * k, P.torso:VectorToObjectSpace(blade), P.torso:VectorToObjectSpace(ori(0, 0, 6 * side) * Vector3.yAxis))
		elseif o.espada then
			-- de lado o tronco gira, mas a espada continua apontando para a direita
			local yaw = o.torsoYaw or 0
			local swing = ori((o.balanco or 9) * arms - 3 * sink, 0, 2 * sink)
			P.ra = swing * armTo(ori(0, -yaw * 0.4, 0) * o.espada.arm, ori(0, -yaw * 0.85, 0) * o.espada.blade)
			P.blade = swing * tip(ori(0, -yaw * 0.85, 0) * o.espada.blade, -(o.sobe2 or 5) * sink, (o.giro or 5) * side)
		end
		return P
	end
end

local FREE_WALK = { cycle = 0.68, duty = 0.44, front = 36, back = 42, chute = 6, joelho = 8, sobe = 0.32, cede = 0.04, lean = -5, twist = 13, roll = 3.5, peso = 0.11, braco = 36, bracoBase = 7, cruza = 15, abre = 6 }
local FREE_RUN = { cycle = 0.6, duty = 0.23, front = 30, back = 48, chute = 22, joelho = 30, sobe = 0.75, cede = 0.16, lean = -17, aceno = 4, twist = 20, roll = 5, peso = 0.08, braco = 74, bracoBase = 20, cruza = 26, abre = 10, atraso = 0.06, air = 0.42 }

local function freeVariant(base, extra)
	local o = table.clone(base)
	for k, v in extra do
		o[k] = v
	end
	local def = gaitDef(o, freeGait(o))
	def.liso = true
	return def
end

-- Passada de maos livres, pelas poses de Richard Williams (fontes em docs/referencias.md): pisa, afunda logo depois, cruza as pernas,
-- sobe, e pisa de novo. Aqui a altura do corpo e escolhida e a perna se ajusta a ela, encolhendo para dentro do quadril no lugar do
-- joelho que o R6 nao tem; por isso o pe de apoio fica parado no chao.
-- o: cycle, duty (parte do ciclo com o pe no chao), pisa e larga (distancia do pe a frente e atras do quadril),
-- vai e alto (chaves do pe no ar: distancia e altura), coxa (o topo da perna avanca ao cruzar), encolhe (limite), junta (pes para o meio),
-- base, onda e fundo (altura do corpo, quanto balanca, e quando fica mais baixo), lean, aceno, twist, roll, peso, frente (corpo adiante),
-- bracoFrente, bracoTras, bracoBase, atraso, cruza, abre, ombro (o braco recolhe no lugar do cotovelo), torsoYaw, legYaw, headYaw,
-- folga (o ciclo pode ser este tanto mais lento que o chao)
local function strideGait(o)
	local swingTime = 1 - o.duty
	local rate = -(o.pisa + o.larga) / o.duty * swingTime -- o pe sai do chao na velocidade em que vinha
	local legs = ori(0, o.legYaw or 0, 0)
	local ahead, aside = legs * V(0, 0, -1), legs * V(1, 0, 0)
	local rest = CFrame.new(ahead * (o.frente or 0)) * legs * ori(o.lean, 0, 0) * legs:Inverse() * ori(0, o.torsoYaw or 0, 0)
	local function path(ph) -- distancia, altura, avanco da coxa
		ph %= 1
		if ph < o.duty then
			return o.pisa - (o.pisa + o.larga) * ph / o.duty, 0, 0
		end
		local u = (ph - o.duty) / swingTime
		return curve(o.vai, u, rate * 0.55, rate * 0.3), math.max(0, curve(o.alto, u, o.alto[2][2] * 2.5, -o.alto[#o.alto - 1][2] * 4)), o.coxa * math.sin(math.pi * u ^ 1.35) ^ 2
	end
	local function limb(torso, side, ph)
		local far, up, thigh = path(ph)
		local hip = torso * V(side * 0.5, -1, 0) + ahead * thigh
		local home = rest * V(side * 0.5, -1, 0)
		far += (home - hip):Dot(ahead)
		local out = (home - hip):Dot(aside) - side * o.junta
		local tall, pitch = hip.Y - GROUND - up, 0
		for _ = 1, 10 do -- o canto do pe toca antes do meio
			pitch = math.atan2(far, math.max(0.2, tall - 0.5 * math.abs(math.sin(pitch))))
		end
		local long = V(far, tall - 0.5 * math.abs(math.sin(pitch)), 0).Magnitude
		local rot = legs * CFrame.Angles(0, 0, math.atan2(out, long)) * CFrame.Angles(pitch, 0, 0)
		return rot, rot * V(0, math.clamp(2 - long, -0.14, o.encolhe), 0) + ahead * thigh
	end
	local function arm(side, swing)
		local fore, back = math.max(0, swing), math.max(0, -swing)
		local rot = ori(0, side * o.cruza * (0.35 + 0.65 * fore), side * (o.abre + 5 * back)) * ori(o.bracoBase + o.bracoFrente * fore - o.bracoTras * back, 0, 0)
		return CFrame.new(rot * V(0, o.ombro * swing * swing, 0)) * rot
	end
	return function(t)
		local p = t / o.cycle
		local trunk = math.cos(TAU * (p - 0.02)) -- positivo: perna esquerda e ombro direito na frente
		local arms = hang(math.cos(TAU * (p - o.atraso)))
		local support = math.cos(TAU * (p - o.duty / 2)) -- positivo: peso na perna esquerda
		local dip = math.cos(2 * TAU * (p - o.fundo)) -- 1 no ponto mais baixo
		local lean = legs * ori(o.lean - o.aceno * dip, 0, 0) * legs:Inverse()
		local at = ahead * (o.frente or 0) - aside * (o.peso * support) + V(0, o.base - o.onda * dip, 0)
		local torso = CFrame.new(at) * lean * ori(0, (o.torsoYaw or 0) + o.twist * trunk, o.roll * support)
		local ll, liftL = limb(torso, -1, p)
		local rl, liftR = limb(torso, 1, p + 0.5)
		local right = arm(1, arms)
		return {
			torso = torso,
			-- o olhar fica firme: a cabeca desfaz quase tudo e acena um pouco depois do corpo
			head = lean:Lerp(CFrame.identity, 0.72) * ori(-1.6 * math.cos(2 * TAU * (p - o.fundo - 0.07)), (o.headYaw or 0) + o.twist * 0.12 * trunk, 0),
			la = arm(-1, -arms),
			ra = right,
			blade = rotOf(right) * V(0, 0, -1),
			ll = ll,
			rl = rl,
			liftL = liftL,
			liftR = liftR,
		}
	end
end

local STRIDE_WALK = {
	cycle = 0.65, duty = 0.54, pisa = 1.12, larga = 1.36, folga = 1.08,
	vai = { { 0, -1.36 }, { 0.16, -1.42 }, { 0.5, -0.05 }, { 0.82, 1.14 }, { 1, 1.12 } },
	alto = { { 0, 0 }, { 0.24, 0.24 }, { 0.52, 0.2 }, { 0.8, 0.14 }, { 1, 0 } },
	coxa = 0.2, encolhe = 0.7, junta = 0.05,
	base = -0.13, onda = 0.1, fundo = 0.1, lean = -4, aceno = 1.2, twist = 8, roll = 1.6, peso = 0.09,
	bracoFrente = 30, bracoTras = 27, bracoBase = 3, atraso = 0.07, cruza = 14, abre = 5, ombro = 0.05,
}
local STRIDE_RUN = {
	cycle = 29 / 60, duty = 0.27, pisa = 0.85, larga = 1.5,
	vai = { { 0, -1.5 }, { 0.15, -1.72 }, { 0.5, -0.1 }, { 0.78, 1.12 }, { 1, 0.85 } },
	alto = { { 0, 0 }, { 0.2, 0.5 }, { 0.48, 0.62 }, { 0.78, 0.42 }, { 1, 0 } },
	coxa = 0.34, encolhe = 0.85, junta = 0.06,
	base = -0.27, onda = 0.17, fundo = 0.12, lean = -15, aceno = 2.5, twist = 13, roll = 2.2, peso = 0.06, frente = 0.12,
	bracoFrente = 52, bracoTras = 56, bracoBase = 4, atraso = 0.045, cruza = 30, abre = 9, ombro = 0.2,
}
local function strideVariant(base, extra)
	local o = table.clone(base)
	for k, v in extra do
		o[k] = v
	end
	local def = gaitDef(o, strideGait(o))
	def.ground, def.fps = "dado", 60
	def.attrs.Velocidade *= o.folga or 1
	return def
end

---------------------------------------------------------------- golpes e dash

-- Interpola chaves { t=, tp=, ty=, tr=, off=, arm=, blade=, la=, ll=, rl=, hy= } com curvas suaves.
local function keyed(keys)
	local function interp(get, t)
		local n = #keys
		if t <= keys[1].t then
			return get(keys[1])
		elseif t >= keys[n].t then
			return get(keys[n])
		end
		local i = 1
		while keys[i + 1].t < t do
			i += 1
		end
		local a, b = keys[i], keys[i + 1]
		local h = b.t - a.t
		local function slope(k)
			if k == 1 or k == n then
				return get(keys[1]) * 0
			end
			return (get(keys[k + 1]) - get(keys[k - 1])) / (keys[k + 1].t - keys[k - 1].t)
		end
		local u = (t - a.t) / h
		local u2, u3 = u * u, u * u * u
		return get(a) * (2 * u3 - 3 * u2 + 1) + slope(i) * (h * (u3 - 2 * u2 + u)) + get(b) * (3 * u2 - 2 * u3) + slope(i + 1) * (h * (u3 - u2))
	end
	return function(t)
		local function vec(k, default)
			return interp(function(key)
				return key[k] or default
			end, t)
		end
		local tor, arm, blade = vec("torso"), vec("arm", V(0, -1, 0)).Unit, vec("blade").Unit
		local bladeL = if keys[1].armL then vec("bladeL").Unit else nil
		local la, ll, rl, hd = vec("la", V(0, 0, 0)), vec("ll"), vec("rl"), vec("head", V(0, 0, 0))
		local function e(v)
			return ori(v.X, v.Y, v.Z)
		end
		local P = {
			torso = CFrame.new(vec("off", V(0, 0, 0))) * e(tor),
			head = e(hd),
			la = if bladeL then armTo(vec("armL").Unit, bladeL) else ori(0, la.Y, la.Z) * ori(la.X, 0, 0),
			ra = armTo(arm, blade),
			blade = blade,
			bladeL = bladeL,
			ll = e(ll),
			rl = e(rl),
		}
		if keys[1].mao then
			local extra = vec("extra")
			return (keys[1].assenta or haft)(P, vec("grip"), blade, vec("edge"), { mao = vec("mao"), outra = vec("outra"), abre = keys[1].tesoura and math.max(0, extra.X), solta = math.clamp(extra.Y, 0, 1), corpo = keys[1].corpo, fundo = extra.Z })
		end
		return if keys[1].grip then hands(P, vec("grip"), blade, vec("edge")) else P
	end
end

local function action(keys, cutStart, cutEnd, ground)
	return {
		length = keys[#keys].t,
		loop = false,
		priority = Enum.AnimationPriority.Action,
		fn = keyed(keys),
		ground = ground or "follow",
		attrs = { CorteInicio = cutStart or 0, CorteFim = cutEnd or 0 },
	}
end

-- torso/head/ll/rl = V(pitch, yaw, roll); la = V(pitch, yaw, abre com valor negativo)
local G1 = {
	{ t = 0, torso = V(-4, -40, 0), arm = V(0.8, -0.35, 0.5), blade = V(0.8, 0.3, 0.5), la = V(25, 0, -20), ll = V(18, 10, 0), rl = V(-20, -25, 0) },
	{ t = 0.1, torso = V(-3, -68, 4), arm = V(0.8, 0, 0.6), blade = V(0.4, 0.3, 0.87), la = V(50, 0, -25), ll = V(28, 5, 0), rl = V(-30, -35, 0) },
	{ t = 0.17, torso = V(-12, -5, 0), arm = V(0.6, -0.1, -0.8), blade = V(0.95, 0, -0.3), la = V(0, 0, -40), ll = V(30, 5, 0), rl = V(-34, -30, 0) },
	{ t = 0.23, torso = V(-15, 42, -4), arm = V(-0.1, -0.15, -0.98), blade = V(-0.4, -0.05, -0.9), la = V(-35, 0, -45), ll = V(32, 10, 0), rl = V(-38, -20, 0) },
	{ t = 0.3, torso = V(-14, 66, -5), arm = V(-0.6, -0.2, -0.77), blade = V(-0.97, -0.05, 0.2), la = V(-50, 0, -40), ll = V(33, 15, 0), rl = V(-40, -15, 0) },
	{ t = 0.44, torso = V(-11, 70, -4), arm = V(-0.65, -0.28, -0.7), blade = V(-0.93, -0.1, 0.35), la = V(-45, 0, -35), ll = V(30, 15, 0), rl = V(-36, -15, 0) },
}
local G2 = {
	{ t = 0, torso = V(-11, 68, -4), arm = V(-0.65, -0.25, -0.7), blade = V(-0.93, -0.1, 0.35), la = V(-45, 0, -35), ll = V(28, 15, 0), rl = V(-32, -15, 0) },
	{ t = 0.08, torso = V(-8, 76, 0), arm = V(-0.7, -0.05, -0.7), blade = V(-0.75, 0.1, 0.65), la = V(-50, 0, -30), ll = V(10, 15, 0), rl = V(-8, -5, 0) },
	{ t = 0.15, torso = V(-12, 20, 4), arm = V(-0.1, 0, -1), blade = V(-0.85, 0.05, -0.5), la = V(-10, 0, -40), ll = V(-20, 20, 0), rl = V(24, -5, 0) },
	{ t = 0.21, torso = V(-14, -28, 5), arm = V(0.5, 0, -0.85), blade = V(0.5, 0.05, -0.87), la = V(35, 0, -35), ll = V(-34, 25, 0), rl = V(32, -8, 0) },
	{ t = 0.28, torso = V(-10, -58, 6), arm = V(0.9, 0.05, -0.3), blade = V(0.95, 0.15, 0.4), la = V(55, 0, -25), ll = V(-38, 25, 0), rl = V(34, -12, 0) },
	{ t = 0.42, torso = V(-8, -62, 5), arm = V(0.93, -0.05, 0), blade = V(0.8, 0.2, 0.6), la = V(50, 0, -22), ll = V(-34, 25, 0), rl = V(30, -12, 0) },
}
local G3 = {
	{ t = 0, torso = V(-8, -60, 5), arm = V(0.9, -0.25, 0.1), blade = V(0.8, 0.1, 0.6), la = V(50, 0, -22), ll = V(-30, 25, 0), rl = V(28, -12, 0) },
	{ t = 0.1, torso = V(-22, -62, 10), arm = V(0.65, -0.72, 0.3), blade = V(0.45, -0.45, 0.77), la = V(60, 0, -25), ll = V(16, 10, 0), rl = V(-14, -30, 0) },
	{ t = 0.17, torso = V(-14, -8, 4), arm = V(0.35, -0.6, -0.75), blade = V(0.6, -0.6, -0.55), la = V(10, 0, -45), ll = V(32, 5, 0), rl = V(-34, -30, 0) },
	{ t = 0.23, torso = V(2, 34, -5), arm = V(-0.05, 0.35, -0.94), blade = V(-0.25, 0.75, -0.6), la = V(-35, 0, -45), ll = V(30, 8, 0), rl = V(-38, -20, 0) },
	{ t = 0.3, torso = V(8, 52, -8), arm = V(-0.35, 0.85, -0.4), blade = V(-0.65, 0.5, 0.57), la = V(-50, 0, -40), ll = V(26, 12, 0), rl = V(-34, -15, 0) },
	{ t = 0.44, torso = V(7, 48, -7), arm = V(-0.3, 0.9, -0.3), blade = V(-0.5, 0.45, 0.74), la = V(-45, 0, -35), ll = V(24, 12, 0), rl = V(-30, -15, 0) },
}
local G4 = {
	{ t = 0, torso = V(6, 40, -6), arm = V(-0.2, 0.92, -0.3), blade = V(-0.3, 0.5, 0.8), la = V(-35, 0, -35), ll = V(22, 10, 0), rl = V(-26, -15, 0) },
	{ t = 0.14, torso = V(16, -18, 4), off = V(0, 0.7, 0), arm = V(0.3, 0.95, 0.15), blade = V(0.1, 0.25, 0.96), la = V(120, 0, -20), ll = V(-15, 5, 0), rl = V(-35, -10, 0) },
	{ t = 0.22, torso = V(-10, 0, 0), off = V(0, 0.5, 0), arm = V(0.2, 0.55, -0.8), blade = V(0.05, 0.8, -0.6), la = V(60, 0, -35), ll = V(25, 5, 0), rl = V(-35, -15, 0) },
	{ t = 0.28, torso = V(-34, 14, 0), arm = V(0.1, -0.3, -0.95), blade = V(0, -0.1, -1), la = V(-20, 0, -45), ll = V(44, 5, 0), rl = V(-46, -18, 0) },
	{ t = 0.34, torso = V(-42, 20, 0), arm = V(0, -0.72, -0.7), blade = V(-0.05, -0.3, -0.95), la = V(-60, 0, -40), ll = V(48, 5, 0), rl = V(-50, -18, 0) },
	{ t = 0.5, torso = V(-38, 18, 0), arm = V(0, -0.75, -0.66), blade = V(-0.05, -0.3, -0.95), la = V(-55, 0, -38), ll = V(46, 5, 0), rl = V(-48, -18, 0) },
	{ t = 0.68, torso = V(-10, -8, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(0, 0, -12), ll = V(14, 5, 0), rl = V(-16, -14, 0) },
}

local REST = { arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade }
local function dash(peak, endLL, endRL)
	local mid = table.clone(peak)
	peak.t, mid.t = 0.07, 0.25
	return action({
		{ t = 0, torso = peak.torso * 0.25, arm = REST.arm, blade = REST.blade, la = V(0, 0, -15), ll = peak.ll * 0.4, rl = peak.rl * 0.4 },
		peak,
		mid,
		{ t = 0.4, torso = peak.torso * 0.15, arm = REST.arm, blade = REST.blade, la = V(0, 0, -12), ll = endLL or V(20, 0, 0), rl = endRL or V(-22, 0, 0) },
	}, 0, 0, "clamp")
end

-- Mergulho: corpo quase na horizontal. armW/bladeW sao direcoes no mundo no pico e na saida.
local function dive(o)
	local function side(torso, armW, bladeW)
		local r = ori(torso.X, torso.Y, torso.Z)
		return r:VectorToObjectSpace(armW).Unit, r:VectorToObjectSpace(bladeW).Unit
	end
	local a1, b1 = side(o.torso, o.arm, o.blade)
	local a2, b2 = side(o.out, o.armOut, o.bladeOut)
	local low = V(0, o.low or -0.9, 0)
	local peak = { t = 0.06, torso = o.torso, head = o.head, off = low, arm = a1, blade = b1, la = o.la, ll = o.ll, rl = o.rl }
	local hold = table.clone(peak)
	hold.t = 0.2
	return action({
		{ t = 0, torso = o.torso * 0.45, head = o.head * 0.5, off = low * 0.4, arm = a1, blade = b1, la = o.la * 0.6, ll = o.ll * 0.5, rl = o.rl * 0.5 },
		peak,
		hold,
		{ t = 0.34, torso = o.out, head = V(-4, 0, 0), off = V(0, -0.25, 0), arm = a2, blade = b2, la = o.laOut, ll = o.llOut, rl = o.rlOut },
		{ t = 0.46, torso = V(-16, 0, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(-10, 0, -20), ll = V(22, 0, 0), rl = V(-26, 0, 0) },
	}, 0, 0, "clamp")
end

-- Arrancada: impulso, uma pose aberta segurada, apoio do pe da frente e a outra perna passa a frente.
-- lead = "ll" ou "rl" (perna lancada primeiro). Cada chave: { t, inclinacao, altura, perna da frente, perna de tras, braco esquerdo, braco da espada, lamina }
local function stride(lead, yaw, rows)
	local trail = if lead == "ll" then "rl" else "ll"
	local keys = {}
	for i, r in rows do
		local torso = V(r[2], yaw * math.clamp(-r[2] / 46, 0, 1), 0)
		local inv = ori(torso.X, torso.Y, torso.Z)
		keys[i] = {
			t = r[1], torso = torso, head = V(r[2] * 0.25, 0, 0), off = V(0, r[3], 0),
			[lead] = V(r[4], 0, 0), [trail] = V(r[5], 0, 0), la = r[6],
			arm = inv:VectorToObjectSpace(r[7]).Unit, blade = inv:VectorToObjectSpace(r[8]).Unit,
		}
	end
	return action(keys, 0, 0, "clamp")
end

-- Reacoes de quem apanha (sem espada).
-- Cada chave: { t, tronco, deslocamento, cabeca, bracoE, bracoD, pernaE, pernaD }; bracos = V(pitch, 0, abertura)
local function react(rows)
	local keys = {}
	for i, r in rows do
		local right = ori(0, 0, r[6].Z) * ori(r[6].X, 0, 0)
		keys[i] = {
			t = r[1], torso = r[2], off = r[3], head = r[4], la = V(r[5].X, 0, -r[5].Z),
			arm = right * V(0, -1, 0), blade = right * V(0, 0, -1), ll = r[7], rl = r[8],
		}
	end
	return action(keys, 0, 0, "clamp")
end
local ZERO = V(0, 0, 0)
local BASE_L, BASE_R = V(12, 8, -3), V(-13, -14, 4)

-- corte lateral: o corpo torce no sentido da lamina. s = 1 torce para a direita do boneco
local function hurtSide(s)
	local front, back = V(34, 0, 0), V(-30, 0, 0)
	return react({
		{ 0, V(12, -22 * s, -5 * s), ZERO, V(16, -40 * s, 0), V(30, 0, 30), V(30, 0, 30), BASE_L, BASE_R },
		{ 0.07, V(26, -46 * s, -13 * s), V(0, -0.1, 0), V(30, -72 * s, -10 * s), V(if s > 0 then 78 else -20, 0, 58), V(if s > 0 then -20 else 78, 0, 58), if s > 0 then front else back, if s > 0 then back else front },
		{ 0.2, V(14, -34 * s, -7 * s), V(0, -0.12, 0), V(4, -38 * s, 0), V(46, 0, 34), V(46, 0, 34), if s > 0 then V(26, 0, 0) else V(-26, 0, 0), if s > 0 then V(-26, 0, 0) else V(26, 0, 0) },
		{ 0.44, V(-4, 0, 0), ZERO, V(0, 0, 0), V(8, 0, 12), V(8, 0, 12), BASE_L, BASE_R },
	})
end

local HURT_UP = {
	{ 0, V(16, 8, 0), ZERO, V(26, 0, 0), V(40, 0, 25), V(40, 0, 25), BASE_L, BASE_R },
	{ 0.08, V(38, 14, 5), V(0, 0.45, 0), V(66, 6, 0), V(112, 0, 42), V(96, 0, 50), V(38, 0, -6), V(14, 0, 8) },
	{ 0.2, V(24, 10, 3), V(0, 0.15, 0), V(34, 4, 0), V(80, 0, 40), V(66, 0, 44), V(30, 0, -4), V(-14, 0, 6) },
	{ 0.46, V(-4, 0, 0), ZERO, V(0, 0, 0), V(8, 0, 12), V(8, 0, 12), BASE_L, BASE_R },
}
-- queda: voa de costas, bate no chao (0.42), fica caido, senta, apoia um joelho e levanta cambaleando
local FALL = {
	{ 0, V(22, 0, 0), ZERO, V(10, 0, 0), V(50, 0, 25), V(50, 0, 25), V(30, 0, 0), V(6, 0, 0) },
	{ 0.1, V(50, 6, 0), V(0, -0.1, 0), V(24, 0, 0), V(104, 0, 20), V(92, 0, 26), V(84, 0, -4), V(58, 0, 4) },
	{ 0.28, V(80, 8, 4), V(0, -0.9, 0), V(56, 0, 0), V(120, 0, 30), V(104, 0, 38), V(112, 0, -8), V(86, 0, 8) },
	{ 0.42, V(90, 4, 0), V(0, -2.5, 0), V(98, 0, 0), V(20, 0, 80), V(14, 0, 88), V(104, 0, -10), V(92, 0, 10) },
	{ 0.52, V(84, 3, 0), V(0, -2.15, 0), V(74, 0, 0), V(30, 0, 62), V(22, 0, 70), V(112, 0, -10), V(98, 0, 10) },
	{ 0.66, V(90, 3, 0), V(0, -2.5, 0), V(90, 0, 0), V(4, 0, 74), V(4, 0, 80), V(90, 0, -9), V(90, 0, 10) },
	{ 1.12, V(90, 3, 0), V(0, -2.5, 0), V(88, 0, 0), V(4, 0, 72), V(4, 0, 78), V(90, 0, -9), V(90, 0, 10) },
	{ 1.32, V(74, 10, 6), V(0, -2.3, 0), V(38, 10, 0), V(-20, 0, 50), V(-34, 0, 40), V(96, 0, -8), V(88, 0, 10) },
	{ 1.58, V(34, 16, 4), V(0, -1.85, 0), V(-6, 8, 0), V(-44, 0, 26), V(-54, 0, 28), V(94, 0, -6), V(80, 0, 8) },
	-- a perna direita passa por fora: reta para baixo ela levantaria o corpo
	{ 1.69, V(18, 16, 4), V(0, -1.75, 0), V(-14, 6, 0), V(-16, 0, 28), V(-50, 0, 34), V(94, 0, -6), V(60, 0, 62) },
	{ 1.81, V(-6, 14, 4), V(0, -1.45, 0), V(-22, 2, 0), V(24, 0, 20), V(-20, 0, 34), V(90, 0, -4), V(0, 0, 84) },
	{ 1.94, V(-28, 11, 3), V(0, -1.15, 0), V(-28, 0, 2), V(52, 0, 10), V(8, 0, 24), V(80, 0, 0), V(-50, 0, 52) },
	{ 2.16, V(-40, 4, 3), V(0, -0.95, 0), V(-30, 0, 4), V(64, 0, 6), V(18, 0, 16), V(68, 0, 0), V(-58, 0, 0) },
	{ 2.46, V(-20, -10, -6), V(0, -0.25, 0), V(-22, -6, -4), V(26, 0, 16), V(22, 0, 20), V(30, 4, 0), V(-32, -8, 0) },
	{ 2.7, V(7, 9, 5), ZERO, V(4, 6, 4), V(-12, 0, 26), V(26, 0, 24), V(-16, 6, 0), V(16, -8, 0) },
	{ 2.95, V(-4, 0, 0), ZERO, V(0, 0, 0), V(8, 0, 12), V(8, 0, 12), BASE_L, BASE_R },
}
-- mortal para tras, no comeco do voo do golpe mais forte
local FLIP = {
	{ 0, V(40, 0, 0), ZERO, V(20, 0, 0), V(96, 0, 24), V(84, 0, 30), V(70, 0, 0), V(48, 0, 0) },
	{ 0.16, V(130, 14, 8), ZERO, V(150, 0, 0), V(130, 0, 46), V(70, 0, 60), V(150, 0, -6), V(104, 0, 6) },
	{ 0.34, V(270, 24, -8), ZERO, V(280, 0, 0), V(60, 0, 70), V(130, 0, 44), V(318, 0, -8), V(276, 0, 10) },
	{ 0.56, V(440, 8, 0), ZERO, V(420, 0, 0), V(118, 0, 34), V(100, 0, 42), V(468, 0, -8), V(440, 0, 8) },
}

-- Ataques do boneco: recuo bem visivel (aviso) e depois o golpe. Os tempos de acerto ficam em Combate.
local PUNCH_R = {
	{ 0, V(-4, 0, 0), ZERO, ZERO, V(30, 0, 15), V(30, 0, 15), BASE_L, BASE_R },
	{ 0.2, V(6, -58, 4), V(0, -0.15, 0), V(0, -8, 0), V(72, 0, 10), V(-58, 0, 22), V(18, 0, 0), V(-26, -20, 0) },
	{ 0.28, V(8, -62, 5), V(0, -0.18, 0), V(0, -8, 0), V(74, 0, 10), V(-64, 0, 22), V(18, 0, 0), V(-26, -20, 0) },
	{ 0.34, V(-20, 26, -3), V(0, -0.2, 0), V(-4, 0, 0), V(-30, 0, 26), V(104, 0, 3), V(36, 5, 0), V(-38, -10, 0) },
	{ 0.44, V(-18, 30, -3), V(0, -0.18, 0), V(-4, 0, 0), V(-34, 0, 26), V(100, 0, 3), V(34, 5, 0), V(-36, -10, 0) },
	{ 0.68, V(-4, 0, 0), ZERO, ZERO, V(8, 0, 12), V(8, 0, 12), BASE_L, BASE_R },
}
local PUNCH_L = {
	{ 0, V(-10, 20, 0), ZERO, ZERO, V(30, 0, 15), V(40, 0, 15), BASE_L, BASE_R },
	{ 0.18, V(4, 56, -4), V(0, -0.15, 0), V(0, 8, 0), V(-58, 0, 22), V(72, 0, 10), V(-20, 15, 0), V(18, 0, 0) },
	{ 0.25, V(6, 60, -5), V(0, -0.18, 0), V(0, 8, 0), V(-64, 0, 22), V(74, 0, 10), V(-20, 15, 0), V(18, 0, 0) },
	{ 0.31, V(-20, -26, 3), V(0, -0.2, 0), V(-4, 0, 0), V(104, 0, 3), V(-30, 0, 26), V(-38, 10, 0), V(36, -5, 0) },
	{ 0.41, V(-18, -30, 3), V(0, -0.18, 0), V(-4, 0, 0), V(100, 0, 3), V(-34, 0, 26), V(-36, 10, 0), V(34, -5, 0) },
	{ 0.66, V(-4, 0, 0), ZERO, ZERO, V(8, 0, 12), V(8, 0, 12), BASE_L, BASE_R },
}
local SMASH = {
	{ 0, V(-4, 0, 0), ZERO, ZERO, V(20, 0, 12), V(20, 0, 12), BASE_L, BASE_R },
	{ 0.3, V(18, 0, 0), ZERO, V(8, 0, 0), V(166, 0, 8), V(166, 0, 8), V(-4, 8, 0), V(-28, -10, 0) },
	{ 0.54, V(26, 0, 0), ZERO, V(10, 0, 0), V(178, 0, 6), V(178, 0, 6), V(4, 8, 0), V(-32, -10, 0) },
	{ 0.62, V(-46, 0, 0), V(0, -0.5, 0), V(-14, 0, 0), V(70, 0, 4), V(70, 0, 4), V(50, 5, 0), V(-52, -10, 0) },
	{ 0.8, V(-42, 0, 0), V(0, -0.45, 0), V(-10, 0, 0), V(62, 0, 5), V(62, 0, 5), V(47, 5, 0), V(-49, -10, 0) },
	{ 1.1, V(-4, 0, 0), ZERO, ZERO, V(8, 0, 12), V(8, 0, 12), BASE_L, BASE_R },
}

-- Eclipse (skill do Z): ergue a espada, recolhe carregando e solta para a frente em 0.8 s.
local function aim(torso, arm, blade)
	local r = ori(torso.X, torso.Y, torso.Z)
	return r:VectorToObjectSpace(arm).Unit, r:VectorToObjectSpace(blade).Unit
end
local THRUST, FOLLOW = V(-28, 34, -4), V(-24, 30, -3)
local armT, bladeT = aim(THRUST, V(0.05, 0.02, -1), V(0, 0.03, -1))
local armF, bladeF = aim(FOLLOW, V(0.08, 0.1, -1), V(0, 0.08, -1))
local DRAWN = V(-18, -62, 6)
local armD, bladeD = aim(DRAWN, V(0.45, -0.3, 0.85), V(0.5, 0.12, 0.86))
local ECLIPSE = {
	{ t = 0, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
	{ t = 0.16, torso = V(4, -8, 0), head = V(4, 0, 0), arm = V(0.12, 0.72, -0.68), blade = V(0, 1, -0.08), la = V(112, 0, -6), ll = V(17, 8, 0), rl = V(-19, -20, 0) },
	{ t = 0.34, torso = V(7, -8, 0), head = V(8, 0, 0), arm = V(0.12, 0.8, -0.58), blade = V(0, 1, 0), la = V(122, 0, -6), ll = V(18, 8, 0), rl = V(-20, -20, 0) },
	{ t = 0.52, torso = DRAWN, head = V(-6, 0, 0), arm = armD, blade = bladeD, la = V(78, 0, -14), ll = V(46, 10, 0), rl = V(-46, -30, 0) },
	{ t = 0.73, torso = V(-20, -68, 7), head = V(-8, 0, 0), arm = armD, blade = bladeD, la = V(84, 0, -14), ll = V(50, 10, 0), rl = V(-48, -30, 0) },
	{ t = 0.8, torso = THRUST, head = V(-8, 0, 0), arm = armT, blade = bladeT, la = V(-52, 0, -46), ll = V(54, 5, 0), rl = V(-54, -20, 0) },
	{ t = 0.9, torso = FOLLOW, head = V(-6, 0, 0), arm = armF, blade = bladeF, la = V(-62, 0, -42), ll = V(50, 5, 0), rl = V(-51, -20, 0) },
	{ t = 1.22, torso = FOLLOW, head = V(-6, 0, 0), arm = armF, blade = bladeF, la = V(-56, 0, -38), ll = V(48, 5, 0), rl = V(-49, -20, 0) },
	{ t = 1.55, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
}

-- Vortice (skill do X): agacha torcendo para tras, gira uma volta inteira com a espada aberta e solta em 0.6 s.
local OPEN_ARM, OPEN_BLADE = V(0.96, -0.12, -0.25), V(0.96, 0.02, -0.28)
local VORTICE = {
	{ t = 0, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
	{ t = 0.2, torso = V(-16, -64, 6), head = V(4, 30, 0), arm = V(0.72, -0.4, 0.57), blade = V(0.6, 0.1, 0.8), la = V(70, 0, -18), ll = V(46, 10, 0), rl = V(-44, -25, 0) },
	{ t = 0.46, torso = V(-22, -82, 8), head = V(6, 38, 0), arm = V(0.7, -0.32, 0.64), blade = V(0.5, 0.15, 0.85), la = V(82, 0, -18), ll = V(54, 10, 0), rl = V(-50, -25, 0) },
	{ t = 0.55, torso = V(-10, 10, -4), off = V(0, 0.35, 0), head = V(0, 0, 0), arm = OPEN_ARM, blade = OPEN_BLADE, la = V(10, 0, -75), ll = V(26, 5, 0), rl = V(-30, -20, 0) },
	{ t = 0.63, torso = V(-8, 130, -5), off = V(0, 0.5, 0), arm = OPEN_ARM, blade = OPEN_BLADE, la = V(0, 0, -82), ll = V(20, 5, -6), rl = V(-26, -10, 8) },
	{ t = 0.71, torso = V(-10, 250, -5), off = V(0, 0.35, 0), arm = OPEN_ARM, blade = OPEN_BLADE, la = V(0, 0, -80), ll = V(26, 5, -4), rl = V(-30, -10, 6) },
	{ t = 0.82, torso = V(-20, 372, -4), head = V(6, -10, 0), arm = V(0.5, -0.42, -0.76), blade = V(0.35, -0.1, -0.93), la = V(-44, 0, -58), ll = V(52, 8, 0), rl = V(-52, -22, 0) },
	{ t = 1.05, torso = V(-18, 378, -3), head = V(6, -14, 0), arm = V(0.46, -0.48, -0.75), blade = V(0.3, -0.14, -0.94), la = V(-40, 0, -50), ll = V(49, 8, 0), rl = V(-49, -22, 0) },
	{ t = 1.35, torso = V(-4, 344, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
}

-- RuinaRaio = abertura da skill do C: ergue a espada e bate no chao em 0.32 s, de onde sai o raio.
-- Ruina = a cena, se o raio pegar alguem: segura a espada no chao enquanto a descarga corre, ergue diante do
-- rosto (1.4), explode em energia (2.2), leva a lamina para tras (3.6 a 4.24) e desce o golpe em 4.4 s.
-- Os tempos batem com Cena, EfeitosRuina e Combate.
local SLAM = V(-46, 12, 0)
local armS, bladeS = aim(SLAM, V(0.08, -0.42, -0.9), V(0, -0.1, -1))
local STAB = V(-38, 10, 0)
local armR, bladeR = aim(STAB, V(0.12, -0.62, -0.78), V(0, -0.5, -0.87)) -- a ponta encosta no chao
local function planted(t, extra)
	return { t = t, torso = V(-38 - extra, 10, 0), head = V(24, 0, 0), arm = armR, blade = bladeR, la = V(-46, 0, -42), ll = V(52, 5, 0), rl = V(-52, -18, 0) }
end
local RUINA_RAIO = {
	{ t = 0, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
	{ t = 0.17, torso = V(14, -26, 5), head = V(-8, 12, 0), arm = V(0.34, 0.9, 0.2), blade = V(0.06, 0.75, 0.66), la = V(96, 0, -12), ll = V(30, 8, 0), rl = V(-34, -24, 0) },
	{ t = 0.25, torso = V(-8, -4, 0), head = V(-4, 0, 0), arm = V(0.16, 0.45, -0.88), blade = V(0.02, 0.7, -0.71), la = V(36, 0, -30), ll = V(42, 5, 0), rl = V(-44, -20, 0) },
	planted(0.32, 0),
	planted(0.42, 4),
	planted(1.6, 1),
	{ t = 2, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
}
local RUINA = {
	planted(0, 1),
	planted(0.1, 7), -- empurra a espada: sai a descarga
	planted(0.75, 3),
	{ t = 1.45, torso = V(3, -10, 0), head = V(-4, 6, 0), arm = V(0.28, 0.2, -0.94), blade = V(0.04, 1, -0.06), la = V(98, 0, 4), ll = V(13, 14, -8), rl = V(-13, -22, 8) },
	{ t = 2.05, torso = V(0, -12, 0), head = V(-8, 8, 0), arm = V(0.28, 0.14, -0.95), blade = V(0.04, 1, -0.04), la = V(95, 0, 4), ll = V(15, 14, -8), rl = V(-15, -22, 8) },
	{ t = 2.24, torso = V(14, 4, 0), head = V(20, 0, 0), arm = V(0.35, 0.93, -0.05), blade = V(0.06, 1, 0.02), la = V(-24, 0, -62), ll = V(22, 18, -12), rl = V(-24, -22, 12) },
	{ t = 3.4, torso = V(17, 4, 0), head = V(24, 0, 0), arm = V(0.34, 0.95, 0), blade = V(0.05, 1, 0.06), la = V(-32, 0, -68), ll = V(25, 18, -12), rl = V(-27, -22, 12) },
	{ t = 3.7, torso = V(10, -26, 6), head = V(-6, 10, 0), arm = V(0.34, 0.9, 0.3), blade = V(0.06, 0.82, 0.57), la = V(104, 0, -8), ll = V(38, 8, 0), rl = V(-40, -28, 0) },
	{ t = 4.24, torso = V(18, -34, 8), head = V(-10, 14, 0), arm = V(0.36, 0.86, 0.42), blade = V(0.08, 0.68, 0.73), la = V(118, 0, -8), ll = V(44, 8, 0), rl = V(-48, -28, 0) },
	{ t = 4.33, torso = V(-12, -4, 0), head = V(-8, 0, 0), arm = V(0.16, 0.5, -0.85), blade = V(0.02, 0.75, -0.66), la = V(40, 0, -34), ll = V(50, 5, 0), rl = V(-52, -20, 0) },
	{ t = 4.4, torso = SLAM, head = V(-8, 0, 0), arm = armS, blade = bladeS, la = V(-62, 0, -44), ll = V(58, 5, 0), rl = V(-58, -18, 0) },
	{ t = 4.55, torso = V(-50, 14, 0), head = V(-6, 0, 0), arm = armS, blade = bladeS, la = V(-72, 0, -40), ll = V(60, 5, 0), rl = V(-60, -18, 0) },
	{ t = 5.5, torso = V(-45, 12, 0), head = V(-2, 0, 0), arm = armS, blade = bladeS, la = V(-60, 0, -36), ll = V(56, 5, 0), rl = V(-56, -18, 0) },
	{ t = 6.1, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
}

-- Selo (skill do C): recolhe a mao esquerda, atira a corrente em 0.35 s e da um puxao para fechar.
local SELO = {
	{ t = 0, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
	{ t = 0.14, torso = V(-2, 24, 3), head = V(0, -6, 0), arm = V(0.5, -0.7, -0.5), blade = V(0.6, 0.1, -0.8), la = V(64, 0, -30), ll = V(-10, 20, 0), rl = V(14, -6, 0) },
	{ t = 0.28, torso = V(2, 46, 5), head = V(0, -10, 0), arm = V(0.35, -0.6, -0.72), blade = V(0.3, 0.1, -0.95), la = V(-38, 0, -40), ll = V(-26, 25, 0), rl = V(26, 0, 0) },
	{ t = 0.36, torso = V(-20, -36, -4), head = V(-4, 6, 0), arm = V(0.85, -0.5, 0.1), blade = V(0.95, 0.15, -0.35), la = V(108, 36, 0), ll = V(42, 5, 0), rl = V(-42, -24, 0) },
	{ t = 0.52, torso = V(-18, -38, -4), head = V(-4, 6, 0), arm = V(0.85, -0.52, 0.1), blade = V(0.95, 0.15, -0.35), la = V(104, 38, 0), ll = V(40, 5, 0), rl = V(-40, -24, 0) },
	{ t = 0.64, torso = V(4, 16, 4), head = V(0, -4, 0), arm = V(0.72, -0.7, -0.1), blade = V(0.86, 0.1, -0.5), la = V(70, 10, -14), ll = V(34, 8, 0), rl = V(-34, -24, 0) },
	{ t = 0.95, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
}

-- Laminas (skill do V): recolhe em 0.28 s, seis cortes de um lado para o outro (um a cada 0.11 s) e o final, de cima, em 1.02.
local function sweep(t, left, height, lean)
	local s = if left then 1 else -1
	return {
		t = t, torso = V(-14 - lean, 46 * s, -5 * s), head = V(0, -8 * s, 0),
		arm = if left then V(-0.62, height, -0.72) else V(0.9, height, -0.15), blade = if left then V(-0.96, height * 0.6, 0.1) else V(0.9, height * 0.6, 0.45),
		la = if left then V(-44, 0, -48) else V(52, 0, -28), ll = V(40 - 6 * s, 6, 0), rl = V(-42 + 6 * s, -20, 0),
	}
end
local LAMINAS = {
	{ t = 0, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
	{ t = 0.16, torso = V(-16, -64, 6), head = V(2, 24, 0), arm = V(0.7, -0.25, 0.66), blade = V(0.45, 0.2, 0.87), la = V(74, 0, -18), ll = V(40, 10, 0), rl = V(-40, -28, 0) },
	{ t = 0.28, torso = V(-20, -70, 7), head = V(4, 28, 0), arm = V(0.74, -0.1, 0.66), blade = V(0.5, 0.25, 0.83), la = V(80, 0, -18), ll = V(46, 10, 0), rl = V(-46, -28, 0) },
	sweep(0.37, true, -0.3, 2),
	sweep(0.48, false, 0.35, 0),
	sweep(0.59, true, 0.45, -6),
	sweep(0.7, false, -0.4, 6),
	sweep(0.81, true, 0.1, 0),
	{ t = 0.94, torso = V(12, -20, 5), off = V(0, 0.45, 0), head = V(-6, 8, 0), arm = V(0.34, 0.92, 0.2), blade = V(0.1, 0.5, 0.86), la = V(118, 0, -16), ll = V(10, 5, 0), rl = V(-38, -14, 0) },
	{ t = 1.01, torso = V(-16, 0, 0), off = V(0, 0.25, 0), arm = V(0.15, 0.35, -0.93), blade = V(0, 0.6, -0.8), la = V(40, 0, -34), ll = V(38, 5, 0), rl = V(-44, -18, 0) },
	{ t = 1.07, torso = V(-42, 20, 0), head = V(6, 0, 0), arm = V(0, -0.66, -0.75), blade = V(-0.05, -0.22, -0.97), la = V(-60, 0, -42), ll = V(54, 5, 0), rl = V(-54, -18, 0) },
	{ t = 1.34, torso = V(-38, 18, 0), head = V(6, 0, 0), arm = V(0, -0.7, -0.71), blade = V(-0.05, -0.25, -0.97), la = V(-52, 0, -38), ll = V(50, 5, 0), rl = V(-50, -18, 0) },
	{ t = 1.62, torso = V(-4, -16, 0), arm = SIDE_SWORD.arm, blade = SIDE_SWORD.blade, la = V(8, 0, -12), ll = V(13, 4, 0), rl = V(-14, -24, 0) },
}

-- Sacar e Guardar: so o braco direito, para tocar tambem andando. A mao chega ao cabo em 0.2 s (Movimento troca a junta ai).
local OVER = { arm = V(0.34, 0.9, 0.3), blade = V(-0.3, 0.1, 0.95) }
local function reach(from, to)
	local function key(t, p)
		return { t = t, torso = ZERO, arm = p.arm, blade = p.blade, la = ZERO, ll = ZERO, rl = ZERO }
	end
	local def = action({
		key(0, from),
		key(0.1, { arm = V(0.9, 0.3, -0.1), blade = V(0.3, 0.8, 0.4) }),
		key(0.2, OVER),
		key(0.27, OVER),
		key(0.38, { arm = V(0.9, 0.2, -0.3), blade = V(0.3, 0.9, 0.1) }),
		key(0.55, to),
	}, 0, 0, "clamp")
	def.so = { "Right Arm" }
	return def
end
-- Lanca, machado e cajado. Chave curta: { t, tronco, braco, lamina, bracoE, pernaE, pernaD, cabeca, deslocamento };
-- braco e lamina em direcoes do mundo.
local function world(rows)
	local keys = {}
	for i, r in rows do
		local arm, blade = aim(r[2], r[3], r[4])
		keys[i] = { t = r[1], torso = r[2], arm = arm, blade = blade, la = r[5], ll = r[6], rl = r[7], head = r[8] or ZERO, off = r[9] or ZERO }
	end
	return keys
end
-- os golpes da espada em outro ritmo, com o corpo indo junto: peso de machado
local function slower(keys, k, lean)
	local list = {}
	for i, key in keys do
		local copy = table.clone(key)
		copy.t = key.t * k
		if i > 2 then
			copy.torso = key.torso + V(-lean, 0, 0)
		end
		list[i] = copy
	end
	return list
end
local FRONT, BEHIND = V(40, 5, 0), V(-42, -20, 0)
local LANCA_1 = world({
	{ 0, V(-6, -36, 2), V(0.7, -0.5, 0.5), V(0, 0.05, -1), V(50, 0, -16), V(18, 8, 0), V(-22, -24, 0) },
	{ 0.09, V(-4, -60, 4), V(0.6, -0.35, 0.75), V(0, 0.03, -1), V(84, 0, -12), V(26, 8, 0), V(-30, -28, 0) },
	{ 0.16, V(-22, 30, -3), V(0.05, 0.02, -1), V(0, 0.03, -1), V(-46, 0, -44), V(50, 5, 0), V(-50, -20, 0) },
	{ 0.27, V(-20, 28, -3), V(0.06, 0.02, -1), V(0, 0.03, -1), V(-44, 0, -40), V(47, 5, 0), V(-47, -20, 0) },
	{ 0.42, V(-8, -24, 1), V(0.5, -0.55, -0.4), V(0.05, 0.15, -1), V(20, 0, -18), V(20, 8, 0), V(-22, -22, 0) },
})
local LANCA_2 = world({
	{ 0, V(-8, -24, 1), V(0.5, -0.5, 0), V(0.05, 0.1, -1), V(30, 0, -18), V(18, 8, 0), V(-20, -22, 0) },
	{ 0.09, V(6, -50, 5), V(0.55, 0.65, 0.5), V(0, -0.16, -1), V(96, 0, -12), V(-12, 10, 0), V(14, -14, 0) },
	{ 0.16, V(-26, 26, -4), V(0.06, 0.16, -1), V(0, -0.2, -1), V(-50, 0, -44), BEHIND, FRONT },
	{ 0.27, V(-24, 24, -4), V(0.07, 0.14, -1), V(0, -0.2, -1), V(-46, 0, -40), BEHIND, FRONT },
	{ 0.42, V(-10, 30, -2), V(-0.35, -0.3, -0.85), V(-0.85, 0.05, -0.5), V(-30, 0, -28), V(-22, 14, 0), V(24, -8, 0) },
})
local C_END = { 0.5, V(-6, -14, 0), V(0.45, -0.6, -0.6), V(0.05, 1, -0.15), V(10, 0, -14), V(15, 5, 0), V(-16, -22, 0) }
local CAJADO_1 = world({
	{ 0, V(-5, -16, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -23, 0) },
	{ 0.1, V(5, -42, 4), V(0.75, 0.1, 0.45), V(0.15, 0.9, 0.4), V(66, 0, -14), V(20, 8, 0), V(-24, -26, 0) },
	{ 0.18, V(-16, 18, -2), V(0.12, 0, -1), V(0, 0.5, -0.87), V(-36, 0, -36), V(38, 5, 0), V(-38, -20, 0) },
	{ 0.3, V(-14, 16, -2), V(0.14, 0, -1), V(0, 0.55, -0.84), V(-32, 0, -32), V(35, 5, 0), V(-35, -20, 0) },
	C_END,
})
local CAJADO_2 = world({
	{ 0, V(-8, 12, 0), V(0.1, -0.2, -1), V(0, 0.7, -0.7), V(-20, 0, -24), V(26, 5, 0), V(-28, -20, 0) },
	{ 0.1, V(-4, 50, -4), V(-0.5, 0, -0.85), V(-0.7, 0.7, 0), V(-40, 0, -34), V(18, 10, 0), V(-20, -18, 0) },
	{ 0.18, V(-16, -14, 3), V(0.35, 0.05, -0.93), V(0.1, 0.5, -0.86), V(40, 0, -40), BEHIND, FRONT },
	{ 0.3, V(-14, -16, 3), V(0.4, 0.05, -0.9), V(0.12, 0.55, -0.83), V(36, 0, -36), V(-38, -16, 0), V(36, 5, 0) },
	C_END,
})
local CAJADO_3 = world({
	{ 0, V(-6, -14, 2), V(0.4, -0.2, -0.8), V(0, 0.8, -0.5), V(30, 0, -20), V(-10, 8, 0), V(12, -20, 0) },
	{ 0.16, V(14, -14, 3), V(0.3, 0.95, 0.1), V(0, 0.9, 0.44), V(150, 0, -12), V(12, 8, 0), V(-30, -18, 0), V(-8, 0, 0), V(0, 0.35, 0) },
	{ 0.28, V(-30, 8, 0), V(0.12, -0.1, -1), V(0, 0.3, -0.95), V(-50, 0, -42), V(50, 5, 0), V(-50, -18, 0) },
	{ 0.46, V(-27, 8, 0), V(0.13, -0.1, -1), V(0, 0.35, -0.93), V(-44, 0, -38), V(47, 5, 0), V(-47, -18, 0) },
	{ 0.74, V(-6, -14, 0), V(0.45, -0.6, -0.6), V(0.05, 1, -0.15), V(10, 0, -14), V(15, 5, 0), V(-16, -22, 0) },
})
local PERFURAR = world({
	{ 0, V(-6, -24, 0), V(0.5, -0.6, -0.2), V(0, 0.1, -1), V(20, 0, -14), V(16, 5, 0), V(-18, -24, 0) },
	{ 0.2, V(-18, -66, 6), V(0.5, -0.25, 0.85), V(0, 0.04, -1), V(88, 0, -12), V(48, 10, 0), V(-46, -30, 0), V(-6, 0, 0) },
	{ 0.42, V(-20, -72, 7), V(0.5, -0.2, 0.9), V(0, 0.04, -1), V(94, 0, -12), V(52, 10, 0), V(-50, -30, 0), V(-6, 0, 0) },
	{ 0.48, V(-32, 34, -4), V(0.05, 0.02, -1), V(0, 0.02, -1), V(-64, 0, -46), V(60, 5, 0), V(-60, -20, 0), V(-8, 0, 0) },
	{ 0.85, V(-29, 32, -4), V(0.05, 0.02, -1), V(0, 0.02, -1), V(-58, 0, -42), V(57, 5, 0), V(-57, -20, 0), V(-6, 0, 0) },
	{ 1.2, V(-6, -18, 0), V(0.5, -0.7, -0.4), V(0.05, 0.4, -0.9), V(10, 0, -14), V(15, 5, 0), V(-16, -24, 0) },
})
local TERREMOTO = world({
	{ 0, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0.1, 0.7, -0.7), V(10, 0, -14), V(15, 5, 0), V(-16, -22, 0) },
	{ 0.2, V(-26, -20, 4), V(0.6, -0.6, 0.5), V(0.4, 0.2, 0.9), V(-30, 0, -24), V(56, 6, 0), V(-48, -20, 0) },
	{ 0.38, V(18, -8, 3), V(0.25, 0.97, 0.1), V(0, 0.6, 0.8), V(160, 0, -10), V(-16, 5, 0), V(-38, -10, 0), V(-8, 0, 0), V(0, 2.2, 0) },
	{ 0.52, V(14, -4, 2), V(0.2, 0.9, -0.3), V(0, 0.8, 0.5), V(140, 0, -14), V(20, 5, 0), V(-44, -10, 0), V(-8, 0, 0), V(0, 2, 0) },
	{ 0.62, V(-50, 8, 0), V(0.08, -0.5, -0.86), V(0, -0.35, -0.94), V(-64, 0, -44), V(62, 5, 0), V(-62, -18, 0), V(-4, 0, 0) },
	{ 1.05, V(-46, 8, 0), V(0.08, -0.5, -0.86), V(0, -0.35, -0.94), V(-56, 0, -40), V(58, 5, 0), V(-58, -18, 0) },
	{ 1.45, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0.1, 0.7, -0.7), V(10, 0, -14), V(15, 5, 0), V(-16, -22, 0) },
})
-- Machado. Todo golpe comeca no quadril e o machado chega atrasado.
local AXE = { V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0.1, 0.7, -0.7), V(10, 0, -14), V(15, 5, 0), V(-16, -22, 0) }
local function axe(t)
	return { t, table.unpack(AXE) }
end
-- crava, faz alavanca com o corpo e arranca o bloco em 0.62
local ARRANQUE = world({
	axe(0),
	{ 0.1, V(16, -12, 3), V(0.25, 0.95, 0.15), V(0, 0.5, 0.86), V(150, -20, 0), V(-8, 8, 0), V(-34, -18, 0), V(-6, 0, 0), V(0, 0.4, 0) },
	{ 0.2, V(-46, 8, 0), V(0.05, -0.5, -0.86), V(0, -0.6, -0.8), V(56, -28, 0), V(60, 5, 0), V(-58, -18, 0) },
	{ 0.34, V(-54, 12, 0), V(0.05, -0.65, -0.76), V(0, -0.35, -0.94), V(50, -28, 0), V(66, 5, 0), V(-60, -18, 0), V(-14, 0, 0) },
	{ 0.5, V(-34, 2, 0), V(0.08, -0.5, -0.86), V(0, 0.05, -1), V(58, -28, 0), V(56, 5, 0), V(-52, -18, 0), V(-4, 0, 0) },
	{ 0.62, V(22, -16, 5), V(0.15, 0.62, -0.77), V(0, 0.9, -0.4), V(112, -18, 0), V(40, 8, 0), V(-26, -20, 0), V(6, 0, 0), V(0, 0.25, 0) },
	{ 0.78, V(26, -20, 6), V(0.18, 0.8, -0.56), V(0, 0.98, 0.1), V(126, -14, 0), V(34, 8, 0), V(-22, -20, 0), V(10, 0, 0) },
	{ 0.95, V(12, -16, 3), V(0.3, 0.3, -0.9), V(0, 0.9, -0.4), V(60, 0, -14), V(24, 8, 0), V(-22, -20, 0) },
	axe(1.25),
})
-- ergue o joelho e bate o pe em 0.35
local MORDACA = world({
	axe(0),
	{ 0.2, V(14, -8, 4), V(0.75, -0.1, -0.4), V(0.35, 0.9, -0.1), V(70, 0, -46), V(-10, 5, 0), V(96, -6, 0), V(-4, 0, 0) },
	{ 0.28, V(12, -8, 4), V(0.75, 0, -0.35), V(0.35, 0.9, 0), V(76, 0, -50), V(-12, 5, 0), V(100, -6, 0), V(-6, 0, 0) },
	{ 0.35, V(-36, 8, 0), V(0.8, -0.5, 0.15), V(0.5, 0.75, 0.3), V(-26, 0, -64), V(-50, 5, 0), V(50, -8, 0), V(6, 0, 0) },
	{ 0.6, V(-32, 8, 0), V(0.8, -0.52, 0.12), V(0.5, 0.75, 0.25), V(-20, 0, -58), V(-46, 5, 0), V(46, -8, 0), V(8, 0, 0) },
	axe(0.95),
})
-- cinco giros, cada um mais rapido (Combate acerta no meio de cada um), e quase cai no fim
local MOINHO
do
	local OUT_ARM, OUT_BLADE = V(0.97, -0.12, -0.2), V(0.97, 0.02, -0.24)
	MOINHO = world({ axe(0), { 0.2, V(-18, -60, 6), V(-0.3, -0.35, 0.9), V(-0.5, 0.1, 0.86), V(70, 0, -20), V(48, 10, 0), V(-46, -26, 0), V(0, 10, 0) } })
	for k, t in { 0.35, 0.65, 0.89, 1.08, 1.23, 1.38 } do
		local yaw, step = -76 + 360 * (k - 1), if k % 2 == 0 then -1 else 1
		table.insert(MOINHO, { t = t, torso = V(-14 - k, yaw, 5), head = V(0, yaw + 30, 0), arm = OUT_ARM, blade = OUT_BLADE, la = V(40, 0, -60 - 3 * k), ll = V(26 * step, yaw + 20, -8), rl = V(-26 * step, yaw + 10, 8) })
	end
	for _, row in {
		{ 1.5, V(-50, 1800 + 34, -8), V(-0.1, -0.75, -0.65), V(-0.3, -0.5, -0.8), V(20, 0, -84), V(64, 1805, 0), V(-40, 1780, 0), V(-20, 1800, 0) },
		{ 1.66, V(-30, 1800 - 14, 10), V(0.3, -0.85, -0.4), V(0.1, -0.5, -0.86), V(-50, 0, -60), V(-30, 1805, 0), V(40, 1780, 0), V(-6, 1800, 8) },
		{ 1.82, V(-16, 1800, -4), V(0.45, -0.8, -0.4), V(0.1, 0, -1), V(40, 0, -44), V(26, 1805, 0), V(-22, 1780, 0), V(-4, 1800, 0) },
		{ 2.05, V(-6, 1786, 0), AXE[2], AXE[3], AXE[4], V(15, 1805, 0), V(-16, 1778, 0), V(0, 1800, 0) },
	} do
		table.insert(MOINHO, world({ row })[1])
	end
end
-- Juizo da Montanha: o corpo sobe com o pilar (7 studs), anda ate a borda, ergue o sol com a mao livre, manda-o descer e salta no alvo. Tempos iguais a EfeitosMontanha.
local SPLIT = { V(-50, 8, 0), V(0.08, -0.5, -0.86), V(0, -0.35, -0.94), V(40, -24, 0), V(62, 5, 0), V(-62, -18, 0), V(-4, 0, 0) }
local function splitAt(t, z)
	local row = { t, table.unpack(SPLIT) }
	row[9] = V(0, 0, z)
	return row
end
local MONTANHA_ABRE = world({
	axe(0),
	{ 0.18, V(18, -12, 3), V(0.22, 0.97, 0.1), V(0, 0.6, 0.8), V(160, -14, 0), V(-10, 5, 0), V(-36, -14, 0), V(-8, 0, 0), V(0, 0.6, 0) },
	splitAt(0.34, 0),
	splitAt(1.5, 0),
	axe(1.9),
})
local JUIZO
do
	local DRAG_ARM, DRAG_BLADE = V(0.5, -0.78, 0.38), V(0.2, -0.5, 0.85)
	local rows = { splitAt(0, 0), splitAt(0.5, 0) }
	for i = 0, 6 do
		local u = i / 6
		table.insert(rows, { 0.95 + 0.65 * u, V(-12 + 6 * u, -10, 0), DRAG_ARM, DRAG_BLADE, V(6, 0, -24 + 10 * u), V(18, 8, 0), V(-20, -18, 0), V(-4 - 8 * u, 0, 0), V(0, 7 * u * u * (3 - 2 * u), 0) })
	end
	table.insert(rows, { 1.72, V(-6, -10, 0), DRAG_ARM, DRAG_BLADE, V(6, 0, -14), V(18, 8, 0), V(-20, -18, 0), V(-12, 0, 0), V(0, 7, 0) })
	-- daqui ate 3.9 ele anda ate a borda: ver marcha(), mais abaixo
	for _, row in {
		{ 2.85, V(-8, -12, 0), V(0.5, -0.7, 0.1), V(0.15, -0.2, 0.97), V(10, 0, -16), V(18, 6, 0), V(-20, -18, 0), V(-22, 0, 0), V(0, 7, -4.6) },
		{ 3.12, V(4, -14, 0), V(0.5, -0.72, 0.12), V(0.15, -0.25, 0.96), V(120, 0, -14), V(16, 8, 0), V(-20, -18, 0), V(4, 0, 0), V(0, 7, -4.6) },
		{ 3.4, V(10, -12, 1), V(0.5, -0.72, 0.12), V(0.15, -0.25, 0.96), V(168, 0, -8), V(18, 8, 0), V(-24, -18, 0), V(22, 0, 0), V(0, 7, -4.6) },
		{ 4.9, V(15, -14, 2), V(0.5, -0.7, 0.16), V(0.15, -0.25, 0.96), V(174, 0, -8), V(22, 8, 0), V(-30, -18, 0), V(24, 0, 0), V(0, 7, -4.6) },
		{ 5.08, V(20, -26, 4), V(0.5, -0.7, 0.2), V(0.15, -0.25, 0.96), V(188, 0, -12), V(26, 8, 0), V(-34, -20, 0), V(12, 0, 0), V(0, 7, -4.6) },
		{ 5.28, V(-20, 18, -2), V(0.5, -0.5, 0.5), V(0.2, -0.2, 0.95), V(80, 0, -4), V(46, 6, 0), V(-40, -18, 0), V(-12, 0, 0), V(0, 7, -4.6) },
		{ 6.5, V(-25, 20, -2), V(0.5, -0.5, 0.52), V(0.2, -0.2, 0.95), V(66, 0, -4), V(50, 6, 0), V(-44, -18, 0), V(-14, 0, 0), V(0, 7, -4.6) },
		{ 6.92, V(12, -8, 2), V(0.2, 0.97, 0.02), V(0, 0.9, 0.44), V(162, -14, 0), V(18, 8, 0), V(-24, -18, 0), V(-24, 0, 0), V(0, 7, -4.6) },
		{ 7.15, V(20, -12, 4), V(0.22, 0.95, 0.2), V(0, 0.6, 0.8), V(174, -12, 0), V(24, 8, 0), V(-32, -18, 0), V(-22, 0, 0), V(0, 7, -4.6) },
		{ 7.27, V(16, -4, 2), V(0.2, 0.96, 0.2), V(0, 0.5, 0.86), V(176, -10, 0), V(64, 5, 0), V(-40, -10, 0), V(-30, 0, 0), V(0, 9.6, -6.4) },
		{ 7.38, V(-16, 0, 0), V(0.12, 0.5, -0.86), V(0, 0.75, -0.66), V(100, -20, 0), V(66, 5, 0), V(-50, -14, 0), V(-20, 0, 0), V(0, 4.6, -7.9) },
		splitAt(7.45, -8.2),
		splitAt(7.49, -8.2),
		splitAt(8.65, -8.2),
		{ 8.95, V(4, 0, 0), V(0.4, -0.3, -0.8), V(0.1, 0.5, -0.86), V(60, 0, -40), V(40, 5, 0), V(-10, -10, 0), V(-8, 0, 0), V(0, 3, -4) },
		{ 9.2, V(-28, -14, 0), V(0.5, -0.5, -0.4), V(0.1, 0.4, -0.9), V(30, 0, -34), V(46, 5, 0), V(-42, -20, 0) },
		axe(9.55),
	} do
		row[1] += 1.05 -- o tempo a mais da caminhada
		table.insert(rows, row)
	end
	JUIZO = world(rows)
end
-- Adagas: um braco e uma lamina de cada lado. Chave: { t, tronco, bracoD, laminaD, bracoE, laminaE, pernaE, pernaD, cabeca, deslocamento }
local function twin(rows)
	local keys = {}
	for i, r in rows do
		local arm, blade = aim(r[2], r[3], r[4])
		local armL, bladeL = aim(r[2], r[5], r[6])
		keys[i] = { t = r[1], torso = r[2], arm = arm, blade = blade, armL = armL, bladeL = bladeL, ll = r[7], rl = r[8], head = r[9] or ZERO, off = r[10] or ZERO }
	end
	return keys
end
-- o mesmo golpe com a outra mao
local function mirrored(rows)
	local function turn(v)
		return v and V(v.X, -v.Y, -v.Z)
	end
	local function flip(v)
		return v and V(-v.X, v.Y, v.Z)
	end
	local list = {}
	for i, r in rows do
		list[i] = { r[1], turn(r[2]), flip(r[5]), flip(r[6]), flip(r[3]), flip(r[4]), turn(r[8]), turn(r[7]), turn(r[9]), flip(r[10]) }
	end
	return list
end
-- linha com os dois lados iguais
local function both(t, torso, arm, blade, ll, rl, head, off)
	return { t, torso, arm, blade, V(-arm.X, arm.Y, arm.Z), V(-blade.X, blade.Y, blade.Z), ll, rl, head, off }
end
local READY_R, TIP_R, READY_L, TIP_L = V(0.5, -0.6, -0.6), V(-0.3, 0.5, -0.8), V(-0.45, -0.42, -0.78), V(0.35, 0.5, -0.78)
local COCKED_L, COCKED_TIP = V(-0.75, -0.3, 0.55), V(-0.5, 0.35, -0.75)
local function ready(t)
	return { t, V(-12, -20, 0), READY_R, TIP_R, READY_L, TIP_L, V(24, 5, 0), V(-24, -22, 0) }
end
local ADAGA_A = { -- corte de fora para dentro
	{ 0, V(-8, -34, 2), V(0.95, -0.05, 0.1), V(0.75, 0.15, -0.6), READY_L, TIP_L, V(20, 5, 0), V(-22, -24, 0) },
	{ 0.06, V(-10, -54, 5), V(0.88, 0.1, 0.45), V(0.8, 0.3, 0.5), V(-0.35, -0.25, -0.9), TIP_L, V(28, 5, 0), V(-30, -30, 0) },
	{ 0.12, V(-18, 8, 0), V(0.35, -0.05, -0.93), V(0.6, 0, -0.8), V(-0.7, -0.35, -0.3), COCKED_TIP, V(34, 5, 0), V(-34, -24, 0) },
	{ 0.18, V(-20, 50, -5), V(-0.65, -0.2, -0.73), V(-0.95, 0, -0.25), COCKED_L, COCKED_TIP, V(36, 10, 0), V(-38, -16, 0) },
	{ 0.32, V(-17, 54, -5), V(-0.7, -0.26, -0.66), V(-0.95, 0.05, 0.05), COCKED_L, COCKED_TIP, V(33, 12, 0), V(-35, -15, 0) },
}
local ADAGA_B = { -- sobe em diagonal
	{ 0, V(-20, -34, 6), V(0.75, -0.65, 0.1), V(0.6, -0.5, -0.6), READY_L, TIP_L, V(26, 5, 0), V(-26, -24, 0) },
	{ 0.06, V(-28, -50, 10), V(0.62, -0.72, 0.35), V(0.5, -0.5, 0.7), V(-0.35, -0.25, -0.9), TIP_L, V(36, 5, 0), V(-34, -30, 0) },
	{ 0.12, V(-14, 4, 2), V(0.35, -0.3, -0.9), V(0.6, 0.1, -0.8), V(-0.7, -0.35, -0.3), COCKED_TIP, V(32, 5, 0), V(-36, -24, 0) },
	{ 0.18, V(2, 44, -6), V(-0.5, 0.68, -0.54), V(-0.7, 0.7, 0), COCKED_L, COCKED_TIP, V(26, 10, 0), V(-38, -16, 0) },
	{ 0.32, V(3, 48, -6), V(-0.52, 0.74, -0.42), V(-0.6, 0.7, 0.35), COCKED_L, COCKED_TIP, V(24, 12, 0), V(-35, -15, 0) },
}
local FOLD, FOLD_TIP = V(-0.5, -0.05, -0.86), V(-0.8, 0.55, -0.2) -- bracos cruzados no peito
local WIDE, WIDE_TIP = V(0.95, -0.12, 0.25), V(0.75, 0, 0.65)
local ADAGA_X = {
	both(0, V(-22, 0, 0), FOLD, FOLD_TIP, V(30, 5, 0), V(-28, -10, 0)),
	both(0.1, V(-34, 0, 0), V(-0.58, -0.1, -0.8), V(-0.85, 0.5, -0.1), V(48, 5, 0), V(-42, -10, 0), V(-10, 0, 0)),
	both(0.17, V(-12, 0, 0), V(0.5, 0.1, -0.86), V(0.75, 0.2, -0.6), V(40, 5, 0), V(-44, -10, 0)),
	both(0.24, V(8, 0, 0), WIDE, WIDE_TIP, V(32, 5, 0), V(-46, -12, 0), V(6, 0, 0)),
	both(0.42, V(7, 0, 0), V(0.94, -0.2, 0.25), WIDE_TIP, V(30, 5, 0), V(-42, -12, 0), V(4, 0, 0)),
	ready(0.6),
}
local CRUZ = twin({
	ready(0),
	both(0.22, V(16, 0, 0), V(-0.2, 0.96, -0.1), V(-0.35, 0.4, 0.85), V(-10, 5, 0), V(-30, -10, 0), V(8, 0, 0)),
	both(0.38, V(20, 0, 0), V(-0.26, 0.96, 0.05), V(-0.4, 0.2, 0.9), V(-12, 5, 0), V(-34, -10, 0), V(10, 0, 0), V(0, 0.3, 0)),
	both(0.45, V(-14, 0, 0), V(0.25, 0.2, -0.95), V(0.1, 0.6, -0.8), V(40, 5, 0), V(-40, -12, 0), ZERO),
	both(0.52, V(-36, 0, 0), V(0.7, -0.68, -0.1), V(0.6, -0.6, 0.5), V(56, 5, 0), V(-52, -14, 0), V(-14, 0, 0)),
	both(0.78, V(-33, 0, 0), V(0.7, -0.7, 0), V(0.6, -0.55, 0.55), V(52, 5, 0), V(-48, -14, 0), V(-10, 0, 0)),
	ready(1.05),
})
local RODA
do
	local rows = {
		ready(0),
		both(0.24, V(-42, 0, 0), FOLD, FOLD_TIP, V(64, 6, 0), V(-40, -10, 0), V(-20, 0, 0)),
		both(0.42, V(-46, -20, 0), FOLD, FOLD_TIP, V(68, 6, 0), V(-42, -10, 0), V(-24, 0, 0)),
	}
	for i, t in { 0.5, 0.58, 0.66, 0.76 } do -- abre os bracos e da uma volta inteira
		local yaw = 90 * i - 30
		local r = ori(0, yaw, 0)
		local row = both(t, V(-10, yaw, 0), V(0.97, -0.05, 0.1), V(0.97, 0, -0.25), V(22, yaw, -6), V(-22, yaw, 6), V(0, yaw, 0), V(0, 0.7 * math.sin(i * 0.8), 0))
		for k = 3, 6 do
			row[k] = r:VectorToWorldSpace(row[k])
		end
		table.insert(rows, row)
	end
	local last = ready(1.15)
	last[2], last[7], last[8], last[9] = V(-12, 340, 0), V(24, 365, 0), V(-24, 338, 0), V(0, 360, 0)
	local held = both(0.92, V(-26, 350, 0), V(0.9, -0.3, 0.25), V(0.8, 0, 0.6), V(44, 362, 0), V(-38, 346, 0), V(-8, 360, 0))
	table.insert(rows, held)
	table.insert(rows, last)
	RODA = twin(rows)
end
local function throwing(hold)
	return twin({
		ready(0),
		{ 0.2, V(8, -52, 4), V(0.5, 0.6, 0.62), V(0.1, 0.8, 0.5), V(-0.2, 0.05, -0.97), V(0.3, 0.6, -0.7), V(-8, 5, 0), V(-28, -34, 0), V(0, 0, 0) },
		{ 0.28, V(6, -46, 4), V(0.55, 0.65, 0.5), V(0.1, 0.9, 0.3), V(-0.2, 0.05, -0.97), V(0.3, 0.6, -0.7), V(10, 5, 0), V(-30, -32, 0), V(0, 0, 0) },
		{ 0.35, V(-26, 34, -4), V(0.05, 0.1, -0.99), V(-0.1, 0.25, -0.96), COCKED_L, COCKED_TIP, V(46, 5, 0), V(-42, -18, 0), V(-4, 0, 0) },
		{ hold, V(-24, 32, -4), V(0, 0.05, -0.99), V(-0.1, 0.2, -0.97), COCKED_L, COCKED_TIP, V(42, 5, 0), V(-40, -18, 0), V(-4, 0, 0) },
		ready(hold + 0.3),
	})
end
local DANCA
do
	local rows = { ready(0), both(0.24, V(-36, 0, 0), FOLD, FOLD_TIP, V(52, 5, 0), V(-40, -10, 0), V(-14, 0, 0)) }
	for i = 1, 4 do -- corta no lugar enquanto as sombras cruzam o alvo
		local list = if i % 2 == 1 then ADAGA_A else mirrored(ADAGA_A)
		for _, k in { 3, 4 } do
			local row = table.clone(list[k])
			row[1] = 0.36 + 0.21 * (i - 1) + 0.08 * (k - 3)
			table.insert(rows, row)
		end
	end
	for _, row in {
		both(1.24, V(-34, 0, 0), V(-0.58, -0.1, -0.8), V(-0.85, 0.5, -0.1), V(50, 5, 0), V(-42, -10, 0), V(-10, 0, 0)),
		both(1.35, V(-8, 0, 0), V(0.6, 0.1, -0.8), V(0.8, 0.2, -0.5), V(46, 5, 0), V(-46, -10, 0)),
		both(1.42, V(8, 0, 0), WIDE, WIDE_TIP, V(38, 5, 0), V(-48, -12, 0), V(6, 0, 0)),
		both(1.64, V(6, 0, 0), WIDE, WIDE_TIP, V(34, 5, 0), V(-44, -12, 0), V(4, 0, 0)),
		ready(1.95),
	} do
		table.insert(rows, row)
	end
	DANCA = twin(rows)
end
-- Sete Sombras: some em 0.3, reaparece em 3.45 atras do alvo, de costas para ele, e fecha as laminas em 4.5.
local SETE
do
	local function row(t, x, arm, blade, ll, rl, head, z)
		return both(t, V(x, 0, 0), arm, blade, ll, rl, head, V(0, 0, z))
	end
	local LOW, LOW_TIP = V(0.78, -0.55, 0.3), V(0.75, -0.2, 0.62)
	local STAND_L, STAND_R = V(14, 8, 0), V(-16, -12, 0)
	SETE = twin({
		ready(0),
		row(0.28, -38, FOLD, FOLD_TIP, V(54, 5, 0), V(-40, -10, 0), V(-14, 0, 0), 0),
		row(0.5, -38, FOLD, FOLD_TIP, V(54, 5, 0), V(-40, -10, 0), V(-14, 0, 0), 0),
		row(3.3, -44, LOW, LOW_TIP, V(66, 5, 0), V(-52, -10, 0), V(-20, 0, 0), -14),
		row(3.42, -44, LOW, LOW_TIP, V(66, 5, 0), V(-52, -10, 0), V(-20, 0, 0), -14),
		row(3.62, -42, LOW, LOW_TIP, V(64, 5, 0), V(-50, -10, 0), V(-30, 0, 0), -15.8),
		row(3.78, -36, LOW, LOW_TIP, V(54, 5, 0), V(-44, -10, 0), V(-30, 0, 0), -16),
		row(4.1, -8, V(0.62, 0.1, -0.78), V(0.2, 0.95, -0.2), STAND_L, STAND_R, V(-16, 0, 0), -16),
		row(4.38, -5, V(0.28, 0, -0.96), V(-0.35, 0.92, -0.15), STAND_L, STAND_R, V(-18, 0, 0), -16),
		row(4.5, -7, V(-0.16, -0.06, -0.98), V(-0.72, 0.68, -0.1), STAND_L, STAND_R, V(-22, 0, 0), -16),
		row(5.6, -6, V(-0.16, -0.08, -0.98), V(-0.72, 0.68, -0.1), STAND_L, STAND_R, V(-18, 0, 0), -16),
		row(5.74, -8, READY_R, TIP_R, STAND_L, STAND_R, ZERO, -16),
		row(5.8, -8, READY_R, TIP_R, STAND_L, STAND_R, ZERO, 0),
		row(5.9, -8, READY_R, TIP_R, STAND_L, STAND_R, ZERO, 0),
		ready(6.3),
	})
end
-- as duas maos vao juntas aos cabos, sobre os ombros
local function reachBoth(from, to)
	local function key(t, p)
		return { t = t, torso = ZERO, arm = p.arm, blade = p.blade, armL = V(-p.arm.X, p.arm.Y, p.arm.Z), bladeL = V(-p.blade.X, p.blade.Y, p.blade.Z), ll = ZERO, rl = ZERO }
	end
	local def = action({
		key(0, from), key(0.1, { arm = V(0.9, 0.3, -0.1), blade = V(0.3, 0.8, 0.4) }), key(0.2, OVER), key(0.27, OVER),
		key(0.38, { arm = V(0.9, 0.2, -0.3), blade = V(0.3, 0.9, 0.1) }), key(0.55, to),
	}, 0, 0, "clamp")
	def.so = { "Right Arm", "Left Arm" }
	return def
end
local METEORO = world({
	{ 0, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
	{ 0.24, V(10, -10, 2), V(0.28, 0.95, -0.1), V(0, 1, 0), V(164, 0, -16), V(16, 8, 0), V(-22, -20, 0), V(16, 0, 0) },
	{ 0.76, V(14, -10, 2), V(0.28, 0.95, -0.05), V(0, 1, 0.05), V(172, 0, -18), V(20, 8, 0), V(-26, -20, 0), V(20, 0, 0) },
	{ 0.86, V(-24, 10, 0), V(0.14, 0.05, -1), V(0, 0.35, -0.94), V(70, 0, -30), V(46, 5, 0), V(-46, -18, 0), V(-4, 0, 0) },
	{ 1.2, V(-22, 10, 0), V(0.14, 0.02, -1), V(0, 0.38, -0.92), V(60, 0, -28), V(44, 5, 0), V(-44, -18, 0) },
	{ 1.55, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
})
-- ergue o cajado e crava o cabo no chao
local INVOCAR = world({
	{ 0, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
	{ 0.24, V(10, -14, 2), V(0.3, 0.92, -0.2), V(0, 1, 0), V(150, 0, -30), V(16, 8, 0), V(-22, -20, 0), V(16, 0, 0) },
	{ 0.6, V(14, -14, 2), V(0.3, 0.95, -0.15), V(0, 1, 0.08), V(166, 0, -34), V(-8, 8, 0), V(-26, -20, 0), V(20, 0, 0), V(0, 0.3, 0) },
	{ 0.72, V(-34, -8, 0), V(0.35, -0.35, -0.87), V(0, 1, 0), V(-30, 0, -62), V(54, 5, 0), V(-52, -18, 0), V(10, 0, 0) },
	{ 1, V(-30, -8, 0), V(0.35, -0.32, -0.87), V(0, 1, 0), V(-26, 0, -58), V(50, 5, 0), V(-50, -18, 0), V(12, 0, 0) },
	{ 1.3, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
})
-- Lanca. Corpo baixo e esticado, com paradas secas.
local SPEAR = { V(-6, -18, 0), V(0.5, -0.7, -0.4), V(0.05, 0.4, -0.9), V(10, 0, -14), V(15, 5, 0), V(-16, -24, 0) }
local function guard(t)
	return { t, table.unpack(SPEAR) }
end
-- gira a lanca acima da cabeca e sai do chao com ela
local HELICE
do
	local rows = { guard(0), { 0.12, V(-20, -10, 0), V(0.3, 0.6, -0.5), V(0.5, 0.1, -0.8), V(40, 0, -30), V(40, 6, 0), V(-40, -20, 0) } }
	for i = 0, 11 do
		local t, a = 0.2 + 0.07 * i, math.rad(90 * i)
		local up = if t < 0.45 then 0 else 4.2 * math.sin(math.pi * math.clamp((t - 0.45) / 0.62, 0, 1))
		local low = if t < 0.45 then -16 else 6
		table.insert(rows, { t, V(low, 20 * math.sin(a), 0), V(0.12, 1, -0.05), V(math.sin(a), 0.06, -math.cos(a)), V(150, 0, -14), V(if t < 0.45 then 36 else -14, 8, -4), V(if t < 0.45 then -36 else -30, -10, 4), V(10, 0, 0), V(0, up, 0) })
	end
	table.insert(rows, { 1.1, V(-26, -10, 0), V(0.6, -0.1, -0.5), V(0.3, 0.1, -0.95), V(30, 0, -30), V(46, 6, 0), V(-44, -20, 0) })
	table.insert(rows, guard(1.35))
	HELICE = world(rows)
end
local ARREMESSO = world({
	guard(0),
	{ 0.2, V(8, -56, 6), V(0.5, 0.55, 0.75), V(0, -0.05, -1), V(96, 0, -14), V(-20, 10, 0), V(20, -20, 0), V(4, 0, 0) },
	{ 0.3, V(10, -60, 6), V(0.5, 0.6, 0.75), V(0, -0.1, -1), V(100, 0, -14), V(-24, 10, 0), V(24, -20, 0), V(4, 0, 0) },
	{ 0.36, V(-34, 36, -4), V(0.02, 0, -1), V(0, -0.1, -1), V(-60, 0, -40), V(-50, -18, 0), V(48, 5, 0), V(-4, 0, 0) },
	{ 0.55, V(-32, 34, -4), V(0.1, -0.2, -1), V(0, 0, -1), V(-54, 0, -38), V(-47, -18, 0), V(46, 5, 0), V(-4, 0, 0) },
	guard(0.85),
})
local AGULHAS
do
	local rows = { guard(0) }
	for i = 1, 8 do
		local y = 0.28 * math.sin(i * 2.4)
		table.insert(rows, { 0.1 * i - 0.05, V(-14, -34, 2), V(0.5, -0.3, 0.6), V(0, y * 0.3, -1), V(56, 0, -20), V(40, 6, 0), V(-42, -24, 0), V(-4, 0, 0) })
		table.insert(rows, { 0.1 * i, V(-20, 20, -2), V(0.08, y, -1), V(0, y * 0.5, -1), V(-40, 0, -40), V(44, 6, 0), V(-46, -22, 0), V(-4, 0, 0) })
	end
	-- vira de costas: so entao as linhas acendem
	for _, row in {
		{ 0.93, V(-2, 150, 0), V(0.5, -0.75, 0.3), V(0.15, 0.75, 0.6), V(4, 0, -12), V(10, 6, 0), V(-10, -8, 0), V(-10, 0, 0) },
		{ 1.3, V(-4, 158, 0), V(0.5, -0.78, 0.3), V(0.15, 0.75, 0.6), V(4, 0, -12), V(10, 6, 0), V(-10, -8, 0), V(-14, 0, 0) },
		guard(1.6),
	} do
		table.insert(rows, row)
	end
	AGULHAS = world(rows)
end
-- o corpo inteiro viaja pela animacao: some em 0.4, volta ao lado do alvo, sobe, mergulha e salta de volta
local UP_ARM, UP_BLADE = V(0.1, 0.25, -1), V(0, 0.15, -1)
local FALCAO = world({
	{ 0, V(-32, 34, -4), V(0.1, -0.2, -1), V(0, 0, -1), V(-54, 0, -38), V(-47, -18, 0), V(46, 5, 0) },
	{ 0.4, V(-14, 0, 0), V(0.3, -0.4, -0.9), V(0, 0.1, -1), V(-10, 0, -30), V(20, 5, 0), V(-20, -18, 0) },
	{ 0.5, V(-18, 10, 0), UP_ARM, UP_BLADE, V(50, 30, 0), V(40, 5, 0), V(-40, -18, 0), ZERO, V(0, 0, -6.8) },
	{ 0.8, V(-26, 10, 0), UP_ARM, UP_BLADE, V(60, 34, 0), V(54, 5, 0), V(-50, -18, 0), ZERO, V(0, 0, -7) },
	{ 1, V(10, 6, 0), V(0.1, 0.5, -1), V(0, 0.3, -1), V(70, 34, 0), V(-10, 5, -4), V(-36, -10, 4), V(16, 0, 0), V(0, 2, -7) },
	{ 1.9, V(12, 6, 0), V(0.1, 0.5, -1), V(0, 0.3, -1), V(74, 34, 0), V(-14, 5, -6), V(-34, -10, 6), V(16, 0, 0), V(0, 14, -7) },
	{ 2.4, V(4, 0, 0), UP_ARM, UP_BLADE, V(20, 0, -84), V(-8, 5, -8), V(-18, -10, 8), V(4, 0, 0), V(0, 15, -7) },
	{ 3.2, V(2, 0, 0), UP_ARM, UP_BLADE, V(10, 0, -92), V(-6, 5, -8), V(-16, -10, 8), V(-6, 0, 0), V(0, 15.3, -7) },
	{ 3.45, V(-50, 0, 0), V(0.1, -0.5, -0.8), V(0, -0.5, -0.8), V(-10, 0, -70), V(-20, 5, -4), V(-34, -10, 4), ZERO, V(0, 18, -8.5) },
	{ 3.65, V(-130, 0, 0), V(0.05, -1, -0.1), V(0, -1, 0), V(-50, 0, -30), V(-10, 5, -3), V(-24, -8, 3), ZERO, V(0, 19, -11.4) },
	{ 4.15, V(-120, 0, 0), V(0.05, -1, -0.1), V(0, -1, 0), V(-60, 0, -30), V(-10, 5, -3), V(-24, -8, 3), ZERO, V(0, 4.5, -11) },
	{ 4.27, V(-44, 14, 0), V(0.1, -0.6, -0.75), V(0, -1, -0.15), V(-50, 0, -44), V(70, 8, 0), V(-54, -20, 0), V(-4, 0, 0), V(0, 0, -9.6) },
	{ 5.2, V(-40, 14, 0), V(0.1, -0.6, -0.75), V(0, -1, -0.15), V(-44, 0, -40), V(66, 8, 0), V(-52, -20, 0), V(6, 0, 0), V(0, 0, -9.6) },
	{ 5.45, V(6, 0, 0), V(0.6, -0.4, -0.4), V(0.2, 0.2, -0.95), V(50, 0, -40), V(40, 5, 0), V(-10, -10, 0), V(-6, 0, 0), V(0, 3.4, -5) },
	{ 5.7, V(-26, -14, 0), V(0.5, -0.5, -0.4), V(0.05, 0.3, -0.95), V(30, 0, -30), V(44, 5, 0), V(-40, -20, 0) },
	guard(6),
})
-- Cajado. O mago quase nao anda: flutua um palmo, gira o pulso e rege.
local STAFF = { V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) }
local function rest(t)
	return { t, table.unpack(STAFF) }
end
-- Necromante Lanterna. Ciranda (solta em 0.6, o fogo sobe em 1.58): ergue a lanterna, mexe o ar com ela por cima da cabeca e crava o cabo no
-- chao. Lampiao (0.35): manda a alma na frente e puxa para baixo, como quem toca um sino. Mangual (0.42, 0.68, 0.94 e 1.44): varre de um lado
-- ao outro com o corpo inteiro e desce do alto.
M.lanterna = {
	Ciranda = world({
		rest(0),
		{ 0.18, V(-10, -20, 0), V(0.5, -0.35, -0.75), V(0.05, 1, -0.1), V(34, 0, -24), V(22, 8, 0), V(-20, -20, 0), V(-6, 0, 0) },
		{ 0.42, V(12, -8, 2), V(0.34, 0.93, -0.12), V(0.05, 1, 0), V(150, 0, -26), V(-6, 8, 0), V(-24, -18, 0), V(20, 0, 0) },
		{ 0.6, V(8, 10, 0), V(0.1, 0.95, -0.3), V(-0.3, 0.9, -0.2), V(140, 0, -40), V(-4, 8, -4), V(-20, -18, 4), V(14, 0, 0) },
		{ 0.76, V(6, 30, -5), V(-0.15, 0.95, -0.2), V(-0.5, 0.84, 0.1), V(124, 0, -56), V(6, 12, -5), V(-22, -18, 5), V(10, -10, 0) },
		{ 0.9, V(12, 4, -3), V(0.1, 0.97, 0.15), V(-0.1, 0.88, 0.45), V(118, 0, -66), V(-8, 8, -5), V(-16, -18, 5), V(16, 0, 0) },
		{ 1.02, V(8, -26, 5), V(0.4, 0.9, 0.05), V(0.5, 0.85, 0.1), V(124, 0, -60), V(-14, 8, -5), V(10, -18, 5), V(12, 10, 0) },
		{ 1.14, V(-4, -6, 3), V(0.3, 0.92, -0.25), V(0.1, 0.86, -0.5), V(132, 0, -50), V(14, 8, -5), V(-20, -18, 5), V(4, 0, 0) },
		{ 1.26, V(4, 26, -4), V(-0.1, 0.95, -0.2), V(-0.5, 0.85, 0), V(130, 0, -54), V(4, 12, -5), V(-22, -18, 5), V(8, -8, 0) },
		{ 1.44, V(16, -12, 2), V(0.32, 0.95, 0.05), V(0, 1, 0.08), V(160, 0, -34), V(-10, 8, 0), V(-28, -20, 0), V(22, 0, 0), V(0, 0.5, 0) },
		{ 1.58, V(-36, -8, 0), V(0.35, -0.38, -0.87), V(0, 1, 0), V(-34, 0, -66), V(56, 5, 0), V(-54, -18, 0), V(12, 0, 0) },
		{ 1.84, V(-32, -8, 0), V(0.35, -0.34, -0.87), V(0, 1, 0), V(-28, 0, -60), V(52, 5, 0), V(-51, -18, 0), V(12, 0, 0) },
		rest(2.25),
	}),
	Lampiao = world({
		rest(0),
		{ 0.17, V(6, -34, 3), V(0.6, 0.3, 0.4), V(0.15, 0.95, 0.25), V(48, 0, -24), V(14, 8, 0), V(-22, -24, 0), V(4, 12, 0) },
		{ 0.28, V(8, -40, 3), V(0.6, 0.45, 0.45), V(0.15, 0.9, 0.4), V(52, 0, -24), V(18, 8, 0), V(-26, -24, 0), V(4, 14, 0) },
		{ 0.35, V(-20, 14, -2), V(0.12, 0.2, -1), V(0, 0.6, -0.8), V(-20, 0, -34), V(46, 5, 0), V(-44, -18, 0), V(-2, 0, 0) },
		{ 0.48, V(-8, 6, 0), V(0.2, 0.75, -0.65), V(0, 0.95, -0.3), V(96, 0, -20), V(34, 5, 0), V(-34, -18, 0), V(12, 0, 0) },
		{ 0.6, V(-34, 0, 0), V(0.32, -0.4, -0.85), V(0.02, 1, -0.05), V(30, 16, 0), V(52, 5, 0), V(-50, -18, 0), V(14, 0, 0) },
		{ 0.78, V(-30, -2, 0), V(0.34, -0.38, -0.85), V(0.02, 1, -0.05), V(26, 14, 0), V(48, 5, 0), V(-47, -18, 0), V(12, 0, 0) },
		rest(1.15),
	}),
	Mangual = world({
		rest(0),
		{ 0.12, V(4, -24, 2), V(0.4, 0.88, -0.1), V(0.1, 0.95, 0.15), V(70, 0, -50), V(10, 8, 0), V(-18, -20, 0), V(8, 8, 0) },
		{ 0.27, V(0, -58, 4), V(0.9, 0.35, 0.35), V(0.65, 0.6, 0.45), V(64, 0, -44), V(24, 10, 0), V(-28, -28, 0), V(0, 34, 0) },
		{ 0.42, V(-18, -2, -2), V(0.2, 0.05, -1), V(0.1, 0.45, -0.88), V(-10, 0, -60), V(44, 5, 0), V(-42, -18, 0), V(-2, 0, 0) },
		{ 0.54, V(-12, 54, -5), V(-0.55, 0.05, -0.8), V(-0.85, 0.4, -0.3), V(-34, 0, -48), V(22, 18, -4), V(-38, -12, 4), V(0, -34, 0) },
		{ 0.68, V(-18, 2, 2), V(0.25, 0.08, -1), V(0.1, 0.45, -0.88), V(10, 0, -64), V(-38, 12, 0), V(40, -14, 0), V(-2, 0, 0) },
		{ 0.8, V(-8, -56, 5), V(0.95, 0.12, 0.2), V(0.85, 0.45, 0.25), V(50, 0, -52), V(-26, 8, 0), V(28, -26, 0), V(0, 34, 0) },
		{ 0.94, V(-20, 2, -2), V(0.18, 0.05, -1), V(0.05, 0.45, -0.88), V(-14, 0, -62), V(48, 5, 0), V(-46, -18, 0), V(-2, 0, 0) },
		{ 1.05, V(-6, 46, -5), V(-0.45, 0.45, -0.75), V(-0.6, 0.78, -0.1), V(-20, 0, -50), V(26, 16, -4), V(-34, -12, 4), V(6, -26, 0) },
		{ 1.2, V(14, -8, 3), V(0.3, 0.95, 0), V(0, 0.92, 0.38), V(96, 0, -44), V(-4, 8, 0), V(-26, -20, 0), V(18, 0, 0), V(0, 0.5, 0) },
		{ 1.34, V(19, -12, 3), V(0.28, 0.95, 0.15), V(0, 0.82, 0.58), V(110, 0, -46), V(-10, 8, 0), V(-32, -20, 0), V(22, 0, 0), V(0, 0.7, 0) },
		{ 1.44, V(-38, 8, -2), V(0.12, -0.3, -1), V(0, 0.05, -1), V(-44, 0, -52), V(58, 5, 0), V(-56, -18, 0), V(8, 0, 0) },
		{ 1.74, V(-34, 8, -2), V(0.13, -0.26, -1), V(0, 0.1, -0.99), V(-38, 0, -48), V(54, 5, 0), V(-53, -18, 0), V(8, 0, 0) },
		rest(2.25),
	}),
}
-- Cajado Astral. Saturno (solta em 0.6): ergue o planeta acima da cabeca e o arremessa. Supernova (0.7, rompe em 0.84): se encolhe em volta
-- da estrela e abre os bracos com ela. Buraco Negro (0.35): estende a mao, fecha o punho e torce. Sagitario (flechas em 0.4, 0.65, 0.9 e
-- 1.4): de lado, o braco esquerdo segura o arco e a mao do cajado puxa a corda.
M.astral = {
	Saturno = world({
		rest(0),
		{ 0.16, V(-10, -16, 0), V(0.45, -0.3, -0.8), V(0.05, 1, -0.1), V(60, 0, -34), V(22, 8, 0), V(-20, -18, 0), V(-6, 0, 0) },
		{ 0.34, V(8, -10, 2), V(0.3, 0.94, -0.15), V(0.02, 1, 0), V(162, 0, -18), V(12, 8, 0), V(-20, -20, 0), V(16, 0, 0) },
		{ 0.52, V(17, -14, 2), V(0.28, 0.95, 0.1), V(0, 0.95, 0.3), V(176, 0, -16), V(-12, 8, 0), V(-28, -18, 0), V(20, 0, 0) },
		{ 0.6, V(-22, 14, -2), V(0.14, 0.15, -1), V(0, 0.3, -0.95), V(76, 0, -26), V(48, 5, 0), V(-46, -18, 0), V(-6, 0, 0) },
		{ 0.68, V(-30, 18, -2), V(0.12, -0.15, -1), V(0, 0.12, -0.99), V(48, 0, -30), V(54, 5, 0), V(-52, -18, 0), V(-2, 0, 0) },
		{ 0.94, V(-26, 16, -2), V(0.14, -0.12, -1), V(0, 0.16, -0.98), V(44, 0, -28), V(50, 5, 0), V(-49, -18, 0) },
		rest(1.35),
	}),
	Supernova = world({
		rest(0),
		{ 0.18, V(6, -8, 0), V(0.5, 0.75, -0.5), V(0.1, 1, 0), V(140, 0, -40), V(8, 8, 0), V(-14, -16, 0), V(16, 0, 0) },
		{ 0.4, V(2, -4, 0), V(0.55, 0.6, -0.6), V(0.15, 1, 0), V(128, 0, -46), V(10, 8, 0), V(-14, -16, 0), V(14, 0, 0) },
		{ 0.68, V(-34, 0, 0), V(0.3, -0.3, -0.9), V(-0.1, 1, -0.1), V(58, 34, 10), V(44, 10, -4), V(-36, -12, 4), V(-14, 0, 0) },
		{ 0.8, V(-38, 0, 0), V(0.25, -0.35, -0.9), V(-0.1, 1, -0.1), V(54, 38, 14), V(50, 10, -4), V(-38, -12, 4), V(-18, 0, 0) },
		{ 0.88, V(14, -6, 0), V(0.97, 0.3, -0.1), V(0.45, 0.9, 0), V(104, 0, -88), V(-12, 8, -8), V(-26, -18, 8), V(20, 0, 0), V(0, 0.5, 0) },
		{ 1.14, V(12, -8, 0), V(0.96, 0.26, -0.1), V(0.4, 0.92, 0), V(96, 0, -82), V(-8, 8, -7), V(-22, -18, 7), V(16, 0, 0) },
		rest(1.5),
	}),
	BuracoNegro = world({
		rest(0),
		{ 0.16, V(-4, -44, 2), V(0.7, -0.4, 0.2), V(0.1, 1, 0.1), V(38, 0, -22), V(20, 8, 0), V(-24, -24, 0), V(0, 18, 0) },
		{ 0.28, V(-8, -50, 3), V(0.72, -0.35, 0.3), V(0.1, 1, 0.15), V(30, 0, -20), V(26, 8, 0), V(-28, -24, 0), V(0, 20, 0) },
		{ 0.35, V(-20, 16, -2), V(0.12, 0.08, -1), V(-0.3, 0.55, -0.78), V(-24, 0, -34), V(46, 5, 0), V(-44, -18, 0), V(-4, 0, 0) },
		{ 0.5, V(-16, 26, -3), V(0.05, 0.25, -1), V(-0.75, 0.6, -0.3), V(-20, 0, -36), V(40, 5, 0), V(-42, -18, 0) },
		{ 0.68, V(-14, 22, -3), V(0.1, 0.2, -1), V(-0.7, 0.65, -0.3), V(-16, 0, -32), V(36, 5, 0), V(-38, -18, 0) },
		rest(1.05),
	}),
	Sagitario = world({
		rest(0),
		{ 0.14, V(-2, -50, 0), V(0.5, 0.2, -0.85), V(0, 0.9, -0.4), V(40, 0, -60), V(18, 12, -4), V(-22, -26, 4), V(0, 40, 0) },
		{ 0.3, V(3, -74, -3), V(0.75, 0.25, 0.25), V(0.15, 1, 0.1), V(6, 0, -92), V(22, 12, -8), V(-24, -30, 8), V(2, 64, 0) },
		{ 0.39, V(4, -76, -3), V(0.78, 0.25, 0.35), V(0.15, 1, 0.15), V(6, 0, -94), V(22, 12, -8), V(-24, -30, 8), V(2, 66, 0) },
		{ 0.43, V(-3, -68, 2), V(0.95, 0.3, 0.45), V(0.35, 0.95, 0.2), V(4, 0, -88), V(25, 12, -8), V(-26, -30, 8), V(0, 60, 0) },
		{ 0.52, V(-3, -56, 0), V(0.5, 0.25, -0.7), V(0, 0.95, -0.3), V(6, 0, -84), V(22, 12, -8), V(-24, -28, 8), V(0, 50, 0) },
		{ 0.64, V(4, -76, -3), V(0.78, 0.25, 0.35), V(0.15, 1, 0.15), V(6, 0, -94), V(22, 12, -8), V(-24, -30, 8), V(2, 66, 0) },
		{ 0.68, V(-3, -68, 2), V(0.95, 0.3, 0.45), V(0.35, 0.95, 0.2), V(4, 0, -88), V(25, 12, -8), V(-26, -30, 8), V(0, 60, 0) },
		{ 0.77, V(-3, -56, 0), V(0.5, 0.25, -0.7), V(0, 0.95, -0.3), V(6, 0, -84), V(22, 12, -8), V(-24, -28, 8), V(0, 50, 0) },
		{ 0.89, V(4, -76, -3), V(0.78, 0.25, 0.35), V(0.15, 1, 0.15), V(6, 0, -94), V(22, 12, -8), V(-24, -30, 8), V(2, 66, 0) },
		{ 0.93, V(-3, -68, 2), V(0.95, 0.3, 0.45), V(0.35, 0.95, 0.2), V(4, 0, -88), V(25, 12, -8), V(-26, -30, 8), V(0, 60, 0) },
		{ 1.04, V(-4, -50, 0), V(0.45, 0.2, -0.8), V(0, 0.95, -0.35), V(8, 0, -80), V(24, 12, -8), V(-26, -28, 8), V(0, 44, 0) },
		{ 1.28, V(8, -82, -6), V(0.8, 0.3, 0.5), V(0.15, 1, 0.2), V(12, 0, -98), V(30, 12, -10), V(-32, -32, 10), V(4, 72, 0) },
		{ 1.39, V(10, -84, -7), V(0.8, 0.32, 0.55), V(0.15, 1, 0.22), V(14, 0, -100), V(32, 12, -10), V(-34, -32, 10), V(4, 74, 0) },
		{ 1.44, V(-14, -58, 4), V(1, 0.45, 0.3), V(0.6, 0.8, 0.3), V(-4, 0, -84), V(42, 10, -8), V(-44, -28, 8), V(-4, 52, 0) },
		{ 1.75, V(-12, -58, 4), V(0.98, 0.35, 0.3), V(0.55, 0.83, 0.25), V(-2, 0, -76), V(38, 10, -8), V(-40, -28, 8), V(-2, 50, 0) },
		rest(2.15),
	}),
}
local ORBITA = world({
	rest(0),
	{ 0.3, V(-16, 30, 0), V(0.1, -0.1, -0.95), V(-0.3, 1, 0), V(70, 50, 0), V(24, 10, -4), V(-30, -10, 4), V(14, 0, 0), V(0, 0.4, 0) },
	{ 0.5, V(-10, 60, 0), V(-0.2, 0.1, -0.9), V(-0.6, 0.8, 0), V(60, 60, 0), V(10, 20, -4), V(-36, -10, 4), V(10, 0, 0), V(0, 0.8, 0) },
	{ 0.6, V(8, -40, 0), V(0.97, 0.2, -0.1), V(0.5, 0.86, 0), V(88, 0, -86), V(-14, 10, -6), V(-26, -20, 8), V(14, 0, 0), V(0, 1, 0) },
	{ 0.9, V(6, -52, 0), V(0.97, 0.15, 0), V(0.55, 0.83, 0), V(80, 0, -80), V(-10, 10, -6), V(-24, -20, 8), V(12, 0, 0), V(0, 0.8, 0) },
	rest(1.25),
})
local SEM_PESO = world({
	rest(0),
	{ 0.2, V(-14, 24, 0), V(0.6, -0.55, -0.3), V(0.1, 1, 0), V(40, 0, -30), V(20, 8, 0), V(-22, -16, 0), V(6, 0, 0) },
	{ 0.35, V(-10, -26, 0), V(0.65, -0.5, -0.1), V(0.15, 1, 0), V(88, 24, 0), V(30, 8, 0), V(-30, -20, 0) },
	{ 0.6, V(-6, -24, 0), V(0.65, -0.5, -0.1), V(0.15, 1, 0), V(84, 22, 0), V(26, 8, 0), V(-28, -20, 0) },
	{ 1, V(8, -20, 0), V(0.65, -0.5, -0.1), V(0.15, 1, 0), V(142, 14, 0), V(10, 8, 0), V(-18, -20, 0), V(12, 0, 0), V(0, 0.4, 0) },
	rest(1.35),
})
local CONSTELACAO = world({
	rest(0),
	{ 0.1, V(0, 30, 0), V(-0.3, 0.2, -0.9), V(-0.4, 0.5, -0.75), V(10, 0, -30), V(10, 8, 0), V(-16, -16, 0) },
	{ 0.2, V(4, -10, 0), V(0.4, 0.75, -0.5), V(0.2, 0.9, -0.4), V(14, 0, -36), V(12, 8, 0), V(-18, -16, 0), V(8, 0, 0), V(0, 0.3, 0) },
	{ 0.3, V(-4, -40, 0), V(0.9, 0.1, -0.4), V(0.7, 0.4, -0.6), V(20, 0, -40), V(14, 8, 0), V(-20, -16, 0), ZERO, V(0, 0.5, 0) },
	{ 0.4, V(-16, 10, 0), V(0.1, 0.1, -1), V(0, 0.4, -0.9), V(50, 0, -40), V(30, 8, 0), V(-32, -18, 0), ZERO, V(0, 0.5, 0) },
	{ 0.9, V(-12, 14, 0), V(0.1, 0.15, -1), V(0.1, 0.45, -0.9), V(70, 0, -46), V(26, 8, 0), V(-30, -18, 0), ZERO, V(0, 0.6, 0) },
	{ 1.2, V(-20, 24, 0), V(-0.2, -0.1, -0.95), V(-0.3, 0.3, -0.9), V(20, 0, -50), V(34, 8, 0), V(-36, -18, 0) },
	rest(1.5),
})
local CEU = world({
	{ 0, V(-22, 10, 0), V(0.14, 0.05, -1), V(0, 0.38, -0.92), V(60, 0, -28), V(44, 5, 0), V(-44, -18, 0) },
	{ 0.5, V(-2, -10, 0), V(0.45, -0.6, -0.5), V(0, 1, 0), V(14, 0, -10), V(8, 5, 0), V(-10, -16, 0) },
	{ 0.85, V(-4, -10, 0), V(0.45, -0.6, -0.5), V(0, 1, 0), V(30, 0, -14), V(8, 5, 0), V(-10, -16, 0), V(-10, 0, 0) },
	{ 1.15, V(10, -6, 0), V(0.7, -0.3, -0.4), V(0.1, 1, 0), V(168, 0, -20), V(-6, 6, -4), V(-16, -12, 4), V(26, 0, 0), V(0, 1, 0) },
	{ 1.65, V(8, -6, 0), V(0.7, -0.3, -0.4), V(0.1, 1, 0), V(160, 0, -26), V(-10, 6, -4), V(-12, -12, 4), V(24, 0, 0), V(0, 1.3, 0) },
	-- fecha a mao: os planetas param em fila
	{ 1.95, V(-4, -16, 0), V(0.65, -0.4, -0.4), V(0.1, 1, 0), V(96, 12, 0), V(4, 6, -4), V(-14, -12, 4), V(4, 0, 0), V(0, 1.2, 0) },
	{ 2.6, V(-2, -10, 0), V(0.65, -0.4, -0.4), V(0.1, 1, 0), V(92, 22, 0), V(2, 6, -4), V(-16, -12, 4), V(4, 0, 0), V(0, 1.2, 0) },
	-- o primeiro: joga a mao da esquerda para a frente
	{ 2.85, V(8, 26, 0), V(0.6, -0.45, -0.3), V(0.1, 1, 0), V(136, 0, -58), V(-8, 6, -4), V(6, -12, 4), V(8, 0, 0), V(0, 1.3, 0) },
	{ 3.1, V(-16, -24, 0), V(0.75, -0.3, -0.1), V(0.2, 0.97, 0), V(88, 24, 0), V(20, 6, -4), V(-30, -12, 4), V(6, 0, 0), V(0, 1.1, 0) },
	{ 3.8, V(-12, -20, 0), V(0.75, -0.3, -0.1), V(0.2, 0.97, 0), V(84, 18, 0), V(16, 6, -4), V(-26, -12, 4), V(4, 0, 0), V(0, 1.2, 0) },
	-- o segundo: vem de tras do corpo, pela direita
	{ 4, V(4, -40, 0), V(0.75, -0.2, 0.2), V(0.2, 0.97, 0), V(78, 52, 0), V(6, 6, -4), V(-16, -12, 4), V(4, 0, 0), V(0, 1.3, 0) },
	{ 4.22, V(-10, 18, 0), V(0.6, -0.45, -0.4), V(0.1, 1, 0), V(92, 0, -44), V(-22, 6, -4), V(18, -12, 4), V(6, 0, 0), V(0, 1.1, 0) },
	{ 4.75, V(-8, 14, 0), V(0.6, -0.45, -0.4), V(0.1, 1, 0), V(88, 0, -38), V(-18, 6, -4), V(14, -12, 4), V(4, 0, 0), V(0, 1.2, 0) },
	-- o terceiro: do alto para baixo
	{ 4.95, V(14, 0, 0), V(0.65, -0.4, -0.3), V(0.1, 1, 0), V(176, 0, -14), V(-14, 6, -4), V(-10, -12, 4), V(22, 0, 0), V(0, 1.5, 0) },
	{ 5.3, V(12, 0, 0), V(0.65, -0.4, -0.3), V(0.1, 1, 0), V(170, 0, -14), V(-12, 6, -4), V(-10, -12, 4), V(20, 0, 0), V(0, 1.6, 0) },
	{ 5.52, V(-24, -10, 0), V(0.75, -0.3, -0.1), V(0.2, 0.97, 0), V(56, 10, 0), V(30, 6, -4), V(-36, -12, 4), V(-4, 0, 0), V(0, 1, 0) },
	{ 5.85, V(-20, -8, 0), V(0.7, -0.35, -0.2), V(0.15, 0.98, 0), V(50, 6, -6), V(26, 6, -4), V(-32, -12, 4), V(-2, 0, 0), V(0, 1, 0) },
	-- o ultimo: cajado e mao erguidos, o corpo todo puxando o peso para cima
	{ 6.3, V(16, -4, 0), V(0.45, 0.85, -0.2), V(0.15, 0.98, -0.1), V(168, 0, -30), V(-16, 6, -4), V(-22, -12, 4), V(28, 0, 0), V(0, 1.9, 0) },
	{ 7.25, V(18, -4, 0), V(0.45, 0.88, -0.1), V(0.1, 0.98, 0.1), V(174, 0, -26), V(-18, 6, -4), V(-24, -12, 4), V(26, 0, 0), V(0, 2.2, 0) },
	-- desce a mao devagar, com o planeta em cima do alvo
	{ 7.55, V(-8, -12, 0), V(0.7, -0.1, -0.4), V(0.1, 1, 0), V(118, 8, 0), V(8, 6, -4), V(-18, -12, 4), V(2, 0, 0), V(0, 1.4, 0) },
	{ 7.98, V(-10, -14, 0), V(0.65, -0.35, -0.4), V(0.1, 1, 0), V(104, 8, 0), V(8, 6, -4), V(-18, -12, 4), V(0, 0, 0), V(0, 0.8, 0) },
	-- o estalo
	{ 8.18, V(8, -34, 0), V(0.9, 0, -0.3), V(0.3, 0.95, 0), V(84, 0, -74), V(18, 6, -4), V(-22, -12, 4), V(6, 0, 0), V(0, 0.4, 0) },
	{ 9, V(4, -30, 0), V(0.85, -0.1, -0.3), V(0.25, 0.96, 0), V(70, 0, -66), V(18, 6, 0), V(-22, -14, 0) },
	rest(9.5),
})
-- aponta a mao para o chao e fecha o punho: as maos saem da cova
local MAOS = world({
	{ 0, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
	{ 0.18, V(8, 20, 3), V(0.6, -0.45, -0.3), V(0.1, 1, 0.1), V(150, 0, -20), V(-8, 14, 0), V(10, -14, 0), V(12, 0, 0) },
	{ 0.35, V(-36, -18, 0), V(0.7, -0.4, 0.2), V(0.25, 0.95, 0.1), V(62, 20, 0), V(50, 5, 0), V(-48, -20, 0), V(18, 0, 0) },
	{ 0.5, V(-34, -18, 0), V(0.7, -0.4, 0.2), V(0.25, 0.95, 0.1), V(58, 20, 0), V(48, 5, 0), V(-46, -20, 0), V(18, 0, 0) },
	{ 0.64, V(-4, -10, 0), V(0.6, -0.5, -0.1), V(0.1, 1, 0), V(112, 10, -6), V(26, 5, 0), V(-26, -20, 0), V(6, 0, 0) },
	{ 0.95, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
})
-- Cortejo, abertura: a lanterna desce ate o chao e solta a alma em 0.34
local CORTEJO_ABRE = world({
	{ 0, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
	{ 0.16, V(10, -24, 4), V(0.45, 0.6, 0.3), V(0.1, 0.85, 0.5), V(70, 0, -30), V(20, 8, 0), V(-26, -22, 0), V(6, 10, 0) },
	{ 0.34, V(-44, 14, 0), V(0.2, -0.25, -0.95), V(0, -0.5, -0.87), V(-30, 0, -50), V(56, 5, 0), V(-54, -18, 0), V(26, 0, 0) },
	{ 1.5, V(-42, 14, 0), V(0.2, -0.22, -0.95), V(0, -0.46, -0.89), V(-26, 0, -46), V(54, 5, 0), V(-52, -18, 0), V(26, 0, 0) },
	{ 1.9, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
})
-- a cena: fecha o caixao com a mao, rege a marcha como um maestro cansado e bate o cajado uma vez em 4.7
local CORTEJO = world({
	{ 0, V(-30, -10, 0), V(0.5, -0.45, -0.7), V(0, 1, -0.1), V(70, 10, -10), V(44, 5, 0), V(-44, -18, 0), V(16, 0, 0) },
	{ 0.6, V(-8, -14, 0), V(0.5, -0.5, -0.6), V(0, 1, 0), V(116, 0, -34), V(20, 8, 0), V(-22, -20, 0), V(4, 0, 0) },
	{ 0.92, V(-20, -6, 0), V(0.5, -0.5, -0.6), V(0, 1, 0), V(58, 24, 0), V(30, 8, 0), V(-32, -20, 0), V(8, 0, 0) },
	{ 1.35, V(-10, 10, 4), V(0.5, -0.4, -0.75), V(0.18, 1, 0), V(96, 0, -48), V(10, 8, 0), V(-12, -18, 0), V(-4, -10, -6) },
	{ 1.95, V(-10, -14, -4), V(0.35, -0.4, -0.8), V(-0.18, 1, 0), V(66, 14, -4), V(14, 8, 0), V(-14, -18, 0), V(-4, 10, 6) },
	{ 2.55, V(-10, 10, 4), V(0.5, -0.4, -0.75), V(0.18, 1, 0), V(104, 0, -52), V(10, 8, 0), V(-12, -18, 0), V(-4, -10, -6) },
	{ 3.1, V(-16, -8, 0), V(0.4, -0.45, -0.75), V(0, 1, 0), V(50, 10, -6), V(16, 8, 0), V(-18, -18, 0), V(4, 0, 0) },
	{ 3.85, V(16, -12, 0), V(0.3, 0.9, -0.3), V(0, 1, 0.05), V(168, 0, -30), V(16, 8, 0), V(-24, -20, 0), V(20, 0, 0) },
	{ 4.5, V(20, -12, 0), V(0.3, 0.95, -0.15), V(0, 1, 0.1), V(174, 0, -34), V(20, 8, 0), V(-28, -20, 0), V(24, 0, 0), V(0, 0.15, 0) },
	{ 4.68, V(-36, -8, 0), V(0.35, -0.35, -0.87), V(0, 1, 0), V(-36, 0, -62), V(56, 5, 0), V(-54, -18, 0), V(20, 0, 0) },
	{ 5.6, V(-32, -8, 0), V(0.35, -0.32, -0.87), V(0, 1, 0), V(-30, 0, -56), V(52, 5, 0), V(-50, -18, 0), V(22, 0, 0) },
	{ 6.1, V(-6, -14, 0), V(0.5, -0.6, -0.5), V(0, 1, -0.1), V(10, 0, -14), V(14, 5, 0), V(-15, -22, 0) },
})
-- Porte: como cada arma e carregada parado, andando e correndo; so o braco direito, por cima das outras poses.
local function carry(arm, blade)
	return {
		length = 2, loop = true, priority = Enum.AnimationPriority.Action, ground = "clamp", so = { "Right Arm" },
		fn = function(t)
			local sway = ori(2 * math.sin(TAU * t / 2), 0, math.sin(TAU * t / 2))
			return {
				torso = CFrame.identity, head = CFrame.identity, la = CFrame.identity, ll = CFrame.identity, rl = CFrame.identity,
				ra = sway * armTo(arm, blade), blade = sway * blade.Unit,
			}
		end,
	}
end

-- Geada. Parado, a katana fica baixa ao lado do corpo.
local COLD = { V(-5, -16, 0), V(0.5, -0.76, -0.3), V(0.3, 0.12, -0.95), V(10, 0, -12), V(14, 5, 0), V(-15, -24, 0) }
local function calm(t)
	return { t, table.unpack(COLD) }
end
-- Sopro Branco: recolhe atras do corpo e corta de baixo para cima em 0.55 s
local SOPRO = world({
	calm(0),
	{ 0.18, V(-18, -58, 6), V(0.75, -0.5, 0.45), V(0.5, -0.2, 0.84), V(70, 0, -20), V(44, 10, 0), V(-44, -28, 0), V(4, 26, 0), V(0, -0.2, 0) },
	{ 0.47, V(-26, -74, 8), V(0.7, -0.55, 0.45), V(0.3, -0.3, 0.9), V(86, 0, -20), V(58, 10, 0), V(-54, -28, 0), V(8, 36, 0), V(0, -0.4, 0) },
	{ 0.55, V(-4, 26, -4), V(0.05, 0, -1), V(-0.2, 0.25, -0.95), V(-30, 0, -50), V(44, 5, 0), V(-48, -20, 0), V(-2, 0, 0), V(0, -0.1, 0) },
	{ 0.64, V(12, 54, -6), V(-0.35, 0.75, -0.55), V(-0.6, 0.78, 0.15), V(-52, 0, -56), V(34, 5, 0), V(-42, -20, 0), V(4, -14, 0) },
	{ 0.92, V(10, 50, -6), V(-0.35, 0.72, -0.58), V(-0.6, 0.78, 0.12), V(-46, 0, -52), V(32, 5, 0), V(-40, -20, 0), V(4, -14, 0) },
	calm(1.25),
})
-- Lua Branca: ergue a espada com a ponta para baixo e a crava no chao, de joelho, em 0.6 s
local LUA = world({
	calm(0),
	{ 0.22, V(8, -6, 0), V(0.18, 0.72, -0.66), V(0, -1, -0.12), V(126, 0, 16), V(14, 8, 0), V(-16, -20, 0), V(-4, 0, 0) },
	{ 0.5, V(13, -4, 0), V(0.18, 0.84, -0.5), V(0, -1, -0.05), V(140, 0, 16), V(-6, 8, 0), V(-24, -20, 0), V(6, 0, 0), V(0, 0.35, 0) },
	{ 0.6, V(-28, 4, 0), V(0.2, -0.3, -0.94), V(0, -1, -0.1), V(60, 0, 22), V(80, 5, 0), V(-60, -8, 0), V(2, 0, 0), V(0, -0.9, 0) },
	{ 1.15, V(-25, 4, 0), V(0.2, -0.3, -0.94), V(0, -1, -0.1), V(56, 0, 22), V(78, 5, 0), V(-60, -8, 0), V(14, 0, 0), V(0, -0.88, 0) },
	calm(1.55),
})
-- Lotus: a mao esquerda bate no chao em 0.35 s
local LOTUS = world({
	calm(0),
	{ 0.2, V(6, 20, 4), V(0.72, -0.6, 0.3), V(0.7, 0.15, 0.7), V(156, 0, -18), V(22, 8, 0), V(-26, -20, 0), V(6, -8, 0), V(0, 0.15, 0) },
	{ 0.35, V(-50, -26, -6), V(0.8, 0.05, 0.6), V(0.55, 0.5, 0.68), V(70, 0, 8), V(82, 5, 0), V(-62, -10, 0), V(36, 12, 0), V(0, -0.95, 0) },
	{ 0.75, V(-46, -24, -6), V(0.8, 0.02, 0.6), V(0.55, 0.5, 0.68), V(66, 0, 8), V(80, 5, 0), V(-60, -10, 0), V(38, 12, 0), V(0, -0.92, 0) },
	calm(1.1),
})
-- Dragao de Neve: a lamina aponta para o ceu enquanto o floco se abre e, em 0.7 s, para a frente
local DRAGAO = world({
	calm(0),
	{ 0.22, V(6, -18, 3), V(0.3, 0.88, -0.35), V(0.05, 1, 0.05), V(-16, 0, -44), V(18, 12, -6), V(-20, -22, 8), V(12, 8, 0) },
	{ 0.56, V(13, -28, 4), V(0.34, 0.93, 0.12), V(0.08, 0.95, 0.3), V(-34, 0, -58), V(24, 12, -6), V(-28, -22, 8), V(16, 12, 0) },
	{ 0.7, V(-26, 28, -3), V(0.05, 0.05, -1), V(0, 0.05, -1), V(-54, 0, -46), V(54, 5, 0), V(-54, -20, 0), V(-6, 0, 0), V(0, -0.2, 0) },
	{ 0.85, V(-22, 26, -3), V(0.06, 0.1, -1), V(0, 0.08, -1), V(-60, 0, -42), V(50, 5, 0), V(-51, -20, 0), V(-4, 0, 0), V(0, -0.15, 0) },
	{ 1.5, V(-20, 24, -3), V(0.07, 0.14, -1), V(0, 0.14, -1), V(-52, 0, -38), V(47, 5, 0), V(-48, -20, 0), V(2, 0, 0) },
	calm(1.9),
})
-- Asas do Inverno, a cena: a espada no chao, as asas se abrem (0.95), ele sobe (2.05), chama o dragao (2.7), aponta (3.72),
-- desce de costas para o alvo (4.5) e toca o chao com a ponta (5.3). O corpo viaja pela animacao.
local ASAS = world({
	{ 0, V(-38, 10, 0), V(0.12, -0.62, -0.78), V(0, -0.5, -0.87), V(-46, 0, -42), V(52, 5, 0), V(-52, -18, 0), V(24, 0, 0) },
	{ 0.5, V(-36, 8, 0), V(0.12, -0.62, -0.78), V(0, -0.5, -0.87), V(-40, 0, -40), V(50, 5, 0), V(-50, -18, 0), V(26, 0, 0) },
	{ 0.9, V(-32, 0, 0), V(-0.15, -0.45, -0.9), V(-0.25, -0.75, -0.6), V(62, 0, 34), V(44, 5, 0), V(-40, -10, 0), V(-6, 0, 0), V(0, -0.5, 0) },
	{ 1.25, V(16, 0, 0), V(0.82, -0.5, 0.15), V(0.7, -0.7, -0.2), V(-14, 0, -64), V(14, 12, -8), V(-18, -12, 8), V(20, 0, 0), V(0, 0.1, 0) },
	{ 1.75, V(13, 0, 0), V(0.8, -0.55, 0.12), V(0.7, -0.7, -0.2), V(-10, 0, -58), V(12, 12, -8), V(-16, -12, 8), V(10, 0, 0) },
	{ 1.98, V(-26, 0, 0), V(0.7, -0.55, 0.45), V(0.5, -0.8, 0.3), V(-50, 0, -40), V(66, 8, 0), V(-36, -10, 0), V(24, 0, 0), V(0, -0.8, 0) },
	{ 2.14, V(8, 0, 0), V(0.5, -0.85, 0.1), V(0.3, -0.95, 0), V(-14, 0, -30), V(-8, 4, -3), V(-16, -4, 3), V(16, 0, 0), V(0, 3.5, 0) },
	{ 2.5, V(6, 0, 0), V(0.66, -0.7, -0.15), V(0.5, -0.8, -0.2), V(4, 0, -48), V(18, 5, -4), V(-34, -5, 4), V(4, 0, 0), V(0, 9, 0) },
	{ 2.8, V(8, -8, 0), V(0.5, 0.2, -0.85), V(0.1, 0.95, -0.25), V(0, 0, -56), V(22, 5, -4), V(-36, -5, 4), V(8, 0, 0), V(0, 9.3, 0) },
	{ 3.1, V(13, -12, 2), V(0.28, 0.95, -0.05), V(0.03, 1, 0.08), V(-14, 0, -70), V(24, 5, -4), V(-38, -5, 4), V(16, 4, 0), V(0, 9.5, 0) },
	{ 3.62, V(14, -18, 3), V(0.3, 0.94, 0.1), V(0.05, 0.95, 0.25), V(-18, 0, -74), V(26, 5, -4), V(-40, -5, 4), V(14, 6, 0), V(0, 9.2, 0) },
	{ 3.76, V(-34, 24, -3), V(0.02, -0.35, -0.94), V(0, -0.45, -0.9), V(-50, 0, -56), V(36, 5, -2), V(-30, -5, 2), V(10, 0, 0), V(0, 9, 0) },
	{ 4.1, V(-36, 24, -3), V(0.02, -0.4, -0.92), V(0, -0.5, -0.87), V(-54, 0, -52), V(38, 5, -2), V(-28, -5, 2), V(10, 0, 0), V(0, 8.6, 0) },
	{ 4.36, V(-10, 110, 0), V(0.1, -0.6, 0.5), V(0.2, -0.3, 0.9), V(-20, 0, -56), V(30, 5, 0), V(-26, -8, 0), V(6, 0, 0), V(0, 2.4, 0) },
	{ 4.5, V(-24, 180, 0), V(-0.55, -0.66, 0.5), V(-0.5, -0.25, 0.83), V(-24, 0, -46), V(66, 5, 0), V(-48, -8, 0), V(-8, 0, 0), V(0, -0.75, 0) },
	{ 4.72, V(-14, 180, 0), V(-0.55, -0.7, 0.45), V(-0.5, -0.2, 0.84), V(-12, 0, -30), V(40, 5, 0), V(-30, -8, 0), V(-10, 0, 0), V(0, -0.35, 0) },
	{ 5.0, V(-2, 184, 0), V(-0.3, -0.35, 0.88), V(0.02, 0.98, 0.1), V(4, 0, -14), V(10, 6, 0), V(-10, -8, 0), V(-12, 0, 0) },
	{ 5.18, V(-2, 184, 0), V(-0.3, -0.3, 0.9), V(0, -0.98, 0.15), V(4, 0, -14), V(10, 6, 0), V(-10, -8, 0), V(-14, 0, 0) },
	{ 5.3, V(-6, 184, 0), V(-0.3, -0.62, 0.74), V(0, -1, 0.08), V(4, 0, -14), V(12, 6, 0), V(-12, -8, 0), V(-16, 0, 0) },
	{ 6.3, V(-4, 186, 0), V(-0.3, -0.62, 0.74), V(0, -1, 0.08), V(4, 0, -12), V(11, 6, 0), V(-11, -8, 0), V(-12, 0, 0) },
	{ 6.9, V(-5, 344, 0), V(0.5, -0.76, -0.3), V(0.3, 0.12, -0.95), V(10, 0, -12), V(14, 5, 0), V(-15, -24, 0) },
})
local LOOSE = { arm = V(0.2, -0.97, -0.08), blade = V(0, -0.1, -1) }

-- Espadao, com as duas maos no cabo. Linha: { t, tronco, palma direita (no tronco), lamina, fio, pernaE, pernaD, cabeca, deslocamento }.
-- Lamina e fio em direcoes do mundo; fio = false deita a lamina no plano do chao, para os cortes de lado.
local function espadao(rows)
	local keys = {}
	for i, r in rows do
		local blade, edge = aim(r[2], r[4], r[5] or Vector3.yAxis:Cross(r[4]))
		keys[i] = { t = r[1], torso = r[2], grip = r[3], blade = blade, edge = edge, la = ZERO, ll = r[6], rl = r[7], head = r[8] or ZERO, off = r[9] or ZERO }
	end
	return keys
end
local function round(angle, y) -- direcao a `angle` graus para a direita da frente, com a altura y
	local a, k = math.rad(angle), math.sqrt(1 - y * y)
	return V(math.sin(a) * k, y, -math.cos(a) * k)
end
local UP = V(0, 1, 0)
local LOW = { grip = V(0.3, -0.62, -1.25), blade = round(48, -0.17) } -- guarda baixa: a ponta quase no chao, a frente e a direita
local function low(t)
	return { t, V(-6, 12, 0), LOW.grip, LOW.blade, UP, V(-17, 20, -3), V(16, -8, 4) }
end
-- talho largo da direita para a esquerda, com o corpo inteiro
local ESPADAO = {}
ESPADAO[1] = espadao({
	low(0),
	{ 0.13, V(-4, -62, 5), V(0.7, -0.1, -0.95), round(146, 0.3), false, V(28, 8, 0), V(-34, -30, 0) },
	{ 0.2, V(-12, -12, 1), V(0.35, -0.15, -1.35), round(72, 0.06), false, V(36, 6, 0), V(-40, -28, 0) },
	{ 0.26, V(-18, 26, -3), V(0, -0.2, -1.6), round(0, 0), false, V(42, 6, 0), V(-45, -24, 0) },
	{ 0.32, V(-19, 52, -5), V(-0.3, -0.25, -1.4), round(-98, -0.04), false, V(45, 8, 0), V(-48, -20, 0) },
	{ 0.46, V(-15, 66, -5), V(-0.45, -0.3, -1.15), round(-138, -0.06), false, V(43, 10, 0), V(-46, -18, 0) },
	{ 0.66, V(-13, 62, -4), V(-0.45, -0.34, -1.12), round(-134, -0.08), false, V(39, 10, 0), V(-42, -18, 0) },
	-- a volta: a ponta desce e varre o chao ate a guarda, com um passo
	{ 0.86, V(-16, 46, -2), V(-0.25, -0.52, -1.3), round(-82, -0.2), false, V(26, 12, 0), V(-22, -16, 0), V(3, -8, 0) },
	{ 1.03, V(-11, 24, 1), V(0.1, -0.64, -1.35), round(-4, -0.23), V(-0.7, 0.7, 0.06), V(2, 17, -2), V(0, -11, 2), V(2, -4, 0) },
	low(1.25),
})
-- a volta, da esquerda para a direita, trocando o pe da frente
ESPADAO[2] = espadao({
	{ 0, V(-13, 62, -4), V(-0.45, -0.3, -1.12), round(-134, -0.06), false, V(36, 10, 0), V(-38, -18, 0) },
	{ 0.1, V(-6, 74, -3), V(-0.45, -0.05, -1.05), round(-152, 0.22), false, V(12, 14, 0), V(-10, -8, 0) },
	{ 0.18, V(-13, 24, 2), V(-0.15, -0.12, -1.45), round(-74, 0.08), false, V(-24, 22, 0), V(28, -6, 0) },
	{ 0.24, V(-17, -14, 4), V(0.15, -0.14, -1.6), round(12, 0.02), false, V(-38, 24, 0), V(38, -8, 0) },
	{ 0.3, V(-16, -42, 6), V(0.45, -0.1, -1.4), round(98, 0.05), false, V(-44, 25, 0), V(42, -10, 0) },
	{ 0.45, V(-11, -60, 6), V(0.7, -0.15, -1), round(142, 0.1), false, V(-42, 25, 0), V(40, -12, 0) },
	{ 0.66, V(-10, -57, 5), V(0.7, -0.2, -1), round(138, 0.06), false, V(-38, 25, 0), V(36, -12, 0) },
	{ 0.85, V(-13, -36, 3), V(0.6, -0.48, -1.12), round(114, -0.13), false, V(-32, 24, -1), V(30, -11, 2), V(3, 8, 0) },
	{ 1.02, V(-9, -6, 1), V(0.42, -0.64, -1.22), round(76, -0.2), V(-0.2, 0.7, -0.68), V(-24, 22, -2), V(22, -9, 3), V(2, 3, 0) },
	low(1.22),
})
-- arrasta a ponta pelo chao e sobe rasgando
ESPADAO[3] = espadao({
	{ 0, V(-10, -57, 5), V(0.7, -0.25, -1), round(138, 0.04), false, V(-34, 25, 0), V(33, -12, 0) },
	{ 0.14, V(-30, -60, 10), V(0.66, -0.7, -0.95), round(134, -0.2), false, V(40, 10, 0), V(-40, -30, 0), V(4, 10, 0), V(0, -0.1, 0) },
	{ 0.22, V(-20, -10, 4), V(0.32, -0.5, -1.4), round(52, -0.2), V(-0.4, 0.9, -0.9), V(46, 6, 0), V(-46, -26, 0) },
	{ 0.28, V(-2, 24, -4), V(0, 0.15, -1.55), V(-0.1, 0.5, -0.86), V(-0.38, 0.75, 0.48), V(40, 8, 0), V(-44, -22, 0) },
	{ 0.34, V(9, 42, -7), V(-0.1, 0.8, -1.2), V(-0.35, 0.93, -0.1), V(-0.25, 0, 0.95), V(33, 10, 0), V(-40, -18, 0), V(6, 0, 0), V(0, 0.15, 0) },
	{ 0.5, V(11, 46, -7), V(-0.05, 1.02, -1), V(-0.36, 0.9, 0.25), V(-0.15, -0.3, 0.93), V(30, 10, 0), V(-36, -18, 0), V(8, 0, 0) },
	{ 0.7, V(10, 42, -6), V(-0.05, 1, -1), V(-0.34, 0.92, 0.2), V(-0.15, -0.26, 0.93), V(28, 10, 0), V(-33, -18, 0), V(6, 0, 0) },
	{ 0.92, V(0, 30, -3), V(0.1, 0.5, -1.28), V(0.05, 0.72, -0.69), V(-0.1, 0.5, 0.85), V(18, 13, 0), V(-18, -15, 1), V(4, -4, 0) },
	{ 1.1, V(-12, 15, 0), V(0.3, -0.42, -1.36), V(0.55, 0.02, -0.83), UP, V(0, 17, -2), V(0, -11, 3), V(-2, -2, 0) },
	low(1.34),
})
-- salta com o espadao atras da cabeca e racha o chao
ESPADAO[4] = espadao({
	{ 0, V(9, 40, -6), V(-0.05, 1, -1), V(-0.34, 0.92, 0.2), V(-0.15, -0.26, 0.93), V(26, 10, 0), V(-30, -18, 0) },
	{ 0.1, V(-12, 10, 0), V(0.15, 1.1, -0.95), V(0, 0.9, 0.44), V(0, -0.44, 0.9), V(44, 8, 0), V(-30, -14, 0), V(0, 0, 0), V(0, -0.3, 0) },
	{ 0.24, V(18, -8, 3), V(0.35, 1.5, -0.55), V(0.08, 0.6, 0.8), V(0, -0.8, 0.6), V(-22, 6, 0), V(-48, -8, 0), V(-6, 0, 0), V(0, 1.5, 0) },
	{ 0.32, V(12, 0, 0), V(0.2, 1.4, -0.9), V(0, 0.93, -0.37), V(0, 0.37, 0.93), V(30, 5, 0), V(-54, -10, 0), V(-10, 0, 0), V(0, 1.3, 0) },
	{ 0.38, V(-22, 6, 0), V(0.05, 0.25, -1.65), V(0, 0.3, -0.95), V(0, 0.95, 0.3), V(50, 5, 0), V(-54, -16, 0), V(-8, 0, 0), V(0, 0.4, 0) },
	{ 0.43, V(-46, 8, 0), V(0.05, -0.4, -1.5), V(0, -0.13, -0.99), V(0, 0.99, -0.13), V(60, 5, 0), V(-60, -18, 0), V(-4, 0, 0) },
	{ 0.5, V(-50, 8, 0), V(0.05, -0.45, -1.5), V(0, -0.12, -0.99), V(0, 0.99, -0.12), V(63, 5, 0), V(-62, -18, 0), V(-6, 0, 0) },
	{ 0.82, V(-46, 8, 0), V(0.05, -0.42, -1.5), V(0, -0.12, -0.99), V(0, 0.99, -0.12), V(60, 5, 0), V(-60, -18, 0), V(2, 0, 0) },
	low(1.15),
})
-- Voo da Fenix, a final: dois talhos largos e um que sobe (0.8, 1.3 e 1.95), a espada diante do rosto enquanto o fogo se junta, erguida
-- quando a ave abre as asas (4.05) e o golpe que a solta (4.7). Depois baixa a lamina e espera; a ave passa por cima em 7.05.
-- As habilidades da Sentenca. Veredito: a lamina sobe por tras da cabeca e desce em 0.62 s; Tribunal: crava a espada de ponta em 0.6 s;
-- Carcere: a ponta arrasta no chao e joga o fogo para a frente em 0.35 s; Pena Tripla: talho, volta e salto (0.38, 0.8 e 1.36 s).
local SENTENCA = {
	Veredito = espadao({
		low(0),
		{ 0.16, V(6, -16, 3), V(0.35, 0.7, -1.1), V(0.15, 0.95, -0.25), V(0, 0.25, 0.97), V(24, 8, 0), V(-30, -24, 0), V(-4, 8, 0) },
		{ 0.3, V(16, -18, 3), V(0.32, 1.4, -0.65), V(0.06, 0.72, 0.69), V(0, -0.69, 0.72), V(32, 8, 0), V(-40, -24, 0), V(-8, 8, 0) },
		{ 0.5, V(21, -14, 3), V(0.22, 1.5, -0.5), V(0.05, 0.5, 0.86), V(0, -0.86, 0.5), V(38, 8, 0), V(-45, -24, 0), V(-8, 6, 0), V(0, 0.2, 0) },
		{ 0.56, V(6, -2, 0), V(0.15, 1.32, -0.95), V(0, 0.92, -0.39), V(0, 0.39, 0.92), V(46, 6, 0), V(-50, -20, 0), V(-6, 0, 0), V(0, 0.15, 0) },
		{ 0.6, V(-22, 5, 0), V(0.05, 0.25, -1.65), V(0, 0.3, -0.95), V(0, 0.95, 0.3), V(54, 5, 0), V(-56, -17, 0), V(0, 0, 0) },
		{ 0.64, V(-44, 7, 0), V(0.05, -0.38, -1.5), V(0, -0.11, -0.99), V(0, 0.99, -0.11), V(61, 5, 0), V(-60, -18, 0), V(10, 0, 0) },
		{ 0.72, V(-48, 7, 0), V(0.05, -0.45, -1.48), V(0, -0.12, -0.99), V(0, 0.99, -0.12), V(63, 5, 0), V(-62, -18, 0), V(14, 0, 0) },
		{ 1.08, V(-43, 7, 0), V(0.05, -0.42, -1.5), V(0, -0.11, -0.99), V(0, 0.99, -0.11), V(59, 5, 0), V(-58, -18, 0), V(20, 0, 0) },
		low(1.5),
	}),
	Tribunal = espadao({
		low(0),
		{ 0.2, V(4, -2, 0), V(0.15, 0.62, -1.25), V(0.25, -0.9, -0.36), V(0.9, 0.25, -0.05), V(6, 12, -4), V(-10, -16, 4), V(2, 0, 0) },
		{ 0.46, V(15, 0, 0), V(0.06, 1.42, -0.85), V(0, -1, -0.04), V(1, 0, 0), V(-6, 10, -4), V(-22, -18, 4), V(14, 0, 0), V(0, 0.5, 0) },
		{ 0.54, V(2, 0, 0), V(0.06, 0.9, -1.25), V(0, -1, -0.04), V(1, 0, 0), V(30, 8, -2), V(-34, -14, 2), V(6, 0, 0), V(0, 0.2, 0) },
		{ 0.6, V(-27, 0, 0), V(0.05, 0, -1.5), V(0, -1, -0.05), V(1, 0, 0), V(72, 5, 0), V(-58, -8, 0), V(4, 0, 0) },
		{ 0.7, V(-30, 0, 0), V(0.05, -0.08, -1.5), V(0, -1, -0.05), V(1, 0, 0), V(75, 5, 0), V(-60, -8, 0), V(8, 0, 0) },
		{ 1.3, V(-25, 0, 0), V(0.05, 0, -1.5), V(0, -1, -0.05), V(1, 0, 0), V(70, 5, 0), V(-58, -8, 0), V(24, 0, 0) },
		{ 1.55, V(-8, 4, 0), V(0.12, 0.35, -1.35), V(0.2, -0.85, -0.5), V(0.9, 0.2, 0.1), V(20, 14, -2), V(-20, -12, 4), V(6, 0, 0) },
		low(1.85),
	}),
	Carcere = espadao({
		low(0),
		{ 0.17, V(-30, -58, 10), V(0.66, -0.7, -0.95), round(134, -0.2), false, V(40, 10, 0), V(-40, -30, 0), V(4, 14, 0), V(0, -0.1, 0) },
		{ 0.27, V(-22, -14, 4), V(0.34, -0.52, -1.4), round(56, -0.2), V(-0.4, 0.9, -0.9), V(48, 6, 0), V(-47, -26, 0), V(6, 0, 0) },
		{ 0.33, V(-6, 20, -3), V(0.02, 0, -1.58), V(-0.08, 0.28, -0.95), V(-0.35, 0.85, 0.35), V(46, 7, 0), V(-47, -23, 0) },
		{ 0.4, V(6, 38, -6), V(-0.08, 0.72, -1.28), V(-0.3, 0.92, -0.25), V(-0.28, 0.1, 0.95), V(40, 9, 0), V(-44, -19, 0), V(2, -6, 0) },
		{ 0.75, V(8, 40, -6), V(-0.05, 0.9, -1.12), V(-0.32, 0.93, 0.1), V(-0.2, -0.15, 0.95), V(36, 10, 0), V(-40, -18, 0), V(2, -8, 0) },
		low(1.15),
	}),
	PenaTripla = espadao({
		low(0),
		{ 0.18, V(-4, -62, 5), V(0.7, -0.1, -0.95), round(146, 0.3), false, V(28, 8, 0), V(-34, -30, 0) },
		{ 0.28, V(-5, -66, 5), V(0.7, -0.08, -0.95), round(150, 0.32), false, V(30, 8, 0), V(-36, -30, 0) },
		{ 0.34, V(-14, -12, 1), V(0.35, -0.15, -1.35), round(72, 0.06), false, V(40, 6, 0), V(-44, -28, 0) },
		{ 0.38, V(-20, 26, -3), V(0, -0.2, -1.6), round(0, 0), false, V(46, 6, 0), V(-48, -24, 0) },
		{ 0.43, V(-21, 54, -5), V(-0.3, -0.25, -1.4), round(-98, -0.04), false, V(48, 8, 0), V(-50, -20, 0) },
		{ 0.54, V(-15, 68, -5), V(-0.45, -0.3, -1.15), round(-138, -0.02), false, V(42, 10, 0), V(-45, -18, 0) },
		-- a volta, com um passo
		{ 0.66, V(-6, 78, -3), V(-0.45, -0.05, -1.05), round(-152, 0.22), false, V(12, 14, 0), V(-10, -8, 0) },
		{ 0.75, V(-15, 24, 2), V(-0.15, -0.12, -1.45), round(-74, 0.08), false, V(-28, 22, 0), V(32, -6, 0) },
		{ 0.8, V(-20, -14, 4), V(0.15, -0.14, -1.6), round(12, 0.02), false, V(-43, 24, 0), V(43, -8, 0) },
		{ 0.85, V(-18, -44, 6), V(0.45, -0.1, -1.4), round(98, 0.05), false, V(-47, 25, 0), V(45, -10, 0) },
		{ 0.94, V(-10, -56, 6), V(0.65, 0.05, -1.05), round(138, 0.2), false, V(-36, 24, 0), V(34, -12, 0) },
		-- recolhe por tras, salta e racha o chao
		{ 1.06, V(-14, -16, 2), V(0.35, 1.05, -0.9), V(0.25, 0.8, 0.55), V(0, -0.55, 0.8), V(46, 8, 0), V(-20, -14, 0), V(4, 8, 0) },
		{ 1.2, V(20, -8, 3), V(0.3, 1.5, -0.5), V(0.06, 0.52, 0.85), V(0, -0.85, 0.52), V(-24, 6, 0), V(-50, -8, 0), V(-6, 0, 0), V(0, 2, 0) },
		{ 1.27, V(12, 0, 0), V(0.2, 1.4, -0.9), V(0, 0.93, -0.37), V(0, 0.37, 0.93), V(30, 5, 0), V(-54, -10, 0), V(-10, 0, 0), V(0, 1.7, 0) },
		{ 1.32, V(-22, 6, 0), V(0.05, 0.25, -1.65), V(0, 0.3, -0.95), V(0, 0.95, 0.3), V(50, 5, 0), V(-54, -16, 0), V(-8, 0, 0), V(0, 0.6, 0) },
		{ 1.36, V(-46, 8, 0), V(0.05, -0.4, -1.5), V(0, -0.13, -0.99), V(0, 0.99, -0.13), V(60, 5, 0), V(-60, -18, 0), V(-2, 0, 0) },
		{ 1.44, V(-50, 8, 0), V(0.05, -0.45, -1.5), V(0, -0.12, -0.99), V(0, 0.99, -0.12), V(63, 5, 0), V(-62, -18, 0), V(4, 0, 0) },
		{ 1.75, V(-45, 8, 0), V(0.05, -0.42, -1.5), V(0, -0.12, -0.99), V(0, 0.99, -0.12), V(60, 5, 0), V(-60, -18, 0), V(12, 0, 0) },
		low(2.15),
	}),
}
SENTENCA.FenixAbre = espadao({
	low(0),
	{ 0.16, V(14, -14, 3), V(0.35, 1.15, -0.85), V(0.05, 0.7, 0.7), V(0, -0.7, 0.7), V(30, 8, 0), V(-34, -24, 0), V(-6, 6, 0) },
	{ 0.25, V(-10, -2, 0), V(0.1, 0.3, -1.6), V(0, 0.45, -0.9), V(0, 0.9, 0.45), V(42, 5, 0), V(-44, -20, 0) },
	{ 0.32, V(-34, 6, 0), V(0.1, -0.5, -1.45), V(0, -0.5, -0.87), V(0, 0.87, -0.5), V(50, 5, 0), V(-50, -18, 0), V(20, 0, 0) },
	{ 0.44, V(-38, 8, 0), V(0.1, -0.58, -1.42), V(0, -0.55, -0.84), V(0, 0.84, -0.55), V(54, 5, 0), V(-53, -18, 0), V(22, 0, 0) },
	{ 1.5, V(-35, 7, 0), V(0.1, -0.54, -1.42), V(0, -0.52, -0.85), V(0, 0.85, -0.52), V(51, 5, 0), V(-51, -18, 0), V(20, 0, 0) },
	low(2),
})
SENTENCA.VooDaFenix = espadao({
	{ 0, V(-36, 7, 0), V(0.1, -0.54, -1.42), V(0, -0.52, -0.85), V(0, 0.85, -0.52), V(51, 5, 0), V(-51, -18, 0), V(20, 0, 0) },
	{ 0.3, V(-38, 4, 0), V(0.12, -0.56, -1.4), V(0.05, -0.54, -0.84), V(0, 0.84, -0.54), V(54, 5, 0), V(-54, -18, 0), V(18, 0, 0) },
	-- da direita para a esquerda
	{ 0.58, V(-4, -66, 5), V(0.7, -0.1, -0.95), round(148, 0.3), false, V(28, 8, 0), V(-34, -30, 0) },
	{ 0.66, V(-5, -66, 5), V(0.7, -0.08, -0.95), round(150, 0.32), false, V(28, 8, 0), V(-34, -30, 0) },
	{ 0.74, V(-12, -12, 1), V(0.35, -0.15, -1.35), round(72, 0.06), false, V(36, 6, 0), V(-40, -28, 0) },
	{ 0.8, V(-18, 26, -3), V(0, -0.2, -1.6), round(0, 0), false, V(42, 6, 0), V(-45, -24, 0) },
	{ 0.86, V(-19, 52, -5), V(-0.3, -0.25, -1.4), round(-98, -0.04), false, V(45, 8, 0), V(-48, -20, 0) },
	{ 1, V(-15, 66, -5), V(-0.45, -0.3, -1.15), round(-138, -0.06), false, V(43, 10, 0), V(-46, -18, 0) },
	-- a volta
	{ 1.14, V(-6, 76, -3), V(-0.45, -0.05, -1.05), round(-152, 0.22), false, V(12, 14, 0), V(-10, -8, 0) },
	{ 1.24, V(-13, 24, 2), V(-0.15, -0.12, -1.45), round(-74, 0.08), false, V(-24, 22, 0), V(28, -6, 0) },
	{ 1.3, V(-17, -14, 4), V(0.15, -0.14, -1.6), round(12, 0.02), false, V(-38, 24, 0), V(38, -8, 0) },
	{ 1.36, V(-16, -42, 6), V(0.45, -0.1, -1.4), round(98, 0.05), false, V(-44, 25, 0), V(42, -10, 0) },
	{ 1.5, V(-11, -60, 6), V(0.7, -0.15, -1), round(142, 0.1), false, V(-42, 25, 0), V(40, -12, 0) },
	-- arrasta a ponta e sobe, erguendo o alvo
	{ 1.76, V(-32, -62, 10), V(0.66, -0.7, -0.95), round(134, -0.2), false, V(40, 10, 0), V(-40, -30, 0), V(4, 10, 0), V(0, -0.1, 0) },
	{ 1.88, V(-20, -10, 4), V(0.32, -0.5, -1.4), round(52, -0.2), V(-0.4, 0.9, -0.9), V(46, 6, 0), V(-46, -26, 0) },
	{ 1.95, V(-2, 24, -4), V(0, 0.15, -1.55), V(-0.1, 0.5, -0.86), V(-0.38, 0.75, 0.48), V(40, 8, 0), V(-44, -22, 0) },
	{ 2.02, V(9, 42, -7), V(-0.1, 0.8, -1.2), V(-0.35, 0.93, -0.1), V(-0.25, 0, 0.95), V(33, 10, 0), V(-40, -18, 0), V(6, 0, 0), V(0, 0.3, 0) },
	{ 2.22, V(11, 46, -7), V(-0.05, 1.02, -1), V(-0.36, 0.9, 0.25), V(-0.15, -0.3, 0.93), V(30, 10, 0), V(-36, -18, 0), V(10, 0, 0) },
	-- a lamina desce pela direita e vai para tras; ele se torce todo e afunda enquanto o fogo se junta nela
	{ 2.46, V(5, 8, -2), V(0.4, 0.8, -1.1), round(70, 0.72), false, V(20, 12, 0), V(-24, -18, 0), V(4, 0, 0) },
	{ 2.64, V(-4, -34, 3), V(0.68, 0.25, -1.05), round(118, 0.4), false, V(26, 10, 0), V(-30, -24, 0) },
	{ 2.9, V(-14, -68, 8), V(0.78, -0.22, -0.86), round(154, 0.02), false, V(40, 10, 0), V(-44, -32, 0) },
	{ 3.25, V(-19, -76, 10), V(0.82, -0.38, -0.76), round(164, -0.1), false, V(47, 10, 0), V(-50, -34, 0), V(4, 0, 0) },
	{ 4.2, V(-22, -79, 11), V(0.84, -0.42, -0.72), round(167, -0.12), false, V(51, 10, 0), V(-53, -34, 0), V(6, 0, 0) },
	{ 4.5, V(-25, -84, 12), V(0.86, -0.46, -0.66), round(172, -0.14), false, V(55, 10, 0), V(-56, -34, 0), V(4, 0, 0) },
	-- o golpe largo, com um passo inteiro para a frente: a ave sai dele
	{ 4.62, V(-18, -58, 6), V(0.7, -0.2, -0.95), round(138, 0.02), false, V(34, 8, 0), V(-52, -32, 0), ZERO, V(0, 0, -0.5) },
	{ 4.7, V(-18, -14, 1), V(0.35, -0.12, -1.4), round(70, 0.04), false, V(50, 6, 0), V(-54, -28, 0), ZERO, V(0, 0, -1.3) },
	{ 4.76, V(-22, 28, -4), V(0, -0.14, -1.62), round(0, 0.04), false, V(58, 6, 0), V(-58, -24, 0), ZERO, V(0, 0, -1.8) },
	{ 4.83, V(-22, 58, -6), V(-0.32, -0.14, -1.4), round(-100, 0.08), false, V(60, 8, 0), V(-60, -20, 0), ZERO, V(0, 0, -2) },
	{ 4.98, V(-17, 76, -7), V(-0.46, -0.06, -1.08), round(-148, 0.18), false, V(58, 10, 0), V(-58, -18, 0), ZERO, V(0, 0, -2) },
	{ 5.7, V(-14, 72, -6), V(-0.46, -0.1, -1.08), round(-144, 0.14), false, V(54, 10, 0), V(-55, -18, 0), V(2, 0, 0), V(0, 0, -2) },
	-- baixa a lamina e se levanta, olhando ela ir
	{ 6.15, V(-12, 46, -2), V(-0.25, -0.52, -1.3), round(-82, -0.2), false, V(26, 12, 0), V(-28, -16, 0), V(4, 0, 0), V(0, 0, -1.2) },
	{ 6.6, V(-4, 14, 0), LOW.grip, LOW.blade, UP, V(-15, 20, -3), V(15, -8, 4), V(6, 0, 0) },
	{ 7.1, V(-8, 12, 0), LOW.grip, LOW.blade, UP, V(-19, 20, -3), V(19, -8, 4), V(4, 0, 0) },
	{ 7.42, V(7, 10, 0), LOW.grip, LOW.blade, UP, V(-26, 20, -3), V(24, -8, 4), V(-8, 0, 0) },
	{ 7.8, V(-8, 12, 0), LOW.grip, LOW.blade, UP, V(-20, 20, -3), V(18, -8, 4), V(4, 0, 0) },
	low(8.8),
})
-- Foice, tambem com as duas maos. No lugar do fio vai a ponta: para onde a lamina curva aponta ("E" esquerda, "D" direita do cabo, ou
-- uma direcao do mundo). Entre um corte e a volta a lamina passa por cima, girando no cabo.
-- As maos ficam bem separadas: a palma (terceiro valor) e o meio do caminho entre elas. m = V(mao direita no cabo, distancia entre
-- as maos): na armada a mao sobe para perto da lamina, e no corte escorrega para baixo e a foice alcanca mais longe.
local function foice(rows)
	local keys = {}
	for i, r in rows do
		local tip = if r[5] == "E" then UP:Cross(r[4]) elseif r[5] == "D" then -UP:Cross(r[4]) else r[5]
		local blade, edge = aim(r[2], r[4], -tip)
		local m = r.m or if type(r[5]) == "string" then V(0.5, 1.75, 0) else V(SCYTHE[1], SCYTHE[2], 0)
		keys[i] = {
			t = r[1], torso = r[2], grip = r[3] + blade.Unit * m.Y / 2, blade = blade, edge = edge, la = ZERO, ll = r[6], rl = r[7], head = r[8] or ZERO, off = r[9] or ZERO,
			mao = V(0, 0, -m.X), outra = V(0, 0, m.Y - m.X), extra = ZERO, corpo = { -3, 1.8 },
		}
	end
	return keys
end
-- guarda da foice (nos eixos do tronco): haste na diagonal na frente do corpo, lamina em arco por cima da cabeca
local WATCH = { torso = V(-6, -14, 0), center = V(0.2, -0.3, -1.12), blade = V(0.6, 0.78, 0.16), tip = V(-0.78, 0.62, 0.1), ll = V(16, 8, -3), rl = V(-17, -24, 4) }
local function reaper(t, turn, off)
	local torso = WATCH.torso + V(0, turn or 0, 0)
	local r = ori(torso.X, torso.Y, torso.Z)
	return { t, torso, WATCH.center, r * WATCH.blade, r * WATCH.tip, WATCH.ll + V(0, turn or 0, 0), WATCH.rl + V(0, turn or 0, 0), V(0, turn or 0, 0), off }
end
-- Tesoura. Parada, a mao direita a segura pelo pescoco, atras do corpo; para bater, cada mao entra numa argola e os bracos abrem e
-- fecham as laminas. Linha como a da foice, com a (graus de abertura), s (1 = so a mao direita, no pescoco; ai o terceiro valor e a
-- palma direita, e nao o meio das argolas) e la (braco esquerdo solto). No lugar da ponta vai para onde olha a metade negra.
local SHEARS = { branca = V(0, 0, 0), negra = V(0, 1.3, 0), pescoco = V(0, 0.65, -1.42) }
local function tesoura(rows)
	local keys = {}
	for i, r in rows do
		local s, a = r.s or 0, r.a or 0
		local blade, edge = aim(r[2], r[4], if r[5] == "E" then UP:Cross(r[4]) else r[5])
		local mao = SHEARS.branca:Lerp(SHEARS.pescoco, s)
		local _, across = grasp(blade, edge, { mao = mao, outra = SHEARS.negra, abre = a })
		keys[i] = {
			t = r[1], torso = r[2], grip = r[3] - across * (1 - s) / 2, blade = blade, edge = edge, la = r.la or V(-6, 0, -14), ll = r[6], rl = r[7], head = r[8] or ZERO, off = r[9] or ZERO,
			mao = mao, outra = SHEARS.negra, extra = V(a, s, 0), tesoura = true,
		}
	end
	return keys
end
-- atras do corpo (nos eixos do tronco): argolas para fora, a direita; laminas descendo para a esquerda, por tras das pernas
local BEHIND = { torso = V(-2, 12, 0), palm = V(1.5, -0.62, 0.72), blade = V(-0.82, -0.42, 0.4), edge = V(-0.42, 0.9, 0), ll = V(7, 14, -3), rl = V(-9, -16, 5), la = V(-5, 0, -11) }
local function tucked(t, turn, off)
	local torso = BEHIND.torso + V(0, turn or 0, 0)
	local r = ori(torso.X, torso.Y, torso.Z)
	return { t, torso, BEHIND.palm, r * BEHIND.blade, r * BEHIND.edge, BEHIND.ll + V(0, turn or 0, 0), BEHIND.rl + V(0, turn or 0, 0), V(0, turn or 0, 0), off, s = 1, la = BEHIND.la }
end
-- a volta para tras: larga a argola da esquerda e leva a tesoura pela direita
local function turning(t, turn)
	local y = turn or 0
	return { t, V(-5, y - 20, 1), V(1.62, -0.45, -0.1), ori(0, y, 0) * round(112, -0.28), V(0, 0.9, -0.4), V(12, y + 10, 0), V(-14, y - 20, 0), V(0, y, 0), a = 6, s = 1, la = V(12, 0, -22) }
end
-- talho largo com as laminas quase fechadas: sai de tras do corpo com uma mao e a outra entra na argola no meio do caminho
local TESOURA, FOICE = {}, {} -- em tabelas: o modulo ja esta perto do limite de variaveis locais
TESOURA[1] = tesoura({
	tucked(0),
	{ 0.11, V(-7, -60, 5), V(1.62, -0.12, 0.42), round(150, 0.1), "E", V(26, 8, 0), V(-32, -32, 0), a = 4, s = 1, la = V(46, 0, -18) },
	{ 0.18, V(-13, -16, 2), V(0.75, -0.12, -1.1), round(74, 0.03), "E", V(36, 6, 0), V(-40, -28, 0), a = 10, s = 0.25, la = V(50, 0, -6) },
	{ 0.23, V(-18, 26, -3), V(0, -0.15, -1.5), round(-4, 0), "E", V(43, 6, 0), V(-46, -24, 0), a = 14 },
	{ 0.29, V(-19, 56, -5), V(-0.35, -0.15, -1.3), round(-86, 0), "E", V(46, 8, 0), V(-49, -20, 0), a = 10 },
	{ 0.43, V(-15, 68, -5), V(-0.45, -0.15, -1.15), round(-118, 0.06), "E", V(43, 10, 0), V(-46, -18, 0), a = 6 },
	{ 0.62, V(-12, 60, -4), V(-0.4, -0.15, -1.15), round(-112, 0.08), "E", V(37, 10, 0), V(-40, -18, 0), a = 6 },
	{ 0.8, V(-9, 20, 0), V(0.3, -0.3, -1.3), round(10, -0.2), "E", V(24, 10, 0), V(-26, -18, 0), a = 10, s = 0.4, la = V(40, 0, -10) },
	turning(0.94),
	tucked(1.12),
})
-- abre a boca com os bracos afastados, avanca e morde
TESOURA[2] = tesoura({
	{ 0, V(-14, 64, -4), V(-0.42, -0.15, -1.15), round(-114, 0.06), "E", V(36, 10, 0), V(-38, -18, 0), a = 6 },
	{ 0.11, V(0, 26, 0), V(-0.1, 0, -0.95), round(-22, 0.06), "E", V(8, 12, 0), V(-20, -14, 0), V(-4, 8, 0), a = 64 },
	{ 0.18, V(6, 4, 0), V(0, 0.02, -0.92), round(0, 0.03), "E", V(-16, 10, 0), V(-14, -8, 0), V(-6, 0, 0), a = 84 },
	{ 0.25, V(-20, 0, 0), V(0, -0.1, -1.5), round(0, 0), "E", V(36, 6, 0), V(-36, -14, 0), a = 74 },
	{ 0.29, V(-27, -2, 0), V(0, -0.12, -1.75), round(0, -0.02), "E", V(48, 6, 0), V(-48, -16, 0), V(-4, 0, 0), a = 2 },
	{ 0.34, V(-28, -2, 0), V(0, -0.14, -1.72), round(0, -0.03), "E", V(49, 6, 0), V(-49, -16, 0), V(-4, 0, 0), a = 8 },
	{ 0.48, V(-25, -2, 0), V(0, -0.15, -1.66), round(0, -0.04), "E", V(46, 6, 0), V(-46, -16, 0), a = 4 },
	{ 0.64, V(-20, -4, 0), V(0.1, -0.2, -1.5), round(12, -0.08), "E", V(38, 8, 0), V(-38, -16, 0), a = 6 },
	turning(0.86),
	tucked(1.06),
})
-- recolhe embaixo, a direita, e rasga para cima, abrindo e fechando no alto
TESOURA[3] = tesoura({
	{ 0, V(-22, -2, 0), V(0, -0.15, -1.6), round(4, -0.05), "E", V(42, 6, 0), V(-42, -16, 0), a = 6 },
	{ 0.12, V(-24, -56, 9), V(0.72, -0.6, -0.95), round(118, -0.16), "E", V(30, 8, 0), V(-30, -34, 0), V(6, 14, 0), V(0, -0.35, 0), a = 26 },
	{ 0.19, V(-16, -14, 4), V(0.4, -0.55, -1.3), round(48, -0.22), V(-0.7, 0.5, -0.5), V(40, 6, 0), V(-38, -28, 0), V(4, 6, 0), V(0, -0.3, 0), a = 58 },
	{ 0.25, V(2, 22, -3), V(0.05, 0.45, -1.5), V(-0.1, 0.36, -0.93), V(-0.95, 0.1, 0.14), V(34, 8, 0), V(-40, -22, 0), V(8, 0, 0), a = 60 },
	{ 0.3, V(12, 34, -5), V(-0.05, 1.05, -1.25), V(-0.16, 0.86, -0.48), V(-0.95, -0.24, -0.1), V(28, 10, 0), V(-36, -18, 0), V(12, 0, 0), V(0, 0.15, 0), a = 4 },
	{ 0.44, V(13, 38, -6), V(-0.08, 1.15, -1.1), V(-0.2, 0.96, -0.18), V(-0.94, -0.26, 0), V(26, 12, 0), V(-34, -16, 0), V(12, 0, 0), a = 8 },
	{ 0.62, V(8, 30, -4), V(0, 0.9, -1.15), V(-0.1, 0.97, -0.2), V(-0.95, -0.2, 0), V(22, 12, 0), V(-28, -16, 0), V(8, 0, 0), a = 8 },
	{ 0.8, V(-2, 0, 0), V(0.5, 0.3, -1.2), V(0.55, 0.5, -0.66), V(-0.5, 0.86, 0), V(16, 10, 0), V(-20, -18, 0), a = 10, s = 0.5, la = V(40, 0, -12) },
	turning(0.94),
	tucked(1.12),
})
-- o corte: salta, escancara as laminas com os bracos abertos, segura e fecha tudo no alvo
TESOURA[4] = tesoura({
	{ 0, V(8, 24, -3), V(0, 0.9, -1.15), V(-0.1, 0.97, -0.2), V(-0.95, -0.2, 0), V(22, 12, 0), V(-28, -16, 0), V(8, 0, 0), a = 8 },
	{ 0.12, V(-12, 4, 0), V(0, 0.25, -1.2), V(0, 0.5, -0.86), "E", V(44, 8, 0), V(-20, -12, 0), V(0, 0, 0), V(0, -0.4, 0), a = 40 },
	{ 0.25, V(14, 0, 0), V(0, 0.3, -0.92), V(0, 0.16, -0.98), "E", V(34, 8, -4), V(-38, -10, 4), V(-8, 0, 0), V(0, 1.5, 0), a = 96 },
	{ 0.37, V(17, 0, 0), V(0, 0.3, -0.86), V(0, 0.1, -1), "E", V(30, 8, -4), V(-44, -10, 4), V(-10, 0, 0), V(0, 1.7, 0), a = 104 },
	{ 0.44, V(-16, 0, 0), V(0, 0, -1.4), V(0, -0.05, -1), "E", V(46, 6, 0), V(-50, -12, 0), V(-4, 0, 0), V(0, 0.5, 0), a = 96 },
	{ 0.48, V(-34, 0, 0), V(0, -0.15, -1.75), V(0, -0.1, -1), "E", V(60, 5, 0), V(-58, -16, 0), V(-2, 0, 0), a = 0 },
	{ 0.54, V(-36, 0, 0), V(0, -0.17, -1.72), V(0, -0.11, -1), "E", V(62, 5, 0), V(-60, -16, 0), V(-2, 0, 0), a = 6 },
	{ 0.76, V(-33, 0, 0), V(0, -0.18, -1.66), V(0, -0.1, -1), "E", V(58, 5, 0), V(-57, -16, 0), a = 2 },
	{ 0.92, V(-18, -6, 0), V(0.3, -0.2, -1.4), round(30, -0.1), "E", V(36, 8, 0), V(-36, -18, 0), a = 8, s = 0.3, la = V(44, 0, -8) },
	turning(1.1),
	tucked(1.3),
})
-- As outras habilidades da Atropos. Linha de Corte: abre rente ao chao e fecha em 0.6, com mais duas tesouradas; Ponto Cruz: ergue aberta
-- e corta o no no chao em 0.6; Casulo: arremessa a agulha em 0.35 e puxa; Retalhos: fecha em 0.36, 0.5, 0.64, 0.78 e, no salto, em 1.12.
TESOURA.skills = {
	LinhaDeCorte = tesoura({
		tucked(0),
		{ 0.11, V(-7, -60, 5), V(1.62, -0.12, 0.42), round(150, 0.1), "E", V(26, 8, 0), V(-32, -32, 0), a = 4, s = 1, la = V(46, 0, -18) },
		{ 0.2, V(-8, -14, 2), V(0.5, -0.12, -1.05), round(50, 0), "E", V(30, 8, 0), V(-34, -24, 0), a = 30, s = 0.15, la = V(50, 0, -6) },
		{ 0.3, V(-4, 2, 0), V(0, -0.1, -0.98), round(0, -0.05), "E", V(40, 10, -3), V(-40, -14, 3), V(-4, 0, 0), a = 84 },
		{ 0.52, V(-9, 0, 0), V(0, -0.22, -0.95), round(0, -0.1), "E", V(52, 10, -3), V(-48, -14, 3), V(2, 0, 0), a = 98 },
		{ 0.6, V(-31, 0, 0), V(0, -0.22, -1.72), round(0, -0.08), "E", V(60, 6, 0), V(-57, -16, 0), V(-4, 0, 0), a = 0 },
		{ 0.68, V(-27, 0, 0), V(0, -0.2, -1.5), round(0, -0.08), "E", V(57, 6, 0), V(-55, -16, 0), V(-4, 0, 0), a = 46 },
		{ 0.75, V(-31, 0, 0), V(0, -0.22, -1.7), round(0, -0.08), "E", V(60, 6, 0), V(-57, -16, 0), V(-2, 0, 0), a = 0 },
		{ 0.84, V(-27, 0, 0), V(0, -0.2, -1.46), round(0, -0.07), "E", V(57, 6, 0), V(-55, -16, 0), V(-2, 0, 0), a = 54 },
		{ 0.98, V(-33, 0, 0), V(0, -0.22, -1.74), round(0, -0.08), "E", V(61, 6, 0), V(-58, -16, 0), a = 0 },
		{ 1.18, V(-30, 0, 0), V(0, -0.2, -1.66), round(0, -0.08), "E", V(58, 6, 0), V(-56, -16, 0), V(4, 0, 0), a = 3 },
		{ 1.34, V(-16, -8, 0), V(0.3, -0.2, -1.4), round(30, -0.1), "E", V(34, 8, 0), V(-34, -18, 0), a = 8, s = 0.3, la = V(44, 0, -8) },
		turning(1.5),
		tucked(1.7),
	}),
	PontoCruz = tesoura({
		tucked(0),
		{ 0.11, V(-7, -60, 5), V(1.62, -0.12, 0.42), round(150, 0.1), "E", V(26, 8, 0), V(-32, -32, 0), a = 4, s = 1, la = V(46, 0, -18) },
		{ 0.22, V(0, -8, 0), V(0.3, 0.3, -1.15), V(0.12, 0.6, -0.78), "E", V(18, 10, -3), V(-20, -18, 3), V(-4, 0, 0), a = 40 },
		{ 0.36, V(9, 0, 0), V(0, 0.55, -1.02), V(0, 0.95, -0.3), "E", V(14, 12, -5), V(-16, -14, 5), V(6, 0, 0), V(0, 0.15, 0), a = 88 },
		{ 0.5, V(12, 0, 0), V(0, 0.66, -0.98), V(0, 0.97, -0.24), "E", V(-4, 12, -5), V(-22, -14, 5), V(10, 0, 0), V(0, 0.6, 0), a = 100 },
		{ 0.55, V(-12, 0, 0), V(0, 0.05, -1.4), V(0, 0.1, -1), "E", V(44, 8, 0), V(-44, -12, 0), V(4, 0, 0), V(0, 0.25, 0), a = 96 },
		{ 0.6, V(-36, 0, 0), V(0, -0.3, -1.62), V(0, -0.62, -0.78), "E", V(68, 5, 0), V(-58, -12, 0), V(4, 0, 0), a = 74 },
		{ 0.72, V(-41, 0, 0), V(0, -0.38, -1.62), V(0, -0.68, -0.73), "E", V(72, 5, 0), V(-60, -12, 0), V(6, 0, 0), a = 0 },
		{ 0.8, V(-40, 0, 0), V(0, -0.36, -1.62), V(0, -0.67, -0.74), "E", V(71, 5, 0), V(-60, -12, 0), V(8, 0, 0), a = 7 },
		{ 1.16, V(-36, 0, 0), V(0, -0.34, -1.6), V(0, -0.64, -0.76), "E", V(67, 5, 0), V(-57, -12, 0), V(14, 0, 0), a = 2 },
		{ 1.34, V(-18, -6, 0), V(0.3, -0.2, -1.4), round(30, -0.1), "E", V(36, 8, 0), V(-36, -18, 0), a = 8, s = 0.3, la = V(44, 0, -8) },
		turning(1.52),
		tucked(1.72),
	}),
	Casulo = tesoura({
		tucked(0),
		{ 0.2, V(-6, 48, 4), BEHIND.palm, ori(-6, 48, 4) * BEHIND.blade, ori(-6, 48, 4) * BEHIND.edge, V(-14, 30, 0), V(24, 10, 0), V(0, -6, 0), V(0, -0.15, 0), s = 1, la = V(-62, 0, -24) },
		{ 0.35, V(-20, -34, -4), BEHIND.palm, ori(-20, -34, -4) * BEHIND.blade, ori(-20, -34, -4) * BEHIND.edge, V(44, -6, 0), V(-42, -26, 0), V(2, 8, 0), s = 1, la = V(98, 0, 10) },
		{ 0.5, V(-22, -36, -4), BEHIND.palm, ori(-22, -36, -4) * BEHIND.blade, ori(-22, -36, -4) * BEHIND.edge, V(46, -6, 0), V(-44, -26, 0), V(2, 8, 0), s = 1, la = V(90, 0, 4) },
		{ 0.66, V(4, 30, 4), BEHIND.palm, ori(4, 30, 4) * BEHIND.blade, ori(4, 30, 4) * BEHIND.edge, V(34, 16, 0), V(-30, -14, 0), V(4, -6, 0), s = 1, la = V(58, 0, -42) },
		{ 0.9, V(5, 32, 4), BEHIND.palm, ori(5, 32, 4) * BEHIND.blade, ori(5, 32, 4) * BEHIND.edge, V(34, 16, 0), V(-30, -14, 0), V(4, -6, 0), s = 1, la = V(52, 0, -46) },
		tucked(1.25),
	}),
	Retalhos = tesoura({
		tucked(0),
		{ 0.1, V(-7, -60, 5), V(1.62, -0.12, 0.42), round(150, 0.1), "E", V(26, 8, 0), V(-32, -32, 0), a = 4, s = 1, la = V(46, 0, -18) },
		{ 0.19, V(-4, -14, 2), V(0.5, -0.05, -1.05), round(50, 0.03), "E", V(24, 8, 0), V(-30, -24, 0), a = 30, s = 0.15, la = V(50, 0, -6) },
		{ 0.28, V(5, 0, 0), V(0, 0.02, -0.94), round(0, 0.03), "E", V(-16, 10, 0), V(-14, -8, 0), V(-5, 0, 0), a = 84 },
		{ 0.36, V(-22, 0, 0), V(0, -0.1, -1.68), round(0, 0), "E", V(44, 6, 0), V(-44, -16, 0), a = 0 },
		{ 0.43, V(-8, -22, 4), V(0.25, 0, -1.1), round(16, 0.05), V(-0.78, 0.6, -0.2), V(18, 8, 0), V(-36, -22, 0), a = 78 },
		{ 0.5, V(-22, -16, 3), V(0.2, -0.08, -1.66), round(8, 0), V(-0.78, 0.6, -0.1), V(44, 6, 0), V(-46, -22, 0), a = 0 },
		{ 0.57, V(-8, 20, -4), V(-0.2, 0, -1.1), round(-16, 0.05), V(-0.78, -0.6, 0.2), V(-10, 10, 0), V(8, -6, 0), a = 80 },
		{ 0.64, V(-22, 15, -3), V(-0.15, -0.08, -1.66), round(-8, 0), V(-0.78, -0.6, 0.1), V(-44, 12, 0), V(44, -4, 0), a = 0 },
		{ 0.71, V(-7, 0, 0), V(0, 0, -1.08), round(0, 0.05), "E", V(6, 10, 0), V(-12, -8, 0), a = 84 },
		{ 0.78, V(-24, 0, 0), V(0, -0.1, -1.7), round(0, 0), "E", V(48, 6, 0), V(-48, -16, 0), a = 0 },
		-- o salto com a tesoura escancarada
		{ 0.94, V(12, 0, 0), V(0, 0.28, -0.92), V(0, 0.16, -0.98), "E", V(30, 8, -4), V(-36, -10, 4), V(-8, 0, 0), V(0, 1.3, 0), a = 98 },
		{ 1.04, V(15, 0, 0), V(0, 0.3, -0.87), V(0, 0.1, -1), "E", V(26, 8, -4), V(-44, -10, 4), V(-10, 0, 0), V(0, 1.3, 0), a = 106 },
		{ 1.08, V(-14, 0, 0), V(0, 0, -1.4), V(0, -0.04, -1), "E", V(46, 6, 0), V(-50, -12, 0), V(-4, 0, 0), V(0, 0.4, 0), a = 94 },
		{ 1.12, V(-34, 0, 0), V(0, -0.15, -1.75), V(0, -0.1, -1), "E", V(60, 5, 0), V(-58, -16, 0), V(-2, 0, 0), a = 0 },
		{ 1.18, V(-36, 0, 0), V(0, -0.17, -1.72), V(0, -0.11, -1), "E", V(62, 5, 0), V(-60, -16, 0), V(-2, 0, 0), a = 6 },
		{ 1.44, V(-33, 0, 0), V(0, -0.18, -1.66), V(0, -0.1, -1), "E", V(58, 5, 0), V(-57, -16, 0), a = 2 },
		{ 1.6, V(-18, -6, 0), V(0.3, -0.2, -1.4), round(30, -0.1), "E", V(36, 8, 0), V(-36, -18, 0), a = 8, s = 0.3, la = V(44, 0, -8) },
		turning(1.76),
		tucked(1.96),
	}),
}
-- Ultimo Fio, a final. Abertura: a tesoura fica atras do corpo e a mao esquerda arremessa a agulha em 0.34
TESOURA.abre = tesoura({
	tucked(0),
	{ 0.18, V(-6, 48, 4), BEHIND.palm, ori(-6, 48, 4) * BEHIND.blade, ori(-6, 48, 4) * BEHIND.edge, V(-14, 30, 0), V(24, 10, 0), V(0, -6, 0), V(0, -0.15, 0), s = 1, la = V(-62, 0, -24) },
	{ 0.34, V(-20, -34, -4), BEHIND.palm, ori(-20, -34, -4) * BEHIND.blade, ori(-20, -34, -4) * BEHIND.edge, V(44, -6, 0), V(-42, -26, 0), V(2, 8, 0), s = 1, la = V(98, 0, 10) },
	{ 0.5, V(-22, -38, -4), BEHIND.palm, ori(-22, -38, -4) * BEHIND.blade, ori(-22, -38, -4) * BEHIND.edge, V(46, -6, 0), V(-44, -26, 0), V(2, 8, 0), s = 1, la = V(92, 0, 6) },
	{ 1.5, V(-20, -36, -4), BEHIND.palm, ori(-20, -36, -4) * BEHIND.blade, ori(-20, -36, -4) * BEHIND.edge, V(44, -6, 0), V(-42, -26, 0), V(2, 8, 0), s = 1, la = V(90, 0, 6) },
	tucked(1.9),
})
-- A cena: a mao puxa o fio e o alvo sobe como marionete; cinco passagens costuram uma estrela em volta dele (centro 12 a frente, raio
-- 12); ele para de costas no lugar de onde saiu, ergue a tesoura aberta e a fecha em 4.38. Segundos e pontas iguais a EfeitosTesoura.
do
	local rows = {
		{ 0, V(-22, -38, -4), BEHIND.palm, ori(-22, -38, -4) * BEHIND.blade, ori(-22, -38, -4) * BEHIND.edge, V(46, -6, 0), V(-44, -26, 0), V(2, 8, 0), s = 1, la = V(92, 0, 6) },
		{ 0.3, V(-24, -36, -4), BEHIND.palm, ori(-24, -36, -4) * BEHIND.blade, ori(-24, -36, -4) * BEHIND.edge, V(48, -6, 0), V(-46, -26, 0), V(2, 8, 0), s = 1, la = V(84, 0, 4) },
		{ 0.5, V(10, 22, 4), BEHIND.palm, ori(10, 22, 4) * BEHIND.blade, ori(10, 22, 4) * BEHIND.edge, V(20, 20, 0), V(-16, -14, 0), V(16, 4, 0), s = 1, la = V(172, 0, -16) },
		{ 0.76, V(12, 24, 4), BEHIND.palm, ori(12, 24, 4) * BEHIND.blade, ori(12, 24, 4) * BEHIND.edge, V(20, 20, 0), V(-16, -14, 0), V(18, 4, 0), s = 1, la = V(176, 0, -18) },
	}
	local GO, LAND, HIGH = { 1.06, 1.4, 1.7, 1.96, 2.2 }, { 1.2, 1.53, 1.82, 2.07, 2.36 }, { 0, 4, 1.4, 4.6, 2, 0 }
	local function corner(k)
		local a = math.rad(144 * k)
		return V(12 * math.sin(a), HIGH[k + 1], -12 + 12 * math.cos(a))
	end
	local function ahead(yaw, up)
		return ori(0, yaw, 0) * round(0, up)
	end
	for k = 1, 5 do
		local yaw, from, to = -18 + 144 * (k - 1), corner(k - 1), corner(k)
		local air = if from.Y > 0.5 then 0 else 1
		table.insert(rows, { GO[k] - 0.03, V(-40, yaw, 0), V(0, -0.25, -1.4), ahead(yaw, -0.05), "E", V(40 + 22 * air, yaw + 6, 0), V(-46, yaw - 8, 0), V(8, yaw, 0), from - V(0, 0.7 * air, 0), a = 24 })
		table.insert(rows, { (GO[k] + LAND[k]) / 2, V(-62, yaw, 0), V(0, -0.05, -1.68), ahead(yaw, 0), "E", V(-26, yaw, 0), V(-58, yaw, 0), V(20, yaw, 0), from:Lerp(to, 0.5), a = 58 })
		table.insert(rows, { LAND[k], V(-34, yaw + 12, -4), V(-0.2, -0.2, -1.5), ahead(yaw + 26, -0.05), "E", V(50, yaw + 8, 0), V(-54, yaw - 18, 0), V(6, yaw, 0), to, a = 2 })
	end
	local b = 540 -- de costas para o alvo
	for _, row in {
		{ 2.56, V(-34, b + 6, 0), V(0.35, -0.5, -1.2), ori(0, b, 0) * round(28, -0.42), "E", V(74, b + 8, 0), V(-66, b - 10, 0), V(8, b, 0), V(0, -1, 0.6), a = 4 },
		{ 3.05, V(-30, b + 4, 0), V(0.35, -0.5, -1.2), ori(0, b, 0) * round(28, -0.42), "E", V(72, b + 8, 0), V(-64, b - 10, 0), V(-22, b, 0), V(0, -0.95, 0.8), a = 2 },
		{ 3.55, V(0, b, 0), V(0, 0.2, -1.2), ori(0, b, 0) * V(0, 0.82, -0.57), "E", V(12, b + 10, -4), V(-12, b - 12, 4), V(-10, b, 0), V(0, 0, 0.8), a = 58 },
		{ 4.2, V(7, b, 0), V(0, 0.42, -1.08), ori(0, b, 0) * V(0, 0.93, -0.36), "E", V(14, b + 12, -5), V(-14, b - 14, 5), V(-4, b, 0), V(0, 0, 0.8), a = 82 },
		{ 4.32, V(9, b, 0), V(0, 0.46, -1.05), ori(0, b, 0) * V(0, 0.95, -0.32), "E", V(14, b + 12, -5), V(-14, b - 14, 5), V(-2, b, 0), V(0, 0.05, 0.8), a = 88 },
		{ 4.38, V(-10, b, 0), V(0, 0.1, -1.5), ori(0, b, 0) * V(0, 0.72, -0.69), "E", V(24, b + 10, -4), V(-22, b - 14, 4), V(-12, b, 0), V(0, -0.15, 0.8), a = 0 },
		{ 4.46, V(-12, b, 0), V(0, 0.06, -1.5), ori(0, b, 0) * V(0, 0.69, -0.72), "E", V(25, b + 10, -4), V(-23, b - 14, 4), V(-18, b, 0), V(0, -0.18, 0.8), a = 5 },
		{ 5.05, V(-9, b, 0), V(0, 0.08, -1.48), ori(0, b, 0) * V(0, 0.7, -0.71), "E", V(23, b + 10, -4), V(-21, b - 14, 4), V(-20, b, 0), V(0, -0.14, 0.8), a = 0 },
		turning(5.34, b),
		tucked(5.56, b),
		tucked(6, b),
		tucked(6.4, 720),
		tucked(6.6, 720),
	} do
		table.insert(rows, row)
	end
	TESOURA.fio = tesoura(rows)
end
-- ceifa larga, da direita para a esquerda
FOICE[1] = foice({
	{ 0, V(-4, -26, 2), V(0.78, -0.05, -0.95), round(150, 0.6), V(0.7, -0.55, 0.35), V(8, 12, 0), V(-16, -24, 0) },
	{ 0.14, V(-9, -68, 6), V(0.75, 0, -0.9), round(132, 0.2), "E", V(30, 8, 0), V(-36, -30, 0) },
	{ 0.21, V(-15, -16, 2), V(0.35, -0.12, -1.35), round(64, 0.04), "E", V(40, 6, 0), V(-44, -28, 0) },
	{ 0.27, V(-20, 28, -3), V(0, -0.2, -1.6), round(-4, -0.02), "E", V(46, 6, 0), V(-48, -24, 0) },
	{ 0.33, V(-20, 58, -5), V(-0.3, -0.2, -1.4), round(-86, 0), "E", V(48, 8, 0), V(-50, -20, 0) },
	{ 0.47, V(-16, 70, -5), V(-0.45, -0.2, -1.15), round(-120, 0.05), "E", V(45, 10, 0), V(-47, -18, 0) },
	{ 0.68, V(-12, 62, -4), V(-0.42, -0.12, -1.12), round(-114, 0.2), "E", V(38, 10, 0), V(-40, -18, 0) },
	{ 0.9, V(-8, 24, 0), V(0.25, 0.1, -1.35), V(-0.1, 0.97, -0.15), V(0.1, 0.1, 1), V(22, 8, 0), V(-24, -20, 0), V(4, -6, 0) },
	reaper(1.15),
})
-- a lamina gira no cabo e volta pelo mesmo caminho
FOICE[2] = foice({
	{ 0, V(-15, 64, -4), V(-0.45, -0.15, -1.12), round(-116, 0.1), "E", V(36, 10, 0), V(-38, -18, 0) },
	{ 0.09, V(-7, 78, -4), V(-0.5, 0.05, -1.05), round(-136, 0.3), UP, V(12, 14, 0), V(-10, -8, 0) },
	{ 0.17, V(-12, 32, 1), V(-0.2, -0.05, -1.42), round(-82, 0.12), "D", V(-24, 22, 0), V(28, -6, 0) },
	{ 0.23, V(-17, -14, 4), V(0.15, -0.14, -1.6), round(8, 0.02), "D", V(-38, 24, 0), V(38, -8, 0) },
	{ 0.3, V(-16, -44, 6), V(0.45, -0.1, -1.4), round(90, 0), "D", V(-45, 25, 0), V(43, -10, 0) },
	{ 0.45, V(-11, -62, 6), V(0.7, -0.1, -1), round(126, 0.06), "D", V(-42, 25, 0), V(40, -12, 0) },
	{ 0.66, V(-9, -56, 5), V(0.7, -0.1, -1), round(128, 0.2), "D", V(-36, 25, 0), V(34, -12, 0) },
	{ 0.9, V(-6, -28, 2), V(0.75, -0.12, -1.02), V(0.4, 0.75, 0.5), V(0.55, -0.55, 0.5), V(-8, 14, 0), V(6, -16, 0), V(3, 6, 0) },
	reaper(1.12),
})
-- uma volta inteira do corpo, com a lamina na frente
do
	local rows = {
		{ 0, V(-10, -60, 5), V(0.7, -0.1, -1), round(128, 0.12), "D", V(-36, 25, 0), V(34, -12, 0) },
		{ 0.12, V(-20, -78, 7), V(0.72, 0.05, -0.95), round(146, 0.28), UP, V(30, -20, 0), V(-34, -40, 0), V(4, -30, 0), V(0, -0.2, 0) },
	}
	for i = 0, 6 do
		local u = i / 6
		local yaw = -62 + 430 * u
		local step = if i % 2 == 0 then 1 else -1
		table.insert(rows, { 0.17 + 0.34 * u ^ 0.9, V(-16, yaw, 5), V(0.3 - 0.5 * u, -0.12, -1.42 + 0.15 * u), round(104 - 500 * u, 0.02), "E", V(24 * step, yaw + 14, -9), V(-24 * step, yaw - 14, 9), V(0, yaw + 22, 0), V(0, 0.55 * math.sin(u * math.pi), 0) })
	end
	for _, row in {
		{ 0.66, V(-18, 360 + 52, -4), V(-0.45, -0.18, -1.15), round(-118, 0.04), "E", V(46, 368, 0), V(-48, 342, 0), V(0, 360, 0) },
		{ 0.84, V(-13, 360 + 46, -3), V(-0.42, -0.1, -1.12), round(-112, 0.2), "E", V(36, 368, 0), V(-38, 342, 0), V(0, 360, 0) },
		{ 1.06, V(-8, 360 + 16, 0), V(0.25, 0.1, -1.35), V(-0.1, 0.97, -0.15), V(0.1, 0.1, 1), V(22, 368, 0), V(-24, 340, 0), V(4, 354, 0) },
		reaper(1.3, 360),
	} do
		table.insert(rows, row)
	end
	FOICE[3] = foice(rows)
end
-- salta, crava a ponta no chao por cima do alvo e puxa
FOICE[4] = foice({
	{ 0, V(-14, 48, -3), V(-0.4, -0.1, -1.15), round(-110, 0.15), "E", V(38, 10, 0), V(-40, -18, 0) },
	{ 0.11, V(-16, 10, 0), V(0.15, 0.6, -1.2), V(-0.15, 0.95, 0.1), V(0, 0.1, 1), V(50, 8, 0), V(-32, -14, 0), V(4, 0, 0), V(0, -0.4, 0) },
	{ 0.25, V(18, -10, 3), V(0.35, 1.45, -0.6), V(0.06, 0.6, 0.8), V(0, 0.8, -0.6), V(-22, 6, 0), V(-48, -8, 0), V(-6, 0, 0), V(0, 2.2, 0) },
	{ 0.34, V(13, -2, 0), V(0.2, 1.42, -0.9), V(0, 0.96, -0.28), V(0, -0.28, -0.96), V(28, 5, 0), V(-54, -10, 0), V(-10, 0, 0), V(0, 2, 0) },
	{ 0.4, V(-16, 5, 0), V(0.08, 0.6, -1.6), V(0, 0.62, -0.78), V(0, -0.78, -0.62), V(48, 5, 0), V(-54, -16, 0), V(-8, 0, 0), V(0, 0.8, 0) },
	{ 0.45, V(-38, 8, 0), V(0.05, 0.1, -1.55), V(0, 0.46, -0.89), V(0, -0.89, -0.46), V(60, 5, 0), V(-60, -18, 0), V(-4, 0, 0) },
	{ 0.56, V(-42, 8, 0), V(0.05, 0.05, -1.55), V(0, 0.43, -0.9), V(0, -0.9, -0.43), V(63, 5, 0), V(-62, -18, 0), V(-6, 0, 0) },
	{ 0.72, V(-18, -16, 2), V(0.45, -0.1, -1.2), V(0.05, 0.42, -0.91), V(0, -0.91, -0.42), V(44, 5, 0), V(-34, -20, 0), V(6, 8, 0), V(0, -0.3, 0) },
	{ 0.9, V(-16, -18, 2), V(0.5, -0.2, -1.2), V(0.08, 0.34, -0.94), V(0, -0.94, -0.34), V(38, 5, 0), V(-32, -20, 0), V(4, 8, 0), V(0, -0.2, 0) },
	{ 1.1, V(-8, -14, 0), V(0.6, 0.1, -1.25), V(0.15, 0.96, 0.1), V(0.9, -0.1, 0.3), V(20, 5, 0), V(-20, -21, 0) },
	reaper(1.32),
})
-- As outras habilidades da Minguante. Crescente: arremessa em 0.5 e pega de volta em 1.32; Lua Nova: a volta inteira, de 0.56 a 0.94;
-- Luar: rasga rente ao chao em 0.35; Quatro Fases: ceifas em 0.38, 0.64 e 0.9, salto e a ponta no chao em 1.36.
FOICE.skills = {
	Crescente = foice({
		reaper(0),
		{ 0.2, V(-11, -66, 7), V(0.75, 0.02, -0.9), round(136, 0.24), "E", V(30, 8, 0), V(-38, -32, 0) },
		{ 0.4, V(-9, -80, 8), V(0.75, 0.08, -0.88), round(150, 0.3), "E", V(26, 6, 0), V(-42, -36, 0), V(0, 14, 0) },
		{ 0.46, V(-15, -12, 2), V(0.32, -0.08, -1.38), round(56, 0.06), "E", V(40, 6, 0), V(-44, -28, 0) },
		{ 0.5, V(-21, 32, -3), V(-0.02, -0.08, -1.62), round(-8, 0.02), "E", V(48, 6, 0), V(-50, -24, 0) },
		{ 0.6, V(-20, 58, -5), V(-0.3, -0.08, -1.36), round(-70, 0.04), "E", V(49, 8, 0), V(-51, -20, 0) },
		{ 0.96, V(-15, 52, -4), V(-0.26, 0, -1.36), round(-60, 0.1), "E", V(44, 10, 0), V(-46, -18, 0), V(2, -10, 0) },
		{ 1.2, V(-6, 14, 0), V(0.05, 0.12, -1.5), round(-10, 0.18), "E", V(32, 8, 0), V(-36, -18, 0), V(0, 0, 0) },
		{ 1.32, V(-10, 2, 0), V(0.15, 0.1, -1.56), round(6, 0.14), "E", V(38, 8, 0), V(-40, -20, 0) },
		{ 1.42, V(4, -34, 4), V(0.5, 0.05, -1.12), round(84, 0.26), "E", V(20, 6, 0), V(-40, -28, 0), V(-4, 8, 0) },
		{ 1.6, V(0, -38, 3), V(0.6, 0, -1.08), V(0.66, 0.66, 0.3), V(0.3, -0.5, 0.7), V(20, 6, 0), V(-34, -28, 0), V(-2, 8, 0) },
		reaper(1.95),
	}),
	Luar = foice({
		reaper(0),
		{ 0.18, V(-28, -62, 10), V(0.72, -0.45, -0.95), round(128, -0.04), "E", V(46, 8, 0), V(-44, -30, 0), V(8, 10, 0) },
		{ 0.28, V(-28, -4, 2), V(0.25, -0.5, -1.45), round(46, -0.12), "E", V(50, 6, 0), V(-48, -26, 0) },
		{ 0.35, V(-24, 36, -4), V(-0.1, -0.3, -1.6), round(-30, -0.06), "E", V(50, 6, 0), V(-50, -23, 0) },
		{ 0.46, V(-14, 60, -6), V(-0.4, 0, -1.2), round(-96, 0.3), "E", V(46, 8, 0), V(-48, -20, 0) },
		{ 0.74, V(-8, 56, -5), V(-0.38, 0.1, -1.15), round(-92, 0.45), "E", V(38, 10, 0), V(-40, -18, 0), V(8, -20, 0) },
		reaper(1.15),
	}),
	QuatroFases = foice({
		reaper(0),
		{ 0.18, V(-9, -66, 6), V(0.75, 0, -0.9), round(136, 0.25), "E", V(28, 8, 0), V(-34, -30, 0) },
		{ 0.29, V(-10, -72, 6), V(0.75, 0.02, -0.9), round(142, 0.28), "E", V(30, 8, 0), V(-36, -32, 0) },
		{ 0.34, V(-15, -14, 2), V(0.35, -0.12, -1.35), round(62, 0.04), "E", V(40, 6, 0), V(-44, -28, 0) },
		{ 0.38, V(-20, 28, -3), V(0, -0.2, -1.6), round(-6, 0), "E", V(46, 6, 0), V(-48, -24, 0) },
		{ 0.43, V(-20, 58, -5), V(-0.3, -0.2, -1.4), round(-88, 0), "E", V(48, 8, 0), V(-50, -20, 0) },
		{ 0.52, V(-8, 78, -4), V(-0.5, 0.05, -1.05), round(-136, 0.3), UP, V(12, 14, 0), V(-10, -8, 0) },
		{ 0.59, V(-12, 30, 1), V(-0.2, -0.05, -1.42), round(-80, 0.12), "D", V(-24, 22, 0), V(28, -6, 0) },
		{ 0.64, V(-17, -14, 4), V(0.15, -0.14, -1.6), round(8, 0.02), "D", V(-38, 24, 0), V(38, -8, 0) },
		{ 0.69, V(-16, -46, 6), V(0.45, -0.1, -1.4), round(92, 0), "D", V(-45, 25, 0), V(43, -10, 0) },
		{ 0.78, V(-8, -76, 6), V(0.74, 0.05, -0.95), round(142, 0.3), UP, V(-12, 14, 0), V(10, -20, 0) },
		{ 0.86, V(-15, -14, 2), V(0.35, -0.12, -1.35), round(60, 0.05), "E", V(40, 6, 0), V(-44, -28, 0) },
		{ 0.9, V(-20, 30, -3), V(0, -0.15, -1.62), round(-8, 0.03), "E", V(46, 6, 0), V(-48, -24, 0) },
		{ 0.96, V(-18, 60, -5), V(-0.3, -0.1, -1.4), round(-92, 0.08), "E", V(48, 8, 0), V(-50, -20, 0) },
		{ 1.08, V(-16, 10, 0), V(0.15, 0.6, -1.2), V(-0.15, 0.95, 0.1), V(0, 0.1, 1), V(50, 8, 0), V(-32, -14, 0), V(4, 0, 0) },
		{ 1.2, V(18, -10, 3), V(0.35, 1.45, -0.6), V(0.06, 0.6, 0.8), V(0, 0.8, -0.6), V(-22, 6, 0), V(-48, -8, 0), V(-6, 0, 0), V(0, 2, 0) },
		{ 1.27, V(13, -2, 0), V(0.2, 1.42, -0.9), V(0, 0.96, -0.28), V(0, -0.28, -0.96), V(28, 5, 0), V(-54, -10, 0), V(-10, 0, 0), V(0, 1.8, 0) },
		{ 1.32, V(-16, 5, 0), V(0.08, 0.6, -1.6), V(0, 0.62, -0.78), V(0, -0.78, -0.62), V(48, 5, 0), V(-54, -16, 0), V(-8, 0, 0), V(0, 0.7, 0) },
		{ 1.36, V(-38, 8, 0), V(0.05, 0.1, -1.55), V(0, 0.46, -0.89), V(0, -0.89, -0.46), V(60, 5, 0), V(-60, -18, 0), V(-4, 0, 0) },
		{ 1.46, V(-42, 8, 0), V(0.05, 0.05, -1.55), V(0, 0.43, -0.9), V(0, -0.9, -0.43), V(63, 5, 0), V(-62, -18, 0), V(-2, 0, 0) },
		{ 1.76, V(-38, 8, 0), V(0.05, 0.08, -1.53), V(0, 0.45, -0.89), V(0, -0.89, -0.45), V(60, 5, 0), V(-59, -18, 0), V(8, 0, 0) },
		{ 1.98, V(-8, -14, 0), V(0.6, 0.1, -1.25), V(0.15, 0.96, 0.1), V(0.9, -0.1, 0.3), V(20, 5, 0), V(-20, -21, 0) },
		reaper(2.25),
	}),
}
do
	local rows = {
		reaper(0),
		{ 0.18, V(4, -10, 0), V(0.25, 0.5, -1.35), V(0.05, 0.98, -0.18), V(-1, 0.05, 0), V(12, 6, 0), V(-14, -18, 0), V(10, 0, 0) },
		{ 0.34, V(-14, -62, 6), V(0.72, 0.1, -0.95), round(134, 0.3), UP, V(32, -14, 0), V(-36, -36, 0), V(4, -18, 0) },
		{ 0.52, V(-21, -84, 8), V(0.74, 0.05, -0.93), round(150, 0.3), UP, V(36, -22, 0), V(-40, -42, 0), V(4, -30, 0) },
	}
	for i = 0, 6 do
		local u = i / 6
		local yaw = -62 + 430 * u
		local step = if i % 2 == 0 then 1 else -1
		table.insert(rows, { 0.56 + 0.38 * u ^ 0.9, V(-16, yaw, 5), V(0.3 - 0.5 * u, -0.12, -1.42 + 0.15 * u), round(104 - 500 * u, 0.02), "E", V(24 * step, yaw + 14, -9), V(-24 * step, yaw - 14, 9), V(0, yaw + 22, 0), V(0, 0.8 * math.sin(u * math.pi), 0) })
	end
	for _, row in {
		{ 1.08, V(-22, 360 + 56, -4), V(-0.45, -0.18, -1.15), round(-120, 0.04), "E", V(52, 368, 0), V(-54, 342, 0), V(0, 360, 0) },
		{ 1.36, V(-18, 360 + 50, -3), V(-0.42, -0.1, -1.12), round(-114, 0.16), "E", V(44, 368, 0), V(-46, 342, 0), V(4, 352, 0) },
		{ 1.58, V(-8, 360 + 16, 0), V(0.25, 0.1, -1.35), V(-0.1, 0.97, -0.15), V(0.1, 0.1, 1), V(22, 368, 0), V(-24, 340, 0), V(4, 354, 0) },
		reaper(1.85, 360),
	} do
		table.insert(rows, row)
	end
	FOICE.skills.LuaNova = foice(rows)
end
-- Noite Cheia, a final. Abertura: rasga rente ao chao e solta a meia-lua em 0.34
local CEIFOU = { V(-18, 66, -6), V(-0.45, -0.2, -1.15), round(-104, 0.04), "E", V(48, 8, 0), V(-50, -20, 0) }
local function reaped(t)
	return { t, table.unpack(CEIFOU) }
end
local NOITE_ABRE = foice({
	reaper(0),
	{ 0.18, V(-28, -62, 10), V(0.72, -0.45, -0.95), round(128, -0.04), "E", V(46, 8, 0), V(-44, -30, 0), V(8, 10, 0), V(0, -0.3, 0) },
	{ 0.27, V(-28, -4, 2), V(0.25, -0.5, -1.45), round(46, -0.12), "E", V(50, 6, 0), V(-48, -26, 0) },
	{ 0.34, V(-24, 36, -4), V(-0.1, -0.3, -1.6), round(-30, -0.06), "E", V(50, 6, 0), V(-50, -23, 0) },
	reaped(0.46),
	reaped(1.5),
	reaper(1.9),
})
-- A cena: ergue a foice, quatro ceifas que acendem as fases, salta para a frente da lua, mergulha por dentro do alvo (4.42), para, e
-- tudo se parte em 5. Segundos iguais aos de EfeitosFoice.noite e de Cena.
local NOITE
do
	local rows = {
		reaped(0), reaped(0.45),
		{ 0.85, V(4, -8, 0), V(0.25, 0.5, -1.35), V(0.05, 0.98, -0.18), V(-1, 0.05, 0), V(10, 6, 0), V(-12, -18, 0), V(8, 0, 0) },
		{ 1.14, V(6, -10, 0), V(0.25, 0.62, -1.3), V(0.06, 0.99, -0.1), V(-1, 0.05, 0), V(10, 6, 0), V(-14, -18, 0), V(10, 0, 0) },
	}
	for i, c in { 1.35, 1.7, 2.05, 2.4 } do -- as quatro ceifas, alternando o lado
		local left = i % 2 == 1
		local s, way = if left then 1 else -1, if left then "E" else "D"
		local high = ({ 0.1, 0.16, -0.14, 0.3 })[i] -- cada uma num plano
		table.insert(rows, { c - 0.11, V(-10, -64 * s, 6 * s), V(0.15 + 0.58 * s, 0.1, -0.95), round(124 * s, 0.12 + high), way, V(30 * s, 8, 0), V(-34 * s, -24, 0), V(2, 8 * s, 0) })
		table.insert(rows, { c, V(-20, 20 * s, -3 * s), V(0.02, -0.1, -1.58), round(4 * s, 0), way, V(46 * s, 8, 0), V(-46 * s, -20, 0) })
		table.insert(rows, { c + 0.1, V(-15, 66 * s, -5 * s), V(0.15 - 0.58 * s, -0.05, -1.12), round(-108 * s, 0.1 - high), way, V(44 * s, 10, 0), V(-44 * s, -18, 0) })
		if i < 4 then -- a lamina vira por cima
			table.insert(rows, { c + 0.17, V(-9, 74 * s, -4 * s), V(0.15 - 0.62 * s, 0.1, -1.02), round(-128 * s, 0.34), UP, V(20 * s, 12, 0), V(-20 * s, -14, 0) })
		end
	end
	local ARCH, CURL = V(0.72, 0.68, 0.1), V(-0.68, 0.72, 0) -- a lamina em arco por cima da cabeca, de frente para quem olha
	for _, row in {
		{ 2.68, V(-38, 8, 0), V(0.6, -0.4, -1.1), round(112, 0.05), UP, V(68, 8, 0), V(-38, -10, 0), V(24, 0, 0), V(0, -1, 0) },
		{ 2.84, V(4, 0, 0), V(0.6, 0.2, -1.1), V(0.7, 0.5, 0.3), V(-0.5, 0.8, 0), V(-12, 5, 0), V(-28, -6, 0), V(14, 0, 0), V(0, 4, 0) },
		{ 3.15, V(8, -8, 3), V(0.62, 0.7, -0.95), ARCH, CURL, V(30, 6, -5), V(-22, -6, 5), V(4, 0, 0), V(0, 11.4, 0) },
		{ 3.55, V(10, -12, 4), V(0.62, 0.76, -0.93), ARCH, CURL, V(36, 6, -5), V(-26, -6, 5), V(2, 0, 0), V(0, 12.6, 0) },
		{ 4.06, V(14, -18, 5), V(0.64, 0.84, -0.9), ARCH, CURL, V(42, 6, -5), V(-32, -6, 5), V(0, 0, 0), V(0, 12.4, 0) },
		{ 4.2, V(-34, -30, 0), V(0.66, 0.1, -1.05), round(112, 0.16), "E", V(-20, 6, 0), V(-44, -6, 0), V(16, 0, 0), V(0, 8.4, -4) },
		{ 4.32, V(-30, 14, -2), V(0.1, -0.15, -1.55), round(18, 0), "E", V(30, 6, 0), V(-52, -12, 0), V(8, 0, 0), V(0, 1.2, -11) },
		{ 4.42, V(-24, 60, -5), V(-0.38, -0.2, -1.3), round(-88, 0), "E", V(56, 6, 0), V(-56, -20, 0), V(0, 0, 0), V(0, 0, -15.6) },
		{ 4.58, V(-22, 72, -5), V(-0.45, -0.2, -1.15), round(-114, 0.03), "E", V(54, 8, 0), V(-54, -20, 0), V(6, 0, 0), V(0, 0, -17.6) },
		{ 4.98, V(-20, 74, -5), V(-0.45, -0.18, -1.14), round(-118, 0.05), "E", V(52, 8, 0), V(-52, -20, 0), V(10, 0, 0), V(0, 0, -18) },
		{ 5.2, V(-10, 26, 0), V(0.2, 0.15, -1.4), V(-0.1, 0.97, -0.15), V(0.1, 0.1, 1), V(26, 8, 0), V(-28, -20, 0), V(4, -4, 0), V(0, 0, -18) },
		reaper(5.42, 0, V(0, 0, -18)),
		reaper(5.86, 0, V(0, 0, -18)),
		{ 6.1, V(10, -8, 0), V(0.2, -0.1, -1.15), V(0.5, 0.84, 0.2), V(-0.8, 0.5, 0.1), V(30, 5, 0), V(-20, -10, 0), V(-8, 0, 0), V(0, 5, -9) },
		{ 6.32, V(-26, -12, 0), V(0.2, -0.35, -1.15), V(0.66, 0.72, -0.1), V(-0.72, 0.66, 0), V(46, 5, 0), V(-42, -20, 0), V(10, 0, 0) },
		reaper(6.7),
	} do
		table.insert(rows, row)
	end
	NOITE = foice(rows)
end
-- Martelo. Parado e andando ele descansa no ombro direito, so com a mao direita, no fim do cabo. Para bater, a esquerda entra embaixo e a
-- direita sobe ate perto da cabeca; no golpe ela escorrega pelo cabo e as duas se juntam, como quem racha lenha.
-- Linha como a da foice. No lugar da ponta, para onde olha a pele que bate: "C" = por cima, da frente para o chao; "E" = a esquerda do
-- cabo (na volta quem bate e a pele de tras). s = mao direita no cabo (a esquerda fica em -0.85); o = 1: so a mao direita (ai o terceiro
-- valor e a palma dela) e la = braco esquerdo solto. Fica em M: o modulo esta perto do limite de variaveis locais.
do
	local H = { golpes = {} }
	M.martelo = H
	H.ombro = { torso = V(-3, 10, 0), palm = V(1.1, -0.3, -1.15), blade = V(0.17, 0.74, 0.65), ll = V(8, 12, -3), rl = V(-9, -14, 4), la = V(-5, 0, -12) }
	local function marreta(rows)
		local keys = {}
		for i, r in rows do
			local face = if r[5] == "E" then UP:Cross(r[4]) elseif r[5] == "C" then r[4]:Cross(V(1, 0, 0)) else r[5]
			local blade, edge = aim(r[2], r[4], -face)
			local s, o = r.s or 0.4, r.o or 0
			keys[i] = {
				t = r[1], torso = r[2], grip = r[3] + blade.Unit * (s + 0.85) / 2 * (1 - o), blade = blade, edge = edge, la = r.la or V(20, 0, -12), ll = r[6], rl = r[7], head = r[8] or ZERO, off = r[9] or ZERO,
				mao = V(0, 0, -s), outra = V(0, 0, 0.85), extra = V(0, o, 0), corpo = { -2.8, 1.6 },
			}
		end
		return keys
	end
	local function rest(t, turn, off)
		local g = H.ombro
		local torso = g.torso + V(0, turn or 0, 0)
		local blade = ori(torso.X, torso.Y, torso.Z) * g.blade
		return { t, torso, g.palm, blade, ori(torso.X, torso.Y, torso.Z) * V(0, 0.66, -0.75), g.ll + V(0, turn or 0, 0), g.rl + V(0, turn or 0, 0), V(0, turn or 0, 0), off, s = -0.3, o = 1, la = g.la }
	end
	-- 1. sai do ombro e varre da direita para a esquerda
	H.golpes[1] = marreta({
		rest(0),
		{ 0.14, V(-5, -64, 6), V(0.78, 0.15, -0.8), round(150, 0.42), "E", V(26, 8, 0), V(-32, -30, 0), s = 0.85 },
		{ 0.22, V(-12, -20, 2), V(0.4, -0.05, -1.3), round(78, 0.1), "E", V(38, 6, 0), V(-42, -28, 0), s = 0.6 },
		{ 0.28, V(-18, 26, -3), V(0, -0.15, -1.6), round(-2, 0), "E", V(44, 6, 0), V(-47, -24, 0), s = 0.2 },
		{ 0.34, V(-19, 58, -5), V(-0.3, -0.18, -1.4), round(-84, 0), "E", V(47, 8, 0), V(-49, -20, 0), s = 0.1 },
		{ 0.48, V(-15, 72, -5), V(-0.45, -0.15, -1.15), round(-122, 0.08), "E", V(44, 10, 0), V(-46, -18, 0), s = 0.1 },
		{ 0.68, V(-11, 62, -4), V(-0.42, -0.1, -1.12), round(-116, 0.16), "E", V(37, 10, 0), V(-39, -18, 0), s = 0.2 },
		{ 0.9, V(-6, 22, 0), V(0.35, 0.15, -1.3), V(-0.1, 0.97, -0.15), V(-1, 0, -0.3), V(20, 10, 0), V(-22, -16, 0), s = 0.1, o = 0.2 },
		rest(1.16),
	})
	-- 2. volta de baixo para cima, com a pele de tras, e termina no alto, a direita
	H.golpes[2] = marreta({
		{ 0, V(-14, 66, -4), V(-0.45, -0.15, -1.15), round(-118, 0.1), "E", V(36, 10, 0), V(-38, -18, 0), s = 0.2 },
		{ 0.12, V(-22, 74, -8), V(-0.5, -0.4, -1.05), round(-128, -0.26), "E", V(30, 16, 0), V(-20, -10, 0), V(4, -10, 0), V(0, -0.35, 0), s = 0.5 },
		{ 0.2, V(-15, 32, -2), V(-0.22, -0.32, -1.45), V(-0.74, -0.16, -0.65), V(-0.6, -0.35, 0.7), V(-20, 22, 0), V(26, -6, 0), V(0, 0, 0), V(0, -0.2, 0), s = 0.35 },
		{ 0.26, V(-5, -6, 3), V(0.05, 0.05, -1.6), V(0, 0.22, -0.98), V(-0.82, -0.56, -0.1), V(-36, 24, 0), V(38, -8, 0), s = 0.15 },
		{ 0.33, V(8, -34, 6), V(0.45, 0.55, -1.35), V(0.45, 0.72, -0.5), V(-0.55, -0.2, -0.8), V(-43, 25, 0), V(42, -10, 0), V(6, 0, 0), V(0, 0.2, 0), s = 0.1 },
		{ 0.47, V(11, -46, 7), V(0.6, 0.8, -1.1), V(0.6, 0.8, 0.05), V(-0.1, 0, -1), V(-42, 25, 0), V(40, -12, 0), V(8, 0, 0), V(0, 0.25, 0), s = 0.1 },
		{ 0.66, V(6, -38, 5), V(0.65, 0.6, -1.1), V(0.5, 0.84, 0.2), V(-0.1, 0, -1), V(-36, 25, 0), V(34, -12, 0), V(4, 0, 0), V(0, 0.1, 0), s = 0.1 },
		{ 0.88, V(-2, -10, 1), V(0.95, 0.05, -1.15), V(0.24, 0.85, 0.46), "C", V(-8, 16, 0), V(6, -14, 0), s = -0.1, o = 0.5 },
		rest(1.1),
	})
	-- 3. ariete: recolhe ao lado do corpo e empurra a cabeca para a frente, com a coroa de raios na ponta
	H.golpes[3] = marreta({
		{ 0, V(6, -38, 5), V(0.65, 0.6, -1.1), V(0.5, 0.84, 0.2), V(-0.1, 0, -1), V(-36, 25, 0), V(34, -12, 0), V(4, 0, 0), V(0, 0.1, 0), s = 0.1 },
		{ 0.13, V(-6, -58, 4), V(0.8, -0.2, -0.75), V(0.1, 0.08, -0.99), "C", V(18, 10, 0), V(-30, -34, 0), V(0, 16, 0), V(0, -0.25, 0), s = 0.95 },
		{ 0.2, V(-20, 0, 0), V(0.25, -0.12, -1.5), V(0.02, 0.04, -1), "C", V(46, 6, 0), V(-46, -18, 0), ZERO, V(0, -0.15, 0), s = 0.9 },
		{ 0.25, V(-27, 24, -2), V(0, -0.08, -1.85), V(0, 0.02, -1), "C", V(54, 6, 0), V(-54, -16, 0), V(-4, 0, 0), s = 0.8 },
		{ 0.4, V(-26, 26, -2), V(0, -0.08, -1.8), V(0, 0.03, -1), "C", V(52, 6, 0), V(-52, -16, 0), V(-4, 0, 0), s = 0.8 },
		{ 0.6, V(-17, 10, 0), V(0.15, -0.1, -1.45), V(0.1, 0.2, -0.97), "C", V(38, 8, 0), V(-38, -18, 0), s = 0.6 },
		{ 0.86, V(-5, -6, 0), V(0.75, 0.05, -1.2), V(0.2, 0.96, 0.1), "C", V(16, 10, 0), V(-18, -16, 0), s = 0.1, o = 0.4 },
		rest(1.1),
	})
	-- 4. o trovao: salta com o martelo nas costas, para no alto e desce com tudo; a pele assenta no chao
	H.golpes[4] = marreta({
		{ 0, V(-17, 10, 0), V(0.15, -0.1, -1.45), V(0.1, 0.2, -0.97), "C", V(38, 8, 0), V(-38, -18, 0), s = 0.6 },
		{ 0.13, V(-20, 12, 0), V(0.15, 0.2, -1.3), V(0.05, 0.78, -0.6), "C", V(54, 8, 0), V(-30, -14, 0), V(6, 0, 0), V(0, -0.5, 0), s = 0.75 },
		{ 0.27, V(18, -4, 0), V(0.12, 1.35, -0.5), V(0.02, 0.25, 0.97), "C", V(-20, 6, 0), V(-52, -8, 0), V(-8, 0, 0), V(0, 2.6, 0), s = 0.7 },
		{ 0.38, V(22, -2, 0), V(0.1, 1.42, -0.6), V(0, 0.45, 0.89), "C", V(20, 6, 0), V(-58, -10, 0), V(-12, 0, 0), V(0, 2.9, 0), s = 0.6 },
		{ 0.45, V(-12, 2, 0), V(0.05, 0.9, -1.5), V(0, 0.76, -0.65), "C", V(46, 5, 0), V(-56, -14, 0), V(-8, 0, 0), V(0, 1.2, 0), s = 0.3 },
		{ 0.49, V(-40, 4, 0), V(0, 0.1, -1.55), V(0, -0.02, -1), "C", V(62, 5, 0), V(-60, -18, 0), V(-4, 0, 0), s = 0.1 },
		{ 0.6, V(-43, 4, 0), V(0, 0.08, -1.55), V(0, -0.03, -1), "C", V(64, 5, 0), V(-62, -18, 0), V(-4, 0, 0), s = 0.1 },
		{ 0.8, V(-40, 4, 0), V(0, 0.08, -1.55), V(0, -0.02, -1), "C", V(61, 5, 0), V(-60, -18, 0), V(0, 0, 0), s = 0.1 },
		{ 1, V(-22, -6, 0), V(0.25, 0, -1.35), V(0.12, 0.5, -0.86), "C", V(40, 6, 0), V(-40, -18, 0), V(4, 0, 0), s = 0.4 },
		{ 1.2, V(-7, 0, 0), V(0.8, 0.05, -1.2), V(0.2, 0.97, 0.1), "C", V(18, 10, 0), V(-20, -16, 0), s = 0, o = 0.5 },
		rest(1.42),
	})
	-- Bigorna do Ceu, a final. Abertura: a martelada que manda o raio correr pelo chao, em 0.34
	local function slammed(t)
		return { t, V(-40, 4, 0), V(0, 0.1, -1.55), V(0, -0.02, -1), "C", V(62, 5, 0), V(-60, -18, 0), V(4, 0, 0), s = 0.1 }
	end
	H.abre = marreta({
		rest(0),
		{ 0.16, V(16, -6, 0), V(0.14, 1.35, -0.55), V(0.03, 0.35, 0.94), "C", V(-14, 8, 0), V(-24, -14, 0), V(-4, 0, 0), V(0, 0.5, 0), s = 0.7 },
		{ 0.27, V(-8, 2, 0), V(0.05, 0.95, -1.4), V(0, 0.84, -0.54), "C", V(40, 5, 0), V(-46, -14, 0), V(-4, 0, 0), V(0, 0.5, 0), s = 0.3 },
		slammed(0.34), slammed(0.48), slammed(1.5),
		rest(1.9),
	})
	-- A cena: ergue o martelo e chama a nuvem; tres batidas em tambores no ar (1.35, 1.8 e 2.25), a cabeca quica em cada um; salta ate a
	-- nuvem, recebe o raio, cai sobre o alvo em 4.4, para, e o ceu responde em 5. Segundos iguais aos de EfeitosTrovao e de Cena.
	H.ceu = marreta({
		slammed(0), slammed(0.42),
		{ 0.78, V(6, -6, 0), V(0.2, 1.1, -1.1), V(0.05, 0.99, -0.1), "C", V(12, 8, 0), V(-14, -18, 0), V(10, 0, 0), s = 0.2 },
		{ 1.05, V(9, -8, 0), V(0.2, 1.2, -1.05), V(0.06, 1, -0.04), "C", V(12, 8, 0), V(-15, -18, 0), V(12, 0, 0), s = 0.1 },
		{ 1.22, V(-4, -62, 6), V(0.78, 0.15, -0.8), round(142, 0.36), "E", V(30, 8, 0), V(-34, -26, 0), V(2, 10, 0), s = 0.8 },
		{ 1.35, V(-18, 24, -3), V(0, 0, -1.6), round(-14, 0.06), "E", V(46, 8, 0), V(-46, -20, 0), s = 0.15 },
		{ 1.45, V(-13, 6, -2), V(0.15, 0.1, -1.5), round(14, 0.16), "E", V(42, 8, 0), V(-42, -20, 0), s = 0.25 },
		{ 1.66, V(-6, 60, -6), V(-0.45, 0.15, -1.05), round(-132, 0.34), "E", V(-30, 20, 0), V(30, -8, 0), V(2, -10, 0), s = 0.5 },
		{ 1.8, V(-17, -18, 3), V(0.1, 0, -1.6), round(14, 0.06), "E", V(-44, 22, 0), V(44, -8, 0), s = 0.15 },
		{ 1.9, V(-12, -4, 2), V(0, 0.12, -1.5), round(-12, 0.18), "E", V(-40, 22, 0), V(40, -8, 0), s = 0.25 },
		{ 2.1, V(15, 0, 0), V(0.1, 1.38, -0.55), V(0, 0.45, 0.89), "C", V(-10, 8, 0), V(-26, -12, 0), V(-6, 0, 0), V(0, 0.9, 0), s = 0.7 },
		{ 2.25, V(-26, 0, 0), V(0, 0.3, -1.65), V(0, 0.22, -0.98), "C", V(50, 6, 0), V(-50, -16, 0), V(2, 0, 0), s = 0.1 },
		{ 2.35, V(-16, 0, 0), V(0, 0.6, -1.5), V(0, 0.55, -0.84), "C", V(44, 6, 0), V(-44, -16, 0), V(6, 0, 0), s = 0.25 },
		{ 2.58, V(-36, 6, 0), V(0.4, -0.2, -1.2), V(0.3, 0.3, -0.9), "C", V(66, 8, 0), V(-38, -10, 0), V(24, 0, 0), V(0, -1, 0), s = 0.5 },
		{ 2.74, V(4, 0, 0), V(0.3, 0.6, -1.2), V(0.2, 0.97, 0.1), "C", V(-12, 5, 0), V(-28, -6, 0), V(14, 0, 0), V(0, 4, 0), s = 0.3 },
		{ 3.05, V(6, -6, 2), V(0.25, 1.25, -0.85), V(0.16, 0.98, 0.1), "C", V(30, 6, -5), V(-22, -6, 5), V(6, 0, 0), V(0, 11.4, 0), s = -0.1 },
		{ 3.5, V(8, -8, 3), V(0.25, 1.3, -0.8), V(0.18, 0.97, 0.12), "C", V(36, 6, -5), V(-26, -6, 5), V(6, 0, 0), V(0, 12.6, 0), s = -0.1 },
		{ 3.98, V(18, -6, 0), V(0.12, 1.4, -0.5), V(0.04, 0.32, 0.95), "C", V(44, 6, -5), V(-40, -6, 5), V(-4, 0, 0), V(0, 12.9, 0), s = 0.6 },
		{ 4.16, V(0, 0, 0), V(0.05, 1.2, -1.1), V(0, 0.94, -0.34), "C", V(16, 6, 0), V(-52, -6, 0), V(-10, 0, 0), V(0, 10.4, -3), s = 0.3 },
		{ 4.4, V(-44, 0, 0), V(0, 0.1, -1.6), V(0, -0.1, -1), "C", V(74, 6, 0), V(-24, -10, 0), V(4, 0, 0), V(0, 4.6, -7.4), s = 0.1 },
		{ 4.54, V(-47, 0, 0), V(0, 0.08, -1.6), V(0, -0.12, -1), "C", V(78, 6, 0), V(-22, -10, 0), V(4, 0, 0), V(0, 4.45, -7.5), s = 0.1 },
		{ 4.98, V(-46, 0, 0), V(0, 0.08, -1.6), V(0, -0.12, -1), "C", V(77, 6, 0), V(-22, -10, 0), V(4, 0, 0), V(0, 4.4, -7.5), s = 0.1 },
		{ 5.2, V(10, -10, 0), V(0.4, 0.5, -1.2), V(0.2, 0.9, -0.3), "C", V(30, 8, 0), V(-30, -12, 0), V(-4, 0, 0), V(0, 3.4, -5.4), s = 0.2 },
		{ 5.44, V(-26, -8, 0), V(0.5, -0.1, -1.2), V(0.25, 0.85, -0.3), "C", V(46, 8, 0), V(-44, -18, 0), V(12, 0, 0), V(0, -0.2, -4.6), s = 0.1 },
		rest(5.76, 0, V(0, 0, -4.6)), rest(5.98, 0, V(0, 0, -4.6)),
		{ 6.16, V(8, -6, 0), V(1.1, -0.3, -1.15), V(0.2, 0.78, 0.56), "C", V(30, 5, 0), V(-20, -10, 0), V(-6, 0, 0), V(0, 3, -2.4), s = -0.3, o = 1, la = V(30, 0, -40) },
		{ 6.36, V(-22, -4, 0), V(1.1, -0.3, -1.15), V(0.15, 0.86, 0.42), "C", V(44, 5, 0), V(-40, -18, 0), V(8, 0, 0), ZERO, s = -0.3, o = 1, la = V(10, 0, -22) },
		rest(6.7),
	})
	-- As outras habilidades da Trovoada. Ribombo: bate por cima no tambor inclinado em 0.5; Para-raios: ergue, chama e crava em 0.6;
	-- Gaiola: crava em 0.35; Rufar: batidas em 0.38, 0.62 e 0.86, salto e a pancada em 1.3.
	H.skills = {
		Ribombo = marreta({
			rest(0),
			{ 0.2, V(14, -8, 0), V(0.14, 1.34, -0.58), V(0.03, 0.4, 0.92), "C", V(-16, 8, 0), V(-26, -14, 0), V(-4, 0, 0), s = 0.7 },
			{ 0.41, V(21, -8, 0), V(0.12, 1.4, -0.5), V(0.02, 0.15, 0.99), "C", V(-22, 8, 0), V(-32, -14, 0), V(-8, 0, 0), s = 0.75 },
			{ 0.47, V(2, 0, 0), V(0.08, 1.2, -1.15), V(0, 0.95, -0.3), "C", V(28, 5, 0), V(-42, -14, 0), V(-6, 0, 0), s = 0.35 },
			{ 0.5, V(-16, 2, 0), V(0.04, 0.8, -1.5), V(0, 0.7, -0.71), "C", V(46, 5, 0), V(-50, -14, 0), V(-4, 0, 0), s = 0.15 },
			{ 0.58, V(-10, 0, 0), V(0.05, 0.95, -1.4), V(0, 0.86, -0.5), "C", V(42, 5, 0), V(-46, -14, 0), V(-2, 0, 0), s = 0.25 },
			{ 0.9, V(-12, 2, 0), V(0.05, 0.85, -1.42), V(0, 0.84, -0.54), "C", V(42, 6, 0), V(-45, -16, 0), V(2, 0, 0), s = 0.2 },
			rest(1.3),
		}),
		ParaRaios = marreta({
			rest(0),
			{ 0.2, V(6, -6, 0), V(0.2, 1.1, -1.1), V(0.05, 0.99, -0.1), "C", V(12, 8, 0), V(-14, -18, 0), V(10, 0, 0), s = 0.2 },
			{ 0.44, V(10, -8, 0), V(0.18, 1.25, -1), V(0.05, 1, 0.02), "C", V(14, 8, 0), V(-18, -18, 0), V(14, 0, 0), s = 0.1 },
			{ 0.52, V(16, -4, 0), V(0.12, 1.36, -0.7), V(0.02, 0.7, 0.7), "C", V(10, 6, 0), V(-34, -14, 0), V(0, 0, 0), V(0, 1.1, 0), s = 0.4 },
			{ 0.57, V(-12, 2, 0), V(0.05, 0.9, -1.5), V(0, 0.76, -0.65), "C", V(42, 5, 0), V(-52, -14, 0), V(-6, 0, 0), V(0, 0.7, 0), s = 0.3 },
			slammed(0.6), slammed(0.74), slammed(1.12),
			rest(1.55),
		}),
		Gaiola = marreta({
			rest(0),
			{ 0.17, V(16, -6, 0), V(0.14, 1.35, -0.55), V(0.03, 0.35, 0.94), "C", V(-14, 8, 0), V(-24, -14, 0), V(-4, 0, 0), V(0, 0.4, 0), s = 0.7 },
			{ 0.28, V(-8, 2, 0), V(0.05, 0.95, -1.4), V(0, 0.84, -0.54), "C", V(40, 5, 0), V(-46, -14, 0), V(-4, 0, 0), V(0, 0.4, 0), s = 0.3 },
			slammed(0.35), slammed(0.56),
			{ 0.8, V(-20, -4, 0), V(0.25, 0, -1.35), V(0.12, 0.5, -0.86), "C", V(38, 6, 0), V(-38, -18, 0), V(4, 0, 0), s = 0.4 },
			rest(1.15),
		}),
		Rufar = marreta({
			rest(0),
			{ 0.2, V(-5, -68, 6), V(0.78, 0.15, -0.8), round(154, 0.42), "E", V(26, 8, 0), V(-32, -30, 0), V(0, 8, 0), s = 0.85 },
			{ 0.33, V(-12, -20, 2), V(0.4, -0.05, -1.3), round(78, 0.1), "E", V(38, 6, 0), V(-42, -28, 0), s = 0.6 },
			{ 0.38, V(-18, 26, -3), V(0, -0.1, -1.6), round(-2, 0.02), "E", V(44, 6, 0), V(-47, -24, 0), s = 0.2 },
			{ 0.44, V(-18, 58, -5), V(-0.3, -0.1, -1.4), round(-84, 0.05), "E", V(47, 8, 0), V(-49, -20, 0), s = 0.1 },
			{ 0.52, V(-12, 72, -5), V(-0.47, 0, -1.1), round(-126, 0.2), "E", V(16, 14, 0), V(-14, -8, 0), s = 0.4 },
			{ 0.58, V(-14, 30, -1), V(-0.2, -0.05, -1.45), round(-66, 0.1), "E", V(-22, 22, 0), V(28, -6, 0), s = 0.35 },
			{ 0.62, V(-17, -14, 3), V(0.1, -0.05, -1.6), round(10, 0.03), "E", V(-38, 24, 0), V(38, -8, 0), s = 0.15 },
			{ 0.68, V(-15, -48, 5), V(0.45, 0, -1.35), round(90, 0.08), "E", V(-43, 25, 0), V(41, -10, 0), s = 0.1 },
			{ 0.76, V(-7, -70, 6), V(0.76, 0.12, -0.85), round(148, 0.38), "E", V(-10, 14, 0), V(10, -20, 0), s = 0.7 },
			{ 0.82, V(-12, -18, 2), V(0.4, -0.05, -1.3), round(74, 0.1), "E", V(38, 6, 0), V(-42, -28, 0), s = 0.6 },
			{ 0.86, V(-19, 28, -3), V(0, -0.08, -1.62), round(-6, 0.03), "E", V(46, 6, 0), V(-48, -24, 0), s = 0.2 },
			{ 0.92, V(-18, 56, -5), V(-0.3, -0.05, -1.4), round(-84, 0.1), "E", V(47, 8, 0), V(-49, -20, 0), s = 0.1 },
			{ 1.02, V(-16, 14, 0), V(0.1, 0.3, -1.35), V(0, 0.82, -0.56), "C", V(54, 8, 0), V(-30, -14, 0), V(6, 0, 0), s = 0.6 },
			{ 1.13, V(18, -4, 0), V(0.12, 1.35, -0.5), V(0.02, 0.25, 0.97), "C", V(-20, 6, 0), V(-52, -8, 0), V(-8, 0, 0), V(0, 2.2, 0), s = 0.7 },
			{ 1.21, V(22, -2, 0), V(0.1, 1.42, -0.6), V(0, 0.45, 0.89), "C", V(20, 6, 0), V(-58, -10, 0), V(-12, 0, 0), V(0, 2.3, 0), s = 0.6 },
			{ 1.26, V(-12, 2, 0), V(0.05, 0.9, -1.5), V(0, 0.76, -0.65), "C", V(46, 5, 0), V(-56, -14, 0), V(-8, 0, 0), V(0, 1, 0), s = 0.3 },
			slammed(1.3), slammed(1.42), slammed(1.68),
			{ 1.9, V(-22, -6, 0), V(0.25, 0, -1.35), V(0.12, 0.5, -0.86), "C", V(40, 6, 0), V(-40, -18, 0), V(4, 0, 0), s = 0.4 },
			rest(2.25),
		}),
	}
	-- nas skills do machado a cabeca do martelo entraria no chao: o cabo sobe ate ela assentar
	function H.assenta(P, grip, blade, edge)
		local torso = P.torso.Rotation
		local floor = solve(P).low - P.torso.Y + 0.08
		local side = torso:VectorToObjectSpace((torso * blade):Cross(UP))
		if side.Magnitude > 0.05 then
			for _ = 1, 45 do
				local tilt = math.abs((torso * edge).Y)
				if (P.torso * (grip + blade * 3.35)).Y - 1.38 * tilt - 1.05 * math.sqrt(math.max(0, 1 - tilt * tilt)) >= floor then
					break
				end
				local turn = CFrame.fromAxisAngle(side.Unit, math.rad(2))
				blade, edge = turn * blade, turn * edge
			end
		end
		return haft(P, grip, blade, edge, { mao = V(0, 0, -0.3), outra = V(0, 0, 0.75), corpo = { -2.8, 1.6 } })
	end
	-- postura: o martelo no ombro, a esquerda livre
	function H.leva(P, drop, r)
		local g = H.ombro
		return haft(P, g.palm + V(0, drop, 0), r * g.blade, r * V(0, -0.66, 0.75), { mao = V(0, 0, 0.3), outra = V(0, 0, 0.85), solta = 1 })
	end
end
-- Fogareu, o espadao de brasa. Parado, a ponta fica enterrada no chao, ao lado; andando, ele vai deitado no ombro; correndo, a ponta risca
-- o chao atras. Bate so com um dos lados (-Y). Linha: { t, tronco, palma direita (no tronco), lamina, fio, pernaE, pernaD, cabeca,
-- deslocamento }. Lamina = graus no giro de um corte (negativo: ja passou da frente) e fio = a normal desse giro; ou duas direcoes do mundo.
-- s = onde a direita segura; o = 1: so a direita (la = braco esquerdo); f = quanto a ponta pode entrar no chao.
do
	local F = { golpes = {}, skills = {} }
	M.fogareu = F
	local DOWN = -UP
	local CORNERS = { V(0, -0.5, -7.25), V(0, -0.72, -4.6), V(0, 1.02, -5.4) } -- o que toca o chao primeiro: a ponta, o meio do fio e a ultima lasca
	local H, L = UP, DOWN -- cortes deitados: da direita para a esquerda, e a volta
	local K, R = V(-0.5, 0.866, 0), V(0.34, -0.94, 0) -- da direita, de cima para baixo; da esquerda, subindo
	local T, S = V(-1, 0, 0), V(1, 0, 0) -- em pe: descendo, e subindo
	local function giro(normal, angle)
		local front, a = V(0, 0, -1), math.rad(angle)
		return front * math.cos(a) - normal:Cross(front).Unit * math.sin(a)
	end
	-- o que passaria do chao sobe: a lamina se deita ate so `fundo` enterrar. planta = a ponta fica sempre no chao, mesmo que precise descer
	function F.assenta(P, grip, blade, edge, o)
		local tr = P.torso.Rotation
		haft(P, grip, blade, edge, o)
		for _ = 1, 5 do
			local floor = solve(P).low - P.torso.Y - 0.1 - (o.fundo or 0)
			local rot, palm = grasp(blade, edge, o), V(1, 0.5, 0) + P.ra * PALM
			local gap, far = math.huge, 1
			for _, c in CORNERS do
				local y = (P.torso * (palm + rot * (c - o.mao))).Y - floor
				if y < gap then
					gap, far = y, (c - o.mao).Magnitude
				end
			end
			local side = tr:VectorToObjectSpace((tr * blade):Cross(UP))
			if math.abs(gap) < 0.02 or gap > 0 and not o.planta or side.Magnitude < 0.05 then
				break
			end
			local turn = CFrame.fromAxisAngle(side.Unit, math.asin(math.clamp(-gap / far, -0.5, 0.5)))
			blade, edge = turn * blade, turn * edge
			haft(P, grip, blade, edge, o)
		end
		return P
	end
	local function talha(rows)
		local keys = {}
		for i, r in rows do
			local dir, face = r[4], r[5]
			if type(dir) == "number" then
				dir = giro(r[5], dir)
				face = r[5]:Cross(dir)
			end
			local blade, edge = aim(r[2], dir, -face)
			keys[i] = {
				t = r[1], torso = r[2], grip = r[3], blade = blade, edge = edge, la = r.la or V(20, 0, -12), ll = r[6], rl = r[7], head = r[8] or ZERO, off = r[9] or ZERO,
				mao = V(0, 0, -(r.s or 0.35)), outra = V(0, 0, 0.6), extra = V(0, r.o or 0, r.f or 0), corpo = { -1.9, 0.8 }, assenta = F.assenta,
			}
		end
		return keys
	end
	-- a guarda: joelhos abertos, lamina apontada para a direita, ponta enterrada
	F.guarda = { torso = V(-6, 6, -2), palm = V(0.5, -0.74, -1.25), blade = round(62, -0.36), ll = V(-15, 24, -6), rl = V(13, -14, 7) }
	local function rest(t, turn, off)
		local g, yaw = F.guarda, V(0, turn or 0, 0)
		return { t, g.torso + yaw, g.palm, ori(0, turn or 0, 0) * g.blade, DOWN, g.ll + yaw, g.rl + yaw, V(1, turn or 0, 0), off }
	end
	-- no ombro, com a mao direita (nos eixos do tronco): o fio para cima e para dentro, o dorso apoiado
	F.ombro = { palm = V(1.2, 0.28, -1.42), blade = V(0.3, 0.64, 0.7), dorso = V(0.78, -0.58, 0), la = V(-5, 0, -13) }
	local function shoulder(t, torso, ll, rl, head, off)
		local r = ori(torso.X, torso.Y, torso.Z)
		return { t, torso, F.ombro.palm, r * F.ombro.blade, r * -F.ombro.dorso, ll, rl, head, off, o = 1, la = F.ombro.la }
	end
	-- 1. arranca a ponta do chao, leva a lamina para tras do ombro e a deixa cair atravessada, da direita para a esquerda
	F.golpes[1] = talha({
		rest(0),
		{ 0.14, V(5, -46, 7), V(0.85, 0.5, -0.85), 134, K, V(26, 8, 0), V(-32, -30, 0), V(0, 10, 0) },
		{ 0.22, V(7, -57, 8), V(0.85, 0.75, -0.68), 152, K, V(28, 8, 0), V(-34, -32, 0), V(0, 12, 0) },
		{ 0.29, V(-8, -18, 2), V(0.45, 0.3, -1.3), 78, K, V(38, 6, 0), V(-42, -28, 0) },
		{ 0.34, V(-20, 18, -3), V(0.05, -0.2, -1.62), 6, K, V(45, 6, 0), V(-47, -24, 0) },
		{ 0.4, V(-25, 46, -6), V(-0.32, -0.42, -1.36), -66, K, V(48, 8, 0), V(-49, -20, 0) },
		{ 0.54, V(-22, 62, -6), V(-0.48, -0.5, -1.1), -102, K, V(46, 10, 0), V(-47, -18, 0) },
		{ 0.74, V(-18, 57, -5), V(-0.46, -0.5, -1.1), -99, K, V(40, 10, 0), V(-42, -18, 0) },
		-- a volta: a ponta vem riscando o chao, e ele muda os pes
		{ 0.96, V(-14, 36, -3), V(-0.1, -0.6, -1.34), round(-40, -0.32), V(0.3, -0.95, 0), V(26, 14, -2), V(-24, -16, 2), V(2, -6, 0) },
		{ 1.14, V(-9, 18, -2), V(0.25, -0.7, -1.34), round(22, -0.34), DOWN, V(4, 20, -4), V(-4, -14, 5), V(2, -2, 0) },
		rest(1.36),
	})
	-- 2. vira os pulsos e varre de volta, subindo, com o corpo inteiro atras da lamina
	F.golpes[2] = talha({
		{ 0, V(-18, 57, -5), V(-0.46, -0.5, -1.1), -99, K, V(40, 10, 0), V(-42, -18, 0) },
		{ 0.08, V(-19, 68, -6), V(-0.5, -0.46, -1.06), round(-112, -0.3), DOWN, V(32, 12, 0), V(-32, -14, 0), V(0, -6, 0), V(0, -0.1, 0) },
		{ 0.16, V(-15, 76, -7), V(-0.5, -0.36, -1.02), 122, R, V(14, 16, 0), V(-12, -8, 0), V(0, -10, 0), V(0, -0.25, 0) },
		{ 0.24, V(-16, 26, 1), V(-0.15, -0.22, -1.45), 68, R, V(-24, 22, 0), V(28, -6, 0) },
		{ 0.3, V(-16, -14, 4), V(0.15, -0.1, -1.6), -8, R, V(-38, 24, 0), V(38, -8, 0) },
		{ 0.36, V(-11, -46, 7), V(0.5, 0.12, -1.4), -88, R, V(-44, 25, 0), V(42, -10, 0) },
		{ 0.49, V(-5, -66, 8), V(0.82, 0.26, -0.95), -136, R, V(-42, 25, 0), V(40, -12, 0) },
		{ 0.7, V(-6, -62, 7), V(0.82, 0.14, -0.95), -131, R, V(-38, 25, 0), V(36, -12, 0) },
		{ 0.92, V(-9, -34, 3), V(0.78, -0.4, -1.08), round(106, -0.14), V(0.1, -0.9, 0.3), V(-32, 24, -2), V(28, -12, 3), V(2, 6, 0) },
		rest(1.2),
	})
	-- 3. o encontrao: esconde a lamina atras do corpo, agacha e entra com o ombro esquerdo
	F.golpes[3] = talha({
		{ 0, V(-6, -62, 7), V(0.82, 0.14, -0.95), -131, R, V(-38, 25, 0), V(36, -12, 0) },
		{ 0.12, V(-16, -70, -9), V(0.92, -0.42, -0.86), round(146, -0.16), DOWN, V(32, -18, 0), V(-30, -44, 0), V(2, 24, 0), V(0, -0.3, 0) },
		{ 0.2, V(-12, -78, 18), V(0.95, -0.4, -0.85), round(158, -0.14), DOWN, V(52, -14, 0), V(-52, -42, 0), V(0, 30, 0) },
		{ 0.26, V(-9, -82, 29), V(0.95, -0.36, -0.85), round(165, -0.1), DOWN, V(61, -12, 0), V(-60, -40, 0), V(4, 36, 0) },
		{ 0.4, V(-9, -81, 28), V(0.95, -0.34, -0.85), round(164, -0.1), DOWN, V(60, -12, 0), V(-59, -40, 0), V(4, 36, 0) },
		{ 0.6, V(-7, -66, 14), V(0.88, -0.1, -0.9), round(150, -0.02), DOWN, V(44, -8, 0), V(-46, -36, 0), V(2, 22, 0) },
		{ 0.84, V(-7, -30, 3), V(0.74, -0.5, -1.12), round(102, -0.24), DOWN, V(12, 12, -3), V(-16, -24, 4), V(1, 8, 0) },
		rest(1.1),
	})
	-- 4. salta com a lamina atras da cabeca, para no alto e racha o chao
	F.golpes[4] = talha({
		{ 0, V(-7, -66, 14), V(0.88, -0.1, -0.9), round(150, -0.02), DOWN, V(44, -8, 0), V(-46, -36, 0), V(2, 22, 0) },
		{ 0.13, V(-4, -38, 8), V(0.72, 0.55, -0.9), V(0.45, 0.42, 0.79), V(0.9, -0.1, -0.44), V(52, 2, 0), V(-34, -24, 0), V(4, 10, 0), V(0, -0.3, 0) },
		{ 0.28, V(18, -8, 2), V(0.3, 1.45, -0.6), 140, T, V(-18, 6, 0), V(-50, -8, 0), V(-6, 0, 0), V(0, 2.3, 0) },
		{ 0.43, V(24, -4, 0), V(0.25, 1.5, -0.55), 150, T, V(16, 6, 0), V(-60, -10, 0), V(-12, 0, 0), V(0, 3.1, 0) },
		{ 0.49, V(6, 0, 0), V(0.15, 1.28, -1.02), 92, T, V(36, 5, 0), V(-58, -12, 0), V(-10, 0, 0), V(0, 2.3, 0) },
		{ 0.54, V(-24, 4, 0), V(0.06, 0.25, -1.65), 26, T, V(54, 5, 0), V(-56, -16, 0), V(-6, 0, 0), V(0, 0.8, 0) },
		{ 0.58, V(-48, 6, 0), V(0.05, -0.4, -1.5), -8, T, V(63, 5, 0), V(-61, -18, 0), V(-2, 0, 0), ZERO, f = 0.35 },
		{ 0.66, V(-51, 6, 0), V(0.05, -0.45, -1.5), -9, T, V(65, 5, 0), V(-63, -18, 0), V(-4, 0, 0), ZERO, f = 0.4 },
		{ 0.96, V(-47, 6, 0), V(0.05, -0.42, -1.5), -8, T, V(62, 5, 0), V(-60, -18, 0), V(4, 0, 0), ZERO, f = 0.4 },
		{ 1.16, V(-22, 2, 0), V(0.2, -0.4, -1.45), round(18, -0.26), DOWN, V(34, 8, 0), V(-36, -18, 0), V(4, 0, 0), ZERO, f = 0.1 },
		rest(1.5),
	})
	local function slammed(t)
		return { t, V(-46, 6, 0), V(0.05, -0.42, -1.5), -8, T, V(62, 5, 0), V(-60, -18, 0), V(10, 0, 0), ZERO, f = 0.4 }
	end
	-- As habilidades. Rastilho: risca a ponta no chao como um fosforo e solta em 0.5. Fogueira: crava a lamina em 0.6. Braseiro: um tranco
	-- que joga para a frente o carvao do cesto, em 0.35. Girandola: tres voltas cada vez mais rapidas e o salto que racha o chao em 1.44.
	F.skills.Rastilho = talha({
		rest(0),
		{ 0.15, V(-18, -54, 8), V(0.85, -0.58, -0.92), round(124, -0.34), DOWN, V(38, 8, 0), V(-40, -32, 0), V(4, 14, 0), V(0, -0.15, 0) },
		{ 0.33, V(-21, -66, 10), V(0.88, -0.6, -0.86), round(144, -0.34), DOWN, V(43, 8, 0), V(-45, -34, 0), V(4, 18, 0), V(0, -0.25, 0) },
		{ 0.42, V(-21, -20, 4), V(0.45, -0.58, -1.34), round(66, -0.36), V(-0.5, -0.5, -0.7), V(48, 6, 0), V(-47, -26, 0), V(4, 6, 0) },
		{ 0.47, V(-14, 12, -1), V(0.08, -0.36, -1.6), round(4, -0.3), V(-0.85, 0.35, -0.2), V(47, 6, 0), V(-47, -23, 0) },
		{ 0.51, V(-2, 30, -4), V(-0.06, 0.15, -1.55), V(-0.14, 0.28, -0.95), V(-0.35, 0.9, 0.32), V(43, 8, 0), V(-45, -21, 0), V(2, 0, 0), V(0, 0.1, 0) },
		{ 0.58, V(8, 43, -7), V(-0.1, 0.8, -1.2), V(-0.36, 0.91, -0.2), V(-0.2, 0.14, 0.97), V(36, 10, 0), V(-41, -18, 0), V(6, 0, 0), V(0, 0.2, 0) },
		{ 0.92, V(10, 45, -7), V(-0.06, 0.95, -1.08), V(-0.36, 0.93, 0.1), V(-0.2, -0.18, 0.96), V(32, 10, 0), V(-37, -18, 0), V(8, -4, 0) },
		{ 1.14, V(-2, 26, -3), V(0.15, 0.4, -1.34), V(0.1, 0.66, -0.74), V(0.5, 0.4, 0.6), V(14, 14, -2), V(-16, -16, 2), V(3, -4, 0) },
		rest(1.42),
	})
	F.skills.Fogueira = talha({
		rest(0),
		{ 0.2, V(5, -6, 0), V(0.28, 0.95, -1.12), V(0.14, 0.18, -0.97), DOWN, V(14, 10, -3), V(-16, -18, 4), V(6, 0, 0) },
		{ 0.46, V(16, 0, 0), V(0.12, 1.5, -0.78), V(0, -0.24, -0.97), DOWN, V(-6, 10, -4), V(-22, -18, 4), V(14, 0, 0), V(0, 0.9, 0) },
		{ 0.54, V(2, 0, 0), V(0.08, 1.05, -1.28), V(0, -0.58, -0.81), V(0, -0.8, 0.58), V(28, 8, -2), V(-34, -14, 2), V(6, 0, 0), V(0, 0.45, 0), f = 1.5 },
		{ 0.6, V(-22, 0, 0), V(0.06, 0.34, -1.55), V(0, -0.8, -0.6), V(0, -0.6, 0.8), V(66, 5, 0), V(-56, -8, 0), V(4, 0, 0), ZERO, f = 1.5 },
		{ 0.72, V(-26, 0, 0), V(0.06, 0.22, -1.52), V(0, -0.82, -0.57), V(0, -0.57, 0.82), V(70, 5, 0), V(-58, -8, 0), V(8, 0, 0), ZERO, f = 1.6 },
		{ 1.5, V(-21, 0, 0), V(0.06, 0.3, -1.52), V(0, -0.8, -0.6), V(0, -0.6, 0.8), V(65, 5, 0), V(-56, -8, 0), V(24, 0, 0), ZERO, f = 1.5 },
		{ 1.72, V(4, 2, 0), V(0.14, 0.8, -1.3), V(0.16, -0.3, -0.94), DOWN, V(20, 12, -2), V(-22, -14, 3), V(8, 0, 0), ZERO, f = 0.5 },
		rest(2.05),
	})
	F.skills.Braseiro = talha({
		rest(0),
		{ 0.17, V(-8, -58, 6), V(0.84, -0.16, -0.9), 126, H, V(32, 8, 0), V(-36, -32, 0), V(0, 16, 0), V(0, -0.15, 0) },
		{ 0.28, V(-14, -22, 2), V(0.5, -0.1, -1.34), 66, H, V(42, 6, 0), V(-44, -28, 0), V(0, 6, 0) },
		{ 0.35, V(-15, 16, -2), V(0.1, 0, -1.6), round(2, 0.12), V(-1, 0, 0), V(47, 6, 0), V(-47, -24, 0), V(-2, 0, 0) },
		{ 0.41, V(-10, 24, -3), V(0.02, 0.1, -1.58), round(-12, 0.24), V(-0.97, 0.1, 0.2), V(45, 7, 0), V(-46, -22, 0), V(-2, 0, 0) },
		{ 0.72, V(-9, 20, -2), V(0.05, 0.02, -1.58), round(-8, 0.18), V(-0.97, 0.1, 0.2), V(42, 8, 0), V(-43, -20, 0), V(0, 0, 0) },
		rest(1.15),
	})
	do
		local rows = {
			rest(0),
			{ 0.18, V(-10, -62, 6), V(0.84, -0.3, -0.9), 142, H, V(34, 8, 0), V(-38, -32, 0), V(0, 16, 0), V(0, -0.2, 0) },
			{ 0.28, V(-12, -56, 5), V(0.82, -0.26, -0.94), 134, H, V(38, 6, 0), V(-42, -32, 0), V(0, 12, 0), V(0, -0.15, 0) },
		}
		-- uma volta por vez, cada uma mais curta: 0.34, 0.27 e 0.21 s; a lamina vai a frente do corpo, que se joga para tras
		local t, yaw = 0.34, -34
		for turn, time in { 0.34, 0.27, 0.21 } do
			for k = 1, 6 do
				local swing = math.sin((k + turn) * 1.9)
				table.insert(rows, { t, V(4 - 2 * turn, yaw, -6), V(0.22, -0.12 + 0.05 * turn, -1.62), -yaw - 6, H, V(20 + 6 * swing, yaw + 6, -9), V(-16 - 6 * swing, yaw - 18, 9), V(0, yaw + 14, 0), V(0, 0.05 * k % 2, 0) })
				t += time / 6
				yaw += 60
			end
		end
		local y = 1080 -- tres voltas: daqui em diante, tudo de frente outra vez
		for _, row in {
			{ 1.19, V(-10, y + 20, -3), V(0.2, 0.2, -1.45), V(-0.3, 0.45, -0.84), V(0.7, 0.6, 0), V(54, y + 4, 0), V(-34, y - 18, 0), V(4, y, 0), V(0, -0.25, 0) },
			{ 1.3, V(20, y - 4, 2), V(0.3, 1.48, -0.58), 142, T, V(-10, y + 6, 0), V(-54, y - 8, 0), V(-8, y, 0), V(0, 2.5, 0) },
			{ 1.36, V(14, y, 0), V(0.2, 1.4, -0.8), 112, T, V(28, y + 5, 0), V(-58, y - 10, 0), V(-10, y, 0), V(0, 2.3, 0) },
			{ 1.4, V(-20, y + 4, 0), V(0.08, 0.3, -1.62), 32, T, V(52, y + 5, 0), V(-56, y - 16, 0), V(-6, y, 0), V(0, 0.8, 0) },
		} do
			table.insert(rows, row)
		end
		for _, time in { 1.44, 1.54, 1.86 } do
			local row = slammed(time)
			row[2], row[6], row[7], row[8] = row[2] + V(0, y, 0), row[6] + V(0, y, 0), row[7] + V(0, y, 0), row[8] + V(0, y, 0)
			table.insert(rows, row)
		end
		table.insert(rows, { 2.04, V(-22, y + 2, 0), V(0.2, -0.4, -1.45), round(18, -0.26), DOWN, V(34, y + 8, 0), V(-36, y - 18, 0), V(4, y, 0), ZERO, f = 0.1 })
		table.insert(rows, rest(2.35, y))
		F.skills.Girandola = talha(rows)
	end
	-- Dia em Chamas, a final. Abertura: a pancada que manda o fogo correr pelo chao, em 0.34
	F.abre = talha({
		rest(0),
		{ 0.15, V(14, -12, 2), V(0.32, 1.2, -0.85), 112, T, V(-8, 8, 0), V(-24, -16, 0), V(-4, 4, 0), V(0, 0.4, 0) },
		{ 0.24, V(8, -2, 0), V(0.16, 1.3, -1), 92, T, V(28, 6, 0), V(-38, -14, 0), V(-6, 0, 0), V(0, 0.5, 0) },
		{ 0.3, V(-24, 4, 0), V(0.06, 0.2, -1.65), 24, T, V(50, 5, 0), V(-52, -16, 0), V(-4, 0, 0), V(0, 0.2, 0) },
		slammed(0.34), slammed(0.48), slammed(1.5),
		rest(1.9),
	})
	-- A cena: ergue a lamina diante do rosto, salta e a crava no chao (1.4); o fogo fecha a volta em torno do alvo e ele puxa o calor para o
	-- ferro; arranca a espada branca de tao quente (3.55), ergue-a com a labareda que sobe ao ceu e corta uma vez so, em 5. Depois a
	-- leva ao ombro e espera o fogo baixar. Segundos iguais aos de EfeitosFogareu e de Cena.
	F.dia = talha({
		slammed(0), slammed(0.36),
		{ 0.66, V(-4, -8, 0), V(0.3, 0.3, -1.38), V(0.06, 0.9, -0.42), V(0, -0.42, -0.9), V(16, 8, -2), V(-18, -18, 3), V(4, 0, 0) },
		{ 0.84, V(2, -10, 0), V(0.34, 0.42, -1.3), V(0.04, 1, 0.02), V(0, 0, -1), V(12, 10, -3), V(-14, -20, 4), V(6, 2, 0) },
		{ 1.02, V(4, -8, 0), V(0.3, 0.62, -1.28), V(0.03, 1, 0.04), V(0, 0, -1), V(12, 10, -3), V(-15, -20, 4), V(8, 2, 0) },
		{ 1.2, V(15, 0, 0), V(0.12, 1.5, -0.8), V(0, 0.1, -1), V(0, -1, -0.1), V(-16, 8, -3), V(-34, -14, 3), V(10, 0, 0), V(0, 2, 0) },
		-- em pe na frente dele, enterrada ate perto do guarda-mao: o cabo sobe diante do rosto e ele se apoia nela
		{ 1.31, V(6, 0, 0), V(0.1, 1.5, -1.05), V(0, -0.7, -0.72), V(0, -0.72, 0.7), V(20, 8, -2), V(-46, -12, 2), V(4, 0, 0), V(0, 1.5, 0), f = 2 },
		{ 1.4, V(-16, 0, 0), V(0.06, 1.25, -1.5), V(0, -0.96, -0.28), V(0, -0.28, 0.96), V(54, 5, 0), V(-46, -8, 0), V(-6, 0, 0), ZERO, f = 3.6 },
		{ 1.56, V(-21, 0, 0), V(0.06, 1.1, -1.46), V(0, -0.97, -0.24), V(0, -0.24, 0.97), V(60, 5, 0), V(-50, -8, 0), V(-4, 0, 0), ZERO, f = 3.8 },
		{ 2.1, V(-18, 0, 0), V(0.06, 1.18, -1.48), V(0, -0.965, -0.26), V(0, -0.26, 0.965), V(56, 5, 0), V(-48, -8, 0), V(14, 0, 0), ZERO, f = 3.7 },
		{ 3.1, V(-16, 0, 0), V(0.06, 1.22, -1.48), V(0, -0.96, -0.28), V(0, -0.28, 0.96), V(54, 5, 0), V(-47, -8, 0), V(20, 0, 0), ZERO, f = 3.7 },
		{ 3.42, V(-28, -4, 0), V(0.1, 0.95, -1.44), V(0, -0.96, -0.28), V(0, -0.28, 0.96), V(68, 5, 0), V(-54, -10, 0), V(10, 0, 0), V(0, -0.1, 0), f = 3.8 },
		{ 3.55, V(-2, -6, 0), V(0.2, 0.7, -1.34), V(0.05, 0.3, -0.95), V(0, -0.95, -0.3), V(40, 8, 0), V(-42, -16, 0), V(4, 0, 0), V(0, 0.2, 0), f = 0.4 },
		{ 3.72, V(13, -8, 2), V(0.28, 1.3, -0.86), 96, T, V(26, 10, 0), V(-32, -18, 0), V(4, 2, 0), V(0, 0.15, 0) },
		{ 4.1, V(15, -9, 2), V(0.28, 1.38, -0.78), 101, T, V(28, 10, 0), V(-35, -18, 0), V(8, 4, 0), V(0, 0.1, 0) },
		{ 4.55, V(19, -9, 2), V(0.26, 1.46, -0.64), 116, T, V(32, 10, 0), V(-42, -18, 0), V(-2, 4, 0) },
		{ 4.86, V(24, -8, 2), V(0.25, 1.5, -0.55), 132, T, V(34, 8, 0), V(-48, -16, 0), V(-10, 2, 0) },
		{ 4.94, V(4, 0, 0), V(0.14, 1.2, -1.1), 84, T, V(48, 5, 0), V(-54, -14, 0), V(-8, 0, 0), V(0, 0, -1.1) },
		{ 5, V(-30, 4, 0), V(0.05, 0, -1.62), 14, T, V(58, 5, 0), V(-58, -16, 0), V(-4, 0, 0), V(0, 0, -2) },
		{ 5.06, V(-50, 6, 0), V(0.05, -0.44, -1.5), -9, T, V(65, 5, 0), V(-62, -18, 0), V(0, 0, 0), V(0, 0, -2.3), f = 0.4 },
		{ 5.7, V(-46, 6, 0), V(0.05, -0.42, -1.5), -8, T, V(62, 5, 0), V(-60, -18, 0), V(14, 0, 0), V(0, 0, -2.3), f = 0.4 },
		{ 6.05, V(-14, -4, 0), V(0.3, 0.1, -1.42), V(0.1, 0.5, -0.86), V(0, -0.86, -0.5), V(30, 8, 0), V(-34, -18, 0), V(6, 0, 0), V(0, 0, -1.9) },
		{ 6.34, V(0, -14, 0), V(0.9, 0.5, -1.3), V(0.22, 0.97, 0.1), V(0.2, 0.05, -1), V(12, 10, -3), V(-14, -18, 4), V(2, 6, 0), V(0, 0, -1), o = 0.5 },
		shoulder(6.6, V(-4, -8, -3), V(8, 12, -5), V(-10, -16, 6), V(2, 6, 0), V(0, 0, -0.3)),
		shoulder(7.6, V(-1, -6, -2), V(7, 12, -5), V(-9, -16, 6), V(5, 6, 0)),
		{ 7.9, V(-5, 2, -2), V(0.95, 0.1, -1.3), V(0.72, 0.66, -0.2), V(0.5, -0.5, -0.4), V(-6, 18, -5), V(4, -14, 6), V(3, 2, 0), o = 0.5 },
		rest(8.3),
	})
	-- as posturas
	function F.planta(P, palm, blade)
		local tr = P.torso.Rotation
		return F.assenta(P, palm, tr:VectorToObjectSpace(blade), tr:VectorToObjectSpace(UP), { mao = V(0, 0, -0.35), outra = V(0, 0, 0.6), corpo = { -1.9, 0.8 }, planta = true, fundo = 0.12 })
	end
	function F.leva(P, drop, r)
		local g = F.ombro
		return haft(P, g.palm + V(0, drop, 0), r * g.blade, r * g.dorso, { mao = V(0, 0, -0.35), outra = V(0, 0, 0.85), solta = 1 })
	end
	function F.arrasta(P, palm, blade, back) -- correndo: numa mao so, a ponta no chao atras; back = para onde olha o dorso
		local tr = P.torso.Rotation
		return F.assenta(P, palm, tr:VectorToObjectSpace(blade), tr:VectorToObjectSpace(back), { mao = V(0, 0, -0.35), outra = V(0, 0, 0.85), solta = 1, planta = true })
	end
	function F.segura(P, grip, blade, edge) -- as duas maos, nas animacoes que ja existiam (dash)
		return F.assenta(P, grip, blade, edge, { mao = V(0, 0, -0.35), outra = V(0, 0, 0.6), corpo = { -1.9, 0.8 } })
	end
end
-- Tridente. Parado ele fica em pe ao lado, com o pe do cabo no chao e so a mao direita, como as sentinelas. Para bater, a esquerda
-- entra na frente, longe da direita, e a haste corre por dentro dela. Linha: { t, tronco, palma direita (no tronco), lamina, dentes,
-- pernaE, pernaD, cabeca, deslocamento }. Dentes: "H" = deitados no plano do chao; "L" = abertos de lado a lado. m e e = onde a
-- direita e a esquerda seguram; o = 1: so a direita (la = braco esquerdo); loc = lamina e dentes nos eixos do tronco.
do
	local T = { golpes = {}, PE = -3.15 }
	M.tridente = T
	T.guarda = { torso = V(-1, -10, 0), palm = V(1.62, 0.12, -1), blade = V(0.05, 1, -0.07), ll = V(5, 8, -4), rl = V(-7, -20, 5), la = V(3, 0, -10) }
	local LEFT = V(-1, 0, 0)
	local function forca(rows)
		local keys = {}
		for i, r in rows do
			local teeth = if r[5] == "H" then UP:Cross(r[4]) elseif r[5] == "L" then LEFT else r[5]
			local blade, edge = aim(r[2], r[4], teeth)
			if r.loc then
				blade, edge = r[4].Unit, teeth.Unit
			end
			keys[i] = {
				t = r[1], torso = r[2], grip = r[3], blade = blade, edge = edge, la = r.la or V(20, 0, -12), ll = r[6], rl = r[7], head = r[8] or ZERO, off = r[9] or ZERO,
				mao = V(0, 0, -(r.m or -1.2)), outra = V(0, 0, -(r.e or 0.4)), extra = V(0, r.o or 0, 0), corpo = { -3, 2.6 },
			}
		end
		return keys
	end
	local function rest(t, turn, off)
		local g, yaw = T.guarda, V(0, turn or 0, 0)
		local spun = ori(0, turn or 0, 0)
		return { t, g.torso + yaw, g.palm, spun * g.blade, spun * LEFT, g.ll + yaw, g.rl + yaw, yaw, off, m = 0, e = 1.4, o = 1, la = g.la }
	end
	-- 1. estocada: recolhe na cintura, de lado, e a haste corre pela mao da frente ate o braco esticar
	T.golpes[1] = forca({
		rest(0),
		{ 0.14, V(-8, -66, 4), V(1.2, -0.35, -0.75), V(0, 0.05, -1), "H", V(34, 8, 0), V(-36, -36, 0), ZERO, V(0, -0.15, 0), m = -1.5, e = 0.55 },
		{ 0.2, V(-18, -16, 1), V(0.45, -0.2, -1.4), V(0, 0.03, -1), "H", V(47, 6, 0), V(-47, -24, 0), ZERO, V(0, -0.1, 0), m = -1.6, e = -0.5 },
		{ 0.25, V(-26, 14, -2), V(0.1, -0.02, -1.65), V(0, 0.01, -1), "H", V(55, 5, 0), V(-55, -18, 0), V(-4, 0, 0), m = -1.8, e = -1.3 },
		{ 0.38, V(-25, 16, -2), V(0.1, -0.02, -1.62), V(0, 0.02, -1), "H", V(53, 5, 0), V(-53, -18, 0), V(-4, 0, 0), m = -1.8, e = -1.3 },
		{ 0.58, V(-14, -22, 0), V(0.75, -0.2, -1.2), V(0.04, 0.16, -0.98), "H", V(36, 8, 0), V(-38, -22, 0), m = -1.1, e = 0.5 },
		{ 0.82, V(-5, -18, 0), V(1.4, 0.05, -1.05), V(0.12, 0.86, -0.5), "L", V(14, 10, -2), V(-16, -22, 3), m = -0.3, e = 1.2, o = 0.5 },
		rest(1.06),
	})
	-- 2. prende o que os dentes acharam, torce para a esquerda e varre de volta ate a direita
	T.golpes[2] = forca({
		{ 0, V(-20, 8, 0), V(0.25, -0.1, -1.5), V(0, 0.02, -1), "H", V(46, 6, 0), V(-46, -18, 0), m = -1.6, e = -0.8 },
		{ 0.13, V(-12, 58, -5), V(0.4, 0.05, -1.3), round(-96, 0.12), "H", V(36, 16, 0), V(-32, -8, 0), V(0, -8, 0), V(0, -0.2, 0), m = -1.2, e = -0.1 },
		{ 0.2, V(-15, 24, -1), V(0.3, -0.05, -1.45), round(-42, 0.02), "H", V(-20, 22, 0), V(28, -6, 0), m = -1.3, e = -0.2 },
		{ 0.26, V(-16, -16, 3), V(0.4, -0.08, -1.42), round(18, 0), "H", V(-38, 25, 0), V(40, -8, 0), m = -1.3, e = 0 },
		{ 0.33, V(-14, -50, 5), V(0.8, 0, -1.15), round(82, 0.03), "H", V(-44, 26, 0), V(44, -10, 0), m = -1.3, e = 0.4 },
		{ 0.47, V(-11, -66, 6), V(1.05, 0.05, -0.85), round(118, 0.1), "H", V(-41, 25, 0), V(41, -12, 0), m = -1.3, e = 0.6 },
		{ 0.68, V(-7, -48, 4), V(1.2, 0.1, -0.9), V(0.66, 0.66, 0.34), "H", V(-26, 20, 0), V(26, -14, 0), m = -0.9, e = 0.7 },
		{ 0.9, V(-3, -20, 1), V(1.5, 0.15, -1), V(0.14, 0.97, 0.05), "L", V(-6, 12, -2), V(5, -18, 4), m = -0.2, e = 1.3, o = 0.5 },
		rest(1.1),
	})
	-- 3. a roda: uma volta inteira do corpo com o tridente esticado, puxando a agua em volta
	do
		local rows = {
			{ 0, V(-10, -60, 5), V(1.05, 0.05, -0.85), round(112, 0.1), "H", V(-38, 25, 0), V(38, -12, 0), m = -1.3, e = 0.6 },
			{ 0.14, V(-18, -76, 7), V(1.1, -0.2, -0.8), round(130, -0.02), "H", V(24, 4, 0), V(-34, -50, 0), V(2, 14, 0), V(0, -0.3, 0), m = -1.3, e = 0.5 },
		}
		for i = 0, 7 do -- o corpo puxa, o tridente vem um pouco atras
			local yaw = -40 + 54 * i
			local up = math.sin(i / 7 * math.pi)
			table.insert(rows, { 0.2 + 0.038 * i, V(-12, yaw, -4), V(0.5, 0, -1.45), round(64 - yaw - 8 * i, 0.04), "H", V(26, yaw + 10, -4), V(-30, yaw - 10, 5), V(0, math.min(yaw + 30, 360), 0), V(0, 0.7 * up, 0), m = -1.7, e = -0.6 })
		end
		for _, row in {
			{ 0.56, V(-17, 384, -3), V(0.3, -0.05, -1.45), round(-52, 0), "H", V(46, 366, 0), V(-46, 342, 0), V(0, 360, 0), m = -1.6, e = -0.5 },
			{ 0.7, V(-14, 388, -3), V(0.3, 0, -1.42), round(-62, 0.06), "H", V(42, 366, 0), V(-42, 342, 0), V(0, 360, 0), m = -1.5, e = -0.4 },
			{ 0.94, V(-5, 352, 0), V(1.35, 0.1, -1.05), V(0.05, 0.93, -0.35), "L", V(14, 366, -2), V(-15, 340, 4), V(0, 360, 0), m = -0.3, e = 1.2, o = 0.5 },
			rest(1.16, 360),
		} do
			table.insert(rows, row)
		end
		T.golpes[3] = forca(rows)
	end
	-- 4. o arpao: salta com o tridente erguido nas duas maos e crava os tres dentes no chao
	T.golpes[4] = forca({
		{ 0, V(-15, 24, -2), V(0.3, 0, -1.42), round(-50, 0.05), "H", V(40, 6, 0), V(-40, -18, 0), m = -1.5, e = -0.4 },
		{ 0.14, V(-24, -8, 0), V(0.85, -0.05, -1.15), V(0.1, 0.72, -0.68), "L", V(56, 8, 0), V(-28, -16, 0), V(8, 0, 0), V(0, -0.55, 0), m = -0.5, e = 0.9 },
		{ 0.27, V(14, -34, 0), V(1, 1.5, -0.35), V(0, 0.2, -0.98), "L", V(-18, 6, 0), V(-52, -10, 0), V(-6, 0, 0), V(0, 2.7, 0), m = -0.9, e = 0.6 },
		{ 0.38, V(18, -38, 0), V(1.05, 1.6, -0.2), V(0, -0.14, -0.99), "L", V(24, 6, 0), V(-60, -12, 0), V(-14, 0, 0), V(0, 3.1, 0), m = -0.9, e = 0.6 },
		{ 0.45, V(-12, -10, 0), V(0.55, 0.75, -1.35), V(0, -0.5, -0.87), "L", V(48, 5, 0), V(-56, -14, 0), V(-10, 0, 0), V(0, 1.4, 0), m = 0, e = 1.3 },
		{ 0.49, V(-30, 2, 0), V(0.3, -0.02, -1.5), V(0, -0.57, -0.82), "L", V(62, 5, 0), V(-58, -18, 0), V(-6, 0, 0), m = 0.8, e = 1.75 },
		{ 0.6, V(-34, 2, 0), V(0.28, -0.06, -1.5), V(0, -0.58, -0.81), "L", V(64, 5, 0), V(-60, -18, 0), V(-6, 0, 0), m = 0.8, e = 1.75 },
		{ 0.8, V(-31, 2, 0), V(0.28, -0.04, -1.5), V(0, -0.57, -0.82), "L", V(61, 5, 0), V(-58, -18, 0), V(-2, 0, 0), m = 0.8, e = 1.75 },
		{ 0.98, V(-16, -16, 0), V(0.7, 0.2, -1.3), V(0.06, 0.1, -0.99), "L", V(40, 6, 0), V(-40, -20, 0), V(4, 0, 0), m = -0.4, e = 1 },
		{ 1.18, V(-5, -14, 0), V(1.4, 0.12, -1.05), V(0.08, 0.95, -0.3), "L", V(16, 10, -2), V(-17, -20, 3), m = -0.2, e = 1.3, o = 0.5 },
		rest(1.4),
	})
	-- Redemoinho, a final. Abertura: ergue o tridente em pe e bate o pe do cabo no chao em 0.34: dali corre a onda
	local function stamped(t)
		return { t, V(-20, -14, 0), V(1, -0.12, -1.25), V(0.02, 1, -0.06), "L", V(50, 6, 0), V(-44, -22, 0), V(4, 0, 0), m = 0, e = 1.3, o = 0 }
	end
	T.abre = forca({
		rest(0),
		{ 0.17, V(10, -12, 0), V(1, 1.25, -0.9), V(0.02, 1, 0.05), "L", V(-10, 8, 0), V(-22, -16, 0), V(8, 0, 0), V(0, 0.45, 0), m = 0, e = 1.3 },
		{ 0.26, V(-4, -12, 0), V(1, 0.9, -1.1), V(0.02, 1, 0), "L", V(34, 8, 0), V(-34, -18, 0), V(2, 0, 0), V(0, 0.2, 0), m = 0, e = 1.3 },
		stamped(0.34), stamped(0.5), stamped(1.5),
		rest(1.9),
	})
	-- A cena: segura o tridente em pe enquanto o redemoinho abre; puxa o mar para cima com ele (1.3); corre pela tromba d'agua, dando a
	-- volta nela, ate passar por cima do alvo (3.85); mergulha pelo olho e crava em 4.4; o mar se fecha em 5.
	-- Segundos iguais aos de EfeitosTridente e de Cena.
	local rows = {
		stamped(0), stamped(0.5),
		{ 0.86, V(-34, -46, 4), V(1.1, -0.45, -0.85), round(34, -0.22), "H", V(58, 8, 0), V(-40, -40, 0), V(6, 0, 0), V(0, -0.7, 0), m = -1, e = 0.7 },
		{ 1.06, V(-10, -14, 0), V(0.6, 0.5, -1.4), V(0.05, 0.5, -0.86), "L", V(36, 8, 0), V(-34, -22, 0), V(12, 0, 0), m = -1, e = 0.5 },
		{ 1.3, V(12, -6, 0), V(0.5, 1.5, -0.85), V(0.02, 1, -0.05), "L", V(16, 8, 0), V(-22, -18, 0), V(18, 0, 0), V(0, 0.25, 0), m = -1, e = 0.1 },
		{ 1.95, V(14, -8, 1), V(0.5, 1.55, -0.8), V(0.03, 1, 0), "L", V(16, 8, 0), V(-24, -18, 0), V(22, 0, 0), V(0, 0.35, 0), m = -1, e = 0.1 },
		{ 2.16, V(-32, -38, 0), V(0.95, -0.2, -1.05), V(0.5, 0.2, -0.84), "H", V(66, 6, 0), V(-34, -20, 0), V(16, 0, 0), V(0, -1, 0), m = -1, e = 0.6 },
	}
	-- a volta pela tromba: { t, guinada, x, altura, z } em torno do alvo, 12 studs a frente
	for i, q in { { 2.36, -62, 2.4, 3.4, -4.6 }, { 2.6, -14, 6.8, 6.4, -9 }, { 2.86, 42, 6.4, 9.4, -15.6 }, { 3.12, 96, 0.6, 12.6, -19 }, { 3.36, 150, -5.8, 15.8, -16 }, { 3.58, 214, -5.2, 18.6, -10 } } do
		local low = if i % 2 == 0 then 6 else -6
		table.insert(rows, { q[1], V(-24, q[2], 18), V(0.9, -0.3, -1.05), V(0.86, -0.12, 0.3), V(0, 0.2, 1), V(52 + low, q[2] + 20, -6), V(-46 + low, q[2] - 24, 6), V(6, q[2] + 24, 10), V(q[3], q[4], q[5]), m = -1.2, e = -0.1, loc = true })
	end
	local DOWN = V(0, -1, -0.06)
	for _, row in {
		{ 3.84, V(-8, 352, 0), V(0.5, 1.5, -0.8), V(0, -0.96, -0.26), "L", V(30, 366, -6), V(-36, 350, 6), V(-20, 360, 0), V(0, 21, -10.6), m = -1.2, e = 0.1 },
		{ 4.16, V(-14, 356, 0), V(0.5, 1.58, -0.75), DOWN, "L", V(40, 366, -6), V(-44, 350, 6), V(-30, 360, 0), V(0, 21.6, -10.6), m = -1.2, e = 0.1 },
		{ 4.3, V(-30, 360, 0), V(0.4, 1.1, -1.1), DOWN, "L", V(-6, 364, -3), V(-30, 352, 3), V(-34, 360, 0), V(0, 12, -10.4), m = -1, e = 0.3 },
		{ 4.4, V(-42, 360, 0), V(0.35, 0.75, -1.35), DOWN, "L", V(58, 368, 0), V(-22, 346, 0), V(-16, 360, 0), V(0, 3.2, -10.1), m = -1, e = 0.3 },
		{ 4.55, V(-46, 360, 0), V(0.35, 0.7, -1.35), DOWN, "L", V(64, 368, 0), V(-20, 346, 0), V(-12, 360, 0), V(0, 2.9, -10.1), m = -1, e = 0.3 },
		{ 4.96, V(-44, 360, 0), V(0.35, 0.72, -1.35), DOWN, "L", V(62, 368, 0), V(-20, 346, 0), V(-8, 360, 0), V(0, 2.95, -10.1), m = -1, e = 0.3 },
		{ 5.18, V(10, 350, 0), V(0.9, 0.9, -1.1), V(0.1, 0.6, -0.8), "L", V(30, 368, 0), V(-34, 346, 0), V(4, 360, 0), V(0, 7, -7.6), m = -0.6, e = 0.8 },
		{ 5.5, V(-28, 346, 0), V(1, -0.1, -1.15), V(0.1, 0.94, -0.3), "L", V(54, 368, 0), V(-46, 340, 0), V(10, 360, 0), V(0, -0.2, -5), m = -0.1, e = 1.3, o = 0.3 },
		rest(5.8, 360, V(0, 0, -5)), rest(5.98, 360, V(0, 0, -5)),
		{ 6.16, V(6, 352, 0), V(1.6, 0.1, -1), V(0.1, 0.9, -0.4), "L", V(30, 366, 0), V(-20, 346, 0), V(-4, 360, 0), V(0, 2.8, -2.6), m = 0, e = 1.4, o = 1, la = V(30, 0, -40) },
		{ 6.36, V(-20, 352, 0), V(1.5, 0.3, -1), V(0.08, 0.98, -0.16), "L", V(44, 366, 0), V(-40, 342, 0), V(8, 360, 0), m = 0, e = 1.4, o = 1, la = V(10, 0, -22) },
		rest(6.7, 360),
	} do
		table.insert(rows, row)
	end
	T.mar = forca(rows)
	-- Fundo do Mar: colhe a agua la atras, perto do chao, e a joga para a frente por baixo (solta em 0.35). Tubarao (solta em 0.3): rege as tres
	-- barbatanas com varridas (0.44, 0.7, 0.96), baixa os dentes ate o chao e puxa o bicho para cima em 1.44.
	T.skills = {
		FundoDoMar = forca({
			rest(0),
			{ 0.15, V(-20, -58, 6), V(1.15, -0.45, -0.85), V(0.5, -0.42, -0.76), "L", V(40, 8, 0), V(-40, -34, 0), V(6, 14, 0), m = -0.8, e = 0.9 },
			{ 0.26, V(-24, -44, 5), V(0.95, -0.5, -1.1), V(0.3, -0.42, -0.86), "L", V(46, 8, 0), V(-42, -30, 0), V(8, 10, 0), m = -0.8, e = 0.8 },
			{ 0.35, V(-10, 12, -2), V(0.25, 0.1, -1.6), V(0, 0.12, -0.99), "L", V(46, 5, 0), V(-48, -18, 0), V(-2, 0, 0), m = -1, e = 0.5 },
			{ 0.42, V(2, 24, -3), V(0.2, 0.55, -1.45), V(-0.04, 0.6, -0.8), "L", V(38, 6, 0), V(-46, -18, 0), V(-4, 0, 0), V(0, 0.15, 0), m = -1, e = 0.5 },
			{ 0.56, V(3, 24, -3), V(0.22, 0.6, -1.42), V(-0.04, 0.66, -0.75), "L", V(37, 6, 0), V(-45, -18, 0), V(-4, 0, 0), V(0, 0.1, 0), m = -1, e = 0.5 },
			{ 0.82, V(-4, -6, 0), V(1, 0.2, -1.2), V(0.06, 0.9, -0.43), "L", V(20, 8, 0), V(-24, -20, 0), m = -0.3, e = 1.2, o = 0.5 },
			rest(1.1),
		}),
		Tubarao = forca({
			rest(0),
			{ 0.18, V(-10, -60, 5), V(1.05, 0.15, -0.85), round(112, 0.3), "H", V(30, 10, 0), V(-34, -30, 0), V(0, 20, 0), m = -1.2, e = 0.6 },
			{ 0.34, V(-12, -44, 5), V(0.8, 0.05, -1.1), round(84, 0.1), "H", V(40, 12, 0), V(-42, -22, 0), V(0, 16, 0), m = -1.3, e = 0.4 },
			{ 0.44, V(-15, 18, -1), V(0.3, 0, -1.45), round(-26, 0.02), "H", V(44, 10, 0), V(-44, -14, 0), m = -1.3, e = -0.2 },
			{ 0.52, V(-12, 54, -5), V(0.4, 0.08, -1.3), round(-88, 0.14), "H", V(40, 16, 0), V(-38, -8, 0), V(0, -12, 0), m = -1.2, e = -0.1 },
			{ 0.6, V(-12, 50, -4), V(0.4, 0.06, -1.32), round(-80, 0.12), "H", V(38, 16, 0), V(-36, -8, 0), V(0, -10, 0), m = -1.2, e = -0.1 },
			{ 0.7, V(-16, -14, 3), V(0.4, -0.05, -1.42), round(20, 0.02), "H", V(42, 14, 0), V(-42, -12, 0), m = -1.3, e = 0 },
			{ 0.78, V(-12, -56, 5), V(0.95, 0.06, -0.98), round(100, 0.12), "H", V(38, 12, 0), V(-42, -24, 0), V(0, 16, 0), m = -1.3, e = 0.5 },
			{ 0.86, V(-12, -50, 5), V(0.88, 0.04, -1.04), round(92, 0.1), "H", V(40, 12, 0), V(-42, -22, 0), V(0, 14, 0), m = -1.3, e = 0.5 },
			{ 0.96, V(-16, 16, -1), V(0.3, 0, -1.45), round(-24, 0), "H", V(46, 10, 0), V(-46, -14, 0), m = -1.3, e = -0.2 },
			{ 1.04, V(-16, 40, -4), V(0.35, 0, -1.35), round(-66, -0.05), "H", V(46, 14, 0), V(-44, -10, 0), V(0, -8, 0), m = -1.2, e = 0 },
			{ 1.2, V(-34, 8, 0), V(0.5, -0.5, -1.35), V(0.02, -0.38, -0.92), "L", V(58, 8, 0), V(-46, -22, 0), V(14, 0, 0), m = -0.6, e = 1 },
			{ 1.34, V(-36, 4, 0), V(0.48, -0.5, -1.36), V(0.02, -0.4, -0.91), "L", V(60, 8, 0), V(-46, -22, 0), V(18, 0, 0), m = -0.6, e = 1 },
			{ 1.44, V(6, -2, 0), V(0.5, 0.95, -1.2), V(0.02, 0.72, -0.69), "L", V(26, 8, 0), V(-30, -18, 0), V(10, 0, 0), V(0, 0.2, 0), m = -0.8, e = 0.6 },
			{ 1.52, V(16, -6, 0), V(0.5, 1.5, -0.8), V(0.02, 1, 0.04), "L", V(14, 8, 0), V(-24, -18, 0), V(20, 0, 0), V(0, 0.25, 0), m = -1, e = 0.1 },
			{ 1.9, V(14, -8, 1), V(0.5, 1.5, -0.82), V(0.03, 1, 0), "L", V(16, 8, 0), V(-24, -18, 0), V(20, 0, 0), m = -1, e = 0.1 },
			{ 2.16, V(-2, -12, 0), V(1.2, 0.5, -1.1), V(0.05, 1, -0.05), "L", V(12, 8, -2), V(-16, -20, 3), V(4, 0, 0), m = -0.2, e = 1.3, o = 0.5 },
			rest(2.45),
		}),
	}
	-- em pe ao lado do corpo: a altura da mao e a que deixa o pe do cabo `lift` studs acima do chao
	function T.planta(P, palm, blade, lift)
		blade = blade.Unit
		P.ra, P.blade = P.ra or CFrame.identity, P.blade or V(0, 0, -1) -- solve quer o braco, que so fica pronto abaixo
		local floor = solve(P).low
		local tr = P.torso.Rotation
		local foot = (P.torso * (palm + tr:VectorToObjectSpace(blade) * T.PE)).Y
		palm += tr:VectorToObjectSpace(V(0, floor + lift - foot, 0))
		return haft(P, palm, tr:VectorToObjectSpace(blade), tr:VectorToObjectSpace(LEFT), { mao = ZERO, outra = V(0, 0, -1.4), solta = 1 })
	end
	-- correndo e no dash: numa mao so, deitado para a frente
	function T.leva(P, palm, blade, edge)
		return haft(P, palm, blade, edge, { mao = V(0, 0, 0.3), outra = V(0, 0, -1.4), solta = 1 })
	end
end
-- uma animacao de uma mao refeita com as duas: o cabo vem para a frente do peito, ate a mao esquerda alcancar
local function duas(def, long)
	local copy = table.clone(def)
	copy.fn = function(t)
		local P = def.fn(t)
		local ba = P.ra:VectorToObjectSpace(P.blade)
		local blade, edge = P.blade.Unit, (P.ra * CFrame.Angles(math.atan2(ba.Y, -ba.Z), 0, 0)).YVector
		local grip = V(1, 0.5, 0) + P.ra * PALM
		for _ = 1, 6 do
			local front = -1.25 + 0.45 * math.clamp((grip.Y - 0.6) / 0.6, 0, 1) -- acima do ombro pode ficar mais perto
			grip = V(grip.X, grip.Y, math.min(grip.Z, front))
			local to = grip - blade * SPREAD - V(-1, 0.5, 0)
			grip -= to.Unit * math.max(0, to.Magnitude - PALM.Magnitude - 0.6)
		end
		-- lamina virada para tras passa ao lado do corpo, nao por dentro dele
		if blade.Z > 0 and grip.Y < 0.9 then
			local side = math.max(blade.X, (1.2 - grip.X) * blade.Z / math.max(0.3, -0.55 - grip.Z))
			blade = V(side, blade.Y, blade.Z).Unit
		end
		return if long then long(P, grip, blade, edge) else hands(P, grip, blade, edge)
	end
	return copy
end

local DEFS = {
	-- acorrentado pelo Selo: bracos presos ao corpo, puxando para um lado e para o outro
	BonecoTravado = {
		length = 1.5,
		loop = true,
		priority = Enum.AnimationPriority.Movement,
		ground = "follow",
		fn = function(t)
			local a = TAU * t / 1.5
			local s, s2, s3 = math.sin(a), math.sin(2 * a + 0.5), math.sin(5 * a)
			local right = ori(0, 0, 5 + 3 * s3) * ori(-14 + 5 * s2, 0, 0)
			return {
				torso = ori(-13 + 8 * s2, 20 * s, 8 * s + 1.5 * s3),
				head = ori(6 + 12 * s2, 24 * s, -6 * s),
				la = ori(0, 0, -5 + 3 * s3) * ori(-14 - 5 * s2, 0, 0),
				ra = right,
				blade = right * V(0, 0, -1),
				ll = ori(20 + 5 * s, 10, -9),
				rl = ori(-20 + 5 * s, -14, 9),
			}
		end,
	},
	-- arma guardada: solto, passa o peso de uma perna para a outra e olha em volta
	ParadoLivre = {
		length = 6,
		loop = true,
		priority = Enum.AnimationPriority.Idle,
		ground = "follow",
		fn = function(t)
			local a = TAU * t / 6
			local b = math.sin(3 * a) -- respira tres vezes por volta
			local w = math.sin(a) -- peso
			local look = math.sin(a - 0.7) + 0.35 * math.sin(2 * a)
			local right = ori(0, 0, 8 + 2 * b - 2 * w) * ori(4 + 3 * b + 3 * w, 0, 0)
			return {
				torso = ori(-1.5 - 1.3 * b, -5 + 4 * w, 2.4 * w),
				head = ori(-1 + 1.5 * b, 15 * look, -1.5 * w),
				la = ori(0, 0, -8 - 2 * b - 2 * w) * ori(4 + 3 * b - 3 * w, 0, 0),
				ra = right,
				blade = right * V(0, 0, -1),
				ll = ori(5 - 2 * w, 9, -5),
				rl = ori(-6 - 2 * w, -14, 5),
			}
		end,
	},
	ArLivre = {
		length = 0.8,
		loop = true,
		priority = Enum.AnimationPriority.Movement,
		ground = "clamp",
		fn = function(t)
			local b = math.sin(TAU * t / 0.8)
			local right = ori(0, 0, 58 + 4 * b) * ori(-10, 0, 0)
			return {
				torso = ori(-8, -8, 0),
				head = ori(-4, 0, 0),
				la = ori(0, 0, -58 - 4 * b) * ori(20, 0, 0),
				ra = right,
				blade = right * V(0, 0, -1),
				ll = ori(34 + 3 * b, 0, 0),
				rl = ori(-26 - 3 * b, 0, 0),
				liftL = V(0, 0.45, 0),
			}
		end,
	},
	-- voo: bracos e pernas batendo, para o corpo nao ficar duro no ar
	BonecoVoo = {
		length = 0.6,
		loop = true,
		priority = Enum.AnimationPriority.Action2,
		ground = "clamp",
		fn = function(t)
			local a = TAU * t / 0.6
			local s, c = math.sin(a), math.cos(a)
			local right = ori(0, 0, 48 - 20 * s) * ori(108 - 44 * c, 0, 0)
			return {
				torso = ori(80 + 6 * s, 6 * c, 9 * c),
				head = ori(54 + 14 * c, 8 * s, 0),
				la = ori(0, 0, -48 - 20 * s) * ori(112 + 44 * c, 0, 0),
				ra = right,
				blade = right * V(0, 0, -1),
				ll = ori(104 + 26 * s, 0, -8),
				rl = ori(92 - 26 * s, 0, 8),
			}
		end,
	},
	-- erguido pela energia da Ruina: peito aberto, se debatendo
	BonecoPreso = {
		length = 1.2,
		loop = true,
		priority = Enum.AnimationPriority.Action2,
		ground = "clamp",
		fn = function(t)
			local a = TAU * t / 1.2
			local s, s2, s3 = math.sin(a), math.sin(2 * a + 0.6), math.sin(3 * a)
			local right = ori(0, 0, 74 - 9 * s2) * ori(-22 + 10 * s3, 0, 0)
			return {
				torso = ori(13 + 5 * s, 9 * s2, 5 * s3),
				head = ori(26 + 10 * s2, 20 * s, 6 * s3),
				la = ori(0, 0, -74 - 9 * s3) * ori(-22 + 10 * s2, 0, 0),
				ra = right,
				blade = right * V(0, 0, -1),
				ll = ori(-8 + 26 * s2, 0, -6),
				rl = ori(-16 - 24 * s, 0, 8),
			}
		end,
	},
	BonecoParado = {
		length = 2,
		loop = true,
		priority = Enum.AnimationPriority.Idle,
		ground = "follow",
		fn = function(t)
			local b = math.sin(TAU * t / 2)
			return {
				torso = ori(-4 - 1.2 * b, 0, 0),
				head = ori(b, 0, 0),
				la = ori(0, 0, -12 - 2 * b) * ori(8 + 3 * b, 0, 0),
				ra = ori(0, 0, 12 + 2 * b) * ori(8 + 3 * b, 0, 0),
				blade = V(0, 0, -1),
				ll = ori(12, 8, -3),
				rl = ori(-13, -14, 4),
			}
		end,
	},
	Parado = {
		length = 2,
		loop = true,
		priority = Enum.AnimationPriority.Idle,
		ground = "follow",
		fn = function(t)
			local b = math.sin(TAU * t / 2)
			local arm = ori(1.5 * b, 0, 2 * b)
			return {
				torso = ori(-4 - 1.2 * b, -16, 0),
				head = ori(1 * b, 0, 0),
				la = ori(0, 0, -12 - 2 * b) * ori(8 + 3 * b, 0, 0),
				ra = arm * armTo(REST.arm, REST.blade),
				blade = arm * REST.blade,
				ll = ori(13, 4, -3),
				rl = ori(-14, -24, 4),
			}
		end,
	},
	Ar = {
		length = 0.8,
		loop = true,
		priority = Enum.AnimationPriority.Movement,
		ground = "clamp",
		fn = function(t)
			local b = math.sin(TAU * t / 0.8)
			return {
				torso = ori(-8, -8, 0),
				head = ori(-4, 0, 0),
				la = ori(0, 0, -58 - 4 * b) * ori(20, 0, 0),
				ra = armTo(V(0.9, 0.1, 0.3), V(0.5, 0.5, 0.7)),
				blade = V(0.5, 0.5, 0.7).Unit,
				ll = ori(34 + 3 * b, 0, 0),
				rl = ori(-26 - 3 * b, 0, 0),
				liftL = V(0, 0.45, 0),
			}
		end,
	},
}

---------------------------------------------------------------- inimigos da dungeon
-- Todo golpe segura a pose de aviso antes de bater. Os segundos do acerto se repetem no modulo Inimigos.

local OCO = { V(-6, -16, 0), V(0.6, -0.7, -0.3), V(0.35, 0.45, -0.8), V(20, 0, -14), V(15, 5, 0), V(-16, -22, 0) }
local function oco(t)
	return { t, table.unpack(OCO) }
end
-- talho de cima para a esquerda: acerta em 0.55
local CAVALEIRO_1 = world({
	oco(0),
	{ 0.28, V(6, -56, 6), V(0.7, 0.6, 0.55), V(0.45, 0.8, 0.45), V(70, 0, -16), V(28, 8, 0), V(-32, -28, 0), V(0, 22, 0) },
	{ 0.47, V(9, -66, 7), V(0.66, 0.66, 0.6), V(0.35, 0.72, 0.65), V(78, 0, -16), V(32, 8, 0), V(-36, -28, 0), V(0, 26, 0) },
	{ 0.55, V(-22, 24, -4), V(0.05, -0.05, -1), V(-0.4, -0.1, -0.9), V(-40, 0, -44), V(50, 5, 0), V(-50, -20, 0) },
	{ 0.64, V(-28, 54, -6), V(-0.5, -0.5, -0.75), V(-0.9, -0.4, 0.1), V(-54, 0, -40), V(52, 8, 0), V(-52, -18, 0) },
	{ 0.84, V(-26, 52, -5), V(-0.5, -0.55, -0.7), V(-0.9, -0.4, 0.15), V(-48, 0, -36), V(49, 8, 0), V(-49, -18, 0) },
	oco(1.15),
})
-- volta da esquerda para a direita: acerta em 0.48
local CAVALEIRO_2 = world({
	{ 0, V(-16, 40, -4), V(-0.4, -0.5, -0.75), V(-0.8, -0.2, -0.2), V(-40, 0, -34), V(36, 8, 0), V(-36, -18, 0) },
	{ 0.24, V(-4, 74, -4), V(-0.7, 0.1, -0.6), V(-0.8, 0.35, 0.5), V(-54, 0, -30), V(14, 15, 0), V(-14, -8, 0), V(0, -30, 0) },
	{ 0.4, V(-4, 80, -4), V(-0.75, 0.15, -0.5), V(-0.7, 0.35, 0.65), V(-58, 0, -30), V(10, 15, 0), V(-10, -8, 0), V(0, -34, 0) },
	{ 0.48, V(-18, -6, 4), V(0.15, 0, -1), V(0.3, 0.05, -0.95), V(20, 0, -44), V(-34, 20, 0), V(36, -8, 0) },
	{ 0.57, V(-14, -52, 6), V(0.9, 0.1, -0.35), V(0.95, 0.15, 0.3), V(56, 0, -28), V(-44, 20, 0), V(42, -10, 0) },
	{ 0.78, V(-12, -54, 6), V(0.92, 0.05, -0.25), V(0.93, 0.15, 0.4), V(50, 0, -26), V(-42, 20, 0), V(40, -10, 0) },
	oco(1.08),
})
-- dois machados na mao e um besta: o besteiro firma, mira e solta em 0.95
local BESTEIRO = world({
	{ 0, V(-5, -14, 0), V(0.5, -0.75, -0.4), V(-0.3, -0.5, -0.8), V(30, 0, -8), V(14, 5, 0), V(-15, -22, 0) },
	{ 0.3, V(-4, -34, 2), V(0.12, 0.02, -1), V(0, 0, -1), V(86, -34, 0), V(20, 8, 0), V(-26, -26, 0), V(0, 30, 6) },
	{ 0.94, V(-6, -36, 2), V(0.1, 0.02, -1), V(0, 0, -1), V(88, -36, 0), V(24, 8, 0), V(-30, -26, 0), V(0, 32, 8) },
	{ 1.0, V(6, -40, 3), V(0.14, 0.28, -0.95), V(0, 0.3, -0.95), V(100, -34, 0), V(20, 8, 0), V(-30, -26, 0), V(0, 32, 0) },
	{ 1.25, V(-4, -34, 2), V(0.12, 0, -1), V(0, 0, -1), V(84, -32, 0), V(20, 8, 0), V(-26, -26, 0), V(0, 30, 4) },
	{ 1.6, V(-5, -14, 0), V(0.5, -0.75, -0.4), V(-0.3, -0.5, -0.8), V(30, 0, -8), V(14, 5, 0), V(-15, -22, 0) },
})
-- Rei Oco. Esmaga: ergue com as duas maos, espera e racha o chao em 1.05
local REI_ESMAGA = world({
	oco(0),
	{ 0.35, V(14, -6, 2), V(0.3, 0.9, 0.1), V(0, 0.8, 0.6), V(158, -12, 0), V(-6, 6, 0), V(-30, -14, 0), V(-6, 0, 0) },
	{ 0.95, V(22, -6, 2), V(0.26, 0.94, 0.25), V(0, 0.45, 0.9), V(170, -12, 0), V(4, 6, 0), V(-36, -14, 0), V(-10, 0, 0) },
	{ 1.05, V(-48, 8, 0), V(0.06, -0.5, -0.86), V(0, -0.3, -0.95), V(66, -20, 0), V(60, 5, 0), V(-60, -18, 0), V(-4, 0, 0) },
	{ 1.45, V(-46, 8, 0), V(0.06, -0.52, -0.85), V(0, -0.32, -0.94), V(62, -20, 0), V(57, 5, 0), V(-57, -18, 0) },
	oco(1.95),
})
-- Investida: agacha com a espada para tras (0.75), corre com ela estendida ate 1.25
local REI_INVESTIDA = world({
	oco(0),
	{ 0.35, V(-30, -60, 6), V(0.5, -0.3, 0.85), V(0.05, 0.05, -1), V(84, 0, -12), V(60, 10, 0), V(-52, -28, 0), V(-6, 20, 0) },
	{ 0.72, V(-34, -68, 7), V(0.45, -0.25, 0.9), V(0.05, 0.05, -1), V(92, 0, -12), V(66, 10, 0), V(-56, -28, 0), V(-8, 24, 0) },
	{ 0.82, V(-40, 34, -4), V(0.06, 0, -1), V(0, 0, -1), V(-70, 0, -46), V(64, 5, 0), V(-66, -18, 0), V(-8, 0, 0) },
	{ 1.25, V(-38, 32, -4), V(0.06, 0, -1), V(0, 0, -1), V(-66, 0, -44), V(62, 5, 0), V(-64, -18, 0), V(-8, 0, 0) },
	{ 1.5, V(-20, 26, -3), V(0.1, -0.2, -0.97), V(0, -0.1, -1), V(-40, 0, -34), V(40, 5, 0), V(-42, -18, 0) },
	oco(1.95),
})
-- Salto: agacha, sobe com a espada no alto e cai em 1.3 (Inimigos leva o corpo pelo ar)
local REI_SALTO = world({
	oco(0),
	{ 0.4, V(-34, -14, 3), V(0.6, -0.6, 0.5), V(0.4, -0.1, 0.9), V(-36, 0, -24), V(62, 6, 0), V(-54, -20, 0) },
	{ 0.58, V(-6, -8, 2), V(0.4, 0.5, -0.5), V(0.1, 0.9, 0.3), V(120, 0, -20), V(-20, 5, 0), V(-46, -10, 0) },
	{ 0.85, V(20, -4, 2), V(0.24, 0.96, 0.15), V(0, 0.5, 0.87), V(168, -10, 0), V(52, 5, 0), V(-60, -10, 0), V(-10, 0, 0) },
	{ 1.18, V(16, -2, 2), V(0.2, 0.95, -0.1), V(0, 0.7, 0.7), V(160, -10, 0), V(44, 5, 0), V(-52, -10, 0), V(-10, 0, 0) },
	{ 1.3, V(-52, 8, 0), V(0.06, -0.55, -0.83), V(0, -0.45, -0.9), V(60, -20, 0), V(64, 5, 0), V(-64, -18, 0), V(-4, 0, 0) },
	{ 1.75, V(-48, 8, 0), V(0.06, -0.55, -0.83), V(0, -0.45, -0.9), V(56, -20, 0), V(60, 5, 0), V(-60, -18, 0) },
	oco(2.3),
})
-- Rugido: abre os bracos, espada ao lado
local REI_RUGIDO = world({
	oco(0),
	{ 0.4, V(-26, 0, 0), V(0.5, -0.8, -0.3), V(0.4, -0.3, -0.85), V(20, 0, -20), V(30, 8, -6), V(-26, -14, 6), V(-24, 0, 0) },
	{ 0.75, V(22, 0, 0), V(0.95, -0.1, 0.25), V(0.8, 0.5, 0.3), V(-20, 0, -84), V(16, 18, -12), V(-22, -22, 12), V(24, 0, 0) },
	{ 1.9, V(25, 0, 0), V(0.97, 0, 0.25), V(0.75, 0.6, 0.3), V(-24, 0, -90), V(18, 18, -12), V(-24, -22, 12), V(28, 0, 0) },
	oco(2.4),
})
-- Chuva: crava a espada no chao em 0.7 e segura
local REI_CHUVA = world({
	oco(0),
	{ 0.45, V(14, -4, 0), V(0.25, 0.75, -0.6), V(0, -0.95, -0.3), V(130, -24, 0), V(14, 10, -6), V(-18, -16, 6), V(8, 0, 0) },
	{ 0.7, V(-24, 4, 0), V(0.14, -0.42, -0.9), V(0, -1, -0.06), V(54, -30, 0), V(40, 8, -6), V(-38, -16, 6), V(-14, 0, 0) },
	{ 2.2, V(-22, 4, 0), V(0.14, -0.4, -0.9), V(0, -1, -0.06), V(56, -30, 0), V(38, 8, -6), V(-36, -16, 6), V(-10, 0, 0) },
	oco(2.7),
})
-- perde a postura: cai num joelho, apoiado na espada, e levanta em 3.6
local KNEEL = { V(-26, 6, 4), V(0.2, -0.4, -0.9), V(0, -1, -0.1), V(-10, 0, -20), V(78, 5, 0), V(-62, -8, 0), V(-34, 0, 8), V(0, -0.9, 0) }
local REI_QUEBRA = world({
	oco(0),
	{ 0.18, V(28, -18, 8), V(0.8, 0.2, -0.4), V(0.7, 0.6, 0), V(-30, 0, -60), V(-26, 8, 0), V(20, -14, 0), V(30, 0, 0) },
	{ 0.6, table.unpack(KNEEL) },
	{ 1.7, V(-30, 4, 5), table.unpack(KNEEL, 2) },
	{ 3.1, table.unpack(KNEEL) },
	oco(3.6),
})
-- fica de joelhos e tomba para a frente
local REI_MORTE = world({
	oco(0),
	{ 0.2, V(26, -18, 8), V(0.8, 0.2, -0.4), V(0.7, 0.6, 0), V(-30, 0, -60), V(-26, 8, 0), V(20, -14, 0), V(30, 0, 0) },
	{ 0.75, table.unpack(KNEEL) },
	{ 2.1, V(-34, 4, 8), table.unpack(KNEEL, 2) },
	{ 2.7, V(-84, 6, 4), V(0.6, -0.1, -0.8), V(0.4, 0, -0.9), V(70, 0, -40), V(-84, 5, -6), V(-88, -8, 6), V(-80, 0, 20) },
	{ 4, V(-88, 6, 4), V(0.6, -0.1, -0.8), V(0.4, 0, -0.9), V(74, 0, -44), V(-88, 5, -6), V(-88, -8, 6), V(-88, 0, 24) },
})

-- Feiticeiro Oco: flutua. Junta a brasa atras do ombro e a atira em 0.7 (mais duas vezes depois, sem baixar o cajado)
local AR = V(0, 0.6, 0) -- quanto os que flutuam ficam acima do chao
local FEITICEIRO_1 = world({
	{ 0, V(-5, -14, 0), V(0.5, -0.6, -0.6), V(0.03, 1, -0.06), V(24, 0, -14), V(-6, 0, 0), V(-10, 0, 0), ZERO, AR },
	{ 0.36, V(10, -44, 5), V(0.6, 0.55, 0.45), V(0.2, 0.75, 0.6), V(100, 0, -20), V(-6, 0, 0), V(-10, 0, 0), V(0, 32, 0), V(0, 0.85, 0.2) },
	{ 0.6, V(13, -52, 6), V(0.55, 0.65, 0.55), V(0.15, 0.6, 0.8), V(108, 0, -20), V(-8, 0, 0), V(-14, 0, 0), V(0, 38, 0), V(0, 0.95, 0.3) },
	{ 0.7, V(-20, 14, -3), V(0.12, 0.08, -1), V(0, 0.5, -0.87), V(-34, 0, -50), V(-20, 0, 0), V(-30, 0, 0), V(8, -10, 0), V(0, 0.6, -0.4) },
	{ 1.14, V(-16, 10, -2), V(0.16, 0.06, -1), V(0, 0.55, -0.84), V(-28, 0, -44), V(-18, 0, 0), V(-26, 0, 0), V(6, -8, 0), V(0, 0.65, -0.3) },
	{ 1.7, V(-5, -14, 0), V(0.5, -0.6, -0.6), V(0.03, 1, -0.06), V(24, 0, -14), V(-6, 0, 0), V(-10, 0, 0), ZERO, AR },
})
-- ergue o cajado em pe e o bate no chao em 0.75: os pilares vem de baixo
local FEITICEIRO_2 = world({
	{ 0, V(-5, -14, 0), V(0.5, -0.6, -0.6), V(0.03, 1, -0.06), V(24, 0, -14), V(-6, 0, 0), V(-10, 0, 0), ZERO, AR },
	{ 0.4, V(14, -6, 0), V(0.25, 0.8, -0.55), V(0, 1, 0.05), V(150, 0, -30), V(-4, 0, 0), V(-10, 0, 0), V(18, 0, 0), V(0, 1.3, 0) },
	{ 0.64, V(18, -6, 0), V(0.22, 0.86, -0.5), V(0, 1, 0.1), V(160, 0, -34), V(-4, 0, 0), V(-10, 0, 0), V(22, 0, 0), V(0, 1.45, 0) },
	{ 0.75, V(-24, 4, 0), V(0.2, -0.3, -0.92), V(0, 1, -0.06), V(20, 0, -76), V(-22, 0, 0), V(-28, 0, 0), V(-8, 0, 0), V(0, 0.3, 0) },
	{ 1.5, V(-20, 4, 0), V(0.2, -0.28, -0.92), V(0, 1, -0.06), V(14, 0, -66), V(-20, 0, 0), V(-26, 0, 0), V(-4, 0, 0), V(0, 0.4, 0) },
	{ 2, V(-5, -14, 0), V(0.5, -0.6, -0.6), V(0.03, 1, -0.06), V(24, 0, -14), V(-6, 0, 0), V(-10, 0, 0), ZERO, AR },
})
-- Guarda Congelado: vira a espada para baixo e a crava em 0.95; o gelo brota em volta
local CONGELADO_3 = world({
	oco(0),
	{ 0.45, V(14, -4, 0), V(0.25, 0.75, -0.6), V(0, -0.95, -0.3), V(130, -24, 0), V(14, 10, -6), V(-18, -16, 6), V(8, 0, 0) },
	{ 0.84, V(18, -4, 0), V(0.25, 0.82, -0.52), V(0, -0.95, -0.25), V(138, -24, 0), V(18, 10, -6), V(-22, -16, 6), V(12, 0, 0) },
	{ 0.95, V(-26, 4, 0), V(0.14, -0.42, -0.9), V(0, -1, -0.06), V(54, -30, 0), V(42, 8, -6), V(-40, -16, 6), V(-14, 0, 0) },
	{ 1.6, V(-24, 4, 0), V(0.14, -0.4, -0.9), V(0, -1, -0.06), V(56, -30, 0), V(40, 8, -6), V(-38, -16, 6), V(-10, 0, 0) },
	oco(2.1),
})
-- As poses de quem nao usa arma: { t, tronco, deslocamento, cabeca, bracoE, bracoD, pernaE, pernaD } (ver react)
local LEVE_E, LEVE_D = V(-8, 0, 0), V(-14, 0, 0) -- as pernas somem debaixo do vestido
-- Dama da Nevasca: junta o frio acima da cabeca e o lanca em 0.75
local DAMA_1 = {
	{ 0, V(-4, 0, 0), AR, ZERO, V(26, 0, 10), V(26, 0, 10), LEVE_E, LEVE_D },
	{ 0.34, V(14, 0, 0), V(0, 0.95, 0.2), V(10, 0, 0), V(146, 0, 44), V(146, 0, 44), LEVE_E, LEVE_D },
	{ 0.64, V(20, 0, 0), V(0, 1.1, 0.3), V(12, 0, 0), V(168, 0, 30), V(168, 0, 30), LEVE_E, LEVE_D },
	{ 0.75, V(-26, 0, 0), V(0, 0.55, -0.5), V(18, 0, 0), V(80, 0, 16), V(80, 0, 16), V(-26, 0, 0), V(-32, 0, 0) },
	{ 1.1, V(-22, 0, 0), V(0, 0.6, -0.4), V(16, 0, 0), V(72, 0, 22), V(72, 0, 22), V(-22, 0, 0), V(-28, 0, 0) },
	{ 1.6, V(-4, 0, 0), AR, ZERO, V(26, 0, 10), V(26, 0, 10), LEVE_E, LEVE_D },
}
-- fecha-se em volta do frio e abre os bracos em 0.95: o gelo estoura em roda
local DAMA_2 = {
	{ 0, V(-4, 0, 0), AR, ZERO, V(26, 0, 10), V(26, 0, 10), LEVE_E, LEVE_D },
	{ 0.4, V(-34, 0, 0), V(0, 0.15, 0), V(-14, 0, 0), V(74, 0, -26), V(74, 0, -26), V(14, 0, 0), V(6, 0, 0) },
	{ 0.84, V(-40, 0, 0), V(0, 0, 0), V(-18, 0, 0), V(80, 0, -32), V(80, 0, -32), V(18, 0, 0), V(8, 0, 0) },
	{ 0.95, V(20, 0, 0), V(0, 1.3, 0), V(22, 0, 0), V(16, 0, 96), V(16, 0, 96), V(-12, 0, -8), V(-18, 0, 8) },
	{ 1.5, V(16, 0, 0), V(0, 1.2, 0), V(18, 0, 0), V(20, 0, 84), V(20, 0, 84), V(-10, 0, -6), V(-16, 0, 6) },
	{ 2, V(-4, 0, 0), AR, ZERO, V(26, 0, 10), V(26, 0, 10), LEVE_E, LEVE_D },
}
-- Gargula: encolhida, bracos a frente. Uma garra em 0.58, a outra em 0.5, e o mergulho que cai em 1.1
local GARG = { V(-24, 0, 0), ZERO, V(20, 0, 0), V(34, 0, 24), V(34, 0, 24), V(30, 14, -6), V(-26, -14, 6) }
local GARGULA_1 = {
	{ 0, table.unpack(GARG) },
	{ 0.28, V(-8, -48, 6), ZERO, V(4, 34, 0), V(54, 0, 22), V(118, 0, 54), V(34, 10, -6), V(-30, -20, 6) },
	{ 0.5, V(-4, -60, 8), ZERO, V(0, 42, 0), V(62, 0, 20), V(134, 0, 58), V(38, 10, -6), V(-34, -20, 6) },
	{ 0.58, V(-34, 20, -4), ZERO, V(16, -14, 0), V(-20, 0, 40), V(84, 0, -14), V(54, 8, 0), V(-54, -14, 0) },
	{ 0.68, V(-40, 54, -7), ZERO, V(20, -34, 0), V(-34, 0, 44), V(46, 0, -48), V(56, 10, 0), V(-54, -12, 0) },
	{ 0.86, V(-38, 50, -6), ZERO, V(20, -32, 0), V(-30, 0, 40), V(42, 0, -44), V(52, 10, 0), V(-50, -12, 0) },
	{ 1.15, table.unpack(GARG) },
}
local GARGULA_2 = {
	{ 0, V(-38, 46, -6), ZERO, V(20, -30, 0), V(-24, 0, 40), V(40, 0, -40), V(48, 10, 0), V(-48, -12, 0) },
	{ 0.26, V(-10, 62, -6), ZERO, V(4, -42, 0), V(122, 0, 54), V(40, 0, 10), V(14, 14, 0), V(-14, -10, 0) },
	{ 0.42, V(-6, 68, -8), ZERO, V(0, -48, 0), V(136, 0, 58), V(46, 0, 10), V(8, 14, 0), V(-8, -10, 0) },
	{ 0.5, V(-34, -20, 4), ZERO, V(16, 14, 0), V(84, 0, -14), V(-20, 0, 40), V(-50, 14, 0), V(52, -8, 0) },
	{ 0.6, V(-40, -54, 7), ZERO, V(20, 34, 0), V(46, 0, -48), V(-34, 0, 44), V(-50, 12, 0), V(54, -10, 0) },
	{ 0.8, V(-38, -50, 6), ZERO, V(20, 32, 0), V(42, 0, -44), V(-30, 0, 40), V(-46, 12, 0), V(50, -10, 0) },
	{ 1.1, table.unpack(GARG) },
}
local GARGULA_3 = {
	{ 0, table.unpack(GARG) },
	{ 0.34, V(-48, 0, 0), ZERO, V(34, 0, 0), V(-40, 0, 34), V(-40, 0, 34), V(66, 10, -8), V(-50, -10, 8) },
	{ 0.5, V(-6, 0, 0), ZERO, V(10, 0, 0), V(20, 0, 70), V(20, 0, 70), V(-14, 6, -6), V(-34, -6, 6) },
	{ 0.74, V(8, 0, 0), ZERO, V(-14, 0, 0), V(138, 0, 44), V(138, 0, 44), V(44, 8, -8), V(26, -8, 8) },
	{ 1, V(-30, 0, 0), ZERO, V(10, 0, 0), V(156, 0, 26), V(156, 0, 26), V(54, 8, -8), V(36, -8, 8) },
	{ 1.1, V(-58, 0, 0), ZERO, V(36, 0, 0), V(84, 0, 10), V(84, 0, 10), V(70, 12, -8), V(-56, -12, 8) },
	{ 1.5, V(-54, 0, 0), ZERO, V(36, 0, 0), V(78, 0, 14), V(78, 0, 14), V(66, 12, -8), V(-52, -12, 8) },
	{ 2, table.unpack(GARG) },
}
-- Golem de Gelo: a mao aberta em 0.85, os dois punhos em 1.1 e o soco no chao em 1
local GOLEM = { V(-20, 0, 0), ZERO, V(14, 0, 0), V(26, 0, 14), V(26, 0, 14), V(8, 8, 0), V(-14, -10, 0) }
local GOLEM_1 = {
	{ 0, table.unpack(GOLEM) },
	{ 0.45, V(-2, -48, 5), ZERO, V(4, 30, 0), V(50, 0, 20), V(88, 0, 62), V(20, 8, 0), V(-26, -18, 0) },
	{ 0.76, V(2, -58, 6), ZERO, V(0, 36, 0), V(56, 0, 20), V(96, 0, 70), V(24, 8, 0), V(-30, -18, 0) },
	{ 0.85, V(-28, 16, -4), ZERO, V(12, -10, 0), V(-14, 0, 34), V(82, 0, 0), V(44, 6, 0), V(-46, -14, 0) },
	{ 0.98, V(-32, 54, -7), ZERO, V(14, -30, 0), V(-26, 0, 38), V(62, 0, -44), V(46, 8, 0), V(-46, -12, 0) },
	{ 1.3, V(-30, 50, -6), ZERO, V(14, -28, 0), V(-22, 0, 34), V(58, 0, -40), V(43, 8, 0), V(-43, -12, 0) },
	{ 1.75, table.unpack(GOLEM) },
}
local GOLEM_2 = {
	{ 0, table.unpack(GOLEM) },
	{ 0.5, V(12, 0, 0), ZERO, V(4, 0, 0), V(150, 0, 16), V(150, 0, 16), V(-4, 8, 0), V(-28, -10, 0) },
	{ 0.98, V(22, 0, 0), ZERO, V(6, 0, 0), V(176, 0, 4), V(176, 0, 4), V(4, 8, 0), V(-34, -10, 0) },
	{ 1.1, V(-52, 0, 0), ZERO, V(26, 0, 0), V(80, 0, -2), V(80, 0, -2), V(50, 5, 0), V(-52, -10, 0) },
	{ 1.65, V(-50, 0, 0), ZERO, V(28, 0, 0), V(76, 0, 0), V(76, 0, 0), V(48, 5, 0), V(-50, -10, 0) },
	{ 2.3, table.unpack(GOLEM) },
}
local GOLEM_3 = {
	{ 0, table.unpack(GOLEM) },
	{ 0.5, V(12, -40, 5), ZERO, V(2, 30, 0), V(44, 0, 16), V(160, 0, 20), V(26, 8, 0), V(-34, -18, 0) },
	{ 0.88, V(18, -48, 6), ZERO, V(2, 36, 0), V(48, 0, 16), V(178, 0, 18), V(30, 8, 0), V(-38, -18, 0) },
	{ 1, V(-50, 20, -5), V(0, 0, -0.2), V(28, -10, 0), V(-30, 0, 36), V(78, 0, -8), V(56, 6, 0), V(-58, -14, 0) },
	{ 1.6, V(-47, 18, -5), V(0, 0, -0.2), V(28, -10, 0), V(-26, 0, 34), V(74, 0, -6), V(53, 6, 0), V(-55, -14, 0) },
	{ 2.2, table.unpack(GOLEM) },
}

-- O Uivo Branco: curvado, garras a frente, tudo num bote. Garra direita em 0.5, esquerda em 0.42, as duas em 0.72
local FERA = { V(-32, 0, 0), ZERO, V(28, 0, 0), V(70, 0, 18), V(70, 0, 18), V(36, 14, -10), V(-30, -16, 10) }
local function fera(t)
	return { t, table.unpack(FERA) }
end
local UIVO_1 = {
	fera(0),
	{ 0.2, V(-14, -50, 8), ZERO, V(10, 40, 0), V(84, 0, 20), V(118, 0, 62), V(40, 10, -8), V(-38, -20, 8) },
	{ 0.42, V(-8, -66, 11), ZERO, V(4, 50, 0), V(90, 0, 18), V(140, 0, 72), V(46, 10, -8), V(-42, -20, 8) },
	{ 0.5, V(-40, 18, -6), ZERO, V(26, -14, 0), V(-10, 0, 46), V(104, 0, -6), V(60, 8, -4), V(-58, -14, 4) },
	{ 0.6, V(-48, 58, -10), ZERO, V(30, -40, 0), V(-36, 0, 50), V(66, 0, -46), V(62, 10, -4), V(-58, -12, 4) },
	{ 0.78, V(-45, 54, -9), ZERO, V(30, -38, 0), V(-32, 0, 46), V(62, 0, -42), V(58, 10, -4), V(-55, -12, 4) },
	fera(1.1),
}
local UIVO_2 = {
	{ 0, V(-45, 52, -9), ZERO, V(30, -36, 0), V(-30, 0, 44), V(60, 0, -40), V(56, 10, -4), V(-54, -12, 4) },
	{ 0.2, V(-14, 66, -10), ZERO, V(8, -48, 0), V(136, 0, 70), V(70, 0, 14), V(16, 14, -6), V(-18, -10, 6) },
	{ 0.34, V(-10, 74, -12), ZERO, V(4, -54, 0), V(146, 0, 74), V(76, 0, 14), V(8, 14, -6), V(-10, -10, 6) },
	{ 0.42, V(-42, -18, 6), ZERO, V(26, 14, 0), V(104, 0, -6), V(-10, 0, 46), V(-54, 14, -4), V(58, -8, 4) },
	{ 0.52, V(-48, -60, 10), ZERO, V(30, 42, 0), V(66, 0, -46), V(-36, 0, 50), V(-54, 12, -4), V(60, -10, 4) },
	{ 0.7, V(-46, -56, 9), ZERO, V(30, 40, 0), V(62, 0, -42), V(-32, 0, 46), V(-50, 12, -4), V(56, -10, 4) },
	fera(1.05),
}
local UIVO_3 = {
	{ 0, V(-44, -50, 8), ZERO, V(30, 34, 0), V(56, 0, -34), V(-26, 0, 42), V(-44, 12, -4), V(50, -10, 4) },
	{ 0.3, V(8, -8, 2), ZERO, V(2, 6, 0), V(154, 0, 40), V(154, 0, 40), V(10, 12, -8), V(-26, -12, 8) },
	{ 0.62, V(20, 0, 0), ZERO, V(-6, 0, 0), V(182, 0, 26), V(182, 0, 26), V(16, 12, -8), V(-34, -12, 8) },
	{ 0.72, V(-62, 0, 0), ZERO, V(44, 0, 0), V(104, 0, 4), V(104, 0, 4), V(64, 10, -6), V(-60, -12, 6) },
	{ 1.15, V(-60, 0, 0), ZERO, V(46, 0, 0), V(100, 0, 8), V(100, 0, 8), V(62, 10, -6), V(-58, -12, 6) },
	fera(1.7),
}
-- baixa a galhada e raspa o chao (0.72), galopa com ela na frente ate 1.3 e joga a cabeca para cima
local UIVO_4 = {
	fera(0),
	{ 0.26, V(-58, 10, 0), V(0, 0, 0.3), V(-14, -6, 0), V(96, 0, 30), V(60, 0, 24), V(70, 10, -8), V(-44, -14, 8) },
	{ 0.48, V(-60, -10, 0), V(0, 0, 0.5), V(-18, 6, 0), V(60, 0, 24), V(98, 0, 30), V(74, 10, -8), V(-50, -14, 8) },
	{ 0.7, V(-64, 0, 0), V(0, 0, 0.7), V(-22, 0, 0), V(30, 0, 30), V(30, 0, 30), V(80, 10, -8), V(-56, -14, 8) },
	{ 0.8, V(-60, 6, 4), ZERO, V(-20, -4, 0), V(130, 0, 12), V(40, 0, 20), V(-52, 6, -4), V(60, -6, 4) },
	{ 0.94, V(-58, -6, -4), ZERO, V(-20, 4, 0), V(40, 0, 20), V(130, 0, 12), V(62, 6, -4), V(-54, -6, 4) },
	{ 1.08, V(-60, 6, 4), ZERO, V(-20, -4, 0), V(130, 0, 12), V(40, 0, 20), V(-54, 6, -4), V(62, -6, 4) },
	{ 1.22, V(-58, -4, -4), ZERO, V(-22, 2, 0), V(50, 0, 24), V(120, 0, 16), V(62, 8, -4), V(-54, -8, 4) },
	{ 1.36, V(-60, 6, 4), ZERO, V(-20, -4, 0), V(130, 0, 12), V(40, 0, 20), V(-54, 6, -4), V(62, -6, 4) },
	{ 1.5, V(-58, -6, -4), ZERO, V(-22, 4, 0), V(46, 0, 22), V(124, 0, 14), V(62, 8, -4), V(-54, -8, 4) },
	{ 1.66, V(-10, 0, 0), ZERO, V(40, 0, 0), V(20, 0, 56), V(20, 0, 56), V(50, 10, -8), V(-48, -12, 8) },
	{ 1.94, V(-14, 0, 0), ZERO, V(34, 0, 0), V(30, 0, 48), V(30, 0, 48), V(46, 10, -8), V(-44, -12, 8) },
	fera(2.45),
}
-- bote: agacha, salta em 0.45 de garras abertas e cai em 1.15 (o corpo voa em CerebroInimigos)
local UIVO_5 = {
	fera(0),
	{ 0.32, V(-58, 0, 0), ZERO, V(44, 0, 0), V(20, 0, 34), V(20, 0, 34), V(84, 16, -12), V(-64, -14, 10) },
	{ 0.46, V(-22, 0, 0), ZERO, V(20, 0, 0), V(110, 0, 50), V(110, 0, 50), V(-24, 6, -4), V(-48, -6, 4) },
	{ 0.74, V(6, 0, 0), ZERO, V(8, 0, 0), V(158, 0, 58), V(158, 0, 58), V(56, 10, -12), V(30, -10, 12) },
	{ 1.04, V(-34, 0, 0), ZERO, V(24, 0, 0), V(168, 0, 34), V(168, 0, 34), V(66, 10, -10), V(40, -10, 10) },
	{ 1.15, V(-64, 0, 0), ZERO, V(46, 0, 0), V(96, 0, 12), V(96, 0, 12), V(78, 14, -10), V(-62, -14, 10) },
	{ 1.5, V(-60, 0, 0), ZERO, V(44, 0, 0), V(92, 0, 16), V(92, 0, 16), V(74, 14, -10), V(-58, -14, 10) },
	fera(2),
}
-- o uivo: junta o ar (0.45) e abre o peito para o ceu em 0.8; treme ate 2
local UIVO_6 = {
	fera(0),
	{ 0.45, V(-60, 0, 0), ZERO, V(10, 0, 0), V(64, 0, -8), V(64, 0, -8), V(70, 14, -10), V(-48, -14, 10) },
	{ 0.8, V(18, 0, 0), ZERO, V(54, 0, 0), V(-10, 0, 74), V(-10, 0, 74), V(20, 18, -14), V(-26, -20, 14) },
	{ 1.9, V(24, 0, 0), ZERO, V(62, 0, 0), V(-16, 0, 84), V(-16, 0, 84), V(22, 18, -14), V(-30, -20, 14) },
	fera(2.5),
}
-- chama o gelo do ceu: bracos para o alto em 0.5, puxa para baixo em 0.7 e segura
local UIVO_7 = {
	fera(0),
	{ 0.34, V(14, 0, 0), ZERO, V(36, 0, 0), V(170, 0, 30), V(170, 0, 30), V(16, 14, -10), V(-26, -16, 10) },
	{ 0.58, V(20, 0, 0), ZERO, V(44, 0, 0), V(184, 0, 24), V(184, 0, 24), V(18, 14, -10), V(-30, -16, 10) },
	{ 0.7, V(-38, 0, 0), ZERO, V(50, 0, 0), V(74, 0, 44), V(74, 0, 44), V(52, 14, -10), V(-46, -16, 10) },
	{ 2, V(-34, 0, 0), ZERO, V(52, 0, 0), V(70, 0, 50), V(70, 0, 50), V(48, 14, -10), V(-42, -16, 10) },
	fera(2.5),
}
-- as garras entram no chao em 0.9 e arrancam o gelo para a frente
local UIVO_0 = {
	fera(0),
	{ 0.4, V(4, -14, 3), ZERO, V(8, 10, 0), V(146, 0, 46), V(158, 0, 46), V(18, 12, -8), V(-28, -14, 8) },
	{ 0.8, V(14, -16, 4), ZERO, V(4, 12, 0), V(164, 0, 40), V(176, 0, 40), V(22, 12, -8), V(-34, -14, 8) },
	{ 0.9, V(-66, 4, 0), ZERO, V(46, 0, 0), V(88, 0, 8), V(88, 0, 8), V(74, 12, -8), V(-62, -14, 8) },
	{ 1.14, V(-60, 0, 0), ZERO, V(48, 0, 0), V(112, 0, 4), V(112, 0, 4), V(70, 12, -8), V(-60, -14, 8) },
	{ 1.34, V(-20, 0, 0), ZERO, V(32, 0, 0), V(132, 0, 44), V(132, 0, 44), V(46, 12, -8), V(-46, -14, 8) },
	fera(1.95),
}
-- guarda quebrada: cambaleia, cai sobre um joelho e uma mao, arfa e se ergue em 3.4
local CAIDA = { V(-58, 14, 10), ZERO, V(-16, 8, 6), V(66, 0, 20), V(30, 0, -18), V(84, 14, -8), V(-64, -14, 12) }
local UIVO_8 = {
	fera(0),
	{ 0.16, V(26, 16, -8), ZERO, V(44, -14, 0), V(-20, 0, 70), V(20, 0, 84), V(-20, 10, -8), V(26, -10, 8) },
	{ 0.36, V(14, -10, 8), ZERO, V(30, 20, 8), V(40, 0, 60), V(-10, 0, 50), V(36, 10, -8), V(-36, -14, 8) },
	{ 0.66, table.unpack(CAIDA) },
	{ 1.2, V(-53, 14, 9), ZERO, V(-8, 6, 4), V(62, 0, 20), V(28, 0, -16), V(84, 14, -8), V(-64, -14, 12) },
	{ 1.8, V(-60, 14, 10), ZERO, V(-18, 10, 6), V(68, 0, 20), V(32, 0, -18), V(84, 14, -8), V(-64, -14, 12) },
	{ 2.4, V(-54, 14, 9), ZERO, V(-6, 4, 2), V(63, 0, 20), V(28, 0, -16), V(84, 14, -8), V(-64, -14, 12) },
	{ 2.95, table.unpack(CAIDA) },
	fera(3.4),
}
-- ultimo uivo, cortado no meio; os joelhos cedem e ele tomba
local UIVO_9 = {
	fera(0),
	{ 0.16, V(24, 16, -8), ZERO, V(40, -14, 0), V(-20, 0, 70), V(20, 0, 84), V(-20, 10, -8), V(26, -10, 8) },
	{ 0.7, V(18, 0, 0), ZERO, V(58, 0, 0), V(-10, 0, 66), V(-10, 0, 66), V(44, 16, -12), V(-36, -18, 12) },
	{ 1.4, V(12, 4, 3), ZERO, V(50, 0, 6), V(-4, 0, 54), V(-4, 0, 54), V(60, 16, -12), V(-52, -18, 12) },
	{ 1.9, table.unpack(CAIDA) },
	{ 2.3, V(-62, 12, 14), ZERO, V(-20, 6, 8), V(70, 0, 30), V(36, 0, -6), V(80, 14, -8), V(-72, -14, 12) },
	{ 2.75, V(-88, 8, 10), ZERO, V(-4, 20, 10), V(140, 0, 50), V(24, 0, 40), V(-76, 8, -8), V(-88, -10, 10) },
	{ 4, V(-90, 8, 10), ZERO, V(-8, 24, 12), V(144, 0, 54), V(20, 0, 42), V(-80, 8, -8), V(-88, -10, 10) },
}

-- Despertar dos chefes, visto na cena de entrada (ver Cena e EfeitosChefes, que repetem estes segundos).
-- Rei: a cabeca pende mais, a brasa sobe pela lamina, ele levanta o rosto (2.2), arranca a espada do chao (3.9), a ergue acesa (4.7)
-- e a desce num talho (5.65)
local RESTING = { V(-0.34, -0.5, -0.8), V(0, -1, -0.02) } -- maos sobre a espada cravada, como em ReiEspera
local REI_DESPERTA = world({
	{ 0, V(-3, 0, 0), RESTING[1], RESTING[2], V(58, -22, 0), V(2, 12, -9), V(-2, -12, 9), V(-12, 0, 0) },
	{ 0.9, V(-8, 1, 0), RESTING[1], RESTING[2], V(61, -22, 0), V(4, 12, -9), V(-4, -12, 9), V(-22, 2, 2) },
	{ 1.7, V(-10, 1, 0), RESTING[1], RESTING[2], V(62, -22, 0), V(5, 12, -9), V(-5, -12, 9), V(-26, 3, 3) },
	{ 2.4, V(-4, -2, 0), RESTING[1], RESTING[2], V(58, -22, 0), V(3, 12, -9), V(-3, -12, 9), V(-2, -8, -3) },
	{ 3, V(5, 0, 0), RESTING[1], RESTING[2], V(54, -20, 0), V(1, 12, -9), V(-1, -12, 9), V(8, 0, 0) },
	{ 3.55, V(-16, 8, -2), V(-0.24, -0.62, -0.74), V(0, -1, -0.02), V(50, -16, 0), V(20, 12, -9), V(-16, -14, 9), V(6, -4, 0) },
	{ 3.9, V(-2, 2, 0), V(0.02, -0.06, -1), V(0, -0.98, -0.2), V(34, 0, -16), V(12, 12, -9), V(-12, -16, 9), V(6, 0, 0) },
	{ 4.3, V(10, -12, 3), V(0.3, 0.72, -0.62), V(0.22, 0.1, -0.97), V(6, 0, -38), V(10, 14, -8), V(-16, -20, 8), V(4, 6, 0) },
	{ 4.7, V(15, -14, 4), V(0.3, 0.95, -0.05), V(0.1, 0.99, 0.02), V(-8, 0, -52), V(12, 14, -8), V(-18, -22, 8), V(12, 8, 0) },
	{ 5.25, V(18, -24, 5), V(0.42, 0.88, 0.3), V(0.2, 0.74, 0.64), V(20, 0, -46), V(20, 12, -6), V(-26, -24, 6), V(6, 14, 0) },
	{ 5.5, V(6, -20, 4), V(0.45, 0.84, 0.1), V(0.3, 0.6, 0.74), V(34, 0, -36), V(30, 10, -4), V(-34, -24, 4), V(4, 12, 0) },
	{ 5.68, V(-22, 22, -4), V(0.02, -0.26, -0.96), V(-0.28, -0.34, -0.9), V(-26, 0, -46), V(46, 6, 0), V(-46, -20, 0), V(6, -6, 0) },
	{ 5.86, V(-24, 46, -6), V(-0.5, -0.62, -0.6), V(-0.84, -0.5, 0.1), V(-50, 0, -44), V(48, 8, 0), V(-48, -18, 0), V(4, -16, 0) },
	{ 6.3, V(-20, 42, -5), V(-0.5, -0.66, -0.56), V(-0.84, -0.48, 0.2), V(-46, 0, -38), V(44, 8, 0), V(-44, -18, 0), V(8, -20, 0) },
	oco(7.2),
})
-- Skarn: respira fundo, ergue o focinho, crava uma garra no gelo (1.9) e a outra (3.3), levanta devagar com a neve caindo das costas
-- (4.9), se sacode (5.5) e uiva (6.5)
local DORME = { V(-66, 0, 0), ZERO, V(-8, 0, 0), V(72, 0, -16), V(72, 0, -16), V(96, 22, -10), V(70, -22, 10) }
local UIVO_DESPERTA = {
	{ 0, table.unpack(DORME) },
	{ 0.8, V(-71, 0, 0), ZERO, V(-16, 0, 0), V(76, 0, -14), V(76, 0, -14), V(98, 22, -10), V(72, -22, 10) },
	{ 1.35, V(-62, 4, 2), ZERO, V(14, -10, -4), V(128, 0, 22), V(70, 0, -10), V(96, 22, -10), V(70, -22, 10) },
	{ 1.62, V(-60, 6, 3), ZERO, V(24, -14, -5), V(146, 0, 26), V(70, 0, -8), V(95, 22, -10), V(70, -22, 10) },
	{ 1.9, V(-66, 2, 0), ZERO, V(30, -6, -2), V(84, 0, 20), V(70, 0, -8), V(95, 22, -10), V(70, -22, 10) },
	{ 2.5, V(-64, 0, 0), ZERO, V(36, 14, 4), V(82, 0, 20), V(72, 0, -6), V(95, 22, -10), V(70, -22, 10) },
	{ 2.95, V(-60, -6, -3), ZERO, V(34, -8, 3), V(80, 0, 20), V(140, 0, 26), V(92, 22, -10), V(66, -22, 10) },
	{ 3.3, V(-64, -2, 0), ZERO, V(34, 0, 0), V(80, 0, 20), V(84, 0, 20), V(90, 20, -10), V(60, -20, 10) },
	{ 4, V(-54, 3, 2), ZERO, V(20, -4, 2), V(72, 0, 20), V(74, 0, 20), V(76, 18, -10), V(30, -18, 10) },
	{ 4.9, V(-38, 0, 0), ZERO, V(28, 0, 0), V(64, 0, 20), V(64, 0, 20), V(44, 14, -10), V(-24, -16, 10) },
	{ 5.5, V(-34, 0, 0), ZERO, V(20, 0, 0), V(58, 0, 26), V(58, 0, 26), V(38, 14, -10), V(-30, -16, 10) },
	{ 6.1, V(-58, 0, 0), ZERO, V(8, 0, 0), V(66, 0, -6), V(66, 0, -6), V(68, 14, -10), V(-46, -14, 10) },
	{ 6.5, V(16, 0, 0), ZERO, V(50, 0, 0), V(-8, 0, 72), V(-8, 0, 72), V(20, 18, -14), V(-26, -20, 14) },
	{ 7.5, V(24, 0, 0), ZERO, V(62, 0, 0), V(-16, 0, 84), V(-16, 0, 84), V(22, 18, -14), V(-30, -20, 14) },
	fera(8.3),
}
-- Nada se mexe junto: a cabeca e os bracos chegam um pouco depois do tronco. Com isso o movimento lento nao parece de boneco.
local function trailing(def, head, arms)
	local fn = def.fn
	def.fn = function(t)
		local P, late, later = fn(t), fn(math.max(0, t - arms)), fn(math.max(0, t - head))
		P.la, P.ra, P.blade, P.head = late.la, late.ra, late.blade, later.head
		return P
	end
	def.priority = Enum.AnimationPriority.Action2
	return def
end

function M.definicoes()
	local d = table.clone(DEFS)
	-- os mesmos com a espada na mao ou guardada
	d.Andar = freeVariant(FREE_WALK, { espada = SIDE_SWORD, lean = -7, twist = 9 })
	d.AndarEsq = freeVariant(FREE_WALK, { espada = SIDE_SWORD, torsoYaw = 42, legYaw = 80, braco = 24, twist = 7, headYaw = 6 })
	d.AndarDir = freeVariant(FREE_WALK, { espada = SIDE_SWORD, torsoYaw = -42, legYaw = -80, braco = 24, twist = 7, headYaw = -6 })
	d.Correr = freeVariant(FREE_RUN, { espada = RUN_SWORD, lean = -22, twist = 13, balanco = 12 })
	d.CorrerEsq = freeVariant(FREE_RUN, { espada = RUN_SWORD, torsoYaw = 55, legYaw = 84, lean = -20, twist = 9, headYaw = 12 })
	d.CorrerDir = freeVariant(FREE_RUN, { espada = RUN_SWORD, torsoYaw = -55, legYaw = -84, lean = -20, twist = 9, headYaw = -12 })
	-- com a arma guardada, os dois bracos balancam
	d.AndarLivre = strideVariant(STRIDE_WALK, {})
	d.AndarLivreEsq = strideVariant(STRIDE_WALK, { torsoYaw = 40, legYaw = 80, bracoFrente = 20, bracoTras = 20, headYaw = 6 })
	d.AndarLivreDir = strideVariant(STRIDE_WALK, { torsoYaw = -40, legYaw = -80, bracoFrente = 20, bracoTras = 20, headYaw = -6 })
	d.CorrerLivre = strideVariant(STRIDE_RUN, {})
	d.CorrerLivreEsq = strideVariant(STRIDE_RUN, { torsoYaw = 55, legYaw = 84, twist = 9, headYaw = 12 })
	d.CorrerLivreDir = strideVariant(STRIDE_RUN, { torsoYaw = -55, legYaw = -84, twist = 9, headYaw = -12 })
	d.Sacar, d.Guardar = reach(LOOSE, REST), reach(REST, LOOSE)
	-- frente: 1 lanca a perna esquerda com a espada a frente; 2 lanca a direita com a espada atras
	d.DashFrente = stride("ll", 8, {
		{ 0, -24, -0.2, 24, -46, V(-20, 0, -22), V(0.6, -0.7, -0.2), V(0.8, 0.1, -0.6) },
		{ 0.06, -48, -0.6, 42, -90, V(-46, 0, -22), V(0.5, -0.55, -0.67), V(0.5, 0.1, -0.86) },
		{ 0.24, -44, -0.55, 24, -84, V(-42, 0, -22), V(0.5, -0.57, -0.65), V(0.55, 0.1, -0.83) },
		{ 0.34, -34, -0.3, 0, -34, V(4, 0, -20), V(0.62, -0.72, -0.3), V(0.8, 0.12, -0.6) },
		{ 0.43, -27, -0.2, -32, 40, V(64, 0, -18), V(0.7, -0.68, 0.15), V(0.88, 0.15, -0.45) },
		{ 0.56, -18, 0, -24, 26, V(40, 0, -18), V(0.66, -0.74, 0.1), V(0.86, 0.12, -0.5) },
	})
	d.DashFrente2 = stride("rl", -8, {
		{ 0, -24, -0.2, 24, -46, V(40, 0, -20), V(0.65, -0.7, 0.3), V(0.9, 0.1, -0.2) },
		{ 0.06, -48, -0.6, 42, -90, V(96, 0, -16), V(0.62, -0.2, 0.76), V(0.82, 0.25, 0.5) },
		{ 0.24, -44, -0.55, 24, -84, V(90, 0, -16), V(0.64, -0.25, 0.73), V(0.84, 0.22, 0.45) },
		{ 0.34, -34, -0.3, 0, -34, V(40, 0, -20), V(0.68, -0.62, 0.35), V(0.95, 0.15, 0) },
		{ 0.43, -27, -0.2, -32, 40, V(-26, 0, -24), V(0.66, -0.74, -0.1), V(0.86, 0.14, -0.5) },
		{ 0.56, -18, 0, -24, 26, V(-16, 0, -20), V(0.64, -0.77, 0), V(0.86, 0.12, -0.5) },
	})
	d.DashTras = dash({ torso = V(26, -12, 0), head = V(-4, 0, 0), off = V(0, -0.4, 0), arm = V(0.7, -0.4, -0.6), blade = V(0.5, 0.1, -0.86), la = V(60, 0, -30), ll = V(52, 0, 0), rl = V(18, 0, 0) }, V(-18, 0, 0), V(20, 0, 0))
	-- de lado mergulha de cabeca na direcao do movimento
	d.DashEsq = dive({
		torso = V(-68, 66, 0), head = V(-14, 34, 0),
		arm = V(0.75, 0.3, 0.45), blade = V(0.78, 0.6, -0.1), la = V(30, 0, -40), ll = V(-84, 72, -8), rl = V(-60, 60, 8),
		out = V(-34, 46, 12), armOut = V(0.75, -0.3, 0.4), bladeOut = V(0.75, 0.62, -0.2), laOut = V(30, 0, -35), llOut = V(20, 40, 0), rlOut = V(-46, 50, 0),
	})
	d.DashDir = dive({
		torso = V(-68, -66, 0), head = V(-14, -34, 0),
		arm = V(0.8, -0.5, -0.1), blade = V(0.12, 0.97, -0.15), la = V(-30, 0, -34), ll = V(-60, -60, -8), rl = V(-84, -72, 8),
		out = V(-34, -44, -10), armOut = V(0.75, -0.62, 0), bladeOut = V(0.3, 0.92, -0.2), laOut = V(-40, 0, -40), llOut = V(-46, -50, 0), rlOut = V(20, -40, 0),
	})
	d.Golpe1 = action(G1, 0.11, 0.29)
	d.Golpe2 = action(G2, 0.08, 0.27)
	d.Golpe3 = action(G3, 0.11, 0.29)
	d.Golpe4 = action(G4, 0.16, 0.35)
	d.Dano1 = hurtSide(1)
	d.Dano2 = hurtSide(-1)
	d.Dano3 = react(HURT_UP)
	d.Dano4 = react(FALL)
	d.BonecoSoco1, d.BonecoSoco2, d.BonecoForte = react(PUNCH_R), react(PUNCH_L), react(SMASH)
	d.Eclipse = action(ECLIPSE)
	d.Vortice = action(VORTICE)
	d.Ruina = action(RUINA)
	d.RuinaRaio = action(RUINA_RAIO)
	d.Selo, d.Laminas = action(SELO), action(LAMINAS)
	d.PorteEscudo = {
		length = 2, loop = true, priority = Enum.AnimationPriority.Action, ground = "clamp", so = { "Left Arm" },
		fn = function(t)
			return {
				torso = CFrame.identity, head = CFrame.identity, ll = CFrame.identity, rl = CFrame.identity, ra = CFrame.identity, blade = V(0, 0, -1),
				la = ori(2 * math.sin(TAU * t / 2), 0, 0) * armTo(V(0.3, -0.3, -0.95), V(0, 1, 0)),
			}
		end,
	}
	d.EscudoGolpe = react({
		{ 0, V(-6, 8, 0), ZERO, ZERO, V(74, 0, -12), V(20, 0, 14), BASE_L, BASE_R },
		-- abre a porta, com o corpo atras, e da com ela na cara
		{ 0.13, V(2, 54, 4), V(0, -0.25, 0.15), V(0, -44, 0), V(74, 0, 44), V(44, 0, 20), V(-26, 0, 0), V(28, 0, 0) },
		{ 0.23, V(-28, -34, -4), V(0, -0.25, -0.5), V(14, 24, 0), V(108, 0, -16), V(-50, 0, 30), V(48, 0, 0), V(-46, 0, 0) },
		{ 0.4, V(-25, -30, -3), V(0, -0.25, -0.45), V(12, 22, 0), V(103, 0, -14), V(-42, 0, 27), V(44, 0, 0), V(-43, 0, 0) },
		{ 0.66, V(-6, 8, 0), ZERO, ZERO, V(74, 0, -12), V(20, 0, 14), BASE_L, BASE_R },
	})
	d.EscudoGolpe.priority = Enum.AnimationPriority.Action2
	d.PorteLanca = carry(V(0.5, -0.82, -0.25), V(0.15, 0.62, -0.77))
	d.PorteMachado = carry(V(0.5, -0.5, -0.7), V(0.2, 0.75, 0.62)) -- apoiado no ombro
	d.PorteCajado = carry(V(0.5, -0.6, -0.6), V(0.03, 1, -0.06))
	d.NoiteAbre, d.NoiteCheia = action(NOITE_ABRE), action(NOITE)
	d.NoiteCheia.fps = 60
	d.FioAbre, d.UltimoFio = action(TESOURA.abre), action(TESOURA.fio)
	d.UltimoFio.fps = 60
	d.LancaGolpe1, d.LancaGolpe2 = action(LANCA_1, 0.1, 0.26), action(LANCA_2, 0.1, 0.26)
	d.LancaGolpe3 = action(slower(G1, 1.3, 6), 0.15, 0.4)
	d.MachadoGolpe1, d.MachadoGolpe2 = action(slower(G1, 1.55, 9), 0.18, 0.42), action(slower(G2, 1.55, 9), 0.14, 0.4)
	d.MachadoGolpe3 = action(slower(G4, 1.4, 6), 0.26, 0.5)
	d.CajadoGolpe1, d.CajadoGolpe2, d.CajadoGolpe3 = action(CAJADO_1, 0.15, 0.3), action(CAJADO_2, 0.15, 0.3), action(CAJADO_3, 0.25, 0.45)
	d.Perfurar, d.Terremoto, d.Meteoro = action(PERFURAR), action(TERREMOTO), action(METEORO)
	d.Invocar, d.Colosso, d.Almas = action(INVOCAR), action(slower(INVOCAR, 1.25, 0)), action(slower(METEORO, 0.6, 0))
	-- o esqueleto sai do chao com os bracos para cima
	d.InvocadoSurgir = react({
		{ 0, V(-30, 0, 0), ZERO, V(-20, 0, 0), V(165, 0, 14), V(165, 0, 14), BASE_L, BASE_R },
		{ 0.45, V(-24, 12, 4), ZERO, V(20, 14, 0), V(140, 0, 30), V(95, 0, 34), BASE_L, BASE_R },
		{ 0.7, V(10, -6, -3), ZERO, V(26, -12, 0), V(-20, 0, 36), V(-20, 0, 36), BASE_L, BASE_R },
		{ 0.95, V(-4, 0, 0), ZERO, ZERO, V(8, 0, 12), V(8, 0, 12), BASE_L, BASE_R },
	})
	d.Helice, d.Cravar, d.FalcaoAbre, d.MilAgulhas, d.QuedaDoFalcao = action(HELICE), action(ARREMESSO), action(ARREMESSO), action(AGULHAS), action(FALCAO)
	d.Orbita, d.SemPeso, d.Constelacao, d.FimDoCeu = action(ORBITA), action(SEM_PESO), action(CONSTELACAO), action(CEU)
	d.Arranque, d.Mordaca, d.Moinho, d.MontanhaAbre, d.JuizoDaMontanha = action(ARRANQUE), action(MORDACA), action(MOINHO), action(MONTANHA_ABRE), action(JUIZO)
	do -- a caminhada em cima do bloco: a passada das maos livres, lenta e pesada, com o machado arrastado atras
		local FROM, TO, FIRST, LAST, FAR = 1.7, 3.86, 0.1, 2.06, 4.6 -- segundos, parte do ciclo no comeco e no fim, distancia
		local walk = strideGait({
			cycle = 1, duty = 0.62, pisa = 0.68, larga = 0.775, vai = { { 0, -0.775 }, { 0.14, -0.86 }, { 0.5, -0.1 }, { 0.84, 0.76 }, { 1, 0.68 } },
			alto = { { 0, 0 }, { 0.25, 0.22 }, { 0.55, 0.28 }, { 0.82, 0.2 }, { 1, 0 } },
			coxa = 0.16, encolhe = 0.7, junta = 0.02, base = -0.17, onda = 0.14, fundo = 0.12, lean = -13, aceno = 3.5, twist = 9, roll = 4.5, peso = 0.2, frente = 0.1,
			bracoFrente = 22, bracoTras = 14, bracoBase = 5, atraso = 0.1, cruza = 10, abre = 14, ombro = 0.05, torsoYaw = -9,
		})
		local phase, n = { [0] = FIRST }, 240
		for i = 1, math.ceil((TO - FROM) * n) do -- freia logo depois de cada pisada e empurra no meio do passo
			phase[i] = math.min(LAST, phase[i - 1] + 1.0441 * (1 - 0.5 * math.cos(2 * TAU * (phase[i - 1] - 0.16))) / n)
		end
		local function ease(x)
			x = math.clamp(x, 0, 1)
			return x * x * (3 - 2 * x)
		end
		local still, march = d.JuizoDaMontanha.fn, nil
		d.JuizoDaMontanha.fn = function(t)
			local P = march(t)
			local low = ease((t - 0.95) / 0.35) * (1 - ease((t - 7.55) / 0.4)) -- machado baixo: a mao segura o fim do cabo e o ombro abre
			if low > 0 and not P.cabo then
				P.ra = CFrame.new(V(0.2, -0.04, 0.1) * low) * rotOf(P.ra)
				local b = P.ra:VectorToObjectSpace(P.blade)
				P.cabo = CFrame.Angles(math.atan2(b.Y, -b.Z), 0, 0) * CFrame.new(0, 0, -0.85 * low)
			end
			return P
		end
		march = function(t)
			local P = still(t)
			if t <= FROM or t >= TO + 0.04 then
				return P
			end
			local p = phase[math.clamp(math.floor((t - FROM) * n + 0.5), 0, #phase)]
			local at, w = -FAR * (p - FIRST) / (LAST - FIRST), ease((t - FROM) / 0.28) * (1 - ease((t - TO + 0.24) / 0.28))
			local G = walk(p)
			G.torso = CFrame.new(0, 7, at) * G.torso
			local tr, tug = rotOf(G.torso), math.cos(2 * TAU * (p - 0.3)) -- o machado puxa o ombro para tras e vem aos trancos
			local arm, blade = tr:VectorToObjectSpace(V(0.5, -0.78, 0.44 + 0.1 * tug)).Unit, tr:VectorToObjectSpace(V(0.2 + 0.06 * math.sin(TAU * p), -0.5, 0.85)).Unit
			local keep = P.torso
			P.torso = (CFrame.new(keep.X, keep.Y, at) * rotOf(keep)):Lerp(G.torso, w)
			P.head, P.la, P.ra = P.head:Lerp(ori(-8, 0, 0) * G.head, w), P.la:Lerp(G.la, w), P.ra:Lerp(armTo(arm, blade), w)
			P.ll, P.rl, P.blade = P.ll:Lerp(G.ll, w), P.rl:Lerp(G.rl, w), P.blade:Lerp(blade, w).Unit
			P.liftL, P.liftR, P.firme = G.liftL * w, G.liftR * w, w
			return P
		end
	end
	d.AdagasGolpe1, d.AdagasGolpe2 = action(twin(ADAGA_A), 0.07, 0.2), action(twin(mirrored(ADAGA_A)), 0.07, 0.2)
	d.AdagasGolpe3, d.AdagasGolpe4 = action(twin(ADAGA_B), 0.07, 0.2), action(twin(mirrored(ADAGA_B)), 0.07, 0.2)
	d.AdagasGolpe5 = action(twin(ADAGA_X), 0.12, 0.27)
	d.CruzRubra, d.RodaDeFacas, d.DancaDasSombras, d.SeteSombras = action(CRUZ), action(RODA), action(DANCA), action(SETE)
	d.Alfinetar, d.SombrasAbre = action(throwing(0.6)), action(throwing(1.6))
	d.SoproBranco, d.LuaBranca, d.Lotus, d.DragaoDeNeve = action(SOPRO), action(LUA), action(LOTUS), action(DRAGAO)
	d.AsasAbre, d.AsasDoInverno = action(RUINA_RAIO), action(ASAS)
	local low = { arm = REST.arm, blade = REST.blade }
	d.SacarAdagas, d.GuardarAdagas = reachBoth(LOOSE, low), reachBoth(low, LOOSE)
	-- o andar e o correr sao os de sempre; o porte so firma a adaga na mao esquerda
	d.PorteAdagas = {
		length = 2, loop = true, priority = Enum.AnimationPriority.Action, ground = "clamp", so = {}, soEsquerda = true,
		fn = function()
			return { torso = CFrame.identity, head = CFrame.identity, la = CFrame.identity, ra = CFrame.identity, ll = CFrame.identity, rl = CFrame.identity, blade = V(0, 0, -1), bladeL = V(0, 0.2, -1).Unit }
		end,
	}
	d.CeuAbre = action(slower(METEORO, 0.4, 0))
	d.MaosDaCova, d.CortejoAbre, d.Cortejo = action(MAOS), action(CORTEJO_ABRE), action(CORTEJO)
	-- Guerreiro: curvado, manca e arrasta a espada; nos golpes o peso dela o leva junto
	local still, limp = d.ParadoLivre.fn, variant(WALK, { livre = true, cycle = 0.78, amp = 27, lean = -24 })
	d.GuerreiroParado = table.clone(d.ParadoLivre)
	d.GuerreiroParado.fn = function(t)
		local P = still(t)
		P.torso, P.head = ori(-34, 12, 7) * P.torso, ori(26, 4, -12) * P.head
		P.ll, P.rl = ori(10, 0, -9) * P.ll, ori(-12, 0, 11) * P.rl -- pernas abertas, como quem vai cair
		return P
	end
	local step = limp.fn
	limp.fn = function(t)
		local P = step(t)
		local c = math.cos(TAU * t / 0.78)
		P.torso *= ori(-5 * c, 0, 9 * c)
		P.head *= ori(10, 0, -12 - 5 * c)
		return P
	end
	d.GuerreiroAndar = limp
	d.PorteArrasto = carry(V(0.45, -0.6, -0.66), V(0.3, -1, 0.5)) -- a ponta encosta no chao, atras
	d.GuerreiroGolpe1, d.GuerreiroGolpe2 = action(slower(G1, 1.7, 16)), action(slower(G2, 1.7, 16))
	-- altera a pose pronta de outra animacao: fn(pose, tempo)
	local function over(def, change)
		local copy = table.clone(def)
		copy.fn = function(t)
			local P = def.fn(t)
			change(P, t)
			return P
		end
		return copy
	end
	local function snap(x) -- anda aos trancos: para, pula, para
		local whole = math.floor(x)
		return whole + math.clamp((x - whole - 0.35) / 0.3, 0, 1)
	end
	-- Arqueiro: ave quebrada. Passos longos e altos, a cabeca vai aos trancos
	d.ArqueiroParado = over(d.ParadoLivre, function(P, t)
		local beat = math.sin(snap(t) * TAU / 3) -- 6 s = 6 trancos
		P.torso = ori(-20, 14, -6) * P.torso
		P.head = ori(16, 34 * beat, 24 * math.sin(snap(t) * TAU / 6 * 2 + 1)) * P.head
		P.ra = ori(0, 0, 6) * ori(-16, 0, 0) * P.ra
		P.rl = ori(14, 0, 0) * P.rl
	end)
	d.ArqueiroAndar = over(variant(WALK, { livre = true, cycle = 0.8, amp = 52, lift = 0.62, lean = -20, twist = 4, armL = 12, armBase = -16 }), function(P, t)
		local c, jerk = math.cos(TAU * t / 0.8), snap(2 * t / 0.8) % 1
		P.torso *= ori(0, 0, 11 * c)
		P.head *= ori(18 - 22 * jerk, 0, -14 * c)
	end)
	-- tira uma costela do peito, poe na corda, puxa e solta em 0.42
	d.ArqueiroTiro = react({
		{ 0, V(-16, 6, 0), ZERO, V(12, 0, 0), V(40, 0, 6), V(30, 0, 4), BASE_L, BASE_R },
		{ 0.09, V(-26, 10, 0), ZERO, V(-20, 0, 0), V(64, 0, 4), V(58, 0, -34), BASE_L, BASE_R },
		{ 0.15, V(-4, -4, 0), ZERO, V(10, 0, 0), V(84, 0, 2), V(74, 0, 8), V(16, 0, 0), V(-18, -20, 0) },
		{ 0.24, V(0, -30, 4), ZERO, V(0, 30, 8), V(92, 0, 2), V(86, 0, 2), V(24, 0, 0), V(-26, -20, 0) },
		{ 0.38, V(6, -46, 6), V(0, -0.1, 0.1), V(0, 46, 12), V(93, 0, 4), V(-42, 0, 52), V(30, 0, 0), V(-32, -20, 0) },
		{ 0.45, V(-10, -30, -4), V(0, -0.1, 0), V(6, 30, 0), V(98, 0, 2), V(-86, 0, 62), V(30, 0, 0), V(-32, -20, 0) },
		{ 0.62, V(-12, -22, -2), ZERO, V(4, 22, 0), V(90, 0, 3), V(-60, 0, 44), V(24, 0, 0), V(-26, -20, 0) },
		{ 0.9, V(-16, 6, 0), ZERO, V(12, 0, 0), V(8, 0, 12), V(8, 0, 12), BASE_L, BASE_R },
	})
	-- Escudeiro: encolhido atras da porta, passinhos curtos
	d.EscudeiroParado = over(d.ParadoLivre, function(P, t)
		P.torso = ori(-16, 12, 0) * P.torso
		P.head = ori(10 + 5 * math.sin(TAU * t / 3), -12, 0) * P.head
		P.ll, P.rl = ori(24, 0, 0) * P.ll, ori(-22, 0, 0) * P.rl
	end)
	d.EscudeiroAndar = over(variant(WALK, { livre = true, cycle = 0.44, amp = 19, lift = 0.14, lean = -18, twist = 4, armL = 12 }), function(P, t)
		local c = math.cos(TAU * t / 0.44)
		P.torso *= ori(0, 0, 6 * c)
		P.head *= ori(8, 0, -6 * c)
	end)
	-- Explosivo: o peito pesa demais; corre com o corpo para tras e quase cai a cada passo
	d.ExplosivoParado = over(d.ParadoLivre, function(P, t)
		local shake = math.noise(t * 9, 2.5) * 5 * math.sin(math.pi * t / 6)
		P.torso = ori(12 + shake, 0, 7 * math.sin(TAU * t / 3) + shake) * P.torso
		P.head = ori(-14, 0, -10 * math.sin(TAU * t / 3)) * P.head
	end)
	d.ExplosivoAndar = over(variant(WALK, { livre = true, cycle = 0.5, amp = 46, lift = 0.5, lean = 20, twist = 20 }), function(P, t)
		local a = TAU * t / 0.5
		P.torso *= ori(6 * math.sin(2 * a), 0, 15 * math.cos(a))
		P.head *= ori(-16 + 14 * math.sin(2 * a + 1), 0, -24 * math.cos(a - 0.6))
	end)
	-- tropeca, se fecha em volta da alma e estoura em 0.5
	d.ExplosivoGolpe = react({
		{ 0, V(14, 0, 0), ZERO, V(-10, 0, 0), V(0, 0, 10), V(0, 0, 10), BASE_L, BASE_R },
		{ 0.12, V(-50, 16, 12), V(0, -0.35, -0.3), V(40, 0, 20), V(0, 0, 10), V(0, 0, 10), V(56, 0, 0), V(-60, 0, 0) },
		{ 0.3, V(-70, 0, 0), V(0, -0.9, 0), V(-40, 0, 0), V(0, 0, 10), V(0, 0, 10), V(72, 0, -8), V(58, 0, 8) },
		{ 0.42, V(-76, 0, 0), V(0, -1, 0), V(-46, 0, 0), V(0, 0, 10), V(0, 0, 10), V(76, 0, -8), V(62, 0, 8) },
		{ 0.52, V(38, 0, 0), V(0, 0.5, 0), V(50, 0, 0), V(0, 0, 10), V(0, 0, 10), V(-24, 0, -30), V(-34, 0, 30) },
		{ 0.7, V(44, 0, 0), V(0, 0.6, 0), V(54, 0, 0), V(0, 0, 10), V(0, 0, 10), V(-28, 0, -34), V(-38, 0, 34) },
	})
	-- Colosso: apoiado nos punhos, como gorila
	local function knuckles(P, left, right, open)
		P.la, P.ra = ori(0, 0, -open) * ori(left, 0, 0), ori(0, 0, open) * ori(right, 0, 0)
		P.blade = P.ra * V(0, 0, -1)
		return P
	end
	d.ColossoParado = table.clone(d.ParadoLivre)
	d.ColossoParado.fn = function(t)
		local P = still(t)
		local breath = math.sin(TAU * t / 3)
		P.torso, P.head = ori(-40 + 2 * breath, 0, 0) * P.torso, ori(30, 0, 0) * P.head
		return knuckles(P, 42 - 2 * breath, 42 - 2 * breath, 16)
	end
	local heavy = variant(WALK, { livre = true, cycle = 0.9, amp = 24, lean = -38 })
	local tread = heavy.fn
	heavy.fn = function(t)
		local P = tread(t)
		local c = math.cos(TAU * t / 0.9)
		P.head *= ori(22, 0, 0)
		P.torso *= ori(0, 0, 6 * c)
		return knuckles(P, 40 - 26 * c, 40 + 26 * c, 14)
	end
	d.ColossoAndar = heavy
	d.ColossoGolpe = react({
		{ 0, V(-40, 0, 0), ZERO, V(30, 0, 0), V(42, 0, 16), V(42, 0, 16), BASE_L, BASE_R },
		{ 0.3, V(8, 0, 0), ZERO, V(10, 0, 0), V(150, 0, 14), V(150, 0, 14), V(-4, 8, 0), V(-28, -10, 0) },
		{ 0.54, V(20, 0, 0), ZERO, V(14, 0, 0), V(176, 0, 2), V(176, 0, 2), V(4, 8, 0), V(-32, -10, 0) },
		{ 0.62, V(-54, 0, 0), V(0, -0.4, 0), V(24, 0, 0), V(78, 0, -3), V(78, 0, -3), V(50, 5, 0), V(-52, -10, 0) },
		{ 0.85, V(-52, 0, 0), V(0, -0.4, 0), V(28, 0, 0), V(74, 0, -2), V(74, 0, -2), V(48, 5, 0), V(-50, -10, 0) },
		{ 1.2, V(-40, 0, 0), ZERO, V(30, 0, 0), V(42, 0, 16), V(42, 0, 16), BASE_L, BASE_R },
	})
	-- Cortejo: pega o caixao, ergue, espera e crava em 1.6
	d.ColossoCrava = react({
		{ 0, V(-40, 0, 0), ZERO, V(30, 0, 0), V(70, 0, 12), V(70, 0, 12), BASE_L, BASE_R },
		{ 0.2, V(-30, 0, 0), ZERO, V(24, 0, 0), V(104, 0, 8), V(104, 0, 8), BASE_L, BASE_R },
		{ 0.8, V(4, 0, 0), ZERO, V(14, 0, 0), V(172, 0, 8), V(172, 0, 8), V(8, 8, 0), V(-20, -10, 0) },
		{ 1.35, V(14, 0, 0), ZERO, V(18, 0, 0), V(178, 0, 8), V(178, 0, 8), V(8, 8, 0), V(-28, -10, 0) },
		{ 1.6, V(-56, 0, 0), V(0, -0.4, 0), V(28, 0, 0), V(74, 0, 6), V(74, 0, 6), V(50, 5, 0), V(-52, -10, 0) },
		{ 3, V(-52, 0, 0), V(0, -0.4, 0), V(34, 0, 0), V(68, 0, 8), V(68, 0, 8), V(48, 5, 0), V(-50, -10, 0) },
	})
	-- quem carrega o caixao: so os bracos, para cima
	d.PorteCaixao = {
		length = 1, loop = true, priority = Enum.AnimationPriority.Action, ground = "clamp", so = { "Left Arm", "Right Arm" },
		fn = function()
			return knuckles({ torso = CFrame.identity, head = CFrame.identity, ll = CFrame.identity, rl = CFrame.identity }, 176, 176, 6)
		end,
	}
	d.CavaleiroGolpe1, d.CavaleiroGolpe2, d.CavaleiroGolpe3 = action(CAVALEIRO_1), action(CAVALEIRO_2), action(slower(PERFURAR, 1.15, 0))
	d.CarrascoGolpe1, d.CarrascoGolpe2 = action(slower(CAVALEIRO_1, 1.3, 6)), action(slower(TERREMOTO, 1.45, 0))
	d.BesteiroGolpe1 = action(BESTEIRO)
	d.ReiGolpe1, d.ReiGolpe2, d.ReiGolpe3 = action(slower(CAVALEIRO_1, 1.2, 0)), action(slower(CAVALEIRO_2, 1.15, 0)), action(REI_ESMAGA)
	d.ReiGolpe4, d.ReiGolpe5, d.ReiGolpe6, d.ReiGolpe7 = action(REI_INVESTIDA), action(REI_SALTO), action(REI_RUGIDO), action(REI_CHUVA)
	d.ReiGolpe8, d.ReiGolpe9 = action(REI_QUEBRA), action(REI_MORTE)
	d.PorteBesta = carry(V(0.4, -0.8, -0.45), V(-0.35, -0.3, -0.9))
	d.ReiEspera = { -- de pe, com as maos sobre a espada cravada
		length = 4, loop = true, priority = Enum.AnimationPriority.Idle, ground = "follow",
		fn = function(t)
			local b = math.sin(TAU * t / 4)
			local arm, blade = aim(V(-3 - b, 0, 0), V(-0.34, -0.5 + 0.01 * b, -0.8), V(0, -1, -0.02))
			return {
				torso = ori(-3 - b, 0, 0), head = ori(-12 - 1.5 * b, 0, 0),
				la = ori(0, -22, 0) * ori(58, 0, 0), ra = armTo(arm, blade), blade = blade,
				ll = ori(2, 12, -9), rl = ori(-2, -12, 9),
			}
		end,
	}
	-- os que flutuam: o corpo sobe e desce, sem passos
	local function floating(cycle, lean, arms, open, speed)
		return {
			length = cycle, loop = true, priority = if speed then Enum.AnimationPriority.Movement else Enum.AnimationPriority.Idle, ground = "clamp",
			attrs = if speed then { Velocidade = speed } else nil,
			fn = function(t)
				local b, c = math.sin(TAU * t / cycle), math.cos(TAU * t / cycle)
				local P = {
					torso = CFrame.new(AR + V(0, 0.16 * b, 0)) * ori(lean + 2 * c, 0, 2 * b), head = ori(-lean * 0.7 - 2 * c, 3 * b, 0),
					ll = ori(lean * 0.6 - 8 + 3 * c, 0, -3), rl = ori(lean * 0.6 - 14 - 3 * c, 0, 3),
					la = ori(0, 0, -open - 4 * c) * ori(arms + 5 * b, 0, 0), ra = ori(0, 0, open + 4 * c) * ori(arms - 5 * b, 0, 0),
				}
				P.blade = P.ra * V(0, 0, -1)
				return P
			end,
		}
	end
	d.FeiticeiroParado, d.FeiticeiroAndar = floating(2.6, -5, 24, 14), floating(1.4, -18, 10, 18, 12)
	d.DamaParado, d.DamaAndar = floating(3, -4, 26, 10), floating(1.6, -20, -14, 24, 11)
	d.FeiticeiroGolpe1, d.FeiticeiroGolpe2 = action(FEITICEIRO_1, 0, 0, "clamp"), action(FEITICEIRO_2, 0, 0, "clamp")
	d.DamaGolpe1, d.DamaGolpe2 = react(DAMA_1), react(DAMA_2)
	d.CongeladoGolpe1, d.CongeladoGolpe2, d.CongeladoGolpe3 = action(slower(CAVALEIRO_1, 1.1, 4)), action(slower(CAVALEIRO_2, 1.1, 4)), action(CONGELADO_3)
	-- uma pose que respira, a partir de uma linha de react
	local function breathing(row, cycle, deep)
		return {
			length = cycle, loop = true, priority = Enum.AnimationPriority.Idle, ground = "follow",
			fn = function(t)
				local b = math.sin(TAU * t / cycle) * deep
				local P = { torso = ori(row[1].X + 2 * b, row[1].Y, row[1].Z), head = ori(row[3].X - 2 * b, row[3].Y, row[3].Z), ll = ori(row[6].X, row[6].Y, row[6].Z), rl = ori(row[7].X, row[7].Y, row[7].Z) }
				P.la, P.ra = ori(0, 0, -row[4].Z - b) * ori(row[4].X + 3 * b, 0, 0), ori(0, 0, row[5].Z + b) * ori(row[5].X + 3 * b, 0, 0)
				P.blade = P.ra * V(0, 0, -1)
				return P
			end,
		}
	end
	d.GargulaParado, d.GolemParado = breathing(GARG, 2.2, 1), breathing(GOLEM, 3.4, 1)
	-- de cocoras, com as garras entre os pes: a estatua nao respira
	d.GargulaEspera = breathing({ V(-40, 0, 0), ZERO, V(6, 0, 0), V(58, 0, -4), V(58, 0, -4), V(74, 16, -8), V(66, -16, 8) }, 2, 0)
	d.GargulaAndar = over(variant(WALK, { livre = true, cycle = 0.6, amp = 40, lift = 0.4, lean = -34 }), function(P, t)
		local c = math.cos(TAU * t / 0.6)
		P.torso *= ori(0, 0, 5 * c)
		P.head *= ori(26, 0, -4 * c)
		knuckles(P, 30 - 26 * c, 30 + 26 * c, 26)
	end)
	d.GolemAndar = over(variant(WALK, { livre = true, cycle = 1.1, amp = 36, lean = -20 }), function(P, t)
		local c = math.cos(TAU * t / 1.1)
		P.torso *= ori(0, 7 * c, 6 * c)
		P.head *= ori(12, -7 * c, 0)
		knuckles(P, 24 - 24 * c, 24 + 24 * c, 14)
	end)
	d.GargulaGolpe1, d.GargulaGolpe2, d.GargulaGolpe3 = react(GARGULA_1), react(GARGULA_2), react(GARGULA_3)
	d.GolemGolpe1, d.GolemGolpe2, d.GolemGolpe3 = react(GOLEM_1), react(GOLEM_2), react(GOLEM_3)
	d.UivoParado = over(breathing(FERA, 2.4, 1.6), function(P, t) -- fareja de um lado para o outro
		local a = TAU * t / 2.4
		P.torso *= ori(0, 5 * math.sin(a - 0.6), 2 * math.sin(a))
		P.head *= ori(0, 9 * math.sin(a), 5 * math.sin(a + 0.8))
	end)
	-- enrolado no chao, com a cabeca nos joelhos
	d.UivoEspera = breathing({ V(-66, 0, 0), ZERO, V(-8, 0, 0), V(72, 0, -16), V(72, 0, -16), V(96, 22, -10), V(70, -22, 10) }, 4, 1.6)
	d.UivoAndar = over(variant(WALK, { livre = true, cycle = 0.78, amp = 46, lift = 0.35, lean = -38 }), function(P, t)
		local c = math.cos(TAU * t / 0.78)
		P.torso *= ori(0, 9 * c, 5 * c)
		P.head *= ori(30, -9 * c, -3 * c)
		knuckles(P, 70 - 34 * c, 70 + 34 * c, 16)
	end)
	d.UivoGolpe1, d.UivoGolpe2, d.UivoGolpe3, d.UivoGolpe4, d.UivoGolpe5 = react(UIVO_1), react(UIVO_2), react(UIVO_3), react(UIVO_4), react(UIVO_5)
	d.UivoGolpe6, d.UivoGolpe7, d.UivoGolpe8, d.UivoGolpe9, d.UivoGolpe0 = react(UIVO_6), react(UIVO_7), react(UIVO_8), react(UIVO_9), react(UIVO_0)
	local howl = d.UivoGolpe6.fn
	d.UivoGolpe6.fn = function(t) -- o corpo todo treme com a voz
		local P = howl(t)
		local force = if t > 0.75 and t < 2 then math.min(1, (t - 0.75) * 6, (2 - t) * 4) else 0
		P.torso *= ori(force * math.noise(t * 19, 2.5) * 4, force * math.noise(t * 19, 7.5) * 5, 0)
		P.head *= ori(0, 16 * force * math.sin(t * 5), force * math.noise(t * 23, 4.5) * 8)
		return P
	end
	for i = 0, 9 do
		d["UivoGolpe" .. i].ground = "follow"
	end
	d.ReiDesperta = trailing(action(REI_DESPERTA), 0.1, 0.04)
	d.UivoDesperta = trailing(react(UIVO_DESPERTA), 0.09, 0.05)
	d.UivoDesperta.ground = "follow"
	local rises = d.UivoDesperta.fn
	d.UivoDesperta.fn = function(t) -- sacode a neve e depois treme com a voz
		local P = rises(t)
		local shaking = if t > 5 and t < 5.9 then math.sin((t - 5) / 0.9 * math.pi) else 0
		local voice = if t > 6.45 and t < 7.9 then math.min(1, (t - 6.45) * 6, (7.9 - t) * 4) else 0
		P.torso *= ori(voice * math.noise(t * 19, 2.5) * 4, shaking * 13 * math.sin(t * 31) + voice * math.noise(t * 19, 7.5) * 5, shaking * 10 * math.sin(t * 31 + 1))
		P.head *= ori(0, shaking * 24 * math.sin(t * 31 - 0.9) + 12 * voice * math.sin(t * 5), shaking * 16 * math.sin(t * 31) + voice * math.noise(t * 23, 4.5) * 8)
		return P
	end
	for _, name in { "GargulaGolpe1", "GargulaGolpe2", "GargulaGolpe3", "GolemGolpe1", "GolemGolpe2", "GolemGolpe3" } do
		d[name].ground = "follow" -- os pes ficam no chao; o pulo e do corpo todo (ver CerebroInimigos)
	end
	local casts = { SoproBranco = true, LuaBranca = true, Lotus = true, DragaoDeNeve = true, AsasAbre = true, AsasDoInverno = true, Perfurar = true, Helice = true, Cravar = true, FalcaoAbre = true, MilAgulhas = true, QuedaDoFalcao = true, Terremoto = true, CruzRubra = true, RodaDeFacas = true, Alfinetar = true, DancaDasSombras = true, SombrasAbre = true, SeteSombras = true, SacarAdagas = true, GuardarAdagas = true, Arranque = true, Mordaca = true, Moinho = true, MontanhaAbre = true, JuizoDaMontanha = true, NoiteAbre = true, NoiteCheia = true, FioAbre = true, UltimoFio = true, Meteoro = true, Invocar = true, Colosso = true, Almas = true, Orbita = true, SemPeso = true, Constelacao = true, FimDoCeu = true, CeuAbre = true, MaosDaCova = true, CortejoAbre = true, Cortejo = true, ColossoCrava = true, ColossoGolpe = true, ArqueiroTiro = true, ExplosivoGolpe = true }
	for name in d do
		if string.match(name, "^%a+Golpe%d$") or casts[name] then
			d[name].priority = Enum.AnimationPriority.Action2 -- acima do Porte
		end
	end
	d.BonecoGiro = react(FLIP)
	for _, name in { "Selo", "Laminas", "Sacar", "Guardar", "Eclipse", "Vortice", "Ruina", "RuinaRaio", "BonecoGiro" } do
		d[name].priority = Enum.AnimationPriority.Action2
	end
	-- o corpo treme com a energia, cada vez mais, ate o golpe
	local calm = d.Ruina.fn
	d.Ruina.fn = function(t)
		local P = calm(t)
		local force = if t > 0.05 and t < 0.7 then 0.6 elseif t > 2.25 and t < 4.24 then 0.5 + 0.9 * (t - 2.25) / 2 elseif t > 4.45 and t < 5.2 then 1.3 * (5.2 - t) / 0.75 else 0
		P.torso *= ori(force * math.noise(t * 17, 1.5) * 3, force * math.noise(t * 17, 5.5) * 3, 0)
		return P
	end
	d.BonecoAndar = variant(WALK, { livre = true })
	-- Espadao (postura "Duas" em Armas): o nome da animacao de sempre com Duas no fim
	d.ParadoDuas = {
		length = 5, loop = true, priority = Enum.AnimationPriority.Idle, ground = "follow",
		fn = function(t)
			-- respira duas vezes por volta, passa o peso de um pe para o outro e a ponta da lamina desenha um oito, sempre atrasada
			local a = TAU * t / 5
			local b, w, late, slow = math.sin(2 * a), math.sin(a), math.sin(2 * a - 0.9), math.sin(a - 0.6)
			local P = {
				torso = CFrame.new(-0.07 * w, 0, 0) * ori(-7 - 2.2 * b, 12 + 3.5 * w, -1.8 * w),
				head = ori(1.8 * b, 5 * slow, 0.8 * w), ll = ori(-17 - 1.5 * w, 20, -3), rl = ori(16 - 1.5 * w, -8, 4),
			}
			return hands(P, LOW.grip + V(0.05 * slow, 0.09 * late, 0.03 * slow), P.torso:VectorToObjectSpace(tip(LOW.blade, 2.6 * late, -4 * slow)), P.torso:VectorToObjectSpace(UP))
		end,
	}
	d.ArDuas = {
		length = 0.8, loop = true, priority = Enum.AnimationPriority.Movement, ground = "clamp",
		fn = function(t)
			local b = math.sin(TAU * t / 0.8)
			local P = { torso = ori(-10, -6, 0), head = ori(-4, 0, 0), ll = ori(40 + 3 * b, 0, 0), rl = ori(-28 - 3 * b, 0, 0), liftL = V(0, 0.45, 0) }
			return hands(P, V(0.45, 0.1 + 0.04 * b, -1.25), P.torso:VectorToObjectSpace(round(112, 0.42)), P.torso:VectorToObjectSpace(UP))
		end,
	}
	local function held(angle, y)
		return { grip = LOW.grip, blade = round(angle, y) }
	end
	d.AndarDuas = freeVariant(FREE_WALK, { torsoYaw = 12, twist = 10, lean = -9, cabo = held(50, -0.12) })
	d.AndarDuasEsq = freeVariant(FREE_WALK, { torsoYaw = 42, legYaw = 80, lean = -6, twist = 8, headYaw = 6, cabo = held(22, -0.1) })
	d.AndarDuasDir = freeVariant(FREE_WALK, { torsoYaw = -42, legYaw = -80, lean = -6, twist = 8, headYaw = -6, cabo = held(108, -0.1) })
	-- correndo, a lamina vai para tras, rente ao chao
	local function trail(angle)
		return { grip = V(0.62, -0.72, -1), blade = round(angle, -0.06) }
	end
	d.CorrerDuas = freeVariant(FREE_RUN, { torsoYaw = -20, twist = 13, lean = -25, sobe2 = 6, giro = 10, solto = 1.2, cabo = trail(138) })
	d.CorrerDuasEsq = freeVariant(FREE_RUN, { torsoYaw = 50, legYaw = 84, lean = -20, headYaw = 12, twist = 10, sobe2 = 6, giro = 9, cabo = trail(62) })
	d.CorrerDuasDir = freeVariant(FREE_RUN, { torsoYaw = -55, legYaw = -84, lean = -20, headYaw = -12, twist = 10, sobe2 = 6, giro = 9, cabo = trail(164) })
	-- Posturas proprias (campo `postura` em Armas): o nome da animacao de sempre com a postura no fim.
	-- Foice: parado e andando, as duas maos na haste; correndo, a mao direita a arrasta atras, com a lamina rente ao chao
	d.ParadoFoice = {
		length = 5, loop = true, priority = Enum.AnimationPriority.Idle, ground = "follow",
		fn = function(t)
			local a = TAU * t / 5
			local b, w, late, slow = math.sin(2 * a), math.sin(a), math.sin(2 * a - 0.9), math.sin(a - 0.6)
			local w0, l0, r0 = WATCH.torso, WATCH.ll, WATCH.rl
			local P = {
				torso = CFrame.new(-0.06 * w, 0, 0) * ori(w0.X - 1.8 * b, w0.Y + 3 * w, -1.5 * w),
				head = ori(1.5 * b, 5 * slow, 0.8 * w), ll = ori(l0.X - 1.2 * w, l0.Y, l0.Z), rl = ori(r0.X - 1.2 * w, r0.Y, r0.Z),
			}
			return scythe(P, WATCH.center + V(0.03 * slow, 0.07 * late, 0), ori(1.5 * late, 0, 2.5 * slow) * WATCH.blade, ori(1.5 * late, 0, 2.5 * slow) * WATCH.tip)
		end,
	}
	d.ArFoice = {
		length = 0.8, loop = true, priority = Enum.AnimationPriority.Movement, ground = "clamp",
		fn = function(t)
			local b = math.sin(TAU * t / 0.8)
			local P = { torso = ori(-8, -18, 0), head = ori(-4, 0, 0), ll = ori(42 + 3 * b, 0, 0), rl = ori(-30 - 3 * b, 0, 0), liftL = V(0, 0.45, 0) }
			return scythe(P, V(0.25, 0.1 + 0.05 * b, -1.15), V(0.72, 0.66, 0.2), V(-0.66, 0.72, 0))
		end,
	}
	local function reaping(P, sink, side)
		local r = ori(2 * sink, 0, 3 * side)
		return scythe(P, WATCH.center + V(0.05 * side, -0.07 * sink, 0), r * WATCH.blade, r * WATCH.tip)
	end
	d.AndarFoice = freeVariant(FREE_WALK, { torsoYaw = -8, twist = 9, lean = -7, longa = reaping })
	d.AndarFoiceEsq = freeVariant(FREE_WALK, { torsoYaw = 36, legYaw = 80, lean = -6, twist = 7, headYaw = 4, longa = reaping })
	d.AndarFoiceDir = freeVariant(FREE_WALK, { torsoYaw = -40, legYaw = -80, lean = -6, twist = 7, headYaw = -6, longa = reaping })
	local function dragged(yaw)
		return function(P, sink, side, arms)
			-- perto da ponta do cabo; a lamina vem atras, deitada, com a ponta quase no chao
			local turn = ori(0, -yaw * 0.7, 0) * ori(-3 * sink, 6 * side, 0)
			local blade, tipTo = turn * V(0.3, 0.1, 0.95), turn * V(-0.86, -0.46, 0.2)
			return haft(P, V(1.5, -0.72 + 0.05 * sink, 0.62 + 0.12 * arms), P.torso:VectorToObjectSpace(blade), P.torso:VectorToObjectSpace(-tipTo), { mao = V(0, 0, 0.7), outra = V(0, 0, 0.7), solta = 1 })
		end
	end
	d.CorrerFoice = freeVariant(FREE_RUN, { torsoYaw = -14, twist = 14, lean = -24, longa = dragged(0) })
	d.CorrerFoiceEsq = freeVariant(FREE_RUN, { torsoYaw = 50, legYaw = 84, lean = -20, headYaw = 12, twist = 10, longa = dragged(50) })
	d.CorrerFoiceDir = freeVariant(FREE_RUN, { torsoYaw = -55, legYaw = -84, lean = -20, headYaw = -12, twist = 10, longa = dragged(-30) })
	-- Tesoura: uma mao, atras do corpo; correndo, ela aponta para tras e abre um pouco a cada passo
	local function behind(P, palm, blade, edge, open)
		return haft(P, palm, blade, edge, { mao = SHEARS.pescoco, outra = SHEARS.negra, abre = open, solta = 1 })
	end
	d.ParadoTesoura = {
		length = 5, loop = true, priority = Enum.AnimationPriority.Idle, ground = "follow",
		fn = function(t)
			local a = TAU * t / 5
			local b, w, late, slow = math.sin(2 * a), math.sin(a), math.sin(2 * a - 0.9), math.sin(a - 0.6)
			local w0, l0, r0 = BEHIND.torso, BEHIND.ll, BEHIND.rl
			local P = {
				torso = CFrame.new(-0.07 * w, 0, 0) * ori(w0.X - 1.6 * b, w0.Y + 3.5 * w, -2 * w),
				head = ori(1.5 * b, 6 * slow, 1.5 * w), ll = ori(l0.X - 1.4 * w, l0.Y, l0.Z), rl = ori(r0.X - 1.4 * w, r0.Y, r0.Z),
				la = ori(0, 0, BEHIND.la.Z - 2 * late) * ori(BEHIND.la.X + 3 * slow, 0, 0),
			}
			-- de vez em quando as laminas dao um estalo
			local snip = math.max(0, math.sin((t - 3.1) / 0.5 * math.pi)) * (if t > 3.1 and t < 3.6 then 1 else 0)
			return behind(P, BEHIND.palm + V(0, 0.05 * late, 0), ori(0, 0, 2.5 * late) * BEHIND.blade, BEHIND.edge, 3 + 1.5 * late + 16 * snip)
		end,
	}
	d.ArTesoura = {
		length = 0.8, loop = true, priority = Enum.AnimationPriority.Movement, ground = "clamp",
		fn = function(t)
			local b = math.sin(TAU * t / 0.8)
			local P = { torso = ori(-8, 14, 0), head = ori(-4, 0, 0), ll = ori(44 + 3 * b, 0, 0), rl = ori(-26 - 3 * b, 0, 0), liftL = V(0, 0.45, 0), la = ori(0, 0, -58 - 5 * b) * ori(14, 0, 0) }
			return behind(P, V(1.62, -0.3 + 0.05 * b, 0.62), V(-0.6, -0.2, 0.78), V(-0.3, 0.95, 0), 24 + 6 * b)
		end,
	}
	local function strolling(P, sink, side)
		local r = ori(3 * sink, 4 * side, 3 * side)
		return behind(P, BEHIND.palm + V(0, -0.05 * sink, 0.06 * side), r * BEHIND.blade, BEHIND.edge, 4 + 3 * sink)
	end
	d.AndarTesoura = freeVariant(FREE_WALK, { torsoYaw = 8, twist = 9, lean = -6, longa = strolling })
	d.AndarTesouraEsq = freeVariant(FREE_WALK, { torsoYaw = 42, legYaw = 80, lean = -6, twist = 7, headYaw = 4, longa = strolling })
	d.AndarTesouraDir = freeVariant(FREE_WALK, { torsoYaw = -36, legYaw = -80, lean = -6, twist = 7, headYaw = -6, longa = strolling })
	local function streaming(P, sink, side, arms)
		local r = ori(-4 * sink, 6 * side, 0)
		return behind(P, V(1.55, -0.55 + 0.05 * sink, 0.72 + 0.1 * arms), r * V(-0.36, 0.06, 0.93), V(-0.66, 0.75, 0), 16 + 12 * sink)
	end
	d.CorrerTesoura = freeVariant(FREE_RUN, { torsoYaw = -10, twist = 14, lean = -24, longa = streaming })
	d.CorrerTesouraEsq = freeVariant(FREE_RUN, { torsoYaw = 50, legYaw = 84, lean = -20, headYaw = 12, twist = 10, longa = streaming })
	d.CorrerTesouraDir = freeVariant(FREE_RUN, { torsoYaw = -55, legYaw = -84, lean = -20, headYaw = -12, twist = 10, longa = streaming })
	d.TesouraGolpe1, d.TesouraGolpe2 = action(TESOURA[1], 0.15, 0.36), action(TESOURA[2], 0.21, 0.36)
	d.TesouraGolpe3, d.TesouraGolpe4 = action(TESOURA[3], 0.17, 0.38), action(TESOURA[4], 0.41, 0.6)
	for i = 1, 4 do
		d["TesouraGolpe" .. i].priority, d["TesouraGolpe" .. i].fps = Enum.AnimationPriority.Action2, 60
		d["TesouraGolpe" .. i].attrs.Volta = true
	end
	-- o dash com uma mao, no pescoco; as skills da espada com as duas, a tesoura fechada
	for _, name in { "DashFrente", "DashFrente2", "DashTras", "DashEsq", "DashDir" } do
		local def = d[name]
		local copy = table.clone(def)
		copy.fn = function(t)
			local P = def.fn(t)
			local ba = P.ra:VectorToObjectSpace(P.blade)
			return behind(P, V(1, 0.5, 0) + P.ra * PALM, P.blade, (P.ra * CFrame.Angles(math.atan2(ba.Y, -ba.Z), 0, 0)).YVector, 10)
		end
		d[name .. "Tesoura"] = copy
	end
	for _, name in { "Eclipse", "Vortice", "Laminas" } do
		d[name .. "Tesoura"] = duas(d[name], function(P, grip, blade, edge)
			local o = { mao = SHEARS.branca, outra = SHEARS.negra, abre = 0 }
			local _, across = grasp(blade, edge, o)
			return haft(P, grip - across / 2, blade, edge, o)
		end)
	end
	for _, set in { SENTENCA, TESOURA.skills, FOICE.skills, M.martelo.skills, M.fogareu.skills, M.tridente.skills, M.astral, M.lanterna } do
		for name, rows in set do
			d[name] = action(rows)
			d[name].priority, d[name].fps = Enum.AnimationPriority.Action2, 60
		end
	end
	d.EspadaoGolpe1, d.EspadaoGolpe2 = action(ESPADAO[1], 0.15, 0.4), action(ESPADAO[2], 0.13, 0.38)
	d.EspadaoGolpe3, d.EspadaoGolpe4 = action(ESPADAO[3], 0.17, 0.42), action(ESPADAO[4], 0.33, 0.55)
	for i = 1, 4 do
		d["EspadaoGolpe" .. i].priority, d["EspadaoGolpe" .. i].fps = Enum.AnimationPriority.Action2, 60 -- rapido: com 30 o arco da lamina fica quebrado
		d["EspadaoGolpe" .. i].attrs.Volta = true -- o fim da animacao volta para a guarda: Movimento a deixa terminar se a pessoa ficar parada
	end
	d.FoiceGolpe1, d.FoiceGolpe2 = action(FOICE[1], 0.16, 0.4), action(FOICE[2], 0.13, 0.38)
	d.FoiceGolpe3, d.FoiceGolpe4 = action(FOICE[3], 0.17, 0.52), action(FOICE[4], 0.36, 0.6)
	for i = 1, 4 do
		d["FoiceGolpe" .. i].priority, d["FoiceGolpe" .. i].fps = Enum.AnimationPriority.Action2, 60
		d["FoiceGolpe" .. i].attrs.Volta = true
	end
	for _, name in { "DashFrente", "DashFrente2", "DashTras", "DashEsq", "DashDir", "Eclipse", "Vortice", "Laminas", "RuinaRaio", "Ruina" } do
		d[name .. "Duas"] = duas(d[name])
	end
	-- Martelo: no ombro, com a mao direita; o corpo cede ao peso, e de vez em quando um tranco o ajeita no lugar
	local H = M.martelo
	d.ParadoMartelo = {
		length = 5, loop = true, priority = Enum.AnimationPriority.Idle, ground = "follow",
		fn = function(t)
			local a = TAU * t / 5
			local b, w, late, slow = math.sin(2 * a), math.sin(a), math.sin(2 * a - 0.9), math.sin(a - 0.6)
			local hitch = if t > 3 and t < 3.5 then math.sin((t - 3) / 0.5 * math.pi) ^ 2 else 0
			local g = H.ombro
			local P = {
				torso = CFrame.new(-0.08 * w, 0, 0) * ori(g.torso.X - 1.6 * b + 3 * hitch, g.torso.Y + 3 * w, -2.5 - 1.8 * w + 2 * hitch),
				head = ori(1.5 * b, 7 * slow, 1.5 + w), ll = ori(g.ll.X - 1.4 * w, g.ll.Y, g.ll.Z), rl = ori(g.rl.X - 1.4 * w, g.rl.Y, g.rl.Z),
				la = ori(0, 0, g.la.Z - 2 * late) * ori(g.la.X + 3 * slow, 0, 0),
			}
			return H.leva(P, 0.03 * late + 0.16 * hitch, ori(1.2 * late + 7 * hitch, 0, 0))
		end,
	}
	d.ArMartelo = {
		length = 0.8, loop = true, priority = Enum.AnimationPriority.Movement, ground = "clamp",
		fn = function(t)
			local b = math.sin(TAU * t / 0.8)
			local P = { torso = ori(-8, 8, 0), head = ori(-4, 0, 0), ll = ori(44 + 3 * b, 0, 0), rl = ori(-26 - 3 * b, 0, 0), liftL = V(0, 0.45, 0), la = ori(0, 0, -62 - 5 * b) * ori(16, 0, 0) }
			return H.leva(P, 0.14 + 0.04 * b, ori(-6 + 2 * b, 0, 0))
		end,
	}
	local function shouldered(P, sink, side)
		return H.leva(P, -0.06 * sink, ori(-2.5 * sink, 0, 2 * side))
	end
	d.AndarMartelo = freeVariant(FREE_WALK, { torsoYaw = 6, twist = 9, lean = -6, peso = 0.15, longa = shouldered })
	d.AndarMarteloEsq = freeVariant(FREE_WALK, { torsoYaw = 40, legYaw = 80, lean = -6, twist = 7, headYaw = 4, longa = shouldered })
	d.AndarMarteloDir = freeVariant(FREE_WALK, { torsoYaw = -36, legYaw = -80, lean = -6, twist = 7, headYaw = -6, longa = shouldered })
	d.CorrerMartelo = freeVariant(FREE_RUN, { torsoYaw = 4, twist = 12, lean = -22, braco = 60, longa = shouldered })
	d.CorrerMarteloEsq = freeVariant(FREE_RUN, { torsoYaw = 50, legYaw = 84, lean = -18, headYaw = 12, twist = 10, longa = shouldered })
	d.CorrerMarteloDir = freeVariant(FREE_RUN, { torsoYaw = -55, legYaw = -84, lean = -18, headYaw = -12, twist = 10, longa = shouldered })
	for i, cut in { { 0.16, 0.42 }, { 0.16, 0.42 }, { 0.16, 0.3 }, { 0.4, 0.56 } } do
		local def = action(H.golpes[i], cut[1], cut[2])
		def.priority, def.fps, def.attrs.Volta = Enum.AnimationPriority.Action2, 60, true
		d["MarteloGolpe" .. i] = def
	end
	d.BigornaAbre, d.BigornaDoCeu = action(H.abre), action(H.ceu)
	d.BigornaAbre.priority, d.BigornaDoCeu.priority, d.BigornaDoCeu.fps = Enum.AnimationPriority.Action2, Enum.AnimationPriority.Action2, 60
	for _, name in { "DashFrente", "DashFrente2", "DashTras", "DashEsq", "DashDir", "Arranque", "Terremoto", "Mordaca", "Moinho" } do
		d[name .. "Martelo"] = duas(d[name], H.assenta)
	end
	-- Fogareu: a ponta fica onde foi enterrada e o corpo respira em volta dela; de vez em quando ele ajeita a pegada
	do
		local F = M.fogareu
		d.ParadoBrasa = {
			length = 6, loop = true, priority = Enum.AnimationPriority.Idle, ground = "follow",
			fn = function(t)
				local a = TAU * t / 6
				local b, w, late, slow = math.sin(2 * a), math.sin(a), math.sin(2 * a - 0.9), math.sin(a - 0.6)
				local shrug = if t > 4 and t < 4.7 then math.sin((t - 4) / 0.7 * math.pi) ^ 2 else 0
				local g = F.guarda
				local P = {
					torso = CFrame.new(-0.08 * w, 0, 0) * ori(g.torso.X - 2 * b + 3 * shrug, g.torso.Y + 3 * w, g.torso.Z - 1.6 * w + 2 * shrug),
					head = ori(1 + 1.6 * b, 7 * slow, 0.8 * w), ll = ori(g.ll.X - 1.4 * w, g.ll.Y, g.ll.Z), rl = ori(g.rl.X - 1.4 * w, g.rl.Y, g.rl.Z),
				}
				return F.planta(P, g.palm + V(0.03 * slow, 0.07 * late + 0.16 * shrug, 0.02 * slow), g.blade)
			end,
		}
		d.ArBrasa = {
			length = 0.8, loop = true, priority = Enum.AnimationPriority.Movement, ground = "clamp",
			fn = function(t)
				local b = math.sin(TAU * t / 0.8)
				local P = { torso = ori(-9, -16, 0), head = ori(-4, 0, 0), ll = ori(42 + 3 * b, 0, 0), rl = ori(-28 - 3 * b, 0, 0), liftL = V(0, 0.45, 0) }
				return haft(P, V(0.62, 0.3 + 0.05 * b, -1.15), P.torso:VectorToObjectSpace(round(128, 0.4)), P.torso:VectorToObjectSpace(UP), { mao = V(0, 0, -0.35), outra = V(0, 0, 0.6), corpo = { -1.9, 0.8 } })
			end,
		}
		local function resting(P, sink, side) -- deitado no ombro: quica um pouco depois de cada passo
			return F.leva(P, -0.05 * sink, ori(-2.2 * sink, 0, 1.6 * side))
		end
		d.AndarBrasa = freeVariant(FREE_WALK, { torsoYaw = 5, twist = 9, lean = -6, peso = 0.15, longa = resting })
		d.AndarBrasaEsq = freeVariant(FREE_WALK, { torsoYaw = 40, legYaw = 80, lean = -6, twist = 7, headYaw = 4, longa = resting })
		d.AndarBrasaDir = freeVariant(FREE_WALK, { torsoYaw = -36, legYaw = -80, lean = -6, twist = 7, headYaw = -6, longa = resting })
		local function scraping(yaw)
			return function(P, sink, side, arms)
				local turn = ori(0, -yaw * 0.3, 0) * ori(0, 5 * side, 0)
				return F.arrasta(P, V(1.55, -0.72 + 0.05 * sink, 0.4 + 0.1 * arms), P.torso.Rotation * (turn * V(0.34, -0.1, 0.94)), ori(0, 4 * side, 0) * V(-0.72, 0.69, 0))
			end
		end
		d.CorrerBrasa = freeVariant(FREE_RUN, { torsoYaw = -16, twist = 14, lean = -25, longa = scraping(0) })
		d.CorrerBrasaEsq = freeVariant(FREE_RUN, { torsoYaw = 50, legYaw = 84, lean = -20, headYaw = 12, twist = 10, longa = scraping(50) })
		d.CorrerBrasaDir = freeVariant(FREE_RUN, { torsoYaw = -55, legYaw = -84, lean = -20, headYaw = -12, twist = 10, longa = scraping(-55) })
		for i, cut in { { 0.24, 0.46 }, { 0.18, 0.42 }, { 0.17, 0.32 }, { 0.46, 0.64 } } do
			local def = action(F.golpes[i], cut[1], cut[2])
			def.priority, def.fps, def.attrs.Volta = Enum.AnimationPriority.Action2, 60, true
			d["BrasaGolpe" .. i] = def
		end
		d.DiaAbre, d.DiaEmChamas = action(F.abre), action(F.dia)
		d.DiaAbre.priority, d.DiaEmChamas.priority, d.DiaEmChamas.fps = Enum.AnimationPriority.Action2, Enum.AnimationPriority.Action2, 60
		for _, name in { "DashFrente", "DashFrente2", "DashTras", "DashEsq", "DashDir" } do
			d[name .. "Brasa"] = duas(d[name], F.segura)
		end
	end
	-- Tridente: em pe, apoiado no chao; de vez em quando a pessoa o ergue um palmo e bate o pe do cabo
	local T = M.tridente
	d.ParadoTridente = {
		length = 6, loop = true, priority = Enum.AnimationPriority.Idle, ground = "follow",
		fn = function(t)
			local a = TAU * t / 6
			local b, w, late, slow = math.sin(2 * a), math.sin(a), math.sin(2 * a - 0.9), math.sin(a - 0.6)
			local knock = if t > 4 and t < 4.62 then (if t < 4.42 then math.sin((t - 4) / 0.42 * math.pi / 2) ^ 2 else 1 - ((t - 4.42) / 0.2) ^ 2) else 0
			local g = T.guarda
			local P = {
				torso = CFrame.new(-0.07 * w, 0, 0) * ori(g.torso.X - 1.4 * b + 2 * knock, g.torso.Y + 3 * w, 1.5 - 1.4 * w),
				head = ori(1 + 1.2 * b, 8 * slow, 0.8 * w), ll = ori(g.ll.X - 1.2 * w, g.ll.Y, g.ll.Z), rl = ori(g.rl.X - 1.2 * w, g.rl.Y, g.rl.Z),
				la = ori(0, 0, g.la.Z - 1.5 * late) * ori(g.la.X + 2.5 * slow, 0, 0),
			}
			return T.planta(P, g.palm, g.blade + V(0.012 * slow, 0, 0.016 * late), 0.42 * knock)
		end,
	}
	d.ArTridente = {
		length = 0.8, loop = true, priority = Enum.AnimationPriority.Movement, ground = "clamp",
		fn = function(t)
			local b = math.sin(TAU * t / 0.8)
			local P = { torso = ori(-8, -14, 0), head = ori(-4, 0, 0), ll = ori(44 + 3 * b, 0, 0), rl = ori(-26 - 3 * b, 0, 0), liftL = V(0, 0.45, 0), la = ori(0, 0, -60 - 5 * b) * ori(16, 0, 0) }
			return T.leva(P, V(1.75, 0.5 + 0.05 * b, -0.7), P.torso:VectorToObjectSpace(V(0.22, 0.62, -0.75)), P.torso:VectorToObjectSpace(V(-1, 0, 0)))
		end,
	}
	-- andando, o pe do cabo sai do chao e o tridente se inclina para a frente a cada passo
	local function marching(P, sink, side)
		return T.planta(P, T.guarda.palm + V(0, 0, 0.1 * side), V(0.06, 1, -0.2 - 0.05 * sink), 0.5 - 0.09 * sink)
	end
	d.AndarTridente = freeVariant(FREE_WALK, { torsoYaw = -6, twist = 9, lean = -6, longa = marching })
	d.AndarTridenteEsq = freeVariant(FREE_WALK, { torsoYaw = 38, legYaw = 80, lean = -6, twist = 7, headYaw = 4, longa = marching })
	d.AndarTridenteDir = freeVariant(FREE_WALK, { torsoYaw = -38, legYaw = -80, lean = -6, twist = 7, headYaw = -6, longa = marching })
	local function leveled(P, sink, side, arms)
		local blade = ori(-2.5 * sink, 3 * side, 0) * V(0.1, 0.16, -0.98)
		return T.leva(P, V(1.5, -0.62 + 0.05 * sink, -0.25 - 0.16 * arms), P.torso:VectorToObjectSpace(blade), P.torso:VectorToObjectSpace(ori(0, 0, -28) * V(-1, 0, 0)))
	end
	d.CorrerTridente = freeVariant(FREE_RUN, { torsoYaw = -12, twist = 14, lean = -24, longa = leveled })
	d.CorrerTridenteEsq = freeVariant(FREE_RUN, { torsoYaw = 50, legYaw = 84, lean = -20, headYaw = 12, twist = 10, longa = leveled })
	d.CorrerTridenteDir = freeVariant(FREE_RUN, { torsoYaw = -55, legYaw = -84, lean = -20, headYaw = -12, twist = 10, longa = leveled })
	for i, cut in { { 0.18, 0.32 }, { 0.15, 0.4 }, { 0.17, 0.54 }, { 0.4, 0.56 } } do
		local def = action(T.golpes[i], cut[1], cut[2])
		def.priority, def.fps, def.attrs.Volta = Enum.AnimationPriority.Action2, 60, true
		d["TridenteGolpe" .. i] = def
	end
	d.RedemoinhoAbre, d.Redemoinho = action(T.abre), action(T.mar)
	d.RedemoinhoAbre.priority, d.Redemoinho.priority, d.Redemoinho.fps = Enum.AnimationPriority.Action2, Enum.AnimationPriority.Action2, 60
	for _, name in { "DashFrente", "DashFrente2", "DashTras", "DashEsq", "DashDir", "Helice", "Cravar" } do -- a helice e o arremesso sao de uma mao so
		local def = d[name]
		local copy = table.clone(def)
		copy.fn = function(t)
			local P = def.fn(t)
			local ba = P.ra:VectorToObjectSpace(P.blade)
			return T.leva(P, V(1, 0.5, 0) + P.ra * PALM, P.blade, (P.ra * CFrame.Angles(math.atan2(ba.Y, -ba.Z), 0, 0)).XVector)
		end
		d[name .. "Tridente"] = copy
	end
	for _, name in { "Perfurar", "MilAgulhas" } do
		d[name .. "Tridente"] = duas(d[name], function(P, grip, blade)
			local across = P.torso:VectorToObjectSpace(UP):Cross(blade)
			return haft(P, grip, blade, if across.Magnitude > 0.2 then across else V(-1, 0, 0), { mao = V(0, 0, 1.3), outra = V(0, 0, 0.1), corpo = { -3, 2.6 } })
		end)
	end
	-- o dash e as skills do machado com as duas maos na haste da foice
	for _, name in { "DashFrente", "DashFrente2", "DashTras", "DashEsq", "DashDir", "Arranque", "Terremoto", "Mordaca", "Moinho" } do
		d[name .. "Foice"] = duas(d[name], function(P, grip, blade, edge)
			-- a lamina e comprida: quanto mais a ponta olha para o chao, mais a haste levanta, e so a ponta enterra
			local up = P.torso:VectorToObjectSpace(UP)
			local axis, down, now = blade:Cross(up), math.clamp((edge:Dot(up) - 0.3) / 0.4, 0, 1), math.asin(math.clamp(blade:Dot(up), -1, 1))
			local want = math.rad(27) * down * down * (3 - 2 * down)
			if axis.Magnitude > 0.05 and down > 0 and now < want then
				local turn = CFrame.fromAxisAngle(axis.Unit, (want - now) * down)
				blade, edge = turn * blade, turn * edge
			end
			return scythe(P, grip - blade * 0.2, blade, -edge)
		end)
	end
	return d
end

-- Controles (Input Action System) em ReplicatedStorage.Inputs.PlayContext
-- PlayContext = luta, desligado enquanto a mochila esta aberta; MenuContext = o que vale sempre
local function buildInputs()
	local K = Enum.KeyCode
	local folder = ReplicatedStorage:FindFirstChild("Inputs") or Instance.new("Folder")
	folder.Name = "Inputs"
	for _, name in { "PlayContext", "MenuContext" } do
		local old = folder:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local context = Instance.new("InputContext")
	context.Name = "PlayContext"
	local function add(name, kind, bindings)
		local a = Instance.new("InputAction")
		a.Name, a.Type = name, kind
		for _, b in bindings do
			local binding = Instance.new("InputBinding")
			binding.Name, binding.KeyCode = b[1].Name, b[1]
			if b[2] then
				binding.Scale = b[2]
			end
			binding.Parent = a
		end
		a.Parent = context
	end
	local T = Enum.InputActionType
	add("Correr", T.Bool, { { K.LeftShift }, { K.ButtonL3 } })
	add("Dash", T.Bool, { { K.Q }, { K.ButtonB } })
	add("Atacar", T.Bool, { { K.MouseLeftButton }, { K.ButtonR2 } })
	-- a skill de cada tecla depende da arma (ver Armas)
	add("Skill1", T.Bool, { { K.Z }, { K.ButtonY } })
	add("Skill2", T.Bool, { { K.X }, { K.ButtonX } })
	add("Skill3", T.Bool, { { K.C }, { K.ButtonR1 } })
	add("Skill4", T.Bool, { { K.V }, { K.ButtonL1 } })
	add("Skill5", T.Bool, { { K.G }, { K.DPadUp } })
	for i, key in { K.One, K.Two, K.Three, K.Four, K.Five, K.Six } do
		add("Arma" .. i, T.Bool, { { key } })
	end
	add("ProximaArma", T.Bool, { { K.DPadRight } })
	add("Guardar", T.Bool, { { K.R }, { K.DPadDown } })
	add("SoltarMouse", T.Bool, { { K.LeftAlt } })
	add("CameraAnalogico", T.Direction2D, { { K.Thumbstick2 } })
	context.Parent = folder
	context = Instance.new("InputContext")
	context.Name = "MenuContext"
	add("Mochila", T.Bool, { { K.I }, { K.ButtonSelect } })
	add("Fechar", T.Bool, { { K.ButtonB } })
	context.Parent = folder
	folder.Parent = ReplicatedStorage
end

local function buildAnimations(only)
	local folder = ReplicatedStorage:FindFirstChild("Animacoes") or Instance.new("Folder")
	folder.Name = "Animacoes"
	if not only then
		folder:ClearAllChildren()
	end
	local lines = {}
	for name, def in M.definicoes() do
		if only and not string.match(name, only) then
			continue
		end
		local old = folder:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		missed = 0
		local ks, r = bake(name, def)
		ks.Parent = folder
		table.insert(lines, string.format("%s %.2fs pe %.3f..%.3f vel %s%s", name, def.length, r.low, r.high, tostring(ks:GetAttribute("Velocidade") and math.round(ks:GetAttribute("Velocidade") * 10) / 10), if missed > 0.02 then string.format(" mao a %.2f do cabo", missed) else ""))
	end
	folder.Parent = ReplicatedStorage
	table.sort(lines)
	return table.concat(lines, "\n")
end
-- so as animacoes, com o personagem que ja esta em StarterPlayer; `only` = padrao do nome ("Duas$")
function M.animacoes(only)
	readJoints(StarterPlayer.StarterCharacter)
	return buildAnimations(only)
end
function M.armas()
	buildWeapons(StarterPlayer.StarterCharacter)
end

function M.gerar()
	game:GetService("SoundService").DefaultListenerLocation = Enum.ListenerLocation.Camera -- sons em 3D
	buildInputs()
	local character = buildCharacter()
	readJoints(character)
	buildWeapons(character)
	buildArmors()
	buildFrost()
	buildMinions()
	M.inimigos()
	buildDummy()
	return buildAnimations()
end

return M
