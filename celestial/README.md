# Celestial Annihilation: 4-й скилл Tolm (F)

Слово владельца (2027-01-02): ролик с золотым шаром и сценарий, главное это мощный разворот на 180 градусов и выброс. «Это 4 скилл Толма». Стоит вместо Split Dusk.

## Где что

| Что | Где |
|---|---|
| Ключи тела: хват двумя руками, разворот, выпад, отдача | `celestial/blender/moves.py`, время в `clock.py` |
| Герой игры в Blender из его же сетки | `celestial/blender/model.py` |
| Записи для игры | `src/shared/CelestialClipData.luau` (пишет `game.py`), проигрывает `AzureClip` |
| Рисунок | `src/client/Celestial`: `init` когда и куда, `Orb` шар и тучи, `Glass` стекло, `Comet` снаряд, `Nova` взрыв |
| Числа | `Balance.HeroSkills.Tolm[4]`, `SkillShapes`: `celest`, `TollWind.celest`, `SunSpeed` |
| Сцена на 10 секунд с камерой | `celestial/film.luau`, запись `celestial/data/Cine.luau` |

## Собрать движение заново

`W` любая папка вне репозитория, нужны `bpy` 5.3, `numpy`, `scipy`, `pillow`:

```
python celestial/blender/model.py Tolm W
MOVES=celestial/blender python azure/blender/hero.py W Tolm --fbx   # Celestial_Hero.blend: Ground, Air, Cine (2400 кадров, 240 в секунду) и FBX
python azure/blender/look.py W лист.png q 0.5,0.9,1.03,1.25 Ground   # позы без эффектов
python celestial/blender/game.py W
```

## Снять

```
FAR=46 EYE=play python3 tools/film.py Tolm 4 папка/имя --fps 60 --ss 2
python3 tools/film.py Tolm cine папка/имя --fps 60 --ss 2
```

## Время в игре

0-0.2 подготовка, 0.24 обе руки на рукояти, 0.36-0.58 копит, 0.58-0.81 разворот на 180, 0.81-1.06 держит вес, 1.06-1.25 выпад и взмах, 1.25 выпуск, свободен с 1.8. Летит 220 стадов в секунду, взрыв один.
Ключи в `moves.py` стоят по старому времени, в игровое их переводит `GAME` в `clock.py` (та же строка в `src/client/Celestial/init.luau`).
Левая кисть каждую 1/60 секунды стоит ровно на рукояти, кромка меча всю дорогу смотрит туда, куда пойдёт последний взмах.
Эффекты считаются кодом игры, а не Geometry Nodes: в Blender только тело и меч.
