local MOD = "quick-wagon-filter"

local FRAME = MOD .. "-frame"
-- Child names only need to be unique inside our frame.
local PICKER_FLOW = "picker"
local SELECTOR = "selector"
local ANY_QUALITY = "any-quality"

local ACTION_APPLY = "apply"
local ACTION_CLEAR = "clear"
local SCOPE_WAGON = "wagon"
local SCOPE_TRAIN = "train"

---------------------------------------------------------------------------
-- Filters
---------------------------------------------------------------------------

--- Returns a comparable copy of a filter: no quality means "any quality",
--- in which case the comparator is irrelevant and dropped.
--- @param filter ItemFilter?
--- @return ItemFilter?
local function normalize(filter)
    if not filter then return nil end
    if type(filter) == "string" then
        return { name = filter, quality = "normal", comparator = "=" }
    end
    if not filter.quality then
        return { name = filter.name }
    end
    return { name = filter.name, quality = filter.quality, comparator = filter.comparator or "=" }
end

--- Returns the filter of the first filtered slot, so filtering a single slot
--- by hand and clicking "apply" spreads it to the whole wagon or train.
--- @param inventory LuaInventory
--- @return ItemFilter?
local function first_filter(inventory)
    for i = 1, #inventory do
        local filter = inventory.get_filter(i)
        if filter then return normalize(filter) end
    end
    return nil
end

--- Sets the filter on every slot. Returns how many slots refused it
--- (a slot holding a different item cannot be filtered).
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

---------------------------------------------------------------------------
-- Wagons
---------------------------------------------------------------------------

--- @param wagon LuaEntity?
--- @return LuaInventory?
local function get_cargo_inventory(wagon)
    if not (wagon and wagon.valid and wagon.type == "cargo-wagon") then return nil end
    return wagon.get_inventory(defines.inventory.cargo_wagon)
end

--- @param player LuaPlayer
--- @return LuaEntity?
local function get_opened_wagon(player)
    local opened = player.opened
    if opened and opened.object_name == "LuaEntity" and get_cargo_inventory(opened) then
        return opened --[[@as LuaEntity]]
    end
end

--- @param wagon LuaEntity
--- @param scope string
--- @return LuaEntity[]
local function target_wagons(wagon, scope)
    if scope == SCOPE_TRAIN and wagon.train then
        return wagon.train.cargo_wagons
    end
    return { wagon }
end

---------------------------------------------------------------------------
-- GUI
---------------------------------------------------------------------------

--- @param player LuaPlayer
--- @return LuaGuiElement?
local function get_frame(player)
    return player.gui.relative[FRAME]
end

--- @param player LuaPlayer
local function destroy_window(player)
    local frame = get_frame(player)
    if frame then frame.destroy() end
end

--- Builds the filter described by the GUI, or nil when no item is selected.
--- The comparator read from the wagon is kept as long as the item and
--- quality are unchanged, so re-applying never silently narrows a filter.
--- @param frame LuaGuiElement
--- @return ItemFilter?
local function read_filter(frame)
    local picker = frame[PICKER_FLOW]
    local selector = picker[SELECTOR]
    local value = selector.elem_value --[[@as {name: string, quality: string}?]]
    if not value then return nil end

    if picker[ANY_QUALITY].state then
        return { name = value.name }
    end

    local initial = selector.tags
    local comparator = "="
    if initial.name == value.name and initial.quality == value.quality and initial.comparator then
        comparator = initial.comparator --[[@as string]]
    end
    return { name = value.name, quality = value.quality, comparator = comparator }
end

--- Apply buttons are only usable once an item is selected.
--- @param frame LuaGuiElement
local function refresh_buttons(frame)
    local has_item = frame[PICKER_FLOW][SELECTOR].elem_value ~= nil
    for _, child in ipairs(frame.children) do
        if child.tags.action == ACTION_APPLY then
            child.enabled = has_item
        end
    end
end

--- @param frame LuaGuiElement
--- @param action string
--- @param scope string
local function add_button(frame, action, scope)
    frame.add{
        type = "button",
        caption = { MOD .. "." .. action .. "-" .. scope },
        tags = { action = action, scope = scope },
    }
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

    -- Pre-fill with the first filtered slot
    local inventory = get_cargo_inventory(wagon)
    local current = inventory and first_filter(inventory)

    local picker = frame.add{ type = "flow", name = PICKER_FLOW, direction = "horizontal" }
    picker.style.vertical_align = "center"

    local selector = picker.add{
        type = "choose-elem-button",
        name = SELECTOR,
        elem_type = "item-with-quality",
        tooltip = { MOD .. ".select-item" },
    }
    if current then
        selector.elem_value = { name = current.name, quality = current.quality or "normal" }
        selector.tags = { name = current.name, quality = current.quality, comparator = current.comparator }
    end

    picker.add{
        type = "checkbox",
        name = ANY_QUALITY,
        caption = { MOD .. ".any-quality" },
        tooltip = { MOD .. ".any-quality-tooltip" },
        -- Default to "any quality" (the pre-2.0 behaviour) unless the wagon says otherwise
        state = not (current and current.quality),
    }

    add_button(frame, ACTION_APPLY, SCOPE_WAGON)
    add_button(frame, ACTION_APPLY, SCOPE_TRAIN)
    frame.add{ type = "line", direction = "horizontal" }
    add_button(frame, ACTION_CLEAR, SCOPE_WAGON)
    add_button(frame, ACTION_CLEAR, SCOPE_TRAIN)

    refresh_buttons(frame)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

script.on_event(defines.events.on_gui_click, function(event)
    local element = event.element
    if not (element and element.valid and element.get_mod() == script.mod_name) then return end

    local action = element.tags.action
    if action ~= ACTION_APPLY and action ~= ACTION_CLEAR then return end

    local player = game.get_player(event.player_index)
    if not player then return end
    local wagon = get_opened_wagon(player)
    local frame = get_frame(player)
    if not (wagon and frame) then return end

    local filter = nil -- nil clears
    if action == ACTION_APPLY then
        filter = read_filter(frame)
        if not filter then return end
    end

    local refused = 0
    for _, target in ipairs(target_wagons(wagon, element.tags.scope --[[@as string]])) do
        local inventory = get_cargo_inventory(target)
        if inventory then
            refused = refused + apply_filter(inventory, filter)
        end
    end

    if refused > 0 then
        player.print({ MOD .. ".slots-refused", refused })
    end
end)

script.on_event(defines.events.on_gui_elem_changed, function(event)
    local element = event.element
    if not (element and element.valid and element.get_mod() == script.mod_name) then return end
    if element.name ~= SELECTOR then return end

    local player = game.get_player(event.player_index)
    local frame = player and get_frame(player)
    if frame then refresh_buttons(frame) end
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
