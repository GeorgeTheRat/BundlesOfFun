BundlesOfFun.Joker {
    key = "satanist",
    name = "Satanist",
    bundle = "jesters",
    pos = { x = 9, y = 3 },
    attributes = { "six", "retrigger" },
    cost = 9,
    rarity = 3,
    blueprint_compat = true,
    atlas = "joker",
    calculate = function(self, card, context)
        if context.repetition and context.cardarea == G.play then
            local six_count = 0
            for _, c in pairs(context.full_hand) do
                if c.base.id == 6 then
                    six_count = six_count + 1
                end
            end
            if six_count > 0 and context.other_card.base.id ~= 6 then
                return {
                    repetitions = six_count
                }
            end
        end
    end,
    joker_display_def = function(JokerDisplay)
        return {
            retrigger_function = function(playing_card, scoring_hand, held_in_hand, joker_card)
                if held_in_hand or not scoring_hand or not JokerDisplay.in_scoring(playing_card, scoring_hand) or BOF.nc(playing_card, "base", "id") == 6 then
                    return 0
                end
                local six_count = 0
                local play_cards = BOF.nc(G.play, "cards") or {}
                if #play_cards == 0 then
                    play_cards = scoring_hand
                end
                for _, c in ipairs(play_cards) do
                    if BOF.nc(c, "base", "id") == 6 then
                        six_count = six_count + 1
                    end
                end
                return six_count * JokerDisplay.calculate_joker_triggers(joker_card)
            end
        }
    end
}