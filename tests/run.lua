-- Run from the repository root with Lua 5.1.
local makeClient = dofile("tests/client.lua")
local localized = {
    "tests/social/prompts.lua",
    "tests/social/names.lua",
    "tests/core/error_viewer.lua",
    "tests/core/sidebar.lua",
    "tests/minimaps/settings.lua",
    "tests/integration/session.lua",
    "tests/integration/bindings.lua",
    "tests/integration/reset_all.lua",
    "tests/integration/competing_addons.lua",
    "tests/bags/layout.lua",
    "tests/bags/settings_tabs.lua",
    "tests/bags/bank_browser.lua",
    "tests/bags/bank_options.lua",
    "tests/bags/keyring/layout.lua",
    "tests/merchant/review_migration.lua",
    "tests/merchant/sell_all_settings.lua",
    "tests/merchant/repair.lua",
    "tests/merchant/drops.lua",
    "tests/merchant/discard.lua",
    "tests/merchant/shortcut.lua",
    "tests/merchant/rules.lua",
    "tests/merchant/stock_list.lua",
    "tests/merchant/stock_grid.lua",
    "tests/merchant/known_settings.lua",
    "tests/merchant/settings_page.lua",
    "tests/merchant/restock.lua",
    "tests/tools/flight_paths.lua",
    "tests/tools/npc_services.lua",
    "tests/tools/breath.lua",
    "tests/tools/ranks.lua",
    "tests/maps/places.lua",
    "tests/maps/travel.lua",
    "tests/maps/crossings.lua",
    "tests/maps/travel_menu.lua",
    "tests/maps/dungeons.lua",
    "tests/maps/services.lua",
    "tests/maps/zones.lua",
    "tests/maps/books.lua",
    "tests/maps/book_collection.lua",
    "tests/maps/boats.lua",
    "tests/maps/areas.lua",
    "tests/maps/optional.lua",
    "tests/maps/crossed.lua",
    "tests/maps/stranglethorn.lua",
    "tests/maps/panel.lua",
    "tests/maps/waypoint_editor.lua",
    "tests/maps/arrow.lua",
    "tests/maps/nearest.lua",
    "tests/maps/breadcrumbs.lua",
}

local perClient = {
    "tests/social/automatic.lua",
    "tests/social/profiles.lua",
    "tests/social/buffs.lua",
    "tests/social/send.lua",
    "tests/social/interactions.lua",
    "tests/core/components.lua",
    "tests/core/motion.lua",
    "tests/core/notice.lua",
    "tests/core/diagnostics.lua",
    "tests/core/reports.lua",
    "tests/integration/diagnostics.lua",
    "tests/core/character_name.lua",
    "tests/core/competing.lua",
    "tests/core/updates.lua",
    "tests/core/launcher_shape.lua",
    "tests/core/sidebar_capacity.lua",
    "tests/core/settings_scroll.lua",
    "tests/core/settings_pages.lua",
    "tests/core/settings_reopen.lua",
    "tests/minimaps/shape.lua",
    "tests/minimaps/zoom.lua",
    "tests/minimaps/buttons.lua",
    "tests/minimaps/hover.lua",

    "tests/bags/ammunition.lua",
    "tests/bags/combined.lua",
    "tests/bags/specialty.lua",
    "tests/bags/assignments.lua",
    "tests/bags/assignment_failures.lua",
    "tests/bags/banks.lua",
    "tests/bags/bank_style.lua",
    "tests/bags/bank_guards.lua",
    "tests/bags/bank_window.lua",
    "tests/bags/money.lua",
    "tests/bags/currencies.lua",
    "tests/bags/bank_history.lua",
    "tests/bags/bank_tooltips.lua",
    "tests/bags/bank_history_guards.lua",
    "tests/bags/bank_grid.lua",
    "tests/bags/position.lua",
    "tests/bags/slot_size.lua",
    "tests/bags/screen_fit.lua",
    "tests/bags/full_row.lua",
    "tests/bags/refresh.lua",
    "tests/bags/close.lua",
    "tests/bags/combat.lua",
    "tests/bags/combat_notice.lua",
    "tests/bags/native_opens.lua",
    "tests/bags/shortcut.lua",
    "tests/bags/combat_special_bags.lua",
    "tests/bags/bag_hover.lua",
    "tests/bags/combat_restrictions.lua",
    "tests/bags/sort_on_open.lua",
    "tests/bags/sort_results.lua",
    "tests/bags/keyring/sort.lua",
    "tests/bags/keyring/moves.lua",
    "tests/bags/keyring/return_moves.lua",
    "tests/bags/keyring/bounds.lua",
    "tests/bags/keyring/identity.lua",
    "tests/bags/keyring/packing.lua",
    "tests/bags/keyring/delayed_packing.lua",
    "tests/bags/keyring/packing_availability.lua",
    "tests/bags/keyring/packing_interruptions.lua",
    "tests/bags/keyring/pickup_guards.lua",

    "tests/merchant/learning.lua",
    "tests/merchant/learning_guards.lua",
    "tests/merchant/learning_sales.lua",
    "tests/merchant/item_reset.lua",
    "tests/merchant/quick_visits.lua",
    "tests/merchant/sell_all.lua",
    "tests/merchant/repair_guards.lua",
    "tests/merchant/quick_interruptions.lua",
    "tests/merchant/mark_price.lua",
    "tests/merchant/marked_sales.lua",
    "tests/merchant/drop_layout.lua",
    "tests/merchant/drop_guards.lua",
    "tests/merchant/discard_guards.lua",
    "tests/merchant/sale_pages.lua",
    "tests/merchant/rule_order.lua",
    "tests/merchant/rule_scroll.lua",
    "tests/merchant/skin.lua",
    "tests/merchant/skin_fallback.lua",
    "tests/merchant/stock_actions.lua",
    "tests/merchant/stock_guards.lua",
    "tests/merchant/known_items.lua",
    "tests/merchant/known_updates.lua",
    "tests/merchant/known_guards.lua",
    "tests/merchant/restock_plan.lua",
    "tests/merchant/restock_click.lua",
    "tests/merchant/restock_guards.lua",
    "tests/merchant/restock_storage.lua",
    "tests/merchant/restock_edit.lua",
    "tests/merchant/shortcut_guards.lua",

    "tests/tools/flight_guards.lua",
    "tests/tools/flight_reload.lua",
    "tests/tools/flight_routes.lua",
    "tests/tools/flight_speed.lua",
    "tests/tools/service_guards.lua",
    "tests/tools/breath_guards.lua",
    "tests/tools/ranks_guards.lua",
    "tests/tools/rank_tracking.lua",
    "tests/tools/rank_upgrades.lua",
    "tests/tools/community.lua",
    "tests/maps/minimap_icons.lua",
    "tests/maps/icon_size.lua",
    "tests/maps/minimap_books.lua",
    "tests/maps/guards.lua",
    "tests/maps/combat.lua",
    "tests/maps/service_data.lua",
    "tests/maps/zone_data.lua",
    "tests/maps/known_trainers.lua",
    "tests/maps/window.lua",
    "tests/maps/resize.lua",
    "tests/maps/window_guards.lua",
    "tests/maps/navigation.lua",
    "tests/maps/commands.lua",
    "tests/maps/nearest_guards.lua",
    "tests/maps/terrain.lua",
    "tests/maps/exploration.lua",
    "tests/maps/style.lua",
    "tests/maps/quests.lua",

    "tests/integration/minimap_shape.lua",
    "tests/integration/reset_guards.lua",
    "tests/integration/reset_modules.lua",
    "tests/integration/service_merchant.lua",
    "tests/integration/window_focus.lua",
}

local checks, runs = 0, 0
local function eq(got, expected)
    checks = checks+1
    assert(got == expected, "expected " .. tostring(expected) .. ", got " .. tostring(got))
end

local function run(files, forever, locale)
    local clients
    local function newClient(otherLocale)
        local s = makeClient(forever, otherLocale or locale)
        clients[#clients+1] = s
        return s
    end
    for _, file in ipairs(files) do
        local test = dofile(file)
        clients = {}
        test(newClient, eq, forever)
        -- Opening a bag from an addon can leave its slots unable to use items.
        for _, s in ipairs(clients) do eq(table.concat(s.addonCalls, ","), "") end
    end
end

for _, locale in ipairs({ "enUS", "enGB", "deDE", "esES", "esMX", "frFR", "itIT", "koKR",
    "ptBR", "ptPT", "ruRU", "zhCN", "zhTW", "unknown" }) do
    for _, forever in ipairs({ true, false }) do
        run(localized, forever, locale)
        runs = runs+1
    end
end
for _, forever in ipairs({ true, false }) do
    run(perClient, forever, "enUS")
end
run({ "tests/integration/isolation.lua" }, true, "enUS")

print(("Passed %d assertions across %d client and locale combinations plus isolation checks."):format(checks, runs))
