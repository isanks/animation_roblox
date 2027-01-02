--!strict
-- Molejo: a inercia do corpo dos jogadores. A animacao da a pose; aqui o tronco se joga ao arrancar, recua ao frear, chega
-- atrasado na curva e afunda ao cair no chao, e os bracos soltos ficam para tras e balancam ate parar.
-- So mexe no Transform das juntas, depois do Animator: nenhuma animacao muda, e golpes e skills quase nao sentem.
-- Destino: StarterPlayer.StarterPlayerScripts

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local HIPS = Vector3.new(0, -1, 0) -- o tronco gira por aqui, para os pes nao sairem do lugar
local FAR = 120
-- mola: quao rapido responde (w) e quanto balanca antes de parar (z; 1 = nao passa do ponto)
local PITCH, ROLL, YAW, ARMS, FLARE, SINK = { w = 12, z = 0.5 }, { w = 11, z = 0.5 }, { w = 13, z = 0.55 }, { w = 9, z = 0.34 }, { w = 10, z = 0.4 }, { w = 15, z = 0.45 }
-- animacoes que so seguram a arma: nao contam como golpe
local CARRY = { "^Porte", "^Sacar", "^Guardar" }

type Spring = { x: number, v: number }
type Joint = { motor: Motor6D, turn: CFrame, base: CFrame, last: CFrame? }
type Body = {
	model: Model, root: BasePart, animator: Animator, humanoid: Humanoid, joints: { [string]: Joint }, slow: Vector3, yaw: number, fall: number, air: boolean,
	pitch: Spring, roll: Spring, turn: Spring, arms: Spring, flare: Spring, sink: Spring, power: number, goal: number, look: number,
}
local bodies: { [Model]: Body } = {}

local function spring(s: Spring, goal: number, kind: { w: number, z: number }, dt: number)
	s.v += ((goal - s.x) * kind.w * kind.w - 2 * kind.z * kind.w * s.v) * dt
	s.x += s.v * dt
end
local function new(): Spring
	return { x = 0, v = 0 }
end

local function adopt(model: Model)
	local root = model:WaitForChild("HumanoidRootPart", 10)
	local humanoid = model:WaitForChild("Humanoid", 10)
	local animator = humanoid and humanoid:WaitForChild("Animator", 10)
	if not root or not root:IsA("BasePart") or not humanoid or not humanoid:IsA("Humanoid") or not animator or not animator:IsA("Animator") or bodies[model] then
		return
	end
	local joints: { [string]: Joint } = {}
	for _ = 1, 50 do
		for _, d in model:GetDescendants() do
			if d:IsA("Motor6D") and d.Part1 and not joints[d.Part1.Name] then
				joints[d.Part1.Name] = { motor = d, turn = d.C0.Rotation, base = CFrame.identity, last = nil }
			end
		end
		if joints.Torso and joints.Head and joints["Left Arm"] and joints["Right Arm"] and joints["Left Leg"] and joints["Right Leg"] then
			break
		end
		task.wait(0.1)
	end
	if not joints.Torso or not model.Parent then
		return
	end
	local _, yaw = root.CFrame:ToOrientation()
	bodies[model] = {
		model = model, root = root, animator = animator, humanoid = humanoid, joints = joints, slow = root.AssemblyLinearVelocity, yaw = yaw, fall = 0, air = false,
		pitch = new(), roll = new(), turn = new(), arms = new(), flare = new(), sink = new(), power = 1, goal = 1, look = 0,
	}
	model.Destroying:Once(function()
		bodies[model] = nil
	end)
end

-- junta = movimento extra (nos eixos do pai) antes do que a animacao pediu
local function push(joint: Joint?, extra: CFrame)
	if not joint then
		return
	end
	local motor = joint.motor
	if motor.Transform ~= joint.last then
		joint.base = motor.Transform -- o Animator escreveu neste quadro; senao, vale a pose de antes
	end
	local r = joint.turn
	motor.Transform = r:Inverse() * extra * r * joint.base
	joint.last = motor.Transform
end

local function busy(b: Body): number
	if b.model:GetAttribute("Cena") or b.humanoid.Health <= 0 then
		return 0
	end
	for _, track in b.animator:GetPlayingAnimationTracks() do
		if track.Priority.Value >= Enum.AnimationPriority.Action.Value and track.Priority ~= Enum.AnimationPriority.Core and track.WeightTarget > 0.1 then
			local carry = false
			for _, pattern in CARRY do
				carry = carry or string.match(track.Name, pattern) ~= nil
			end
			if not carry then
				return 0.3
			end
		end
	end
	return 1
end

local function update(b: Body, dt: number)
	local root = b.root
	local velocity = root.AssemblyLinearVelocity
	local _, yaw = root.CFrame:ToOrientation()
	local spin = ((yaw - b.yaw + math.pi) % (2 * math.pi) - math.pi) / dt
	b.yaw = yaw
	if (velocity - b.slow).Magnitude > 130 then
		b.slow = velocity -- teleporte
	end
	b.slow = b.slow:Lerp(velocity, 1 - math.exp(-5.5 * dt))
	local flat = CFrame.Angles(0, yaw, 0)
	local lag = flat:VectorToObjectSpace(velocity - b.slow) -- quanto a velocidade mudou ha pouco

	b.look -= dt
	if b.look <= 0 then
		b.look, b.goal = 0.1, busy(b)
	end
	b.power += (b.goal - b.power) * (1 - math.exp(-14 * dt))

	-- queda: no toque, o corpo afunda e volta
	local air = b.humanoid.FloorMaterial == Enum.Material.Air
	if b.air and not air then
		b.sink.v -= math.clamp(-b.fall * 0.13, 0, 7)
		b.pitch.v -= math.clamp(-b.fall * 3.2, 0, 150)
	end
	b.air, b.fall = air, velocity.Y

	-- angulos em graus; tronco para a frente = negativo
	spring(b.pitch, math.clamp(lag.Z * 0.95, -14, 15), PITCH, dt)
	spring(b.roll, math.clamp(-lag.X * 0.85, -12, 12), ROLL, dt)
	spring(b.turn, math.clamp(-math.deg(spin) * 0.045, -17, 17), YAW, dt)
	spring(b.arms, math.clamp(lag.Z * 1.9, -34, 34), ARMS, dt)
	spring(b.flare, math.clamp(if air then 6 - velocity.Y * 0.5 else math.abs(lag.Z) * 0.5, 0, 26), FLARE, dt)
	spring(b.sink, 0, SINK, dt)

	local k = b.power
	local joints = b.joints
	local torso = joints.Torso
	if torso.motor.Transform ~= torso.last then
		torso.base = torso.motor.Transform
	end
	local pose = (torso.turn * torso.base * torso.turn:Inverse()).Rotation -- o giro que a animacao deu ao tronco
	local extra = CFrame.fromOrientation(math.rad(b.pitch.x * k), math.rad(b.turn.x * k), math.rad(b.roll.x * k))
	local sink = Vector3.new(0, math.clamp(b.sink.x, -0.4, 0.1) * k, 0)
	push(torso, CFrame.new(HIPS - extra * HIPS + sink) * extra)
	-- as pernas continuam onde a passada as pos
	local undo = pose:Inverse() * extra:Inverse() * pose
	local raise = CFrame.new(pose:Inverse() * extra:Inverse() * -sink)
	push(joints["Left Leg"], raise * undo)
	push(joints["Right Leg"], raise * undo)
	push(joints.Head, undo:Lerp(CFrame.identity, 0.35) * CFrame.Angles(0, math.rad(-b.turn.x * 0.7 * k), 0))

	local held = joints.Espada and joints.Espada.motor.Enabled
	-- com as duas maos no cabo os bracos nao balancam: sempre no espadao e na foice, so durante os golpes na tesoura, no martelo e no tridente
	local style = b.model:GetAttribute("Estilo")
	local both = held and (style == "Sentenca" or style == "Minguante" or style == "Fogareu" or (style == "Atropos" or style == "Trovoada" or style == "MareAlta") and os.clock() - ((b.model:GetAttribute("GolpeEm") :: number?) or 0) < 0.8)
	if not both then
		local swing, out = math.rad(b.arms.x * k), math.rad(b.flare.x * k)
		local right = if held then 0.3 else 1
		push(joints["Left Arm"], CFrame.Angles(swing, 0, -out))
		push(joints["Right Arm"], CFrame.Angles(swing * right, 0, out * right))
	end
end

RunService.PreSimulation:Connect(function(dt: number)
	local camera = workspace.CurrentCamera
	if not camera or dt <= 0 then
		return
	end
	for _, b in bodies do
		if b.root.Parent and (b.root.Position - camera.CFrame.Position).Magnitude < FAR then
			update(b, math.min(dt, 1 / 25))
		end
	end
end)

local function watch(player: Player)
	player.CharacterAdded:Connect(adopt)
	if player.Character then
		task.spawn(adopt, player.Character)
	end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end
