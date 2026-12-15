-- Let every pumpjack (any mining drill that mines basic-fluid) be built off a resource. Done last so
-- pumpjacks from other mods are included.
for _, drill in pairs(data.raw["mining-drill"]) do
  for _, category in pairs(drill.resource_categories or {}) do
    if category == "basic-fluid" then
      drill.require_resources_to_place = false
      break
    end
  end
end
