local LIST_ROW_HEIGHT = 16
local LIST_VISIBLE_ROWS = 22

local currentFilter = "ALL" -- "ALL", "FOUND", "MISSING"
local collapsedCategories = {}
local displayList = {}
local selectedBookTitle = nil
local currentPage = 1

local currentScrapingBook = nil
local isScraping = false
local texturesCloned = false

-- Timer-Variablen fuer stabiles Umblaettern ohne Server-Race-Condition
local pendingNextPage = false
local pendingRewind = false
local actionTimer = 0

-- Event-Frame
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("ITEM_TEXT_BEGIN")
eventFrame:RegisterEvent("ITEM_TEXT_READY")
eventFrame:RegisterEvent("ITEM_TEXT_CLOSED")

local function GetSafePlayerCoords()
if WorldMapFrame and not WorldMapFrame:IsVisible() then
    SetMapToCurrentZone()
    end
    local x, y = GetPlayerMapPosition("player")
    if x and y and (x > 0 or y > 0) then
        return string.format("%.1f, %.1f", x * 100, y * 100)
        end
        return "Unbekannt"
        end

        local function GetStaticCategory(title)
        for _, entry in ipairs(LoreDex_StaticDB) do
            if entry.title == title then
                return entry.category or "Allgemein"
                end
                end
                return "Sonstige"
                end

                function LoreDex_CloneQuestLogTextures()
                if texturesCloned or not QuestLogFrame then return end
                    texturesCloned = true

                    LoreDexFrame:SetWidth(QuestLogFrame:GetWidth())
                    LoreDexFrame:SetHeight(QuestLogFrame:GetHeight())

                    local regions = { QuestLogFrame:GetRegions() }
                    for _, region in ipairs(regions) do
                        if region:GetObjectType() == "Texture" then
                            local texPath = region:GetTexture()
                            local layer = region:GetDrawLayer()
                            if texPath and (layer == "ARTWORK" or layer == "BORDER") then
                                local newTex = LoreDexFrame:CreateTexture(nil, layer)
                                newTex:SetTexture(texPath)
                                newTex:SetWidth(region:GetWidth())
                                newTex:SetHeight(region:GetHeight())
                                newTex:SetTexCoord(region:GetTexCoord())

                                local point, relativeTo, relativePoint, xOfs, yOfs = region:GetPoint()
                                if point then
                                    newTex:SetPoint(point, LoreDexFrame, relativePoint, xOfs, yOfs)
                                    end
                                    end
                                    end
                                    end
                                    end

                                    -- Verzoegerte Blaetter-Steuerung, damit der 1.12 Client sich nicht verschluckt
                                    eventFrame:SetScript("OnUpdate", function()
                                    if not pendingNextPage and not pendingRewind then return end

                                        actionTimer = actionTimer - arg1
                                        if actionTimer > 0 then return end

                                            if pendingNextPage then
                                                pendingNextPage = false
                                                if ItemTextFrame and ItemTextFrame:IsVisible() and ItemTextHasNextPage() then
                                                    ItemTextNextPage()
                                                    end
                                                    elseif pendingRewind then
                                                        -- Zurueck auf Seite 1 blaettern, damit der Spieler das Buch normal ab Anfang lesen kann
                                                        if ItemTextFrame and ItemTextFrame:IsVisible() and (ItemTextGetPage() or 1) > 1 then
                                                            ItemTextPrevPage()
                                                            actionTimer = 0.03
                                                            else
                                                                pendingRewind = false
                                                                end
                                                                end
                                                                end)

                                    eventFrame:SetScript("OnEvent", function()
                                    if event == "ADDON_LOADED" and arg1 == "LoreDex" then
                                        if not LoreDexDB then
                                            LoreDexDB = {}
                                            end
                                            for _, book in pairs(LoreDexDB) do
                                                if book.category == "OctoWoW / Custom" then
                                                    book.category = "Sonstige"
                                                    end
                                                    end
                                                    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[LoreDex]|r Geladen. Oeffnen mit |cffffff00/ld|r | Export mit |cffffff00/ld export|r.")

                                                    elseif event == "ITEM_TEXT_BEGIN" then
                                                        -- Alten Zustand sauber zuruecksetzen
                                                        pendingNextPage = false
                                                        pendingRewind = false
                                                        currentScrapingBook = nil
                                                        isScraping = true

                                                        elseif event == "ITEM_TEXT_READY" and isScraping then
                                                            local title = ItemTextGetItem()
                                                            if not title or title == "" then return end

                                                                -- Falls das Buch bereits bekannt ist, nichts tun und dem Spieler Seite 1 lassen
                                                                if LoreDexDB[title] and not currentScrapingBook then
                                                                    isScraping = false
                                                                    return
                                                                    end

                                                                    -- Buch-Objekt beim ersten verfuegbaren ITEM_TEXT_READY anlegen
                                                                    if not currentScrapingBook then
                                                                        currentScrapingBook = {
                                                                            title = title,
                                                         category = GetStaticCategory(title),
                                                         zone = GetRealZoneText() or "Unbekannte Region",
                                                         subzone = GetSubZoneText() or "",
                                                         coords = GetSafePlayerCoords(),
                                                         date = date("%d.%m.%Y %H:%M"),
                                                         pages = {}
                                                                        }
                                                                        end

                                                                        local pageNum = ItemTextGetPage() or 1
                                                                        local text = ItemTextGetText() or ""
                                                                        currentScrapingBook.pages[pageNum] = text

                                                                        if ItemTextHasNextPage() then
                                                                            -- Kurz warten, bis der Client die Seite fertig verarbeitet hat
                                                                            actionTimer = 0.06
                                                                            pendingNextPage = true
                                                                            else
                                                                                -- Alle Seiten eingesammelt -> Speichern & auf Seite 1 zurueckblaettern
                                                                                isScraping = false
                                                                                LoreDexDB[currentScrapingBook.title] = currentScrapingBook
                                                                                DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[LoreDex]|r New Book Discovered: |cffffd100" .. currentScrapingBook.title .. "|r")
                                                                                currentScrapingBook = nil

                                                                                if pageNum > 1 then
                                                                                    actionTimer = 0.05
                                                                                    pendingRewind = true
                                                                                    end

                                                                                    if LoreDexFrame:IsVisible() then
                                                                                        LoreDex_BuildDisplayList()
                                                                                        LoreDex_UpdateList()
                                                                                        end
                                                                                        end

                                                                                        elseif event == "ITEM_TEXT_CLOSED" then
                                                                                            isScraping = false
                                                                                            currentScrapingBook = nil
                                                                                            pendingNextPage = false
                                                                                            pendingRewind = false
                                                                                            end
                                                                                            end)

                                    function LoreDex_BuildDisplayList()
                                    displayList = {}
                                    local seenTitles = {}
                                    local groupedBooks = {}
                                    local categoryOrder = {}
                                    local totalCount = 0
                                    local foundCount = 0

                                    local function AddBookToGroup(title, category, isFound)
                                    if not groupedBooks[category] then
                                        groupedBooks[category] = {}
                                        table.insert(categoryOrder, category)
                                        end

                                        if currentFilter == "ALL"
                                            or (currentFilter == "FOUND" and isFound)
                                            or (currentFilter == "MISSING" and not isFound) then
                                            table.insert(groupedBooks[category], {
                                                title = title,
                                                found = isFound
                                            })
                                            end
                                            end

                                            for _, entry in ipairs(LoreDex_StaticDB) do
                                                local title = entry.title
                                                local cat = entry.category or "Allgemein"
                                                seenTitles[title] = true
                                                totalCount = totalCount + 1

                                                local isFound = (LoreDexDB[title] ~= nil)
                                                if isFound then foundCount = foundCount + 1 end

                                                    AddBookToGroup(title, cat, isFound)
                                                    end

                                                    for title, book in pairs(LoreDexDB) do
                                                        if not seenTitles[title] then
                                                            local cat = book.category or "Sonstige"
                                                            totalCount = totalCount + 1
                                                            foundCount = foundCount + 1
                                                            AddBookToGroup(title, cat, true)
                                                            end
                                                            end

                                                            for _, cat in ipairs(categoryOrder) do
                                                                local booksInCat = groupedBooks[cat]
                                                                if table.getn(booksInCat) > 0 then
                                                                    local isCollapsed = collapsedCategories[cat] or false
                                                                    table.insert(displayList, {
                                                                        isHeader = true,
                                                                        category = cat,
                                                                        collapsed = isCollapsed
                                                                    })

                                                                    if not isCollapsed then
                                                                        for _, bookItem in ipairs(booksInCat) do
                                                                            table.insert(displayList, {
                                                                                isHeader = false,
                                                                                title = bookItem.title,
                                                                                found = bookItem.found
                                                                            })
                                                                            end
                                                                            end
                                                                            end
                                                                            end

                                                                            LoreDexCounterText:SetText(string.format("Read: %d/%d", foundCount, totalCount))
                                                                            end

                                                                            function LoreDex_UpdateList()
                                                                            local numItems = table.getn(displayList)
                                                                            FauxScrollFrame_Update(LoreDexScrollFrame, numItems, LIST_VISIBLE_ROWS, LIST_ROW_HEIGHT)
                                                                            local offset = FauxScrollFrame_GetOffset(LoreDexScrollFrame)

                                                                            for i = 1, LIST_VISIBLE_ROWS do
                                                                                local index = offset + i
                                                                                local button = getglobal("LoreDexListButton" .. i)
                                                                                local textObj = getglobal("LoreDexListButton" .. i .. "Text")
                                                                                local iconObj = getglobal("LoreDexListButton" .. i .. "Icon")
                                                                                local highlight = getglobal("LoreDexListButton" .. i .. "Highlight")

                                                                                if index <= numItems then
                                                                                    local item = displayList[index]
                                                                                    button.isHeader = item.isHeader

                                                                                    if item.isHeader then
                                                                                        button.category = item.category
                                                                                        button.bookTitle = nil
                                                                                        button.isFound = false
                                                                                        button.isSelected = false

                                                                                        textObj:SetText(item.category)
                                                                                        textObj:SetTextColor(1.0, 0.82, 0.0)
                                                                                        textObj:ClearAllPoints()
                                                                                        textObj:SetPoint("LEFT", button, "LEFT", 22, 0)

                                                                                        if item.collapsed then
                                                                                            iconObj:SetTexture("Interface\\Buttons\\UI-PlusButton-Up")
                                                                                            else
                                                                                                iconObj:SetTexture("Interface\\Buttons\\UI-MinusButton-Up")
                                                                                                end
                                                                                                iconObj:Show()
                                                                                                highlight:Hide()
                                                                                                else
                                                                                                    button.category = nil
                                                                                                    button.bookTitle = item.title
                                                                                                    button.isFound = item.found

                                                                                                    iconObj:SetTexture("")
                                                                                                    iconObj:Hide()

                                                                                                    textObj:ClearAllPoints()
                                                                                                    textObj:SetPoint("LEFT", button, "LEFT", 14, 0)

                                                                                                    if item.found then
                                                                                                        textObj:SetText(item.title)
                                                                                                        textObj:SetTextColor(0.9, 0.9, 0.9)
                                                                                                        else
                                                                                                            textObj:SetText("???")
                                                                                                            textObj:SetTextColor(0.5, 0.5, 0.5)
                                                                                                            end

                                                                                                            if item.found and selectedBookTitle == item.title then
                                                                                                                button.isSelected = true
                                                                                                                textObj:SetTextColor(1.0, 1.0, 1.0)
                                                                                                                highlight:Show()
                                                                                                                else
                                                                                                                    button.isSelected = false
                                                                                                                    highlight:Hide()
                                                                                                                    end
                                                                                                                    end

                                                                                                                    button:Show()
                                                                                                                    else
                                                                                                                        button:Hide()
                                                                                                                        end
                                                                                                                        end
                                                                                                                        end

                                                                                                                        function LoreDex_SetFilter(filterType)
                                                                                                                        currentFilter = filterType
                                                                                                                        FauxScrollFrame_SetOffset(LoreDexScrollFrame, 0)
                                                                                                                        LoreDex_BuildDisplayList()
                                                                                                                        LoreDex_UpdateList()
                                                                                                                        end

                                                                                                                        function LoreDex_OnEntryClick(button)
                                                                                                                        if button.isHeader then
                                                                                                                            collapsedCategories[button.category] = not collapsedCategories[button.category]
                                                                                                                            PlaySound("igMainMenuOptionCheckBoxOn")
                                                                                                                            LoreDex_BuildDisplayList()
                                                                                                                            LoreDex_UpdateList()
                                                                                                                            return
                                                                                                                            end

                                                                                                                            if not button.isFound then
                                                                                                                                return
                                                                                                                                end

                                                                                                                                selectedBookTitle = button.bookTitle
                                                                                                                                currentPage = 1
                                                                                                                                PlaySound("igQuestListSelect")
                                                                                                                                LoreDex_UpdateList()
                                                                                                                                LoreDex_RenderBook()
                                                                                                                                end

                                                                                                                                function LoreDex_RenderBook()
                                                                                                                                if not selectedBookTitle or not LoreDexDB[selectedBookTitle] then
                                                                                                                                    LoreDexBookTitle:SetText("Waehle ein Buch")
                                                                                                                                    LoreDexBookMeta:SetText("")
                                                                                                                                    LoreDexSimpleHTML:SetText("")
                                                                                                                                    LoreDexPageText:SetText("")
                                                                                                                                    LoreDexPrevPageButton:Disable()
                                                                                                                                    LoreDexNextPageButton:Disable()
                                                                                                                                    return
                                                                                                                                    end

                                                                                                                                    local book = LoreDexDB[selectedBookTitle]
                                                                                                                                    local totalPages = table.getn(book.pages)
                                                                                                                                    if totalPages == 0 then totalPages = 1 end

                                                                                                                                        LoreDexBookTitle:SetText(book.title)

                                                                                                                                        local locationStr = book.zone
                                                                                                                                        if book.subzone and book.subzone ~= "" and book.subzone ~= book.zone then
                                                                                                                                            locationStr = locationStr .. " - " .. book.subzone
                                                                                                                                            end
                                                                                                                                            LoreDexBookMeta:SetText(string.format("Location: %s (%s)\nDate: %s", locationStr, book.coords or "?", book.date or "?"))

                                                                                                                                            local rawText = book.pages[currentPage] or ""
                                                                                                                                            if not string.find(string.lower(rawText), "<html>") then
                                                                                                                                                rawText = string.gsub(rawText, "\n", "<BR/>")
                                                                                                                                                rawText = "<HTML><BODY><P>" .. rawText .. "</P></BODY></HTML>"
                                                                                                                                                end

                                                                                                                                                LoreDexSimpleHTML:SetText(rawText)
                                                                                                                                                LoreDexTextScrollFrame:SetVerticalScroll(0)

                                                                                                                                                LoreDexPageText:SetText(string.format("Page %d / %d", currentPage, totalPages))

                                                                                                                                                if currentPage > 1 then
                                                                                                                                                    LoreDexPrevPageButton:Enable()
                                                                                                                                                    else
                                                                                                                                                        LoreDexPrevPageButton:Disable()
                                                                                                                                                        end

                                                                                                                                                        if currentPage < totalPages then
                                                                                                                                                            LoreDexNextPageButton:Enable()
                                                                                                                                                            else
                                                                                                                                                                LoreDexNextPageButton:Disable()
                                                                                                                                                                end
                                                                                                                                                                end

                                                                                                                                                                function LoreDex_ChangePage(delta)
                                                                                                                                                                if not selectedBookTitle or not LoreDexDB[selectedBookTitle] then return end
                                                                                                                                                                    local totalPages = table.getn(LoreDexDB[selectedBookTitle].pages)
                                                                                                                                                                    local newPage = currentPage + delta

                                                                                                                                                                    if newPage >= 1 and newPage <= totalPages then
                                                                                                                                                                        currentPage = newPage
                                                                                                                                                                        PlaySound("igAbiliityPageTurn")
                                                                                                                                                                        LoreDex_RenderBook()
                                                                                                                                                                        end
                                                                                                                                                                        end

                                                                                                                                                                        function LoreDex_ShowExport()
                                                                                                                                                                        local staticTitles = {}
                                                                                                                                                                        for _, entry in ipairs(LoreDex_StaticDB) do
                                                                                                                                                                            staticTitles[entry.title] = true
                                                                                                                                                                            end

                                                                                                                                                                            local lines = {}
                                                                                                                                                                            for title, book in pairs(LoreDexDB) do
                                                                                                                                                                                if not staticTitles[title] then
                                                                                                                                                                                    local safeTitle = string.gsub(title, '"', '\\"')
                                                                                                                                                                                    local cat = book.category or "Sonstige"
                                                                                                                                                                                    table.insert(lines, string.format('    { title = "%s", category = "%s" }, -- Fundort: %s', safeTitle, cat, book.zone or "?"))
                                                                                                                                                                                    end
                                                                                                                                                                                    end

                                                                                                                                                                                    table.sort(lines)

                                                                                                                                                                                    local output = ""
                                                                                                                                                                                    if table.getn(lines) == 0 then
                                                                                                                                                                                        output = "-- Keine neuen Custom-Buecher gefunden, die noch nicht in Database.lua stehen."
                                                                                                                                                                                        else
                                                                                                                                                                                            output = table.concat(lines, "\n")
                                                                                                                                                                                            end

                                                                                                                                                                                            LoreDexExportEditBox:SetText(output)
                                                                                                                                                                                            LoreDexExportFrame:Show()
                                                                                                                                                                                            LoreDexExportEditBox:HighlightText()
                                                                                                                                                                                            LoreDexExportEditBox:SetFocus()
                                                                                                                                                                                            end

                                                                                                                                                                                            SLASH_LOREDEX1 = "/loredex"
                                                                                                                                                                                            SLASH_LOREDEX2 = "/ld"
                                                                                                                                                                                            SlashCmdList["LOREDEX"] = function(msg)
                                                                                                                                                                                            local cmd = string.lower(msg or "")
                                                                                                                                                                                            if cmd == "export" then
                                                                                                                                                                                                LoreDex_ShowExport()
                                                                                                                                                                                                else
                                                                                                                                                                                                    if LoreDexFrame:IsVisible() then
                                                                                                                                                                                                        LoreDexFrame:Hide()
                                                                                                                                                                                                        else
                                                                                                                                                                                                            LoreDexFrame:Show()
                                                                                                                                                                                                            end
                                                                                                                                                                                                            end
                                                                                                                                                                                                            end
