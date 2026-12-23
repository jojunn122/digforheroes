# Телефон: детали и частицы на пике

Связано: [[STATUS]], [[DECISIONS]]

Сколько деталей эффектов и частиц видно в самый тяжёлый миг. Замер 2026-12-23 в имитации: `python3 tools/peak.py` (около минуты). Модели героев и блоки сюда не входят. На настоящем телефоне не проверено.

Итог: на телефоне в сумме на 36% меньше, чем было (9896 → 6317), на компьютере ничего не изменилось. Самый тяжёлый удар на телефоне был 866 деталей, стал 376. Треть и больше убрана у всех тяжёлых ударов Selka и Hodrek и у Dozen Cinders, у остальных тяжёлых 26-32%. У лёгких (до 200 деталей) почти не трогал: там экономить нечего, а большие кольца из восьми кусков выглядели углами.

| Герой | Скилл | Компьютер: детали + частицы | Телефон | Телефон было | Меньше на |
|---|---|---|---|---|---|
| Bozzo | Twin Spring Cannon | 30 + 9 | 27 + 5 | 28 + 5 | 3% |
| Bozzo | Heel Quake | 32 + 10 | 23 + 4 | 30 + 5 | 23% |
| Tazo | Gale Crescent | 101 + 33 | 48 + 13 | 65 + 16 | 25% |
| Tazo | Twin Cross Cut | 135 + 49 | 62 + 21 | 102 + 26 | 35% |
| Skarn | Frostbite Lunge | 80 + 32 | 54 + 15 | 80 + 19 | 30% |
| Skarn | Glacier Spikes | 66 + 73 | 45 + 23 | 45 + 34 | 14% |
| Skarn | Lantern Wail | 85 + 77 | 60 + 27 | 64 + 37 | 14% |
| Tilda | Bubble Barrage | 111 + 68 | 73 + 32 | 61 + 39 | -5% |
| Tilda | Grumble Cloud | 78 + 46 | 64 + 18 | 62 + 25 | 6% |
| Tilda | Skyfall Suds | 176 + 85 | 116 + 31 | 119 + 43 | 9% |
| Bramble | Seedling Siege | 272 + 53 | 158 + 25 | 178 + 29 | 12% |
| Bramble | Harbor Breaker | 327 + 68 | 163 + 27 | 187 + 40 | 16% |
| Bramble | Thousand Pip Storm | 150 + 50 | 91 + 27 | 92 + 27 | 1% |
| Rukko | Falling Bonfire | 403 + 51 | 147 + 21 | 208 + 27 | 29% |
| Rukko | Carnival Cyclone | 449 + 97 | 161 + 33 | 236 + 46 | 31% |
| Rukko | Three Suns | 566 + 93 | 206 + 34 | 287 + 47 | 28% |
| Brannok | Slag Shot | 307 + 45 | 123 + 17 | 172 + 23 | 28% |
| Brannok | Molten Crawl | 368 + 55 | 139 + 19 | 185 + 28 | 26% |
| Brannok | Dozen Cinders | 950 + 173 | 318 + 63 | 553 + 84 | 40% |
| Brannok | Worldforge | 1137 + 127 | 367 + 46 | 536 + 65 | 31% |
| Brannok | Worldforge (cutscene) | 1110 + 260 | 364 + 55 | 529 + 85 | 32% |
| Selka | Needle Tide | 604 + 80 | 204 + 42 | 377 + 45 | 42% |
| Selka | Undertow Throw | 429 + 47 | 134 + 19 | 225 + 26 | 39% |
| Selka | Drifting Skerry | 411 + 73 | 130 + 28 | 216 + 38 | 38% |
| Selka | Moonfall | 716 + 198 | 210 + 69 | 366 + 101 | 40% |
| Selka | Moonfall (cutscene) | 820 + 372 | 236 + 88 | 392 + 135 | 39% |
| Hodrek | Skybreaker | 987 + 89 | 264 + 31 | 501 + 39 | 45% |
| Hodrek | Maelstrom Crown | 822 + 76 | 156 + 28 | 273 + 39 | 41% |
| Hodrek | Deepquake | 1069 + 94 | 376 + 35 | 627 + 46 | 39% |
| Hodrek | Twin Leviathans | 1667 + 192 | 326 + 88 | 798 + 98 | 54% |
| Hodrek | Twin Leviathans (cutscene) | 2277 + 244 | 371 + 117 | 866 + 119 | 50% |
