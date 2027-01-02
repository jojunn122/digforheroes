-- ТОРГОВЕЦ И ОКНА: каждый товар покупается и работает, у всех окон ничего не вылезает за край. lune run tests/shop.luau (ещё TOUCH=1)
local process = require("@lune/process")
local E = require("./env")
E.skipRigs = true
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
E.saved = {
	coins = 1e9, ores = { shell = 500, pearl = 300, aqua = 200, seacrystal = 50, abyss = 20 }, relics = {}, equipped = "Korrag", rolled = true, world = 2, unlocked = 2, best = { 600, 300, 0, 0, 0 }, cleared = 9, blocks = 0,
	heroes = { Korrag = { l = 31, s = 2, r = { atk = "atk2" } }, Tolm = { l = 12, s = 0, r = {} } }, shards = 1, loot = { crown = true }, worn = {},
}
E.run(Srv.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
local function run(t) for _ = 1, math.ceil(t / 0.1) do E.step(0.1) end end
run(4)
local B, N, W = E.req(S.Balance), E.req(S.Npcs), E.req(S.Worlds)
local Ui = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Ui)
local p, C2S = E.req(Srv.Data).get(E.player), game.ReplicatedStorage.C2S
check("an old save is lifted to the first level of its world: Tolm L" .. p.heroes.Tolm.l, p.heroes.Tolm.l == B.firstLevel("Tolm"))
local root = E.player.Character.HumanoidRootPart
-- далеко от торговца ничего не купить
local was = p.coins; C2S:FireServer("buy", "might"); run(0.3)
check("nothing is sold from afar", p.coins == was)
local function near() root.CFrame = game.Workspace.Street.Npcs.merchant.CFrame + E.env.Vector3.new(0, 0, 3); run(0.2) end
near()
for _, it in N.Items do
	local coins, ore = p.coins, p.ores.shell
	C2S:FireServer("buy", it.id); run(0.3)
	local paid = coins - p.coins
	check(string.format("%s costs %d", it.name, paid), paid == B.shopPrice(it.id, 2, 2) and paid > 0)
	if it.kind == "potion" then check("  the potion works", p.boosts[it.id] > 0)
	elseif it.kind == "crate" then check("  ore is in the bag", p.ores.shell == ore + B.Crate[1])
	else check("  it is worn", p.wear[it.id] == true) end
end
local worn = 0; for _, it in N.Items do if it.slot == "trail" and p.wear[it.id] then worn += 1 end end
check("only the last trail is worn", worn == 1 and p.wear.void == true)
local trail = root:FindFirstChild("ShopTrail")
check("its color is on the player", trail ~= nil and trail.Color.Keypoints[1].Value:ToHex() == N.ItemById.void.trail[1]:ToHex())
for w in W.List do
	local sell = 0; for i, n in B.Crate do sell += n * B.orePrice(W.List[w].ores[i]) end
	check("world " .. w .. ": a crate can't be resold for profit", B.cratePrice(w) > sell * 3)
end
local Wills = E.req(Srv.Wills)
check("Might Potion adds damage", math.abs(Wills.power({}, p) - B.PotionMight) < 1e-6)
-- ОКНА
local gui = E.player.PlayerGui.DigUi
local function inside(o, box, path)
	local out = 0
	for _, k in o:GetChildren() do
		if k:IsA("GuiObject") and k.Visible and not k:IsA("ScrollingFrame") and k.Name ~= "Halo" then
			local a, q, z = k.AnchorPoint, k.Position, k.Size
			local w, h = z.X.Scale * box[1] + z.X.Offset, z.Y.Scale * box[2] + z.Y.Offset
			local x, y = q.X.Scale * box[1] + q.X.Offset - a.X * w, q.Y.Scale * box[2] + q.Y.Offset - a.Y * h
			if x < -24 or y < -24 or x + w > box[1] + 13 or y + h > box[2] + 13 then
				out += 1; print("     sticks out:", path, k.ClassName, k:IsA("TextLabel") and k.Text or k.Name, x, y, w, h)
			end
			out += inside(k, { w, h }, path .. "/" .. k.Name)
		end
	end
	return out
end
for _, name in { "heroes", "loot", "forge", "worlds", "shop", "merchant", "ink" } do
	Ui.toggle(nil); run(0.1); Ui.toggle(name); run(0.5)
	local f
	for _, d in gui:GetDescendants() do if d.Name == name and d:IsA("Frame") then f = d end end
	check("window " .. name .. " is open and nothing sticks out", f ~= nil and f.Visible and inside(f, { 1100, 628 }, name) == 0)
end
Ui.toggle(nil); run(0.2)
for err in E.errors do bad += 1; print("ERR", err) end
print(bad == 0 and "shop test PASS" or "shop test FAIL " .. bad)
process.exit(bad == 0 and 0 or 1)
