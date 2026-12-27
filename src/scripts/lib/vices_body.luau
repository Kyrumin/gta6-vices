--!strict
-- VICES: the body model. Pure logic, no natives: levels in the blood,
-- tolerance, dependence, withdrawal and organ wear for each substance group.
-- Balance ideas follow Substances Overhaul by Galahad555 (MIT), rewritten.

local M = {}

export type Group = "nicotine" | "weed" | "cocaine" | "alcohol"
export type Stage = "clean" | "high" | "overdose" | "craving" | "withdrawal" | "comedown" | "hangover"

export type Sub = {
    level: number,      -- 0..~3, amount active in the body (1 = one full cigarette / joint / bag / drink)
    tolerance: number,  -- 0..1, weakens the high
    dependence: number, -- 0..1, how hooked
    sinceUse: number,   -- game-agnostic seconds since last use
    recent: number,     -- uses in the last ~10 minutes (decays), for overdose
    peak: number,       -- highest level since last clean, for hangover / comedown
}

export type Body = {
    subs: { [Group]: Sub },
    lungs: number, -- 0..1 wear
    heart: number, -- 0..1 wear
    liver: number, -- 0..1 wear
}

local function newSub(): Sub
    return { level = 0, tolerance = 0, dependence = 0, sinceUse = 99999, recent = 0, peak = 0 }
end

function M.new(): Body
    return {
        subs = { nicotine = newSub(), weed = newSub(), cocaine = newSub(), alcohol = newSub() },
        lungs = 0, heart = 0, liver = 0,
    }
end

-- Per group tuning. Times in real seconds.
M.TUNE = {
    -- halfLife: how fast the high fades (high while level >= 0.25: about two half-lives after one use)
    -- cravingAfter / withdrawalAfter: time clean before craving / withdrawal, scaled down by the habit
    -- (multiplied by 1.3 - habit); tolDown / depDown: recovery per second while clean
    nicotine = { perUse = 1.0, halfLife = 600, tolUp = 0.03, tolDown = 1 / 14400, depUp = 0.02, depDown = 1 / 28800,
        cravingAfter = 2700, withdrawalAfter = 7200, overdoseRecent = 3 },
    weed = { perUse = 1.0, halfLife = 1200, tolUp = 0.04, tolDown = 1 / 10800, depUp = 0.008, depDown = 1 / 21600,
        cravingAfter = 10800, withdrawalAfter = 21600, overdoseRecent = 3 },
    cocaine = { perUse = 1.0, halfLife = 900, tolUp = 0.06, tolDown = 1 / 14400, depUp = 0.05, depDown = 1 / 36000,
        cravingAfter = 5400, withdrawalAfter = 14400, overdoseRecent = 3 },
    alcohol = { perUse = 1.0, halfLife = 1800, tolUp = 0.02, tolDown = 1 / 14400, depUp = 0.012, depDown = 1 / 43200,
        cravingAfter = 14400, withdrawalAfter = 36000, overdoseRecent = 5 },
}

-- Side effects of a high (sway, shaky hands) last only this long after the last use.
local SIDE_EFFECT_SECS = 600

-- What one drag / sip / dose adds, by item kind.
M.ITEM = {
    cigarette = { group = "nicotine", perDrag = 0.11, lungs = 0.0025 },
    cigar = { group = "nicotine", perDrag = 0.10, lungs = 0.004 },
    vape = { group = "nicotine", perDrag = 0.07, lungs = 0.0008 },
    medvape = { group = "nicotine", perDrag = 0.04, lungs = 0.0004 }, -- weaker than a vape
    joint = { group = "weed", perDrag = 0.16, lungs = 0.002 },
    cocaine = { group = "cocaine", perDose = 1.0, heart = 0.04 },
    alcohol = { group = "alcohol", perDrink = 1.0, liver = 0.01 },
}

local function clamp(x: number, a: number, b: number): number
    if x < a then return a end
    if x > b then return b end
    return x
end

-- Add an amount of a group. `uses` counts toward tolerance / dependence / overdose.
function M.take(body: Body, group: Group, amount: number, uses: number)
    local s = body.subs[group]
    local t = (M.TUNE :: any)[group]
    s.level += amount * (1 - 0.5 * s.tolerance)
    s.peak = math.max(s.peak, s.level)
    s.sinceUse = 0
    s.recent += uses
    s.tolerance = clamp(s.tolerance + t.tolUp * uses, 0, 1)
    s.dependence = clamp(s.dependence + t.depUp * uses * (0.6 + 0.4 * s.dependence), 0, 1)
end

function M.wear(body: Body, organ: string, amount: number)
    if organ == "lungs" then body.lungs = clamp(body.lungs + amount, 0, 1)
    elseif organ == "heart" then body.heart = clamp(body.heart + amount, 0, 1)
    elseif organ == "liver" then body.liver = clamp(body.liver + amount, 0, 1) end
end

-- Advance time by dt seconds.
function M.tick(body: Body, dt: number)
    for g, s in pairs(body.subs) do
        local t = (M.TUNE :: any)[g]
        s.level *= 0.5 ^ (dt / t.halfLife)
        if s.level < 0.01 then
            s.level = 0
        end
        s.sinceUse += dt
        s.recent *= 0.5 ^ (dt / 900)
        if s.sinceUse > 120 then
            s.tolerance = clamp(s.tolerance - t.tolDown * dt, 0, 1)
            s.dependence = clamp(s.dependence - t.depDown * dt, 0, 1)
        end
        if s.level == 0 and s.sinceUse > 3600 then
            s.peak = 0
        end
    end
    -- organs recover slowly while clean
    if body.subs.nicotine.sinceUse > 3600 and body.subs.weed.sinceUse > 3600 then
        body.lungs = clamp(body.lungs - dt / 36000, 0, 1)
    end
    if body.subs.cocaine.sinceUse > 3600 then
        body.heart = clamp(body.heart - dt / 54000, 0, 1)
    end
    if body.subs.alcohol.sinceUse > 3600 then
        body.liver = clamp(body.liver - dt / 72000, 0, 1)
    end
end

function M.stage(body: Body, group: Group): Stage
    local s = body.subs[group]
    local t = (M.TUNE :: any)[group]
    if s.recent >= t.overdoseRecent and s.level > 1.5 then
        return "overdose"
    end
    if s.level >= 0.25 then
        return "high"
    end
    if group == "cocaine" and s.peak >= 0.8 and s.sinceUse < 3600 then
        return "comedown"
    end
    if group == "alcohol" and s.peak >= 2.5 and s.sinceUse < 3600 * 2 then
        return "hangover"
    end
    if s.dependence >= 0.25 and s.sinceUse > t.withdrawalAfter * (1.3 - s.dependence) then
        return "withdrawal"
    end
    if s.dependence >= 0.12 and s.sinceUse > t.cravingAfter * (1.3 - s.dependence) then
        return "craving"
    end
    return "clean"
end

-- What comes next for a group, approximately (habits fade meanwhile):
-- for a passing stage (high, too much, comedown, hangover) the seconds it has left;
-- for clean or craving the next stage and the seconds until it starts. nil when nothing is coming.
function M.next(body: Body, group: Group): (string?, number?)
    local s = body.subs[group]
    local t = (M.TUNE :: any)[group]
    local st = M.stage(body, group)
    if st == "high" then
        return "left", t.halfLife * math.log(s.level / 0.25, 2)
    elseif st == "overdose" then
        return "left", t.halfLife * math.log(s.level / 1.5, 2)
    elseif st == "comedown" then
        return "left", 3600 - s.sinceUse
    elseif st == "hangover" then
        return "left", 3600 * 2 - s.sinceUse
    elseif st == "clean" and s.dependence >= 0.12 then
        return "craving", t.cravingAfter * (1.3 - s.dependence) - s.sinceUse
    elseif st == "craving" and s.dependence >= 0.25 then
        return "withdrawal", t.withdrawalAfter * (1.3 - s.dependence) - s.sinceUse
    end
    return nil, nil
end

-- Combined modifiers for the game, from every group's stage.
export type Mods = {
    focusDrain: number,     -- multiplier on Focus spent while active
    focusRegen: boolean,    -- false: Focus does not refill by itself
    staminaDrain: number,
    staminaRegen: number,
    healthRegen: number,
    handShake: number,      -- 0..1 while aiming
    sway: number,           -- 0..1 camera sway
    drunk: number,          -- extra drunkenness 0..1 the mod asks the game for
    chestPain: boolean,
}

function M.mods(body: Body): Mods
    local m: Mods = { focusDrain = 1, focusRegen = true, staminaDrain = 1, staminaRegen = 1, healthRegen = 1,
        handShake = 0, sway = 0, drunk = 0, chestPain = false }
    local n = M.stage(body, "nicotine")
    local nicoLvl = body.subs.nicotine.level
    if n == "high" then
        m.focusDrain *= if nicoLvl > 1.3 then 0.45 else 0.65
    elseif n == "overdose" then
        m.focusDrain *= 0.8
        m.drunk = math.max(m.drunk, 0.35)
        m.sway = math.max(m.sway, 0.5)
    elseif n == "craving" then
        m.focusRegen = false
    elseif n == "withdrawal" then
        m.focusRegen = false
        m.focusDrain *= 1.8
        m.handShake = math.max(m.handShake, 0.6)
        m.staminaRegen *= 0.8
    end

    local w = M.stage(body, "weed")
    if w == "high" then
        m.focusDrain *= 0.8
        m.healthRegen *= 1.5
        m.staminaDrain *= 1.1
        if body.subs.weed.sinceUse < SIDE_EFFECT_SECS then
            m.sway = math.max(m.sway, 0.15) -- only right after a joint
        end
    elseif w == "overdose" then
        m.focusRegen = false
        m.drunk = math.max(m.drunk, 0.5)
        m.sway = math.max(m.sway, 0.6)
    elseif w == "withdrawal" then
        m.focusDrain *= 1.2
    end

    local c = M.stage(body, "cocaine")
    if c == "high" then
        m.staminaDrain *= 0.5
        m.staminaRegen *= 1.6
        if body.subs.cocaine.sinceUse < SIDE_EFFECT_SECS then
            m.handShake = math.max(m.handShake, 0.15) -- only right after a dose
        end
    elseif c == "overdose" then
        m.staminaDrain *= 0.6
        m.handShake = math.max(m.handShake, 0.8)
        m.sway = math.max(m.sway, 0.4)
        m.chestPain = true
    elseif c == "comedown" then
        m.staminaRegen *= 0.6
        m.healthRegen *= 0.7
    elseif c == "withdrawal" then
        m.staminaRegen *= 0.7
        m.focusDrain *= 1.3
    end

    local a = M.stage(body, "alcohol")
    if a == "hangover" then
        m.healthRegen *= 0.7
        m.staminaRegen *= 0.8
    elseif a == "withdrawal" then
        m.handShake = math.max(m.handShake, 0.7)
        m.staminaRegen *= 0.8
    end

    -- organ wear: unnoticeable at first, felt only once an organ is a quarter worn
    m.staminaDrain *= 1 + 1.6 * math.max(0, body.lungs - 0.25)
    m.healthRegen *= 1 - 0.55 * math.max(0, body.liver - 0.25)
    if body.heart > 0.5 then
        m.chestPain = true
    end
    return m
end

-- Death: what is in the blood goes, habits and organs stay.
function M.onDeath(body: Body)
    for _, s in pairs(body.subs) do
        s.level = 0
        s.recent = 0
        s.peak = 0
    end
end

-- Compact text form for the story save (<= 4096 bytes).
local ORDER: { Group } = { "nicotine", "weed", "cocaine", "alcohol" }
function M.encode(body: Body): string
    local parts = { "v1", string.format("%.4f", body.lungs), string.format("%.4f", body.heart), string.format("%.4f", body.liver) }
    for _, g in ipairs(ORDER) do
        local s = body.subs[g]
        table.insert(parts, string.format("%.3f;%.4f;%.4f;%d;%.2f;%.3f", s.level, s.tolerance, s.dependence,
            math.min(math.floor(s.sinceUse), 9999999), s.recent, s.peak))
    end
    return table.concat(parts, "|")
end

function M.decode(text: string?): Body
    local body = M.new()
    if type(text) ~= "string" then
        return body
    end
    local parts = string.split(text, "|")
    if parts[1] ~= "v1" or #parts < 8 then
        return body
    end
    body.lungs = tonumber(parts[2]) or 0
    body.heart = tonumber(parts[3]) or 0
    body.liver = tonumber(parts[4]) or 0
    for i, g in ipairs(ORDER) do
        local f = string.split(parts[4 + i], ";")
        local s = body.subs[g]
        s.level = tonumber(f[1]) or 0
        s.tolerance = tonumber(f[2]) or 0
        s.dependence = tonumber(f[3]) or 0
        s.sinceUse = tonumber(f[4]) or 99999
        s.recent = tonumber(f[5]) or 0
        s.peak = tonumber(f[6]) or 0
    end
    return body
end

return M
