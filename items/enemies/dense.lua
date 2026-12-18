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
            SMODS.debuff_card(context.scoring_hand[1], true, "dense")
            context.scoring_hand[1]:juice_up()
            blind:wiggle()
        end
    end
}