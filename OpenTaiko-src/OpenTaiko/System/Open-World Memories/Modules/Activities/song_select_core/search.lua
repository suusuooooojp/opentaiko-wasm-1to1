---@diagnostic disable: undefined-global, undefined-field, need-check-nil, unused-local
-- song_select_core search: glue between sort_search_dialog and the song list.

local SongSearch = require("SongSearch")
local SongTitle = require("Songs.Title")

local M = {}
local G   -- shared state injected by Script.lua

function M.init(g)
    G = g
end

-- picks up the dialog's parameters (Lib/SongSearch, ss_search_ready), searches the current folder
-- and opens the results as a virtual folder
-- once per frame while sort_search_dialog is inactive; true when a search was applied
function M.checkSearchReady()
    if G.songList == nil then return false end
    local sav = GetSaveFile(G.highlightedPlayer)
    local wasmPending = (SHARED:GetSharedString("ss_wasm_search_pending") == "1")
    local counterReady = sav ~= nil and math.floor(sav:GetGlobalCounter("ss_search_ready") + 0.5) == 1
    if not wasmPending and not counterReady then return false end

    if wasmPending then
        SHARED:SetSharedString("ss_wasm_search_pending", "0")
    end
    if sav ~= nil then
        pcall(function() sav:SetGlobalCounter("ss_search_ready", 0) end)
    end

    local fromRoot = wasmPending or (sav ~= nil and math.floor(sav:GetGlobalCounter("ss_wasm_search_root") + 0.5) == 1)
    if sav ~= nil and math.floor(sav:GetGlobalCounter("ss_wasm_search_root") + 0.5) == 1 then
        pcall(function() sav:SetGlobalCounter("ss_wasm_search_root", 0) end)
    end

    -- the search scope: root for the integrated search modal, or the current folder for F1 dialog
    local ssn        = G.songList:GetSelectedSongNode()
    local baseFolder = fromRoot and G.songList:GetRoot()
        or ((ssn ~= nil and not ssn.IsRoot) and ssn.Parent or G.songList:GetRoot())

    local rawQuery = SHARED:GetSharedString("ss_title") or ""
    local folderTitle = (rawQuery ~= "" and ("検索結果: " .. rawQuery) or "検索結果")

    if fromRoot and baseFolder ~= nil then
        -- Fast Unicode-normalized C# search across all localized titles/subtitles, maker, and genre
        local okCs, csResults = pcall(function() return G.songList:SearchSongsByText(rawQuery) end)
        if okCs and csResults ~= nil then
            local count = csResults.Count or 0
            SHARED:SetSharedString("ss_wasm_search_count", tostring(count))
            if count > 0 then
                local opened = false
                local okOpen, resOpen = pcall(function()
                    return G.songList:OpenVirtualFolderFromList(baseFolder, csResults, folderTitle)
                end)
                if okOpen and resOpen then
                    opened = true
                else
                    local luaResults = {}
                    for i = 0, count - 1 do
                        luaResults[#luaResults + 1] = csResults[i]
                    end
                    opened = G.songList:OpenVirtualFolder(baseFolder, luaResults, folderTitle)
                end
                if opened then
                    G.applySort()
                    local sel = G.songList:GetSelectedSongNode()
                    if sel ~= nil and not sel.IsSong then
                        G.songList:Move(1)
                    end
                    G.navRefreshPage()
                    G.sounds.Decide:Play()
                    return true
                end
            end
            G.sounds.Cancel:Play()
            return true
        end
    end

    local results = {}
    if baseFolder ~= nil then
        if fromRoot then
            local q = rawQuery:lower():gsub("^%s+", ""):gsub("%s+$", "")
            local seen = {}
            local function collectGlobal(folderNode)
                if folderNode == nil then return end
                for i = 0, (folderNode.ChildrenCount or 0) - 1 do
                    local node = folderNode:Child(i)
                    if node ~= nil then
                        if node.IsSong then
                            local t = (SongTitle.of(node) or ""):lower()
                            local st = (SongTitle.subtitleOf(node) or ""):lower()
                            if q == "" or t:find(q, 1, true) or st:find(q, 1, true) then
                                local key = (SongTitle.of(node) or "") .. "\0" .. (SongTitle.subtitleOf(node) or "")
                                if key == "\0" then key = tostring(node.UniqueId or i) end
                                if not seen[key] then
                                    seen[key] = true
                                    results[#results + 1] = node
                                end
                            end
                        elseif node.IsFolder and node.Genre ~= "__WASM_SEARCH__" then
                            collectGlobal(node)
                        end
                    end
                end
            end
            collectGlobal(baseFolder)
        else
            folderTitle = "Search Results"
            SongSearch.collectSongs(baseFolder, SongSearch.buildPredicate(SongSearch.read(sav)), results)
        end
    end

    SHARED:SetSharedString("ss_wasm_search_count", tostring(#results))

    if #results > 0 then
        G.songList:OpenVirtualFolder(baseFolder, results, folderTitle)
        G.applySort()
        if fromRoot then
            local sel = G.songList:GetSelectedSongNode()
            if sel ~= nil and not sel.IsSong then
                G.songList:Move(1)
            end
        end
        G.navRefreshPage()
        G.sounds.Decide:Play()
    else
        G.sounds.Cancel:Play()
    end
    return true
end

return M
