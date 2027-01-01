# Changelog

## 1.0.0 — First release

_2026-12-31_

- **Item tooltips**: shows the profit over vendor right in the tooltip in an Auctionator-style two-column row (label left, value right), using Auctionator's auction price. Auctionator already shows the auction price and the vendor price is used only for the math, so neither is repeated.
- **Profit math**: buyout after the 5% auction house cut, minus the listing deposit, minus what a vendor would pay.
- **Shift mode**: tooltip values can show always, only while holding Shift, or stay off. A small hint reminds you to hold Shift while an item with a price is hovered. In Always mode a normal hover shows the single-item value and holding Shift shows the whole stack, matching Auctionator.
- **Stack-aware**: holding Shift while hovering a stack (bags, bank, etc.) shows the totals for the whole stack and appends the count next to the `Profit` or `Loss` label when multiple items are included.
- **Selling tab**: shows a modal confirmation before posting in Auctionator's Selling tab when a listing would earn less than vendoring the item, for both quantity and stack layouts. Optional color-coded profit breakdown next to the item name with sale total, AH cut, deposit and vendor value.
- **Localized** tooltip and breakdown strings in all game locales.
- **Settings panel** under Options > AddOns > Auctionator Profit, plus `/aprofit` and `/auctionatorprofit` chat commands.
- **Addon List icon** and a proper project icon.
