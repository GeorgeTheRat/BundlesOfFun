-- make it so that fish cards cannot be used
local G_UIDEF_use_and_sell_buttons_ref = G.UIDEF.use_and_sell_buttons
function G.UIDEF.use_and_sell_buttons(card)
    local abc = G_UIDEF_use_and_sell_buttons_ref(card)
    local sell = nil
    if (card.area == G.consumeables and card.ability.set == "Fish") then
        sell = {
            n = G.UIT.C,
            config = { align = "cm" },
            nodes = {
                {
                    n = G.UIT.C,
                    config = {
                        ref_table = card,
                        align = "cm",
                        padding = 0.1,
                        r = 0.08,
                        minw = 1.25,
                        hover = true,
                        shadow = true,
                        colour = G.C.UI.BACKGROUND_INACTIVE,
                        one_press = true,
                        button = "sell_card",
                        func = "can_sell_card",
                        handy_insta_action = "sell",
                    },
                    nodes = {
                        { n = G.UIT.B, config = { w = 0.1, h = 0.6 } },
                        {
                            n = G.UIT.C,
                            config = { align = "tm" },
                            nodes = {
                                {
                                    n = G.UIT.R,
                                    config = { align = "cm", maxw = 1.25 },
                                    nodes = {
                                        {
                                            n = G.UIT.T,
                                            config = {
                                                text = localize("b_sell"),
                                                colour = G.C.UI.TEXT_LIGHT,
                                                scale = 0.4,
                                                shadow = true,
                                            },
                                        },
                                    },
                                },
                                {
                                    n = G.UIT.R,
                                    config = { align = "cm" },
                                    nodes = {
                                        {
                                            n = G.UIT.T,
                                            config = {
                                                text = localize("$"),
                                                colour = G.C.WHITE,
                                                scale = 0.4,
                                                shadow = true,
                                            },
                                        },
                                        {
                                            n = G.UIT.T,
                                            config = {
                                                ref_table = card,
                                                ref_value = "sell_cost_label",
                                                colour = G.C.WHITE,
                                                scale = 0.55,
                                                shadow = true,
                                            },
                                        },
                                    },
                                },
                            },
                        },
                    },
                },
            },
        }
        return {
            n = G.UIT.ROOT,
            config = { padding = 0, colour = G.C.CLEAR },
            nodes = {
                {
                    n = G.UIT.C,
                    config = { padding = 0.1, align = "cm" },
                    nodes = {
                        { n = G.UIT.R, config = { align = "cm" }, nodes = { sell } }
                    },
                },
            },
        }
    end
    return abc
end

-- apple core logic
-- the rest of the suppress is done in lovely/appetizers.toml
local getchip = Card.get_chip_bonus
function Card:get_chip_bonus()
	local flags = {}
	local suppress
	SMODS.calculate_context({ bof_chips_check = true, other_card = self }, flags)
	for i, v in ipairs(flags or {}) do
		for kk, vv in pairs(v or {}) do
			suppress = suppress or (vv or {}).suppress
		end
	end
	if suppress then
		return 0
	end
	return getchip(self)
end

-- wooden deck effect
local original_back_apply_to_run = Back.apply_to_run
function Back:apply_to_run()
    original_back_apply_to_run(self)
    if self.effect.config.remove_aces then
        G.GAME.starting_params.no_aces = true
    end
    if self.effect.config.extra_cards then
        G.GAME.starting_params.extra_cards = G.GAME.starting_params.extra_cards or {}
        local extra_ranks = self.effect.config.extra_cards or { 2, 3, 4, 5 }
        local rank_key_map = { [2] = "2", [3] = "3", [4] = "4", [5] = "5" }
        for _, rank in ipairs(extra_ranks) do
            local rank_key = rank_key_map[rank]
            if rank_key then
                local standard_suits = { "H", "D", "C", "S" }
                for _, suit_key in ipairs(standard_suits) do
                    table.insert(G.GAME.starting_params.extra_cards, {
                        s = suit_key,
                        r = rank_key
                    })
                end
            end
        end
    end
end
local atpref = SMODS.add_to_pool
SMODS.add_to_pool = function(prototype_obj, args)
    if BOF.nc(G.GAME, "starting_params", "no_aces") then
        if BOF.nc(args, "initial_deck") and prototype_obj.key == "Ace" then
            return false
        end
    end
    local original_result = atpref(prototype_obj, args)
    return original_result
end

-- deck loc_vars() key overrides (e.g. Display Deck's evil_dih -> Spaghetti
-- Dih swap) only ever reach the description text, never the deck's actual
-- displayed name: Back:get_name()/.loc_name (read directly by several
-- vanilla/SMODS panels - the run-setup deck header, the pause-menu deck
-- readout, etc) is derived once from the deck's raw key and cached, and
-- Back:generate_UI only consults loc_vars() for the body text below it. Redo
-- that derivation ourselves everywhere vanilla assigns loc_name, so a key
-- override actually shows up in the name too
local function bof_refresh_back_loc_name(back)
    local center = BOF.nc(back, "effect", "center")
    if not center or not center.unlocked or type(center.loc_vars) ~= "function" then
        return
    end
    local res = center:loc_vars() or {}
    if res.key then
        back.loc_name = localize({ type = "name_text", set = "Back", key = res.key })
    end
end

local original_back_init = Back.init
function Back:init(selected_back)
    original_back_init(self, selected_back)
    bof_refresh_back_loc_name(self)
end

local original_back_change_to = Back.change_to
function Back:change_to(new_back)
    original_back_change_to(self, new_back)
    bof_refresh_back_loc_name(self)
end

local original_back_load = Back.load
function Back:load(backTable)
    original_back_load(self, backTable)
    bof_refresh_back_loc_name(self)
end

-- fossilized deck: re-check unlock whenever consumable slots change
-- scaly deck: unlock when legendary fish is discovered
local original_consumeable_emplace = CardArea.emplace
function CardArea:emplace(card, location, stay_flipped)
    local ret = original_consumeable_emplace(self, card, location, stay_flipped)
    if G.consumeables and self == G.consumeables then
        check_for_unlock({ type = "bof_consumable_held" })
        local center_key = BOF.nc(card, "config", "center", "key")
        if center_key and center_key:match("_l$") then
            check_for_unlock({ b_bof_scaly = true })
        end
        if BOF.nc(card, "ability", "set") == "Fish" then
            G.GAME.bof_payne_trigger = G.GAME.bof_payne_trigger or {}
            G.GAME.bof_payne_trigger.tarot = true
        end
    end
    return ret
end

-- wooden deck card sounds
local original_play_sound = play_sound
function play_sound(sound_code, per, vol)
    if BundlesOfFun.config.custom_sounds and BOF.nc(G.GAME, "selected_back", "effect", "center", "key") == "b_bof_wooden" then
        if sound_code == "card1" then
            sound_code = "bof_wooden_1"
        elseif sound_code == "paper1" then
            sound_code = "bof_wooden_2"
            vol = 0.1
        elseif sound_code == "cardSlide1" or sound_code == "cardSlide2" then
            sound_code = "bof_wooden_3"
        elseif sound_code == "cardFan2" then
            sound_code = "bof_wooden_4"
        end
    end
    return original_play_sound(sound_code, per, vol)
end

-- reset stuff on new run
local original_game_start_run = Game.start_run
local function bof_set_stock_blind_mults(mult_by_type)
    if type(mult_by_type) ~= "table" then
        return
    end
    local pools = {
        Small = G.P_BLINDS,
        Big = G.P_BLINDS,
        Boss = G.P_BLINDS,
        Teeny = G.P_TEENY_BLINDS,
        CEO = G.P_CEO_BLINDS
    }
    local all_pools = { G.P_BLINDS or {}, G.P_TEENY_BLINDS or {}, G.P_CEO_BLINDS or {} }
    for blind_type, blind_table in pairs(mult_by_type) do
        if type(blind_table) == "number" then
            for _, pool in ipairs(all_pools) do
                if type(pool[blind_type]) == "table" then
                    pool[blind_type].mult = blind_table
                end
            end
        else
            local pool = pools[blind_type]
            if pool and type(blind_table) == "table" then
                for key, mult in pairs(blind_table) do
                    if type(mult) == "number" and type(pool[key]) == "table" then
                        pool[key].mult = mult
                    end
                end
            end
        end
    end
end
local function bof_restore_stock_blind_mults(clear_tracking)
    local original_mults = BundlesOfFun.bof_stock_original_mult or BOF.nc(G.GAME, "bof_stock_original_mult")
    bof_set_stock_blind_mults(original_mults)
    if clear_tracking then
        BundlesOfFun.bof_stock_original_mult = nil
        if G.GAME then
            G.GAME.bof_stock_original_mult = nil
            G.GAME.bof_stock_modified_mult = nil
        end
    end
end
local original_game_delete_run = Game.delete_run
function Game:delete_run(...)
    BundlesOfFun.restore_blind_pool_multiplier("bof_tiny_small", "bl_small")
    BundlesOfFun.restore_blind_pool_multiplier("bof_air_small", "bl_small")
    BundlesOfFun.restore_blind_pool_multiplier("bof_air_big", "bl_big")
    bof_restore_stock_blind_mults(false)
    return original_game_delete_run(self, ...)
end
function Game:start_run(arg)
    arg = arg or {}
    if not arg.savetext then
        bof_restore_stock_blind_mults(true)
    else
        BundlesOfFun.bof_stock_original_mult = BOF.nc(arg, "savetext", "GAME", "bof_stock_original_mult")
        bof_set_stock_blind_mults(BOF.nc(arg, "savetext", "GAME", "bof_stock_modified_mult"))
    end
    G.GAME.bof_fish_extra_rounds = 0
    G.GAME.bof_fish_extra_consumable_slots = 0
    G.GAME.bof_scratch_off_shop_reroll_count = 0
    G.GAME.bof_vouchers_redeemed_this_ante = 0
    G.GAME.bof_current_ante = 1
    G.GAME.bof_hands_played_last_ante = 0
    G.GAME.bof_octopus_triggered = nil
    G.GAME.bof_tiny_active = nil
    G.GAME.bof_tiny_scaled_ante = nil
    G.GAME.bof_tiny_small = nil
    G.GAME.bof_particle_active = nil
    G.GAME.bof_air_active_ante = nil
    G.GAME.bof_air_small = nil
    G.GAME.bof_air_big = nil
    G.GAME.bof_air_ui_active = nil
    G.GAME.bof_air_sound_active = nil
    G.GAME.bof_water_edge_signature = nil
    G.GAME.bof_shrimp_booster_size_mod = 0
    G.GAME.bof_stress_locked_ante = nil
    G.GAME.bof_risk_joker = nil
    G.GAME.bof_frequent_suit = nil
    G.GAME.bof_terminal_debuffed_rank = nil
    G.GAME.bof_terminal_pending_rank = nil
    G.GAME.bof_resistance_active = nil
    G.GAME.bof_angle_base_chips = nil
    G.GAME.bof_angle_discarded_cards = nil
    G.GAME.bof_rerolled_showdown = nil
    G.GAME.bof_postman_play_order = nil
    G.GAME.perscribed_bosses = {}
    G.PROFILES[G.SETTINGS.profile].career_stats.bof_boosters_skipped = G.PROFILES[G.SETTINGS.profile].career_stats.bof_boosters_skipped or 0
    local result = original_game_start_run(self, arg)
    if arg.savetext and G.GAME and G.GAME.round_resets then
        if BOF.nc(G.GAME, "round_resets", "blind_choices", "Boss") == "bl_bof_air" then
            G.GAME.bof_air_active_ante = G.GAME.round_resets.ante
        end
        BundlesOfFun.sync_air_blind_pool(BundlesOfFun.air_active())
        G.GAME.bof_air_ui_active = nil
    end
    return result
end

-- reset octopus tracking at start of each round
local original_game_start_round = Game.start_round
function Game:start_round()
    G.GAME.bof_octopus_claimed_fish = nil
    G.GAME.bof_octopus_triggered = nil
    G.GAME.bof_postman_play_order = nil
    return original_game_start_round and original_game_start_round(self)
end

-- booster pack function for fried shrimp so that it DOESN'T add to loc_vars
function BundlesOfFun.booster_pack_size(extra, include_shrimp)
    local size = (extra or 1) + (BOF.nc(G.GAME, "modifiers", "booster_size_mod") or 0)
    if include_shrimp ~= false then
        size = size + (BOF.nc(G.GAME, "bof_shrimp_booster_size_mod") or 0)
    end
    return math.max(1, size)
end

-- booster pack loc_vars update with pianoman
local original_booster_loc_vars = SMODS.Booster.loc_vars
function SMODS.Booster.loc_vars(self, info_queue, card)
    local result = original_booster_loc_vars(self, info_queue, card)
    if not result or not result.vars or not card or not card.ability then
        return result
    end
    local size = BundlesOfFun.booster_pack_size(card.ability.extra or BOF.nc(self, "config", "extra"), false)
    local choose = (card.ability.choose or BOF.nc(self, "config", "choose") or 1) + (BOF.nc(G.GAME, "modifiers", "booster_choice_mod") or 0)
    local options = BOF.nc(G.GAME, "jest_change_booster_options")
    local pianoman_applies = BOF.nc(G.GAME, "bof_pianoman_unlimited_boosters") and not (options and (options.trigger or options.pack_choices == "unlimited"))
    result.vars[2] = size
    result.vars[1] = pianoman_applies and size or math.min(choose, size)
    return result
end

function BundlesOfFun.air_active()
    local ante = BOF.nc(G.GAME, "round_resets", "ante")
    local active_ante = BOF.nc(G.GAME, "bof_air_active_ante")
    if active_ante ~= nil then return active_ante == ante end
    return BOF.nc(G.GAME, "round_resets", "blind_choices", "Boss") == "bl_bof_air"
end

function BundlesOfFun.activate_blind_pool_multiplier(blind_key, multiplier, tracking_key)
    local blind = BOF.nc(G.P_BLINDS, blind_key)
    if type(BOF.nc(blind, "mult")) ~= "number" then return false end
    local original_mult = G.GAME[tracking_key]
    if type(original_mult) == "number" then
        if blind.mult == original_mult then
            blind.mult = original_mult * multiplier
            return true
        end
        return false
    end
    G.GAME[tracking_key] = blind.mult
    blind.mult = blind.mult * multiplier
    return true
end

function BundlesOfFun.restore_blind_pool_multiplier(tracking_key, blind_key)
    if not (G.GAME and G.P_BLINDS and G.P_BLINDS[blind_key]) then return end
    if type(G.GAME[tracking_key]) == "number" then
        G.P_BLINDS[blind_key].mult = G.GAME[tracking_key]
    end
    G.GAME[tracking_key] = nil
end

function BundlesOfFun.sync_air_blind_pool(active)
    if active then
        BundlesOfFun.activate_blind_pool_multiplier("bl_small", 2, "bof_air_small")
        BundlesOfFun.activate_blind_pool_multiplier("bl_big", 2, "bof_air_big")
    else
        BundlesOfFun.restore_blind_pool_multiplier("bof_air_small", "bl_small")
        BundlesOfFun.restore_blind_pool_multiplier("bof_air_big", "bl_big")
    end
end

function BundlesOfFun.sync_live_blind_requirement(blind)
    if not (G.GAME and G.GAME.round_resets and blind) then return end
    local key = BOF.nc(blind, "key")
    local pool_mult = nil
    if key == "bl_small" then
        pool_mult = BOF.nc(G.P_BLINDS, "bl_small", "mult")
    elseif key == "bl_big" then
        pool_mult = BOF.nc(G.P_BLINDS, "bl_big", "mult")
    end
    if type(pool_mult) ~= "number" then return end

    local base = get_blind_amount(G.GAME.round_resets.ante)
        * (G.GAME.starting_params and G.GAME.starting_params.ante_scaling or 1)
    if type(base) ~= "number" then return end

    G.GAME.blind.chips = math.floor(base * pool_mult)
    G.GAME.blind.mult = pool_mult
    G.GAME.blind.chip_text = number_format(G.GAME.blind.chips)
end

function BundlesOfFun.refresh_air_blinds(boss_key)
    if boss_key ~= nil then
        local active = boss_key == "bl_bof_air"
        G.GAME.bof_air_active_ante = active and G.GAME.round_resets.ante or false
    end
    local active = BundlesOfFun.air_active()
    local was_active = G.GAME.bof_air_ui_active
    if was_active == nil then was_active = false end
    G.GAME.bof_air_ui_active = active
    BundlesOfFun.sync_air_blind_pool(active)
    if was_active ~= active then
        if active then
            if not G.GAME.bof_air_sound_active then
                G.GAME.bof_air_sound_active = true
                play_sound("cancel")
            end
        else
            play_sound("cancel")
            G.GAME.bof_air_sound_active = nil
        end
    end
    if G.STATE ~= G.STATES.BLIND_SELECT or not G.blind_select_opts or was_active == active then return false end

    for _, blind_choice in ipairs({ "Small", "Big" }) do
        local key = string.lower(blind_choice)
        local current = G.blind_select_opts[key]
        if current and current.parent then
            local parent = current.parent
            local offset_y = BOF.nc(current, "alignment", "offset", "y") or 0
            current:remove()
            G.blind_select_opts[key] = UIBox {
                T = { parent.T.x, 0, 0, 0 },
                definition = {
                    n = G.UIT.ROOT,
                    config = { align = "cm", colour = G.C.CLEAR },
                    nodes = { UIBox_dyn_container({ create_UIBox_blind_choice(blind_choice) }, false, get_blind_main_colour(blind_choice)) }
                },
                config = { align = "bmi", offset = { x = 0, y = G.ROOM.T.y + 9 }, major = parent, xy_bond = "Weak" }
            }
            parent.config.object = G.blind_select_opts[key]
            parent.config.object:recalculate()
            G.blind_select_opts[key].parent = parent
            G.blind_select_opts[key].alignment.offset.y = offset_y
            local score = G.blind_select_opts[key]:get_UIE_by_ID("blind_score")
            if score then score:juice_up() end
        end
    end
    return true
end

local original_game_update_air_blinds = Game.update
function Game:update(dt)
    original_game_update_air_blinds(self, dt)
    if G.GAME and G.STATE == G.STATES.BLIND_SELECT and G.blind_select_opts then
        BundlesOfFun.refresh_air_blinds()
    end
end

-- tiny: the blind-select screen preview (used by the lovely/enemies.toml
-- patch to functions/UI_definitions.lua) computes its own chip amount
-- independently of Blind:set_blind, so it needs the same multiplier applied
-- here to match what the fight will actually require. bof_tiny_active only
-- covers the "about to be faced" case - it gets cleared the moment the Small
-- Blind is actually set, so re-viewing an already-Defeated Small Blind for
-- this same ante (e.g. via the Run Info panel) also needs to check
-- bof_tiny_scaled_ante, which remembers which ante got scaled and isn't
-- cleared until the next run.
function BundlesOfFun.blind_amount_preview(blind_choice, amount)
    if blind_choice == 'Small'
        and (G.GAME.bof_tiny_active or G.GAME.bof_tiny_scaled_ante == G.GAME.round_resets.ante)
        and G.GAME.bof_tiny_small == nil then
        amount = math.floor(amount * 1.5)
    end
    if BundlesOfFun.air_active()
        and (blind_choice == 'Small' or blind_choice == 'Big')
        and ((blind_choice == 'Small' and G.GAME.bof_air_small == nil)
            or (blind_choice == 'Big' and G.GAME.bof_air_big == nil)) then
        amount = math.floor(amount * 2)
    end
    return amount
end

-- tiny: Small Blind next Ante is 1.5x as large (applied when it is faced)
-- particle: flag cleared once the next Ante's boss is reached
-- stress: voucher lock applies to every shop through the whole next Ante
--   (Small, Big, and its Boss), not just the first one - see the
--   bof_stress_locked_ante comment near where it's set, in stress.lua
function BundlesOfFun.get_frequent_suit()
    if not G.playing_cards or #G.playing_cards == 0 then
        return "Spades"
    end
    local suit_counts = {}
    for _, card in ipairs(G.playing_cards) do
        local suit = card.base.suit
        suit_counts[suit] = (suit_counts[suit] or 0) + 1
    end
    local most_common, most_count = "Spades", suit_counts["Spades"] or 0
    for suit, count in pairs(suit_counts) do
        if count > most_count then
            most_common, most_count = suit, count
        end
    end
    return most_common
end

local original_blind_set_blind = Blind.set_blind
function Blind:set_blind(blind, reset, silent)
    if not reset and BOF.nc(blind, "key") == "bl_bof_frequent" then
        G.GAME.bof_frequent_suit = BundlesOfFun.get_frequent_suit()
    end
    if not reset and G.GAME then
        BundlesOfFun.sync_air_blind_pool(BundlesOfFun.air_active())
    end
    local ret = original_blind_set_blind(self, blind, reset, silent)
    if not reset and BOF.nc(blind, "key") then
        if blind.key == "bl_small"
            and (G.GAME.bof_tiny_active or BundlesOfFun.air_active()) then
            BundlesOfFun.sync_live_blind_requirement(blind)
        elseif blind.key == "bl_big" and BundlesOfFun.air_active() then
            BundlesOfFun.sync_live_blind_requirement(blind)
        end
        if blind.key == "bl_small" and G.GAME.bof_tiny_active then
            G.GAME.bof_tiny_scaled_ante = G.GAME.round_resets.ante
            G.GAME.bof_tiny_active = nil
        end
        if blind.boss then
            BundlesOfFun.restore_blind_pool_multiplier("bof_tiny_small", "bl_small")
        end
        if blind.boss and G.GAME.bof_particle_active then
            G.GAME.bof_particle_active = nil
        end
        if blind.boss and G.GAME.bof_stress_locked_ante and G.GAME.round_resets.ante > G.GAME.bof_stress_locked_ante then
            G.GAME.bof_stress_locked_ante = nil
        end
    end
    return ret
end

-- muddy joker: track hands played last ante
local original_ease_ante = ease_ante
function ease_ante(mod)
    local current_ante = G.GAME.round_resets.ante or 1
    local new_ante = current_ante + mod
    if new_ante ~= current_ante then
        G.GAME.bof_hands_played_last_ante = G.GAME.bof_hands_played_this_ante or 0
        G.GAME.bof_hands_played_this_ante = 0
        G.GAME.bof_current_ante = current_ante
        local muddy_cards = SMODS.find_card("j_bof_muddy")
        if muddy_cards then
            for _, muddy in ipairs(muddy_cards) do
                if muddy.ability and muddy.ability.extra then
                    muddy.ability.extra.hands = G.GAME.bof_hands_played_last_ante or 0
                end
            end
        end
    end
    return original_ease_ante(mod)
end

-- stress: no voucher restocks anywhere in the locked Ante (Voucher Tags still
-- call with _from_tag). The lock is scoped by ante number rather than a plain
-- boolean so it naturally stays active across the Small Blind shop, the Big
-- Blind shop, AND the Boss's shop of that same Ante, only lifting once we've
-- actually moved into the ante after that (see Blind:set_blind above).
function BundlesOfFun.stress_locked()
    return G.GAME and G.GAME.bof_stress_locked_ante and G.GAME.round_resets
        and G.GAME.round_resets.ante == G.GAME.bof_stress_locked_ante
end

local original_get_next_voucher_key = get_next_voucher_key
function get_next_voucher_key(_from_tag)
    if not _from_tag and BundlesOfFun.stress_locked() then
        return nil
    end
    return original_get_next_voucher_key(_from_tag)
end

-- stress: blocks the shop card, not SMODS.get_next_vouchers/current_round.voucher
-- itself - vanilla Card:redeem() unconditionally indexes current_round.voucher[1]
-- for Voucher Tag purchases, so leaving that empty would crash the tag purchase.
-- Voucher Tags create their card directly (not via add_voucher_to_shop) anyway,
-- so they're unaffected by this block either way.
local original_add_voucher_to_shop = SMODS.add_voucher_to_shop
function SMODS.add_voucher_to_shop(key, dont_save)
    if BundlesOfFun.stress_locked() then
        return
    end
    return original_add_voucher_to_shop(key, dont_save)
end

-- resistance: no payout from the blind, hands, interest, or discards at end of round,
-- joker bonuses are untouched. Flag is set by resistance.lua's calculate() on
-- context.end_of_round (which fires before the payout screen). money_per_discard
-- is what actually gates the discard bonus row (there's no no_extra_discard_money
-- the way hands has no_extra_hand_money), so it's cleared instead of flagged off.
-- no_interest short-circuits vanilla's whole interest block (row, dollars, AND
-- the interest-cap-streak stat), so nothing partial leaks through.
local original_evaluate_round = G.FUNCS.evaluate_round
G.FUNCS.evaluate_round = function()
    if G.GAME and G.GAME.bof_resistance_active then
        local original_blind_dollars = G.GAME.blind.dollars
        local original_no_extra_hand_money = G.GAME.modifiers.no_extra_hand_money
        local original_money_per_discard = G.GAME.modifiers.money_per_discard
        local original_no_interest = G.GAME.modifiers.no_interest
        G.GAME.blind.dollars = 0
        G.GAME.modifiers.no_extra_hand_money = true
        G.GAME.modifiers.money_per_discard = nil
        G.GAME.modifiers.no_interest = true
        original_evaluate_round()
        G.GAME.blind.dollars = original_blind_dollars
        G.GAME.modifiers.no_extra_hand_money = original_no_extra_hand_money
        G.GAME.modifiers.money_per_discard = original_money_per_discard
        G.GAME.modifiers.no_interest = original_no_interest
        G.GAME.bof_resistance_active = nil
        return
    end
    local has_doctor = false
    if G.jokers and G.jokers.cards then
        for _, joker in ipairs(G.jokers.cards) do
            if joker.config.center.key == "j_bof_doctor" then
                has_doctor = true
                break
            end
        end
    end
    if has_doctor then
        local original_no_extra_hand_money = G.GAME.modifiers.no_extra_hand_money
        G.GAME.modifiers.no_extra_hand_money = true
        original_evaluate_round()
        G.GAME.modifiers.no_extra_hand_money = original_no_extra_hand_money
        return
    end
    return original_evaluate_round()
end

-- dense: clears the bof_dense_marked flag from every card in G.play/G.hand/
-- G.discard/G.deck (wherever a marked card from a previous hand might now
-- be), un-debuffing it via SMODS.recalc_debuff on the way. Deliberately does
-- NOT track "the current target" via a card reference in G.GAME (see
-- items/enemies/dense.lua for why); shared with dense.lua's
-- blind_defeated/blind_disabled cleanup.
function BundlesOfFun.dense_clear_marks()
    for _, area in ipairs({ G.deck, G.hand, G.play, G.discard }) do
        if BOF.nc(area, "cards") then
            for _, card in ipairs(area.cards) do
                if card.ability and card.ability.bof_dense_marked then
                    card.ability.bof_dense_marked = nil
                    SMODS.recalc_debuff(card)
                end
            end
        end
    end
end

-- random & dense: both need G.play.cards to already contain the full played
-- hand. context.press_play fires as soon as Blind:press_play() is called, but
-- that happens synchronously right after queuing the (delayed/animated)
-- draw_card events that move cards from G.hand to G.play - those haven't
-- resolved yet, so G.play.cards can still be empty or partial at that point.
-- G.FUNCS.evaluate_play is the first point after that where G.play.cards is
-- guaranteed to be the complete, final played hand, so both blinds hook it
-- here instead of using their own calculate() for this part.
local original_evaluate_play = G.FUNCS.evaluate_play
G.FUNCS.evaluate_play = function(e)
    local blind_center = BOF.nc(G.GAME, "blind", "config", "blind")
    if blind_center and not G.GAME.blind.disabled then
        if blind_center.key == "bl_bof_random" and #G.play.cards > 0 then
            -- this event-chain thing is super scuffed but needed since calculation has to wait until the animated shuffle finishes or it records the pre-shuffle order
            local played_cards = {}
            for _, card in ipairs(G.play.cards) do
                played_cards[#played_cards + 1] = card
            end
            local shuffle_events = {
                {
                    trigger = "immediate",
                    func = function()
                        for _, card in ipairs(played_cards) do card:flip() end
                        return true
                    end
                },
                {
                    trigger = "after",
                    delay = 0.2,
                    func = function()
                        G.play:shuffle("bof_random")
                        play_sound("cardSlide1", 0.85)
                        return true
                    end
                },
                {
                    trigger = "after",
                    delay = 0.15,
                    func = function()
                        G.play:shuffle("bof_random")
                        play_sound("cardSlide1", 1.15)
                        return true
                    end
                },
                {
                    trigger = "after",
                    delay = 0.15,
                    func = function()
                        G.play:shuffle("bof_random")
                        play_sound("cardSlide1", 1)
                        return true
                    end
                },
                {
                    trigger = "after",
                    delay = 0.5,
                    func = function() return true end
                },
                {
                    trigger = "immediate",
                    func = function()
                        for _, card in ipairs(played_cards) do card:flip() end
                        return true
                    end
                },
                {
                    trigger = "immediate",
                    func = function()
                        original_evaluate_play(e)
                        return true
                    end
                }
            }
            for i = #shuffle_events, 1, -1 do
                G.E_MANAGER:add_event(Event(shuffle_events[i]), "base", true)
            end
            return
        elseif blind_center.key == "bl_bof_dense" then
            BundlesOfFun.dense_clear_marks()
            local _, _, _, scoring_hand = G.FUNCS.get_poker_hand_info(G.play.cards)
            local target = nil
            for _, card in ipairs(G.play.cards) do
                if SMODS.in_scoring(card, scoring_hand) then
                    target = card
                    break
                end
            end
            if target then
                target.ability.bof_dense_marked = true
                SMODS.recalc_debuff(target)
                target:juice_up()
                G.GAME.blind:wiggle()
            end
        end
    end
    return original_evaluate_play(e)
end

-- decay: cards can be dragged but snap back to original pos
local original_set_ranks = CardArea.set_ranks
function CardArea:set_ranks()
    original_set_ranks(self)
    if self == G.hand and BOF.nc(G.GAME, "blind", "config", "blind", "key") == "bl_bof_decay" and not G.GAME.blind.disabled then
        for i, card in ipairs(self.cards) do
            card.states.drag.can = true
            card.bof_decay_index = i
        end
    elseif self == G.hand then
        for _, card in ipairs(self.cards) do
            card.bof_decay_index = nil
        end
    end
end
-- decay: preserve card order by sorting by saved index instead of visual pos
local original_align_cards = CardArea.align_cards
function CardArea:align_cards(...)
    local is_decay = self == G.hand and BOF.nc(G.GAME, "blind", "config", "blind", "key") == "bl_bof_decay" and not G.GAME.blind.disabled
    if is_decay then
        local next_index = 0
        for _, card in ipairs(self.cards) do
            next_index = math.max(next_index, card.bof_decay_index or 0)
        end
        for _, card in ipairs(self.cards) do
            if not card.bof_decay_index then
                next_index = next_index + 1
                card.bof_decay_index = next_index
            end
            card.states.drag.can = true
        end
    end
    local result = original_align_cards(self, ...)
    if is_decay then
        table.sort(self.cards, function (a, b) return a.bof_decay_index < b.bof_decay_index end)
    end
    return result
end
-- decay: force unsorted hand
local original_cardarea_sort = CardArea.sort
function CardArea:sort(mod)
    local is_decay = self == G.hand and BOF.nc(G.GAME, "blind", "config", "blind", "key") == "bl_bof_decay" and not G.GAME.blind.disabled
    if is_decay then
        if not G.GAME.bof_decay_saved_sort then
            G.GAME.bof_decay_saved_sort = G.hand.config.sort
        end
        mod = "off"
    elseif G.GAME.bof_decay_saved_sort and self == G.hand then
        G.hand.config.sort = G.GAME.bof_decay_saved_sort
        G.GAME.bof_decay_saved_sort = nil
    end
    return original_cardarea_sort(self, mod)
end
-- decay: disable sort buttons
local original_sort_hand_value = G.FUNCS.sort_hand_value
function G.FUNCS.sort_hand_value(e)
    if BOF.nc(G.GAME, "blind", "config", "blind", "key") == "bl_bof_decay" and not G.GAME.blind.disabled then return end
    return original_sort_hand_value(e)
end
local original_sort_hand_suit = G.FUNCS.sort_hand_suit
function G.FUNCS.sort_hand_suit(e)
    if BOF.nc(G.GAME, "blind", "config", "blind", "key") == "bl_bof_decay" and not G.GAME.blind.disabled then return end
    return original_sort_hand_suit(e)
end

-- track voucher redeems for lottery ticket unlock
local original_card_redeem = Card.redeem
function Card:redeem()
    if self.ability.set == "Voucher" then
        local current_ante = G.GAME.round_resets.ante or 1
        if current_ante ~= G.GAME.bof_current_ante then
            G.GAME.bof_vouchers_redeemed_this_ante = 0
            G.GAME.bof_current_ante = current_ante
        end
        G.GAME.bof_vouchers_redeemed_this_ante = (G.GAME.bof_vouchers_redeemed_this_ante or 0) + 1
        check_for_unlock({ bof_vouchers_redeemed_this_ante = G.GAME.bof_vouchers_redeemed_this_ante })
    end
    return original_card_redeem(self)
end

-- track booster skips for shoplifting unlock
local original_skip_booster = G.FUNCS.skip_booster
function G.FUNCS.skip_booster(e)
    inc_career_stat("bof_boosters_skipped", 1)
    return original_skip_booster(e)
end

-- retro deck logic
-- tiny/particle/air blinds can make upcoming blinds unskippable
-- the skip button UI consults these to hide the skip button (and reward) for
-- blinds that cannot be skipped
function BundlesOfFun.blind_skip_locked(blind_choice)
    if not G.GAME then return false end
    local normalized_choice = tostring(blind_choice)
    if normalized_choice == "small" then normalized_choice = "Small" end
    if normalized_choice == "big" then normalized_choice = "Big" end
    if G.GAME.bof_tiny_active and normalized_choice == 'Small' then return true end
    if G.GAME.bof_particle_active and (normalized_choice == 'Small' or normalized_choice == 'Big') then return true end
    if BundlesOfFun.air_active() and (normalized_choice == 'Small' or normalized_choice == 'Big') then return true end
    return false
end

-- when locked, the ENTIRE tag UI (icon, "or" text, and this button) is
-- hidden by the create_UIBox_blind_tag hook below, so this function only ever
-- needs to handle the two vanilla cases (skippable / run_info review screen).
function BundlesOfFun.blind_skip_ui(blind_choice, run_info, _tag)
    if not run_info then
        return { n = G.UIT.C, config = { align = "cm", colour = G.C.UI.BACKGROUND_INACTIVE, minh = 0.6, minw = 2, maxw = 2, padding = 0.07, r = 0.1, shadow = true, hover = true, one_press = true, button = 'skip_blind', func = 'hover_tag_proxy', ref_table = _tag }, nodes = {
            { n = G.UIT.T, config = { text = localize('b_skip_blind'), scale = 0.4, colour = G.C.UI.TEXT_INACTIVE } }
        } }
    else
        return { n = G.UIT.C, config = { align = "cm", padding = 0.1, emboss = 0.05, colour = mix_colours(G.C.BLUE, G.C.BLACK, 0.4), r = 0.1, maxw = 2 }, nodes = {
            { n = G.UIT.T, config = { text = localize('b_skip_reward'), scale = 0.35, colour = G.C.WHITE } },
        } }
    end
end

-- tiny/particle/air: hide the whole tag/skip UI block (icon + "or" text + skip
-- button, or on the Run Info panel, the read-only reward-preview box vanilla
-- shows instead) for blind choices that cannot be skipped. On the live
-- blind-select screen this also sidesteps the vanilla button-handler code
-- that expects that UI block to exist when a tag is present; on Run Info,
-- it stops the reward preview from implying a skip that was never possible.
local original_create_UIBox_blind_tag = create_UIBox_blind_tag
function create_UIBox_blind_tag(blind_choice, run_info)
    if BundlesOfFun.blind_skip_locked(blind_choice) then
        return nil
    end
    return original_create_UIBox_blind_tag(blind_choice, run_info)
end

local original_skip_blind = G.FUNCS.skip_blind
G.FUNCS.skip_blind = function(e)
    local blind_on_deck = BOF.nc(G.GAME, "blind_on_deck")
    local normalized_blind = tostring(blind_on_deck)
    if normalized_blind == "small" then normalized_blind = "Small" end
    if normalized_blind == "big" then normalized_blind = "Big" end
    if
        (G.GAME.bof_tiny_active and normalized_blind == "Small") or
        (G.GAME.bof_particle_active and (normalized_blind == "Small" or normalized_blind == "Big")) or
        (BundlesOfFun.air_active() and (normalized_blind == "Small" or normalized_blind == "Big"))
    then return end
    original_skip_blind(e)
    local back = BOF.nc(G.GAME, "selected_back")
    if BOF.nc(back, "effect", "center", "key") == "b_bof_retro" then
        local amount = BOF.nc(back, "effect", "center", "config", "extra", "hands") or 4
        G.E_MANAGER:add_event(Event({
            trigger = "immediate",
            func = function()
                local pool = {}
                for hand_name, hand_data in pairs(G.GAME.hands) do
                    if hand_data.visible then pool[#pool + 1] = hand_name end
                end
                local picks = math.min(amount, #pool)
                for _ = 1, picks do
                    local idx = pseudorandom(pseudoseed("b_bof_retro"), 1, #pool)
                    local hand = table.remove(pool, idx)
                    level_up_hand(G.deck.cards[1] or G.deck, hand, nil, 1)
                end
                return true
            end
        }))
    end
end

-- hotboxer: rightmost shop slot is always tarot
-- pianoman: force common jokers in shop and booster packs
local create_card_ref = create_card
function create_card(_type, area, legendary, _rarity, skip_materialize, soulable, forced_key, key_append)
    if next(SMODS.find_card("j_bof_hotboxer")) and BOF.nc(G.shop_jokers, "cards") and area == G.shop_jokers and _type ~= "Tarot" then
        if (#G.shop_jokers.cards + 1) == G.GAME.shop.joker_max then
            return create_card_ref("Tarot", area, legendary, _rarity, skip_materialize, soulable, forced_key, key_append)
        end
    end
    if
        G.GAME.bof_pianoman_common_only and
        (area == G.shop_jokers or area == G.pack_cards) and
        (forced_key and G.P_CENTERS[forced_key] and G.P_CENTERS[forced_key].set == "Joker")
    then
        _type = "Joker"
        legendary = nil
        _rarity = 0.7
        forced_key = nil
    end
    return create_card_ref(_type, area, legendary, _rarity, skip_materialize, soulable, forced_key, key_append)
end

-- ice bucket and buried treasure logic
local function bof_apply_fish_voucher_state(card)
    if not card or not card.ability or card.ability.set ~= "Fish" then
        return
    end
    if type(card.ability.extra) ~= "table" then
        card.ability.extra = {}
    end
    local extra_rounds = BOF.nc(G.GAME, "bof_fish_extra_rounds") or 0
    local extra_slots = BOF.nc(G.GAME, "bof_fish_extra_consumable_slots") or 0
    local applied_rounds = card.ability.bof_fish_extra_rounds_applied or 0
    local applied_slots = card.ability.bof_fish_extra_slots_applied or 0
    local round_delta = extra_rounds - applied_rounds
    local slot_delta = extra_slots - applied_slots
    if round_delta ~= 0 and card.ability.extra.rounds_remaining then
        card.ability.extra.rounds_remaining = card.ability.extra.rounds_remaining + round_delta
    end
    if slot_delta ~= 0 then
        card.ability.card_limit = (card.ability.card_limit or 0) + slot_delta
    end
    card.ability.bof_fish_extra_rounds_applied = extra_rounds
    card.ability.bof_fish_extra_slots_applied = extra_slots
end
BundlesOfFun.apply_fish_voucher_state = bof_apply_fish_voucher_state
local original_card_set_ability = Card.set_ability
function Card:set_ability(center, initial, delay_sprites)
    original_card_set_ability(self, center, initial, delay_sprites)
    bof_apply_fish_voucher_state(self)
end

local original_card_remove_from_deck = Card.remove_from_deck
function Card:remove_from_deck(from_debuff)
    original_card_remove_from_deck(self, from_debuff)
    if BundlesOfFun.remove_eureka_booster then
        BundlesOfFun.remove_eureka_booster(self.ID)
    end
end

-- continuation of hotboxer
local original_smods_create_card = SMODS.create_card
function SMODS.create_card(t)
    if next(SMODS.find_card("j_bof_hotboxer")) and BOF.nc(G.shop_jokers, "cards") and t.area == G.shop_jokers and t.set ~= "Tarot" then
        if (#G.shop_jokers.cards + 1) == G.GAME.shop.joker_max then
            t.set = "Tarot"
            t.key = nil
        end
    end
    if
        G.GAME.bof_pianoman_common_only and
        t and
        t.area and
        (t.area == G.shop_jokers or t.area == G.pack_cards) and
        (t.set == "Joker" or (t.key and BOF.nc(G.P_CENTERS, t.key, "set") == "Joker"))
    then
        t.set = "Joker"
        t.legendary = nil
        t.rarity = 0.7
        t.key = nil
    end
    local card = original_smods_create_card(t)
    bof_apply_fish_voucher_state(card)
    return card
end

-- card creation for fish-related booster packs
function BundlesOfFun.create_fish_pack_card(fish_set, key_append, pack_card_index)
    if pack_card_index then
        key_append = key_append .. "_" .. pack_card_index
    end
    local legendary_fish, legendary_key = {}
    local fish_pool = BOF.nc(G.P_CENTER_POOLS, "fish_l") or {}
    for _, fish_center in ipairs(fish_pool) do
        if SMODS.add_to_pool(fish_center) and not (G.GAME.used_jokers[fish_center.key] and not SMODS.showman(fish_center.key) and not fish_center.can_repeat_soul) then
            legendary_fish[#legendary_fish + 1] = fish_center
        end
    end
    if #legendary_fish > 0 then
        if pseudorandom(pseudoseed("bof_fish_soul_" .. key_append)) < 0.003 then
            legendary_key = legendary_fish[math.ceil(pseudorandom(pseudoseed("bof_fish_pick_" .. key_append)) * #legendary_fish)].key
        end
    end
    return {
        set = fish_set,
        key = legendary_key,
        skip_materialize = true,
        area = G.pack_cards,
        soulable = true,
        key_append = key_append
    }
end

local add_to_deck_ref = Card.add_to_deck
function Card:add_to_deck(from_debuff)
    local center = BOF.nc(self.config, "center")
    if not from_debuff and G.GAME and center and center.set == "Fish" and center.unlocked == false then
        unlock_card(center)
    end
    return add_to_deck_ref(self, from_debuff)
end

-- gnocchi logic
local original_card_sell_card = Card.sell_card
function Card:sell_card(...)
    local active_gnocchi = {}
    local exhausted_gnocchi = {}
    if BOF.nc(self, "ability", "set") == "Joker" and BOF.nc(G.jokers, "cards") then
        for _, joker in ipairs(G.jokers.cards) do
            local remaining_sales = BOF.nc(joker, "ability", "extra", "sells")
            if BOF.nc(joker, "config", "center", "key") == "j_bof_gnocchi" and not joker.debuff and remaining_sales and remaining_sales > 0 then
                active_gnocchi[#active_gnocchi + 1] = joker
            end
        end
    end
    if #active_gnocchi > 0 then
        local sale_multiplier = active_gnocchi[1].ability.extra.multiplier or 3
        for _, gnocchi in ipairs(active_gnocchi) do
            gnocchi.ability.extra.sells = gnocchi.ability.extra.sells - 1
            SMODS.calculate_effect({ message = localize("k_bof_thrice_ex"), colour = G.C.MONEY }, gnocchi)
            if gnocchi.ability.extra.sells <= 0 and gnocchi ~= self then
                exhausted_gnocchi[#exhausted_gnocchi + 1] = gnocchi
            end
        end
        self.sell_cost = self.sell_cost * sale_multiplier
    end
    local result = original_card_sell_card(self, ...)
    if #exhausted_gnocchi > 0 then
        SMODS.destroy_cards(exhausted_gnocchi, { pinch_anim = true })
        for _, gnocchi in ipairs(exhausted_gnocchi) do
            SMODS.calculate_effect({ message = localize("k_eaten_ex") }, gnocchi)
        end
    end
    return result
end

-- eraser: prevent seal from triggering when marked for removal
local old_calculate_seal = Card.calculate_seal
function Card:calculate_seal(context, ...)
    if self.ability.bof_delay_seal_removal then
        return nil
    end
    return old_calculate_seal(self, context, ...)
end

-- dominant: seals have no effect - Red retrigger, Gold $3, Purple
-- tarot-on-discard, Blue end-of-round planet, all suppressed by hiding self.seal
-- for the one vanilla call that reads it, then putting it back (touching the
-- real field would desync the sprite/save state)
local function bof_dominant_active()
    local blind = BOF.nc(G.GAME, "blind")
    return blind and not blind.disabled and BOF.nc(blind, "config", "blind", "key") == "bl_bof_dominant"
end
local dominant_calculate_seal = Card.calculate_seal
function Card:calculate_seal(context, ...)
    if bof_dominant_active() and self.seal then
        local seal = self.seal
        self.seal = nil
        local a, b = dominant_calculate_seal(self, context, ...)
        self.seal = seal
        return a, b
    end
    return dominant_calculate_seal(self, context, ...)
end
local dominant_get_p_dollars = Card.get_p_dollars
function Card:get_p_dollars()
    if bof_dominant_active() and self.seal then
        local seal = self.seal
        self.seal = nil
        local ret = dominant_get_p_dollars(self)
        self.seal = seal
        return ret
    end
    return dominant_get_p_dollars(self)
end
local dominant_get_end_of_round_effect = Card.get_end_of_round_effect
function Card:get_end_of_round_effect(context)
    if bof_dominant_active() and self.seal then
        local seal = self.seal
        self.seal = nil
        local ret = dominant_get_end_of_round_effect(self, context)
        self.seal = seal
        return ret
    end
    return dominant_get_end_of_round_effect(self, context)
end

-- director condition logic
local oldsmodscalculaterepetitions = SMODS.calculate_repetitions
SMODS.calculate_repetitions = function(card, context, reps)
    card.bof_retriggered = nil
    local g = oldsmodscalculaterepetitions(card, context, reps)
    if #(g or reps) >= 2 then
        card.bof_retriggered = true
    end
    return g
end

-- illegal wares: triple negative edition weight
local negative_weight_ref = G.P_CENTERS.e_negative.get_weight
SMODS.Edition:take_ownership("e_negative", {
    get_weight = function(self, weight, object_type)
        local base_weight = negative_weight_ref and negative_weight_ref(self, weight, object_type) or self.weight
        if G.GAME.used_vouchers["v_bof_illegal_wares"] then
            return base_weight * 3
        end
        return base_weight
    end
}, true)

-- make it so that perkeo can't copy legendary fish
local legendary_fish_keys = {
    "c_bof_bass_l",
    "c_bof_betta_l",
    "c_bof_gold_l",
    "c_bof_trout_l",
    "c_bof_koi_l",
    "c_bof_clown_l",
    "c_bof_blob_l",
    "c_bof_octopus_l",
}
SMODS.Joker:take_ownership("perkeo", {
    name = "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
    -- did i genuinely just get rick rolled by a take_ownership call for perkeo
    -- yes, yes you did
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = { key = "e_negative_consumable", set = "Edition", config = { extra = 1 } }
        local main_end = {}
        if BOF.nc(G.consumeables, "cards") then
            for _, consumable in ipairs(G.consumeables.cards) do
                local center_key = BOF.nc(consumable, "config", "center", "key")
                if center_key then
                    for _, legendary_key in ipairs(legendary_fish_keys) do
                        if center_key == legendary_key then
                            localize{ type = "other", key = "k_bof_perkeo_legendary", nodes = main_end }
                            break
                        end
                    end
                    if main_end then break end
                end
            end
        end
        return { vars = { card.ability.extra }, main_end = main_end[1] }
    end,
    calculate = function(self, card, context)
        if context.ending_shop then
            local eligibleConsumables = {}
            for k, v in pairs(G.consumeables.cards) do
                if v.ability.consumeable and not SMODS.in_scoring(v.config.center.key, legendary_fish_keys) then
                    table.insert(eligibleConsumables, v)
                end
            end
            if #eligibleConsumables > 0 then
                G.E_MANAGER:add_event(Event({
                    func = function()
                        local card = copy_card(pseudorandom_element(eligibleConsumables, pseudoseed("perkeo")), nil)
                        card:set_edition({ negative = true }, true)
                        card:add_to_deck()
                        G.consumeables:emplace(card)
                        return true
                    end
                }))
                -- on the twelfth day of christmas, my true love gave to me
                local twelve_drummers_drumming = context.blueprint_card or card
                -- eleven_pipers_piping
                -- ten_lords_a_leaping
                -- nine_ladies_dancing
                -- eight_maids_a_milking
                -- seven_swans_a_swimming
                -- six_geese_a_laying
                -- five_gold_rings
                -- four_calling_birds
                -- three_french_hens
                -- two_turtle_doves
                -- and a_partridge_in_a_pear_tree
                SMODS.calculate_effect({ message = localize("k_duplicated_ex") }, twelve_drummers_drumming)
                return nil, true
            else
                return true
            end
        end
    end
}, true)

-- scratch-off logic
local function bof_scratch_off_reroll_boosters()
    if not G.shop_booster then
        return
    end
    local booster_cards = {}
    for i = #G.shop_booster.cards, 1, -1 do
        local c = G.shop_booster.cards[i]
        if BOF.nc(c, "ability", "set") == "Booster" then
            booster_cards[#booster_cards + 1] = c
        end
    end
    local replace_count = #booster_cards
    if replace_count == 0 then
        replace_count = 1
    end
    for _, booster_card in ipairs(booster_cards) do
        G.shop_booster:remove_card(booster_card)
        booster_card:remove()
    end
    for i = 1, replace_count do
        local key = get_pack("shop_pack").key
        if key and G.P_CENTERS[key] then
            local new_card = Card(
                G.shop_booster.T.x + G.shop_booster.T.w / 2,
                G.shop_booster.T.y,
                G.CARD_W * 1.27,
                G.CARD_H * 1.27,
                G.P_CARDS.empty,
                G.P_CENTERS[key],
                { bypass_discovery_center = true, bypass_discovery_ui = true }
            )
            create_shop_card_ui(new_card, "Booster", G.shop_booster)
            new_card.ability.booster_pos = i
            new_card:start_materialize()
            G.shop_booster:emplace(new_card)
        end
    end
end

-- lottery ticket logic
local function bof_get_random_voucher_key(excluded, seed_suffix)
    local _pool, _pool_key = get_current_pool("Voucher")
    local candidates = {}
    for _, v in ipairs(_pool) do
        if v ~= "UNAVAILABLE" and (not excluded or not excluded[v]) then
            candidates[#candidates + 1] = v
        end
    end
    if #candidates == 0 then
        for _, v in ipairs(_pool) do
            if v ~= "UNAVAILABLE" then
                candidates[#candidates + 1] = v
            end
        end
    end
    if #candidates == 0 then
        return "UNAVAILABLE"
    end
    return pseudorandom_element(candidates, pseudoseed(_pool_key .. seed_suffix))
end
local function bof_lottery_ticket_reroll_vouchers()
    -- Lottery Ticket's own "every 6 shop rerolls" ability - replaces the shop's voucher
    -- card(s) directly instead of going through add_voucher_to_shop, so without this
    -- check it was the one way a new voucher could sneak into a locked shop
    if BundlesOfFun.stress_locked() then return end
    if not G.shop_vouchers then
        return
    end
    local voucher_cards = {}
    for i = #G.shop_vouchers.cards, 1, -1 do
        local c = G.shop_vouchers.cards[i]
        if BOF.nc(c, "ability", "set") == "Voucher" then
            voucher_cards[#voucher_cards + 1] = c
        end
    end
    local replace_count = #voucher_cards
    if replace_count == 0 then
        replace_count = 1
    end
    local excluded_keys = {}
    for _, voucher_card in ipairs(voucher_cards) do
        if BOF.nc(voucher_card.config, "center_key") then
            excluded_keys[voucher_card.config.center_key] = true
        end
        G.shop_vouchers:remove_card(voucher_card)
        voucher_card:remove()
    end
    G.GAME.current_round.voucher = { spawn = {} }
    for i = 1, replace_count do
        local key = bof_get_random_voucher_key(excluded_keys, "scratch_off_" .. i)
        if key == "UNAVAILABLE" or not G.P_CENTERS[key] then
            return
        end
        G.GAME.current_round.voucher[#G.GAME.current_round.voucher + 1] = key
        G.GAME.current_round.voucher.spawn[key] = true
        local new_card = Card(
            G.shop_vouchers.T.x + G.shop_vouchers.T.w / 2,
            G.shop_vouchers.T.y,
            G.CARD_W,
            G.CARD_H,
            G.P_CARDS.empty,
            G.P_CENTERS[key],
            { bypass_discovery_center = true, bypass_discovery_ui = true }
        )
        new_card.shop_voucher = true
        create_shop_card_ui(new_card, "Voucher", G.shop_vouchers)
        new_card:start_materialize()
        G.shop_vouchers:emplace(new_card)
    end
    G.shop_vouchers.config.card_limit = #G.shop_vouchers.cards
end

-- postman: live position-based suit assignment
-- i hate postman.
local original_align_cards = CardArea.align_cards
function CardArea:align_cards(...)
    local result = original_align_cards(self, ...)
    if self == G.hand
        and next(SMODS.find_card("j_bof_postman"))
        and G.hand.highlighted and #G.hand.highlighted > 0
        and G.CONTROLLER and G.CONTROLLER.dragging and G.CONTROLLER.dragging.target
        and getmetatable(G.CONTROLLER.dragging.target) == Card
        and G.CONTROLLER.dragging.target.area == G.hand
    then
        G.hand:parse_highlighted()
    end
    return result
end

local original_parse_highlighted = CardArea.parse_highlighted
function CardArea:parse_highlighted(...)
    if self == G.hand and next(SMODS.find_card("j_bof_postman")) and #self.highlighted > 0 then
        local postman_suits = { "Spades", "Hearts", "Clubs", "Diamonds" }
        local hand_index = {}
        for i, c in ipairs(self.cards) do hand_index[c] = i end
        local sorted = {}
        for _, c in ipairs(self.highlighted) do table.insert(sorted, c) end
        table.sort(sorted, function(a, b)
            return (hand_index[a] or 999) < (hand_index[b] or 999)
        end)
        for i, c in ipairs(sorted) do
            c.ability.bof_postman_suit = postman_suits[i]
        end
        local result = original_parse_highlighted(self, ...)
        for _, c in ipairs(sorted) do
            c.ability.bof_postman_suit = nil
        end
        return result
    end
    return original_parse_highlighted(self, ...)
end

local original_play_cards_from_highlighted = G.FUNCS.play_cards_from_highlighted
G.FUNCS.play_cards_from_highlighted = function(e)
    if next(SMODS.find_card("j_bof_postman")) and G.hand and G.hand.highlighted and #G.hand.highlighted > 0 then
        local hand_index = {}
        for i, c in ipairs(G.hand.cards) do hand_index[c] = i end
        local sorted = {}
        for _, c in ipairs(G.hand.highlighted) do table.insert(sorted, c) end
        table.sort(sorted, function(a, b)
            return (hand_index[a] or 999) < (hand_index[b] or 999)
        end)
        G.GAME.bof_postman_play_order = sorted
    end
    return original_play_cards_from_highlighted(e)
end

-- postman: smeared_check reads position-based suit tags
local original_smeared_check = SMODS.smeared_check
function SMODS.smeared_check(card, suit)
    if next(SMODS.find_card("j_bof_postman")) then
        if card.ability.bof_postman_suit then
            if suit == card.ability.bof_postman_suit then return true end
        end
        if BOF.nc(G.play, "cards") and G.GAME.bof_postman_play_order then
            for i, played_card in ipairs(G.GAME.bof_postman_play_order) do
                if played_card == card and i <= 4 then
                    local postman_suits = { "Spades", "Hearts", "Clubs", "Diamonds" }
                    if suit == postman_suits[i] then return true end
                end
            end
        end
    end
    return original_smeared_check(card, suit)
end

-- scratch-off & lottery ticket logic cont.
local bof_reroll_shop_ref = G.FUNCS.reroll_shop
if bof_reroll_shop_ref then
    G.FUNCS.reroll_shop = function(e)
        if BOF.nc(G.GAME, "used_vouchers", "v_bof_scratch_off") then
            G.GAME.bof_scratch_off_shop_reroll_count = (G.GAME.bof_scratch_off_shop_reroll_count or 0) + 1
            if G.GAME.bof_scratch_off_shop_reroll_count >= (G.P_CENTERS.v_bof_scratch_off.config.extra.reroll_count or 3) then
                G.GAME.bof_scratch_off_shop_reroll_count = 0
                bof_scratch_off_reroll_boosters()
            end
        end
        if BOF.nc(G.GAME, "used_vouchers", "v_bof_lottery_ticket") then
            G.GAME.bof_lottery_ticket_shop_reroll_count = (G.GAME.bof_lottery_ticket_shop_reroll_count or 0) + 1
            if G.GAME.bof_lottery_ticket_shop_reroll_count >= (G.P_CENTERS.v_bof_lottery_ticket.config.extra.reroll_count or 6) then
                G.GAME.bof_lottery_ticket_shop_reroll_count = 0
                bof_lottery_ticket_reroll_vouchers()
            end
        end
        return bof_reroll_shop_ref(e)
    end
end

-- make wooden cards not count as an enhancement
local get_enhancements_ref = SMODS.get_enhancements
function SMODS.get_enhancements(card, ...)
    local enhancements = get_enhancements_ref(card, ...)
    if enhancements then
        local filtered = {}
        for k, v in pairs(enhancements) do
            if k ~= "m_bof_wooden" then
                filtered[k] = v
            end
        end
        return filtered
    end
    return enhancements
end

-- Ensure collection tallies are refreshed whenever the mod overlay closes
if G.FUNCS.exit_mods then
    local bof_exit_mods_ref = G.FUNCS.exit_mods
    G.FUNCS.exit_mods = function(...)
        BundlesOfFun.on_exit_mods()
        return bof_exit_mods_ref(...)
    end
end

-- Wrap set_discover_tallies so our correction runs immediately after vanilla's
-- count, before the collection UIBox buttons are built. This also fixes centering
-- on first open (ref_value = "display" is non-nil when the UIBox measures itself).
local bof_set_discover_tallies_ref = set_discover_tallies
function set_discover_tallies()
    bof_set_discover_tallies_ref()
    BundlesOfFun.refresh_collection_ui()
end

-- Steamodded already computes the real collection totals and filters hidden
-- entries through SMODS.hide_from_collection(). We only need to patch in the
-- display string for UI boxes; adding the counts here double-counts entries.
local bof_modsCollectionTally_ref = modsCollectionTally
function modsCollectionTally(pool, set, ignore_discovered)
    local result = bof_modsCollectionTally_ref(pool, set, ignore_discovered)
    if result then
        result.display = (result.tally or 0) .. " / " .. (result.of or 0)
    end
    return result
end

-- display deck blind prediction system
-- rather than guessing what the next boss/showdown will be (which could
-- desync from the real pick, see the git history on this block), we
-- actually generate them ahead of time using SMODS's real selection logic
-- (SMODS.poll_object, the same call Steamodded's own "Bypass get_new_boss()"
-- patch uses) and stash the result in G.GAME.perscribed_bosses. that table
-- is a real vanilla field - vanilla's get_new_boss (patched in place by
-- Steamodded, not replaced) already checks it before rolling fresh, so
-- nothing else needs to hook into boss selection to make a pregenerated
-- entry actually get used once its ante comes around
function BundlesOfFun.get_next_showdown_ante()
    local current_ante = tonumber(G.GAME.round_resets.ante) or 1
    local win_ante = tonumber(G.GAME.win_ante) or 8
    if win_ante <= 0 then
        win_ante = 8
    end
    for i = current_ante + 1, current_ante + win_ante do
        if i % win_ante == 0 then
            return i
        end
    end
    return win_ante
end

local original_smods_get_new_blind = SMODS and SMODS.get_new_blind
local original_smods_reset_blind_choices = SMODS and SMODS.reset_blind_choices

-- Generate the actual upcoming boss using the same selection pipeline Steamodded
-- uses in the small/big/boss workflow. Small and Big are generated first because
-- modern blind pools exclude choices already made for the target ante.
local function bof_pregenerate_boss(target_ante)
    if type(target_ante) ~= "number" then
        return
    end
    G.GAME.perscribed_bosses = G.GAME.perscribed_bosses or {}
    if G.GAME.perscribed_bosses[target_ante] then
        return
    end

    local saved_ante = G.GAME.round_resets.ante
    local saved_bosses_used = copy_table(G.GAME.bosses_used or {})
    local saved_choices = G.GAME.round_resets.blind_choices
    local saved_blind_order = G.GAME.round_resets.blind_order
    local predicted_choices = {}
    G.GAME.round_resets.ante = target_ante
    G.GAME.round_resets.blind_choices = predicted_choices

    local ok, boss = pcall(function()
        if type(original_smods_reset_blind_choices) == 'function' then
            original_smods_reset_blind_choices(predicted_choices)
            return predicted_choices.Boss
        elseif type(original_smods_get_new_blind) == 'function' then
            return original_smods_get_new_blind('boss')
        else
            return get_new_boss()
        end
    end)

    G.GAME.round_resets.ante = saved_ante
    G.GAME.bosses_used = saved_bosses_used
    G.GAME.round_resets.blind_choices = saved_choices
    G.GAME.round_resets.blind_order = saved_blind_order

    if ok and boss then
        G.GAME.perscribed_bosses[target_ante] = boss
    end
end

-- compat: some other mods (e.g. Next Ante Preview) show their own upcoming-
-- ante preview by calling vanilla's get_new_boss() directly right after a
-- Boss blind is defeated (round_resets.ante has already ticked over to the
-- next ante by then, via end_round's ease_ante(1), before that mod's hook
-- runs) - the same moment our own pregenerated entry for that ante is
-- sitting in G.GAME.perscribed_bosses waiting for the real blind choice. since
-- get_new_boss() deletes the entry when read (and modern steamodded has a
-- separate SMODS.get_new_blind path), an external preview could otherwise
-- steal the answer before it is committed; other
-- mods generally only undo the pseudorandom/bosses_used side effects of
-- their peek (see Next Ante Preview's predict_next_ante), not this cache,
-- so our real commit is left to roll a fresh (and possibly different) boss
-- than whatever was already shown on the Run Info panel. bof_committing_boss
-- is only true while a blind-choice reset is committing, so any
-- other caller's consumption of our cached entry gets restored afterward;
-- legitimate rerolls (Director's Cut/Retcon/Boss Tag) are unaffected since
-- by the time those can run, reset_blinds has already consumed that ante's
-- entry for real and there's nothing left to restore.
local bof_committing_boss = false
if type(original_smods_get_new_blind) == 'function' then
    function SMODS.get_new_blind(blind_type)
        local ante = BOF.nc(G.GAME, "round_resets", "ante")
        local cache = BOF.nc(G.GAME, "perscribed_bosses")
        local pending = blind_type == 'boss' and ante and cache and cache[ante]
        if pending and G.P_BLINDS and G.P_BLINDS[pending] then
            if bof_committing_boss then
                cache[ante] = nil
                if type(SMODS.add_boss_to_used_table) == 'function' then
                    SMODS.add_boss_to_used_table(pending, 'boss')
                end
            end
            return pending
        elseif pending then
            cache[ante] = nil
        end
        return original_smods_get_new_blind(blind_type)
    end
end

local original_get_new_boss = get_new_boss
function get_new_boss()
    local ante = BOF.nc(G.GAME, "round_resets", "ante")
    local pending = ante and G.GAME.perscribed_bosses and G.GAME.perscribed_bosses[ante]
    local result = original_get_new_boss()
    if pending and not bof_committing_boss then
        G.GAME.perscribed_bosses[ante] = pending
        local air_active = pending == "bl_bof_air"
        G.GAME.bof_air_active_ante = air_active and ante or false
        BundlesOfFun.sync_air_blind_pool(air_active)
    end
    return result
end

-- the moment the real ante's boss is decided, also generate next ante's
-- boss (and the next showdown's, if further out) so the display deck can
-- show the real answer instead of a guess. New Steamodded versions select
-- Small/Big/Boss all through the blind-order pipeline instead of the old
-- get_new_boss() flow, so we mirror that refresh on both APIs.
local original_reset_blinds = reset_blinds
function reset_blinds()
    bof_committing_boss = true
    original_reset_blinds()
    bof_committing_boss = false
    BundlesOfFun.refresh_air_blinds(BOF.nc(G.GAME, "round_resets", "blind_choices", "Boss"))
    if BOF.nc(G.GAME, "round_resets", "ante") then
        bof_pregenerate_boss(G.GAME.round_resets.ante + 1)
        bof_pregenerate_boss(BundlesOfFun.get_next_showdown_ante())
    end
end

if SMODS and type(SMODS.reset_blind_choices) == "function" then
    function SMODS.reset_blind_choices(choices)
        local previous_committing_state = bof_committing_boss
        bof_committing_boss = true
        local ok, result = pcall(original_smods_reset_blind_choices, choices)
        bof_committing_boss = previous_committing_state
        if not ok then
            error(result)
        end
        if choices == BOF.nc(G.GAME, "round_resets", "blind_choices") then
            BundlesOfFun.refresh_air_blinds(BOF.nc(G.GAME, "round_resets", "blind_choices", "Boss"))
        end
        if BOF.nc(G.GAME, "round_resets", "ante") then
            bof_pregenerate_boss(G.GAME.round_resets.ante + 1)
            bof_pregenerate_boss(BundlesOfFun.get_next_showdown_ante())
        end
        return result
    end
end

function BundlesOfFun.create_predicted_blind_choice(type, blind_key, blind_ante, run_info)
    if not blind_key or not blind_ante then
        return nil
    end
    G.GAME.round_resets.blind_choices = G.GAME.round_resets.blind_choices or {}
    G.GAME.round_resets.blind_states = G.GAME.round_resets.blind_states or {}
    local old_choice = G.GAME.round_resets.blind_choices[type]
    local old_ante = G.GAME.round_resets.blind_ante
    local old_state = G.GAME.round_resets.blind_states[type]
    G.GAME.round_resets.blind_choices[type] = blind_key
    G.GAME.round_resets.blind_ante = blind_ante
    G.GAME.round_resets.blind_states[type] = "Upcoming"
    local choice = create_UIBox_blind_choice(type, run_info)
    G.GAME.round_resets.blind_choices[type] = old_choice
    G.GAME.round_resets.blind_ante = old_ante
    G.GAME.round_resets.blind_states[type] = old_state
    return choice
end

local function bof_get_pregenerated_boss_for_ante(ante)
    if not ante or not G.GAME or not G.GAME.perscribed_bosses then
        return nil
    end
    local boss_key = G.GAME.perscribed_bosses[ante]
    if boss_key and G.P_BLINDS and G.P_BLINDS[boss_key] then
        return boss_key
    end
    return nil
end

-- hook current_blinds to add prediction ui
local G_UIDEF_current_blinds_ref = G.UIDEF.current_blinds
function G.UIDEF.current_blinds()
    local value = G_UIDEF_current_blinds_ref()
    if BOF.nc(G.GAME, "selected_back", "effect", "center", "key") == "b_bof_display" then
        G.GAME.perscribed_bosses = G.GAME.perscribed_bosses or {}
        local next_ante = (G.GAME.round_resets.ante or 1) + 1
        local showdown_ante = BundlesOfFun.get_next_showdown_ante()
        bof_pregenerate_boss(next_ante)
        bof_pregenerate_boss(showdown_ante)

        local next_boss = bof_get_pregenerated_boss_for_ante(next_ante) or BOF.nc(G.GAME.round_resets.blind_choices, "Boss")
        local showdown_boss = bof_get_pregenerated_boss_for_ante(showdown_ante) or BOF.nc(G.GAME.round_resets.blind_choices, "Boss")

        local boss_choice = BundlesOfFun.create_predicted_blind_choice("Boss", next_boss, next_ante, true)
        local boss_node = boss_choice or { n = G.UIT.R, config = { align = "cm" }, nodes = { { n = G.UIT.T, config = { text = "No boss", scale = 0.35, colour = G.C.UI.TEXT_INACTIVE } } } }
        local boss_section = { n = G.UIT.C, config = { align = "tm", padding = 0.1, outline = 2, r = 0.1, line_emboss = 0.2, outline_colour = G.C.BLUE }, nodes = {
            { n = G.UIT.R, config = { align = "cm" }, nodes = { { n = G.UIT.T, config = { text = "Ante " .. next_ante, scale = 0.4, colour = G.C.BLUE, shadow = true } } } },
            boss_node
        } }
        local showdown_choice = BundlesOfFun.create_predicted_blind_choice("Boss", showdown_boss, showdown_ante, true)
        local showdown_node = showdown_choice or { n = G.UIT.R, config = { align = "cm" }, nodes = { { n = G.UIT.T, config = { text = "No showdown", scale = 0.35, colour = G.C.UI.TEXT_INACTIVE } } } }
        local showdown_section = { n = G.UIT.C, config = { align = "tm", padding = 0.1, outline = 2, r = 0.1, line_emboss = 0.2, outline_colour = G.C.RED }, nodes = {
            { n = G.UIT.R, config = { align = "cm" }, nodes = { { n = G.UIT.T, config = { text = "Ante " .. showdown_ante, scale = 0.4, colour = G.C.RED, shadow = true } } } },
            showdown_node
        } }
        local prediction_row = { n = G.UIT.C, config = { align = "cm", padding = 0.2 }, nodes = {
            boss_section,
            showdown_section
        } }
        table.insert(value.nodes, prediction_row)
    end
    return value
end

-- durie: make cards negative instead of discarding
local original_discard = G.FUNCS.discard_cards_from_highlighted
G.FUNCS.discard_cards_from_highlighted = function(e, hook)
    if next(SMODS.find_card("j_bof_durie")) then
        G.CONTROLLER.interrupt.focus = true
        G.CONTROLLER:save_cardarea_focus("hand")
        for k, v in ipairs(G.playing_cards) do
            v.ability.forced_selection = nil
        end
        local selected = G.hand.highlighted
        if #selected > 0 then
            SMODS.calculate_context({ bof_durie = true })
            for _, card in ipairs(selected) do
                if not BOF.nc(card.edition, "negative") then
                    card:set_edition("e_negative", nil, true)
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            card:juice_up(1, 0.5)
                            return true
                        end
                    }))
                end
            end
            play_sound("negative", 1.5, 0.4)
            G.hand:unhighlight_all()
            ease_discard(-1)
            G.GAME.current_round.discards_used = G.GAME.current_round.discards_used + 1
            G.STATE = G.STATES.DRAW_TO_HAND
            G.E_MANAGER:add_event(Event({
                trigger = "immediate",
                func = function()
                    G.STATE_COMPLETE = false
                    return true
                end
            }))
            return
        end
    end
    return original_discard(e, hook)
end

-- array: skip fish calculate_joker effects (held-in-hand scoring etc.) when the
-- fish has been marked for array-destruction — it's mid-dissolve and shouldn't fire
local original_card_calculate_joker = Card.calculate_joker
function Card:calculate_joker(context)
    if self.bof_array_destroyed and BOF.nc(self, "ability", "set") == "Fish" then
        return
    end
    return original_card_calculate_joker(self, context)
end

-- track fish expiration for buried treasure unlock
-- octopus trigger/general logic
-- todo: make it so that the messages from octopus trigger immediately after the fish it copies
-- matey: big fish transform to small fish
-- payne: track fish expiration for card creation
local original_smods_destroy_cards = SMODS.destroy_cards
function SMODS.destroy_cards(card, args)
    if BOF.nc(card, "ability", "set") == "Fish" then
        -- array: skip all fish expiry effects if destroyed by The Array
        if card.bof_array_destroyed then
            return original_smods_destroy_cards(card, args)
        end
        local fish_key = card.config.center.key
        if fish_key:match("_b$") and next(SMODS.find_card("j_bof_matey")) then
            card.ability.bof_matey_transforming = true
            local small_fish_key = fish_key:sub(1, -3) .. "_s"
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.1,
                func = function()
                    play_sound("tarot1")
                    card:juice_up(0.3, 0.5)
                    for _, matey in ipairs(SMODS.find_card("j_bof_matey")) do
                        matey:juice_up(0.3, 0.5)
                    end
                    return true
                end
            }))
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.15,
                func = function()
                    card:flip()
                    play_sound("card1", 1)
                    card:juice_up(0.3, 0.3)
                    return true
                end
            }))
            delay(0.2)
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.1,
                func = function()
                    card:set_ability(small_fish_key)
                    card.ability.bof_matey_transforming = nil
                    return true
                end
            }))
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.15,
                func = function()
                    card:flip()
                    play_sound("tarot2", 1, 0.6)
                    card:juice_up(0.3, 0.3)
                    return true
                end
            }))
            return true
        end

        G.GAME.bof_fish_expired = (G.GAME.bof_fish_expired or 0) + 1
        check_for_unlock({ bof_fish_expired = G.GAME.bof_fish_expired })

        G.E_MANAGER:add_event(Event({
            func = function()
                G.GAME.bof_payne_trigger = G.GAME.bof_payne_trigger or {}
                G.GAME.bof_payne_trigger.spectral = true
                return true
            end
        }))

        G.GAME.bof_octopus_triggered = G.GAME.bof_octopus_triggered or {}
        for _, octopus in ipairs(G.consumeables.cards) do
            if octopus.config.center.key:find("octopus") and octopus ~= card and not G.GAME.bof_octopus_triggered[octopus] and not fish_key:match("octopus") then
                G.GAME.bof_octopus_triggered[octopus] = true
                G.E_MANAGER:add_event(Event({
                    trigger = "immediate",
                    func = function()
                        local effect = octopus.config.center.trigger(octopus, fish_key)
                        if effect then
                            SMODS.calculate_effect(effect, octopus)
                        end
                        G.GAME.bof_octopus_triggered[octopus] = nil
                        return true
                    end
                }))
            end
        end
    end
    return original_smods_destroy_cards(card, args)
end

-- UIBox_button uses ref_value = "display" on count objects. modsCollectionTally
-- and set_discover_tallies set .display on their results, but third-party mods may
-- pass raw {tally, of} count tables that have no .display. Patch it here as a
-- catch-all so every collection button has something to render.
local bof_UIBox_button_ref = UIBox_button
function UIBox_button(args)
    if args and args.count and type(args.count) == "table" and args.count.display == nil then
        args.count.display = (args.count.tally or 0) .. " / " .. (args.count.of or 0)
    end
    return bof_UIBox_button_ref(args)
end

-- In the vanilla collection (G.ACTIVE_MOD_UI nil), consumable_collection_page uses
-- SMODS.ConsumableType.visible_buffer unfiltered, so bundle-disabled types (like
-- fish) always show a button even with 0 visible items. Filter the buffer first.
local bof_consumable_collection_page_ref = G.UIDEF.consumable_collection_page
G.UIDEF.consumable_collection_page = function(page)
    if G.ACTIVE_MOD_UI or not G.P_CENTER_POOLS then
        return bof_consumable_collection_page_ref(page)
    end
    local orig = SMODS.ConsumableType.visible_buffer
    local filtered = {}
    for _, key in ipairs(orig) do
        local pool = G.P_CENTER_POOLS[key]
        if pool and #SMODS.collection_pool(pool) > 0 then
            filtered[#filtered + 1] = key
        end
    end
    SMODS.ConsumableType.visible_buffer = filtered
    local result = bof_consumable_collection_page_ref(page)
    SMODS.ConsumableType.visible_buffer = orig
    return result
end
