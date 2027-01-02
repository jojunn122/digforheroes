-- ТРИ ВОЛИ (Treasures.Wills, числа в Balance.Wills). Всё считает сервер: кто может включить, сколько действует, что сломано.
-- Клиент рисует по событиям: will(кто, id, что) включилась, willOff(кто, id) кончилась, willDodge(кто, сколько промахов осталось, откуда, куда):
-- без места, если герой посреди своего скилла и уклонился, не сходя с него.
-- Самому игроку ещё willCd(id, перезарядка, сколько действует) для кнопок. Состояние лежит в s.wills.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Config = require(Shared.Config)
local Treasures = require(Shared.Treasures)
local Worlds = require(Shared.Worlds)

local Wills = {}
local W = Balance.Wills
-- o.all(...) событие всем, o.own(player, ...) самому, o.pos(player) где стоит, o.reward(player, broken) награда за блоки,
-- o.boss() мировой босс (WorldBoss), o.blink(player, s) рывок в безопасное место: вернёт откуда и куда или nil
local o
function Wills.setup(hooks)
	o = hooks
end

local function state(s)
	s.wills = s.wills or { cd = {}, till = {} }
	return s.wills
end

function Wills.on(s, id)
	return s.wills ~= nil and os.clock() < (s.wills.till[id] or 0)
end

-- во сколько раз сильнее удар. dig: по блокам (там ещё работает якорь)
function Wills.power(s, p, dig)
	local might = p.boosts and (p.boosts.might or 0) > os.time() and Balance.PotionMight or 1 -- зелье силы у торговца
	return might * (Wills.on(s, "iron") and W.iron.all or 1) * (Wills.on(s, "wake") and W.wake.all or 1) * (dig and 1 + Treasures.bonus(p, "dig") or 1)
end
-- и ещё во сколько раз, если это босс
function Wills.versus(s, p)
	return (Wills.on(s, "iron") and W.iron.boss / W.iron.all or 1) * (1 + Treasures.bonus(p, "boss"))
end
-- доля урона, которая доходит до игрока
function Wills.armor(p)
	return 1 - Treasures.bonus(p, "guard")
end

function Wills.off(player, s, id)
	if Wills.on(s, id) then
		s.wills.till[id] = 0
		o.all("willOff", player.UserId, id)
	end
end

-- по игроку попали: true, если удар прошёл мимо. Частые удары одной атаки (4 в секунду и чаще) идут за один промах
function Wills.dodge(player, s)
	if not Wills.on(s, "seer") then
		return false
	end
	local w, now = s.wills, os.clock()
	if now < (w.same or 0) then
		return true
	end
	w.same = now + 0.25
	w.left -= 1
	o.all("willDodge", player.UserId, w.left, o.blink(player, s))
	if w.left <= 0 then
		-- последний промах ещё считается
		task.delay(0.25, Wills.off, player, s, "seer")
		w.till.seer = math.min(w.till.seer, now + 0.3)
	end
	return true
end

-- воля короля в шахте: ближайшие блоки, которые уже видно. Ядро, вход в данж и пол под ногами не трогает
local function shatter(player, s, at)
	local mine, list = s.mine, {}
	local x0, y0, z0 = mine:cellAt(at)
	local n = math.ceil(W.king.r / Config.Cell)
	for x = x0 - n, x0 + n do
		for y = y0 - n, y0 + n do
			for z = z0 - n, z0 + n do
				local c = mine:seen(x, y, z)
				if c and c.kind == "rock" then
					local p = mine:pos(x, y, z)
					local d = (p - at).Magnitude
					local under = p.Y < at.Y and math.abs(p.X - at.X) < Config.Cell / 2 + 1.5 and math.abs(p.Z - at.Z) < Config.Cell / 2 + 1.5
					if d <= W.king.r and not under then
						table.insert(list, { c = c, d = d })
					end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local out = {}
	for i = 1, math.min(#list, W.king.blocks) do
		mine:damage(list[i].c, list[i].c.hp, out)
	end
	return out
end

-- игрок нажал кнопку воли. Возвращает текст, если не вышло
function Wills.use(player, s, p, id)
	local t = type(id) == "string" and Treasures.ById[id]
	if not t or not t.will or not t.hero and not (p.loot[id] and p.worn[id]) then
		return nil
	end
	if not Treasures.works(t, p.world) then
		return t.name .. " only works in " .. Worlds.List[t.world].name
	end
	if not Treasures.ready(p, t) then
		return "This hero is not awakened yet"
	end
	local w, now, at = state(s), os.clock(), o.pos(player)
	if not at or s.down or now < (s.stun or 0) or now < (w.cd[id] or 0) then
		return nil
	end
	local n, info = W[id], nil
	if id == "iron" then
		w.till.iron = now + n.time
		info = n.time
	elseif id == "wake" then
		w.till.wake = now + n.time
		info = n.time
	elseif id == "seer" then
		w.till.seer, w.left, w.same = now + n.time, n.n, 0
		info = n.time
	elseif s.dungeon then
		local held = s.dungeon:freeze(n.stun)
		if not held then
			return "Nothing to freeze yet"
		end
		info = { stun = n.stun, ids = held }
	elseif s.wb then
		-- никого не задело: перезарядку не тратит
		local held, left = o.boss(s):freeze(n.stun)
		if #held == 0 then
			return left and string.format("The boss can't be stunned for %d s more", math.ceil(left)) or "Nothing to freeze yet"
		end
		info = { stun = n.stun, ids = held }
	else
		local out = shatter(player, s, at)
		if #out == 0 then
			return "No blocks close enough"
		end
		local spots = {}
		for i, b in out do
			spots[i] = b.pos
		end
		info = { blocks = spots }
		o.reward(player, out)
	end
	w.cd[id] = now + (s.free and 0 or n.cd)
	o.own(player, "willCd", id, s.free and 0.1 or n.cd, n.time or 0)
	o.all("will", player.UserId, id, info)
	-- сама кончилась по времени
	if n.time then
		local till = w.till[id]
		task.delay(n.time, function()
			if w.till[id] == till then
				o.all("willOff", player.UserId, id)
			end
		end)
	end
	return nil
end

return Wills
