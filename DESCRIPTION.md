# Auctionator Profit

![Auctionator Profit](assets/screenshots-side-by-side.png)

**Profit over vendor, right in your item tooltips. Hold Shift to peek.**

Auctionator Profit is a World of Warcraft addon for the **WoW: Forever** client (versions 1.60.2 and 1.60.1) that works with [**Auctionator**](https://www.curseforge.com/wow/addons/auctionator). Hover any item to see what you would actually earn over vendoring it after the auction house cut, deposit and vendor value without opening the auction house. Auctionator already shows the auction price in the tooltip; this addon uses that price to show the profit. Hold **Shift** to show the values only when you want them.

It also protects you from bad listings: in Auctionator's Selling tab, a modal confirmation asks before posting an item that would earn less than vendoring.

## What You Get

- **Tooltip values**: profit over vendor, calculated from Auctionator's auction price (Auctionator already shows the price, so it is not repeated; the vendor price is used for the math and not shown either).
- **Shift mode** (default): values appear only while you hold Shift, with a short hint while you're not holding it. You can switch to Always or Off in the settings. In Always mode a regular hover shows one item's profit; holding Shift shows the whole-stack total, like Auctionator.
- **Instant Shift response**: press or release Shift while a tooltip is open and the lines update right away.
- **Stack totals**: holding Shift while hovering a stack shows the totals for the whole stack, not just one item, with the count next to the `Profit` or `Loss` label (for example `Profit x5`). In Shift mode the values already require Shift, so every line is a stack total.
- **Clear colors**: green `Profit: X`, red `Loss: -X`.
- **Selling tab confirmation**: shows a modal confirmation before posting in Auctionator's Selling tab when a listing would earn less than vendoring, including both quantity and stack layouts.
- **Optional Selling tab profit breakdown**: show the result and the full calculation next to the item name in the Selling tab: sale total, AH cut, deposit and vendor value, with color-coded labels, deductions and result.
- **Localized display strings**: English, German, French, Spanish (EU/MX), Italian, Portuguese (BR), Russian, Korean, and Chinese (Simplified/Traditional).

## How Profit Is Calculated

```
profit = floor(buyout × 0.95) − deposit − vendor price × quantity
```

- The auction house keeps a 5% cut.
- The deposit comes from the listing duration: 2 hours = 5%, 8 hours = 20%, 24 hours = 60% of the vendor value (rounded up to whole copper). In tooltips you pick the duration in the settings (24 hours by default).
- In Auctionator's Selling tab, the addon uses the deposit Auctionator has calculated for the actual listing.

## Settings

Open **Options > AddOns > Auctionator Profit** (or `/aprofit options`):

- Tooltip mode: **Always**, **Shift only** (default), or **Off**
- Toggle the **"Hold Shift" hint**
- Toggle **confirmation before posting below vendor** in the Selling tab
- Toggle the **Selling tab profit breakdown**
- Pick the **tooltip listing duration**: 2, 8, or 24 hours
- **Reset to defaults**

## Commands

- `/aprofit` or `/aprofit status` - print current settings
- `/aprofit always` / `/aprofit shift` / `/aprofit off` - tooltip display mode
- `/aprofit hint` - toggle the Shift hint
- `/aprofit confirm` - toggle the below-vendor confirmation dialog (`block` also works)
- `/aprofit text` - toggle the Selling tab profit breakdown
- `/aprofit duration 2|8|24` - listing duration used for the tooltip deposit
- `/aprofit options` - open the settings panel
- `/aprofit reset` - reset settings to defaults
- `/aprofit help` - show the command list

`/auctionatorprofit` is an alias for `/aprofit`.

## Compatibility

Built for the **WoW: Forever** client (Interface 16002 / 16001). Requires [**Auctionator**](https://www.curseforge.com/wow/addons/auctionator): prices come from Auctionator's public price API, so the profit line only appears for items with an Auctionator price and a vendor value. Tooltip and Selling tab breakdown strings use the client locale with an English fallback. Settings are saved account-wide in `AuctionatorProfitDB`. A single Lua file with no external libraries.
