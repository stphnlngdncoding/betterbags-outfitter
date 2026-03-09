local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")

  -- Bail if either addon is missing
  if not Outfitter then return end
  local libStub = LibStub and LibStub("AceAddon-3.0", true)
  if not libStub then return end
  local bb = libStub:GetAddon("BetterBags", true)
  if not bb then return end
  local categories = bb:GetModule("Categories", true)
  local context = bb:GetModule("Context", true)
  if not categories or not context then return end

  local outfitLookup = nil
  local createdCategories = {}  -- tracks category names we've registered

  local function buildLookup()
    local lookup = {}
    if not Outfitter:IsInitialized() then return lookup end
    local settings = Outfitter.Settings
    if not settings or not settings.Outfits then return lookup end
    for _, outfits in pairs(settings.Outfits) do
      for _, outfit in ipairs(outfits) do
        if outfit.Items then
          for _, itemInfo in pairs(outfit.Items) do
            local id = itemInfo.Code
            if id and id > 0 and not lookup[id] then
              lookup[id] = "Outfit: " .. outfit.Name
            end
          end
        end
      end
    end
    return lookup
  end

  local function getLookup()
    if not outfitLookup then
      outfitLookup = buildLookup()
    end
    return outfitLookup
  end

  -- Wipe our outfit categories from BetterBags' internal cache so empty
  -- sections don't linger after items leave the bags, then reprocess.
  local function resetAndReprocess()
    for catName in pairs(createdCategories) do
      local cat = categories.ephemeralCategories[catName]
      if cat then
        for itemID in pairs(cat.itemList) do
          categories.ephemeralCategoryByItemID[itemID] = nil
        end
        categories.ephemeralCategories[catName] = nil
      end
    end
    wipe(createdCategories)
    outfitLookup = nil
    categories:ReprocessAllItems(context:New('OutfitterIntegration'))
  end

  Outfitter:RegisterOutfitEvent("WEAR_OUTFIT", resetAndReprocess)
  Outfitter:RegisterOutfitEvent("UNWEAR_OUTFIT", resetAndReprocess)
  Outfitter:RegisterOutfitEvent("EDIT_OUTFIT", resetAndReprocess)

  categories:RegisterCategoryFunction("BetterBagsOutfitter", function(data)
    local equipLoc = data.itemInfo.itemEquipLoc
    if not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP_IGNORE" then
      return nil
    end
    local itemID = data.itemInfo.itemID
    if not itemID then return nil end
    local catName = getLookup()[itemID] or "Outfit: Unassigned"
    createdCategories[catName] = true
    return catName
  end)

  print("BetterBags: Outfitter integration enabled.")
end)
