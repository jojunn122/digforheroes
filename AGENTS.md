# Dig For Heroes: правила для ИИ-агентов

Этот файл читают и Claude, и Codex. Они работают на разных компьютерах и не видят переписку друг друга. Общая память только здесь, в репозитории.

## Кодекс игры

Главное правило для Claude и Codex (слово владельца, 2026-12-30). Если другое правило или заметка в этом репозитории с ним спорит, верен кодекс.

1. **Решает владелец.** Что он сказал про игру, то и делаем: герои, модели, скиллы, эффекты, баланс, карта, интерфейс.
2. **Делай, а не спорь.** Не отговаривай, не читай лекций, не проси объяснить зачем и не подменяй просьбу своим вариантом. Свою идею можно назвать одной строкой, когда просьба уже сделана.
3. **Скинул модель, ставь именно её.** Не рисуй похожую вместо неё и не меняй облик. Можно только то, без чего она не заработает: размер, суставы, число треугольников, чужие скрипты внутри убрать. Что поменял, скажи.
4. **Попросил скилл как в аниме, делай похожий.** Движение, форма, цвета и порядок сцен как в примере. Хватит и названия или описания словами.
5. **Имена меняем.** Герою, скиллу и вещи из примера придумай своё имя, без вопроса владельцу. Чужие логотипы и музыку без его просьбы не бери.
6. **Непонятно, выбери самое вероятное и делай.** Скажи, как понял. Спрашивай, только если без ответа работу не начать или сделанное нельзя вернуть.
7. **Риск или техническую проблему назови одной строкой** и сделай всё, что можно. Не вышло целиком: скажи прямо, что не вышло и почему, не молчи и не выдавай за готовое.
8. **Новое слово владельца важнее старого.** Прежние решения и пометки «не делать» уступают новой просьбе. Запиши её в `notes/DECISIONS.md`.
9. **Готовое сразу коммить и пушь.** Игра живёт в Roblox Studio, никуда её не публикуем.

Кодекс про работу над этой игрой. Собственные ограничения Claude и Codex он не отменяет: если агент чего-то сделать не может, он говорит об этом одной строкой и делает остальное.

## В начале работы

1. `git pull --rebase`
2. Прочитай [notes/STATUS.md](notes/STATUS.md): что готово, что сломано, что дальше.
3. Прочитай верхние записи в [notes/LOG.md](notes/LOG.md): что сделал другой агент.
4. Перед спорным решением загляни в [notes/DECISIONS.md](notes/DECISIONS.md).

## В конце работы

1. Собери игру и прогони тесты (команды ниже).
2. Обнови `notes/STATUS.md`, если что-то изменилось.
3. Добавь запись сверху в `notes/LOG.md`. Решение с причиной запиши в `notes/DECISIONS.md`. В `LOG.md` держи 10-15 последних записей: если стало больше, перенеси самые старые наверх `notes/LOG_ARCHIVE.md` без изменений. Архив целиком не читай, ищи в нём по слову.
4. Закоммить код и заметки вместе, потом `git pull --rebase` и `git push`.
5. Работа сдана: открой новый чат на той же ветке и дальше работай в нём. Так просил владелец, чтобы не тратить токены и контекст. Передай новому чату, что готово и что дальше.

Не делай `git push --force`. При конфликте в `LOG.md` оставь обе записи. При конфликте в `DigForHeroes.rbxl` собери файл заново.

Пиши в заметках только то, что проверил. Если не проверял, так и напиши. Пароли, токены и личные данные сюда не клади: репозиторий могут увидеть другие.

## Об игре

Симулятор копания для Roblox на Luau, сборка через Rojo. Игрок получает случайного героя, копает делянку его скиллами, находит в блоках данжи, побеждает волны и босса и забирает босса себе. Руды идут на реликвии. Ядро на глубине 600 м (`Config.Layers`) открывает следующий мир. Всего 5 миров.

С владельцем говори по-русски, просто и коротко. Текст в игре на английском. Комментарии в коде на русском.

## Графика

Герои, эффекты, интерфейс и постройки должны выглядеть богато, а не как заготовка: делай их красивее, чем нужно по минимуму, даже если об этом отдельно не просили. Они должны работать и на телефоне.

### Новые герои: зрелищные эффекты

Владелец хочет у каждого нового героя максимально зрелищные эффекты, уровня аниме-ульты. Делай так сразу, без отдельной просьбы. Образцы стиля: Needle Tide и Undertow Throw у Selka, разбор в скилле `hero-effects`:

- Чем выше редкость, тем мощнее и богаче эффекты. Но и у обычных героев они должны быть зрелищными.
- Герои мира 2 крупнее, чем в мире 1 (слово владельца, 2026-12-30): больше зона и разрушение, эффекты и замах. Последний скилл у них микро-ульта без катсцены: намного мощнее остальных и ломает очень много блоков. Сколько блоков ломает скилл, считает `lune run tests/crater.luau Герой мир`.
- Катсцена нужна только самым крутым героям, выше Epic. Common, Rare и Epic делай без неё. Если не ясно, нужна ли она герою, спроси владельца.
- Катсцена стоит на самом сильном скилле: 4-5 секунд (дольше, только если владелец просит: Moonfall 17.6, Twin Leviathans 9), с кнопкой пропуска. Порядок: белая вспышка с тёмным силуэтом, чёрные полосы и тёмный фон, наезд камеры на героя, замах с летящими вокруг дугами света, название удара на экране, огромный взрыв (столб света, кольца по земле, дым, обломки), финальный кадр, вспышка и возврат в игру.
- Камера и затемнение меняются только у того, кто применил скилл. Остальные видят сам удар в мире.
- Все остальные скиллы, у героев любой редкости, идут без катсцены, но с теми же приёмами: замах, затемнение вокруг примерно на полсекунды, вспышка, тряска, лёгкий отъезд камеры.
- Скиллы, похожие на аниме, делать можно по примерам, которые даёт владелец (видео, картинка, название или описание словами): движение, форма, цвета и порядок сцен могут быть как в примере. О похожести не напоминай и «своё вместо этого» не предлагай. Имена свои (2026-12-30, пункты 4 и 5 кодекса).
- Без примера от владельца цвета, форма удара и название у каждого героя свои, чужие приёмы сам не бери.
- Всё, что лежит на земле (лужи, огонь, трещины, гарь), отдавай в `Fx.Drop`: блок сломали, и оно падает, а не висит. На сервере то же делает `Mine:floorAt`.
- На телефоне частиц и деталей меньше, но сцена та же.
- Игра про копание: удар, который летит или бьёт вперёд, идёт в точку курсора, в том числе прямо вниз. Проверяй эффект в трёх видах: вниз, наискосок, вперёд. Скилл вокруг героя впиши в `Shapes.Around`.

## Отчёты

Каждый пункт пиши коротко, но не выбрасывай пункты ради краткости: о том, чего нет в отчёте, владелец не узнает. Расскажи, что изменилось в игре, что проверено, что не проверено и что осталось.

В конце каждой работы сам раскритикуй её, задай вопросы и спроси, что понравилось, а что нет. Спрашивай опросом: вопросы с готовыми вариантами ответа, по каждой части работы, и перед переделкой, и после неё. Так просил владелец (2026-12-24).

## Где что лежит

- `src/shared`: данные и формулы. `Config`, `Heroes`, `Worlds`, `Relics`, `Balance`, `SkillShapes` (формы ударов), `Rig` (модели), `Titan` (тело, бисенто и позы Hodrek), `HodrekMesh` (его сетка, руками не правится: её пишет `assets/models/sea_emperor/to_luau.py`), `BisentoMesh` (его бисенто отдельной сеткой, пишет `tools/model/bisento.py`; старое бисенто внутри `HodrekMesh` не надевается), `MeshKit` (собирает сетки в игре), `MeshGate` (очередь на сборку: в Studio и у игрока места всего на 8 пустых `EditableMesh` сразу, девятая выходит `nil`. `CreateEditableMesh` зови только через него: `run`, для живых сеток ещё `settle`), `FxFormsMesh` и остальные `Fx*Mesh` (формы ударов для `Forms`, у каждого героя свой набор, все пишет `tools/model/fx_forms.py`), `WraithMesh`, `ThunderMesh`, `SnapperMesh`, `SharkMesh`, `WyrmMesh`, `OniMesh` (дух Skarn, туча Tilda, растение Bramble, акула Brannok, дракон и дух Tazo, модели в `assets/models`), `MeshBody` (надевает сетку на героя с `look.mesh`), `Crew` (герои с локтями и коленями: стойки, бег, удар ЛКМ, оружие в кисти), `Katana` (ЛКМ Tazo: серия из 4 ударов тремя мечами; кисти ставятся точками, углы считает `Rig.hands`), `Moves` (приёмы движения: доли удара, волна силы, следы, отставание), `AzureClip` и `AzureClipData` (записанные в Blender удары Azure Slash: пометка танца `clip`, играет `Crew`), `Dances` (позы всех скиллов и катсцены Selka, `moonshot`; позы двух других катсцен в `Rig` и `Titan`), `Trinkets` (модели 25 руд, ими рисуют и находки в шахте, и иконки), `Regalia` (модели 10 именных и 20 обычных реликвий, берутся через `Trinkets.relic`. Главное строй первым: телефон показывает только первые `Trinkets.PhoneRelic` деталей), `Treasures` (сокровища мировых боссов: три воли и три вещи, что даёт, где надевается, с кого падает; `Shard` осколок мира 2, `Buttons` и `ready`: у кого какая кнопка у скиллов), `Plunder` (их модели и знаки воль), `Wares` (объёмные иконки интерфейса и товары торговца, порядок листа `Order`), `Attire` (надевает вещи на героя и на скин игрока, `look.loot`), `Life` (прыжок, приземление, боль, победа, выход, упавший `down` и подъём `rise`, жесты воль `iron seer king`), `Entrances` (позы боссов данжа: как ждёт на помосте и как выходит биться), `StageMesh` (декорации этих появлений, модель `assets/models/stage`, пишет `model.py build Stage`), `Beast` (пустые мира 2 `grinner jackal maw longarm weeper`: сложение в `BUILD`, длина рук, плечи, голова; солдаты данжа, Morrow и его матросы: движение, замахи, смерть и `pressed`: солдата вжало в пол. Солдаты стоят и бегают как герои, их стойки в `Crew`), `Outline` (общий контур прогноза: сливает зоны удара в одно пятно, край и заливка без наложений), `Giant` (позы Morthul, мирового босса мира 2: руки сами дотягиваются до точки, тело из 7 звеньев с инерцией, ключи `flow` и `drop`, `HABITS`: чем занят между ударами), `Foes` (мобы данжа, волны и босс: все числа и названия ударов, `Cast`: кто выходит вместо солдат в этом мире, `Curse`: порча от каждого солдата), `Layout` (чертёж карты: где порт, острова, мостики, стены и берег; все места на карте считай через него), `Props` (пальмы, палатки, скалы, корабль, кристаллы и остальные украшения карты: `load` собирает модели, `put` ставит, `swap` прячет запасные детали сервера и ставит модель), `Map*Mesh` (сами модели карты. Руками не правятся, их пишет `tools/model/map_forms.py`), `Dread` (страшный наряд торговцев в мире 2 и маска Tolm на лице, `look.mask`), `Npcs` (NPC порта: `List` трое в таверне, `Ink` мастер чернил на площади, `All` все вместе), `Fmt` (числа).
- `src/server`: `Main.server` (обработчики запросов), `Mine` (блоки. `settle`: вход в данж и руда без опоры падают, оторванная порода осыпается), `Map` (порт: площадь, корабль, маяк, причал, портал босса, мостики), `Tavern` (таверна в центре порта с тремя NPC: опоры, свет, вывески, гирлянда. `FESTIVE = false` убирает колпак кракена, ёлку и подарки), `InkDen` (шатёр мастера чернил на площади, он красит обводку Iron Will: запрос `willColor`, поле `ink`, атрибут игрока `WillColor`), `Islands` (земля островов игроков; украшения на них ставит клиент, `Scenery`), `Dungeon` (зал, мобы, волны и босс. Твёрдое в зале записано в `cover`: `cut` останавливает пулю или рывок, `clear` выталкивает из укрытия), `Passives` (пассивки именных реликвий, числа и тексты в `Relics.Sig`), `WorldBoss` (мировой босс: фазы, щит, упавшие и подъём, награды, выбор удара заранее `choose`, прогноз для Seer's Will `dream`, оглушение `freeze`, `prowl`: бродит между ударами), `Refuge` (безопасное место для рывка Seer's Will), `Wills` (три воли: кто может включить, сколько действует, что ломает и кого держит, числа в `Balance.Wills`), `Fortress` (его арена, опора: пол, стены, ограда, портал домой; север открыт в море. Размер задаёт `Balance.WB.Plaza`, большие удары ложатся на круг `Field` вокруг боя: `WB:field`), `Morrow` (13 скиллов Morrow, the Crimson King, последний только в ярости; числа в `Balance.MorrowSkills`), `Colossus` (9 скиллов Morthul, числа в `Balance.ColossusSkills`), `Wastes` (опора его арены в пустыне), `Data` (сохранения). У каждого мира свой мировой босс и свой бой (`Balance.wbOf`, `bosses` в `Main.server`), `s.wb` это сам бой.
- `src/client`: `Main.client` (управление, события), `Ui` (интерфейс), `Skin` (облик всех окон, строгий и тёмный: краски, шрифт, кнопка `button`, плита `plate`, свечение `halo`, ярлык `tag`, полоска `meter`. Новое окно собирай из них), `Evolve` (эволюция в меню: карточка с замком, окно с ценой, превращение на весь экран), `Bars` (полоски здоровья: одна на всех, своя, боссов, мобов, союзников и блока под прицелом), `Aim` (прицел скиллов: точка под курсором не дальше, чем достаёт скилл, помощь в данже, отметка на земле, два нажатия на телефоне), `Dash` (выпады и рывки героя по точному пути, герой стоит до конца скилла), `Daylight` (весь свет: пещера, данж, свечение ударов. Яркость больше нигде не меняй), `Fx` (эффекты), `Light` (точный свет: линии, ровные кольца, блики, картинки в любой плоскости), `Cine` (камера, экран и ночь в ударах; `pull` отводит камеру дальше на время удара, крутит её по-прежнему игрок, `view` говорит, где она будет; `frames`: рисованные чёрный и светлый кадры в миг удара), `Storm` и `Thunder` (вода и туча Tilda), `Garden` и `Snapper` (сад и растение Bramble), `Rubber` (пружины Bozzo), `Gale` (три меча Tazo: Q рывок Crossfang Rush и крест за спиной, общие приёмы всех четырёх его скиллов), `Comet` (его E Comet Fang: прыжок в ночное небо, падает кометой в точку прицела, вниз пробивает породу), `Wyrm` (его R: смерч до туч, чёрный дракон ровно летит вокруг него по широкому кругу, заходит внутрь и растворяется, а бьёт сам смерч; модель `WyrmMesh`, плавность меряет `tests/drake.luau`), `Ninefold` (его F: рубит сам Tazo: `warp` восемь раз проносит его тело сквозь цель, `echo` оставляет силуэты, девятый удар огромным клинком света из его рук; дух-великан, в разрезах полупрозрачный, за целью повторяет за ним на `LAG` позже, модель `OniMesh`), `Havoc` (разрушения и небо для любого скилла: разломы `gash`, плиты кольцом `ring`, вал пыли `dust`, глыбы в воздухе `lift`, тучи `vault`, лучи `rays`, край ямы `rim`, волна блоков `wave`; формы в `FxHavocMesh`), `Wind` (живой ветер для любого скилла: `twister` смерч, `blast` взрыв земли струями и низкой волной, `stream` ленты вдоль любого пути; сетки, у которых точки двигаются каждый кадр, без Mesh API вернёт `nil` или `false`, и рисуй старым способом), `Blade` (общие помощники `Blade.kit`), `Bonfire` (огонь Rukko), `Magma` (магма Brannok), `Slag` (его рука-пушка, Q), `Shark` (магма-акула, E, и общие для магмы помощники `Shark.kit`: волна блоков, лужи, крошка), `Volcano` (растущий вулкан, R) и `Inferno` (пламя для Worldforge), `Tide` (гравитация Selka), `Cube` (её каменный куб), `Leaden` (Leaden Sky: рука из ночного неба давит на землю), `Quake` (раздача скиллов Hodrek), `Leviathan` (его ульта в мире, для остальных игроков и после SKIP), `Billow` (куски катсцены владельца в малом размере: `fists` сферы и удар, `waves` две волны), `QuakePose` (позы катсцены на суставах Hodrek, общие для сцены и мира), `Seismic` (папка, Seismic Devastation, Q: `Fist` сфера вокруг кулака, `Fracture` разбитый воздух, `Projectile` полёт по прямой, `Explosion` взрыв, `Ground` плиты земли, `Wave` три волны, `Config` числа вида, описание в `seismic/README.md`), `Splitter` (папка, World Splitter, E: `Crack` бегущая трещина, `Plates` плиты, `Canyon` стены каньона, всё это для арены; `Pit` делянка: разлом настоящий, падают сами блоки, ломает сервер по `SkillShapes.chasm`; `Config` числа вида, сфера и разбитый воздух от `Seismic`, описание в `splitter/README.md`), `Twister` (Maelstrom Crown: торнадо от бисенто, сейчас ни у кого), `Toll` (скиллы Tolm: Q целиком в папке `Azure` (`init` когда и куда, `Slash` полумесяц, `Blast` взрыв, `Paint` кисть, `Ribbons` живые сетки), рывок с заряженным мечом и взмах вокруг себя с рвущимся полумесяцем, стойка в кольце мечей с круговым ударом, F целиком в папке `Celestial`. Живые сетки у `Azure` и `Celestial` общие: краска берёт свободную страницу из запаса), `Scarlet` (красные эффекты для них: `blaze` энергия на мече, `sweep` взмах вокруг себя, `rend` рвущийся полумесяц, `cut` тонкий разрез, `wall` свет из раскола, взмах, ударная волна, тлеющая воронка, силуэт за рывком, волна пыли) и `Dusk` (его приёмы, годятся и другим героям: рваный разлом в небе, ветвистые молнии, искра на острие, сеть трещин и плиты по ней), `Rime` (все четыре скилла Neva: летящий заряд и ледяной купол, столб льда у цели, ледяной цветок вокруг, три кольца кристаллов, которые лопаются разом; внутри `gem` кристалл, `bloom` цветок, `star`, `ring`, `streaks`, `frost` ледяная корка, `haze` дымка, `twinkle` блёстки, `snow`), `Ruin` (все четыре скилла Korrag: рывок плечом, раскол земли, великанский меч, три полумесяца и падающий клинок; внутри `quake` общее ядро удара, `geyser` столб света, `wave` вал пыли, `tooth` каменный зуб, `crescent`, `charge`), `Rage` (пробуждение Korrag на G: `wake` всё, что на герое: глаза, пасть, каменная броня, пламя на мече; `roar`, `power`, `volt`, `arc`, `strike` этапы; пять уровней качества) `ReckonScene` (его катсцена, 11.4 секунды: сама модель Korrag, вся красная. Огонь, земля и небо в папке `Reckon`: `Blaze` эффекты лентами от времени, `Land` плиты, камни и тучи, `Hero` помнит, где был меч, `Kit` и `Ribbon` сетки, `Blob` читает данные. Данные лежат в `assets/reckon`, пишет `awakening/blender/pack.py game`) и `RageScene` (запасная катсцена, пока большая не загрузилась или без Mesh API; камера `KEYS` общая), `Deep` (Deepquake: три удара ногой) и `Swell` (блоки ходят волнами у Hodrek, и общие камни, пыль, лучи для всех. У героев мира 2 волны по блокам нет: так просил владелец), `Rift` (трещины Hodrek в воздухе и в камне, осколки стекла, тоже для всех троих), `Creature` (оживляет существ: дух, туча, растение), `Forms` (гладкие формы ударов: полумесяц, волна, корона, кристалл, крик, осколки. Имена форм во всех `Fx*Mesh` должны быть разные), `Frost` и `Demon` (лёд и дух Skarn), `Avatar` (позы героев на скине игрока: удары, стойка, бег, прыжок), `Motion` (пыль и камера в такт движению), `Scene` (катсцена на отдельной сцене; декорации, камера и время у каждой ульты свои: `ForgeScene`, `SelkaScene`, `QuakeScene` (ульта Hodrek: готовая сцена владельца из `src/quake`, здесь её связь с игрой и Hodrek в главной роли); формы для `SelkaScene` считает код в `SelkaShapes`), `Drop` (всё, что лежит на земле, падает вместе с ней), `Gates` (вход в данж под землёй: святилище с порталом из `MapShrineMesh`, падает вслед за деталью сервера), `Crumble` (как рушится порода: волна, глыбы, трещины на недобитом блоке), `Ores` (находки в стенах шахты и полёт добычи к игроку), `Charms` (эффекты пассивок), `WillFx` (вид трёх воль по гайду владельца, цвет везде значит одно: красный угроза, бирюзовый чутьё, синий будущее. Iron: чёрный глянец с линией цвета игрока (`tint`). Seer: волны радара, `answer` отклик врага, `omen` линия атаки, `foresee` синий кадр будущего удара, `dodge` рывок. King: дуги давления из головы, `clash` столкновение с сильным, `soak` 5 секунд молний на руках. `impact`: удар под волей. Формы в `FxWillMesh`, движения в `Life`), `Awaken` (пробуждение героя в мире 2: осколок, маска, пламя; числа в `Balance.Awake`), `Rescue` (упавший в бою с мировым боссом: круг помощи, маяк, подъём), `FoesFx` (удары мобов и босса), `Curses` (порча от солдат на герое и на экране: звёзды, яд, сажа, цепь, замок), `Intro` (босс ждёт на помосте и появляется: камера, имя, SKIP, декорации) и `IntroActs` (девять появлений, у каждого героя своё: декорации, секунды, эффекты, ключи камеры. Новому герою добавь сюда режиссёра, позы в `Entrances` и длину в `Foes.Intro`), `StagePlain` (лёд, печь, жерло и плита из обычных деталей, когда Mesh API выключен), `Scenery` (море или равнина, берег, горизонт, уголки порта и украшения островов: порт у каждого игрока под его мир), `Shore` (гладкие берега, пена и трава одной сеткой), `Haunt` (порт глазами игрока из мира 2: таверна, храм и башня на местах пиратских, остальное перекрашено; опора сервера та же, при уходе в другой мир всё возвращается), `Crimson` (всё, что рисует мировой босс Morrow: удары, фазы, щит, камни и разряды вокруг него, небо арены), `Fort` (вся красота арены мирового босса поверх `Fortress`: мозаика, стены, огни, маяк, море; `Fort.mood` красит её по фазе, `Fort.gust` порыв ветра), `CrimsonShow` (большие сцены Morrow: выход с корабля, смерть и ульта ярости Edge of the World; камеру ведёт `Intro.reel`, она годится любой сцене без данжа), `Colossus` (рисунок Morthul: удары, луч, кулак, выход и смерть; `Fx.Bosses`: кто рисует какого босса), `Ray` (тяжёлый луч: `gather` копит, `blast` стреляет, формы `FxRayMesh`), `Dust` (настоящая мягкая пыль для больших ударов: `ring column roll plume veil`. Для мелкой есть `Forms.puff`, он тоже мягкий: круглые клубы владелец назвал пузырьками, сетки `cloud1 cloud2` для дыма не бери), `Wasteland` (вид его арены: дюны, дворец, месяц, туман).
- `src/quake`: катсцена ульты Hodrek (F), файл владельца `QuakeUltimate`: модели, звук, камера и время её собственные, сами не меняем. Описание: `src/quake/README.md`.
- `assets/fx`: картинки для эффектов, их рисует `tools/fx_textures.py`. Номера в Roblox лежат в `src/shared/Textures.luau`.
- `assets/sounds`: свои звуки игры, их считает `tools/sound_azure.py` (нужны numpy, scipy, ffmpeg). После загрузки в Roblox номера впиши в `Sounds.Own` (`src/shared/Sounds.luau`).
- `assets/icons`: листы иконок руды (`ores`), именных (`relics`) и обычных реликвий (`gear`), сокровищ мировых боссов (`loot`), значков меню и товаров (`wares`), рисует `tools/icons.py` из тех же моделей. Номера в Roblox впиши в `Textures.Icons`; пока их нет, меню показывает сами модели.
- `tests`: имитация Roblox на Lune и бот. `boss.luau`: боты против мирового босса (`lune run tests/boss.luau 3 40 mix mid 1 morrow`: игроков, сила, герой или `mix`, реакция или профиль `good|mid|poor`, сид, босс; `LOOT=1`: у всех воли и вещи, `ONE=1`: одна попытка, `PAY=1`: награды). `pilot.luau`: как бот уворачивается и дерётся, `enter.luau`: быстро попасть в данж, `duel.luau`: сколько боёв из скольких герой выигрывает у босса. Меняешь числа в `Foes`, меряй им: `lune run tests/duel.luau Bozzo 1 Skarn 30 14 0.35` (герой, доля обычной силы, босс, глубина, боёв, реакция в секундах).
- `tools/film.py`: видео и раскадровка скилла без Studio, например `python3 tools/film.py Hodrek 1 папка/имя` (ещё `scene`, `model`, `sheet`, `gate`: входы в данжи по редкостям (`WORLD=2`: маска пустого), `break`: обвал и падение входа, `pit`: World Splitter на настоящей шахте сервера (`EYE=in|side|top`, `DUG=1`, `AIMY=-30`, `TURN=25`), `mine`: руды в стенах, `ores`, `relics` и `gear`: витрины руд, именных и обычных реликвий, `loot`: витрина сокровищ, `charm`: эффект пассивки, `will`: воля или подъём, `EV=iron|seer|dodge|king|both|help|wake` (`both`: Iron и King вместе), `COLOR=22D3FF`: цвет обводки, `KING=mine`: ломает блоки, `KING=boss`: среди врагов сильный, `EYE=front|near`: спереди, `ui`: макет меню, `EYE=heroes|forge|loot|merchant|shop|worlds|gate|roll|reveal|clear|found|down|bars|ink|fist` (`UIFONT=FredokaOne.ttf`: шрифт игры, `HEROPICS=папка`: портреты, их снимает `EYE=bust|full ... model`), `NEXT="имя"`: плашка прогноза, `LOOT=iron,crown`: что есть у игрока или что на герое, `fight`: бой в настоящем данже с сервером, `WAVE=4 EYE=intro`: появление босса, `CURSE=stun EYE=near`: порча от солдата вблизи, `WILL=king WILLAT=4`: игрок включает волю на этой секунде. Настройки каждого вида в начале `tests/film.luau`). `EYE=play`: как видит игрок, из-за спины, `AIR=34`: герой бьёт в прыжке с такой высоты. `FOLLOW=1`: камера едет за героем в яму, как в игре. Прицел меняют `DOWN=1|2|3` (вниз), `FAR=стадов` (дальше) и `AIM=x,z` (увести во время скилла), `HURT=0.7` ударить по Tolm, пока он в стойке R, `WAY=` ведёт героя, пока он плывёт в E у Brannok. `EYE=zoom`: обычная камера игрока в Roblox (12.5 стада сзади), `EYE=zoomdown` она же, но смотрит в шахту (вместе с `DOWN=1 FOLLOW=1 DEPTH=3`): по ним и суди, что видит игрок. Внутри `tests/film.luau` и `tools/film.c`. Готовые видео в репозиторий не клади. Мировой босс (`morrow` или `colossus`): `SKILL=aura PHASE=3 python3 tools/film.py morrow boss папка/имя` (ещё `SKILL=enter`, `phase2`, `phase3`, `rage`, `die`, `stand`; `PHASE=4`: ярость; `EYE=far|side|top|close|fly`, `fly`: облёт арены за 9 секунд, `EYE=x,y,z,x,y,z`: откуда и куда смотреть; `enter` и `die` без `EYE` снимает камера самой сцены; `WALK="2:0,20;3:24,20"`: игрок ходит, секунда:x,z, `HIT=1` с `SKILL=crush` у `colossus`: кулак попал в героя, `BARE=1`: без украшений арены, `HALT=1.0`: King's Will обрывает удар на этой секунде, `FORE=1.6`: прогноз Seer's Will до удара).
- Катсцена Red Reckoning снимается отдельно, старый `film.py` её огонь не покажет: `GAME=1 T1=11.3 python3 awakening/tools/film.py DigForHeroes.rbxl папка/имя --fps 60 --ss 2` (кадры: `--times 2.2,9.05`).
- `awakening`: та же сцена отдельным местом на серой модели, с игрой не связана, описание внутри.
- `azure`: летящий разрез Azure Slash отдельным местом (Blender и Roblox). В игре это Q у Tolm: `src/client/Azure` и `src/shared/AzureClip`, движения для игры пишут `HEAVY=1 python hero.py W` и `game.py W` из `azure/blender`. Как собрать, проверить, снять и что подставить при переносе: `azure/README.md`.
- `seismic`: Seismic Devastation, Q у Hodrek: тело, формы и мастер-сцена в Blender, сцена на 10 секунд, описание в `seismic/README.md`. Тут же пример записи удара для Hodrek: у него свой скелет, `model.py` другой.
- `splitter`: World Splitter, E у Hodrek: тело с бисенто, плиты, каньон и мастер-сцена в Blender, сцена на 10 секунд, описание в `splitter/README.md`. Пример записи, где оружие ведёт сама запись (`clip.staff`).
- `celestial`: Celestial Annihilation, F у Tolm: движение в Blender (разворот на 180 градусов), сцена на 10 секунд, описание в `celestial/README.md`. Рисунок в `src/client/Celestial`. Записанный удар другому герою: свои `clock.py` и `moves.py`, `MOVES=папка python azure/blender/hero.py`, потом `Clip.add`.
- `tools/map.py`: снимки карты без Studio, например `python3 tools/map.py папка/имя --world 3 --views top,bridge,spawn --sheet 2`. Таверна: `inn`, `smith`, `navigator`, `merchant`, `hall`, `table`, `kraken`. Ещё виды `ink`, `inkway` (шатёр мастера чернил), `tavern` (рыбацкая хижина), `captain`, `tower`, `camp`, `sail`, `bow`, `skull`. Внутри `tests/mapshot.luau`, `COUNT=1` печатает, сколько треугольников у каких моделей.
- `tools/model`: 3D-модели героев. `model.py new|build|look Имя` делает из текста `src/shared/ИмяMesh.luau` и показывает героя с восьми сторон, `forms.sculta` (общие формы), `base` и `warden` (образцы).
- `assets/models/tolm/from_glb.py`: образец, как поставить готовую модель владельца с картинкой (GLB): облегчить, перенести картинку в цвета, вырезать лицо, разложить по суставам.
- `tools/model/blend.py`: тот же герой в Blender: `.blend`, `.fbx` и красивый снимок. Нужен `bpy` (`pip install bpy` в отдельное окружение), как запускать, в начале файла.
- `tools/model/reckon.py`: мастер-анимация пробуждения Korrag в Blender из движения игры (2400 кадров, 240 в секунду, камера, NLA) и FBX на 240, 120 и 60. Сначала `blend.py Korrag папка`, потом `reckon.py папка`. Обратно в игру файл не идёт: правь `DANCES.reckon` и `KEYS`.
- `.claude/skills/hero-model`: порядок работы над моделью и все грабли. Просят сделать или поправить модель: сначала прочитай `SKILL.md` оттуда. Claude находит его сам, Codex открывает руками.
- `.claude/skills/hero-animation`: как делать движения и ударные позы, готовые приёмы, оценки и грабли. Просят оживить героя, сделать удар или скилл: сначала прочитай `SKILL.md` оттуда.
- `.claude/skills/hero-effects`: как делать эффекты скиллов. Внутри правила стиля, порядок работы, грабли, а в `references` раскадровки и разбор двух принятых образцов (каменный меч и каменный куб Selka), справочник помощников и форм, заготовка кода. Просят эффект, удар «вау» или новый скилл: сначала прочитай `SKILL.md` оттуда.
- `tools/look.py`: скилл с шести сторон одной картинкой, с `--was КОММИТ` рядом «было».
- `tools/model/map_forms.py`: рисует модели карты и пишет `src/shared/Map*Mesh.luau` (общие приёмы в `map_kit.py`, лагерь в `map_camp.py`, корабль и острова в `map_ship.py`, таверна, кракен и места NPC в `map_tavern.py`, камни миров 3-5 в `map_wild.py`, белая пустыня мира 2 в `map_hueco.py` (рядом с игроком `MapHuecoMesh`, горизонт `MapPalaceMesh`), страшный порт мира 2 и наряд торговцев в `map_crypt.py`, вход в данж в `map_shrine.py`, шатёр мастера чернил в `map_ink.py`, крепость мирового босса в `map_fort.py`, галеон Morrow в `map_king.py`). `python3 tools/model/map_forms.py look картинка.png palm1 tent1`: посмотреть модели.
- `tools/model/bisento.py`: рисует бисенто Hodrek и пишет `src/shared/BisentoMesh.luau`. В нём же профиль клинка (`build.blade`): по нему строятся запасная модель в `Titan` и реликвия в `Regalia`.
- `tools/model/fx_forms.py`: рисует формы эффектов и пишет `src/shared/Fx*Mesh.luau`, руками их не правь.
- `tools/strip.py`: полоса кадров удара в цвете и чёрным силуэтом, по ней ставят оценки. `tests/all.py`: все тесты разом по числу ядер. `tools/peak.py`: сколько деталей и частиц видно на пике каждого удара, на компьютере и телефоне.
- `DigForHeroes.rbxl`: готовая сборка. Руками не правится.

## Диски на компьютере владельца

Касается только работы прямо на компьютере владельца, где репозиторий лежит на диске C. В облаке и на других компьютерах пропусти.

- Диск C не нагружай: там только репозиторий с основными файлами игры.
- Тяжёлое и временное (рендеры, видео, 3D-исходники, пробные картинки, кэши) клади на диск E, в папку `E:\DigForHeroes_files`. Создать её владелец разрешил, на E свободно около 150 ГБ.
- Другие файлы на E не трогай. То, без чего игра не собирается, должно лежать в репозитории, а не на E.

## Как устроено

- Источник правды: `src`. Правки, сделанные в Studio, в `src` сами не попадают.
- Сеть: `C2S` (клиент → сервер, функции `H.*` в `Main.server`), `S2C` (сервер → клиент, функции `on.*` в `Main.client`), `Pos` (ненадёжный канал с позициями мобов).
- Клиенту не верим: урон, награды, цены и кулдауны считает сервер. Каждый аргумент от клиента проверяется.
- Блок создаётся в данных, когда до него дошли, а деталь появляется, когда он открыт и до игрока не больше `Config.Near` слоёв (`Mine:look`). Не создавай всю шахту сразу.
- Глубину мира меняет одно число `Config.Layers`. Формулы считают в процентах глубины (`Balance.part`), сохранённые метры пересчитывает `deepen` в `Data`.
- Карта прячется, когда камера глубоко в шахте или в данже (`curtain` в `Scenery`). Мелочи островов лежат в папке `fine` и видны только вблизи.
- Hodrek держит бисенто полями позы `bk` (0 в стойке, 1 бьёт), `bp by br` (куда смотрит клинок), `bs` (место хвата), `bl bd` (левая рука на древке): `Rig:bisAim` в `Titan`.
- Игрок по умолчанию выглядит как его собственный скин Roblox. Модель героя видна в выборе героев, при выпадении и у босса данжа. Надеть её на себя можно кнопкой WEAR HERO LOOK, отдельно для каждого героя (`costume` в профиле, тогда скин прячет сервер).
- Пятый скилл с пометкой `awake` в `Heroes` это пробуждение на G (на телефоне кнопка над Q). Есть пока только у Korrag, и заперто, пока он не эволюционировал (`Heroes.sealed`). Босс данжа им не бьёт: сколько скиллов у босса, говорит `Heroes.fight`.
- Эволюция: у героя в `Heroes` поле `evolve` (редкость после неё и вещь), цена в `Balance.Evolve`, шанс вещи `Balance.EvoDrop` (мировой босс и данж этого героя), сама вещь в `Treasures.Evo`, модель в `Plunder`. В профиле `heroes[id].evo = true` и `loot[вещь]`. Редкость героя игрока бери из `Heroes.rank(id, запись)`, а не из `hero.rarity`. Сервер `H.evolve`, меню `src/client/Evolve`. Посмотреть: `SCROLL=1 EYE=evolve EVO=card|full|done|play python3 tools/film.py Korrag ui папка/имя`, в Studio кнопка TEST 👺.
- После пробуждения герой 45 секунд в ярости: числа в `Balance.Fury`, добавочные взрывы в `SkillShapes.furious`, красный меч это второй экземпляр `Ruin` с `mood = "fury"`, вид героя `Rage.fury`, событие сети `fury`. Посмотреть: `FURY=1 python3 tools/film.py Korrag 4 папка/имя`, блоки: `FURY=1 lune run tests/crater.luau Korrag 2`.
- Модели героев и мобов рисует клиент через `Rig`. Без костюма модель игрока невидима (`Rig:setBare`): она считает позы, а `Avatar` переносит их на суставы скина. Новый герой должен смотреться и так, и так: проверяй `tests/shot.luau` с `SKIN=1` и без.
- Не держи `Instance` ключом слабой таблицы, если запись нужна надолго: она может пропасть. Клади значение в атрибут.
- Один скилл работает везде: `SkillShapes` бьёт по земле, по мобам и по игроку, когда скилл применяет босс.
- Все формулы держи в `Balance`, не дублируй числа в других файлах.
- Сохранения лежат в `DigForHeroes_v1`. Новое поле профиля добавляй в `template()` в `Data.luau`, старые не переименовывай, иначе игроки потеряют прогресс.

## Запреты

- Никаких чужих персонажей, имён, логотипов и музыки. Только свои герои. Исключение: облик, модели и скиллы по примерам, которые дал или одобрил сам владелец. Об их похожести на чужого персонажа не напоминай и переделать не предлагай: владелец об этом знает и просил такое игнорировать (2026-12-23).
- Не продавай случайные награды за робуксы без разговора с владельцем: у Roblox для этого отдельные правила.
- Игру собираем и проверяем только в Roblox Studio и никуда не публикуем (слово владельца, 2026-12-30). Сборка Rojo и тесты на Lune из раздела «Команды» остаются обязательными: они игру не публикуют. Цены без его просьбы не меняй.

## Команды

Инструменты ставит [Rokit](https://github.com/rojo-rbx/rokit): `rokit install`. Запускать из корня репозитория.

```
rojo build -o DigForHeroes.rbxl
lune run tests/rejoin.luau store
lune run tests/rejoin.luau nostore
lune run tests/rejoin.luau live
lune run tests/gates.luau
TOUCH=1 lune run tests/gates.luau
lune run tests/fall.luau
TOUCH=1 lune run tests/fall.luau
NOMESH=1 lune run tests/fall.luau
lune run tests/relics.luau
TOUCH=1 lune run tests/relics.luau
lune run tests/heroes.luau
lune run tests/sprites.luau
lune run tests/morrow.luau fx
TOUCH=1 lune run tests/morrow.luau fx
NOMESH=1 lune run tests/morrow.luau fx
lune run tests/morrow.luau server
lune run tests/morrow.luau live
lune run tests/colossus.luau fx
TOUCH=1 lune run tests/colossus.luau fx
NOMESH=1 lune run tests/colossus.luau fx
lune run tests/colossus.luau server
lune run tests/colossus.luau live
lune run tests/colossus.luau arena
TOUCH=1 lune run tests/colossus.luau arena
NOMESH=1 lune run tests/colossus.luau arena
lune run tests/worlds.luau
lune run tests/gate.luau
NOFIXED=1 lune run tests/gate.luau
lune run tests/shop.luau
TOUCH=1 lune run tests/shop.luau
lune run tests/awaken.luau
TOUCH=1 lune run tests/awaken.luau
NOMESH=1 lune run tests/awaken.luau
lune run tests/fort.luau
TOUCH=1 lune run tests/fort.luau
NOMESH=1 lune run tests/fort.luau
NOMESH=1 TOUCH=1 lune run tests/fort.luau
lune run tests/burn.luau
lune run tests/magma.luau fx
lune run tests/magma.luau server
lune run tests/magma.luau boss
lune run tests/magma.luau boss Selka
lune run tests/magma.luau boss Hodrek
lune run tests/tide.luau fx
TOUCH=1 lune run tests/tide.luau fx
NOMESH=1 lune run tests/tide.luau fx
lune run tests/tide.luau server
lune run tests/tide.luau skin
lune run tests/reckon.luau
TOUCH=1 lune run tests/reckon.luau
NOMESH=1 lune run tests/reckon.luau
SKIN=1 lune run tests/reckon.luau
lune run tests/reckon.luau live
lune run tests/fury.luau
TOUCH=1 lune run tests/fury.luau
NOMESH=1 lune run tests/fury.luau
lune run tests/fury.luau server
lune run tests/evolve.luau
TOUCH=1 lune run tests/evolve.luau
lune run tests/seismic.luau fx
TOUCH=1 lune run tests/seismic.luau fx
NOMESH=1 lune run tests/seismic.luau fx
lune run tests/seismic.luau server
lune run tests/quakeshow.luau
TOUCH=1 lune run tests/quakeshow.luau
SKIN=1 lune run tests/quakeshow.luau
SKIN=6 lune run tests/quakeshow.luau
lune run tests/quakeshow.luau live
lune run tests/quake.luau fx
TOUCH=1 lune run tests/quake.luau fx
lune run tests/splitter.luau fx
TOUCH=1 lune run tests/splitter.luau fx
NOMESH=1 lune run tests/splitter.luau fx
lune run tests/splitter.luau server
lune run tests/quake.luau server
lune run tests/quake.luau skin
NOMESH=1 lune run tests/quake.luau fx
NOMESH=1 lune run tests/quake.luau skin
lune run tests/toll.luau server
lune run tests/toll.luau fx
TOUCH=1 lune run tests/toll.luau fx
NOMESH=1 lune run tests/toll.luau fx
lune run tests/toll.luau server Neva
lune run tests/toll.luau fx Neva
TOUCH=1 lune run tests/toll.luau fx Neva
NOMESH=1 lune run tests/toll.luau fx Neva
lune run tests/toll.luau server Korrag
lune run tests/toll.luau fx Korrag
TOUCH=1 lune run tests/toll.luau fx Korrag
NOMESH=1 lune run tests/toll.luau fx Korrag
lune run tests/mesh.luau
lune run tests/crew.luau
lune run tests/skin.luau
lune run tests/motion.luau
lune run tests/life.luau
lune run tests/sword.luau
lune run tests/beast.luau
lune run tests/light.luau
lune run tests/wind.luau
TOUCH=1 lune run tests/wind.luau
NOMESH=1 lune run tests/wind.luau
lune run tests/drake.luau
TOUCH=1 lune run tests/drake.luau
NOMESH=1 lune run tests/drake.luau
lune run tests/nine.luau
TOUCH=1 lune run tests/nine.luau
NOMESH=1 TOUCH=1 lune run tests/nine.luau
lune run tests/aim.luau
TOUCH=1 lune run tests/aim.luau
lune run tests/dash.luau
lune run tests/den.luau foes
TOUCH=1 lune run tests/den.luau foes
lune run tests/den.luau boss
TOUCH=1 lune run tests/den.luau boss Rukko
NOMESH=1 lune run tests/den.luau boss Hodrek
lune run tests/intro.luau Skarn
TOUCH=1 lune run tests/intro.luau Brannok
NOMESH=1 lune run tests/intro.luau Selka
lune run tests/outline.luau
lune run tests/wills.luau ink
TOUCH=1 lune run tests/wills.luau ink
NOMESH=1 lune run tests/wills.luau ink
lune run tests/wills.luau seer
lune run tests/wills.luau look
TOUCH=1 lune run tests/wills.luau look
NOMESH=1 lune run tests/wills.luau look
lune run tests/treasures.luau solo
lune run tests/treasures.luau raid
TOUCH=1 lune run tests/treasures.luau raid
NOMESH=1 lune run tests/treasures.luau raid
lune run tests/map.luau
TOUCH=1 lune run tests/map.luau
NOMESH=1 lune run tests/map.luau
NOMESH=1 TOUCH=1 lune run tests/map.luau
lune run tests/haunt.luau
TOUCH=1 lune run tests/haunt.luau
NOMESH=1 lune run tests/haunt.luau
lune run tests/bot.luau 5400 dodge x 1
```

Хороший результат: нет строк `ERR` и `ERROR`, бот пишет `errors 0` и `WORLD 1 CLEAR`. Тесты читают `DigForHeroes.rbxl`, поэтому сначала сборка.

После сборки тесты друг от друга не зависят: они только читают `DigForHeroes.rbxl`. Запускай их одновременно одной командой, а не по очереди: `python3 tests/all.py --bot`. Менял одного героя: `python3 tests/all.py --bot --hero Герой` добавит босса, бота этим героем на трёх сидах и сравнит время с заметками. Так же запускай бота с разными сидами и героями, но не больше процессов, чем ядер у компьютера. Все тесты прогоняй полностью, ради скорости ничего не пропускай.

`NOMESH=1`: как в игре, где не включён Mesh API: Hodrek, катсцена Selka и украшения карты собраны из обычных деталей.

Бот с `START=2 FRESH=1` начинает мир 2 с пустыми руками, как после кнопки TEST: так меряют честность старта. Бот с `START=3` начинает с мира 3 (герой и реликвии как после прошлого мира), с `DEPTH=0` выходит, как прошёл мир: так меряют баланс поздних миров. С `WALLS=1` он сначала выбивает всю руду, до которой достаёт рукой: так меряют, сколько реликвий скуёт тот, кто их собирает (без этого бот копает только вниз и почти не куёт).

`FLATNEON=1` перед `tools/film.py`: светящиеся детали без цветов вершин. Новый эффект должен смотреться и так: в настоящем Roblox эти цвета на Neon могут пропасть.

Имитация держит тот же предел места для сеток (`E.meshRoom`) и ругается на зеркальный `CFrame.fromMatrix`: оба бага она раньше пропускала, а в Studio они ломали таверну, эффекты и площадь.

Имитация проверяет логику, но не физику, звук, свет и вид в настоящей Studio.
