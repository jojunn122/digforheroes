-- НАСТРОЙКИ Azure Slash. Всё, что хочется подкрутить, лежит здесь.
return {
	ProjectileSpeed = 165, -- стадов в секунду
	MaxDistance = 240,
	ProjectileHeight = 18,
	ProjectileWidth = 5,
	ProjectileThickness = 2,
	ExplosionRadius = 38, -- и урон, и вид: взрыв 76 стадов в поперечнике
	Gravity = 0,
	Homing = false,
	CanCastInAir = true,
	AllowVerticalAim = true,
	ExplosionCount = 1,

	Release = 0.55, -- кадр 133 из 264 при 240 к/с
	Length = 1.1,
	FreeAt = 0.6, -- с этого мига бег полностью свободен
	WindupWalk = 0.5, -- доля скорости бега, пока идёт замах на земле
	StartOffset = 4, -- разрез рождается в стольких стадах от груди
	Cooldown = 2.5,
	Damage = 180,
	EdgeDamage = 0.45, -- доля урона на самом краю взрыва
	HitPlayers = false, -- бьёт ли других игроков

	CoreRadius = 1, -- чем снаряд задевает стены и пол: тонкая середина, поэтому вдоль пола он летит, не цепляясь
	LagAllowance = 0.25, -- на сколько секунд назад сервер готов поверить мигу выпуска
	Reach = 14, -- насколько место выпуска у клиента может отличаться от места на сервере

	Key = Enum.KeyCode.F,
	ReduceFlash = false,
	ReduceShake = false,
}
