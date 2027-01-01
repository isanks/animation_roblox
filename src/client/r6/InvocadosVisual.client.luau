--!strict
-- Anima os esqueletos do necromante e mostra seus efeitos: nascer, andar, atacar e se desfazer.
-- Quem decide o que eles fazem e o servidor (modulo Invocados), pelos atributos do modelo.
-- Destino: StarterPlayer.StarterPlayerScripts

local CollectionService = game:GetService("CollectionService")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ASSET_IDS: { [string]: string } = {} -- para publicar, como em Impactos
local animations = ReplicatedStorage:WaitForChild("Animacoes")
local VFX = ReplicatedStorage:WaitForChild("VFX")
local Ataques = require(VFX:WaitForChild("EfeitosArmas") :: ModuleScript) :: any
local Efeitos = require(VFX:WaitForChild("Efeitos") :: ModuleScript) :: any
local Sons = require(ReplicatedStorage:WaitForChild("Sons") :: ModuleScript) :: any

local ATTACKS: { [string]: { string } } = { Guerreiro = { "Golpe1", "Golpe2" }, Arqueiro = { "InvocadoTiro" }, Colosso = { "BonecoForte" } }

local cache: { [string]: Animation } = {}
local function load(animator: Animator, name: string): AnimationTrack
	local animation = cache[name]
	if not animation then
		animation = Instance.new("Animation")
		animation.Name = name
		animation.AnimationId = ASSET_IDS[name] or KeyframeSequenceProvider:RegisterKeyframeSequence(animations:WaitForChild(name) :: KeyframeSequence)
		cache[name] = animation
	end
	return animator:LoadAnimation(animation)
end

local function watch(model: Instance)
	if not model:IsA("Model") or not model:IsDescendantOf(workspace) then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	local humanoid = model:WaitForChild("Humanoid", 5) :: Humanoid?
	local kind = model:GetAttribute("Tipo") :: string
	if not root or not humanoid or not ATTACKS[kind] then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local scale = model:GetScale()
	local idle, walk, rise = load(animator, "ParadoLivre"), load(animator, "BonecoAndar"), load(animator, "InvocadoSurgir")
	local attacks = {}
	for i, name in ATTACKS[kind] do
		attacks[i] = load(animator, name)
	end
	local pace = ((animations:FindFirstChild("BonecoAndar") :: Instance):GetAttribute("Velocidade") :: number?) or 8
	idle:Play(0)
	rise:Play(0)
	Ataques.surgir(root, scale)
	Sons.tocar("invocar", root)

	local connections: { RBXScriptConnection } = {}
	table.insert(connections, RunService.PreRender:Connect(function()
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		if speed > 1 and not root.Anchored then
			if not walk.IsPlaying then
				walk:Play(0.15)
			end
			walk:AdjustSpeed(speed / pace / scale)
		elseif walk.IsPlaying then
			walk:Stop(0.15)
		end
	end))
	table.insert(connections, model:GetAttributeChangedSignal("Ataque"):Connect(function()
		local count = model:GetAttribute("Ataque") :: number
		attacks[count % #attacks + 1]:Play(0.05)
		if kind == "Guerreiro" then
			task.wait(0.08)
			Efeitos.corte(root, count % 2 + 1)
			Sons.tocar("corte", root)
		elseif kind == "Arqueiro" then
			task.wait(0.42)
			if root.Parent and not model:GetAttribute("Fim") then
				Ataques.orbe(root, "alma", 0.6)
				Sons.tocar("orbe", root)
			end
		else
			task.wait(0.58)
			if root.Parent and not model:GetAttribute("Fim") then
				local at = root.CFrame * Vector3.new(0, -3 * scale + 0.1, -5)
				Ataques.pancada(at, 8, "alma")
				Sons.tocar("terremoto", at)
			end
		end
	end))
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		for _, connection in connections do
			connection:Disconnect()
		end
		if model.Parent then
			Ataques.desfazer(model, root.Position, scale)
			Sons.tocar("desfazer", root)
		end
	end
	table.insert(connections, model:GetAttributeChangedSignal("Fim"):Connect(finish))
	table.insert(connections, model.Destroying:Connect(finish))
end

CollectionService:GetInstanceAddedSignal("Invocado"):Connect(watch)
for _, model in CollectionService:GetTagged("Invocado") do
	task.spawn(watch, model)
end
