# Auctionator Profit

![Auctionator Profit](assets/screenshots-side-by-side.png)

**See what an item really earns you, right in its tooltip.**

Auctionator Profit is a World of Warcraft addon for the **WoW: Forever** client (versions 1.60.2 and 1.60.1; `Interface: 16002, 16001`) that works alongside [**Auctionator**](https://www.curseforge.com/wow/addons/auctionator). Hover an item to see what you would actually earn over vendoring it, optionally only while holding **Shift**. Auctionator already shows the auction price; this addon uses that price to show the profit. It also asks for confirmation before Auctionator posts a listing that would sell below vendor.

## Features

- **Tooltip values:** profit over vendor on item tooltips, calculated from Auctionator's auction price. Auctionator already shows the auction price itself, so it is not repeated; the vendor price is used for the math but is not shown either.
- **Profit math:** the buyout after the 5% auction house cut, minus the listing deposit, minus what a vendor would pay.
- **Three display modes:** **Shift only** (default), **Always**, or **Off**. **Always** follows Auctionator's tooltip style: a regular hover shows one item, and holding Shift shows the whole stack.
- **Hold Shift hint:** a muted hint line tells you Shift has values for the hovered item; press or release Shift and the tooltip updates immediately.
- **Stack-aware:** holding Shift while hovering a stack (bags, bank, etc.) shows vendor, auction and profit totals for the whole stack, with the count next to the `Profit` or `Loss` label (for example `Profit x5`). In Shift only mode, values already require Shift, so the stack total is shown whenever the line appears.
- **Loss warning:** negative profit is shown in red as `Loss: -X`; profit is green.
- **Selling tab confirmation:** before posting a listing that would earn less than vendoring, shows a modal confirmation showing the loss. Works for both the quantity and stack layouts and uses the deposit Auctionator calculated for the current listing. You can disable the confirmation in the settings.
- **Optional Selling tab breakdown:** show the result and the full calculation (sale total, AH cut, deposit, vendor value) next to the item name in Auctionator's Selling tab, with color-coded labels, deductions and result.
- **Localized display strings:** 11 client locales, with English fallback.
- **Settings panel:** Options > AddOns > Auctionator Profit, with a Reset to defaults button.
- **Slash commands:** `/aprofit` and `/auctionatorprofit`.
- **Addon List icon:** uses the gold coin icon (`INV_Misc_Coin_02`) in the in-game AddOns list.
- **Quiet on login:** no chat messages when you log in or reload.

## Tooltip line

```
Profit                     1s 25c
```

- Uses the same two-column layout as Auctionator's tooltip rows: the label sits on the left and the money value is right-aligned on the same line (`AddDoubleLine`).
- **Profit:** green when positive, red `Loss` with a negative value when negative. When showing a stack total, the count is appended in light blue next to the label, like Auctionator's `Auction x16`. It is calculated from Auctionator's auction price, minus the auction house cut, the listing deposit and the vendor value. Auctionator already shows the auction price and the vendor price is not repeated, so neither gets its own line from this addon.
- The line only appears when both an Auctionator price and a vendor sell price are available. Items with no scan data or no vendor value add nothing.
- In Shift only mode, without Shift held, you get a single `Hold Shift for Auctionator profit` hint instead of the profit line, but only for items that would show a profit (toggleable).
- In Always mode, a regular hover shows the single-item profit. Holding Shift changes the line to the whole-stack total, matching Auctionator's stack tooltip behavior, and releasing Shift changes it back.

## Selling tab breakdown

When enabled, Auctionator's Selling tab shows a two-line profit readout next to the item name:

```
Profit: 16s 70c
Sale: 20s | AH cut: -1s | Deposit: -30c | Vendor: -2s
```

- The result is green for profit and red for `Loss: -X`. The breakdown sits to the right of the result on the same row, aligned with the left edge of the quantity input box.
- The detail line uses muted labels, color-coded deduction signs (orange for the auction cut and deposit, blue for the vendor value) and the client's colored money text.
- Works for both Selling tab layouts: quantity × unit price and stacks × stack price.
- Uses the deposit Auctionator calculated for the current listing (`GetDeposit`) and Auctionator's `AfterAHCut`.

The tooltip profit uses the **Selling tab listing duration** setting for the deposit (24 hours by default: 60% of vendor value; 8 hours: 20%; 2 hours: 5%), rounded up to whole copper. The Selling tab itself uses the deposit Auctionator computes for the actual listing.

## Requirements

- The WoW: Forever client (Interface 16002 / 16001)
- [**Auctionator**](https://www.curseforge.com/wow/addons/auctionator) (dependency). Prices come from Auctionator's public API, so the profit line only appears for items with an Auctionator price and a vendor value.

## Installation

1. Copy the `AuctionatorProfit` folder into `Interface/AddOns`, or extract `AuctionatorProfit.zip` there.
2. Enable the addon in the in-game AddOns list and `/reload`.
3. Hover an item: without Shift you'll see the hint; hold Shift to see the values (or set the mode to Always in the settings).

## Settings

Open **Options > AddOns > Auctionator Profit** or run `/aprofit options`:

- **Tooltip mode:** Always / Shift only / Off
- **Show the "Hold Shift" hint while an item is hovered**
- **Confirm before posting when the profit is below vendor**
- **Show the profit breakdown next to the item name in the Selling tab**
- **Tooltip listing duration (deposit):** 2 hours (5%) / 8 hours (20%) / 24 hours (60%)
- **Reset to defaults**

## Commands

All commands use `/aprofit` (alias `/auctionatorprofit`):

| Command | Description |
| --- | --- |
| `/aprofit` or `/aprofit status` | Print the current settings. |
| `/aprofit always` | Show tooltip values without Shift. |
| `/aprofit shift` | Show tooltip values only while holding Shift (default). |
| `/aprofit off` | Turn tooltip values off. |
| `/aprofit hint` | Toggle the "Hold Shift" hint. |
| `/aprofit confirm` | Toggle the below-vendor confirmation dialog (`block` also works). |
| `/aprofit text` | Toggle the profit breakdown in Auctionator's Selling tab. |
| `/aprofit duration 2\|8\|24` | Set the listing duration used for the tooltip deposit. |
| `/aprofit options` or `/aprofit config` | Open the settings panel. |
| `/aprofit reset` | Reset all settings to defaults. |
| `/aprofit help` or `/aprofit ?` | Show the command list. |

## Files

| File | Purpose |
| --- | --- |
| `AuctionatorProfit.toc` | Addon metadata (`Interface: 16002, 16001`, depends on Auctionator, SavedVariables `AuctionatorProfitDB`, `IconTexture`). |
| `AuctionatorProfit.lua` | The entire addon in a single file. |
| `AGENTS.md` | Development notes and design decisions. |
| `build.mjs` | Development tooling: bumps the version in the `.toc` and builds the publish archive (`node build.mjs`). |
| `AuctionatorProfit.zip` | Publish archive containing only the `.toc` and `.lua` inside an `AuctionatorProfit/` folder (git-ignored). |
| `assets/icon.png` | Addon icon for the project listing (site asset only, not shipped). |
| `assets/screenshot*.png` | Publish-page screenshots (site assets only, not shipped). |
| `assets/screenshots-side-by-side.png` | Composite screenshot hero image used in README/DESCRIPTION (site asset only, not shipped). |
| `DESCRIPTION.md` | Project description for the CurseForge page. |
| `CHANGELOG.md` | Release notes. |

## Development

Requires Node to run the build script. Run from anywhere; paths resolve relative to the addon folder:

```sh
node build.mjs               # bump patch and build
node build.mjs minor         # bump minor
node build.mjs major         # bump major
node build.mjs --to 1.2.0    # set an exact version
node build.mjs --dry-run     # preview the version change
```

The script bumps `## Version:` in the `.toc`, rebuilds `AuctionatorProfit.zip` from scratch, and verifies the archive contains only `AuctionatorProfit.toc` and `AuctionatorProfit.lua` under an `AuctionatorProfit/` folder. Development docs, the build script, assets, git metadata, and the previous archive are excluded.

There is no test suite. A Lua syntax check (`luajit -bl AuctionatorProfit.lua >/dev/null`) is useful if available; verify in-game with `/reload` and `/aprofit status`.
