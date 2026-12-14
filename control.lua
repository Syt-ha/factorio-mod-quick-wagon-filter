local MOD = "quick-wagon-filter"

local FRAME = MOD .. "-frame"
local SELECTOR = MOD .. "-selector"

local ACTION_APPLY_ONE = "apply-one"
local ACTION_APPLY_ALL = "apply-all"

--- Converts the picker value ({name, quality}) into an ItemFilter.
--- A plain string would only match normal quality since 2.0, so we always
--- pass an explicit table.
--- @param value {name: string, quality: string}?
--- @return ItemFilter?
local function to_item_filter(value)
    if not value then return nil end -- empty picker = clear filters
    return { name = value.name, quality = value.quality, comparator = "=" }
end

--- Converts the wagon's current filter back into a picker value.
--- @param filter ItemFilter?
local function to_elem_value(filter)
    if not filter or not filter.name then return nil end
    return { name = filter.name, quality = filter.quality or "normal" }
end

--- @param wagon LuaEntity
--- @return LuaInventory?
local function get_cargo_inventory(wagon)
    if not (wagon and wagon.valid and wagon.type == "cargo-wagon") then return nil end
    return wagon.get_inventory(defines.inventory.cargo_wagon)
end

--- Applies the filter to every slot. Returns the number of slots that refused
--- the filter (a slot holding a different item cannot be filtered).
--- @param inventory LuaInventory
--- @param filter ItemFilter?
--- @return integer
local function apply_filter(inventory, filter)
    local refused = 0
    for i = 1, #inventory do
        if not inventory.set_filter(i, filter) then
            refused = refused + 1
        end
    end
    return refused
end

--- @param player LuaPlayer
local function destroy_window(player)
    local frame = player.gui.relative[FRAME]
    if frame then frame.destroy() end
end

--- @param player LuaPlayer
--- @param wagon LuaEntity
local function create_window(player, wagon)
    destroy_window(player) -- never fail on "element already exists"

    local frame = player.gui.relative.add{
        type = "frame",
        name = FRAME,
        caption = { MOD .. ".frame-title" },
        direction = "vertical",
        anchor = {
            gui = defines.relative_gui_type.container_gui,
            position = defines.relative_gui_position.right,
            type = "cargo-wagon",
        },
    }

    local selector = frame.add{
        type = "choose-elem-button",
        name = SELECTOR,
        elem_type = "item-with-quality",
        tooltip = { MOD .. ".select-item" },
    }
    -- Pre-fill with the wagon's current filter (first slot)
    local inventory = get_cargo_inventory(wagon)
    if inventory and #inventory > 0 then
        selector.elem_value = to_elem_value(inventory.get_filter(1))
    end

    frame.add{
        type = "button",
        caption = { MOD .. ".apply-one" },
        tags = { mod = MOD, action = ACTION_APPLY_ONE },
    }
    frame.add{
        type = "button",
        caption = { MOD .. ".apply-all" },
        tags = { mod = MOD, action = ACTION_APPLY_ALL },
    }
end

--- @param wagon LuaEntity
--- @param all_wagons boolean
--- @return LuaEntity[]
local function target_wagons(wagon, all_wagons)
    if all_wagons and wagon.train then
        return wagon.train.cargo_wagons
    end
    return { wagon }
end

script.on_event(defines.events.on_gui_click, function(event)
    local element = event.element
    if not (element and element.valid) then return end

    local tags = element.tags
    if tags.mod ~= MOD then return end

    local player = game.get_player(event.player_index)
    if not player then return end

    local wagon = player.opened
    if not (wagon and wagon.object_name == "LuaEntity" and get_cargo_inventory(wagon)) then return end

    local selector = element.parent[SELECTOR]
    local filter = to_item_filter(selector and selector.elem_value)

    local refused = 0
    for _, target in pairs(target_wagons(wagon, tags.action == ACTION_APPLY_ALL)) do
        local inventory = get_cargo_inventory(target)
        if inventory then
            refused = refused + apply_filter(inventory, filter)
        end
    end

    if refused > 0 then
        player.create_local_flying_text{
            text = { MOD .. ".slots-refused", refused },
            create_at_cursor = true,
        }
    end
end)

script.on_event(defines.events.on_gui_opened, function(event)
    if event.gui_type ~= defines.gui_type.entity then return end

    local entity = event.entity
    if not (entity and entity.valid and entity.type == "cargo-wagon") then return end

    local player = game.get_player(event.player_index)
    if player then create_window(player, entity) end
end)

script.on_event(defines.events.on_gui_closed, function(event)
    local player = game.get_player(event.player_index)
    if player then destroy_window(player) end
end)
