-- Previa de um ciclo inteiro: uma fila de bonecos por linha { animacao, giro }, cada um numa fase do ciclo, sobre o chao.
-- Laranja = lado esquerdo, azul = direito. require(modulo:Clone())({ { "AndarLivre", -90 } }, 8). Apagar workspace.Previa no fim.
local rgb = Color3.fromRGB
local COLORS = {
	Torso = rgb(226, 226, 232),
	Head = rgb(250, 220, 180),
	["Left Arm"] = rgb(240, 150, 90),
	["Left Leg"] = rgb(230, 110, 70),
	["Right Arm"] = rgb(110, 170, 240),
	["Right Leg"] = rgb(70, 120, 220),
}
return function(rows, n)
	local old = workspace:FindFirstChild("Previa")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Previa", workspace
	for r, row in rows do
		local y = 400 + (#rows - r) * 7.4
		local base = Instance.new("Part")
		base.Size, base.CFrame, base.Anchored, base.Color, base.Material, base.Parent = Vector3.new(n * 5.2 + 4, 0.2, 5), CFrame.new(0, y - 3.1, 0), true, rgb(90, 96, 112), Enum.Material.SmoothPlastic, folder
		local name = row[1]
		local kfs = game.ReplicatedStorage.Animacoes[name]:GetKeyframes()
		table.sort(kfs, function(a, b)
			return a.Time < b.Time
		end)
		for i = 0, n - 1 do
			local c = game.StarterPlayer.StarterCharacter:Clone()
			for _, d in c:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("Humanoid") or d:IsA("Highlight") then
					d:Destroy()
				end
			end
			c.Espada:Destroy()
			for limb, color in COLORS do
				c[limb].Color = color
			end
			local poses = {}
			for _, p in kfs[1 + math.floor(i / n * (#kfs - 1) + 0.5)]:GetDescendants() do
				poses[p.Name] = p.CFrame
			end
			c.HumanoidRootPart.Anchored = true
			c.HumanoidRootPart.CFrame = CFrame.new((i - (n - 1) / 2) * 5.2, y, 0) * CFrame.Angles(0, math.rad(row[2]), 0)
			c.Parent = folder
			for _, j in c:GetDescendants() do
				local pose = j:IsA("Motor6D") and j.Part1 and poses[j.Part1.Name]
				if pose then
					j.C0 *= pose
				end
			end
		end
	end
	return #rows
end
