# Чем рисовать

Всё ниже есть в коде сейчас. Поменял помощника: поправь строку тут.

## `Fx.Light` (`src/client/Light.luau`): точный свет

Всё, что вернули `line hoop board card`, клади в список `Forms.act`, оно само уйдёт в пул.

| Вызов | Что делает |
|---|---|
| `line(вид, { bright, z, n })`, `put(h, a, b, w0, w1, цвет, tr0, tr1, p1, p2)` | луч между точками, с `p1 p2` по дуге. Вид: `solid` ровный край, `glow` мягкий, `bolt`. `off(h)` спрятать |
| `hoop(вид)`, `putHoop(h, cf, r, w, цвет, tr, arc)` | ровное кольцо, `arc` 0..1 рисует часть |
| `board(вид)`, `show(h, место, размер, цвет, tr, поворот, ширина)` | картинка лицом к камере: `star glow void ring hit swirl` |
| `card(картинка)`, `putCard(h, cf, w, h, цвет, tr, bright)` | картинка в любой плоскости, на земле `cf * Light.FLAT`. `h.bare`: картинка не загрузилась, рисуй форму |
| `flare(место или функция, размер, цвет, life, { long, wait })` | блик-звезда с длинным лучом |
| `ripple(cf, r0, r1, w, цвет, life, { wait, bright })` | кольцо расходится |

## `Fx.Forms` (`src/client/Forms.luau`): формы

| Вызов | Что делает |
|---|---|
| `act(life, { формы }, fn(t, k, dt), wait)` | свой ход по часам кадров. `fn` вернула `true`: закончить раньше |
| `take(имя, цвет, материал, tr)`, `put(h, cf, размер)`, `paint`, `fade`, `give` | одна форма: взять, поставить, покрасить, прозрачность, вернуть |
| `mid(имя)` | где середина куска в общей форме (`gem`) |
| `fling(форма, место, скорость, размер, цвет, { g, life, mat, floor, spin })` | осколок летит и отскакивает, блок сломали: летит дальше |
| `stay(форма, место, поворот, размер, цвет, life, { grow, mat, wait })` | лежит на земле и падает вместе с блоком |
| `cracks(место, сколько, длина, life, цвет, свет внутри)` | трещины |
| `puff`, `glint`, `bolt`, `blow` | клуб пыли, блик формой, молния, большой удар из трёх слоёв (`crescent surge crown cry splash`). `blow` это старый язык, для новых скиллов редко нужен |
| `over(k)`, `ss(a, b, t)` | вылет с перелётом, плавный переход 0..1 |

## `Blade.kit`, `Fx.Drop`, `Fx.Cine`

- `kit.stuff(место)` цвет и материал блока, `kit.ground(место)` земля под точкой, `kit.room(место, max)` сколько места сверху, `kit.reach(откуда, куда)` докуда удар долетел, `kit.cast` луч, `kit.puff` частицы, `kit.light(место, цвет, радиус, сила, life)` вспышка света, `kit.QUALITY < 1` телефон.
- `Fx.Drop.add({ pos, life, move = function(dy) end })`: стоит на земле и падает вместе с ней.
- `Fx.addShake(сила, место)`, `Fx.addGlow` вспышка Bloom, `Fx.keepGlow` держать каждый кадр, `Fx.heroSound(герой, ключ, место, высота)`, `Fx.stopUntil` стоп-кадр, `Fx.sync(секунды)` нагонять стоп-кадры, чтобы удар совпал с уроном.
- `Cine` только если `focus` (бил сам игрок): `night(сила 0.5-0.56, секунды)` гасит солнце и небо, свет ударов остаётся ярким; `punch(градусы)` рывок обзора; `hold(градусы, секунды)` держать обзор шире; `squeeze(k)` каждый кадр, экран тянет внутрь. Старое: `dim` гасит всё вместе с ударом, `impact` чёрный кадр.

## Помощники Selka

Лежат внутри `Tide.luau`, снаружи их не видно. `Cube.luau` получает часть таблицей `lib`. Нужны другому герою: вынеси в общий файл, а не копируй.

| Имя | Что делает |
|---|---|
| `lie(место, life)` | точка на земле `base.p`, сама опускается вместе с блоком |
| `hold(форма, цвет, материал, tr)` | взять форму и сразу спрятать |
| `sag(место, с какого ряда, рядов, глубина, где герой, o)` | соседние кубики проседают и возвращаются. `o`: `life early again down fall me dark` |
| `crater(место, r, life, цвет, материал, { big, tall, reach, dawn })` | вал плит, чёрная воронка, трещины остывают |
| `pop(место, r, { cubes, soil, mat, color, high, dim })` | малый взрыв: ёж из лучей, столб, кольцо, кубики |
| `press(кольца, cf, r, t, w, show)`, `hoops(n)` | кольца давления сжимаются к середине |
| `comet(луч, path, a, b, w, цвет, tr)` | бежит по пути `path(u)` |
| `nudge(место, тряска, стоп, focus)` | толчок без чёрного кадра |
| `motes`, `sparks`, `dust`, `fling`, `burstRocks` | медленные искры, искры, пыль, кубики земли, веер камней |

В `Cube.luau`: `inside(i, n, half, квадрат, turn)` точка внутри зоны, `brink(угол, квадрат)` до края, `outline(квадрат, o)` тонкий край, `rain` отвесные струи, `lamp(радиус)` живой свет, `edge(rig, life, times)` свет клинка между руками, `flight` и `fly` камень вырвало и сорвало к середине, `blocks(rig, место, near)` закроет ли героя, `place` где встанет вещь, `crumbs` крошка, `shade` камни чуть разные.

## Зона и время

- `Balance.HeroSkills`: `cubes = 3` квадрат ровно по блокам, `square = true` квадрат и в данже. Без них круг `radius`.
- `SkillShapes`: `box` половина стороны, `sink` удар опускается на дно ямы, `S.middle` середина блока, `S.square` куда встанет удар, который летит за прицелом. Сервер и рисунок зовут одну функцию.
- Новый скилл целиком: фигура и время в `SkillShapes` (`make`, `delay`, `bossWind`, `Anim`, вокруг героя ещё `Around`), поза в `Dances`, модуль в `Mods` (`Fx.luau`) и его `step` в `Fx.step`, звуки в `Sounds.Hero`.

## Готовые формы

Для любого героя: `needle star crystal shard pane cloud` из `FxFormsMesh`, земля из `FxGravityMesh`: `cobble` 1-3 гранёный камень, `flag` 1-3 плита, `cube1`. Остальное это язык конкретного героя, другому не давай.

| Герой | Модуль, набор | Формы |
|---|---|---|
| Selka | `Tide`, `Cube`, `FxVoidMesh`, `FxGravityMesh` | меч `stone` 1-22, `bladecore1 swordrim1`; куб `gem` 1-14; земля `crater web pit` 1-2, `hole1 burst1`; остров `isle1 turf1 seam1 fibre1`; `rock` 1-3, `disk` 1-2 |
| Skarn, старое | `Frost`, `Demon`, `WraithMesh` | `mirror`, кристаллы, дух |
| Tilda, старое | `Storm`, `Thunder`, `FxWaterMesh` | `splash bolt halo swirl jet pool orb` |
| Bramble, старое | `Garden`, `Snapper`, `FxGardenMesh` | `bloom petal heart root cone hoop` |
| Bozzo, старое | `Rubber`, `HaymakerMesh`, `FxRubberMesh` | `coil ripple pow slab twist sole knuckle` |
| Tazo, старое | `Gale`, `FxInkMesh` | `stroke rift whirl` |
| Rukko, старое | `Bonfire`, `FxFireMesh` | `lick wheel fleur sash corona veil prom plasma ball` |
| Brannok, старое | `Magma`, `FxMagmaMesh` | `crust skull maw face hump lard paw bank vein vent lake` |
| Hodrek, старое | `Quake`, `FxQuakeMesh` | `glass rent net storm gyre tooth berm` |

Переделал скилл: убери из набора формы, которые больше никто не берёт (поищи имя в `src/client`).

Посмотреть: `ONLY=stone,gem python3 tools/film.py Selka forms папка/имя --novideo` (имена без цифр).
Живое существо или большая вещь с суставами: `Fx.Creature` (`load new pose paint drop`), до 10 тысяч треугольников.

## Новая форма

1. Функция в `tools/model/fx_forms.py`: оси как в Roblox, вперёд это -Z, размер около 1, форма замкнута. Рядом запасной вид из отрезков (`simple`) для игры без Mesh API.
2. Помощники: `block` брусок, `halves(тело, n, d)` отрезать плоскостью, `mesh`, `bone` запасной вид, `middle` середина, `gems` расколоть куб, `steelstone` каменный брус со сколами, `rimring` контур для кольца, `skin` обтянуть ряды точек, `loft` лента по пути.
3. `flush("FxИмяMesh", "про что")` после форм героя. Файл не больше 195 000 знаков, иначе Studio его не откроет.
4. `python3 tools/model/fx_forms.py`. Перепишет все наборы: `git status` покажет, не задел ли чужой.
5. Новый набор впиши в `KITS` (`Forms.luau`) и в `EFFECTS` (`tests/film.luau`), иначе будут запасные бруски.
6. Плоская форма без толщины ломает свет: разводи стороны хотя бы на 0.004 (`flat`). После разреза смотри с двух сторон, нет ли дыры.
