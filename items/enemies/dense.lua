BundlesOfFun.Blind {
    key = "dense",
    name = "The Dense",
    bundle = "enemies",
    pos = { y = 16 },
    attributes = { "debuff" },
    atlas = "blind",
    boss = { min = 0 },
    boss_colour = HEX("689898"),
    calculate = function(self, blind, context)
        if blind.disabled then return end

        if context.before and context.scoring_hand[1] then
            SMODS.debuff_card(context.scoring_hand[1], true, "bof_dense")
            context.scoring_hand[1]:juice_up()
            blind:wiggle()
        end
        if context.stay_flipped and context.from_area == G.play and context.to_area == G.discard then
            if BOF.nc(context.other_card.ability, "debuff_sources", "bof_dense") then
                SMODS.debuff_card(context.other_card, false, "bof_dense")
            end
        end
    end
}