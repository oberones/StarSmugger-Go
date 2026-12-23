# Star Smuggler

You’ve got **500 credits**, **30 empty cargo slots**, and a ship docked somewhere in the Inner zone. How much of your cash would you bet on finding a buyer for a hold full of Synthspice?

Star Smuggler is an open-ended space trading game. Build your fortune across the Inner, Outer, and Fringe zones, and keep enough cash for the next jump.

![The view from port in Star Smuggler](shots/port.png)

## Install

Download the package for your computer from [GitHub Releases](https://github.com/oberones/StarSmugger-Go/releases).

- **macOS (Apple silicon and Intel)** Open the DMG and drag Star Smuggler to Applications.
- **Windows x64** Run the Setup executable and open Star Smuggler from the Start menu.
- **Linux x64** Make the AppImage executable with `chmod +x StarSmuggler-*-Linux-x64.AppImage` and launch it. The AppImage requires FUSE 2 or extraction with `--appimage-extract`.

The Mac app is ad hoc signed and has no Apple notarization. The Windows installer is unsigned. Both systems may display a warning when you open the download.

## Your first voyage

Launch Star Smuggler and choose **New Game**.

1. **Visit Trader** to see six goods. **Can afford** shows how many units your credits cover. **Buy max** also accounts for free cargo slots. Select a good, choose **Buy**, then use **−**, **+** or **Buy Max**. Check the balance and choose **Confirm Buy**.
2. Choose **Done** to save and board your ship. To check fares before buying, choose **Return to Ship** from the port instead.
3. Browse ports with **Prev.** and **Next**. Pick a destination and choose **Travel**. Your ship flies automatically.
4. On arrival, check **Recent Event** for news, then **Visit Trader**. If the trader lists your cargo, select it and choose **Sell**. Set a quantity or choose **Sell All**, then **Confirm Sale**. Switching goods or modes resets the quantity to one when possible.

**Traders only buy what they list.** If nobody wants your cargo here, you’ll need enough cash to try another port.

## Making a profit

Common goods such as Reclaimed Alloys tend to fetch more on the Fringe. Exotic goods tend to fetch more in the Inner zone. Each arrival brings a fresh selection of goods, and prices across all ports reset every fourth jump.

![Trader screen with unit prices, cargo counts, and quantity controls](shots/trader.png)

Remember to subtract the fare. If you buy five units at 30 credits each and sell them at 40, you make 50 credits before travel. A 38-credit jump leaves just **12 credits in profit**.

| Route | Fare |
| --- | ---: |
| Within one zone | 15 credits |
| Inner ↔ Outer or Outer ↔ Fringe | 17 credits |
| Inner ↔ Fringe | 38 credits |

You pay on arrival. Fuel is included, so **Refuel Ship** stays disabled. Pirates, customs fees, and lost cargo can spoil a profitable run. If your cash plus the value of cargo you can sell locally falls below **15 credits**, you’re stranded and the voyage ends.

## Encounters

Each trip has a 30% chance of one encounter. Pirates, engine trouble, crew demands and lost cargo interrupt your flight. Customs officers, merchant strikes and market gluts appear at the destination. Skipping the animation still stops for encounters.

Compare the guaranteed payment with the odds and costs of the alternative. A failed escape can cost a specific cargo unit. You can never lose more credits than you have left after the fare. When there is no decision to make, read the notice and select **Continue**. The port terminal keeps a short recap until your next trip.

## Controls

Click the on-screen buttons or use the keyboard.

| Key | Action |
| --- | --- |
| Tab / Shift+Tab | Move focus forward or backward |
| Enter | Activate the selected button |
| ← / → | Browse destinations |
| Space or Enter | Skip the flight after the first second |
| Esc | Open the menu or resume your voyage |

## Saving and resuming

The game uses **one save slot**. Choosing **Done** at the trader or arriving at a port updates it. A new voyage replaces your previous save the first time you save or autosave.

Press **Esc** and choose **Save Game** to save manually. Manual saves are available between journeys. Pausing during an encounter preserves the offer until you resume. Choose **Load Game** to continue from the last save.

If you have no save in this version, **Load Game** can import an original MonoGame save. Your first port gets fresh listings. Your next save leaves the original file untouched.

