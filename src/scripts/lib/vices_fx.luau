--!strict
-- VICES: applies the body's modifiers to the game each tick, and puts the
-- game back to normal when they end or the script unloads.

local Game = require("vices_game")
local Body = require("vices_body")

local M = {}

local FOCUS_SLOT = 0

local S = {
    focusLast = nil :: number?,
    focusMax = 20,
    stamDrain = 1,
    stamRegen = 1,
    healthRegen = 1,
    reassertAt = 0,
    shaking = nil :: string?, -- "hand" | "sway" | nil
    shakeAmp = 0,
    drunkSet = 0,
    painAt = 0,
}

local function near(a: number, b: number): boolean
    return math.abs(a - b) < 0.01
end

local function focus(ped: any, m: Body.Mods)
    local cur = Game.call("FOCUS_GET", ped, FOCUS_SLOT)
    if type(cur) ~= "number" then
        return
    end
    if cur > S.focusMax then
        S.focusMax = cur
    end
    local last = S.focusLast
    S.focusLast = cur
    if last == nil then
        return
    end
    local d = cur - last
    local active = Game.call("FOCUS_ACTIVE", ped, FOCUS_SLOT) == true
    local target: number? = nil
    if active and d < 0 and not near(m.focusDrain, 1) then
        -- spent this tick: give back or take more
        target = last + d * m.focusDrain
    elseif not active and d > 0 and not m.focusRegen then
        target = last -- no refill by itself
    end
    if target then
        local t = math.max(0, math.min(target, S.focusMax))
        Game.call("FOCUS_SET", ped, FOCUS_SLOT, t / S.focusMax)
        S.focusLast = t
    end
end

local function stopShake()
    if S.shaking then
        Game.call("SHAKE_STOP", true)
        S.shaking = nil
        S.shakeAmp = 0
    end
end

local function shake(kind: string, amp: number)
    if amp <= 0.01 then
        if S.shaking == kind then
            stopShake()
        end
        return
    end
    if S.shaking ~= kind then
        stopShake()
        Game.call("SHAKE", if kind == "hand" then Game.CAM_SHAKE_HAND else Game.CAM_SHAKE_DRUNK, amp)
        S.shaking = kind
        S.shakeAmp = amp
    elseif math.abs(S.shakeAmp - amp) > 0.05 then
        Game.call("SHAKE_AMP", amp)
        S.shakeAmp = amp
    end
end

function M.apply(ped: any, playerIndex: number, m: Body.Mods, nowMs: number)
    focus(ped, m)

    -- stamina and health rates: set on change and re-asserted every few seconds
    -- (the game resets some of them on vehicle entry, death and character swap)
    local reassert = nowMs >= S.reassertAt
    if reassert then
        S.reassertAt = nowMs + 4000
    end
    if reassert or not near(S.stamDrain, m.staminaDrain) then
        Game.call("STAMINA_DEPLETION", ped, m.staminaDrain)
        S.stamDrain = m.staminaDrain
    end
    if reassert or not near(S.stamRegen, m.staminaRegen) then
        Game.call("STAMINA_RECHARGE", ped, m.staminaRegen)
        S.stamRegen = m.staminaRegen
    end
    if reassert or not near(S.healthRegen, m.healthRegen) then
        Game.call("HEALTH_RECHARGE", ped, m.healthRegen)
        S.healthRegen = m.healthRegen
    end

    -- camera: hand tremor while aiming, sway otherwise
    local aiming = Game.call("FREE_AIM", playerIndex) == true
    if aiming and m.handShake > 0 then
        shake("hand", 0.4 + 1.6 * m.handShake)
    elseif m.sway > 0.12 then
        shake("sway", 0.2 + 1.2 * m.sway)
    else
        stopShake()
    end

    -- extra drunkenness on top of the game's own (never removes the game's)
    if not near(S.drunkSet, m.drunk) then
        if m.drunk > 0 then
            Game.call("DRUNK_SET", ped, true, m.drunk)
        elseif S.drunkSet > 0 then
            local game = Game.call("DRUNK_HOW", ped, false)
            if type(game) ~= "number" or game <= S.drunkSet + 0.01 then
                Game.call("DRUNK_RESET", ped)
            end
        end
        S.drunkSet = m.drunk
    end

    -- chest pain now and then: a few points of health, never below 25
    if m.chestPain and nowMs >= S.painAt then
        S.painAt = nowMs + math.random(60, 150) * 1000
        local hp = Game.call("HEALTH", ped)
        if type(hp) == "number" and hp > 30 then
            Game.call("SET_HEALTH", ped, math.max(25, hp - 6), 0, 0, false, false)
            Game.call("PAIN", ped, 6, 1.0, false)
        end
    elseif not m.chestPain then
        S.painAt = math.max(S.painAt, nowMs + 30000)
    end
end

-- Back to the game's defaults.
function M.restore(ped: any)
    if Game.valid(ped) then
        Game.call("STAMINA_DEPLETION", ped, 1.0)
        Game.call("STAMINA_RECHARGE", ped, 1.0)
        Game.call("HEALTH_RECHARGE", ped, 1.0)
        if S.drunkSet > 0 then
            Game.call("DRUNK_RESET", ped)
        end
    end
    stopShake()
    S.stamDrain, S.stamRegen, S.healthRegen, S.drunkSet = 1, 1, 1, 0
    S.focusLast = nil
end

-- Drunkenness the mod itself is adding right now (0 when none), so a rise the
-- mod caused is never read as a drink.
function M.ownDrunk(): number
    return S.drunkSet
end

function M.forgetFocus()
    S.focusLast = nil
end

return M
