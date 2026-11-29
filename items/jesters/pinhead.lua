BundlesOfFun.Joker {
    key = "pinhead",
    name = "Pinhead",
    bundle = "jesters",
    pos = { x = 9, y = 4 },
    attributes = { "mult", "hand_type" },
    cost = 5,
    rarity = 1,
    blueprint_compat = true,
    atlas = "joker",
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = G.P_CENTERS.m_bonus
        info_queue[#info_queue + 1] = G.P_CENTERS.m_mult
    end,
    calculate = function(self, card, context)
        if context.repetition and context.cardarea == G.play then
            local idx = 0
            for i, v in ipairs(context.full_hand) do
                if v == context.other_card then idx = i break end
            end
            local reps = 0
            if idx > 1 then
                local left = context.full_hand[idx - 1]
                if BOF.nc(left, "ability", "name") == "Mult" and not left.debuff then
                    reps = reps + 1
                end
            end
            if idx < #context.full_hand then
                local right = context.full_hand[idx + 1]
                if BOF.nc(right, "ability", "name") == "Bonus" and not right.debuff then
                    reps = reps + 1
                end
            end
            if reps > 0 then
                return {
                    repetitions = reps
                }
            end
        end
    end,
    joker_display_def = function(JokerDisplay)
        return {
            retrigger_function = function(playing_card, scoring_hand, held_in_hand, joker_card)
                if held_in_hand or not scoring_hand or not JokerDisplay.in_scoring(playing_card, scoring_hand) then
                    return 0
                end
                local full_hand = BOF.nc(G.play, "cards") or {}
                if #full_hand == 0 then
                    full_hand = scoring_hand
                end
                local idx = 0
                for i, c in ipairs(full_hand) do
                    if c == playing_card then
                        idx = i
                        break
                    end
                end
                local retriggers = 0
                if idx > 1 then
                    local left = full_hand[idx - 1]
                    if BOF.nc(left, "ability", "name") == "Mult" and not left.debuff then
                        retriggers = retriggers + 1
                    end
                end
                if idx > 0 and idx < #full_hand then
                    local right = full_hand[idx + 1]
                    if BOF.nc(right, "ability", "name") == "Bonus" and not right.debuff then
                        retriggers = retriggers + 1
                    end
                end
                return retriggers * JokerDisplay.calculate_joker_triggers(joker_card)
            end
        }
    end
}