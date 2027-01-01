--!strict
-- O que cada pessoa tem e o que esta usando. Os clientes leem por atributos do jogador: Tem_<id> = guardado na mochila
-- (vale tambem para as armas escondidas, Tem_Geada) e Usa_<lugar> = id do item em uso. A tela pede mudancas pelo
-- RemoteEvent Combate.Mochila: ("usar", id) ou ("tirar", lugar). Ainda nao fica salvo entre uma partida e outra.
-- O que esta em uso aparece no corpo: modelos Veste<lugar> dentro do personagem, copiados de ReplicatedStorage.ArmadurasModelos.
-- Destino: ServerScriptService

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Itens = require(ReplicatedStorage:WaitForChild("Itens") :: ModuleScript) :: any

local Mochila = {}
local BASE = 100 -- vida sem nenhum item

local byId: { [string]: any } = {}
for _, item in Itens.LISTA do
	byId[item.id] = item
end
local function using(player: Player, where: string): any?
	return byId[(player:GetAttribute("Usa_" .. where) :: string?) or ""]
end

local THICK: { [string]: number } = { Couraca = 0.26, Manto = 0.42 } -- quanto a arma guardada se afasta das costas

-- Poe a arma guardada por cima da armadura e da capa. Combate chama quando troca de arma (atributo Base = lugar sem roupa).
function Mochila.encostar(character: Model)
	local torso = character:FindFirstChild("Torso")
	local back = (character:GetAttribute("Recuo") :: number?) or 0
	local away = CFrame.new(0, 0, back) * CFrame.Angles(-0.8 * math.max(0, back - 0.26), 0, 0) -- a capa abre embaixo: a ponta se afasta mais
	for _, name in { "Bainha", "BainhaE" } do
		local weld = torso and torso:FindFirstChild(name)
		if weld and weld:IsA("Weld") then
			if not weld:GetAttribute("Base") then
				weld:SetAttribute("Base", weld.C0)
			end
			weld.C0 = away * (weld:GetAttribute("Base") :: CFrame)
		end
	end
end

-- Um elmo fechado esconde cabelo, chapeu e mascara; sem ele, tudo volta. O que chega depois (a skin demora) tambem passa aqui.
local function hair(character: Model)
	local head, covered = character:FindFirstChild("Head"), character:GetAttribute("ElmoFechado") == true
	for _, a in character:GetChildren() do
		local handle = a:IsA("Accessory") and a:FindFirstChild("Handle")
		local weld = handle and handle:FindFirstChild("AccessoryWeld")
		if handle and handle:IsA("BasePart") and weld and weld:IsA("Weld") and weld.Part1 == head then
			local before = handle:GetAttribute("Antes") :: number?
			if covered and not before then
				handle:SetAttribute("Antes", handle.Transparency)
				handle.Transparency = 1
			elseif not covered and before then
				handle.Transparency = before
				handle:SetAttribute("Antes", nil)
			end
		end
	end
end

-- Veste no personagem o modelo de cada item em uso e tira o que saiu.
local waiting: { [Player]: boolean } = {} -- uma so volta marcada por pessoa: com tres pecas atrasadas, os pedidos se multiplicavam sem fim
function Mochila.vestir(player: Player)
	local character, models = player.Character, ReplicatedStorage:FindFirstChild("ArmadurasModelos")
	if not character or not models then
		return
	end
	local back = 0
	for _, where in Itens.LUGARES do
		local item, name = using(player, where.id), "Veste" .. where.id
		local old, source = character:FindFirstChild(name), item and models:FindFirstChild(item.id)
		if source and not source:GetAttribute("Pronta") then -- as malhas ainda estao sendo feitas: volta daqui a pouco
			source:SetAttribute("Pedida", true)
			if not waiting[player] then
				waiting[player] = true
				task.delay(0.5, function()
					waiting[player] = nil
					if player.Parent then
						Mochila.vestir(player)
					end
				end)
			end
			source = nil
		end
		if source then
			back = math.max(back, item.recuo or THICK[where.id] or 0)
		end
		if where.id == "Coroa" then
			character:SetAttribute("ElmoFechado", source ~= nil and item.fechado == true)
		end
		if old and source and old:GetAttribute("Item") == source.Name then
			continue
		end
		if old then
			old:Destroy()
		end
		if source then
			local copy = source:Clone()
			copy.Name = name
			copy:SetAttribute("Item", source.Name)
			copy:SetAttribute("Pronta", nil)
			for _, base in copy:GetChildren() do
				local limb = character:FindFirstChild(base.Name)
				if limb and limb:IsA("BasePart") and base:IsA("BasePart") then
					local weld = Instance.new("Weld")
					weld.Name, weld.Part0, weld.Part1, weld.Parent = "Corpo", limb, base, base
				end
			end
			copy.Parent = character
		end
	end
	character:SetAttribute("Recuo", back)
	Mochila.encostar(character)
	hair(character)
	if not character:GetAttribute("OlhaCabelo") then
		character:SetAttribute("OlhaCabelo", true)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Accessory") then
				task.wait(0.1) -- a solda chega logo depois
				hair(character)
			end
		end)
	end
end

-- Soma o que esta em uso. Chamar tambem quando o personagem renasce.
function Mochila.aplicar(player: Player)
	local dano, vida, guarda, furto = 0, 0, 0, 0
	for _, where in Itens.LUGARES do
		local item = using(player, where.id)
		if item then
			dano += item.dano or 0
			vida += item.vida or 0
			guarda += item.guarda or 0
			furto += item.furto or 0
		end
	end
	player:SetAttribute("BonusDano", dano)
	player:SetAttribute("BonusGuarda", guarda)
	player:SetAttribute("BonusFurto", furto)
	Mochila.vestir(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		-- a fracao de vida fica igual: trocar de item no meio da luta nao cura
		local ratio = humanoid.Health / math.max(1, humanoid.MaxHealth)
		humanoid.MaxHealth = BASE + vida
		humanoid.Health = math.max(1, ratio * humanoid.MaxHealth)
	end
end

local function put(player: Player, where: string, item: any?)
	player:SetAttribute("Usa_" .. where, if item then item.id else nil)
	Mochila.aplicar(player)
end

function Mochila.tem(player: Player, id: string): boolean
	return player:GetAttribute("Tem_" .. id) == true
end

-- Guarda um item. Um melhor que o do mesmo lugar ja vai para o corpo. Devolve "novo", "usando" ou "repetido".
function Mochila.dar(player: Player, item: any): string
	if Mochila.tem(player, item.id) then
		return "repetido"
	end
	player:SetAttribute("Tem_" .. item.id, true)
	local models = ReplicatedStorage:FindFirstChild("ArmadurasModelos")
	local source = models and models:FindFirstChild(item.id)
	if source then
		source:SetAttribute("Pedida", true) -- RefazMalhas so monta os conjuntos pesados quando alguem os tem
	end
	local old = using(player, item.onde)
	if not old or item.raridade > old.raridade then
		put(player, item.onde, item)
		return "usando"
	end
	return "novo"
end

function Mochila.iniciar(folder: Instance)
	local remote = Instance.new("RemoteEvent")
	remote.Name, remote.Parent = "Mochila", folder
	remote.OnServerEvent:Connect(function(player: Player, act: unknown, what: unknown)
		if type(what) ~= "string" then
			return
		end
		if act == "usar" and byId[what] and Mochila.tem(player, what) then
			put(player, byId[what].onde, byId[what])
		elseif act == "tirar" and using(player, what) then
			put(player, what, nil)
		end
	end)
end

return Mochila
