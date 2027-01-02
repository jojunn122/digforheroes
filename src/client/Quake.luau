-- СКИЛЛЫ HODREK: раздача по своим файлам.
-- airbreak: Sky.luau (удар бисенто и огромный шар), maelstrom: Twister.luau (торнадо от бисенто), tremor: Deep.luau (три удара ногой),
-- tsunami: Leviathan.luau (ульта, две волны с двух сторон), её катсцена в TsunamiScene. Землю всем двигает Swell.luau, трещины в Rift.luau.
-- Общие помощники берём из Tide (lib): пул деталей, список действий. На телефоне частей вдвое меньше.
return function(Fx, part, lib)
	local Quake = {}
	local kit = Fx.kit
	local V, CF = Vector3.new, CFrame.new
	local casts = {}
	-- где сейчас кулак. side: "L" или "R"
	local function fist(rig, side)
		local p, arm = rig.frames[side == "L" and "gripL" or "gripR"], rig.frames["fore" .. side] or rig.frames["arm" .. side]
		-- модель ещё не посчитала кулаки: берём конец руки
		return (p or (arm * CF(0, -1.5 * rig.scale, 0)).Position) - arm.UpVector * 0.25 * rig.scale
	end
	local Swell = require(script.Parent.Swell)(Fx, kit, lib, part) -- земля ходит волнами
	local Rift = require(script.Parent.Rift)(Fx, kit, lib, Swell) -- трещины в воздухе и в камне
	Fx.Swell = Swell -- ходящую землю берут и Tolm (Toll), и Tazo (Havoc)
	Fx.Rift = Rift -- разбитый воздух нужен и появлению Hodrek (IntroActs)
	local MODS = {
		airbreak = require(script.Parent.Sky)(Fx, kit, lib, Swell, Rift),
		maelstrom = require(script.Parent.Twister)(Fx, kit, lib, Swell, Rift),
		tremor = require(script.Parent.Deep)(Fx, kit, lib, Swell, Rift),
		tsunami = require(script.Parent.Leviathan)(Fx, kit, lib, Swell, Rift, fist),
	}
	Quake.lev = MODS.tsunami -- волны и всплеск для катсцены

	-- ЗАМАХ
	function Quake.swing(rig, kind, shapes, wind, heroId, focus, lite)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local dir = lib.flatDir(s.d or stand.LookVector)
		local c = { rig = rig, t0 = os.clock(), dir = dir, feet = lib.ground(stand.Position + V(0, 1, 0)), k = math.clamp(rig.scale, 1, 2.2) }
		casts[shapes] = c
		rig.aim, rig.aimT = nil, 0
		rig.strikeY = s.d and s.d.Y or 0 -- Skybreaker бьёт и вниз
		rig:dance(kind, wind, dir, kind == "airbreak" and shapes[#shapes].t - 0.03 or nil)
		MODS[kind].ready(c, shapes, wind, heroId, focus, lite)
	end
	function Quake.burst(shapes, kind, heroId, focus)
		local c = casts[shapes]
		casts[shapes] = nil
		if MODS[kind].burst then
			MODS[kind].burst(shapes, c, heroId, focus)
		end
	end
	function Quake.step()
		for shapes, c in casts do
			if os.clock() - c.t0 > 8 then
				casts[shapes] = nil
			end
		end
	end
	return Quake
end
