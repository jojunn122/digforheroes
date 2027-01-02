-- ЭВОЛЮЦИЯ В МЕНЮ: карточка с замком среди героев высшей редкости, окно с ценой и кнопкой EVOLVE, сцена превращения.
-- Что можно и сколько стоит, решает Balance.Evolve, проверяет и списывает сервер (H.evolve). kit: кисти из Ui.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Heroes = require(Shared.Heroes)
local Balance = require(Shared.Balance)
local Treasures = require(Shared.Treasures)
local Worlds = require(Shared.Worlds)
local fmt = require(Shared.Fmt)

local Skin = require(script.Parent.Skin)

return function(Ui, kit)
	local Evolve = {}
	local make, label, button, setBtn, portrait, icon, corner, stroke, off, P, Fx = kit.make, kit.label, kit.button, kit.setBtn, kit.portrait, kit.icon, kit.corner, kit.stroke, kit.off, kit.P, kit.Fx
	local CENTER = Enum.TextXAlignment.Center
	local hex = Color3.fromHex
	local RED, LIT = hex("D3122C"), hex("FF6A72")
	local MARK = "+evo" -- выбранная карточка эволюции: номер героя с этим хвостом

	-- какой герой эволюционирует в этой карточке, или nil
	function Evolve.of(pick)
		local id = type(pick) == "string" and pick:sub(-#MARK) == MARK and pick:sub(1, -#MARK - 1)
		return id and Heroes.ById[id] or nil
	end
	function Evolve.key(id)
		return id .. MARK
	end
	-- вещи на портрете: к сокровищам игрока прибавляется маска эволюционировавшего героя
	function Evolve.outfit(id, e, outfit)
		local h = Heroes.ById[id]
		return e and e.evo and h.evolve and (outfit or "") .. h.evolve.item or outfit
	end
	-- место в списке: сразу за последним героем той редкости, которую он получит
	function Evolve.order(h)
		local at = 0
		for i, o in Heroes.List do
			if o.rarity == h.evolve.rarity then
				at = i
			end
		end
		return (at > 0 and at or #Heroes.List) * 10 + 5
	end
	-- всё, от чего зависит вид карточек и окна
	function Evolve.sig(state)
		local s = ""
		for _, h in Heroes.List do
			if h.evolve then
				s ..= (Balance.evolveNeeds(state, h.id) or "go") .. (state.loot[h.evolve.item] and "1" or "0")
				for _, c in Balance.Evolve[h.id].cost do
					s ..= (state.ores[c.ore] or 0) .. ","
				end
			end
		end
		return s
	end
	-- кто-то готов эволюционировать прямо сейчас
	function Evolve.ready(state)
		for id in Balance.Evolve do
			if Balance.evolveNeeds(state, id) == nil then
				return true
			end
		end
		return false
	end

	-- КАРТОЧКА С ЗАМКОМ
	function Evolve.card(grid, h, state, on, cb)
		local rar = Heroes.Rarities[h.evolve.rarity]
		local go = Balance.evolveNeeds(state, h.id) == nil
		local b = make("TextButton", { Parent = grid, Text = "", LayoutOrder = Evolve.order(h), BackgroundColor3 = P.card:Lerp(RED, go and 0.5 or 0.2), AutoButtonColor = true }, {
			corner(18), stroke(on and 5 or 3, on and P.yellow or RED, true), Skin.soft(true),
		})
		portrait(b, h.id, off(8, 4), off(134, 122), { bust = true, dark = true, loot = h.evolve.item })
		label(b, go and "✨" or "🔒", 50, off(0, 34), off(150, 60), nil, CENTER).ZIndex = 3
		label(b, "EVOLVE", 23, off(0, 122), off(150, 28), go and P.green or LIT, CENTER)
		label(b, h.id:upper(), 18, off(0, 148), off(150, 22), rar.color, CENTER)
		b.Activated:Connect(cb)
		return b
	end

	-- ОКНО: что получит герой, чего не хватает и кнопка
	function Evolve.info(box, h, state, send, outfit)
		box = make("Frame", { Parent = box, Size = off(342, 436), BackgroundTransparency = 1 }, { make("UIScale", { Scale = 1.18 }) })
		local e, q = state.heroes[h.id], Balance.Evolve[h.id]
		local rar, item = Heroes.Rarities[h.evolve.rarity], Treasures.ById[h.evolve.item]
		local why = Balance.evolveNeeds(state, h.id)
		portrait(box, h.id, off(6, 4), off(136, 164), { live = true, loot = (outfit or "") .. h.evolve.item })
		label(box, h.id, 30, off(144, 8), off(194, 34))
		label(box, rar.name, 21, off(144, 42), off(194, 24), rar.color)
		label(box, "EVOLUTION", 17, off(144, 66), off(194, 22), LIT)
		if e then
			local up = table.clone(e)
			up.evo = true
			label(box, "💪 " .. fmt(Balance.power(h.id, e, state.world)) .. " → " .. fmt(Balance.power(h.id, up, state.world)), 18, off(144, 92), off(194, 24), hex("FF9A7A"))
			label(box, "❤️ " .. fmt(Balance.maxHp(h.id, e, state.world)) .. " → " .. fmt(Balance.maxHp(h.id, up, state.world)), 18, off(144, 116), off(194, 24), P.red)
		else
			label(box, "Free " .. h.id .. " in a dungeon first", 16, off(144, 92), off(194, 44), P.dim)
		end
		for i, sk in h.skills do
			if sk.awake then
				label(box, "Opens G  " .. sk.name, 17, off(12, 168), off(318, 22), LIT, CENTER)
				label(box, "then " .. Balance.Fury.time .. " s of red rage for all skills", 14, off(12, 188), off(318, 20), P.dim, CENTER)
			end
		end
		-- вещь героя
		local have = state.loot[item.id] == true
		local row = make("Frame", { Parent = box, Position = off(12, 212), Size = off(318, 62), BackgroundColor3 = P.card2:Lerp(RED, have and 0.45 or 0.12) }, { corner(12), stroke(have and 3 or 2, have and P.green or RED, true) })
		icon(row, "loot", item.id, off(4, 3), off(56, 56), not have)
		label(row, item.name, 18, off(66, 6), off(206, 24), have and item.lit or P.text)
		label(row, have and "Yours!" or "🎲 " .. math.floor(Balance.EvoDrop * 100 + 0.5) .. "%: World Boss or " .. h.id .. "'s dungeon", 13, off(66, 28), off(206, 32), have and P.green or P.dim)
		label(row, have and "✅" or "🔒", 24, off(276, 14), off(36, 34), nil, CENTER)
		-- монеты и редкие камни
		local w = (318 - 8 * #q.cost) / (#q.cost + 1)
		local function tile(i, got, need, name, draw)
			local ok = got >= need
			local t = make("Frame", { Parent = box, Position = off(12 + (i - 1) * (w + 8), 282), Size = off(w, 84), BackgroundColor3 = P.card2 }, { corner(12), stroke(2, ok and P.green or P.line, true) })
			draw(t)
			label(t, fmt(got) .. "/" .. fmt(need), 15, off(0, 44), off(w, 20), ok and P.green or P.red, CENTER)
			label(t, name, 13, off(2, 63), off(w - 4, 18), P.dim, CENTER)
		end
		tile(1, math.floor(state.coins), q.coins, "Coins", function(t)
			icon(t, "wares", "coin", off(w / 2 - 20, 4), off(40, 40))
		end)
		for i, c in q.cost do
			tile(i + 1, state.ores[c.ore] or 0, c.n, Worlds.Ores[c.ore].name, function(t)
				icon(t, "ores", c.ore, off(w / 2 - 20, 4), off(40, 40))
			end)
		end
		local b = button(box, "", RED, off(12, 376), off(318, 52), 26, function()
			send("evolve", h.id)
		end)
		setBtn(b, why == nil and "EVOLVE!" or why == "hero" and "FREE " .. h.id:upper() .. " FIRST" or why == "item" and "FIND THE MASK" or why == "coins" and "NEED MORE COINS" or "NEED MORE ORE", RED, why == nil)
	end

	-- ПРЕВРАЩЕНИЕ: тёмный силуэт дрожит в красных лучах, всё быстрее, белая вспышка, и стоит уже новый герой
	function Evolve.play(id, overlay, stage, rays, clear)
		local h = Heroes.ById[id]
		if not h or not h.evolve then
			return
		end
		Ui.busy = true
		Ui.toggle(nil)
		overlay.Visible = true
		clear(stage)
		for _, r in rays:GetChildren() do
			r.BackgroundColor3 = RED
		end
		local HEAT = 1.9
		local rings = {}
		for i = 1, 3 do
			rings[i] = make("Frame", { Parent = stage, AnchorPoint = Vector2.new(0.5, 0.5), Position = off(350, 230), Size = off(40, 40), BackgroundTransparency = 1, ZIndex = 1 }, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), stroke(5, i % 2 == 0 and hex("FFD23A") or LIT, true) })
		end
		local pic = portrait(stage, id, off(180, 60), off(340, 340), { dark = true })
		local mask = icon(stage, "loot", h.evolve.item, off(300, -20), off(100, 100))
		local text = label(stage, "EVOLVING...", 46, off(0, 410), off(700, 60), LIT, CENTER)
		local flash = make("Frame", { Parent = overlay, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 60 })
		local from, beat = os.clock(), 0
		while os.clock() - from < HEAT do
			local k = (os.clock() - from) / HEAT
			local shake = 2 + 16 * k * k
			pic.Position = off(180 + math.sin(k * 190) * shake, 60 + math.cos(k * 163) * shake * 0.5)
			pic.ImageColor3 = Color3.new():Lerp(RED, k * k)
			-- маска опускается на лицо
			local down = math.clamp((k - 0.25) / 0.6, 0, 1)
			down = down * down * (3 - 2 * down)
			mask.Position, mask.Size = off(300 + 15 * down, -20 + 122 * down), off(100 - 30 * down, 100 - 30 * down)
			for i, r in rings do
				-- кольца стягиваются к нему, всё быстрее
				local u = ((k * (1.5 + 2.5 * k)) + i / 3) % 1
				r.Size = off(760 * (1 - u) + 40, 760 * (1 - u) + 40)
				r:FindFirstChildOfClass("UIStroke").Transparency = 1 - u
			end
			text.TextSize = math.floor(46 + 8 * math.abs(math.sin(k * k * 26)))
			flash.BackgroundTransparency = 1 - math.clamp((k - 0.9) / 0.1, 0, 1)
			if k > beat then
				beat = k + 0.16 - 0.1 * k
				Fx.sound("ui", 0.6 + k)
			end
			task.wait()
		end
		Ui.reveal(id, "EVOLVED!", "Awakening unlocked: " .. (Ui.hitButton and "tap" or "press") .. " G and become unstoppable", "UNLEASH")
		for i = 1, 14 do
			flash.BackgroundTransparency = i / 14
			task.wait(0.03)
		end
		flash:Destroy()
	end
	return Evolve
end
