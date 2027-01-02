-- Fogareu: espadao de ferro negro que rachou no fogo. A lamina e um bloco em brasa coberto de placas quebradas, cada uma com a beirada
-- aquecida; um lado corta (-Y, fio incandescente), o outro tem lascas de pedra; a ponta se desfaz em cacos soltos. A guarda e um fogareu
-- de verdade, o cesto de ferro com carvao aceso, com dois bracos torcidos que acabam em chama e uma corrente partida que balanca.
-- Filho de ModelosArmas (ferramentas em T).

local Metal = Enum.Material.Metal
local rgb, V = Color3.fromRGB, Vector3.new
local PI, TAU = math.pi, math.pi * 2

return function(T)
	local p, at, core, claw, ring, turned, wrap = T.p, T.at, T.core, T.claw, T.ring, T.turned, T.wrap
	local HUB = 1.42 -- o meio do cesto
	local TIP, TAIL = 7.15, -2.05
	-- o contorno da lamina, sem o fio: { f, y }, convexo
	local BLADE = { { 1.98, -0.44 }, { 2.3, -0.56 }, { 6.9, -0.6 }, { TIP, -0.5 }, { 6.3, 0.56 }, { 2.3, 0.56 }, { 1.98, 0.44 } }

	-- corta o contorno pela reta que passa em (mf, my); fica o lado de onde a normal (nf, ny) vem
	local function clip(list, mf, my, nf, ny)
		local out = {}
		for i, a in list do
			local b = list[i % #list + 1]
			local u, w = (a[1] - mf) * nf + (a[2] - my) * ny, (b[1] - mf) * nf + (b[2] - my) * ny
			if u <= 0 then
				table.insert(out, a)
			end
			if (u < 0 and w > 0) or (u > 0 and w < 0) then
				local k = u / (u - w)
				table.insert(out, { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k })
			end
		end
		return out
	end
	local function area(list)
		local sum = 0
		for i, a in list do
			local b = list[i % #list + 1]
			sum += a[1] * b[2] - b[1] * a[2]
		end
		return math.abs(sum) / 2
	end

	local function desenho(d)
		local random = Random.new(23)
		local function rnd(a, b)
			return random:NextNumber(a, b)
		end
		local black, coal, stone = { rgb(34, 28, 32) }, { rgb(50, 40, 42) }, { rgb(68, 54, 52) }
		local warm = { rgb(150, 54, 24) } -- a beirada das placas, ainda quente
		local iron, dark = { rgb(74, 66, 70), Metal }, { rgb(40, 34, 38) }
		local copper, leather = { rgb(206, 116, 62), Metal }, { rgb(74, 30, 24) }
		local steel = { rgb(132, 118, 118), Metal }
		local lava, hot = core(rgb(244, 78, 14)), core(rgb(255, 102, 26)) -- o neon puxa o laranja claro para limao: nada acima disto

		-- o bloco em brasa, por baixo de tudo
		d:placa(lava, 0.13, BLADE, { chanfro = 0.02, encolhe = 0.03 })
		-- as placas: cada lado racha do seu jeito (celulas em volta de sementes espalhadas)
		for side = -1, 1, 2 do
			local seeds = {}
			local row, far = 0, 2.3
			while far < 7.05 do -- placas grandes perto da guarda, cada vez menores ate a ponta
				local t = (far - 2.3) / 4.75
				local n = if row % 3 == 2 then 3 elseif row % 4 == 1 then 1 else 2
				for j = 1, n do
					table.insert(seeds, { far + rnd(-0.2, 0.2), -0.5 + (j - 0.5) / n + rnd(-0.16, 0.16) })
				end
				row, far = row + 1, far + 0.66 - 0.26 * t
			end
			for i, s in seeds do
				local cell = BLADE
				for k, o in seeds do
					if k ~= i then
						cell = clip(cell, (s[1] + o[1]) / 2, (s[2] + o[2]) / 2, o[1] - s[1], o[2] - s[2])
					end
				end
				local size = if #cell > 2 then area(cell) else 0
				if size > 0.09 and s[1] > 4.4 and i % 6 == 2 then -- perto da ponta ha placas que se esfarelaram: a brasa aparece entre os cacos
					local inner = {}
					for k = 1, 6 do
						local a = k / 6 * TAU + rnd(-0.3, 0.3)
						inner[k] = { s[1] + math.cos(a) * rnd(0.1, 0.26), s[2] + math.sin(a) * rnd(0.1, 0.22) }
					end
					for k, c in inner do
						local chip = cell
						for j, o in inner do
							if j ~= k then
								chip = clip(chip, (c[1] + o[1]) / 2, (c[2] + o[2]) / 2, o[1] - c[1], o[2] - c[2])
							end
						end
						if #chip > 2 and area(chip) > 0.012 then
							d:placa(if k % 2 == 0 then coal else black, 0.06, chip, { chanfro = 0.018, encolhe = 0.024, x = 0.085 * side })
						end
					end
				elseif size > 0.03 then
					local gap = rnd(0.012, 0.034)
					local high = rnd(0.04, 0.12)
					d:placa(warm, 0.07, cell, { chanfro = 0.02, encolhe = gap, x = 0.075 * side })
					d:placa(if i % 3 == 0 then coal elseif i % 5 == 0 then stone else black, high, cell, { chanfro = 0.035, encolhe = gap + 0.018, x = (0.1 + high / 2) * side })
					if size > 0.2 then -- um talho raso em cada placa grande
						local a, x = rnd(-0.6, 0.6), (0.101 + high) * side
						d:tubo(stone, { p(s[1] - 0.1, s[2] - 0.08 * a, x), p(s[1] + 0.02, s[2] + 0.03, x), p(s[1] + 0.13, s[2] + 0.09 * a, x) }, { 0.003, 0.011, 0.002 }, { lados = 5, passo = 1, chato = 0.5 })
					end
				end
			end
		end
		-- o fio: aco escuro com dentes gastos, e a borda incandescente
		local blunt, heated, glowing = {}, {}, {}
		for i = 0, 15 do
			local f = 2.24 + (6.95 - 2.24) * i / 15
			local bite = (if i % 5 == 2 then 0.075 elseif i % 4 == 1 then 0.03 else 0) * (if i == 0 or i == 15 then 0 else 1)
			local out = 0.77 + 0.03 * math.sin(i * 0.9) - bite
			if i == 0 then
				out = 0.6
			end
			blunt[i + 1] = { f, -out, f, -0.53 }
			heated[i + 1] = { f, -out - 0.012, f, -out + 0.085 }
			glowing[i + 1] = { f, -out - 0.045, f, -out + 0.022 }
		end
		table.insert(blunt, { TIP + 0.1, -0.55, TIP - 0.1, -0.44 })
		table.insert(heated, { TIP + 0.12, -0.555, TIP - 0.02, -0.5 })
		table.insert(glowing, { TIP + 0.16, -0.56, TIP + 0.05, -0.54 })
		d:gume(steel, 0.24, blunt)
		d:gume(warm, 0.125, heated)
		d:gume(hot, 0.065, glowing)
		-- a ponta cortada em diagonal: cacos que se soltaram, com a brasa no meio
		for _, q in { { 6.98, 0.0, 0.15, 24 }, { 6.72, 0.36, 0.17, 40 }, { 7.3, -0.2, 0.1, 10 }, { 7.05, 0.34, 0.085, 62 }, { 6.5, 0.72, 0.1, 50 }, { 7.42, 0.06, 0.055, 30 } } do
			local a, k = math.rad(q[4]), q[3]
			local c, s, x = math.cos(a), math.sin(a), rnd(-0.05, 0.05)
			d:lasca(if k > 0.12 then black else coal, { { q[1] - c * k * 1.1, q[2] - s * k * 1.1, 0.01, 0.01, x }, { q[1] - c * k * 0.2, q[2] - s * k * 0.2, k * 0.62, k * 0.55, x }, { q[1] + c * k * 1.5, q[2] + s * k * 1.5, 0.004, 0.004, x } })
			d:tubo(lava, { p(q[1] - c * k * 0.9, q[2] - s * k * 0.9 - 0.3 * k, x), p(q[1] - c * k * 0.1, q[2] - s * k * 0.1 - 0.5 * k, x), p(q[1] + c * k * 0.9, q[2] + s * k * 0.9 - 0.15 * k, x) }, { 0.004, 0.016, 0.004 }, { lados = 5, passo = 2 })
		end
		-- as lascas do dorso, deitadas para a ponta, com a raiz acesa
		for i, q in { { 2.95, 1 }, { 3.72, 0.78 }, { 4.5, 1.12 }, { 5.36, 0.72 } } do
			local f, k = q[1], q[2]
			d:lasca(if i % 2 == 0 then coal else black, { { f - 0.3, 0.44, 0.06, 0.1 }, { f, 0.58, 0.17 * k, 0.15 }, { f + 0.34 * k, 0.5 + 0.3 * k, 0.12 * k, 0.11 }, { f + 0.95 * k, 0.5 + 0.56 * k, 0.004, 0.004 } })
			for s = -1, 1, 2 do
				d:tubo(lava, { p(f - 0.12, 0.56, 0.13 * s), p(f + 0.1 * k, 0.62 + 0.06 * k, 0.145 * s), p(f + 0.36 * k, 0.56 + 0.26 * k, 0.09 * s), p(f + 0.6 * k, 0.53 + 0.42 * k, 0.03 * s) }, { 0.006, 0.02, 0.012, 0.003 }, { lados = 5, passo = 2 })
			end
		end

		-- a chapa que prende a lamina: ferro com rebites de cobre e uma chama gravada, acesa
		for s = -1, 1, 2 do
			d:placa(iron, 0.09, { { 1.86, -0.4 }, { 2.02, -0.58 }, { 2.36, -0.56 }, { 2.56, -0.3, true }, { 3.04, 0 }, { 2.56, 0.3, true }, { 2.36, 0.56 }, { 2.02, 0.58 }, { 1.86, 0.4 } }, { chanfro = 0.035, x = 0.2 * s })
			d:placa(dark, 0.05, { { 1.98, -0.28 }, { 2.42, -0.22, true }, { 2.8, 0 }, { 2.42, 0.22, true }, { 1.98, 0.28 } }, { chanfro = 0.02, x = 0.25 * s })
			for _, q in { { 2.05, 0.46 }, { 2.3, 0.44 }, { 2.05, -0.46 }, { 2.3, -0.44 } } do
				d:bola(copper, p(q[1], q[2], 0.255 * s), 0.1, nil, 0.6)
			end
			local x = 0.28 * s
			d:tubo(hot, { p(2.04, 0, x), p(2.14, -0.13, x), p(2.32, -0.1, x), p(2.42, 0.02, x), p(2.66, 0.0, x) }, { 0.012, 0.026, 0.024, 0.016, 0.003 }, { lados = 6, passo = 3 })
			d:tubo(hot, { p(2.04, 0, x), p(2.13, 0.12, x), p(2.27, 0.11, x), p(2.36, 0.17, x), p(2.5, 0.12, x) }, { 0.012, 0.024, 0.018, 0.012, 0.003 }, { lados = 6, passo = 3 })
		end

		-- o cesto: dez costelas, tres cintas, e o carvao aceso dentro
		local function rib(f) -- meia largura em y e em x
			local t = math.clamp((f - 0.92) / 1.06, 0, 1)
			return 0.15 + 0.4 * math.sin(math.min(1, t * 1.15) * PI / 2) + 0.04 * t, 0.15 + 0.28 * math.sin(t * PI * 0.86)
		end
		local function spot(f, a, push)
			local y, x = rib(f)
			return p(f, math.cos(a) * (y + (push or 0)), math.sin(a) * (x + (push or 0)))
		end
		for i = 0, 9 do
			local a, list, radii = (i + 0.5) / 10 * TAU, {}, {}
			for k = 0, 8 do
				local f = 0.93 + 1.02 * k / 8
				list[k + 1], radii[k + 1] = spot(f, a), 0.036 + 0.012 * math.sin(k / 8 * PI)
			end
			d:tubo(iron, list, radii, { lados = 7, passo = 2 })
		end
		for _, f in { 1.12, 1.46, 1.8 } do
			local list = {}
			for i = 0, 28 do
				list[i + 1] = spot(f, i / 28 * TAU, 0.022)
			end
			d:tubo(if f == 1.46 then copper else dark, list, 0.04, { lados = 6, passo = 1 })
			if f ~= 1.46 then
				for i = 0, 9 do
					d:bola(copper, spot(f, (i + 0.5) / 10 * TAU, 0.05), 0.065, nil, 0.5)
				end
			end
		end
		d:bola(hot, at(HUB), V(0.5, 0.66, 0.72), function(dir)
			return 1 + 0.14 * math.noise(dir.X * 2.3, dir.Y * 2.3, dir.Z * 2.3 + 4)
		end)
		for i = 0, 12 do -- pedacos de carvao
			local a, f = i * 2.4, 1.1 + 0.66 * ((i * 0.618) % 1)
			local y, x = rib(f)
			local c, s = math.cos(a) * (y - 0.13), math.sin(a) * (x - 0.1)
			local dir = random:NextUnitVector() * rnd(0.07, 0.11)
			d:prisma(if i % 2 == 0 then black else coal, { p(f, c, s) - dir, p(f, c, s) + dir * 0.2, p(f, c, s) + dir }, { 0.05, 0.105, 0.035 }, 5, rnd(0, 1))
		end

		-- os bracos da guarda: duas varas torcidas, uma de ferro e uma de cobre, que acabam em chama
		for s = -1, 1, 2 do
			local line = { p(1.3, 0.4 * s), p(1.3, 0.72 * s), p(1.42, 1.06 * s), p(1.72, 1.36 * s) }
			local path = T.Malhas.spline(line, 8)
			for k = 0, 2 do
				local strand = {}
				for i, q in path do
					local way = (path[math.min(#path, i + 1)] - path[math.max(1, i - 1)]).Unit
					local out = way:Cross(V(1, 0, 0)).Unit
					local a = i * 0.72 + k / 3 * TAU
					strand[i] = q + (out * math.cos(a) + V(1, 0, 0) * math.sin(a)) * 0.062
				end
				d:tubo(if k == 0 then copper else iron, strand, if k == 0 then 0.04 else 0.058, { lados = 7, passo = 1 })
			end
			for _, q in { { 1.3, 0.56 }, { 1.64, 1.29 } } do
				d:bola(dark, CFrame.new(p(q[1], q[2] * s)), V(0.27, 0.2, 0.27), nil, 1)
				d:argola(copper, at(q[1], q[2] * s) * CFrame.Angles(PI / 2, 0, 0) * CFrame.Angles(if q[1] > 1.5 then 0.9 * s else 0, 0, 0), 0.135, 0.028, 14)
			end
			-- a chama de ferro: tres linguas em volta de um miolo aceso
			d:lasca(iron, { { 1.66, 1.3 * s, 0.07, 0.07 }, { 1.98, 1.56 * s, 0.15, 0.11 }, { 2.36, 1.62 * s, 0.1, 0.08 }, { 2.86, 1.42 * s, 0.004, 0.004 } })
			d:lasca(dark, { { 1.72, 1.42 * s, 0.05, 0.06 }, { 1.92, 1.76 * s, 0.1, 0.08 }, { 2.16, 1.94 * s, 0.06, 0.05 }, { 2.52, 1.9 * s, 0.004, 0.004 } })
			d:lasca(dark, { { 1.72, 1.26 * s, 0.05, 0.06 }, { 2, 1.3 * s, 0.08, 0.07 }, { 2.36, 1.2 * s, 0.004, 0.004 } })
			for x = -1, 1, 2 do
				d:tubo(lava, { p(1.78, 1.4 * s, 0.085 * x), p(2, 1.57 * s, 0.112 * x), p(2.34, 1.61 * s, 0.084 * x), p(2.7, 1.5 * s, 0.03 * x) }, { 0.008, 0.024, 0.016, 0.003 }, { lados = 5, passo = 2 })
			end
		end

		-- a corrente partida: pende do braco de tras
		local hinge = CFrame.new(p(1.24, 0.98))
		local link, cuff = { iron[1], Metal, nil, nil, hinge }, { dark[1], nil, nil, nil, hinge }
		for i = 0, 4 do
			local f = 1.14 - i * 0.185
			local list = {}
			for k = 0, 16 do
				local a = k / 16 * TAU
				local u, w = math.cos(a) * 0.062, math.sin(a)
				list[k + 1] = if i % 2 == 0 then p(f + 0.06 * w + 0.045 * math.sign(w) * math.abs(w), 0.98 + u) else p(f + 0.06 * w + 0.045 * math.sign(w) * math.abs(w), 0.98, u)
			end
			d:tubo(link, list, 0.024, { lados = 6, passo = 1 })
		end
		local open = {} -- a algema aberta na ponta
		for k = 0, 14 do
			local a = PI / 2 + 0.5 + k / 14 * (TAU - 1.5)
			open[k + 1] = p(0.06 + math.sin(a) * 0.15, 0.98 + math.cos(a) * 0.15)
		end
		d:tubo(cuff, open, 0.045, { lados = 7, passo = 1 })

		-- o cabo: couro vermelho escuro, arame de cobre, virolas de ferro
		local list, radii = {}, {}
		for i = 0, 10 do
			list[i + 1], radii[i + 1] = p(0.95 + (TAIL - 0.95) * i / 10), 0.115
		end
		d:tubo(dark, list, radii, { lados = 12, passo = 2 })
		turned(d, iron, { { 1.02, 0.17 }, { 0.94, 0.23 }, { 0.84, 0.2 }, { 0.76, 0.15 } }, 16)
		wrap(d, leather, 0.74, -1.66, 0.14, 15)
		T.braid(d, copper, 0.72, -1.64, 0.15, 6, 0.017)
		for _, f in { 0.78, -0.46, -1.7 } do
			ring(d, if f == -0.46 then copper else iron, f, 0.145, 0.045)
		end
		-- o pomo: uma brasa presa por seis garras
		turned(d, iron, { { -1.72, 0.13 }, { -1.82, 0.22 }, { -1.92, 0.2 }, { -1.98, 0.14 } }, 14)
		d:bola(hot, at(TAIL - 0.2), V(0.36, 0.36, 0.42), function(dir)
			return 1 + 0.16 * math.noise(dir.X * 2.6 + 9, dir.Y * 2.6, dir.Z * 2.6)
		end, 0.9)
		for i = 0, 5 do
			local a = i / 6 * TAU
			local c, k = math.cos(a), math.sin(a)
			claw(d, if i % 2 == 0 then iron else dark, p(TAIL + 0.08, c * 0.16, k * 0.16), p(TAIL - 0.2, c * 0.24, k * 0.24), p(TAIL - 0.52, c * 0.05, k * 0.05), 0.05)
		end
	end

	return { bainha = T.onBack(3.4), cor = rgb(44, 36, 40), brilho = p(HUB), fio = { p(2.3, -0.66), p(TIP, -0.56) }, desenho = desenho }
end
