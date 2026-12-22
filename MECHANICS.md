# Star Smuggler mechanics

The native Mac entry point at 0x100009360 starts .NET. The game methods below use relative virtual addresses in StarSmuggler.dll. The managed listing and the original C# agree on the trading and travel rules. Evidence ev_dc36ab378e07f036164e77861ce0b6b0331729bf38b7e1d3a893163452b3ce72.

| Group | Rule | Value | Source |
|---|---|---|---|
| start | starting credits | 500 | GameManager.cs StartNewGame (managed RVA 0x2ab0) |
| start | cargo capacity | 30 | GameManager.cs StartNewGame (managed RVA 0x2ab0) |
| start | starting cargo | 0 | GameManager.cs StartNewGame (managed RVA 0x2ab0) |
| travel | same zone fare | 15 | GameManager.cs GetTravelCost (RVA 0x27cc) |
| travel | adjacent zone fare | 17 | GameManager.cs GetTravelCost (RVA 0x27cc) |
| travel | two zone fare | 38 | GameManager.cs GetTravelCost (RVA 0x27cc) |
| travel | current port fare | 0 | GameManager.cs GetTravelCost (RVA 0x27cc) |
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
| rules | stranding threshold | 15 | GameManager.cs CheckForGameOver (RVA 0x2638) |

New games start at one of four equally likely Inner ports. Prices are truncated integers, base × (1 + zone markup + uniform variance). Each arrival draws four local goods and two imports without replacement. Two candidates from each other tier are shuffled before choosing the imports. Prices are global per port and refresh after every fourth jump. Each unit occupies one slot. Purchases require both cash and hold space. Sales require enough owned units and a local listing.

Complete Trading and completed flights autosave. A flight commits its fare, port, stock, jump counter, price refresh, event and stranded check in that order. Each of seven events is equally likely once triggered. Monetary losses use the greater of the uniform integer base and truncated wealth share, limited by available cash. Strike doubles listed prices, glut halves one listed price with a floor of one, and lost cargo removes a unit of a randomly chosen owned type.

Godot usability changes include visible quantity controls, keyboard navigation, clear unavailable actions, location-specific backdrops and an explicit cargo readout. Save files preserve the visit inventory, event and jump counter. The stranded check uses the combined cash and local liquidation value to avoid ending a recoverable run. The game has one open-ended trading mode with no combat or direct flight controls.

## Encounter choices

Each departure stages one trip using the existing 30% roll, after drawing destination stock and applying any fourth-jump refresh. The fare and outcome commit once at docking, after the player resolves the encounter. Skipping only advances the animation. Pausing preserves the offer, including the named cargo unit. The completed save contains the recap.

| Encounter | Timing | Action | Chance | Success cost | Failure cost |
| --- | --- | --- | --- | --- | --- |
| Pirate Ambush | Flight | Escape | 1/2 | Free | Bill plus one displayed unit, or twice the bill with no cargo |
| Engine Malfunction | Flight | Patch | 3/5 | 50% | 175% |
| Crew Mutiny | Flight | Negotiate | 3/4 | 75% | 175% |
| Customs Shake-Down | Port | Bluff | 1/3 | Free | 150% |

The guaranteed payment is the original cash-limited bill. Multiply that bill by the listed percentage, round down and cap the result at post-fare cash. The player can still take the risk when cash cannot cover the full penalty. Only show Continue if all outcomes are identical, including cargo. Lost Cargo appears in transit. Merchant Strike and Market Glut appear at port. These three events retain their automatic effects.
