-- Previa parada de animacoes: uma fila de bonecos em workspace.Previa, cada um num segundo da animacao, com a arma na mao.
-- require(modulo:Clone())(arma, { { "Animacao", segundo, giro }, ... }, porLinha). Apagar workspace.Previa no fim.
return function(weapon, shots, columns, gap)
	local old = workspace:FindFirstChild("Previa")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Previa", workspace
	columns, gap = columns or 6, gap or 9
	local base = Instance.new("Part")
	base.Size, base.CFrame, base.Anchored, base.Color, base.Material, base.Parent = Vector3.new(200, 1, 120), CFrame.new(0, 396.5, 0), true, Color3.fromRGB(150, 156, 170), Enum.Material.SmoothPlastic, folder
	-- as malhas so existem com o lugar aberto: a copia desta sessao fica em CoreGui, fora do arquivo
	local store = game:GetService("CoreGui")
	local model = store:FindFirstChild("Previa" .. weapon)
	if not model then
		model = game.ReplicatedStorage.ArmasModelos:FindFirstChild(weapon)
		model = if model then model:Clone() else game.ReplicatedStorage.ArmasModelos.Minguante:Clone()
		model.Name, model.Parent = "Previa" .. weapon, folder
		require(game.ServerStorage.ModelosArmas:Clone()).montar(model, weapon)
		model.Parent = store
	end
	for i, shot in shots do
		local c = game.StarterPlayer.StarterCharacter:Clone()
		for _, d in c:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Humanoid") then
				d:Destroy()
			end
		end
		c.Espada:Destroy()
		local handle = model:Clone()
		handle.Name, handle.Parent = "Espada", c
		local col, row = (i - 1) % columns, (i - 1) // columns
		local at = CFrame.new((columns / 2 - 0.5 - col) * gap, 400, row * gap) * CFrame.Angles(0, math.rad(shot[3] or 0), 0)
		local ks = game.ReplicatedStorage.Animacoes[shot[1]]
		local best
		for _, kf in ks:GetKeyframes() do
			if not best or math.abs(kf.Time - shot[2]) < math.abs(best.Time - shot[2]) then
				best = kf
			end
		end
		local poses = {}
		for _, p in best:GetDescendants() do
			poses[p.Name] = p.CFrame
		end
		c.HumanoidRootPart.Anchored = true
		c.HumanoidRootPart.CFrame = at
		local grip = c["Right Arm"].Punho
		c.Torso.Bainha.Enabled = false
		grip.Part1, grip.Enabled = handle, true
		c.Parent = folder
		for _, m in c:GetDescendants() do
			if m:IsA("Motor6D") and m.Part1 and poses[m.Part1.Name] then
				m.C0 = m.C0 * poses[m.Part1.Name]
			end
		end
	end
	return #shots
end
