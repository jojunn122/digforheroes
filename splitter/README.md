# World Splitter: 2-й скилл Hodrek (E)

Слово владельца (2027-01-02), полное задание: [notes/briefs/world_splitter.md](../notes/briefs/world_splitter.md). Стоит вместо Maelstrom Crown. Ролик `gemini_generated_video_6523ee87.mp4` в чат не дошёл: сделано по тексту, с роликом не сверяли.

## Где что

| Что | Где |
|---|---|
| Hodrek с бисенто в руках | `splitter/blender/model.py` (берёт всё у `seismic/blender/model.py`) |
| Тело и древко: один удар сверху вниз | `splitter/blender/moves.py`, время в `clock.py` |
| Земля: плиты, стены каньона, шов | `splitter/blender/forms.py`, одни и те же для Blender и игры (`FxSplitNear`, `Far`, `Wall`) |
| Мастер-сцена: 2400 кадров, 240 в секунду, 3840 x 2160 | `splitter/blender/scene.py` |
| Записи для игры | `src/shared/SplitterClipData.luau` (пишет `game.py`), сустав `handR` это само бисенто |
| Сцена на 10 секунд движком игры | `splitter/film.luau`, запись `splitter/data/Cine.luau` |
| Звук | `tools/sound_splitter.py` -> `assets/sounds/split_*.ogg` |

| В задании | В игре |
|---|---|
| WorldSplitterController, Cleanup | `src/client/Splitter/init`, уборка `Seismic/Cleanup` |
| WorldSplitterConfig | `Splitter/Config` (вид), `SkillShapes.Split` (время, скорость, длина), `Balance.HeroSkills.Hodrek[2]` (урон) |
| WorldSplitterAnimation, Bisento | `SplitterClipData`, `DANCES.splitter`, пометка `staff` в `Titan` |
| WorldSplitterQuakeSphere, SpaceFracture | `Seismic/Fist`, `Seismic/Fracture`, те же, что у Q |
| WorldSplitterGroundCrack | `Splitter/Crack` |
| WorldSplitterTectonicPlates, Collapse | `Splitter/Plates`, каньон `Splitter/Canyon` |
| WorldSplitterDebris, Camera | `Forms.fling`, `Fx.Dust`, `Cine`, тряска `Seismic/Shake` |
| WorldSplitterServer | `SkillShapes` (`splitter`) и `H.skill` в `Main.server` |

## Время

В игре: обе руки на древке 0.29, сфера 0.22-0.52, замах 0.55-0.86, удар 1.00, трещина бежит 280 стадов в секунду, плиты падают с 1.2 до 3.5, герой свободен с 1.65, земля возвращается на 5.4.
Сцена: хват 1.5, замах 3.0, удар 4.083 (кадр 981), трещина до 5.5, плиты до 7, каньон до 8.5.

## Земля

Кусок земли 72 стада вдоль трещины, 47 плит, края кусков сходятся. Плита живёт по формуле от времени (`Plates.step`): дошла трещина, дрогнула, отъехала, сорвалась. До 23 стадов от трещины всё падает в каньон, дальше слева встаёт, справа оседает, часть правого края обваливается следом.
На делянке размер 0.62 (`Config.Mine`): она вся 54 стада. Блоки под плитами на время спрятаны только у того, кто смотрит, поэтому каньон настоящей глубины (40 стадов на делянке, 65 в сцене). Сервер ломает свои блоки: место удара, трещину и полосу обвала. На цельном полу арены прорезать пол нельзя: плиты двигаются, а глубину рисует тёмная подложка. В шахте со ступенями и при ударе вниз ходят настоящие блоки (`Splitter.rough`).

## Собрать заново

`W` любая папка вне репозитория, нужны `bpy` 5.3, `numpy`, `scipy`, `pillow`:

```
PY=python splitter/blender/run.sh W --fbx     # Splitter_Hero.blend: Ground, Air, Cine и три FBX
python splitter/blender/game.py W
python splitter/blender/forms.py
python splitter/blender/scene.py W            # Splitter_Master.blend, около 40 секунд
python splitter/blender/scene.py W --shot 620,1010,1600,2390 960
```

## Снять

```
FAR=60 EYE=play GRID=13 python3 tools/film.py Hodrek 2 папка/имя --fps 60 --ss 2
SKILL2=1 GRID=24 python3 tools/film.py Hodrek cine папка/имя --fps 60 --ss 2
python3 tools/sound_splitter.py mix звук.wav cine 10
```
