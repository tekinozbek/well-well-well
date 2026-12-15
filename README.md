# Well, Well, Well

A Factorio 2.1 mod that lets you build a pumpjack anywhere on land. Off an oil field it pumps
**groundwater**: 100 water per second, a twelfth of an offshore pump, but anywhere you like.

It's still the vanilla pumpjack, with no new item or recipe. It uses 90 kW and takes modules,
and speed modules and mining productivity research raise the water it pumps. On an oil field it
pumps crude oil exactly as before.

Groundwater is found on Nauvis and Gleba (and on surfaces that aren't planets, such as editor
surfaces). On other planets and on space platforms, a pumpjack off an oil field does nothing.

## Settings

Both are startup settings:

- **Groundwater per second**: how much water each pumpjack pumps, before modules and mining
  productivity (default 100).
- **Planets with groundwater**: a comma-separated list of planet names (default `nauvis, gleba`).

## How it works

Factorio 2.1 lets a mining drill be built without resources under it. The mod turns that on for
pumpjacks, and when one is built off an oil field it puts a hidden, never-ending water resource
under it, which goes away again with the pumpjack.

## Tests

`bash tests/run.sh` runs a separate headless Factorio with a test harness that builds pumpjacks on
and off oil and measures what they pump. `SPACE_AGE=1` also checks Vulcanus.

## License

MIT, see `LICENSE`.
