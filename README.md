# Dig For Heroes

Симулятор копания для Roblox. Копаешь землю скиллами своего героя, находишь данжи, побеждаешь боссов и забираешь их себе в коллекцию.

![Превью](docs/preview.png)

Картинки сняты в отдельном просмотрщике. В Roblox Studio свет и текстуры выглядят иначе.

## Как запустить

Открой `DigForHeroes.rbxl` в Roblox Studio и нажми Play.

## Что где лежит

| Файл | Что внутри |
| --- | --- |
| `src/shared/Config.luau` | Главные настройки и номера геймпассов |
| `src/shared/Heroes.luau` | Редкости, герои, скиллы |
| `src/shared/Worlds.luau` | Миры, слои, руды |
| `src/shared/Relics.luau` | Реликвии и рецепты |
| `src/shared/Balance.luau` | Все формулы баланса |
| `src/shared/SkillShapes.luau` | Формы ударов |
| `src/shared/Rig.luau` | Модели героев и мобов |
| `src/server/Main.server.luau` | Главный серверный скрипт |
| `src/shared/Layout.luau` | Чертёж карты: порт, острова, мостики |
| `src/server/Map.luau` | Порт в центре карты |
| `src/client/Scenery.luau` | Море, горизонт и природа каждого мира |
| `src/server/Mine.luau` | Делянка и блоки |
| `src/server/Dungeon.luau` | Волны мобов и босс |
| `src/server/Data.luau` | Сохранения |
| `src/client/Main.client.luau` | Управление и камера |
| `src/client/Ui.luau` | Интерфейс |
| `src/client/Fx.luau` | Эффекты и звуки |

## Как менять код

Исходники лежат в `src`. Игру из них собирает [Rojo](https://rojo.space):

```
rojo build -o DigForHeroes.rbxl
```

Чтобы правки из `src` сразу попадали в открытую Studio, запусти `rojo serve` и подключись плагином Rojo.

Если поменять скрипт прямо в Studio, в `src` он сам не обновится. Перенеси правку в файл, иначе следующая сборка её затрёт.

## Для Claude и Codex

Правила и общая память агентов: [AGENTS.md](AGENTS.md) и папка [notes](notes). Папку репозитория можно открыть в Obsidian как хранилище.

## Перед публикацией

1. Поставь максимум 8 игроков на сервер: делянок ровно 8.
2. Включи Studio Access to API Services, чтобы проверять сохранения в Studio.
3. Создай 3 геймпасса и впиши их номера в `src/shared/Config.luau`.
