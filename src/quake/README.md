# QuakeUltimate: катсцена ульты Hodrek

Файл владельца `QuakeUltimate.rbxm` (2027-01-02), в игре лежит в `ReplicatedStorage.QuakeUltimate`. Звук, модели, камера, время и рисунок его, их не меняем без его слова.

- Запускает `src/client/QuakeScene.luau` через `Scene` (F у Hodrek, скилл Twin Leviathans). Там же Hodrek в главной роли и скин игрока.
- Добавлено в `Cutscene`: `opts.origin`, `opts.caster`, `opts.manual` и `h.step(dt)`, `h.alive()`, `h.fov`, `Cutscene.clean()`. В `CasterAnim` ключи открыты наружу (`sample`).
- Те же модули рисуют удар в мире, уменьшенный (`client/Billow`): размер `Fx.K`, сколько источников брызг `Fx.few`, сдвиг линии удара `Fx.mid`. Вся сцена идёт с `K = 1`. Новое число в стадах в этих модулях умножай на `K`.
- Убрано из файла: тестовая кнопка `QuakeTest`, серый манекен, `READ_ME`.
- `Assets.rbxm`: модели, текстуры и звуки по ссылкам на Roblox, без игры их не увидеть. Из файла снято пустое поле `Tags` в новом формате: `rojo` и `lune` на нём падали. Остальное сверено до и после сборки: ссылки все на месте.
- Тест: `lune run tests/quakeshow.luau` (ещё `SKIN=1`, `SKIN=6`, `TOUCH=1` и `live`). Посмотреть героя в сцене: `python3 tools/film.py Hodrek scene папка/имя` (волны и текстуры там не видны).
