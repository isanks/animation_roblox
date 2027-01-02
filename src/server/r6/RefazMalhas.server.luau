--!strict
-- As malhas lisas sao criadas por codigo e nao ficam no arquivo do lugar: a cada partida o servidor as refaz aqui.
-- O arquivo guarda pecas que apontam para malhas que ja nao existem. Se o cliente pedir uma delas (uma lanterna da vila), a
-- fila de carregamento dele trava e nenhuma malha nova chega: por isso as velhas saem todas antes de alguem entrar.
-- No jogo publicado precisa de Allow Mesh / Image APIs (Game Settings > Security). Destino: ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
for _, place in { ReplicatedStorage, game:GetService("StarterPlayer") } :: { Instance } do
	for _, old in place:GetDescendants() do
		if old:IsA("MeshPart") and old:GetAttribute("Malha") then
			old:Destroy()
		end
	end
end
local village = workspace:FindFirstChild("Nevasca")
local Mapa = require(ServerStorage:WaitForChild("ModelosMapa") :: ModuleScript) :: any
if village then
	Mapa.limpar(village)
end

local Esqueletos = require(ServerStorage:WaitForChild("ModelosEsqueletos") :: ModuleScript) :: any

local Armas = require(ServerStorage:WaitForChild("ModelosArmas") :: ModuleScript) :: any

-- a arma e, nas adagas, a peca da outra mao
local function rearm(handle: Instance, name: string)
	local second = handle:FindFirstChild("Esquerda")
	for _, piece in { handle, second } :: { Instance } do
		local ok, why = pcall(Armas.montar, piece, name)
		if not ok then
			warn("Malhas: nao consegui refazer " .. name .. ": " .. tostring(why))
		end
	end
end

local starter = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacter")
local first = starter and starter:FindFirstChild("Espada")
if first then
	rearm(first, "Espada")
	for _, player in Players:GetPlayers() do -- quem entrou antes de ficar pronto
		local held = player.Character and player.Character:FindFirstChild("Espada")
		if held then
			rearm(held, (player.Character :: Model):GetAttribute("Estilo") or "Espada")
		end
	end
end
-- Os modelos pesados (memoria e tempo) so sao feitos quando alguem os quer (atributo Pedida), um de cada vez.
local heavy: { () -> () } = {}
local function onDemand(model: Instance, work: () -> ())
	model:SetAttribute("Espera", true)
	local function ask()
		if not model:GetAttribute("Pedida") or not model:GetAttribute("Espera") then
			return
		end
		model:SetAttribute("Espera", nil)
		table.insert(heavy, work)
		if #heavy == 1 then -- ninguem trabalhando na fila
			task.spawn(function()
				while heavy[1] do
					heavy[1]()
					task.wait(0.2)
					table.remove(heavy, 1)
				end
			end)
		end
	end
	model:GetAttributeChangedSignal("Pedida"):Connect(ask)
	ask()
end
-- cada modelo na sua tarefa: quase todo o tempo e espera do Roblox, entao juntos levam metade. Pronta = ja se pode copiar.
-- O task.wait() no fim de cada volta nao e enfeite: sem ele o comeco de todos os modelos conta como uma corrida so, que num PC
-- ocupado passa do limite de tempo do Roblox. A fila e cortada ali, e os que faltam (os chefes) nunca ficam prontos.
local weapons = ReplicatedStorage:WaitForChild("ArmasModelos")
for _, handle in weapons:GetChildren() do
	local function make()
		rearm(handle, handle.Name)
		handle:SetAttribute("Pronta", true)
	end
	if table.find(Armas.PESADAS, handle.Name) then
		onDemand(handle, make)
	else
		task.spawn(make)
		task.wait()
	end
end
-- quem ganha uma arma da colecao ja a encontra pronta na mochila
local function follow(player: Player)
	for _, name in Armas.PESADAS do
		local function won()
			local model = weapons:FindFirstChild(name)
			if model and player:GetAttribute("Tem_" .. name) then
				model:SetAttribute("Pedida", true)
			end
		end
		player:GetAttributeChangedSignal("Tem_" .. name):Connect(won)
		won()
	end
end
Players.PlayerAdded:Connect(follow)
for _, player in Players:GetPlayers() do
	follow(player)
end

-- as armaduras; enquanto uma nao fica pronta, Mochila espera por ela (e marca Pedida nos conjuntos completos, que sao pesados)
local Armaduras = require(ServerStorage:WaitForChild("ModelosArmaduras") :: ModuleScript) :: any
local function remake(model: Instance)
	local ok, why = pcall(Armaduras.montar, model)
	if not ok then
		warn("Malhas: nao consegui refazer " .. model.Name .. ": " .. tostring(why))
	end
	model:SetAttribute("Pronta", true)
end
for _, model in ReplicatedStorage:WaitForChild("ArmadurasModelos"):GetChildren() do
	if table.find(Armaduras.PESADAS, model.Name) then
		onDemand(model, function()
			remake(model)
		end)
	else
		task.spawn(remake, model)
		task.wait()
	end
end

-- as pecas que os efeitos copiam: as pedras, o gelo da Geada e as raizes do Espinheiro
for place, source in { PecasPedra = "ModelosPedras", PecasGeada = "ModelosGeada", PecasRaizes = "ModelosRaizes" } do
	local Pecas = require(ServerStorage:WaitForChild(source) :: ModuleScript) :: any
	for _, model in ReplicatedStorage:WaitForChild(place):GetChildren() do
		task.spawn(function()
			local ok, why = pcall(Pecas.montar, model)
			if not ok then
				warn("Malhas: nao consegui refazer " .. model.Name .. ": " .. tostring(why))
			end
		end)
		task.wait()
	end
end

-- as pecas lisas da Vila da Nevasca (neve, pinheiros, pingentes)
task.spawn(function()
	if village then
		local ok, why = pcall(Mapa.refazer, village)
		if not ok then
			warn("Malhas: nao consegui refazer a vila: " .. tostring(why))
		end
	end
end)

local Ocos = require(ServerStorage:WaitForChild("ModelosInimigos") :: ModuleScript) :: any
for folder, maker in { InvocadosModelos = Esqueletos, InimigosModelos = Ocos } :: { [string]: any } do
	for _, model in ReplicatedStorage:WaitForChild(folder):GetChildren() do
		task.spawn(function()
			local ok, why = pcall(maker.vestir, model)
			if not ok then
				warn("Malhas: nao consegui refazer " .. model.Name .. ": " .. tostring(why))
			end
			model:SetAttribute("Pronta", true) -- no meio do trabalho o modelo fica em tamanho 1; ver Masmorra.liberar
		end)
		task.wait()
	end
end
