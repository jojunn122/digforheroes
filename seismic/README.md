# Seismic Devastation: 1-й скилл Hodrek (Q)

Слово владельца (2027-01-02), полное задание: [notes/briefs/seismic_devastation.md](../notes/briefs/seismic_devastation.md). Стоит вместо Skybreaker. Ролик `gemini_generated_video_1546e69b.mp4` в чаты не дошёл: сделано по тексту, с роликом не сверяли.

## Где что

| Что | Где |
|---|---|
| Hodrek из игры в Blender, его собственный скелет | `seismic/blender/model.py` |
| Ключи тела: прямой удар правой, сила от задней стопы | `seismic/blender/moves.py`, время в `clock.py` |
| Формы: трещины, стекло, сфера, плиты Вороного, глыбы | `seismic/blender/forms.py`, одни и те же для Blender и для игры (`FxQuakeAir`, `Shell`, `Land`, `Far`) |
| Мастер-сцена: 2400 кадров, 240 в секунду, 3840 x 2160, 13 коллекций | `seismic/blender/scene.py` |
| Записи тела для игры | `src/shared/SeismicClipData.luau` (пишет `game.py`), проигрывает `AzureClip` |
| Сцена на 10 секунд движком игры | `seismic/film.luau`, запись `seismic/data/Cine.luau` |
| Звук | `tools/sound_seismic.py` -> `assets/sounds/quake_*.ogg` |

Модули из задания (имена свои, по кодексу):

| В задании | В игре |
|---|---|
| GuraSkill01 | `src/client/Seismic/init` |
| GuraConfig | `Seismic/Config` (вид), `SkillShapes.Seis` (время, скорость, волны), `Balance.HeroSkills.Hodrek[1]` (урон) |
| GuraAnimation | `SeismicClipData`, `DANCES.seismic` |
| GuraFist, GuraProjectile, GuraSpaceFracture, GuraExplosion | `Seismic/Fist`, `Projectile`, `Fracture`, `Explosion` |
| GuraSeismicWave, GuraGroundDestruction | `Seismic/Wave`, `Ground` |
| GuraCameraShake, GuraAudio, GuraCleanup | `Seismic/Shake`, `Audio`, `Cleanup` |
| GuraServer | `SkillShapes` (`seismic`) и `H.skill` в `Main.server` |

## Время

В игре: сфера смыкается 0.02-0.34, замах 0.27-0.69, удар 0.85, выпуск 0.93, герой свободен с 1.30 (владелец попросил замах дольше, было 0.60). Летит 145 стадов в секунду, прицел до 300. После взрыва волны через 0.30, 0.70 и 1.15, дрожь до 3.2 секунды, потом земля возвращается.
Сцена: удар 2.55, выпуск 3.46, взрыв 5.70, волны 7.40, 8.35, 9.20.

## Земля

Плиты (`qplate`) ложатся на ровное место. Блоки делянки под ними на время спрятаны у игрока на экране, поэтому щели настоящей глубины; сервер их не трогает. На полу арены щель рисует тёмная подложка. В шахте, где пол ступенями, по той же формуле ходят настоящие блоки (`Swell`).
Сервер ломает: дорогу сферы, взрыв радиусом 16 и три кольца волн, только верхний слой (`high`). Босс Hodrek волнами не бьёт, их только видно.

## Собрать заново

`W` любая папка вне репозитория, нужны `bpy` 5.3, `numpy`, `scipy`, `pillow`:

```
PY=python seismic/blender/run.sh W --fbx      # Seismic_Hero.blend: Ground, Air, Cine и три FBX
python seismic/blender/game.py W
python seismic/blender/forms.py
python seismic/blender/scene.py W             # Seismic_Master.blend, около 20 секунд
python seismic/blender/scene.py W --shot 640,1400,2390 960
```

Глыбы в сцене посчитаны физикой Blender (Rigid Body) и записаны в ключи. Поле волн и частицы у кулака: Geometry Nodes от времени. Плиты идут по формуле игры, записаны в ключи.

## Снять

```
FAR=60 EYE=play GRID=13 python3 tools/film.py Hodrek 1 папка/имя --fps 60 --ss 2
python3 tools/film.py Hodrek cine папка/имя --fps 60 --ss 2
python3 tools/sound_seismic.py mix звук.wav cine 10 5.7
```

`EYE=top`: волны сверху, `GRID`: сколько блоков земли в каждую сторону.

## Настройки

Качество LOW, MEDIUM, HIGH, ULTRA, CINEMATIC в `Seismic/Config`, само выбирается по ползунку графики Roblox. Тряска и вспышки: числа `Shake` и `Flash` там же, у игрока атрибуты `LessShake` и `LessFlash`. Кнопок в меню для них пока нет. «Меньше движения» в настройках Roblox тряску выключает.
