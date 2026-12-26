-- Быстро попасть в настоящий данж: прокопаться до первого входа и войти. Общее для film.luau, duel.luau и den.luau
-- hero: кто в данже босс (таблица героя), opts.keep(o): поправить настройки данжа до его создания. Вернёт данж и его настройки
-- spot: копать не с середины, а в стороне (второй раз в той же шахте), сдвиг по x и z
return function(E, game, hero, keep, spot)
	local V3, CF = E.env.Vector3, E.CF
	local Srv = game.ServerScriptService.Server
	local Dungeon, Mine = E.req(Srv.Dungeon), E.req(Srv.Mine)
	local root, C2S = E.player.Character.HumanoidRootPart, game.ReplicatedStorage.C2S
	local made, opts, mine
	local new0, shapes0 = Dungeon.new, Mine.damageShapes
	Dungeon.new = function(o) opts = o; if keep then keep(o) end; made = new0(o); return made end
	Mine.damageShapes = function(self, ...) mine = self; return shapes0(self, ...) end
	local org
	for _, plot in game.Workspace.Plots:GetChildren() do -- своя делянка: та, над которой стоит игрок после входа
		local at = plot:GetAttribute("Origin")
		if at and (not org or V3.new(at.X - root.CFrame.X, 0, at.Z - root.CFrame.Z).Magnitude < V3.new(org.X - root.CFrame.X, 0, org.Z - root.CFrame.Z).Magnitude) then org = at end
	end
	root.CFrame = CF.new(org + V3.new(spot and spot[1] or 0, 4, spot and spot[2] or 0))
	for n = 0, 200 do -- шахта 600 м, данж в среднем раз в 30 м, а колодец узкий
		for _, c in mine and mine.cells or {} do
			if not made and c and c.kind == "gate" then
				c.hero = hero
				root.CFrame = CF.new(mine:pos(c.x, c.y, c.z) + V3.new(0, 6, 0)); E.step(0.1)
				C2S:FireServer("gate", c.k); E.step(0.1)
			end
		end
		if made then break end
		C2S:FireServer("skill", n % 4 + 1, root.CFrame.Position - V3.new(0, 4, 0))
		for _ = 1, 60 do E.step(0.1) end
	end
	Dungeon.new, Mine.damageShapes = new0, shapes0
	assert(made, "no dungeon")
	return made, opts
end
