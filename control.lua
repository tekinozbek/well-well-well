-- Well, Well, Well: a pumpjack built off an oil field pumps groundwater.
--
-- data-final-fixes.lua lets pumpjacks (mining drills that mine basic-fluid) be built anywhere. When
-- one is built with no fluid resource under it, on a surface with groundwater, a hidden infinite
-- water resource is put under it. The resource is removed again once no pumpjack stands on it.
--
-- storage.wells[registration_number] = { surface = LuaSurface, position = MapPosition }
--   one entry per pumpjack we put groundwater under, keyed by its on_object_destroyed registration

local GROUNDWATER = "well-well-well-groundwater"

---------------------------------------------------------------------------
-- Which pumpjacks and surfaces
---------------------------------------------------------------------------

local function is_pumpjack(prototype)
  return prototype.type == "mining-drill" and prototype.resource_categories["basic-fluid"] == true
end

local planets_cache
local function planets()
  if not planets_cache then
    planets_cache = {}
    for name in string.gmatch(settings.startup["well-well-well-planets"].value, "[^,%s]+") do
      planets_cache[name] = true
    end
  end
  return planets_cache
end

local function has_groundwater(surface)
  if surface.platform then return false end
  local planet = surface.planet
  if not planet then return true end
  return planets()[planet.name] == true
end

-- The square a drill mines, around its position.
local function mining_area(drill)
  local r = drill.prototype.get_mining_drill_radius(drill.quality)
  local p = drill.position
  return { { p.x - r, p.y - r }, { p.x + r, p.y + r } }
end

local function find_resources(surface, area)
  local groundwater, other = {}, false
  for _, res in pairs(surface.find_entities_filtered({ type = "resource", area = area })) do
    if res.name == GROUNDWATER then
      groundwater[#groundwater + 1] = res
    elseif res.prototype.resource_category == "basic-fluid" then
      other = true
    end
  end
  return groundwater, other
end

---------------------------------------------------------------------------
-- Adding and removing groundwater
---------------------------------------------------------------------------

local function track(drill)
  local reg = script.register_on_object_destroyed(drill)
  storage.wells[reg] = { surface = drill.surface, position = drill.position }
end

-- Puts groundwater under `drill` if it needs it. Returns false if it's off an oil field on a
-- surface without groundwater.
local function provide(drill)
  local surface = drill.surface
  local groundwater, other = find_resources(surface, mining_area(drill))
  if other then return true end
  if not has_groundwater(surface) then
    for _, res in pairs(groundwater) do res.destroy() end
    return false
  end
  if #groundwater == 0 then
    surface.create_entity({
      name = GROUNDWATER, position = drill.position,
      amount = prototypes.entity[GROUNDWATER].normal_resource_amount,
    })
    -- A drill only looks for resources when it's placed or moved, so "move" it where it is.
    drill.teleport(drill.position)
  end
  track(drill)
  return true
end

-- Removes the groundwater at `position` unless another pumpjack now stands on it (fast-replaced).
local function release(well)
  local surface = well.surface
  if not surface.valid then return end
  local p = well.position
  local area = { { p.x - 0.5, p.y - 0.5 }, { p.x + 0.5, p.y + 0.5 } }
  for _, drill in pairs(surface.find_entities_filtered({ type = "mining-drill", area = area })) do
    if is_pumpjack(drill.prototype) then return end
  end
  for _, res in pairs(surface.find_entities_filtered({ name = GROUNDWATER, area = area })) do
    res.destroy()
  end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local function on_built(event)
  local drill = event.entity or event.destination
  if not (drill and drill.valid and is_pumpjack(drill.prototype)) then return end
  if provide(drill) then return end
  local player = event.player_index and game.get_player(event.player_index)
  if player then
    player.create_local_flying_text({
      text = { "well-well-well.no-groundwater", drill.surface.planet and drill.surface.planet.prototype.localised_name or drill.surface.name },
      position = drill.position,
    })
  end
end

local function on_object_destroyed(event)
  local well = storage.wells[event.registration_number]
  if not well then return end
  storage.wells[event.registration_number] = nil
  release(well)
end

-- After a settings change or a mod update: fix every pumpjack and every groundwater resource.
local function refresh_all()
  storage.wells = {}
  for _, surface in pairs(game.surfaces) do
    for _, res in pairs(surface.find_entities_filtered({ name = GROUNDWATER })) do res.destroy() end
    for _, drill in pairs(surface.find_entities_filtered({ type = "mining-drill" })) do
      if is_pumpjack(drill.prototype) then provide(drill) end
    end
  end
end

local BUILT_FILTER = { { filter = "type", type = "mining-drill" } }
for _, name in pairs({
  "on_built_entity", "on_robot_built_entity", "on_space_platform_built_entity",
  "script_raised_built", "script_raised_revive", "on_entity_cloned",
}) do
  script.on_event(defines.events[name], on_built, BUILT_FILTER)
end
script.on_event(defines.events.on_object_destroyed, on_object_destroyed)

script.on_init(refresh_all)
script.on_configuration_changed(refresh_all)
