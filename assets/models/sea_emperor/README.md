# Морской император (рейд-босс)

![вид](preview.jpg)

13 стадов ростом (2.5 игрока), 24 детали, 9906 треугольников. В игре это модель героя Hodrek.

| Файл | Зачем |
| --- | --- |
| `sea_emperor_blender.py` | готовый скрипт для Blender, работает сам по себе. Краски и настройки вверху |
| `export/` | то, что он выдаёт: FBX и карты |
| `sea_emperor.sculta` | сама модель, форму правим здесь |
| `build.py`, `blender_template.py` | собирают скрипт для Blender из модели |
| `to_luau.py` | режет модель по суставам и пишет `src/shared/HodrekMesh.luau` для игры |
| `../../../tools/model/pack.py` | упаковка треугольников, общая для всех моделей |
| `check.py`, `preview.py` | проверка экспорта и картинки |

## В Blender

Scripting → Open → `sea_emperor_blender.py` → Run Script. Файлы лягут в `SeaEmperor_export` рядом с `.blend`. Проверено на 4.2 и 5.3.

## В Roblox Studio

File → Import, **Scale Unit = Stud**, **World Forward = Front**.

- `SeaEmperor_Parts.fbx`: отдельные детали с чистыми именами (`Head`, `UpperTorso`, …), точки поворота в суставах.
- `SeaEmperor_Rigged.fbx`: то же на скелете R15, детали названы `Head_Geo`, …
- `TitanBisento.fbx`: оружие, хват в нуле координат. Камень отдельной деталью: ему можно поставить материал Neon.
- Карты `SeaEmperor_*.png` для `SurfaceAppearance`. Картинка одна на всю модель.
- Знак на спине (`CoatEmblem`) отдельный. Спина под ним плоская: его можно удалить и положить свой Decal.

## Поменять форму

Нужны [Sculta](https://github.com/wrong-nebula/sculta) и Python с `bpy` (`pip install bpy`).

```
python3 build.py /путь/к/sculta
python3 sea_emperor_blender.py -- export
python3 check.py export
python3 preview.py папка_для_картинок
python3 to_luau.py
```

Скрипт пишет ещё `SeaEmperor.obj`, в репозиторий его не кладём.
