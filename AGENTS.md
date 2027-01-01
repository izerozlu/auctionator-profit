# AuctionatorProfit — agent guide

## Overall goal

AuctionatorProfit is a companion addon for **Auctionator** on the **WoW Forever** client
(a custom Classic-era client, TOC Interface 16002 / 16001 for game versions 1.60.2
and 1.60.1). It shows the profit over vendor in **item tooltips** — always, only while holding Shift
(default), or off — using Auctionator's auction price, and adds a below-vendor posting
confirmation plus an optional profit breakdown in Auctionator's Selling tab. Auctionator already
shows the auction price and the vendor price is used only for the math, so neither gets
its own tooltip line.

The original "Profit for Auctionator" addon (`HatedProfit`, All Rights Reserved) is a
separate, off-limits codebase: do not copy its code or comments. This addon is an
original implementation that replicates the features for tooltips, using Auctionator's
public API and the client's tooltip APIs.

## Files

| Path | Purpose |
| --- | --- |
| `AuctionatorProfit.toc` | Addon metadata. Depends on Auctionator, one SavedVariable: `AuctionatorProfitDB`, `IconTexture` for the in-game AddOns list. Loads only `AuctionatorProfit.lua`. |
| `AuctionatorProfit.lua` | The entire addon (single file by design). See code map below. |
| `build.mjs` | Dev tooling — bumps the version in the `.toc` and builds the publish archive (`node build.mjs`). |
| `AuctionatorProfit.zip` | The publish archive — rebuilt before each release, always kept in this folder (git-ignored). |
| `assets/icon.png` | Addon icon for the project listing (1024x1024, site asset only, excluded from the publish archive). |
| `assets/screenshot*.png` | Source screenshots for the composite (site assets only, excluded from the publish archive). |
| `assets/screenshots-side-by-side.png` | Composite hero image embedded at the top of README/DESCRIPTION (840x424, site asset only, excluded from the publish archive). |
| `DESCRIPTION.md` | Project description source for the CurseForge page. |
| `README.md` | Repository landing page. |
| `CHANGELOG.md` | Release notes — keep the top section in sync with `## Version:` in the `.toc`. |
| `AGENTS.md` | This guide. |

No runtime build step and no libraries. Lua 5.1 / LuaJIT-compatible only. Publishing uses
Node via `build.mjs`.

## Publishing

```sh
node build.mjs               # bump patch (1.0.0 -> 1.0.1) and build
node build.mjs patch         # same as above
node build.mjs minor         # bump minor
node build.mjs major         # bump major
node build.mjs --to 1.2.0    # set an exact version (no bump)
node build.mjs --dry-run     # preview the version change, write nothing
```

It bumps `## Version:` in the `.toc`, rebuilds `AuctionatorProfit.zip` from scratch, and
verifies the archive contains exactly `AuctionatorProfit.toc` and
`AuctionatorProfit.lua` under an `AuctionatorProfit/` folder, with the zipped `.toc`
carrying the new version. Development docs, `build.mjs`, assets, git metadata, and the
previous archive stay out of the zip. Update `CHANGELOG.md` by hand for the new version.

## Verification

No automated test suite lives in the addon folder. Useful checks:

- Lua syntax: `luajit -bl AuctionatorProfit.lua >/dev/null`
- Archive: `node build.mjs --to 1.0.0` then `unzip -l AuctionatorProfit.zip`
- In game: `/reload`, hover items with and without Shift, check `/aprofit status`, try
  `Options > AddOns > Auctionator Profit`, and test the Selling tab with a price below
  vendor and above vendor (quantity and stack layouts).

## Layout of AuctionatorProfit.lua (top to bottom)

1. **Localized display strings** — `strings` table for 11 locales (`PROFIT`, `BELOW`,
   `HINT`, `SALE`, `AH_CUT`, `DEPOSIT`, `VENDOR`), selected by `GetLocale()` with
   `PROFIT`/`BELOW` as bare labels (no `%s`) for the two-column tooltip row,
   `enUS` fallback. Options panel labels are English.
2. **Profit math** — `AH_CUT = 0.95`, `DEPOSIT_RATES` (whole percents: 2h=5, 8h=20,
   24h=60), `CalculateProfit(gross, vendorEach, qty, deposit, cut)`,
   `DepositFor(vendorTotal, duration)`, and `Money(copper)` (uses `GetMoneyString` when
   available with a plain fallback).
3. **Saved settings** — defaults (`mode = "shift"`, `showHint = true`,
   `blockBelowVendor = true`, `showSellingText = false`, `duration = 24`), `NormalizeDB`
   and `DB()` / `ns.GetDB()` (coerces types and invalid values on first access).
4. **Item tooltips** — `GetItemInfo` (C_Item.GetItemInfo wrapper), `GetAuctionPrice`
   (Auctionator API `GetAuctionPriceByItemLink` then `GetAuctionPriceByItemID` fallback),
   `HoveredCount` (stack size from `GetMouseFoci()[1].count`), `ProcessTooltip`,
   `RedrawTooltip`, `ns.RefreshVisibleTooltips`, `OnModifierStateChanged`,
   `RegisterTooltipHooks`.
5. **Selling tab hooks** — `SetupSelling` wraps `AuctionatorSaleItemMixin.GetPostButtonState`
   and `AuctionatorSaleItemMixin.OnUpdate`, hooks the Post button click with a
   `StaticPopup` confirmation for below-vendor posts (`ShowLossConfirm`, `InstallPostConfirm`),
   and builds the readout; `SaleBreakdown` handles both the quantity layout
   (`Quantity`, `Price`, `BidPrice`) and stack layout (`item.stackSize`, `GetNumStacks`,
   `GetStackSize`, `StackPrice`, `GetBidAmount`, `GetDeposit`) and returns gross, cut,
   deposit, vendor and profit; `FormatBreakdown` builds the two-line readout.
6. **Options panel** — `BuildOptions` (canvas panel with cycle buttons, checkboxes, reset),
   `RegisterOptions` (`Settings.RegisterCanvasLayoutCategory` + `Settings.RegisterAddOnCategory`,
   legacy `InterfaceOptions_AddCategory` fallback), `ns.OpenOptions`.
7. **Slash commands** — `/aprofit` and `/auctionatorprofit` (commands documented in help).
8. **Startup** — `RegisterTooltipHooks()`, `SetupSelling()`, event frame for
   `ADDON_LOADED`, `PLAYER_LOGIN`, `MODIFIER_STATE_CHANGED`.

## Features

- Tooltip row: profit/below-vendor only, using `GameTooltip:AddDoubleLine` so the label is
  left-aligned and the value right-aligned like Auctionator's own tooltip rows (fallback
  to `AddLine` if `AddDoubleLine` is unavailable). Green for profit, red for below vendor.
  Auctionator already shows the auction price, and the vendor price is read for the profit
  and deposit math but neither is shown as its own line from this addon.
- Shift mode adds a gray hint (`HINT`) instead of the profit line when Shift is up; the hint
  only appears for items that would show profit (vendor price > 0 and an Auctionator price).
- Always mode follows Auctionator's stack tooltip style: a normal hover uses `qty = 1`
  (single item), while holding Shift uses `qty = HoveredCount()` (whole stack with the
  count suffix). Shift mode always uses the stack when it shows values because Shift is held.
- `ProcessTooltip` treats an item as having profit data only when `vendorEach > 0` and an
  auction price exists. If item data has not loaded, it adds nothing.
- Profit in tooltips uses `DepositFor(vendorTotal, db.duration)`; Selling tab uses
  `self:GetDeposit()` from Auctionator and `Auctionator.Constants.AfterAHCut`.
- Selling tab confirmation: below-vendor posts open a modal `StaticPopup` showing the loss;
  accepting calls the original Post button click. `GetPostButtonState` keeps the button
  clickable once the click hook is installed (`self.apPostButton`), and falls back to
  returning false before that or if the popup is unavailable. Nil profit (data loading)
  falls through to Auctionator's original answer. The setting keeps the legacy
  `blockBelowVendor` key and `/aprofit block` remains a slash alias for `/aprofit confirm`.
- Optional Selling tab readout is two FontStrings on one row: a `GameFontHighlightLarge`
  result (`self.apProfitText`, green/red) anchored to the bottom-left of the quantity input
  box (its top-left, 4 px up; candidate fields `Quantity`, `StackQuantity`, `NumStacks`,
  `StackCount`, fallback `self.TitleArea.Text`), and a `GameFontHighlightSmall` breakdown
  (`self.apProfitDetail`, muted labels, orange deduction signs, blue vendor sign, colored
  money) anchored 12 px right of the result. Both are cleared when turned off or unavailable.
- Live Shift refresh calls `tooltip:RefreshData()` on `MODIFIER_STATE_CHANGED` for
  LSHIFT/RSHIFT in both shift and always modes, and only while a tooltip shows an item.
- Options changes call `ns.RefreshVisibleTooltips()` so an open tooltip updates immediately.
- No chat output on load; only slash command replies and errors print.

## Decisions made in the past (do not undo without reason)

- **Single-file layout** matching `MisketRings` / `ConsumeCheck`: `.toc` + one `.lua`,
  `AGENTS.md`, `README.md`, `DESCRIPTION.md`, `CHANGELOG.md`, `build.mjs`, `.gitignore`,
  `assets/icon.png`, publish `.zip`. Do not split into `Core/*.lua` again.
- **In-game Addon List icon**: `.toc` `IconTexture: Interface\Icons\INV_Misc_Coin_02`
  (a stock gold coin icon available on Forever). `assets/icon.png` is only for the site
  listing and is not loaded by the game.
- **Interface version** `16002, 16001` like the other custom addons (not the retail
  Classic lines HatedProfit lists).
- **Shift is the default mode** (`mode = "shift"`) and the hint is on by default.
- **Deposit rates are stored as integer percents** and divided by 100 *before* the
  ceiling (`math.ceil(vendorTotal * percent / 100)`). Multiplying by `0.05`/`0.2` in
  floating point can overshoot an exact copper (e.g. `15 * 0.2 == 3.0000000000000004`)
  and round the deposit up by one.
- **Profit-only tooltip line**: the tooltip shows only `Profit`/`Loss` (plus the Shift hint), as an Auctionator-style `AddDoubleLine` row (label left, value right). Auctionator already presents the auction price, and the vendor sell price is still read for the profit and deposit math. Do not add `Auction price` or `Vendor price` lines back unless asked.
- **Tooltip stack totals**: vendor, auction, deposit and profit are all for the chosen
  `qty`; the label stays `Profit`/`Loss` and appends a light blue ` x<qty>` count when
  `qty > 1`, matching Auctionator's `Auction x16` row. In Shift mode `qty = HoveredCount()`
  whenever values show (Shift is down). In Always mode a normal hover is `qty = 1`, and
  holding Shift switches to `qty = HoveredCount()`, matching Auctionator's single-item
  hover vs Shift stack total behavior. Quantity 1 has no count suffix.
- **Auctionator API only via public `Auctionator.API.v1`**: `GetAuctionPriceByItemLink`
  first, `GetAuctionPriceByItemID` as fallback (both pcall'd; prices <= 0 or secret treated
  as no data). Never read Auctionator's SavedVariables directly.
- **Tooltip API probe**: Forever uses the modern retail tooltip pipeline
  (`TooltipDataProcessor.AddTooltipPostCall` + `GetItem`/`GetTooltipData`) even though
  `Interface` is 16001. Probe `GameTooltip:HasScript("OnTooltipSetItem")` — false means
  modern; fall back to `HookScript(..., "OnTooltipSetItem", ...)` otherwise.
- **Redraw guard**: `ourTip[tooltip]` stores the line count after our lines and the item
  id. `RedrawTooltip` skips `RefreshData` if another addon appended lines after us or the
  tooltip's item changed, so a Shift/settings redraw never wipes other addons' lines.
- **All tooltip work is pcall'd and secret-value guarded** (`issecretvalue` when present,
  `IsForbidden`, combat-secret tooltips); errors in our code must never break a tooltip.
- **Selling tab hook is installed at file load** (after Auctionator due to `Dependencies`)
  and returns early if `AuctionatorSaleItemMixin`/`GetDeposit` is missing.
- **Selling tab confirmation**: `GetPostButtonState` no longer hard-blocks below-vendor
  posts once the Post button click is hooked; the confirmation popup is the gate. Keep the
  block fallback only for when the button or `StaticPopup_Show` is unavailable.
- **Selling tab breakdown**: the optional readout shows the result plus `Sale | AH cut |
  Deposit | Vendor`, using the actual deposit from `self:GetDeposit()` and
  `Auctionator.Constants.AfterAHCut`. Do not simplify it back to a single profit line unless
  asked; labels are localized like the tooltip strings.
- **Options panel is registered at `PLAYER_LOGIN`** via `Settings.RegisterCanvasLayoutCategory`
  with an `InterfaceOptions_AddCategory` fallback; the panel is built lazily. Options labels
  are English; only tooltip and Selling tab breakdown strings are localized.

## Gotchas

- The Forever client mixes old and new APIs: use `_G.C_Item.GetItemInfo` when present,
  and `GetMouseFoci` (11.0+) with `GetMouseFocus` fallback. `C_Item.GetItemInfo` returns
  `sellPrice` as the **11th** return value, and may return nil while item data is loading.
- `{ f() }` must be used with care: always build fresh return tables as `{ get(...) }`
  (contiguous) rather than `unpack` on sparse tables.
- `GetMoneyString(amount, true)` returns colored coin text; wrap profit lines with
  `|cff40ff40` / `|cffff4040` and `|r` exactly like the Selling tab text.
- `AuctionatorSaleItemMixin.OnUpdate` may be nil on some builds — guard before wrapping.
  `self.TitleArea.Text` may not exist early; bail out without creating the FontString.
- `OnTooltipCleared` hook clears `ourTip[tooltip]`; keep it registered so stale line
  counts never block/trigger a redraw.
- Avoid printing anything on load/login; `/aprofit status` output goes through `print`.
