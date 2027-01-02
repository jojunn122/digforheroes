--!strict
-- Sound track of the cutscene. Cues start from the cutscene clock and are pulled back in line if they ever drift.
-- The sounds themselves are in Assets.Sounds: change Volume there to rebalance the mix.
local SoundService, TweenService = game:GetService("SoundService"), game:GetService("TweenService")
local Assets = script.Parent.Assets
local SoundBed = {}
SoundBed.__index = SoundBed
SoundBed.Cues = {
	{ name = "Storm", at = 0, loop = true }, { name = "Stomp", at = 0.34 }, { name = "Charge", at = 1.35 }, { name = "Spark", at = 2.4 },
	{ name = "Strike", at = 4.4 }, { name = "Quake", at = 4.5 }, { name = "Roar", at = 5.9 }, { name = "Crash", at = 13.42 },
}
function SoundBed.new(speed: number)
	local group = Instance.new("SoundGroup")
	group.Name, group.Volume = "QuakeCutscene", 0.86
	local limit = Instance.new("CompressorSoundEffect") -- keeps the strike and the crash from clipping over the storm
	limit.Threshold, limit.Ratio, limit.Attack, limit.Release, limit.GainMakeup, limit.Parent = -9, 6, 0.006, 0.16, 0, group
	group.Parent = SoundService
	local list = {}
	for i, c in SoundBed.Cues do
		local s = (Assets.Sounds:FindFirstChild(c.name) :: Sound):Clone()
		s.Looped, s.SoundGroup, s.PlaybackSpeed, s.Parent = c.loop == true, group, speed, group
		list[i] = { s = s, cue = c, on = false, volume = s.Volume }
	end
	return setmetatable({ group = group, list = list, prev = -1, speed = speed }, SoundBed)
end
function SoundBed.update(self: any, t: number, held: boolean, finish: number)
	local back = t < self.prev - 0.001
	self.prev = t
	for _, d in self.list do
		local s: Sound, a = d.s, t - d.cue.at
		if back or held then
			if d.on then s:Stop(); d.on = false end
			if held then continue end
		end
		if a < 0 then continue end
		if d.cue.loop then
			if not d.on then d.on = true; s:Play() end
			s.Volume = d.volume * math.clamp(a / 0.7, 0, 1) * math.clamp((finish - t) / 0.9, 0, 1)
		elseif not d.on then
			d.on = true
			if s.TimeLength == 0 or a < s.TimeLength then s.TimePosition = if a > 0.05 then a else 0; s:Play() end
		elseif s.Playing and s.TimeLength > 0 and math.abs(s.TimePosition - a) > 0.18 and a < s.TimeLength - 0.2 then
			s.TimePosition = a
		end
	end
end
function SoundBed.stop(self: any)
	local group = self.group
	TweenService:Create(group, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Volume = 0 }):Play()
	task.delay(0.75, function() group:Destroy() end)
end
return SoundBed
