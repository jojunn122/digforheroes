# Azure Cataclysm: выпад и удар в землю (отдельная тестовая сцена)

Слово владельца (2027-01-01): способность по его ролику, сначала в Blender, отдельно от игры. Существующие герои, скиллы и свет игры не тронуты. Герой сцены: Korrag, его облик прежний.

## Посмотреть в Roblox Studio

Открыть `AzureCataclysm_Development.rbxl`, включить **File → Game Settings → Security → Allow Mesh / Image APIs**, нажать Play.

| Клавиша | Что |
|---|---|
| G | полная сцена, 10 секунд, своя камера |
| H | удар в бою, 2.8 секунды: сервер проверяет стену, путь, перезарядку и урон |
| J, K | вчетверо медленнее, пропустить |
| F, T | меньше вспышек, без сильной тряски |

Слева от площадки стоит стена: удар в неё короче. Справа три мишени с атрибутом `Health`.

## Что где

- `blender/clock.py`: все моменты времени в одном месте. `moves.py`: хореография ключами. `hero.py`: контрольный риг (IK и дуга от плеча), запись, FBX, отчёт о ступнях и клинке.
- `blender/land.py`: плиты, трещины по швам, камни со своей физикой. `stage.py`: сцена, камера на риге, свет. `render.py`: кадры (Cycles, Compositor). `pack.py`: данные для Roblox. `check_fbx.py`: сверка FBX с мастером.
- `src/Core.luau`: формы всей энергии от времени. Один файл рисует и в Blender (через `tools/fx.luau` и `ribbons.py`), и в Roblox.
- `src/Show.luau`: модуль способности. `Ribbons`: живые сетки, созданы заранее. `Track`: запись тела, камней и камеры. `Server.server.luau`, `Main.client.luau`: тестовое место.
- `data`, `src/Path.luau`: пишет `pack.py`, руками не правится.

## Собрать заново

Нужны `bpy` 5.3, `scipy`, `pillow` в своём окружении, `lune`, `rojo` и Sculta (`python3 tools/model/model.py setup`). Папка `W` любая, вне репозитория. Запускать из папки `azure`.

```
python ../tools/model/blend.py Korrag W
python blender/hero.py W Korrag --blend     # с --fbx ещё и четыре FBX
python blender/land.py W
python blender/stage.py W 30                # 30: сколько кадров ролика в секунду
lune run tools/fx.luau W
python blender/render.py W W/frames all 1280 8
python blender/post.py W/frames W/ролик.mp4 30
python blender/pack.py W
rojo build -o AzureCataclysm_Development.rbxl
```

Позы без эффектов: `python blender/look.py W лист.png side 0,1.5,2.2`.

Проверка без Studio, из корня репозитория (`GUI=AzureTest GO=CINEMATIC OWNMESH=1`):

```
TEST=1 lune run awakening/tools/film.luau azure/AzureCataclysm_Development.rbxl
python3 awakening/tools/film.py azure/AzureCataclysm_Development.rbxl папка/имя --fps 60 --ss 2
CAST=30,14,0 T1=5 python3 awakening/tools/film.py azure/AzureCataclysm_Development.rbxl папка/имя --fps 60
```

## Перенос в Dig For Heroes

Пока не сделан: ждём слова владельца, чей это скилл. Понадобится:

1. Папки `src` и `data` в ReplicatedStorage рядом с `Reckon`. `Show.load(данные, папка, breathe, false)` один раз, заранее. `false`: без тестовой площадки.
2. Клиент: `Show.cast(место, сколько прошло, дальность, свой ли)` или `Show.cinema(место)`, каждый кадр `Show.step(dt, глаз)`.
3. Сервер: путь и урон по образцу `Server.server.luau`, числа из `Path`. Ямы в шахте бьёт обычный `SkillShapes`, наши плиты только украшение.
4. Тело двигает либо `Show`, либо игра, не оба сразу.

FBX можно загрузить и через Animation Editor, но скелет должен быть с теми же именами костей. Модулю они не нужны: движение лежит в `data`.
