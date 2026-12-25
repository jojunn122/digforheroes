-- Как ходят боты в данже: из красной зоны уходят, иначе идут к мобу. Общее для bot.luau и duel.luau
-- react: через сколько секунд бот замечает зону. inside(точка): не выпускает из арены
return function(E, S, react, inside)
	local V3 = E.env.Vector3
	local Shapes, List = E.req(S.SkillShapes), E.req(S.Foes).List
	local P = { zones = {} }
	-- сюда идёт всё, что сервер шлёт в S2C
	function P.hear(k, _, b, c, d, _, f)
		local shapes, delay, pool = nil, nil, 0
		if k == "dCast" then
			shapes, delay = b, f
		elseif k == "dFoe" and b ~= "dash" then
			-- лужа чернил остаётся лежать: из неё тоже надо выйти
			shapes, delay, pool = c, d, List[b] and List[b].life or 0
		else
			return
		end
		local last = 0
		for _, s in shapes do last = math.max(last, s.t or 0) end
		table.insert(P.zones, { shapes, E.now + delay + last + pool, E.now + react })
	end
	-- куда идти из pos. mob: место ближайшего врага. nil: стоять
	function P.go(pos, mob)
		local seen = {}
		for i = #P.zones, 1, -1 do
			local z = P.zones[i]
			if z[2] < E.now then table.remove(P.zones, i) elseif E.now >= z[3] then table.insert(seen, z[1]) end
		end
		local function hot(q, pad) for _, z in seen do if Shapes.hits(z, q, pad, true) then return true end end; return false end
		-- зон бывает несколько сразу: точка безопасна, если не попадает ни в одну из замеченных
		if hot(pos, 1) then
			local want, dd
			for a = 0, 15 do for _, r in { 6, 12, 18, 24 } do
				local q = inside(pos + V3.new(math.cos(a / 8 * math.pi) * r, 0, math.sin(a / 8 * math.pi) * r))
				if (not dd or r < dd) and not hot(q, 1.5) then want, dd = q, r end
			end end
			return want or mob
		end
		if seen[1] then
			-- зона есть, но не под нами: идём к врагу, если шаг безопасен, иначе ждём
			local d = mob and V3.new(mob.X - pos.X, 0, mob.Z - pos.Z)
			return d and d.Magnitude > 1 and not hot(pos + d.Unit * 4, 1.5) and mob or nil
		end
		return mob
	end
	return P
end
