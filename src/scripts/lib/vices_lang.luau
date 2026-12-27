--!strict
-- VICES: texts. English is the base; any missing key falls back to it.
-- To add a language, copy the `en` table, translate the values and add the
-- language code to M.ORDER (and its game language id to M.byGameLanguage).
-- Pull requests welcome.

local M = {}

M.ORDER = { "en", "ru" }

M.texts = {
    en = {
        name = "Vices",
        menu_title = "Vices",
        btn_close = "Close",
        btn_notices_on = "Notices: on",
        btn_notices_off = "Notices: off",
        btn_lang = "Language: English",
        btn_enabled_on = "Mod: on",
        btn_enabled_off = "Mod: off",
        btn_guide = "Guide",
        btn_next = "Next",
        btn_back_status = "Status",
        guide_title = "Guide",
        guide_1 = "VICES watches what your character smokes, drinks and takes - just use items in the game as usual, nothing to set up.\n\nJason and Lucia each have their own body. It is kept in your story save.\n\nThis screen opens from «Vices» in the pause menu.",
        guide_2 = "How it works:\n\nHigh - right after use, the effect is on.\nTolerance - the more often you use, the weaker each dose works.\nHabit - grows with use. With a habit, going without brings craving, then withdrawal.\nTime clean slowly brings tolerance and habit back down. Sleeping or skipping time in the game counts too: 8 hours of sleep = 2 hours of play.",
        guide_3 = "Cigarettes, cigars, vapes (nicotine): focus lasts longer.\nCraving: focus stops refilling.\nWithdrawal: focus drains fast, hands shake when aiming, stamina refills slower.\nToo much at once: dizziness.\n\nWeed: calmer focus, health refills faster; slight sway for the first 10 minutes.\nToo much: focus stops refilling, strong sway.",
        guide_4 = "Drugs (cocaine, meth): stamina drains half as fast and refills faster; light hand shake for the first 10 minutes.\nToo much: strong shake, chest pains.\nComedown: stamina and health refill slower.\n\nAlcohol: the game's own drunkenness.\nHangover (after 3+ drinks, up to 2 hours): health and stamina refill slower.\nWithdrawal: hands shake.",
        guide_5 = "Organs wear slowly and are felt only after a quarter worn:\nLungs (smoking) - stamina drains faster.\nLiver (alcohol) - health refills slower.\nHeart (drugs) - chest pains past half.\n\nDeath clears what is in the blood; habits and organs stay.\n\nNot liked? Settings > Effects turns all effects of the mod off.",
        last_use = "Last time",
        organs_title = "Organ wear",
        left_for = "~%s left",
        next_in = "%s in ~%s",
        nx_craving = "craving",
        nx_withdrawal = "withdrawal",
        dur_min = "%d min",
        dur_hour = "%d h",
        dur_hour_min = "%d h %d min",
        ago_now = "just now",
        ago_min = "%d min ago",
        ago_hour = "%d h ago",
        eff_title = "Right now",
        eff_focus_slow = "focus drains slower",
        eff_focus_fast = "focus drains faster",
        eff_focus_noregen = "focus does not refill",
        eff_stam_slow = "stamina drains slower",
        eff_stam_fast = "stamina drains faster",
        eff_stamregen_up = "stamina refills faster",
        eff_stamregen_down = "stamina refills slower",
        eff_hpregen_up = "health refills faster",
        eff_hpregen_down = "health refills slower",
        eff_shake = "hands shake when aiming",
        eff_sway = "swaying",
        eff_dizzy = "dizzy",
        eff_chest = "chest pains",
        set_enabled = "Mod effects",
        set_enabled_hint = "Off: the mod still counts, but changes nothing in the game.",
        set_notices_hint = "Short messages when a stage changes (high, craving, withdrawal).",
        set_lang = "Language",
        lang_name = "English",
        lang_auto = "As in the game",
        on = "on",
        off = "off",
        settings_title = "Settings",
        btn_settings = "Settings",
        btn_toggle_effects = "Effects",
        btn_toggle_notices = "Notices",
        btn_toggle_lang = "Language",
        set_notices = "Notices",
        set_english = "English language",

        g_nicotine = "Nicotine",
        g_weed = "Weed",
        g_cocaine = "Drugs",
        g_alcohol = "Alcohol",

        st_clean = "clean",
        st_high = "high",
        st_high_alcohol = "drunk",
        st_overdose = "too much",
        st_craving = "craving",
        st_withdrawal = "withdrawal",
        st_comedown = "comedown",
        st_hangover = "hangover",

        dep = "habit",
        tol = "tolerance",
        lungs = "lungs",
        heart = "heart",
        liver = "liver",
        wear = "wear",
        drunk_game = "Drunk (game)",
        none_yet = "Nothing in your system. Habits and organs are fine.",

        -- notices on a stage change: group_stage
        n_nicotine_high = "That hits the spot. Focus lasts longer.",
        n_nicotine_overdose = "Head's spinning... too many in a row.",
        n_nicotine_craving = "Could use a smoke.",
        n_nicotine_withdrawal = "Hands won't stop shaking. Need a smoke.",
        n_weed_high = "Mellow. Wounds don't bother me much.",
        n_weed_overdose = "Whoa... that was a lot.",
        n_weed_craving = "Wouldn't mind a joint.",
        n_weed_withdrawal = "Restless. Can't settle down.",
        n_cocaine_high = "Wired. Could run all day.",
        n_cocaine_overdose = "Heart's pounding way too fast...",
        n_cocaine_comedown = "Crashing. Everything feels heavy.",
        n_cocaine_craving = "Just one more line...",
        n_cocaine_withdrawal = "Drained. I need a bump.",
        n_alcohol_hangover = "Head's killing me. Never again.",
        n_alcohol_craving = "A drink would be nice.",
        n_alcohol_withdrawal = "Shaky. I need a drink.",
        n_back_to_normal = "Feeling normal again.",
    },
    ru = {
        name = "Пороки",
        menu_title = "Пороки",
        btn_close = "Закрыть",
        btn_notices_on = "Уведомления: вкл",
        btn_notices_off = "Уведомления: выкл",
        btn_lang = "Язык: русский",
        btn_enabled_on = "Мод: вкл",
        btn_enabled_off = "Мод: выкл",
        btn_guide = "Гайд",
        btn_next = "Далее",
        btn_back_status = "Состояние",
        guide_title = "Гайд",
        guide_1 = "Мод следит за тем, что персонаж курит, пьёт и употребляет. Просто пользуйся предметами в игре как обычно - настраивать ничего не надо.\n\nУ Джейсона и Люсии свой организм у каждого. Он хранится в сохранении игры.\n\nЭто окно открывается пунктом «Пороки» в меню паузы.",
        guide_2 = "Как это работает:\n\nКайф - сразу после употребления, эффект действует.\nПривыкание - чем чаще, тем слабее действует каждая доза.\nПривычка - растёт от употребления. Когда она есть, без вещества начинается тяга, а потом ломка.\nЕсли долго не употреблять, привыкание и привычка медленно уходят. Сон и пропуск времени в игре тоже считаются: 8 часов сна = 2 часа игры.",
        guide_3 = "Сигареты, сигары, вейпы (никотин): фокус тратится медленнее.\nТяга: фокус перестаёт восстанавливаться.\nЛомка: фокус быстро тратится, руки дрожат при прицеливании, выносливость восстанавливается медленнее.\nПеребор: кружится голова.\n\nТрава: фокус тратится чуть медленнее, здоровье восстанавливается быстрее; первые 10 минут лёгкое покачивание.\nПеребор: фокус не восстанавливается, сильно качает.",
        guide_4 = "Наркотики (кокаин, мет): выносливость тратится вдвое медленнее и быстрее восстанавливается; первые 10 минут руки слегка дрожат.\nПеребор: сильная дрожь, боли в груди.\nОтходняк: выносливость и здоровье восстанавливаются медленнее.\n\nАлкоголь: опьянение как в игре.\nПохмелье (после 3+ порций, до 2 часов): здоровье и выносливость восстанавливаются медленнее.\nЛомка: дрожат руки.",
        guide_5 = "Органы изнашиваются медленно и чувствуются только после износа в четверть:\nЛёгкие (курение) - выносливость тратится быстрее.\nПечень (алкоголь) - здоровье восстанавливается медленнее.\nСердце (наркотики) - после половины боли в груди.\n\nСмерть очищает кровь, но привычки и органы остаются.\n\nНе нравится? Настройки > Эффекты выключают все эффекты мода.",
        last_use = "Последний раз",
        organs_title = "Износ органов",
        left_for = "ещё ~%s",
        next_in = "%s через ~%s",
        nx_craving = "тяга",
        nx_withdrawal = "ломка",
        dur_min = "%d мин",
        dur_hour = "%d ч",
        dur_hour_min = "%d ч %d мин",
        ago_now = "только что",
        ago_min = "%d мин назад",
        ago_hour = "%d ч назад",
        eff_title = "Сейчас действует",
        eff_focus_slow = "фокус тратится медленнее",
        eff_focus_fast = "фокус тратится быстрее",
        eff_focus_noregen = "фокус не восстанавливается",
        eff_stam_slow = "выносливость тратится медленнее",
        eff_stam_fast = "выносливость тратится быстрее",
        eff_stamregen_up = "выносливость восстанавливается быстрее",
        eff_stamregen_down = "выносливость восстанавливается медленнее",
        eff_hpregen_up = "здоровье восстанавливается быстрее",
        eff_hpregen_down = "здоровье восстанавливается медленнее",
        eff_shake = "руки дрожат при прицеливании",
        eff_sway = "покачивает",
        eff_dizzy = "кружится голова",
        eff_chest = "боли в груди",
        set_enabled = "Эффекты мода",
        set_enabled_hint = "Выкл: мод продолжает считать, но ничего не меняет в игре.",
        set_notices_hint = "Короткие сообщения, когда меняется стадия (кайф, тяга, ломка).",
        set_lang = "Язык",
        lang_name = "Русский",
        lang_auto = "Как в игре",
        on = "вкл",
        off = "выкл",
        settings_title = "Настройки",
        btn_settings = "Настройки",
        btn_toggle_effects = "Эффекты",
        btn_toggle_notices = "Уведомления",
        btn_toggle_lang = "Язык",
        set_notices = "Уведомления",
        set_english = "Английский язык",

        g_nicotine = "Никотин",
        g_weed = "Трава",
        g_cocaine = "Наркотики",
        g_alcohol = "Алкоголь",

        st_clean = "чисто",
        st_high = "кайф",
        st_high_alcohol = "опьянение",
        st_overdose = "перебор",
        st_craving = "тянет",
        st_withdrawal = "ломка",
        st_comedown = "отходняк",
        st_hangover = "похмелье",

        dep = "привычка",
        tol = "привыкание",
        lungs = "лёгкие",
        heart = "сердце",
        liver = "печень",
        wear = "износ",
        drunk_game = "Опьянение (игра)",
        none_yet = "В организме ничего нет. Привычек нет, органы в порядке.",

        n_nicotine_high = "То, что надо. Фокус тратится медленнее.",
        n_nicotine_overdose = "Голова кружится... перебор с сигаретами.",
        n_nicotine_craving = "Покурить бы.",
        n_nicotine_withdrawal = "Руки трясутся. Надо закурить.",
        n_weed_high = "Расслабон. Раны почти не беспокоят.",
        n_weed_overdose = "Ого... это было слишком.",
        n_weed_craving = "Не отказался бы от косяка.",
        n_weed_withdrawal = "Не нахожу себе места.",
        n_cocaine_high = "Заряжен. Могу бегать весь день.",
        n_cocaine_overdose = "Сердце колотится слишком быстро...",
        n_cocaine_comedown = "Отходняк. Всё тяжело.",
        n_cocaine_craving = "Ещё бы одну дорожку...",
        n_cocaine_withdrawal = "Нет сил. Нужна доза.",
        n_alcohol_hangover = "Голова раскалывается. Больше ни капли.",
        n_alcohol_craving = "Выпить бы.",
        n_alcohol_withdrawal = "Трясёт. Надо выпить.",
        n_back_to_normal = "Снова в норме.",
    },
}

-- GTA VI's LOCALIZATION::GET_CURRENT_LANGUAGE returns a hash. Known ones here;
-- the mod logs the value it sees so others can be added.
M.byGameLanguage = {
    [-821585531] = "ru", -- seen on a Russian game
    [-1550563088] = "es", -- seen on a Spanish game (Substances Overhaul log)
} :: { [number]: string }

-- Old RAGE language indexes, in case a build returns those.
M.byIndex = { [0] = "en", [7] = "ru" } :: { [number]: string }

function M.fromGame(id: any): string?
    if type(id) ~= "number" then
        return nil
    end
    return M.byGameLanguage[id] or M.byIndex[id]
end

function M.make(lang: string): (string) -> string
    local base = M.texts.en
    local chosen = (M.texts :: any)[lang] or base
    return function(key: string): string
        return chosen[key] or (base :: any)[key] or key
    end
end

return M
