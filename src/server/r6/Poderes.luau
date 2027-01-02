--!strict
-- O poder de cada armadura (campo `poder` da couraca, em Itens) e de cada arma da colecao (`poder` em Armas.ESCONDIDAS). Combate avisa o que aconteceu com a pessoa (deu dash, acertou,
-- levou um golpe) e o poder responde com dano, cura ou protecao. O que aparece na tela e de PoderesVisual, no cliente.
-- Um golpe de poder leva `eco`: ele nao dispara outro poder.
-- Destino: ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Itens = require(ReplicatedStorage:WaitForChild("Itens") :: ModuleScript) :: any

local V, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local Poderes = {}
local game_: any -- o que Combate empresta: strike, targetsIn, living, bind, protege
local remote: RemoteEvent

local byId: { [string]: any } = {}
for _, item in Itens.LISTA do
	byId[item.id] = item
end

type Memory = { ready: { [string]: number }, count: { [string]: number }, hurt: number, healing: boolean }
local memory: { [Player]: Memory } = setmetatable({}, { __mode = "k" }) :: any
local function of(player: Player): Memory
	local m = memory[player]
	if not m then
		m = { ready = {}, count = {}, hurt = 0, healing = false }
		memory[player] = m
	end
	return m
end
-- true uma vez a cada `rest` segundos
local function rested(player: Player, name: string, rest: number): boolean
	local m, now = of(player), os.clock()
	if now < (m.ready[name] or 0) then
		return false
	end
	m.ready[name] = now + rest
	return true
end
-- conta ate `goal`; devolve true e zera quando chega la
local function counted(player: Player, name: string, goal: number): boolean
	local m = of(player)
	m.count[name] = (m.count[name] or 0) + 1
	local full = m.count[name] >= goal
	if full then
		m.count[name] = 0
	end
	if player.Character then
		player.Character:SetAttribute("PoderCarga", m.count[name] / goal) -- ArmadurasVisual esquenta a armadura
	end
	return full
end

local function using(player: Player): string?
	local item = byId[(player:GetAttribute("Usa_Couraca") :: string?) or ""]
	return item and item.poder
end
local function show(player: Player, name: string, ...: any)
	remote:FireAllClients(player.Character, name, ...)
end
local function blow(golpe: number, dano: number, empurrao: number, subida: number?, reacao: number?): any
	return { golpe = golpe, dano = dano, empurrao = empurrao, duracao = 0.24, subida = subida or 0, pausa = 0.05, reacao = reacao or 3, eco = true }
end
-- alvos num circulo
local function around(at: Vector3, radius: number): { any }
	local list = {}
	for _, target in game_.targetsIn(CFrame.new(at), V(radius * 2, 14, radius * 2)) do
		if ((target.root.Position - at) * FLAT).Magnitude <= radius + 1 then
			table.insert(list, target)
		end
	end
	return list
end
-- fere todos no circulo, empurrando para fora
local function burst(player: Player, at: Vector3, radius: number, hit: any): { any }
	local list = around(at, radius)
	for _, target in list do
		local away = (target.root.Position - at) * FLAT
		game_.strike(player, if away.Magnitude > 0.3 then away.Unit else V(0, 0, -1), target, hit)
	end
	return list
end

---------------------------------------------------------------- os poderes

local DASH: { [string]: (Player, BasePart) -> () } = {}
local HIT: { [string]: (Player, BasePart, any, number) -> () } = {}
local HURT: { [string]: (Player, BasePart, number, Vector3) -> number? } = {} -- devolve o dano que sobra (nil = o mesmo)

-- Vespera: o dash deixa um vulto para tras, que golpeia em volta
function DASH.vulto(player, root)
	if not rested(player, "vulto", 2.4) then
		return
	end
	local at = root.CFrame
	show(player, "vulto", at)
	task.wait(0.5)
	burst(player, at.Position, 9.5, blow(5, 18, 26))
end

-- Fornalha: cada golpe levado esquenta a armadura; no quarto, ela explode
function HURT.fornalha(player, root)
	if counted(player, "fornalha", 4) then
		show(player, "fornalha")
		task.delay(0.28, function()
			if root.Parent then
				burst(player, root.Position, 13, blow(22, 40, 54, 26, 4))
			end
		end)
	end
	return nil
end

-- Mare Funda: a cada quatro golpes, uma onda corre para a frente e leva quem estiver no caminho (tempos iguais aos de EfeitosMare)
function HIT.mare(player, root)
	if counted(player, "mare", 4) then
		local look = (root.CFrame.LookVector * FLAT).Unit
		local from = CFrame.lookAlong(root.Position, look)
		show(player, "mare", from)
		local hit: { [any]: boolean } = {}
		local drag = blow(13, 20, 62, 20, 4)
		drag.duracao = 0.42 -- a agua carrega, em vez de so empurrar
		task.wait(0.12)
		for i = 1, 6 do
			task.wait(0.11)
			for _, target in game_.targetsIn(from * CFrame.new(0, 0, -4.6 * i), V(14, 12, 6)) do
				if not hit[target.root] then
					hit[target.root] = true
					show(player, "mareBate", target.root.Position)
					game_.strike(player, look, target, drag)
				end
			end
		end
	end
end

-- Espinheiro: quem bate fica preso em raizes; fora de perigo, a pessoa se cura devagar
function HURT.raizes(player, root)
	if rested(player, "raizes", 7) then
		local near, best = nil, 17
		for _, target in around(root.Position, 16) do
			local far = ((target.root.Position - root.Position) * FLAT).Magnitude
			if far < best and not target.dead and os.clock() >= target.downUntil then
				near, best = target, far
			end
		end
		if near then
			show(player, "raizes", near.root.Position)
			game_.bind(near, 2.2, "Raizes")
		end
	end
	return nil
end

-- Tempestade: um golpe a cada 3,4 s solta a Ave do Trovao, que voa de um inimigo para outro (tempos iguais aos de EfeitosAve)
local CHEGA, SALTO = 0.6, 0.32
function HIT.raio(player, root, target)
	if not rested(player, "raio", 3.4) then
		return
	end
	local route, used, from = { target.root }, { [target] = true }, target
	local list = { target }
	for _ = 1, 3 do
		local near, best = nil, 19
		for _, other in around(from.root.Position, 18) do
			local far = (other.root.Position - from.root.Position).Magnitude
			if not used[other] and not other.dead and far < best then
				near, best = other, far
			end
		end
		if not near then
			break
		end
		used[near], from = true, near
		table.insert(route, near.root)
		table.insert(list, near)
	end
	show(player, "raio", route)
	for i, other in list do
		task.delay(CHEGA + SALTO * (i - 1), function()
			local before = if i > 1 then list[i - 1].root else root
			if other.root.Parent and not other.dead then
				local way = (other.root.Position - before.Position) * FLAT
				game_.strike(player, if way.Magnitude > 0.3 then way.Unit else V(0, 0, -1), other, blow(15, 16, 14))
			end
		end)
	end
end

-- Ossario: as costelas da armadura param um golpe inteiro e se partem para fora; voltam em 11 s
function HURT.costelas(player, root)
	if not rested(player, "costelas", 11) then
		return nil
	end
	show(player, "costelas", 11)
	task.spawn(burst, player, root.Position, 8, blow(19, 16, 30))
	return 0
end

-- Relojoeiro: com pouca vida, o tempo para em volta
function HURT.relogio(player, root, damage)
	local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health - damage < humanoid.MaxHealth * 0.4 and rested(player, "relogio", 40) then
		show(player, "relogio", 3)
		game_.protege(player, 0.8)
		for _, target in around(root.Position, 26) do
			game_.bind(target, 3, "Tempo")
		end
		return math.min(damage, math.max(0, humanoid.Health - 1)) -- este golpe nao derruba
	end
	return nil
end

-- Lua Rubra: parte do dano volta como vida
function HIT.sede(player, root, target, damage)
	local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + math.max(1, damage * 0.08))
		if rested(player, "sede", 0.25) then
			show(player, "sede", target.root.Position)
		end
	end
end

-- Cometa: a cada oito golpes, uma estrela cai em quem foi atingido
function HIT.cometa(player, _, target)
	if counted(player, "cometa", 8) then
		local at = target.root.Position
		show(player, "cometa", at)
		task.wait(0.6)
		burst(player, at, 9, blow(18, 42, 30, 34, 4))
	end
end

-- Porcelana: o golpe que derrubaria a pessoa quebra a armadura no lugar dela, que se remenda com ouro; uma vez a cada 2 min
function HURT.remendo(player, root, damage)
	local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid and damage >= humanoid.Health and rested(player, "remendo", 120) then
		show(player, "remendo")
		game_.protege(player, 2.2)
		humanoid.Health = humanoid.MaxHealth * 0.45
		task.delay(1.1, function()
			if root.Parent then
				burst(player, root.Position, 12, blow(15, 30, 50, 24, 4))
			end
		end)
		return 0
	end
	return nil
end

---------------------------------------------------------------- as armas: chamado a cada alvo que o combo acerta, antes do dano

local WEAPON: { [string]: (Player, any, Vector3, boolean) -> () } = {}

-- Minguante: cada acerto acende uma fase da lua sobre o alvo (ate tres); o ultimo golpe a derruba, e a cheia estoura em volta
local moons: { [any]: { count: number, till: number } } = setmetatable({}, { __mode = "k" }) :: any
function WEAPON.lua(player, target, look, last)
	local m, now = moons[target], os.clock()
	local count = if m and now < m.till then m.count else 0
	if not last then
		count = math.min(3, count + 1)
		moons[target] = { count = count, till = now + 5.4 }
		show(player, "lua", target.model, count)
	elseif count > 0 then
		moons[target] = nil
		show(player, "luaEstoura", target.model, count)
		task.wait(0.2)
		if not target.root.Parent then
			return
		end
		local at, full = target.root.Position, count == 3
		game_.strike(player, look, target, blow(28, 8 * count, if full then 26 else 12, if full then 30 else 0, if full then 4 else 3))
		if full then
			for _, other in around(at, 10) do
				if other ~= target then
					local away = (other.root.Position - at) * FLAT
					game_.strike(player, if away.Magnitude > 0.3 then away.Unit else look, other, blow(28, 14, 30))
				end
			end
		end
	end
end

-- Atropos: cada acerto passa uma volta de linha no alvo (ate tres). Amarrado, tudo o que ele sofre, de quem for, fica guardado na linha;
-- o ultimo golpe a corta e SNAP disso volta de uma vez
local SNAP = 0.4
local threads: { [any]: { count: number, till: number, stored: number, cut: boolean? } } = setmetatable({}, { __mode = "k" }) :: any
function WEAPON.fio(player, target, look, last)
	local now = os.clock()
	local m = threads[target]
	if m and (now >= m.till or m.cut) then
		m = nil :: any
	end
	if not last then
		m = m or { count = 0, till = 0, stored = 0 }
		m.count, m.till = math.min(3, m.count + 1), now + 5.3
		threads[target] = m
		show(player, "fio", target.model, m.count)
	elseif m then
		m.cut = true
		show(player, "fioCorta", target.model, m.count)
		task.wait(0.14)
		threads[target] = nil
		if target.root.Parent then
			game_.strike(player, look, target, blow(30, math.clamp(math.round(m.stored * SNAP), 8, 70), 20))
		end
	end
end

-- Trovoada: cada golpe acende um tambor (ate tres) e o raio salta do alvo para os dois inimigos mais perto; quem o raio toca fica ligado
-- por um tempo. O ultimo golpe toca os tambores: cai um raio em cada um dos ligados, mais forte quanto mais tambores acesos
local LINK, JUMP = 5.3, 17
type Storm = { count: number, till: number, beat: number, linked: { [any]: boolean } }
local storms: { [Player]: Storm } = setmetatable({}, { __mode = "k" }) :: any
function WEAPON.trovao(player, target, look, last)
	local now = os.clock()
	local m = storms[player]
	if not m or now >= m.till then
		m = { count = 0, till = 0, beat = 0, linked = {} }
		storms[player] = m
	end
	if not last then
		m.linked[target], m.till = true, now + LINK
		if now - m.beat < 0.25 then -- o mesmo golpe acertou mais de um: um tambor so
			return
		end
		m.count, m.beat = math.min(3, m.count + 1), now
		local route, jumped, from = {}, {}, target
		for _ = 1, 2 do
			local near, best = nil, JUMP
			for _, other in around(from.root.Position, JUMP) do
				local far = (other.root.Position - from.root.Position).Magnitude
				if other ~= target and not jumped[other] and not other.dead and far < best then
					near, best = other, far
				end
			end
			if not near then
				break
			end
			jumped[near], m.linked[near], from = true, true, near
			table.insert(route, near.root.Position)
		end
		show(player, "tambor", target.model, m.count, route)
		for other in jumped do
			task.delay(0.1, function()
				if other.root.Parent and not other.dead then
					game_.strike(player, look, other, blow(31, 5, 4, 0, 1))
				end
			end)
		end
	elseif m.count > 0 then
		storms[player] = nil
		local root = game_.living(player)
		local list, models = { target }, { target.model }
		for other in m.linked do
			if other ~= target and #list < 6 and other.root.Parent and not other.dead and root and (other.root.Position - root.Position).Magnitude < 45 then
				table.insert(list, other)
				table.insert(models, other.model)
			end
		end
		show(player, "dispara", models, m.count)
		for i, other in list do
			task.delay(0.2 + 0.06 * (i - 1), function()
				if other.root.Parent and not other.dead then
					local full = m.count == 3
					game_.strike(player, look, other, blow(32, 8 * m.count + (if i == 1 then 4 else 0), 20, if full then 26 else 0, if full then 4 else 3))
				end
			end)
		end
	end
end

-- Mare Alta: cada acerto prende um anel de agua nas pernas do alvo (ate tres), e cada anel tira 20% da velocidade dele (10% num chefe).
-- O ultimo golpe faz os aneis subirem num jato; com os tres, ele respinga, e quem estiver perto sai com um anel
local HOLD = 4.2
type Tide = { count: number, till: number, pace: number }
local tides: { [any]: Tide } = setmetatable({}, { __mode = "k" }) :: any
local function free(target: any)
	local m = tides[target]
	if m then
		tides[target] = nil
		target.humanoid.WalkSpeed = m.pace
		target.model:SetAttribute("Lento", nil)
	end
end
local function slow(target: any, count: number)
	local m = tides[target] or { count = 0, till = 0, pace = target.humanoid.WalkSpeed }
	m.count, m.till = count, os.clock() + HOLD
	tides[target] = m
	target.humanoid.WalkSpeed = m.pace * (1 - count * (if target.kind and target.kind.chefe then 0.1 else 0.2))
	target.model:SetAttribute("Lento", count)
	task.delay(HOLD + 0.03, function()
		if tides[target] == m and os.clock() >= m.till then
			free(target)
		end
	end)
end
function WEAPON.correnteza(player, target, look, last)
	local m = tides[target]
	if not last then
		local count = math.min(3, (if m then m.count else 0) + 1)
		slow(target, count)
		show(player, "prende", target.model, count)
	elseif m then
		local count = m.count
		show(player, "jorra", target.model, count)
		task.wait(0.2)
		free(target)
		if not target.root.Parent then
			return
		end
		local at, full = target.root.Position, count == 3
		game_.strike(player, look, target, blow(34, 7 * count, 10, if full then 36 else 14, if full then 4 else 3))
		if full then
			for _, other in around(at, 10) do
				if other ~= target and not other.dead then
					slow(other, math.max(1, if tides[other] then tides[other].count else 0))
					show(player, "prende", other.model, tides[other].count)
				end
			end
		end
	end
end

-- Fogareu: cada golpe que acerta esquenta a lamina um ponto (ate quatro; esfria sozinha, um por vez, depois de um tempo sem acertar). Quente, ela
-- alcanca mais longe; no branco, o ultimo golpe estoura em volta e gasta o calor. Quem ela fere sai queimando, e quem cai em chamas passa o fogo
local KEEP, COOL, BURN, TICK, CATCH = 4, 0.9, 3.4, 0.7, 11
type Heat = { count: number, till: number, beat: number, cooling: boolean }
local heats: { [Player]: Heat } = setmetatable({}, { __mode = "k" }) :: any
type Burn = { till: number, power: number, by: Player }
local burns: { [any]: Burn } = setmetatable({}, { __mode = "k" }) :: any
local function warm(player: Player, m: Heat, count: number)
	m.count = count
	if player.Character then
		player.Character:SetAttribute("Calor", count / 4) -- ArmasVisual e AuraVisual acendem a lamina
	end
end
local function cool(player: Player, m: Heat)
	while m.count > 0 and player.Parent do
		task.wait(0.2)
		if os.clock() > m.till then
			m.till = os.clock() + COOL
			warm(player, m, m.count - 1)
		end
	end
	m.cooling = false
end
function WEAPON.brasa(player, target, _look, last)
	local now = os.clock()
	local m = heats[player]
	if not m then
		m = { count = 0, till = 0, beat = 0, cooling = false }
		heats[player] = m
	end
	m.till = now + KEEP
	if now - m.beat < 0.25 then -- o mesmo golpe acertou mais de um: esquenta uma vez so
		return
	end
	m.beat = now
	if last and m.count >= 4 then
		warm(player, m, 1)
		local at = target.root.Position
		show(player, "brancaEstoura", at)
		task.wait(0.12)
		burst(player, at, 12, blow(36, 26, 40, 28, 4))
	else
		warm(player, m, math.min(4, m.count + 1))
	end
	if not m.cooling then
		m.cooling = true
		task.spawn(cool, player, m)
	end
end

local function fallen(target: any): boolean
	return target.dead == true or target.model:GetAttribute("Derrotado") == true
end
local ignite: (Player, any, number) -> ()
local function spread(player: Player, target: any, power: number)
	burns[target] = nil
	if not target.root.Parent then
		return
	end
	local from, models, list = target.root.Position, {}, {}
	for _, other in around(from, CATCH) do
		if other ~= target and not fallen(other) and not other.model:GetAttribute("Dormindo") then
			table.insert(list, other)
			table.insert(models, other.model)
		end
	end
	show(player, "alastra", from, models)
	task.delay(0.3, function() -- o tempo de a chama chegar
		for _, other in list do
			if other.root.Parent and not fallen(other) then
				ignite(player, other, power)
			end
		end
	end)
end
function ignite(player, target, power)
	local m = burns[target]
	local fresh = m == nil
	if not m then
		m = { till = 0, power = 0, by = player }
		burns[target] = m
	end
	m.till, m.power, m.by = os.clock() + BURN, math.max(m.power, power), player
	show(player, "queima", target.model, BURN)
	if fresh then
		task.spawn(function()
			while os.clock() < m.till do
				task.wait(TICK)
				if burns[target] ~= m or not target.root.Parent then
					return
				end
				local tick = blow(37, m.power, 0, 0, 1)
				tick.leve, tick.pausa = true, 0
				game_.strike(m.by, V(0, 0, -1), target, tick)
				if fallen(target) then
					spread(m.by, target, m.power)
					return
				end
			end
			burns[target] = nil
		end)
	end
end
-- quanto a caixa do golpe cresce com o poder da arma
function Poderes.alcance(player: Player, name: string): Vector3
	local m = if name == "brasa" then heats[player] else nil
	return if m then V(0.8, 0, 1.1) * m.count else Vector3.zero
end

function Poderes.arma(player: Player, name: string, target: any, look: Vector3, last: boolean)
	if WEAPON[name] and not target.dead and os.clock() >= target.downUntil and not target.model:GetAttribute("Dormindo") then
		task.spawn(WEAPON[name], player, target, look, last)
	end
end

---------------------------------------------------------------- o que Combate chama

local function ask(list: { [string]: any }, player: Player): (any, BasePart?)
	local name = using(player)
	local act, root = name and list[name], game_.living(player)
	return act, root
end

function Poderes.dash(player: Player)
	local act, root = ask(DASH, player)
	if act and root then
		task.spawn(act, player, root)
	end
end

function Poderes.acertou(player: Player, target: any, damage: number)
	local m = threads[target]
	if m and os.clock() < m.till then
		m.stored += damage
	end
	local hot = player.Character ~= nil and player.Character:GetAttribute("Estilo") == "Fogareu"
	local burn, heat = burns[target], heats[player]
	if fallen(target) then
		if burn or hot then -- caiu em chamas
			spread(if burn then burn.by else player, target, if burn then burn.power else 3)
		end
	elseif hot then
		ignite(player, target, 2 + (if heat then heat.count else 0))
	end
	local act, root = ask(HIT, player)
	if act and root then
		task.spawn(act, player, root, target, damage)
	end
end

-- Devolve o dano que sobra depois do poder.
function Poderes.levou(player: Player, damage: number, look: Vector3): number
	of(player).hurt = os.clock()
	local act, root = ask(HURT, player)
	return if act and root then act(player, root, damage, look) or damage else damage
end

function Poderes.iniciar(lent: any, event: RemoteEvent)
	game_, remote = lent, event
	task.spawn(function() -- a cura do Espinheiro
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local _, humanoid = lent.living(player)
				local m = of(player)
				local heal = humanoid ~= nil and using(player) == "raizes" and os.clock() - m.hurt > 4 and humanoid.Health < humanoid.MaxHealth
				if heal then
					humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.02)
					show(player, "floresce", not m.healing) -- no primeiro segundo, mais flores e o som
				end
				m.healing = heal
			end
		end
	end)
end

return Poderes
