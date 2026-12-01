-- use bundle == "bundle_name" to attach an object to a bundle
-- use bundle == { "bundle_name", { "bundle_dependency_1", "bundle_dependency_2", ... } } to have an object rely on other bundles to be visible

-- extract primary bundle and dependencies from bundle field
local function parse_bundle(bundle)
    if type(bundle) == "string" then
        return bundle, nil
    elseif type(bundle) == "table" then
        return bundle[1], bundle[2]
    end
    return nil, nil
end

-- check if bundle and its dependencies are enabled
local function check_bundle_enabled(primary, secondary)
    if not BOF.nc(BundlesOfFun.config.bundles, primary) then
        return false
    end
    if secondary then
        for _, bundle_name in ipairs(secondary) do
            if not BOF.nc(BundlesOfFun.config.bundles, bundle_name) then
                return false
            end
        end
    end
    return true
end

local function is_crossmod_enabled(crossmod)
    if not crossmod or not BundlesOfFun.config.crossmod then
        return false
    end
    return next(SMODS.find_mod(crossmod)) ~= nil
end

local function is_center_enabled(center)
    if center.bundle then
        local primary, secondary = parse_bundle(center.bundle)
        if not check_bundle_enabled(primary, secondary) then
            return false
        end
    end
    if center.crossmod and not is_crossmod_enabled(center.crossmod) then
        return false
    end
    return true
end

local function set_managed_no_collection(center)
    if not center.bundle and not center.crossmod then return end
    local original = center.no_collection
    center.no_collection = function(self, ...)
        if original == true or (type(original) == "function" and original(center, ...)) then
            return true
        end
        return not is_center_enabled(center)
    end
end

function BundlesOfFun.is_multiplayer_lobby_active()
    local multiplayer = rawget(_G, "MP")
    return type(multiplayer) == "table" and BOF.nc(multiplayer, "LOBBY", "code") ~= nil
end

-- Steamodded 26.829 exposes SMODS.hide_from_collection() as the canonical API.
-- Some older compatibility hacks in this mod still inspect a raw boolean/function
-- directly, so centralize the check here so both the bundle system and collection
-- tallies follow the supported behavior.
function BundlesOfFun.is_hidden_from_collection(obj)
    if not obj then return false end
    if BOF.nc(SMODS, "hide_from_collection") and type(SMODS.hide_from_collection) == "function" then
        local hidden = SMODS.hide_from_collection(obj)
        if hidden ~= nil then
            return hidden
        end
    end
    if type(obj.no_collection) == "function" then
        return obj:no_collection()
    end
    return obj.no_collection == true
end

-- prevent disabled bundle items from entering pools
local original_add_to_pool = SMODS.add_to_pool
SMODS.add_to_pool = function(prototype_obj, args)
    if prototype_obj.bundle then
        local primary, secondary = parse_bundle(prototype_obj.bundle)
        if not check_bundle_enabled(primary, secondary) then
            return false
        end
    end
    if prototype_obj.crossmod then
        if not is_crossmod_enabled(prototype_obj.crossmod) then
            return false
        end
    end
    return original_add_to_pool(prototype_obj, args)
end

BundlesOfFun.Joker = SMODS.Joker:extend({
    inject = function(self)
        set_managed_no_collection(self)
        SMODS.Joker.inject(self)
    end
})

BundlesOfFun.Back = SMODS.Back:extend({
    inject = function(self)
        set_managed_no_collection(self)
        SMODS.Back.inject(self)
    end
})

BundlesOfFun.Consumable = SMODS.Consumable:extend({
    inject = function(self)
        set_managed_no_collection(self)
        SMODS.Consumable.inject(self)
    end
})

BundlesOfFun.Booster = SMODS.Booster:extend({
    inject = function(self)
        set_managed_no_collection(self)
        SMODS.Booster.inject(self)
    end
})

BundlesOfFun.Voucher = SMODS.Voucher:extend({
    inject = function(self)
        set_managed_no_collection(self)
        SMODS.Voucher.inject(self)
    end
})

BundlesOfFun.Blind = SMODS.Blind:extend({
    inject = function(self, i)
        set_managed_no_collection(self)
        SMODS.Blind.inject(self, i)
        if not self._discovered_unlocked_overwritten then
            self._discovered_unlocked_overwritten = true
            self._d, self._u = self.discovered, self.unlocked
            self._saved_d_u = true
        end
    end
})

-- Bundle-to-items map, lazily built on first toggle.
-- bundle_name -> { center_object, ... }
BundlesOfFun.bundle_items = nil

-- build mapping from all registered centers
function BundlesOfFun.ensure_bundle_map()
    if BundlesOfFun.bundle_items then return end
    BundlesOfFun.bundle_items = {}
    if not G.P_CENTERS then return end
    for key, center in pairs(G.P_CENTERS) do
        if center.bundle then
            local primary, secondary = parse_bundle(center.bundle)
            if primary then
                BundlesOfFun.bundle_items[primary] = BundlesOfFun.bundle_items[primary] or {}
                table.insert(BundlesOfFun.bundle_items[primary], center)
                if secondary then
                    for _, dep in ipairs(secondary) do
                        BundlesOfFun.bundle_items[dep] = BundlesOfFun.bundle_items[dep] or {}
                        table.insert(BundlesOfFun.bundle_items[dep], center)
                    end
                end
            end
        end
        if center.crossmod then
            BundlesOfFun.bundle_items[center.crossmod] = BundlesOfFun.bundle_items[center.crossmod] or {}
            table.insert(BundlesOfFun.bundle_items[center.crossmod], center)
        end
    end
end

-- add or remove item from pool based on enabled state
local function sync_pool(pool, center, enabled)
    if not pool then return end
    if enabled then
        local found = false
        for _, v in ipairs(pool) do
            if v.key == center.key then found = true; break end
        end
        if not found then
            table.insert(pool, center)
        end
    else
        for i = #pool, 1, -1 do
            if pool[i].key == center.key then
                table.remove(pool, i)
            end
        end
    end
end

-- update all pools for items in a bundle when toggled
function BundlesOfFun.sync_bundle(bundle_name)
    if not G.P_CENTER_POOLS then return end
    BundlesOfFun.ensure_bundle_map()
    local items = BOF.nc(BundlesOfFun.bundle_items, bundle_name)
    if not items then return end
    for _, center in ipairs(items) do
        local enabled = is_center_enabled(center)
        sync_pool(G.P_CENTER_POOLS[center.set], center, enabled)
        if center.pools then
            for pool_key in pairs(center.pools) do
                sync_pool(G.P_CENTER_POOLS[pool_key], center, enabled)
            end
        end
    end
end

-- update all pools for items with crossmod dependency
function BundlesOfFun.sync_crossmod(mod_id)
    if not G.P_CENTER_POOLS then return end
    BundlesOfFun.ensure_bundle_map()
    local items = BOF.nc(BundlesOfFun.bundle_items, mod_id)
    if not items then return end
    for _, center in ipairs(items) do
        local enabled = is_center_enabled(center)
        sync_pool(G.P_CENTER_POOLS[center.set], center, enabled)
        if center.pools then
            for pool_key in pairs(center.pools) do
                sync_pool(G.P_CENTER_POOLS[pool_key], center, enabled)
            end
        end
    end
end

-- sync all bundles to current config state
function BundlesOfFun.sync_all_bundles()
    BundlesOfFun.ensure_bundle_map()
    if not BundlesOfFun.bundle_items then return end
    for bundle_name in pairs(BundlesOfFun.bundle_items) do
        BundlesOfFun.sync_bundle(bundle_name)
    end
end

-- sync all crossmod items to current mod state
function BundlesOfFun.sync_all_crossmods()
    BundlesOfFun.ensure_bundle_map()
    if not BundlesOfFun.bundle_items then return end
    for mod_id, items in pairs(BundlesOfFun.bundle_items) do
        local is_crossmod = false
        for _, center in ipairs(items) do
            if center.crossmod == mod_id then
                is_crossmod = true
                break
            end
        end
        if is_crossmod then
            BundlesOfFun.sync_crossmod(mod_id)
        end
    end
end

-- hook into deck selection pool generation to filter based on bundle/crossmod
if BOF.nc(SMODS, "RunSelect", "Pages", "deck_choice", "generate_pool") then
    local old_generate_pool = SMODS.RunSelect.Pages.deck_choice.generate_pool
    SMODS.RunSelect.Pages.deck_choice.generate_pool = function(self)
        local pool = old_generate_pool(self)
        if not pool then return pool end
        local filtered = {}
        for _, deck in ipairs(pool) do
            if is_center_enabled(deck) then
                table.insert(filtered, deck)
            end
        end
        return filtered
    end
end

-- refresh the run screen deck pool when run select screen is opened
function BundlesOfFun.refresh_run_screen()
    if BOF.nc(SMODS, "RunSelect", "Pages", "deck_choice") then
        local page = SMODS.RunSelect.Pages.deck_choice
        if page and page.generate_pool then
            page.pool = page:generate_pool()
        end
    end
end

-- hook into run select screen opening to regenerate pool
local old_run_select_galdur = G.UIDEF.run_select_galdur
function G.UIDEF.run_select_galdur(type)
    BundlesOfFun.refresh_run_screen()
    return old_run_select_galdur(type)
end

-- hook into Game:init_objective to sync crossmods when game starts
if Game.init_objective then
    local original_init_objective = Game.init_objective
    Game.init_objective = function(self, args)
        BundlesOfFun.sync_all_crossmods()
        return original_init_objective(self, args)
    end
end

-- hook into G.FUNCS.start_run to sync crossmods when starting a run
if BOF.nc(G.FUNCS, "start_run") then
    local original_start_run = G.FUNCS.start_run
    G.FUNCS.start_run = function(...)
        BundlesOfFun.sync_all_crossmods()
        return original_start_run(...)
    end
end

-- Refresh the rendered tally text without re-counting the collection. Steamodded
-- already computes the true tallies and respects SMODS.hide_from_collection(); the
-- old logic here was double-counting visible items by incrementing the totals a
-- second time. We only need to keep the display string in sync for the UI.
function BundlesOfFun.refresh_collection_ui()
    if not G.DISCOVER_TALLIES then return end
    for _, entry in pairs(G.DISCOVER_TALLIES) do
        if type(entry) == "table" then
            entry.display = (entry.tally or 0).." / "..(entry.of or 0)
        end
    end
end

-- handle bundle toggle with pool sync and live update
function BundlesOfFun.on_bundle_toggle(bundle_name)
    BundlesOfFun.sync_bundle(bundle_name)
    BundlesOfFun.refresh_run_screen()
    if BundlesOfFun.tab_content_box and G.ACTIVE_MOD_UI then
        local tabs = G.ACTIVE_MOD_UI.extra_tabs and G.ACTIVE_MOD_UI.extra_tabs()
        if tabs then
            local active_idx = 1
            if BundlesOfFun.tab_content_box.parent and BundlesOfFun.tab_content_box.parent.children then
                for _, sibling in ipairs(BundlesOfFun.tab_content_box.parent.children) do
                    if sibling ~= BundlesOfFun.tab_content_box and sibling.children then
                        for _, btn in ipairs(sibling.children) do
                            if btn.config and btn.config.chosen then
                                active_idx = btn.config.tab_index or active_idx
                            end
                        end
                    end
                end
            end
            local tab_def = tabs[active_idx]
            if tab_def and tab_def.tab_definition_function then
                BundlesOfFun.tab_content_box.config.object = UIBox(tab_def.tab_definition_function())
                BundlesOfFun.tab_content_box:recalculate()
            end
        end
    end
end

function BundlesOfFun.on_crossmod_toggle()
    BundlesOfFun.sync_all_crossmods()
end

-- refresh tallies when mod overlay closes
function BundlesOfFun.on_exit_mods()
    BundlesOfFun.sync_all_crossmods()
    BundlesOfFun.refresh_collection_ui()
end

-- hook into exiting mods menu to sync crossmods live
if G.FUNCS.exit_mods then
    local original_exit_mods = G.FUNCS.exit_mods
    G.FUNCS.exit_mods = function(e)
        BundlesOfFun.on_exit_mods()
        return original_exit_mods(e)
    end
end

-- Replace the raw bundles config table with a proxy that fires on_bundle_toggle
-- whenever a value changes. This keeps the existing create_toggle UI working unchanged.
do
    local original = BundlesOfFun.config.bundles
    local proxy = {}
    for k, v in pairs(original) do
        proxy[k] = v
    end
    setmetatable(proxy, {
        __index = original,
        __newindex = function(t, k, v)
            original[k] = v
            rawset(t, k, v)
            if type(k) == "string" then
                BundlesOfFun.on_bundle_toggle(k)
            end
        end
    })
    BundlesOfFun.config.bundles = proxy
end

return true