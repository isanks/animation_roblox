--!strict
-- Camera sobre o ombro: mouse travado, corpo virado para a mira (com a arma guardada, para onde anda), balanco com os passos,
-- inclinacao ao andar de lado e campo de visao maior ao correr e no dash.
-- Destino: StarterPlayer.StarterCharacterScripts. Alt esquerdo solta/prende o mouse.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local OFFSET = Vector3.new(2.1, 1.9, 0) -- direita e altura em relacao ao centro do corpo
local DISTANCE = 8.5
local MOUSE_SENSITIVITY = 0.0032
local STICK_SPEED = 2.6
local PITCH_MIN, PITCH_MAX = math.rad(-65), math.rad(55)
local FOV_WALK, FOV_RUN, FOV_DASH = 70, 82, 96
-- Skills: a camera fecha na carga e abre no disparo. Eclipse sai para o lado, para o feixe nao ficar
-- atras do corpo; Vortice sobe e recua, para o redemoinho caber na tela.
local FOV_CHARGE, FOV_RELEASE = 62, 80
type Framing = { carga: number, lugar: Vector3, giro: number, inclina: number }
local FRAMINGS: { [string]: Framing } = {
	Eclipse = { carga = 0.8, lugar = Vector3.new(8, -0.6, 0.5), giro = math.rad(33), inclina = 0 },
	Vortice = { carga = 0.6, lugar = Vector3.new(-1.6, 6.5, 9), giro = 0, inclina = math.rad(-12) },
	Moinho = { carga = 1.35, lugar = Vector3.new(-0.6, 2.4, 4.5), giro = 0, inclina = math.rad(-8) },
	RodaDeFacas = { carga = 0.5, lugar = Vector3.new(-0.8, 3.4, 6), giro = 0, inclina = math.rad(-9) },
	DancaDasSombras = { carga = 1.35, lugar = Vector3.new(3.4, 2, 3.5), giro = math.rad(16), inclina = math.rad(-6) },
	SoproBranco = { carga = 0.55, lugar = Vector3.new(1.4, 1.6, 2.4), giro = math.rad(6), inclina = math.rad(-4) },
	LuaBranca = { carga = 0.6, lugar = Vector3.new(-1.6, 7.5, 11), giro = 0, inclina = math.rad(-13) },
	DragaoDeNeve = { carga = 2.5, lugar = Vector3.new(8.5, 2.2, 10), giro = math.rad(24), inclina = math.rad(7) },
	Saturno = { carga = 0.9, lugar = Vector3.new(4.4, 3, 6), giro = math.rad(13), inclina = math.rad(2) },
	Supernova = { carga = 1.1, lugar = Vector3.new(-1.6, 5.5, 14), giro = 0, inclina = math.rad(2) },
	Sagitario = { carga = 1.6, lugar = Vector3.new(2.6, 3.4, 7), giro = math.rad(8), inclina = math.rad(-3) },
	Ciranda = { carga = 1.85, lugar = Vector3.new(-1.6, 5.5, 14), giro = 0, inclina = math.rad(2) },
	Mangual = { carga = 1.75, lugar = Vector3.new(3, 4.4, 10), giro = math.rad(7), inclina = math.rad(-1) },
	Tubarao = { carga = 1.75, lugar = Vector3.new(3.4, 3.6, 9), giro = math.rad(8), inclina = math.rad(2) },
	Ribombo = { carga = 0.95, lugar = Vector3.new(4.6, 3.4, 4.5), giro = math.rad(14), inclina = math.rad(-5) },
	ParaRaios = { carga = 0.95, lugar = Vector3.new(-1.6, 7, 14), giro = 0, inclina = math.rad(-4) },
	Rufar = { carga = 1.3, lugar = Vector3.new(2.6, 3, 6.5), giro = math.rad(9), inclina = math.rad(-4) },
	Rastilho = { carga = 1, lugar = Vector3.new(5, 3.2, 5.5), giro = math.rad(15), inclina = math.rad(-4) },
	Fogueira = { carga = 1.05, lugar = Vector3.new(-1.6, 7.5, 14.5), giro = 0, inclina = math.rad(-5) },
	Girandola = { carga = 1.45, lugar = Vector3.new(2.8, 3.4, 7.5), giro = math.rad(9), inclina = math.rad(-4) },
	Crescente = { carga = 1.2, lugar = Vector3.new(5, 2.4, 4.5), giro = math.rad(16), inclina = math.rad(-3) },
	LuaNova = { carga = 0.9, lugar = Vector3.new(-1.6, 7.5, 13), giro = 0, inclina = math.rad(-9) },
	QuatroFases = { carga = 1.36, lugar = Vector3.new(2.4, 2.6, 5.5), giro = math.rad(9), inclina = math.rad(-4) },
	LinhaDeCorte = { carga = 1, lugar = Vector3.new(6, 2, 4.5), giro = math.rad(20), inclina = math.rad(-1) },
	PontoCruz = { carga = 0.72, lugar = Vector3.new(-1.6, 7, 12), giro = 0, inclina = math.rad(-9) },
	Retalhos = { carga = 1.12, lugar = Vector3.new(2.2, 2.2, 4.2), giro = math.rad(9), inclina = math.rad(-5) },
	Veredito = { carga = 0.62, lugar = Vector3.new(6.5, 1.4, 5.5), giro = math.rad(23), inclina = math.rad(2) },
	Tribunal = { carga = 0.6, lugar = Vector3.new(-1.6, 7, 14), giro = 0, inclina = math.rad(-6) },
	PenaTripla = { carga = 1.36, lugar = Vector3.new(2.4, 2.4, 5), giro = math.rad(9), inclina = math.rad(-5) },
	Laminas = { carga = 0.28, lugar = Vector3.new(1.6, 1.8, 2.6), giro = math.rad(8), inclina = math.rad(-5) },
}
local NO_FRAMING: Framing = { carga = 0, lugar = Vector3.zero, giro = 0, inclina = 0 } -- skill com cena propria
local SIDE_TILT = math.rad(3)
local TURN_RATE = 11 -- quao rapido o corpo vira para onde anda, de maos livres
local BANK, BANK_MAX = 0.02, math.rad(11) -- o corpo deita na curva
local STEP_NAME = "CameraOmbro"

local character = script.Parent :: Model
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local Cena = require(script.Parent:WaitForChild("Cena") :: ModuleScript) :: any
local context = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("PlayContext")
local stickAction = context:WaitForChild("CameraAnalogico") :: InputAction
local freeAction = context:WaitForChild("SoltarMouse") :: InputAction

local _, startYaw = root.CFrame:ToOrientation()
local yaw, pitch = startYaw, math.rad(-20)
local body, bank = startYaw, 0 -- para onde o corpo olha e quanto deita
local focus = root.Position
local fov, tilt, bob, kick = FOV_WALK, 0, 0, 0
local cinema = 0
local seenSlash, seenHit, shake = 0, 0, 0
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
-- os esqueletos do necromante andam em volta do jogador: nao empurram a camera
rayParams.FilterDescendantsInstances = { character, workspace:WaitForChild("Invocados") }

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
	local held = locked and not Players.LocalPlayer:GetAttribute("MenuAberto") -- a mochila precisa do mouse solto
	UserInputService.MouseBehavior = if held then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default

	local mouse = UserInputService:GetMouseDelta() -- pixels neste quadro
	local watching = Cena.ativa() -- durante a cena o corpo so encara o alvo
	local heading = Cena.rumo()
	if heading then
		yaw += ((heading - yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-14 * dt))
	end
	if held and not watching then
		yaw -= mouse.X * MOUSE_SENSITIVITY
		pitch -= mouse.Y * MOUSE_SENSITIVITY
	end
	local stick = stickAction:GetState() :: Vector2
	if stick.Magnitude > 0.12 and not watching then
		yaw -= stick.X * STICK_SPEED * dt
		pitch += stick.Y * STICK_SPEED * dt
	end
	pitch = math.clamp(pitch, PITCH_MIN, PITCH_MAX)
	character:SetAttribute("Rumo", yaw)
	local turn = 0
	if character:GetAttribute("MaosLivres") and not watching then
		local move = humanoid.MoveDirection
		if move.Magnitude > 0.1 then
			local gap = (math.atan2(-move.X, -move.Z) - body + math.pi) % (2 * math.pi) - math.pi
			turn = gap * (1 - math.exp(-TURN_RATE * dt))
			body += turn
		end
	else
		body = yaw
	end
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	bank = approach(bank, math.clamp(turn / math.max(dt, 0.001) * speed * BANK, -BANK_MAX, BANK_MAX), 9, dt)
	align.CFrame = CFrame.Angles(0, body, 0) * CFrame.Angles(0, 0, bank)

	-- segue com um leve atraso
	focus = focus:Lerp(root.Position, 1 - math.exp(-16 * dt))

	local now = os.clock()
	local stepAmount = attribute("Passo")
	local dashAge = now - ((character:GetAttribute("Dash") :: number?) or -10)
	local targetFov = if dashAge < 0.2 then FOV_DASH elseif stepAmount >= 1 then FOV_RUN else FOV_WALK
	local fovRate = if dashAge < 0.2 then 22 else 7
	local releaseAge = now - ((character:GetAttribute("SoltaEm") :: number?) or -10)
	local chargeAge = now - ((character:GetAttribute("CargaEm") :: number?) or -10)
	local framing = FRAMINGS[(character:GetAttribute("Skill") :: string?) or "Eclipse"] or NO_FRAMING
	local inSkill = chargeAge < framing.carga or releaseAge < 0.8
	cinema = approach(cinema, if inSkill then 1 else 0, if inSkill then 6 else 4, dt)
	if releaseAge < 0.3 then
		targetFov, fovRate = FOV_RELEASE, 26
	elseif chargeAge < framing.carga then
		targetFov, fovRate = FOV_CHARGE, 4
	end
	fov = approach(fov, targetFov, fovRate, dt)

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

	-- tremor quando o golpe acerta (atributos postos por Impactos)
	local hitAt = attribute("TremorEm")
	if hitAt ~= seenHit then
		seenHit = hitAt
		shake = attribute("Tremor")
	end
	shake = approach(shake, 0, 9, dt)
	local shakeX = math.rad(1.6) * shake * math.noise(now * 24, 1.3)
	local shakeY = math.rad(1.6) * shake * math.noise(now * 24, 7.7)

	local rotation = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local pivot = focus + Vector3.new(0, OFFSET.Y, 0)
	local goal = pivot + rotation:VectorToWorldSpace(Vector3.new(OFFSET.X, 0, DISTANCE) + bobOffset + framing.lugar * cinema)
	local hit = workspace:Spherecast(pivot, 0.4, goal - pivot, rayParams)
	if hit then
		goal = pivot + (goal - pivot).Unit * hit.Distance
	end

	local shaken = CFrame.Angles(shakeX, shakeY, 0)
	local normal = CFrame.new(goal)
		* CFrame.Angles(0, framing.giro * cinema, 0)
		* rotation
		* CFrame.Angles(framing.inclina * cinema, 0, 0)
		* CFrame.Angles(math.rad(-0.5) * math.abs(kick), math.rad(0.5) * kick, tilt + bobRoll + math.rad(0.9) * kick)
		* shaken
	local ignore: { Instance } = { character }
	if watching then
		for _, model in CollectionService:GetTagged("Alvo") do
			table.insert(ignore, model)
		end
	end
	camera.CFrame, camera.FieldOfView = Cena.enquadrar(normal, fov, shaken, ignore)
	camera.Focus = CFrame.new(pivot)
end

RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, step)
local freeConnection = freeAction.Pressed:Connect(function()
	locked = not locked
end)

local function cleanup()
	RunService:UnbindFromRenderStep(STEP_NAME)
	Cena.parar()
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
