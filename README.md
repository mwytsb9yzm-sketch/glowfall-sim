# Glowfall Simulator

Collect glowing shards across four colour-graded zones, sell them at the Altar, upgrade your bag and magnet, adopt pets (bought directly, no random eggs) and rebirth for permanent multipliers.

## What's in this folder

- `GlowfallSimulator.rbxlx` is the place file. Open it in Roblox Studio with **File > Open from File**.
- `src/` holds all the code, as a [Rojo](https://rojo.space) project (`default.project.json`). Use it to keep the code in this repository and sync it into Studio with `rojo serve`.
- The map, lighting and UI are all built by code when the game starts, so press **Play** to see the world. In Edit mode the place looks empty.

## Setup (about 15 minutes)

1. Open `GlowfallSimulator.rbxlx` in Roblox Studio, then **File > Publish to Roblox** as a new experience.
2. **Game Settings > Security**: turn on **Enable Studio Access to API Services**, so saving works in Studio.
3. In the [Creator Hub](https://create.roblox.com), open the experience, go to **Monetization**, and create these Game Passes and Developer Products. The prices below are suggestions.
4. Paste each ID into `ReplicatedStorage > Shared > Config` (`src/shared/Config.luau`). Any item left at `0` shows "not set up yet" instead of a purchase prompt.
5. To test pass perks in Studio, set `Config.StudioOwnsAllPasses = true`. Set it back to `false` before publishing.
6. Make an icon and thumbnails. The intro camera shots are good places to take screenshots from.
7. Max players: 12-16.

### Game Passes
| Config key | Name | Suggested price |
| --- | --- | --- |
| `VIP` | VIP | R$ 349 |
| `DoubleShards` | 2x Shards | R$ 199 |
| `InfiniteBag` | Infinite Bag | R$ 449 |
| `AutoSell` | Auto Sell | R$ 149 |
| `SwiftBoots` | Swift Boots | R$ 99 |

### Developer Products
| Config key | Name | Suggested price |
| --- | --- | --- |
| `Boost15` | 2x Coins (15 min) | R$ 29 |
| `Boost60` | 2x Coins (1 hour) | R$ 79 |
| `CoinsSmall` | Coin Pouch | R$ 49 |
| `CoinsMedium` | Coin Chest | R$ 199 |
| `CoinsLarge` | Coin Vault | R$ 799 |
| `StarterPack` | Starter Pack | R$ 99 |

## Lighting

- Golden-hour key light with a cool violet sky fill
- Four zones, each with its own colour grade and haze (the screen eases between them as you walk)
- The Sell Altar is the hero object: brightest light, three rim lights, spinning gem
- Intro establishing shot that teases every zone you can unlock

Lighting Technology is set to **Future** in the place file. Each zone's colour grade and the intro shots are set in the server code, so they're easy to tweak.

## Before you advertise (from the top Roblox dev videos)

- Playtest with friends and fix the bugs first. Roblox judges a game partly on its first ad results.
- Test on a phone (Studio: **Test > Device**). Mobile problems are the top cause of dislikes.
- Ads: try a few days at a small daily budget, then watch Day 1 / Day 7 retention and average play time in Analytics before spending more.
- Update quickly while the game is growing.

## Code map

- `src/server/Main.server.luau` sets up lighting, data, the game loop and purchase handling.
- `src/server/DataService.luau` handles saving (retries, autosave, shutdown save, and never overwrites a save that failed to load).
- `src/server/MonetizationService.luau` handles game passes, developer products (with safe receipt processing) and timed boosts.
- `src/server/MapKit.luau` and `LightingKit.luau` hold the world-building and lighting helpers.
- `src/client/` has the HUD, shops, intro cinematic (`Cinematic.luau`) and UI kit (`UIKit.luau`).

## v2 changes (graphics, UI and performance overhaul)

- Lights cut from 129 to 40, shadow-casting lights from 69 to 1 (one hero light on the altar); small/neon parts no longer cast shadows.
- Terrain grass meadow, fireflies, god-ray beams over the Sell Altar, highlighted shop stands, fuller trees.
- Brand-new UI: animated coin and rebirth counters with a + store shortcut, bag bar with full warning, emoji tile menu, store cards with BEST/POPULAR badges, greyed-out items you can't afford yet, responsive scaling for phones.
- Simulated headlessly against a mock Roblox engine: zero script errors, every button pressed, every game pass and product purchase checked (including duplicate receipts).

## v3 changes (retention + polish)

- Free **Gifts** menu: playtime gifts unlock after 2 to 40 minutes in a session, with a red badge on the tile when one is ready. Claims are checked on the server, so they can't be cheated.
- Keeps Glowfall's own daily chest (no duplicate calendar).
- Every pet now has its own look: fox tail and ears, owl wings and beak, mossy rocks for the golem, drake horns and glowing wings, whale fin and star spots, phoenix fire wings. Only the two rarest pets carry a light.
- Confetti burst on big wins (finishing, escaping, surviving, rebirthing).
- Reward amounts live in `Config.Rewards` (src/shared/Config.luau). Keep them well below your Robux packs.
- Re-tested in the headless simulator: zero script errors; gifts can't be claimed early, twice, or with bad input; the daily reward only works once per day.

## v4 changes (launch readiness)

- **See HANDOFF.md** for a step-by-step publish guide for a Roblox developer: which IDs to create, a test checklist and Roblox's launch requirements.
- Session-locked saving: server hopping can no longer load an old save. Older saves upgrade automatically.
- Every remote is rate-limited and error-safe.
- Settings menu (gear, top-right): low-graphics mode, sound on/off, guide path on/off, and a box for redeem codes.
- Redeem codes, badge hooks, and Roblox analytics (onboarding funnel and economy events).
- Fixed: turning a setting off didn't save.
