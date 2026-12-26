# Телефон: детали и частицы на пике

Связано: [[STATUS]], [[DECISIONS]]

Сколько деталей эффектов и частиц видно в самый тяжёлый миг. Замер 2026-12-23 в имитации на готовой сборке: `python3 tools/peak.py`. Модели героев и блоки сюда не входят. На настоящем телефоне не проверено.

Итог: 25 обычных скиллов переделаны на сетки, и на телефоне они вместе стали легче на 40% (4031 → 2432). Пределы: 380 деталей на телефоне, 1100 на компьютере. Самый тяжёлый обычный скилл: Dozen Cinders. Катсцены не менялись, они тяжелее всего.

Число деталей не говорит о размере: одна сетка тяжелее бруска, зато рисуется за один раз. Поэтому скорость на телефоне надо смотреть вживую.

## Общая сборка (2026-12-26)

Все новые скиллы вместе, `python3 tools/peak.py`. Самый тяжёлый на телефоне: Worldforge, 335 + 46 (предел 380 деталей). Обычные скиллы до 136 деталей. Катсцену Moonfall этот замер не снял (показал ноль), её смотри в таблице ниже. На настоящем телефоне не проверено.

| Герой | Скилл | Компьютер: детали + частицы | Телефон |
|---|---|---|---|
| Bozzo | Twin Spring Cannon | 64 + 9 | 35 + 5 |
| Bozzo | Heel Quake | 110 + 10 | 54 + 4 |
| Tazo | Gale Crescent | 58 + 9 | 23 + 5 |
| Tazo | Twin Cross Cut | 112 + 10 | 57 + 5 |
| Skarn | Frostbite Lunge | 117 + 47 | 87 + 19 |
| Skarn | Glacier Spikes | 201 + 68 | 77 + 27 |
| Skarn | Lantern Wail | 153 + 59 | 96 + 21 |
| Tilda | Bubble Barrage | 113 + 25 | 63 + 9 |
| Tilda | Grumble Cloud | 118 + 37 | 70 + 13 |
| Tilda | Skyfall Suds | 166 + 50 | 89 + 17 |
| Bramble | Seedling Siege | 211 + 31 | 102 + 11 |
| Bramble | Harbor Breaker | 164 + 55 | 68 + 20 |
| Bramble | Thousand Pip Storm | 131 + 40 | 78 + 13 |
| Rukko | Falling Bonfire | 152 + 49 | 55 + 20 |
| Rukko | Carnival Cyclone | 76 + 85 | 29 + 29 |
| Rukko | Three Suns | 193 + 63 | 71 + 26 |
| Brannok | Slag Shot | 257 + 33 | 115 + 10 |
| Brannok | Molten Crawl | 190 + 36 | 107 + 11 |
| Brannok | Dozen Cinders | 193 + 25 | 102 + 8 |
| Brannok | Worldforge | 1085 + 126 | 335 + 46 |
| Brannok | Worldforge (cutscene) | 1057 + 264 | 333 + 54 |
| Selka | Needle Tide | 234 + 114 | 111 + 24 |
| Selka | Undertow Throw | 173 + 94 | 76 + 52 |
| Selka | Leaden Sky | 192 + 55 | 99 + 16 |
| Selka | Moonfall | 345 + 199 | 102 + 70 |
| Hodrek | Skybreaker | 263 + 90 | 119 + 18 |
| Hodrek | Maelstrom Crown | 318 + 91 | 136 + 21 |
| Hodrek | Deepquake | 263 + 85 | 125 + 23 |
| Hodrek | Twin Leviathans | 461 + 287 | 163 + 53 |
| Hodrek | Twin Leviathans (cutscene) | 352 + 307 | 107 + 65 |

## Замер 2026-12-23, до новых скиллов

| Герой | Скилл | Компьютер: детали + частицы | Телефон | Телефон было, всего | Меньше на |
|---|---|---|---|---|---|
| Bozzo | Twin Spring Cannon | 64 + 9 | 35 + 5 | 32 | -25% |
| Bozzo | Heel Quake | 110 + 10 | 54 + 4 | 27 | -115% |
| Tazo | Gale Crescent | 58 + 8 | 23 + 4 | 61 | 56% |
| Tazo | Twin Cross Cut | 112 + 10 | 57 + 5 | 83 | 25% |
| Skarn | Frostbite Lunge | 117 + 46 | 87 + 19 | 106 | 0% |
| Skarn | Glacier Spikes | 200 + 68 | 80 + 23 | 104 | 1% |
| Skarn | Lantern Wail | 146 + 58 | 91 + 21 | 113 | 1% |
| Tilda | Bubble Barrage | 112 + 24 | 62 + 9 | 105 | 32% |
| Tilda | Grumble Cloud | 116 + 33 | 70 + 13 | 82 | -1% |
| Tilda | Skyfall Suds | 162 + 47 | 88 + 17 | 147 | 29% |
| Bramble | Seedling Siege | 213 + 30 | 104 + 11 | 183 | 37% |
| Bramble | Harbor Breaker | 164 + 53 | 68 + 19 | 190 | 54% |
| Bramble | Thousand Pip Storm | 131 + 37 | 79 + 13 | 118 | 22% |
| Rukko | Falling Bonfire | 152 + 49 | 55 + 21 | 110 | 31% |
| Rukko | Carnival Cyclone | 76 + 85 | 28 + 31 | 200 | 70% |
| Rukko | Three Suns | 196 + 68 | 70 + 24 | 244 | 61% |
| Brannok | Slag Shot | 273 + 37 | 86 + 13 | 140 | 29% |
| Brannok | Molten Crawl | 180 + 51 | 81 + 17 | 158 | 38% |
| Brannok | Dozen Cinders | 578 + 143 | 231 + 49 | 381 | 27% |
| Brannok | Worldforge | 1135 + 127 | 370 + 46 | 413 | не менялась |
| Brannok | Worldforge (cutscene) | 1108 + 260 | 369 + 55 | 419 | не менялась |
| Selka | Needle Tide (меч из камней) | 232 + 114 | 110 + 24 | 246 | 46% |
| Selka | Undertow Throw (каменный куб, зона 3 на 3) | 174 + 94 | 75 + 52 | 153 | 17% |
| Selka | Drifting Skerry | 154 + 47 | 57 + 18 | 158 | 53% |
| Selka | Moonfall | 717 + 198 | 210 + 69 | 279 | не менялась |
| Selka | Moonfall (cutscene) | 822 + 372 | 236 + 88 | 324 | не менялась |
| Hodrek | Skybreaker | 338 + 81 | 130 + 26 | 295 | 47% |
| Hodrek | Maelstrom Crown | 191 + 67 | 79 + 24 | 184 | 44% |
| Hodrek | Deepquake | 201 + 90 | 79 + 22 | 411 | 75% |
| Hodrek | Twin Leviathans | 1666 + 207 | 327 + 87 | 414 | не менялась |
| Hodrek | Twin Leviathans (cutscene) | 2277 + 244 | 370 + 117 | 488 | не менялась |
