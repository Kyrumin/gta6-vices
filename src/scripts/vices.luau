--!strict
-- VICES: smoking, vaping, weed, cocaine and alcohol with habits, withdrawal
-- and organ wear, read from the game's own item steps (no guessing from damage).
-- Screen: "Vices" in the pause menu (plugins\vices_pause.asi). Nothing is drawn on the HUD.

local Game = require("vices_game")
local Detect = require("vices_detect")
local Body = require("vices_body")
local Fx = require("vices_fx")
local Lang = require("vices_lang")

local VERSION = "0.1.0"
local TAG = "[vices] "
local SAVE_NAME = "VICES"

-- settings (shared by every save)
local settings = {
    enabled = vise.storage.get("enabled") ~= false,
    notices = vise.storage.get("notices") ~= false,
    lang = (vise.storage.get("lang") :: string?) or "auto",
}
local t = Lang.make("en")
local langLogged = false

local function pickLanguage()
    local lang = settings.lang
    if lang == "auto" then
        local id = Game.call("LANGUAGE")
        lang = Lang.fromGame(id) or "en"
        if not langLogged then
            langLogged = true
            vise.log(TAG .. "game language id " .. tostring(id) .. " -> " .. lang)
        end
    end
    t = Lang.make(lang)
end

-- one body per character, kept in the story save
local CHAR = { [0xD058819F] = "L", [0x072B3FF4] = "J" }
local bodies: { [string]: Body.Body } = {}
local saveGen = -1
local saveDirty = false
local clockReset = false -- a save was loaded: its clock is not a skip
local saveAt = 0

local function encodeAll(): string
    local parts = {}
    for who, b in pairs(bodies) do
        table.insert(parts, who .. "=" .. Body.encode(b))
    end
    return table.concat(parts, "#")
end

local function decodeAll(text: string?)
    bodies = {}
    if type(text) ~= "string" then
        return
    end
    for _, chunk in ipairs(string.split(text, "#")) do
        local who, rest = string.match(chunk, "^(%w)=(.*)$")
        if who and rest then
            bodies[who] = Body.decode(rest)
        end
    end
end

local function syncSave(nowMs: number)
    local gen, payload = vise.gameui.save_get(SAVE_NAME)
    if type(gen) ~= "number" then
        return
    end
    if gen ~= saveGen then
        saveGen = gen
        decodeAll(payload)
        clockReset = true
        Detect.reset()
        Fx.forgetFocus()
        vise.log(TAG .. "save loaded (generation " .. gen .. ")")
        return
    end
    if saveDirty and nowMs >= saveAt then
        saveDirty = false
        saveAt = nowMs + 5000
        local ok, why = vise.gameui.save_set(SAVE_NAME, saveGen, encodeAll())
        if not ok and why ~= "not_found" then
            vise.log(TAG .. "save write refused: " .. tostring(why))
        end
    end
end

-- notices on stage changes
local GROUPS: { Body.Group } = { "nicotine", "weed", "cocaine", "alcohol" }
local lastStage: { [string]: string } = {}
local noticeAt = 0

local function notify(text: string, nowMs: number)
    if not settings.notices or nowMs < noticeAt then
        return
    end
    noticeAt = nowMs + 3000
    if vise.gameui.available() then
        vise.gameui.notice("tip", "", text, nil, 5)
    end
end

local function checkStages(who: string, body: Body.Body, nowMs: number)
    for _, g in ipairs(GROUPS) do
        local key = who .. g
        local st = Body.stage(body, g)
        local was = lastStage[key]
        if was ~= st then
            lastStage[key] = st
            if was ~= nil then
                local msg = t("n_" .. g .. "_" .. st)
                if msg ~= "n_" .. g .. "_" .. st then
                    notify(msg, nowMs)
                elseif st == "clean" and (was == "withdrawal" or was == "overdose" or was == "comedown" or was == "hangover") then
                    notify(t("n_back_to_normal"), nowMs)
                end
            end
        end
    end
end

local restored = false

-- the menu: one native alert page, refreshed while open
local page: string? = nil
local pageRefreshAt = 0
local currentWho = "J"

local function pct(x: number): string
    return string.format("%d%%", math.floor(x * 100 + 0.5))
end

local function dur(sec: number): string
    local m = math.max(1, math.floor(sec / 60 + 0.5))
    if m < 60 then
        return string.format(t("dur_min"), m)
    end
    local h = math.floor(m / 60)
    local rest = m - h * 60
    if rest == 0 then
        return string.format(t("dur_hour"), h)
    end
    return string.format(t("dur_hour_min"), h, rest)
end


-- What the body does to the character right now, in plain words.
local function effectLines(body: any): { string }
    local m = Body.mods(body)
    local out: { string } = {}
    if m.focusDrain < 0.95 then table.insert(out, t("eff_focus_slow")) end
    if m.focusDrain > 1.05 then table.insert(out, t("eff_focus_fast")) end
    if not m.focusRegen then table.insert(out, t("eff_focus_noregen")) end
    if m.staminaDrain < 0.95 then table.insert(out, t("eff_stam_slow")) end
    if m.staminaDrain > 1.05 then table.insert(out, t("eff_stam_fast")) end
    if m.staminaRegen > 1.05 then table.insert(out, t("eff_stamregen_up")) end
    if m.staminaRegen < 0.95 then table.insert(out, t("eff_stamregen_down")) end
    if m.healthRegen > 1.05 then table.insert(out, t("eff_hpregen_up")) end
    if m.healthRegen < 0.95 then table.insert(out, t("eff_hpregen_down")) end
    if m.handShake > 0 then table.insert(out, t("eff_shake")) end
    if m.sway > 0 then table.insert(out, t("eff_sway")) end
    if m.drunk > 0 then table.insert(out, t("eff_dizzy")) end
    if m.chestPain then table.insert(out, t("eff_chest")) end
    return out
end

local function cap(s: string): string
    -- upper-case the first letter (works for Cyrillic too: two-byte UTF-8 letters)
    local first = string.match(s, "^[%z\1-\127\194-\244][\128-\191]*")
    if not first then
        return s
    end
    local map: { [string]: string } = {
        ["а"]="А",["б"]="Б",["в"]="В",["г"]="Г",["д"]="Д",["е"]="Е",["ё"]="Ё",["ж"]="Ж",["з"]="З",["и"]="И",
        ["й"]="Й",["к"]="К",["л"]="Л",["м"]="М",["н"]="Н",["о"]="О",["п"]="П",["р"]="Р",["с"]="С",["т"]="Т",
        ["у"]="У",["ф"]="Ф",["х"]="Х",["ц"]="Ц",["ч"]="Ч",["ш"]="Ш",["щ"]="Щ",["ъ"]="Ъ",["ы"]="Ы",["ь"]="Ь",
        ["э"]="Э",["ю"]="Ю",["я"]="Я",
    }
    local up = map[first] or string.upper(first)
    return up .. string.sub(s, #first + 1)
end

local function menuBody(ped: any): string
    local body = bodies[currentWho]
    if not body then
        return t("none_yet")
    end
    -- short lines: the alert body is one column and players use bigger UI sizes
    local blocks: { string } = {}
    for _, g in ipairs(GROUPS) do
        local s = body.subs[g]
        local st = Body.stage(body, g)
        if st ~= "clean" or s.dependence >= 0.01 or s.tolerance >= 0.01 then
            local stage = t("st_" .. st)
            if st == "high" and g == "alcohol" then
                stage = t("st_high_alcohol")
            end
            local head = t("g_" .. g) .. ": " .. stage
            local nextStage, secs = Body.next(body, g)
            if nextStage and secs and secs > 0 then
                if nextStage == "left" then
                    head ..= ", " .. string.format(t("left_for"), dur(secs))
                else
                    head ..= ", " .. string.format(t("next_in"), t("nx_" .. nextStage), dur(secs))
                end
            end
            if s.dependence >= 0.01 or s.tolerance >= 0.01 then
                head ..= "\n" .. string.format("%s %s, %s %s", cap(t("dep")), pct(s.dependence), t("tol"), pct(s.tolerance))
            end
            table.insert(blocks, head)
        end
    end
    local organs: { string } = {}
    if body.lungs >= 0.01 then table.insert(organs, t("lungs") .. " " .. pct(body.lungs)) end
    if body.heart >= 0.01 then table.insert(organs, t("heart") .. " " .. pct(body.heart)) end
    if body.liver >= 0.01 then table.insert(organs, t("liver") .. " " .. pct(body.liver)) end
    if #organs > 0 then
        table.insert(blocks, t("organs_title") .. ": " .. table.concat(organs, ", "))
    end
    local drunk = Game.call("DRUNK_HOW", ped, false)
    if type(drunk) == "number" and drunk >= 0.01 then
        table.insert(blocks, t("drunk_game") .. ": " .. pct(math.min(drunk / 0.6, 1)))
    end
    local eff = effectLines(body)
    if #eff > 0 then
        table.insert(blocks, t("eff_title") .. ": " .. table.concat(eff, ", "))
    end
    if #blocks == 0 then
        return t("none_yet")
    end
    return table.concat(blocks, "\n\n")
end

-- Pages: status (0), settings (-1), guide (1..GUIDE_PAGES). The game closes a
-- page on every button press, so the next page opens on the next tick.
local GUIDE_PAGES = 5
local SETTINGS = -1
local pageMode = 0
local pendingMode: number? = nil
local escGuardUntil = 0
local pendingAt = 0

local LANGS = { "auto" }
for _, code in ipairs(Lang.ORDER) do
    table.insert(LANGS, code)
end

local function langLabel(): string
    if settings.lang == "auto" then
        return t("lang_auto")
    end
    return Lang.make(settings.lang)("lang_name")
end

local function onOff(v: boolean): string
    return if v then t("on") else t("off")
end

local function settingsBody(): string
    return table.concat({
        t("set_enabled") .. ": " .. onOff(settings.enabled),
        t("set_enabled_hint"),
        "",
        t("set_notices") .. ": " .. onOff(settings.notices),
        t("set_notices_hint"),
        "",
        t("set_lang") .. ": " .. langLabel(),
    }, "\n")
end

local function menuButtons(): { string }
    if pageMode == 0 then
        return { t("btn_guide"), t("btn_close"), t("btn_settings") }
    elseif pageMode == SETTINGS then
        return { t("btn_toggle_effects"), t("btn_back_status"), t("btn_toggle_notices"), t("btn_toggle_lang") }
    elseif pageMode < GUIDE_PAGES then
        return { t("btn_next"), t("btn_back_status") }
    end
    return { t("btn_back_status"), t("btn_close") }
end

local function closeMenu()
    if page then
        vise.gameui.page_close(page)
        page = nil
    end
end

local function openMenu(ped: any)
    if not vise.gameui.available() then
        vise.log(TAG .. "menu unavailable: " .. tostring(vise.gameui.status()))
        return
    end
    local title, body
    if pageMode == 0 then
        title = t("menu_title")
        body = menuBody(ped)
    elseif pageMode == SETTINGS then
        title = t("settings_title")
        body = settingsBody()
    else
        title = string.format("%s  %d/%d", t("guide_title"), pageMode, GUIDE_PAGES)
        body = t("guide_" .. pageMode)
    end
    local h, why = vise.gameui.page(title, body, menuButtons(), 0, 6)
    if type(h) == "string" then
        page = h
    else
        vise.log(TAG .. "menu refused: " .. tostring(why))
    end
end

local function goTo(mode: number, nowMs: number)
    closeMenu()
    pendingMode = mode
    pendingAt = nowMs
end

local function menuTick(ped: any, nowMs: number)
    if pendingMode and nowMs >= pendingAt then
        pageMode = pendingMode :: number
        pendingMode = nil
        openMenu(ped)
        return
    end
    if not page then
        return
    end
    if vise.input.just_pressed("ESCAPE") and nowMs >= escGuardUntil then
        closeMenu()
        return
    end
    local slot = vise.gameui.page_poll(page :: string)
    if nowMs < escGuardUntil and slot == 2 then
        slot = 0
    end
    if slot == false then
        closeMenu()
        return
    end
    if type(slot) ~= "number" or slot <= 0 then
        if pageMode == 0 and nowMs >= pageRefreshAt then
            pageRefreshAt = nowMs + 1000
            vise.gameui.page_update(page :: string, nil, menuBody(ped), nil)
        end
        return
    end
    if pageMode == 0 then
        if slot == 1 then goTo(1, nowMs)
        elseif slot == 3 then goTo(SETTINGS, nowMs)
        else closeMenu() end
    elseif pageMode == SETTINGS then
        if slot == 1 then
            settings.enabled = not settings.enabled
            vise.storage.set("enabled", settings.enabled)
            if not settings.enabled then
                Fx.restore(ped)
                restored = true
            end
            goTo(SETTINGS, nowMs)
        elseif slot == 3 then
            settings.notices = not settings.notices
            vise.storage.set("notices", settings.notices)
            goTo(SETTINGS, nowMs)
        elseif slot == 4 then
            local i = table.find(LANGS, settings.lang) or 1
            settings.lang = LANGS[i % #LANGS + 1]
            vise.storage.set("lang", settings.lang)
            pickLanguage()
            goTo(SETTINGS, nowMs)
        else
            goTo(0, nowMs)
        end
    else
        if slot == 1 and pageMode < GUIDE_PAGES then goTo(pageMode + 1, nowMs)
        elseif slot == 1 or slot == 2 then goTo(0, nowMs)
        else closeMenu() end
    end
end

-- The pause menu row (plugins\vices_pause.asi) sends "vices.open".
local openRequested = false
pcall(vise.events.on, "vices.open", function(_payload: any)
    openRequested = true
end)
local labelSent = ""
local labelAt = 0
local function pauseRowTick(nowMs: number)
    local label = t("menu_title")
    if label ~= labelSent or nowMs >= labelAt then
        labelSent = label
        labelAt = nowMs + 15000
        pcall(vise.events.emit, "vices.label", label)
    end
    if openRequested then
        -- the row pressed Esc to close the pause menu: open once it is gone,
        -- and let that Esc not close our screen
        openRequested = false
        closeMenu()
        pendingMode = 0
        pendingAt = nowMs + 300
        escGuardUntil = nowMs + 900
    end
end

-- main loop
local lastClock = vise.time.clock()
local wasDead = false
local lastPed: any = nil
local lastFrame: any = nil
local sameFrames = 0
-- one stock beer raises PED::_HOW_DRUNK_IS_PED by about 0.06 (0.18 after three)
local DRUNK_PER_DRINK = 0.06
local lastDrunk = -1 -- unknown until the first read
local drunkGain = 0
local ticksAll, ticksPaused, ticksDetect = 0, 0, 0
-- Set DIAG to true for a status line in vise.log every 30 s (debugging).
local DIAG = false
local diagAt = 0
local lastTask: any = nil
local function diag(ped: any, nowMs: number, paused: boolean)
    if not DIAG then
        return
    end
    local task = Game.call("ITEM_TASK", ped, false)
    if task ~= lastTask or nowMs >= diagAt then
        lastTask = task
        diagAt = nowMs + 30000
        vise.log(string.format("%sticks %d, paused %d, counted %d", TAG, ticksAll, ticksPaused, ticksDetect))
        ticksAll, ticksPaused, ticksDetect = 0, 0, 0
        vise.log(string.format("%sdiag on=%s paused=%s cut=%s fade=%s switch=%s task=%s step=0x%08X hp=%s",
            TAG, tostring(settings.enabled), tostring(paused), tostring((Game.call("CUTSCENE"))),
            tostring((Game.call("FADED_OUT"))), tostring((Game.call("SWITCHING"))), tostring(task),
            Game.u32(Game.call("ITEM_STATE", ped, false)), tostring((Game.call("HEALTH", ped)))))
    end
end

vise.log(TAG .. "v" .. VERSION .. " loaded; screen in the pause menu")

-- Game clock: time skipped by sleeping or waiting (the clock jumps or runs far
-- faster than usual) ages the body. One skipped game hour counts as
-- SKIP_FACTOR hours of play: 8 hours of sleep = 2 hours.
local SKIP_FACTOR = 0.25
local lastGameSec: number? = nil
local lastClockReal = 0
local clockRate = 30 -- game seconds per real second, learned while time runs normally
local skipped = 0 -- game seconds not yet applied

local function forgetClock()
    lastGameSec = nil
end

local function trackClock(now: number)
    local g = Game.clock()
    if not g then
        return
    end
    local prev = lastGameSec
    local dtReal = now - lastClockReal
    lastGameSec = g
    lastClockReal = now
    if prev == nil or dtReal <= 0 or dtReal > 600 then
        return
    end
    local adv = (g - prev) % 86400
    if adv > 86400 - 900 then
        return -- the clock was set back a little: not a skip
    end
    local expected = clockRate * dtReal
    if adv > expected * 4 + 120 then
        skipped += adv - expected
    elseif adv > 0 then
        local r = adv / dtReal
        if r > 1 and r < 240 then
            clockRate += (r - clockRate) * 0.02
        end
    end
end

vise.on_tick(function()
    if not vise.native.available() then
        return
    end
    local now = vise.time.clock()
    local dt = math.min(now - lastClock, 1.0)
    lastClock = now
    local nowMs = now * 1000

    local ped = Game.call("PLAYER_PED")
    if not Game.valid(ped) then
        return
    end
    if clockReset then
        clockReset = false
        forgetClock()
        skipped = 0
    end
    if ped ~= lastPed then
        lastPed = ped
        forgetClock()
        Detect.reset()
        Fx.forgetFocus()
    end
    pickLanguage()
    syncSave(nowMs)

    local player = Game.call("PLAYER_INDEX") or 0
    local who = CHAR[Game.call("CHARACTER", player) or 0] or "J"
    currentWho = who
    local body = bodies[who]
    if not body then
        body = Body.new()
        bodies[who] = body
    end

    pauseRowTick(nowMs)
    menuTick(ped, nowMs)
    -- The pause menu freezes the frame counter while scripts keep running:
    -- the body must not age while the game is paused.
    local frame = Game.call("FRAME_COUNT")
    if frame ~= nil and frame == lastFrame then
        sameFrames += 1
    else
        sameFrames = 0
    end
    lastFrame = frame
    -- several ticks on one frame can happen; only a counter stuck for a while is a pause
    local paused = sameFrames >= 5
    ticksAll += 1
    if paused then ticksPaused += 1 end
    diag(ped, nowMs, paused)
    if paused then
        return
    end
    trackClock(now)
    if Game.busy() then
        if not restored then
            restored = true
            Fx.restore(ped)
        end
        return
    end
    local dead = Game.call("IS_DEAD", player) == true
    if dead and not wasDead then
        Body.onDeath(body)
        saveDirty = true
    end
    wasDead = dead
    if dead then
        return
    end

    ticksDetect += 1
    for _, ev in ipairs(Detect.step(ped, nowMs)) do
        if ev.type == "start" then
            vise.log(TAG .. "start " .. ev.kind)
        end
        local item = (Body.ITEM :: any)[ev.kind]
        if item then
            if ev.type == "drag" and item.perDrag and item.perDrag > 0 then
                -- a full cigarette is ~9 drags: uses are counted in fractions of one
                Body.take(body, item.group, item.perDrag, item.perDrag)
                if item.lungs then Body.wear(body, "lungs", item.lungs) end
                saveDirty = true
            elseif ev.type == "dose" and item.perDose then
                Body.take(body, item.group, item.perDose, 1)
                Body.wear(body, "heart", item.heart)
                saveDirty = true
            end
            if ev.type == "drag" or ev.type == "dose" or ev.type == "finish" then
                vise.log(string.format("%s%s %s (lvl %.2f dep %.2f)", TAG, ev.type, ev.kind,
                    body.subs[item.group].level, body.subs[item.group].dependence))
            end
        end
    end

    -- Alcohol from the game's own drunkenness: every drink that makes the
    -- character drunk counts (stock drinks and drinks added by other mods).
    local drunk = Game.call("DRUNK_HOW", ped, false)
    if type(drunk) == "number" then
        local base = math.max(lastDrunk, Fx.ownDrunk())
        if lastDrunk >= 0 and drunk > base + 0.003 then
            drunkGain += drunk - base
        end
        lastDrunk = drunk
        if drunkGain >= 0.012 then
            local drinks = drunkGain / DRUNK_PER_DRINK
            drunkGain = 0
            Body.take(body, "alcohol", drinks * Body.ITEM.alcohol.perDrink, drinks)
            Body.wear(body, "liver", drinks * Body.ITEM.alcohol.liver)
            saveDirty = true
            vise.log(string.format("%salcohol +%.2f drinks (lvl %.2f dep %.2f)", TAG, drinks,
                body.subs.alcohol.level, body.subs.alcohol.dependence))
        end
    end

    Body.tick(body, dt)
    if skipped > 0 then
        -- sleeping or skipping time in the game: the body lives through it too
        local bodySecs = skipped * SKIP_FACTOR
        skipped = 0
        Body.tick(body, bodySecs)
        saveDirty = true
        vise.log(string.format("%sgame time skipped: body aged %d min", TAG, math.floor(bodySecs / 60)))
    end
    if settings.enabled then
        Fx.apply(ped, player, Body.mods(body), nowMs)
        restored = false
    elseif not restored then
        Fx.restore(ped)
        restored = true
    end
    checkStages(who, body, nowMs)
    if math.floor(now) % 30 == 0 then
        saveDirty = true
    end
end)

vise.on_unload(function(_reason: string)
    closeMenu()
    local ped = Game.call("PLAYER_PED")
    Fx.restore(ped)
end)
