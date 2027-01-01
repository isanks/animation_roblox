--!strict
-- O que cada pessoa tem e o que esta usando. Os clientes leem por atributos do jogador: Tem_<id> = guardado na mochila
-- (vale tambem para as armas escondidas, Tem_Geada) e Usa_<lugar> = id do item em uso. A tela pede mudancas pelo
-- RemoteEvent Combate.Mochila: ("usar", id) ou ("tirar", lugar). Ainda nao fica salvo entre uma partida e outra.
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
