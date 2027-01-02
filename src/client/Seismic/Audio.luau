-- ЗВУК по шагам удара. Сами звуки в shared/Sounds (Hodrek): w1 гул сжатия, k1 дрожь сферы, s1 удар, x1 воздух раскололся, f1 полёт по кругу, b1 взрыв, p1 волна земли (каждая ниже и тяжелее), l1 гул пластов по кругу, t1 падают камни
return function(Fx)
	local Audio = {}
	function Audio.at(hero, key, pos, pitch)
		Fx.heroSound(hero, key, pos, pitch)
	end
	function Audio.loop(hero, key, pos)
		return Fx.heroLoop(hero, key, pos)
	end
	function Audio.stop(loop, t)
		if loop then
			Fx.fadeLoop(loop, t)
		end
	end
	return Audio
end
