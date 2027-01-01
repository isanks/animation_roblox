--!strict
-- O que os inimigos da dungeon fazem: escolher quem perseguir, andar ate ele desviando de paredes, atacar e, no chefe, mudar de fase.
-- Combate chama pensar() dez vezes por segundo para cada alvo que tem `kind` (modulo Inimigos). O golpe so fere em `acerto`:
-- ate pouco antes dele o inimigo mira, e depois um passo para o lado ou um dash escapa.
-- Destino: ServerScriptService

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Cerebro = {}

local MAX_MELEE = 2 -- quantos atacam a mesma pessoa de perto; os outros rodeiam e esperam a vez
local AIM_STOP = 0.2 -- segundos antes do acerto em que ele para de mirar
local PATIENCE = 4 -- golpes levados ate atacar sem se deixar interromper
local RING_SPEED, RING_REACH = 27, 36

local api: any
local random = Random.new()

function Cerebro.iniciar(given: any)
	api = given
end

local function flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

local function face(t: any, direction: Vector3)
	if direction.Magnitude > 0.1 then
		t.align.CFrame = CFrame.lookAt(Vector3.zero, direction)
	end
end

local function solids(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, api.bodies()
	params.RespectCanCollide = true
	return params
end

-- Quem esta vivo na sala do inimigo; o mais perto.
local function nearest(t: any): BasePart?
	local best: BasePart?, lowest = nil, math.huge
	for _, player in Players:GetPlayers() do
		local root = api.living(player)
		if root and api.naSala(t.model:GetAttribute("Sala"), root.Position) then
			local gap = (root.Position - t.root.Position).Magnitude
			if gap < lowest then
				best, lowest = root, gap
			end
		end
	end
	return best
end

-- Fere quem estiver na area. inside recebe a posicao do corpo de cada jogador.
local function hurt(t: any, attack: any, inside: (Vector3) -> boolean, center: Vector3?, seen: { [Player]: boolean }?)
	for _, player in Players:GetPlayers() do
		local root = api.living(player)
		if root and not (seen and seen[player]) and inside(root.Position) then
			local away = flat(root.Position - (center or t.root.Position))
			if api.ferir(player, attack.dano, attack.golpe, attack.forte == true, if away.Magnitude > 0.3 then away.Unit else flat(t.root.CFrame.LookVector).Unit) and seen then
				seen[player] = true
			end
		end
	end
end

local function circle(center: Vector3, radius: number): (Vector3) -> boolean
	return function(p)
		return flat(p - center).Magnitude <= radius + 0.6 and math.abs(p.Y - center.Y) < 9
	end
end
local function box(from: CFrame, size: Vector3): (Vector3) -> boolean
	return function(p)
		local at = from:PointToObjectSpace(p)
		return math.abs(at.X) <= size.X / 2 + 0.6 and math.abs(at.Y) <= size.Y / 2 + 2 and at.Z <= 1 and at.Z >= -size.Z - 0.6
	end
end

-- altura do chao sob o corpo
local function feet(t: any): number
	return t.root.Position.Y - 3 * (t.kind.escala or 1)
end

-- espera ate o segundo `at` do golpe; false = foi interrompido
local function untilTime(t: any, token: number, start: number, at: number, aim: BasePart?): boolean
	while os.clock() - start < at do
		if aim and aim.Parent then
			face(t, flat(aim.Position - t.root.Position))
		end
		RunService.Heartbeat:Wait()
		if t.attackToken ~= token or not t.root.Parent then
			return false
		end
	end
	return true
end

---------------------------------------------------------------- golpes especiais: (t, attack, foe, start, token, ritmo)

local ESPECIAIS: { [string]: (any, any, BasePart, number, number, number) -> () } = {}

function ESPECIAIS.flecha(t, attack, foe)
	local from = (t.root.CFrame * CFrame.new(0.5, 0.9, -2)).Position
	local gap = (foe.Position - from).Magnitude
	local aim = foe.Position + foe.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * (gap / attack.flecha) * 0.55
	local dir = (aim - from).Unit
	local wall = workspace:Raycast(from, dir * 110, solids())
	api.flecha(from, dir, attack.flecha, if wall then wall.Distance else 110, attack.dano, attack.golpe)
end

-- varios tiros, juntos em leque ou um atras do outro; cada um mira de novo
function ESPECIAIS.tiros(t, attack, foe, _start, token, pace)
	local shot, scale = attack.tiro, t.kind.escala or 1
	task.spawn(function()
		for i = 1, shot[1] do
			if t.attackToken ~= token or not foe.Parent or not t.root.Parent then
				return
			end
			local from = (t.root.CFrame * CFrame.new(0.4, 1.1 * scale, -2.6)).Position
			local gap = (foe.Position - from).Magnitude
			local aim = foe.Position + foe.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * (gap / attack.flecha) * 0.5
			local dir = CFrame.Angles(0, math.rad(shot[2] * (i - (shot[1] + 1) / 2)), 0) * (aim - from).Unit
			local wall = workspace:Raycast(from, dir * 90, solids())
			api.flecha(from, dir, attack.flecha, if wall then wall.Distance else 90, attack.dano, attack.golpe, shot[4])
			if shot[3] > 0 then
				face(t, flat(foe.Position - t.root.Position))
				task.wait(shot[3] / pace)
			end
		end
	end)
end

-- o gelo brota em roda
function ESPECIAIS.geada(t, attack)
	local center = (t.root.CFrame * CFrame.new(0, 0, -attack.circulo[2])).Position
	api.avisar("geada", Vector3.new(center.X, feet(t), center.Z), attack.circulo[1])
end

-- uma fila de espinhos de gelo corre pelo chao, e fere conforme passa
local SPIKES, SPIKE_STEP = 8, 0.055 -- iguais em MasmorraVisual
function ESPECIAIS.espinhos(t, attack)
	local ahead = flat(t.root.CFrame.LookVector).Unit
	local from, wide, long = Vector3.new(t.root.Position.X, feet(t), t.root.Position.Z), attack.faixa[1], attack.faixa[2]
	local rows, turn = 1, 0 -- da segunda fase em diante o chefe abre as filas em leque
	if attack.leque and t.fase >= 2 then
		rows, turn = attack.leque[1], attack.leque[2]
	end
	local seen: { [Player]: boolean } = {}
	for k = 1, rows do
		local dir = CFrame.Angles(0, math.rad(turn * (k - (rows + 1) / 2)), 0) * ahead
		api.avisar("espinhos", from, dir, long)
		task.spawn(function()
			for i = 1, SPIKES do
				if not t.root.Parent then
					return
				end
				local at = from + dir * (long * i / SPIKES)
				hurt(t, attack, circle(at, wide / 2), at - dir * 2, seen)
				task.wait(SPIKE_STEP)
			end
		end)
	end
end

function ESPECIAIS.pancada(t, attack)
	local center = (t.root.CFrame * CFrame.new(0, 0, -attack.circulo[2])).Position
	api.avisar("racha", Vector3.new(center.X, feet(t), center.Z), attack.circulo[1], t.kind.gelo)
end

-- onda que corre pelo chao: pula-se por cima
local function ring(t: any, attack: any, center: Vector3)
	local ground = center.Y
	api.avisar("anel", center, RING_SPEED, RING_REACH, t.kind.gelo)
	task.spawn(function()
		local seen: { [Player]: boolean } = {}
		local wave = table.clone(attack)
		wave.dano, wave.forte = math.ceil(attack.dano / 2), false
		local start = os.clock()
		while t.root.Parent do
			local r = (os.clock() - start) * RING_SPEED
			if r > RING_REACH then
				return
			end
			if r > attack.circulo[1] * 0.8 then
				hurt(t, wave, function(p)
					return math.abs(flat(p - center).Magnitude - r) < 1.8 and p.Y - ground < 4.3 and p.Y > ground
				end, center, seen)
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

function ESPECIAIS.anel(t, attack)
	local center = (t.root.CFrame * CFrame.new(0, 0, -attack.circulo[2])).Position
	center = Vector3.new(center.X, feet(t), center.Z)
	api.avisar("racha", center, attack.circulo[1], t.kind.gelo)
	if t.fase >= 2 then
		ring(t, attack, center)
	end
end

function ESPECIAIS.investida(t, attack, _foe, start, token, pace)
	local dir = flat(t.root.CFrame.LookVector).Unit
	local seen: { [Player]: boolean } = {}
	local speed, till = 66, 1.25
	if attack.corre then
		speed, till = attack.corre[1], attack.corre[2]
	end
	t.push.Enabled = true
	local params = solids()
	local wall: RaycastResult? = nil
	while os.clock() - start < till / pace and t.attackToken == token do
		t.push.VectorVelocity = dir * speed * pace
		wall = workspace:Raycast(t.root.Position, dir * 7, params)
		if wall then
			break
		end
		hurt(t, attack, box(t.root.CFrame * CFrame.new(0, -2, 3), attack.caixa), nil, seen)
		RunService.Heartbeat:Wait()
	end
	t.push.VectorVelocity, t.push.Enabled = Vector3.zero, false
	if wall and attack.bate and t.attackToken == token then -- deu com a cabeca na parede: quem o atraiu ate ali ganha a abertura
		api.avisar("racha", Vector3.new(wall.Position.X, feet(t), wall.Position.Z) - dir * 2, 7, t.kind.gelo)
		t.postura = (t.postura or 0) + attack.bate
		t.lastHit = os.clock() -- conta como golpe levado: a postura demora a voltar
		if t.postura >= t.kind.postura then
			Cerebro.quebrar(t)
		else
			t.stunUntil = math.max(t.stunUntil, os.clock() + 2.2) -- fica zonzo
			t.model:SetAttribute("Postura", t.postura / t.kind.postura)
		end
	end
end

function ESPECIAIS.rugido(t)
	api.avisar("rugido", t.root.Position, t.kind.gelo)
	if t.onda then
		api.onda(t.model, t.onda)
		t.onda = nil
	end
end

-- pilares de fogo (ou lancas de gelo que caem do ceu): `levas` seguidas, cada uma onde as pessoas estao, com mais `soltos` em volta (sem isso, os numeros do rei)
function ESPECIAIS.chuva(t, attack, _foe, _start, token, pace)
	local ground = feet(t)
	task.spawn(function()
		for _ = 1, attack.levas or if t.fase >= 3 then 4 else 3 do
			if t.attackToken ~= token or not t.root.Parent then
				return
			end
			local spots = {}
			for _, player in Players:GetPlayers() do
				local root = api.living(player)
				if root and api.naSala(t.model:GetAttribute("Sala"), root.Position) then
					table.insert(spots, Vector3.new(root.Position.X, ground, root.Position.Z))
					for _ = 1, attack.soltos or 3 do
						local a, r = random:NextNumber(0, 2 * math.pi), random:NextNumber(9, 20)
						table.insert(spots, Vector3.new(root.Position.X + math.cos(a) * r, ground, root.Position.Z + math.sin(a) * r))
					end
				end
			end
			local wait = 0.95 / pace
			for _, spot in spots do
				api.avisar("pilar", spot, 5, wait, false, t.kind.gelo)
			end
			task.delay(wait, function()
				local seen: { [Player]: boolean } = {}
				for _, spot in spots do
					hurt(t, attack, circle(spot, 5), spot, seen)
				end
			end)
			task.wait(0.6 / pace)
		end
	end)
end

---------------------------------------------------------------- um golpe, do aviso ao descanso

local function attackFoe(t: any, foe: BasePart, name: string)
	local attack, pace = t.kind.ataques[name], t.ritmo or 1
	t.attackToken += 1
	local token = t.attackToken
	t.attacking, t.armored, t.hitsTaken = true, attack.firme == true or t.kind.chefe == true or t.hitsTaken >= PATIENCE, 0
	t.usados[name] = os.clock()
	t.humanoid:Move(Vector3.zero)
	api.attackRemote:FireAllClients(t.model, name, t.armored, pace)
	local start = os.clock()
	local hit = attack.acerto / pace
	local function finish()
		if t.attackToken == token then
			t.attacking, t.armored = false, false
			t.nextAttack = os.clock() + attack.descanso / pace * random:NextNumber(0.8, 1.25)
		end
	end
	if attack.especial == "salto" then
		-- escolhe onde cair na metade do caminho: o circulo aparece ali
		local leap = attack.sobe or 0.58
		if not untilTime(t, token, start, leap / pace, foe) then
			return
		end
		local ground = if t.kind.voa then foe.Position.Y - 3 else feet(t)
		local target = flat(foe.Position)
		local fly = (attack.acerto - leap) / pace
		api.avisar("pilar", Vector3.new(target.X, ground, target.Z), attack.circulo[1], fly, true)
		t.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		t.root.AssemblyLinearVelocity = Vector3.new(0, workspace.Gravity * fly / 2 + (ground - feet(t)) / fly, 0)
		t.push.Enabled = true
		local from = flat(t.root.Position)
		t.push.VectorVelocity = (target - from) / fly
		local ok = untilTime(t, token, start, hit, nil)
		t.push.VectorVelocity, t.push.Enabled = Vector3.zero, false
		if not ok then
			return
		end
		local spot = Vector3.new(t.root.Position.X, ground, t.root.Position.Z)
		api.avisar("racha", spot, attack.circulo[1], t.kind.gelo)
		hurt(t, attack, circle(spot, attack.circulo[1]), spot)
		if t.fase >= 2 then
			ring(t, attack, spot)
		end
	else
		if not untilTime(t, token, start, math.max(0, hit - AIM_STOP), foe) or not untilTime(t, token, start, hit, nil) then
			return
		end
		local gap = flat(foe.Position - t.root.Position).Magnitude
		if attack.passo and gap > 3.4 then
			task.spawn(api.knock, t, flat(t.root.CFrame.LookVector).Unit, { empurrao = attack.passo, duracao = 0.2, subida = 0 })
		end
		if attack.circulo then
			local center = (t.root.CFrame * CFrame.new(0, 0, -attack.circulo[2])).Position
			hurt(t, attack, circle(center, attack.circulo[1]), center)
		elseif attack.caixa and attack.especial ~= "investida" then
			hurt(t, attack, box(t.root.CFrame, attack.caixa))
		end
		if attack.especial then
			ESPECIAIS[attack.especial](t, attack, foe, start, token, pace)
		end
	end
	if t.attackToken ~= token then
		return
	end
	local chain = if t.fase >= (attack.segueFase or 1) then attack.segue else nil
	if chain and foe.Parent and flat(foe.Position - t.root.Position).Magnitude < attack.longe * 1.5 and random:NextNumber() < 0.7 then
		if untilTime(t, token, start, hit + 0.3 / pace, nil) then
			attackFoe(t, foe, chain)
		end
		return
	end
	if untilTime(t, token, start, attack.duracao / pace, nil) then
		finish()
	end
end

-- Postura quebrada: cai de joelhos e leva mais dano ate se levantar.
function Cerebro.quebrar(t: any)
	local now = os.clock()
	t.attackToken += 1
	t.attacking, t.armored, t.postura = false, false, 0
	t.push.Enabled = false
	t.humanoid:Move(Vector3.zero)
	t.stunUntil, t.exposto = now + t.kind.tonto, now + t.kind.tonto
	t.nextAttack = now + t.kind.tonto + 0.4
	t.model:SetAttribute("Postura", 0)
	t.model:SetAttribute("Tonto", true)
	api.attackRemote:FireAllClients(t.model, t.kind.quebra, false, 1)
	task.delay(t.kind.tonto, function()
		t.model:SetAttribute("Tonto", nil)
	end)
end

---------------------------------------------------------------- andar

local function clear(t: any, goal: Vector3): boolean
	local from = t.root.Position - Vector3.new(0, 1.6 * (t.kind.escala or 1), 0)
	local to = Vector3.new(goal.X, from.Y, goal.Z)
	local params = solids()
	local way = to - from
	if way.Magnitude < 0.5 then
		return true
	end
	if workspace:Spherecast(from, 1, way, params) or math.abs(goal.Y - t.root.Position.Y) > 5 then
		return false
	end
	-- nao anda para dentro do abismo
	local ahead = from + way.Unit * math.min(way.Magnitude, 5)
	return workspace:Raycast(ahead, Vector3.new(0, -7, 0), params) ~= nil
end

-- vai ate goal; se houver parede ou degrau no meio, calcula um caminho ate `foe`
local function walk(t: any, goal: Vector3, now: number, foe: Vector3)
	if clear(t, goal) then
		t.rota = nil
		t.humanoid:MoveTo(goal)
		return
	end
	if not t.rota or now > t.rotaAte then
		t.rotaAte = now + 0.9
		if not t.calculando then
			t.calculando = true
			task.spawn(function()
				local path = PathfindingService:CreatePath({ AgentRadius = 1.6 * (t.kind.escala or 1), AgentHeight = 5.5 * (t.kind.escala or 1), AgentCanJump = false, WaypointSpacing = 5 })
				local ok = pcall(path.ComputeAsync, path, t.root.Position, foe)
				t.calculando = nil
				if ok and path.Status == Enum.PathStatus.Success then
					t.rota, t.ponto = path:GetWaypoints(), 2
				else
					t.rota = nil
				end
			end)
		end
	end
	local route = t.rota
	if route then
		while route[t.ponto] and flat(route[t.ponto].Position - t.root.Position).Magnitude < 2.5 do
			t.ponto += 1
		end
		local step = route[t.ponto]
		if step then
			t.humanoid:MoveTo(step.Position)
			face(t, flat(step.Position - t.root.Position))
			return
		end
	end
	t.humanoid:Move(Vector3.zero)
end

-- quantos ja estao em cima dessa pessoa
local function busy(t: any, foe: BasePart): number
	local n = 0
	for _, other in api.targets do
		if other ~= t and other.kind and not other.kind.chefe and other.alvo == foe and other.vez and not other.dead then
			n += 1
		end
	end
	return n
end

local function choose(t: any, gap: number, now: number): string?
	local names, total = {}, 0
	for name, attack in t.kind.ataques do
		if attack.peso > 0 and gap >= attack.perto and gap <= attack.longe and t.fase >= (attack.fase or 1) then
			local since = now - (t.usados[name] or -99)
			local weight = attack.peso * math.clamp(since / 7, 0.1, 1) -- evita repetir o mesmo
			total += weight
			table.insert(names, { name, weight })
		end
	end
	local roll = random:NextNumber() * total
	for _, n in names do
		roll -= n[2]
		if roll <= 0 then
			return n[1]
		end
	end
	return nil
end

function Cerebro.pensar(t: any, now: number)
	if t.dead or t.model:GetAttribute("Dormindo") then
		return
	end
	if t.postura and t.postura > 0 and now - t.lastHit > 2.5 then -- a postura volta aos poucos
		t.postura = math.max(0, t.postura - 5)
		t.model:SetAttribute("Postura", t.postura / t.kind.postura)
	end
	if t.attacking or now < t.downUntil or now < t.stunUntil or t.release then
		return
	end
	local kind = t.kind
	local foe = nearest(t)
	t.alvo = foe
	if not foe then
		t.vez = false
		t.humanoid:Move(Vector3.zero)
		return
	end
	if kind.abre and not t.abriu then -- o golpe com que comeca a luta
		t.abriu = true
		task.spawn(attackFoe, t, foe, kind.abre)
		return
	end
	-- chefe: muda de fase com um rugido que chama ajuda
	local nextPhase = kind.fases and kind.fases[t.fase]
	if nextPhase and t.humanoid.Health / t.humanoid.MaxHealth <= nextPhase[1] then
		t.fase += 1
		t.ritmo = 1 + (t.fase - 1) * 0.12
		t.onda = nextPhase[2]
		t.model:SetAttribute("Fase", t.fase)
		task.spawn(attackFoe, t, foe, kind.rugido)
		return
	end
	local offset = flat(foe.Position - t.root.Position)
	local gap = offset.Magnitude
	local away = if gap > 0.1 then -offset.Unit else Vector3.zAxis
	face(t, offset)
	if kind.recua then
		-- quem atira: de longe, e se afasta quando chegam perto
		local eye = t.root.Position + Vector3.new(0, 1, 0)
		local sees = workspace:Raycast(eye, foe.Position - eye, solids()) == nil
		local name = if sees and now >= t.nextAttack then choose(t, gap, now) else nil
		if name then
			task.spawn(attackFoe, t, foe, name)
		elseif t.fixo then
			t.humanoid:Move(Vector3.zero)
		elseif gap < kind.recua and clear(t, t.root.Position + away * 6) then
			t.humanoid:MoveTo(t.root.Position + away * 6)
		elseif not sees or gap > kind.distancia then
			walk(t, foe.Position, now, foe.Position)
		else
			t.humanoid:Move(Vector3.zero)
		end
		return
	end
	t.vez = kind.chefe or (gap < 24 and (t.vez or busy(t, foe) < MAX_MELEE) and busy(t, foe) < MAX_MELEE)
	local level = math.abs(foe.Position.Y - t.root.Position.Y) < 6 -- no mesmo andar
	if t.vez or gap > 15 or not level then
		if now >= t.nextAttack then
			local name = choose(t, gap, now)
			if name and (kind.chefe or level or t.kind.ataques[name].especial == "salto") then
				task.spawn(attackFoe, t, foe, name)
				return
			end
		end
		if gap > kind.distancia or not level and not kind.chefe then
			walk(t, foe.Position + away * (kind.distancia - 1), now, foe.Position)
		else
			t.humanoid:Move(Vector3.zero)
		end
	else
		-- espera a vez rodeando
		local side = CFrame.Angles(0, t.lado * 0.5, 0) * away
		local spot = foe.Position + side * 11
		if clear(t, spot) then
			t.humanoid:MoveTo(t.root.Position + (flat(spot - t.root.Position)).Unit * 3)
		else
			t.lado = -t.lado
			t.humanoid:Move(Vector3.zero)
		end
	end
end

return Cerebro
