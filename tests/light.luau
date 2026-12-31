-- СВЕТ: под землёй он одинаковый на любой глубине, данж и пещера не темнее и не ярче нормы, удар не выжигает экран, картинки грузятся заранее.
-- lune run tests/light.luau
local E = require("./env"); E.skipRigs = true; E.seed = 3
local game = E.load("DigForHeroes.rbxl")
E.saved = { coins = 0, ores = {}, relics = {}, equipped = "Rukko", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
	heroes = { Rukko = { l = 1, s = 0, r = {} } } }
E.run(game.ServerScriptService.Server.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
-- первый кадр: профиля ещё нет, а свет уже наш, без вспышки при входе
E.step(1 / 60)
local early = { sun = game.Lighting.Brightness, amb = game.Lighting.OutdoorAmbient, glow = game.Lighting:FindFirstChild("Glow") ~= nil }
for _ = 1, 30 do E.step(0.1) end
local S = game.ReplicatedStorage.Shared
local C = game.StarterPlayer.StarterPlayerScripts.Client
local Worlds, Heroes, Config, Textures = E.req(S.Worlds), E.req(S.Heroes), E.req(S.Config), E.req(S.Textures)
local Fx = E.req(C.Fx)
local L = game.Lighting
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local function lum(c) return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B end
local lamp = E.env.Instance.new("PointLight")
local function look(depth, glow)
	Fx.Day.step(depth, lamp, glow or 0)
	local a = L:FindFirstChildOfClass("Atmosphere")
	return { sun = L.Brightness, amb = lum(L.Ambient), out = lum(L.OutdoorAmbient), fog = a.Density, haze = lum(a.Color), lamp = lamp.Brightness, ev = L.ExposureCompensation }
end

check(string.format("the light is ours from the first frame (sun %.2f, shade %.2f)", early.sun, lum(early.amb)), early.glow and early.sun <= 1.5 and lum(early.amb) <= 0.51)
check("the sun in the sky is small", L:FindFirstChildOfClass("Sky") and L:FindFirstChildOfClass("Sky").SunAngularSize <= 10)
local lo, hi = 9, 0
for i, w in Worlds.List do
	Fx.Day.world(w.sky)
	local top, first = look(0), look(24)
	local same = true
	for _, d in { 60, 150, 300, 600 } do
		local v = look(d)
		for k, x in v do same = same and math.abs(x - first[k]) < 1e-6 end
	end
	check(string.format("world %d: cave light is the same at any depth (ambient %.2f, sun %.2f)", i, first.amb, first.sun), same)
	check(string.format("world %d: no sun below, sun above %.2f", i, top.sun), first.sun == 0 and top.sun > 1)
	-- солнце и тени вместе: 0.38 = сколько даёт солнце на 1 яркости (по нему настроен и tools/film.c). Больше 1: светлый песок белый
	check(string.format("world %d: nothing burns out on the surface (%.2f)", i, top.out + 0.38 * top.sun), top.out + 0.38 * top.sun <= 1.05)
	-- на пути вниз свет меняется плавно
	local jump, last = 0, look(0).amb
	for d = 0, 30, 0.5 do local v = look(d).amb; jump = math.max(jump, math.abs(v - last)); last = v end
	check(string.format("world %d: no jump on the way down (%.3f)", i, jump), jump < 0.03)
	lo, hi = math.min(lo, first.amb), math.max(hi, first.amb)
end
check(string.format("caves of all worlds are equally bright: %.2f..%.2f", lo, hi), lo > 0.58 and hi < 0.68 and hi - lo < 0.06)
-- арена мирового босса: четыре неба фаз и небо после победы держат тот же предел, но и не темнее ночи
for name, lord in Fx.Bosses do
	for i, sky in lord.SKIES do
		Fx.Day.world(sky)
		local v = look(0)
		check(string.format(name .. " sky %d: shade %.2f, sun %.2f, together %.2f", i, v.out, v.sun, v.out + 0.38 * v.sun), v.out + 0.38 * v.sun <= 1.05 and v.out > 0.4)
	end
end
for name, el in Heroes.Elements do
	Fx.Day.arena(el[1])
	local v = look(0)
	check(string.format("dungeon %s: ambient %.2f, sun %.2f", name, v.amb, v.sun), v.amb > 0.54 and v.amb < 0.66 and v.sun <= 1)
end

-- удар: свечение не растёт до выгоревшего экрана, яркость экрана только вниз
Fx.Day.world(Worlds.List[1].sky)
local calm = look(200)
local bloom = L:FindFirstChild("Glow")
local thr, power = bloom.Threshold, bloom.Intensity
local hot = look(200, 1)
check(string.format("glow: bloom %.2f -> %.2f, threshold %.2f -> %.2f, exposure %.2f", power, bloom.Intensity, thr, bloom.Threshold, hot.ev),
	bloom.Threshold >= 1.8 and bloom.Intensity <= 0.45 and hot.ev < 0 and calm.ev == 0)
-- ночь вокруг удара возвращает всё как было
Fx.Day.night(1, E.env.Color3.fromRGB(20, 10, 40)); look(200)
local dark = lum(L.Ambient)
Fx.Day.night(0)
local back = look(200)
check(string.format("night: %.2f -> %.2f -> %.2f", calm.amb, dark, back.amb), dark < calm.amb * 0.5 and math.abs(back.amb - calm.amb) < 1e-6)
check("one lamp never blinds: 1 -> " .. string.format("%.2f, 6 -> %.2f", Fx.lux(1), Fx.lux(6)), Fx.lux(6) <= 1.36 and Fx.lux(0.5) > 0.4)

-- картинки: пока не загрузилась, эффект её не показывает
local all = true
for name in Textures.Lib do all = all and Textures.live(name) end
check("pictures are asked for at the start and are ready", all and E.player.PlayerGui:FindFirstChild("Pins") ~= nil)
E.lost = { [Textures.id("soft_glow")] = true }
local lost
Textures.load(E.env.Instance.new("Folder"), function(name) lost = name end)
check("a picture that did not load is not drawn (it would be a bright square)", lost == "soft_glow" and not Textures.live("soft_glow") and Textures.live("bolt_beam"))
local h = Fx.Light.line("glow", {})
check("a beam without its picture is thin and plain", h and (h.bare or h.b.Texture == ""))
for e in E.errors do print("ERR", e) end
print(bad == 0 and "LIGHT OK" or "FAIL " .. bad)
