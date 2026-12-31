# Star Smuggler mechanics

The native Mac entry point at 0x100009360 starts .NET. The game methods below use relative virtual addresses in StarSmuggler.dll. The managed listing and the original C# agree on the trading and travel rules. Evidence ev_dc36ab378e07f036164e77861ce0b6b0331729bf38b7e1d3a893163452b3ce72.

| Group | Rule | Value | Source |
|---|---|---|---|
| start | starting credits | 500 | GameManager.cs StartNewGame (managed RVA 0x2ab0) |
| start | cargo capacity | 30 | GameManager.cs StartNewGame (managed RVA 0x2ab0) |
| start | starting cargo | 0 | GameManager.cs StartNewGame (managed RVA 0x2ab0) |
| travel | same zone fuel | 15 | Godot fuel units using original GetTravelCost values |
| travel | adjacent zone fuel | 17 | Godot fuel units using original GetTravelCost values |
| travel | two zone fuel | 38 | Godot fuel units using original GetTravelCost values |
| travel | current port fuel | 0 | Godot fuel units using original GetTravelCost values |
| travel | same zone duration | 3 | Screens/TravelAnimationScreen.cs Refresh and Update (RVAs 0x8204 and 0x8408) |
| travel | adjacent zone duration | 7.5 | Screens/TravelAnimationScreen.cs Refresh and Update (RVAs 0x8204 and 0x8408) |
| travel | two zone duration | 12 | Screens/TravelAnimationScreen.cs Refresh and Update (RVAs 0x8204 and 0x8408) |
| travel | skip delay | 1 | Screens/TravelAnimationScreen.cs Refresh and Update (RVAs 0x8204 and 0x8408) |
| travel | ship frames | 6 | Screens/TravelAnimationScreen.cs LoadContent |
| travel | ship animation rate | 8 | Screens/TravelAnimationScreen.cs LoadContent |
| travel | average ship speed during crossing | (viewport width + 2 × frame width) / travel duration | Screens/TravelAnimationScreen.cs Refresh |
| travel | visible crossing | 80% linear progress + 20% smoothstep, preserving exit and arrival times | scripts/bridge.gd |
| market | local goods | 4 | GameManager.cs LoadGoodsForCurrentPort and UpdatePrices (RVAs 0x2c28 and 0x2eb8) |
| market | imported goods | 2 | GameManager.cs LoadGoodsForCurrentPort and UpdatePrices (RVAs 0x2c28 and 0x2eb8) |
| market | market refresh jumps | 4 | GameManager.cs LoadGoodsForCurrentPort and UpdatePrices (RVAs 0x2c28 and 0x2eb8) |
| market | price variance | 0.3 | GameManager.cs LoadGoodsForCurrentPort and UpdatePrices (RVAs 0x2c28 and 0x2eb8) |
| market | minimum price | 1 | GameManager.cs LoadGoodsForCurrentPort and UpdatePrices (RVAs 0x2c28 and 0x2eb8) |
| markup | Common Inner | 0 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| markup | Common Outer | 0.5 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| markup | Common Fringe | 2 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| markup | MidTier Inner | 0.5 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| markup | MidTier Outer | 0 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| markup | MidTier Fringe | 1 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| markup | Exotic Inner | 2 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| markup | Exotic Outer | 0.5 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| markup | Exotic Fringe | 0 | GameManager.cs GetItemMarkup (RVA 0x281c) |
| ports | Mercury Foundry Complex | Inner | Ports/PortsDatabase.cs |
| ports | Venus Sky Habitats | Inner | Ports/PortsDatabase.cs |
| ports | Luna Central Station | Inner | Ports/PortsDatabase.cs |
| ports | New Lagos, Mars | Inner | Ports/PortsDatabase.cs |
| ports | Ceres Free Port | Outer | Ports/PortsDatabase.cs |
| ports | Europa Ice Docks | Outer | Ports/PortsDatabase.cs |
| ports | Titan Outpost | Outer | Ports/PortsDatabase.cs |
| ports | Pluto Relic Vault | Fringe | Ports/PortsDatabase.cs |
| ports | Kuiper Flotilla | Fringe | Ports/PortsDatabase.cs |
| base prices | Synthspice | 40 | Items/ItemsDatabase.cs |
| base prices | Reclaimed Alloys | 30 | Items/ItemsDatabase.cs |
| base prices | Stimpatches | 55 | Items/ItemsDatabase.cs |
| base prices | Holochips | 25 | Items/ItemsDatabase.cs |
| base prices | Plasteel Scraps | 35 | Items/ItemsDatabase.cs |
| base prices | Medigel | 50 | Items/ItemsDatabase.cs |
| base prices | Neurodust | 150 | Items/ItemsDatabase.cs |
| base prices | Void Silk | 220 | Items/ItemsDatabase.cs |
| base prices | Quantum Seeds | 280 | Items/ItemsDatabase.cs |
| base prices | Neural Implants | 320 | Items/ItemsDatabase.cs |
| base prices | Grav Crystals | 200 | Items/ItemsDatabase.cs |
| base prices | Biofoam | 260 | Items/ItemsDatabase.cs |
| base prices | Enceladite | 800 | Items/ItemsDatabase.cs |
| base prices | Cryobloom Spores | 950 | Items/ItemsDatabase.cs |
| base prices | Temporal Relics | 1200 | Items/ItemsDatabase.cs |
| base prices | Darkmatter Shards | 1400 | Items/ItemsDatabase.cs |
| base prices | Starlight Essence | 1800 | Items/ItemsDatabase.cs |
| base prices | Aetherium Core | 4000 | Items/ItemsDatabase.cs |
| events | arrival event chance | 0.3 | GameManager.cs TriggerRandomEvent (RVA 0x2d90) |
| events | event types | 7 | Events/EventDatabase.cs |
| events | Customs Shake-Down base minimum | 25 | Events/EventDatabase.cs |
| events | Customs Shake-Down base maximum | 100 | Events/EventDatabase.cs |
| events | Customs Shake-Down wealth minimum | 0.05 | Events/EventDatabase.cs |
| events | Customs Shake-Down wealth maximum | 0.15 | Events/EventDatabase.cs |
| events | Pirate Ambush base minimum | 50 | Events/EventDatabase.cs |
| events | Pirate Ambush base maximum | 200 | Events/EventDatabase.cs |
| events | Pirate Ambush wealth minimum | 0.1 | Events/EventDatabase.cs |
| events | Pirate Ambush wealth maximum | 0.25 | Events/EventDatabase.cs |
| events | Engine Malfunction base minimum | 100 | Events/EventDatabase.cs |
| events | Engine Malfunction base maximum | 300 | Events/EventDatabase.cs |
| events | Engine Malfunction wealth minimum | 0.08 | Events/EventDatabase.cs |
| events | Engine Malfunction wealth maximum | 0.2 | Events/EventDatabase.cs |
| events | Crew Mutiny base minimum | 50 | Events/EventDatabase.cs |
| events | Crew Mutiny base maximum | 150 | Events/EventDatabase.cs |
| events | Crew Mutiny wealth minimum | 0.06 | Events/EventDatabase.cs |
| events | Crew Mutiny wealth maximum | 0.18 | Events/EventDatabase.cs |
| events | Merchant Strike multiplier | 2 | Events/EventDatabase.cs |
| events | Market Glut divisor | 2 | Events/EventDatabase.cs |
| events | Lost Cargo units | 1 | Events/EventDatabase.cs |
| trade | initial quantity | 1 | UI/NumericInput.cs |
| trade | strike ratio | 2 | Screens/TradeScreen.cs GetPriceColor |
| trade | strike tolerance | 0.3 | Screens/TradeScreen.cs GetPriceColor |
| trade | glut ratio | 0.5 | Screens/TradeScreen.cs GetPriceColor |
| trade | glut tolerance | 0.2 | Screens/TradeScreen.cs GetPriceColor |
| trade | bargain ratio | 0.8 | Screens/TradeScreen.cs GetPriceColor |
| trade | expensive ratio | 1.3 | Screens/TradeScreen.cs GetPriceColor |
| menu | new game delay | 0.3 | Screens/MainMenuScreen.cs |
| audio | music gain | 1.0 | Audio/AudioManager.cs |
| audio | sfx gain | 0.5 | Audio/AudioManager.cs |
| audio | music fade rate | 0.5 | Audio/AudioManager.cs |
| controls | menu or resume | Escape | Game1.cs |
| controls | choose and trade | Left mouse click | Screens/TradeScreen.cs |
| controls | skip travel | Space or Enter | Screens/TravelAnimationScreen.cs |
| controls | restart when stranded | Enter | Screens/GameOverScreen.cs |
| travel | tank capacity | 100 | Godot refuelling |
| travel | fuel price | 1 | Godot credits per unit |

New games start at one of four equally likely Inner ports. Price anchors are truncated integers, base × (1 + zone markup + uniform variance). Each unit occupies one slot. Purchases require credits, supply and space. Sales require owned units and remaining demand.

## Living markets

- `data/markets.json` assigns each port two permanent local exports and regular buyers. Each four-jump rotation chooses two more local products and two imports without replacement. Each other tier contributes two candidates to the import pool. All six offers accept sales while bids last. Regular buyers and temporary orders can accept other cargo through the manifest.
- The nine rotation clocks are staggered by catalogue index. On rotation each anchor moves halfway toward a fresh zone-based quote, rounded to the nearest credit. Every completed jump advances all ports, including ones the player has never seen. A staged or cancelled journey cannot change the live markets.
- Independent stock and buyer limits start at 12–24 Common, 6–12 MidTier and 2–6 Exotic units. Both recover 25% of their respective limits per jump, rounded up and capped. Unlisted products retain their records. Aetherium Core supply and demand each recover to one only at rotation.
- Price each unit before decrementing its side. Above 50% of normal depth use the normal quote. At 50% or less add 10% for purchases or subtract 10% for sales. At 20% or less use 25% instead. Round down with a one-credit floor. A ten-unit bid starting at 100 pays 5 × 100 + 3 × 90 + 2 × 75 = 920. The same calculation determines bulk previews, affordable quantities, realised margins, remote hold estimates and stranded checks.
- Reports are free on visiting a port. A remote report costs 10 credits and cannot consume the cash needed for the cheapest minimum refill. A second report in the same jump is disabled. The free board lists regular exports, buyers, fuel, rotation timing and a public bulletin. Browsing uses neither random stream.
- `data/market_events.json` controls one bulletin at a time. Forecasts begin one jump before activation. The Europa epidemic and Venus festival restore bids on activation and add temporary buyers. The Mercury shutdown caps affected supply at half, rounded up. Each event multiplies local quotes for its named goods. The next bulletin is drawn from the other events at expiry.
- Apply the bulletin factor and then the most recent strike or glut per product. Cap the combined multiplier at 250% before applying depth bands. Strikes and gluts last three jumps. Repeated effects replace one another. Expiration leaves the underlying anchor and actual inventory intact.
- Emergency sales consider only cargo left after allocating regular bids. If normal sales and cash fall short of the minimum refill, offer the fewest surplus units that can bridge the gap. Salvage pays 20% of the lesser of base price and local anchor, floored to one credit. The player must confirm. Cash proceeds do not automatically buy fuel. Without enough combined value the voyage ends.

Report purchases, confirmed emergency sales, refills, Done and completed flights autosave. A flight commits its fuel consumption, port, stock, jump counter, price refresh, event and stranded check in that order. With zero heat and no controlled cargo, the seven events are equally likely once triggered. Monetary losses use the greater of the uniform integer base and truncated wealth share, limited by available cash. A strike applies a double-price factor to the six offers, glut applies a half-price factor to one, and lost cargo removes one randomly selected unit.

Godot usability changes include visible quantity controls, keyboard navigation, clear unavailable actions, location-specific backdrops and an explicit cargo readout. Save files preserve the visit inventory, event and jump counter. The stranded check uses the combined cash and local liquidation value to avoid ending a recoverable run. The game has one open-ended trading mode with no combat or direct flight controls.

## Encounter choices

Each departure stages one trip using the existing 30% roll, after updating all markets. The fuel debit and outcome commit once at docking, after the player resolves the encounter. Skipping only advances the animation. Pausing preserves the offer, including the named cargo unit. The completed save contains the recap.

| Encounter | Timing | Action | Chance | Success cost | Failure cost |
| --- | --- | --- | --- | --- | --- |
| Pirate Ambush | Flight | Escape | 1/2 | Free | Bill plus one displayed unit, or twice the bill with no cargo |
| Engine Malfunction | Flight | Patch | 3/5 | 50% | 175% |
| Crew Mutiny | Flight | Negotiate | 3/4 | 75% | 175% |
| Customs Shake-Down | Port | Bluff | 1/3 | Free | 150% |

The guaranteed payment is the original cash-limited bill. Multiply that bill by the listed percentage, round down and cap the result at available cash. The player can still take the risk when cash cannot cover the full penalty. Only show Continue if all outcomes are identical, including cargo. Lost Cargo appears in transit. Merchant Strike and Market Glut appear at port. These three events retain their automatic effects.

## Trading intelligence (Godot Phase 1)

The original zone markups, variance and encounter chances remain in effect. The table above records the original constants. The following interface and persistence rules supersede the original marker heuristics and fixed stranding threshold.

- The trader compares prices to the truncated base price with the current zone markup. The percentage rounds to the nearest whole percent. The last actual strike or glut affecting each port and item supplies its badge until its expiry. Older saves without this information show percentages alone.
- Browsing defaults to the least fuel-intensive other port in catalogue order without consuming any random draws.
- Each commodity tracks known acquisition cost and known units. Partial sales and losses remove the proportional cost rounded down, leaving any remainder with the last units. Imported unknown-cost units leave first. A sale involving unknown units is excluded from known margin. The manifest uses executable local bids. The ledger separates trading margin, travel spending, encounter payments and units lost.
- Version 4 and later saves preserve market records, observations, the bulletin, both random streams, fuel, totals, the latest 50 entries, event badges, and completed jumps. Cargo key order is preserved for deterministic random losses. Loading v1 or MonoGame cargo starts statistics from import and leaves historical cost unknown. Existing v2 travel spending carries over. The original Godot slot is backed up before upgrade.

When upgrading, initialise market records from the saved prices and preserve the current six listings until their next rotation. Previously sellable units have full-price bids until departure. Existing strike and glut factors are removed from the saved anchors before reapplying them as temporary effects. Version 3 tank levels survive migration. Original slots receive a versioned backup before replacement.

## Fuel and travel

New voyages and upgrades from pre-fuel active voyages start with a full 100-unit tank, separate from cargo. Older game-over slots stay ended. Every port sells whole units at 1 credit each. Maximum purchase is the lesser of free tank capacity and affordable units. Refuelling never advances a jump or rolls an event.

Only fuel gates travel. The destination screen previews consumption and the remaining tank. No credits are charged for flying. After docking, the minimum refill cost is the shortfall to the least expensive route in fuel units multiplied by the unit price. Check legal bids, emergency sale, available black market proceeds and equipment resale before ending a voyage.

## Smuggling (Godot Phase 3)

- `data/laws.json` defaults to legal. Port rules override zone rules per commodity and action. Check export at origin, import at arrival and sale separately. A 25 CR permit purchased at launch covers all restricted crossings and restricted sales of those units at arrival. It expires for travel on docking. Sale clearance ends when the units leave the hold or the ship departs. Prohibition takes priority. The normal assortment skips goods with sale controls. Previously saved listings remain visible but cannot bypass the law.
- Travel still consumes 15, 17 or 38 fuel and advances markets once. Previewing a permit or cancelling a launch costs nothing. The encounter roll remains 30%. Customs weight is 1 + twice the number of distinct import/export controlled products + floor(heat / 10). Each other event weighs one. The per-flight inspection probability is 30% × weight / (6 + weight). A permit protects units without hiding cargo.
- With exposed cargo, surrender loses only those units. A 20 CR bribe succeeds two times in three. Forgery costs nothing to attempt and succeeds one time in three. Failure seizes exposed units, adds 15 heat and fines half their total catalogue base value rounded up, capped at cash remaining after the bribe. Fully declared shipments can show documents. Ordinary travellers still face the original shake-down. Pirates and Lost Cargo sample individual units so nine units of one product and one of another give 90/10 exposure instead of 50/50.
- Luna, Titan and Kuiper have brokers. Each buys up to five units per commodity, recovering one per jump. Apply 145% of the live local quote for banned sales or 50% otherwise, floor to at least one credit, then deduct 10% commission rounded down per unit. Broker trades use independent demand and net proceeds for margin. They autosave. Salvage excludes prohibited and uncleared units. When legal rescue fails, only units beyond normal bids count toward broker rescue. Fuel must still be purchased separately.
- Heat stays between 0 and 100. Each illicit order adds 8 and a crossing with no exposed cargo removes 5. Reputation ranges from −100 to 100. Ordinary sales earn one point per unit and illicit sales lose two per unit. At +4 regular buyers offer tips when bids exist. At −4 brokers share a tip.
- Version 5 and later persist heat, reputation, broker usage, sale clearance and legacy protection alongside the full market and fuel state. A versioned backup precedes upgrading. Earlier saves and MonoGame imports start neutral with one automatic declaration for the units already aboard. Normal sales and losses consume protected units first. Customs takes exposed units first, including their known cost basis. The declaration expires on the first completed flight.

### Balance check

Run `godot --headless --script res://tests/smuggling_check.gd -- 1000` to compare single-unit flights with 500 starting credits. The legal route is Ceres to Mars, the permit route is Titan to Luna and the three illicit strategies fly Ceres to Luna. Net cash includes actual fees, losses, permit costs and replacement fuel. The permitted cargo costs more to acquire. These are opening-flight comparisons. They do not measure repeated routes at high heat.

## Ship progression (Godot Phase 4)

### Hulls and equipment

`data/ships.json` and `data/upgrades.json` define prices, compatibility, resale rates and effects. The starter has 30 slots for goods and two for modules. Each module takes one slot and can be installed once. Ship swaps transfer compatible fittings at no charge. An incompatible module, excess cargo or insufficient slots blocks the swap. Clear assignments before selling a concealed hold. Cargo, basis, credits, fuel, heat and markets survive the swap except for the displayed payment or refund. Recheck the complete order against the current voyage revision before applying it.

Hulls trade in for 60% and modules sell for 50%, rounded down. Returning to the free starter preserves its original hold. The shipyard protects the cash needed to refuel for the shortest trip with the proposed configuration. Equipment that can be sold to fund a refill keeps a voyage recoverable. The player chooses whether to sell. No item is automatically sold.

### Fuel and operating costs

All running costs use the tank. For a different port, multiply the original 15, 17 or 38 by the hull's propulsion factor and by 0.85 with the drive. Round once to nearest, halves up, with a minimum of one. Add the fixed fuel overhead last. The Wayfarer uses 100%, the Swift 70% and the Atlas 125% plus two fuel. Each completed flight charges this amount once. Browsing, refitting, cancelling and waiting do not advance a clock. The board, departure, reserve and rescue calculations all use the same burn.

### Markets, inspections and encounters

- The scanner waives the 10 CR report price. Request each snapshot on the board. It has the usual timestamp, depth and once-per-port-per-jump limit.
- The extension adds 10 slots. The concealed hold assigns up to four existing units across products at port. Apply declarations and permits first, then conceal remaining exposed units. Customs can seize only the visible remainder. Controlled cargo still contributes inspection weight and hidden contraband prevents clean-passage cooling. Sales and losses clamp assignments to the remaining hold.
- The standing Luna licence covers Neural Implants there. It cannot override a ban or another port's export control. Unrelated permits still cost 25 CR.
- The evasion suite changes escape from 1/2 to 3/4. Crew quarters change negotiation from 3/4 to 7/8. Offer and settlement use the same odds. Risk still applies with zero cash and cargo aboard.

### Insurance and saves

Review quotes a single flight. The premium is 1% of eligible declared acquisition cost, rounded up. Unknown units use 20% of catalogue base, rounded down. Prohibited sales and undeclared restricted units are excluded. Freeze eligible counts and the next unit's value before departure. Cap that value at the next executable local bid when one exists. Each current covered event removes a single unit, oldest first. Pay 70% of value above a 10 CR deductible, rounded down and capped at 500 CR. Disable cover if nothing could pay out. Only Lost Cargo or a failed pirate escape with a real unit loss qualifies. No compensation for fines, confiscation or surrender.

The staged voyage pays the premium, applies any claim once and logs the result before checking recovery. The live voyage changes only on commit. Version 6 stores hull, original starter capacity, modules, concealed counts, cumulative premiums and claims, and last paid flight. No live policy carries over. Earlier saves use the original capacity, including oversized imports. Back up the previous version before replacing it.

### Repeatable progression checks

Run `godot --headless --script res://tests/progression_check.gd`. The test uses 100 seeds, up to 40 circuits and actual fuel replacement. It measures independent cash thresholds with 500 CR left over, without buying each upgrade along the way. The shipyard uses 257 CR per profitable circuit for a cost comparison. Actual payback depends on cargo, routes and encounters.

| Strategy | Median profitable gain | Median cash | Scanner | Extension | Courier | Freighter |
|---|---:|---:|---:|---:|---:|---:|
| Mars–Ceres legal | 257 | 2,911 | 3 (99) | 7 (94) | 18 (53) | 22 (33) |
| Venus–Titan opportunist | 346 | 4,990 | 4 (98) | 6 (98) | 13 (91) | 14 (89) |
| Luna–Ceres smuggler | 214 | 2,362 | 4 (78) | 10 (72) | 23 (13) | 30 (2) |

Cells show median profitable circuits among pilots who reached the price, with pilot count in parentheses. The median recovered dip lasted two circuits in each strategy. Unrecovered dips are excluded. Late smuggling purchases have small samples.

A separate 100-seed comparison starts with 10,000 operating credits per hull and excludes purchase cost. It buys a report, trades against available depth and subtracts replacement fuel. Ceres → Mars yielded median net 376 CR for the courier and 365 CR for the freighter. Venus → Titan yielded 271 and 341 CR respectively. Luna → Kuiper yielded 1,580 and 1,815 CR.
