# Star Smuggler

You’ve got **500 credits**, **30 empty cargo slots**, **100 units of fuel**, and a ship docked somewhere in the Inner zone. How much of your cash would you bet on finding a buyer for a hold full of Synthspice?

Star Smuggler is an open-ended space trading game. Build your fortune across the Inner, Outer, and Fringe zones, and keep enough fuel for the next jump.

![The view from port in Star Smuggler](shots/port.png)

## Install

Download the package for your computer from [GitHub Releases](https://github.com/oberones/StarSmugger-Go/releases).

- **macOS (Apple silicon and Intel)** Open the DMG and drag Star Smuggler to Applications.
- **Windows x64** Run the Setup executable and open Star Smuggler from the Start menu.
- **Linux x64** Make the AppImage executable with `chmod +x StarSmuggler-*-Linux-x64.AppImage` and launch it. The AppImage requires FUSE 2 or extraction with `--appimage-extract`.

The Mac app is ad hoc signed and has no Apple notarization. The Windows installer is unsigned. Both systems may display a warning when you open the download.

## Your first voyage

Launch Star Smuggler and choose **New Game** → **Start voyage**, or select **Continue** to load your saved voyage. The top bar shows your ship, credits, cargo, fuel, heat and reputation. Choose an action under **Port services** with the mouse or use the arrow keys and Enter. **Return to ship** opens route selection.

1. **Visit trader** to see six goods. In **Buy**, **Stock** shows supply. In **Sell**, **Wanted** shows remaining demand. **Vs zone** compares the next unit price to the zone average. **Afford** accounts for supply, credits and rising prices. **Buy max** also accounts for free cargo slots. Select a good, choose **Buy**, then use **−**, **+** or **Buy Max**. Review the price bands, balance and cargo after the purchase. The bottom button shows the quantity and total cost. Select it to buy, then choose **Keep trading** on the receipt.
2. Choose **Done** to save and board your ship.
3. Select a destination from the planet strip or browse with the arrows. Choose **Review flight**, then **Launch** or **Risk seizure**. Your ship flies automatically.
4. On arrival, check the arrival report for any encounter outcome, then **Visit trader**. If the trader lists your cargo, select it and choose **Sell**. Set a quantity or choose **Sell All**, then select the gold button showing the quantity and proceeds. Switching goods or modes resets the quantity to one when possible.

**Check Manifest for additional buyers.** Some ports buy goods they do not offer for sale. If only part of your shipment is wanted, **Review sale → Max** selects that quantity. You keep the remainder.

## Planning a flight

![Flight plan to Europa](shots/navigation.png)

Choose any of the nine destinations along the bottom of the screen. The flight plan shows how much fuel your current ship will use and what will remain after arrival. Mint marks fuel you keep, gold marks fuel you burn and coral shows any shortfall. If you are out of range, **Refuel ship** replaces **Review flight**. Adjust the amount or fill the tank. Choose **Back to route** on the receipt to return to your selected destination.

Check the inspection chance and units at risk before you launch. **Review flight** shows the cargo rules, permit options and insurance quote beside the destination. Use **Prev** and **Next** to page through larger manifests. Changing destinations clears any pending permit and insurance choices. Browsing never spends credits or advances a jump.

## Using the market board

Open **Market board** at port, at the trader or on the travel screen. At the trader, the panel suggests a regular buyer for the selected good when one exists. Browse ports with the arrows or select **Compare prices & reports** for the full board. From a flight plan, first check the destination’s regular exports, buyers and laws, then select **Compare prices & reports** to open the full board.

![Market Board comparing Venus and Titan](shots/market-board.png)

Select either port heading to choose from all nine ports, or use its arrows to cycle through them. Fuel costs are measured from your ship’s current port. The two columns share one list of goods. **E** marks regular exports and **B** marks regular buyers. Both are public. Green rows show cargo aboard. Select **In hold** to filter the list, or select a commodity to compare prices and local laws.

Each quote shows quantity × next unit price in credits. **?** means no report and **—** means no supply or demand. Visit a port or confirm a 10-credit report to see its prices and quantities. A market scanner makes reports free. The board protects the credits needed for a minimum refill. Reports show their age and can change by the time you arrive.

Select **Hold bids** for an itemized estimate including demand limits and bulk discounts. Check **Port laws** for sale restrictions and **View news** to compare the affected port with your current one.

**Try a round trip.** At Mercury, buy a small shipment of Plasteel Scraps. Europa regularly buys them. At Europa, check the price of Biofoam for the return journey. Mercury regularly buys it. Both flights together use 34 fuel. Check demand and margins before investing.

Select the bulletin below the port name to open the market board. **Next jump** announces an upcoming event and **Active** means it is already affecting the market. Watch for an epidemic at Europa, a shutdown on Mercury or a festival on Venus. These events affect prices and availability independently of encounters on your flight.

## Smuggling and permits

Choose **Port laws** below either market column to check the destination. **Review flight** checks departure exports and destination imports separately from permission to sell. The inspection percentage applies to the entire flight. Back out to change course or visit the trader. A 25-credit permit covers all restricted goods for one flight and their sale at the destination. It cannot legalise banned goods. Cancelling costs nothing.

- **Legal run** — Buy Neurodust at Ceres and sell it to the regular buyer on Mars through Manifest.
- **Licensed run** — Buy Neural Implants at Titan. Review the trip to Luna and select the permit. If inspected, show your documents. Sell through Manifest while bids last.
- **Smuggling run** — Carry Neurodust from Ceres to Luna. At inspection, surrender the listed units, pay to attempt a bribe or risk a forged manifest. If you keep the goods, open **Black market** at port. Review the quantity, commission and heat before confirming. A legal trader will refuse the shipment.

Higher heat means more inspections. Clean crossings cool it down. Check **Manifest → History** for charges and losses. Cargo from older saves gets one declared crossing. Selling protected units and buying replacements does not renew that protection.

### Customs inspection

![Customs inspection at Luna](shots/inspection.png)

Only **Exposed** units can be seized. A shipment can appear on several rows when a permit, declaration or concealed hold protects only part of it. Use **← / →** to page through the scan. If all controlled goods are covered, choose **Show documents**.

Select a response with **↑ / ↓** or click its card. Review the costs before pressing the gold button. With the keyboard, press **Enter** on the selected card to focus the button and **Enter** again to confirm.

- **Surrender** gives up the exposed cargo without a fine.
- **Bribe officer** costs 20 CR even on success. You have a 2 in 3 chance of keeping the cargo.
- **Forge manifest** has no upfront charge and a 1 in 3 chance of success.

Failed deception costs the exposed cargo, the displayed fine and up to 15 heat. The inspection report shows what happened. Choose **Continue** to finish arriving and autosave.

## Black market

![Luna broker showing the net proceeds and risks of a Neurodust sale](shots/black-market.png)

Luna, Titan and Kuiper have brokers. Select a good to see the largest order the broker will accept. **Held** shows how much you carry and **Wanted** shows remaining demand. Each broker buys up to five units per good and recovers one unit of demand per jump. Broker demand is separate from ordinary market demand.

**Port laws** explains local restrictions. Brokers pay 145% of the local price for goods banned from sale there and 50% for other goods, including those requiring a permit. **Net / unit** includes the 10% commission, rounded down separately for each unit.

Adjust the quantity with **−**, **+** or **Sell max**. Each sale adds 8 heat and costs 2 reputation per unit. Select **Review sale** to check the total and projected balance. **Cancel** keeps your selection without charging you. **Confirm illicit sale** completes the sale and autosaves. **Continue** returns to the broker.

## Shipyard

![Shipyard showing the Swift Courier beside the current Wayfarer’s specifications](shots/shipyard.png)

Open **Shipyard** at any port. The hangar starts on your current hull. Select a card to compare cargo space, module slots and fuel use across all three distances. The ship bar shows your current equipment and balance until you commit. Check the trade-in credit, balance after purchase and any refuelling reserve. Compatible modules transfer with the hull.

Choose **Modules** to browse equipment. Select a fitted module or its checked slot to preview its resale value. **Trade hull**, **Install module** and **Sell module** apply the quoted change immediately and autosave. The receipt shows the credit change. **Back to port** leaves an unconfirmed preview without spending credits. The starter can complete every route without upgrades.

| Hull | Price | Cargo | Module slots | Fuel within / adjacent / two zones |
|---|---:|---:|---:|---|
| Wayfarer | Free | 30 | 2 | 15 / 17 / 38 |
| Swift Courier | 4,400 | 20 | 3 | 11 / 12 / 27 |
| Atlas Freighter | 5,600 | 55 | 4 | 21 / 23 / 50 |

Try the **Courier** on Ceres → Mars for small loads. Try the **Freighter** on Venus → Titan when both Holochips and Synthspice have deep bids. Check the market board first. Large holds only help if you can buy and sell the extra units.

- A **Market scanner** unlocks free on-demand scans on the market board. Reports still age after a jump. An **Efficient drive** reduces propulsion fuel by 15%.
- A **Cargo extension** adds 10 slots. Choose **Shipyard → Concealed hold** to preview the module or manage an installed hold. Use + or − to assign up to four units. Each change autosaves. Clear all assignments before selling the module. Hidden contraband remains illegal and can still be lost to pirates.
- A **Luna licence** clears Neural Implants for import and sale there. An **Evasion suite** improves pirate escape odds. **Crew quarters** improve negotiation odds.
- On **Review flight → Insurance**, check the premium and payout for each item. Choose **Insure** to cover the next flight against lost cargo and failed pirate escapes. Customs seizures, fines and illegal shipments are excluded. Changing a permit resets the quote, so choose your permit first.

Older voyages keep their cargo capacity, fuel, markets and customs history. They start with a Wayfarer and no modules.

## Refuelling

Choose **Refuel ship** at any port or on the travel screen. The port menu shows **Tank full** or **Insufficient credits** when you cannot buy fuel. Fuel costs 1 credit per unit. The pump starts at the most you can buy.

![Refuelling at Venus](shots/refuel.png)

Blue shows fuel aboard, mint shows the proposed refill and dark segments show space left over. Use **← / →** for one unit, **↓ / ↑** for ten, or **M** for the maximum. Check the total and remaining credits before choosing **Confirm refuel**.

From port, compare jump costs for your current hull and drive. From Travel, choose **Set for jump** to buy just the missing fuel when you can afford it. Going back before confirming cancels the order. After the purchase, the receipt lets you return to port or your selected route, buy more fuel, or view the tank when you’ve reached the limit.

The travel display shows fuel needed and remaining. You can fly with zero credits if you have enough fuel. If you're short, check **Manifest** for buyers. If ordinary sales cannot fund the cheapest refill, an **Emergency sale** may let you sell surplus cargo at a steep discount. Review the exact goods and payout before confirming. You may still need to sell the normally accepted units, then buy fuel. At ports with a **Black market**, you can also sell there to fund a refill. Prohibited goods cannot be salvaged.

## Reading the market

Prices show the next unit and its difference from the usual zone price. As supply runs low, purchases cost more. As demand runs low, buyers pay less. Check the price breakdown, average and total before confirming. Splitting a purchase into several orders at the same visit costs the same.

Ports normally recover a quarter of their supply and demand each jump. Each port rotates its non-permanent offers every four jumps on its own schedule. Aetherium Cores are limited to one unit per rotation. Strike and Glut identify temporary local effects.

## Cargo manifest

![Cargo manifest at Luna](shots/manifest.png)

Open **Manifest** from the trader to see everything aboard, including goods with no local buyer. Choose a row or use **↑ / ↓** to select cargo and **← / →** to change pages. **Sellable here** totals the regular bids you can accept now, including any limits on sale clearance. A concealed unit still counts toward the hold and remains subject to local law.

Choose **Review sale** (**S**) to see the price breakdown. Adjust units with **← / →** or select **Max** (**M**). **Esc** cancels the review. **Confirm sale** updates your hold and credits, then **Back to manifest** returns to the list. Return to the trader and choose **Done** to save. An emergency sale has its own confirmation and saves immediately.

The average cost comes from your purchases. Sale margin excludes fuel and encounter expenses. **History** (**H**) lists the 50 most recent transactions, flights and events, with totals for the voyage.

Older saves start tracking history at import. Goods bought before that have unknown costs. They leave the hold first, and any sale including them is excluded from known margin. Fuel saves retain their tank level. Active saves from before fuel receive a full tank. The first upgraded save keeps a backup alongside the slot with a `.v1`, `.v2`, `.v3`, `.v4` or `.v5` suffix.

## Making a profit

Common goods such as Reclaimed Alloys tend to fetch more on the Fringe. Exotic goods tend to fetch more in the Inner zone.

![Trader screen with unit prices, cargo counts, and quantity controls](shots/trader.png)

Account for replacement fuel. If you buy five units at 30 credits each and sell them at 40, you make 50 credits before travel. Replacing 38 fuel leaves just **12 credits in profit**.

| Route | Starter fuel used |
| --- | ---: |
| Within one zone | 15 units |
| Inner ↔ Outer or Outer ↔ Fringe | 17 units |
| Inner ↔ Fringe | 38 units |

## Encounters

Each trip has a 30% chance of one encounter. Pirates, engine trouble, crew demands and lost cargo interrupt your flight. Customs officers, merchant strikes and market gluts appear at the destination. Skipping the animation still stops for encounters.

![Pirate Ambush response preview](shots/pirates-preview.png)

Select a response card or use **↑ / ↓** to compare the guaranteed payment with the odds and costs of the alternative. Click the coloured confirmation button to commit. With the selected card focused, press **Enter** to focus confirmation and **Enter** again to commit. The Evasion suite and Crew quarters update the odds shown for escape and negotiation.

The result shows the payment, any cargo loss and insurance payout, and your remaining balance. Merchant strikes show before-and-after quotes for all listed goods. Market gluts identify the affected commodity, its price change and how many jumps the effect lasts.

A failed escape can cost a specific cargo unit. You can never lose more credits than you have aboard. When there is no decision to make, read the notice and select **Continue**. The arrival report stays above the port name until your next trip.

## Controls

Click the on-screen buttons or use the keyboard.

| Key | Action |
| --- | --- |
| Tab / Shift+Tab | Move focus forward or backward |
| Enter | Activate the selected button |
| ← / → | Browse the right Market Board column, browse flight destinations or adjust quantity with a trading row focused |
| B / S | Switch to Buy or Sell at the trader |
| ↑ / ↓ | Browse trading rows or move from the selected planet to the market board button |
| Space or Enter | Skip the flight after the first second |
| H | Show hulls in the Shipyard or toggle the Market Board cargo filter |
| M | Show modules in the Shipyard or select maximum quantity at the trader or broker |
| Arrow keys | Browse Shipyard cards while a card is focused. At the broker, use ↑ / ↓ for cargo and ← / → for quantity |
| Esc | Dismiss a broker panel, Shipyard receipt, concealed hold or Market Board panel, open the menu or resume your voyage |

## Saving and resuming

The game uses **one save slot**. Buying a report, confirming an emergency sale or a refill, choosing **Done** at the trader or arriving at a port updates it. A new voyage replaces your previous save the first time you save or autosave.

Press **Esc** and confirm **Save Game** to save manually. Manual saves are available between journeys. Pausing during an encounter preserves the offer until you resume. Choose **Load Game** in the pause menu and confirm to replace the current voyage with the last save. Press **Esc** to cancel a confirmation or resume from the pause menu.

If you have no save in this version, **Continue** can import an original MonoGame save. Your first port gets fresh listings. Your next save leaves the original file untouched.

