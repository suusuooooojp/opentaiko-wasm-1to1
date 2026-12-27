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
    if math.floor(sav:GetGlobalCounter("ss_search_ready") + 0.5) ~= 1 then return false end
    sav:SetGlobalCounter("ss_search_ready", 0)

    local fromRoot = math.floor(sav:GetGlobalCounter("ss_wasm_search_root") + 0.5) == 1
    if fromRoot then
        sav:SetGlobalCounter("ss_wasm_search_root", 0)
    end

    -- the search scope: root for the integrated search bar, or the current folder for F1 dialog
    local ssn        = G.songList:GetSelectedSongNode()
    local baseFolder = fromRoot and G.songList:GetRoot()
        or ((ssn ~= nil and not ssn.IsRoot) and ssn.Parent or G.songList:GetRoot())

    local results = {}
    local folderTitle = "Search Results"
    if baseFolder ~= nil then
        if fromRoot then
            local rawQuery = SHARED:GetSharedString("ss_title") or ""
            local q = rawQuery:lower():gsub("^%s+", ""):gsub("%s+$", "")
            local seen = {}
            local function collectGlobal(folderNode)
                for i = 0, folderNode.ChildrenCount - 1 do
                    local node = folderNode:Child(i)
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
                    elseif node.IsFolder then
                        collectGlobal(node)
                    end
                end
            end
            collectGlobal(baseFolder)
            folderTitle = q ~= "" and ("検索結果: " .. rawQuery) or "検索結果"
        else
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
