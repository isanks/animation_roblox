--!strict
-- Camera sobre o ombro: mouse travado, corpo virado para a mira, balanco com os passos,
-- inclinacao ao andar de lado e campo de visao maior ao correr e no dash.
-- Destino: StarterPlayer.StarterCharacterScripts. Alt esquerdo solta/prende o mouse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local OFFSET = Vector3.new(2.1, 1.9, 0) -- direita e altura em relacao ao centro do corpo
local DISTANCE = 8.5
local MOUSE_SENSITIVITY = 0.0032
local STICK_SPEED = 2.6
local PITCH_MIN, PITCH_MAX = math.rad(-65), math.rad(55)
local FOV_WALK, FOV_RUN, FOV_DASH = 70, 82, 96
local SIDE_TILT = math.rad(3)
local STEP_NAME = "CameraOmbro"

local character = script.Parent :: Model
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local context = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("PlayContext")
local stickAction = context:WaitForChild("CameraAnalogico") :: InputAction
local freeAction = context:WaitForChild("SoltarMouse") :: InputAction

local _, startYaw = root.CFrame:ToOrientation()
local yaw, pitch = startYaw, math.rad(-20)
local focus = root.Position
local fov, tilt, bob, kick = FOV_WALK, 0, 0, 0
local seenSlash = 0
local locked = true

humanoid.AutoRotate = false
local align = Instance.new("AlignOrientation")
align.Mode = Enum.OrientationAlignmentMode.OneAttachment
align.Attachment0 = root:WaitForChild("RootAttachment") :: Attachment
align.MaxTorque = 1e6
align.Responsiveness = 45
align.Parent = root

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { character }

local function approach(current: number, target: number, rate: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-rate * dt))
end

local function attribute(name: string): number
	return (character:GetAttribute(name) :: number?) or 0
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	if not camera or humanoid.Health <= 0 then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	UserInputService.MouseBehavior = if locked then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default

	if locked then
		local mouse = UserInputService:GetMouseDelta() -- pixels neste quadro
		yaw -= mouse.X * MOUSE_SENSITIVITY
		pitch -= mouse.Y * MOUSE_SENSITIVITY
	end
	local stick = stickAction:GetState() :: Vector2
	if stick.Magnitude > 0.12 then
		yaw -= stick.X * STICK_SPEED * dt
		pitch += stick.Y * STICK_SPEED * dt
	end
	pitch = math.clamp(pitch, PITCH_MIN, PITCH_MAX)
	align.CFrame = CFrame.Angles(0, yaw, 0)

	-- segue com um leve atraso
	focus = focus:Lerp(root.Position, 1 - math.exp(-16 * dt))

	local now = os.clock()
	local stepAmount = attribute("Passo")
	local dashAge = now - ((character:GetAttribute("Dash") :: number?) or -10)
	local targetFov = if dashAge < 0.2 then FOV_DASH elseif stepAmount >= 1 then FOV_RUN else FOV_WALK
	fov = approach(fov, targetFov, if dashAge < 0.2 then 22 else 7, dt)

	local velocity = CFrame.Angles(0, yaw, 0):VectorToObjectSpace(root.AssemblyLinearVelocity)
	tilt = approach(tilt, -math.clamp(velocity.X / 20, -1.6, 1.6) * SIDE_TILT, 8, dt)
	bob = approach(bob, stepAmount, 8, dt)
	local phase = attribute("Fase") * 2 * math.pi
	local bobOffset = Vector3.new(0.1 * math.sin(phase), 0.13 * math.cos(2 * phase), 0) * bob
	local bobRoll = math.rad(0.9) * math.sin(phase) * bob

	-- tranco no golpe, alternando o lado do corte
	local slashAt = attribute("GolpeEm")
	if slashAt ~= seenSlash then
		seenSlash = slashAt
		local index = attribute("Golpe")
		kick = if index == 4 then 2.2 elseif index % 2 == 0 then -1 else 1
	end
	kick = approach(kick, 0, 11, dt)

	local rotation = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local pivot = focus + Vector3.new(0, OFFSET.Y, 0)
	local goal = pivot + rotation:VectorToWorldSpace(Vector3.new(OFFSET.X, 0, DISTANCE) + bobOffset)
	local hit = workspace:Spherecast(pivot, 0.4, goal - pivot, rayParams)
	if hit then
		goal = pivot + (goal - pivot).Unit * hit.Distance
	end

	camera.CFrame = CFrame.new(goal)
		* rotation
		* CFrame.Angles(math.rad(-0.5) * math.abs(kick), math.rad(0.5) * kick, tilt + bobRoll + math.rad(0.9) * kick)
	camera.Focus = CFrame.new(pivot)
	camera.FieldOfView = fov
end

RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, step)
local freeConnection = freeAction.Pressed:Connect(function()
	locked = not locked
end)

local function cleanup()
	RunService:UnbindFromRenderStep(STEP_NAME)
	freeConnection:Disconnect()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = FOV_WALK
	end
end

humanoid.Died:Once(cleanup)
script.Destroying:Connect(cleanup)
