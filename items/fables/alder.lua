BundlesOfFun.Joker {
    key = "alder",
    name = "Alder",
    bundle = "fables",
    -- pos = { x = 11, y = 6 },
    -- soul_pos = { x = 11, y = 7 },
    attributes = { "retrigger" },
    cost = 20,
    rarity = 4,
    unlocked = false,
    blueprint_compat = true,
    atlas = "placeholder",
    calculate = function(self, card, context)
        if context.repetition and context.cardarea == G.play then
            return {
                repetitions = (G.consumeables.config.card_limit or 0) - #(G.consumeables.cards or {})
            }
        end
    end,
    joker_display_def = function(JokerDisplay)
        return {
            retrigger_function = function(playing_card, scoring_hand, held_in_hand, joker_card)
                if held_in_hand or not scoring_hand or not JokerDisplay.in_scoring(playing_card, scoring_hand) then
                    return 0
                end
                return math.max((BOF.nc(G.consumeables, "config", "card_limit") or 0) - #(BOF.nc(G.consumeables, "cards") or {}), 0) * JokerDisplay.calculate_joker_triggers(joker_card)
            end
        }
    end
}