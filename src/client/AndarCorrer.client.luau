--!strict
-- Andar e correr (Shift) com as animacoes de ReplicatedStorage.Animacoes.
-- Destino: StarterPlayer.StarterCharacterScripts
-- PROTOTIPO: RegisterKeyframeSequence so funciona dentro do Studio. Para publicar,
-- envie as animacoes ao Roblox e preencha ASSET_IDS.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local WALK_SPEED = 6
local RUN_SPEED = 16
-- Velocidade (studs/s) em que o pe nao desliza com a animacao em 1x.
local NATURAL_SPEED = { Andar = 3.3, Correr = 15.8 }
local ASSET_IDS: { [string]: string } = { Andar = "", Correr = "" }
local FADE = 0.18

local character = script.Parent :: Model
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local animator = humanoid:WaitForChild("Animator") :: Animator
local folder = ReplicatedStorage:WaitForChild("Animacoes")

if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
	warn("AndarCorrer: o personagem precisa ser R15")
	return
end

local function loadTrack(name: string): AnimationTrack
	local animation = Instance.new("Animation")
	animation.Name = name
	if ASSET_IDS[name] ~= "" then
		animation.AnimationId = ASSET_IDS[name]
	else
		local sequence = folder:WaitForChild(name) :: KeyframeSequence
		animation.AnimationId = KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)
	end
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Movement
	track.Looped = true
	return track
end

local tracks: { [string]: AnimationTrack } = { Andar = loadTrack("Andar"), Correr = loadTrack("Correr") }
local current: string? = nil

local function play(name: string?, speed: number)
	if current ~= name then
		if current then
			tracks[current]:Stop(FADE)
		end
		if name then
			tracks[name]:Play(FADE)
		end
		current = name
	end
	if name then
		tracks[name]:AdjustSpeed(speed / NATURAL_SPEED[name])
	end
end

humanoid.Running:Connect(function(speed: number)
	if speed < 0.5 then
		play(nil, 0)
	elseif speed > (WALK_SPEED + RUN_SPEED) / 2 then
		play("Correr", speed)
	else
		play("Andar", speed)
	end
end)

humanoid.StateChanged:Connect(function(_old, new)
	if new ~= Enum.HumanoidStateType.Running and new ~= Enum.HumanoidStateType.RunningNoPhysics then
		play(nil, 0)
	end
end)

local function updateSpeed()
	local running = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	humanoid.WalkSpeed = if running then RUN_SPEED else WALK_SPEED
end

local began = UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		updateSpeed()
	end
end)
local ended = UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		updateSpeed()
	end
end)

script.Destroying:Connect(function()
	began:Disconnect()
	ended:Disconnect()
end)

updateSpeed()
