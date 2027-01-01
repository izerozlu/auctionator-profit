local ADDON_NAME, ns = ...

local type, pairs, ipairs, select, pcall, tonumber = type, pairs, ipairs, select, pcall, tonumber
local math_floor, math_ceil = math.floor, math.ceil
local string_match = string.match
local table_concat = table.concat

local CHAT_PREFIX = "|cffffd100Auctionator Profit|r: "
local COLOR_PROFIT = "|cff40ff40"
local COLOR_BELOW = "|cffff4040"
local COLOR_HINT = "|cff9d9d9d"
local COLOR_LABEL = "|cff9d9d9d"
local COLOR_SEP = "|cff4f4f4f"
local COLOR_CUT = "|cffffa64d"
local COLOR_VENDOR = "|cff7fbfff"
local COLOR_RESET = "|r"

local DEFAULTS = {
  mode = "shift",           -- "always" | "shift" | "off"
  showHint = true,          -- show "Hold Shift..." while in shift mode and Shift is up
  blockBelowVendor = true,  -- confirm before posting below vendor in Auctionator's Selling tab
  showSellingText = false,  -- show the profit breakdown in Auctionator's Selling tab
  duration = 24,            -- listing duration used for the tooltip deposit (2, 8 or 24)
}
ns.DEFAULTS = DEFAULTS

-- ---------------------------------------------------------------------------
-- Localized tooltip strings
-- ---------------------------------------------------------------------------

local strings = {
  enUS = {
    PROFIT = "Profit",
    BELOW = "Loss",
    HINT = "Hold Shift for Auctionator profit",
    SALE = "Sale: ",
    AH_CUT = "AH cut: ",
    DEPOSIT = "Deposit: ",
    VENDOR = "Vendor: ",
    CONFIRM_LOSS = "This listing would lose %s compared to vendoring the item. Post it anyway?",
  },
  deDE = {
    PROFIT = "Gewinn",
    BELOW = "Verlust",
    HINT = "Shift halten für Auktionsgewinn",
    SALE = "Verkauf: ",
    AH_CUT = "AH-Gebühr: ",
    DEPOSIT = "Kaution: ",
    VENDOR = "Händler: ",
    CONFIRM_LOSS = "Dieses Angebot würde %s weniger einbringen als der Verkauf an einen Händler. Trotzdem einstellen?",
  },
  frFR = {
    PROFIT = "Profit",
    BELOW = "Perte",
    HINT = "Maintenez Maj pour le profit",
    SALE = "Vente : ",
    AH_CUT = "Commission HV : ",
    DEPOSIT = "Dépôt : ",
    VENDOR = "Marchand : ",
    CONFIRM_LOSS = "Cette enchère vous ferait perdre %s par rapport à la vente à un marchand. La publier quand même ?",
  },
  esES = {
    PROFIT = "Beneficio",
    BELOW = "Pérdida",
    HINT = "Mantén Mayús para el beneficio",
    SALE = "Venta: ",
    AH_CUT = "Comisión subasta: ",
    DEPOSIT = "Depósito: ",
    VENDOR = "Vendedor: ",
    CONFIRM_LOSS = "Esta subasta perdería %s en comparación con vender el objeto a un vendedor. ¿Publicarla de todos modos?",
  },
  esMX = {
    PROFIT = "Ganancia",
    BELOW = "Pérdida",
    HINT = "Mantén Mayús para la ganancia",
    SALE = "Venta: ",
    AH_CUT = "Comisión subasta: ",
    DEPOSIT = "Depósito: ",
    VENDOR = "Vendedor: ",
    CONFIRM_LOSS = "Esta subasta perdería %s en comparación con vender el objeto a un vendedor. ¿Publicarla de todas formas?",
  },
  itIT = {
    PROFIT = "Profitto",
    BELOW = "Perdita",
    HINT = "Tieni premuto Maiusc per il profitto",
    SALE = "Vendita: ",
    AH_CUT = "Commissione asta: ",
    DEPOSIT = "Deposito: ",
    VENDOR = "Mercante: ",
    CONFIRM_LOSS = "Questa asta perderebbe %s rispetto alla vendita al mercante. Pubblicarla comunque?",
  },
  ptBR = {
    PROFIT = "Lucro",
    BELOW = "Prejuízo",
    HINT = "Segure Shift para o lucro",
    SALE = "Venda: ",
    AH_CUT = "Taxa do leilão: ",
    DEPOSIT = "Caução: ",
    VENDOR = "Vendedor: ",
    CONFIRM_LOSS = "Este leilão teria uma perda de %s em relação à venda ao vendedor. Publicar mesmo assim?",
  },
  ruRU = {
    PROFIT = "Прибыль",
    BELOW = "Убыток",
    HINT = "Удерживайте Shift для прибыли",
    SALE = "Продажа: ",
    AH_CUT = "Комиссия аукциона: ",
    DEPOSIT = "Залог: ",
    VENDOR = "Торговец: ",
    CONFIRM_LOSS = "Этот лот принесёт на %s меньше, чем продажа торговцу. Всё равно выставить?",
  },
  koKR = {
    PROFIT = "수익",
    BELOW = "손실",
    HINT = "Shift를 누르면 경매 수익 표시",
    SALE = "판매: ",
    AH_CUT = "경매 수수료: ",
    DEPOSIT = "보증금: ",
    VENDOR = "상점: ",
    CONFIRM_LOSS = "이 경매는 상점 판매보다 %s 손해입니다. 그래도 등록하시겠습니까?",
  },
  zhCN = {
    PROFIT = "利润",
    BELOW = "亏损",
    HINT = "按住 Shift 查看拍卖利润",
    SALE = "出售: ",
    AH_CUT = "拍卖手续费: ",
    DEPOSIT = "保管费: ",
    VENDOR = "商人: ",
    CONFIRM_LOSS = "该拍卖将比卖给商人少赚 %s。仍要上架吗？",
  },
  zhTW = {
    PROFIT = "利潤",
    BELOW = "虧損",
    HINT = "按住 Shift 查看拍賣利潤",
    SALE = "出售: ",
    AH_CUT = "拍賣手續費: ",
    DEPOSIT = "保管費: ",
    VENDOR = "商人: ",
    CONFIRM_LOSS = "此拍賣將比賣給商人少賺 %s。仍要上架嗎？",
  },
}

local locale = type(_G.GetLocale) == "function" and _G.GetLocale() or "enUS"
local L = strings[locale] or strings.enUS
ns.L = L

-- ---------------------------------------------------------------------------
-- Profit math
-- ---------------------------------------------------------------------------

-- Auction house cut kept by the house (5%).
ns.AH_CUT = 0.95

-- Listing deposit as a percentage of the total vendor value, by duration.
-- Kept as whole percents so the ceiling is computed on integers: multiplying
-- by 0.2 or 0.05 in floating point can overshoot an exact copper and round up
-- by one (for example 15 * 0.2 = 3.0000000000000004).
ns.DEPOSIT_RATES = { [2] = 5, [8] = 20, [24] = 60 }
ns.DURATIONS = { 2, 8, 24 }

-- Net profit of a listing: the buyout after the cut, minus the deposit,
-- minus what a vendor would have paid for the same quantity.
function ns.CalculateProfit(gross, vendorEach, qty, deposit, cut)
  cut = cut or ns.AH_CUT
  qty = qty or 1
  return math_floor((gross or 0) * cut) - (deposit or 0) - (vendorEach or 0) * qty
end

-- Deposit for a listing, rounded up to whole copper.
function ns.DepositFor(vendorTotal, duration)
  if not vendorTotal or vendorTotal <= 0 then return 0 end
  local percent = ns.DEPOSIT_RATES[duration] or ns.DEPOSIT_RATES[24]
  return math_ceil(vendorTotal * percent / 100)
end

-- Colored money text when the client provides it, plain "1g 2s 3c" otherwise.
local function Money(copper)
  copper = math_floor((tonumber(copper) or 0) + 0.5)
  if copper < 0 then copper = -copper end
  if type(_G.GetMoneyString) == "function" then
    local ok, text = pcall(_G.GetMoneyString, copper, true)
    if ok and type(text) == "string" then return text end
  end
  local gold = math_floor(copper / 10000)
  local silver = math_floor(copper / 100) % 100
  local rest = copper % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = gold .. "g" end
  if silver > 0 then parts[#parts + 1] = silver .. "s" end
  if rest > 0 or #parts == 0 then parts[#parts + 1] = rest .. "c" end
  return table_concat(parts, " ")
end
ns.Money = Money

-- ---------------------------------------------------------------------------
-- Saved settings
-- ---------------------------------------------------------------------------

local dbCache

local function NormalizeDB(db)
  if db.mode ~= "always" and db.mode ~= "shift" and db.mode ~= "off" then
    db.mode = DEFAULTS.mode
  end
  if db.showHint == nil then db.showHint = DEFAULTS.showHint end
  if db.blockBelowVendor == nil then db.blockBelowVendor = DEFAULTS.blockBelowVendor end
  if db.showSellingText == nil then db.showSellingText = DEFAULTS.showSellingText end
  if type(db.duration) ~= "number" or not ns.DEPOSIT_RATES[db.duration] then
    db.duration = DEFAULTS.duration
  end
  db.showHint = db.showHint and true or false
  db.blockBelowVendor = db.blockBelowVendor and true or false
  db.showSellingText = db.showSellingText and true or false
  return db
end

local function DB()
  if dbCache then return dbCache end
  local db = _G.AuctionatorProfitDB
  if type(db) ~= "table" then
    db = {}
    _G.AuctionatorProfitDB = db
  end
  NormalizeDB(db)
  dbCache = db
  return db
end
ns.GetDB = DB

-- ---------------------------------------------------------------------------
-- Item tooltips
-- ---------------------------------------------------------------------------

local GameTooltip = _G.GameTooltip
local ItemRefTooltip = _G.ItemRefTooltip

-- What we last added to each tooltip: the line count right after our lines and
-- the item it described. Only used to refuse a Shift redraw when another addon
-- added its own lines after us (a redraw would wipe them).
local ourTip = {}

local function ShiftDown()
  return type(_G.IsShiftKeyDown) == "function" and _G.IsShiftKeyDown() and true or false
end

-- Item link and sell price, or nil while the item data is still loading.
local function GetItemInfo(link, id)
  local get = (_G.C_Item and _G.C_Item.GetItemInfo) or _G.GetItemInfo
  if type(get) ~= "function" then return nil end
  local info
  if link then
    local ok, result = pcall(function() return { get(link) } end)
    if ok and type(result) == "table" and result[1] ~= nil then info = result end
  end
  if not info and id then
    local ok, result = pcall(function() return { get(id) } end)
    if ok and type(result) == "table" and result[1] ~= nil then info = result end
  end
  if not info then
    if id and _G.C_Item and type(_G.C_Item.RequestLoadItemDataByID) == "function" then
      pcall(_G.C_Item.RequestLoadItemDataByID, id)
    end
    return nil
  end
  return { link = info[2] or link, sell = tonumber(info[11]) or 0 }
end

-- Lowest auction buyout per item from Auctionator's price database, or nil
-- when Auctionator has no scan data for the item.
local function GetAuctionPrice(link, id)
  local ok, api = pcall(function()
    return _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
  end)
  if not ok or type(api) ~= "table" then return nil end

  local function valid(value)
    if type(value) ~= "number" then return nil end
    if _G.issecretvalue and _G.issecretvalue(value) then return nil end
    if value <= 0 then return nil end
    return math_floor(value)
  end

  if link and type(api.GetAuctionPriceByItemLink) == "function" then
    local callOk, price = pcall(api.GetAuctionPriceByItemLink, ADDON_NAME, link)
    local value = callOk and valid(price)
    if value then return value end
  end
  if id and type(api.GetAuctionPriceByItemID) == "function" then
    local callOk, price = pcall(api.GetAuctionPriceByItemID, ADDON_NAME, id)
    local value = callOk and valid(price)
    if value then return value end
  end
  return nil
end

-- Stack size of the item under the mouse, so tooltip totals match the stack
-- the player is pointing at (bag items, bank items, etc.).
local function HoveredCount()
  local ok, count = pcall(function()
    local focus
    if type(_G.GetMouseFoci) == "function" then
      local foci = _G.GetMouseFoci()
      if type(foci) == "table" then focus = foci[1] end
    elseif type(_G.GetMouseFocus) == "function" then
      focus = _G.GetMouseFocus()
    end
    if not focus then return 1 end
    if focus.hasItem == false then return 1 end
    local raw = focus.count
    if raw == nil and type(focus.GetParent) == "function" then
      local parent = focus:GetParent()
      if parent then raw = parent.count end
    end
    if raw == nil then return 1 end
    if _G.issecretvalue and _G.issecretvalue(raw) then return 1 end
    local n = tonumber(raw)
    if not n or n < 1 then return 1 end
    return math_floor(n)
  end)
  if ok and type(count) == "number" and count >= 1 then return count end
  return 1
end

-- True only when the tooltip on screen is showing an item, never a unit or a
-- restricted combat tooltip whose data cannot be read back safely.
local function ShowsItem(tip)
  local ok, yes = pcall(function()
    if tip.GetTooltipData and _G.Enum and _G.Enum.TooltipDataType then
      local d = tip:GetTooltipData()
      if type(d) ~= "table" then return false end
      local t = d.type
      if _G.issecretvalue and _G.issecretvalue(t) then return false end
      return t == _G.Enum.TooltipDataType.Item
    end
    local _, link = tip:GetItem()
    if _G.issecretvalue and _G.issecretvalue(link) then return false end
    return type(link) == "string"
  end)
  return ok and yes == true
end

local function ProcessTooltip(tooltip, data)
  if not tooltip then return end
  if tooltip.IsForbidden and tooltip:IsForbidden() then return end

  local db = DB()
  local mode = db.mode

  local _, link = tooltip:GetItem()
  if _G.issecretvalue and _G.issecretvalue(link) then link = nil end
  if type(link) ~= "string" or link == "" then
    link = data and type(data.link) == "string" and data.link or nil
  end

  local id = data and data.id
  if type(id) ~= "number" then id = nil end
  if not id and link then id = tonumber(string_match(link, "item:(%d+)")) end
  if not link and not id then
    ourTip[tooltip] = nil
    return
  end

  local info = GetItemInfo(link, id)
  if not info then
    ourTip[tooltip] = { n = tooltip:NumLines(), id = id }
    return
  end
  if info.link then link = info.link end
  local vendorEach = info.sell
  local auction = GetAuctionPrice(link, id)
  local hasValue = vendorEach > 0 and auction ~= nil

  if mode == "off" then
    ourTip[tooltip] = { n = tooltip:NumLines(), id = id }
    return
  end

  if mode == "shift" and not ShiftDown() then
    if db.showHint and hasValue then
      tooltip:AddLine(COLOR_HINT .. L.HINT .. COLOR_RESET, 1, 1, 1, true)
    end
    ourTip[tooltip] = { n = tooltip:NumLines(), id = id }
    return
  end

  if not hasValue then
    ourTip[tooltip] = { n = tooltip:NumLines(), id = id }
    return
  end

  -- Match Auctionator's stack tooltip behavior: normal hover shows one item,
  -- holding Shift shows the whole stack. In Shift-only mode Shift is already
  -- down here (the hint path returned above), so both modes use the stack.
  local qty = 1
  if mode == "shift" or ShiftDown() then
    qty = HoveredCount()
  end
  local vendorTotal = vendorEach * qty
  local deposit = ns.DepositFor(vendorTotal, db.duration)
  local profit = ns.CalculateProfit(auction * qty, vendorEach, qty, deposit, ns.AH_CUT)

  -- Match Auctionator's tooltip rows: label on the left, value right-aligned.
  -- With multiple items, append the count to the label like Auctionator's
  -- "Auction x16" row so the total is not mistaken for a single item.
  local label, value, r, g, b
  if profit >= 0 then
    label, value = L.PROFIT, Money(profit)
    r, g, b = 0.25, 1, 0.25
  else
    label, value = L.BELOW, "-" .. Money(-profit)
    r, g, b = 1, 0.25, 0.25
  end
  if qty > 1 then
    label = label .. " " .. COLOR_VENDOR .. "x" .. qty .. COLOR_RESET
  end
  if type(tooltip.AddDoubleLine) == "function" then
    tooltip:AddDoubleLine(label, value, r, g, b, r, g, b)
  else
    tooltip:AddLine(label .. ": " .. value, r, g, b, true)
  end

  ourTip[tooltip] = { n = tooltip:NumLines(), id = id }
end

-- Redraw an item tooltip only when nothing else has appended lines after us.
local function RedrawTooltip(tooltip)
  if not tooltip or not tooltip.IsShown or not tooltip:IsShown() then return end
  local rec = ourTip[tooltip]
  if rec then
    if rec.n ~= nil and tooltip.NumLines and tooltip:NumLines() ~= rec.n then return end
    if rec.id and tooltip.GetTooltipData then
      local d = tooltip:GetTooltipData()
      if type(d) == "table" and type(d.id) == "number" and d.id ~= rec.id then return end
    elseif rec.id and tooltip.GetItem then
      local _, _, id = tooltip:GetItem()
      if type(id) == "number" and id ~= rec.id then return end
    end
  end
  if not (tooltip.RefreshData and ShowsItem(tooltip)) then return end
  pcall(tooltip.RefreshData, tooltip)
end

function ns.RefreshVisibleTooltips()
  RedrawTooltip(GameTooltip)
  RedrawTooltip(ItemRefTooltip)
end

local function OnModifierStateChanged(key)
  if type(key) ~= "string" or not key:find("SHIFT", 1, true) then return end
  local mode = DB().mode
  if mode ~= "shift" and mode ~= "always" then return end
  RedrawTooltip(GameTooltip)
  RedrawTooltip(ItemRefTooltip)
end

local function OnItemTooltip(tooltip, data)
  if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
  pcall(ProcessTooltip, tooltip, data)
end

local function RegisterTooltipHooks()
  if not GameTooltip then return end

  local function OnCleared(tooltip)
    ourTip[tooltip] = nil
  end
  if type(GameTooltip.HookScript) == "function" then
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipCleared", OnCleared)
  end
  if ItemRefTooltip and type(ItemRefTooltip.HookScript) == "function" then
    pcall(ItemRefTooltip.HookScript, ItemRefTooltip, "OnTooltipCleared", OnCleared)
  end

  -- Forever is built on the retail tooltip pipeline (TooltipDataProcessor)
  -- even though the interface number looks like Classic, so probe for the old
  -- script type instead of checking the client version.
  local modern = false
  if _G.TooltipDataProcessor and type(_G.TooltipDataProcessor.AddTooltipPostCall) == "function"
    and _G.Enum and _G.Enum.TooltipDataType and _G.Enum.TooltipDataType.Item then
    local ok, hasLegacy = pcall(function()
      return type(GameTooltip.HasScript) == "function" and GameTooltip:HasScript("OnTooltipSetItem")
    end)
    modern = not ok or not hasLegacy
  end

  if modern then
    pcall(_G.TooltipDataProcessor.AddTooltipPostCall, _G.Enum.TooltipDataType.Item, OnItemTooltip)
  else
    local function LegacyItemTooltip(tooltip)
      pcall(ProcessTooltip, tooltip, nil)
      pcall(tooltip.Show, tooltip)
    end
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", LegacyItemTooltip)
    if ItemRefTooltip and type(ItemRefTooltip.HookScript) == "function" then
      pcall(ItemRefTooltip.HookScript, ItemRefTooltip, "OnTooltipSetItem", LegacyItemTooltip)
    end
  end
end

-- ---------------------------------------------------------------------------
-- Auctionator Selling tab: confirm below-vendor posts + optional profit breakdown
-- ---------------------------------------------------------------------------

local function SetupSelling()
  local mixin = _G.AuctionatorSaleItemMixin
  if type(mixin) ~= "table" or type(mixin.GetDeposit) ~= "function" then return end

  -- Vendor price per item, cached per link on the sale item frame. Returns nil
  -- while the item data has not loaded yet.
  local function VendorEach(self, link)
    if type(link) ~= "string" or link == "" then return nil end
    if self.apVendorLink ~= link then
      local get = (_G.C_Item and _G.C_Item.GetItemInfo) or _G.GetItemInfo
      if type(get) ~= "function" then return nil end
      local ok, info = pcall(function() return { get(link) } end)
      if not ok or type(info) ~= "table" or info[1] == nil then return nil end
      local sell = tonumber(info[11]) or 0
      local vendorable = sell > 0
      local util = _G.Auctionator and _G.Auctionator.Utilities
      if util and type(util.IsVendorable) == "function" then
        local utilOk, result = pcall(util.IsVendorable, info)
        if utilOk then vendorable = result and true or false end
      end
      self.apVendorLink = link
      self.apVendor = vendorable and sell or 0
    end
    return self.apVendor
  end

  -- Handles both Selling tab layouts: a quantity with a unit price, and a
  -- stack layout with a price per stack. Returns the full breakdown so the
  -- Selling tab can show each part of the calculation.
  local function SaleBreakdown(self)
    local item = self.itemInfo
    if type(item) ~= "table" or item.count == 0 then return nil end

    local qty, gross
    if self.Quantity then
      if not self.Price or not self.BidPrice or type(self.Quantity.GetNumber) ~= "function"
        or type(self.Price.GetAmount) ~= "function" or type(self.BidPrice.GetAmount) ~= "function" then
        return nil
      end
      qty = self.Quantity:GetNumber()
      local unit = self.Price:GetAmount()
      if unit == 0 then unit = self.BidPrice:GetAmount() end
      gross = unit * qty
    else
      if not item.stackSize then return nil end
      if type(self.GetNumStacks) ~= "function" or type(self.GetStackSize) ~= "function"
        or not self.StackPrice or type(self.StackPrice.GetAmount) ~= "function"
        or type(self.GetBidAmount) ~= "function" then
        return nil
      end
      local stacks, size = self:GetNumStacks(), self:GetStackSize()
      local stackPrice = self.StackPrice:GetAmount()
      if stackPrice == 0 then stackPrice = self:GetBidAmount() end
      qty, gross = stacks * size, stackPrice * stacks
    end

    if type(qty) ~= "number" or qty <= 0 or type(gross) ~= "number" then return nil end
    local vendor = VendorEach(self, item.itemLink)
    if vendor == nil then return nil end
    local deposit = tonumber(self:GetDeposit()) or 0
    local constants = _G.Auctionator and _G.Auctionator.Constants
    local cutRate = (constants and type(constants.AfterAHCut) == "number") and constants.AfterAHCut or ns.AH_CUT
    local profit = math_floor(ns.CalculateProfit(gross, vendor, qty, deposit, cutRate))
    return {
      qty = qty,
      gross = gross,
      cut = gross - math_floor(gross * cutRate),
      deposit = deposit,
      vendor = vendor * qty,
      profit = profit,
    }
  end

  local function SafeSaleBreakdown(self)
    local ok, breakdown = pcall(SaleBreakdown, self)
    if ok and type(breakdown) == "table" and type(breakdown.profit) == "number" then
      return breakdown
    end
    return nil
  end

  -- "Sale | AH cut | Deposit | Vendor" detail line, plus the colored result.
  local function FormatBreakdown(b)
    local result
    if b.profit < 0 then
      result = COLOR_BELOW .. L.BELOW .. ": -" .. Money(-b.profit) .. COLOR_RESET
    else
      result = COLOR_PROFIT .. L.PROFIT .. ": " .. Money(b.profit) .. COLOR_RESET
    end
    local sep = COLOR_SEP .. " | " .. COLOR_RESET
    local detail =
      COLOR_LABEL .. L.SALE .. COLOR_RESET .. Money(b.gross)
      .. sep .. COLOR_LABEL .. L.AH_CUT .. COLOR_RESET
      .. COLOR_CUT .. "-" .. COLOR_RESET .. Money(b.cut)
      .. sep .. COLOR_LABEL .. L.DEPOSIT .. COLOR_RESET
      .. COLOR_CUT .. "-" .. COLOR_RESET .. Money(b.deposit)
      .. sep .. COLOR_LABEL .. L.VENDOR .. COLOR_RESET
      .. COLOR_VENDOR .. "-" .. COLOR_RESET .. Money(b.vendor)
    return result, detail
  end

  local function FindPostButton(self)
    local direct = self.PostButton or self.Postbutton or self.PostBtn
    if direct and type(direct.GetScript) == "function" then return direct end
    local ok = pcall(function()
      for key, value in pairs(self) do
        if type(key) == "string" and key:lower():find("post", 1, true)
          and type(value) == "table" and type(value.GetScript) == "function" then
          direct = value
          break
        end
      end
    end)
    if ok and direct then return direct end

    local seen = {}
    local function scan(root, depth)
      if depth > 3 or type(root.GetChildren) ~= "function" then return nil end
      local childrenOk, children = pcall(function() return { root:GetChildren() } end)
      if not childrenOk or type(children) ~= "table" then return nil end
      for _, child in ipairs(children) do
        if not seen[child] then
          seen[child] = true
          if type(child.GetObjectType) == "function" and child:GetObjectType() == "Button" then
            local name = type(child.GetName) == "function" and child:GetName()
            local text = type(child.GetText) == "function" and child:GetText()
            if (type(name) == "string" and name:lower():find("post", 1, true))
              or (type(text) == "string" and text:lower():find("post", 1, true)) then
              return child
            end
          end
          local found = scan(child, depth + 1)
          if found then return found end
        end
      end
      return nil
    end
    return scan(self, 1)
  end

  local pendingLossConfirm
  local function ShowLossConfirm(self, button, original, profit, ...)
    if type(_G.StaticPopup_Show) ~= "function" or type(_G.StaticPopupDialogs) ~= "table" then
      return false
    end
    local data = { button = button, original = original, args = { ... } }
    _G.StaticPopupDialogs["AUCTIONATORPROFIT_CONFIRM_LOSS"] = {
      text = L.CONFIRM_LOSS,
      button1 = _G.YES or "Yes",
      button2 = _G.NO or "No",
      OnAccept = function(_, popupData)
        local pending = popupData or pendingLossConfirm
        pendingLossConfirm = nil
        if pending and pending.button and pending.original then
          pcall(pending.original, pending.button, unpack(pending.args))
        end
      end,
      timeout = 0,
      whileDead = true,
      hideOnEscape = true,
      preferredIndex = 3,
    }
    local ok, dialog = pcall(_G.StaticPopup_Show,
      "AUCTIONATORPROFIT_CONFIRM_LOSS", Money(-profit), nil, data)
    if ok and dialog ~= nil then
      pendingLossConfirm = data
      return true
    end
    pendingLossConfirm = nil
    return false
  end

  local function InstallPostConfirm(self)
    local button = self.apPostButton
    if button then
      local script = type(button.GetScript) == "function" and button:GetScript("OnClick")
      if script == self.apPostClickWrapper then return end
    end
    button = FindPostButton(self)
    if not button then return end
    local original = type(button.GetScript) == "function" and button:GetScript("OnClick")
    if type(original) ~= "function" then return end
    local wrapper
    wrapper = function(clicked, ...)
      if DB().blockBelowVendor then
        local breakdown = SafeSaleBreakdown(self)
        if breakdown and breakdown.profit < 0 then
          if ShowLossConfirm(self, clicked, original, breakdown.profit, ...) then
            return
          end
        end
      end
      return original(clicked, ...)
    end
    if type(button.SetScript) ~= "function" then return end
    local ok = pcall(button.SetScript, button, "OnClick", wrapper)
    if not ok then return end
    self.apPostButton = button
    self.apPostClickWrapper = wrapper
  end

  local origState = mixin.GetPostButtonState
  if type(origState) == "function" then
    mixin.GetPostButtonState = function(self, ...)
      local allowed = origState(self, ...)
      if not allowed then return false end
      InstallPostConfirm(self)
      if not DB().blockBelowVendor then return allowed end
      local breakdown = SafeSaleBreakdown(self)
      if breakdown == nil or breakdown.profit >= 0 then return allowed end
      -- Let the button stay clickable once we can confirm the post with a
      -- dialog. Until the button is hooked, fall back to blocking it.
      if self.apPostButton then return allowed end
      return false
    end
  end

  -- Align the readout with the quantity input box when the layout has one.
  local function SellingAnchor(self, title)
    local candidates = { self.Quantity, self.StackQuantity, self.NumStacks, self.StackCount }
    for i = 1, #candidates do
      local frame = candidates[i]
      local kind = type(frame)
      if (kind == "table" or kind == "userdata") and type(frame.SetPoint) == "function" then
        return frame
      end
    end
    return title
  end

  local origUpdate = mixin.OnUpdate
  if type(origUpdate) == "function" then
    mixin.OnUpdate = function(self, ...)
      origUpdate(self, ...)
      InstallPostConfirm(self)
      local resultFs, detailFs = self.apProfitText, self.apProfitDetail
      local function Clear()
        if resultFs then resultFs:SetText("") end
        if detailFs then detailFs:SetText("") end
      end
      if not DB().showSellingText then Clear() return end
      local title = self.TitleArea and self.TitleArea.Text
      if not title then Clear() return end
      if not resultFs then
        resultFs = self:CreateFontString(nil, "BACKGROUND", "GameFontHighlightLarge")
        resultFs:SetPoint("BOTTOMLEFT", SellingAnchor(self, title), "TOPLEFT", 120, 18)
        resultFs:SetJustifyH("LEFT")
        self.apProfitText = resultFs
      end
      if not detailFs then
        detailFs = self:CreateFontString(nil, "BACKGROUND", "GameFontHighlightSmall")
        detailFs:SetPoint("LEFT", resultFs, "RIGHT", 12, 0)
        detailFs:SetJustifyH("LEFT")
        self.apProfitDetail = detailFs
      end
      local breakdown = SafeSaleBreakdown(self)
      if breakdown == nil then Clear() return end
      local result, detail = FormatBreakdown(breakdown)
      resultFs:SetText(result)
      detailFs:SetText(detail)
    end
  end
end

-- ---------------------------------------------------------------------------
-- Options panel (Settings > AddOns > Auctionator Profit)
-- ---------------------------------------------------------------------------

local MODE_ORDER = { "always", "shift", "off" }
local MODE_LABELS = { always = "Always", shift = "Shift only", off = "Off" }
local DURATION_LABELS = { [2] = "2 hours (5%)", [8] = "8 hours (20%)", [24] = "24 hours (60%)" }

local optionsPanel, optionsCategory, optionsWidgets
local RefreshOptionWidgets

local function Changed()
  if RefreshOptionWidgets then RefreshOptionWidgets() end
  ns.RefreshVisibleTooltips()
end

function ns.ResetDefaults()
  local db = DB()
  for key, value in pairs(DEFAULTS) do db[key] = value end
  Changed()
  return db
end

local function AddCheck(parent, key, label, x, y)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", x, y)
  local text = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
  text:SetText(label)
  cb:SetScript("OnClick", function(self)
    DB()[key] = self:GetChecked() and true or false
    Changed()
  end)
  return cb
end

local function AddCycle(parent, x, y, getter, setter, refresh)
  local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  btn:SetPoint("TOPLEFT", x, y)
  btn:SetSize(300, 24)
  btn:SetScript("OnClick", function()
    local current = getter()
    local index = 1
    for i, value in ipairs(refresh.values) do
      if value == current then index = i break end
    end
    setter(refresh.values[(index % #refresh.values) + 1])
  end)
  btn.update = function()
    local value = getter()
    btn:SetText(refresh.label .. ": " .. (refresh.labels[value] or tostring(value)))
  end
  return btn
end

local function BuildOptions()
  if optionsPanel then return optionsPanel end

  local panel = CreateFrame("Frame", nil, UIParent)
  panel.name = "Auctionator Profit"
  panel:Hide()

  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("Auctionator Profit")

  local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  desc:SetPoint("TOPLEFT", 16, -42)
  desc:SetWidth(560)
  desc:SetJustifyH("LEFT")
  desc:SetText("Shows profit over vendor in item tooltips, using Auctionator's auction price. Profit is the buyout after the auction house cut, minus the listing deposit and what a vendor would pay.")

  local tooltipHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  tooltipHeader:SetPoint("TOPLEFT", 16, -100)
  tooltipHeader:SetText("Tooltips")

  local modeButton = AddCycle(panel, 16, -124,
    function() return DB().mode end,
    function(value) DB().mode = value; Changed() end,
    { label = "Tooltip mode", values = MODE_ORDER, labels = MODE_LABELS })

  local hintCheck = AddCheck(panel, "showHint", "Show the \"Hold Shift\" hint while an item is hovered", 16, -160)

  local sellingHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  sellingHeader:SetPoint("TOPLEFT", 16, -202)
  sellingHeader:SetText("Auctionator Selling tab")

  local blockCheck = AddCheck(panel, "blockBelowVendor", "Confirm before posting below vendor", 16, -226)
  local textCheck = AddCheck(panel, "showSellingText", "Show the profit breakdown next to the item name in the Selling tab", 16, -260)

  local durationHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  durationHeader:SetPoint("TOPLEFT", 16, -302)
  durationHeader:SetText("Tooltip listing duration (deposit)")

  local durationButton = AddCycle(panel, 16, -326,
    function() return DB().duration end,
    function(value) DB().duration = value; Changed() end,
    { label = "Duration", values = ns.DURATIONS, labels = DURATION_LABELS })

  local resetButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  resetButton:SetPoint("TOPLEFT", 16, -372)
  resetButton:SetSize(140, 24)
  resetButton:SetText("Reset to defaults")
  resetButton:SetScript("OnClick", function() ns.ResetDefaults() end)

  local footer = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  footer:SetPoint("TOPLEFT", 16, -410)
  footer:SetText("Chat commands: /aprofit or /auctionatorprofit (see /aprofit help).")

  optionsWidgets = {
    mode = modeButton,
    hint = hintCheck,
    block = blockCheck,
    text = textCheck,
    duration = durationButton,
  }

  RefreshOptionWidgets = function()
    if not optionsWidgets then return end
    optionsWidgets.mode.update()
    optionsWidgets.duration.update()
    optionsWidgets.hint:SetChecked(DB().showHint)
    optionsWidgets.block:SetChecked(DB().blockBelowVendor)
    optionsWidgets.text:SetChecked(DB().showSellingText)
  end

  panel:SetScript("OnShow", function() RefreshOptionWidgets() end)
  panel.OnRefresh = function() RefreshOptionWidgets() end

  optionsPanel = panel
  return panel
end

local function RegisterOptions()
  if optionsCategory then return end
  local panel = BuildOptions()
  if _G.Settings and type(_G.Settings.RegisterCanvasLayoutCategory) == "function"
    and type(_G.Settings.RegisterAddOnCategory) == "function" then
    local ok, category = pcall(_G.Settings.RegisterCanvasLayoutCategory, panel, "Auctionator Profit")
    if ok and category then
      local registered = pcall(_G.Settings.RegisterAddOnCategory, category)
      if registered then
        optionsCategory = category
        return
      end
    end
  end
  if type(_G.InterfaceOptions_AddCategory) == "function" then
    pcall(_G.InterfaceOptions_AddCategory, panel)
  end
end

function ns.OpenOptions()
  RegisterOptions()
  if optionsCategory and _G.Settings and type(_G.Settings.OpenToCategory) == "function" then
    local id = type(optionsCategory.GetID) == "function" and optionsCategory:GetID() or nil
    if id and pcall(_G.Settings.OpenToCategory, id) then return end
  end
  if optionsPanel and type(_G.InterfaceOptionsFrame_OpenToCategory) == "function" then
    pcall(_G.InterfaceOptionsFrame_OpenToCategory, optionsPanel)
    pcall(_G.InterfaceOptionsFrame_OpenToCategory, optionsPanel)
  end
end

-- ---------------------------------------------------------------------------
-- Slash commands
-- ---------------------------------------------------------------------------

local function PrintStatus()
  local db = DB()
  print(CHAT_PREFIX .. "tooltip mode: " .. (MODE_LABELS[db.mode] or db.mode) .. ".")
  print(CHAT_PREFIX .. "Shift hint: " .. (db.showHint and "on" or "off") .. ".")
  print(CHAT_PREFIX .. "confirm below-vendor posts: " .. (db.blockBelowVendor and "on" or "off") .. ".")
  print(CHAT_PREFIX .. "Selling tab profit breakdown: " .. (db.showSellingText and "on" or "off") .. ".")
  print(CHAT_PREFIX .. ("listing duration: %d hours (deposit %d%%)."):format(
    db.duration, ns.DEPOSIT_RATES[db.duration] or 0))
end

local function PrintHelp()
  print(CHAT_PREFIX .. "commands:")
  print("  /aprofit always | shift | off - when tooltip values are shown.")
  print("  /aprofit hint - toggle the \"Hold Shift\" hint.")
  print("  /aprofit confirm - toggle the below-vendor confirmation dialog.")
  print("  /aprofit text - toggle the Selling tab profit breakdown.")
  print("  /aprofit duration 2 | 8 | 24 - duration used for the tooltip deposit.")
  print("  /aprofit options - open the settings panel.")
  print("  /aprofit reset - reset settings to defaults.")
  print("  /aprofit status - print current settings.")
end

local function HandleSlash(msg)
  msg = strtrim(msg or "")
  local cmd, rest = msg:match("^(%S+)%s*(.-)$")
  cmd = (cmd or ""):lower()
  rest = strtrim(rest or "")

  if cmd == "" or cmd == "status" then
    PrintStatus()
    return
  end
  if cmd == "always" or cmd == "shift" or cmd == "off" then
    DB().mode = cmd
    Changed()
    print(CHAT_PREFIX .. "tooltip mode set to " .. MODE_LABELS[cmd] .. ".")
    return
  end
  if cmd == "hint" then
    local db = DB()
    db.showHint = not db.showHint
    Changed()
    print(CHAT_PREFIX .. "Shift hint " .. (db.showHint and "on" or "off") .. ".")
    return
  end
  if cmd == "confirm" or cmd == "block" then
    local db = DB()
    db.blockBelowVendor = not db.blockBelowVendor
    Changed()
    print(CHAT_PREFIX .. "below-vendor confirmation " .. (db.blockBelowVendor and "on" or "off") .. ".")
    return
  end
  if cmd == "text" then
    local db = DB()
    db.showSellingText = not db.showSellingText
    Changed()
    print(CHAT_PREFIX .. "Selling tab profit breakdown " .. (db.showSellingText and "on" or "off") .. ".")
    return
  end
  if cmd == "duration" then
    local hours = tonumber(rest:match("^(%d+)"))
    if not hours or not ns.DEPOSIT_RATES[hours] then
      print(CHAT_PREFIX .. "duration must be 2, 8 or 24.")
      return
    end
    DB().duration = hours
    Changed()
    print(CHAT_PREFIX .. ("listing duration set to %d hours (deposit %d%%)."):format(hours, ns.DEPOSIT_RATES[hours]))
    return
  end
  if cmd == "options" or cmd == "config" then
    ns.OpenOptions()
    return
  end
  if cmd == "reset" then
    ns.ResetDefaults()
    print(CHAT_PREFIX .. "settings reset to defaults.")
    return
  end
  if cmd == "help" or cmd == "?" then
    PrintHelp()
    return
  end
  print(CHAT_PREFIX .. "unknown command \"" .. cmd .. "\". Use /aprofit help.")
end

SLASH_AUCTIONATORPROFIT1 = "/aprofit"
SLASH_AUCTIONATORPROFIT2 = "/auctionatorprofit"
SlashCmdList.AUCTIONATORPROFIT = HandleSlash

-- ---------------------------------------------------------------------------
-- Startup
-- ---------------------------------------------------------------------------

RegisterTooltipHooks()
SetupSelling()

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("MODIFIER_STATE_CHANGED")
events:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 == ADDON_NAME then
      DB()
    end
  elseif event == "PLAYER_LOGIN" then
    DB()
    RegisterOptions()
  elseif event == "MODIFIER_STATE_CHANGED" then
    OnModifierStateChanged(arg1)
  end
end)
