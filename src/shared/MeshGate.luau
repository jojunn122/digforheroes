-- ОЧЕРЕДЬ НА СБОРКУ СЕТОК, одна на всю игру. У клиента есть место примерно на 8 пустых EditableMesh сразу, девятая выходит nil
-- (видно в Studio у владельца, 2027-01-02: таверна, торговцы и эффекты ломались до конца игры). Поэтому CreateEditableMesh зовёт ТОЛЬКО этот файл.
-- run: построить и отпустить. Одновременно строятся BAKE штук, остальные ждут. Места нет: ждём и пробуем снова, а не ломаемся.
-- settle: сетка, точки которой будут двигаться. Меняем её на копию постоянного размера: та занимает столько, сколько в ней точек, а не целое место.
-- Копия не вышла: живых сеток остаётся не больше LIVE, дальше ошибка, и тот, кто просил, рисует запасной вид.
local AssetService = game:GetService("AssetService")

local Gate = { BAKE = 3, LIVE = 3, ROOM = 5, busy = 0, units = 0, full = 0, built = 0, waited = 0, fixed = nil }
Gate.rank = {} -- [имя набора] = очередь: меньше, раньше. Не записан: 5
local line, turn = {}, 0
local owned = {} -- [tag] = { сетка -> сколько места занимает }
local drops = {} -- [tag] = функция, которая отпускает все его сетки и возвращает true (false: сейчас рисует, нельзя)

-- какие наборы нужны прямо сейчас: герой игрока и его мир. Остальные соберутся потом
function Gate.hurry(names, rank)
	for _, name in names do
		Gate.rank[name] = math.min(rank, Gate.rank[name] or 99)
	end
end
function Gate.calm(rank) -- забыть прежнюю спешку этого уровня
	for name, r in Gate.rank do
		if r == rank then
			Gate.rank[name] = 4 -- был чьим-то первым: пусть соберётся раньше чужих
		end
	end
end

local function first(me, queue)
	local mine = Gate.rank[me.name] or 5
	for _, o in queue do
		local r = Gate.rank[o.name] or 5
		if o ~= me and (r < mine or r == mine and o.n < me.n) then
			return false
		end
	end
	return true
end
-- НАБОРЫ ЦЕЛИКОМ: сразу в работе не больше KITS, остальные ждут своей очереди. Иначе 90 наборов считали бы понемногу каждый кадр, и игра бы дёргалась
Gate.KITS = 3
local active, hall = 0, {}
function Gate.enter(name)
	turn += 1
	local me = { name = name, n = turn }
	table.insert(hall, me)
	while active >= Gate.KITS or not first(me, hall) do
		task.wait()
	end
	table.remove(hall, table.find(hall, me))
	active += 1
end
function Gate.exit()
	active -= 1
end
-- сколько наборов ещё не готово
function Gate.left()
	return active + #hall
end

local function leave(me)
	table.remove(line, table.find(line, me))
end
-- чужое, что можно отпустить ради этого набора
local function evict(name)
	for tag, drop in drops do
		if tag ~= name and owned[tag] and next(owned[tag]) then
			if drop() then
				return true
			end
		end
	end
	return false
end
local function open(name)
	turn += 1
	local me = { name = name, n = turn }
	table.insert(line, me)
	local lonely = 0
	while true do
		if Gate.busy < Gate.BAKE and first(me, line) then
			local ok, em = pcall(function()
				return AssetService:CreateEditableMesh()
			end)
			if not ok then -- Mesh API выключен
				leave(me)
				error(em, 0)
			elseif em then
				leave(me)
				Gate.busy += 1
				return em
			end
			-- места нет. Наши стройки его скоро отпустят; если наших нет, место заняли живые сетки
			Gate.full += 1
			if Gate.busy == 0 and not evict(name) then
				lonely += 1
				if lonely > 120 then
					leave(me)
					error("no memory for EditableMesh", 0)
				end
			end
		end
		Gate.waited += 1
		task.wait()
	end
end

local function own(tag, em, units)
	owned[tag] = owned[tag] or {}
	owned[tag][em] = units
	Gate.units += units
end
-- отпустить все живые сетки набора
function Gate.free(tag)
	for em, units in owned[tag] or {} do
		Gate.units -= units
		em:Destroy()
	end
	owned[tag] = nil
end
function Gate.onDrop(tag, fn)
	drops[tag] = fn
end

-- fn(em) строит и возвращает: оставить ли сетку живой, и результат. Упала: место всё равно вернётся
function Gate.run(name, fn)
	local em = open(name)
	local ok, keep, out = pcall(fn, em)
	Gate.busy -= 1
	if ok and keep then
		local live = 0
		for _, set in owned do
			for _, units in set do
				live += units == 1 and 1 or 0
			end
		end
		if live < Gate.LIVE then
			own(name, em, 1)
		else
			ok, keep = false, "no room for one more live mesh"
		end
	end
	if not ok or not keep then
		em:Destroy()
	end
	if not ok then
		error(keep, 0)
	end
	Gate.built += 1
	return out
end

-- em: готовая сетка, ids: номера её точек, pos: где они. Возвращает копию и новые номера или nil. Дальше двигай точки копии.
-- Номера у копии свои, поэтому на миг ставим точки по порядку и узнаём каждую по месту
local STEP, FAR = 0.25, 1000 -- далеко от настоящих точек: чужие с нашими не спутаем
function Gate.settle(tag, em, ids, pos)
	if Gate.fixed == false then
		return nil
	end
	local units = #ids / 50000
	while Gate.units + units > Gate.ROOM do
		if not evict(tag) then
			return nil
		end
	end
	local copy, mine, made
	local ok = pcall(function()
		for i, id in ids do
			em:SetPosition(id, Vector3.new(FAR + i * STEP, i % 7, i % 3))
		end
		made = false
		copy = AssetService:CreateEditableMeshAsync(Content.fromObject(em), { FixedSize = true })
		made = true
		assert(copy, "no memory")
		mine = table.create(#ids)
		local n = 0
		for _, id in copy:GetVertices() do
			local p = copy:GetPosition(id)
			local i = math.round((p.X - FAR) / STEP)
			if ids[i] and not mine[i] and math.abs(p.X - FAR - i * STEP) < 0.05 and math.abs(p.Y - i % 7) < 0.05 then
				mine[i] = id
				n += 1
			end
		end
		assert(n == #ids, "the copy has other vertices")
		for i, id in mine do
			copy:SetPosition(id, pos[i])
		end
	end)
	for i, id in ids do
		em:SetPosition(id, pos[i])
	end
	if not ok or not copy then
		-- просто не хватило места: в другой раз выйдет. Вызов упал или точки не сошлись: больше не пробуем
		if copy or made == false then
			Gate.fixed = false
		end
		if copy then
			copy:Destroy()
		end
		return nil
	end
	Gate.fixed = true
	own(tag, copy, units)
	return copy, mine
end
return Gate
