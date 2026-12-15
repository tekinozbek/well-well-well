data:extend({
  {
    type = "int-setting",
    name = "well-well-well-water-per-second",
    setting_type = "startup",
    default_value = 100,
    minimum_value = 1,
    maximum_value = 1000,
    order = "a",
  },
  {
    type = "string-setting",
    name = "well-well-well-planets",
    setting_type = "startup",
    default_value = "nauvis, gleba",
    allow_blank = true,
    order = "b",
  },
})
