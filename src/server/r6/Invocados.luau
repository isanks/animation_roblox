--!strict
-- Esqueletos do cajado de necromante: nascem do chao, seguem o dono, atacam os alvos por perto e se desfazem.
-- Combate chama iniciar() uma vez e invocar() em cada skill. Os clientes animam pelos atributos Tipo, Ataque
-- (muda a cada golpe) e Fim; ver Invocados.client. Modelos: ReplicatedStorage.InvocadosModelos (GeradorR6).
-- Destino: ServerScriptService

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Invocados = {}

-- tempo = segundos de vida; acerto = do comeco do ataque ate o dano; raio = pega todos em volta do ponto do golpe;
-- tiro = velocidade do projetil (igual a do orbe em EfeitosArmas). Os outros campos do golpe: ver Combate.
local KINDS: { [string]: any } = {
	Guerreiro = { tempo = 18, velocidade = 15, alcance = 6, acerto = 0.34, intervalo = 1.6, altura = 3, golpe = 19, dano = 10, empurrao = 8, duracao = 0.1, subida = 0, pausa = 0.03, reacao = 1 },
	Arqueiro = { tempo = 18, velocidade = 14, alcance = 28, acerto = 0.45, intervalo = 1.7, altura = 3, tiro = 75, golpe = 19, dano = 6, empurrao = 8, duracao = 0.1, subida = 0, pausa = 0.03, reacao = 3 },
	-- guarda = fica entre o dono e o alvo, e o dono leva metade do dano; segura = prende o alvo por esse tempo; explode = some no golpe
	Escudeiro = { tempo = 20, velocidade = 18, alcance = 6, acerto = 0.22, intervalo = 1.5, altura = 3, guarda = true, golpe = 20, dano = 8, empurrao = 46, duracao = 0.25, subida = 0, pausa = 0.06, reacao = 3 },
	Cao = { tempo = 18, velocidade = 27, alcance = 8, acerto = 0.28, intervalo = 1.5, altura = 1.95, segura = 0.9, golpe = 19, dano = 9, empurrao = 0, duracao = 0.1, subida = 0, pausa = 0.05, reacao = 1 },
	Explosivo = { tempo = 18, velocidade = 21, alcance = 5, acerto = 0.5, intervalo = 9, altura = 3, raio = 10, explode = true, golpe = 20, dano = 26, empurrao = 30, duracao = 0.5, subida = 44, pausa = 0.1, reacao = 4 },
	Colosso = { tempo = 16, velocidade = 12, alcance = 8, acerto = 0.62, intervalo = 2.1, altura = 5.1, raio = 8, golpe = 20, dano = 24, empurrao = 34, duracao = 0.25, subida = 0, pausa = 0.1, reacao = 3 },
}
local SIGHT, LEASH = 65, 85 -- distancia do dono ate o alvo; longe demais do dono = volta para perto dele
local RISE, CRUMBLE = 0.7, 1.2
local GROUP = "Invocado"

local api: any
local folder = Instance.new("Folder")
folder.Name = "Invocados"
folder.Parent = workspace

local alive: { [Model]: { dono: Player, tipo: string } } = {}

function Invocados.iniciar(given: any)
	api = given
	PhysicsService:RegisterCollisionGroup(GROUP)
	for _, other in { "Personagem", "AlvoCaido", GROUP } do
		PhysicsService:CollisionGroupSetCollidable(GROUP, other, false)
	end
end

local function crumble(model: Model)
	if not alive[model] then
		return
	end
	alive[model] = nil
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = true
	end
	model:SetAttribute("Fim", true)
	task.delay(CRUMBLE, model.Destroy, model)
end

-- Ha um Escudeiro do jogador por perto? Combate corta o dano pela metade.
function Invocados.guardado(player: Player): boolean
	local owner = api.living(player)
	for model, info in alive do
		if owner and info.dono == player and info.tipo == "Escudeiro" and (model:GetPivot().Position - owner.Position).Magnitude < 14 then
			return true
		end
	end
	return false
end

-- Alvo vivo mais perto do esqueleto, entre os que estao perto do dono.
local function findTarget(from: Vector3, owner: Vector3): any
	local best, nearest = nil, math.huge
	for _, target in api.targets do
		local gap = (target.root.Position - from).Magnitude
		if gap < nearest and (target.root.Position - owner).Magnitude < SIGHT and not target.model:GetAttribute("Derrotado") and not target.model:GetAttribute("Preso") then
			best, nearest = target, gap
		end
	end
	return best
end

local function live(model: Model, player: Player, kind: any, slot: Vector3)
	local humanoid, root = model:FindFirstChildOfClass("Humanoid") :: Humanoid, model:FindFirstChild("HumanoidRootPart") :: BasePart
	local finish, nextAttack = os.clock() + kind.tempo, os.clock() + 0.3 + math.random() * (if kind.explode then 1.8 else 0.4)
	while alive[model] and os.clock() < finish do
		local owner = api.living(player)
		if not owner then
			break
		end
		local target = if (root.Position - owner.Position).Magnitude < LEASH then findTarget(root.Position, owner.Position) else nil
		if not target then
			local spot = (owner.CFrame * CFrame.new(slot)).Position
			if (spot - root.Position).Magnitude > 90 then
				root.CFrame = CFrame.new(spot + Vector3.new(0, kind.altura - 3, 0))
			elseif api.flat(spot - root.Position).Magnitude > 2.5 then
				humanoid:MoveTo(spot)
			else
				humanoid:Move(Vector3.zero)
			end
		else
			local offset = api.flat(target.root.Position - root.Position)
			if offset.Magnitude > kind.alcance and kind.guarda then
				local line = api.flat(target.root.Position - owner.Position)
				local spot = if line.Magnitude > 1 then owner.Position + line.Unit * math.min(5.5, line.Magnitude) else owner.Position
				if api.flat(spot - root.Position).Magnitude > 1.5 then
					humanoid:MoveTo(spot)
				else
					humanoid:Move(Vector3.zero)
					root.CFrame = CFrame.lookAt(root.Position, root.Position + offset)
				end
			elseif offset.Magnitude > kind.alcance then
				humanoid:MoveTo(target.root.Position - offset.Unit * (kind.alcance - 1))
			else
				humanoid:Move(Vector3.zero)
				if offset.Magnitude > 0.5 then
					root.CFrame = CFrame.lookAt(root.Position, root.Position + offset)
				end
				-- esperam quem esta caido levantar
				if os.clock() >= nextAttack and os.clock() >= target.downUntil then
					nextAttack = os.clock() + kind.intervalo
					model:SetAttribute("Ataque", (model:GetAttribute("Ataque") or 0) + 1)
					if kind.segura and offset.Magnitude > 4 then -- bote
						root.AssemblyLinearVelocity = offset.Unit * (offset.Magnitude - 2.5) * 3.2 + Vector3.new(0, 24, 0)
					end
					-- acompanha o alvo enquanto arma o golpe
					local start, wind = os.clock(), kind.acerto + (if kind.tiro then offset.Magnitude / kind.tiro else 0)
					while os.clock() - start < wind do
						task.wait()
						if not alive[model] then
							return
						end
						local to = api.flat(target.root.Position - root.Position)
						if to.Magnitude > 0.5 then
							root.CFrame = CFrame.lookAt(root.Position, root.Position + to)
						end
					end
					local look = api.flat(root.CFrame.LookVector).Unit
					if kind.raio then
						for _, hit in api.targetsIn(root.CFrame * CFrame.new(0, 0, if kind.explode then 0 else -kind.raio / 2), Vector3.new(kind.raio * 1.5, 12, kind.raio * 1.5)) do
							api.strike(player, look, hit, kind)
						end
					elseif kind.tiro or api.flat(target.root.Position - root.Position).Magnitude < kind.alcance + 4 then
						api.strike(player, look, target, kind)
						if kind.segura then
							target.stunUntil = math.max(target.stunUntil, os.clock() + kind.segura)
						end
					end
					if kind.explode then
						break
					end
				end
			end
		end
		task.wait(0.1)
	end
	crumble(model)
end

-- list = tipos a invocar. O grupo anterior se desfaz (o colosso conta separado): nunca passa de um de cada.
function Invocados.invocar(player: Player, list: { string })
	local owner = api.living(player)
	if not owner then
		return
	end
	for model, info in table.clone(alive) do
		if info.dono == player and (info.tipo == "Colosso") == (list[1] == "Colosso") then
			crumble(model)
		end
	end
	local look = api.flat(owner.CFrame.LookVector).Unit
	local from = CFrame.lookAt(owner.Position, owner.Position + look)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, api.bodies()
	for i, name in list do
		local kind = KINDS[name]
		local side = if #list == 1 then 0 else (i - (#list + 1) / 2) * 5
		-- ao lado do dono, para nao tapar a camera
		local slot = if name == "Colosso" then Vector3.new(11, 0, -2) elseif name == "Arqueiro" then Vector3.new(-9.5, 0, 1) elseif name == "Escudeiro" then Vector3.new(-4.5, 0, -4) else Vector3.new(side * 1.2, 0, -1)
		local spot = (from * CFrame.new(side, 0, -6)).Position
		local ground = workspace:Raycast(spot + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), params)
		local standing = CFrame.new(spot.X, (if ground then ground.Position.Y else owner.Position.Y - 3) + kind.altura, spot.Z) * from.Rotation
		local model = (ReplicatedStorage:WaitForChild("InvocadosModelos"):FindFirstChild(name) :: Model):Clone()
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CollisionGroup = GROUP
			end
		end
		local root, humanoid = model:FindFirstChild("HumanoidRootPart") :: BasePart, model:FindFirstChildOfClass("Humanoid") :: Humanoid
		humanoid.WalkSpeed = kind.velocidade
		humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) -- senao nasce tropecando e nao anda
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		model:SetAttribute("Tipo", name)
		model:SetAttribute("Altura", kind.altura)
		root.Anchored = true
		model:PivotTo(standing * CFrame.new(0, -kind.altura * 2, 0))
		model.Parent = folder
		CollectionService:AddTag(model, "Invocado")
		alive[model] = { dono = player, tipo = name }
		TweenService:Create(root, TweenInfo.new(RISE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = standing }):Play()
		task.delay(RISE + 0.1, function()
			if alive[model] then
				root.Anchored = false
				root:SetNetworkOwner(nil)
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
				live(model, player, kind, slot)
			end
		end)
	end
end

Players.PlayerRemoving:Connect(function(player)
	for model, info in table.clone(alive) do
		if info.dono == player then
			crumble(model)
		end
	end
end)

return Invocados
