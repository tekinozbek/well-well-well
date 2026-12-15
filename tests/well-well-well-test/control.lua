-- Builds powered pumpjacks on and off oil, on Nauvis (and on Vulcanus with Space Age), counts what
-- each one pumps over MEASURE ticks, and checks removal and fast-replacing. Results go to
-- script-output/well-well-well-test.txt and the log; the last line is "RESULT PASS" or "RESULT FAIL".

local OUT = "well-well-well-test.txt"
local GROUNDWATER = "well-well-well-groundwater"
local WARMUP, MEASURE = 60, 600

local lines = {}
local ok = true
local function say(s)
  lines[#lines + 1] = s
  log(s)
  helpers.write_file(OUT, table.concat(lines, "\n") .. "\n")
end
local function check(cond, what)
  say((cond and "PASS " or "FAIL ") .. what)
  if not cond then ok = false end
end

local function clear(s, x0, x1)
  s.request_to_generate_chunks({ (x0 + x1) / 2, 0 }, 3)
  s.force_generate_chunk_requests()
  local tiles = {}
  for x = x0, x1 do
    for y = -8, 8 do tiles[#tiles + 1] = { name = s.name == "nauvis" and "grass-1" or "volcanic-ash-flats", position = { x, y } } end
  end
  s.set_tiles(tiles)
  for _, e in pairs(s.find_entities_filtered({ area = { { x0, -8 }, { x1, 8 } } })) do
    if e.type ~= "character" then e.destroy() end
  end
end

local function make(s, name, x, y, extra)
  local spec = { name = name, position = { x, y }, force = "player" }
  for k, v in pairs(extra or {}) do spec[k] = v end
  local e = s.create_entity(spec)
  assert(e, "could not place " .. name .. " on " .. s.name .. " at " .. x .. "," .. y)
  if e.type ~= "resource" then script.raise_script_built({ entity = e }) end
  return e
end

-- A pumpjack centred on (x + 0.5, 0.5) with its own pole and power source.
local function powered_pumpjack(s, x)
  make(s, "medium-electric-pole", x + 2.5, 2.5)
  local src = make(s, "electric-energy-interface", x + 4, 4)
  src.power_production = 1e5
  src.electric_buffer_size = 1e9
  src.energy = 1e9
  return make(s, "pumpjack", x + 0.5, 0.5)
end

local function groundwater_at(s, x)
  return s.count_entities_filtered({ name = GROUNDWATER, area = { { x, 0 }, { x + 1, 1 } } })
end

local state

local function setup()
  local rate = settings.startup["well-well-well-water-per-second"].value
  local n = game.surfaces.nauvis
  clear(n, -10, 60)
  state = { rate = rate, cases = {} }
  local function case(name, drill, fluid, per_second)
    state.cases[#state.cases + 1] = { name = name, drill = drill, fluid = fluid, expect = per_second * MEASURE / 60, got = {} }
  end

  case("off oil on nauvis pumps water", powered_pumpjack(n, 0), "water", rate)

  make(n, "crude-oil", 10.5, 0.5, { amount = 300000 }) -- 100 % yield: 10 crude/s
  local on_oil = powered_pumpjack(n, 10)
  case("on oil pumps crude", on_oil, "crude-oil", 10)
  check(groundwater_at(n, 10) == 0, "no groundwater added under a pumpjack on oil")

  -- Removed without an event: the groundwater must go anyway.
  local gone = powered_pumpjack(n, 20)
  check(groundwater_at(n, 20) == 1, "groundwater added under a pumpjack off oil")
  gone.destroy()
  state.removed_x = 20

  -- Fast-replaced in place: the old one goes, a new one is built on the same spot.
  local old = powered_pumpjack(n, 30)
  old.destroy()
  case("replaced in place still pumps water", make(n, "pumpjack", 30.5, 0.5), "water", rate)
  state.replaced_x = 30

  if script.active_mods["space-age"] then
    local v = game.planets.vulcanus.create_surface()
    clear(v, -10, 10)
    case("off oil on vulcanus pumps nothing", powered_pumpjack(v, 0), "water", 0)
    check(groundwater_at(v, 0) == 0, "no groundwater added on vulcanus")
  end
end

local function measure()
  for _, c in pairs(state.cases) do
    for _, fluid in pairs(c.drill.clear_fluids()) do
      c.got[fluid.name] = (c.got[fluid.name] or 0) + fluid.amount
    end
  end
end

local function report()
  say("rate setting: " .. state.rate .. " water/s")
  for _, c in pairs(state.cases) do
    local got = c.got[c.fluid] or 0
    local others = 0
    for name, amount in pairs(c.got) do if name ~= c.fluid then others = others + amount end end
    local close = (c.expect == 0 and got == 0) or (math.abs(got - c.expect) <= 0.15 * c.expect)
    check(close and others == 0, string.format("%s: %.0f %s in %d ticks (expected %.0f), other fluids %.0f",
      c.name, got, c.fluid, MEASURE, c.expect, others))
  end
  local n = game.surfaces.nauvis
  check(groundwater_at(n, state.removed_x) == 0, "groundwater removed with its pumpjack")
  check(groundwater_at(n, state.replaced_x) == 1, "groundwater kept under a replaced pumpjack")
  say(ok and "RESULT PASS" or "RESULT FAIL")
end

script.on_event(defines.events.on_tick, function(event)
  if event.tick == 1 then
    local success, err = pcall(setup)
    if not success then say("FAIL setup: " .. tostring(err)); say("RESULT FAIL"); script.on_event(defines.events.on_tick, nil) end
  elseif event.tick == 1 + WARMUP then
    for _, c in pairs(state.cases) do c.got = {}; c.drill.clear_fluids() end
  elseif event.tick > 1 + WARMUP and event.tick <= 1 + WARMUP + MEASURE then
    measure()
  elseif event.tick == 2 + WARMUP + MEASURE then
    report()
    script.on_event(defines.events.on_tick, nil)
  end
end)
