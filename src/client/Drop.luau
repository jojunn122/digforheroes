-- ПАДЕНИЕ НА ЗЕМЛЮ. Огонь, лужи, гарь и трещины лежат на блоках. Блок сломали: всё, что лежало на нём, падает ниже.
-- Каждый предмет сам ищет землю под собой, поэтому край лужи может упасть в яму, а середина останется наверху.
-- За кадр пускаем немного лучей по очереди: на телефоне меньше.
return function(kit)
	local Drop = {}
	local GRAVITY, DEPTH = 95, 70
	local RAYS = kit.QUALITY < 1 and 16 or 28
	local list, turn = {}, 0

	-- o: pos (точка на земле), move(dy) (сдвинуть вниз, dy < 0), land(speed) (упал), life (секунд, nil = пока не o.dead)
	function Drop.add(o)
		-- срок считаем по часам, а не по кадрам: на стоп-кадре детали всё равно вовремя уходят в пул
		o.v, o.till = 0, o.life and os.clock() + o.life
		table.insert(list, o)
		return o
	end
	-- обычная деталь: просто едет вниз. q2: второй слой той же фигуры, луч на двоих один
	function Drop.part(q, life, q2)
		return Drop.add({ pos = q.CFrame.Position, life = life, move = function(dy)
			q.CFrame += Vector3.new(0, dy, 0)
			if q2 then
				q2.CFrame += Vector3.new(0, dy, 0)
			end
		end })
	end

	function Drop.step(dt)
		local now = os.clock()
		for i = #list, 1, -1 do
			local o = list[i]
			if o.dead or (o.till and now >= o.till) then
				list[i] = list[#list]
				list[#list] = nil
			end
		end
		if dt <= 0 then
			return
		end
		local n = #list
		for _ = 1, math.min(RAYS, n) do
			turn = turn % n + 1
			local o = list[turn]
			local g = kit.ground(o.pos, DEPTH)
			-- земли нет (сцена катсцены, край карты): остаётся на месте
			o.goal = g and g.Y < o.pos.Y - 0.35 and g.Y or nil
		end
		for _, o in list do
			if o.goal then
				o.v += GRAVITY * dt
				local dy = -math.min(o.v * dt, o.pos.Y - o.goal)
				o.pos += Vector3.new(0, dy, 0)
				o.move(dy)
				if o.pos.Y <= o.goal + 0.01 then
					local v = o.v
					o.goal, o.v = nil, 0
					if o.land then
						o.land(v)
					end
				end
			end
		end
	end
	function Drop.count()
		return #list
	end
	return Drop
end
