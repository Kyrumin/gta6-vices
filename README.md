# Vices for GTA VI

Smoking, vaping, weed, drugs and alcohol with real consequences: highs, tolerance, habits,
craving, withdrawal, overdoses and organ wear, for Jason and Lucia separately.

[Русская версия ниже](#vices-для-gta-vi)

## Why

GTA VI lets you smoke, drink and take drugs, but nothing comes of it. Vices gives every cigarette,
beer and dose a short effect and a long memory, without bars or counters on your HUD: the mod
works through the game's own focus, stamina, health and drunkenness.

## What it does

- Reads what you consume from the game itself: the item interaction step and the prop in hand.
  Health only counts while a smoking step is running, so fights, falls and crashes never count as smoking.
- Works on foot and in vehicles, with two items in turn (a beer in one hand, a cigarette in the
  other), and counts only the drags actually taken when a cigarette is thrown away.
- Alcohol is read from the game's own drunkenness, so every drink counts: beer, cocktails, spirits,
  and drinks added by other mods, with no list of items to keep up to date.
- Drags are counted from the small health cost the game takes per drag; with almost no health left
  (the game then takes none) they are counted by time instead.
- Each character has their own body, stored in your story save.
- Stage messages through the game's own notices (high, craving, withdrawal...). They can be turned off.
- A screen in the game's own style, opened from the pause menu: current state and how long until
  the next stage (high fading, craving, withdrawal), habit and tolerance for every substance, organ
  wear, what affects you right now, a guide and settings.

| | High | Too much | Craving / withdrawal | Long term |
|---|---|---|---|---|
| Nicotine (cigarettes, cigars, vapes; the medical vape is weaker) | Focus drains slower | dizziness, sway | Focus stops refilling, then drains faster, hands shake when aiming, slower stamina | lungs: stamina drains faster |
| Weed (joints) | Focus drains slower, health refills faster, slight sway for the first 10 min | heavy sway, Focus stops refilling | Focus drains a bit faster | lungs |
| Drugs (cocaine, meth) | stamina drains at half speed and refills faster, light hand shake for the first 10 min | strong hand shake, chest pain | comedown: stamina and health refill slower; withdrawal: Focus drains faster | heart: chest pain |
| Alcohol | the game's own drunkenness | — | hands shake | hangover after 3+ drinks (up to 2 h); liver: health refills slower |

Between a high and a craving the character feels normal. Organs wear slowly and are felt only once
a quarter worn (the heart past half). Death clears what is in the blood; habits and organs stay. Habits, tolerance and organs recover
slowly while you stay clean.

Timings are in real minutes of play (time stops while the game is paused or closed). Sleeping or
skipping time in the game counts too: each skipped game hour ages the body by 15 minutes, so 8 hours
of sleep count as 2 hours of play. With a strong habit craving and withdrawal come sooner.

| | High after one use | Craving after | Withdrawal after |
|---|---|---|---|
| Nicotine | about 20 min | 45 min | 2 h |
| Weed | about 40 min | 3 h | 6 h |
| Drugs | about 30 min | 1.5 h | 4 h |
| Alcohol | the game's drunkenness | 4 h | 10 h |

All numbers are in `M.TUNE` at the top of `scripts/lib/vices_body.luau`; the sleep factor is `SKIP_FACTOR` in `scripts/vices.luau`.

## Install

Requires [VISE](https://github.com/letilav0/VISE) 1.1 or newer (tested with 1.1.0 on
larp-more-better 0.8.1, game build 1.0.2.1).

1. Download `VICES-x.y.z.zip` from Releases.
2. Extract it into your VISE `bin` folder, next to `vise.ini`
   (for larp-more-better: `LarpMoreBetter\bin`). It adds:
   - `scripts\vices.luau`
   - `scripts\lib\vices_body.luau`, `vices_detect.luau`, `vices_fx.luau`, `vices_game.luau`, `vices_lang.luau`
   - `plugins\vices_pause.asi`
3. Start the game. "Vices" appears at the bottom of the pause menu.

To remove the mod, delete those files.

## Pause menu

Pick "Vices" in the pause menu. The pause menu closes and the Vices screen opens (the game does
not draw its alert screens over the pause menu, so the row presses Esc once for you).

| Screen | Buttons |
|---|---|
| State | Guide, Settings, Close |
| Guide (5 pages) | Next, back to State |
| Settings | Effects on/off, Notices on/off, Language, back to State |

With effects off the mod keeps counting but changes nothing in the game.

`plugins\vices_pause.asi` only adds the pause menu row and sends the `vices.open` event to the
script; everything else is in Luau. Without it the mod still works, but its screen cannot be opened.

## Languages

English and Russian. The game language is used automatically; Settings can force one.
To add a language, copy the `en` table in `scripts/lib/vices_lang.luau`, translate it, add the code
to `M.ORDER` and the game's language id to `M.byGameLanguage`. The id is logged as
`[vices] game language id ...` in `vise.log`.

## Save data

- Bodies (habits, tolerance, organs) are written into your story save as a VISE save blob named
  `VICES`, one per character. Loading an older save brings back that save's state.
- Settings are shared by every save: `scripts\.data\vices.json`.

## Development

- Source: `src/scripts` (Luau) and `src/plugin` (C, the pause menu row).
- `tools/build.sh` builds `vices_pause.asi` with clang + lld-link and packs `dist/VICES-x.y.z.zip`:
  `VISE_SDK=/path/to/VISE/sdk/include sh tools/build.sh`.
- For a status line in `vise.log` every 30 s, set `DIAG = true` in `vices.luau`. Unknown item steps
  are always logged as `[vices] unknown item step 0x........`; please report them.

### How it works

| File | Role |
|---|---|
| `vices_detect.luau` | Turns the game's item steps, prop models and health into events: start, drag, sip, dose, finish. Recorded steps: [docs/signals.md](docs/signals.md) |
| `vices_body.luau` | One body per character: level, tolerance, habit and time since last use for each substance, plus lungs, heart and liver. Works out the stage and the effects |
| `vices_fx.luau` | Applies the effects through the game: focus, stamina and health rates, aim shake, sway, drunkenness, chest pain. Restores everything when switched off |
| `vices_game.luau` | Guarded native calls; reads 64-bit results both as plain numbers and as the boxed values VISE 1.1 returns |
| `vices_lang.luau` | Texts |
| `vices.luau` | Main loop, story save, notices, the screens |

## Credits

Balance ideas follow [Substances Overhaul](https://github.com/Galahad555/gta6-sustances-overhaul)
by Galahad555 (MIT). The code is new. Built on [VISE](https://github.com/letilav0/VISE).

## License

MIT, see [LICENSE](LICENSE).

---

# Vices для GTA VI

Курение, вейпы, трава, наркотики и алкоголь с настоящими последствиями: кайф, привыкание,
привычка, тяга, ломка, передозировка и износ органов, отдельно для Джейсона и Люсии.

## Зачем

В GTA VI можно курить, пить и употреблять, но это ни на что не влияет. Vices даёт каждой сигарете,
пиву и дозе короткий эффект и долгую память, без лишних полосок и счётчиков на экране: мод
работает через фокус, выносливость, здоровье и опьянение самой игры.

## Что делает мод

- Понимает, что вы употребили, по данным самой игры: шагу действия с предметом и предмету в руке.
  Здоровье учитывается только во время шага курения, поэтому драки, падения и аварии не считаются курением.
- Работает пешком и в машине, с двумя предметами по очереди (пиво в одной руке, сигарета в другой),
  а у выброшенной сигареты засчитывает только сделанные затяжки.
- Алкоголь определяется по опьянению самой игры, поэтому засчитывается любой напиток: пиво,
  коктейли, крепкое и напитки из других модов, без списка предметов.
- Затяжки считаются по маленькой потере здоровья, которую берёт игра; когда здоровья почти не
  осталось (игра его тогда не снимает), затяжки считаются по времени.
- У каждого персонажа свой организм, он хранится в сохранении игры.
- Сообщения о смене стадии через уведомления игры (кайф, тяга, ломка...). Их можно выключить.
- Экран в стиле игры, открывается из меню паузы: состояние и сколько осталось до следующего этапа
  (конец кайфа, тяга, ломка), привычка и привыкание по каждому веществу, износ органов, что действует
  прямо сейчас, гайд и настройки.

| | Кайф | Перебор | Тяга / ломка | Надолго |
|---|---|---|---|---|
| Никотин (сигареты, сигары, вейпы; лечебный вейп слабее) | фокус тратится медленнее | кружится голова, покачивает | фокус перестаёт восстанавливаться, потом быстрее тратится, руки дрожат при прицеливании, выносливость медленнее | лёгкие: выносливость тратится быстрее |
| Трава (косяки) | фокус тратится медленнее, здоровье восстанавливается быстрее, первые 10 мин лёгкое покачивание | сильно качает, фокус не восстанавливается | фокус тратится чуть быстрее | лёгкие |
| Наркотики (кокаин, мет) | выносливость тратится вдвое медленнее и быстрее восстанавливается, первые 10 мин руки слегка дрожат | сильная дрожь, боли в груди | отходняк: выносливость и здоровье восстанавливаются медленнее; ломка: фокус тратится быстрее | сердце: боли в груди |
| Алкоголь | опьянение самой игры | — | дрожат руки | похмелье после 3+ порций (до 2 ч); печень: здоровье восстанавливается медленнее |

Между кайфом и тягой персонаж чувствует себя нормально. Органы изнашиваются медленно и чувствуются
только после износа в четверть (сердце — после половины). Смерть очищает кровь, но привычки и органы остаются. Если не употреблять, привычки, привыкание
и органы медленно восстанавливаются.

Время считается в реальных минутах игры (на паузе и при выключенной игре оно стоит). Сон и пропуск
времени в игре тоже считаются: каждый пропущенный игровой час — это 15 минут для организма, то есть
8 часов сна = 2 часа игры. Чем сильнее привычка, тем раньше приходят тяга и ломка.

| | Кайф от одного раза | Тяга через | Ломка через |
|---|---|---|---|
| Никотин | около 20 мин | 45 мин | 2 ч |
| Трава | около 40 мин | 3 ч | 6 ч |
| Наркотики | около 30 мин | 1,5 ч | 4 ч |
| Алкоголь | опьянение самой игры | 4 ч | 10 ч |

Все числа — в `M.TUNE` в начале `scripts/lib/vices_body.luau`; коэффициент сна — `SKIP_FACTOR` в `scripts/vices.luau`.

## Установка

Нужен [VISE](https://github.com/letilav0/VISE) 1.1 или новее (проверено на 1.1.0,
larp-more-better 0.8.1, версия игры 1.0.2.1).

1. Скачайте `VICES-x.y.z.zip` в разделе Releases.
2. Распакуйте в папку `bin` от VISE, рядом с `vise.ini`
   (для larp-more-better: `LarpMoreBetter\bin`). Добавятся:
   - `scripts\vices.luau`
   - `scripts\lib\vices_body.luau`, `vices_detect.luau`, `vices_fx.luau`, `vices_game.luau`, `vices_lang.luau`
   - `plugins\vices_pause.asi`
3. Запустите игру. Внизу меню паузы появится пункт «Пороки».

Чтобы удалить мод, удалите эти файлы.

## Меню паузы

Выберите «Пороки» в меню паузы. Пауза закроется и откроется экран мода (поверх паузы игра такие
окна не рисует, поэтому пункт сам один раз нажимает Esc).

| Экран | Кнопки |
|---|---|
| Состояние | Гайд, Настройки, Закрыть |
| Гайд (5 страниц) | Далее, назад к состоянию |
| Настройки | Эффекты вкл/выкл, Уведомления вкл/выкл, Язык, назад к состоянию |

С выключенными эффектами мод продолжает считать, но ничего не меняет в игре.

`plugins\vices_pause.asi` только добавляет пункт в меню паузы и передаёт скрипту событие
`vices.open`; всё остальное написано на Luau. Без него мод работает, но открыть его экран нельзя.

## Языки

Английский и русский. Язык берётся из игры автоматически, в настройках можно выбрать вручную.
Чтобы добавить язык, скопируйте таблицу `en` в `scripts/lib/vices_lang.luau`, переведите, добавьте
код в `M.ORDER`, а id языка игры в `M.byGameLanguage`. Id пишется в `vise.log` строкой
`[vices] game language id ...`.

## Сохранения

- Организмы (привычки, привыкание, органы) записываются в сохранение игры как блок VISE
  с именем `VICES`, по одному на персонажа. При загрузке старого сохранения возвращается его состояние.
- Настройки общие для всех сохранений: `scripts\.data\vices.json`.

## Благодарности

Идеи баланса взяты из [Substances Overhaul](https://github.com/Galahad555/gta6-sustances-overhaul)
от Galahad555 (MIT). Код написан заново. Работает на [VISE](https://github.com/letilav0/VISE).

## Лицензия

MIT, см. [LICENSE](LICENSE).
