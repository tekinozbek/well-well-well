-- The groundwater under a pumpjack built off an oil field: a hidden, infinite fluid resource that
-- never runs low. control.lua places one under each such pumpjack and removes it with the pumpjack.

local rate = settings.startup["well-well-well-water-per-second"].value
local NORMAL = 100000 -- with minimum = normal the yield stays at 100 %

data:extend({
  {
    type = "resource",
    name = "well-well-well-groundwater",
    icon = "__base__/graphics/icons/fluid/water.png",
    flags = { "placeable-neutral", "not-on-map" },
    hidden = true,
    hidden_in_factoriopedia = true,
    category = "basic-fluid",
    infinite = true,
    minimum = NORMAL,
    normal = NORMAL,
    infinite_depletion_amount = 1,
    highlight = false,
    selectable_in_game = false,
    randomize_visual_position = false,
    minable = {
      mining_time = 1,
      results = { { type = "fluid", name = "water", amount = rate } },
    },
    collision_box = { { -0.1, -0.1 }, { 0.1, 0.1 } },
    stage_counts = { 0 },
    stages = {
      sheet = { filename = "__core__/graphics/empty.png", size = 1, frame_count = 1, variation_count = 1 },
    },
  },
})
