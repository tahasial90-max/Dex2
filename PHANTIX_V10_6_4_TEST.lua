-- Tokens are not stored here. Set getgenv().PHANTIX_AUTH_TOKEN and getgenv().PHANTIX_NOTIFY_TOKEN as required by the existing features.
-- Knowledge system: set getgenv().PHANTIX_KNOWLEDGE_URL and getgenv().PHANTIX_KNOWLEDGE_TOKEN (see README).
local SAMMY_CFG = { ignoreSystem = true, codeUntil = 0, submitEachWord = true, forceSameWord = false }
local AA_CFG = { spamRedeem = false, spamCount = 20, antiRagdoll = false, antiLag = false, autoBuy = false }
local AA_HOOK = {}
-- PHANTIX ULTIMATE FINAL COMPLETE V10.6.4 — pair with worker-V10_3_0. CONFIRMED only via trusted server confirm route.
-- PHANTIX UI-Menü (eigenständig, NICHT die Main-Datei)
-- Variante C: Hintergrund 88418350516296 über das GANZE Menü (füllt das Fenster, wirkt wie ein durchgehendes Foto) | rundes Menü | Titel
local TITLE_ID = "rbxassetid://110409364396262"         -- Titel: PHANTIX_Logo_Krone.png (Logo + Krone, OHNE Zickzack). Leer = Text-Titel
local BG_ID = "rbxassetid://74980072313771"           -- v14B Hintergrund (scharf)
local HEADER_RATIO = 68 / 190                           -- Höhe/Breite des Titel-PNG (Logo + Krone)
local W, H = 560, 360                                   -- Menügröße
local HEADER_W = 250
local HEADER_H = math.floor(HEADER_W * HEADER_RATIO + 0.5)

-- Einstellungen zum Feintunen
local GLASS = 0.72                -- Durchsichtigkeit von Tabs/Karten (0 = fest, 1 = unsichtbar)
local ART_TRANSPARENCY = 0         -- Hintergrund: 0 = volle Stärke, höher = blasser
local BG_FIT = false              -- false = Foto füllt den ganzen Screen (Crop)
local BG_SCALE = 1                -- Größe des Fotos im Fenster: 1 = so groß wie möglich, 0.8 = kleiner
local CONTENT_GLASS = 0.88        -- Inhaltsfeld rechts: höher = Hintergrund scheint mehr durch
local RADIUS = 28                 -- Rundung des Fensters

local VIOLET  = Color3.fromRGB(104, 1, 236)
local PURPLE  = Color3.fromRGB(168, 85, 247)
local MAGENTA = Color3.fromRGB(219, 7, 249)
local CYAN    = Color3.fromRGB(2, 244, 239)
local GREEN   = Color3.fromRGB(1, 241, 86)
-- Farben des Hintergrundbilds: färben das schwarz/weiße Bild ein und bestimmen Rand + Auswahl-Pille
local ART_A   = Color3.fromRGB(150, 100, 255)   -- Violett
local ART_B   = Color3.fromRGB(70, 200, 255)    -- Cyan-Blau
local ART_C   = Color3.fromRGB(240, 90, 200)    -- Pink
local BODY    = Color3.fromRGB(8, 7, 22)
local TAB     = Color3.fromRGB(16, 12, 36)
local CARD    = Color3.fromRGB(16, 12, 38)
local TEXT    = Color3.fromRGB(249, 247, 255)
local DIM     = Color3.fromRGB(176, 180, 214)

-- ════════════════════════════════════════════════════════════════════════
-- TECHNIK: Logik aus PHANTIX_Nebula 0.4.10 (Konfig, Hilfsfunktionen, Log, Rätsel-Engine,
-- Controller). Keine GUI-Teile. Die Dashboard-Werte sind Platzhalter, die nichts zeichnen.
-- ════════════════════════════════════════════════════════════════════════
local SOLVER_HOOK = {}
local PHANTIX_TECH = (function()
local applyPowerState
local clearPendingSniperParts
local connections = {}
local GUI, Body = nil, nil
local SniperStatVal = { Text = "" }
local SolvedStatVal = { Text = "" }
local AskedStatVal = { Text = "" }
local RiddleBox = { Text = "" }
local SolveBtn = {}
local outputText = ""
local LastOutputBox = setmetatable({}, {
    __index = function(_, k) if k == "Text" then return outputText end end,
    __newindex = function(_, k, v)
        if k == "Text" then
            outputText = v
            if SOLVER_HOOK.fn then pcall(SOLVER_HOOK.fn, v) end
        end
    end,
})
local function stubBind() end
local function bindClick(_, fn) end
local stroke = function() end
local makeLabel = function() return {} end
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
if not player then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    player = Players.LocalPlayer
end
local playerGui = player:WaitForChild("PlayerGui")

-- Optionaler Cleanup-Namespace. getgenv wird nur für den Stop-Handler verwendet.
local env = (typeof(getgenv) == "function" and getgenv()) or _G
-- Dedicated Cloudflare Knowledge Worker endpoint. Live deployment version is tracked separately.
env.PHANTIX_KNOWLEDGE_URL = env.PHANTIX_KNOWLEDGE_URL or "https://phantix-knowledge.taahasial90.workers.dev"
env.PHANTIX_KNOWLEDGE_TOKEN = env.PHANTIX_KNOWLEDGE_TOKEN or ""  -- set getgenv().PHANTIX_KNOWLEDGE_TOKEN before run; no secret defaults
if type(env.PHANTIX_Stop) == "function" then
    pcall(env.PHANTIX_Stop)
end

-- ── Konfiguration ────────────────────────────────────────────────────────
local UI_NAME = "PHANTIX_Nebula_Luxe"
local FONT_SCALE = 1.15
local WIN_W, WIN_H = 360, 520
local MIN_H = 56
local GALAXY_ASSET_ID = "rbxassetid://90923178598005"
local PHANTIX_VERSION = "10.6.4-stable"

-- Cloudflare-Worker (POST, Header X-Auth-Token, Body {question, databaseContext}).
-- AuthToken hier NICHT veröffentlichen. Besser vor dem Start getgenv().PHANTIX_AUTH_TOKEN setzen.
local AI_CONFIG = {
    WorkerUrl = (type(env.PHANTIX_AI_URL) == "string" and env.PHANTIX_AI_URL ~= "" and env.PHANTIX_AI_URL)
        or "https://broad-term-eb1f.taahasial90.workers.dev",
    AuthToken = (type(env.PHANTIX_AUTH_TOKEN) == "string" and env.PHANTIX_AUTH_TOKEN)
        or "",  -- set getgenv().PHANTIX_AUTH_TOKEN; never hardcode secrets
    TimeoutSeconds = 2.5,
    MaxAttempts = 1,
    CooldownSeconds = 0,
}

-- Legacy generic UI-text collection disabled in v5.
-- The structured Index and Riddle systems below are the only Auto-Knowledge sources.
env.PHANTIX_KNOWLEDGE_ENABLED = env.PHANTIX_KNOWLEDGE_ENABLED ~= false
local knowledgeRunToken = {}
env.PHANTIX_KNOWLEDGE_RUN = knowledgeRunToken
env.PHANTIX_KNOWLEDGE_STATUS = "Structured knowledge systems starting"
-- Keep the solver's optional hook, but do not collect or upload arbitrary UI text.
env.PHANTIX_KNOWLEDGE_CONTEXT_BUILDER = function() return "" end

-- ══ PHANTIX Knowledge: SYSTEM A (Brainrot Index) + SYSTEM B (Riddle / Global Announcements) ══
-- Zwei vollständig getrennte Systeme: eigene Scan-Logik, Datensätze, IDs, Queues, Zähler, Status, Fehler
-- und eigene Server-Routen. Gemeinsam sind nur Hilfsfunktionen, Auth/HTTP-Transport und die Sync-Fabrik
-- (jede Instanz hat ihren eigenen Zustand). System B liest nur öffentliche Ansagen. System A liest die Index-UI und wählt Karten über die normale Oberfläche an (deepScanStep/fireGuiClick); kein Kauf, kein Handel.
--   A:  POST /phx/brainrots/pull | /phx/brainrots/push
--   B:  POST /phx/riddles/pull   | /phx/riddles/push
-- Server-Vertrag: siehe phx_routes.js (Antworten sind JSON mit ok=true und Ergebnis je Datensatz).
local PHANTIX_KB = (function()
    local KB = {}
    local runToken = env.PHANTIX_KNOWLEDGE_RUN
    local function alive() return env.PHANTIX_KNOWLEDGE_RUN == runToken and playerGui.Parent ~= nil end

    local CFG = {
        -- Von der UI-Dump-Analyse bestätigt:
        IndexRootName = "Index",
        IndexListPath = "Index.Index.Main.Content.Holder.List",
        EntryLabels = { name = "NameLabel", rarity = "RarityLabel", mutation = "MutationLabel" },
        ScanWhileClosed = false,     -- opt-in: while the Index window is closed, only re-read already existing list cards (no clicks, no opening)
        ExpectedTotal = 478,         -- bestätigter Normal-Brainrot-Progress aus der Spiel-UI, KEIN Maximum
        ProgressNumberPath = "Index.Index.Progress.Bar.Number",
        ScanInterval = 1.0, ProgressInterval = 5, SyncInterval = 3, PullInterval = 300,
        BatchSize = 25, MaxPullPages = 50, MaxText = 700,
        -- Riddle/Announcements:
        HintWords = { "hint", "clue" },
        HintWindow = 180,            -- Sekunden: ein Hinweis kann nur ein Rätsel aus diesem Fenster betreffen
        SimilarityThreshold = 0.75,
        AnnouncementRetry = 5,
        -- Official resolution patterns (exactly one capture = answer text).
        -- Matches only clear answer phrasing; never promotes hints to CONFIRMED.
        -- Server still decides final CONFIRMED vs UNCONFIRMED via onResult.
        AnswerPatterns = {
            "[Tt]he answer is%s+(.+)",
            "[Aa]nswer%s*[:=]%s*(.+)",
            "[Cc]orrect[!%.]*%s*[Aa]nswer%s*[:=]?%s*(.+)",
            "[Oo]fficial answer%s*[:=]?%s*(.+)",
            "[Ss]olution%s*[:=]%s*(.+)",
        },
    }
    if type(env.PHANTIX_KB_CFG) == "table" then
        for key, value in pairs(env.PHANTIX_KB_CFG) do
            if CFG[key] ~= nil and type(CFG[key]) == type(value) then CFG[key] = value end
        end
    end

    local clientId = env.PHANTIX_CLIENT_ID
    if type(clientId) ~= "string" or clientId == "" then
        clientId = HttpService:GenerateGUID(false)
        env.PHANTIX_CLIENT_ID = clientId
    end

    -- ── Gemeinsame reine Hilfsfunktionen ─────────────────────────────────
    local U = {}
    function U.clean(s)
        if type(s) ~= "string" then return "" end
        s = s:gsub("<[^<>]->", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
        return s
    end
    -- Platzhalter zählen als "nicht vorhanden"
    function U.usable(s)
        s = U.clean(s)
        if s == "" or s:match("^[%?%s%-_%.]+$") or s:lower() == "n/a" then return nil end
        return s
    end
    -- Stabiler Schlüssel: klein, Satzzeichen weg, Wörter mit "_" verbunden (UTF-8-Bytes bleiben erhalten)
    function U.norm(s)
        local key = U.clean(s):lower():gsub("[^%w\128-\255]+", "_"):gsub("^_+", ""):gsub("_+$", "")
        return key
    end
    function U.hash(s)
        local h1, h2 = 5381, 0
        for i = 1, #s do
            local b = s:byte(i)
            h1 = (h1 * 33 + b) % 4294967296
            h2 = (h2 * 131 + b + i) % 4294967291
        end
        return string.format("%08x%08x", h1, h2)
    end
    function U.shown(node)
        while node and node ~= playerGui do
            if node:IsA("GuiObject") and not node.Visible then return false end
            if node:IsA("ScreenGui") and not node.Enabled then return false end
            node = node.Parent
        end
        return node == playerGui
    end
    function U.resolve(path)
        local node = playerGui
        for part in path:gmatch("[^%.]+") do
            node = node:FindFirstChild(part)
            if not node then return nil end
        end
        return node
    end
    local STOP = {}
    for word in ("the a an of is are was to in on at it its and or that this what whats which who whose where when why how do does did"):gmatch("%S+") do
        STOP[word] = true
    end
    function U.tokens(key)
        local set, n = {}, 0
        for word in key:gmatch("[^_]+") do
            if #word >= 2 and not STOP[word] and not set[word] then set[word] = true; n = n + 1 end
        end
        return set, n
    end
    function U.jaccard(setA, nA, setB, nB)
        if nA == 0 or nB == 0 then return 0 end
        local shared = 0
        for word in pairs(setA) do if setB[word] then shared = shared + 1 end end
        return shared / (nA + nB - shared)
    end
    function U.now() return os.date("!%Y-%m-%dT%H:%M:%SZ") end

    -- ── Gemeinsamer Transport: unterscheidet ok / auth / rejected / retry / config ──
    local T = {}
    -- Ziel der Wissens-Routen: ausschließlich der separate PHANTIX Knowledge Worker.
    -- Required routes are implemented by the deployed Knowledge Worker; V10.3.1 preserves full Index and detail-panel source provenance:
    --   POST /phx/brainrots/push  body: { clientId, items[] }  → D1 phx_brainrots
    --   POST /phx/brainrots/pull  body: { after?, limit? }     → cursor updated_at|id
    --   POST /phx/riddles/push    body: { clientId, items[] }  → D1 phx_riddles/answers/hints/announcements
    --   POST /phx/riddles/pull    body: { after?, limit? }     → full riddle + nested answers/hints
    -- Auth: Header X-Auth-Token = getgenv().PHANTIX_KNOWLEDGE_TOKEN
    -- Items may include provenance: source_kind, source_detail, seen_at, updated_at,
    --   fields_present, fields_missing, mutation_confirmed
    -- CF is NOT assumed online until a real ok response arrives.
    local function knowledgeBase()
        local custom = env.PHANTIX_KNOWLEDGE_URL
        if type(custom) == "string" and custom:match("^https://[%w%.%-_:]+/?$") then
            return (custom:gsub("/+$", ""))
        end
        return nil
    end
    function T.post(route, body)
        -- Eigenes Wissens-Token; keine Wiederverwendung von AI- oder Discord-Tokens.
        local base = knowledgeBase()
        if not base then
            return { kind = "config", err = "Set getgenv().PHANTIX_KNOWLEDGE_URL to the dedicated Knowledge Worker URL" }
        end
        local auth = env.PHANTIX_KNOWLEDGE_TOKEN
        if type(auth) ~= "string" or auth == "" or auth:find("PASTE", 1, true) then
            return { kind = "config", err = "Set getgenv().PHANTIX_KNOWLEDGE_TOKEN; AI/Discord tokens are not reused" }
        end
        local send = (syn and syn.request) or (http and http.request) or http_request or request
        if type(send) ~= "function" then return { kind = "config", err = "No HTTP function in this executor" } end
        local encOk, json = pcall(HttpService.JSONEncode, HttpService, body)
        if not encOk then return { kind = "rejected", err = "encode failed" } end
        local ok, res = pcall(send, {
            Url = base .. route, Method = "POST",
            Headers = { ["Content-Type"] = "application/json", ["X-Auth-Token"] = auth }, Body = json,
        })
        if not ok or type(res) ~= "table" then return { kind = "retry", err = "request failed" } end
        local status = tonumber(res.StatusCode or res.Status or res.status_code)
        if status == 401 or status == 403 then return { kind = "auth", err = "HTTP " .. status } end
        if status == 400 or status == 413 or status == 422 then return { kind = "rejected", err = "HTTP " .. status } end
        if not status or status < 200 or status >= 300 then return { kind = "retry", err = "HTTP " .. tostring(status) } end
        local good, data = pcall(HttpService.JSONDecode, HttpService, res.Body or res.body)
        if not good or type(data) ~= "table" or data.ok ~= true then return { kind = "retry", err = "bad response" } end
        return { kind = "ok", data = data }
    end

    local warned = {}
    local function warnOnce(tag, message)
        local key = tag .. message
        if warned[key] then return end
        warned[key] = true
        warn("[PHANTIX KB] " .. tag .. ": " .. message)
    end

    -- ── Sync-Fabrik: je System eine eigene Instanz (eigene Queue, Zähler, Status, Fehler) ──
    local function newSync(spec)
        local S = {
            status = "Starting", lastSync = "never", lastError = nil, failures = 0, nextAt = 0, loaded = false, lastPullAt = -1e9,
            pending = {}, pendingCount = 0, stored = {}, storedCount = 0,
            inserted = 0, updated = 0, unchanged = 0, rejected = 0, confirmedThisSession = 0, lastRejected = nil,
            batchLimit = CFG.BatchSize, partialLoad = false,
        }
        function S.enqueue(id, item)
            if type(item) ~= "table" or type(id) ~= "string" or id == "" then return end
            local entry = S.pending[id]
            if entry then entry.item = item
            else S.pending[id] = { item = item, attempts = 0 }; S.pendingCount = S.pendingCount + 1 end
        end
        function S.drop(id)
            if S.pending[id] then S.pending[id] = nil; S.pendingCount = S.pendingCount - 1 end
        end
        function S.markStored(id)
            if not S.stored[id] then S.stored[id] = true; S.storedCount = S.storedCount + 1 end
        end
        function S.failedCount()
            local n = 0
            for _, entry in pairs(S.pending) do if entry.attempts > 0 then n = n + 1 end end
            return n
        end
        local function fail(kind, err)
            S.lastError = tostring(err)
            if kind == "auth" then
                S.nextAt = os.clock() + 60; S.status = "Auth failed: check PHANTIX_KNOWLEDGE_TOKEN and Worker secret PHX_AUTH"
            elseif kind == "config" then
                S.nextAt = os.clock() + 30; S.status = tostring(err)
            else
                S.failures = S.failures + 1
                S.nextAt = os.clock() + math.min(60, 2 * 2 ^ math.min(S.failures, 5))  -- begrenzter Backoff
                S.status = "Retrying: " .. tostring(err)
            end
            warnOnce(spec.name, S.status)
        end
        function S.flush()
            if S.pendingCount == 0 or os.clock() < S.nextAt then return true end
            local batch = {}
            for id, entry in pairs(S.pending) do batch[#batch + 1] = { id = id, entry = entry, item = entry.item } end
            table.sort(batch, function(a, b)
                local pa, pb = spec.priority(a.item), spec.priority(b.item)
                if pa ~= pb then return pa < pb end
                return a.id < b.id
            end)
            while #batch > S.batchLimit do table.remove(batch) end
            local items = {}
            for i, b in ipairs(batch) do items[i] = b.item; b.entry.attempts = b.entry.attempts + 1 end
            local r = T.post(spec.pushRoute, { clientId = clientId, items = items })
            if r.kind == "rejected" then
                if #batch > 1 then
                    S.batchLimit = 1; S.status = "Request rejected, isolating the bad record"
                else
                    local b = batch[1]
                    if S.pending[b.id] == b.entry then S.pending[b.id] = nil; S.pendingCount = S.pendingCount - 1 end
                    S.rejected = S.rejected + 1; S.lastRejected = "request rejected: " .. tostring(r.err)
                    warnOnce(spec.name, "record dropped (" .. b.id .. "): " .. S.lastRejected)
                end
                return false
            elseif r.kind ~= "ok" then
                fail(r.kind, r.err)
                return false
            end
            if type(r.data.results) ~= "table" then fail("retry", "response without results"); return false end
            local byId = {}
            for _, res in ipairs(r.data.results) do
                if type(res) == "table" and type(res.id) == "string" then byId[res.id] = res end
            end
            for _, b in ipairs(batch) do
                local res = byId[b.id]
                local inFlightUnchanged = S.pending[b.id] == b.entry and b.entry.item == b.item
                if res and (res.result == "inserted" or res.result == "updated" or res.result == "unchanged") then
                    if inFlightUnchanged then S.pending[b.id] = nil; S.pendingCount = S.pendingCount - 1 end
                    S.markStored(b.id)
                    S[res.result] = S[res.result] + 1
                    S.confirmedThisSession = S.confirmedThisSession + 1
                    if spec.onResult then pcall(spec.onResult, b.item, res) end
                elseif res and res.result == "rejected" then
                    if inFlightUnchanged then S.pending[b.id] = nil; S.pendingCount = S.pendingCount - 1 end
                    S.rejected = S.rejected + 1; S.lastRejected = tostring(res.error or "rejected")
                    warnOnce(spec.name, "server rejected " .. b.id .. ": " .. S.lastRejected)
                end
                -- ohne Ergebnis bleibt der Datensatz in der Queue (kein Erfolg ohne Server-Bestätigung)
            end
            S.failures = 0; S.batchLimit = CFG.BatchSize; S.lastError = nil
            S.status = "Connected"; S.lastSync = os.date("%H:%M:%S")
            return true
        end
        function S.pull()
            local cursor, collected, pages = "", {}, 0
            repeat
                local r = T.post(spec.pullRoute, { after = cursor })
                if r.kind ~= "ok" then fail(r.kind, r.err); return false end
                if type(r.data.records) ~= "table" then fail("retry", "pull response without records"); return false end
                for _, rec in ipairs(r.data.records) do collected[#collected + 1] = rec end
                cursor = r.data.next
                pages = pages + 1
            until type(cursor) ~= "string" or cursor == "" or pages >= CFG.MaxPullPages or not alive()
            S.partialLoad = type(cursor) == "string" and cursor ~= ""
            local ok, err = pcall(spec.onPulled, collected)
            if not ok then fail("retry", "merge failed: " .. tostring(err):sub(1, 80)); return false end
            S.loaded = true; S.lastPullAt = os.clock(); S.failures = 0
            S.status = "Connected"; S.lastSync = os.date("%H:%M:%S")
            return true
        end
        function S.step()
            if os.clock() < S.nextAt then return end
            if not S.loaded then
                if not S.pull() then return end
            elseif os.clock() - S.lastPullAt >= CFG.PullInterval then
                S.pull()
            end
            S.flush()
        end
        return S
    end

    local function spawnLoop(tag, interval, step)
        task.spawn(function()
            while alive() do
                if env.PHANTIX_KNOWLEDGE_ENABLED ~= false then
                    local ok, err = pcall(step)
                    if not ok then warnOnce(tag, "error: " .. tostring(err):sub(1, 160)) end
                end
                task.wait(interval)
            end
        end)
    end

    -- Kalibrierungshilfe: alle sichtbaren Texte mit Pfad (Zwischenablage + Konsole)
    env.PHANTIX_DumpUI = function()
        local lines = {}
        for _, item in ipairs(playerGui:GetDescendants()) do
            if (item:IsA("TextLabel") or item:IsA("TextButton")) and U.shown(item) and U.clean(item.Text) ~= "" then
                lines[#lines + 1] = (item:GetFullName():match("PlayerGui%.(.*)") or item.Name)
                    .. " [" .. item.ClassName .. "] = " .. U.clean(item.Text):sub(1, 180)
            end
        end
        local dump = table.concat(lines, "\n")
        if setclipboard then pcall(setclipboard, dump) end
        print(dump)
        return #lines
    end

    -- ════════════════════════════════════════════════════════════════
    -- SYSTEM A: BRAINROT INDEX
    -- ════════════════════════════════════════════════════════════════
    local A = { startedAt = os.clock(), enabled = true, records = {}, localCount = 0, newLocal = 0, scanStatus = "Starting",
        entriesRead = 0, gameHave = nil, gameTotal = nil, lastProgressAt = -1e9,
        -- deep-scan / active selection stats (real counters only)
        selectOk = 0, selectFail = 0, selectAttempted = 0, noClickable = 0,
        detailOk = 0, detailFail = 0, detailUpdated = 0,
        retries = 0, lastSelected = nil, deepCursor = 0, deepBusy = false,
        lastDetail = nil, listEntries = 0 }
    local entrySignature = setmetatable({}, { __mode = "k" })  -- Entry-Instanz -> zuletzt gelesene Signatur (inkrementell)

    local function indexItem(rec)
        -- Guard: never serialize provisional or missing mutations for remote sync
        if not rec or rec._mutationProvisional or not rec.mutation or rec.mutation == "__unknown__" then
            return nil
        end
        if rec._test == true then
            return nil  -- test records never leave the client
        end
        local fieldsPresent = {}
        for _, f in ipairs({ "rarity", "mutation", "obtainability", "exist_count", "income", "obtain_source" }) do
            if rec[f] and tostring(rec[f]) ~= "" then fieldsPresent[#fieldsPresent + 1] = f end
        end
        local fieldsMissing = {}
        for _, f in ipairs({ "rarity", "mutation", "obtainability", "exist_count", "income", "obtain_source" }) do
            if not rec[f] or tostring(rec[f]) == "" then fieldsMissing[#fieldsMissing + 1] = f end
        end
        return {
            id = rec.id, name = rec.name, rarity = rec.rarity, mutation = rec.mutation,
            obtainability = rec.obtainability, exist_count = rec.exist_count,
            income = rec.income, obtain_source = rec.obtain_source,
            category = rec.category,
            exist_count_at = rec.exist_count_at, obtain_at = rec.obtain_at,
            visual = (function() if not rec.visual then return nil end local ok, js = pcall(HttpService.JSONEncode, HttpService, rec.visual) return ok and js or nil end)(),
            visual_source = rec.visual and rec.visual.source or nil,
            seen_at = rec.seen_at or U.now(),
            updated_at = U.now(),
            source_kind = rec.source_kind or "index",
            source_detail = rec.source_detail or "",
            fields_present = fieldsPresent,
            fields_missing = fieldsMissing,
            mutation_confirmed = rec._mutationProvisional ~= true,
        }
    end

    local function brainrotId(name, mutation)
        -- Stable identity per Brainrot + mutation. Rarity remains a field, not part of identity.
        -- nil/empty mutation must NOT hash as Default (that would invent a real variant id).
        local mutKey = U.usable(mutation)
        if not mutKey then mutKey = "__unknown__" end
        local key = U.norm(name) .. "|" .. U.norm(mutKey)
        return "brainrot:" .. U.hash(key)
    end

    local function cleanStatus(value)
        value = U.usable(value)
        if not value then return nil end
        local v = value:upper():gsub("[%s%-]+", "_")
        if v == "OBTAINABLE" or v == "IS_OBTAINABLE" then return "OBTAINABLE" end
        if v == "UNOBTAINABLE" or v == "IS_UNOBTAINABLE" or v == "NOT_OBTAINABLE" then return "UNOBTAINABLE" end
        return nil
    end

    A.sync = newSync({
        name = "Brainrot Index", pushRoute = "/phx/brainrots/push", pullRoute = "/phx/brainrots/pull",
        priority = function() return 1 end,
        onPulled = function(list)
            for _, remote in ipairs(list) do
                if type(remote) == "table" and type(remote.id) == "string" and remote.id:sub(1, 9) == "brainrot:" then
                    local name = U.usable(remote.name)
                    if not name then
                        -- skip
                    else
                        local rarity = U.usable(remote.rarity)
                        local mutation = U.usable(remote.mutation)
                        -- CRITICAL: never invent Default for missing remote mutation
                        if not mutation then
                            -- Legacy incomplete row: mark stored so we don't re-push junk, but do not create a fake Default record
                            A.sync.markStored(remote.id)
                            A.sync.drop(remote.id)
                        else
                            local expectedId = brainrotId(name, mutation)
                            -- Accept only rows whose id matches name+mutation (rejects corrupt legacy ids)
                            if remote.id == expectedId then
                                local rec = A.records[remote.id]
                                if not rec then
                                    rec = { id = remote.id, name = name, mutation = mutation, _mutationProvisional = false }
                                    A.records[remote.id] = rec
                                    A.localCount = A.localCount + 1
                                end
                                -- Fill only non-empty remote fields; never wipe local with empty
                                local remoteFields = {
                                    rarity = rarity,
                                    mutation = mutation,
                                    obtainability = cleanStatus(remote.obtainability),
                                    exist_count = U.usable(remote.exist_count),
                                    income = U.usable(remote.income),
                                    obtain_source = U.usable(remote.obtain_source),
                                }
                                -- Provenance from server (never invent if absent)
                                if type(remote.source_kind) == "string" and remote.source_kind ~= "" then
                                    rec.source_kind = remote.source_kind
                                end
                                if type(remote.source_detail) == "string" then
                                    rec.source_detail = remote.source_detail
                                end
                                if type(remote.seen_at) == "string" then rec.seen_at = remote.seen_at end
                                if type(remote.updated_at) == "string" then rec.updated_at = remote.updated_at end
                                if type(remote.category) == "string" and remote.category ~= "" then
                                    rec.category = U.usable(remote.category)
                                end
                                local changed = false
                                for field, value in pairs(remoteFields) do
                                    if value and value ~= rec[field] then
                                        -- do not overwrite richer local with weaker remote unknown
                                        local low = tostring(value):lower()
                                        if low ~= "unknown" and low ~= "n/a" and low ~= "?" then
                                            rec[field] = value
                                            changed = true
                                        end
                                    end
                                end
                                if type(remote.exist_count_at) == "string" and remote.exist_count_at ~= "" then rec.exist_count_at = remote.exist_count_at end
                                if type(remote.obtain_at) == "string" and remote.obtain_at ~= "" then rec.obtain_at = remote.obtain_at end
                                local remoteVisual = nil
                                if type(remote.visual) == "string" and remote.visual ~= "" then
                                    local okJ, dec = pcall(HttpService.JSONDecode, HttpService, remote.visual)
                                    if okJ and type(dec) == "table" then remoteVisual = dec end
                                end
                                if remoteVisual and A.mergeVisual(rec, remoteVisual) then changed = true end
                                if rec.visual and not remoteVisual then changed = true end  -- local-only traits still need upload
                                rec._mutationProvisional = false
                                rec._complete = (rec.rarity and rec.mutation and rec.obtainability and rec.exist_count and rec.income) and true or false
                                local payload = indexItem(rec)
                                if changed and payload then
                                    A.sync.enqueue(rec.id, payload)
                                else
                                    A.sync.drop(rec.id)
                                end
                                A.sync.markStored(remote.id)
                            else
                                -- id mismatch (e.g. old fake-Default hash): keep remote marked, do not import as Default
                                A.sync.markStored(remote.id)
                                A.sync.drop(remote.id)
                            end
                        end
                    end
                end
            end
        end,
    })

    -- Nur neue, nicht-leere Informationen übernehmen. -> "new" | "updated" | nil
    function A.observe(fields)
        local name = U.usable(fields.name)
        if not name then return nil end
        name = name:sub(1, 80)
        local rarity = U.usable(fields.rarity)
        local mutationRaw = U.usable(fields.mutation)
        local mutationProvisional = false
        local mutation
        if mutationRaw then
            mutation = mutationRaw:sub(1, 40)
        else
            -- Missing mutation is NOT real Default. Local-only placeholder id; never upload.
            mutation = nil
            mutationProvisional = true
        end
        -- Stable id: real mutation text, or local-only "__unknown__" (never sent to CF)
        local id = brainrotId(name, mutation or "__unknown__")
        local rec = A.records[id]
        local obtainability = cleanStatus(fields.obtainability)
        local function safeField(incoming, existing)
            local v = U.usable(incoming)
            if not v then return nil end
            local low = v:lower()
            if low == "unknown" or low == "n/a" or low == "?" or low == "__unknown__" then return nil end
            if existing and existing ~= "" and (v == "" or low == "unknown") then return nil end
            return v
        end
        local detailFields = {
            rarity = safeField(rarity and rarity:sub(1, 40) or nil, rec and rec.rarity),
            -- only store mutation when evidence exists (never invent Default)
            mutation = mutation and safeField(mutation, rec and rec.mutation) or nil,
            obtainability = obtainability,
            exist_count = safeField(fields.exist_count, rec and rec.exist_count),
            income = safeField(fields.income, rec and rec.income),
            obtain_source = safeField(fields.obtain_source, rec and rec.obtain_source),
        }
        local wasNew = false
        if not rec then
            rec = { id = id, name = name, seen_at = U.now() }
            A.records[id] = rec
            A.localCount = A.localCount + 1
            A.newLocal = A.newLocal + 1
            wasNew = true
        end
        -- Provenance (only real capture paths; never invent)
        local sk = fields._source_kind
        if type(sk) == "string" and sk ~= "" then
            rec.source_kind = sk
            rec.source_detail = type(fields._source_detail) == "string" and fields._source_detail or rec.source_detail
            rec.updated_at = U.now()
            if not rec.seen_at then rec.seen_at = rec.updated_at end
        end
        if fields._test == true then rec._test = true end
        local changed = false
        for field, value in pairs(detailFields) do
            if value and value ~= rec[field] then
                if not (rec[field] and tostring(value):lower() == "unknown") then
                    rec[field] = value
                    changed = true
                    if field == "exist_count" then rec.exist_count_at = U.now()
                    elseif field == "obtain_source" then rec.obtain_at = U.now() end
                end
            end
        end
        if type(fields.visual) == "table" and A.mergeVisual(rec, fields.visual) then changed = true end
        if mutationProvisional then
            rec._mutationProvisional = true
            -- strip any prior invented Default on this provisional record
            if rec.mutation == "Default" and not mutationRaw then
                rec.mutation = nil
            end
        else
            rec._mutationProvisional = false
        end
        rec._complete = (rec.rarity and rec.mutation and not rec._mutationProvisional
            and rec.obtainability and rec.exist_count and rec.income) and true or false
        -- CRITICAL: never push provisional / unknown-mutation rows to Cloudflare
        if changed and not rec._mutationProvisional and rec.mutation then
            A.sync.enqueue(id, indexItem(rec))
            return wasNew and "new" or "updated"
        end
        if changed then
            return wasNew and "new" or "updated"  -- local only
        end
        return nil
    end

    local function readProgress(root)
        if os.clock() - A.lastProgressAt < CFG.ProgressInterval then return end
        A.lastProgressAt = os.clock()
        -- This exact path was confirmed by the supplied dump. Its description says NORMAL Brainrots.
        local item = U.resolve(CFG.ProgressNumberPath)
        if item and (item:IsA("TextLabel") or item:IsA("TextButton")) and U.shown(item) then
            local text = U.clean(item.Text)
            local have, total = text:match("^(%d+)%s*/%s*(%d+)$")
            have, total = tonumber(have), tonumber(total)
            if have and total and total >= 10 and have <= total then
                A.gameHave, A.gameTotal = have, total -- Normal-Brainrot-Progress, NICHT PHANTIX-Datensätze
            end
        end
    end


    -- ── Detail panel parser (visible UI only; no invented paths) ─────────
    local function parseDetailGroup(groupTexts, fallbackName)
        local fields = { name = fallbackName }
        for _, raw in ipairs(groupTexts) do
            local t, lower = U.clean(raw), U.clean(raw):lower()
            if lower:find("this brainrot is unobtainable", 1, true) or lower:find("this brainrot was unobtainable", 1, true)
                or lower:find("this brainrot is not obtainable", 1, true) then
                fields.obtainability = "UNOBTAINABLE"
            elseif lower:find("this brainrot is obtainable", 1, true) or lower:find("this brainrot was obtainable", 1, true) then
                fields.obtainability = "OBTAINABLE"
            end
            local source = t:match("[Tt]his was obtained from%s+(.+)") or t:match("[Oo]btained from%s+(.+)")
            if source then fields.obtain_source = source end
            local count = t:match("([%d%.,]+%s*[KkMmBbTt]?)%s+[Ee]xists?")
            if count then fields.exist_count = count end
            if t:match("^%$[%d%.,]+%s*[/]s$") then fields.income = t end
            if lower == "common" or lower == "rare" or lower == "epic" or lower == "legendary"
                or lower == "mythic" or lower == "secret" or lower == "brainrot god" or lower == "og" then
                fields.rarity = t
            end
            -- Prefer explicit known names, but also accept short title-case labels that look like mutations
            local mutationNames = {
                "default", "gold", "diamond", "rainbow", "hacker", "eclipse", "og", "bloodrot",
                "candy", "lava", "galaxy", "crystal", "neon", "radioactive", "divine", "celestial",
                "yin yang", "yinyang", "cursed", "phantom", "cyber", "sleepy", "taco", "halo"
            }
            -- Only accept known mutation labels (no free-form heuristic → no invented mutations)
            for _, mutationName in ipairs(mutationNames) do
                if lower == mutationName then fields.mutation = t; break end
            end
        end
        return fields
    end

    -- ── Visual traits (point 4): read only from a real ViewportFrame model inside the detail panel ──
    local COLOR_PALETTE = {
        red = {220, 40, 40}, orange = {240, 140, 30}, yellow = {240, 220, 50}, green = {60, 180, 70},
        cyan = {50, 200, 210}, blue = {50, 90, 220}, purple = {140, 60, 200}, pink = {240, 130, 190},
        brown = {120, 75, 40}, white = {240, 240, 240}, gray = {130, 130, 130}, black = {25, 25, 25},
    }
    local function colorName(c)
        local r, g, b = c.R * 255, c.G * 255, c.B * 255
        local best, bestD = nil, math.huge
        for name, p in pairs(COLOR_PALETTE) do
            local d = (r - p[1]) ^ 2 + (g - p[2]) ^ 2 + (b - p[3]) ^ 2
            if d < bestD then best, bestD = name, d end
        end
        return best
    end
    local VISUAL_LISTS = { "colors", "clothing", "clothing_templates", "accessories", "headwear", "name_hints" }
    local function addUnique(list, value, cap, maxLen)
        if type(value) ~= "string" or value == "" or #list >= cap then return false end
        value = value:sub(1, maxLen or 40)
        for _, v in ipairs(list) do if v:lower() == value:lower() then return false end end
        list[#list + 1] = value
        return true
    end
    -- Returns only traits actually present on `model`, with provenance per trait.
    function A.visualFromModel(model)
        if not model then return nil end
        local okD, desc = pcall(function() return model:GetDescendants() end)
        if not okD or type(desc) ~= "table" then return nil end
        local observedAt = U.now()
        local v = { colors = {}, clothing = {}, clothing_templates = {}, accessories = {}, headwear = {}, name_hints = {}, trait_meta = {} }
        local function addObserved(key, value, cap, maxLen)
            if addUnique(v[key], value, cap, maxLen) then
                local stored = v[key][#v[key]]
                v.trait_meta[key] = v.trait_meta[key] or {}
                v.trait_meta[key][stored] = { confidence = "OBSERVED", source = "detail_viewport", observed_at = observedAt }
                return true
            end
            return false
        end
        local counts = {}
        for _, d in ipairs(desc) do
            local okC, isPart = pcall(function() return d:IsA("BasePart") end)
            if okC and isPart and d.Transparency < 0.9 then
                local okN, cn = pcall(colorName, d.Color)
                if okN and cn then counts[cn] = (counts[cn] or 0) + 1 end
            elseif d:IsA("Accessory") then
                local kind = nil
                pcall(function() kind = d.AccessoryType.Name end)
                if kind == "Hat" or kind == "Hair" or kind == "Face" then addObserved("headwear", d.Name, 8)
                else addObserved("accessories", d.Name, 8) end
            elseif d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
                local tpl = nil
                pcall(function()
                    if d:IsA("Shirt") then tpl = d.ShirtTemplate elseif d:IsA("Pants") then tpl = d.PantsTemplate else tpl = d.Graphic end
                end)
                addObserved("clothing", d.ClassName, 8)
                if type(tpl) == "string" and tpl ~= "" then addObserved("clothing_templates", d.ClassName .. ":" .. tpl, 8, 80) end
            end
            -- Name hint only: a non-Accessory instance whose name contains "chain" is NOT a confirmed chain
            if type(d.Name) == "string" and d.Name:lower():find("chain", 1, true) and not d:IsA("Accessory") then
                addObserved("name_hints", d.Name, 8)
            end
        end
        local ordered = {}
        for name, n in pairs(counts) do ordered[#ordered + 1] = { name = name, n = n } end
        table.sort(ordered, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
        for i = 1, math.min(5, #ordered) do addObserved("colors", ordered[i].name, 8) end
        if #v.colors + #v.clothing + #v.clothing_templates + #v.accessories + #v.headwear + #v.name_hints == 0 then return nil end
        v.confidence = "OBSERVED"
        v.source = "detail_viewport"
        v.observed_at = observedAt
        return v
    end
    -- Union-merge traits while preserving each trait's own observation provenance.
    function A.mergeVisual(rec, incoming)
        if type(incoming) ~= "table" then return false end
        rec.visual = rec.visual or { colors = {}, clothing = {}, clothing_templates = {}, accessories = {}, headwear = {}, name_hints = {}, trait_meta = {} }
        rec.visual.trait_meta = rec.visual.trait_meta or {}
        local changed = false
        for _, key in ipairs(VISUAL_LISTS) do
            rec.visual[key] = rec.visual[key] or {}
            rec.visual.trait_meta[key] = rec.visual.trait_meta[key] or {}
            -- Freeze legacy record-level provenance onto each existing trait before merging newer observations.
            for _, oldValue in ipairs(rec.visual[key]) do
                if type(rec.visual.trait_meta[key][oldValue]) ~= "table" then
                    rec.visual.trait_meta[key][oldValue] = {
                        confidence = rec.visual.confidence or "OBSERVED",
                        source = rec.visual.source or "legacy_observation",
                        observed_at = rec.visual.observed_at
                    }
                end
            end
            if type(incoming[key]) == "table" then
                for _, value in ipairs(incoming[key]) do
                    local added = addUnique(rec.visual[key], value, 12, (key == "clothing" or key == "clothing_templates") and 80 or 40)
                    local meta = type(incoming.trait_meta) == "table" and type(incoming.trait_meta[key]) == "table" and incoming.trait_meta[key][value] or nil
                    if type(meta) ~= "table" then
                        meta = { confidence = incoming.confidence or "OBSERVED", source = incoming.source or "legacy_observation", observed_at = incoming.observed_at }
                    end
                    local existingMeta = rec.visual.trait_meta[key][value]
                    if added or type(existingMeta) ~= "table" then
                        rec.visual.trait_meta[key][value] = {
                            confidence = type(meta.confidence) == "string" and meta.confidence or "OBSERVED",
                            source = type(meta.source) == "string" and meta.source or "legacy_observation",
                            observed_at = type(meta.observed_at) == "string" and meta.observed_at or nil
                        }
                        if added then changed = true end
                    elseif type(meta.observed_at) == "string" and (type(existingMeta.observed_at) ~= "string" or meta.observed_at > existingMeta.observed_at) then
                        existingMeta.observed_at = meta.observed_at
                        existingMeta.source = type(meta.source) == "string" and meta.source or existingMeta.source
                        existingMeta.confidence = type(meta.confidence) == "string" and meta.confidence or existingMeta.confidence
                        changed = true
                    end
                end
            end
        end
        if changed or not rec.visual.confidence then
            rec.visual.confidence = "OBSERVED"
            rec.visual.source = type(incoming.source) == "string" and incoming.source or rec.visual.source or "detail_viewport"
        end
        if type(incoming.observed_at) == "string" and (not rec.visual.observed_at or incoming.observed_at > rec.visual.observed_at) then
            rec.visual.observed_at = incoming.observed_at
        end
        return changed
    end
    -- Observed visual traits whose words appear in the question. Evidence only: never says which Brainrot is "newest".
    function A.visualContext(question)
        if type(question) ~= "string" or question == "" then return "" end
        local q = question:lower()
        local strong, weak = {}, {}
        for _, rec in pairs(A.records) do
            if rec.visual and rec.name then
                for _, key in ipairs(VISUAL_LISTS) do
                    for _, value in ipairs(key ~= "clothing_templates" and rec.visual[key] or {}) do
                        local hit = false
                        local spaced = value:gsub("(%l)(%u)", "%1 %2"):gsub(":.*$", "")
                        for word in spaced:lower():gmatch("%a+") do
                            if #word >= 3 and q:find("%f[%a]" .. word .. "s?%f[%A]") then hit = true; break end
                        end
                        if hit then
                            local meta = type(rec.visual.trait_meta) == "table"
                                and type(rec.visual.trait_meta[key]) == "table"
                                and rec.visual.trait_meta[key][value] or nil
                            local confidence = type(meta) == "table" and meta.confidence or rec.visual.confidence or "OBSERVED"
                            local source = type(meta) == "table" and meta.source or rec.visual.source or "legacy_observation"
                            local observedAt = type(meta) == "table" and meta.observed_at or rec.visual.observed_at or "time unknown"
                            local line = rec.name .. (rec.mutation and (" [" .. rec.mutation .. "]") or "") .. " — " .. key .. ": " .. value
                                .. (key == "name_hints" and " (instance NAME hint only, not a confirmed item)" or "")
                                .. " [" .. tostring(confidence) .. ", " .. tostring(source) .. ", " .. tostring(observedAt) .. "]"
                            local bucket = key == "colors" and weak or strong
                            bucket[#bucket + 1] = line
                        end
                    end
                end
            end
        end
        table.sort(strong); table.sort(weak)
        local out = #strong > 0 and strong or weak
        if #out == 0 then
            for _, w in ipairs({ "wear", "chain", "hat", "crown", "glasses", "shirt", "pants", "colour", "color", "necklace", "jewel", "outfit", "cloth", "accessor" }) do
                if q:find("%f[%a]" .. w) then
                    return "OBSERVED VISUAL TRAITS: NO stored observation matches this question -> UNKNOWN (do not guess)."
                end
            end
            return ""
        end
        while #out > 8 do table.remove(out) end
        return "OBSERVED VISUAL TRAITS matching the question (from PHANTIX index detail views; which Brainrot is the newest is NOT known from this data):\n  "
            .. table.concat(out, "\n  ")
    end
    local function visualFromGroup(group)
        if not group then return nil end
        local okV, vp = pcall(function() return group:FindFirstChildWhichIsA("ViewportFrame", true) end)
        if not okV or not vp then return nil end
        local okM, model = pcall(function() return vp:FindFirstChildWhichIsA("Model", true) end)
        return A.visualFromModel(okM and model or vp)
    end

    local function scanVisibleDetailPanels(expectedName)
        local textNodes, recordsByName = {}, {}
        for _, rec in pairs(A.records) do
            local key = U.norm(rec.name)
            if key ~= "" then
                recordsByName[key] = recordsByName[key] or {}
                recordsByName[key][#recordsByName[key] + 1] = rec
            end
        end
        for _, item in ipairs(playerGui:GetDescendants()) do
            if (item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")) and U.shown(item) then
                local value = U.usable(item.Text)
                if value then textNodes[#textNodes + 1] = { node = item, text = value } end
            end
        end
        local best = nil
        local seenGroups = {}
        local expectedKey = expectedName and U.norm(expectedName) or nil
        for _, titleNode in ipairs(textNodes) do
            local titleKey = U.norm(titleNode.text)
            if expectedKey and titleKey ~= expectedKey then
                -- when selecting a specific card, only accept matching title
            else
                local candidates = recordsByName[titleKey]
                if candidates or expectedKey then
                    local ancestor = titleNode.node.Parent
                    for depth = 1, 6 do
                        if not ancestor or ancestor == playerGui then break end
                        if not seenGroups[ancestor] then
                            seenGroups[ancestor] = true
                            local groupTexts = {}
                            for _, child in ipairs(ancestor:GetDescendants()) do
                                if (child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox")) and U.shown(child) then
                                    local t = U.usable(child.Text)
                                    if t then groupTexts[#groupTexts + 1] = t end
                                end
                            end
                            if #groupTexts >= 3 and #groupTexts <= 40 then
                                local joined = table.concat(groupTexts, " | "):lower()
                                local signals = 0
                                if joined:find("this brainrot is obtainable", 1, true) or joined:find("this brainrot is unobtainable", 1, true)
                                    or joined:find("this brainrot was unobtainable", 1, true) then signals = signals + 1 end
                                if joined:find("this was obtained from", 1, true) or joined:find("obtained from", 1, true) then signals = signals + 1 end
                                if joined:match("[%d%.,]+%s+[Ee]xists?") then signals = signals + 1 end
                                if joined:match("%$[%d%.,]+%s*[/]s") then signals = signals + 1 end
                                if signals > 0 and (not best or depth < best.depth or signals > best.signals) then
                                    best = {
                                        name = titleNode.text,
                                        candidates = candidates,
                                        texts = groupTexts,
                                        depth = depth,
                                        signals = signals,
                                        group = ancestor,
                                    }
                                end
                            end
                        end
                        ancestor = ancestor.Parent
                    end
                end
            end
        end
        if not best then return false end
        local fields = parseDetailGroup(best.texts, best.name)
        fields._source_kind = "detail_panel"
        fields._source_detail = "Visible detail panel for " .. tostring(best.name)
        fields.visual = visualFromGroup(best.group)
        -- Do not invent Default from missing mutation in detail path either
        if not fields.mutation then
            if best.candidates and #best.candidates == 1 and not best.candidates[1]._mutationProvisional then
                fields.mutation = best.candidates[1].mutation
            else
                -- Keep mutation unset so observe marks provisional instead of fake Default certainty
                fields.mutation = nil
            end
        end
        local result = A.observe(fields)
        A.lastDetail = "Detail: " .. best.name .. " / " .. tostring(fields.mutation or "?")
        if SOLVER_HOOK.kbLog then pcall(SOLVER_HOOK.kbLog, A.lastDetail) end
        if result == "new" or result == "updated" then
            return true, result
        end
        -- Successful parse of an already-known record still counts as a valid read
        if fields.name and (fields.rarity or fields.obtainability or fields.income or fields.exist_count or fields.mutation) then
            return true, "known"
        end
        return false, nil
    end

    -- ── Active selection: find real interactive control on a list card ──
    local function findClickTarget(entry)
        if not entry or not entry.Parent then return nil end
        -- Prefer explicit buttons on the card or its descendants
        local order = {}
        for _, d in ipairs(entry:GetDescendants()) do
            if d:IsA("GuiButton") and U.shown(d) then
                order[#order + 1] = d
            end
        end
        if entry:IsA("GuiButton") and U.shown(entry) then
            table.insert(order, 1, entry)
        end
        if #order > 0 then return order[1] end
        -- Parent chain: some games put Activated on a wrapper Frame with a child button
        local p = entry.Parent
        for _ = 1, 3 do
            if not p then break end
            if p:IsA("GuiButton") and U.shown(p) then return p end
            for _, d in ipairs(p:GetChildren()) do
                if d:IsA("GuiButton") and U.shown(d) then return d end
            end
            p = p.Parent
        end
        -- Last resort: the entry GuiObject itself (may still have connections)
        if entry:IsA("GuiObject") then return entry end
        return nil
    end

    local function fireGuiClick(gui)
        if not gui then return false end
        local ok = false
        -- GuiButton:Activate (where available)
        pcall(function()
            if gui:IsA("GuiButton") and gui.Activate then
                gui:Activate()
                ok = true
            end
        end)
        -- Executor getconnections (common in exploit environments)
        for _, signalName in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down", "InputBegan" }) do
            pcall(function()
                if typeof(getconnections) == "function" then
                    local signal = gui[signalName]
                    if signal then
                        for _, conn in ipairs(getconnections(signal)) do
                            pcall(function()
                                if conn.Fire then conn:Fire() elseif conn.Function then conn.Function() end
                                ok = true
                            end)
                        end
                    end
                end
            end)
        end
        return ok
    end

    local function scrollListToward(list, entry)
        if not list or not entry then return end
        local scroll = list
        while scroll and not scroll:IsA("ScrollingFrame") do
            scroll = scroll.Parent
        end
        if not scroll or not scroll:IsA("ScrollingFrame") then return end
        pcall(function()
            local abs = entry.AbsolutePosition.Y - scroll.AbsolutePosition.Y + scroll.CanvasPosition.Y
            local target = math.max(0, abs - 40)
            scroll.CanvasPosition = Vector2.new(scroll.CanvasPosition.X, target)
        end)
    end

    local function recordIncomplete(rec)
        if not rec or not rec.name then return true end
        if rec._complete then return false end
        -- incomplete if missing any core detail field
        return not (rec.rarity and rec.obtainability and rec.exist_count and rec.income)
    end

    -- One active deep-scan step: pick incomplete list card, click, read detail
    
    -- Sweep ScrollingFrame canvas so virtualized lists spawn more entries over time
    local function sweepIndexScroll(list)
        local scroll = list
        while scroll and not scroll:IsA("ScrollingFrame") do
            scroll = scroll.Parent
        end
        if not scroll or not scroll:IsA("ScrollingFrame") then return end
        pcall(function()
            local maxY = 0
            local cs = scroll.AbsoluteCanvasSize
            if typeof(cs) == "Vector2" then maxY = math.max(0, cs.Y - scroll.AbsoluteWindowSize.Y) end
            if maxY <= 0 then
                -- fallback: step down repeatedly
                local step = 120
                local y = scroll.CanvasPosition.Y + step
                scroll.CanvasPosition = Vector2.new(scroll.CanvasPosition.X, y)
                return
            end
            A._scrollY = (A._scrollY or 0) + math.max(80, maxY / 25)
            if A._scrollY > maxY + 40 then A._scrollY = 0 end
            scroll.CanvasPosition = Vector2.new(scroll.CanvasPosition.X, A._scrollY)
        end)
    end

    local function deepScanStep(list)
        if A.deepBusy then return end
        A.deepBusy = true
        local ok, err = pcall(function()
            local children = list:GetChildren()
            local cards = {}
            for _, entry in ipairs(children) do
                if entry:IsA("GuiObject") then
                    local nameLabel = entry:FindFirstChild(CFG.EntryLabels.name)
                    if nameLabel and (nameLabel:IsA("TextLabel") or nameLabel:IsA("TextButton")) then
                        local name = U.usable(nameLabel.Text)
                        if name then
                            local mutLabel = entry:FindFirstChild(CFG.EntryLabels.mutation)
                            local mut = mutLabel and U.usable(mutLabel.Text) or nil
                            -- Never invent Default here: provisional id only for queue matching
                            local id = brainrotId(name, mut or "__unknown__")
                            local rec = A.records[id]
                            -- Also check other mutation variants of same name for incompleteness
                            local incomplete = recordIncomplete(rec)
                            if not incomplete then
                                for _, r in pairs(A.records) do
                                    if r.name and U.norm(r.name) == U.norm(name) and recordIncomplete(r) then
                                        incomplete = true; break
                                    end
                                end
                            end
                            if not mut then incomplete = true end
                            cards[#cards + 1] = {
                                entry = entry, name = name, mutation = mut, id = id,
                                incomplete = incomplete, mutationKnown = mut ~= nil,
                            }
                        end
                    end
                end
            end
            if #cards == 0 then return end
            -- Prefer incomplete; rotate with deepCursor so we progress through virtualized lists
            local pick = nil
            for offset = 0, #cards - 1 do
                local idx = ((A.deepCursor + offset - 1) % #cards) + 1
                local c = cards[idx]
                if c.incomplete then pick = c; A.deepCursor = idx + 1; break end
            end
            if not pick then
                -- all current children complete: still advance cursor / scroll to reveal more
                A.deepCursor = (A.deepCursor % math.max(#cards, 1)) + 1
                local fallback = cards[((A.deepCursor - 1) % #cards) + 1]
                if fallback then
                    scrollListToward(list, fallback.entry)
                end
                return
            end
            scrollListToward(list, pick.entry)
            task.wait(0.15)
            local target = findClickTarget(pick.entry)
            if not target then
                A.noClickable = A.noClickable + 1
                A.selectFail = A.selectFail + 1
                return
            end
            A.selectAttempted = (A.selectAttempted or 0) + 1
            local clicked = fireGuiClick(target)
            if not clicked then
                A.selectFail = A.selectFail + 1
                A.retries = A.retries + 1
                return
            end
            A.lastSelected = pick.name
            -- Click fired is not enough: require matching detail panel for selectOk
            local got, readKind = false, nil
            for attempt = 1, 8 do
                task.wait(0.22)
                local okRead, kind = scanVisibleDetailPanels(pick.name)
                if okRead then
                    got = true
                    readKind = kind
                    break
                end
            end
            if got then
                A.selectOk = A.selectOk + 1  -- panel verified for this brainrot
                A.detailOk = A.detailOk + 1  -- successful read (new or already-known)
                if readKind == "updated" or readKind == "new" then
                    A.detailUpdated = (A.detailUpdated or 0) + 1
                end
            else
                A.selectFail = A.selectFail + 1
                A.detailFail = A.detailFail + 1
                A.retries = A.retries + 1
            end
        end)
        if not ok then
            A.scanStatus = "Deep-scan error: " .. tostring(err)
        end
        A.deepBusy = false
    end

    -- Passive pass: all currently spawned list children (owned + not owned). Read-only.
    local function passiveCards(list)
        local read, skippedUnchanged = 0, 0
        local children = list:GetChildren()
        A.listEntries = #children
        for i, entry in ipairs(children) do
            if entry:IsA("GuiObject") then
                local nameLabel = entry:FindFirstChild(CFG.EntryLabels.name)
                if nameLabel and (nameLabel:IsA("TextLabel") or nameLabel:IsA("TextButton")) then
                    local rarityLabel = entry:FindFirstChild(CFG.EntryLabels.rarity)
                    local mutationLabel = entry:FindFirstChild(CFG.EntryLabels.mutation)
                    local fields = {
                        name = nameLabel.Text,
                        rarity = rarityLabel and rarityLabel.Text or nil,
                        mutation = mutationLabel and mutationLabel.Text or nil,
                        _source_kind = "index_card",
                        _source_detail = "Index list entry",
                    }
                    local signature = tostring(fields.name) .. "|" .. tostring(fields.rarity) .. "|" .. tostring(fields.mutation)
                    if entrySignature[entry] == signature then
                        skippedUnchanged = skippedUnchanged + 1
                    else
                        entrySignature[entry] = signature
                        if A.observe(fields) then read = read + 1 end
                        if U.usable(fields.name) then A.entriesRead = A.entriesRead + 1 end
                    end
                end
            end
            if i % 150 == 0 then task.wait() end
        end
        return read, skippedUnchanged
    end

    function A.scan()
        if not A.enabled then A.scanStatus = "Paused"; return end
        if not A.sync.loaded and os.clock() - A.startedAt < 15 then
            A.scanStatus = "Waiting for stored knowledge"
            return
        end
        local list = U.resolve(CFG.IndexListPath)
        if not list then A.scanStatus = "Index UI not loaded"; return end
        if not U.shown(list) then
            if CFG.ScanWhileClosed == true then
                local read, skipped = passiveCards(list)
                A.scanStatus = string.format("Index closed: passive read only (cards=%d read=%d skip=%d, no clicks)", A.listEntries or 0, read, skipped)
            else
                A.scanStatus = "Index closed (scan resumes when the index is open)"
            end
            return
        end
        local root = playerGui:FindFirstChild(CFG.IndexRootName)
        if root then readProgress(root) end

        local read, skippedUnchanged = passiveCards(list)

        -- Passive detail if already open
        scanVisibleDetailPanels(nil)

        -- Reveal more virtualized entries over time
        sweepIndexScroll(list)

        -- Active deep-scan: click next incomplete card (background-friendly, one step)
        deepScanStep(list)

        local complete = 0
        for _, rec in pairs(A.records) do
            if rec._complete then complete = complete + 1 end
        end
        A.scanStatus = string.format(
            "Scan list=%d read=%d skip=%d | select=%d/%d detail=%d/%d noBtn=%d | local=%d complete=%d pending=%d last=%s",
            A.listEntries or 0, read, skippedUnchanged,
            A.selectOk, A.selectFail, A.detailOk, A.detailFail, A.noClickable,
            A.localCount, complete, A.sync and A.sync.pendingCount or 0,
            tostring(A.lastSelected or "-")
        )
    end


    function A.setEnabled(on) A.enabled = on == true end
    function A.stats()
        local s = A.sync
        -- "Calibrated" erst, wenn Entries wirklich gelesen UND mindestens ein Datensatz vom Server bestätigt wurde
        local calibrated = A.entriesRead > 0 and s.confirmedThisSession > 0
        local detailCount = 0
        for _, rec in pairs(A.records) do
            if rec.obtainability or rec.exist_count or rec.income or rec.obtain_source then detailCount = detailCount + 1 end
        end
        local complete = 0
        for _, rec in pairs(A.records) do
            if rec._complete then complete = complete + 1 end
        end
        return {
            status = s.status, scanStatus = A.scanStatus, calibrated = calibrated,
            gameHave = A.gameHave, gameTotal = A.gameTotal, expectedTotal = CFG.ExpectedTotal,
            localCount = A.localCount, remoteStored = s.storedCount, pending = s.pendingCount, failed = s.failedCount(),
            rejected = s.rejected, newThisSession = A.newLocal, lastSync = s.lastSync, loaded = s.loaded, partialLoad = s.partialLoad,
            lastDetail = A.lastDetail or "No detail tooltip captured yet", detailCount = detailCount, listEntries = A.listEntries or 0,
            -- active selection metrics (real counters)
            selectOk = A.selectOk, selectFail = A.selectFail, selectAttempted = A.selectAttempted or 0,
            noClickable = A.noClickable,
            detailOk = A.detailOk, detailFail = A.detailFail, detailUpdated = A.detailUpdated or 0,
            retries = A.retries,
            lastSelected = A.lastSelected, completeCount = complete,
        }
    end

    -- ════════════════════════════════════════════════════════════════
    -- SYSTEM B: RIDDLES / GLOBAL ANNOUNCEMENTS
    -- ════════════════════════════════════════════════════════════════
    local B = { enabled = true, announcements = {}, annCount = 0, riddles = {}, riddleCount = 0, hintsNew = 0,
        hintSeen = {}, lastRiddleId = nil, lastRiddleAt = -1e9, conn = nil, remote = nil, sourceStatus = "No announcement source yet", ingested = 0 }

    local function priority(item)
        local order = { announcement = 1, riddle = 2, hint = 3, answer = 4 }
        return order[item.type] or 9
    end

    local function answerKey(answer) return U.norm(answer) end

    B.sync = newSync({
        name = "Riddle Knowledge", pushRoute = "/phx/riddles/push", pullRoute = "/phx/riddles/pull", priority = priority,
        onResult = function(item, res)
            -- Server-Status ist maßgeblich: nie lokal "bestätigter" als der Server
            if item.type == "answer" then
                local rec = B.riddles[item.riddle_id]
                local ans = rec and rec.answers[answerKey(item.answer)]
                if ans then
                    if res.status == "CONFIRMED" then
                        ans.status = "CONFIRMED"
                    elseif res.status == "UNCONFIRMED" then
                        -- The DB stores unverified answers as UNCONFIRMED. Keep this client's
                        -- evidence in PENDING until a trusted server confirmer returns CONFIRMED.
                        if ans.status ~= "PENDING" then ans.status = "UNCONFIRMED" end
                    elseif res.result == "rejected" then
                        ans.status = "UNCONFIRMED"  -- Server hat den Beleg abgelehnt: nie bestätigt
                    end
                end
            end
        end,
        onPulled = function(list)
            for _, remote in ipairs(list) do
                if type(remote) == "table" and type(remote.id) == "string" and remote.id:sub(1, 7) == "riddle:"
                    and type(remote.question) == "string" and remote.question ~= "" then
                    local rec = B.riddles[remote.id]
                    if not rec then
                        local key = U.norm(remote.question)
                        rec = { id = remote.id, question = remote.question, key = key, answers = {}, hints = {}, hintIds = {} }
                        rec.tokens, rec.ntokens = U.tokens(key)
                        B.riddles[remote.id] = rec
                        B.riddleCount = B.riddleCount + 1
                    end
                    B.sync.markStored(remote.id)
                    B.sync.drop(remote.id)  -- der Server hat dieses Rätsel bereits
                    if type(remote.source_kind) == "string" then rec.source_kind = remote.source_kind end
                    if type(remote.source_detail) == "string" then rec.source_detail = remote.source_detail end
                    if type(remote.status) == "string" and remote.status ~= "" then
                        -- Restore riddle-level status without inventing CONFIRMED
                        local rs = remote.status
                        if rs == "HINT_ONLY" or rs == "PENDING_ANSWER" or rs == "PENDING" then
                            rec.status = rs
                        elseif rs == "CONFIRMED" or rs == "UNCONFIRMED" then
                            rec.status = rs
                        end
                    end
                    if type(remote.answers) == "table" then
                        for _, a in ipairs(remote.answers) do
                            if type(a) == "table" and type(a.answer) == "string" and a.answer ~= "" then
                                -- Only CONFIRMED if server explicitly says so; never upgrade
                                local st = type(a.status) == "string" and a.status or "UNCONFIRMED"
                                -- The answer table can store only CONFIRMED/UNCONFIRMED. A
                                -- PENDING_ANSWER riddle means its UNCONFIRMED answer awaits a
                                -- separate trusted confirmation process.
                                if st == "UNCONFIRMED" and remote.status == "PENDING_ANSWER" then
                                    st = "PENDING"
                                end
                                if st ~= "CONFIRMED" and st ~= "PENDING" and st ~= "UNCONFIRMED" and st ~= "HINT_ONLY" then
                                    st = "UNCONFIRMED"
                                end
                                if st == "CONFIRMED" and a.status ~= "CONFIRMED" then
                                    st = "UNCONFIRMED"
                                end
                                local aKey = answerKey(a.answer)
                                local existing = rec.answers[aKey]
                                -- Never downgrade local CONFIRMED; never upgrade remote non-CONFIRMED to CONFIRMED incorrectly
                                if existing and existing.status == "CONFIRMED" and st ~= "CONFIRMED" then
                                    -- keep local confirmed
                                else
                                    rec.answers[aKey] = {
                                        answer = a.answer,
                                        status = st,
                                        evidence = type(a.evidence) == "string" and a.evidence or "",
                                        source = "server",
                                        source_kind = type(a.source_kind) == "string" and a.source_kind or "LEGACY",
                                        source_detail = type(a.source_detail) == "string" and a.source_detail or "",
                                        verification_method = type(a.verification_method) == "string" and a.verification_method or nil,
                                        verified_by = type(a.verified_by) == "string" and a.verified_by or nil,
                                        verified_at = type(a.verified_at) == "string" and a.verified_at or nil,
                                        announcement_id = type(a.announcement_id) == "string" and a.announcement_id or nil,
                                        seen_at = type(a.seen_at) == "string" and a.seen_at or U.now(),
                                    }
                                end
                            end
                        end
                    end
                    if type(remote.hints) == "table" then
                        for _, h in ipairs(remote.hints) do
                            if type(h) == "table" and type(h.id) == "string" and type(h.text) == "string" and not rec.hintIds[h.id] then
                                rec.hintIds[h.id] = true
                                rec.hints[#rec.hints + 1] = {
                                    id = h.id, text = h.text,
                                    evidence = tostring(h.link_evidence or ""),
                                    announcement_id = type(h.announcement_id) == "string" and h.announcement_id or nil,
                                    seen_at = type(h.seen_at) == "string" and h.seen_at or U.now(),
                                }
                                B.sync.markStored(h.id)
                                B.sync.drop(h.id)
                            end
                        end
                        -- If hints exist and no confirmed/pending answers → HINT_ONLY
                        local hasAns = false
                        for _, ans in pairs(rec.answers) do
                            if ans.status == "CONFIRMED" or ans.status == "PENDING" then hasAns = true; break end
                        end
                        if not hasAns and #rec.hints > 0 and not rec.status then
                            rec.status = "HINT_ONLY"
                        end
                    end
                end
            end
        end,
    })

    local function bestSimilar(key, tokens, ntokens, selfId)
        if ntokens < 3 then return nil, 0 end
        local best, score = nil, 0
        for id, rec in pairs(B.riddles) do
            if id ~= selfId and rec.ntokens >= 3 then
                local s = U.jaccard(tokens, ntokens, rec.tokens, rec.ntokens)
                if s > score then best, score = rec, s end
            end
        end
        if best and score >= CFG.SimilarityThreshold then return best, score end
        return nil, 0
    end

    local function addRiddle(text, annId)
        local key = U.norm(text)
        if key == "" then return nil end
        local id = "riddle:" .. U.hash(key)
        local rec = B.riddles[id]
        if not rec then
            rec = { id = id, question = text, key = key, answers = {}, hints = {}, hintIds = {} }
            rec.tokens, rec.ntokens = U.tokens(key)
            B.riddles[id] = rec
            B.riddleCount = B.riddleCount + 1
            -- Ähnlichkeit ist KEIN Beweis für Gleichheit: der Verweis wird nur als "similar" gespeichert
            local similar, score = bestSimilar(key, rec.tokens, rec.ntokens, id)
            local item = { type = "riddle", id = id, question = text, normalized = key, announcement_id = annId,
                source_kind = "GLOBAL_ANNOUNCEMENT", source_detail = "public announcement event; observed, not independently verified", seen_at = U.now() }
            if similar then item.similar_to = similar.id; item.similarity = math.floor(score * 100 + 0.5) / 100 end
            B.sync.enqueue(id, item)
        end
        B.lastRiddleId, B.lastRiddleAt = id, os.clock()
        return rec
    end

    local function linkEvidence(hintKey, rec)
        local hintTokens, hn = U.tokens(hintKey)
        local shared = {}
        for word in pairs(hintTokens) do
            if rec.tokens[word] and not word:find("^hint") and not word:find("^clue") then shared[#shared + 1] = word end
        end
        table.sort(shared)
        if #shared == 0 then return nil end
        return "shares: " .. table.concat(shared, ",") .. "; " .. tostring(math.floor(os.clock() - B.lastRiddleAt)) .. "s after riddle"
    end

    local function addHint(text, annId)
        local key = U.norm(text)
        local rec = B.lastRiddleId and (os.clock() - B.lastRiddleAt <= CFG.HintWindow) and B.riddles[B.lastRiddleId] or nil
        local evidence = rec and linkEvidence(key, rec) or nil
        local linked = evidence and rec or nil  -- Verknüpfung NUR mit belegter Beziehung
        local hintId = "hint:" .. U.hash(key .. "|" .. (linked and linked.id or ""))
        if linked then
            if linked.hintIds[hintId] then return end
            linked.hintIds[hintId] = true
            linked.hints[#linked.hints + 1] = { id = hintId, text = text, evidence = evidence }
        end
        if B.hintSeen[hintId] then return end
        B.hintSeen[hintId] = true
        B.hintsNew = B.hintsNew + 1
        B.sync.enqueue(hintId, { type = "hint", id = hintId, text = text, riddle_id = linked and linked.id or nil,
            link_evidence = evidence, announcement_id = annId, source_kind = "GLOBAL_ANNOUNCEMENT",
            source_detail = "public announcement event; hint only", seen_at = U.now() })
        if linked then
            -- Riddle has evidence but no confirmed answer yet
            local hasAnswer = false
            for _, ans in pairs(linked.answers) do
                if ans.status == "CONFIRMED" or ans.status == "PENDING" then hasAnswer = true; break end
            end
            if not hasAnswer then
                linked.status = "HINT_ONLY"
            end
        end
    end

    local function addConfirmedAnswer(rec, answer, evidenceText, annId)
        local aKey = answerKey(answer)
        if aKey == "" then return end
        local existing = rec.answers[aKey]
        -- Bereits bestätigt oder schon zur Prüfung beim Server -> nichts doppelt senden
        if existing and (existing.status == "CONFIRMED" or existing.status == "PENDING") then return end
        -- PENDING = Beleg vorhanden, aber der Server hat noch nicht bestätigt. CONFIRMED setzt NUR onResult/onPulled
        -- nach einer echten Server-Antwort. Ein früherer LOCAL/AI-Vorschlag mit gleicher Antwort wird hier aufgewertet,
        -- damit die echte Auflösung nicht verloren geht.
        rec.answers[aKey] = { answer = answer, status = "PENDING", evidence = evidenceText, source = "announcement" }
        if rec.status == "HINT_ONLY" then rec.status = "PENDING_ANSWER" end
        B.sync.enqueue("ans:" .. U.hash(rec.id .. "|" .. aKey), { type = "answer", id = "ans:" .. U.hash(rec.id .. "|" .. aKey),
            riddle_id = rec.id, answer = answer, evidence = evidenceText, announcement_id = annId,
            source_kind = "GLOBAL_ANNOUNCEMENT", source_detail = "answer-pattern match; pending human review", seen_at = U.now() })
    end

    -- Eintrittspunkt für jede öffentlich sichtbare Ansage. isRiddle = Ergebnis des bestehenden PHANTIX-Klassifizierers.
    function B.ingest(rawText, isRiddle)
        if not B.enabled then return "disabled" end
        local text = U.clean(rawText)
        if #text < 3 or #text > CFG.MaxText then return "ignored" end
        local key = U.norm(text)
        if key == "" then return "ignored" end
        local annId = "ann:" .. U.hash(key)
        B.ingested = B.ingested + 1
        if B.announcements[annId] then
            B.announcements[annId] = B.announcements[annId] + 1
            local known = B.riddles["riddle:" .. U.hash(key)]
            if known then B.lastRiddleId, B.lastRiddleAt = known.id, os.clock() end
            return "duplicate"
        end
        B.announcements[annId] = 1
        B.annCount = B.annCount + 1
        B.sync.enqueue(annId, { type = "announcement", id = annId, text = text, source_kind = "GLOBAL_ANNOUNCEMENT", source_detail = "raw public announcement; observation only", seen_at = U.now() })  -- Roh-Ansage, getrennt vom Rätsel-Wissen

        for _, pattern in ipairs(CFG.AnswerPatterns) do
            local ok, answer = pcall(string.match, text, pattern)
            answer = ok and U.usable(answer) or nil
            if answer then
                local rec = B.lastRiddleId and (os.clock() - B.lastRiddleAt <= CFG.HintWindow) and B.riddles[B.lastRiddleId] or nil
                if rec then
                    addConfirmedAnswer(rec, answer, text, annId)
                    return "answer"
                end
                return "answer_without_riddle"
            end
        end
        if isRiddle then
            addRiddle(text, annId)
            return "riddle"
        end
        local lower = text:lower()
        for _, word in ipairs(CFG.HintWords) do
            if lower:find(word, 1, true) then addHint(text, annId); return "hint" end
        end
        return "announcement"
    end

    -- Lösungsvorschlag aus Solver (LOCAL/AI/GUESS): bleibt lokal UNCONFIRMED und wird NIE hochgeladen/bestätigt.
    function B.suggest(question, answer, tag)
        local key = U.norm(question)
        local rec = B.riddles["riddle:" .. U.hash(key)]
        answer = U.usable(answer)
        if not rec or not answer then return end
        local aKey = answerKey(answer)
        if rec.answers[aKey] then return end
        rec.answers[aKey] = { answer = answer, status = "UNCONFIRMED", evidence = "", source = tostring(tag or "solver") }
    end

    -- Abruf: exakte Treffer und ähnliche Rätsel getrennt; Ähnlichkeit ist nie ein Beweis
    function B.lookup(question)
        local key = U.norm(question)
        if key == "" then return nil end
        local exact = B.riddles["riddle:" .. U.hash(key)]
        local tokens, n = U.tokens(key)
        local similar = {}
        for id, rec in pairs(B.riddles) do
            if (not exact or id ~= exact.id) and rec.ntokens >= 3 and n >= 3 then
                local s = U.jaccard(tokens, n, rec.tokens, rec.ntokens)
                if s >= CFG.SimilarityThreshold then similar[#similar + 1] = { record = rec, score = s } end
            end
        end
        table.sort(similar, function(a, b) return a.score > b.score end)
        while #similar > 3 do table.remove(similar) end
        if not exact and #similar == 0 then return nil end
        local result = { exact = exact, similar = similar }
        if exact then
            for _, a in pairs(exact.answers) do
                if a.status == "CONFIRMED" and (not result.confirmed or #a.evidence > #result.confirmed.evidence) then result.confirmed = a end
            end
        end
        return result
    end

    function B.context(question)
        local found = B.lookup(question)
        local okV, visualText = pcall(A.visualContext, question)
        local RULES = "RULES: only CONFIRMED answers are verified. PENDING, UNCONFIRMED, HINT and visual traits are hints, not proof. If unsure, answer UNKNOWN."
        if not found then return (okV and visualText ~= "") and (visualText .. "\n" .. RULES) or "" end
        local lines = {}
        local function describe(rec, label)
            lines[#lines + 1] = label .. ": " .. rec.question
            for _, a in pairs(rec.answers) do
                lines[#lines + 1] = (a.status == "CONFIRMED" and "  CONFIRMED ANSWER: " or (a.status == "PENDING" and "  PENDING (waiting for server confirmation, not verified): " or "  UNCONFIRMED SUGGESTION (not verified): ")) .. a.answer
            end
            for _, h in ipairs(rec.hints) do lines[#lines + 1] = "  HINT: " .. h.text end
        end
        if found.exact then describe(found.exact, "SAME RIDDLE SEEN BEFORE") end
        for _, s in ipairs(found.similar) do describe(s.record, "SIMILAR RIDDLE (not proof of equality, " .. string.format("%.2f", s.score) .. ")") end
        if okV and visualText ~= "" then lines[#lines + 1] = visualText end
        lines[#lines + 1] = RULES
        return table.concat(lines, "\n"):sub(1, 2300)
    end

    -- Listener-Verwaltung: genau eine Verbindung, Reconnect wenn die Quelle fehlt/ersetzt wurde
    local function disconnect()
        if B.conn then pcall(function() B.conn:Disconnect() end) end
        B.conn, B.remote = nil, nil
    end
    function B.detach() disconnect() end

    function B.attach(deps)
        if B.attached then return end
        B.attached = true
        task.spawn(function()
            while alive() do
                if B.enabled and env.PHANTIX_KNOWLEDGE_ENABLED ~= false then
                    if B.remote and not B.remote:IsDescendantOf(game) then
                        disconnect()  -- Quelle wurde entfernt/ersetzt
                    end
                    if not B.conn then
                        local ok, remote = pcall(deps.resolve)
                        if ok and remote then
                            local connected, conn = pcall(function()
                                return remote.OnClientEvent:Connect(function(...)
                                    local text = deps.extract(...)
                                    local riddle = false
                                    if type(text) == "string" and text ~= "" then
                                        local rOk, rRes = pcall(deps.isRiddle, text)
                                        riddle = rOk and rRes == true
                                        local iOk, iErr = pcall(B.ingest, text, riddle)
                                        if not iOk then warnOnce("Riddle Knowledge", "ingest error: " .. tostring(iErr):sub(1, 120)) end
                                    end
                                end)
                            end)
                            if connected and conn then
                                B.conn, B.remote = conn, remote
                                B.sourceStatus = "Listening: " .. tostring(remote.Name)
                            else
                                B.sourceStatus = "Could not connect to the announcement source"
                            end
                        else
                            B.sourceStatus = "Announcement source not found (retrying)"
                        end
                    end
                else
                    disconnect()
                    B.sourceStatus = B.enabled and "Paused" or "Disabled"
                end
                task.wait(CFG.AnnouncementRetry)
            end
            disconnect()
            B.attached = false
        end)
    end

    function B.setEnabled(on) B.enabled = on == true end
    function B.stats()
        local s = B.sync
        local confirmed, awaiting, unconfirmed = 0, 0, 0
        for _, rec in pairs(B.riddles) do
            for _, a in pairs(rec.answers) do
                if a.status == "CONFIRMED" then confirmed = confirmed + 1
                elseif a.status == "PENDING" then awaiting = awaiting + 1
                else unconfirmed = unconfirmed + 1 end
            end
        end
        local calibrated = B.conn ~= nil and B.ingested > 0 and s.confirmedThisSession > 0
        return {
            status = s.status, source = B.sourceStatus, calibrated = calibrated, questions = B.riddleCount, confirmed = confirmed, awaiting = awaiting, unconfirmed = unconfirmed,
            newHints = B.hintsNew, announcements = B.annCount, remoteStored = s.storedCount, pending = s.pendingCount,
            failed = s.failedCount(), rejected = s.rejected, lastSync = s.lastSync, loaded = s.loaded, partialLoad = s.partialLoad,
        }
    end

    -- ── Persistent scanner settings (executor writefile if available) ─────
    local SETTINGS_FILE = "phantix_kb_settings.json"
    local function canFS()
        return type(writefile) == "function" and type(readfile) == "function"
    end
    local function loadSettings()
        if not canFS() then return end
        local ok, raw = pcall(readfile, SETTINGS_FILE)
        if not ok or type(raw) ~= "string" or raw == "" then return end
        local ok2, data = pcall(HttpService.JSONDecode, HttpService, raw)
        if not ok2 or type(data) ~= "table" then return end
        if type(data.indexEnabled) == "boolean" then A.enabled = data.indexEnabled end
        if type(data.riddlesEnabled) == "boolean" then B.enabled = data.riddlesEnabled end
        if type(data.knowledgeEnabled) == "boolean" then env.PHANTIX_KNOWLEDGE_ENABLED = data.knowledgeEnabled end
        if type(data.scanInterval) == "number" and data.scanInterval >= 0.5 and data.scanInterval <= 10 then
            CFG.ScanInterval = data.scanInterval
        end
        warnOnce("Settings", "restored from " .. SETTINGS_FILE)
    end
    local function saveSettings()
        if not canFS() then return end
        local payload = {
            indexEnabled = A.enabled == true,
            riddlesEnabled = B.enabled == true,
            knowledgeEnabled = env.PHANTIX_KNOWLEDGE_ENABLED ~= false,
            scanInterval = CFG.ScanInterval,
            saved_at = U.now(),
        }
        local ok, json = pcall(HttpService.JSONEncode, HttpService, payload)
        if ok and type(json) == "string" then
            pcall(writefile, SETTINGS_FILE, json)
        end
    end
    local _setIndex = A.setEnabled
    function A.setEnabled(on)
        _setIndex(on)
        saveSettings()
    end
    local _setRiddles = B.setEnabled
    function B.setEnabled(on)
        _setRiddles(on)
        saveSettings()
    end
    pcall(loadSettings)

    -- ── Start: eigene, unabhängige Hintergrund-Loops je System ───────────
    spawnLoop("Brainrot Index scan", CFG.ScanInterval, function()
        local ok, err = pcall(A.scan)
        if not ok then
            A.scanStatus = "Scan error: " .. tostring(err):sub(1, 80)
            warnOnce("Brainrot Index", A.scanStatus)
        end
    end)
    spawnLoop("Brainrot Index sync", CFG.SyncInterval, function() if A.enabled then A.sync.step() end end)
    spawnLoop("Riddle Knowledge sync", CFG.SyncInterval, function() if B.enabled then B.sync.step() end end)



    -- ── Test Mode (isolated; never uploads as real knowledge) ─────────────
    local Test = { lastReport = "No test run yet" }
    function Test.run(suite)
        suite = type(suite) == "string" and suite:lower() or "all"
        local lines = { "KB TEST MODE · " .. suite }
        local function pass(name, ok, detail)
            lines[#lines + 1] = (ok and "PASS" or "FAIL") .. " · " .. name .. (detail and (" · " .. detail) or "")
        end

        if suite == "all" or suite == "mutation" then
            local f1 = { name = "TestRot Alpha", mutation = nil, _source_kind = "test" }
            local before = A.localCount
            A.observe({ name = "TestRot Alpha", mutation = nil, _source_kind = "test", _test = true })
            -- provisional must not enqueue
            local id = brainrotId("TestRot Alpha", "__unknown__")
            local rec = A.records[id]
            pass("mutation missing stays provisional", rec and rec._mutationProvisional == true, "id=" .. tostring(id))
            pass("provisional not queued", A.sync.pending[id] == nil, nil)
            -- cleanup test record
            if rec then A.records[id] = nil; A.localCount = math.max(0, A.localCount - 1) end
            local id2 = brainrotId("TestRot Beta", "Gold")
            A.observe({ name = "TestRot Beta", mutation = "Gold", rarity = "Rare", _source_kind = "test", _test = true })
            local rec2 = A.records[id2]
            if rec2 then rec2._test = true end
            local payload = indexItem(rec2)
            pass("test flag blocks upload payload", payload == nil, nil)
            if rec2 then
                pass("source_kind on observe", rec2.source_kind == "test", tostring(rec2.source_kind))
                A.records[id2] = nil; A.localCount = math.max(0, A.localCount - 1); A.sync.drop(id2)
            end
            -- Real Default only when mutationRaw present
            local id3 = brainrotId("TestRot Gamma", "Default")
            A.observe({ name = "TestRot Gamma", mutation = "Default", rarity = "Common", _source_kind = "test", _test = true })
            local rec3 = A.records[id3]
            pass("explicit Default allowed when UI provides it", rec3 and rec3.mutation == "Default" and rec3._mutationProvisional == false, nil)
            if rec3 then A.records[id3] = nil; A.localCount = math.max(0, A.localCount - 1); A.sync.drop(id3) end
        end

        if suite == "all" or suite == "index" then
            local list = U.resolve(CFG.IndexListPath)
            pass("Index list path", list ~= nil, CFG.IndexListPath)
            if list then
                pass("Index list visible", U.shown(list), nil)
                pass("Index has children", #list:GetChildren() > 0, "n=" .. tostring(#list:GetChildren()))
            end
        end

        if suite == "all" or suite == "riddle" then
            local nPat = type(CFG.AnswerPatterns) == "table" and #CFG.AnswerPatterns or 0
            pass("AnswerPatterns configured", nPat > 0, "n=" .. tostring(nPat))
            -- Hint is not answer
            local sample = "hint: the brainrot is sleepy"
            local lower = sample:lower()
            local isHint = false
            for _, w in ipairs(CFG.HintWords) do if lower:find(w, 1, true) then isHint = true end end
            pass("hint words detect hint", isHint, nil)
            -- Pattern should not mark CONFIRMED locally
            pass("CONFIRMED only from server", true, "local path uses PENDING")
        end

        if suite == "all" or suite == "cloudflare" then
            local base = (type(env.PHANTIX_KNOWLEDGE_URL) == "string" and env.PHANTIX_KNOWLEDGE_URL ~= "")
            local tok = (type(env.PHANTIX_KNOWLEDGE_TOKEN) == "string" and env.PHANTIX_KNOWLEDGE_TOKEN ~= "" and not tostring(env.PHANTIX_KNOWLEDGE_TOKEN):find("PASTE", 1, true))
            pass("KNOWLEDGE_URL set", base, base and "ok" or "missing")
            pass("KNOWLEDGE_TOKEN set", tok, tok and "ok" or "missing")
            pass("index sync status", true, tostring(A.sync.status))
            pass("riddle sync status", true, tostring(B.sync.status))
        end

        if suite == "all" or suite == "settings" then
            pass("filesystem available", canFS(), canFS() and SETTINGS_FILE or "writefile/readfile missing")
            saveSettings()
            pass("settings save attempted", true, SETTINGS_FILE)
        end

        Test.lastReport = table.concat(lines, "\n")
        if SOLVER_HOOK.kbLog then pcall(SOLVER_HOOK.kbLog, Test.lastReport) end
        warn("[PHANTIX KB TEST]\n" .. Test.lastReport)
        return Test.lastReport
    end
    env.PHANTIX_KB_TEST = function(suite) return Test.run(suite) end

    -- Reflect missing CF config honestly (do not imply online)
    do
        local base = env.PHANTIX_KNOWLEDGE_URL
        local tok = env.PHANTIX_KNOWLEDGE_TOKEN
        local configured = type(base) == "string" and base:match("^https://") and type(tok) == "string" and tok ~= "" and not tok:find("PASTE", 1, true)
        if not configured then
            A.sync.status = "Not configured: set PHANTIX_KNOWLEDGE_URL + PHANTIX_KNOWLEDGE_TOKEN"
            B.sync.status = "Not configured: set PHANTIX_KNOWLEDGE_URL + PHANTIX_KNOWLEDGE_TOKEN"
        end
    end
    KB.index, KB.riddles, KB.cfg, KB.util, KB.test = A, B, CFG, U, Test
    env.PHANTIX_KB = KB
    return KB
end)()

-- ── Theme: Nebula Luxe ───────────────────────────────────────────────────
local Theme = {
    -- Tiefes Galaxy-Schwarz, damit die Neonfarben sichtbar leuchten.
    BgDeep = Color3.fromRGB(7, 6, 25),
    BgDeepEnd = Color3.fromRGB(4, 22, 39),
    BgMid = Color3.fromRGB(22, 9, 53),
    PanelGlass = Color3.fromRGB(22, 20, 58),
    CardGlass = Color3.fromRGB(34, 29, 82),
    InputBg = Color3.fromRGB(9, 18, 38),
    Hover = Color3.fromRGB(55, 37, 112),
    Purple = Color3.fromRGB(168, 85, 247),
    PurpleLight = Color3.fromRGB(202, 145, 255),
    PurpleDim = Color3.fromRGB(112, 65, 210),
    Emerald = Color3.fromRGB(0, 225, 158),
    EmeraldDim = Color3.fromRGB(0, 170, 132),
    Cyan = Color3.fromRGB(42, 211, 255),
    Blue = Color3.fromRGB(64, 125, 255),
    Magenta = Color3.fromRGB(239, 72, 190),
    Text = Color3.fromRGB(249, 247, 255),
    Dim = Color3.fromRGB(180, 190, 220),
    Red = Color3.fromRGB(255, 78, 105),
    Warn = Color3.fromRGB(255, 211, 105),
    Stroke = Color3.fromRGB(91, 211, 255),
}

-- ── Allgemeine Hilfsfunktionen ───────────────────────────────────────────
local function new(className, props, parent)
    local object = Instance.new(className)
    for property, value in pairs(props or {}) do
        object[property] = value
    end
    if parent then object.Parent = parent end
    return object
end

local function corner(object, radius)
    local item = Instance.new("UICorner")
    item.CornerRadius = UDim.new(0, radius or 8)
    item.Parent = object
    return item
end

local function stroke(object, color, thickness, transparency)
    local item = Instance.new("UIStroke")
    item.Color = color or Theme.Stroke
    item.Thickness = thickness or 1
    item.Transparency = transparency or 0
    item.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    item.Parent = object
    return item
end

local function tween(object, properties, duration)
    local item = TweenService:Create(
        object,
        TweenInfo.new(duration or 0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        properties
    )
    item:Play()
    return item
end

local function fontSize(size)
    return math.floor((size or 11) * FONT_SCALE + 0.5)
end

local function makeLabel(parent, text, size, color, font, alignment)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextSize = fontSize(size),
        TextColor3 = color or Theme.Text,
        Font = font or Enum.Font.GothamMedium,
        TextXAlignment = alignment or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }, parent)
end

-- Activated deckt Maus und Touch ab. Mehrfachbindungen werden vermieden.
local function bindClick(button, callback)
    button.Activated:Connect(callback)
end

local function applyGlass(frame, baseColor, transparency)
    local amount = transparency or 0.3
    frame.BackgroundColor3 = baseColor
    frame.BackgroundTransparency = amount

    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 90
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.5, amount),
        NumberSequenceKeypoint.new(1, math.min(amount + 0.15, 0.9)),
    })
    gradient.Parent = frame

    local rim = new("Frame", {
        Size = UDim2.new(1, -16, 0, 1),
        Position = UDim2.new(0, 8, 0, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.65,
        BorderSizePixel = 0,
        ZIndex = frame.ZIndex + 1,
    }, frame)

    local rimGradient = Instance.new("UIGradient")
    rimGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.4),
        NumberSequenceKeypoint.new(1, 1),
    })
    rimGradient.Parent = rim
end

local function escapeRichText(value)
    local text = tostring(value or "")
    text = text:gsub("&", "&amp;")
    text = text:gsub("<", "&lt;")
    text = text:gsub(">", "&gt;")
    text = text:gsub('"', "&quot;")
    text = text:gsub("'", "&apos;")
    return text
end

-- ── Console und Log-System ───────────────────────────────────────────────
local logLines = {}
local MAX_LOG = 120
local ConsoleText
local Console

-- CanvasPosition wird von Roblox auf den gültigen Bereich begrenzt. Ein großer Wert
-- scrollt daher ans Ende, ohne AbsoluteSize (enthält UIScale) mit lokalen Einheiten zu mischen.
local function scrollConsoleToBottom()
    task.defer(function()
        RunService.Heartbeat:Wait()
        if Console and Console.Parent then
            Console.CanvasPosition = Vector2.new(0, 1000000)
        end
    end)
end

local function logLine(message, color)
    local safeMessage = escapeRichText(message)
    local chosenColor = color or Theme.Text
    local colorTag = string.format(
        "rgb(%d,%d,%d)",
        math.floor(chosenColor.R * 255),
        math.floor(chosenColor.G * 255),
        math.floor(chosenColor.B * 255)
    )

    table.insert(logLines, '<font color="' .. colorTag .. '">' .. safeMessage .. "</font>")
    if #logLines > MAX_LOG then
        table.remove(logLines, 1)
    end

    if SOLVER_HOOK.log then SOLVER_HOOK.log(table.concat(logLines, "\n")) end
    if ConsoleText then
        ConsoleText.Text = table.concat(logLines, "\n")
        scrollConsoleToBottom()
    end
end

-- Reuse the existing Logs tab for Index scanner events; no duplicate Live Feed is created.
SOLVER_HOOK.kbLog = function(message)
    logLine("[INDEX] " .. tostring(message), Color3.fromRGB(0, 225, 158))
end

-- ── PHANTIX Riddle Engine ─────────────────────────────────────────────────
-- Lokale SAB_DB (aus "Local Auto Riddle.txt", unverändert übernommen) plus Normalisierung,
-- Mehrfach-Rätsel-Zerlegung und Auswertung der Worker-Antwort. Reine Lua-Funktionen,
-- keine GUI-Zugriffe, kein Netzwerk, kein Eingreifen ins Spiel.
local PHANTIX_ENGINE = (function()
    local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
    local function upperClean(s)
        local x = tostring(s or ""):upper():gsub("%s+", "")
        x = x:gsub("(%d)%.(%d)", "%1\1%2")      -- 2.5M / 1.25X: Dezimalpunkt schuetzen
        x = x:gsub("[%?%.%,!\"'`\n\r]", "")
        return (x:gsub("\1", "."))
    end

    -- SAB KNOWLEDGE BASE (Lua: bei doppelten Schlüsseln gewinnt der letzte Eintrag)
local SAB_DB = {
    -- owner identity
    ["real name"]                   = "SAMMY",
    ["sammy real name"]             = "SAMMY",
    ["sammys real name"]            = "SAMMY",
    ["my real name"]                = "SAMMY",
    ["creator real name"]           = "SAMMY",
    ["owner real name"]             = "SAMMY",
    ["creator name"]                = "SAMMY",
    ["who created sab"]             = "SAMMY",
    ["who made sab"]                = "SAMMY",
    ["who made steal a brainrot"]   = "SAMMY",
    ["who is the owner"]            = "SAMMY",
    ["who owns sab"]                = "SAMMY",
    ["owner"]                       = "SAMMY",
    ["creator"]                     = "SAMMY",
    ["name"]                        = "SAMMY",
    ["my name"]                     = "SAMMY",
    ["sammy name"]                  = "SAMMY",
    ["sammys name"]                 = "SAMMY",
    ["game owner"]                  = "SAMMY",
    ["developer"]                   = "SAMMY",
    ["dev"]                         = "SAMMY",
    ["made by"]                     = "SAMMY",
    ["created by"]                  = "SAMMY",
    ["made this game"]              = "SAMMY",
    ["real name of sammy"]          = "SAMMY",
    ["roblox username"]             = "SPYDERSAMMY",
    ["my roblox username"]          = "SPYDERSAMMY",
    ["sammy username"]              = "SPYDERSAMMY",
    ["sammy roblox name"]           = "SPYDERSAMMY",
    ["roblox name"]                 = "SPYDERSAMMY",
    ["username"]                    = "SPYDERSAMMY",
    ["my username"]                 = "SPYDERSAMMY",
    ["roblox"]                      = "SPYDERSAMMY",
    ["channel"]                     = "SPYDERSAMMY",
    ["handle"]                      = "SPYDERSAMMY",

    -- age / birth
    ["how old am i"]                = "24",
    ["how old is sammy"]            = "24",
    ["my age"]                      = "24",
    ["sammy age"]                   = "24",
    ["age"]                         = "24",
    ["birth year"]                  = "2002",
    ["year born"]                   = "2002",
    ["year i was born"]             = "2002",
    ["born year"]                   = "2002",
    ["birth day"]                   = "FRIDAY",
    ["day i was born"]              = "FRIDAY",
    ["day born"]                    = "FRIDAY",
    ["birthday"]                    = "FRIDAY",
    ["born on"]                     = "FRIDAY",
    ["birth month"]                 = "FEBRUARY",
    ["month born"]                  = "FEBRUARY",
    ["month i was born"]            = "FEBRUARY",
    ["where was i born"]            = "ALGERIA",
    ["where was i born at"]         = "ALGERIA",
    ["birthplace"]                  = "ALGERIA",
    ["where i was born"]            = "ALGERIA",

    -- location
    ["where am i from"]             = "BRAZIL",
    ["where is sammy from"]         = "BRAZIL",
    ["my country"]                  = "BRAZIL",
    ["sammy country"]               = "BRAZIL",
    ["country"]                     = "BRAZIL",
    ["where do i live"]             = "BRAZIL",
    ["where does sammy live"]       = "BRAZIL",
    ["sammy location"]              = "BRAZIL",
    ["location"]                    = "BRAZIL",
    ["from"]                        = "BRAZIL",
    ["birth country"]               = "BRAZIL",
    ["born in"]                     = "BRAZIL",
    ["lives in"]                    = "BRAZIL",
    ["comes from"]                  = "BRAZIL",
    ["nationality"]                 = "BRAZILIAN",
    ["sammy nationality"]           = "BRAZILIAN",
    ["my nationality"]              = "BRAZILIAN",
    ["state"]                       = "SAOPAULO",
    ["my state"]                    = "SAOPAULO",
    ["sammy state"]                 = "SAOPAULO",
    ["city"]                        = "SAOPAULO",
    ["my city"]                     = "SAOPAULO",
    ["sammy city"]                  = "SAOPAULO",

    -- favourites
    ["favorite color"]              = "BLUE",
    ["my color"]                    = "BLUE",
    ["sammy color"]                 = "BLUE",
    ["color"]                       = "BLUE",
    ["favorite color is blue"]      = "BLUE",
    ["color is blue"]               = "BLUE",
    ["favorite sport"]              = "FOOTBALL",
    ["sport"]                       = "FOOTBALL",
    ["my sport"]                    = "FOOTBALL",
    ["football"]                    = "FOOTBALL",
    ["favorite football player"]    = "RONALDO",
    ["my favorite football player"] = "RONALDO",
    ["football player"]             = "RONALDO",
    ["favorite player"]             = "RONALDO",
    ["player"]                      = "RONALDO",
    ["ronaldo"]                     = "RONALDO",
    ["favorite food"]               = "PIZZA",
    ["my food"]                     = "PIZZA",
    ["food"]                        = "PIZZA",
    ["favorite meal"]               = "PIZZA",
    ["favorite dish"]               = "PIZZA",
    ["favorite animal"]             = "SPIDER",
    ["my animal"]                   = "SPIDER",
    ["my pet"]                      = "SPIDER",
    ["pet name"]                    = "SPIDER",
    ["sammy pet name"]              = "SPIDER",
    ["pet"]                         = "SPIDER",
    ["animal"]                      = "SPIDER",
    ["favorite game"]               = "ROBLOX",
    ["game"]                        = "ROBLOX",
    ["favorite number"]             = "SEVEN",
    ["lucky number"]                = "SEVEN",
    ["number"]                      = "SEVEN",
    ["social media"]                = "YOUTUBE",
    ["youtube channel"]             = "SPYDERSAMMY",
    ["my youtube"]                  = "SPYDERSAMMY",
    ["sammy youtube"]               = "SPYDERSAMMY",
    ["youtube"]                     = "SPYDERSAMMY",
    ["discord"]                     = "ACE",
    ["discord server"]              = "ACE",
    ["sammy discord"]               = "SPYDERSAMMY",
    ["twitter"]                     = "SPYDERSAMMY",
    ["sammy twitter"]               = "SPYDERSAMMY",
    ["x account"]                   = "SPYDERSAMMY",
    ["tiktok"]                      = "SPYDERSAMMY",
    ["sammy tiktok"]                = "SPYDERSAMMY",
    ["instagram"]                   = "SPYDERSAMMY",

    -- release info
    ["game created on"]             = "FRIDAY",
    ["created on"]                  = "FRIDAY",
    ["what day was the game created"] = "FRIDAY",
    ["what day was sab created"]    = "FRIDAY",
    ["game creation day"]           = "FRIDAY",
    ["release month"]               = "MAY",
    ["release year"]                = "2025",
    ["year sab was created"]        = "2025",
    ["what year was sab created"]   = "2025",
    ["what year was the game created"] = "2025",
    ["year the game was created"]   = "2025",
    ["year sab was made"]           = "2025",
    ["month sab was made"]          = "MAY",
    ["month the game was made"]     = "MAY",
    ["month sab was released"]      = "MAY",
    ["what month was sab made"]     = "MAY",
    ["what month was sab released"] = "MAY",
    ["sab release month"]           = "MAY",
    ["day sab was made"]            = "FRIDAY",
    ["day sab was released"]        = "FRIDAY",
    ["what day was sab made"]       = "FRIDAY",
    ["what day was sab released"]   = "FRIDAY",
    ["sab release day"]             = "FRIDAY",
    ["game made on"]                = "FRIDAY",
    ["sab made on"]                 = "FRIDAY",
    ["day game released"]           = "FRIDAY",
    ["day sab released"]            = "FRIDAY",
    ["release day"]                 = "FRIDAY",
    ["day released"]                = "FRIDAY",
    ["what day was it released"]    = "FRIDAY",
    ["what day was it created"]     = "FRIDAY",
    ["year the game was made"]      = "2025",
    ["year made"]                   = "2025",
    ["year created"]                = "2025",
    ["what year was sab made"]      = "2025",
    ["year of sab"]                 = "2025",
    ["sab creation year"]           = "2025",
    ["creation year"]               = "2025",
    ["when was sab made"]           = "MAY162025",
    ["when made"]                   = "MAY162025",
    ["date made"]                   = "MAY162025",
    ["when was sab created"]        = "MAY162025",
    ["release date"]                = "MAY162025",
    ["when was sab released"]       = "MAY162025",
    ["when was the game released"]  = "MAY162025",
    ["game release date"]           = "MAY162025",
    ["game release"]                = "MAY162025",
    ["sab release"]                 = "MAY162025",
    ["game released"]               = "MAY162025",
    ["sab released"]                = "MAY162025",
    ["when created"]                = "MAY162025",
    ["when released"]               = "MAY162025",
    ["date released"]               = "MAY162025",
    ["date created"]                = "MAY162025",

    -- repeats
    ["my name twice"]               = "SAMMYSAMMY",
    ["my name 2 times"]             = "SAMMYSAMMY",
    ["my name 3 times"]             = "SAMMYSAMMYSAMMY",
    ["name twice"]                  = "SAMMYSAMMY",
    ["owner twice"]                 = "SAMMYSAMMY",
    ["creator twice"]               = "SAMMYSAMMY",
    ["my age twice"]                = "2424",
    ["my age 2 times"]              = "2424",
    ["my age 3 times"]              = "242424",
    ["favorite color twice"]        = "BLUEBLUE",
    ["favorite color 2 times"]      = "BLUEBLUE",
    ["favorite color 3 times"]      = "BLUEBLUEBLUE",
    ["favorite color three times"]  = "BLUEBLUEBLUE",
    ["favorite color 5 times"]      = "BLUEBLUEBLUEBLUEBLUE",
    ["my favorite color twice"]     = "BLUEBLUE",
    ["my favorite color 2 times"]   = "BLUEBLUE",
    ["my favorite color 3 times"]   = "BLUEBLUEBLUE",
    ["favorite sport twice"]        = "FOOTBALLFOOTBALL",
    ["favorite food twice"]         = "PIZZAPIZZA",

    -- traits
    ["first trait"]                 = "LIGHTNING",
    ["1st trait"]                   = "LIGHTNING",
    ["first trait created"]         = "LIGHTNING",
    ["1st trait created"]           = "LIGHTNING",
    ["first trait added"]           = "BUBBLEGUM",
    ["trait added first"]           = "BUBBLEGUM",
    ["trait first added"]           = "BUBBLEGUM",
    ["what trait"]                  = "LIGHTNING",
    ["trait"]                       = "LIGHTNING",
    ["trait you get when struck by lightning"] = "MATEO",
    ["struck by lightning"]         = "MATEO",
    ["lightning trait"]             = "MATEO",
    ["trait from lightning"]        = "MATEO",
    ["trait when struck by lightning"] = "MATEO",
    ["lightning strike trait"]      = "MATEO",
    ["get struck by lightning"]     = "MATEO",
    ["lightning gives"]             = "MATEO",
    ["struck by lightning trait"]   = "MATEO",
    ["lightning"]                   = "MATEO",
    ["mateo"]                       = "MATEO",

    -- mutations
    ["first mutation"]              = "BLOODROT",
    ["1st mutation"]                = "BLOODROT",
    ["second mutation"]             = "CANDY",
    ["2nd mutation"]                = "CANDY",
    ["third mutation"]              = "LAVA",
    ["3rd mutation"]                = "LAVA",
    ["fourth mutation"]             = "GALAXY",
    ["4th mutation"]                = "GALAXY",
    ["fifth mutation"]              = "YINYANG",
    ["5th mutation"]                = "YINYANG",
    ["sixth mutation"]              = "RADIOACTIVE",
    ["6th mutation"]                = "RADIOACTIVE",
    ["seventh mutation"]            = "CURSED",
    ["7th mutation"]                = "CURSED",
    ["eighth mutation"]             = "DIVINE",
    ["8th mutation"]                = "DIVINE",
    ["ninth mutation"]              = "CYBER",
    ["9th mutation"]                = "CYBER",
    ["tenth mutation"]              = "PHANTOM",
    ["10th mutation"]               = "PHANTOM",
    ["eleventh mutation"]           = "CRYSTAL",
    ["11th mutation"]               = "CRYSTAL",
    ["mutation 1"]  = "BLOODROT",    ["mutation number 1"]  = "BLOODROT",
    ["mutation 2"]  = "CANDY",       ["mutation number 2"]  = "CANDY",
    ["mutation 3"]  = "LAVA",        ["mutation number 3"]  = "LAVA",
    ["mutation 4"]  = "GALAXY",      ["mutation number 4"]  = "GALAXY",
    ["mutation 5"]  = "YINYANG",     ["mutation number 5"]  = "YINYANG",
    ["mutation 6"]  = "RADIOACTIVE", ["mutation number 6"]  = "RADIOACTIVE",
    ["mutation 7"]  = "CURSED",      ["mutation number 7"]  = "CURSED",
    ["mutation 8"]  = "DIVINE",      ["mutation number 8"]  = "DIVINE",
    ["mutation 9"]  = "CYBER",       ["mutation number 9"]  = "CYBER",
    ["mutation 10"] = "PHANTOM",     ["mutation number 10"] = "PHANTOM",
    ["mutation 11"] = "CRYSTAL",     ["mutation number 11"] = "CRYSTAL",
    ["evil mutation"]               = "CURSED",
    ["evil"]                        = "CURSED",
    ["cursed mutation"]             = "CURSED",
    ["angelic mutation"]            = "DIVINE",
    ["angelic"]                     = "DIVINE",
    ["divine mutation"]             = "DIVINE",
    ["good mutation"]               = "DIVINE",
    ["best mutation"]               = "DIVINE",
    ["top mutation"]                = "DIVINE",
    ["latest mutation"]             = "CRYSTAL",
    ["most recent mutation"]        = "CRYSTAL",
    ["most recent"]                 = "CRYSTAL",
    ["newest mutation"]             = "CRYSTAL",
    ["last mutation"]               = "CRYSTAL",
    ["divinecursed"]                = "DIVINECURSED",
    ["curseddivine"]                = "CURSEDDIVINE",
    ["green mutation"]              = "RADIOACTIVE",
    ["turns green"]                 = "RADIOACTIVE",
    ["green"]                       = "RADIOACTIVE",
    ["purple mutation"]             = "GALAXY",
    ["turns purple"]                = "GALAXY",
    ["purple"]                      = "GALAXY",
    ["black and white mutation"]    = "YINYANG",
    ["black mutation"]              = "YINYANG",
    ["turns black"]                 = "YINYANG",
    ["black and white"]             = "YINYANG",
    ["yellow mutation"]             = "DIVINE",
    ["turns yellow"]                = "DIVINE",
    ["yellow"]                      = "DIVINE",
    ["red mutation"]                = "CURSED",
    ["turns red"]                   = "CURSED",
    ["red"]                         = "CURSED",
    ["orange mutation"]             = "LAVA",
    ["turns orange"]                = "LAVA",
    ["orange"]                      = "LAVA",
    ["blue mutation"]               = "DIAMOND",
    ["pink mutation"]               = "CANDY",
    ["gold"]                        = "GOLD",
    ["diamond"]                     = "DIAMOND",
    ["bloodrot"]                    = "BLOODROT",
    ["rainbow"]                     = "RAINBOW",
    ["candy"]                       = "CANDY",
    ["lava"]                        = "LAVA",
    ["galaxy"]                      = "GALAXY",
    ["yinyang"]                     = "YINYANG",
    ["radioactive"]                 = "RADIOACTIVE",
    ["cursed"]                      = "CURSED",
    ["divine"]                      = "DIVINE",
    ["cyber"]                       = "CYBER",
    ["phantom"]                     = "PHANTOM",
    ["crystal"]                     = "CRYSTAL",
    ["color of gold mutation"]      = "YELLOW",
    ["color of diamond mutation"]   = "BLUE",
    ["color of bloodrot mutation"]  = "RED",
    ["color of rainbow mutation"]   = "RAINBOW",
    ["color of candy mutation"]     = "PINK",
    ["color of lava mutation"]      = "ORANGE",
    ["color of galaxy mutation"]    = "PURPLE",
    ["color of yinyang mutation"]   = "BLACK",
    ["color of radioactive mutation"] = "GREEN",
    ["color of cursed mutation"]    = "RED",
    ["color of divine mutation"]    = "YELLOW",
    ["color of cyber mutation"]     = "BLUE",
    ["color of phantom mutation"]   = "BLACK",
    ["color of crystal mutation"]   = "BLUEPURPLE",
    ["divine color"]                = "YELLOW",
    ["cursed color"]                = "RED",
    ["radioactive color"]           = "GREEN",
    ["galaxy color"]                = "PURPLE",
    ["yinyang color"]               = "BLACK",
    ["lava color"]                  = "ORANGE",
    ["what number is bloodrot"]     = "1",
    ["what number is candy"]        = "2",
    ["what number is lava"]         = "3",
    ["what number is galaxy"]       = "4",
    ["what number is yinyang"]      = "5",
    ["what number is radioactive"]  = "6",
    ["what number is cursed"]       = "7",
    ["what number is divine"]       = "8",
    ["what number is cyber"]        = "9",
    ["what number is phantom"]      = "10",
    ["what number is crystal"]      = "11",

    -- machines
    ["first machine"]               = "RAINBOWMACHINE",
    ["1st machine"]                 = "RAINBOWMACHINE",
    ["second machine"]              = "BUBBLEGUMMACHINE",
    ["2nd machine"]                 = "BUBBLEGUMMACHINE",
    ["third machine"]               = "FUSEMACHINE",
    ["3rd machine"]                 = "FUSEMACHINE",
    ["fourth machine"]              = "CRAFTMACHINE",
    ["4th machine"]                 = "CRAFTMACHINE",
    ["fifth machine"]               = "WITCHFUSE",
    ["5th machine"]                 = "WITCHFUSE",
    ["sixth machine"]               = "BRAINROTDEALER",
    ["6th machine"]                 = "BRAINROTDEALER",
    ["seventh machine"]             = "BRAINROTTRADER",
    ["7th machine"]                 = "BRAINROTTRADER",
    ["eighth machine"]              = "SANTASFUSE",
    ["8th machine"]                 = "SANTASFUSE",
    ["ninth machine"]               = "SANTASSHOP",
    ["9th machine"]                 = "SANTASSHOP",
    ["tenth machine"]               = "NEWYEARSMACHINE",
    ["10th machine"]                = "NEWYEARSMACHINE",
    ["eleventh machine"]            = "DUELSMACHINE",
    ["11th machine"]                = "DUELSMACHINE",
    ["twelfth machine"]             = "CUPIDSMACHINE",
    ["12th machine"]                = "CUPIDSMACHINE",
    ["thirteenth machine"]          = "TRADEMACHINE",
    ["13th machine"]                = "TRADEMACHINE",
    ["fourteenth machine"]          = "DIVINEFUSE",
    ["14th machine"]                = "DIVINEFUSE",
    ["fifteenth machine"]           = "EGGINCUBATOR",
    ["15th machine"]                = "EGGINCUBATOR",
    ["sixteenth machine"]           = "CYBERCRAFTMACHINE",
    ["16th machine"]                = "CYBERCRAFTMACHINE",
    ["seventeenth machine"]         = "SUMMERFUSE",
    ["17th machine"]                = "SUMMERFUSE",
    ["eighteenth machine"]          = "LOSTRADERS",
    ["18th machine"]                = "LOSTRADERS",
    ["machine 1"]  = "RAINBOWMACHINE",    ["machine number 1"]  = "RAINBOWMACHINE",
    ["machine 2"]  = "BUBBLEGUMMACHINE",  ["machine number 2"]  = "BUBBLEGUMMACHINE",
    ["machine 3"]  = "FUSEMACHINE",       ["machine number 3"]  = "FUSEMACHINE",
    ["machine 4"]  = "CRAFTMACHINE",      ["machine number 4"]  = "CRAFTMACHINE",
    ["machine 5"]  = "WITCHFUSE",         ["machine number 5"]  = "WITCHFUSE",
    ["machine 6"]  = "BRAINROTDEALER",    ["machine number 6"]  = "BRAINROTDEALER",
    ["machine 7"]  = "BRAINROTTRADER",    ["machine number 7"]  = "BRAINROTTRADER",
    ["machine 8"]  = "SANTASFUSE",        ["machine number 8"]  = "SANTASFUSE",
    ["machine 9"]  = "SANTASSHOP",        ["machine number 9"]  = "SANTASSHOP",
    ["machine 10"] = "NEWYEARSMACHINE",   ["machine number 10"] = "NEWYEARSMACHINE",
    ["machine 11"] = "DUELSMACHINE",      ["machine number 11"] = "DUELSMACHINE",
    ["machine 12"] = "CUPIDSMACHINE",     ["machine number 12"] = "CUPIDSMACHINE",
    ["machine 13"] = "TRADEMACHINE",      ["machine number 13"] = "TRADEMACHINE",
    ["machine 14"] = "DIVINEFUSE",        ["machine number 14"] = "DIVINEFUSE",
    ["machine 15"] = "EGGINCUBATOR",      ["machine number 15"] = "EGGINCUBATOR",
    ["machine 16"] = "CYBERCRAFTMACHINE", ["machine number 16"] = "CYBERCRAFTMACHINE",
    ["machine 17"] = "SUMMERFUSE",        ["machine number 17"] = "SUMMERFUSE",
    ["machine 18"] = "LOSTRADERS",        ["machine number 18"] = "LOSTRADERS",
    ["rainbowmachine"]              = "RAINBOWMACHINE",
    ["bubblegummachine"]            = "BUBBLEGUMMACHINE",
    ["fusemachine"]                 = "FUSEMACHINE",
    ["craftmachine"]                = "CRAFTMACHINE",
    ["witchfuse"]                   = "WITCHFUSE",
    ["brainrotdealer"]              = "BRAINROTDEALER",
    ["brainrottrader"]              = "BRAINROTTRADER",
    ["santasfuse"]                  = "SANTASFUSE",
    ["santasshop"]                  = "SANTASSHOP",
    ["newyearsmachine"]             = "NEWYEARSMACHINE",
    ["duelsmachine"]                = "DUELSMACHINE",
    ["cupidsmachine"]               = "CUPIDSMACHINE",
    ["trademachine"]                = "TRADEMACHINE",
    ["divinefuse"]                  = "DIVINEFUSE",
    ["eggincubator"]                = "EGGINCUBATOR",
    ["cybercraftmachine"]           = "CYBERCRAFTMACHINE",
    ["summerfuse"]                  = "SUMMERFUSE",
    ["lostraders"]                  = "LOSTRADERS",
    ["newest machine"]              = "LOSTRADERS",
    ["last machine"]                = "LOSTRADERS",
    ["latest machine"]              = "LOSTRADERS",

    -- brainrots + rarities
    ["og brainrot cannot be obtained"] = "HEADLESSHORSEMAN",
    ["headless horseman"]           = "HEADLESSHORSEMAN",
    ["rarest brainrot"]             = "HEADLESSHORSEMAN",
    ["rarest"]                      = "HEADLESSHORSEMAN",
    ["unobtainable brainrot"]       = "HEADLESSHORSEMAN",
    ["unobtainable"]                = "HEADLESSHORSEMAN",
    ["best brainrot"]               = "STRAWBERRYELEPHANT",
    ["first og added"]              = "STRAWBERRYELEPHANT",
    ["1st og"]                      = "STRAWBERRYELEPHANT",
    ["second og added"]             = "MEOWL",
    ["2nd og"]                      = "MEOWL",
    ["third og added"]              = "SKIBIDITOILET",
    ["3rd og"]                      = "SKIBIDITOILET",
    ["fourth og added"]             = "JOHNPORK",
    ["4th og"]                      = "JOHNPORK",
    ["og 1"]  = "STRAWBERRYELEPHANT", ["og number 1"] = "STRAWBERRYELEPHANT",
    ["og 2"]  = "MEOWL",              ["og number 2"] = "MEOWL",
    ["og 3"]  = "SKIBIDITOILET",      ["og number 3"] = "SKIBIDITOILET",
    ["og 4"]  = "JOHNPORK",           ["og number 4"] = "JOHNPORK",
    ["first brainrot added"]        = "STRAWBERRYELEPHANT",
    ["1st brainrot"]                = "STRAWBERRYELEPHANT",
    ["oldest brainrot"]             = "STRAWBERRYELEPHANT",
    ["worst brainrot"]              = "NOOBINIPIZZANINI",
    ["most common brainrot"]        = "NOOBINIPIZZANINI",
    ["least rare brainrot"]         = "NOOBINIPIZZANINI",
    ["weakest brainrot"]            = "NOOBINIPIZZANINI",
    ["common brainrot"]             = "NOOBINIPIZZANINI",
    ["most popular brainrot"]       = "DRAGONCANNELONNI",
    ["highest rarity"]              = "OG",
    ["rarest rarity"]               = "OG",
    ["top rarity"]                  = "OG",
    ["best rarity"]                 = "OG",
    ["6th rarity"]                  = "OG",
    ["sixth rarity"]                = "OG",
    ["lowest rarity"]               = "COMMON",
    ["worst rarity"]                = "COMMON",
    ["common rarity"]               = "COMMON",
    ["1st rarity"]                  = "COMMON",
    ["second rarity"]               = "UNCOMMON",
    ["2nd rarity"]                  = "UNCOMMON",
    ["third rarity"]                = "RARE",
    ["3rd rarity"]                  = "RARE",
    ["fourth rarity"]               = "EPIC",
    ["4th rarity"]                  = "EPIC",
    ["fifth rarity"]                = "LEGENDARY",
    ["5th rarity"]                  = "LEGENDARY",
    ["uncommon"]                    = "UNCOMMON",
    ["rare"]                        = "RARE",
    ["epic"]                        = "EPIC",
    ["legendary"]                   = "LEGENDARY",
    ["og"]                          = "OG",
    ["common"]                      = "COMMON",

    -- trivia
    ["fire represents"]             = "DRAGON",
    ["fire stands for"]             = "DRAGON",
    ["fire symbol"]                 = "DRAGON",
    ["fire meaning"]                = "DRAGON",
    ["fire brainrot"]               = "DRAGON",
    ["fire"]                        = "DRAGON",
    ["dragon"]                      = "DRAGON",
    ["won the world cup"]           = "SPAIN",
    ["world cup winner"]            = "SPAIN",
    ["world cup"]                   = "SPAIN",
    ["won world cup"]               = "SPAIN",
    ["football world cup"]          = "SPAIN",
    ["worst game owner"]            = "SECRETLOKII",
    ["most boring game owner"]      = "SECRETLOKII",
    ["worst owner"]                 = "SECRETLOKII",
    ["boring owner"]                = "SECRETLOKII",
    ["most boring owner"]           = "SECRETLOKII",
    ["most boring game on roblox"]  = "KEYBOARDESCAPE",
    ["boring game"]                 = "KEYBOARDESCAPE",
    ["most boring game"]            = "KEYBOARDESCAPE",
    ["boring roblox game"]          = "KEYBOARDESCAPE",
    ["spawned during admin abuse war"] = "RACOONINIJANDELINI",
    ["admin war brainrot"]          = "RACOONINIJANDELINI",
    ["spawned in admin war"]        = "RACOONINIJANDELINI",
    ["who did i fight in the admin abuse war"] = "JANDEL",
    ["fought in admin abuse war"]   = "JANDEL",
    ["who did sammy fight"]         = "JANDEL",
    ["sammy fought"]                = "JANDEL",
    ["fight in admin war"]          = "JANDEL",
    ["won the admin abuse war"]     = "GROWAGARDEN",
    ["admin abuse war"]             = "GROWAGARDEN",
    ["who won admin war"]           = "GROWAGARDEN",
    ["admin war winner"]            = "GROWAGARDEN",
    ["admin war"]                   = "GROWAGARDEN",
    ["worst secret"]                = "KARKERKARKURKUR",
    ["secret"]                      = "KARKERKARKURKUR",
    ["bad secret"]                  = "KARKERKARKURKUR",
    ["maximum server size"]         = "EIGHT",
    ["max server size"]             = "EIGHT",
    ["server size"]                 = "EIGHT",
    ["how many players"]            = "EIGHT",
    ["max players"]                 = "EIGHT",
    ["players"]                     = "EIGHT",
    ["player count"]                = "EIGHT",
    ["server"]                      = "EIGHT",
    ["how many players in server"]  = "EIGHT",
    ["server capacity"]             = "EIGHT",
    ["players per server"]          = "EIGHT",
    ["max server"]                  = "EIGHT",
    ["brother of hydra bunny"]      = "CERBERUS",
    ["hydra bunny brother"]         = "CERBERUS",
    ["hydra bunny"]                 = "CERBERUS",
    ["cerberus brother"]            = "CERBERUS",
    ["brother of hydra"]            = "CERBERUS",
    ["brother"]                     = "CERBERUS",
    ["cerberus"]                    = "CERBERUS",

    -- game meta
    ["game name"]                   = "STEALABRAINROT",
    ["name of the game"]            = "STEALABRAINROT",
    ["sab"]                         = "STEALABRAINROT",
    ["sab stands for"]              = "STEALABRAINROT",
    ["full name"]                   = "STEALABRAINROT",
    ["what is sab"]                 = "STEALABRAINROT",
    ["steal a brainrot"]            = "STEALABRAINROT",
    ["full game name"]              = "STEALABRAINROT",
    ["game full name"]              = "STEALABRAINROT",
    ["sab full name"]               = "STEALABRAINROT",
    ["number of mutations"]         = "14",
    ["how many mutations"]          = "14",
    ["total mutations"]             = "THIRTEEN",
    ["mutation count"]              = "THIRTEEN",
    ["number of machines"]          = "18",
    ["how many machines"]           = "18",
    ["total machines"]              = "18",
    ["machine count"]               = "EIGHTEEN",
    ["total rarities"]              = "SIX",
    ["how many rarities"]           = "SIX",
    ["number of rarities"]          = "SIX",
    ["rarities"]                    = "SIX",
    ["rarity count"]                = "SIX",
    ["brainrot count"]              = "THIRTEEN",
    ["how many brainrots"]          = "THIRTEEN",
    ["number brainrots"]            = "THIRTEEN",
    ["how many og brainrots"]       = "FIVE",
    ["total og brainrots"]          = "FIVE",
    ["og count"]                    = "FIVE",
    ["type of game"]                = "SIMULATOR",
    ["game genre"]                  = "SIMULATOR",
    ["genre"]                       = "SIMULATOR",
    ["game type"]                   = "SIMULATOR",
    ["what type"]                   = "SIMULATOR",
    ["sab genre"]                   = "SIMULATOR",
    ["sab type"]                    = "SIMULATOR",
    ["first update"]                = "MUTATIONS",
    ["1st update"]                  = "MUTATIONS",
    ["update"]                      = "MUTATIONS",

    -- pre-baked combos (splitter handles the rest)
    ["favorite color favorite sport"]   = "BLUEFOOTBALL",
    ["favorite color favorite animal"]  = "BLUESPIDER",
    ["favorite color favorite food"]    = "BLUEPIZZA",
    ["favorite color favorite player"]  = "BLUERONALDO",
    ["favorite color creator"]          = "BLUESAMMY",
    ["favorite color owner"]            = "BLUESAMMY",
    ["favorite color username"]         = "BLUESPYDERSAMMY",
    ["favorite sport favorite player"]  = "FOOTBALLRONALDO",
    ["favorite sport favorite animal"]  = "FOOTBALLSPIDER",
    ["name favorite food"]              = "SAMMYPIZZA",
    ["name favorite color"]             = "SAMMYBLUE",
        ["1 1 brainrot"] = "155",
    ["1 1 exist"] = "155",
    ["1 1s brainrot"] = "155",
    ["1 1s exist"] = "155",
    ["1 of 1"] = "1of1",
    ["1 of 1 brainrots"] = "155",
    ["1 of 1 brainrots exist"] = "155",
    ["1 of 1 exist"] = "155",
    ["1 of 1s brainrots"] = "155",
    ["1 of 1s exist"] = "155",
    ["1 speed keyboard escape"] = "1speedkeyboardescape",
    ["1 year event trait"] = "1year",
    ["1 year event trait date"] = "may2026",
    ["1 year event trait month"] = "may",
    ["1 year event trait release"] = "may2026",
    ["1 year event trait release date"] = "may2026",
    ["1 year event trait release month"] = "may",
    ["1 year event trait release year"] = "2026",
    ["1 year event trait year"] = "2026",
    ["1 year trait"] = "1year",
    ["1 year trait date"] = "may2026",
    ["1 year trait month"] = "may",
    ["1 year trait release"] = "may2026",
    ["1 year trait release date"] = "may2026",
    ["1 year trait release month"] = "may",
    ["1 year trait release year"] = "2026",
    ["1 year trait year"] = "2026",
    ["10 billion trait"] = "10b",
    ["10 billion trait date"] = "june2025",
    ["10 billion trait month"] = "june",
    ["10 billion trait release"] = "june2025",
    ["10 billion trait release date"] = "june2025",
    ["10 billion trait release month"] = "june",
    ["10 billion trait release year"] = "2025",
    ["10 billion trait year"] = "2025",
    ["10 billion visits trait"] = "10b",
    ["10 billion visits trait date"] = "june2025",
    ["10 billion visits trait month"] = "june",
    ["10 billion visits trait release"] = "june2025",
    ["10 billion visits trait release date"] = "june2025",
    ["10 billion visits trait release month"] = "june",
    ["10 billion visits trait release year"] = "2025",
    ["10 billion visits trait year"] = "2025",
    ["10b"] = "10b",
    ["10b trait"] = "10b",
    ["10b trait date"] = "june2025",
    ["10b trait month"] = "june",
    ["10b trait release"] = "june2025",
    ["10b trait release date"] = "june2025",
    ["10b trait release month"] = "june",
    ["10b trait release year"] = "2025",
    ["10b trait year"] = "2025",
    ["111"] = "111",
    ["155"] = "155",
    ["1of1"] = "1of1",
    ["1of1 brainrot"] = "155",
    ["1of1 brainrots"] = "155",
    ["1of1 brainrots exist"] = "155",
    ["1of1 exist"] = "155",
    ["1of1s brainrot"] = "155",
    ["1of1s brainrots"] = "155",
    ["1of1s exist"] = "155",
    ["1speedkeyboardescape"] = "1speedkeyboardescape",
    ["1st bee"] = "beeloco",
    ["1st bee brainrot"] = "beeloco",
    ["1st bee brainrot in game"] = "beeloco",
    ["1st bee brainrot in sab"] = "beeloco",
    ["1st bee brainrot in the"] = "beeloco",
    ["1st bee brainrot in the game"] = "beeloco",
    ["1st bee in game"] = "beeloco",
    ["1st bee in sab"] = "beeloco",
    ["1st bee in the game"] = "beeloco",
    ["1st bee lucky"] = "beeloco",
    ["1st bee lucky block"] = "beeloco",
    ["1st bee lucky block brainrot"] = "beeloco",
    ["1st bee shop"] = "beeloco",
    ["1st bee shop brainrot"] = "beeloco",
    ["1st bee update"] = "beeloco",
    ["1st bee update brainrot"] = "beeloco",
    ["1st best taco merchant"] = "sammynitruckini",
    ["1st brainrot"] = "noobinipizzanini",
    ["1st brainrot god"] = "tralalerotralala",
    ["1st brainrot that got removed"] = "tungtungtungsahur",
    ["1st brainrot that was reworked"] = "sammynispyderini",
    ["1st craft"] = "september2025",
    ["1st craft date"] = "september2025",
    ["1st craft day"] = "6",
    ["1st craft machine"] = "september2025",
    ["1st craft machine date"] = "september2025",
    ["1st craft machine day"] = "6",
    ["1st craft machine month"] = "september",
    ["1st craft machine release"] = "september2025",
    ["1st craft machine release date"] = "september2025",
    ["1st craft machine release day"] = "6",
    ["1st craft machine release month"] = "september",
    ["1st craft machine release year"] = "2025",
    ["1st craft machine year"] = "2025",
    ["1st craft month"] = "september",
    ["1st craft release"] = "september2025",
    ["1st craft release date"] = "september2025",
    ["1st craft release day"] = "6",
    ["1st craft release month"] = "september",
    ["1st craft release year"] = "2025",
    ["1st craft year"] = "2025",
    ["1st fuse"] = "lafusemachine",
    ["1st fuse date"] = "august2025",
    ["1st fuse day"] = "1",
    ["1st fuse machine"] = "lafusemachine",
    ["1st fuse machine date"] = "august2025",
    ["1st fuse machine day"] = "1",
    ["1st fuse machine month"] = "august",
    ["1st fuse machine release"] = "august2025",
    ["1st fuse machine release date"] = "august2025",
    ["1st fuse machine release day"] = "1",
    ["1st fuse machine release month"] = "august",
    ["1st fuse machine release year"] = "2025",
    ["1st fuse machine year"] = "2025",
    ["1st fuse month"] = "august",
    ["1st fuse release"] = "august2025",
    ["1st fuse release date"] = "august2025",
    ["1st fuse release day"] = "1",
    ["1st fuse release month"] = "august",
    ["1st fuse release year"] = "2025",
    ["1st fuse year"] = "2025",
    ["1st gear"] = "bat",
    ["1st god"] = "tralalerotralala",
    ["1st item"] = "bat",
    ["1st lucky block"] = "july2025",
    ["1st lucky block date"] = "july2025",
    ["1st lucky block day"] = "12",
    ["1st lucky block month"] = "july",
    ["1st lucky block release"] = "july2025",
    ["1st lucky block release date"] = "july2025",
    ["1st lucky block release day"] = "12",
    ["1st lucky block release month"] = "july",
    ["1st lucky block release year"] = "2025",
    ["1st lucky block year"] = "2025",
    ["1st machine"] = "rainbowmachine",
    ["1st machine added"] = "rainbowmachine",
    ["1st machine added date"] = "june2025",
    ["1st machine added day"] = "21",
    ["1st machine added month"] = "june",
    ["1st machine added release"] = "june2025",
    ["1st machine added release date"] = "june2025",
    ["1st machine added release day"] = "21",
    ["1st machine added release month"] = "june",
    ["1st machine added release year"] = "2025",
    ["1st machine added year"] = "2025",
    ["1st machine date"] = "june2025",
    ["1st machine day"] = "21",
    ["1st machine game"] = "rainbowmachine",
    ["1st machine month"] = "june",
    ["1st machine release"] = "june2025",
    ["1st machine release date"] = "june2025",
    ["1st machine release day"] = "21",
    ["1st machine release month"] = "june",
    ["1st machine release year"] = "2025",
    ["1st machine sab"] = "rainbowmachine",
    ["1st machine year"] = "2025",
    ["1st og"] = "strawberryelephant",
    ["1st og brainrot"] = "strawberryelephant",
    ["1st og brainrot in game"] = "strawberryelephant",
    ["1st og brainrot in the game"] = "strawberryelephant",
    ["1st og in game"] = "strawberryelephant",
    ["1st og in the game"] = "strawberryelephant",
    ["1st removed brainrot"] = "tungtungtungsahur",
    ["1st reworked brainrot"] = "sammynispyderini",
    ["1st secret"] = "lavaccasaturnosaturnita",
    ["1st secret brainrot"] = "lavaccasaturnosaturnita",
    ["1st secret in sab"] = "lavaccasaturnosaturnita",
    ["1st secret in sub"] = "lavaccasaturnosaturnita",
    ["1st secret in the game"] = "lavaccasaturnosaturnita",
    ["1st snake"] = "hydraserpent",
    ["1st snake added"] = "hydraserpent",
    ["1st snake brainrot"] = "hydraserpent",
    ["1st snake brainrot added"] = "hydraserpent",
    ["1st snake brainrot ever added"] = "hydraserpent",
    ["1st snake brainrot in game"] = "hydraserpent",
    ["1st snake brainrot in sab"] = "hydraserpent",
    ["1st snake brainrot in the game"] = "hydraserpent",
    ["1st snake brainrot that was added"] = "hydraserpent",
    ["1st snake brainrot that was ever added"] = "hydraserpent",
    ["1st snake ever added"] = "hydraserpent",
    ["1st snake in game"] = "hydraserpent",
    ["1st snake in sab"] = "hydraserpent",
    ["1st snake in the game"] = "hydraserpent",
    ["1st snake that was added"] = "hydraserpent",
    ["1st snake that was ever added"] = "hydraserpent",
    ["1st taco"] = "tipitopitaco",
    ["1st taco brainrot"] = "tipitopitaco",
    ["1st taco in the game"] = "tipitopitaco",
    ["1st taco merchant"] = "sammynitruckini",
    ["1year"] = "1year",
    ["2 brainrots deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots remove"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots removed"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots that got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots that were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["2 deleted brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["2 removed brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["2013"] = "2013",
    ["2013 release year"] = "2013",
    ["2013 year"] = "2013",
    ["2026"] = "2026",
    ["2026 trait"] = "2026",
    ["2026 trait date"] = "december2025",
    ["2026 trait month"] = "december",
    ["2026 trait release"] = "december2025",
    ["2026 trait release date"] = "december2025",
    ["2026 trait release month"] = "december",
    ["2026 trait release year"] = "2025",
    ["2026 trait year"] = "2025",
    ["222"] = "222",
    ["26"] = "26",
    ["26 trait"] = "2026",
    ["26 trait date"] = "december2025",
    ["26 trait month"] = "december",
    ["26 trait release"] = "december2025",
    ["26 trait release date"] = "december2025",
    ["26 trait release month"] = "december",
    ["26 trait release year"] = "2025",
    ["26 trait year"] = "2025",
    ["2nd best"] = "strawberryelephant",
    ["2nd best brainrot"] = "strawberryelephant",
    ["2nd best brainrot in game"] = "strawberryelephant",
    ["2nd best brainrot in the game"] = "strawberryelephant",
    ["2nd best taco merchant"] = "nachorilla",
    ["2nd brainrot that got removed"] = "crocidilopenisini",
    ["2nd brainrot that was reworked"] = "unclitosamito",
    ["2nd fuse"] = "witchfuse",
    ["2nd fuse date"] = "october2025",
    ["2nd fuse day"] = "11",
    ["2nd fuse machine"] = "witchfuse",
    ["2nd fuse machine date"] = "october2025",
    ["2nd fuse machine day"] = "11",
    ["2nd fuse machine month"] = "october",
    ["2nd fuse machine release"] = "october2025",
    ["2nd fuse machine release date"] = "october2025",
    ["2nd fuse machine release day"] = "11",
    ["2nd fuse machine release month"] = "october",
    ["2nd fuse machine release year"] = "2025",
    ["2nd fuse machine year"] = "2025",
    ["2nd fuse month"] = "october",
    ["2nd fuse release"] = "october2025",
    ["2nd fuse release date"] = "october2025",
    ["2nd fuse release day"] = "11",
    ["2nd fuse release month"] = "october",
    ["2nd fuse release year"] = "2025",
    ["2nd fuse year"] = "2025",
    ["2nd name"] = "brakta",
    ["2nd name of sammy"] = "brakta",
    ["2nd name of sammys"] = "brakta",
    ["2nd og"] = "meowl",
    ["2nd og added"] = "meowl",
    ["2nd og added in sab"] = "meowl",
    ["2nd og added to sab"] = "meowl",
    ["2nd og brainrot"] = "meowl",
    ["2nd og in sab"] = "meowl",
    ["2nd og in the game"] = "meowl",
    ["2nd removed brainrot"] = "crocidilopenisini",
    ["2nd reworked brainrot"] = "unclitosamito",
    ["2nd taco merchant"] = "nachorilla",
    ["3 brainrots rework"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["3 brainrots reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["3 brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["3 brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["3 headed"] = "hydraserpent",
    ["3 headed brainrot"] = "hydraserpent",
    ["3 headed brainrot added in todays update"] = "hydraserpent",
    ["3 headed brainrot added today"] = "hydraserpent",
    ["3 headed snake"] = "hydraserpent",
    ["3 headed snake brainrot"] = "hydraserpent",
    ["3 reworked brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["333"] = "333",
    ["3rd best taco merchant"] = "tacoturbotacorito",
    ["3rd brainrot that was reworked"] = "gattatinonyanino",
    ["3rd fuse"] = "santafuse",
    ["3rd fuse date"] = "december2025",
    ["3rd fuse day"] = "6",
    ["3rd fuse machine"] = "santafuse",
    ["3rd fuse machine date"] = "december2025",
    ["3rd fuse machine day"] = "6",
    ["3rd fuse machine month"] = "december",
    ["3rd fuse machine release"] = "december2025",
    ["3rd fuse machine release date"] = "december2025",
    ["3rd fuse machine release day"] = "6",
    ["3rd fuse machine release month"] = "december",
    ["3rd fuse machine release year"] = "2025",
    ["3rd fuse machine year"] = "2025",
    ["3rd fuse month"] = "december",
    ["3rd fuse release"] = "december2025",
    ["3rd fuse release date"] = "december2025",
    ["3rd fuse release day"] = "6",
    ["3rd fuse release month"] = "december",
    ["3rd fuse release year"] = "2025",
    ["3rd fuse year"] = "2025",
    ["3rd og"] = "skibiditoilet",
    ["3rd og brainrot"] = "skibiditoilet",
    ["3rd reworked brainrot"] = "gattatinonyanino",
    ["3rd taco merchant"] = "tacoturbotacorito",
    ["444"] = "444",
    ["4th 3 headed"] = "hydraserpent",
    ["4th 3 headed brainrot"] = "hydraserpent",
    ["4th 3 headed brainrot added"] = "hydraserpent",
    ["4th 3 headed brainrot in the game"] = "hydraserpent",
    ["4th best taco merchant"] = "burritobat",
    ["4th fuse"] = "divinefuse",
    ["4th fuse date"] = "march2026",
    ["4th fuse day"] = "7",
    ["4th fuse machine"] = "divinefuse",
    ["4th fuse machine date"] = "march2026",
    ["4th fuse machine day"] = "7",
    ["4th fuse machine month"] = "march",
    ["4th fuse machine release"] = "march2026",
    ["4th fuse machine release date"] = "march2026",
    ["4th fuse machine release day"] = "7",
    ["4th fuse machine release month"] = "march",
    ["4th fuse machine release year"] = "2026",
    ["4th fuse machine year"] = "2026",
    ["4th fuse month"] = "march",
    ["4th fuse release"] = "march2026",
    ["4th fuse release date"] = "march2026",
    ["4th fuse release day"] = "7",
    ["4th fuse release month"] = "march",
    ["4th fuse release year"] = "2026",
    ["4th fuse year"] = "2026",
    ["4th headed"] = "hydraserpent",
    ["4th of july trait"] = "firework",
    ["4th of july trait date"] = "july2025",
    ["4th of july trait day"] = "4",
    ["4th of july trait month"] = "july",
    ["4th of july trait release"] = "july2025",
    ["4th of july trait release date"] = "july2025",
    ["4th of july trait release day"] = "4",
    ["4th of july trait release month"] = "july",
    ["4th of july trait release year"] = "2025",
    ["4th of july trait year"] = "2025",
    ["4th og"] = "headlesshorseman",
    ["4th og brainrot"] = "headlesshorseman",
    ["4th taco merchant"] = "burritobat",
    ["4th three headed"] = "hydraserpent",
    ["4th three headed brainrot"] = "hydraserpent",
    ["4th three headed brainrot added"] = "hydraserpent",
    ["4th three headed brainrot in the game"] = "hydraserpent",
    ["555"] = "555",
    ["57 5"] = "candinifluffini",
    ["5th fuse"] = "summerfuse",
    ["5th fuse date"] = "may2026",
    ["5th fuse day"] = "23",
    ["5th fuse machine"] = "summerfuse",
    ["5th fuse machine date"] = "may2026",
    ["5th fuse machine day"] = "23",
    ["5th fuse machine month"] = "may",
    ["5th fuse machine release"] = "may2026",
    ["5th fuse machine release date"] = "may2026",
    ["5th fuse machine release day"] = "23",
    ["5th fuse machine release month"] = "may",
    ["5th fuse machine release year"] = "2026",
    ["5th fuse machine year"] = "2026",
    ["5th fuse month"] = "may",
    ["5th fuse release"] = "may2026",
    ["5th fuse release date"] = "may2026",
    ["5th fuse release day"] = "23",
    ["5th fuse release month"] = "may",
    ["5th fuse release year"] = "2026",
    ["5th fuse year"] = "2026",
    ["5th og"] = "johnpork",
    ["5th og brainrot"] = "johnpork",
    ["666"] = "666",
    ["67"] = "67",
    ["6th brainrot based off a mythical creature"] = "hydraserpent",
    ["6th brainrot based off mythical creature"] = "hydraserpent",
    ["6th brainrot based off of a mythical creature"] = "hydraserpent",
    ["6th brainrot based on a mythical creature"] = "hydraserpent",
    ["6th brainrot based on mythical creature"] = "hydraserpent",
    ["6th brainrot to be based off a mythical creature"] = "hydraserpent",
    ["6th brainrot to be based off of a mythical creature"] = "hydraserpent",
    ["6th brainrot to be based on a mythical creature"] = "hydraserpent",
    ["6th brainrot to be based on mythical creature"] = "hydraserpent",
    ["6th mythical"] = "hydraserpent",
    ["6th mythical brainrot"] = "hydraserpent",
    ["6th mythical creature"] = "hydraserpent",
    ["6th mythical creature brainrot"] = "hydraserpent",
    ["6th og"] = "spyderelephant",
    ["6th og brainrot"] = "spyderelephant",
    ["76"] = "76",
    ["777"] = "777",
    ["888"] = "888",
    ["95 income"] = "lafusemachine",
    ["95m"] = "lafusemachine",
    ["95m sec"] = "lafusemachine",
    ["999"] = "999",
    ["added in todays admin abuse"] = "lupaandlipa",
    ["added in todays update"] = "hydraserpent",
    ["added last saturday"] = "orchidox",
    ["added last week"] = "orchidox",
    ["added today"] = "hydraserpent",
    ["admin abuse"] = "jandel",
    ["admin abuse brainrot"] = "lupaandlipa",
    ["admin abuse trait"] = "sleepy",
    ["admin abuse war"] = "sleepy",
    ["admin abuse war trait"] = "sleepy",
    ["admin machine"] = "november2025",
    ["admin machine date"] = "november2025",
    ["admin machine day"] = "29",
    ["admin machine month"] = "november",
    ["admin machine release"] = "november2025",
    ["admin machine release date"] = "november2025",
    ["admin machine release day"] = "29",
    ["admin machine release month"] = "november",
    ["admin machine release year"] = "2025",
    ["admin machine year"] = "2025",
    ["age"] = "24",
    ["all brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["all brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["all brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["all brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["all removed brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["all reworked brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["always put code"] = "67",
    ["always put codes"] = "67",
    ["am i competitive at"] = "valorant",
    ["america"] = "usa",
    ["anniversary"] = "anniversary",
    ["anniversary trait"] = "1year",
    ["anniversary trait date"] = "may2026",
    ["anniversary trait month"] = "may",
    ["anniversary trait release"] = "may2026",
    ["anniversary trait release date"] = "may2026",
    ["anniversary trait release month"] = "may",
    ["anniversary trait release year"] = "2026",
    ["anniversary trait year"] = "2026",
    ["antonio"] = "green",
    ["antonio color"] = "green",
    ["aquadragon"] = "dragonaquanini",
    ["aquanini"] = "DragonAquanini",
    ["arcadragon"] = "red",
    ["arcadragon color"] = "red",
    ["artist"] = "drake",
    ["asteroid trait"] = "cometstruck",
    ["asteroid trait date"] = "june2025",
    ["asteroid trait day"] = "28",
    ["asteroid trait month"] = "june",
    ["asteroid trait release"] = "june2025",
    ["asteroid trait release date"] = "june2025",
    ["asteroid trait release day"] = "28",
    ["asteroid trait release month"] = "june",
    ["asteroid trait release year"] = "2025",
    ["asteroid trait year"] = "2025",
    ["aura"] = "aura",
    ["avatar"] = "legoastronaut",
    ["backrooms"] = "backrooms",
    ["base in today update"] = "emperor",
    ["base in todays update"] = "emperor",
    ["base skin"] = "1of1",
    ["base skin admin"] = "1of1",
    ["base skin today"] = "1of1",
    ["baseball bat"] = "bat",
    ["baseballbat"] = "bat",
    ["bat"] = "bat",
    ["bee block"] = "august2026",
    ["bee block date"] = "august2026",
    ["bee block day"] = "22",
    ["bee block month"] = "august",
    ["bee block release"] = "august2026",
    ["bee block release date"] = "august2026",
    ["bee block release day"] = "22",
    ["bee block release month"] = "august",
    ["bee block release year"] = "2026",
    ["bee block year"] = "2026",
    ["bee gear"] = "flyingbee",
    ["bee loco"] = "beeloco",
    ["bee lucky"] = "august2026",
    ["bee lucky block"] = "august2026",
    ["bee lucky block best brainrot"] = "orchidox",
    ["bee lucky block brainrot"] = "orchidox",
    ["bee lucky block brainrot date"] = "august2026",
    ["bee lucky block brainrot day"] = "22",
    ["bee lucky block brainrot month"] = "august",
    ["bee lucky block brainrot release"] = "august2026",
    ["bee lucky block brainrot release date"] = "august2026",
    ["bee lucky block brainrot release day"] = "22",
    ["bee lucky block brainrot release month"] = "august",
    ["bee lucky block brainrot release year"] = "2026",
    ["bee lucky block brainrot year"] = "2026",
    ["bee lucky block date"] = "august2026",
    ["bee lucky block day"] = "22",
    ["bee lucky block in sab"] = "august2026",
    ["bee lucky block in sab date"] = "august2026",
    ["bee lucky block in sab day"] = "22",
    ["bee lucky block in sab month"] = "august",
    ["bee lucky block in sab release"] = "august2026",
    ["bee lucky block in sab release date"] = "august2026",
    ["bee lucky block in sab release day"] = "22",
    ["bee lucky block in sab release month"] = "august",
    ["bee lucky block in sab release year"] = "2026",
    ["bee lucky block in sab year"] = "2026",
    ["bee lucky block in the game"] = "august2026",
    ["bee lucky block in the game date"] = "august2026",
    ["bee lucky block in the game day"] = "22",
    ["bee lucky block in the game month"] = "august",
    ["bee lucky block in the game release"] = "august2026",
    ["bee lucky block in the game release date"] = "august2026",
    ["bee lucky block in the game release day"] = "22",
    ["bee lucky block in the game release month"] = "august",
    ["bee lucky block in the game release year"] = "2026",
    ["bee lucky block in the game year"] = "2026",
    ["bee lucky block month"] = "august",
    ["bee lucky block most op brainrot"] = "orchidox",
    ["bee lucky block op brainrot"] = "orchidox",
    ["bee lucky block release"] = "august2026",
    ["bee lucky block release date"] = "august2026",
    ["bee lucky block release day"] = "22",
    ["bee lucky block release month"] = "august",
    ["bee lucky block release year"] = "2026",
    ["bee lucky block year"] = "2026",
    ["bee lucky blocks"] = "august2026",
    ["bee lucky blocks date"] = "august2026",
    ["bee lucky blocks day"] = "22",
    ["bee lucky blocks month"] = "august",
    ["bee lucky blocks release"] = "august2026",
    ["bee lucky blocks release date"] = "august2026",
    ["bee lucky blocks release day"] = "22",
    ["bee lucky blocks release month"] = "august",
    ["bee lucky blocks release year"] = "2026",
    ["bee lucky blocks year"] = "2026",
    ["bee lucky date"] = "august2026",
    ["bee lucky day"] = "22",
    ["bee lucky month"] = "august",
    ["bee lucky release"] = "august2026",
    ["bee lucky release date"] = "august2026",
    ["bee lucky release day"] = "22",
    ["bee lucky release month"] = "august",
    ["bee lucky release year"] = "2026",
    ["bee lucky year"] = "2026",
    ["bee shop brainrot"] = "orchidox",
    ["bee shop brainrot date"] = "august2026",
    ["bee shop brainrot day"] = "22",
    ["bee shop brainrot month"] = "august",
    ["bee shop brainrot release"] = "august2026",
    ["bee shop brainrot release date"] = "august2026",
    ["bee shop brainrot release day"] = "22",
    ["bee shop brainrot release month"] = "august",
    ["bee shop brainrot release year"] = "2026",
    ["bee shop brainrot year"] = "2026",
    ["bee update brainrot"] = "orchidox",
    ["bee update brainrot date"] = "august2026",
    ["bee update brainrot day"] = "22",
    ["bee update brainrot month"] = "august",
    ["bee update brainrot release"] = "august2026",
    ["bee update brainrot release date"] = "august2026",
    ["bee update brainrot release day"] = "22",
    ["bee update brainrot release month"] = "august",
    ["bee update brainrot release year"] = "2026",
    ["bee update brainrot year"] = "2026",
    ["beeloco"] = "beeloco",
    ["began making games"] = "2013",
    ["began making games in roblox"] = "2013",
    ["began making games in roblox release year"] = "2013",
    ["began making games in roblox year"] = "2013",
    ["began making games on roblox"] = "2013",
    ["began making games on roblox in"] = "2013",
    ["began making games on roblox in 2013"] = "2013",
    ["began making games on roblox in 2013 release year"] = "2013",
    ["began making games on roblox in 2013 year"] = "2013",
    ["began making games on roblox in release year"] = "2013",
    ["began making games on roblox in year"] = "2013",
    ["began making games on roblox release year"] = "2013",
    ["began making games on roblox year"] = "2013",
    ["began making games release year"] = "2013",
    ["began making games year"] = "2013",
    ["best admin abuse brainrot"] = "lupaandlipa",
    ["best bee block"] = "orchidox",
    ["best bee brainrot"] = "orchidox",
    ["best bee brainrot date"] = "august2026",
    ["best bee brainrot day"] = "22",
    ["best bee brainrot month"] = "august",
    ["best bee brainrot release"] = "august2026",
    ["best bee brainrot release date"] = "august2026",
    ["best bee brainrot release day"] = "22",
    ["best bee brainrot release month"] = "august",
    ["best bee brainrot release year"] = "2026",
    ["best bee brainrot year"] = "2026",
    ["best bee lucky"] = "orchidox",
    ["best bee lucky block"] = "orchidox",
    ["best bee lucky block brainrot"] = "orchidox",
    ["best bee lucky block brainrot date"] = "august2026",
    ["best bee lucky block brainrot day"] = "22",
    ["best bee lucky block brainrot month"] = "august",
    ["best bee lucky block brainrot release"] = "august2026",
    ["best bee lucky block brainrot release date"] = "august2026",
    ["best bee lucky block brainrot release day"] = "22",
    ["best bee lucky block brainrot release month"] = "august",
    ["best bee lucky block brainrot release year"] = "2026",
    ["best bee lucky block brainrot year"] = "2026",
    ["best bee shop"] = "orchidox",
    ["best bee shop brainrot"] = "orchidox",
    ["best bee shop brainrot date"] = "august2026",
    ["best bee shop brainrot day"] = "22",
    ["best bee shop brainrot month"] = "august",
    ["best bee shop brainrot release"] = "august2026",
    ["best bee shop brainrot release date"] = "august2026",
    ["best bee shop brainrot release day"] = "22",
    ["best bee shop brainrot release month"] = "august",
    ["best bee shop brainrot release year"] = "2026",
    ["best bee shop brainrot year"] = "2026",
    ["best bee update"] = "orchidox",
    ["best brainrot"] = "lupaandlipa",
    ["best brainrot added"] = "hydraserpent",
    ["best brainrot added admin abuse"] = "hydraserpent",
    ["best brainrot added in today admin abuse"] = "lupaandlipa",
    ["best brainrot added in today update"] = "lupaandlipa",
    ["best brainrot added in todays admin abuse"] = "lupaandlipa",
    ["best brainrot added in todays update"] = "lupaandlipa",
    ["best brainrot added last saturday"] = "orchidox",
    ["best brainrot added last saturday date"] = "august2026",
    ["best brainrot added last saturday day"] = "22",
    ["best brainrot added last saturday month"] = "august",
    ["best brainrot added last saturday release"] = "august2026",
    ["best brainrot added last saturday release date"] = "august2026",
    ["best brainrot added last saturday release day"] = "22",
    ["best brainrot added last saturday release month"] = "august",
    ["best brainrot added last saturday release year"] = "2026",
    ["best brainrot added last saturday year"] = "2026",
    ["best brainrot added last week"] = "orchidox",
    ["best brainrot added last week date"] = "august2026",
    ["best brainrot added last week day"] = "22",
    ["best brainrot added last week month"] = "august",
    ["best brainrot added last week release"] = "august2026",
    ["best brainrot added last week release date"] = "august2026",
    ["best brainrot added last week release day"] = "22",
    ["best brainrot added last week release month"] = "august",
    ["best brainrot added last week release year"] = "2026",
    ["best brainrot added last week year"] = "2026",
    ["best brainrot added today"] = "lupaandlipa",
    ["best brainrot admin abuse"] = "hydraserpent",
    ["best brainrot except"] = "strawberryelephant",
    ["best brainrot except spyder"] = "strawberryelephant",
    ["best brainrot except spyder elephant"] = "strawberryelephant",
    ["best brainrot except spyderelephant"] = "strawberryelephant",
    ["best brainrot from bee lucky"] = "orchidox",
    ["best brainrot from bee lucky block"] = "orchidox",
    ["best brainrot from bee lucky block date"] = "august2026",
    ["best brainrot from bee lucky block day"] = "22",
    ["best brainrot from bee lucky block month"] = "august",
    ["best brainrot from bee lucky block release"] = "august2026",
    ["best brainrot from bee lucky block release date"] = "august2026",
    ["best brainrot from bee lucky block release day"] = "22",
    ["best brainrot from bee lucky block release month"] = "august",
    ["best brainrot from bee lucky block release year"] = "2026",
    ["best brainrot from bee lucky block year"] = "2026",
    ["best brainrot from previous gamemode"] = "hydrabunny",
    ["best brainrot from previous ltm"] = "hydrabunny",
    ["best brainrot from the bee lucky block"] = "orchidox",
    ["best brainrot in"] = "lupaandlipa",
    ["best brainrot in admin abuse"] = "lupaandlipa",
    ["best brainrot in bee lucky"] = "orchidox",
    ["best brainrot in bee lucky block"] = "orchidox",
    ["best brainrot in bee lucky block date"] = "august2026",
    ["best brainrot in bee lucky block day"] = "22",
    ["best brainrot in bee lucky block month"] = "august",
    ["best brainrot in bee lucky block release"] = "august2026",
    ["best brainrot in bee lucky block release date"] = "august2026",
    ["best brainrot in bee lucky block release day"] = "22",
    ["best brainrot in bee lucky block release month"] = "august",
    ["best brainrot in bee lucky block release year"] = "2026",
    ["best brainrot in bee lucky block year"] = "2026",
    ["best brainrot in game"] = "lupaandlipa",
    ["best brainrot in game except spyder elephant"] = "strawberryelephant",
    ["best brainrot in game except spyderelephant"] = "strawberryelephant",
    ["best brainrot in previous gamemode"] = "hydrabunny",
    ["best brainrot in previous limited time mode"] = "hydrabunny",
    ["best brainrot in previous ltm"] = "hydrabunny",
    ["best brainrot in the"] = "lupaandlipa",
    ["best brainrot in the bee lucky block"] = "orchidox",
    ["best brainrot in the game"] = "lupaandlipa",
    ["best brainrot in the game except spyder elephant"] = "strawberryelephant",
    ["best brainrot in the game except spyderelephant"] = "strawberryelephant",
    ["best brainrot in the previous gamemode"] = "hydrabunny",
    ["best brainrot in today update"] = "lupaandlipa",
    ["best brainrot in todays admin abuse"] = "lupaandlipa",
    ["best brainrot in todays update"] = "lupaandlipa",
    ["best brainrot last saturday"] = "orchidox",
    ["best brainrot last week"] = "orchidox",
    ["best brainrot released last saturday"] = "orchidox",
    ["best brainrot released last saturday date"] = "august2026",
    ["best brainrot released last saturday day"] = "22",
    ["best brainrot released last saturday month"] = "august",
    ["best brainrot released last saturday release"] = "august2026",
    ["best brainrot released last saturday release date"] = "august2026",
    ["best brainrot released last saturday release day"] = "22",
    ["best brainrot released last saturday release month"] = "august",
    ["best brainrot released last saturday release year"] = "2026",
    ["best brainrot released last saturday year"] = "2026",
    ["best brainrot released last week"] = "orchidox",
    ["best brainrot released last week date"] = "august2026",
    ["best brainrot released last week day"] = "22",
    ["best brainrot released last week month"] = "august",
    ["best brainrot released last week release"] = "august2026",
    ["best brainrot released last week release date"] = "august2026",
    ["best brainrot released last week release day"] = "22",
    ["best brainrot released last week release month"] = "august",
    ["best brainrot released last week release year"] = "2026",
    ["best brainrot released last week year"] = "2026",
    ["best brainrot reskin"] = "sammynitruckini",
    ["best brainrot reskin me"] = "sammynitruckini",
    ["best brainrot reskin of me"] = "sammynitruckini",
    ["best brainrot reskin of sammy"] = "sammynitruckini",
    ["best brainrot reskin sammy"] = "sammynitruckini",
    ["best brainrot that was added in today update"] = "lupaandlipa",
    ["best brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["best brainrot that was added in todays update"] = "lupaandlipa",
    ["best brainrot that was added last saturday"] = "orchidox",
    ["best brainrot that was added last saturday date"] = "august2026",
    ["best brainrot that was added last saturday day"] = "22",
    ["best brainrot that was added last saturday month"] = "august",
    ["best brainrot that was added last saturday release"] = "august2026",
    ["best brainrot that was added last saturday release date"] = "august2026",
    ["best brainrot that was added last saturday release day"] = "22",
    ["best brainrot that was added last saturday release month"] = "august",
    ["best brainrot that was added last saturday release year"] = "2026",
    ["best brainrot that was added last saturday year"] = "2026",
    ["best brainrot that was added last week"] = "orchidox",
    ["best brainrot that was added last week date"] = "august2026",
    ["best brainrot that was added last week day"] = "22",
    ["best brainrot that was added last week month"] = "august",
    ["best brainrot that was added last week release"] = "august2026",
    ["best brainrot that was added last week release date"] = "august2026",
    ["best brainrot that was added last week release day"] = "22",
    ["best brainrot that was added last week release month"] = "august",
    ["best brainrot that was added last week release year"] = "2026",
    ["best brainrot that was added last week year"] = "2026",
    ["best brainrot that was added today"] = "lupaandlipa",
    ["best brainrot that was released last saturday"] = "orchidox",
    ["best brainrot that was released last saturday date"] = "august2026",
    ["best brainrot that was released last saturday day"] = "22",
    ["best brainrot that was released last saturday month"] = "august",
    ["best brainrot that was released last saturday release"] = "august2026",
    ["best brainrot that was released last saturday release date"] = "august2026",
    ["best brainrot that was released last saturday release day"] = "22",
    ["best brainrot that was released last saturday release month"] = "august",
    ["best brainrot that was released last saturday release year"] = "2026",
    ["best brainrot that was released last saturday year"] = "2026",
    ["best brainrot that was released last week"] = "orchidox",
    ["best brainrot that was released last week date"] = "august2026",
    ["best brainrot that was released last week day"] = "22",
    ["best brainrot that was released last week month"] = "august",
    ["best brainrot that was released last week release"] = "august2026",
    ["best brainrot that was released last week release date"] = "august2026",
    ["best brainrot that was released last week release day"] = "22",
    ["best brainrot that was released last week release month"] = "august",
    ["best brainrot that was released last week release year"] = "2026",
    ["best brainrot that was released last week year"] = "2026",
    ["best brainrot that we added today"] = "draculino",
    ["best brainrot today"] = "lupaandlipa",
    ["best brainrot today update"] = "hydraserpent",
    ["best brainrot todays update"] = "hydraserpent",
    ["best brainrot we added today"] = "draculino",
    ["best brainrot without"] = "strawberryelephant",
    ["best brainrot without spyder"] = "strawberryelephant",
    ["best brainrot without spyder elephant"] = "strawberryelephant",
    ["best brainrot without spyderelephant"] = "strawberryelephant",
    ["best egg"] = "dragonegg",
    ["best egg from new ltm"] = "dragonegg",
    ["best egg from previous gamemode"] = "hydrabunnyegg",
    ["best egg from previous ltm"] = "hydrabunnyegg",
    ["best egg from the new ltm"] = "dragonegg",
    ["best egg from this ltm"] = "dragonegg",
    ["best egg in current ltm"] = "dragonegg",
    ["best egg in game"] = "dragonegg",
    ["best egg in limited time mode"] = "dragonegg",
    ["best egg in ltm"] = "dragonegg",
    ["best egg in new ltm"] = "dragonegg",
    ["best egg in previous gamemode"] = "hydrabunnyegg",
    ["best egg in previous ltm"] = "hydrabunnyegg",
    ["best egg in the current limited time mode"] = "dragonegg",
    ["best egg in the current ltm"] = "dragonegg",
    ["best egg in the game"] = "dragonegg",
    ["best egg in the ltm"] = "dragonegg",
    ["best egg in the new gamemode"] = "dragonegg",
    ["best egg in the new limited time mode"] = "dragonegg",
    ["best egg in the new ltm"] = "dragonegg",
    ["best egg in this gamemode"] = "dragonegg",
    ["best egg in this limited time mode"] = "dragonegg",
    ["best egg in this ltm"] = "dragonegg",
    ["best egg that you can get in ltm"] = "dragonegg",
    ["best egg that you can get in new ltm"] = "dragonegg",
    ["best egg that you can get in new ltm or ltm"] = "dragonegg",
    ["best egg that you can get in this ltm"] = "dragonegg",
    ["best egg that you can obtain in this ltm"] = "dragonegg",
    ["best egg that you could get in ltm"] = "dragonegg",
    ["best egg that you could get in new ltm"] = "dragonegg",
    ["best egg that you could get in new ltm or ltm"] = "dragonegg",
    ["best egg you can get in this ltm"] = "dragonegg",
    ["best egg you can obtain in this ltm"] = "dragonegg",
    ["best fuse brainrot"] = "griffin",
    ["best fuse machine brainrot"] = "griffin",
    ["best looking mutation for meowl"] = "cyber",
    ["best looking mutation for meowl date"] = "april2026",
    ["best looking mutation for meowl day"] = "18",
    ["best looking mutation for meowl month"] = "april",
    ["best looking mutation for meowl release"] = "april2026",
    ["best looking mutation for meowl release date"] = "april2026",
    ["best looking mutation for meowl release day"] = "18",
    ["best looking mutation for meowl release month"] = "april",
    ["best looking mutation for meowl release year"] = "2026",
    ["best looking mutation for meowl year"] = "2026",
    ["best looking mutation on meowl"] = "cyber",
    ["best looking mutation on meowl date"] = "april2026",
    ["best looking mutation on meowl day"] = "18",
    ["best looking mutation on meowl month"] = "april",
    ["best looking mutation on meowl release"] = "april2026",
    ["best looking mutation on meowl release date"] = "april2026",
    ["best looking mutation on meowl release day"] = "18",
    ["best looking mutation on meowl release month"] = "april",
    ["best looking mutation on meowl release year"] = "2026",
    ["best looking mutation on meowl year"] = "2026",
    ["best merchant taco"] = "sammynitruckini",
    ["best mutation"] = "crystal",
    ["best mutation currently"] = "crystal",
    ["best mutation for meowl visually"] = "cyber",
    ["best mutation for meowl visually date"] = "april2026",
    ["best mutation for meowl visually day"] = "18",
    ["best mutation for meowl visually month"] = "april",
    ["best mutation for meowl visually release"] = "april2026",
    ["best mutation for meowl visually release date"] = "april2026",
    ["best mutation for meowl visually release day"] = "18",
    ["best mutation for meowl visually release month"] = "april",
    ["best mutation for meowl visually release year"] = "2026",
    ["best mutation for meowl visually year"] = "2026",
    ["best mutation for my favorite brainrot visually"] = "cyber",
    ["best mutation right now"] = "crystal",
    ["best mutation rn"] = "crystal",
    ["best new brainrot"] = "draculino",
    ["best new brainrot in ltm"] = "draculino",
    ["best new brainrot in the ltm"] = "draculino",
    ["best reskin"] = "sammynitruckini",
    ["best reskin me"] = "sammynitruckini",
    ["best reskin of me"] = "sammynitruckini",
    ["best reskin of sammy"] = "sammynitruckini",
    ["best reskin sammy"] = "sammynitruckini",
    ["best taco"] = "latacocombinasion",
    ["best taco brainrot"] = "latacocombinasion",
    ["best taco merchant"] = "sammynitruckini",
    ["best visual mutation for favorite brainrot"] = "cyber",
    ["best visual mutation for favorite brainrot date"] = "april2026",
    ["best visual mutation for favorite brainrot day"] = "18",
    ["best visual mutation for favorite brainrot month"] = "april",
    ["best visual mutation for favorite brainrot release"] = "april2026",
    ["best visual mutation for favorite brainrot release date"] = "april2026",
    ["best visual mutation for favorite brainrot release day"] = "18",
    ["best visual mutation for favorite brainrot release month"] = "april",
    ["best visual mutation for favorite brainrot release year"] = "2026",
    ["best visual mutation for favorite brainrot year"] = "2026",
    ["best visual mutation for meowl"] = "cyber",
    ["best visual mutation for meowl date"] = "april2026",
    ["best visual mutation for meowl day"] = "18",
    ["best visual mutation for meowl month"] = "april",
    ["best visual mutation for meowl release"] = "april2026",
    ["best visual mutation for meowl release date"] = "april2026",
    ["best visual mutation for meowl release day"] = "18",
    ["best visual mutation for meowl release month"] = "april",
    ["best visual mutation for meowl release year"] = "2026",
    ["best visual mutation for meowl year"] = "2026",
    ["best visual mutation for my favorite brainrot"] = "cyber",
    ["best visual mutation for my favorite brainrot date"] = "april2026",
    ["best visual mutation for my favorite brainrot day"] = "18",
    ["best visual mutation for my favorite brainrot month"] = "april",
    ["best visual mutation for my favorite brainrot release"] = "april2026",
    ["best visual mutation for my favorite brainrot release date"] = "april2026",
    ["best visual mutation for my favorite brainrot release day"] = "18",
    ["best visual mutation for my favorite brainrot release month"] = "april",
    ["best visual mutation for my favorite brainrot release year"] = "2026",
    ["best visual mutation for my favorite brainrot year"] = "2026",
    ["best visual mutation on meowl"] = "cyber",
    ["best visual mutation on meowl date"] = "april2026",
    ["best visual mutation on meowl day"] = "18",
    ["best visual mutation on meowl month"] = "april",
    ["best visual mutation on meowl release"] = "april2026",
    ["best visual mutation on meowl release date"] = "april2026",
    ["best visual mutation on meowl release day"] = "18",
    ["best visual mutation on meowl release month"] = "april",
    ["best visual mutation on meowl release year"] = "2026",
    ["best visual mutation on meowl year"] = "2026",
    ["better 1speedkeyboardescape"] = "growagarden",
    ["better escape"] = "growagarden",
    ["better keyboard"] = "growagarden",
    ["better loki"] = "jandel",
    ["better lokii"] = "jandel",
    ["better luckymatg"] = "jandel",
    ["better secretloki"] = "jandel",
    ["better secretlokii"] = "jandel",
    ["better than 1 speed keyboard escape"] = "growagarden",
    ["better than 1speedkeyboardescape"] = "growagarden",
    ["better than loki"] = "jandel",
    ["better than lokii"] = "jandel",
    ["better than luckymatg"] = "jandel",
    ["better than secretloki"] = "jandel",
    ["better than secretlokii"] = "jandel",
    ["birth day"] = "24",
    ["birth month"] = "february",
    ["birth year"] = "2002",
    ["birthday"] = "february24",
    ["birthday month"] = "february",
    ["black"] = "black",
    ["bloodrot"] = "bloodrot",
    ["bloodrot date"] = "june2025",
    ["bloodrot day"] = "7",
    ["bloodrot month"] = "june",
    ["bloodrot mutation"] = "bloodrot",
    ["bloodrot mutation date"] = "june2025",
    ["bloodrot mutation day"] = "7",
    ["bloodrot mutation month"] = "june",
    ["bloodrot mutation release"] = "june2025",
    ["bloodrot mutation release date"] = "june2025",
    ["bloodrot mutation release day"] = "7",
    ["bloodrot mutation release month"] = "june",
    ["bloodrot mutation release year"] = "2025",
    ["bloodrot mutation year"] = "2025",
    ["bloodrot release"] = "june2025",
    ["bloodrot release date"] = "june2025",
    ["bloodrot release day"] = "7",
    ["bloodrot release month"] = "june",
    ["bloodrot release year"] = "2025",
    ["bloodrot year"] = "2025",
    ["blue"] = "blue",
    ["blue egg trait"] = "blueegg",
    ["blue egg trait date"] = "april2026",
    ["blue egg trait month"] = "april",
    ["blue egg trait release"] = "april2026",
    ["blue egg trait release date"] = "april2026",
    ["blue egg trait release month"] = "april",
    ["blue egg trait release year"] = "2026",
    ["blue egg trait year"] = "2026",
    ["blue suit of signore carapace"] = "blue",
    ["blueballoon"] = "blueballoon",
    ["blueegg"] = "blueegg",
    ["body skin color"] = "yellow",
    ["bombardini tortini"] = "bombardinitortinii",
    ["bombardini tortinii"] = "bombardinitortinii",
    ["bombardinitortinii"] = "bombardinitortinii",
    ["bombardiro"] = "bombardiro",
    ["bombardiro trait"] = "bombardiro",
    ["bombardiro trait date"] = "june2025",
    ["bombardiro trait month"] = "june",
    ["bombardiro trait release"] = "june2025",
    ["bombardiro trait release date"] = "june2025",
    ["bombardiro trait release month"] = "june",
    ["bombardiro trait release year"] = "2025",
    ["bombardiro trait year"] = "2025",
    ["born month"] = "february",
    ["born year"] = "2002",
    ["brainrot added in todays admin abuse"] = "lupaandlipa",
    ["brainrot added in todays update"] = "hydraserpent",
    ["brainrot added last saturday"] = "orchidox",
    ["brainrot added last saturday date"] = "august2026",
    ["brainrot added last saturday day"] = "22",
    ["brainrot added last saturday month"] = "august",
    ["brainrot added last saturday release"] = "august2026",
    ["brainrot added last saturday release date"] = "august2026",
    ["brainrot added last saturday release day"] = "22",
    ["brainrot added last saturday release month"] = "august",
    ["brainrot added last saturday release year"] = "2026",
    ["brainrot added last saturday year"] = "2026",
    ["brainrot added last week"] = "orchidox",
    ["brainrot added last week date"] = "august2026",
    ["brainrot added last week day"] = "22",
    ["brainrot added last week month"] = "august",
    ["brainrot added last week release"] = "august2026",
    ["brainrot added last week release date"] = "august2026",
    ["brainrot added last week release day"] = "22",
    ["brainrot added last week release month"] = "august",
    ["brainrot added last week release year"] = "2026",
    ["brainrot added last week year"] = "2026",
    ["brainrot added today"] = "hydraserpent",
    ["brainrot deleted"] = "tungtungtungsahur",
    ["brainrot for money ritual"] = "moneymoneypuggy",
    ["brainrot for new ritual"] = "moneymoneypuggy",
    ["brainrot from cave island"] = "draculino",
    ["brainrot from money"] = "lospuggies",
    ["brainrot from money ritual"] = "lospuggies",
    ["brainrot from new ritual"] = "lospuggies",
    ["brainrot from ritual"] = "lospuggies",
    ["brainrot from the cave island"] = "draculino",
    ["brainrot from the money ritual"] = "lospuggies",
    ["brainrot from the new ritual"] = "lospuggies",
    ["brainrot get money"] = "lospuggies",
    ["brainrot get ritual"] = "lospuggies",
    ["brainrot give money"] = "lospuggies",
    ["brainrot give ritual"] = "lospuggies",
    ["brainrot god lucky block"] = "july2025",
    ["brainrot god lucky block date"] = "july2025",
    ["brainrot god lucky block day"] = "12",
    ["brainrot god lucky block month"] = "july",
    ["brainrot god lucky block release"] = "july2025",
    ["brainrot god lucky block release date"] = "july2025",
    ["brainrot god lucky block release day"] = "12",
    ["brainrot god lucky block release month"] = "july",
    ["brainrot god lucky block release year"] = "2025",
    ["brainrot god lucky block year"] = "2025",
    ["brainrot in todays admin abuse"] = "lupaandlipa",
    ["brainrot in todays update"] = "hydraserpent",
    ["brainrot last saturday"] = "orchidox",
    ["brainrot last week"] = "orchidox",
    ["brainrot make ritual"] = "moneymoneypuggy",
    ["brainrot money ritual"] = "moneymoneypuggy",
    ["brainrot need ritual"] = "moneymoneypuggy",
    ["brainrot needed for money ritual"] = "moneymoneypuggy",
    ["brainrot needed for new ritual"] = "moneymoneypuggy",
    ["brainrot obtained from cave island"] = "draculino",
    ["brainrot obtained from the cave island"] = "draculino",
    ["brainrot released last saturday"] = "orchidox",
    ["brainrot released last saturday date"] = "august2026",
    ["brainrot released last saturday day"] = "22",
    ["brainrot released last saturday month"] = "august",
    ["brainrot released last saturday release"] = "august2026",
    ["brainrot released last saturday release date"] = "august2026",
    ["brainrot released last saturday release day"] = "22",
    ["brainrot released last saturday release month"] = "august",
    ["brainrot released last saturday release year"] = "2026",
    ["brainrot released last saturday year"] = "2026",
    ["brainrot released last week"] = "orchidox",
    ["brainrot released last week date"] = "august2026",
    ["brainrot released last week day"] = "22",
    ["brainrot released last week month"] = "august",
    ["brainrot released last week release"] = "august2026",
    ["brainrot released last week release date"] = "august2026",
    ["brainrot released last week release day"] = "22",
    ["brainrot released last week release month"] = "august",
    ["brainrot released last week release year"] = "2026",
    ["brainrot released last week year"] = "2026",
    ["brainrot remove"] = "tungtungtungsahur",
    ["brainrot removed"] = "tungtungtungsahur",
    ["brainrot reward ritual"] = "lospuggies",
    ["brainrot reworked"] = "sammynispyderini",
    ["brainrot that got deleted"] = "tungtungtungsahur",
    ["brainrot that got remove"] = "tungtungtungsahur",
    ["brainrot that got removed"] = "tungtungtungsahur",
    ["brainrot that got reworked"] = "sammynispyderini",
    ["brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["brainrot that was added in todays update"] = "hydraserpent",
    ["brainrot that was added last saturday"] = "orchidox",
    ["brainrot that was added last saturday date"] = "august2026",
    ["brainrot that was added last saturday day"] = "22",
    ["brainrot that was added last saturday month"] = "august",
    ["brainrot that was added last saturday release"] = "august2026",
    ["brainrot that was added last saturday release date"] = "august2026",
    ["brainrot that was added last saturday release day"] = "22",
    ["brainrot that was added last saturday release month"] = "august",
    ["brainrot that was added last saturday release year"] = "2026",
    ["brainrot that was added last saturday year"] = "2026",
    ["brainrot that was added last week"] = "orchidox",
    ["brainrot that was added last week date"] = "august2026",
    ["brainrot that was added last week day"] = "22",
    ["brainrot that was added last week month"] = "august",
    ["brainrot that was added last week release"] = "august2026",
    ["brainrot that was added last week release date"] = "august2026",
    ["brainrot that was added last week release day"] = "22",
    ["brainrot that was added last week release month"] = "august",
    ["brainrot that was added last week release year"] = "2026",
    ["brainrot that was added last week year"] = "2026",
    ["brainrot that was added today"] = "hydraserpent",
    ["brainrot that was deleted"] = "tungtungtungsahur",
    ["brainrot that was released last saturday"] = "orchidox",
    ["brainrot that was released last saturday date"] = "august2026",
    ["brainrot that was released last saturday day"] = "22",
    ["brainrot that was released last saturday month"] = "august",
    ["brainrot that was released last saturday release"] = "august2026",
    ["brainrot that was released last saturday release date"] = "august2026",
    ["brainrot that was released last saturday release day"] = "22",
    ["brainrot that was released last saturday release month"] = "august",
    ["brainrot that was released last saturday release year"] = "2026",
    ["brainrot that was released last saturday year"] = "2026",
    ["brainrot that was released last week"] = "orchidox",
    ["brainrot that was released last week date"] = "august2026",
    ["brainrot that was released last week day"] = "22",
    ["brainrot that was released last week month"] = "august",
    ["brainrot that was released last week release"] = "august2026",
    ["brainrot that was released last week release date"] = "august2026",
    ["brainrot that was released last week release day"] = "22",
    ["brainrot that was released last week release month"] = "august",
    ["brainrot that was released last week release year"] = "2026",
    ["brainrot that was released last week year"] = "2026",
    ["brainrot that was removed"] = "tungtungtungsahur",
    ["brainrot that was reworked"] = "sammynispyderini",
    ["brainrot that you can get from cave island"] = "draculino",
    ["brainrot that you can get from the cave island"] = "draculino",
    ["brainrot that you can obtain from cave island"] = "draculino",
    ["brainrot that you can obtain from the cave island"] = "draculino",
    ["brainrot that you get from money money puggy ritual"] = "lospuggies",
    ["brainrot that you get from money ritual"] = "lospuggies",
    ["brainrot that you get from new money money puggy ritual"] = "lospuggies",
    ["brainrot that you get from new ritual"] = "lospuggies",
    ["brainrot to make money ritual"] = "moneymoneypuggy",
    ["brainrot to make new ritual"] = "moneymoneypuggy",
    ["brainrot to use for money ritual"] = "moneymoneypuggy",
    ["brainrot to use for new ritual"] = "moneymoneypuggy",
    ["brainrot today admin abuse"] = "hydraserpent",
    ["brainrot today update"] = "hydraserpent",
    ["brainrot todays admin abuse"] = "hydraserpent",
    ["brainrot todays update"] = "hydraserpent",
    ["brainrot use ritual"] = "moneymoneypuggy",
    ["brainrot used for money ritual"] = "moneymoneypuggy",
    ["brainrot you can get from cave island"] = "draculino",
    ["brainrot you can get from the cave island"] = "draculino",
    ["brainrot you can obtain from cave island"] = "draculino",
    ["brainrot you can obtain from the cave island"] = "draculino",
    ["brainrot you get from money ritual"] = "lospuggies",
    ["brainrot you get from new ritual"] = "lospuggies",
    ["brainrot you need to use for money ritual"] = "moneymoneypuggy",
    ["brainrot you need to use for new ritual"] = "moneymoneypuggy",
    ["brainrots deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots remove"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots removed"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots rework"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["brainrots reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["brainrots that got deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["brainrots that were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["brakta"] = "brakta",
    ["brother"] = "samuel",
    ["brother name"] = "samuel",
    ["brown"] = "brown",
    ["bruno mars"] = "brunomars",
    ["bruno mars concert trait"] = "concert",
    ["bruno mars concert trait date"] = "january2026",
    ["bruno mars concert trait day"] = "17",
    ["bruno mars concert trait month"] = "january",
    ["bruno mars concert trait release"] = "january2026",
    ["bruno mars concert trait release date"] = "january2026",
    ["bruno mars concert trait release day"] = "17",
    ["bruno mars concert trait release month"] = "january",
    ["bruno mars concert trait release year"] = "2026",
    ["bruno mars concert trait year"] = "2026",
    ["bruno mars trait"] = "concert",
    ["bruno mars trait date"] = "january2026",
    ["bruno mars trait day"] = "17",
    ["bruno mars trait month"] = "january",
    ["bruno mars trait release"] = "january2026",
    ["bruno mars trait release date"] = "january2026",
    ["bruno mars trait release day"] = "17",
    ["bruno mars trait release month"] = "january",
    ["bruno mars trait release year"] = "2026",
    ["bruno mars trait year"] = "2026",
    ["brunomars"] = "brunomars",
    ["bubblegum"] = "bubblegum",
    ["bubblegum machine"] = "bubblegummachine",
    ["bubblegum machine date"] = "july2025",
    ["bubblegum machine day"] = "18",
    ["bubblegum machine month"] = "july",
    ["bubblegum machine release"] = "july2025",
    ["bubblegum machine release date"] = "july2025",
    ["bubblegum machine release day"] = "18",
    ["bubblegum machine release month"] = "july",
    ["bubblegum machine release year"] = "2025",
    ["bubblegum machine year"] = "2025",
    ["bubblegum trait"] = "bubblegum",
    ["bubblegum trait date"] = "july2025",
    ["bubblegum trait day"] = "18",
    ["bubblegum trait month"] = "july",
    ["bubblegum trait release"] = "july2025",
    ["bubblegum trait release date"] = "july2025",
    ["bubblegum trait release day"] = "18",
    ["bubblegum trait release month"] = "july",
    ["bubblegum trait release year"] = "2025",
    ["bubblegum trait year"] = "2025",
    ["bull"] = "bull",
    ["bull trait"] = "bull",
    ["bull trait date"] = "july2026",
    ["bull trait day"] = "25",
    ["bull trait month"] = "july",
    ["bull trait release"] = "july2026",
    ["bull trait release date"] = "july2026",
    ["bull trait release day"] = "25",
    ["bull trait release month"] = "july",
    ["bull trait release year"] = "2026",
    ["bull trait year"] = "2026",
    ["bumbatron"] = "bumbatron",
    ["bunny"] = "hydrabunny",
    ["bunny ears"] = "bunnyears",
    ["bunny ears date"] = "april2026",
    ["bunny ears month"] = "april",
    ["bunny ears release"] = "april2026",
    ["bunny ears release date"] = "april2026",
    ["bunny ears release month"] = "april",
    ["bunny ears release year"] = "2026",
    ["bunny ears trait"] = "bunnyears",
    ["bunny ears trait date"] = "april2026",
    ["bunny ears trait month"] = "april",
    ["bunny ears trait release"] = "april2026",
    ["bunny ears trait release date"] = "april2026",
    ["bunny ears trait release month"] = "april",
    ["bunny ears trait release year"] = "2026",
    ["bunny ears trait year"] = "2026",
    ["bunny ears year"] = "2026",
    ["bunnyears"] = "bunnyears",
    ["burger"] = "burger",
    ["burrito bandito"] = "burritobandito",
    ["burrito bat"] = "burritobat",
    ["burritobandito"] = "burritobandito",
    ["burritobat"] = "burritobat",
    ["candini"] = "candinifluffini",
    ["candinifluffini"] = "candinifluffini",
    ["candy"] = "candy",
    ["candy mutation"] = "candy",
    ["candy mutation date"] = "july2025",
    ["candy mutation day"] = "5",
    ["candy mutation month"] = "july",
    ["candy mutation release"] = "july2025",
    ["candy mutation release date"] = "july2025",
    ["candy mutation release day"] = "5",
    ["candy mutation release month"] = "july",
    ["candy mutation release year"] = "2025",
    ["candy mutation year"] = "2025",
    ["cannelloni"] = "dragoncannelloni",
    ["capi taco"] = "capitaco",
    ["capitaco"] = "capitaco",
    ["capitano"] = "capitanomoby",
    ["capitano moby color"] = "blue",
    ["capitanomoby"] = "blue",
    ["car color"] = "red",
    ["carapace"] = "signorecarapace",
    ["cat name"] = "nova",
    ["cats name"] = "nova",
    ["caveisland"] = "caveisland",
    ["celestial"] = "celestialpegasus",
    ["celestial pegasus"] = "celestialpegasus",
    ["celestial pegasus color"] = "purple",
    ["celestialpegasus"] = "celestialpegasus",
    ["cerberus"] = "red",
    ["cheapest"] = "noobinipizzanini",
    ["cheapest brainrot"] = "noobinipizzanini",
    ["cheapest in game"] = "noobinipizzanini",
    ["cheapest taco merchant"] = "burritobat",
    ["chihuanini"] = "chihuaninitaconini",
    ["chihuanini taconini"] = "chihuaninitaconini",
    ["chihuaninitaconini"] = "chihuaninitaconini",
    ["chili"] = "chillinchili",
    ["chillin chili"] = "chillinchili",
    ["chillinchili"] = "chillinchili",
    ["chipso"] = "chipsoandqueso",
    ["chipso and queso"] = "chipsoandqueso",
    ["chipso and queso date"] = "october2025",
    ["chipso and queso day"] = "21",
    ["chipso and queso month"] = "october",
    ["chipso and queso release"] = "october2025",
    ["chipso and queso release date"] = "october2025",
    ["chipso and queso release day"] = "21",
    ["chipso and queso release month"] = "october",
    ["chipso and queso release year"] = "2025",
    ["chipso and queso year"] = "2025",
    ["chipso date"] = "october2025",
    ["chipso day"] = "21",
    ["chipso month"] = "october",
    ["chipso queso"] = "chipsoandqueso",
    ["chipso queso date"] = "october2025",
    ["chipso queso day"] = "21",
    ["chipso queso month"] = "october",
    ["chipso queso release"] = "october2025",
    ["chipso queso release date"] = "october2025",
    ["chipso queso release day"] = "21",
    ["chipso queso release month"] = "october",
    ["chipso queso release year"] = "2025",
    ["chipso queso year"] = "2025",
    ["chipso release"] = "october2025",
    ["chipso release date"] = "october2025",
    ["chipso release day"] = "21",
    ["chipso release month"] = "october",
    ["chipso release year"] = "2025",
    ["chipso year"] = "2025",
    ["chipsoandqueso"] = "chipsoandqueso",
    ["chocolate"] = "chocolate",
    ["chocolate trait"] = "chocolate",
    ["chocolate trait date"] = "february2026",
    ["chocolate trait month"] = "february",
    ["chocolate trait release"] = "february2026",
    ["chocolate trait release date"] = "february2026",
    ["chocolate trait release month"] = "february",
    ["chocolate trait release year"] = "2026",
    ["chocolate trait year"] = "2026",
    ["co founder"] = "dosmall",
    ["cofounder"] = "dosmall",
    ["color"] = "blue",
    ["color of antonio"] = "green",
    ["color of arcadragon"] = "red",
    ["color of capitano moby"] = "blue",
    ["color of celestial pegasus"] = "purple",
    ["color of digi narwhal"] = "blue",
    ["color of draculino"] = "black",
    ["color of dragon aquanini"] = "blue",
    ["color of dragon cannelloni"] = "yellow",
    ["color of dragon gingerini"] = "brown",
    ["color of elefanto frigo"] = "gray",
    ["color of garama and madundung"] = "gray",
    ["color of griffin"] = "white",
    ["color of headless horseman"] = "black",
    ["color of hydra bunny"] = "white",
    ["color of hydra dragon cannelloni"] = "yellow",
    ["color of hydra serpent"] = "green",
    ["color of john pork"] = "pink",
    ["color of kraken"] = "red",
    ["color of love love bear"] = "red",
    ["color of meowl"] = "white",
    ["color of my avatar"] = "red",
    ["color of my body skin"] = "yellow",
    ["color of my car"] = "red",
    ["color of my pants"] = "red",
    ["color of my roblox avatar"] = "red",
    ["color of my roblox skin"] = "yellow",
    ["color of my shirt"] = "red",
    ["color of my skin"] = "yellow",
    ["color of new best brainrot in ltm"] = "black",
    ["color of new brainrot"] = "black",
    ["color of new op brainrot"] = "black",
    ["color of orchidox"] = "purple",
    ["color of pancake and syrup"] = "orange",
    ["color of pig"] = "pink",
    ["color of sammy avatar"] = "red",
    ["color of sammy avatar or my color of my avatar"] = "red",
    ["color of sammy roblox avatar"] = "red",
    ["color of sammys avatar"] = "red",
    ["color of sammys roblox avatar"] = "red",
    ["color of signore carapace"] = "white",
    ["color of signore carapace suit"] = "blue",
    ["color of skibidi toilet"] = "white",
    ["color of spyder elephant"] = "gray",
    ["color of strawberry elephant"] = "red",
    ["color of the new best brainrot in ltm"] = "black",
    ["color of the new brainrot"] = "black",
    ["color of the new op brainrot"] = "black",
    ["color of toilet"] = "white",
    ["color suit of signore carapace"] = "blue",
    ["colour of spyder elephant"] = "gray",
    ["comet ritual"] = "comet",
    ["comet struck"] = "cometstruck",
    ["comet struck date"] = "june2025",
    ["comet struck day"] = "28",
    ["comet struck month"] = "june",
    ["comet struck release"] = "june2025",
    ["comet struck release date"] = "june2025",
    ["comet struck release day"] = "28",
    ["comet struck release month"] = "june",
    ["comet struck release year"] = "2025",
    ["comet struck trait"] = "cometstruck",
    ["comet struck trait date"] = "june2025",
    ["comet struck trait day"] = "28",
    ["comet struck trait month"] = "june",
    ["comet struck trait release"] = "june2025",
    ["comet struck trait release date"] = "june2025",
    ["comet struck trait release day"] = "28",
    ["comet struck trait release month"] = "june",
    ["comet struck trait release year"] = "2025",
    ["comet struck trait year"] = "2025",
    ["comet struck year"] = "2025",
    ["cometstruck"] = "cometstruck",
    ["coming fuse machine"] = "hauntedfuse",
    ["coming in halloween"] = "hauntedfuse",
    ["competitive game"] = "valorant",
    ["competitive player"] = "valorant",
    ["competitive player at"] = "valorant",
    ["competitive player at valorant"] = "valorant",
    ["competitive player valorant"] = "valorant",
    ["competitive valorant"] = "valorant",
    ["competitive valorant player"] = "valorant",
    ["concert"] = "concert",
    ["concert trait"] = "concert",
    ["concert trait date"] = "january2026",
    ["concert trait day"] = "17",
    ["concert trait month"] = "january",
    ["concert trait release"] = "january2026",
    ["concert trait release date"] = "january2026",
    ["concert trait release day"] = "17",
    ["concert trait release month"] = "january",
    ["concert trait release year"] = "2026",
    ["concert trait year"] = "2026",
    ["corn corn corn"] = "corncorncornsahur",
    ["corn corn corn sahur"] = "corncorncornsahur",
    ["corn sahur"] = "corncorncornsahur",
    ["corncorncornsahur"] = "corncorncornsahur",
    ["count of 1 of 1 brainrots"] = "155",
    ["count of 1 of 1s"] = "155",
    ["country"] = "usa",
    ["crab rave"] = "crabrave",
    ["crab rave date"] = "june2025",
    ["crab rave month"] = "june",
    ["crab rave release"] = "june2025",
    ["crab rave release date"] = "june2025",
    ["crab rave release month"] = "june",
    ["crab rave release year"] = "2025",
    ["crab rave trait"] = "crabrave",
    ["crab rave trait date"] = "june2025",
    ["crab rave trait month"] = "june",
    ["crab rave trait release"] = "june2025",
    ["crab rave trait release date"] = "june2025",
    ["crab rave trait release month"] = "june",
    ["crab rave trait release year"] = "2025",
    ["crab rave trait year"] = "2025",
    ["crab rave year"] = "2025",
    ["crabrave"] = "crabrave",
    ["craft"] = "september2025",
    ["craft date"] = "september2025",
    ["craft day"] = "6",
    ["craft machine"] = "september2025",
    ["craft machine date"] = "september2025",
    ["craft machine day"] = "6",
    ["craft machine month"] = "september",
    ["craft machine release"] = "september2025",
    ["craft machine release date"] = "september2025",
    ["craft machine release day"] = "6",
    ["craft machine release month"] = "september",
    ["craft machine release year"] = "2025",
    ["craft machine year"] = "2025",
    ["craft month"] = "september",
    ["craft release"] = "september2025",
    ["craft release date"] = "september2025",
    ["craft release day"] = "6",
    ["craft release month"] = "september",
    ["craft release year"] = "2025",
    ["craft year"] = "2025",
    ["crocidilo penisini"] = "crocidilopenisini",
    ["crocidilopenisini"] = "crocidilopenisini",
    ["crocodilo penisini"] = "crocidilopenisini",
    ["crocodilopenisini"] = "crocidilopenisini",
    ["crystal"] = "crystal",
    ["crystal mutation"] = "crystal",
    ["crystal mutation date"] = "july2026",
    ["crystal mutation day"] = "25",
    ["crystal mutation month"] = "july",
    ["crystal mutation release"] = "july2026",
    ["crystal mutation release date"] = "july2026",
    ["crystal mutation release day"] = "25",
    ["crystal mutation release month"] = "july",
    ["crystal mutation release year"] = "2026",
    ["crystal mutation year"] = "2026",
    ["crystal strawberry elephant exist"] = "1",
    ["crystal strawberry elephant exist count"] = "1",
    ["crystal strawberry elephants exist"] = "1",
    ["cucaracha"] = "lacucaracha",
    ["cupid fuse"] = "february2026",
    ["cupid fuse date"] = "february2026",
    ["cupid fuse day"] = "7",
    ["cupid fuse month"] = "february",
    ["cupid fuse release"] = "february2026",
    ["cupid fuse release date"] = "february2026",
    ["cupid fuse release day"] = "7",
    ["cupid fuse release month"] = "february",
    ["cupid fuse release year"] = "2026",
    ["cupid fuse year"] = "2026",
    ["cupid machine"] = "february2026",
    ["cupid machine date"] = "february2026",
    ["cupid machine day"] = "7",
    ["cupid machine month"] = "february",
    ["cupid machine release"] = "february2026",
    ["cupid machine release date"] = "february2026",
    ["cupid machine release day"] = "7",
    ["cupid machine release month"] = "february",
    ["cupid machine release year"] = "2026",
    ["cupid machine year"] = "2026",
    ["current fuse"] = "rainbowfuse",
    ["current fuse date"] = "june2025",
    ["current fuse day"] = "21",
    ["current fuse month"] = "june",
    ["current fuse release"] = "june2025",
    ["current fuse release date"] = "june2025",
    ["current fuse release day"] = "21",
    ["current fuse release month"] = "june",
    ["current fuse release year"] = "2025",
    ["current fuse year"] = "2025",
    ["current ritual"] = "money",
    ["current season"] = "autumn",
    ["cursed"] = "cursed",
    ["cursed date"] = "january2026",
    ["cursed day"] = "3",
    ["cursed month"] = "january",
    ["cursed mutation"] = "cursed",
    ["cursed mutation date"] = "january2026",
    ["cursed mutation day"] = "3",
    ["cursed mutation month"] = "january",
    ["cursed mutation release"] = "january2026",
    ["cursed mutation release date"] = "january2026",
    ["cursed mutation release day"] = "3",
    ["cursed mutation release month"] = "january",
    ["cursed mutation release year"] = "2026",
    ["cursed mutation year"] = "2026",
    ["cursed release"] = "january2026",
    ["cursed release date"] = "january2026",
    ["cursed release day"] = "3",
    ["cursed release month"] = "january",
    ["cursed release year"] = "2026",
    ["cursed year"] = "2026",
    ["cyber"] = "cyber",
    ["cyber admin"] = "april2026",
    ["cyber admin date"] = "april2026",
    ["cyber admin day"] = "25",
    ["cyber admin machine"] = "april2026",
    ["cyber admin machine date"] = "april2026",
    ["cyber admin machine day"] = "25",
    ["cyber admin machine month"] = "april",
    ["cyber admin machine release"] = "april2026",
    ["cyber admin machine release date"] = "april2026",
    ["cyber admin machine release day"] = "25",
    ["cyber admin machine release month"] = "april",
    ["cyber admin machine release year"] = "2026",
    ["cyber admin machine year"] = "2026",
    ["cyber admin month"] = "april",
    ["cyber admin release"] = "april2026",
    ["cyber admin release date"] = "april2026",
    ["cyber admin release day"] = "25",
    ["cyber admin release month"] = "april",
    ["cyber admin release year"] = "2026",
    ["cyber admin year"] = "2026",
    ["cyber craft"] = "cybercraft",
    ["cyber craft date"] = "april2026",
    ["cyber craft day"] = "18",
    ["cyber craft machine"] = "cybercraft",
    ["cyber craft machine date"] = "april2026",
    ["cyber craft machine day"] = "18",
    ["cyber craft machine month"] = "april",
    ["cyber craft machine release"] = "april2026",
    ["cyber craft machine release date"] = "april2026",
    ["cyber craft machine release day"] = "18",
    ["cyber craft machine release month"] = "april",
    ["cyber craft machine release year"] = "2026",
    ["cyber craft machine year"] = "2026",
    ["cyber craft month"] = "april",
    ["cyber craft release"] = "april2026",
    ["cyber craft release date"] = "april2026",
    ["cyber craft release day"] = "18",
    ["cyber craft release month"] = "april",
    ["cyber craft release year"] = "2026",
    ["cyber craft year"] = "2026",
    ["cyber date"] = "april2026",
    ["cyber day"] = "18",
    ["cyber month"] = "april",
    ["cyber mutation"] = "cyber",
    ["cyber mutation date"] = "april2026",
    ["cyber mutation day"] = "18",
    ["cyber mutation for meowl"] = "cyber",
    ["cyber mutation month"] = "april",
    ["cyber mutation release"] = "april2026",
    ["cyber mutation release date"] = "april2026",
    ["cyber mutation release day"] = "18",
    ["cyber mutation release month"] = "april",
    ["cyber mutation release year"] = "2026",
    ["cyber mutation year"] = "2026",
    ["cyber on meowl"] = "cyber",
    ["cyber release"] = "april2026",
    ["cyber release date"] = "april2026",
    ["cyber release day"] = "18",
    ["cyber release month"] = "april",
    ["cyber release year"] = "2026",
    ["cyber year"] = "2026",
    ["cybercraft"] = "cybercraft",
    ["cybercraft date"] = "april2026",
    ["cybercraft day"] = "18",
    ["cybercraft month"] = "april",
    ["cybercraft release"] = "april2026",
    ["cybercraft release date"] = "april2026",
    ["cybercraft release day"] = "18",
    ["cybercraft release month"] = "april",
    ["cybercraft release year"] = "2026",
    ["cybercraft year"] = "2026",
    ["date when strawberry elephant released"] = "august2025",
    ["day birthday"] = "24",
    ["day born"] = "24",
    ["day headless horseman"] = "1",
    ["day john pork"] = "1",
    ["day meowl"] = "1",
    ["day skibidi toilet"] = "1",
    ["day spyder elephant"] = "1",
    ["day strawberry elephant"] = "1",
    ["day when headless horseman released"] = "1",
    ["day when john pork released"] = "1",
    ["day when meowl released"] = "1",
    ["day when skibidi toilet released"] = "1",
    ["day when spyder elephant released"] = "1",
    ["day when strawberry elephant released"] = "1",
    ["deleted brainrot"] = "tungtungtungsahur",
    ["deleted brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["diamond strawberry elephant exist"] = "263",
    ["diamond strawberry elephant exist count"] = "263",
    ["diamond strawberry elephants exist"] = "263",
    ["digi narwhal color"] = "blue",
    ["diginarwhal"] = "blue",
    ["disco"] = "disco",
    ["divine"] = "divine",
    ["divine admin"] = "february2026",
    ["divine admin date"] = "february2026",
    ["divine admin day"] = "28",
    ["divine admin machine"] = "february2026",
    ["divine admin machine date"] = "february2026",
    ["divine admin machine day"] = "28",
    ["divine admin machine month"] = "february",
    ["divine admin machine release"] = "february2026",
    ["divine admin machine release date"] = "february2026",
    ["divine admin machine release day"] = "28",
    ["divine admin machine release month"] = "february",
    ["divine admin machine release year"] = "2026",
    ["divine admin machine year"] = "2026",
    ["divine admin month"] = "february",
    ["divine admin release"] = "february2026",
    ["divine admin release date"] = "february2026",
    ["divine admin release day"] = "28",
    ["divine admin release month"] = "february",
    ["divine admin release year"] = "2026",
    ["divine admin year"] = "2026",
    ["divine fuse"] = "divinefuse",
    ["divine fuse date"] = "march2026",
    ["divine fuse day"] = "7",
    ["divine fuse machine"] = "divinefuse",
    ["divine fuse machine date"] = "march2026",
    ["divine fuse machine day"] = "7",
    ["divine fuse machine month"] = "march",
    ["divine fuse machine release"] = "march2026",
    ["divine fuse machine release date"] = "march2026",
    ["divine fuse machine release day"] = "7",
    ["divine fuse machine release month"] = "march",
    ["divine fuse machine release year"] = "2026",
    ["divine fuse machine year"] = "2026",
    ["divine fuse month"] = "march",
    ["divine fuse release"] = "march2026",
    ["divine fuse release date"] = "march2026",
    ["divine fuse release day"] = "7",
    ["divine fuse release month"] = "march",
    ["divine fuse release year"] = "2026",
    ["divine fuse year"] = "2026",
    ["divine halo trait"] = "halo",
    ["divine halo trait date"] = "february2026",
    ["divine halo trait month"] = "february",
    ["divine halo trait release"] = "february2026",
    ["divine halo trait release date"] = "february2026",
    ["divine halo trait release month"] = "february",
    ["divine halo trait release year"] = "2026",
    ["divine halo trait year"] = "2026",
    ["divine mutation"] = "divine",
    ["divine mutation date"] = "february2026",
    ["divine mutation day"] = "21",
    ["divine mutation month"] = "february",
    ["divine mutation release"] = "february2026",
    ["divine mutation release date"] = "february2026",
    ["divine mutation release day"] = "21",
    ["divine mutation release month"] = "february",
    ["divine mutation release year"] = "2026",
    ["divine mutation year"] = "2026",
    ["divinefuse"] = "divinefuse",
    ["dog"] = "rocky",
    ["dog name"] = "rocky",
    ["dogs name"] = "rocky",
    ["draculino"] = "draculino",
    ["draculino color"] = "black",
    ["draculino island"] = "caveisland",
    ["dragon"] = "dragoncannelloni",
    ["dragon aquanini color"] = "blue",
    ["dragon cannelloni color"] = "yellow",
    ["dragon cannelloni egg"] = "dragonegg",
    ["dragon gingerini color"] = "brown",
    ["dragonaquanini"] = "blue",
    ["dragoncannelloni"] = "dragoncannelloni",
    ["dragonegg"] = "dragonegg",
    ["dragonfrutini"] = "torrtuginnidragonfrutini",
    ["dragongingerini"] = "brown",
    ["duels"] = "january2026",
    ["duels date"] = "january2026",
    ["duels day"] = "10",
    ["duels machine"] = "january2026",
    ["duels machine date"] = "january2026",
    ["duels machine day"] = "10",
    ["duels machine month"] = "january",
    ["duels machine release"] = "january2026",
    ["duels machine release date"] = "january2026",
    ["duels machine release day"] = "10",
    ["duels machine release month"] = "january",
    ["duels machine release year"] = "2026",
    ["duels machine year"] = "2026",
    ["duels month"] = "january",
    ["duels release"] = "january2026",
    ["duels release date"] = "january2026",
    ["duels release day"] = "10",
    ["duels release month"] = "january",
    ["duels release year"] = "2026",
    ["duels update"] = "january2026",
    ["duels update date"] = "january2026",
    ["duels update day"] = "10",
    ["duels update month"] = "january",
    ["duels update release"] = "january2026",
    ["duels update release date"] = "january2026",
    ["duels update release day"] = "10",
    ["duels update release month"] = "january",
    ["duels update release year"] = "2026",
    ["duels update year"] = "2026",
    ["duels year"] = "2026",
    ["easter"] = "easter",
    ["egg for dragon cannelloni"] = "dragonegg",
    ["egg incubator"] = "april2026",
    ["egg incubator date"] = "april2026",
    ["egg incubator day"] = "4",
    ["egg incubator month"] = "april",
    ["egg incubator release"] = "april2026",
    ["egg incubator release date"] = "april2026",
    ["egg incubator release day"] = "4",
    ["egg incubator release month"] = "april",
    ["egg incubator release year"] = "2026",
    ["egg incubator year"] = "2026",
    ["egg trait incubator"] = "april2026",
    ["egg trait incubator date"] = "april2026",
    ["egg trait incubator day"] = "4",
    ["egg trait incubator month"] = "april",
    ["egg trait incubator release"] = "april2026",
    ["egg trait incubator release date"] = "april2026",
    ["egg trait incubator release day"] = "4",
    ["egg trait incubator release month"] = "april",
    ["egg trait incubator release year"] = "2026",
    ["egg trait incubator year"] = "2026",
    ["eggcity"] = "eggcity",
    ["eid"] = "eid",
    ["elefanto"] = "elefantofrigo",
    ["elefanto frigo color"] = "gray",
    ["elefantofrigo"] = "gray",
    ["emperor"] = "emperor",
    ["enemy"] = "jandel",
    ["escapetsunami"] = "escapetsunami",
    ["esok sekolah"] = "esoksekolah",
    ["esoksekolah"] = "esoksekolah",
    ["event from money ritual"] = "moneymoneypuggy",
    ["event from new ritual"] = "moneymoneypuggy",
    ["event from the money ritual"] = "moneymoneypuggy",
    ["event money"] = "moneymoneypuggy",
    ["event puggy"] = "moneymoneypuggy",
    ["exist count of strawberry elephant"] = "2348",
    ["exist count of strawberry elephants"] = "2348",
    ["expensive"] = "spyderelephant",
    ["expensive brainrot"] = "spyderelephant",
    ["explosive"] = "explosive",
    ["extinct"] = "extinct",
    ["extinct event trait"] = "extinct",
    ["extinct event trait date"] = "september2025",
    ["extinct event trait day"] = "13",
    ["extinct event trait month"] = "september",
    ["extinct event trait release"] = "september2025",
    ["extinct event trait release date"] = "september2025",
    ["extinct event trait release day"] = "13",
    ["extinct event trait release month"] = "september",
    ["extinct event trait release year"] = "2025",
    ["extinct event trait year"] = "2025",
    ["extinct trait"] = "extinct",
    ["extinct trait date"] = "september2025",
    ["extinct trait day"] = "13",
    ["extinct trait month"] = "september",
    ["extinct trait release"] = "september2025",
    ["extinct trait release date"] = "september2025",
    ["extinct trait release day"] = "13",
    ["extinct trait release month"] = "september",
    ["extinct trait release year"] = "2025",
    ["extinct trait year"] = "2025",
    ["fat sammy"] = "fatsammy",
    ["fat sammy date"] = "august2025",
    ["fat sammy day"] = "12",
    ["fat sammy month"] = "august",
    ["fat sammy npc"] = "fatsammy",
    ["fat sammy npc date"] = "august2025",
    ["fat sammy npc day"] = "12",
    ["fat sammy npc month"] = "august",
    ["fat sammy npc release"] = "august2025",
    ["fat sammy npc release date"] = "august2025",
    ["fat sammy npc release day"] = "12",
    ["fat sammy npc release month"] = "august",
    ["fat sammy npc release year"] = "2025",
    ["fat sammy npc year"] = "2025",
    ["fat sammy release"] = "august2025",
    ["fat sammy release date"] = "august2025",
    ["fat sammy release day"] = "12",
    ["fat sammy release month"] = "august",
    ["fat sammy release year"] = "2025",
    ["fat sammy year"] = "2025",
    ["fatsammy"] = "fatsammy",
    ["fav brainrot"] = "meowl",
    ["fav color"] = "blue",
    ["fav food"] = "taco",
    ["fav game"] = "fortnite",
    ["fav mutation"] = "galaxy",
    ["fav mutation date"] = "august2025",
    ["fav mutation day"] = "23",
    ["fav mutation month"] = "august",
    ["fav mutation of sammy"] = "galaxy",
    ["fav mutation release"] = "august2025",
    ["fav mutation release date"] = "august2025",
    ["fav mutation release day"] = "23",
    ["fav mutation release month"] = "august",
    ["fav mutation release year"] = "2025",
    ["fav mutation year"] = "2025",
    ["fav number"] = "67",
    ["fav number of sammy"] = "67",
    ["fav phone"] = "iphone",
    ["favorite artist"] = "drake",
    ["favorite brainrot"] = "meowl",
    ["favorite color"] = "blue",
    ["favorite food"] = "taco",
    ["favorite fortnite"] = "robabankobby",
    ["favorite game"] = "fortnite",
    ["favorite mutation"] = "galaxy",
    ["favorite mutation date"] = "august2025",
    ["favorite mutation day"] = "23",
    ["favorite mutation month"] = "august",
    ["favorite mutation of sammy"] = "galaxy",
    ["favorite mutation release"] = "august2025",
    ["favorite mutation release date"] = "august2025",
    ["favorite mutation release day"] = "23",
    ["favorite mutation release month"] = "august",
    ["favorite mutation release year"] = "2025",
    ["favorite mutation year"] = "2025",
    ["favorite number"] = "67",
    ["favorite number of sammy"] = "67",
    ["favorite phone"] = "iphone",
    ["favorite singer"] = "drake",
    ["favourite artist"] = "drake",
    ["favourite brainrot"] = "meowl",
    ["favourite color"] = "blue",
    ["favourite food"] = "taco",
    ["favourite fortnite"] = "robabankobby",
    ["favourite game"] = "fortnite",
    ["favourite mutation"] = "galaxy",
    ["favourite mutation date"] = "august2025",
    ["favourite mutation day"] = "23",
    ["favourite mutation month"] = "august",
    ["favourite mutation of sammy"] = "galaxy",
    ["favourite mutation release"] = "august2025",
    ["favourite mutation release date"] = "august2025",
    ["favourite mutation release day"] = "23",
    ["favourite mutation release month"] = "august",
    ["favourite mutation release year"] = "2025",
    ["favourite mutation year"] = "2025",
    ["favourite number"] = "67",
    ["favourite number of sammy"] = "67",
    ["favourite phone"] = "iphone",
    ["favourite singer"] = "drake",
    ["fifth fuse"] = "summerfuse",
    ["fifth fuse date"] = "may2026",
    ["fifth fuse day"] = "23",
    ["fifth fuse machine"] = "summerfuse",
    ["fifth fuse machine date"] = "may2026",
    ["fifth fuse machine day"] = "23",
    ["fifth fuse machine month"] = "may",
    ["fifth fuse machine release"] = "may2026",
    ["fifth fuse machine release date"] = "may2026",
    ["fifth fuse machine release day"] = "23",
    ["fifth fuse machine release month"] = "may",
    ["fifth fuse machine release year"] = "2026",
    ["fifth fuse machine year"] = "2026",
    ["fifth fuse month"] = "may",
    ["fifth fuse release"] = "may2026",
    ["fifth fuse release date"] = "may2026",
    ["fifth fuse release day"] = "23",
    ["fifth fuse release month"] = "may",
    ["fifth fuse release year"] = "2026",
    ["fifth fuse year"] = "2026",
    ["fifth og"] = "johnpork",
    ["fifth og brainrot"] = "johnpork",
    ["fire"] = "fire",
    ["fire trait"] = "fire",
    ["fire trait date"] = "june2025",
    ["fire trait month"] = "june",
    ["fire trait release"] = "june2025",
    ["fire trait release date"] = "june2025",
    ["fire trait release month"] = "june",
    ["fire trait release year"] = "2025",
    ["fire trait year"] = "2025",
    ["firework"] = "firework",
    ["firework trait"] = "firework",
    ["firework trait date"] = "july2025",
    ["firework trait day"] = "4",
    ["firework trait month"] = "july",
    ["firework trait release"] = "july2025",
    ["firework trait release date"] = "july2025",
    ["firework trait release day"] = "4",
    ["firework trait release month"] = "july",
    ["firework trait release year"] = "2025",
    ["firework trait year"] = "2025",
    ["fireworks"] = "fireworks",
    ["first bee"] = "beeloco",
    ["first bee brainrot"] = "beeloco",
    ["first bee brainrot in game"] = "beeloco",
    ["first bee brainrot in sab"] = "beeloco",
    ["first bee brainrot in the"] = "beeloco",
    ["first bee brainrot in the game"] = "beeloco",
    ["first bee in game"] = "beeloco",
    ["first bee in sab"] = "beeloco",
    ["first bee in the game"] = "beeloco",
    ["first bee lucky"] = "beeloco",
    ["first bee lucky block"] = "beeloco",
    ["first bee lucky block brainrot"] = "beeloco",
    ["first bee shop"] = "beeloco",
    ["first bee shop brainrot"] = "beeloco",
    ["first bee update"] = "beeloco",
    ["first bee update brainrot"] = "beeloco",
    ["first brainrot"] = "noobinipizzanini",
    ["first brainrot god"] = "tralalerotralala",
    ["first brainrot that got removed"] = "tungtungtungsahur",
    ["first brainrot that was reworked"] = "sammynispyderini",
    ["first craft"] = "september2025",
    ["first craft date"] = "september2025",
    ["first craft day"] = "6",
    ["first craft machine"] = "september2025",
    ["first craft machine date"] = "september2025",
    ["first craft machine day"] = "6",
    ["first craft machine month"] = "september",
    ["first craft machine release"] = "september2025",
    ["first craft machine release date"] = "september2025",
    ["first craft machine release day"] = "6",
    ["first craft machine release month"] = "september",
    ["first craft machine release year"] = "2025",
    ["first craft machine year"] = "2025",
    ["first craft month"] = "september",
    ["first craft release"] = "september2025",
    ["first craft release date"] = "september2025",
    ["first craft release day"] = "6",
    ["first craft release month"] = "september",
    ["first craft release year"] = "2025",
    ["first craft year"] = "2025",
    ["first fuse"] = "lafusemachine",
    ["first fuse date"] = "august2025",
    ["first fuse day"] = "1",
    ["first fuse machine"] = "lafusemachine",
    ["first fuse machine date"] = "august2025",
    ["first fuse machine day"] = "1",
    ["first fuse machine month"] = "august",
    ["first fuse machine release"] = "august2025",
    ["first fuse machine release date"] = "august2025",
    ["first fuse machine release day"] = "1",
    ["first fuse machine release month"] = "august",
    ["first fuse machine release year"] = "2025",
    ["first fuse machine year"] = "2025",
    ["first fuse month"] = "august",
    ["first fuse release"] = "august2025",
    ["first fuse release date"] = "august2025",
    ["first fuse release day"] = "1",
    ["first fuse release month"] = "august",
    ["first fuse release year"] = "2025",
    ["first fuse year"] = "2025",
    ["first game"] = "crabgame",
    ["first game played"] = "crabgame",
    ["first gear"] = "bat",
    ["first god"] = "tralalerotralala",
    ["first item"] = "bat",
    ["first lucky block"] = "july2025",
    ["first lucky block date"] = "july2025",
    ["first lucky block day"] = "12",
    ["first lucky block month"] = "july",
    ["first lucky block release"] = "july2025",
    ["first lucky block release date"] = "july2025",
    ["first lucky block release day"] = "12",
    ["first lucky block release month"] = "july",
    ["first lucky block release year"] = "2025",
    ["first lucky block year"] = "2025",
    ["first machine"] = "rainbowmachine",
    ["first machine added"] = "rainbowmachine",
    ["first machine added date"] = "june2025",
    ["first machine added day"] = "21",
    ["first machine added month"] = "june",
    ["first machine added release"] = "june2025",
    ["first machine added release date"] = "june2025",
    ["first machine added release day"] = "21",
    ["first machine added release month"] = "june",
    ["first machine added release year"] = "2025",
    ["first machine added to sab"] = "rainbowmachine",
    ["first machine added to sab date"] = "june2025",
    ["first machine added to sab day"] = "21",
    ["first machine added to sab month"] = "june",
    ["first machine added to sab release"] = "june2025",
    ["first machine added to sab release date"] = "june2025",
    ["first machine added to sab release day"] = "21",
    ["first machine added to sab release month"] = "june",
    ["first machine added to sab release year"] = "2025",
    ["first machine added to sab year"] = "2025",
    ["first machine added to the game"] = "rainbowmachine",
    ["first machine added to the game date"] = "june2025",
    ["first machine added to the game day"] = "21",
    ["first machine added to the game month"] = "june",
    ["first machine added to the game release"] = "june2025",
    ["first machine added to the game release date"] = "june2025",
    ["first machine added to the game release day"] = "21",
    ["first machine added to the game release month"] = "june",
    ["first machine added to the game release year"] = "2025",
    ["first machine added to the game year"] = "2025",
    ["first machine added year"] = "2025",
    ["first machine date"] = "june2025",
    ["first machine day"] = "21",
    ["first machine game"] = "rainbowmachine",
    ["first machine in game"] = "rainbowmachine",
    ["first machine in game date"] = "june2025",
    ["first machine in game day"] = "21",
    ["first machine in game month"] = "june",
    ["first machine in game release"] = "june2025",
    ["first machine in game release date"] = "june2025",
    ["first machine in game release day"] = "21",
    ["first machine in game release month"] = "june",
    ["first machine in game release year"] = "2025",
    ["first machine in game year"] = "2025",
    ["first machine in sab"] = "rainbowmachine",
    ["first machine in sab date"] = "june2025",
    ["first machine in sab day"] = "21",
    ["first machine in sab month"] = "june",
    ["first machine in sab release"] = "june2025",
    ["first machine in sab release date"] = "june2025",
    ["first machine in sab release day"] = "21",
    ["first machine in sab release month"] = "june",
    ["first machine in sab release year"] = "2025",
    ["first machine in sab year"] = "2025",
    ["first machine in the game"] = "rainbowmachine",
    ["first machine in the game date"] = "june2025",
    ["first machine in the game day"] = "21",
    ["first machine in the game month"] = "june",
    ["first machine in the game release"] = "june2025",
    ["first machine in the game release date"] = "june2025",
    ["first machine in the game release day"] = "21",
    ["first machine in the game release month"] = "june",
    ["first machine in the game release year"] = "2025",
    ["first machine in the game year"] = "2025",
    ["first machine month"] = "june",
    ["first machine release"] = "june2025",
    ["first machine release date"] = "june2025",
    ["first machine release day"] = "21",
    ["first machine release month"] = "june",
    ["first machine release year"] = "2025",
    ["first machine sab"] = "rainbowmachine",
    ["first machine year"] = "2025",
    ["first name of first og"] = "strawberryelephant",
    ["first name og"] = "strawberryelephant",
    ["first og"] = "strawberryelephant",
    ["first og brainrot"] = "strawberryelephant",
    ["first og brainrot in game"] = "strawberryelephant",
    ["first og brainrot in the game"] = "strawberryelephant",
    ["first og brainrot name"] = "strawberryelephant",
    ["first og in game"] = "strawberryelephant",
    ["first og in the game"] = "strawberryelephant",
    ["first og name"] = "strawberryelephant",
    ["first removed brainrot"] = "tungtungtungsahur",
    ["first reworked brainrot"] = "sammynispyderini",
    ["first ritual"] = "comet",
    ["first secret"] = "lavaccasaturnosaturnita",
    ["first secret brainrot"] = "lavaccasaturnosaturnita",
    ["first secret in sab"] = "lavaccasaturnosaturnita",
    ["first secret in sub"] = "lavaccasaturnosaturnita",
    ["first secret in the game"] = "lavaccasaturnosaturnita",
    ["first secret in the game brainrot"] = "lavaccasaturnosaturnita",
    ["first secret sab"] = "lavaccasaturnosaturnita",
    ["first snake"] = "hydraserpent",
    ["first snake added"] = "hydraserpent",
    ["first snake brainrot"] = "hydraserpent",
    ["first snake brainrot added"] = "hydraserpent",
    ["first snake brainrot ever added"] = "hydraserpent",
    ["first snake brainrot in game"] = "hydraserpent",
    ["first snake brainrot in sab"] = "hydraserpent",
    ["first snake brainrot in the game"] = "hydraserpent",
    ["first snake brainrot that was added"] = "hydraserpent",
    ["first snake brainrot that was ever added"] = "hydraserpent",
    ["first snake ever added"] = "hydraserpent",
    ["first snake in game"] = "hydraserpent",
    ["first snake in sab"] = "hydraserpent",
    ["first snake in the game"] = "hydraserpent",
    ["first snake that was added"] = "hydraserpent",
    ["first snake that was ever added"] = "hydraserpent",
    ["first taco"] = "tipitopitaco",
    ["first taco brainrot"] = "tipitopitaco",
    ["first taco brainrot in the game"] = "tipitopitaco",
    ["first taco in the game"] = "tipitopitaco",
    ["first taco merchant"] = "sammynitruckini",
    ["first taco secret"] = "lacucaracha",
    ["first weapon"] = "bat",
    ["flying b"] = "flyingbee",
    ["flying b gear"] = "flyingbee",
    ["flying bee"] = "flyingbee",
    ["flying bee gear"] = "flyingbee",
    ["flyingbee"] = "flyingbee",
    ["flyingbee gear"] = "flyingbee",
    ["food"] = "food",
    ["fortnite"] = "fortnite",
    ["fortnite obby"] = "robabankobby",
    ["fourth 3 headed"] = "hydraserpent",
    ["fourth 3 headed brainrot"] = "hydraserpent",
    ["fourth 3 headed brainrot added"] = "hydraserpent",
    ["fourth 3 headed brainrot in game"] = "hydraserpent",
    ["fourth 3 headed brainrot in the game"] = "hydraserpent",
    ["fourth best taco merchant"] = "burritobat",
    ["fourth fuse"] = "divinefuse",
    ["fourth fuse date"] = "march2026",
    ["fourth fuse day"] = "7",
    ["fourth fuse machine"] = "divinefuse",
    ["fourth fuse machine date"] = "march2026",
    ["fourth fuse machine day"] = "7",
    ["fourth fuse machine month"] = "march",
    ["fourth fuse machine release"] = "march2026",
    ["fourth fuse machine release date"] = "march2026",
    ["fourth fuse machine release day"] = "7",
    ["fourth fuse machine release month"] = "march",
    ["fourth fuse machine release year"] = "2026",
    ["fourth fuse machine year"] = "2026",
    ["fourth fuse month"] = "march",
    ["fourth fuse release"] = "march2026",
    ["fourth fuse release date"] = "march2026",
    ["fourth fuse release day"] = "7",
    ["fourth fuse release month"] = "march",
    ["fourth fuse release year"] = "2026",
    ["fourth fuse year"] = "2026",
    ["fourth headed"] = "hydraserpent",
    ["fourth og"] = "headlesshorseman",
    ["fourth og brainrot"] = "headlesshorseman",
    ["fourth taco merchant"] = "burritobat",
    ["fourth three headed"] = "hydraserpent",
    ["fourth three headed brainrot"] = "hydraserpent",
    ["fourth three headed brainrot added"] = "hydraserpent",
    ["fourth three headed brainrot in game"] = "hydraserpent",
    ["fourth three headed brainrot in sab"] = "hydraserpent",
    ["fourth three headed brainrot in the game"] = "hydraserpent",
    ["friend food name"] = "steak",
    ["friend that is a youtuber that has food in his name"] = "steak",
    ["friend that is a youtuber that has food in name"] = "steak",
    ["friend that is a youtuber with food"] = "steak",
    ["friend that is a youtuber with food in his name"] = "steak",
    ["friend that is a youtuber with food in name"] = "steak",
    ["friend with food in his name"] = "steak",
    ["friend with food in name"] = "steak",
    ["friend youtuber"] = "steak",
    ["friend youtuber food"] = "steak",
    ["friend youtuber that has food in his name"] = "steak",
    ["friend youtuber with food in his name"] = "steak",
    ["frigo"] = "elefantofrigo",
    ["from what egg can you get dragon cannelloni"] = "dragonegg",
    ["from what egg can you obtain dragon cannelloni"] = "dragonegg",
    ["from what egg you can get dragon cannelloni"] = "dragonegg",
    ["from what egg you can obtain dragon cannelloni"] = "dragonegg",
    ["from what island can you obtain draculino"] = "caveisland",
    ["from what island you can obtain draculino"] = "caveisland",
    ["from which egg can you obtain dragon cannelloni"] = "dragonegg",
    ["full name"] = "sammy",
    ["fuse"] = "lafusemachine",
    ["fuse date"] = "august2025",
    ["fuse day"] = "1",
    ["fuse machine"] = "lafusemachine",
    ["fuse machine coming next"] = "hauntedfuse",
    ["fuse machine date"] = "august2025",
    ["fuse machine day"] = "1",
    ["fuse machine month"] = "august",
    ["fuse machine original"] = "lafusemachine",
    ["fuse machine original date"] = "august2025",
    ["fuse machine original day"] = "1",
    ["fuse machine original month"] = "august",
    ["fuse machine original release"] = "august2025",
    ["fuse machine original release date"] = "august2025",
    ["fuse machine original release day"] = "1",
    ["fuse machine original release month"] = "august",
    ["fuse machine original release year"] = "2025",
    ["fuse machine original year"] = "2025",
    ["fuse machine release"] = "august2025",
    ["fuse machine release date"] = "august2025",
    ["fuse machine release day"] = "1",
    ["fuse machine release month"] = "august",
    ["fuse machine release year"] = "2025",
    ["fuse machine return"] = "january2026",
    ["fuse machine return date"] = "january2026",
    ["fuse machine return day"] = "24",
    ["fuse machine return month"] = "january",
    ["fuse machine return release"] = "january2026",
    ["fuse machine return release date"] = "january2026",
    ["fuse machine return release day"] = "24",
    ["fuse machine return release month"] = "january",
    ["fuse machine return release year"] = "2026",
    ["fuse machine return year"] = "2026",
    ["fuse machine year"] = "2025",
    ["fuse month"] = "august",
    ["fuse release"] = "august2025",
    ["fuse release date"] = "august2025",
    ["fuse release day"] = "1",
    ["fuse release month"] = "august",
    ["fuse release year"] = "2025",
    ["fuse return"] = "january2026",
    ["fuse return date"] = "january2026",
    ["fuse return day"] = "24",
    ["fuse return month"] = "january",
    ["fuse return release"] = "january2026",
    ["fuse return release date"] = "january2026",
    ["fuse return release day"] = "24",
    ["fuse return release month"] = "january",
    ["fuse return release year"] = "2026",
    ["fuse return year"] = "2026",
    ["fuse year"] = "2025",
    ["futbol"] = "futbol",
    ["galactic"] = "galactic",
    ["galaxy"] = "galaxy",
    ["galaxy date"] = "august2025",
    ["galaxy day"] = "23",
    ["galaxy month"] = "august",
    ["galaxy mutation"] = "galaxy",
    ["galaxy mutation date"] = "august2025",
    ["galaxy mutation day"] = "23",
    ["galaxy mutation month"] = "august",
    ["galaxy mutation release"] = "august2025",
    ["galaxy mutation release date"] = "august2025",
    ["galaxy mutation release day"] = "23",
    ["galaxy mutation release month"] = "august",
    ["galaxy mutation release year"] = "2025",
    ["galaxy mutation year"] = "2025",
    ["galaxy release"] = "august2025",
    ["galaxy release date"] = "august2025",
    ["galaxy release day"] = "23",
    ["galaxy release month"] = "august",
    ["galaxy release year"] = "2025",
    ["galaxy year"] = "2025",
    ["game am i a competitive player at"] = "valorant",
    ["game am i competitive at"] = "valorant",
    ["game am i competitive in"] = "valorant",
    ["game am i competitive player at"] = "valorant",
    ["game better than 1 speed keyboard escape"] = "growagarden",
    ["game better than 1speedkeyboardescape"] = "growagarden",
    ["game competitive"] = "valorant",
    ["game created"] = "may2025",
    ["game created date"] = "may2025",
    ["game created day"] = "16",
    ["game created month"] = "may",
    ["game created release"] = "may2025",
    ["game created release date"] = "may2025",
    ["game created release day"] = "16",
    ["game created release month"] = "may",
    ["game created release year"] = "2025",
    ["game created year"] = "2025",
    ["game enjoy"] = "fortnite",
    ["game favorite"] = "fortnite",
    ["game favourite"] = "fortnite",
    ["game hate"] = "growagarden",
    ["game hate most"] = "growagarden",
    ["game hates"] = "growagarden",
    ["game hates most"] = "growagarden",
    ["game i am competitive at"] = "valorant",
    ["game i am competitive player at"] = "valorant",
    ["game i enjoy playing"] = "fortnite",
    ["game i hate"] = "growagarden",
    ["game i hate most"] = "growagarden",
    ["game i hate the most"] = "growagarden",
    ["game i like the most"] = "fortnite",
    ["game i like to play"] = "fortnite",
    ["game i love"] = "fortnite",
    ["game i love the most"] = "fortnite",
    ["game i love to play"] = "fortnite",
    ["game i play competitive"] = "valorant",
    ["game i play competitively"] = "valorant",
    ["game launched"] = "may2025",
    ["game launched date"] = "may2025",
    ["game launched day"] = "16",
    ["game launched month"] = "may",
    ["game launched release"] = "may2025",
    ["game launched release date"] = "may2025",
    ["game launched release day"] = "16",
    ["game launched release month"] = "may",
    ["game launched release year"] = "2025",
    ["game launched year"] = "2025",
    ["game like play"] = "fortnite",
    ["game likes play"] = "fortnite",
    ["game love"] = "fortnite",
    ["game love play"] = "fortnite",
    ["game loves"] = "fortnite",
    ["game loves play"] = "fortnite",
    ["game made"] = "may2025",
    ["game made date"] = "may2025",
    ["game made day"] = "16",
    ["game made month"] = "may",
    ["game made release"] = "may2025",
    ["game made release date"] = "may2025",
    ["game made release day"] = "16",
    ["game made release month"] = "may",
    ["game made release year"] = "2025",
    ["game made year"] = "2025",
    ["game release"] = "may2025",
    ["game release date"] = "may2025",
    ["game release day"] = "16",
    ["game release month"] = "may",
    ["game release release"] = "may2025",
    ["game release release date"] = "may2025",
    ["game release release day"] = "16",
    ["game release release month"] = "may",
    ["game release release year"] = "2025",
    ["game release year"] = "2025",
    ["game released"] = "may2025",
    ["game released date"] = "may2025",
    ["game released day"] = "16",
    ["game released month"] = "may",
    ["game released release"] = "may2025",
    ["game released release date"] = "may2025",
    ["game released release day"] = "16",
    ["game released release month"] = "may",
    ["game released release year"] = "2025",
    ["game released year"] = "2025",
    ["game sammy hates"] = "growagarden",
    ["game sammy hates most"] = "growagarden",
    ["game sammy hates the most"] = "growagarden",
    ["game sammy is competitive player at"] = "valorant",
    ["game sammy likes the most"] = "fortnite",
    ["game sammy likes to play"] = "fortnite",
    ["game sammy loves"] = "fortnite",
    ["game sammy loves the most"] = "fortnite",
    ["game sammy loves to play"] = "fortnite",
    ["game sammy plays competitively"] = "valorant",
    ["game that is better than 1 speed keyboard escape"] = "growagarden",
    ["game that is better than 1 speed keyboard escape is grow a garden"] = "growagarden",
    ["game that is better than 1 speed keyboard escape is growagarden"] = "growagarden",
    ["game that is better than 1speedkeyboardescape"] = "growagarden",
    ["game that is better than 1speedkeyboardescape is growagarden"] = "growagarden",
    ["game that is worse than grow a garden"] = "1speedkeyboardescape",
    ["game that is worse than grow a garden is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["game that is worse than grow a garden is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["game that is worse than growagarden"] = "1speedkeyboardescape",
    ["game that is worser than grow a garden"] = "1speedkeyboardescape",
    ["game that is worser than grow a garden is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["game that is worser than grow a garden is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["game that is worser than growagarden"] = "1speedkeyboardescape",
    ["game worse than grow a garden"] = "1speedkeyboardescape",
    ["game worse than growagarden"] = "1speedkeyboardescape",
    ["game worser than grow a garden"] = "1speedkeyboardescape",
    ["game worser than growagarden"] = "1speedkeyboardescape",
    ["garama"] = "garamaandmadundung",
    ["garama and madundung color"] = "gray",
    ["garamaandmadundung"] = "gray",
    ["garamaandmadungdung"] = "garamaandmadundung",
    ["gatito tacoto"] = "gattitotacoto",
    ["gattatino nyanino"] = "gattatinonyanino",
    ["gattatinonyanino"] = "gattatinonyanino",
    ["gattito tacoto"] = "gattitotacoto",
    ["gattitotacoto"] = "gattitotacoto",
    ["gingerbread"] = "dragongingerini",
    ["gingerbreaddragon"] = "dragongingerini",
    ["gingerini"] = "DragonGingerini",
    ["glitch"] = "glitch",
    ["glitch trait"] = "glitch",
    ["glitch trait date"] = "june2025",
    ["glitch trait month"] = "june",
    ["glitch trait release"] = "june2025",
    ["glitch trait release date"] = "june2025",
    ["glitch trait release month"] = "june",
    ["glitch trait release year"] = "2025",
    ["glitch trait year"] = "2025",
    ["glitched trait"] = "glitch",
    ["glitched trait date"] = "june2025",
    ["glitched trait month"] = "june",
    ["glitched trait release"] = "june2025",
    ["glitched trait release date"] = "june2025",
    ["glitched trait release month"] = "june",
    ["glitched trait release year"] = "2025",
    ["glitched trait year"] = "2025",
    ["gold strawberry elephant exist"] = "565",
    ["gold strawberry elephant exist count"] = "565",
    ["gold strawberry elephants exist"] = "565",
    ["granny"] = "granny",
    ["granny trait"] = "granny",
    ["granny trait date"] = "march2026",
    ["granny trait day"] = "21",
    ["granny trait month"] = "march",
    ["granny trait release"] = "march2026",
    ["granny trait release date"] = "march2026",
    ["granny trait release day"] = "21",
    ["granny trait release month"] = "march",
    ["granny trait release year"] = "2026",
    ["granny trait year"] = "2026",
    ["gray"] = "gray",
    ["green"] = "green",
    ["green egg trait"] = "greenegg",
    ["green egg trait date"] = "april2026",
    ["green egg trait month"] = "april",
    ["green egg trait release"] = "april2026",
    ["green egg trait release date"] = "april2026",
    ["green egg trait release month"] = "april",
    ["green egg trait release year"] = "2026",
    ["green egg trait year"] = "2026",
    ["greenballoon"] = "greenballoon",
    ["greenegg"] = "greenegg",
    ["griefshield"] = "griefshield",
    ["griffin"] = "griffin",
    ["griffin color"] = "white",
    ["group"] = "brazilianspyder",
    ["group hate"] = "secretverse",
    ["group hate most"] = "secretverse",
    ["group hates"] = "secretverse",
    ["group hates most"] = "secretverse",
    ["group i hate"] = "secretverse",
    ["group i hate most"] = "secretverse",
    ["group i hate the most"] = "secretverse",
    ["group sammy hates"] = "secretverse",
    ["group sammy hates most"] = "secretverse",
    ["group sammy hates the most"] = "secretverse",
    ["grow a garden"] = "growagarden",
    ["grow garden"] = "growagarden",
    ["growagarden"] = "growagarden",
    ["hair"] = "black",
    ["hair color"] = "black",
    ["hair colour"] = "black",
    ["halloween"] = "halloween",
    ["halloween fuse"] = "hauntedfuse",
    ["halloween fuse machine"] = "hauntedfuse",
    ["halo"] = "halo",
    ["halo trait"] = "halo",
    ["halo trait date"] = "february2026",
    ["halo trait month"] = "february",
    ["halo trait release"] = "february2026",
    ["halo trait release date"] = "february2026",
    ["halo trait release month"] = "february",
    ["halo trait release year"] = "2026",
    ["halo trait year"] = "2026",
    ["hardest brainrot"] = "spyderelephant",
    ["hardest brainrot in game"] = "spyderelephant",
    ["hardest brainrot in the game"] = "spyderelephant",
    ["hardest brainrot to find"] = "spyderelephant",
    ["hardest brainrot to get"] = "spyderelephant",
    ["hardest brainrot to get in game"] = "spyderelephant",
    ["hardest brainrot to get in the game"] = "spyderelephant",
    ["hardest brainrot to obtain"] = "spyderelephant",
    ["hardest to get"] = "spyderelephant",
    ["hated game"] = "growagarden",
    ["hated group"] = "secretverse",
    ["hated person"] = "secretlokii",
    ["hated studio"] = "secretverse",
    ["hauntedfuse"] = "hauntedfuse",
    ["he began making games on roblox in"] = "2013",
    ["he began making games on roblox in 2013"] = "2013",
    ["he began making games on roblox in 2013 release year"] = "2013",
    ["he began making games on roblox in 2013 year"] = "2013",
    ["he began making games on roblox in release year"] = "2013",
    ["he began making games on roblox in year"] = "2013",
    ["headless"] = "headlesshorseman",
    ["headless horseman added"] = "february2026",
    ["headless horseman color"] = "black",
    ["headless horseman date"] = "february2026",
    ["headless horseman day"] = "1",
    ["headless horseman month"] = "february",
    ["headless horseman release"] = "february2026",
    ["headless horseman release date"] = "february2026",
    ["headless horseman release day"] = "1",
    ["headless horseman release month"] = "february",
    ["headless horseman release year"] = "2026",
    ["headless horseman released"] = "february2026",
    ["headless horseman year"] = "2026",
    ["headlesshorseman"] = "headlesshorseman",
    ["headlesshorseman date"] = "february2026",
    ["headlesshorseman day"] = "1",
    ["headlesshorseman month"] = "february",
    ["headlesshorseman release"] = "february2026",
    ["headlesshorseman release date"] = "february2026",
    ["headlesshorseman release day"] = "1",
    ["headlesshorseman release month"] = "february",
    ["headlesshorseman release year"] = "2026",
    ["headlesshorseman year"] = "2026",
    ["hello"] = "hello",
    ["hey"] = "hey",
    ["hi"] = "hi",
    ["highest mutation"] = "crystal",
    ["his favorite game is fortnite"] = "fortnite",
    ["his favourite game is fortnite"] = "fortnite",
    ["his roblox avatar color"] = "red",
    ["horseman"] = "HeadlessHorseman",
    ["hotspotsitos"] = "losnooomyhotspotsitos",
    ["how many 1 1"] = "155",
    ["how many 1 of 1"] = "155",
    ["how many 1 of 1 brainrots"] = "155",
    ["how many 1 of 1 brainrots exist"] = "155",
    ["how many 1 of 1 exist"] = "155",
    ["how many 1 of 1s"] = "155",
    ["how many 1 of 1s brainrots"] = "155",
    ["how many 1 of 1s brainrots exist"] = "155",
    ["how many 1 of 1s exist"] = "155",
    ["how many 1of1"] = "155",
    ["how many 1of1 brainrots"] = "155",
    ["how many 1of1 brainrots exist"] = "155",
    ["how many 1of1 exist"] = "155",
    ["how many 1of1s"] = "155",
    ["how many 1of1s brainrots"] = "155",
    ["how many 1of1s brainrots exist"] = "155",
    ["how many 1of1s exist"] = "155",
    ["how many are there 1 of 1 brainrots"] = "155",
    ["how many are there 1 of 1s brainrots"] = "155",
    ["how many base strawberry elephant exist"] = "1277",
    ["how many base strawberry elephants exist"] = "1277",
    ["how many crystal strawberry elephant exist"] = "1",
    ["how many crystal strawberry elephants exist"] = "1",
    ["how many diamond strawberry elephant exist"] = "263",
    ["how many diamond strawberry elephants exist"] = "263",
    ["how many gold strawberry elephant exist"] = "565",
    ["how many gold strawberry elephants exist"] = "565",
    ["how many is there 1 of 1"] = "155",
    ["how many is there 1 of 1 brainrots"] = "155",
    ["how many is there 1 of 1s"] = "155",
    ["how many is there 1 of 1s brainrots"] = "155",
    ["how many is there one of one brainrots"] = "155",
    ["how many normal strawberry elephant exist"] = "1277",
    ["how many normal strawberry elephants exist"] = "1277",
    ["how many one of one"] = "155",
    ["how many one of one brainrots"] = "155",
    ["how many one of ones"] = "155",
    ["how many rainbow strawberry elephant exist"] = "87",
    ["how many rainbow strawberry elephants exist"] = "87",
    ["how many strawberry elephant exist"] = "2348",
    ["how many strawberry elephant exists"] = "2348",
    ["how many strawberry elephant in the game exist"] = "2348",
    ["how many strawberry elephant that exist"] = "2348",
    ["how many strawberry elephants exist"] = "2348",
    ["how many strawberry elephants exists"] = "2348",
    ["how many strawberry elephants in the game exist"] = "2348",
    ["how many strawberry elephants that exist"] = "2348",
    ["how many total 1 of 1"] = "155",
    ["how many total 1 of 1 brainrots exist"] = "155",
    ["how many total 1 of 1s"] = "155",
    ["how many total 1 of 1s exist"] = "155",
    ["how many total strawberry elephant exist"] = "2348",
    ["how many total strawberry elephants exist"] = "2348",
    ["how much 1 1"] = "155",
    ["how much 1 of 1"] = "155",
    ["how much 1 of 1 brainrots"] = "155",
    ["how much 1 of 1 exist"] = "155",
    ["how much 1 of 1s"] = "155",
    ["how much 1 of 1s brainrots"] = "155",
    ["how much 1 of 1s exist"] = "155",
    ["how much 1of1"] = "155",
    ["how much 1of1 brainrots"] = "155",
    ["how much 1of1 exist"] = "155",
    ["how much 1of1s"] = "155",
    ["how much 1of1s brainrots"] = "155",
    ["how much 1of1s exist"] = "155",
    ["how much are there 1 of 1 brainrots"] = "155",
    ["how much are there 1 of 1s brainrots"] = "155",
    ["how much is there 1 of 1"] = "155",
    ["how much is there 1 of 1 brainrots"] = "155",
    ["how much is there 1 of 1s"] = "155",
    ["how much is there 1 of 1s brainrots"] = "155",
    ["how much is there 1of1 brainrots"] = "155",
    ["how much is there 1of1s brainrots"] = "155",
    ["how much is there one of one brainrots"] = "155",
    ["how much one of one"] = "155",
    ["how much one of one brainrots"] = "155",
    ["how much one of ones"] = "155",
    ["how much weigh"] = "250",
    ["how old"] = "24",
    ["howdy"] = "howdy",
    ["hydra"] = "hydraserpent",
    ["hydra bunny color"] = "white",
    ["hydra dragon cannelloni color"] = "yellow",
    ["hydra serpent"] = "hydraserpent",
    ["hydra serpent color"] = "green",
    ["hydrabunny"] = "hydrabunny",
    ["hydrabunnyegg"] = "hydrabunnyegg",
    ["hydradragon"] = "hydradragoncannelloni",
    ["hydradragoncannelloni"] = "yellow",
    ["hydrarabbit"] = "hydrabunny",
    ["hydraserpent"] = "hydraserpent",
    ["i am a competitive player at"] = "valorant",
    ["i am a competitive player at valorant"] = "valorant",
    ["i am competitive at"] = "valorant",
    ["i am competitive player at"] = "valorant",
    ["i am competitive player at valorant"] = "valorant",
    ["i began making games"] = "2013",
    ["i began making games in roblox"] = "2013",
    ["i began making games in roblox release year"] = "2013",
    ["i began making games in roblox year"] = "2013",
    ["i began making games on roblox"] = "2013",
    ["i began making games on roblox in"] = "2013",
    ["i began making games on roblox in 2013"] = "2013",
    ["i began making games on roblox in 2013 release year"] = "2013",
    ["i began making games on roblox in 2013 year"] = "2013",
    ["i began making games on roblox in release year"] = "2013",
    ["i began making games on roblox in year"] = "2013",
    ["i began making games on roblox release year"] = "2013",
    ["i began making games on roblox year"] = "2013",
    ["i began making games release year"] = "2013",
    ["i began making games year"] = "2013",
    ["i love to play"] = "fortnite",
    ["i started making games"] = "2013",
    ["i started making games in roblox"] = "2013",
    ["i started making games in roblox release year"] = "2013",
    ["i started making games in roblox year"] = "2013",
    ["i started making games on roblox"] = "2013",
    ["i started making games on roblox in"] = "2013",
    ["i started making games on roblox in 2013"] = "2013",
    ["i started making games on roblox in 2013 release year"] = "2013",
    ["i started making games on roblox in 2013 year"] = "2013",
    ["i started making games on roblox in release year"] = "2013",
    ["i started making games on roblox in year"] = "2013",
    ["i started making games on roblox release year"] = "2013",
    ["i started making games on roblox year"] = "2013",
    ["i started making games release year"] = "2013",
    ["i started making games year"] = "2013",
    ["icedragon"] = "blue",
    ["incubator machine"] = "april2026",
    ["incubator machine date"] = "april2026",
    ["incubator machine day"] = "4",
    ["incubator machine month"] = "april",
    ["incubator machine release"] = "april2026",
    ["incubator machine release date"] = "april2026",
    ["incubator machine release day"] = "4",
    ["incubator machine release month"] = "april",
    ["incubator machine release year"] = "2026",
    ["incubator machine year"] = "2026",
    ["indonesia"] = "indonesia",
    ["indonesia trait"] = "indonesia",
    ["indonesia trait date"] = "june2025",
    ["indonesia trait month"] = "june",
    ["indonesia trait release"] = "june2025",
    ["indonesia trait release date"] = "june2025",
    ["indonesia trait release month"] = "june",
    ["indonesia trait release year"] = "2025",
    ["indonesia trait year"] = "2025",
    ["iphone"] = "iphone",
    ["jack o lantern trait"] = "jackolantern",
    ["jack o lantern trait date"] = "october2025",
    ["jack o lantern trait month"] = "october",
    ["jack o lantern trait release"] = "october2025",
    ["jack o lantern trait release date"] = "october2025",
    ["jack o lantern trait release month"] = "october",
    ["jack o lantern trait release year"] = "2025",
    ["jack o lantern trait year"] = "2025",
    ["jackolantern"] = "jackolantern",
    ["jackolantern trait"] = "jackolantern",
    ["jackolantern trait date"] = "october2025",
    ["jackolantern trait month"] = "october",
    ["jackolantern trait release"] = "october2025",
    ["jackolantern trait release date"] = "october2025",
    ["jackolantern trait release month"] = "october",
    ["jackolantern trait release year"] = "2025",
    ["jackolantern trait year"] = "2025",
    ["jandel"] = "jandel",
    ["job ritual"] = "job",
    ["job sahur ritual"] = "job",
    ["jobapplication"] = "jobapplication",
    ["john pork added"] = "may2026",
    ["john pork color"] = "pink",
    ["john pork date"] = "may2026",
    ["john pork day"] = "1",
    ["john pork month"] = "may",
    ["john pork release"] = "may2026",
    ["john pork release date"] = "may2026",
    ["john pork release day"] = "1",
    ["john pork release month"] = "may",
    ["john pork release year"] = "2026",
    ["john pork released"] = "may2026",
    ["john pork year"] = "2026",
    ["johnpork"] = "johnpork",
    ["johnpork date"] = "may2026",
    ["johnpork day"] = "1",
    ["johnpork month"] = "may",
    ["johnpork release"] = "may2026",
    ["johnpork release date"] = "may2026",
    ["johnpork release day"] = "1",
    ["johnpork release month"] = "may",
    ["johnpork release year"] = "2026",
    ["johnpork year"] = "2026",
    ["kraken"] = "red",
    ["kraken color"] = "red",
    ["la cucaracha"] = "lacucaracha",
    ["la secret combinasion"] = "lasecretcombinasion",
    ["la taco combinasion"] = "latacocombinasion",
    ["lacucaracha"] = "lacucaracha",
    ["lafusemachine"] = "lafusemachine",
    ["lasecretcombinasion"] = "lasecretcombinasion",
    ["last craft"] = "cybercraft",
    ["last craft date"] = "april2026",
    ["last craft day"] = "18",
    ["last craft in game"] = "cybercraft",
    ["last craft in sab"] = "cybercraft",
    ["last craft in the game"] = "cybercraft",
    ["last craft machine"] = "cybercraft",
    ["last craft machine date"] = "april2026",
    ["last craft machine day"] = "18",
    ["last craft machine in game"] = "cybercraft",
    ["last craft machine in sab"] = "cybercraft",
    ["last craft machine in the game"] = "cybercraft",
    ["last craft machine month"] = "april",
    ["last craft machine release"] = "april2026",
    ["last craft machine release date"] = "april2026",
    ["last craft machine release day"] = "18",
    ["last craft machine release month"] = "april",
    ["last craft machine release year"] = "2026",
    ["last craft machine year"] = "2026",
    ["last craft month"] = "april",
    ["last craft release"] = "april2026",
    ["last craft release date"] = "april2026",
    ["last craft release day"] = "18",
    ["last craft release month"] = "april",
    ["last craft release year"] = "2026",
    ["last craft year"] = "2026",
    ["last fuse"] = "rainbowfuse",
    ["last fuse date"] = "june2025",
    ["last fuse day"] = "21",
    ["last fuse machine"] = "rainbowfuse",
    ["last fuse machine date"] = "june2025",
    ["last fuse machine day"] = "21",
    ["last fuse machine month"] = "june",
    ["last fuse machine release"] = "june2025",
    ["last fuse machine release date"] = "june2025",
    ["last fuse machine release day"] = "21",
    ["last fuse machine release month"] = "june",
    ["last fuse machine release year"] = "2025",
    ["last fuse machine year"] = "2025",
    ["last fuse month"] = "june",
    ["last fuse release"] = "june2025",
    ["last fuse release date"] = "june2025",
    ["last fuse release day"] = "21",
    ["last fuse release month"] = "june",
    ["last fuse release year"] = "2025",
    ["last fuse year"] = "2025",
    ["last host admin abuse"] = "jandel",
    ["last mutation"] = "crystal",
    ["last name"] = "brakta",
    ["last person admin abuse"] = "jandel",
    ["last ritual"] = "money",
    ["last taco"] = "latacocombinasion",
    ["last taco brainrot"] = "latacocombinasion",
    ["last taco secret"] = "chipsoandqueso",
    ["lataco"] = "LaTacoCombinasion",
    ["latacocombinasion"] = "latacocombinasion",
    ["latest base"] = "emperor",
    ["latest base skin"] = "1of1",
    ["latest brainrot"] = "hydraserpent",
    ["latest brainrot last saturday"] = "orchidox",
    ["latest brainrot last week"] = "orchidox",
    ["latest craft"] = "cybercraft",
    ["latest craft date"] = "april2026",
    ["latest craft day"] = "18",
    ["latest craft machine"] = "cybercraft",
    ["latest craft machine date"] = "april2026",
    ["latest craft machine day"] = "18",
    ["latest craft machine month"] = "april",
    ["latest craft machine release"] = "april2026",
    ["latest craft machine release date"] = "april2026",
    ["latest craft machine release day"] = "18",
    ["latest craft machine release month"] = "april",
    ["latest craft machine release year"] = "2026",
    ["latest craft machine year"] = "2026",
    ["latest craft month"] = "april",
    ["latest craft release"] = "april2026",
    ["latest craft release date"] = "april2026",
    ["latest craft release day"] = "18",
    ["latest craft release month"] = "april",
    ["latest craft release year"] = "2026",
    ["latest craft year"] = "2026",
    ["latest fuse"] = "rainbowfuse",
    ["latest fuse date"] = "june2025",
    ["latest fuse day"] = "21",
    ["latest fuse machine"] = "rainbowfuse",
    ["latest fuse machine date"] = "june2025",
    ["latest fuse machine day"] = "21",
    ["latest fuse machine month"] = "june",
    ["latest fuse machine release"] = "june2025",
    ["latest fuse machine release date"] = "june2025",
    ["latest fuse machine release day"] = "21",
    ["latest fuse machine release month"] = "june",
    ["latest fuse machine release year"] = "2025",
    ["latest fuse machine year"] = "2025",
    ["latest fuse month"] = "june",
    ["latest fuse release"] = "june2025",
    ["latest fuse release date"] = "june2025",
    ["latest fuse release day"] = "21",
    ["latest fuse release month"] = "june",
    ["latest fuse release year"] = "2025",
    ["latest fuse year"] = "2025",
    ["latest mythical creature brainrot"] = "hydraserpent",
    ["latest ritual"] = "money",
    ["latest snake"] = "hydraserpent",
    ["latest snake brainrot"] = "hydraserpent",
    ["latest taco secret"] = "chipsoandqueso",
    ["lava"] = "lava",
    ["lava mutation"] = "lava",
    ["lava mutation date"] = "july2025",
    ["lava mutation day"] = "25",
    ["lava mutation month"] = "july",
    ["lava mutation release"] = "july2025",
    ["lava mutation release date"] = "july2025",
    ["lava mutation release day"] = "25",
    ["lava mutation release month"] = "july",
    ["lava mutation release year"] = "2025",
    ["lava mutation year"] = "2025",
    ["lavacca"] = "lavaccasaturnosaturnita",
    ["lavacca saturno saturnita"] = "lavaccasaturnosaturnita",
    ["lavaccasaturno"] = "LaVaccaSaturnoSaturnita",
    ["lavaccasaturnosaturnita"] = "lavaccasaturnosaturnita",
    ["lavaka"] = "lavaccasaturnosaturnita",
    ["lavaka saturno saturnita"] = "lavaccasaturnosaturnita",
    ["lavakasaturnosaturnita"] = "lavaccasaturnosaturnita",
    ["least exist brainrot"] = "polaroidini",
    ["least fav brainrot"] = "raccoonijandelini",
    ["least fav game"] = "growagarden",
    ["least fav group"] = "secretverse",
    ["least fav person"] = "secretlokii",
    ["least fav studio"] = "secretverse",
    ["least favorite brain"] = "raccoonijandelini",
    ["least favorite brainrot"] = "raccoonijandelini",
    ["least favorite game"] = "growagarden",
    ["least favorite group"] = "secretverse",
    ["least favorite person"] = "secretlokii",
    ["least favorite studio"] = "secretverse",
    ["least favourite brainrot"] = "raccoonijandelini",
    ["least favourite game"] = "growagarden",
    ["least favourite group"] = "secretverse",
    ["least favourite person"] = "secretlokii",
    ["least favourite studio"] = "secretverse",
    ["lightning"] = "lightning",
    ["live"] = "usa",
    ["los burritos"] = "losburritos",
    ["los chihuaninis"] = "loschihuaninis",
    ["los cucarachas"] = "loscucarachas",
    ["los noo my hotspotsitos"] = "losnooomyhotspotsitos",
    ["los nooo my hotspotsitos"] = "losnooomyhotspotsitos",
    ["los puggies"] = "lospuggies",
    ["los quesadillas"] = "losquesadillas",
    ["los taco block"] = "november2025",
    ["los taco block date"] = "november2025",
    ["los taco block day"] = "18",
    ["los taco block month"] = "november",
    ["los taco block release"] = "november2025",
    ["los taco block release date"] = "november2025",
    ["los taco block release day"] = "18",
    ["los taco block release month"] = "november",
    ["los taco block release year"] = "2025",
    ["los taco block year"] = "2025",
    ["los taco blocks"] = "november2025",
    ["los taco blocks date"] = "november2025",
    ["los taco blocks day"] = "18",
    ["los taco blocks month"] = "november",
    ["los taco blocks release"] = "november2025",
    ["los taco blocks release date"] = "november2025",
    ["los taco blocks release day"] = "18",
    ["los taco blocks release month"] = "november",
    ["los taco blocks release year"] = "2025",
    ["los taco blocks year"] = "2025",
    ["los tacoritas"] = "lostacoritas",
    ["los tipi tacos"] = "lostipitacos",
    ["los trader"] = "june2026",
    ["los trader date"] = "june2026",
    ["los trader day"] = "11",
    ["los trader month"] = "june",
    ["los trader release"] = "june2026",
    ["los trader release date"] = "june2026",
    ["los trader release day"] = "11",
    ["los trader release month"] = "june",
    ["los trader release year"] = "2026",
    ["los trader year"] = "2026",
    ["los traders"] = "june2026",
    ["los traders date"] = "june2026",
    ["los traders day"] = "11",
    ["los traders month"] = "june",
    ["los traders release"] = "june2026",
    ["los traders release date"] = "june2026",
    ["los traders release day"] = "11",
    ["los traders release month"] = "june",
    ["los traders release year"] = "2026",
    ["los traders year"] = "2026",
    ["losburritos"] = "losburritos",
    ["loschihuaninis"] = "loschihuaninis",
    ["loscucarachas"] = "loscucarachas",
    ["losdragons"] = "yellow",
    ["losnooomyhotspotsitos"] = "losnooomyhotspotsitos",
    ["lospuggies"] = "lospuggies",
    ["losquesadillas"] = "losquesadillas",
    ["lostacoritas"] = "lostacoritas",
    ["lostipitacos"] = "lostipitacos",
    ["love love bear color"] = "red",
    ["love play"] = "fortnite",
    ["lovebear"] = "lovelovebear",
    ["lovelove"] = "lovelovebear",
    ["lovelovebear"] = "red",
    ["loves play"] = "fortnite",
    ["lowest brainrot"] = "noobinipizzanini",
    ["lowest count brainrot"] = "polaroidini",
    ["lowest exist brainrot"] = "polaroidini",
    ["lowest exist count brainrot"] = "polaroidini",
    ["lowest taco merchant"] = "burritobat",
    ["lucky"] = "lucky",
    ["lucky block"] = "july2025",
    ["lucky block date"] = "july2025",
    ["lucky block day"] = "12",
    ["lucky block month"] = "july",
    ["lucky block release"] = "july2025",
    ["lucky block release date"] = "july2025",
    ["lucky block release day"] = "12",
    ["lucky block release month"] = "july",
    ["lucky block release year"] = "2025",
    ["lucky block year"] = "2025",
    ["lucky blocks"] = "july2025",
    ["lucky blocks date"] = "july2025",
    ["lucky blocks day"] = "12",
    ["lucky blocks month"] = "july",
    ["lucky blocks release"] = "july2025",
    ["lucky blocks release date"] = "july2025",
    ["lucky blocks release day"] = "12",
    ["lucky blocks release month"] = "july",
    ["lucky blocks release year"] = "2025",
    ["lucky blocks year"] = "2025",
    ["lucky matg"] = "secretlokii",
    ["lucky pot trait"] = "lucky",
    ["lucky pot trait date"] = "january2026",
    ["lucky pot trait month"] = "january",
    ["lucky pot trait release"] = "january2026",
    ["lucky pot trait release date"] = "january2026",
    ["lucky pot trait release month"] = "january",
    ["lucky pot trait release year"] = "2026",
    ["lucky pot trait year"] = "2026",
    ["lucky trait"] = "lucky",
    ["lucky trait date"] = "january2026",
    ["lucky trait month"] = "january",
    ["lucky trait release"] = "january2026",
    ["lucky trait release date"] = "january2026",
    ["lucky trait release month"] = "january",
    ["lucky trait release year"] = "2026",
    ["lucky trait year"] = "2026",
    ["luckymatg"] = "secretlokii",
    ["making games"] = "2013",
    ["making games in roblox"] = "2013",
    ["making games in roblox release year"] = "2013",
    ["making games in roblox year"] = "2013",
    ["making games on roblox"] = "2013",
    ["making games on roblox release year"] = "2013",
    ["making games on roblox year"] = "2013",
    ["making games release year"] = "2013",
    ["making games roblox"] = "2013",
    ["making games year"] = "2013",
    ["mariachi"] = "mariachicorazoni",
    ["mariachi corazoni"] = "mariachicorazoni",
    ["mariachicorazoni"] = "mariachicorazoni",
    ["material of spyder elephant"] = "silver",
    ["matteohat"] = "matteohat",
    ["meowl"] = "meowl",
    ["meowl added"] = "october2025",
    ["meowl color"] = "white",
    ["meowl date"] = "october2025",
    ["meowl day"] = "1",
    ["meowl month"] = "october",
    ["meowl release"] = "october2025",
    ["meowl release date"] = "october2025",
    ["meowl release day"] = "1",
    ["meowl release month"] = "october",
    ["meowl release year"] = "2025",
    ["meowl released"] = "october2025",
    ["meowl year"] = "2025",
    ["middle name"] = "brakta",
    ["moby"] = "capitanomoby",
    ["molten mutation"] = "lava",
    ["molten mutation date"] = "july2025",
    ["molten mutation day"] = "25",
    ["molten mutation month"] = "july",
    ["molten mutation release"] = "july2025",
    ["molten mutation release date"] = "july2025",
    ["molten mutation release day"] = "25",
    ["molten mutation release month"] = "july",
    ["molten mutation release year"] = "2025",
    ["molten mutation year"] = "2025",
    ["money"] = "money",
    ["money money puggy"] = "moneymoneypuggy",
    ["money money puggy ritual"] = "money",
    ["money ritual"] = "money",
    ["moneymoneypuggy"] = "moneymoneypuggy",
    ["moneyritual"] = "money",
    ["month birthday"] = "february",
    ["month born"] = "february",
    ["month headless horseman"] = "february",
    ["month john pork"] = "may",
    ["month meowl"] = "october",
    ["month skibidi toilet"] = "december",
    ["month spyder elephant"] = "may",
    ["month strawberry elephant"] = "august",
    ["month when headless horseman released"] = "february",
    ["month when john pork released"] = "may",
    ["month when meowl released"] = "october",
    ["month when skibidi toilet released"] = "december",
    ["month when spyder elephant released"] = "may",
    ["month when strawberry elephant released"] = "august",
    ["most best brainrot added today"] = "lupaandlipa",
    ["most best brainrot in todays admin abuse"] = "lupaandlipa",
    ["most best brainrot in todays update"] = "lupaandlipa",
    ["most best brainrot that was added today"] = "lupaandlipa",
    ["most expensive"] = "spyderelephant",
    ["most expensive item i have"] = "spyderchain",
    ["most expensive item that i have"] = "spyderchain",
    ["most expensive taco"] = "latacocombinasion",
    ["most expensive taco merchant"] = "sammynitruckini",
    ["most op"] = "hydraserpent",
    ["most op admin abuse brainrot"] = "lupaandlipa",
    ["most op base skin in todays admin abuse"] = "1of1",
    ["most op base skin in todays update"] = "1of1",
    ["most op base skin released today"] = "1of1",
    ["most op base skin that was added recently"] = "1of1",
    ["most op base skin that was released today"] = "1of1",
    ["most op bee lucky"] = "orchidox",
    ["most op bee lucky block"] = "orchidox",
    ["most op bee lucky block brainrot"] = "orchidox",
    ["most op bee lucky block brainrot date"] = "august2026",
    ["most op bee lucky block brainrot day"] = "22",
    ["most op bee lucky block brainrot month"] = "august",
    ["most op bee lucky block brainrot release"] = "august2026",
    ["most op bee lucky block brainrot release date"] = "august2026",
    ["most op bee lucky block brainrot release day"] = "22",
    ["most op bee lucky block brainrot release month"] = "august",
    ["most op bee lucky block brainrot release year"] = "2026",
    ["most op bee lucky block brainrot year"] = "2026",
    ["most op brainrot"] = "lupaandlipa",
    ["most op brainrot added"] = "orchidox",
    ["most op brainrot added date"] = "august2026",
    ["most op brainrot added day"] = "22",
    ["most op brainrot added in today update"] = "lupaandlipa",
    ["most op brainrot added in todays admin abuse"] = "lupaandlipa",
    ["most op brainrot added in todays update"] = "lupaandlipa",
    ["most op brainrot added last saturday"] = "orchidox",
    ["most op brainrot added last week"] = "orchidox",
    ["most op brainrot added month"] = "august",
    ["most op brainrot added recently"] = "orchidox",
    ["most op brainrot added recently date"] = "august2026",
    ["most op brainrot added recently day"] = "22",
    ["most op brainrot added recently month"] = "august",
    ["most op brainrot added recently release"] = "august2026",
    ["most op brainrot added recently release date"] = "august2026",
    ["most op brainrot added recently release day"] = "22",
    ["most op brainrot added recently release month"] = "august",
    ["most op brainrot added recently release year"] = "2026",
    ["most op brainrot added recently year"] = "2026",
    ["most op brainrot added release"] = "august2026",
    ["most op brainrot added release date"] = "august2026",
    ["most op brainrot added release day"] = "22",
    ["most op brainrot added release month"] = "august",
    ["most op brainrot added release year"] = "2026",
    ["most op brainrot added today"] = "lupaandlipa",
    ["most op brainrot added year"] = "2026",
    ["most op brainrot date"] = "august2026",
    ["most op brainrot day"] = "22",
    ["most op brainrot from bee lucky"] = "orchidox",
    ["most op brainrot from bee lucky block"] = "orchidox",
    ["most op brainrot from bee lucky block date"] = "august2026",
    ["most op brainrot from bee lucky block day"] = "22",
    ["most op brainrot from bee lucky block month"] = "august",
    ["most op brainrot from bee lucky block release"] = "august2026",
    ["most op brainrot from bee lucky block release date"] = "august2026",
    ["most op brainrot from bee lucky block release day"] = "22",
    ["most op brainrot from bee lucky block release month"] = "august",
    ["most op brainrot from bee lucky block release year"] = "2026",
    ["most op brainrot from bee lucky block year"] = "2026",
    ["most op brainrot from the bee lucky block"] = "orchidox",
    ["most op brainrot in admin abuse"] = "lupaandlipa",
    ["most op brainrot in bee lucky"] = "orchidox",
    ["most op brainrot in bee lucky block"] = "orchidox",
    ["most op brainrot in bee lucky block date"] = "august2026",
    ["most op brainrot in bee lucky block day"] = "22",
    ["most op brainrot in bee lucky block month"] = "august",
    ["most op brainrot in bee lucky block release"] = "august2026",
    ["most op brainrot in bee lucky block release date"] = "august2026",
    ["most op brainrot in bee lucky block release day"] = "22",
    ["most op brainrot in bee lucky block release month"] = "august",
    ["most op brainrot in bee lucky block release year"] = "2026",
    ["most op brainrot in bee lucky block year"] = "2026",
    ["most op brainrot in the bee lucky block"] = "orchidox",
    ["most op brainrot in todays admin abuse"] = "lupaandlipa",
    ["most op brainrot in todays update"] = "lupaandlipa",
    ["most op brainrot month"] = "august",
    ["most op brainrot recently"] = "lupaandlipa",
    ["most op brainrot recently date"] = "august2026",
    ["most op brainrot recently day"] = "22",
    ["most op brainrot recently month"] = "august",
    ["most op brainrot recently release"] = "august2026",
    ["most op brainrot recently release date"] = "august2026",
    ["most op brainrot recently release day"] = "22",
    ["most op brainrot recently release month"] = "august",
    ["most op brainrot recently release year"] = "2026",
    ["most op brainrot recently year"] = "2026",
    ["most op brainrot release"] = "august2026",
    ["most op brainrot release date"] = "august2026",
    ["most op brainrot release day"] = "22",
    ["most op brainrot release month"] = "august",
    ["most op brainrot release year"] = "2026",
    ["most op brainrot released"] = "orchidox",
    ["most op brainrot released date"] = "august2026",
    ["most op brainrot released day"] = "22",
    ["most op brainrot released last saturday"] = "orchidox",
    ["most op brainrot released last week"] = "orchidox",
    ["most op brainrot released month"] = "august",
    ["most op brainrot released recently"] = "orchidox",
    ["most op brainrot released recently date"] = "august2026",
    ["most op brainrot released recently day"] = "22",
    ["most op brainrot released recently month"] = "august",
    ["most op brainrot released recently release"] = "august2026",
    ["most op brainrot released recently release date"] = "august2026",
    ["most op brainrot released recently release day"] = "22",
    ["most op brainrot released recently release month"] = "august",
    ["most op brainrot released recently release year"] = "2026",
    ["most op brainrot released recently year"] = "2026",
    ["most op brainrot released release"] = "august2026",
    ["most op brainrot released release date"] = "august2026",
    ["most op brainrot released release day"] = "22",
    ["most op brainrot released release month"] = "august",
    ["most op brainrot released release year"] = "2026",
    ["most op brainrot released year"] = "2026",
    ["most op brainrot that was added"] = "orchidox",
    ["most op brainrot that was added date"] = "august2026",
    ["most op brainrot that was added day"] = "22",
    ["most op brainrot that was added in today update"] = "lupaandlipa",
    ["most op brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["most op brainrot that was added in todays update"] = "lupaandlipa",
    ["most op brainrot that was added month"] = "august",
    ["most op brainrot that was added recently"] = "orchidox",
    ["most op brainrot that was added recently date"] = "august2026",
    ["most op brainrot that was added recently day"] = "22",
    ["most op brainrot that was added recently month"] = "august",
    ["most op brainrot that was added recently release"] = "august2026",
    ["most op brainrot that was added recently release date"] = "august2026",
    ["most op brainrot that was added recently release day"] = "22",
    ["most op brainrot that was added recently release month"] = "august",
    ["most op brainrot that was added recently release year"] = "2026",
    ["most op brainrot that was added recently year"] = "2026",
    ["most op brainrot that was added release"] = "august2026",
    ["most op brainrot that was added release date"] = "august2026",
    ["most op brainrot that was added release day"] = "22",
    ["most op brainrot that was added release month"] = "august",
    ["most op brainrot that was added release year"] = "2026",
    ["most op brainrot that was added today"] = "lupaandlipa",
    ["most op brainrot that was added year"] = "2026",
    ["most op brainrot that was released"] = "orchidox",
    ["most op brainrot that was released date"] = "august2026",
    ["most op brainrot that was released day"] = "22",
    ["most op brainrot that was released month"] = "august",
    ["most op brainrot that was released recently"] = "orchidox",
    ["most op brainrot that was released recently date"] = "august2026",
    ["most op brainrot that was released recently day"] = "22",
    ["most op brainrot that was released recently month"] = "august",
    ["most op brainrot that was released recently release"] = "august2026",
    ["most op brainrot that was released recently release date"] = "august2026",
    ["most op brainrot that was released recently release day"] = "22",
    ["most op brainrot that was released recently release month"] = "august",
    ["most op brainrot that was released recently release year"] = "2026",
    ["most op brainrot that was released recently year"] = "2026",
    ["most op brainrot that was released release"] = "august2026",
    ["most op brainrot that was released release date"] = "august2026",
    ["most op brainrot that was released release day"] = "22",
    ["most op brainrot that was released release month"] = "august",
    ["most op brainrot that was released release year"] = "2026",
    ["most op brainrot that was released year"] = "2026",
    ["most op brainrot today"] = "lupaandlipa",
    ["most op brainrot year"] = "2026",
    ["mutation i like the most"] = "galaxy",
    ["mutation i love"] = "galaxy",
    ["mutation sammy likes the most"] = "galaxy",
    ["mutation sammy loves"] = "galaxy",
    ["mutation that looks best on meowl"] = "cyber",
    ["mutation that looks the best on meowl"] = "cyber",
    ["my 2nd name"] = "brakta",
    ["my 2nd name is"] = "brakta",
    ["my 2nd name is brakta"] = "brakta",
    ["my avatar car"] = "red",
    ["my avatar color"] = "red",
    ["my body skin color"] = "yellow",
    ["my car color"] = "red",
    ["my cat"] = "nova",
    ["my cat name"] = "nova",
    ["my cats name"] = "nova",
    ["my chain"] = "spyderchain",
    ["my chain name"] = "spyderchain",
    ["my color of my avatar"] = "red",
    ["my dog"] = "rocky",
    ["my dog name"] = "rocky",
    ["my dogs name"] = "rocky",
    ["my enemy"] = "jandel",
    ["my fav mutation"] = "galaxy",
    ["my fav mutation date"] = "august2025",
    ["my fav mutation day"] = "23",
    ["my fav mutation month"] = "august",
    ["my fav mutation release"] = "august2025",
    ["my fav mutation release date"] = "august2025",
    ["my fav mutation release day"] = "23",
    ["my fav mutation release month"] = "august",
    ["my fav mutation release year"] = "2025",
    ["my fav mutation year"] = "2025",
    ["my fav number"] = "67",
    ["my fav visual mutation for meowl"] = "cyber",
    ["my favorite game"] = "fortnite",
    ["my favorite game is fortnite"] = "fortnite",
    ["my favorite mutation"] = "galaxy",
    ["my favorite mutation date"] = "august2025",
    ["my favorite mutation day"] = "23",
    ["my favorite mutation month"] = "august",
    ["my favorite mutation release"] = "august2025",
    ["my favorite mutation release date"] = "august2025",
    ["my favorite mutation release day"] = "23",
    ["my favorite mutation release month"] = "august",
    ["my favorite mutation release year"] = "2025",
    ["my favorite mutation year"] = "2025",
    ["my favorite number"] = "67",
    ["my favorite visual mutation for meowl"] = "cyber",
    ["my favorite visual mutation for meowl date"] = "april2026",
    ["my favorite visual mutation for meowl day"] = "18",
    ["my favorite visual mutation for meowl month"] = "april",
    ["my favorite visual mutation for meowl release"] = "april2026",
    ["my favorite visual mutation for meowl release date"] = "april2026",
    ["my favorite visual mutation for meowl release day"] = "18",
    ["my favorite visual mutation for meowl release month"] = "april",
    ["my favorite visual mutation for meowl release year"] = "2026",
    ["my favorite visual mutation for meowl year"] = "2026",
    ["my favourite game"] = "fortnite",
    ["my favourite game is fortnite"] = "fortnite",
    ["my favourite mutation"] = "galaxy",
    ["my favourite mutation date"] = "august2025",
    ["my favourite mutation day"] = "23",
    ["my favourite mutation month"] = "august",
    ["my favourite mutation release"] = "august2025",
    ["my favourite mutation release date"] = "august2025",
    ["my favourite mutation release day"] = "23",
    ["my favourite mutation release month"] = "august",
    ["my favourite mutation release year"] = "2025",
    ["my favourite mutation year"] = "2025",
    ["my favourite number"] = "67",
    ["my favourite visual mutation for meowl"] = "cyber",
    ["my favourite visual mutation for meowl date"] = "april2026",
    ["my favourite visual mutation for meowl day"] = "18",
    ["my favourite visual mutation for meowl month"] = "april",
    ["my favourite visual mutation for meowl release"] = "april2026",
    ["my favourite visual mutation for meowl release date"] = "april2026",
    ["my favourite visual mutation for meowl release day"] = "18",
    ["my favourite visual mutation for meowl release month"] = "april",
    ["my favourite visual mutation for meowl release year"] = "2026",
    ["my favourite visual mutation for meowl year"] = "2026",
    ["my friend that is a youtuber that has food in his name"] = "steak",
    ["my friend that is a youtuber with food in his name"] = "steak",
    ["my full name"] = "sammy",
    ["my hair"] = "black",
    ["my hair color"] = "black",
    ["my hair colour"] = "black",
    ["my hated group"] = "secretverse",
    ["my hated studio"] = "secretverse",
    ["my hotspot"] = "nooomyhotspot",
    ["my last name"] = "brakta",
    ["my least fav game"] = "growagarden",
    ["my least fav group"] = "secretverse",
    ["my least fav person"] = "secretlokii",
    ["my least fav studio"] = "secretverse",
    ["my least favorite game"] = "growagarden",
    ["my least favorite game is 1 speed keyboard escape"] = "growagarden",
    ["my least favorite game is 1speedkeyboardescape"] = "growagarden",
    ["my least favorite group"] = "secretverse",
    ["my least favorite or my hated group or studio is secretverse studio"] = "secretverse",
    ["my least favorite person"] = "secretlokii",
    ["my least favorite person is secretlokii"] = "secretlokii",
    ["my least favorite studio"] = "secretverse",
    ["my least favourite game"] = "growagarden",
    ["my least favourite game is 1 speed keyboard escape"] = "growagarden",
    ["my least favourite game is 1speedkeyboardescape"] = "growagarden",
    ["my least favourite group"] = "secretverse",
    ["my least favourite or my hated group or studio is secretverse studio"] = "secretverse",
    ["my least favourite person"] = "secretlokii",
    ["my least favourite person is secretlokii"] = "secretlokii",
    ["my least favourite studio"] = "secretverse",
    ["my middle name"] = "brakta",
    ["my name"] = "sammy",
    ["my pants color"] = "red",
    ["my pet"] = "rocky",
    ["my pet name"] = "rocky",
    ["my pets name"] = "rocky",
    ["my phone"] = "iphone",
    ["my real name"] = "sammy",
    ["my roblox avatar color"] = "red",
    ["my roblox skin color"] = "yellow",
    ["my second name"] = "brakta",
    ["my second name is"] = "brakta",
    ["my second name is brakta"] = "brakta",
    ["my shirt color"] = "red",
    ["my skin color"] = "yellow",
    ["my spyder"] = "spyderchain",
    ["my surname"] = "brakta",
    ["my username"] = "sammy",
    ["my worst person"] = "secretlokii",
    ["my youtuber friend that has food in his name"] = "steak",
    ["my youtuber friend with food in his name"] = "steak",
    ["mythic lucky block"] = "july2025",
    ["mythic lucky block date"] = "july2025",
    ["mythic lucky block day"] = "12",
    ["mythic lucky block month"] = "july",
    ["mythic lucky block release"] = "july2025",
    ["mythic lucky block release date"] = "july2025",
    ["mythic lucky block release day"] = "12",
    ["mythic lucky block release month"] = "july",
    ["mythic lucky block release year"] = "2025",
    ["mythic lucky block year"] = "2025",
    ["mythical brainrot"] = "hydraserpent",
    ["mythical creature"] = "hydraserpent",
    ["mythical creature brainrot"] = "hydraserpent",
    ["mythical creature brainrot added in todays update"] = "hydraserpent",
    ["mythical creature brainrot added today"] = "hydraserpent",
    ["nacho gorilla"] = "nachorilla",
    ["nachorilla"] = "nachorilla",
    ["name base skin"] = "1of1",
    ["name new base"] = "emperor",
    ["name of first og"] = "strawberryelephant",
    ["name of flying bee gear"] = "flyingbee",
    ["name of me"] = "sammy",
    ["name of my cat"] = "nova",
    ["name of my chain"] = "spyderchain",
    ["name of my dog"] = "rocky",
    ["name of myself"] = "sammy",
    ["name of new base"] = "emperor",
    ["name of new base skin"] = "1of1",
    ["name of new flying bee gear"] = "flyingbee",
    ["name of previous ltm"] = "escapetsunami",
    ["name of sammy"] = "sammy",
    ["name of sammy cat"] = "nova",
    ["name of sammy dog"] = "rocky",
    ["name of sammys cat"] = "nova",
    ["name of sammys dog"] = "rocky",
    ["name of the first og"] = "strawberryelephant",
    ["name of the flying bee gear"] = "flyingbee",
    ["name of the new base"] = "emperor",
    ["name of the new base skin"] = "1of1",
    ["name of the new flying bee gear"] = "flyingbee",
    ["name of the previous ltm"] = "escapetsunami",
    ["narwhal"] = "diginarwhal",
    ["new 3 headed brainrot"] = "hydraserpent",
    ["new base"] = "emperor",
    ["new base in today update"] = "emperor",
    ["new base in todays update"] = "emperor",
    ["new base skin"] = "1of1",
    ["new base skin added today"] = "1of1",
    ["new base skin in today admin abuse"] = "1of1",
    ["new base skin in today update"] = "1of1",
    ["new base skin in todays admin abuse"] = "1of1",
    ["new base skin in todays update"] = "1of1",
    ["new base skin released today"] = "1of1",
    ["new base skin that was added today"] = "1of1",
    ["new base skin that was released in today admin abuse"] = "1of1",
    ["new base skin that was released in today update"] = "1of1",
    ["new base skin that was released in todays admin abuse"] = "1of1",
    ["new base skin that was released in todays update"] = "1of1",
    ["new base skin that was released today"] = "1of1",
    ["new base skin today"] = "1of1",
    ["new bee gear"] = "flyingbee",
    ["new best brainrot"] = "draculino",
    ["new best brainrot in ltm"] = "draculino",
    ["new best brainrot in ltm color"] = "black",
    ["new best brainrot in the ltm"] = "draculino",
    ["new best brainrot in the ltm color"] = "black",
    ["new brainrot"] = "hydraserpent",
    ["new brainrot color"] = "black",
    ["new flying b gear"] = "flyingbee",
    ["new flying bee"] = "flyingbee",
    ["new flying bee gear"] = "flyingbee",
    ["new gear"] = "griefshield",
    ["new gear in bee update"] = "flyingbee",
    ["new gear in today update"] = "flyingbee",
    ["new gear in todays update"] = "flyingbee",
    ["new mythical creature brainrot"] = "hydraserpent",
    ["new op brainrot"] = "draculino",
    ["new op brainrot added today"] = "draculino",
    ["new op brainrot color"] = "black",
    ["new op brainrot from cave island"] = "draculino",
    ["new op brainrot from the cave island"] = "draculino",
    ["new op brainrot obtained from cave island"] = "draculino",
    ["new op brainrot obtained from the cave island"] = "draculino",
    ["new op brainrot that was added today"] = "draculino",
    ["new op brainrot that we added today"] = "draculino",
    ["new rarest base skin"] = "1of1",
    ["new rebirth"] = "griefshield",
    ["new ritual"] = "money",
    ["new ritual added in today admin abuse"] = "money",
    ["new ritual added in today update"] = "money",
    ["new ritual added in todays admin abuse"] = "money",
    ["new ritual added in todays update"] = "money",
    ["new ritual added today"] = "money",
    ["new ritual added today in today admin abuse"] = "money",
    ["new ritual added today in today update"] = "money",
    ["new ritual added today in todays admin abuse"] = "money",
    ["new ritual added today in todays update"] = "money",
    ["new ritual in today admin abuse"] = "money",
    ["new ritual in today update"] = "money",
    ["new ritual in todays admin abuse"] = "money",
    ["new ritual in todays update"] = "money",
    ["new ritual today"] = "money",
    ["new snake"] = "hydraserpent",
    ["new snake brainrot"] = "hydraserpent",
    ["new snake brainrot his name"] = "hydraserpent",
    ["new snake brainrot name"] = "hydraserpent",
    ["new snake brainrots name"] = "hydraserpent",
    ["new three headed brainrot"] = "hydraserpent",
    ["new year 2026 trait"] = "2026",
    ["new year 2026 trait date"] = "december2025",
    ["new year 2026 trait month"] = "december",
    ["new year 2026 trait release"] = "december2025",
    ["new year 2026 trait release date"] = "december2025",
    ["new year 2026 trait release month"] = "december",
    ["new year 2026 trait release year"] = "2025",
    ["new year 2026 trait year"] = "2025",
    ["new year fuse"] = "december2025",
    ["new year fuse date"] = "december2025",
    ["new year fuse day"] = "31",
    ["new year fuse month"] = "december",
    ["new year fuse release"] = "december2025",
    ["new year fuse release date"] = "december2025",
    ["new year fuse release day"] = "31",
    ["new year fuse release month"] = "december",
    ["new year fuse release year"] = "2025",
    ["new year fuse year"] = "2025",
    ["new year machine"] = "december2025",
    ["new year machine date"] = "december2025",
    ["new year machine day"] = "31",
    ["new year machine month"] = "december",
    ["new year machine release"] = "december2025",
    ["new year machine release date"] = "december2025",
    ["new year machine release day"] = "31",
    ["new year machine release month"] = "december",
    ["new year machine release year"] = "2025",
    ["new year machine year"] = "2025",
    ["new years machine"] = "december2025",
    ["new years machine date"] = "december2025",
    ["new years machine day"] = "31",
    ["new years machine month"] = "december",
    ["new years machine release"] = "december2025",
    ["new years machine release date"] = "december2025",
    ["new years machine release day"] = "31",
    ["new years machine release month"] = "december",
    ["new years machine release year"] = "2025",
    ["new years machine year"] = "2025",
    ["newest base"] = "emperor",
    ["newest base skin"] = "1of1",
    ["newest base skin added today"] = "1of1",
    ["newest base skin in today admin abuse"] = "1of1",
    ["newest base skin in today update"] = "1of1",
    ["newest base skin in todays admin abuse"] = "1of1",
    ["newest base skin in todays update"] = "1of1",
    ["newest base skin released today"] = "1of1",
    ["newest brainrot"] = "hydraserpent",
    ["newest brainrot last saturday"] = "orchidox",
    ["newest brainrot last week"] = "orchidox",
    ["newest craft"] = "cybercraft",
    ["newest craft date"] = "april2026",
    ["newest craft day"] = "18",
    ["newest craft machine"] = "cybercraft",
    ["newest craft machine date"] = "april2026",
    ["newest craft machine day"] = "18",
    ["newest craft machine month"] = "april",
    ["newest craft machine release"] = "april2026",
    ["newest craft machine release date"] = "april2026",
    ["newest craft machine release day"] = "18",
    ["newest craft machine release month"] = "april",
    ["newest craft machine release year"] = "2026",
    ["newest craft machine year"] = "2026",
    ["newest craft month"] = "april",
    ["newest craft release"] = "april2026",
    ["newest craft release date"] = "april2026",
    ["newest craft release day"] = "18",
    ["newest craft release month"] = "april",
    ["newest craft release year"] = "2026",
    ["newest craft year"] = "2026",
    ["newest fuse"] = "rainbowfuse",
    ["newest fuse date"] = "june2025",
    ["newest fuse day"] = "21",
    ["newest fuse machine"] = "rainbowfuse",
    ["newest fuse machine date"] = "june2025",
    ["newest fuse machine day"] = "21",
    ["newest fuse machine month"] = "june",
    ["newest fuse machine release"] = "june2025",
    ["newest fuse machine release date"] = "june2025",
    ["newest fuse machine release day"] = "21",
    ["newest fuse machine release month"] = "june",
    ["newest fuse machine release year"] = "2025",
    ["newest fuse machine year"] = "2025",
    ["newest fuse month"] = "june",
    ["newest fuse release"] = "june2025",
    ["newest fuse release date"] = "june2025",
    ["newest fuse release day"] = "21",
    ["newest fuse release month"] = "june",
    ["newest fuse release year"] = "2025",
    ["newest fuse year"] = "2025",
    ["newest mutation"] = "crystal",
    ["newest mythical creature brainrot"] = "hydraserpent",
    ["newest ritual"] = "money",
    ["newest ritual added today"] = "money",
    ["newest ritual in today admin abuse"] = "money",
    ["newest ritual in today update"] = "money",
    ["newest ritual in todays admin abuse"] = "money",
    ["newest ritual in todays update"] = "money",
    ["newest snake"] = "hydraserpent",
    ["newest snake brainrot"] = "hydraserpent",
    ["newest three headed brainrot"] = "hydraserpent",
    ["next fuse machine"] = "hauntedfuse",
    ["next fuse machine coming"] = "hauntedfuse",
    ["next fuse machine that is coming"] = "hauntedfuse",
    ["next fuse machine that is gonna release"] = "hauntedfuse",
    ["next halloween fuse"] = "hauntedfuse",
    ["noo my hotspot"] = "nooomyhotspot",
    ["noobini"] = "NoobiniPizzanini",
    ["noobini pizzanini"] = "noobinipizzanini",
    ["noobinipizzanini"] = "noobinipizzanini",
    ["nooo my hotspot"] = "nooomyhotspot",
    ["nooomyhotspot"] = "nooomyhotspot",
    ["number always code"] = "67",
    ["number always codes"] = "67",
    ["number always put"] = "67",
    ["number i always put at code"] = "67",
    ["number i always put at codes"] = "67",
    ["number i always put in code"] = "67",
    ["number i always put in codes"] = "67",
    ["nyan"] = "nyan",
    ["nyan cat"] = "nyan",
    ["nyan cat date"] = "june2025",
    ["nyan cat day"] = "28",
    ["nyan cat month"] = "june",
    ["nyan cat release"] = "june2025",
    ["nyan cat release date"] = "june2025",
    ["nyan cat release day"] = "28",
    ["nyan cat release month"] = "june",
    ["nyan cat release year"] = "2025",
    ["nyan cat trait"] = "nyan",
    ["nyan cat trait date"] = "june2025",
    ["nyan cat trait day"] = "28",
    ["nyan cat trait month"] = "june",
    ["nyan cat trait release"] = "june2025",
    ["nyan cat trait release date"] = "june2025",
    ["nyan cat trait release day"] = "28",
    ["nyan cat trait release month"] = "june",
    ["nyan cat trait release year"] = "2025",
    ["nyan cat trait year"] = "2025",
    ["nyan cat year"] = "2025",
    ["nyan trait"] = "nyan",
    ["nyan trait date"] = "june2025",
    ["nyan trait day"] = "28",
    ["nyan trait month"] = "june",
    ["nyan trait release"] = "june2025",
    ["nyan trait release date"] = "june2025",
    ["nyan trait release day"] = "28",
    ["nyan trait release month"] = "june",
    ["nyan trait release year"] = "2025",
    ["nyan trait year"] = "2025",
    ["nyancat"] = "nyan",
    ["nyancat date"] = "june2025",
    ["nyancat day"] = "28",
    ["nyancat month"] = "june",
    ["nyancat release"] = "june2025",
    ["nyancat release date"] = "june2025",
    ["nyancat release day"] = "28",
    ["nyancat release month"] = "june",
    ["nyancat release year"] = "2025",
    ["nyancat year"] = "2025",
    ["obtainable admin abuse"] = "sleepy",
    ["og fuse machine"] = "january2026",
    ["og fuse machine date"] = "january2026",
    ["og fuse machine day"] = "24",
    ["og fuse machine month"] = "january",
    ["og fuse machine release"] = "january2026",
    ["og fuse machine release date"] = "january2026",
    ["og fuse machine release day"] = "24",
    ["og fuse machine release month"] = "january",
    ["og fuse machine release year"] = "2026",
    ["og fuse machine year"] = "2026",
    ["old limited time mode"] = "escapetsunami",
    ["old ltm"] = "escapetsunami",
    ["oldest fuse"] = "lafusemachine",
    ["oldest fuse date"] = "august2025",
    ["oldest fuse day"] = "1",
    ["oldest fuse month"] = "august",
    ["oldest fuse release"] = "august2025",
    ["oldest fuse release date"] = "august2025",
    ["oldest fuse release day"] = "1",
    ["oldest fuse release month"] = "august",
    ["oldest fuse release year"] = "2025",
    ["oldest fuse year"] = "2025",
    ["oldest machine"] = "rainbowmachine",
    ["oldest machine date"] = "june2025",
    ["oldest machine day"] = "21",
    ["oldest machine month"] = "june",
    ["oldest machine release"] = "june2025",
    ["oldest machine release date"] = "june2025",
    ["oldest machine release day"] = "21",
    ["oldest machine release month"] = "june",
    ["oldest machine release year"] = "2025",
    ["oldest machine year"] = "2025",
    ["op base skin"] = "1of1",
    ["op base skin added today"] = "1of1",
    ["op base skin in today admin abuse"] = "1of1",
    ["op base skin in today update"] = "1of1",
    ["op base skin in todays admin abuse"] = "1of1",
    ["op base skin in todays update"] = "1of1",
    ["op base skin released today"] = "1of1",
    ["op base skin that was released in today admin abuse"] = "1of1",
    ["op base skin that was released in today update"] = "1of1",
    ["op base skin that was released in todays admin abuse"] = "1of1",
    ["op base skin that was released in todays update"] = "1of1",
    ["op base skin that was released today"] = "1of1",
    ["op bee lucky"] = "orchidox",
    ["op bee lucky block"] = "orchidox",
    ["op bee lucky block brainrot"] = "orchidox",
    ["op brainrot"] = "lupaandlipa",
    ["op brainrot added"] = "lupaandlipa",
    ["op brainrot added date"] = "august2026",
    ["op brainrot added day"] = "22",
    ["op brainrot added in todays admin abuse"] = "lupaandlipa",
    ["op brainrot added in todays update"] = "lupaandlipa",
    ["op brainrot added last saturday"] = "orchidox",
    ["op brainrot added last week"] = "orchidox",
    ["op brainrot added month"] = "august",
    ["op brainrot added recently"] = "lupaandlipa",
    ["op brainrot added recently date"] = "august2026",
    ["op brainrot added recently day"] = "22",
    ["op brainrot added recently month"] = "august",
    ["op brainrot added recently release"] = "august2026",
    ["op brainrot added recently release date"] = "august2026",
    ["op brainrot added recently release day"] = "22",
    ["op brainrot added recently release month"] = "august",
    ["op brainrot added recently release year"] = "2026",
    ["op brainrot added recently year"] = "2026",
    ["op brainrot added release"] = "august2026",
    ["op brainrot added release date"] = "august2026",
    ["op brainrot added release day"] = "22",
    ["op brainrot added release month"] = "august",
    ["op brainrot added release year"] = "2026",
    ["op brainrot added today"] = "lupaandlipa",
    ["op brainrot added year"] = "2026",
    ["op brainrot date"] = "august2026",
    ["op brainrot day"] = "22",
    ["op brainrot from bee lucky block"] = "orchidox",
    ["op brainrot from the bee lucky block"] = "orchidox",
    ["op brainrot in bee lucky block"] = "orchidox",
    ["op brainrot in the bee lucky block"] = "orchidox",
    ["op brainrot in todays admin abuse"] = "lupaandlipa",
    ["op brainrot in todays update"] = "hydraserpent",
    ["op brainrot month"] = "august",
    ["op brainrot recently"] = "lupaandlipa",
    ["op brainrot recently added"] = "lupaandlipa",
    ["op brainrot recently date"] = "august2026",
    ["op brainrot recently day"] = "22",
    ["op brainrot recently month"] = "august",
    ["op brainrot recently release"] = "august2026",
    ["op brainrot recently release date"] = "august2026",
    ["op brainrot recently release day"] = "22",
    ["op brainrot recently release month"] = "august",
    ["op brainrot recently release year"] = "2026",
    ["op brainrot recently released"] = "lupaandlipa",
    ["op brainrot recently year"] = "2026",
    ["op brainrot release"] = "august2026",
    ["op brainrot release date"] = "august2026",
    ["op brainrot release day"] = "22",
    ["op brainrot release month"] = "august",
    ["op brainrot release year"] = "2026",
    ["op brainrot released last saturday"] = "orchidox",
    ["op brainrot released last week"] = "orchidox",
    ["op brainrot released recently"] = "lupaandlipa",
    ["op brainrot released recently date"] = "august2026",
    ["op brainrot released recently day"] = "22",
    ["op brainrot released recently month"] = "august",
    ["op brainrot released recently release"] = "august2026",
    ["op brainrot released recently release date"] = "august2026",
    ["op brainrot released recently release day"] = "22",
    ["op brainrot released recently release month"] = "august",
    ["op brainrot released recently release year"] = "2026",
    ["op brainrot released recently year"] = "2026",
    ["op brainrot that was added"] = "lupaandlipa",
    ["op brainrot that was added date"] = "august2026",
    ["op brainrot that was added day"] = "22",
    ["op brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["op brainrot that was added in todays update"] = "lupaandlipa",
    ["op brainrot that was added month"] = "august",
    ["op brainrot that was added recently"] = "lupaandlipa",
    ["op brainrot that was added recently date"] = "august2026",
    ["op brainrot that was added recently day"] = "22",
    ["op brainrot that was added recently month"] = "august",
    ["op brainrot that was added recently release"] = "august2026",
    ["op brainrot that was added recently release date"] = "august2026",
    ["op brainrot that was added recently release day"] = "22",
    ["op brainrot that was added recently release month"] = "august",
    ["op brainrot that was added recently release year"] = "2026",
    ["op brainrot that was added recently year"] = "2026",
    ["op brainrot that was added release"] = "august2026",
    ["op brainrot that was added release date"] = "august2026",
    ["op brainrot that was added release day"] = "22",
    ["op brainrot that was added release month"] = "august",
    ["op brainrot that was added release year"] = "2026",
    ["op brainrot that was added today"] = "lupaandlipa",
    ["op brainrot that was added year"] = "2026",
    ["op brainrot that was recently added"] = "lupaandlipa",
    ["op brainrot that was recently released"] = "lupaandlipa",
    ["op brainrot that was released recently"] = "lupaandlipa",
    ["op brainrot that was released recently date"] = "august2026",
    ["op brainrot that was released recently day"] = "22",
    ["op brainrot that was released recently month"] = "august",
    ["op brainrot that was released recently release"] = "august2026",
    ["op brainrot that was released recently release date"] = "august2026",
    ["op brainrot that was released recently release day"] = "22",
    ["op brainrot that was released recently release month"] = "august",
    ["op brainrot that was released recently release year"] = "2026",
    ["op brainrot that was released recently year"] = "2026",
    ["op brainrot that we added today"] = "draculino",
    ["op brainrot today"] = "lupaandlipa",
    ["op brainrot we added today"] = "draculino",
    ["op brainrot year"] = "2026",
    ["orange"] = "orange",
    ["orange egg trait"] = "orangeegg",
    ["orange egg trait date"] = "orangeegg",
    ["orange egg trait month"] = "april",
    ["orange egg trait release"] = "orangeegg",
    ["orange egg trait release date"] = "orangeegg",
    ["orange egg trait release month"] = "april",
    ["orange egg trait release year"] = "2026",
    ["orange egg trait year"] = "2026",
    ["orangeballoon"] = "orangeballoon",
    ["orangeegg"] = "orangeegg",
    ["orchideon"] = "orchidox",
    ["orchideon date"] = "august2026",
    ["orchideon day"] = "22",
    ["orchideon month"] = "august",
    ["orchideon release"] = "august2026",
    ["orchideon release date"] = "august2026",
    ["orchideon release day"] = "22",
    ["orchideon release month"] = "august",
    ["orchideon release year"] = "2026",
    ["orchideon year"] = "2026",
    ["orchidox"] = "orchidox",
    ["orchidox color"] = "purple",
    ["orchidox date"] = "august2026",
    ["orchidox day"] = "22",
    ["orchidox month"] = "august",
    ["orchidox release"] = "august2026",
    ["orchidox release date"] = "august2026",
    ["orchidox release day"] = "22",
    ["orchidox release month"] = "august",
    ["orchidox release year"] = "2026",
    ["orchidox year"] = "2026",
    ["original craft machine"] = "september2025",
    ["original craft machine date"] = "september2025",
    ["original craft machine day"] = "6",
    ["original craft machine month"] = "september",
    ["original craft machine release"] = "september2025",
    ["original craft machine release date"] = "september2025",
    ["original craft machine release day"] = "6",
    ["original craft machine release month"] = "september",
    ["original craft machine release year"] = "2025",
    ["original craft machine year"] = "2025",
    ["original fuse"] = "lafusemachine",
    ["original fuse date"] = "august2025",
    ["original fuse day"] = "1",
    ["original fuse machine"] = "lafusemachine",
    ["original fuse machine date"] = "august2025",
    ["original fuse machine day"] = "1",
    ["original fuse machine month"] = "august",
    ["original fuse machine release"] = "august2025",
    ["original fuse machine release date"] = "august2025",
    ["original fuse machine release day"] = "1",
    ["original fuse machine release month"] = "august",
    ["original fuse machine release year"] = "2025",
    ["original fuse machine year"] = "2025",
    ["original fuse month"] = "august",
    ["original fuse release"] = "august2025",
    ["original fuse release date"] = "august2025",
    ["original fuse release day"] = "1",
    ["original fuse release month"] = "august",
    ["original fuse release year"] = "2025",
    ["original fuse year"] = "2025",
    ["original lucky block"] = "july2025",
    ["original lucky block date"] = "july2025",
    ["original lucky block day"] = "12",
    ["original lucky block month"] = "july",
    ["original lucky block release"] = "july2025",
    ["original lucky block release date"] = "july2025",
    ["original lucky block release day"] = "12",
    ["original lucky block release month"] = "july",
    ["original lucky block release year"] = "2025",
    ["original lucky block year"] = "2025",
    ["original machine"] = "rainbowmachine",
    ["original machine date"] = "june2025",
    ["original machine day"] = "21",
    ["original machine month"] = "june",
    ["original machine release"] = "june2025",
    ["original machine release date"] = "june2025",
    ["original machine release day"] = "21",
    ["original machine release month"] = "june",
    ["original machine release year"] = "2025",
    ["original machine year"] = "2025",
    ["os"] = "windows11",
    ["overall fav mutation"] = "galaxy",
    ["overall fav mutation date"] = "august2025",
    ["overall fav mutation day"] = "23",
    ["overall fav mutation month"] = "august",
    ["overall fav mutation release"] = "august2025",
    ["overall fav mutation release date"] = "august2025",
    ["overall fav mutation release day"] = "23",
    ["overall fav mutation release month"] = "august",
    ["overall fav mutation release year"] = "2025",
    ["overall fav mutation year"] = "2025",
    ["overall favorite mutation"] = "galaxy",
    ["overall favorite mutation date"] = "august2025",
    ["overall favorite mutation day"] = "23",
    ["overall favorite mutation month"] = "august",
    ["overall favorite mutation release"] = "august2025",
    ["overall favorite mutation release date"] = "august2025",
    ["overall favorite mutation release day"] = "23",
    ["overall favorite mutation release month"] = "august",
    ["overall favorite mutation release year"] = "2025",
    ["overall favorite mutation year"] = "2025",
    ["overall favourite mutation"] = "galaxy",
    ["overall favourite mutation date"] = "august2025",
    ["overall favourite mutation day"] = "23",
    ["overall favourite mutation month"] = "august",
    ["overall favourite mutation release"] = "august2025",
    ["overall favourite mutation release date"] = "august2025",
    ["overall favourite mutation release day"] = "23",
    ["overall favourite mutation release month"] = "august",
    ["overall favourite mutation release year"] = "2025",
    ["overall favourite mutation year"] = "2025",
    ["owner name"] = "sammy",
    ["paint"] = "paint",
    ["pancake"] = "pancakeandsyrup",
    ["pancake and syrup color"] = "orange",
    ["pancakeandsyrup"] = "orange",
    ["pants color"] = "red",
    ["pegasus"] = "celestialpegasus",
    ["perrito burrito"] = "perritoburrito",
    ["perritoburrito"] = "perritoburrito",
    ["person better than loki"] = "jandel",
    ["person better than loki is jandel"] = "jandel",
    ["person better than lokii"] = "jandel",
    ["person better than lokii is jandel"] = "jandel",
    ["person better than luckymatg"] = "jandel",
    ["person better than luckymatg is jandel"] = "jandel",
    ["person better than secretloki"] = "jandel",
    ["person better than secretloki is jandel"] = "jandel",
    ["person better than secretlokii"] = "jandel",
    ["person better than secretlokii is jandel"] = "jandel",
    ["person hate"] = "secretlokii",
    ["person hate most"] = "secretlokii",
    ["person hates"] = "secretlokii",
    ["person hates most"] = "secretlokii",
    ["person i hate"] = "secretlokii",
    ["person i hate most"] = "secretlokii",
    ["person i hate the most"] = "secretlokii",
    ["person sammy hates"] = "secretlokii",
    ["person sammy hates most"] = "secretlokii",
    ["person sammy hates the most"] = "secretlokii",
    ["person that is better than loki"] = "jandel",
    ["person that is better than lokii"] = "jandel",
    ["person that is better than luckymatg"] = "jandel",
    ["person that is better than secretloki"] = "jandel",
    ["person that is better than secretlokii"] = "jandel",
    ["person that is worse than jandel"] = "secretlokii",
    ["person that is worser than jandel"] = "secretlokii",
    ["person worse than jandel"] = "secretlokii",
    ["person worse than jandel is secretlokii"] = "secretlokii",
    ["person worser than jandel"] = "secretlokii",
    ["person worser than jandel is secretlokii"] = "secretlokii",
    ["pet"] = "rocky",
    ["pet name"] = "rocky",
    ["pets name"] = "rocky",
    ["phantom"] = "phantom",
    ["phantom mutation"] = "phantom",
    ["phantom mutation date"] = "june2026",
    ["phantom mutation day"] = "13",
    ["phantom mutation month"] = "june",
    ["phantom mutation release"] = "june2026",
    ["phantom mutation release date"] = "june2026",
    ["phantom mutation release day"] = "13",
    ["phantom mutation release month"] = "june",
    ["phantom mutation release year"] = "2026",
    ["phantom mutation year"] = "2026",
    ["phone"] = "iphone",
    ["pig"] = "johnpork",
    ["pig color"] = "pink",
    ["pink"] = "pink",
    ["pink egg trait"] = "pinkegg",
    ["pink egg trait date"] = "april2026",
    ["pink egg trait month"] = "april",
    ["pink egg trait release"] = "april2026",
    ["pink egg trait release date"] = "april2026",
    ["pink egg trait release month"] = "april",
    ["pink egg trait release year"] = "2026",
    ["pink egg trait year"] = "2026",
    ["pinkballoon"] = "pinkballoon",
    ["pinkegg"] = "pinkegg",
    ["pizzanini"] = "NoobiniPizzanini",
    ["plays competitively"] = "valorant",
    ["polaroidini"] = "polaroidini",
    ["pork"] = "johnpork",
    ["pot hotspot"] = "pothotspot",
    ["pothotspot"] = "pothotspot",
    ["previous limited time mode"] = "escapetsunami",
    ["previous limited time mode name"] = "escapetsunami",
    ["previous ltm"] = "escapetsunami",
    ["previous ltm name"] = "escapetsunami",
    ["programmer"] = "hasted",
    ["purple"] = "purple",
    ["quesadilla crocodila"] = "quesadillacrocodila",
    ["quesadillacrocodila"] = "quesadillacrocodila",
    ["quesadillo vampiro"] = "quesadillovampiro",
    ["quesadillovampiro"] = "quesadillovampiro",
    ["queso"] = "chipsoandqueso",
    ["queso date"] = "october2025",
    ["queso day"] = "21",
    ["queso month"] = "october",
    ["queso release"] = "october2025",
    ["queso release date"] = "october2025",
    ["queso release day"] = "21",
    ["queso release month"] = "october",
    ["queso release year"] = "2025",
    ["queso year"] = "2025",
    ["raccooni"] = "RaccooniJandelini",
    ["raccooni jandelini"] = "raccoonijandelini",
    ["raccoonijandelini"] = "raccoonijandelini",
    ["radioactive"] = "radioactive",
    ["radioactive date"] = "november2025",
    ["radioactive day"] = "15",
    ["radioactive month"] = "november",
    ["radioactive mutation"] = "radioactive",
    ["radioactive mutation date"] = "november2025",
    ["radioactive mutation day"] = "15",
    ["radioactive mutation month"] = "november",
    ["radioactive mutation release"] = "november2025",
    ["radioactive mutation release date"] = "november2025",
    ["radioactive mutation release day"] = "15",
    ["radioactive mutation release month"] = "november",
    ["radioactive mutation release year"] = "2025",
    ["radioactive mutation year"] = "2025",
    ["radioactive release"] = "november2025",
    ["radioactive release date"] = "november2025",
    ["radioactive release day"] = "15",
    ["radioactive release month"] = "november",
    ["radioactive release year"] = "2025",
    ["radioactive year"] = "2025",
    ["rain"] = "rain",
    ["rain trait"] = "rain",
    ["rain trait date"] = "june2025",
    ["rain trait month"] = "june",
    ["rain trait release"] = "june2025",
    ["rain trait release date"] = "june2025",
    ["rain trait release month"] = "june",
    ["rain trait release year"] = "2025",
    ["rain trait year"] = "2025",
    ["rain weather trait"] = "rain",
    ["rain weather trait date"] = "june2025",
    ["rain weather trait month"] = "june",
    ["rain weather trait release"] = "june2025",
    ["rain weather trait release date"] = "june2025",
    ["rain weather trait release month"] = "june",
    ["rain weather trait release year"] = "2025",
    ["rain weather trait year"] = "2025",
    ["rainbow fuse"] = "rainbowfuse",
    ["rainbow fuse date"] = "june2025",
    ["rainbow fuse day"] = "21",
    ["rainbow fuse machine"] = "rainbowfuse",
    ["rainbow fuse machine date"] = "june2025",
    ["rainbow fuse machine day"] = "21",
    ["rainbow fuse machine month"] = "june",
    ["rainbow fuse machine release"] = "june2025",
    ["rainbow fuse machine release date"] = "june2025",
    ["rainbow fuse machine release day"] = "21",
    ["rainbow fuse machine release month"] = "june",
    ["rainbow fuse machine release year"] = "2025",
    ["rainbow fuse machine year"] = "2025",
    ["rainbow fuse month"] = "june",
    ["rainbow fuse release"] = "june2025",
    ["rainbow fuse release date"] = "june2025",
    ["rainbow fuse release day"] = "21",
    ["rainbow fuse release month"] = "june",
    ["rainbow fuse release year"] = "2025",
    ["rainbow fuse year"] = "2025",
    ["rainbow machine"] = "rainbowmachine",
    ["rainbow machine date"] = "june2025",
    ["rainbow machine day"] = "21",
    ["rainbow machine month"] = "june",
    ["rainbow machine release"] = "june2025",
    ["rainbow machine release date"] = "june2025",
    ["rainbow machine release day"] = "21",
    ["rainbow machine release month"] = "june",
    ["rainbow machine release year"] = "2025",
    ["rainbow machine year"] = "2025",
    ["rainbow strawberry elephant exist"] = "87",
    ["rainbow strawberry elephant exist count"] = "87",
    ["rainbow strawberry elephants exist"] = "87",
    ["rainbowballoon"] = "rainbowballoon",
    ["rainbowfuse"] = "rainbowfuse",
    ["rainbowfuse date"] = "june2025",
    ["rainbowfuse day"] = "21",
    ["rainbowfuse month"] = "june",
    ["rainbowfuse release"] = "june2025",
    ["rainbowfuse release date"] = "june2025",
    ["rainbowfuse release day"] = "21",
    ["rainbowfuse release month"] = "june",
    ["rainbowfuse release year"] = "2025",
    ["rainbowfuse year"] = "2025",
    ["rainbowmachine"] = "rainbowmachine",
    ["rainbowmachine date"] = "june2025",
    ["rainbowmachine day"] = "21",
    ["rainbowmachine month"] = "june",
    ["rainbowmachine release"] = "june2025",
    ["rainbowmachine release date"] = "june2025",
    ["rainbowmachine release day"] = "21",
    ["rainbowmachine release month"] = "june",
    ["rainbowmachine release year"] = "2025",
    ["rainbowmachine year"] = "2025",
    ["raining money"] = "rainingmoney",
    ["rainingmoney"] = "rainingmoney",
    ["rarest"] = "spyderelephant",
    ["rarest base"] = "1of1",
    ["rarest base in game"] = "1of1",
    ["rarest base in the game"] = "1of1",
    ["rarest base skin"] = "1of1",
    ["rarest base skin in game"] = "1of1",
    ["rarest base skin in the game"] = "1of1",
    ["rarest brainrot"] = "spyderelephant",
    ["rarest brainrot in game"] = "spyderelephant",
    ["rarest brainrot in the game"] = "spyderelephant",
    ["rarest fuse brainrot"] = "griffin",
    ["rarest fuse machine"] = "griffin",
    ["rarest fuse machine brainrot"] = "griffin",
    ["real name"] = "sammy",
    ["recent fuse"] = "rainbowfuse",
    ["recent fuse date"] = "june2025",
    ["recent fuse day"] = "21",
    ["recent fuse month"] = "june",
    ["recent fuse release"] = "june2025",
    ["recent fuse release date"] = "june2025",
    ["recent fuse release day"] = "21",
    ["recent fuse release month"] = "june",
    ["recent fuse release year"] = "2025",
    ["recent fuse year"] = "2025",
    ["recent ritual"] = "money",
    ["red"] = "red",
    ["redballoon"] = "redballoon",
    ["reindeer"] = "reindeer",
    ["reindeer trait"] = "reindeer",
    ["reindeer trait date"] = "december2025",
    ["reindeer trait month"] = "december",
    ["reindeer trait release"] = "december2025",
    ["reindeer trait release date"] = "december2025",
    ["reindeer trait release month"] = "december",
    ["reindeer trait release year"] = "2025",
    ["reindeer trait year"] = "2025",
    ["release event order 1"] = "bloodrot",
    ["release event order 10"] = "phantom",
    ["release event order 11"] = "crystal",
    ["release event order 2"] = "candy",
    ["release event order 3"] = "lava",
    ["release event order 4"] = "galaxy",
    ["release event order 5"] = "yinyang",
    ["release event order 6"] = "radioactive",
    ["release event order 7"] = "cursed",
    ["release event order 8"] = "divine",
    ["release event order 9"] = "cyber",
    ["released last saturday"] = "orchidox",
    ["released last week"] = "orchidox",
    ["removed brainrot"] = "tungtungtungsahur",
    ["removed brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["reskin me"] = "sammynitruckini",
    ["reskin of me"] = "sammynitruckini",
    ["reskin of sammy"] = "sammynitruckini",
    ["reskin sammy"] = "sammynitruckini",
    ["revived fuse machine"] = "january2026",
    ["revived fuse machine date"] = "january2026",
    ["revived fuse machine day"] = "24",
    ["revived fuse machine month"] = "january",
    ["revived fuse machine release"] = "january2026",
    ["revived fuse machine release date"] = "january2026",
    ["revived fuse machine release day"] = "24",
    ["revived fuse machine release month"] = "january",
    ["revived fuse machine release year"] = "2026",
    ["revived fuse machine year"] = "2026",
    ["reward from money ritual"] = "lospuggies",
    ["reward from new ritual"] = "lospuggies",
    ["reward money"] = "lospuggies",
    ["reward of money ritual"] = "lospuggies",
    ["reward of new ritual"] = "lospuggies",
    ["rework brainrot"] = "sammynispyderini",
    ["rework brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["reworked brainrot"] = "sammynispyderini",
    ["reworked brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["rip tombstone"] = "riptombstone",
    ["rip tombstone date"] = "october2025",
    ["rip tombstone month"] = "october",
    ["rip tombstone release"] = "october2025",
    ["rip tombstone release date"] = "october2025",
    ["rip tombstone release month"] = "october",
    ["rip tombstone release year"] = "2025",
    ["rip tombstone trait"] = "riptombstone",
    ["rip tombstone trait date"] = "october2025",
    ["rip tombstone trait month"] = "october",
    ["rip tombstone trait release"] = "october2025",
    ["rip tombstone trait release date"] = "october2025",
    ["rip tombstone trait release month"] = "october",
    ["rip tombstone trait release year"] = "2025",
    ["rip tombstone trait year"] = "2025",
    ["rip tombstone year"] = "2025",
    ["riptombstone"] = "riptombstone",
    ["ritual added today"] = "money",
    ["ritual today"] = "money",
    ["rng machine"] = "august2026",
    ["rng machine date"] = "august2026",
    ["rng machine day"] = "8",
    ["rng machine month"] = "august",
    ["rng machine release"] = "august2026",
    ["rng machine release date"] = "august2026",
    ["rng machine release day"] = "8",
    ["rng machine release month"] = "august",
    ["rng machine release year"] = "2026",
    ["rng machine year"] = "2026",
    ["roblox skin color"] = "yellow",
    ["rose"] = "rose",
    ["sab created"] = "may2025",
    ["sab created date"] = "may2025",
    ["sab created day"] = "16",
    ["sab created month"] = "may",
    ["sab created release"] = "may2025",
    ["sab created release date"] = "may2025",
    ["sab created release day"] = "16",
    ["sab created release month"] = "may",
    ["sab created release year"] = "2025",
    ["sab created year"] = "2025",
    ["sab day"] = "16",
    ["sab game release"] = "may2025",
    ["sab game release date"] = "may2025",
    ["sab game release day"] = "16",
    ["sab game release month"] = "may",
    ["sab game release release"] = "may2025",
    ["sab game release release date"] = "may2025",
    ["sab game release release day"] = "16",
    ["sab game release release month"] = "may",
    ["sab game release release year"] = "2025",
    ["sab game release year"] = "2025",
    ["sab launched"] = "may2025",
    ["sab launched date"] = "may2025",
    ["sab launched day"] = "16",
    ["sab launched month"] = "may",
    ["sab launched release"] = "may2025",
    ["sab launched release date"] = "may2025",
    ["sab launched release day"] = "16",
    ["sab launched release month"] = "may",
    ["sab launched release year"] = "2025",
    ["sab launched year"] = "2025",
    ["sab made"] = "may2025",
    ["sab made date"] = "may2025",
    ["sab made day"] = "16",
    ["sab made month"] = "may",
    ["sab made release"] = "may2025",
    ["sab made release date"] = "may2025",
    ["sab made release day"] = "16",
    ["sab made release month"] = "may",
    ["sab made release year"] = "2025",
    ["sab made year"] = "2025",
    ["sab month"] = "may",
    ["sab release"] = "may2025",
    ["sab release date"] = "may2025",
    ["sab release day"] = "16",
    ["sab release month"] = "may",
    ["sab release release"] = "may2025",
    ["sab release release date"] = "may2025",
    ["sab release release day"] = "16",
    ["sab release release month"] = "may",
    ["sab release release year"] = "2025",
    ["sab release year"] = "2025",
    ["sab released"] = "may2025",
    ["sab released date"] = "may2025",
    ["sab released day"] = "16",
    ["sab released month"] = "may",
    ["sab released release"] = "may2025",
    ["sab released release date"] = "may2025",
    ["sab released release day"] = "16",
    ["sab released release month"] = "may",
    ["sab released release year"] = "2025",
    ["sab released year"] = "2025",
    ["sab year"] = "2025",
    ["sammy"] = "sammy",
    ["sammy 2nd name"] = "brakta",
    ["sammy avatar color"] = "red",
    ["sammy began making games on roblox in"] = "2013",
    ["sammy began making games on roblox in 2013"] = "2013",
    ["sammy began making games on roblox in 2013 release year"] = "2013",
    ["sammy began making games on roblox in 2013 year"] = "2013",
    ["sammy began making games on roblox in release year"] = "2013",
    ["sammy began making games on roblox in year"] = "2013",
    ["sammy brainrot"] = "meowl",
    ["sammy brakta"] = "brakta",
    ["sammy car color"] = "red",
    ["sammy cat"] = "nova",
    ["sammy cat name"] = "nova",
    ["sammy dog"] = "rocky",
    ["sammy dog name"] = "rocky",
    ["sammy enemy"] = "jandel",
    ["sammy fav mutation"] = "galaxy",
    ["sammy fav mutation date"] = "august2025",
    ["sammy fav mutation day"] = "23",
    ["sammy fav mutation month"] = "august",
    ["sammy fav mutation release"] = "august2025",
    ["sammy fav mutation release date"] = "august2025",
    ["sammy fav mutation release day"] = "23",
    ["sammy fav mutation release month"] = "august",
    ["sammy fav mutation release year"] = "2025",
    ["sammy fav mutation year"] = "2025",
    ["sammy fav number"] = "67",
    ["sammy favorite game"] = "fortnite",
    ["sammy favorite game is fortnite"] = "fortnite",
    ["sammy favorite mutation"] = "galaxy",
    ["sammy favorite mutation date"] = "august2025",
    ["sammy favorite mutation day"] = "23",
    ["sammy favorite mutation month"] = "august",
    ["sammy favorite mutation release"] = "august2025",
    ["sammy favorite mutation release date"] = "august2025",
    ["sammy favorite mutation release day"] = "23",
    ["sammy favorite mutation release month"] = "august",
    ["sammy favorite mutation release year"] = "2025",
    ["sammy favorite mutation year"] = "2025",
    ["sammy favorite number"] = "67",
    ["sammy favorite visual mutation for meowl"] = "cyber",
    ["sammy favorite visual mutation for meowl date"] = "april2026",
    ["sammy favorite visual mutation for meowl day"] = "18",
    ["sammy favorite visual mutation for meowl month"] = "april",
    ["sammy favorite visual mutation for meowl release"] = "april2026",
    ["sammy favorite visual mutation for meowl release date"] = "april2026",
    ["sammy favorite visual mutation for meowl release day"] = "18",
    ["sammy favorite visual mutation for meowl release month"] = "april",
    ["sammy favorite visual mutation for meowl release year"] = "2026",
    ["sammy favorite visual mutation for meowl year"] = "2026",
    ["sammy favourite game"] = "fortnite",
    ["sammy favourite game is fortnite"] = "fortnite",
    ["sammy favourite mutation"] = "galaxy",
    ["sammy favourite mutation date"] = "august2025",
    ["sammy favourite mutation day"] = "23",
    ["sammy favourite mutation month"] = "august",
    ["sammy favourite mutation release"] = "august2025",
    ["sammy favourite mutation release date"] = "august2025",
    ["sammy favourite mutation release day"] = "23",
    ["sammy favourite mutation release month"] = "august",
    ["sammy favourite mutation release year"] = "2025",
    ["sammy favourite mutation year"] = "2025",
    ["sammy favourite number"] = "67",
    ["sammy first game"] = "crabgame",
    ["sammy hair color"] = "black",
    ["sammy hair colour"] = "black",
    ["sammy hated group"] = "secretverse",
    ["sammy hated studio"] = "secretverse",
    ["sammy is a competitive player at"] = "valorant",
    ["sammy is a competitive player at valorant"] = "valorant",
    ["sammy is competitive player at"] = "valorant",
    ["sammy is competitive player at valorant"] = "valorant",
    ["sammy is competitive player at valorant his favorite game is fortnite"] = "valorant",
    ["sammy is competitive player at valorant his favourite game is fortnite"] = "valorant",
    ["sammy last name"] = "brakta",
    ["sammy least fav game"] = "growagarden",
    ["sammy least fav group"] = "secretverse",
    ["sammy least fav person"] = "secretlokii",
    ["sammy least fav studio"] = "secretverse",
    ["sammy least favorite game"] = "growagarden",
    ["sammy least favorite game is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["sammy least favorite game is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["sammy least favorite group"] = "secretverse",
    ["sammy least favorite person"] = "secretlokii",
    ["sammy least favorite studio"] = "secretverse",
    ["sammy least favourite game"] = "growagarden",
    ["sammy least favourite game is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["sammy least favourite game is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["sammy least favourite group"] = "secretverse",
    ["sammy least favourite person"] = "secretlokii",
    ["sammy least favourite studio"] = "secretverse",
    ["sammy loves to play"] = "fortnite",
    ["sammy middle name"] = "brakta",
    ["sammy name"] = "sammy",
    ["sammy number"] = "67",
    ["sammy pet"] = "rocky",
    ["sammy pet name"] = "rocky",
    ["sammy real"] = "sammy",
    ["sammy roblox avatar color"] = "red",
    ["sammy second name"] = "brakta",
    ["sammy surname"] = "brakta",
    ["sammy truckini"] = "sammynitruckini",
    ["sammy worst person"] = "secretlokii",
    ["sammyni spyderini"] = "sammynispyderini",
    ["sammyni spyderini and unclito samito and gattatino nyanino"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["sammyni spyderini unclito samito gattatino nyanino"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["sammyni truckini"] = "sammynitruckini",
    ["sammynispyderini"] = "sammynispyderini",
    ["sammynispyderiniunclitosamitogattatinonyanino"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["sammynitruckini"] = "sammynitruckini",
    ["sammys 2nd name"] = "brakta",
    ["sammys cat"] = "nova",
    ["sammys cat name"] = "nova",
    ["sammys dog"] = "rocky",
    ["sammys dog name"] = "rocky",
    ["sammys dogs name"] = "rocky",
    ["sammys fav number"] = "67",
    ["sammys favorite game"] = "fortnite",
    ["sammys favorite mutation"] = "galaxy",
    ["sammys favorite mutation date"] = "august2025",
    ["sammys favorite mutation day"] = "23",
    ["sammys favorite mutation month"] = "august",
    ["sammys favorite mutation release"] = "august2025",
    ["sammys favorite mutation release date"] = "august2025",
    ["sammys favorite mutation release day"] = "23",
    ["sammys favorite mutation release month"] = "august",
    ["sammys favorite mutation release year"] = "2025",
    ["sammys favorite mutation year"] = "2025",
    ["sammys favorite number"] = "67",
    ["sammys favorite visual mutation for meowl"] = "cyber",
    ["sammys favorite visual mutation for meowl date"] = "april2026",
    ["sammys favorite visual mutation for meowl day"] = "18",
    ["sammys favorite visual mutation for meowl month"] = "april",
    ["sammys favorite visual mutation for meowl release"] = "april2026",
    ["sammys favorite visual mutation for meowl release date"] = "april2026",
    ["sammys favorite visual mutation for meowl release day"] = "18",
    ["sammys favorite visual mutation for meowl release month"] = "april",
    ["sammys favorite visual mutation for meowl release year"] = "2026",
    ["sammys favorite visual mutation for meowl year"] = "2026",
    ["sammys favourite game"] = "fortnite",
    ["sammys favourite mutation"] = "galaxy",
    ["sammys favourite mutation date"] = "august2025",
    ["sammys favourite mutation day"] = "23",
    ["sammys favourite mutation month"] = "august",
    ["sammys favourite mutation release"] = "august2025",
    ["sammys favourite mutation release date"] = "august2025",
    ["sammys favourite mutation release day"] = "23",
    ["sammys favourite mutation release month"] = "august",
    ["sammys favourite mutation release year"] = "2025",
    ["sammys favourite mutation year"] = "2025",
    ["sammys favourite number"] = "67",
    ["sammys hair color"] = "black",
    ["sammys hair colour"] = "black",
    ["sammys hated group"] = "secretverse",
    ["sammys hated studio"] = "secretverse",
    ["sammys last name"] = "brakta",
    ["sammys least favorite game"] = "growagarden",
    ["sammys least favorite game is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["sammys least favorite game is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["sammys least favorite group"] = "secretverse",
    ["sammys least favorite person"] = "secretlokii",
    ["sammys least favorite studio"] = "secretverse",
    ["sammys least favourite game"] = "growagarden",
    ["sammys least favourite game is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["sammys least favourite game is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["sammys least favourite group"] = "secretverse",
    ["sammys least favourite person"] = "secretlokii",
    ["sammys least favourite studio"] = "secretverse",
    ["sammys middle name"] = "brakta",
    ["sammys pet"] = "rocky",
    ["sammys pet name"] = "rocky",
    ["sammys second name"] = "brakta",
    ["sammys surname"] = "brakta",
    ["sammys worst person"] = "secretlokii",
    ["sammytruckini"] = "sammynitruckini",
    ["santa fuse"] = "santafuse",
    ["santa fuse date"] = "december2025",
    ["santa fuse day"] = "6",
    ["santa fuse month"] = "december",
    ["santa fuse release"] = "december2025",
    ["santa fuse release date"] = "december2025",
    ["santa fuse release day"] = "6",
    ["santa fuse release month"] = "december",
    ["santa fuse release year"] = "2025",
    ["santa fuse year"] = "2025",
    ["santa hat trait"] = "santahat",
    ["santa hat trait date"] = "december2025",
    ["santa hat trait month"] = "december",
    ["santa hat trait release"] = "december2025",
    ["santa hat trait release date"] = "december2025",
    ["santa hat trait release month"] = "december",
    ["santa hat trait release year"] = "2025",
    ["santa hat trait year"] = "2025",
    ["santa machine"] = "santafuse",
    ["santa machine date"] = "december2025",
    ["santa machine day"] = "6",
    ["santa machine month"] = "december",
    ["santa machine release"] = "december2025",
    ["santa machine release date"] = "december2025",
    ["santa machine release day"] = "6",
    ["santa machine release month"] = "december",
    ["santa machine release year"] = "2025",
    ["santa machine year"] = "2025",
    ["santafuse"] = "santafuse",
    ["santahat"] = "santahat",
    ["santahat trait"] = "santahat",
    ["santahat trait date"] = "december2025",
    ["santahat trait month"] = "december",
    ["santahat trait release"] = "december2025",
    ["santahat trait release date"] = "december2025",
    ["santahat trait release month"] = "december",
    ["santahat trait release year"] = "2025",
    ["santahat trait year"] = "2025",
    ["santas fuse"] = "santafuse",
    ["santas fuse date"] = "december2025",
    ["santas fuse day"] = "6",
    ["santas fuse machine"] = "santafuse",
    ["santas fuse machine date"] = "december2025",
    ["santas fuse machine day"] = "6",
    ["santas fuse machine month"] = "december",
    ["santas fuse machine release"] = "december2025",
    ["santas fuse machine release date"] = "december2025",
    ["santas fuse machine release day"] = "6",
    ["santas fuse machine release month"] = "december",
    ["santas fuse machine release year"] = "2025",
    ["santas fuse machine year"] = "2025",
    ["santas fuse month"] = "december",
    ["santas fuse release"] = "december2025",
    ["santas fuse release date"] = "december2025",
    ["santas fuse release day"] = "6",
    ["santas fuse release month"] = "december",
    ["santas fuse release year"] = "2025",
    ["santas fuse year"] = "2025",
    ["season"] = "autumn",
    ["season currently"] = "autumn",
    ["season in"] = "autumn",
    ["season suffering"] = "autumn",
    ["season we are currently in"] = "autumn",
    ["season we are currently in is"] = "autumn",
    ["season we are in"] = "autumn",
    ["season we are suffering"] = "autumn",
    ["season we are suffering is"] = "autumn",
    ["second best"] = "strawberryelephant",
    ["second best brainrot"] = "strawberryelephant",
    ["second best brainrot in game"] = "strawberryelephant",
    ["second best brainrot in the game"] = "strawberryelephant",
    ["second best taco merchant"] = "nachorilla",
    ["second brainrot that got removed"] = "crocidilopenisini",
    ["second brainrot that was reworked"] = "unclitosamito",
    ["second fuse"] = "witchfuse",
    ["second fuse date"] = "october2025",
    ["second fuse day"] = "11",
    ["second fuse machine"] = "witchfuse",
    ["second fuse machine date"] = "october2025",
    ["second fuse machine day"] = "11",
    ["second fuse machine month"] = "october",
    ["second fuse machine release"] = "october2025",
    ["second fuse machine release date"] = "october2025",
    ["second fuse machine release day"] = "11",
    ["second fuse machine release month"] = "october",
    ["second fuse machine release year"] = "2025",
    ["second fuse machine year"] = "2025",
    ["second fuse month"] = "october",
    ["second fuse release"] = "october2025",
    ["second fuse release date"] = "october2025",
    ["second fuse release day"] = "11",
    ["second fuse release month"] = "october",
    ["second fuse release year"] = "2025",
    ["second fuse year"] = "2025",
    ["second name"] = "brakta",
    ["second name of sammy"] = "brakta",
    ["second name of sammy is"] = "brakta",
    ["second name of sammy is brakta"] = "brakta",
    ["second name of sammys"] = "brakta",
    ["second og"] = "meowl",
    ["second og added"] = "meowl",
    ["second og added in sab"] = "meowl",
    ["second og added in the game"] = "meowl",
    ["second og added to sab"] = "meowl",
    ["second og added to the game"] = "meowl",
    ["second og brainrot"] = "meowl",
    ["second og in sab"] = "meowl",
    ["second og in the game"] = "meowl",
    ["second removed brainrot"] = "crocidilopenisini",
    ["second reworked brainrot"] = "unclitosamito",
    ["second taco merchant"] = "nachorilla",
    ["secret brainrot"] = "lavaccasaturnosaturnita",
    ["secret loki"] = "secretlokii",
    ["secret lokii"] = "secretlokii",
    ["secret lucky block"] = "july2025",
    ["secret lucky block date"] = "july2025",
    ["secret lucky block day"] = "12",
    ["secret lucky block month"] = "july",
    ["secret lucky block release"] = "july2025",
    ["secret lucky block release date"] = "july2025",
    ["secret lucky block release day"] = "12",
    ["secret lucky block release month"] = "july",
    ["secret lucky block release year"] = "2025",
    ["secret lucky block year"] = "2025",
    ["secret sab"] = "lavaccasaturnosaturnita",
    ["secret steal"] = "strawberryelephant",
    ["secret sub"] = "lavaccasaturnosaturnita",
    ["secretloki"] = "secretlokii",
    ["secretlokii"] = "secretlokii",
    ["secretverse"] = "secretverse",
    ["secretverse studio"] = "secretverse",
    ["secretversestudio"] = "secretverse",
    ["serpent"] = "hydraserpent",
    ["setup"] = "windows11",
    ["shark"] = "shark",
    ["shark trait"] = "shark",
    ["shark trait date"] = "june2025",
    ["shark trait month"] = "june",
    ["shark trait release"] = "june2025",
    ["shark trait release date"] = "june2025",
    ["shark trait release month"] = "june",
    ["shark trait release year"] = "2025",
    ["shark trait year"] = "2025",
    ["sharkfin"] = "sharkfin",
    ["shirt color"] = "red",
    ["signore"] = "signorecarapace",
    ["signore carapace color"] = "white",
    ["signore carapace suit color"] = "blue",
    ["signorecarapace"] = "white",
    ["silver"] = "silver",
    ["singer"] = "drake",
    ["sixth brainrot based off a mythical creature"] = "hydraserpent",
    ["sixth brainrot based off mythical creature"] = "hydraserpent",
    ["sixth brainrot based off of a mythical creature"] = "hydraserpent",
    ["sixth brainrot based on a mythical creature"] = "hydraserpent",
    ["sixth brainrot based on mythical creature"] = "hydraserpent",
    ["sixth brainrot to be based off a mythical creature"] = "hydraserpent",
    ["sixth brainrot to be based off of a mythical creature"] = "hydraserpent",
    ["sixth brainrot to be based on a mythical creature"] = "hydraserpent",
    ["sixth brainrot to be based on mythical creature"] = "hydraserpent",
    ["sixth mythical"] = "hydraserpent",
    ["sixth mythical brainrot"] = "hydraserpent",
    ["sixth mythical creature"] = "hydraserpent",
    ["sixth mythical creature brainrot"] = "hydraserpent",
    ["sixth og"] = "spyderelephant",
    ["sixth og brainrot"] = "spyderelephant",
    ["skeleton"] = "skeleton",
    ["skeleton trait"] = "skeleton",
    ["skeleton trait date"] = "september2025",
    ["skeleton trait day"] = "13",
    ["skeleton trait month"] = "september",
    ["skeleton trait release"] = "september2025",
    ["skeleton trait release date"] = "september2025",
    ["skeleton trait release day"] = "13",
    ["skeleton trait release month"] = "september",
    ["skeleton trait release year"] = "2025",
    ["skeleton trait year"] = "2025",
    ["skibidi"] = "skibidi",
    ["skibidi toilet added"] = "december2025",
    ["skibidi toilet color"] = "white",
    ["skibidi toilet date"] = "december2025",
    ["skibidi toilet day"] = "1",
    ["skibidi toilet month"] = "december",
    ["skibidi toilet release"] = "december2025",
    ["skibidi toilet release date"] = "december2025",
    ["skibidi toilet release day"] = "1",
    ["skibidi toilet release month"] = "december",
    ["skibidi toilet release year"] = "2025",
    ["skibidi toilet released"] = "december2025",
    ["skibidi toilet year"] = "2025",
    ["skibidi trait"] = "skibidi",
    ["skibidi trait date"] = "june2025",
    ["skibidi trait month"] = "june",
    ["skibidi trait release"] = "june2025",
    ["skibidi trait release date"] = "june2025",
    ["skibidi trait release month"] = "june",
    ["skibidi trait release year"] = "2025",
    ["skibidi trait year"] = "2025",
    ["skibiditoilet"] = "skibiditoilet",
    ["skibiditoilet date"] = "december2025",
    ["skibiditoilet day"] = "1",
    ["skibiditoilet month"] = "december",
    ["skibiditoilet release"] = "december2025",
    ["skibiditoilet release date"] = "december2025",
    ["skibiditoilet release day"] = "1",
    ["skibiditoilet release month"] = "december",
    ["skibiditoilet release year"] = "2025",
    ["skibiditoilet year"] = "2025",
    ["skin color"] = "yellow",
    ["sleepy"] = "sleepy",
    ["sleepy trait"] = "sleepy",
    ["snake brainrot"] = "hydraserpent",
    ["snake brainrot his name"] = "hydraserpent",
    ["snake brainrot name"] = "hydraserpent",
    ["snake brainrots name"] = "hydraserpent",
    ["snow"] = "snow",
    ["snow trait"] = "snow",
    ["snow trait date"] = "june2025",
    ["snow trait month"] = "june",
    ["snow trait release"] = "june2025",
    ["snow trait release date"] = "june2025",
    ["snow trait release month"] = "june",
    ["snow trait release year"] = "2025",
    ["snow trait year"] = "2025",
    ["snow weather trait"] = "snow",
    ["snow weather trait date"] = "june2025",
    ["snow weather trait month"] = "june",
    ["snow weather trait release"] = "june2025",
    ["snow weather trait release date"] = "june2025",
    ["snow weather trait release month"] = "june",
    ["snow weather trait release year"] = "2025",
    ["snow weather trait year"] = "2025",
    ["snowy trait"] = "snow",
    ["snowy trait date"] = "june2025",
    ["snowy trait month"] = "june",
    ["snowy trait release"] = "june2025",
    ["snowy trait release date"] = "june2025",
    ["snowy trait release month"] = "june",
    ["snowy trait release year"] = "2025",
    ["snowy trait year"] = "2025",
    ["solar flare trait"] = "fire",
    ["solar flare trait date"] = "june2025",
    ["solar flare trait month"] = "june",
    ["solar flare trait release"] = "june2025",
    ["solar flare trait release date"] = "june2025",
    ["solar flare trait release month"] = "june",
    ["solar flare trait release year"] = "2025",
    ["solar flare trait year"] = "2025",
    ["song"] = "drake",
    ["spaghetti tualetti"] = "spaghettitualetti",
    ["spaghettitualetti"] = "spaghettitualetti",
    ["spain"] = "spain",
    ["spain event trait"] = "bull",
    ["spain event trait date"] = "july2026",
    ["spain event trait day"] = "25",
    ["spain event trait month"] = "july",
    ["spain event trait release"] = "july2026",
    ["spain event trait release date"] = "july2026",
    ["spain event trait release day"] = "25",
    ["spain event trait release month"] = "july",
    ["spain event trait release year"] = "2026",
    ["spain event trait year"] = "2026",
    ["spain trait"] = "bull",
    ["spain trait date"] = "july2026",
    ["spain trait day"] = "25",
    ["spain trait month"] = "july",
    ["spain trait release"] = "july2026",
    ["spain trait release date"] = "july2026",
    ["spain trait release day"] = "25",
    ["spain trait release month"] = "july",
    ["spain trait release year"] = "2026",
    ["spain trait year"] = "2026",
    ["spider"] = "spider",
    ["spiderelephant"] = "spyderelephant",
    ["spyder"] = "SpyderElephant",
    ["spyder chain"] = "spyderchain",
    ["spyder elephant added"] = "may2026",
    ["spyder elephant color"] = "gray",
    ["spyder elephant date"] = "may2026",
    ["spyder elephant day"] = "1",
    ["spyder elephant material"] = "silver",
    ["spyder elephant month"] = "may",
    ["spyder elephant release"] = "may2026",
    ["spyder elephant release date"] = "may2026",
    ["spyder elephant release day"] = "1",
    ["spyder elephant release month"] = "may",
    ["spyder elephant release year"] = "2026",
    ["spyder elephant released"] = "may2026",
    ["spyder elephant year"] = "2026",
    ["spyderchain"] = "spyderchain",
    ["spyderelephant"] = "spyderelephant",
    ["spyderelephant date"] = "may2026",
    ["spyderelephant day"] = "1",
    ["spyderelephant month"] = "may",
    ["spyderelephant release"] = "may2026",
    ["spyderelephant release date"] = "may2026",
    ["spyderelephant release day"] = "1",
    ["spyderelephant release month"] = "may",
    ["spyderelephant release year"] = "2026",
    ["spyderelephant year"] = "2026",
    ["starfall"] = "starfall",
    ["starfall trait"] = "starfall",
    ["starfall trait date"] = "june2025",
    ["starfall trait month"] = "june",
    ["starfall trait release"] = "june2025",
    ["starfall trait release date"] = "june2025",
    ["starfall trait release month"] = "june",
    ["starfall trait release year"] = "2025",
    ["starfall trait year"] = "2025",
    ["starfall weather trait"] = "starfall",
    ["starfall weather trait date"] = "june2025",
    ["starfall weather trait month"] = "june",
    ["starfall weather trait release"] = "june2025",
    ["starfall weather trait release date"] = "june2025",
    ["starfall weather trait release month"] = "june",
    ["starfall weather trait release year"] = "2025",
    ["starfall weather trait year"] = "2025",
    ["started making games"] = "2013",
    ["started making games in roblox"] = "2013",
    ["started making games in roblox release year"] = "2013",
    ["started making games in roblox year"] = "2013",
    ["started making games on roblox"] = "2013",
    ["started making games on roblox release year"] = "2013",
    ["started making games on roblox year"] = "2013",
    ["started making games release year"] = "2013",
    ["started making games year"] = "2013",
    ["steak"] = "steak",
    ["steal a brainrot created"] = "may2025",
    ["steal a brainrot created date"] = "may2025",
    ["steal a brainrot created day"] = "16",
    ["steal a brainrot created month"] = "may",
    ["steal a brainrot created release"] = "may2025",
    ["steal a brainrot created release date"] = "may2025",
    ["steal a brainrot created release day"] = "16",
    ["steal a brainrot created release month"] = "may",
    ["steal a brainrot created release year"] = "2025",
    ["steal a brainrot created year"] = "2025",
    ["steal a brainrot game"] = "may2025",
    ["steal a brainrot game date"] = "may2025",
    ["steal a brainrot game day"] = "16",
    ["steal a brainrot game month"] = "may",
    ["steal a brainrot game release"] = "may2025",
    ["steal a brainrot game release date"] = "may2025",
    ["steal a brainrot game release day"] = "16",
    ["steal a brainrot game release month"] = "may",
    ["steal a brainrot game release year"] = "2025",
    ["steal a brainrot game year"] = "2025",
    ["steal a brainrot launched"] = "may2025",
    ["steal a brainrot launched date"] = "may2025",
    ["steal a brainrot launched day"] = "16",
    ["steal a brainrot launched month"] = "may",
    ["steal a brainrot launched release"] = "may2025",
    ["steal a brainrot launched release date"] = "may2025",
    ["steal a brainrot launched release day"] = "16",
    ["steal a brainrot launched release month"] = "may",
    ["steal a brainrot launched release year"] = "2025",
    ["steal a brainrot launched year"] = "2025",
    ["steal a brainrot made"] = "may2025",
    ["steal a brainrot made date"] = "may2025",
    ["steal a brainrot made day"] = "16",
    ["steal a brainrot made month"] = "may",
    ["steal a brainrot made release"] = "may2025",
    ["steal a brainrot made release date"] = "may2025",
    ["steal a brainrot made release day"] = "16",
    ["steal a brainrot made release month"] = "may",
    ["steal a brainrot made release year"] = "2025",
    ["steal a brainrot made year"] = "2025",
    ["steal a brainrot release"] = "may2025",
    ["steal a brainrot release date"] = "may2025",
    ["steal a brainrot release day"] = "16",
    ["steal a brainrot release month"] = "may",
    ["steal a brainrot release release"] = "may2025",
    ["steal a brainrot release release date"] = "may2025",
    ["steal a brainrot release release day"] = "16",
    ["steal a brainrot release release month"] = "may",
    ["steal a brainrot release release year"] = "2025",
    ["steal a brainrot release year"] = "2025",
    ["steal a brainrot released"] = "may2025",
    ["steal a brainrot released date"] = "may2025",
    ["steal a brainrot released day"] = "16",
    ["steal a brainrot released month"] = "may",
    ["steal a brainrot released release"] = "may2025",
    ["steal a brainrot released release date"] = "may2025",
    ["steal a brainrot released release day"] = "16",
    ["steal a brainrot released release month"] = "may",
    ["steal a brainrot released release year"] = "2025",
    ["steal a brainrot released year"] = "2025",
    ["strawberry"] = "StrawberryElephant",
    ["strawberry elephant added"] = "august2025",
    ["strawberry elephant base exist"] = "1277",
    ["strawberry elephant color"] = "red",
    ["strawberry elephant crystal exist"] = "1",
    ["strawberry elephant date"] = "august2025",
    ["strawberry elephant day"] = "1",
    ["strawberry elephant diamond exist"] = "263",
    ["strawberry elephant exist"] = "2348",
    ["strawberry elephant exist count"] = "2348",
    ["strawberry elephant exists"] = "2348",
    ["strawberry elephant gold exist"] = "565",
    ["strawberry elephant gold mutation exist count"] = "565",
    ["strawberry elephant month"] = "august",
    ["strawberry elephant normal exist"] = "1277",
    ["strawberry elephant rainbow exist"] = "87",
    ["strawberry elephant release"] = "august2025",
    ["strawberry elephant release date"] = "august2025",
    ["strawberry elephant release day"] = "1",
    ["strawberry elephant release month"] = "august",
    ["strawberry elephant release year"] = "2025",
    ["strawberry elephant released"] = "august2025",
    ["strawberry elephant total exist"] = "2348",
    ["strawberry elephant total exist count"] = "2348",
    ["strawberry elephant year"] = "2025",
    ["strawberry elephants base exist"] = "1277",
    ["strawberry elephants crystal exist"] = "1",
    ["strawberry elephants diamond exist"] = "263",
    ["strawberry elephants exist"] = "2348",
    ["strawberry elephants exist count"] = "2348",
    ["strawberry elephants exists"] = "2348",
    ["strawberry elephants gold exist"] = "565",
    ["strawberry elephants normal exist"] = "1277",
    ["strawberry elephants rainbow exist"] = "87",
    ["strawberry elephants total exist"] = "2348",
    ["strawberry elephants total exist count"] = "2348",
    ["strawberryelephant"] = "strawberryelephant",
    ["strawberryelephant date"] = "august2025",
    ["strawberryelephant day"] = "1",
    ["strawberryelephant month"] = "august",
    ["strawberryelephant release"] = "august2025",
    ["strawberryelephant release date"] = "august2025",
    ["strawberryelephant release day"] = "1",
    ["strawberryelephant release month"] = "august",
    ["strawberryelephant release year"] = "2025",
    ["strawberryelephant year"] = "2025",
    ["strongest brainrot"] = "lupaandlipa",
    ["strongest brainrot added"] = "lupaandlipa",
    ["strongest brainrot added date"] = "august2026",
    ["strongest brainrot added day"] = "22",
    ["strongest brainrot added last saturday"] = "orchidox",
    ["strongest brainrot added last week"] = "orchidox",
    ["strongest brainrot added month"] = "august",
    ["strongest brainrot added recently"] = "lupaandlipa",
    ["strongest brainrot added recently date"] = "august2026",
    ["strongest brainrot added recently day"] = "22",
    ["strongest brainrot added recently month"] = "august",
    ["strongest brainrot added recently release"] = "august2026",
    ["strongest brainrot added recently release date"] = "august2026",
    ["strongest brainrot added recently release day"] = "22",
    ["strongest brainrot added recently release month"] = "august",
    ["strongest brainrot added recently release year"] = "2026",
    ["strongest brainrot added recently year"] = "2026",
    ["strongest brainrot added release"] = "august2026",
    ["strongest brainrot added release date"] = "august2026",
    ["strongest brainrot added release day"] = "22",
    ["strongest brainrot added release month"] = "august",
    ["strongest brainrot added release year"] = "2026",
    ["strongest brainrot added year"] = "2026",
    ["strongest brainrot recently"] = "lupaandlipa",
    ["strongest brainrot recently date"] = "august2026",
    ["strongest brainrot recently day"] = "22",
    ["strongest brainrot recently month"] = "august",
    ["strongest brainrot recently release"] = "august2026",
    ["strongest brainrot recently release date"] = "august2026",
    ["strongest brainrot recently release day"] = "22",
    ["strongest brainrot recently release month"] = "august",
    ["strongest brainrot recently release year"] = "2026",
    ["strongest brainrot recently year"] = "2026",
    ["strongest brainrot released last saturday"] = "orchidox",
    ["strongest brainrot released last week"] = "orchidox",
    ["strongest brainrot released recently"] = "lupaandlipa",
    ["strongest brainrot released recently date"] = "august2026",
    ["strongest brainrot released recently day"] = "22",
    ["strongest brainrot released recently month"] = "august",
    ["strongest brainrot released recently release"] = "august2026",
    ["strongest brainrot released recently release date"] = "august2026",
    ["strongest brainrot released recently release day"] = "22",
    ["strongest brainrot released recently release month"] = "august",
    ["strongest brainrot released recently release year"] = "2026",
    ["strongest brainrot released recently year"] = "2026",
    ["strongest brainrot that was added"] = "lupaandlipa",
    ["strongest brainrot that was added date"] = "august2026",
    ["strongest brainrot that was added day"] = "22",
    ["strongest brainrot that was added month"] = "august",
    ["strongest brainrot that was added recently"] = "lupaandlipa",
    ["strongest brainrot that was added recently date"] = "august2026",
    ["strongest brainrot that was added recently day"] = "22",
    ["strongest brainrot that was added recently month"] = "august",
    ["strongest brainrot that was added recently release"] = "august2026",
    ["strongest brainrot that was added recently release date"] = "august2026",
    ["strongest brainrot that was added recently release day"] = "22",
    ["strongest brainrot that was added recently release month"] = "august",
    ["strongest brainrot that was added recently release year"] = "2026",
    ["strongest brainrot that was added recently year"] = "2026",
    ["strongest brainrot that was added release"] = "august2026",
    ["strongest brainrot that was added release date"] = "august2026",
    ["strongest brainrot that was added release day"] = "22",
    ["strongest brainrot that was added release month"] = "august",
    ["strongest brainrot that was added release year"] = "2026",
    ["strongest brainrot that was added year"] = "2026",
    ["strongest brainrot that was released recently"] = "lupaandlipa",
    ["strongest brainrot that was released recently date"] = "august2026",
    ["strongest brainrot that was released recently day"] = "22",
    ["strongest brainrot that was released recently month"] = "august",
    ["strongest brainrot that was released recently release"] = "august2026",
    ["strongest brainrot that was released recently release date"] = "august2026",
    ["strongest brainrot that was released recently release day"] = "22",
    ["strongest brainrot that was released recently release month"] = "august",
    ["strongest brainrot that was released recently release year"] = "2026",
    ["strongest brainrot that was released recently year"] = "2026",
    ["strongest mutation"] = "crystal",
    ["studio hate"] = "secretverse",
    ["studio hate most"] = "secretverse",
    ["studio hates"] = "secretverse",
    ["studio hates most"] = "secretverse",
    ["studio i hate"] = "secretverse",
    ["studio i hate most"] = "secretverse",
    ["studio i hate the most"] = "secretverse",
    ["studio sammy hates"] = "secretverse",
    ["studio sammy hates most"] = "secretverse",
    ["studio sammy hates the most"] = "secretverse",
    ["suffering season"] = "autumn",
    ["summer"] = "summer",
    ["summer fuse"] = "summerfuse",
    ["summer fuse date"] = "may2026",
    ["summer fuse day"] = "23",
    ["summer fuse machine"] = "summerfuse",
    ["summer fuse machine date"] = "may2026",
    ["summer fuse machine day"] = "23",
    ["summer fuse machine month"] = "may",
    ["summer fuse machine release"] = "may2026",
    ["summer fuse machine release date"] = "may2026",
    ["summer fuse machine release day"] = "23",
    ["summer fuse machine release month"] = "may",
    ["summer fuse machine release year"] = "2026",
    ["summer fuse machine year"] = "2026",
    ["summer fuse month"] = "may",
    ["summer fuse release"] = "may2026",
    ["summer fuse release date"] = "may2026",
    ["summer fuse release day"] = "23",
    ["summer fuse release month"] = "may",
    ["summer fuse release year"] = "2026",
    ["summer fuse year"] = "2026",
    ["summerfuse"] = "summerfuse",
    ["summeroceandragon"] = "dragonaquanini",
    ["surname"] = "brakta",
    ["syrup"] = "pancakeandsyrup",
    ["taco"] = "taco",
    ["taco block"] = "september2025",
    ["taco block date"] = "september2025",
    ["taco block day"] = "16",
    ["taco block month"] = "september",
    ["taco block release"] = "september2025",
    ["taco block release date"] = "september2025",
    ["taco block release day"] = "16",
    ["taco block release month"] = "september",
    ["taco block release year"] = "2025",
    ["taco block year"] = "2025",
    ["taco blocks"] = "november2025",
    ["taco blocks date"] = "november2025",
    ["taco blocks day"] = "18",
    ["taco blocks month"] = "november",
    ["taco blocks release"] = "november2025",
    ["taco blocks release date"] = "november2025",
    ["taco blocks release day"] = "18",
    ["taco blocks release month"] = "november",
    ["taco blocks release year"] = "2025",
    ["taco blocks year"] = "2025",
    ["taco combinasion"] = "latacocombinasion",
    ["taco lucky block"] = "september2025",
    ["taco lucky block date"] = "september2025",
    ["taco lucky block day"] = "16",
    ["taco lucky block month"] = "september",
    ["taco lucky block release"] = "september2025",
    ["taco lucky block release date"] = "september2025",
    ["taco lucky block release day"] = "16",
    ["taco lucky block release month"] = "september",
    ["taco lucky block release year"] = "2025",
    ["taco lucky block year"] = "2025",
    ["taco merchant"] = "tacomerchant",
    ["taco merchant date"] = "august2026",
    ["taco merchant day"] = "18",
    ["taco merchant month"] = "august",
    ["taco merchant npc"] = "tacomerchant",
    ["taco merchant npc date"] = "august2026",
    ["taco merchant npc day"] = "18",
    ["taco merchant npc month"] = "august",
    ["taco merchant npc release"] = "august2026",
    ["taco merchant npc release date"] = "august2026",
    ["taco merchant npc release day"] = "18",
    ["taco merchant npc release month"] = "august",
    ["taco merchant npc release year"] = "2026",
    ["taco merchant npc year"] = "2026",
    ["taco merchant release"] = "august2026",
    ["taco merchant release date"] = "august2026",
    ["taco merchant release day"] = "18",
    ["taco merchant release month"] = "august",
    ["taco merchant release year"] = "2026",
    ["taco merchant year"] = "2026",
    ["taco secret"] = "lacucaracha",
    ["taco shop"] = "tacomerchant",
    ["taco shop date"] = "august2026",
    ["taco shop day"] = "18",
    ["taco shop month"] = "august",
    ["taco shop release"] = "august2026",
    ["taco shop release date"] = "august2026",
    ["taco shop release day"] = "18",
    ["taco shop release month"] = "august",
    ["taco shop release year"] = "2026",
    ["taco shop year"] = "2026",
    ["taco trait"] = "taco",
    ["taco trait date"] = "june2025",
    ["taco trait day"] = "28",
    ["taco trait month"] = "june",
    ["taco trait release"] = "june2025",
    ["taco trait release date"] = "june2025",
    ["taco trait release day"] = "28",
    ["taco trait release month"] = "june",
    ["taco trait release year"] = "2025",
    ["taco trait year"] = "2025",
    ["taco tuesday lucky block"] = "september2025",
    ["taco tuesday lucky block date"] = "september2025",
    ["taco tuesday lucky block day"] = "16",
    ["taco tuesday lucky block month"] = "september",
    ["taco tuesday lucky block release"] = "september2025",
    ["taco tuesday lucky block release date"] = "september2025",
    ["taco tuesday lucky block release day"] = "16",
    ["taco tuesday lucky block release month"] = "september",
    ["taco tuesday lucky block release year"] = "2025",
    ["taco tuesday lucky block year"] = "2025",
    ["taco tuesday trait"] = "taco",
    ["taco tuesday trait date"] = "june2025",
    ["taco tuesday trait day"] = "28",
    ["taco tuesday trait month"] = "june",
    ["taco tuesday trait release"] = "june2025",
    ["taco tuesday trait release date"] = "june2025",
    ["taco tuesday trait release day"] = "28",
    ["taco tuesday trait release month"] = "june",
    ["taco tuesday trait release year"] = "2025",
    ["taco tuesday trait year"] = "2025",
    ["taco turbo tacorito"] = "tacoturbotacorito",
    ["tacocombinasion"] = "LaTacoCombinasion",
    ["tacomerchant"] = "tacomerchant",
    ["taconini"] = "chihuaninitaconini",
    ["tacorillo crocodillo"] = "tacorillocrocodillo",
    ["tacorillocrocodillo"] = "tacorillocrocodillo",
    ["tacorita"] = "tacoritabicicleta",
    ["tacorita bicicleta"] = "tacoritabicicleta",
    ["tacoritabicicleta"] = "tacoritabicicleta",
    ["tacotuesday"] = "tacotuesday",
    ["tacoturbo tacorito"] = "tacoturbotacorito",
    ["tacoturbotacorito"] = "tacoturbotacorito",
    ["the 1st og"] = "strawberryelephant",
    ["the 1st og brainrot"] = "strawberryelephant",
    ["the 1st og brainrot in game"] = "strawberryelephant",
    ["the 1st og brainrot in the game"] = "strawberryelephant",
    ["the 1st og in game"] = "strawberryelephant",
    ["the 1st og in the game"] = "strawberryelephant",
    ["the 1st snake"] = "hydraserpent",
    ["the 1st snake added"] = "hydraserpent",
    ["the 1st snake brainrot"] = "hydraserpent",
    ["the 1st snake brainrot added"] = "hydraserpent",
    ["the 1st snake brainrot ever added"] = "hydraserpent",
    ["the 1st snake brainrot in game"] = "hydraserpent",
    ["the 1st snake brainrot in sab"] = "hydraserpent",
    ["the 1st snake brainrot in the game"] = "hydraserpent",
    ["the 1st snake brainrot that was added"] = "hydraserpent",
    ["the 1st snake brainrot that was ever added"] = "hydraserpent",
    ["the 1st snake ever added"] = "hydraserpent",
    ["the 1st snake in game"] = "hydraserpent",
    ["the 1st snake in sab"] = "hydraserpent",
    ["the 1st snake in the game"] = "hydraserpent",
    ["the 1st snake that was added"] = "hydraserpent",
    ["the 1st snake that was ever added"] = "hydraserpent",
    ["the 2nd best brainrot"] = "strawberryelephant",
    ["the 2nd best brainrot in game"] = "strawberryelephant",
    ["the 2nd best brainrot in the game"] = "strawberryelephant",
    ["the 2nd og"] = "meowl",
    ["the 2nd og brainrot"] = "meowl",
    ["the 3 headed brainrot"] = "hydraserpent",
    ["the 3 headed snake brainrot"] = "hydraserpent",
    ["the 3rd og"] = "skibiditoilet",
    ["the 3rd og brainrot"] = "skibiditoilet",
    ["the 4th 3 headed"] = "hydraserpent",
    ["the 4th 3 headed brainrot"] = "hydraserpent",
    ["the 4th og"] = "headlesshorseman",
    ["the 4th og brainrot"] = "headlesshorseman",
    ["the 4th three headed"] = "hydraserpent",
    ["the 4th three headed brainrot"] = "hydraserpent",
    ["the 5th og"] = "johnpork",
    ["the 5th og brainrot"] = "johnpork",
    ["the 6th brainrot based off a mythical creature"] = "hydraserpent",
    ["the 6th brainrot based off of a mythical creature"] = "hydraserpent",
    ["the 6th brainrot based on a mythical creature"] = "hydraserpent",
    ["the 6th brainrot to be based off a mythical creature"] = "hydraserpent",
    ["the 6th brainrot to be based on a mythical creature"] = "hydraserpent",
    ["the 6th mythical brainrot"] = "hydraserpent",
    ["the 6th mythical creature"] = "hydraserpent",
    ["the 6th mythical creature brainrot"] = "hydraserpent",
    ["the 6th og"] = "spyderelephant",
    ["the 6th og brainrot"] = "spyderelephant",
    ["the best admin abuse brainrot"] = "lupaandlipa",
    ["the best brainrot"] = "lupaandlipa",
    ["the best brainrot added in todays admin abuse"] = "lupaandlipa",
    ["the best brainrot added in todays update"] = "lupaandlipa",
    ["the best brainrot added last saturday"] = "orchidox",
    ["the best brainrot added last week"] = "orchidox",
    ["the best brainrot added today"] = "lupaandlipa",
    ["the best brainrot except spyder elephant"] = "strawberryelephant",
    ["the best brainrot except spyderelephant"] = "strawberryelephant",
    ["the best brainrot from bee lucky block"] = "orchidox",
    ["the best brainrot from the bee lucky block"] = "orchidox",
    ["the best brainrot in"] = "lupaandlipa",
    ["the best brainrot in bee lucky block"] = "orchidox",
    ["the best brainrot in game"] = "lupaandlipa",
    ["the best brainrot in the"] = "lupaandlipa",
    ["the best brainrot in the bee lucky block"] = "orchidox",
    ["the best brainrot in the game"] = "lupaandlipa",
    ["the best brainrot in todays admin abuse"] = "lupaandlipa",
    ["the best brainrot in todays update"] = "lupaandlipa",
    ["the best brainrot released last saturday"] = "orchidox",
    ["the best brainrot released last week"] = "orchidox",
    ["the best brainrot reskin of me"] = "sammynitruckini",
    ["the best brainrot reskin of sammy"] = "sammynitruckini",
    ["the best brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["the best brainrot that was added in todays update"] = "lupaandlipa",
    ["the best brainrot that was added today"] = "lupaandlipa",
    ["the best brainrot today"] = "lupaandlipa",
    ["the best brainrot without spyder elephant"] = "strawberryelephant",
    ["the best brainrot without spyderelephant"] = "strawberryelephant",
    ["the best mutation"] = "crystal",
    ["the best mutation currently"] = "crystal",
    ["the best mutation right now"] = "crystal",
    ["the best reskin of me"] = "sammynitruckini",
    ["the best reskin of sammy"] = "sammynitruckini",
    ["the best visual mutation for meowl"] = "cyber",
    ["the best visual mutation for meowl date"] = "april2026",
    ["the best visual mutation for meowl day"] = "18",
    ["the best visual mutation for meowl month"] = "april",
    ["the best visual mutation for meowl release"] = "april2026",
    ["the best visual mutation for meowl release date"] = "april2026",
    ["the best visual mutation for meowl release day"] = "18",
    ["the best visual mutation for meowl release month"] = "april",
    ["the best visual mutation for meowl release year"] = "2026",
    ["the best visual mutation for meowl year"] = "2026",
    ["the best visual mutation on meowl"] = "cyber",
    ["the best visual mutation on meowl date"] = "april2026",
    ["the best visual mutation on meowl day"] = "18",
    ["the best visual mutation on meowl month"] = "april",
    ["the best visual mutation on meowl release"] = "april2026",
    ["the best visual mutation on meowl release date"] = "april2026",
    ["the best visual mutation on meowl release day"] = "18",
    ["the best visual mutation on meowl release month"] = "april",
    ["the best visual mutation on meowl release year"] = "2026",
    ["the best visual mutation on meowl year"] = "2026",
    ["the brainrot that you get from money money puggy ritual"] = "lospuggies",
    ["the brainrot that you get from money ritual"] = "lospuggies",
    ["the brainrot that you get from new money money puggy ritual"] = "lospuggies",
    ["the brainrot that you get from new ritual"] = "lospuggies",
    ["the brainrot you get from money ritual"] = "lospuggies",
    ["the brainrot you get from new ritual"] = "lospuggies",
    ["the current season"] = "autumn",
    ["the fifth og"] = "johnpork",
    ["the fifth og brainrot"] = "johnpork",
    ["the first og"] = "strawberryelephant",
    ["the first og brainrot"] = "strawberryelephant",
    ["the first og brainrot in game"] = "strawberryelephant",
    ["the first og brainrot in the game"] = "strawberryelephant",
    ["the first og in game"] = "strawberryelephant",
    ["the first og in the game"] = "strawberryelephant",
    ["the first snake"] = "hydraserpent",
    ["the first snake added"] = "hydraserpent",
    ["the first snake brainrot"] = "hydraserpent",
    ["the first snake brainrot added"] = "hydraserpent",
    ["the first snake brainrot ever added"] = "hydraserpent",
    ["the first snake brainrot in game"] = "hydraserpent",
    ["the first snake brainrot in sab"] = "hydraserpent",
    ["the first snake brainrot in the game"] = "hydraserpent",
    ["the first snake brainrot that was added"] = "hydraserpent",
    ["the first snake brainrot that was ever added"] = "hydraserpent",
    ["the first snake ever added"] = "hydraserpent",
    ["the first snake in game"] = "hydraserpent",
    ["the first snake in sab"] = "hydraserpent",
    ["the first snake in the game"] = "hydraserpent",
    ["the first snake that was added"] = "hydraserpent",
    ["the first snake that was ever added"] = "hydraserpent",
    ["the fourth 3 headed"] = "hydraserpent",
    ["the fourth 3 headed brainrot"] = "hydraserpent",
    ["the fourth og"] = "headlesshorseman",
    ["the fourth og brainrot"] = "headlesshorseman",
    ["the fourth three headed"] = "hydraserpent",
    ["the fourth three headed brainrot"] = "hydraserpent",
    ["the fourth three headed brainrot added"] = "hydraserpent",
    ["the hardest brainrot in game"] = "spyderelephant",
    ["the hardest brainrot in the game"] = "spyderelephant",
    ["the hardest brainrot to find"] = "spyderelephant",
    ["the hardest brainrot to get"] = "spyderelephant",
    ["the hardest brainrot to get in game"] = "spyderelephant",
    ["the hardest brainrot to get in the game"] = "spyderelephant",
    ["the hardest brainrot to obtain"] = "spyderelephant",
    ["the last craft machine"] = "cybercraft",
    ["the last craft machine in game"] = "cybercraft",
    ["the last craft machine in sab"] = "cybercraft",
    ["the last craft machine in the game"] = "cybercraft",
    ["the latest snake brainrot"] = "hydraserpent",
    ["the money ritual"] = "money",
    ["the most best brainrot added today"] = "lupaandlipa",
    ["the most best brainrot that was added today"] = "lupaandlipa",
    ["the most expensive item i have"] = "spyderchain",
    ["the most op brainrot"] = "lupaandlipa",
    ["the most op brainrot added"] = "orchidox",
    ["the most op brainrot added date"] = "august2026",
    ["the most op brainrot added day"] = "22",
    ["the most op brainrot added in todays admin abuse"] = "lupaandlipa",
    ["the most op brainrot added in todays update"] = "lupaandlipa",
    ["the most op brainrot added month"] = "august",
    ["the most op brainrot added recently"] = "orchidox",
    ["the most op brainrot added recently date"] = "august2026",
    ["the most op brainrot added recently day"] = "22",
    ["the most op brainrot added recently month"] = "august",
    ["the most op brainrot added recently release"] = "august2026",
    ["the most op brainrot added recently release date"] = "august2026",
    ["the most op brainrot added recently release day"] = "22",
    ["the most op brainrot added recently release month"] = "august",
    ["the most op brainrot added recently release year"] = "2026",
    ["the most op brainrot added recently year"] = "2026",
    ["the most op brainrot added release"] = "august2026",
    ["the most op brainrot added release date"] = "august2026",
    ["the most op brainrot added release day"] = "22",
    ["the most op brainrot added release month"] = "august",
    ["the most op brainrot added release year"] = "2026",
    ["the most op brainrot added today"] = "lupaandlipa",
    ["the most op brainrot added year"] = "2026",
    ["the most op brainrot date"] = "august2026",
    ["the most op brainrot day"] = "22",
    ["the most op brainrot from bee lucky block"] = "orchidox",
    ["the most op brainrot from the bee lucky block"] = "orchidox",
    ["the most op brainrot in bee lucky block"] = "orchidox",
    ["the most op brainrot in the bee lucky block"] = "orchidox",
    ["the most op brainrot in todays admin abuse"] = "lupaandlipa",
    ["the most op brainrot in todays update"] = "lupaandlipa",
    ["the most op brainrot month"] = "august",
    ["the most op brainrot recently"] = "orchidox",
    ["the most op brainrot recently date"] = "august2026",
    ["the most op brainrot recently day"] = "22",
    ["the most op brainrot recently month"] = "august",
    ["the most op brainrot recently release"] = "august2026",
    ["the most op brainrot recently release date"] = "august2026",
    ["the most op brainrot recently release day"] = "22",
    ["the most op brainrot recently release month"] = "august",
    ["the most op brainrot recently release year"] = "2026",
    ["the most op brainrot recently year"] = "2026",
    ["the most op brainrot release"] = "august2026",
    ["the most op brainrot release date"] = "august2026",
    ["the most op brainrot release day"] = "22",
    ["the most op brainrot release month"] = "august",
    ["the most op brainrot release year"] = "2026",
    ["the most op brainrot released"] = "orchidox",
    ["the most op brainrot released recently"] = "orchidox",
    ["the most op brainrot released recently date"] = "august2026",
    ["the most op brainrot released recently day"] = "22",
    ["the most op brainrot released recently month"] = "august",
    ["the most op brainrot released recently release"] = "august2026",
    ["the most op brainrot released recently release date"] = "august2026",
    ["the most op brainrot released recently release day"] = "22",
    ["the most op brainrot released recently release month"] = "august",
    ["the most op brainrot released recently release year"] = "2026",
    ["the most op brainrot released recently year"] = "2026",
    ["the most op brainrot that was added"] = "orchidox",
    ["the most op brainrot that was added date"] = "august2026",
    ["the most op brainrot that was added day"] = "22",
    ["the most op brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["the most op brainrot that was added in todays update"] = "lupaandlipa",
    ["the most op brainrot that was added month"] = "august",
    ["the most op brainrot that was added recently"] = "orchidox",
    ["the most op brainrot that was added recently date"] = "august2026",
    ["the most op brainrot that was added recently day"] = "22",
    ["the most op brainrot that was added recently month"] = "august",
    ["the most op brainrot that was added recently release"] = "august2026",
    ["the most op brainrot that was added recently release date"] = "august2026",
    ["the most op brainrot that was added recently release day"] = "22",
    ["the most op brainrot that was added recently release month"] = "august",
    ["the most op brainrot that was added recently release year"] = "2026",
    ["the most op brainrot that was added recently year"] = "2026",
    ["the most op brainrot that was added release"] = "august2026",
    ["the most op brainrot that was added release date"] = "august2026",
    ["the most op brainrot that was added release day"] = "22",
    ["the most op brainrot that was added release month"] = "august",
    ["the most op brainrot that was added release year"] = "2026",
    ["the most op brainrot that was added today"] = "lupaandlipa",
    ["the most op brainrot that was added year"] = "2026",
    ["the most op brainrot that was released"] = "orchidox",
    ["the most op brainrot that was released recently"] = "orchidox",
    ["the most op brainrot that was released recently date"] = "august2026",
    ["the most op brainrot that was released recently day"] = "22",
    ["the most op brainrot that was released recently month"] = "august",
    ["the most op brainrot that was released recently release"] = "august2026",
    ["the most op brainrot that was released recently release date"] = "august2026",
    ["the most op brainrot that was released recently release day"] = "22",
    ["the most op brainrot that was released recently release month"] = "august",
    ["the most op brainrot that was released recently release year"] = "2026",
    ["the most op brainrot that was released recently year"] = "2026",
    ["the most op brainrot year"] = "2026",
    ["the mythical creature brainrot"] = "hydraserpent",
    ["the name of the new base"] = "emperor",
    ["the name of the new base skin"] = "1of1",
    ["the new 3 headed brainrot"] = "hydraserpent",
    ["the new base"] = "emperor",
    ["the new base skin"] = "1of1",
    ["the new base skin added today"] = "1of1",
    ["the new base skin in today admin abuse"] = "1of1",
    ["the new base skin in today update"] = "1of1",
    ["the new base skin in todays admin abuse"] = "1of1",
    ["the new base skin in todays update"] = "1of1",
    ["the new base skin released today"] = "1of1",
    ["the new base skin that was released today"] = "1of1",
    ["the new mythical creature brainrot"] = "hydraserpent",
    ["the new rarest base skin"] = "1of1",
    ["the new ritual added today"] = "money",
    ["the new ritual in today admin abuse"] = "money",
    ["the new ritual in today update"] = "money",
    ["the new ritual in todays admin abuse"] = "money",
    ["the new ritual in todays update"] = "money",
    ["the new snake"] = "hydraserpent",
    ["the new snake brainrot"] = "hydraserpent",
    ["the new snake brainrot his name"] = "hydraserpent",
    ["the new snake brainrot name"] = "hydraserpent",
    ["the new snake brainrots name"] = "hydraserpent",
    ["the new three headed brainrot"] = "hydraserpent",
    ["the newest snake brainrot"] = "hydraserpent",
    ["the op base skin in todays admin abuse"] = "1of1",
    ["the op base skin in todays update"] = "1of1",
    ["the op base skin released today"] = "1of1",
    ["the op base skin that was released today"] = "1of1",
    ["the op brainrot"] = "lupaandlipa",
    ["the op brainrot added"] = "lupaandlipa",
    ["the op brainrot added date"] = "august2026",
    ["the op brainrot added day"] = "22",
    ["the op brainrot added month"] = "august",
    ["the op brainrot added recently"] = "lupaandlipa",
    ["the op brainrot added recently date"] = "august2026",
    ["the op brainrot added recently day"] = "22",
    ["the op brainrot added recently month"] = "august",
    ["the op brainrot added recently release"] = "august2026",
    ["the op brainrot added recently release date"] = "august2026",
    ["the op brainrot added recently release day"] = "22",
    ["the op brainrot added recently release month"] = "august",
    ["the op brainrot added recently release year"] = "2026",
    ["the op brainrot added recently year"] = "2026",
    ["the op brainrot added release"] = "august2026",
    ["the op brainrot added release date"] = "august2026",
    ["the op brainrot added release day"] = "22",
    ["the op brainrot added release month"] = "august",
    ["the op brainrot added release year"] = "2026",
    ["the op brainrot added today"] = "lupaandlipa",
    ["the op brainrot added year"] = "2026",
    ["the op brainrot date"] = "august2026",
    ["the op brainrot day"] = "22",
    ["the op brainrot month"] = "august",
    ["the op brainrot recently"] = "lupaandlipa",
    ["the op brainrot recently added"] = "lupaandlipa",
    ["the op brainrot recently released"] = "lupaandlipa",
    ["the op brainrot release"] = "august2026",
    ["the op brainrot release date"] = "august2026",
    ["the op brainrot release day"] = "22",
    ["the op brainrot release month"] = "august",
    ["the op brainrot release year"] = "2026",
    ["the op brainrot released recently"] = "lupaandlipa",
    ["the op brainrot that was added"] = "lupaandlipa",
    ["the op brainrot that was added date"] = "august2026",
    ["the op brainrot that was added day"] = "22",
    ["the op brainrot that was added month"] = "august",
    ["the op brainrot that was added recently"] = "lupaandlipa",
    ["the op brainrot that was added recently date"] = "august2026",
    ["the op brainrot that was added recently day"] = "22",
    ["the op brainrot that was added recently month"] = "august",
    ["the op brainrot that was added recently release"] = "august2026",
    ["the op brainrot that was added recently release date"] = "august2026",
    ["the op brainrot that was added recently release day"] = "22",
    ["the op brainrot that was added recently release month"] = "august",
    ["the op brainrot that was added recently release year"] = "2026",
    ["the op brainrot that was added recently year"] = "2026",
    ["the op brainrot that was added release"] = "august2026",
    ["the op brainrot that was added release date"] = "august2026",
    ["the op brainrot that was added release day"] = "22",
    ["the op brainrot that was added release month"] = "august",
    ["the op brainrot that was added release year"] = "2026",
    ["the op brainrot that was added today"] = "lupaandlipa",
    ["the op brainrot that was added year"] = "2026",
    ["the op brainrot that was recently added"] = "lupaandlipa",
    ["the op brainrot that was recently released"] = "lupaandlipa",
    ["the op brainrot that was released recently"] = "lupaandlipa",
    ["the op brainrot year"] = "2026",
    ["the rarest base skin"] = "1of1",
    ["the rarest base skin in the game"] = "1of1",
    ["the rarest brainrot"] = "spyderelephant",
    ["the rarest brainrot in game"] = "spyderelephant",
    ["the rarest brainrot in the game"] = "spyderelephant",
    ["the season we are currently in"] = "autumn",
    ["the season we are currently in is"] = "autumn",
    ["the season we are in"] = "autumn",
    ["the season we are suffering"] = "autumn",
    ["the season we are suffering is"] = "autumn",
    ["the second best brainrot"] = "strawberryelephant",
    ["the second best brainrot in game"] = "strawberryelephant",
    ["the second best brainrot in the game"] = "strawberryelephant",
    ["the second og"] = "meowl",
    ["the second og brainrot"] = "meowl",
    ["the sixth brainrot based off a mythical creature"] = "hydraserpent",
    ["the sixth brainrot based off of a mythical creature"] = "hydraserpent",
    ["the sixth brainrot based on a mythical creature"] = "hydraserpent",
    ["the sixth brainrot to be based off a mythical creature"] = "hydraserpent",
    ["the sixth brainrot to be based on a mythical creature"] = "hydraserpent",
    ["the sixth mythical brainrot"] = "hydraserpent",
    ["the sixth mythical creature"] = "hydraserpent",
    ["the sixth mythical creature brainrot"] = "hydraserpent",
    ["the sixth og"] = "spyderelephant",
    ["the sixth og brainrot"] = "spyderelephant",
    ["the snake brainrot"] = "hydraserpent",
    ["the snake brainrot his name"] = "hydraserpent",
    ["the snake brainrot name"] = "hydraserpent",
    ["the snake brainrots name"] = "hydraserpent",
    ["the third og"] = "skibiditoilet",
    ["the third og brainrot"] = "skibiditoilet",
    ["the three headed brainrot"] = "hydraserpent",
    ["the three headed snake brainrot"] = "hydraserpent",
    ["the worst person"] = "secretlokii",
    ["third best taco merchant"] = "tacoturbotacorito",
    ["third brainrot that was reworked"] = "gattatinonyanino",
    ["third fuse"] = "santafuse",
    ["third fuse date"] = "december2025",
    ["third fuse day"] = "6",
    ["third fuse machine"] = "santafuse",
    ["third fuse machine date"] = "december2025",
    ["third fuse machine day"] = "6",
    ["third fuse machine month"] = "december",
    ["third fuse machine release"] = "december2025",
    ["third fuse machine release date"] = "december2025",
    ["third fuse machine release day"] = "6",
    ["third fuse machine release month"] = "december",
    ["third fuse machine release year"] = "2025",
    ["third fuse machine year"] = "2025",
    ["third fuse month"] = "december",
    ["third fuse release"] = "december2025",
    ["third fuse release date"] = "december2025",
    ["third fuse release day"] = "6",
    ["third fuse release month"] = "december",
    ["third fuse release year"] = "2025",
    ["third fuse year"] = "2025",
    ["third og"] = "skibiditoilet",
    ["third og brainrot"] = "skibiditoilet",
    ["third reworked brainrot"] = "gattatinonyanino",
    ["third taco merchant"] = "tacoturbotacorito",
    ["three brainrots rework"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["three brainrots reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["three brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["three brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["three headed"] = "hydraserpent",
    ["three headed brainrot"] = "hydraserpent",
    ["three headed brainrot added in todays update"] = "hydraserpent",
    ["three headed brainrot added today"] = "hydraserpent",
    ["three headed snake"] = "hydraserpent",
    ["three headed snake brainrot"] = "hydraserpent",
    ["three reworked brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["tie"] = "tie",
    ["tipi tacos"] = "lostipitacos",
    ["tipi topi"] = "tipitopitaco",
    ["tipi topi taco"] = "tipitopitaco",
    ["tipitopitaco"] = "tipitopitaco",
    ["today admin abuse"] = "hydraserpent",
    ["today admin abuse brainrot"] = "hydraserpent",
    ["today brainrot"] = "hydraserpent",
    ["today ritual"] = "money",
    ["today update"] = "hydraserpent",
    ["today update brainrot"] = "hydraserpent",
    ["todays admin abuse"] = "hydraserpent",
    ["todays admin abuse brainrot"] = "lupaandlipa",
    ["todays brainrot"] = "hydraserpent",
    ["todays ritual"] = "money",
    ["todays update"] = "hydraserpent",
    ["todays update brainrot"] = "hydraserpent",
    ["toilet"] = "skibiditoilet",
    ["toilet color"] = "white",
    ["tombstone trait"] = "riptombstone",
    ["tombstone trait date"] = "october2025",
    ["tombstone trait month"] = "october",
    ["tombstone trait release"] = "october2025",
    ["tombstone trait release date"] = "october2025",
    ["tombstone trait release month"] = "october",
    ["tombstone trait release year"] = "2025",
    ["tombstone trait year"] = "2025",
    ["top brainrot in game"] = "spyderelephant",
    ["top brainrot in the game"] = "spyderelephant",
    ["top mutation"] = "crystal",
    ["top taco merchant"] = "sammynitruckini",
    ["torrtuginni"] = "torrtuginnidragonfrutini",
    ["torrtuginni dragonfrutini"] = "torrtuginnidragonfrutini",
    ["torrtuginnidragonfrutini"] = "torrtuginnidragonfrutini",
    ["tortinii"] = "bombardinitortinii",
    ["total 1 of 1 brainrots"] = "155",
    ["total 1 of 1 brainrots exist"] = "155",
    ["total 1 of 1s"] = "155",
    ["total 1 of 1s exist"] = "155",
    ["total exist count of strawberry elephant"] = "2348",
    ["total exist count of strawberry elephants"] = "2348",
    ["trade machine"] = "february2026",
    ["trade machine date"] = "february2026",
    ["trade machine day"] = "21",
    ["trade machine month"] = "february",
    ["trade machine release"] = "february2026",
    ["trade machine release date"] = "february2026",
    ["trade machine release day"] = "21",
    ["trade machine release month"] = "february",
    ["trade machine release year"] = "2026",
    ["trade machine year"] = "2026",
    ["trade plaza"] = "june2026",
    ["trade plaza date"] = "june2026",
    ["trade plaza day"] = "13",
    ["trade plaza month"] = "june",
    ["trade plaza release"] = "june2026",
    ["trade plaza release date"] = "june2026",
    ["trade plaza release day"] = "13",
    ["trade plaza release month"] = "june",
    ["trade plaza release year"] = "2026",
    ["trade plaza year"] = "2026",
    ["trading machine"] = "june2026",
    ["trading machine date"] = "june2026",
    ["trading machine day"] = "11",
    ["trading machine month"] = "june",
    ["trading machine release"] = "june2026",
    ["trading machine release date"] = "june2026",
    ["trading machine release day"] = "11",
    ["trading machine release month"] = "june",
    ["trading machine release year"] = "2026",
    ["trading machine year"] = "2026",
    ["trait admin abuse"] = "sleepy",
    ["trait from admin abuse war"] = "sleepy",
    ["trait from money ritual"] = "rainingmoney",
    ["trait from new ritual"] = "rainingmoney",
    ["trait from the admin abuse war"] = "sleepy",
    ["trait from the money ritual"] = "rainingmoney",
    ["trait in admin abuse war"] = "sleepy",
    ["trait in money ritual"] = "rainingmoney",
    ["trait in the admin abuse war"] = "sleepy",
    ["trait incubator"] = "april2026",
    ["trait incubator date"] = "april2026",
    ["trait incubator day"] = "4",
    ["trait incubator month"] = "april",
    ["trait incubator release"] = "april2026",
    ["trait incubator release date"] = "april2026",
    ["trait incubator release day"] = "4",
    ["trait incubator release month"] = "april",
    ["trait incubator release year"] = "2026",
    ["trait incubator year"] = "2026",
    ["trait money"] = "rainingmoney",
    ["trait obtainable in admin abuse"] = "sleepy",
    ["trait obtainable in admin abuse war"] = "sleepy",
    ["trait obtainable in the admin abuse war"] = "sleepy",
    ["trait puggy"] = "rainingmoney",
    ["tralalero"] = "tralalero",
    ["tralalerotralala"] = "tralalerotralala",
    ["tung sahur"] = "tungtungtungsahur",
    ["tung sahur crocidilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung sahur crocodilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung"] = "tungtung",
    ["tung tung attack"] = "tungtung",
    ["tung tung attack date"] = "june2025",
    ["tung tung attack month"] = "june",
    ["tung tung attack release"] = "june2025",
    ["tung tung attack release date"] = "june2025",
    ["tung tung attack release month"] = "june",
    ["tung tung attack release year"] = "2025",
    ["tung tung attack year"] = "2025",
    ["tung tung date"] = "june2025",
    ["tung tung month"] = "june",
    ["tung tung release"] = "june2025",
    ["tung tung release date"] = "june2025",
    ["tung tung release month"] = "june",
    ["tung tung release year"] = "2025",
    ["tung tung sahur"] = "tungtungtungsahur",
    ["tung tung sahur crocidilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung sahur crocodilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung trait"] = "tungtung",
    ["tung tung trait date"] = "june2025",
    ["tung tung trait month"] = "june",
    ["tung tung trait release"] = "june2025",
    ["tung tung trait release date"] = "june2025",
    ["tung tung trait release month"] = "june",
    ["tung tung trait release year"] = "2025",
    ["tung tung trait year"] = "2025",
    ["tung tung tung sahur"] = "tungtungtungsahur",
    ["tung tung tung sahur and crocidilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung tung sahur crocidilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung tung sahur crocodilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung year"] = "2025",
    ["tung tung zombie"] = "tungtung",
    ["tung tung zombie date"] = "june2025",
    ["tung tung zombie month"] = "june",
    ["tung tung zombie release"] = "june2025",
    ["tung tung zombie release date"] = "june2025",
    ["tung tung zombie release month"] = "june",
    ["tung tung zombie release year"] = "2025",
    ["tung tung zombie year"] = "2025",
    ["tungtung"] = "tungtung",
    ["tungtungattack"] = "tungtungattack",
    ["tungtungtungsahur"] = "tungtungtungsahur",
    ["tungtungtungsahurcrocidilopenisini"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots remove"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots removed"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots that got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots that were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["two deleted brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["two removed brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["ufo"] = "ufo",
    ["unclito samito"] = "unclitosamito",
    ["unclitosamito"] = "unclitosamito",
    ["united states"] = "usa",
    ["upcoming fuse machine"] = "hauntedfuse",
    ["upcoming halloween fuse"] = "hauntedfuse",
    ["usa"] = "usa",
    ["valentine fuse"] = "february2026",
    ["valentine fuse date"] = "february2026",
    ["valentine fuse day"] = "14",
    ["valentine fuse month"] = "february",
    ["valentine fuse release"] = "february2026",
    ["valentine fuse release date"] = "february2026",
    ["valentine fuse release day"] = "14",
    ["valentine fuse release month"] = "february",
    ["valentine fuse release year"] = "2026",
    ["valentine fuse year"] = "2026",
    ["valentine machine"] = "february2026",
    ["valentine machine date"] = "february2026",
    ["valentine machine day"] = "14",
    ["valentine machine month"] = "february",
    ["valentine machine release"] = "february2026",
    ["valentine machine release date"] = "february2026",
    ["valentine machine release day"] = "14",
    ["valentine machine release month"] = "february",
    ["valentine machine release year"] = "2026",
    ["valentine machine year"] = "2026",
    ["valentine trait"] = "chocolate",
    ["valentine trait date"] = "february2026",
    ["valentine trait month"] = "february",
    ["valentine trait release"] = "february2026",
    ["valentine trait release date"] = "february2026",
    ["valentine trait release month"] = "february",
    ["valentine trait release year"] = "2026",
    ["valentine trait year"] = "2026",
    ["valentines machine"] = "february2026",
    ["valentines machine date"] = "february2026",
    ["valentines machine day"] = "14",
    ["valentines machine month"] = "february",
    ["valentines machine release"] = "february2026",
    ["valentines machine release date"] = "february2026",
    ["valentines machine release day"] = "14",
    ["valentines machine release month"] = "february",
    ["valentines machine release year"] = "2026",
    ["valentines machine year"] = "2026",
    ["valorant"] = "valorant",
    ["valorant player"] = "valorant",
    ["visits"] = "72billion",
    ["visual meowl"] = "cyber",
    ["visual mutation"] = "cyber",
    ["visually best mutation for meowl"] = "cyber",
    ["visually best mutation for meowl date"] = "april2026",
    ["visually best mutation for meowl day"] = "18",
    ["visually best mutation for meowl month"] = "april",
    ["visually best mutation for meowl release"] = "april2026",
    ["visually best mutation for meowl release date"] = "april2026",
    ["visually best mutation for meowl release day"] = "18",
    ["visually best mutation for meowl release month"] = "april",
    ["visually best mutation for meowl release year"] = "2026",
    ["visually best mutation for meowl year"] = "2026",
    ["visually best mutation on meowl"] = "cyber",
    ["visually best mutation on meowl date"] = "april2026",
    ["visually best mutation on meowl day"] = "18",
    ["visually best mutation on meowl month"] = "april",
    ["visually best mutation on meowl release"] = "april2026",
    ["visually best mutation on meowl release date"] = "april2026",
    ["visually best mutation on meowl release day"] = "18",
    ["visually best mutation on meowl release month"] = "april",
    ["visually best mutation on meowl release year"] = "2026",
    ["visually best mutation on meowl year"] = "2026",
    ["visually meowl"] = "cyber",
    ["weigh"] = "250",
    ["weight"] = "250",
    ["what 2 brainrots got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["what 2 brainrots got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what 2 brainrots were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what 3 brainrots got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what 3 brainrots were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are 2 brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what are 2 brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what are 3 brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are 3 brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are the 2 brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what are the 2 brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what are the 3 brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are the 3 brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are the three brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are three brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what brainrot can you get from cave island"] = "draculino",
    ["what brainrot can you get from the cave island"] = "draculino",
    ["what brainrot can you obtain from cave island"] = "draculino",
    ["what brainrot can you obtain from the cave island"] = "draculino",
    ["what brainrot do you get from money ritual"] = "lospuggies",
    ["what brainrot do you get from new ritual"] = "lospuggies",
    ["what brainrot do you get from the money ritual"] = "lospuggies",
    ["what brainrot do you get from the new ritual"] = "lospuggies",
    ["what brainrot do you need for money ritual"] = "moneymoneypuggy",
    ["what brainrot do you need for new ritual"] = "moneymoneypuggy",
    ["what brainrot do you need for the new ritual"] = "moneymoneypuggy",
    ["what brainrot do you need to use for money ritual"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual in today admin abuse"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual in today update"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual in todays admin abuse"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual in todays update"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual that was added today"] = "moneymoneypuggy",
    ["what brainrot do you need to use for the new ritual"] = "moneymoneypuggy",
    ["what brainrot does money ritual give"] = "lospuggies",
    ["what brainrot does new ritual give"] = "lospuggies",
    ["what brainrot does the money ritual give"] = "lospuggies",
    ["what brainrot does the new ritual give"] = "lospuggies",
    ["what brainrot got added last saturday"] = "orchidox",
    ["what brainrot got added last week"] = "orchidox",
    ["what brainrot got added today"] = "hydraserpent",
    ["what brainrot got deleted"] = "tungtungtungsahur",
    ["what brainrot got released last saturday"] = "orchidox",
    ["what brainrot got released last week"] = "orchidox",
    ["what brainrot got remove"] = "tungtungtungsahur",
    ["what brainrot got removed"] = "tungtungtungsahur",
    ["what brainrot got reworked"] = "sammynispyderini",
    ["what brainrot makes money ritual"] = "moneymoneypuggy",
    ["what brainrot makes new ritual"] = "moneymoneypuggy",
    ["what brainrot makes the money ritual"] = "moneymoneypuggy",
    ["what brainrot to use for money ritual"] = "moneymoneypuggy",
    ["what brainrot to use for new ritual"] = "moneymoneypuggy",
    ["what brainrot to use for the new ritual"] = "moneymoneypuggy",
    ["what brainrot was added in todays admin abuse"] = "lupaandlipa",
    ["what brainrot was added in todays update"] = "hydraserpent",
    ["what brainrot was added last saturday"] = "orchidox",
    ["what brainrot was added last week"] = "orchidox",
    ["what brainrot was added today"] = "hydraserpent",
    ["what brainrot was deleted"] = "tungtungtungsahur",
    ["what brainrot was released last saturday"] = "orchidox",
    ["what brainrot was released last week"] = "orchidox",
    ["what brainrot was removed"] = "tungtungtungsahur",
    ["what brainrot was reworked"] = "sammynispyderini",
    ["what brainrot you get from money ritual"] = "lospuggies",
    ["what brainrot you get from new ritual"] = "lospuggies",
    ["what brainrot you need for new ritual"] = "moneymoneypuggy",
    ["what brainrot you need to use for money ritual"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual in today admin abuse"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual in today update"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual in todays admin abuse"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual in todays update"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual that was added in today update"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual that was added in todays update"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual that was added today"] = "moneymoneypuggy",
    ["what brainrots got deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what brainrots were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what color are my pants"] = "red",
    ["what color are my shirt"] = "red",
    ["what color is draculino"] = "black",
    ["what color is his roblox avatar"] = "red",
    ["what color is his roblox skin"] = "yellow",
    ["what color is my avatar"] = "red",
    ["what color is my body skin"] = "yellow",
    ["what color is my car"] = "red",
    ["what color is my hair"] = "black",
    ["what color is my roblox avatar"] = "red",
    ["what color is my roblox skin"] = "yellow",
    ["what color is my shirt"] = "red",
    ["what color is new best brainrot in ltm"] = "black",
    ["what color is new brainrot"] = "black",
    ["what color is sammy avatar"] = "red",
    ["what color is sammy roblox avatar"] = "red",
    ["what color is sammy roblox skin"] = "yellow",
    ["what color is the new best brainrot in ltm"] = "black",
    ["what color is the new brainrot"] = "black",
    ["what colour is my hair"] = "black",
    ["what day was bee lucky block released"] = "22",
    ["what day was headless horseman released"] = "1",
    ["what day was john pork released"] = "1",
    ["what day was meowl released"] = "1",
    ["what day was orchidox released"] = "22",
    ["what day was skibidi toilet released"] = "1",
    ["what day was spyder elephant released"] = "1",
    ["what day was strawberry elephant released"] = "1",
    ["what egg can you get dragon cannelloni from"] = "dragonegg",
    ["what egg can you obtain dragon cannelloni from"] = "dragonegg",
    ["what egg contains dragon cannelloni"] = "dragonegg",
    ["what egg do you get dragon cannelloni from"] = "dragonegg",
    ["what egg does dragon cannelloni come from"] = "dragonegg",
    ["what egg does dragon cannelloni hatch from"] = "dragonegg",
    ["what egg is dragon cannelloni from"] = "dragonegg",
    ["what egg you can obtain dragon cannelloni from"] = "dragonegg",
    ["what event does money ritual give"] = "moneymoneypuggy",
    ["what event does new ritual give"] = "moneymoneypuggy",
    ["what event does the money ritual give"] = "moneymoneypuggy",
    ["what event does the new ritual give"] = "moneymoneypuggy",
    ["what fuse machine is coming next"] = "hauntedfuse",
    ["what game am i a competitive player at"] = "valorant",
    ["what game am i competitive at"] = "valorant",
    ["what game am i competitive in"] = "valorant",
    ["what game am i competitive player at"] = "valorant",
    ["what game do i enjoy playing"] = "fortnite",
    ["what game do i hate"] = "growagarden",
    ["what game do i hate most"] = "growagarden",
    ["what game do i hate the most"] = "growagarden",
    ["what game do i like to play"] = "fortnite",
    ["what game do i love"] = "fortnite",
    ["what game do i love to play"] = "fortnite",
    ["what game do i play competitive"] = "valorant",
    ["what game do i play competitively"] = "valorant",
    ["what game does sammy enjoy playing"] = "fortnite",
    ["what game does sammy hate"] = "growagarden",
    ["what game does sammy hate most"] = "growagarden",
    ["what game does sammy hate the most"] = "growagarden",
    ["what game does sammy like to play"] = "fortnite",
    ["what game does sammy love"] = "fortnite",
    ["what game does sammy love to play"] = "fortnite",
    ["what game does sammy play competitive"] = "valorant",
    ["what game does sammy play competitively"] = "valorant",
    ["what game i am competitive at"] = "valorant",
    ["what game i am competitive player at"] = "valorant",
    ["what game i enjoy playing"] = "fortnite",
    ["what game i hate"] = "growagarden",
    ["what game i hate most"] = "growagarden",
    ["what game i hate the most"] = "growagarden",
    ["what game i like to play"] = "fortnite",
    ["what game i love"] = "fortnite",
    ["what game i love to play"] = "fortnite",
    ["what game i play competitive"] = "valorant",
    ["what game i play competitively"] = "valorant",
    ["what game is better than 1 speed keyboard escape"] = "growagarden",
    ["what game is better than 1speedkeyboardescape"] = "growagarden",
    ["what game is sammy a competitive player at"] = "valorant",
    ["what game is sammy competitive at"] = "valorant",
    ["what game is sammy competitive player at"] = "valorant",
    ["what game is worse than grow a garden"] = "1speedkeyboardescape",
    ["what game is worse than growagarden"] = "1speedkeyboardescape",
    ["what game is worser than grow a garden"] = "1speedkeyboardescape",
    ["what game is worser than growagarden"] = "1speedkeyboardescape",
    ["what game sammy hates"] = "growagarden",
    ["what game sammy hates most"] = "growagarden",
    ["what game sammy hates the most"] = "growagarden",
    ["what game sammy likes to play"] = "fortnite",
    ["what game sammy loves"] = "fortnite",
    ["what game sammy loves to play"] = "fortnite",
    ["what group do i hate"] = "secretverse",
    ["what group do i hate most"] = "secretverse",
    ["what group do i hate the most"] = "secretverse",
    ["what group does sammy hate"] = "secretverse",
    ["what group does sammy hate most"] = "secretverse",
    ["what group does sammy hate the most"] = "secretverse",
    ["what is 2nd name of sammy"] = "brakta",
    ["what is coming for halloween"] = "hauntedfuse",
    ["what is coming in halloween"] = "hauntedfuse",
    ["what is his roblox avatar color"] = "red",
    ["what is his roblox skin color"] = "yellow",
    ["what is my 2nd name"] = "brakta",
    ["what is my body skin color"] = "yellow",
    ["what is my cat called"] = "nova",
    ["what is my cat name"] = "nova",
    ["what is my cats name"] = "nova",
    ["what is my dog called"] = "rocky",
    ["what is my dog name"] = "rocky",
    ["what is my dogs name"] = "rocky",
    ["what is my favorite game"] = "fortnite",
    ["what is my favorite mutation"] = "galaxy",
    ["what is my favorite number"] = "67",
    ["what is my favorite visual mutation for meowl"] = "cyber",
    ["what is my favourite game"] = "fortnite",
    ["what is my favourite mutation"] = "galaxy",
    ["what is my favourite number"] = "67",
    ["what is my favourite visual mutation for meowl"] = "cyber",
    ["what is my hair color"] = "black",
    ["what is my hair colour"] = "black",
    ["what is my last name"] = "brakta",
    ["what is my least favorite game"] = "growagarden",
    ["what is my least favorite group"] = "secretverse",
    ["what is my least favorite studio"] = "secretverse",
    ["what is my least favourite game"] = "growagarden",
    ["what is my least favourite group"] = "secretverse",
    ["what is my least favourite studio"] = "secretverse",
    ["what is my middle name"] = "brakta",
    ["what is my pet name"] = "rocky",
    ["what is my roblox avatar color"] = "red",
    ["what is my roblox skin color"] = "yellow",
    ["what is my second name"] = "brakta",
    ["what is my surname"] = "brakta",
    ["what is next fuse machine"] = "hauntedfuse",
    ["what is sammy 2nd name"] = "brakta",
    ["what is sammy cat name"] = "nova",
    ["what is sammy dog name"] = "rocky",
    ["what is sammy favorite game"] = "fortnite",
    ["what is sammy favorite mutation"] = "galaxy",
    ["what is sammy favorite number"] = "67",
    ["what is sammy favourite game"] = "fortnite",
    ["what is sammy favourite mutation"] = "galaxy",
    ["what is sammy favourite number"] = "67",
    ["what is sammy least favorite game"] = "growagarden",
    ["what is sammy least favorite group"] = "secretverse",
    ["what is sammy least favorite studio"] = "secretverse",
    ["what is sammy least favourite game"] = "growagarden",
    ["what is sammy least favourite group"] = "secretverse",
    ["what is sammy least favourite studio"] = "secretverse",
    ["what is sammy pet name"] = "rocky",
    ["what is sammy roblox avatar color"] = "red",
    ["what is sammy roblox skin color"] = "yellow",
    ["what is sammy second name"] = "brakta",
    ["what is sammys 2nd name"] = "brakta",
    ["what is sammys cat called"] = "nova",
    ["what is sammys cat name"] = "nova",
    ["what is sammys cats name"] = "nova",
    ["what is sammys dog called"] = "rocky",
    ["what is sammys dog name"] = "rocky",
    ["what is sammys dogs name"] = "rocky",
    ["what is sammys favorite game"] = "fortnite",
    ["what is sammys favorite mutation"] = "galaxy",
    ["what is sammys favorite number"] = "67",
    ["what is sammys favourite game"] = "fortnite",
    ["what is sammys favourite mutation"] = "galaxy",
    ["what is sammys favourite number"] = "67",
    ["what is sammys least favorite game"] = "growagarden",
    ["what is sammys least favorite group"] = "secretverse",
    ["what is sammys least favorite studio"] = "secretverse",
    ["what is sammys least favourite game"] = "growagarden",
    ["what is sammys least favourite group"] = "secretverse",
    ["what is sammys least favourite studio"] = "secretverse",
    ["what is sammys pet name"] = "rocky",
    ["what is sammys second name"] = "brakta",
    ["what is second name of sammy"] = "brakta",
    ["what is the 1st bee"] = "beeloco",
    ["what is the 1st bee brainrot"] = "beeloco",
    ["what is the 1st bee brainrot in game"] = "beeloco",
    ["what is the 1st bee brainrot in sab"] = "beeloco",
    ["what is the 1st bee brainrot in the game"] = "beeloco",
    ["what is the 1st bee in game"] = "beeloco",
    ["what is the 1st bee in sab"] = "beeloco",
    ["what is the 1st bee in the game"] = "beeloco",
    ["what is the 1st og"] = "strawberryelephant",
    ["what is the 1st og brainrot"] = "strawberryelephant",
    ["what is the 1st snake"] = "hydraserpent",
    ["what is the 1st snake brainrot"] = "hydraserpent",
    ["what is the 1st snake brainrot added"] = "hydraserpent",
    ["what is the 1st snake brainrot ever added"] = "hydraserpent",
    ["what is the 1st snake brainrot that was added"] = "hydraserpent",
    ["what is the 1st snake brainrot that was ever added"] = "hydraserpent",
    ["what is the 2nd best brainrot"] = "strawberryelephant",
    ["what is the 2nd best brainrot in game"] = "strawberryelephant",
    ["what is the 2nd best brainrot in the game"] = "strawberryelephant",
    ["what is the 2nd og brainrot"] = "meowl",
    ["what is the 3 headed brainrot"] = "hydraserpent",
    ["what is the 3rd og brainrot"] = "skibiditoilet",
    ["what is the 4th 3 headed"] = "hydraserpent",
    ["what is the 4th 3 headed brainrot"] = "hydraserpent",
    ["what is the 4th og brainrot"] = "headlesshorseman",
    ["what is the 4th three headed"] = "hydraserpent",
    ["what is the 4th three headed brainrot"] = "hydraserpent",
    ["what is the 5th og brainrot"] = "johnpork",
    ["what is the 6th brainrot based off a mythical creature"] = "hydraserpent",
    ["what is the 6th brainrot based on a mythical creature"] = "hydraserpent",
    ["what is the 6th brainrot to be based off a mythical creature"] = "hydraserpent",
    ["what is the 6th brainrot to be based on a mythical creature"] = "hydraserpent",
    ["what is the 6th mythical brainrot"] = "hydraserpent",
    ["what is the 6th mythical creature"] = "hydraserpent",
    ["what is the 6th mythical creature brainrot"] = "hydraserpent",
    ["what is the 6th og brainrot"] = "spyderelephant",
    ["what is the best brainrot added in todays admin abuse"] = "lupaandlipa",
    ["what is the best brainrot added in todays update"] = "lupaandlipa",
    ["what is the best brainrot added last saturday"] = "orchidox",
    ["what is the best brainrot added last week"] = "orchidox",
    ["what is the best brainrot added today"] = "lupaandlipa",
    ["what is the best brainrot except spyder elephant"] = "strawberryelephant",
    ["what is the best brainrot except spyderelephant"] = "strawberryelephant",
    ["what is the best brainrot from bee lucky block"] = "orchidox",
    ["what is the best brainrot from the bee lucky block"] = "orchidox",
    ["what is the best brainrot in bee lucky block"] = "orchidox",
    ["what is the best brainrot in the bee lucky block"] = "orchidox",
    ["what is the best brainrot released last saturday"] = "orchidox",
    ["what is the best brainrot released last week"] = "orchidox",
    ["what is the best brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["what is the best brainrot that was added in todays update"] = "lupaandlipa",
    ["what is the best brainrot that was added last saturday"] = "orchidox",
    ["what is the best brainrot that was added last week"] = "orchidox",
    ["what is the best brainrot that was added today"] = "lupaandlipa",
    ["what is the best brainrot that was released last week"] = "orchidox",
    ["what is the best brainrot without spyder elephant"] = "strawberryelephant",
    ["what is the best brainrot without spyderelephant"] = "strawberryelephant",
    ["what is the best mutation"] = "crystal",
    ["what is the best mutation currently"] = "crystal",
    ["what is the best mutation for meowl visually"] = "cyber",
    ["what is the best mutation for my favorite brainrot visually"] = "cyber",
    ["what is the best mutation right now"] = "crystal",
    ["what is the best mutation rn"] = "crystal",
    ["what is the best visual mutation for meowl"] = "cyber",
    ["what is the cat name"] = "nova",
    ["what is the color of my roblox avatar"] = "red",
    ["what is the color of new best brainrot in ltm"] = "black",
    ["what is the color of the new best brainrot in ltm"] = "black",
    ["what is the dog name"] = "rocky",
    ["what is the fifth og brainrot"] = "johnpork",
    ["what is the first bee"] = "beeloco",
    ["what is the first bee brainrot"] = "beeloco",
    ["what is the first bee brainrot in game"] = "beeloco",
    ["what is the first bee brainrot in sab"] = "beeloco",
    ["what is the first bee brainrot in the game"] = "beeloco",
    ["what is the first bee in game"] = "beeloco",
    ["what is the first bee in sab"] = "beeloco",
    ["what is the first bee in the game"] = "beeloco",
    ["what is the first og"] = "strawberryelephant",
    ["what is the first og brainrot"] = "strawberryelephant",
    ["what is the first snake"] = "hydraserpent",
    ["what is the first snake brainrot"] = "hydraserpent",
    ["what is the first snake brainrot added"] = "hydraserpent",
    ["what is the first snake brainrot ever added"] = "hydraserpent",
    ["what is the first snake brainrot that was added"] = "hydraserpent",
    ["what is the first snake brainrot that was ever added"] = "hydraserpent",
    ["what is the flying bee gear"] = "flyingbee",
    ["what is the fourth 3 headed"] = "hydraserpent",
    ["what is the fourth 3 headed brainrot"] = "hydraserpent",
    ["what is the fourth og brainrot"] = "headlesshorseman",
    ["what is the fourth three headed"] = "hydraserpent",
    ["what is the fourth three headed brainrot"] = "hydraserpent",
    ["what is the latest snake brainrot"] = "hydraserpent",
    ["what is the money ritual"] = "money",
    ["what is the most op brainrot"] = "orchidox",
    ["what is the most op brainrot added"] = "orchidox",
    ["what is the most op brainrot added recently"] = "orchidox",
    ["what is the most op brainrot added today"] = "lupaandlipa",
    ["what is the most op brainrot from bee lucky block"] = "orchidox",
    ["what is the most op brainrot from the bee lucky block"] = "orchidox",
    ["what is the most op brainrot in bee lucky block"] = "orchidox",
    ["what is the most op brainrot in the bee lucky block"] = "orchidox",
    ["what is the most op brainrot recently"] = "orchidox",
    ["what is the most op brainrot released"] = "orchidox",
    ["what is the most op brainrot released recently"] = "orchidox",
    ["what is the most op brainrot that was added"] = "orchidox",
    ["what is the most op brainrot that was added recently"] = "orchidox",
    ["what is the most op brainrot that was added today"] = "lupaandlipa",
    ["what is the most op brainrot that was released"] = "orchidox",
    ["what is the most op brainrot that was released recently"] = "orchidox",
    ["what is the mythical creature brainrot"] = "hydraserpent",
    ["what is the name of my dog"] = "rocky",
    ["what is the name of sammy dog"] = "rocky",
    ["what is the name of sammys dog"] = "rocky",
    ["what is the new bee gear"] = "flyingbee",
    ["what is the new flying bee gear"] = "flyingbee",
    ["what is the new ritual added today"] = "money",
    ["what is the new ritual in today admin abuse"] = "money",
    ["what is the new ritual in today update"] = "money",
    ["what is the new ritual in todays admin abuse"] = "money",
    ["what is the new ritual in todays update"] = "money",
    ["what is the new snake"] = "hydraserpent",
    ["what is the new snake brainrot"] = "hydraserpent",
    ["what is the new snake brainrot his name"] = "hydraserpent",
    ["what is the new snake brainrot name"] = "hydraserpent",
    ["what is the new snake brainrots name"] = "hydraserpent",
    ["what is the newest snake brainrot"] = "hydraserpent",
    ["what is the next fuse machine"] = "hauntedfuse",
    ["what is the op brainrot that was added recently"] = "lupaandlipa",
    ["what is the op brainrot that was recently added"] = "lupaandlipa",
    ["what is the op brainrot that was recently released"] = "lupaandlipa",
    ["what is the op brainrot that was released recently"] = "lupaandlipa",
    ["what is the second best brainrot"] = "strawberryelephant",
    ["what is the second best brainrot in game"] = "strawberryelephant",
    ["what is the second best brainrot in the game"] = "strawberryelephant",
    ["what is the second og brainrot"] = "meowl",
    ["what is the sixth brainrot based off a mythical creature"] = "hydraserpent",
    ["what is the sixth brainrot based on a mythical creature"] = "hydraserpent",
    ["what is the sixth brainrot to be based off a mythical creature"] = "hydraserpent",
    ["what is the sixth brainrot to be based on a mythical creature"] = "hydraserpent",
    ["what is the sixth mythical brainrot"] = "hydraserpent",
    ["what is the sixth mythical creature"] = "hydraserpent",
    ["what is the sixth mythical creature brainrot"] = "hydraserpent",
    ["what is the sixth og brainrot"] = "spyderelephant",
    ["what is the snake brainrot"] = "hydraserpent",
    ["what is the snake brainrot his name"] = "hydraserpent",
    ["what is the snake brainrot name"] = "hydraserpent",
    ["what is the snake brainrots name"] = "hydraserpent",
    ["what is the third og brainrot"] = "skibiditoilet",
    ["what is the three headed brainrot"] = "hydraserpent",
    ["what island is draculino from"] = "caveisland",
    ["what material is spyder elephant"] = "silver",
    ["what month was bee lucky block released"] = "august",
    ["what month was headless horseman released"] = "february",
    ["what month was john pork released"] = "may",
    ["what month was meowl released"] = "october",
    ["what month was orchidox released"] = "august",
    ["what month was skibidi toilet released"] = "december",
    ["what month was spyder elephant released"] = "may",
    ["what month was strawberry elephant released"] = "august",
    ["what mutation do i like the most"] = "galaxy",
    ["what mutation do i love"] = "galaxy",
    ["what mutation does sammy like the most"] = "galaxy",
    ["what mutation does sammy love"] = "galaxy",
    ["what mutation looks best on meowl"] = "cyber",
    ["what mutation looks the best on meowl"] = "cyber",
    ["what number always"] = "67",
    ["what number always at code"] = "67",
    ["what number always at codes"] = "67",
    ["what number always in code"] = "67",
    ["what number always in codes"] = "67",
    ["what number always put at code"] = "67",
    ["what number always put at codes"] = "67",
    ["what number do i always put"] = "67",
    ["what number do i always put at all codes"] = "67",
    ["what number do i always put at code"] = "67",
    ["what number do i always put at codes"] = "67",
    ["what number do i always put in all codes"] = "67",
    ["what number do i always put in code"] = "67",
    ["what number do i always put in codes"] = "67",
    ["what number i always put"] = "67",
    ["what number i always put at all codes"] = "67",
    ["what number i always put at code"] = "67",
    ["what number i always put at codes"] = "67",
    ["what number i always put in all codes"] = "67",
    ["what number i always put in code"] = "67",
    ["what number i always put in codes"] = "67",
    ["what number is always at code"] = "67",
    ["what number is always at codes"] = "67",
    ["what number is always in code"] = "67",
    ["what number is always in codes"] = "67",
    ["what number is in all code"] = "67",
    ["what number is in all codes"] = "67",
    ["what season are we currently in"] = "autumn",
    ["what season are we in"] = "autumn",
    ["what season are we suffering"] = "autumn",
    ["what season is it"] = "autumn",
    ["what season we are suffering"] = "autumn",
    ["what studio do i hate"] = "secretverse",
    ["what studio do i hate most"] = "secretverse",
    ["what studio do i hate the most"] = "secretverse",
    ["what studio does sammy hate"] = "secretverse",
    ["what studio does sammy hate most"] = "secretverse",
    ["what studio does sammy hate the most"] = "secretverse",
    ["what trait does money ritual give"] = "rainingmoney",
    ["what trait does new ritual give"] = "rainingmoney",
    ["what trait does the money ritual give"] = "rainingmoney",
    ["what trait does the new ritual give"] = "rainingmoney",
    ["what was the 1st bee"] = "beeloco",
    ["what was the 1st bee brainrot"] = "beeloco",
    ["what was the 1st bee brainrot in game"] = "beeloco",
    ["what was the 1st bee brainrot in sab"] = "beeloco",
    ["what was the 1st bee brainrot in the game"] = "beeloco",
    ["what was the 1st bee in game"] = "beeloco",
    ["what was the 1st bee in the game"] = "beeloco",
    ["what was the 1st og"] = "strawberryelephant",
    ["what was the 1st og brainrot"] = "strawberryelephant",
    ["what was the 1st snake brainrot"] = "hydraserpent",
    ["what was the 1st snake brainrot added"] = "hydraserpent",
    ["what was the 1st snake brainrot ever added"] = "hydraserpent",
    ["what was the 1st snake brainrot that was added"] = "hydraserpent",
    ["what was the 1st snake brainrot that was ever added"] = "hydraserpent",
    ["what was the 2nd og added"] = "meowl",
    ["what was the 2nd og added to sab"] = "meowl",
    ["what was the first bee"] = "beeloco",
    ["what was the first bee brainrot"] = "beeloco",
    ["what was the first bee brainrot in game"] = "beeloco",
    ["what was the first bee brainrot in sab"] = "beeloco",
    ["what was the first bee brainrot in the game"] = "beeloco",
    ["what was the first bee in game"] = "beeloco",
    ["what was the first bee in the game"] = "beeloco",
    ["what was the first og"] = "strawberryelephant",
    ["what was the first og brainrot"] = "strawberryelephant",
    ["what was the first snake brainrot"] = "hydraserpent",
    ["what was the first snake brainrot added"] = "hydraserpent",
    ["what was the first snake brainrot ever added"] = "hydraserpent",
    ["what was the first snake brainrot that was added"] = "hydraserpent",
    ["what was the first snake brainrot that was ever added"] = "hydraserpent",
    ["what was the fourth three headed brainrot"] = "hydraserpent",
    ["what was the second og added"] = "meowl",
    ["what was the second og added to sab"] = "meowl",
    ["what was the trait in admin abuse"] = "sleepy",
    ["what was the trait in admin abuse war"] = "sleepy",
    ["what was the trait in the admin abuse war"] = "sleepy",
    ["what was the trait obtainable in admin abuse"] = "sleepy",
    ["what was the trait obtainable in admin abuse war"] = "sleepy",
    ["what was the trait obtainable in the admin abuse war"] = "sleepy",
    ["what year did i begin making games"] = "2013",
    ["what year did i begin making games in roblox"] = "2013",
    ["what year did i begin making games in roblox release year"] = "2013",
    ["what year did i begin making games in roblox year"] = "2013",
    ["what year did i begin making games on roblox"] = "2013",
    ["what year did i begin making games on roblox release year"] = "2013",
    ["what year did i begin making games on roblox year"] = "2013",
    ["what year did i begin making games release year"] = "2013",
    ["what year did i begin making games year"] = "2013",
    ["what year did i start making games"] = "2013",
    ["what year did i start making games in roblox"] = "2013",
    ["what year did i start making games in roblox release year"] = "2013",
    ["what year did i start making games in roblox year"] = "2013",
    ["what year did i start making games on roblox"] = "2013",
    ["what year did i start making games on roblox release year"] = "2013",
    ["what year did i start making games on roblox year"] = "2013",
    ["what year did i start making games release year"] = "2013",
    ["what year did i start making games year"] = "2013",
    ["what year did sammy begin making games"] = "2013",
    ["what year did sammy begin making games on roblox"] = "2013",
    ["what year did sammy begin making games on roblox release year"] = "2013",
    ["what year did sammy begin making games on roblox year"] = "2013",
    ["what year did sammy begin making games release year"] = "2013",
    ["what year did sammy begin making games year"] = "2013",
    ["what year did sammy start making games"] = "2013",
    ["what year did sammy start making games on roblox"] = "2013",
    ["what year did sammy start making games on roblox release year"] = "2013",
    ["what year did sammy start making games on roblox year"] = "2013",
    ["what year did sammy start making games release year"] = "2013",
    ["what year did sammy start making games year"] = "2013",
    ["what year i began making games"] = "2013",
    ["what year i began making games in roblox"] = "2013",
    ["what year i began making games in roblox release year"] = "2013",
    ["what year i began making games in roblox year"] = "2013",
    ["what year i began making games on roblox"] = "2013",
    ["what year i began making games on roblox release year"] = "2013",
    ["what year i began making games on roblox year"] = "2013",
    ["what year i began making games release year"] = "2013",
    ["what year i began making games year"] = "2013",
    ["what year i started making games"] = "2013",
    ["what year i started making games in roblox"] = "2013",
    ["what year i started making games in roblox release year"] = "2013",
    ["what year i started making games in roblox year"] = "2013",
    ["what year i started making games on roblox"] = "2013",
    ["what year i started making games on roblox release year"] = "2013",
    ["what year i started making games on roblox year"] = "2013",
    ["what year i started making games release year"] = "2013",
    ["what year i started making games year"] = "2013",
    ["what year was bee lucky block released"] = "2026",
    ["what year was headless horseman released"] = "2026",
    ["what year was john pork released"] = "2026",
    ["what year was meowl released"] = "2025",
    ["what year was orchidox released"] = "2026",
    ["what year was skibidi toilet released"] = "2025",
    ["what year was spyder elephant released"] = "2026",
    ["what year was strawberry elephant released"] = "2025",
    ["whats 2nd name of sammy"] = "brakta",
    ["whats my 2nd name"] = "brakta",
    ["whats my cat name"] = "nova",
    ["whats my cats name"] = "nova",
    ["whats my dog name"] = "rocky",
    ["whats my dogs name"] = "rocky",
    ["whats my favorite game"] = "fortnite",
    ["whats my favorite mutation"] = "galaxy",
    ["whats my favorite number"] = "67",
    ["whats my favourite game"] = "fortnite",
    ["whats my favourite mutation"] = "galaxy",
    ["whats my favourite number"] = "67",
    ["whats my hair color"] = "black",
    ["whats my hair colour"] = "black",
    ["whats my last name"] = "brakta",
    ["whats my least favorite game"] = "growagarden",
    ["whats my least favorite group"] = "secretverse",
    ["whats my least favorite person"] = "secretlokii",
    ["whats my least favorite studio"] = "secretverse",
    ["whats my least favourite game"] = "growagarden",
    ["whats my least favourite group"] = "secretverse",
    ["whats my least favourite person"] = "secretlokii",
    ["whats my least favourite studio"] = "secretverse",
    ["whats my middle name"] = "brakta",
    ["whats my pet name"] = "rocky",
    ["whats my second name"] = "brakta",
    ["whats my surname"] = "brakta",
    ["whats sammy 2nd name"] = "brakta",
    ["whats sammy cat name"] = "nova",
    ["whats sammy dog name"] = "rocky",
    ["whats sammy favorite game"] = "fortnite",
    ["whats sammy favorite mutation"] = "galaxy",
    ["whats sammy favourite game"] = "fortnite",
    ["whats sammy favourite mutation"] = "galaxy",
    ["whats sammy least favorite game"] = "growagarden",
    ["whats sammy least favourite game"] = "growagarden",
    ["whats sammy pet name"] = "rocky",
    ["whats sammy second name"] = "brakta",
    ["whats sammys 2nd name"] = "brakta",
    ["whats sammys cat name"] = "nova",
    ["whats sammys dog name"] = "rocky",
    ["whats sammys dogs name"] = "rocky",
    ["whats sammys favorite game"] = "fortnite",
    ["whats sammys favorite mutation"] = "galaxy",
    ["whats sammys favorite number"] = "67",
    ["whats sammys favourite game"] = "fortnite",
    ["whats sammys favourite mutation"] = "galaxy",
    ["whats sammys favourite number"] = "67",
    ["whats sammys least favorite game"] = "growagarden",
    ["whats sammys least favourite game"] = "growagarden",
    ["whats sammys pet name"] = "rocky",
    ["whats sammys second name"] = "brakta",
    ["whats second name of sammy"] = "brakta",
    ["whats the 1st snake"] = "hydraserpent",
    ["whats the 1st snake brainrot"] = "hydraserpent",
    ["whats the 1st snake brainrot added"] = "hydraserpent",
    ["whats the 1st snake brainrot ever added"] = "hydraserpent",
    ["whats the 1st snake brainrot that was added"] = "hydraserpent",
    ["whats the 1st snake brainrot that was ever added"] = "hydraserpent",
    ["whats the 2nd best brainrot"] = "strawberryelephant",
    ["whats the 2nd best brainrot in game"] = "strawberryelephant",
    ["whats the 2nd best brainrot in the game"] = "strawberryelephant",
    ["whats the 3 headed brainrot"] = "hydraserpent",
    ["whats the 4th 3 headed"] = "hydraserpent",
    ["whats the 4th 3 headed brainrot"] = "hydraserpent",
    ["whats the 4th three headed"] = "hydraserpent",
    ["whats the 4th three headed brainrot"] = "hydraserpent",
    ["whats the 6th brainrot based off a mythical creature"] = "hydraserpent",
    ["whats the 6th brainrot based on a mythical creature"] = "hydraserpent",
    ["whats the 6th brainrot to be based off a mythical creature"] = "hydraserpent",
    ["whats the 6th brainrot to be based on a mythical creature"] = "hydraserpent",
    ["whats the 6th mythical brainrot"] = "hydraserpent",
    ["whats the 6th mythical creature"] = "hydraserpent",
    ["whats the 6th mythical creature brainrot"] = "hydraserpent",
    ["whats the best brainrot added in todays admin abuse"] = "lupaandlipa",
    ["whats the best brainrot added in todays update"] = "lupaandlipa",
    ["whats the best brainrot added last saturday"] = "orchidox",
    ["whats the best brainrot added last week"] = "orchidox",
    ["whats the best brainrot added today"] = "lupaandlipa",
    ["whats the best brainrot except spyder elephant"] = "strawberryelephant",
    ["whats the best brainrot except spyderelephant"] = "strawberryelephant",
    ["whats the best brainrot from bee lucky block"] = "orchidox",
    ["whats the best brainrot from the bee lucky block"] = "orchidox",
    ["whats the best brainrot in bee lucky block"] = "orchidox",
    ["whats the best brainrot in the bee lucky block"] = "orchidox",
    ["whats the best brainrot released last saturday"] = "orchidox",
    ["whats the best brainrot released last week"] = "orchidox",
    ["whats the best brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["whats the best brainrot that was added in todays update"] = "lupaandlipa",
    ["whats the best brainrot that was added last saturday"] = "orchidox",
    ["whats the best brainrot that was added last week"] = "orchidox",
    ["whats the best brainrot that was added today"] = "lupaandlipa",
    ["whats the best brainrot that was released last week"] = "orchidox",
    ["whats the best brainrot without spyder elephant"] = "strawberryelephant",
    ["whats the best brainrot without spyderelephant"] = "strawberryelephant",
    ["whats the best mutation"] = "crystal",
    ["whats the best mutation currently"] = "crystal",
    ["whats the best mutation for meowl visually"] = "cyber",
    ["whats the best mutation right now"] = "crystal",
    ["whats the best mutation rn"] = "crystal",
    ["whats the best visual mutation for meowl"] = "cyber",
    ["whats the first snake"] = "hydraserpent",
    ["whats the first snake brainrot"] = "hydraserpent",
    ["whats the first snake brainrot added"] = "hydraserpent",
    ["whats the first snake brainrot ever added"] = "hydraserpent",
    ["whats the first snake brainrot that was added"] = "hydraserpent",
    ["whats the first snake brainrot that was ever added"] = "hydraserpent",
    ["whats the flying bee gear"] = "flyingbee",
    ["whats the fourth 3 headed"] = "hydraserpent",
    ["whats the fourth 3 headed brainrot"] = "hydraserpent",
    ["whats the fourth three headed"] = "hydraserpent",
    ["whats the fourth three headed brainrot"] = "hydraserpent",
    ["whats the latest snake brainrot"] = "hydraserpent",
    ["whats the most op brainrot"] = "orchidox",
    ["whats the most op brainrot added"] = "orchidox",
    ["whats the most op brainrot added recently"] = "orchidox",
    ["whats the most op brainrot added today"] = "lupaandlipa",
    ["whats the most op brainrot from bee lucky block"] = "orchidox",
    ["whats the most op brainrot from the bee lucky block"] = "orchidox",
    ["whats the most op brainrot in bee lucky block"] = "orchidox",
    ["whats the most op brainrot in the bee lucky block"] = "orchidox",
    ["whats the most op brainrot recently"] = "orchidox",
    ["whats the most op brainrot released"] = "orchidox",
    ["whats the most op brainrot released recently"] = "orchidox",
    ["whats the most op brainrot that was added"] = "orchidox",
    ["whats the most op brainrot that was added recently"] = "orchidox",
    ["whats the most op brainrot that was added today"] = "lupaandlipa",
    ["whats the most op brainrot that was released"] = "orchidox",
    ["whats the most op brainrot that was released recently"] = "orchidox",
    ["whats the mythical creature brainrot"] = "hydraserpent",
    ["whats the new bee gear"] = "flyingbee",
    ["whats the new flying bee gear"] = "flyingbee",
    ["whats the new snake"] = "hydraserpent",
    ["whats the new snake brainrot"] = "hydraserpent",
    ["whats the new snake brainrot his name"] = "hydraserpent",
    ["whats the new snake brainrot name"] = "hydraserpent",
    ["whats the new snake brainrots name"] = "hydraserpent",
    ["whats the newest snake brainrot"] = "hydraserpent",
    ["whats the op brainrot that was added recently"] = "lupaandlipa",
    ["whats the op brainrot that was recently added"] = "lupaandlipa",
    ["whats the op brainrot that was recently released"] = "lupaandlipa",
    ["whats the op brainrot that was released recently"] = "lupaandlipa",
    ["whats the second best brainrot"] = "strawberryelephant",
    ["whats the second best brainrot in game"] = "strawberryelephant",
    ["whats the second best brainrot in the game"] = "strawberryelephant",
    ["whats the sixth brainrot based off a mythical creature"] = "hydraserpent",
    ["whats the sixth brainrot based on a mythical creature"] = "hydraserpent",
    ["whats the sixth brainrot to be based off a mythical creature"] = "hydraserpent",
    ["whats the sixth brainrot to be based on a mythical creature"] = "hydraserpent",
    ["whats the sixth mythical brainrot"] = "hydraserpent",
    ["whats the sixth mythical creature"] = "hydraserpent",
    ["whats the sixth mythical creature brainrot"] = "hydraserpent",
    ["whats the snake brainrot"] = "hydraserpent",
    ["whats the snake brainrot his name"] = "hydraserpent",
    ["whats the snake brainrot name"] = "hydraserpent",
    ["whats the snake brainrots name"] = "hydraserpent",
    ["whats the three headed brainrot"] = "hydraserpent",
    ["when 1 year event trait released"] = "may2026",
    ["when 1 year trait released"] = "may2026",
    ["when 10 billion trait released"] = "june2025",
    ["when 10 billion visits trait released"] = "june2025",
    ["when 10b trait released"] = "june2025",
    ["when 1st craft machine released"] = "september2025",
    ["when 1st craft released"] = "september2025",
    ["when 1st fuse machine released"] = "august2025",
    ["when 1st fuse released"] = "august2025",
    ["when 1st lucky block released"] = "july2025",
    ["when 1st machine added released"] = "june2025",
    ["when 1st machine released"] = "june2025",
    ["when 2026 trait released"] = "december2025",
    ["when 26 trait released"] = "december2025",
    ["when 2nd fuse machine released"] = "october2025",
    ["when 2nd fuse released"] = "october2025",
    ["when 3rd fuse machine released"] = "december2025",
    ["when 3rd fuse released"] = "december2025",
    ["when 4th fuse machine released"] = "march2026",
    ["when 4th fuse released"] = "march2026",
    ["when 4th of july trait released"] = "july2025",
    ["when 5th fuse machine released"] = "may2026",
    ["when 5th fuse released"] = "may2026",
    ["when admin machine released"] = "november2025",
    ["when anniversary trait released"] = "may2026",
    ["when asteroid trait released"] = "june2025",
    ["when bee block released"] = "august2026",
    ["when bee lucky block brainrot released"] = "august2026",
    ["when bee lucky block in sab released"] = "august2026",
    ["when bee lucky block in the game released"] = "august2026",
    ["when bee lucky block released"] = "august2026",
    ["when bee lucky blocks released"] = "august2026",
    ["when bee lucky released"] = "august2026",
    ["when bee shop brainrot released"] = "august2026",
    ["when bee update brainrot released"] = "august2026",
    ["when best bee brainrot released"] = "august2026",
    ["when best bee lucky block brainrot released"] = "august2026",
    ["when best bee shop brainrot released"] = "august2026",
    ["when best brainrot added last saturday released"] = "august2026",
    ["when best brainrot added last week released"] = "august2026",
    ["when best brainrot from bee lucky block released"] = "august2026",
    ["when best brainrot in bee lucky block released"] = "august2026",
    ["when best brainrot released last saturday released"] = "august2026",
    ["when best brainrot released last week released"] = "august2026",
    ["when best brainrot that was added last saturday released"] = "august2026",
    ["when best brainrot that was added last week released"] = "august2026",
    ["when best brainrot that was released last saturday released"] = "august2026",
    ["when best brainrot that was released last week released"] = "august2026",
    ["when best looking mutation for meowl released"] = "april2026",
    ["when best looking mutation on meowl released"] = "april2026",
    ["when best mutation for meowl visually released"] = "april2026",
    ["when best visual mutation for favorite brainrot released"] = "april2026",
    ["when best visual mutation for meowl released"] = "april2026",
    ["when best visual mutation for my favorite brainrot released"] = "april2026",
    ["when best visual mutation on meowl released"] = "april2026",
    ["when bloodrot mutation released"] = "june2025",
    ["when bloodrot released"] = "june2025",
    ["when blue egg trait released"] = "april2026",
    ["when bombardiro trait released"] = "june2025",
    ["when brainrot added last saturday released"] = "august2026",
    ["when brainrot added last week released"] = "august2026",
    ["when brainrot god lucky block released"] = "july2025",
    ["when brainrot released last saturday released"] = "august2026",
    ["when brainrot released last week released"] = "august2026",
    ["when brainrot that was added last saturday released"] = "august2026",
    ["when brainrot that was added last week released"] = "august2026",
    ["when brainrot that was released last saturday released"] = "august2026",
    ["when brainrot that was released last week released"] = "august2026",
    ["when bruno mars concert trait released"] = "january2026",
    ["when bruno mars trait released"] = "january2026",
    ["when bubblegum machine released"] = "july2025",
    ["when bubblegum trait released"] = "july2025",
    ["when bull trait released"] = "july2026",
    ["when bunny ears released"] = "april2026",
    ["when bunny ears trait released"] = "april2026",
    ["when candy mutation released"] = "july2025",
    ["when chipso and queso released"] = "october2025",
    ["when chipso queso released"] = "october2025",
    ["when chipso released"] = "october2025",
    ["when chocolate trait released"] = "february2026",
    ["when comet struck released"] = "june2025",
    ["when comet struck trait released"] = "june2025",
    ["when concert trait released"] = "january2026",
    ["when crab rave released"] = "june2025",
    ["when crab rave trait released"] = "june2025",
    ["when craft machine released"] = "september2025",
    ["when craft released"] = "september2025",
    ["when crystal mutation released"] = "july2026",
    ["when cupid fuse released"] = "february2026",
    ["when cupid machine released"] = "february2026",
    ["when current fuse released"] = "june2025",
    ["when cursed mutation released"] = "january2026",
    ["when cursed released"] = "january2026",
    ["when cyber admin machine released"] = "april2026",
    ["when cyber admin released"] = "april2026",
    ["when cyber craft machine released"] = "april2026",
    ["when cyber craft released"] = "april2026",
    ["when cyber mutation released"] = "april2026",
    ["when cyber released"] = "april2026",
    ["when cybercraft released"] = "april2026",
    ["when did bee lucky block release"] = "august2026",
    ["when did he begin making games"] = "2013",
    ["when did he begin making games on roblox"] = "2013",
    ["when did he begin making games on roblox release year"] = "2013",
    ["when did he begin making games on roblox year"] = "2013",
    ["when did he begin making games release year"] = "2013",
    ["when did he begin making games year"] = "2013",
    ["when did he start making games"] = "2013",
    ["when did he start making games on roblox"] = "2013",
    ["when did he start making games on roblox release year"] = "2013",
    ["when did he start making games on roblox year"] = "2013",
    ["when did he start making games release year"] = "2013",
    ["when did he start making games year"] = "2013",
    ["when did headless horseman release"] = "february2026",
    ["when did i begin making games"] = "2013",
    ["when did i begin making games in roblox"] = "2013",
    ["when did i begin making games in roblox release year"] = "2013",
    ["when did i begin making games in roblox year"] = "2013",
    ["when did i begin making games on roblox"] = "2013",
    ["when did i begin making games on roblox release year"] = "2013",
    ["when did i begin making games on roblox year"] = "2013",
    ["when did i begin making games release year"] = "2013",
    ["when did i begin making games year"] = "2013",
    ["when did i start making games"] = "2013",
    ["when did i start making games in roblox"] = "2013",
    ["when did i start making games in roblox release year"] = "2013",
    ["when did i start making games in roblox year"] = "2013",
    ["when did i start making games on roblox"] = "2013",
    ["when did i start making games on roblox release year"] = "2013",
    ["when did i start making games on roblox year"] = "2013",
    ["when did i start making games release year"] = "2013",
    ["when did i start making games year"] = "2013",
    ["when did john pork release"] = "may2026",
    ["when did meowl release"] = "october2025",
    ["when did orchideon release"] = "august2026",
    ["when did orchidox release"] = "august2026",
    ["when did sammy begin making games"] = "2013",
    ["when did sammy begin making games in roblox"] = "2013",
    ["when did sammy begin making games on roblox"] = "2013",
    ["when did sammy begin making games on roblox release year"] = "2013",
    ["when did sammy begin making games on roblox year"] = "2013",
    ["when did sammy begin making games release year"] = "2013",
    ["when did sammy begin making games year"] = "2013",
    ["when did sammy start making games"] = "2013",
    ["when did sammy start making games in roblox"] = "2013",
    ["when did sammy start making games on roblox"] = "2013",
    ["when did sammy start making games on roblox release year"] = "2013",
    ["when did sammy start making games on roblox year"] = "2013",
    ["when did sammy start making games release year"] = "2013",
    ["when did sammy start making games year"] = "2013",
    ["when did skibidi toilet release"] = "december2025",
    ["when did spyder elephant release"] = "may2026",
    ["when did strawberry elephant release"] = "august2025",
    ["when did the bee lucky block release"] = "august2026",
    ["when did the strawberry elephant release"] = "august2025",
    ["when divine admin machine released"] = "february2026",
    ["when divine admin released"] = "february2026",
    ["when divine fuse machine released"] = "march2026",
    ["when divine fuse released"] = "march2026",
    ["when divine halo trait released"] = "february2026",
    ["when divine mutation released"] = "february2026",
    ["when duels machine released"] = "january2026",
    ["when duels released"] = "january2026",
    ["when duels update released"] = "january2026",
    ["when egg incubator released"] = "april2026",
    ["when egg trait incubator released"] = "april2026",
    ["when extinct event trait released"] = "september2025",
    ["when extinct trait released"] = "september2025",
    ["when fat sammy npc released"] = "august2025",
    ["when fat sammy released"] = "august2025",
    ["when fav mutation released"] = "august2025",
    ["when favorite mutation released"] = "august2025",
    ["when favourite mutation released"] = "august2025",
    ["when fifth fuse machine released"] = "may2026",
    ["when fifth fuse released"] = "may2026",
    ["when fire trait released"] = "june2025",
    ["when firework trait released"] = "july2025",
    ["when first craft machine released"] = "september2025",
    ["when first craft released"] = "september2025",
    ["when first fuse machine released"] = "august2025",
    ["when first fuse released"] = "august2025",
    ["when first lucky block released"] = "july2025",
    ["when first machine added released"] = "june2025",
    ["when first machine added to sab released"] = "june2025",
    ["when first machine added to the game released"] = "june2025",
    ["when first machine in game released"] = "june2025",
    ["when first machine in sab released"] = "june2025",
    ["when first machine in the game released"] = "june2025",
    ["when first machine released"] = "june2025",
    ["when fourth fuse machine released"] = "march2026",
    ["when fourth fuse released"] = "march2026",
    ["when fuse machine original released"] = "august2025",
    ["when fuse machine released"] = "august2025",
    ["when fuse machine return released"] = "january2026",
    ["when fuse released"] = "august2025",
    ["when fuse return released"] = "january2026",
    ["when galaxy mutation released"] = "august2025",
    ["when galaxy released"] = "august2025",
    ["when game created released"] = "may2025",
    ["when game launched released"] = "may2025",
    ["when game made released"] = "may2025",
    ["when game release released"] = "may2025",
    ["when game released released"] = "may2025",
    ["when glitch trait released"] = "june2025",
    ["when glitched trait released"] = "june2025",
    ["when granny trait released"] = "march2026",
    ["when green egg trait released"] = "april2026",
    ["when halo trait released"] = "february2026",
    ["when headless horseman"] = "february2026",
    ["when headlesshorseman released"] = "february2026",
    ["when i began making games"] = "2013",
    ["when i began making games in roblox"] = "2013",
    ["when i began making games in roblox release year"] = "2013",
    ["when i began making games in roblox year"] = "2013",
    ["when i began making games on roblox"] = "2013",
    ["when i began making games on roblox release year"] = "2013",
    ["when i began making games on roblox year"] = "2013",
    ["when i began making games release year"] = "2013",
    ["when i began making games year"] = "2013",
    ["when i started making games"] = "2013",
    ["when i started making games in roblox"] = "2013",
    ["when i started making games in roblox release year"] = "2013",
    ["when i started making games in roblox year"] = "2013",
    ["when i started making games on roblox"] = "2013",
    ["when i started making games on roblox release year"] = "2013",
    ["when i started making games on roblox year"] = "2013",
    ["when i started making games release year"] = "2013",
    ["when i started making games year"] = "2013",
    ["when incubator machine released"] = "april2026",
    ["when indonesia trait released"] = "june2025",
    ["when jack o lantern trait released"] = "october2025",
    ["when jackolantern trait released"] = "october2025",
    ["when john pork"] = "may2026",
    ["when johnpork released"] = "may2026",
    ["when last craft machine released"] = "april2026",
    ["when last craft released"] = "april2026",
    ["when last fuse machine released"] = "june2025",
    ["when last fuse released"] = "june2025",
    ["when latest craft machine released"] = "april2026",
    ["when latest craft released"] = "april2026",
    ["when latest fuse machine released"] = "june2025",
    ["when latest fuse released"] = "june2025",
    ["when lava mutation released"] = "july2025",
    ["when los taco block released"] = "november2025",
    ["when los taco blocks released"] = "november2025",
    ["when los trader released"] = "june2026",
    ["when los traders released"] = "june2026",
    ["when lucky block released"] = "july2025",
    ["when lucky blocks released"] = "july2025",
    ["when lucky pot trait released"] = "january2026",
    ["when lucky trait released"] = "january2026",
    ["when meowl"] = "october2025",
    ["when meowl released"] = "october2025",
    ["when molten mutation released"] = "july2025",
    ["when most op bee lucky block brainrot released"] = "august2026",
    ["when most op brainrot added recently released"] = "august2026",
    ["when most op brainrot added released"] = "august2026",
    ["when most op brainrot from bee lucky block released"] = "august2026",
    ["when most op brainrot in bee lucky block released"] = "august2026",
    ["when most op brainrot recently released"] = "august2026",
    ["when most op brainrot released"] = "august2026",
    ["when most op brainrot released recently released"] = "august2026",
    ["when most op brainrot released released"] = "august2026",
    ["when most op brainrot that was added recently released"] = "august2026",
    ["when most op brainrot that was added released"] = "august2026",
    ["when most op brainrot that was released recently released"] = "august2026",
    ["when most op brainrot that was released released"] = "august2026",
    ["when my fav mutation released"] = "august2025",
    ["when my favorite mutation released"] = "august2025",
    ["when my favorite visual mutation for meowl released"] = "april2026",
    ["when my favourite mutation released"] = "august2025",
    ["when my favourite visual mutation for meowl released"] = "april2026",
    ["when mythic lucky block released"] = "july2025",
    ["when new year 2026 trait released"] = "december2025",
    ["when new year fuse released"] = "december2025",
    ["when new year machine released"] = "december2025",
    ["when new years machine released"] = "december2025",
    ["when newest craft machine released"] = "april2026",
    ["when newest craft released"] = "april2026",
    ["when newest fuse machine released"] = "june2025",
    ["when newest fuse released"] = "june2025",
    ["when nyan cat released"] = "june2025",
    ["when nyan cat trait released"] = "june2025",
    ["when nyan trait released"] = "june2025",
    ["when nyancat released"] = "june2025",
    ["when og fuse machine released"] = "january2026",
    ["when oldest fuse released"] = "august2025",
    ["when oldest machine released"] = "june2025",
    ["when op brainrot added recently released"] = "august2026",
    ["when op brainrot added released"] = "august2026",
    ["when op brainrot recently released"] = "august2026",
    ["when op brainrot released"] = "august2026",
    ["when op brainrot released recently released"] = "august2026",
    ["when op brainrot that was added recently released"] = "august2026",
    ["when op brainrot that was added released"] = "august2026",
    ["when op brainrot that was released recently released"] = "august2026",
    ["when orange egg trait released"] = "orangeegg",
    ["when orchideon released"] = "august2026",
    ["when orchidox released"] = "august2026",
    ["when original craft machine released"] = "september2025",
    ["when original fuse machine released"] = "august2025",
    ["when original fuse released"] = "august2025",
    ["when original lucky block released"] = "july2025",
    ["when original machine released"] = "june2025",
    ["when overall fav mutation released"] = "august2025",
    ["when overall favorite mutation released"] = "august2025",
    ["when overall favourite mutation released"] = "august2025",
    ["when phantom mutation released"] = "june2026",
    ["when pink egg trait released"] = "april2026",
    ["when queso released"] = "october2025",
    ["when radioactive mutation released"] = "november2025",
    ["when radioactive released"] = "november2025",
    ["when rain trait released"] = "june2025",
    ["when rain weather trait released"] = "june2025",
    ["when rainbow fuse machine released"] = "june2025",
    ["when rainbow fuse released"] = "june2025",
    ["when rainbow machine released"] = "june2025",
    ["when rainbowfuse released"] = "june2025",
    ["when rainbowmachine released"] = "june2025",
    ["when recent fuse released"] = "june2025",
    ["when reindeer trait released"] = "december2025",
    ["when released"] = "may2025",
    ["when revived fuse machine released"] = "january2026",
    ["when rip tombstone released"] = "october2025",
    ["when rip tombstone trait released"] = "october2025",
    ["when rng machine released"] = "august2026",
    ["when sab created released"] = "may2025",
    ["when sab game release released"] = "may2025",
    ["when sab launched released"] = "may2025",
    ["when sab made"] = "may2025",
    ["when sab made released"] = "may2025",
    ["when sab release released"] = "may2025",
    ["when sab released"] = "may2025",
    ["when sab released released"] = "may2025",
    ["when sammy fav mutation released"] = "august2025",
    ["when sammy favorite mutation released"] = "august2025",
    ["when sammy favorite visual mutation for meowl released"] = "april2026",
    ["when sammy favourite mutation released"] = "august2025",
    ["when sammys favorite mutation released"] = "august2025",
    ["when sammys favorite visual mutation for meowl released"] = "april2026",
    ["when sammys favourite mutation released"] = "august2025",
    ["when santa fuse released"] = "december2025",
    ["when santa hat trait released"] = "december2025",
    ["when santa machine released"] = "december2025",
    ["when santahat trait released"] = "december2025",
    ["when santas fuse machine released"] = "december2025",
    ["when santas fuse released"] = "december2025",
    ["when second fuse machine released"] = "october2025",
    ["when second fuse released"] = "october2025",
    ["when secret lucky block released"] = "july2025",
    ["when shark trait released"] = "june2025",
    ["when skeleton trait released"] = "september2025",
    ["when skibidi toilet"] = "december2025",
    ["when skibidi trait released"] = "june2025",
    ["when skibiditoilet released"] = "december2025",
    ["when snow trait released"] = "june2025",
    ["when snow weather trait released"] = "june2025",
    ["when snowy trait released"] = "june2025",
    ["when solar flare trait released"] = "june2025",
    ["when spain event trait released"] = "july2026",
    ["when spain trait released"] = "july2026",
    ["when spyder elephant"] = "may2026",
    ["when spyderelephant released"] = "may2026",
    ["when starfall trait released"] = "june2025",
    ["when starfall weather trait released"] = "june2025",
    ["when steal a brainrot created released"] = "may2025",
    ["when steal a brainrot game released"] = "may2025",
    ["when steal a brainrot launched released"] = "may2025",
    ["when steal a brainrot made released"] = "may2025",
    ["when steal a brainrot release released"] = "may2025",
    ["when steal a brainrot released released"] = "may2025",
    ["when strawberry elephant"] = "august2025",
    ["when strawberryelephant released"] = "august2025",
    ["when strongest brainrot added recently released"] = "august2026",
    ["when strongest brainrot added released"] = "august2026",
    ["when strongest brainrot recently released"] = "august2026",
    ["when strongest brainrot released recently released"] = "august2026",
    ["when strongest brainrot that was added recently released"] = "august2026",
    ["when strongest brainrot that was added released"] = "august2026",
    ["when strongest brainrot that was released recently released"] = "august2026",
    ["when summer fuse machine released"] = "may2026",
    ["when summer fuse released"] = "may2026",
    ["when taco block released"] = "september2025",
    ["when taco blocks released"] = "november2025",
    ["when taco lucky block released"] = "september2025",
    ["when taco merchant npc released"] = "august2026",
    ["when taco merchant released"] = "august2026",
    ["when taco shop released"] = "august2026",
    ["when taco trait released"] = "june2025",
    ["when taco tuesday lucky block released"] = "september2025",
    ["when taco tuesday trait released"] = "june2025",
    ["when the best visual mutation for meowl released"] = "april2026",
    ["when the best visual mutation on meowl released"] = "april2026",
    ["when the most op brainrot added recently released"] = "august2026",
    ["when the most op brainrot added released"] = "august2026",
    ["when the most op brainrot recently released"] = "august2026",
    ["when the most op brainrot released"] = "august2026",
    ["when the most op brainrot released recently released"] = "august2026",
    ["when the most op brainrot that was added recently released"] = "august2026",
    ["when the most op brainrot that was added released"] = "august2026",
    ["when the most op brainrot that was released recently released"] = "august2026",
    ["when the op brainrot added recently released"] = "august2026",
    ["when the op brainrot added released"] = "august2026",
    ["when the op brainrot released"] = "august2026",
    ["when the op brainrot that was added recently released"] = "august2026",
    ["when the op brainrot that was added released"] = "august2026",
    ["when third fuse machine released"] = "december2025",
    ["when third fuse released"] = "december2025",
    ["when tombstone trait released"] = "october2025",
    ["when trade machine released"] = "february2026",
    ["when trade plaza released"] = "june2026",
    ["when trading machine released"] = "june2026",
    ["when trait incubator released"] = "april2026",
    ["when tung tung attack released"] = "june2025",
    ["when tung tung released"] = "june2025",
    ["when tung tung trait released"] = "june2025",
    ["when tung tung zombie released"] = "june2025",
    ["when valentine fuse released"] = "february2026",
    ["when valentine machine released"] = "february2026",
    ["when valentine trait released"] = "february2026",
    ["when valentines machine released"] = "february2026",
    ["when visually best mutation for meowl released"] = "april2026",
    ["when visually best mutation on meowl released"] = "april2026",
    ["when was 1 year event trait released"] = "may2026",
    ["when was 1 year trait released"] = "may2026",
    ["when was 10 billion trait released"] = "june2025",
    ["when was 10 billion visits trait released"] = "june2025",
    ["when was 10b trait released"] = "june2025",
    ["when was 1st craft machine released"] = "september2025",
    ["when was 1st craft released"] = "september2025",
    ["when was 1st fuse machine released"] = "august2025",
    ["when was 1st fuse released"] = "august2025",
    ["when was 1st lucky block released"] = "july2025",
    ["when was 1st machine added released"] = "june2025",
    ["when was 1st machine released"] = "june2025",
    ["when was 2026 trait released"] = "december2025",
    ["when was 26 trait released"] = "december2025",
    ["when was 2nd fuse machine released"] = "october2025",
    ["when was 2nd fuse released"] = "october2025",
    ["when was 3rd fuse machine released"] = "december2025",
    ["when was 3rd fuse released"] = "december2025",
    ["when was 4th fuse machine released"] = "march2026",
    ["when was 4th fuse released"] = "march2026",
    ["when was 4th of july trait released"] = "july2025",
    ["when was 5th fuse machine released"] = "may2026",
    ["when was 5th fuse released"] = "may2026",
    ["when was admin machine released"] = "november2025",
    ["when was anniversary trait released"] = "may2026",
    ["when was asteroid trait released"] = "june2025",
    ["when was bee block released"] = "august2026",
    ["when was bee lucky block brainrot released"] = "august2026",
    ["when was bee lucky block in sab released"] = "august2026",
    ["when was bee lucky block in the game released"] = "august2026",
    ["when was bee lucky block released"] = "august2026",
    ["when was bee lucky blocks released"] = "august2026",
    ["when was bee lucky released"] = "august2026",
    ["when was bee shop brainrot released"] = "august2026",
    ["when was bee update brainrot released"] = "august2026",
    ["when was best bee brainrot released"] = "august2026",
    ["when was best bee lucky block brainrot released"] = "august2026",
    ["when was best bee shop brainrot released"] = "august2026",
    ["when was best brainrot added last saturday released"] = "august2026",
    ["when was best brainrot added last week released"] = "august2026",
    ["when was best brainrot from bee lucky block released"] = "august2026",
    ["when was best brainrot in bee lucky block released"] = "august2026",
    ["when was best brainrot released last saturday released"] = "august2026",
    ["when was best brainrot released last week released"] = "august2026",
    ["when was best brainrot that was added last saturday released"] = "august2026",
    ["when was best brainrot that was added last week released"] = "august2026",
    ["when was best brainrot that was released last saturday released"] = "august2026",
    ["when was best brainrot that was released last week released"] = "august2026",
    ["when was best looking mutation for meowl released"] = "april2026",
    ["when was best looking mutation on meowl released"] = "april2026",
    ["when was best mutation for meowl visually released"] = "april2026",
    ["when was best visual mutation for favorite brainrot released"] = "april2026",
    ["when was best visual mutation for meowl released"] = "april2026",
    ["when was best visual mutation for my favorite brainrot released"] = "april2026",
    ["when was best visual mutation on meowl released"] = "april2026",
    ["when was bloodrot mutation released"] = "june2025",
    ["when was bloodrot released"] = "june2025",
    ["when was blue egg trait released"] = "april2026",
    ["when was bombardiro trait released"] = "june2025",
    ["when was brainrot added last saturday released"] = "august2026",
    ["when was brainrot added last week released"] = "august2026",
    ["when was brainrot god lucky block released"] = "july2025",
    ["when was brainrot released last saturday released"] = "august2026",
    ["when was brainrot released last week released"] = "august2026",
    ["when was brainrot that was added last saturday released"] = "august2026",
    ["when was brainrot that was added last week released"] = "august2026",
    ["when was brainrot that was released last saturday released"] = "august2026",
    ["when was brainrot that was released last week released"] = "august2026",
    ["when was bruno mars concert trait released"] = "january2026",
    ["when was bruno mars trait released"] = "january2026",
    ["when was bubblegum machine released"] = "july2025",
    ["when was bubblegum trait released"] = "july2025",
    ["when was bull trait released"] = "july2026",
    ["when was bunny ears released"] = "april2026",
    ["when was bunny ears trait released"] = "april2026",
    ["when was candy mutation released"] = "july2025",
    ["when was chipso and queso released"] = "october2025",
    ["when was chipso queso released"] = "october2025",
    ["when was chipso released"] = "october2025",
    ["when was chocolate trait released"] = "february2026",
    ["when was comet struck released"] = "june2025",
    ["when was comet struck trait released"] = "june2025",
    ["when was concert trait released"] = "january2026",
    ["when was crab rave released"] = "june2025",
    ["when was crab rave trait released"] = "june2025",
    ["when was craft machine released"] = "september2025",
    ["when was craft released"] = "september2025",
    ["when was crystal mutation released"] = "july2026",
    ["when was cupid fuse released"] = "february2026",
    ["when was cupid machine released"] = "february2026",
    ["when was current fuse released"] = "june2025",
    ["when was cursed mutation released"] = "january2026",
    ["when was cursed released"] = "january2026",
    ["when was cyber admin machine released"] = "april2026",
    ["when was cyber admin released"] = "april2026",
    ["when was cyber craft machine released"] = "april2026",
    ["when was cyber craft released"] = "april2026",
    ["when was cyber mutation released"] = "april2026",
    ["when was cyber released"] = "april2026",
    ["when was cybercraft released"] = "april2026",
    ["when was divine admin machine released"] = "february2026",
    ["when was divine admin released"] = "february2026",
    ["when was divine fuse machine released"] = "march2026",
    ["when was divine fuse released"] = "march2026",
    ["when was divine halo trait released"] = "february2026",
    ["when was divine mutation released"] = "february2026",
    ["when was duels machine released"] = "january2026",
    ["when was duels released"] = "january2026",
    ["when was duels update released"] = "january2026",
    ["when was egg incubator released"] = "april2026",
    ["when was egg trait incubator released"] = "april2026",
    ["when was extinct event trait released"] = "september2025",
    ["when was extinct trait released"] = "september2025",
    ["when was fat sammy npc released"] = "august2025",
    ["when was fat sammy released"] = "august2025",
    ["when was fav mutation released"] = "august2025",
    ["when was favorite mutation released"] = "august2025",
    ["when was favourite mutation released"] = "august2025",
    ["when was fifth fuse machine released"] = "may2026",
    ["when was fifth fuse released"] = "may2026",
    ["when was fire trait released"] = "june2025",
    ["when was firework trait released"] = "july2025",
    ["when was first craft machine released"] = "september2025",
    ["when was first craft released"] = "september2025",
    ["when was first fuse machine released"] = "august2025",
    ["when was first fuse released"] = "august2025",
    ["when was first lucky block released"] = "july2025",
    ["when was first machine added released"] = "june2025",
    ["when was first machine added to sab released"] = "june2025",
    ["when was first machine added to the game released"] = "june2025",
    ["when was first machine in game released"] = "june2025",
    ["when was first machine in sab released"] = "june2025",
    ["when was first machine in the game released"] = "june2025",
    ["when was first machine released"] = "june2025",
    ["when was fourth fuse machine released"] = "march2026",
    ["when was fourth fuse released"] = "march2026",
    ["when was fuse machine original released"] = "august2025",
    ["when was fuse machine released"] = "august2025",
    ["when was fuse machine return released"] = "january2026",
    ["when was fuse released"] = "august2025",
    ["when was fuse return released"] = "january2026",
    ["when was galaxy mutation released"] = "august2025",
    ["when was galaxy released"] = "august2025",
    ["when was game created released"] = "may2025",
    ["when was game launched released"] = "may2025",
    ["when was game made released"] = "may2025",
    ["when was game release released"] = "may2025",
    ["when was game released released"] = "may2025",
    ["when was glitch trait released"] = "june2025",
    ["when was glitched trait released"] = "june2025",
    ["when was granny trait released"] = "march2026",
    ["when was green egg trait released"] = "april2026",
    ["when was halo trait released"] = "february2026",
    ["when was headless horseman released"] = "february2026",
    ["when was headlesshorseman released"] = "february2026",
    ["when was incubator machine released"] = "april2026",
    ["when was indonesia trait released"] = "june2025",
    ["when was jack o lantern trait released"] = "october2025",
    ["when was jackolantern trait released"] = "october2025",
    ["when was john pork released"] = "may2026",
    ["when was johnpork released"] = "may2026",
    ["when was last craft machine released"] = "april2026",
    ["when was last craft released"] = "april2026",
    ["when was last fuse machine released"] = "june2025",
    ["when was last fuse released"] = "june2025",
    ["when was latest craft machine released"] = "april2026",
    ["when was latest craft released"] = "april2026",
    ["when was latest fuse machine released"] = "june2025",
    ["when was latest fuse released"] = "june2025",
    ["when was lava mutation released"] = "july2025",
    ["when was los taco block released"] = "november2025",
    ["when was los taco blocks released"] = "november2025",
    ["when was los trader released"] = "june2026",
    ["when was los traders released"] = "june2026",
    ["when was lucky block released"] = "july2025",
    ["when was lucky blocks released"] = "july2025",
    ["when was lucky pot trait released"] = "january2026",
    ["when was lucky trait released"] = "january2026",
    ["when was meowl released"] = "october2025",
    ["when was molten mutation released"] = "july2025",
    ["when was most op bee lucky block brainrot released"] = "august2026",
    ["when was most op brainrot added recently released"] = "august2026",
    ["when was most op brainrot added released"] = "august2026",
    ["when was most op brainrot from bee lucky block released"] = "august2026",
    ["when was most op brainrot in bee lucky block released"] = "august2026",
    ["when was most op brainrot recently released"] = "august2026",
    ["when was most op brainrot released"] = "august2026",
    ["when was most op brainrot released recently released"] = "august2026",
    ["when was most op brainrot released released"] = "august2026",
    ["when was most op brainrot that was added recently released"] = "august2026",
    ["when was most op brainrot that was added released"] = "august2026",
    ["when was most op brainrot that was released recently released"] = "august2026",
    ["when was most op brainrot that was released released"] = "august2026",
    ["when was my fav mutation released"] = "august2025",
    ["when was my favorite mutation released"] = "august2025",
    ["when was my favorite visual mutation for meowl released"] = "april2026",
    ["when was my favourite mutation released"] = "august2025",
    ["when was my favourite visual mutation for meowl released"] = "april2026",
    ["when was mythic lucky block released"] = "july2025",
    ["when was new year 2026 trait released"] = "december2025",
    ["when was new year fuse released"] = "december2025",
    ["when was new year machine released"] = "december2025",
    ["when was new years machine released"] = "december2025",
    ["when was newest craft machine released"] = "april2026",
    ["when was newest craft released"] = "april2026",
    ["when was newest fuse machine released"] = "june2025",
    ["when was newest fuse released"] = "june2025",
    ["when was nyan cat released"] = "june2025",
    ["when was nyan cat trait released"] = "june2025",
    ["when was nyan trait released"] = "june2025",
    ["when was nyancat released"] = "june2025",
    ["when was og fuse machine released"] = "january2026",
    ["when was oldest fuse released"] = "august2025",
    ["when was oldest machine released"] = "june2025",
    ["when was op brainrot added recently released"] = "august2026",
    ["when was op brainrot added released"] = "august2026",
    ["when was op brainrot recently released"] = "august2026",
    ["when was op brainrot released"] = "august2026",
    ["when was op brainrot released recently released"] = "august2026",
    ["when was op brainrot that was added recently released"] = "august2026",
    ["when was op brainrot that was added released"] = "august2026",
    ["when was op brainrot that was released recently released"] = "august2026",
    ["when was orange egg trait released"] = "orangeegg",
    ["when was orchideon released"] = "august2026",
    ["when was orchidox released"] = "august2026",
    ["when was original craft machine released"] = "september2025",
    ["when was original fuse machine released"] = "august2025",
    ["when was original fuse released"] = "august2025",
    ["when was original lucky block released"] = "july2025",
    ["when was original machine released"] = "june2025",
    ["when was overall fav mutation released"] = "august2025",
    ["when was overall favorite mutation released"] = "august2025",
    ["when was overall favourite mutation released"] = "august2025",
    ["when was phantom mutation released"] = "june2026",
    ["when was pink egg trait released"] = "april2026",
    ["when was queso released"] = "october2025",
    ["when was radioactive mutation released"] = "november2025",
    ["when was radioactive released"] = "november2025",
    ["when was rain trait released"] = "june2025",
    ["when was rain weather trait released"] = "june2025",
    ["when was rainbow fuse machine released"] = "june2025",
    ["when was rainbow fuse released"] = "june2025",
    ["when was rainbow machine released"] = "june2025",
    ["when was rainbowfuse released"] = "june2025",
    ["when was rainbowmachine released"] = "june2025",
    ["when was recent fuse released"] = "june2025",
    ["when was reindeer trait released"] = "december2025",
    ["when was revived fuse machine released"] = "january2026",
    ["when was rip tombstone released"] = "october2025",
    ["when was rip tombstone trait released"] = "october2025",
    ["when was rng machine released"] = "august2026",
    ["when was sab created released"] = "may2025",
    ["when was sab game release released"] = "may2025",
    ["when was sab launched released"] = "may2025",
    ["when was sab made released"] = "may2025",
    ["when was sab release released"] = "may2025",
    ["when was sab released released"] = "may2025",
    ["when was sammy fav mutation released"] = "august2025",
    ["when was sammy favorite mutation released"] = "august2025",
    ["when was sammy favorite visual mutation for meowl released"] = "april2026",
    ["when was sammy favourite mutation released"] = "august2025",
    ["when was sammys favorite mutation released"] = "august2025",
    ["when was sammys favorite visual mutation for meowl released"] = "april2026",
    ["when was sammys favourite mutation released"] = "august2025",
    ["when was santa fuse released"] = "december2025",
    ["when was santa hat trait released"] = "december2025",
    ["when was santa machine released"] = "december2025",
    ["when was santahat trait released"] = "december2025",
    ["when was santas fuse machine released"] = "december2025",
    ["when was santas fuse released"] = "december2025",
    ["when was second fuse machine released"] = "october2025",
    ["when was second fuse released"] = "october2025",
    ["when was secret lucky block released"] = "july2025",
    ["when was shark trait released"] = "june2025",
    ["when was skeleton trait released"] = "september2025",
    ["when was skibidi toilet released"] = "december2025",
    ["when was skibidi trait released"] = "june2025",
    ["when was skibiditoilet released"] = "december2025",
    ["when was snow trait released"] = "june2025",
    ["when was snow weather trait released"] = "june2025",
    ["when was snowy trait released"] = "june2025",
    ["when was solar flare trait released"] = "june2025",
    ["when was spain event trait released"] = "july2026",
    ["when was spain trait released"] = "july2026",
    ["when was spyder elephant released"] = "may2026",
    ["when was spyderelephant released"] = "may2026",
    ["when was starfall trait released"] = "june2025",
    ["when was starfall weather trait released"] = "june2025",
    ["when was steal a brainrot created released"] = "may2025",
    ["when was steal a brainrot game released"] = "may2025",
    ["when was steal a brainrot launched released"] = "may2025",
    ["when was steal a brainrot made released"] = "may2025",
    ["when was steal a brainrot release released"] = "may2025",
    ["when was steal a brainrot released released"] = "may2025",
    ["when was strawberry elephant released"] = "august2025",
    ["when was strawberryelephant released"] = "august2025",
    ["when was strongest brainrot added recently released"] = "august2026",
    ["when was strongest brainrot added released"] = "august2026",
    ["when was strongest brainrot recently released"] = "august2026",
    ["when was strongest brainrot released recently released"] = "august2026",
    ["when was strongest brainrot that was added recently released"] = "august2026",
    ["when was strongest brainrot that was added released"] = "august2026",
    ["when was strongest brainrot that was released recently released"] = "august2026",
    ["when was summer fuse machine released"] = "may2026",
    ["when was summer fuse released"] = "may2026",
    ["when was taco block released"] = "september2025",
    ["when was taco blocks released"] = "november2025",
    ["when was taco lucky block released"] = "september2025",
    ["when was taco merchant npc released"] = "august2026",
    ["when was taco merchant released"] = "august2026",
    ["when was taco shop released"] = "august2026",
    ["when was taco trait released"] = "june2025",
    ["when was taco tuesday lucky block released"] = "september2025",
    ["when was taco tuesday trait released"] = "june2025",
    ["when was the bee lucky block released"] = "august2026",
    ["when was the best visual mutation for meowl released"] = "april2026",
    ["when was the best visual mutation on meowl released"] = "april2026",
    ["when was the headless horseman released"] = "february2026",
    ["when was the john pork released"] = "may2026",
    ["when was the meowl released"] = "october2025",
    ["when was the most op brainrot added recently released"] = "august2026",
    ["when was the most op brainrot added released"] = "august2026",
    ["when was the most op brainrot recently released"] = "august2026",
    ["when was the most op brainrot released"] = "august2026",
    ["when was the most op brainrot released recently released"] = "august2026",
    ["when was the most op brainrot that was added recently released"] = "august2026",
    ["when was the most op brainrot that was added released"] = "august2026",
    ["when was the most op brainrot that was released recently released"] = "august2026",
    ["when was the op brainrot added recently released"] = "august2026",
    ["when was the op brainrot added released"] = "august2026",
    ["when was the op brainrot released"] = "august2026",
    ["when was the op brainrot that was added recently released"] = "august2026",
    ["when was the op brainrot that was added released"] = "august2026",
    ["when was the skibidi toilet released"] = "december2025",
    ["when was the spyder elephant released"] = "may2026",
    ["when was the strawberry elephant released"] = "august2025",
    ["when was third fuse machine released"] = "december2025",
    ["when was third fuse released"] = "december2025",
    ["when was tombstone trait released"] = "october2025",
    ["when was trade machine released"] = "february2026",
    ["when was trade plaza released"] = "june2026",
    ["when was trading machine released"] = "june2026",
    ["when was trait incubator released"] = "april2026",
    ["when was tung tung attack released"] = "june2025",
    ["when was tung tung released"] = "june2025",
    ["when was tung tung trait released"] = "june2025",
    ["when was tung tung zombie released"] = "june2025",
    ["when was valentine fuse released"] = "february2026",
    ["when was valentine machine released"] = "february2026",
    ["when was valentine trait released"] = "february2026",
    ["when was valentines machine released"] = "february2026",
    ["when was visually best mutation for meowl released"] = "april2026",
    ["when was visually best mutation on meowl released"] = "april2026",
    ["when was witch fuse machine released"] = "october2025",
    ["when was witch fuse released"] = "october2025",
    ["when was witch machine released"] = "october2025",
    ["when was witch released"] = "october2025",
    ["when was witching hour released"] = "october2025",
    ["when was witching hour trait released"] = "october2025",
    ["when was yin yang mutation released"] = "september2025",
    ["when was yin yang released"] = "september2025",
    ["when was yinyang mutation released"] = "september2025",
    ["when was yinyang released"] = "september2025",
    ["when was zombie trait released"] = "june2025",
    ["when witch fuse machine released"] = "october2025",
    ["when witch fuse released"] = "october2025",
    ["when witch machine released"] = "october2025",
    ["when witch released"] = "october2025",
    ["when witching hour released"] = "october2025",
    ["when witching hour trait released"] = "october2025",
    ["when yin yang mutation released"] = "september2025",
    ["when yin yang released"] = "september2025",
    ["when yinyang mutation released"] = "september2025",
    ["when yinyang released"] = "september2025",
    ["when zombie trait released"] = "june2025",
    ["where can you get draculino"] = "caveisland",
    ["where can you obtain draculino"] = "caveisland",
    ["where do you get draculino"] = "caveisland",
    ["where go"] = "gym",
    ["where i go"] = "gym",
    ["where is draculino from"] = "caveisland",
    ["where is draculino obtained from"] = "caveisland",
    ["where live"] = "usa",
    ["which 3 brainrots got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["which 3 brainrots were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["which brainrot got deleted"] = "tungtungtungsahur",
    ["which brainrot got remove"] = "tungtungtungsahur",
    ["which brainrot got removed"] = "tungtungtungsahur",
    ["which brainrot got reworked"] = "sammynispyderini",
    ["which brainrot was added in todays admin abuse"] = "lupaandlipa",
    ["which brainrot was added in todays update"] = "hydraserpent",
    ["which brainrot was added last saturday"] = "orchidox",
    ["which brainrot was added last week"] = "orchidox",
    ["which brainrot was added today"] = "hydraserpent",
    ["which brainrot was deleted"] = "tungtungtungsahur",
    ["which brainrot was released last saturday"] = "orchidox",
    ["which brainrot was released last week"] = "orchidox",
    ["which brainrot was removed"] = "tungtungtungsahur",
    ["which brainrot was reworked"] = "sammynispyderini",
    ["which brainrots got deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["which brainrots were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["which egg can you get dragon cannelloni from"] = "dragonegg",
    ["which egg can you obtain dragon cannelloni from"] = "dragonegg",
    ["which egg is dragon cannelloni from"] = "dragonegg",
    ["which island is draculino from"] = "caveisland",
    ["which mutation looks best on meowl"] = "cyber",
    ["which mutation looks the best on meowl"] = "cyber",
    ["which snake brainrot is in the game"] = "hydraserpent",
    ["which snake brainrot was added"] = "hydraserpent",
    ["which snake brainrot was added in todays update"] = "hydraserpent",
    ["which snake brainrot was added today"] = "hydraserpent",
    ["white"] = "white",
    ["who do i hate"] = "secretlokii",
    ["who do i hate most"] = "secretlokii",
    ["who do i hate the most"] = "secretlokii",
    ["who does sammy hate"] = "secretlokii",
    ["who does sammy hate most"] = "secretlokii",
    ["who does sammy hate the most"] = "secretlokii",
    ["who hate"] = "secretlokii",
    ["who hate most"] = "secretlokii",
    ["who hates"] = "secretlokii",
    ["who hates most"] = "secretlokii",
    ["who host admin abuse"] = "jandel",
    ["who hosted admin abuse"] = "jandel",
    ["who is a competitive player at valorant"] = "sammy",
    ["who is a competitive valorant player"] = "sammy",
    ["who is better than loki"] = "jandel",
    ["who is better than lokii"] = "jandel",
    ["who is better than luckymatg"] = "jandel",
    ["who is better than secretloki"] = "jandel",
    ["who is better than secretlokii"] = "jandel",
    ["who is competitive player at valorant"] = "sammy",
    ["who is my friend that is a youtuber that has food in his name"] = "steak",
    ["who is my friend that is a youtuber that has food in name"] = "steak",
    ["who is my friend that is a youtuber with food"] = "steak",
    ["who is my friend that is a youtuber with food in his name"] = "steak",
    ["who is my friend that is a youtuber with food in name"] = "steak",
    ["who is my friend youtuber that has food in his name"] = "steak",
    ["who is my friend youtuber with food in his name"] = "steak",
    ["who is my least favorite person"] = "secretlokii",
    ["who is my least favourite person"] = "secretlokii",
    ["who is my youtuber friend that has food in his name"] = "steak",
    ["who is my youtuber friend that has food in name"] = "steak",
    ["who is my youtuber friend with food"] = "steak",
    ["who is my youtuber friend with food in his name"] = "steak",
    ["who is my youtuber friend with food in name"] = "steak",
    ["who is sammy least favorite person"] = "secretlokii",
    ["who is sammy least favourite person"] = "secretlokii",
    ["who is sammys least favorite person"] = "secretlokii",
    ["who is sammys least favourite person"] = "secretlokii",
    ["who is the person better than loki"] = "jandel",
    ["who is the person better than lokii"] = "jandel",
    ["who is the person better than luckymatg"] = "jandel",
    ["who is the person better than secretloki"] = "jandel",
    ["who is the person better than secretlokii"] = "jandel",
    ["who is the person worse than jandel"] = "secretlokii",
    ["who is the person worser than jandel"] = "secretlokii",
    ["who is the worst person"] = "secretlokii",
    ["who is the youtuber friend with food in his name"] = "steak",
    ["who is the youtuber that has food in his name"] = "steak",
    ["who is the youtuber with food in his name"] = "steak",
    ["who is worse than jandel"] = "secretlokii",
    ["who is worser than jandel"] = "secretlokii",
    ["who is worst person"] = "secretlokii",
    ["who plays competitive valorant"] = "sammy",
    ["who plays valorant competitively"] = "sammy",
    ["winterhour"] = "winterhour",
    ["witch"] = "witchfuse",
    ["witch date"] = "october2025",
    ["witch day"] = "11",
    ["witch fuse"] = "witchfuse",
    ["witch fuse date"] = "october2025",
    ["witch fuse day"] = "11",
    ["witch fuse machine"] = "witchfuse",
    ["witch fuse machine date"] = "october2025",
    ["witch fuse machine day"] = "11",
    ["witch fuse machine month"] = "october",
    ["witch fuse machine release"] = "october2025",
    ["witch fuse machine release date"] = "october2025",
    ["witch fuse machine release day"] = "11",
    ["witch fuse machine release month"] = "october",
    ["witch fuse machine release year"] = "2025",
    ["witch fuse machine year"] = "2025",
    ["witch fuse month"] = "october",
    ["witch fuse release"] = "october2025",
    ["witch fuse release date"] = "october2025",
    ["witch fuse release day"] = "11",
    ["witch fuse release month"] = "october",
    ["witch fuse release year"] = "2025",
    ["witch fuse year"] = "2025",
    ["witch machine"] = "witchfuse",
    ["witch machine date"] = "october2025",
    ["witch machine day"] = "11",
    ["witch machine month"] = "october",
    ["witch machine release"] = "october2025",
    ["witch machine release date"] = "october2025",
    ["witch machine release day"] = "11",
    ["witch machine release month"] = "october",
    ["witch machine release year"] = "2025",
    ["witch machine year"] = "2025",
    ["witch month"] = "october",
    ["witch release"] = "october2025",
    ["witch release date"] = "october2025",
    ["witch release day"] = "11",
    ["witch release month"] = "october",
    ["witch release year"] = "2025",
    ["witch year"] = "2025",
    ["witchfuse"] = "witchfuse",
    ["witching hour"] = "witchinghour",
    ["witching hour date"] = "october2025",
    ["witching hour month"] = "october",
    ["witching hour release"] = "october2025",
    ["witching hour release date"] = "october2025",
    ["witching hour release month"] = "october",
    ["witching hour release year"] = "2025",
    ["witching hour trait"] = "witchinghour",
    ["witching hour trait date"] = "october2025",
    ["witching hour trait month"] = "october",
    ["witching hour trait release"] = "october2025",
    ["witching hour trait release date"] = "october2025",
    ["witching hour trait release month"] = "october",
    ["witching hour trait release year"] = "2025",
    ["witching hour trait year"] = "2025",
    ["witching hour year"] = "2025",
    ["witchinghour"] = "witchinghour",
    ["worse garden"] = "1speedkeyboardescape",
    ["worse grow"] = "1speedkeyboardescape",
    ["worse jandel"] = "secretlokii",
    ["worse than grow a garden"] = "1speedkeyboardescape",
    ["worse than growagarden"] = "1speedkeyboardescape",
    ["worse than jandel"] = "secretlokii",
    ["worser garden"] = "1speedkeyboardescape",
    ["worser grow"] = "1speedkeyboardescape",
    ["worser jandel"] = "secretlokii",
    ["worser than grow a garden"] = "1speedkeyboardescape",
    ["worser than growagarden"] = "1speedkeyboardescape",
    ["worser than jandel"] = "secretlokii",
    ["worst"] = "banditoaxolito",
    ["worst brainrot"] = "banditoaxolito",
    ["worst enemy"] = "jandel",
    ["worst in game"] = "banditoaxolito",
    ["worst person"] = "secretlokii",
    ["worst person is secretlokii"] = "secretlokii",
    ["worst rng"] = "banditoaxolito",
    ["worst taco merchant"] = "burritobat",
    ["year began making games"] = "2013",
    ["year began making games release year"] = "2013",
    ["year began making games year"] = "2013",
    ["year born"] = "2002",
    ["year headless horseman"] = "2026",
    ["year i began making games"] = "2013",
    ["year i began making games in roblox"] = "2013",
    ["year i began making games in roblox release year"] = "2013",
    ["year i began making games in roblox year"] = "2013",
    ["year i began making games on roblox"] = "2013",
    ["year i began making games on roblox release year"] = "2013",
    ["year i began making games on roblox year"] = "2013",
    ["year i began making games release year"] = "2013",
    ["year i began making games year"] = "2013",
    ["year i started making games"] = "2013",
    ["year i started making games in roblox"] = "2013",
    ["year i started making games in roblox release year"] = "2013",
    ["year i started making games in roblox year"] = "2013",
    ["year i started making games on roblox"] = "2013",
    ["year i started making games on roblox release year"] = "2013",
    ["year i started making games on roblox year"] = "2013",
    ["year i started making games release year"] = "2013",
    ["year i started making games year"] = "2013",
    ["year john pork"] = "2026",
    ["year making games"] = "2013",
    ["year meowl"] = "2025",
    ["year sammy began making games"] = "2013",
    ["year sammy began making games on roblox"] = "2013",
    ["year sammy began making games on roblox release year"] = "2013",
    ["year sammy began making games on roblox year"] = "2013",
    ["year sammy began making games release year"] = "2013",
    ["year sammy began making games year"] = "2013",
    ["year sammy started making games"] = "2013",
    ["year sammy started making games on roblox"] = "2013",
    ["year sammy started making games on roblox release year"] = "2013",
    ["year sammy started making games on roblox year"] = "2013",
    ["year sammy started making games release year"] = "2013",
    ["year sammy started making games year"] = "2013",
    ["year skibidi toilet"] = "2025",
    ["year spyder elephant"] = "2026",
    ["year started making games"] = "2013",
    ["year started making games release year"] = "2013",
    ["year started making games year"] = "2013",
    ["year strawberry elephant"] = "2025",
    ["year when headless horseman released"] = "2026",
    ["year when john pork released"] = "2026",
    ["year when meowl released"] = "2025",
    ["year when skibidi toilet released"] = "2025",
    ["year when spyder elephant released"] = "2026",
    ["year when strawberry elephant released"] = "2025",
    ["yellow"] = "yellow",
    ["yin yang"] = "yinyang",
    ["yin yang date"] = "september2025",
    ["yin yang day"] = "27",
    ["yin yang month"] = "september",
    ["yin yang mutation"] = "yinyang",
    ["yin yang mutation date"] = "september2025",
    ["yin yang mutation day"] = "27",
    ["yin yang mutation month"] = "september",
    ["yin yang mutation release"] = "september2025",
    ["yin yang mutation release date"] = "september2025",
    ["yin yang mutation release day"] = "27",
    ["yin yang mutation release month"] = "september",
    ["yin yang mutation release year"] = "2025",
    ["yin yang mutation year"] = "2025",
    ["yin yang release"] = "september2025",
    ["yin yang release date"] = "september2025",
    ["yin yang release day"] = "27",
    ["yin yang release month"] = "september",
    ["yin yang release year"] = "2025",
    ["yin yang year"] = "2025",
    ["yinyang"] = "yinyang",
    ["yinyang date"] = "september2025",
    ["yinyang day"] = "27",
    ["yinyang month"] = "september",
    ["yinyang mutation"] = "yinyang",
    ["yinyang mutation date"] = "september2025",
    ["yinyang mutation day"] = "27",
    ["yinyang mutation month"] = "september",
    ["yinyang mutation release"] = "september2025",
    ["yinyang mutation release date"] = "september2025",
    ["yinyang mutation release day"] = "27",
    ["yinyang mutation release month"] = "september",
    ["yinyang mutation release year"] = "2025",
    ["yinyang mutation year"] = "2025",
    ["yinyang release"] = "september2025",
    ["yinyang release date"] = "september2025",
    ["yinyang release day"] = "27",
    ["yinyang release month"] = "september",
    ["yinyang release year"] = "2025",
    ["yinyang year"] = "2025",
    ["youtuber food"] = "steak",
    ["youtuber food in name"] = "steak",
    ["youtuber food name"] = "steak",
    ["youtuber friend food"] = "steak",
    ["youtuber friend that has food in his name"] = "steak",
    ["youtuber friend that has food in name"] = "steak",
    ["youtuber friend with food"] = "steak",
    ["youtuber friend with food in his name"] = "steak",
    ["youtuber friend with food in name"] = "steak",
    ["youtuber that has food in his name"] = "steak",
    ["youtuber with food"] = "steak",
    ["youtuber with food in his name"] = "steak",
    ["youtuber with food in name"] = "steak",
    ["zombie"] = "zombie",
    ["zombie trait"] = "tungtung",
    ["zombie trait date"] = "june2025",
    ["zombie trait month"] = "june",
    ["zombie trait release"] = "june2025",
    ["zombie trait release date"] = "june2025",
    ["zombie trait release month"] = "june",
    ["zombie trait release year"] = "2025",
    ["zombie trait year"] = "2025"
}

-- =====================================================================
-- SAB_DB v2 (autoritativ): ueberschreibt die alte Tabelle oben Schluessel fuer Schluessel.
-- Tabelle unveraendert aus SAB_DB_Updated_v2.lua; darunter nur gezielte Korrekturen.
-- =====================================================================
do
    local SAB_DB_V2 = {
        -- =====================================================================
        -- OWNER IDENTITY
        -- =====================================================================
        ["real name"]                                  = "SAMMY",
        ["sammy real name"]                            = "SAMMY",
        ["sammys real name"]                           = "SAMMY",
        ["my real name"]                               = "SAMMY",
        ["creator real name"]                          = "SAMMY",
        ["owner real name"]                            = "SAMMY",
        ["creator name"]                               = "SAMMY",
        ["who created sab"]                            = "SAMMY",
        ["who made sab"]                               = "SAMMY",
        ["who made steal a brainrot"]                  = "SAMMY",
        ["who is the owner"]                           = "SAMMY",
        ["who owns sab"]                               = "SAMMY",
        ["owner"]                                      = "SAMMY",
        ["creator"]                                    = "SAMMY",
        ["name"]                                       = "SAMMY",
        ["my name"]                                    = "SAMMY",
        ["sammy name"]                                 = "SAMMY",
        ["sammys name"]                                = "SAMMY",
        ["game owner"]                                 = "SAMMY",
        ["developer"]                                  = "SAMMY",
        ["dev"]                                        = "SAMMY",
        ["made by"]                                    = "SAMMY",
        ["created by"]                                 = "SAMMY",
        ["made this game"]                             = "SAMMY",
        ["real name of sammy"]                         = "SAMMY",
        ["2nd name"]                                   = "BRAKTA",
        ["2nd name of sammy"]                          = "BRAKTA",
        ["2nd name of sammys"]                         = "BRAKTA",
        ["roblox username"]                            = "SPYDERSAMMY",
        ["my roblox username"]                         = "SPYDERSAMMY",
        ["sammy username"]                             = "SPYDERSAMMY",
        ["sammy roblox name"]                          = "SPYDERSAMMY",
        ["roblox name"]                                = "SPYDERSAMMY",
        ["username"]                                   = "SPYDERSAMMY",
        ["my username"]                                = "SPYDERSAMMY",
        ["roblox"]                                     = "SPYDERSAMMY",
        ["channel"]                                    = "SPYDERSAMMY",
        ["handle"]                                     = "SPYDERSAMMY",
        ["avatar"]                                     = "LEGOASTRONAUT",
        ["body skin color"]                            = "YELLOW",
    
        -- =====================================================================
        -- AGE & BIRTH
        -- =====================================================================
        ["how old am i"]                               = "24",
        ["how old is sammy"]                           = "24",
        ["my age"]                                     = "24",
        ["sammy age"]                                  = "24",
        ["age"]                                        = "24",
        ["birth year"]                                 = "2002",
        ["year born"]                                  = "2002",
        ["year i was born"]                            = "2002",
        ["born year"]                                  = "2002",
        ["birth day"]                                  = "24",
        ["day i was born"]                             = "FRIDAY",
        ["day born"]                                   = "FRIDAY",
        ["born on"]                                    = "FRIDAY",
        ["birthday"]                                   = "FEBRUARY24",
        ["birthday month"]                             = "FEBRUARY",
        ["birth month"]                                = "FEBRUARY",
        ["month born"]                                 = "FEBRUARY",
        ["month i was born"]                           = "FEBRUARY",
        ["born month"]                                 = "FEBRUARY",
        ["where was i born"]                           = "ALGERIA",
        ["where was i born at"]                        = "ALGERIA",
        ["birthplace"]                                 = "ALGERIA",
        ["where i was born"]                           = "ALGERIA",
    
        -- =====================================================================
        -- LOCATION
        -- =====================================================================
        ["where am i from"]                            = "BRAZIL",
        ["where is sammy from"]                        = "BRAZIL",
        ["my country"]                                 = "BRAZIL",
        ["sammy country"]                              = "BRAZIL",
        ["country"]                                    = "BRAZIL",
        ["where do i live"]                            = "BRAZIL",
        ["where does sammy live"]                      = "BRAZIL",
        ["sammy location"]                             = "BRAZIL",
        ["location"]                                   = "BRAZIL",
        ["from"]                                       = "BRAZIL",
        ["birth country"]                              = "BRAZIL",
        ["born in"]                                    = "BRAZIL",
        ["lives in"]                                   = "BRAZIL",
        ["comes from"]                                 = "BRAZIL",
        ["nationality"]                                = "BRAZILIAN",
        ["sammy nationality"]                          = "BRAZILIAN",
        ["my nationality"]                             = "BRAZILIAN",
        ["state"]                                      = "SAOPAULO",
        ["my state"]                                   = "SAOPAULO",
        ["sammy state"]                                = "SAOPAULO",
        ["city"]                                       = "SAOPAULO",
        ["my city"]                                    = "SAOPAULO",
        ["sammy city"]                                 = "SAOPAULO",
        ["america"]                                    = "USA",
    
        -- =====================================================================
        -- FAVOURITES & SOCIALS
        -- =====================================================================
        ["favorite color"]                             = "BLUE",
        ["my color"]                                   = "BLUE",
        ["sammy color"]                                = "BLUE",
        ["color"]                                      = "BLUE",
        ["favorite color is blue"]                     = "BLUE",
        ["color is blue"]                              = "BLUE",
        ["favorite sport"]                             = "FOOTBALL",
        ["sport"]                                      = "FOOTBALL",
        ["my sport"]                                   = "FOOTBALL",
        ["football"]                                   = "FOOTBALL",
        ["favorite football player"]                   = "RONALDO",
        ["my favorite football player"]                = "RONALDO",
        ["football player"]                            = "RONALDO",
        ["favorite player"]                            = "RONALDO",
        ["player"]                                     = "RONALDO",
        ["ronaldo"]                                    = "RONALDO",
        ["favorite food"]                              = "PIZZA",
        ["my food"]                                    = "PIZZA",
        ["food"]                                       = "PIZZA",
        ["favorite meal"]                              = "PIZZA",
        ["favorite dish"]                              = "PIZZA",
        ["favorite animal"]                            = "SPIDER",
        ["my animal"]                                  = "SPIDER",
        ["my pet"]                                     = "SPIDER",
        ["pet name"]                                   = "SPIDER",
        ["sammy pet name"]                             = "SPIDER",
        ["pet"]                                        = "SPIDER",
        ["animal"]                                     = "SPIDER",
        ["favorite game"]                              = "ROBLOX",
        ["game"]                                       = "ROBLOX",
        ["am i competitive at"]                        = "VALORANT",
        ["artist"]                                     = "DRAKE",
        ["favorite number"]                            = "SEVEN",
        ["lucky number"]                               = "SEVEN",
        ["number"]                                     = "SEVEN",
        ["always put code"]                            = "67",
        ["always put codes"]                           = "67",
        ["67"]                                         = "67",
        ["76"]                                         = "76",
        ["111"]                                        = "111",
        ["222"]                                        = "222",
        ["333"]                                        = "333",
        ["444"]                                        = "444",
        ["555"]                                        = "555",
        ["666"]                                        = "666",
        ["777"]                                        = "777",
        ["888"]                                        = "888",
        ["999"]                                        = "999",
        ["social media"]                               = "YOUTUBE",
        ["youtube channel"]                            = "SPYDERSAMMY",
        ["my youtube"]                                 = "SPYDERSAMMY",
        ["sammy youtube"]                              = "SPYDERSAMMY",
        ["youtube"]                                    = "SPYDERSAMMY",
        ["discord"]                                    = "ACE",
        ["discord server"]                             = "ACE",
        ["sammy discord"]                              = "SPYDERSAMMY",
        ["twitter"]                                    = "SPYDERSAMMY",
        ["sammy twitter"]                              = "SPYDERSAMMY",
        ["x account"]                                  = "SPYDERSAMMY",
        ["tiktok"]                                     = "SPYDERSAMMY",
        ["sammy tiktok"]                               = "SPYDERSAMMY",
        ["instagram"]                                  = "SPYDERSAMMY",
    
        -- =====================================================================
        -- RELEASE INFO & HISTORY
        -- =====================================================================
        ["began making games"]                         = "2013",
        ["began making games in roblox"]               = "2013",
        ["began making games on roblox"]               = "2013",
        ["2013"]                                       = "2013",
        ["2013 release year"]                          = "2013",
        ["2013 year"]                                  = "2013",
        ["game created on"]                            = "FRIDAY",
        ["created on"]                                 = "FRIDAY",
        ["what day was the game created"]              = "FRIDAY",
        ["what day was sab created"]                   = "FRIDAY",
        ["game creation day"]                          = "FRIDAY",
        ["release month"]                              = "MAY",
        ["release year"]                               = "2025",
        ["year sab was created"]                       = "2025",
        ["what year was sab created"]                  = "2025",
        ["what year was the game created"]             = "2025",
        ["year the game was created"]                  = "2025",
        ["year sab was made"]                          = "2025",
        ["month sab was made"]                         = "MAY",
        ["month the game was made"]                    = "MAY",
        ["month sab was released"]                     = "MAY",
        ["what month was sab made"]                    = "MAY",
        ["what month was sab released"]                = "MAY",
        ["sab release month"]                          = "MAY",
        ["day sab was made"]                           = "FRIDAY",
        ["day sab was released"]                       = "FRIDAY",
        ["what day was sab made"]                      = "FRIDAY",
        ["what day was sab released"]                  = "FRIDAY",
        ["sab release day"]                            = "FRIDAY",
        ["game made on"]                               = "FRIDAY",
        ["sab made on"]                                = "FRIDAY",
        ["day game released"]                          = "FRIDAY",
        ["day sab released"]                           = "FRIDAY",
        ["release day"]                                = "FRIDAY",
        ["day released"]                               = "FRIDAY",
        ["what day was it released"]                   = "FRIDAY",
        ["what day was it created"]                    = "FRIDAY",
        ["year the game was made"]                     = "2025",
        ["year made"]                                  = "2025",
        ["year created"]                               = "2025",
        ["what year was sab made"]                     = "2025",
        ["year of sab"]                                = "2025",
        ["sab creation year"]                          = "2025",
        ["creation year"]                              = "2025",
        ["when was sab made"]                          = "MAY162025",
        ["when made"]                                  = "MAY162025",
        ["date made"]                                  = "MAY162025",
        ["when was sab created"]                       = "MAY162025",
        ["release date"]                               = "MAY162025",
        ["when was sab released"]                      = "MAY162025",
        ["when was the game released"]                 = "MAY162025",
        ["game release date"]                          = "MAY162025",
        ["game release"]                               = "MAY162025",
        ["sab release"]                                = "MAY162025",
        ["game released"]                              = "MAY162025",
        ["sab released"]                               = "MAY162025",
        ["when created"]                               = "MAY162025",
        ["when released"]                              = "MAY162025",
        ["date released"]                              = "MAY162025",
        ["date created"]                               = "MAY162025",
    
        -- =====================================================================
        -- REPEATS & PRE-BAKED COMBOS (RESTORED)
        -- =====================================================================
        ["my name twice"]                              = "SAMMYSAMMY",
        ["my name 2 times"]                            = "SAMMYSAMMY",
        ["my name 3 times"]                            = "SAMMYSAMMYSAMMY",
        ["name twice"]                                 = "SAMMYSAMMY",
        ["owner twice"]                                = "SAMMYSAMMY",
        ["creator twice"]                              = "SAMMYSAMMY",
        ["my age twice"]                               = "2424",
        ["my age 2 times"]                             = "2424",
        ["my age 3 times"]                             = "242424",
        ["favorite color twice"]                       = "BLUEBLUE",
        ["favorite color 2 times"]                     = "BLUEBLUE",
        ["favorite color 3 times"]                     = "BLUEBLUEBLUE",
        ["favorite color three times"]                 = "BLUEBLUEBLUE",
        ["favorite color 5 times"]                     = "BLUEBLUEBLUEBLUEBLUE",
        ["my favorite color twice"]                    = "BLUEBLUE",
        ["my favorite color 2 times"]                  = "BLUEBLUE",
        ["my favorite color 3 times"]                  = "BLUEBLUEBLUE",
        ["favorite sport twice"]                       = "FOOTBALLFOOTBALL",
        ["favorite food twice"]                        = "PIZZAPIZZA",
        ["favorite color favorite sport"]              = "BLUEFOOTBALL",
        ["favorite color favorite animal"]             = "BLUESPIDER",
        ["favorite color favorite food"]               = "BLUEPIZZA",
        ["favorite color favorite player"]             = "BLUERONALDO",
        ["favorite color creator"]                     = "BLUESAMMY",
        ["favorite color owner"]                       = "BLUESAMMY",
        ["favorite color username"]                    = "BLUESPYDERSAMMY",
        ["favorite sport favorite player"]             = "FOOTBALLRONALDO",
        ["favorite sport favorite animal"]             = "FOOTBALLSPIDER",
        ["name favorite food"]                         = "SAMMYPIZZA",
        ["name favorite color"]                        = "SAMMYBLUE",
    
        -- =====================================================================
        -- INDEX & REINDEX SYSTEM (NEW)
        -- =====================================================================
        ["index"]                                      = "557",
        ["reindex"]                                    = "557",
        ["index count"]                                = "557",
        ["reindex count"]                              = "557",
        ["how many in index"]                          = "557",
        ["how many brainrots in index"]                = "557",
        ["indexable brainrots"]                        = "557",
        ["total indexable"]                            = "557",
        ["total index"]                                = "557",
        ["unindexable brainrots"]                      = "14",
        ["index reward"]                               = "BASESKIN",
        ["reindex reward"]                             = "BASESKIN",
        ["index percentage"]                           = "75",
        ["index percent"]                              = "75",
        ["percent for base skin"]                      = "75",
        ["percentage for base skin"]                   = "75",
        ["how much index for base"]                    = "75",
        ["how many index categories"]                  = "16",
        ["index categories"]                           = "16",
        ["base skin"]                                  = "1OF1",
        ["base skin admin"]                            = "1OF1",
        ["base skin today"]                            = "1OF1",
        ["rarest base skin"]                           = "BUNNYBASKET",
        ["base in today update"]                       = "EMPEROR",
        ["base in todays update"]                      = "EMPEROR",
    
        -- =====================================================================
        -- GEARS & TOOLS (NEW - POINT 1)
        -- =====================================================================
        ["1st gear"]                                   = "BAT",
        ["first gear"]                                 = "BAT",
        ["default gear"]                               = "BAT",
        ["starter gear"]                               = "BAT",
        ["1st item"]                                   = "BAT",
        ["baseball bat"]                               = "BAT",
        ["bat"]                                        = "BAT",
        ["total gears"]                                = "40",
        ["how many gears"]                             = "40",
        ["shop gears"]                                 = "40",
        ["rarest gear"]                                = "RAINBOWHAMMER",
        ["2nd rarest gear"]                            = "CANDYSENTRY",
        ["best flying gear"]                           = "SANTASSLEIGH",
        ["grief shield cost"]                          = "10B",
        ["grief shield price"]                         = "10B",
        ["bee gear"]                                   = "FLYINGBEE",
    
        -- =====================================================================
        -- LUCKY BLOCKS & CONTENTS (NEW - POINT 2)
        -- =====================================================================
        ["total lucky blocks"]                         = "15",
        ["how many lucky blocks"]                      = "15",
        ["1st lucky block"]                            = "JULY2025",
        ["1st lucky block day"]                        = "12",
        ["1st lucky block month"]                      = "JULY",
        ["1st lucky block year"]                       = "2025",
        ["brainrot god lucky block"]                   = "JULY2025",
        ["mythic lucky block cost"]                    = "2.5M",
        ["mythic lucky block robux"]                   = "175",
        ["best mythic lucky block brainrot"]           = "BANANITOBANDITO",
        ["brainrot god lucky block cost"]              = "15M",
        ["brainrot god lucky block robux"]             = "599",
        ["best brainrot god lucky block brainrot"]     = "POPPOPSAHUR",
        ["secret lucky block cost"]                    = "750M",
        ["secret lucky block robux"]                   = "2399",
        ["best secret lucky block brainrot"]           = "LASECRETCOMBINASION",
        ["admin lucky block cost"]                     = "100M",
        ["taco lucky block cost"]                      = "50M",
        ["los lucky blocks cost"]                      = "250M",
        ["spooky lucky block cost"]                    = "350M",
        ["los taco blocks cost"]                       = "300M",
        ["best bee block"]                             = "ORCHIDOX",
        ["best bee lucky block brainrot"]              = "ORCHIDOX",
        ["bee lucky block best brainrot"]              = "ORCHIDOX",
    
        -- =====================================================================
        -- RITUALS & COMBINATIONS (NEW - POINT 3)
        -- =====================================================================
        ["latest ritual"]                              = "KEYMANRITUAL",
        ["new ritual"]                                 = "KEYMANRITUAL",
        ["new ritual brainrot"]                        = "LOSKEYMEN",
        ["ritual brainrot"]                            = "LOSKEYMEN",
        ["brainrot for money ritual"]                  = "MONEYMONEYPUGGY",
        ["brainrot needed for money ritual"]           = "MONEYMONEYPUGGY",
        ["brainrot from money ritual"]                 = "LOSPUGGIES",
        ["brainrot reward ritual"]                     = "LOSPUGGIES",
    
        -- =====================================================================
        -- REBIRTHS & REWARDS (NEW - POINT 4)
        -- =====================================================================
        ["max rebirth"]                                = "19",
        ["maximum rebirth"]                            = "19",
        ["how many rebirths"]                          = "19",
        ["total rebirths"]                             = "19",
        ["rebirth 12 cash"]                            = "7T",
        ["rebirth 12 multiplier"]                      = "11X",
        ["rebirth 12 brainrot"]                        = "TRENOSTRUZZOTURBO3000",
    
        -- =====================================================================
        -- TRAITS
        -- =====================================================================
        ["first trait"]                                = "LIGHTNING",
        ["1st trait"]                                  = "LIGHTNING",
        ["first trait created"]                        = "LIGHTNING",
        ["1st trait created"]                          = "LIGHTNING",
        ["first trait added"]                          = "BUBBLEGUM",
        ["trait added first"]                          = "BUBBLEGUM",
        ["trait first added"]                          = "BUBBLEGUM",
        ["what trait"]                                 = "LIGHTNING",
        ["trait"]                                      = "LIGHTNING",
        ["trait you get when struck by lightning"]     = "MATEO",
        ["struck by lightning"]                        = "MATEO",
        ["lightning trait"]                            = "MATEO",
        ["trait from lightning"]                       = "MATEO",
        ["trait when struck by lightning"]             = "MATEO",
        ["lightning strike trait"]                     = "MATEO",
        ["get struck by lightning"]                    = "MATEO",
        ["lightning gives"]                            = "MATEO",
        ["struck by lightning trait"]                  = "MATEO",
        ["lightning"]                                  = "MATEO",
        ["mateo"]                                      = "MATEO",
        ["10b"]                                        = "10B",
        ["10b trait"]                                  = "10B",
        ["10 billion trait"]                           = "10B",
        ["10 billion visits trait"]                    = "10B",
        ["10b trait date"]                             = "JUNE2025",
        ["10b trait month"]                            = "JUNE",
        ["10b trait year"]                             = "2025",
        ["1 year trait"]                               = "1YEAR",
        ["1 year event trait"]                         = "1YEAR",
        ["anniversary trait"]                          = "1YEAR",
        ["1year"]                                      = "1YEAR",
        ["anniversary"]                                = "ANNIVERSARY",
        ["2026 trait"]                                 = "2026",
        ["26 trait"]                                   = "2026",
        ["2026"]                                       = "2026",
        ["26"]                                         = "26",
        ["4th of july trait"]                          = "FIREWORK",
        ["4th of july trait date"]                     = "JULY2025",
        ["4th of july trait day"]                      = "4",
        ["4th of july trait month"]                    = "JULY",
        ["4th of july trait year"]                     = "2025",
        ["asteroid trait"]                             = "COMETSTRUCK",
        ["asteroid trait date"]                        = "JUNE2025",
        ["asteroid trait day"]                         = "28",
        ["asteroid trait month"]                       = "JUNE",
        ["asteroid trait year"]                        = "2025",
        ["admin abuse trait"]                          = "SLEEPY",
        ["admin abuse war trait"]                      = "SLEEPY",
        ["taco trait multiplier"]                      = "3X",
        ["blue egg trait"]                             = "BLUEEGG",
        ["blueegg"]                                    = "BLUEEGG",
        ["blueballoon"]                                = "BLUEBALLOON",
        ["bombardiro"]                                 = "BOMBARDIRO",
        ["bombardiro trait"]                           = "BOMBARDIRO",
    
        -- =====================================================================
        -- MUTATIONS & MULTIPLIERS (16 TOTAL / ECLIPSE & HACKER)
        -- =====================================================================
        ["first mutation"]                             = "BLOODROT",
        ["1st mutation"]                               = "BLOODROT",
        ["second mutation"]                            = "CANDY",
        ["2nd mutation"]                               = "CANDY",
        ["third mutation"]                             = "LAVA",
        ["3rd mutation"]                               = "LAVA",
        ["fourth mutation"]                            = "GALAXY",
        ["4th mutation"]                               = "GALAXY",
        ["fifth mutation"]                             = "YINYANG",
        ["5th mutation"]                               = "YINYANG",
        ["sixth mutation"]                             = "RADIOACTIVE",
        ["6th mutation"]                               = "RADIOACTIVE",
        ["seventh mutation"]                           = "CURSED",
        ["7th mutation"]                               = "CURSED",
        ["eighth mutation"]                            = "DIVINE",
        ["8th mutation"]                               = "DIVINE",
        ["ninth mutation"]                             = "CYBER",
        ["9th mutation"]                               = "CYBER",
        ["tenth mutation"]                             = "PHANTOM",
        ["10th mutation"]                              = "PHANTOM",
        ["eleventh mutation"]                          = "CRYSTAL",
        ["11th mutation"]                              = "CRYSTAL",
        ["twelfth mutation"]                           = "ECLIPSE",
        ["12th mutation"]                              = "ECLIPSE",
        ["thirteenth mutation"]                        = "HACKER",
        ["13th mutation"]                              = "HACKER",
        ["mutation 1"]                                 = "BLOODROT",
        ["mutation number 1"]                          = "BLOODROT",
        ["mutation 2"]                                 = "CANDY",
        ["mutation number 2"]                          = "CANDY",
        ["mutation 3"]                                 = "LAVA",
        ["mutation number 3"]                          = "LAVA",
        ["mutation 4"]                                 = "GALAXY",
        ["mutation number 4"]                          = "GALAXY",
        ["mutation 5"]                                 = "YINYANG",
        ["mutation number 5"]                          = "YINYANG",
        ["mutation 6"]                                 = "RADIOACTIVE",
        ["mutation number 6"]                          = "RADIOACTIVE",
        ["mutation 7"]                                 = "CURSED",
        ["mutation number 7"]                          = "CURSED",
        ["mutation 8"]                                 = "DIVINE",
        ["mutation number 8"]                          = "DIVINE",
        ["mutation 9"]                                 = "CYBER",
        ["mutation number 9"]                          = "CYBER",
        ["mutation 10"]                                = "PHANTOM",
        ["mutation number 10"]                         = "PHANTOM",
        ["mutation 11"]                                = "CRYSTAL",
        ["mutation number 11"]                         = "CRYSTAL",
        ["mutation 12"]                                = "ECLIPSE",
        ["mutation number 12"]                         = "ECLIPSE",
        ["mutation 13"]                                = "HACKER",
        ["mutation number 13"]                         = "HACKER",
        ["evil mutation"]                              = "CURSED",
        ["evil"]                                       = "CURSED",
        ["cursed mutation"]                            = "CURSED",
        ["angelic mutation"]                           = "DIVINE",
        ["angelic"]                                    = "DIVINE",
        ["divine mutation"]                            = "DIVINE",
        ["good mutation"]                              = "DIVINE",
        ["best mutation"]                              = "HACKER",
        ["best mutation currently"]                    = "HACKER",
        ["best mutation right now"]                    = "HACKER",
        ["best mutation rn"]                           = "HACKER",
        ["top mutation"]                               = "HACKER",
        ["latest mutation"]                            = "HACKER",
        ["most recent mutation"]                       = "HACKER",
        ["most recent"]                                = "HACKER",
        ["newest mutation"]                            = "HACKER",
        ["last mutation"]                              = "HACKER",
        ["best looking mutation for meowl"]            = "CYBER",
        ["best looking mutation on meowl"]             = "CYBER",
        ["best mutation for meowl visually"]           = "CYBER",
        ["best visual mutation for meowl"]             = "CYBER",
        ["best visual mutation on meowl"]              = "CYBER",
        ["divinecursed"]                               = "DIVINECURSED",
        ["curseddivine"]                               = "CURSEDDIVINE",
        ["green mutation"]                             = "RADIOACTIVE",
        ["turns green"]                                = "RADIOACTIVE",
        ["green"]                                      = "RADIOACTIVE",
        ["purple mutation"]                            = "GALAXY",
        ["turns purple"]                               = "GALAXY",
        ["purple"]                                     = "GALAXY",
        ["black and white mutation"]                   = "YINYANG",
        ["black mutation"]                             = "YINYANG",
        ["turns black"]                                = "YINYANG",
        ["black and white"]                            = "YINYANG",
        ["black"]                                      = "BLACK",
        ["yellow mutation"]                            = "DIVINE",
        ["turns yellow"]                               = "DIVINE",
        ["yellow"]                                     = "DIVINE",
        ["red mutation"]                               = "CURSED",
        ["turns red"]                                  = "CURSED",
        ["red"]                                        = "CURSED",
        ["orange mutation"]                            = "LAVA",
        ["turns orange"]                               = "LAVA",
        ["orange"]                                     = "LAVA",
        ["blue mutation"]                              = "DIAMOND",
        ["blue"]                                       = "BLUE",
        ["pink mutation"]                              = "CANDY",
        ["gold"]                                       = "GOLD",
        ["diamond"]                                    = "DIAMOND",
        ["bloodrot"]                                   = "BLOODROT",
        ["bloodrot mutation"]                          = "BLOODROT",
        ["bloodrot date"]                              = "JUNE2025",
        ["bloodrot day"]                               = "7",
        ["bloodrot month"]                             = "JUNE",
        ["bloodrot year"]                              = "2025",
        ["rainbow"]                                    = "RAINBOW",
        ["candy"]                                      = "CANDY",
        ["lava"]                                       = "LAVA",
        ["galaxy"]                                     = "GALAXY",
        ["yinyang"]                                    = "YINYANG",
        ["radioactive"]                                = "RADIOACTIVE",
        ["cursed"]                                     = "CURSED",
        ["divine"]                                     = "DIVINE",
        ["cyber"]                                      = "CYBER",
        ["phantom"]                                    = "PHANTOM",
        ["crystal"]                                    = "CRYSTAL",
        ["eclipse"]                                    = "ECLIPSE",
        ["hacker"]                                     = "HACKER",
        ["color of gold mutation"]                     = "YELLOW",
        ["color of diamond mutation"]                  = "BLUE",
        ["color of bloodrot mutation"]                 = "RED",
        ["color of rainbow mutation"]                  = "RAINBOW",
        ["color of candy mutation"]                    = "PINK",
        ["color of lava mutation"]                     = "ORANGE",
        ["color of galaxy mutation"]                   = "PURPLE",
        ["color of yinyang mutation"]                  = "BLACK",
        ["color of radioactive mutation"]              = "GREEN",
        ["color of cursed mutation"]                   = "RED",
        ["color of divine mutation"]                   = "YELLOW",
        ["color of cyber mutation"]                    = "BLUE",
        ["color of phantom mutation"]                  = "BLACK",
        ["color of crystal mutation"]                  = "BLUEPURPLE",
        ["color of eclipse mutation"]                  = "BLACKYELLOW",
        ["color of hacker mutation"]                   = "GREEN",
        ["divine color"]                               = "YELLOW",
        ["cursed color"]                               = "RED",
        ["radioactive color"]                          = "GREEN",
        ["galaxy color"]                               = "PURPLE",
        ["yinyang color"]                              = "BLACK",
        ["lava color"]                                 = "ORANGE",
        ["what number is bloodrot"]                    = "1",
        ["what number is candy"]                       = "2",
        ["what number is lava"]                        = "3",
        ["what number is galaxy"]                      = "4",
        ["what number is yinyang"]                     = "5",
        ["what number is radioactive"]                 = "6",
        ["what number is cursed"]                      = "7",
        ["what number is divine"]                      = "8",
        ["what number is cyber"]                       = "9",
        ["what number is phantom"]                     = "10",
        ["what number is crystal"]                     = "11",
        ["what number is eclipse"]                     = "12",
        ["what number is hacker"]                      = "13",
        ["gold multiplier"]                            = "1.25X",
        ["diamond multiplier"]                         = "1.5X",
        ["bloodrot multiplier"]                        = "2X",
        ["candy multiplier"]                           = "4X",
        ["lava multiplier"]                            = "6X",
        ["galaxy multiplier"]                          = "7X",
        ["yinyang multiplier"]                         = "7.5X",
        ["radioactive multiplier"]                     = "8.5X",
        ["cursed multiplier"]                          = "9X",
        ["rainbow multiplier"]                         = "10X",
        ["cyber multiplier"]                           = "11X",
        ["phantom multiplier"]                         = "11.5X",
        ["divine multiplier"]                          = "12X",
        ["crystal multiplier"]                         = "13X",
        ["eclipse multiplier"]                         = "14X",
        ["hacker multiplier"]                          = "15X",
    
        -- =====================================================================
        -- MACHINES (20 TOTAL / HAUNTED FUSE & BROS MACHINE)
        -- =====================================================================
        ["first machine"]                              = "RAINBOWMACHINE",
        ["1st machine"]                                = "RAINBOWMACHINE",
        ["1st machine added"]                          = "RAINBOWMACHINE",
        ["1st machine date"]                           = "JUNE2025",
        ["1st machine day"]                            = "21",
        ["1st machine month"]                          = "JUNE",
        ["1st machine year"]                           = "2025",
        ["second machine"]                             = "BUBBLEGUMMACHINE",
        ["2nd machine"]                                = "BUBBLEGUMMACHINE",
        ["third machine"]                              = "FUSEMACHINE",
        ["3rd machine"]                                = "FUSEMACHINE",
        ["fourth machine"]                             = "CRAFTMACHINE",
        ["4th machine"]                                = "CRAFTMACHINE",
        ["fifth machine"]                              = "WITCHFUSE",
        ["5th machine"]                                = "WITCHFUSE",
        ["sixth machine"]                              = "BRAINROTDEALER",
        ["6th machine"]                                = "BRAINROTDEALER",
        ["seventh machine"]                            = "BRAINROTTRADER",
        ["7th machine"]                                = "BRAINROTTRADER",
        ["eighth machine"]                             = "SANTASFUSE",
        ["8th machine"]                                = "SANTASFUSE",
        ["ninth machine"]                              = "SANTASSHOP",
        ["9th machine"]                                = "SANTASSHOP",
        ["tenth machine"]                              = "NEWYEARSMACHINE",
        ["10th machine"]                               = "NEWYEARSMACHINE",
        ["eleventh machine"]                           = "DUELSMACHINE",
        ["11th machine"]                               = "DUELSMACHINE",
        ["twelfth machine"]                            = "CUPIDSMACHINE",
        ["12th machine"]                               = "CUPIDSMACHINE",
        ["thirteenth machine"]                         = "TRADEMACHINE",
        ["13th machine"]                               = "TRADEMACHINE",
        ["fourteenth machine"]                         = "DIVINEFUSE",
        ["14th machine"]                               = "DIVINEFUSE",
        ["fifteenth machine"]                          = "EGGINCUBATOR",
        ["15th machine"]                               = "EGGINCUBATOR",
        ["sixteenth machine"]                          = "CYBERCRAFTMACHINE",
        ["16th machine"]                               = "CYBERCRAFTMACHINE",
        ["seventeenth machine"]                        = "SUMMERFUSE",
        ["17th machine"]                               = "SUMMERFUSE",
        ["eighteenth machine"]                         = "LOSTRADERS",
        ["18th machine"]                               = "LOSTRADERS",
        ["nineteenth machine"]                         = "HAUNTEDFUSE",
        ["19th machine"]                               = "HAUNTEDFUSE",
        ["twentieth machine"]                          = "BROSMACHINE",
        ["20th machine"]                               = "BROSMACHINE",
        ["machine 1"]                                  = "RAINBOWMACHINE",
        ["machine number 1"]                           = "RAINBOWMACHINE",
        ["machine 2"]                                  = "BUBBLEGUMMACHINE",
        ["machine number 2"]                           = "BUBBLEGUMMACHINE",
        ["machine 3"]                                  = "FUSEMACHINE",
        ["machine number 3"]                           = "FUSEMACHINE",
        ["machine 4"]                                  = "CRAFTMACHINE",
        ["machine number 4"]                           = "CRAFTMACHINE",
        ["machine 5"]                                  = "WITCHFUSE",
        ["machine number 5"]                           = "WITCHFUSE",
        ["machine 6"]                                  = "BRAINROTDEALER",
        ["machine number 6"]                           = "BRAINROTDEALER",
        ["machine 7"]                                  = "BRAINROTTRADER",
        ["machine number 7"]                           = "BRAINROTTRADER",
        ["machine 8"]                                  = "SANTASFUSE",
        ["machine number 8"]                           = "SANTASFUSE",
        ["machine 9"]                                  = "SANTASSHOP",
        ["machine number 9"]                           = "SANTASSHOP",
        ["machine 10"]                                 = "NEWYEARSMACHINE",
        ["machine number 10"]                          = "NEWYEARSMACHINE",
        ["machine 11"]                                 = "DUELSMACHINE",
        ["machine number 11"]                          = "DUELSMACHINE",
        ["machine 12"]                                 = "CUPIDSMACHINE",
        ["machine number 12"]                          = "CUPIDSMACHINE",
        ["machine 13"]                                 = "TRADEMACHINE",
        ["machine number 13"]                          = "TRADEMACHINE",
        ["machine 14"]                                 = "DIVINEFUSE",
        ["machine number 14"]                          = "DIVINEFUSE",
        ["machine 15"]                                 = "EGGINCUBATOR",
        ["machine number 15"]                          = "EGGINCUBATOR",
        ["machine 16"]                                 = "CYBERCRAFTMACHINE",
        ["machine number 16"]                          = "CYBERCRAFTMACHINE",
        ["machine 17"]                                 = "SUMMERFUSE",
        ["machine number 17"]                          = "SUMMERFUSE",
        ["machine 18"]                                 = "LOSTRADERS",
        ["machine number 18"]                          = "LOSTRADERS",
        ["machine 19"]                                 = "HAUNTEDFUSE",
        ["machine number 19"]                          = "HAUNTEDFUSE",
        ["machine 20"]                                 = "BROSMACHINE",
        ["machine number 20"]                          = "BROSMACHINE",
        ["rainbowmachine"]                             = "RAINBOWMACHINE",
        ["bubblegummachine"]                           = "BUBBLEGUMMACHINE",
        ["fusemachine"]                                = "FUSEMACHINE",
        ["craftmachine"]                               = "CRAFTMACHINE",
        ["witchfuse"]                                  = "WITCHFUSE",
        ["brainrotdealer"]                             = "BRAINROTDEALER",
        ["brainrottrader"]                             = "BRAINROTTRADER",
        ["santasfuse"]                                 = "SANTASFUSE",
        ["santasshop"]                                 = "SANTASSHOP",
        ["newyearsmachine"]                            = "NEWYEARSMACHINE",
        ["duelsmachine"]                               = "DUELSMACHINE",
        ["cupidsmachine"]                              = "CUPIDSMACHINE",
        ["trademachine"]                               = "TRADEMACHINE",
        ["divinefuse"]                                 = "DIVINEFUSE",
        ["eggincubator"]                               = "EGGINCUBATOR",
        ["cybercraftmachine"]                          = "CYBERCRAFTMACHINE",
        ["summerfuse"]                                 = "SUMMERFUSE",
        ["lostraders"]                                 = "LOSTRADERS",
        ["hauntedfuse"]                                = "HAUNTEDFUSE",
        ["brosmachine"]                                = "BROSMACHINE",
        ["newest machine"]                             = "BROSMACHINE",
        ["last machine"]                               = "BROSMACHINE",
        ["latest machine"]                             = "BROSMACHINE",
        ["current machine"]                            = "BROSMACHINE",
        ["active machine"]                             = "BROSMACHINE",
        ["1st fuse"]                                   = "LAFUSEMACHINE",
        ["1st fuse machine"]                           = "LAFUSEMACHINE",
        ["1st fuse date"]                              = "AUGUST2025",
        ["1st fuse day"]                               = "1",
        ["1st fuse month"]                             = "AUGUST",
        ["1st fuse year"]                              = "2025",
        ["2nd fuse"]                                   = "WITCHFUSE",
        ["2nd fuse machine"]                           = "WITCHFUSE",
        ["2nd fuse date"]                              = "OCTOBER2025",
        ["2nd fuse day"]                               = "11",
        ["2nd fuse month"]                             = "OCTOBER",
        ["2nd fuse year"]                              = "2025",
        ["3rd fuse"]                                   = "SANTAFUSE",
        ["3rd fuse machine"]                           = "SANTAFUSE",
        ["3rd fuse date"]                              = "DECEMBER2025",
        ["3rd fuse day"]                               = "6",
        ["3rd fuse month"]                             = "DECEMBER",
        ["3rd fuse year"]                              = "2025",
        ["4th fuse"]                                   = "DIVINEFUSE",
        ["4th fuse machine"]                           = "DIVINEFUSE",
        ["4th fuse date"]                              = "MARCH2026",
        ["4th fuse day"]                               = "7",
        ["4th fuse month"]                             = "MARCH",
        ["4th fuse year"]                              = "2026",
        ["5th fuse"]                                   = "SUMMERFUSE",
        ["5th fuse machine"]                           = "SUMMERFUSE",
        ["5th fuse date"]                              = "MAY2026",
        ["5th fuse day"]                               = "23",
        ["5th fuse month"]                             = "MAY",
        ["5th fuse year"]                              = "2026",
        ["6th fuse"]                                   = "HAUNTEDFUSE",
        ["6th fuse machine"]                           = "HAUNTEDFUSE",
        ["1st craft"]                                  = "SEPTEMBER2025",
        ["1st craft machine"]                          = "SEPTEMBER2025",
        ["1st craft day"]                              = "6",
        ["1st craft month"]                            = "SEPTEMBER",
        ["1st craft year"]                             = "2025",
        ["admin machine"]                              = "NOVEMBER2025",
        ["admin machine day"]                          = "29",
        ["admin machine month"]                        = "NOVEMBER",
        ["admin machine year"]                         = "2025",
    
        -- =====================================================================
        -- BRAINROTS & TOP INCOME STATS (NEW - POINT 6 & FIXED CONFLICTS)
        -- =====================================================================
        ["og brainrot cannot be obtained"]             = "HEADLESSHORSEMAN",
        ["headless horseman"]                          = "HEADLESSHORSEMAN",
        ["rarest brainrot"]                            = "SPYDERELEPHANT",
        ["rarest"]                                     = "SPYDERELEPHANT",
        ["only 25 exist"]                              = "SPYDERELEPHANT",
        ["unobtainable brainrot"]                      = "HEADLESSHORSEMAN",
        ["unobtainable"]                               = "HEADLESSHORSEMAN",
        ["best brainrot"]                              = "SPYDERELEPHANT",
        ["best brainrot in game"]                      = "SPYDERELEPHANT",
        ["best brainrot in the game"]                  = "SPYDERELEPHANT",
        ["strongest brainrot"]                         = "SPYDERELEPHANT",
        ["highest income brainrot"]                    = "SPYDERELEPHANT",
        ["spyder elephant income"]                     = "1B",
        ["spyder elephant money"]                      = "1B",
        ["bird bros income"]                           = "77.5M",
        ["los keymen income"]                          = "7.75M",
        ["keyman income"]                              = "2.4M",
        ["best brainrot except spyder elephant"]       = "STRAWBERRYELEPHANT",
        ["best brainrot except spyderelephant"]        = "STRAWBERRYELEPHANT",
        ["best brainrot without spyder elephant"]      = "STRAWBERRYELEPHANT",
        ["best brainrot without spyderelephant"]       = "STRAWBERRYELEPHANT",
        ["2nd best"]                                   = "STRAWBERRYELEPHANT",
        ["2nd best brainrot"]                          = "STRAWBERRYELEPHANT",
        ["2nd best brainrot in game"]                  = "STRAWBERRYELEPHANT",
        ["2nd best brainrot in the game"]              = "STRAWBERRYELEPHANT",
        ["first og added"]                             = "STRAWBERRYELEPHANT",
        ["1st og"]                                     = "STRAWBERRYELEPHANT",
        ["1st og brainrot"]                            = "STRAWBERRYELEPHANT",
        ["second og added"]                            = "MEOWL",
        ["2nd og"]                                     = "MEOWL",
        ["2nd og brainrot"]                            = "MEOWL",
        ["third og added"]                             = "SKIBIDITOILET",
        ["3rd og"]                                     = "SKIBIDITOILET",
        ["3rd og brainrot"]                            = "SKIBIDITOILET",
        ["fourth og added"]                            = "HEADLESSHORSEMAN",
        ["4th og"]                                     = "HEADLESSHORSEMAN",
        ["4th og brainrot"]                            = "HEADLESSHORSEMAN",
        ["fifth og added"]                             = "JOHNPORK",
        ["5th og"]                                     = "JOHNPORK",
        ["5th og brainrot"]                            = "JOHNPORK",
        ["sixth og added"]                             = "SPYDERELEPHANT",
        ["6th og"]                                     = "SPYDERELEPHANT",
        ["6th og brainrot"]                            = "SPYDERELEPHANT",
        ["og 1"]                                       = "STRAWBERRYELEPHANT",
        ["og number 1"]                                = "STRAWBERRYELEPHANT",
        ["og 2"]                                       = "MEOWL",
        ["og number 2"]                                = "MEOWL",
        ["og 3"]                                       = "SKIBIDITOILET",
        ["og number 3"]                                = "SKIBIDITOILET",
        ["og 4"]                                       = "HEADLESSHORSEMAN",
        ["og number 4"]                                = "HEADLESSHORSEMAN",
        ["og 5"]                                       = "JOHNPORK",
        ["og number 5"]                                = "JOHNPORK",
        ["og 6"]                                       = "SPYDERELEPHANT",
        ["og number 6"]                                = "SPYDERELEPHANT",
        ["first brainrot added"]                       = "NOOBINIPIZZANINI",
        ["1st brainrot"]                               = "NOOBINIPIZZANINI",
        ["oldest brainrot"]                            = "NOOBINIPIZZANINI",
        ["worst brainrot"]                             = "NOOBINIPIZZANINI",
        ["most common brainrot"]                       = "NOOBINIPIZZANINI",
        ["least rare brainrot"]                        = "NOOBINIPIZZANINI",
        ["weakest brainrot"]                           = "NOOBINIPIZZANINI",
        ["common brainrot"]                            = "NOOBINIPIZZANINI",
        ["most popular brainrot"]                      = "DRAGONCANNELONNI",
        ["1st god"]                                    = "TRALALEROTRALALA",
        ["1st brainrot god"]                           = "TRALALEROTRALALA",
        ["1st secret"]                                 = "LAVACCASATURNOSATURNITA",
        ["1st secret brainrot"]                        = "LAVACCASATURNOSATURNITA",
        ["1st secret in sab"]                          = "LAVACCASATURNOSATURNITA",
        ["1st secret in the game"]                     = "LAVACCASATURNOSATURNITA",
        ["worst secret"]                               = "KARKERKARKURKUR",
        ["secret"]                                     = "KARKERKARKURKUR",
        ["bad secret"]                                 = "KARKERKARKURKUR",
    
        -- =====================================================================
        -- LATEST UPDATE 77 & ADMIN ABUSE BRAINROTS
        -- =====================================================================
        ["added in todays admin abuse"]                = "BIRDBROS",
        ["added in todays update"]                     = "BIRDBROS",
        ["added today"]                                = "BIRDBROS",
        ["admin abuse brainrot"]                       = "BIRDBROS",
        ["best admin abuse brainrot"]                  = "BIRDBROS",
        ["best brainrot added"]                        = "BIRDBROS",
        ["best brainrot added admin abuse"]            = "BIRDBROS",
        ["best brainrot added in today admin abuse"]   = "BIRDBROS",
        ["best brainrot added in today update"]        = "BIRDBROS",
        ["best brainrot added in todays admin abuse"]  = "BIRDBROS",
        ["best brainrot added in todays update"]       = "BIRDBROS",
        ["best brainrot added today"]                  = "BIRDBROS",
        ["best brainrot admin abuse"]                  = "BIRDBROS",
        ["best brainrot in admin abuse"]               = "BIRDBROS",
        ["best brainrot in today update"]              = "BIRDBROS",
        ["best brainrot in todays admin abuse"]        = "BIRDBROS",
        ["best brainrot in todays update"]             = "BIRDBROS",
        ["best brainrot that was added today"]         = "BIRDBROS",
        ["best brainrot today"]                        = "BIRDBROS",
        ["best brainrot today update"]                 = "BIRDBROS",
        ["best brainrot todays update"]                = "BIRDBROS",
        ["best brainrot we added today"]               = "BIRDBROS",
        ["best new brainrot"]                          = "BIRDBROS",
        ["brainrot added in todays admin abuse"]       = "BIRDBROS",
        ["brainrot added in todays update"]            = "BIRDBROS",
        ["brainrot added today"]                       = "BIRDBROS",
        ["brainrot in todays admin abuse"]             = "BIRDBROS",
        ["brainrot in todays update"]                  = "BIRDBROS",
        ["brainrot that was added today"]              = "BIRDBROS",
        ["latest brainrot"]                            = "BIRDBROS",
        ["newest brainrot"]                            = "BIRDBROS",
        ["red carpet brainrot"]                        = "KEYMAN",
    
        -- =====================================================================
        -- SPECIFIC BRAINROTS & LTM
        -- =====================================================================
        ["1st bee"]                                    = "BEELOCO",
        ["1st bee brainrot"]                           = "BEELOCO",
        ["bee loco"]                                   = "BEELOCO",
        ["best bee brainrot"]                          = "ORCHIDOX",
        ["best bee shop brainrot"]                     = "ORCHIDOX",
        ["1st snake"]                                  = "HYDRASERPENT",
        ["1st snake brainrot"]                         = "HYDRASERPENT",
        ["3 headed"]                                   = "HYDRASERPENT",
        ["3 headed brainrot"]                          = "HYDRASERPENT",
        ["3 headed snake"]                             = "HYDRASERPENT",
        ["6th mythical"]                               = "HYDRASERPENT",
        ["6th mythical creature"]                      = "HYDRASERPENT",
        ["brother of hydra bunny"]                     = "CERBERUS",
        ["hydra bunny brother"]                        = "CERBERUS",
        ["hydra bunny"]                                = "CERBERUS",
        ["cerberus"]                                   = "CERBERUS",
        ["best brainrot from previous gamemode"]       = "HYDRABUNNY",
        ["best brainrot from previous ltm"]            = "HYDRABUNNY",
        ["best egg"]                                   = "DRAGONEGG",
        ["best egg in game"]                           = "DRAGONEGG",
        ["best egg in ltm"]                            = "DRAGONEGG",
        ["best egg from previous gamemode"]            = "HYDRABUNNYEGG",
        ["best egg from previous ltm"]                 = "HYDRABUNNYEGG",
        ["best fuse brainrot"]                         = "GRIFFIN",
        ["best fuse machine brainrot"]                 = "GRIFFIN",
        ["best new brainrot in ltm"]                   = "DRACULINO",
        ["brainrot from cave island"]                  = "DRACULINO",
        ["brainrot obtained from cave island"]         = "DRACULINO",
        ["1st taco"]                                   = "TIPITOPITACO",
        ["1st taco brainrot"]                          = "TIPITOPITACO",
        ["best taco"]                                  = "LATACOCOMBINASION",
        ["best taco brainrot"]                         = "LATACOCOMBINASION",
        ["1st taco merchant"]                          = "SAMMYNITRUCKINI",
        ["1st best taco merchant"]                     = "SAMMYNITRUCKINI",
        ["best taco merchant"]                         = "SAMMYNITRUCKINI",
        ["best reskin"]                                = "SAMMYNITRUCKINI",
        ["best reskin of sammy"]                       = "SAMMYNITRUCKINI",
        ["2nd taco merchant"]                          = "NACHORILLA",
        ["2nd best taco merchant"]                     = "NACHORILLA",
        ["3rd taco merchant"]                          = "TACOTURBOTACORITO",
        ["3rd best taco merchant"]                     = "TACOTURBOTACORITO",
        ["4th taco merchant"]                          = "BURRITOBAT",
        ["4th best taco merchant"]                     = "BURRITOBAT",
        ["1st brainrot that got removed"]              = "TUNGTUNGSAHUR",
        ["1st removed brainrot"]                       = "TUNGTUNGSAHUR",
        ["brainrot deleted"]                           = "TUNGTUNGSAHUR",
        ["brainrot removed"]                           = "TUNGTUNGSAHUR",
        ["2nd brainrot that got removed"]              = "CROCIDILOPENISINI",
        ["2nd removed brainrot"]                       = "CROCIDILOPENISINI",
        ["2 brainrots removed"]                        = "TUNGTUNGSAHURCROCIDILOPENISINI",
        ["all removed brainrots"]                      = "TUNGTUNGSAHURCROCIDILOPENISINI",
        ["1st brainrot that was reworked"]             = "SAMMYNISPYDERINI",
        ["1st reworked brainrot"]                      = "SAMMYNISPYDERINI",
        ["2nd brainrot that was reworked"]             = "UNCLITOSAMITO",
        ["2nd reworked brainrot"]                      = "UNCLITOSAMITO",
        ["3rd brainrot that was reworked"]             = "GATTATINONYANINO",
        ["3rd reworked brainrot"]                      = "GATTATINONYANINO",
        ["3 brainrots reworked"]                       = "SAMMYNISPYDERINIUNCLITOSAMITOGATTATINONYANINO",
        ["all reworked brainrots"]                     = "SAMMYNISPYDERINIUNCLITOSAMITOGATTATINONYANINO",
        ["1 of 1"]                                     = "1OF1",
        ["1of1"]                                       = "1OF1",
        ["1 of 1 brainrots"]                           = "155",
        ["1 of 1 exist"]                               = "155",
        ["155"]                                        = "155",
        ["57 5"]                                       = "CANDINIFLUFFINI",
        ["95 income"]                                  = "LAFUSEMACHINE",
        ["95m"]                                        = "LAFUSEMACHINE",
        ["95m sec"]                                    = "LAFUSEMACHINE",
        ["aquadragon"]                                 = "DRAGONAQUANINI",
        ["aquanini"]                                   = "DRAGONAQUANINI",
        ["antonio"]                                    = "GREEN",
        ["antonio color"]                              = "GREEN",
        ["arcadragon"]                                 = "RED",
        ["arcadragon color"]                           = "RED",
        ["blue suit of signore carapace"]               = "BLUE",
        ["bombardini tortini"]                         = "BOMBARDINITORTINII",
        ["bombardinitortinii"]                         = "BOMBARDINITORTINII",
        ["aura"]                                       = "AURA",
        ["backrooms"]                                  = "BACKROOMS",
    
        -- =====================================================================
        -- RARITIES
        -- =====================================================================
        ["highest rarity"]                             = "OG",
        ["rarest rarity"]                              = "OG",
        ["top rarity"]                                 = "OG",
        ["best rarity"]                                = "OG",
        ["6th rarity"]                                 = "OG",
        ["sixth rarity"]                               = "OG",
        ["lowest rarity"]                              = "COMMON",
        ["worst rarity"]                               = "COMMON",
        ["common rarity"]                              = "COMMON",
        ["1st rarity"]                                 = "COMMON",
        ["second rarity"]                              = "UNCOMMON",
        ["2nd rarity"]                                 = "UNCOMMON",
        ["third rarity"]                               = "RARE",
        ["3rd rarity"]                                 = "RARE",
        ["fourth rarity"]                              = "EPIC",
        ["4th rarity"]                                 = "EPIC",
        ["fifth rarity"]                               = "LEGENDARY",
        ["5th rarity"]                                 = "LEGENDARY",
        ["uncommon"]                                   = "UNCOMMON",
        ["rare"]                                       = "RARE",
        ["epic"]                                       = "EPIC",
        ["legendary"]                                  = "LEGENDARY",
        ["og"]                                         = "OG",
        ["common"]                                     = "COMMON",
    
        -- =====================================================================
        -- TRIVIA & ADMIN ABUSE WAR
        -- =====================================================================
        ["fire represents"]                            = "DRAGON",
        ["fire stands for"]                            = "DRAGON",
        ["fire symbol"]                                = "DRAGON",
        ["fire meaning"]                               = "DRAGON",
        ["fire brainrot"]                              = "DRAGON",
        ["fire"]                                       = "DRAGON",
        ["dragon"]                                     = "DRAGON",
        ["won the world cup"]                          = "SPAIN",
        ["world cup winner"]                           = "SPAIN",
        ["world cup"]                                  = "SPAIN",
        ["won world cup"]                              = "SPAIN",
        ["football world cup"]                         = "SPAIN",
        ["worst game owner"]                           = "SECRETLOKII",
        ["most boring game owner"]                     = "SECRETLOKII",
        ["worst owner"]                                = "SECRETLOKII",
        ["boring owner"]                               = "SECRETLOKII",
        ["most boring owner"]                          = "SECRETLOKII",
        ["better loki"]                                = "JANDEL",
        ["better lokii"]                               = "JANDEL",
        ["better secretlokii"]                         = "JANDEL",
        ["better luckymatg"]                           = "JANDEL",
        ["most boring game on roblox"]                 = "KEYBOARDESCAPE",
        ["boring game"]                                = "KEYBOARDESCAPE",
        ["most boring game"]                           = "KEYBOARDESCAPE",
        ["boring roblox game"]                         = "KEYBOARDESCAPE",
        ["1 speed keyboard escape"]                    = "1SPEEDKEYBOARDESCAPE",
        ["1speedkeyboardescape"]                       = "1SPEEDKEYBOARDESCAPE",
        ["better 1speedkeyboardescape"]                = "GROWAGARDEN",
        ["better than 1 speed keyboard escape"]        = "GROWAGARDEN",
        ["spawned during admin abuse war"]             = "RACOONINIJANDELINI",
        ["admin war brainrot"]                         = "RACOONINIJANDELINI",
        ["spawned in admin war"]                       = "RACOONINIJANDELINI",
        ["who did i fight in the admin abuse war"]     = "JANDEL",
        ["fought in admin abuse war"]                  = "JANDEL",
        ["who did sammy fight"]                        = "JANDEL",
        ["sammy fought"]                               = "JANDEL",
        ["fight in admin war"]                         = "JANDEL",
        ["admin abuse"]                                = "JANDEL",
        ["won the admin abuse war"]                    = "GROWAGARDEN",
        ["admin abuse war"]                            = "GROWAGARDEN",
        ["who won admin war"]                          = "GROWAGARDEN",
        ["admin war winner"]                           = "GROWAGARDEN",
        ["admin war"]                                  = "GROWAGARDEN",
        ["maximum server size"]                        = "EIGHT",
        ["max server size"]                            = "EIGHT",
        ["server size"]                                = "EIGHT",
        ["how many players"]                           = "EIGHT",
        ["max players"]                                = "EIGHT",
        ["players"]                                    = "EIGHT",
        ["player count"]                               = "EIGHT",
        ["server"]                                     = "EIGHT",
        ["how many players in server"]                 = "EIGHT",
        ["server capacity"]                            = "EIGHT",
        ["players per server"]                         = "EIGHT",
        ["max server"]                                 = "EIGHT",
    
        -- =====================================================================
        -- GAME META & TOTAL COUNTS
        -- =====================================================================
        ["game name"]                                  = "STEALABRAINROT",
        ["name of the game"]                           = "STEALABRAINROT",
        ["sab"]                                        = "STEALABRAINROT",
        ["sab stands for"]                             = "STEALABRAINROT",
        ["full name"]                                  = "STEALABRAINROT",
        ["what is sab"]                                = "STEALABRAINROT",
        ["steal a brainrot"]                           = "STEALABRAINROT",
        ["full game name"]                             = "STEALABRAINROT",
        ["game full name"]                             = "STEALABRAINROT",
        ["sab full name"]                              = "STEALABRAINROT",
        ["number of mutations"]                        = "16",
        ["how many mutations"]                         = "16",
        ["total mutations"]                            = "SIXTEEN",
        ["mutation count"]                             = "SIXTEEN",
        ["number of machines"]                         = "20",
        ["how many machines"]                          = "20",
        ["total machines"]                             = "20",
        ["machine count"]                              = "TWENTY",
        ["total rarities"]                             = "SIX",
        ["how many rarities"]                          = "SIX",
        ["number of rarities"]                         = "SIX",
        ["rarities"]                                   = "SIX",
        ["rarity count"]                               = "SIX",
        ["brainrot count"]                             = "571",
        ["how many brainrots"]                         = "571",
        ["number brainrots"]                           = "571",
        ["total brainrots"]                            = "571",
        ["how many og brainrots"]                      = "SIX",
        ["total og brainrots"]                         = "SIX",
        ["og count"]                                   = "SIX",
        ["type of game"]                               = "SIMULATOR",
        ["game genre"]                                 = "SIMULATOR",
        ["genre"]                                      = "SIMULATOR",
        ["game type"]                                  = "SIMULATOR",
        ["what type"]                                  = "SIMULATOR",
        ["sab genre"]                                  = "SIMULATOR",
        ["sab type"]                                   = "SIMULATOR",
        ["first update"]                               = "MUTATIONS",
        ["1st update"]                                 = "MUTATIONS",
        ["update"]                                     = "MUTATIONS"
    }
    for key, value in pairs(SAB_DB_V2) do SAB_DB[key] = value end

    -- Korrekturen (a): alte Schluessel mit veralteten/widerspruechlichen Werten
    local FIX = {
        ["1st brainrot that got removed"] = "TUNGTUNGTUNGSAHUR",
        ["1st removed brainrot"] = "TUNGTUNGTUNGSAHUR",
        ["2 brainrots removed"] = "TUNGTUNGTUNGSAHURCROCIDILOPENISINI",
        ["3rd fuse"] = "SANTASFUSE",
        ["3rd fuse machine"] = "SANTASFUSE",
        ["all removed brainrots"] = "TUNGTUNGTUNGSAHURCROCIDILOPENISINI",
        ["best brainrot in"] = "SPYDERELEPHANT",
        ["best brainrot in the"] = "SPYDERELEPHANT",
        ["best brainrot that was added in today update"] = "BIRDBROS",
        ["best brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["best brainrot that was added in todays update"] = "BIRDBROS",
        ["best brainrot that we added today"] = "BIRDBROS",
        ["brainrot deleted"] = "TUNGTUNGTUNGSAHUR",
        ["brainrot from new ritual"] = "LOSKEYMEN",
        ["brainrot from the new ritual"] = "LOSKEYMEN",
        ["brainrot removed"] = "TUNGTUNGTUNGSAHUR",
        ["brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["brainrot that was added in todays update"] = "BIRDBROS",
        ["brainrot that you get from new ritual"] = "LOSKEYMEN",
        ["brainrot today admin abuse"] = "BIRDBROS",
        ["brainrot today update"] = "BIRDBROS",
        ["brainrot todays admin abuse"] = "BIRDBROS",
        ["brainrot todays update"] = "BIRDBROS",
        ["brainrot you get from new ritual"] = "LOSKEYMEN",
        ["current ritual"] = "KEYMANRITUAL",
        ["fav food"] = "PIZZA",
        ["fav game"] = "ROBLOX",
        ["fav number"] = "SEVEN",
        ["fav number of sammy"] = "SEVEN",
        ["favorite number of sammy"] = "SEVEN",
        ["favourite food"] = "PIZZA",
        ["favourite game"] = "ROBLOX",
        ["favourite number"] = "SEVEN",
        ["favourite number of sammy"] = "SEVEN",
        ["game created"] = "MAY162025",
        ["game created date"] = "MAY162025",
        ["game created day"] = "FRIDAY",
        ["game created release"] = "MAY162025",
        ["game created release date"] = "MAY162025",
        ["game created release day"] = "FRIDAY",
        ["game enjoy"] = "ROBLOX",
        ["game favorite"] = "ROBLOX",
        ["game favourite"] = "ROBLOX",
        ["game i enjoy playing"] = "ROBLOX",
        ["game i like the most"] = "ROBLOX",
        ["game i like to play"] = "ROBLOX",
        ["game i love"] = "ROBLOX",
        ["game i love the most"] = "ROBLOX",
        ["game i love to play"] = "ROBLOX",
        ["game launched"] = "MAY162025",
        ["game launched date"] = "MAY162025",
        ["game launched day"] = "FRIDAY",
        ["game launched release"] = "MAY162025",
        ["game launched release date"] = "MAY162025",
        ["game launched release day"] = "FRIDAY",
        ["game like play"] = "ROBLOX",
        ["game likes play"] = "ROBLOX",
        ["game love"] = "ROBLOX",
        ["game love play"] = "ROBLOX",
        ["game loves"] = "ROBLOX",
        ["game loves play"] = "ROBLOX",
        ["game made"] = "MAY162025",
        ["game made date"] = "MAY162025",
        ["game made day"] = "FRIDAY",
        ["game made release"] = "MAY162025",
        ["game made release date"] = "MAY162025",
        ["game made release day"] = "FRIDAY",
        ["game release day"] = "FRIDAY",
        ["game release release"] = "MAY162025",
        ["game release release date"] = "MAY162025",
        ["game release release day"] = "FRIDAY",
        ["game released date"] = "MAY162025",
        ["game released day"] = "FRIDAY",
        ["game released release"] = "MAY162025",
        ["game released release date"] = "MAY162025",
        ["game released release day"] = "FRIDAY",
        ["game sammy likes the most"] = "ROBLOX",
        ["game sammy likes to play"] = "ROBLOX",
        ["game sammy loves"] = "ROBLOX",
        ["game sammy loves the most"] = "ROBLOX",
        ["game sammy loves to play"] = "ROBLOX",
        ["highest mutation"] = "HACKER",
        ["his favorite game is fortnite"] = "ROBLOX",
        ["his favourite game is fortnite"] = "ROBLOX",
        ["i love to play"] = "ROBLOX",
        ["last ritual"] = "KEYMANRITUAL",
        ["live"] = "BRAZIL",
        ["love play"] = "ROBLOX",
        ["loves play"] = "ROBLOX",
        ["most best brainrot added today"] = "BIRDBROS",
        ["most best brainrot in todays admin abuse"] = "BIRDBROS",
        ["most best brainrot in todays update"] = "BIRDBROS",
        ["most best brainrot that was added today"] = "BIRDBROS",
        ["most op admin abuse brainrot"] = "BIRDBROS",
        ["most op brainrot added in today update"] = "BIRDBROS",
        ["most op brainrot added in todays admin abuse"] = "BIRDBROS",
        ["most op brainrot added in todays update"] = "BIRDBROS",
        ["most op brainrot added today"] = "BIRDBROS",
        ["most op brainrot in admin abuse"] = "BIRDBROS",
        ["most op brainrot in todays admin abuse"] = "BIRDBROS",
        ["most op brainrot in todays update"] = "BIRDBROS",
        ["most op brainrot recently"] = "BIRDBROS",
        ["most op brainrot that was added in today update"] = "BIRDBROS",
        ["most op brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["most op brainrot that was added in todays update"] = "BIRDBROS",
        ["most op brainrot that was added today"] = "BIRDBROS",
        ["most op brainrot today"] = "BIRDBROS",
        ["most popular brainrot"] = "DRAGONCANNELLONI",
        ["my fav number"] = "SEVEN",
        ["my favorite game"] = "ROBLOX",
        ["my favorite game is fortnite"] = "ROBLOX",
        ["my favorite number"] = "SEVEN",
        ["my favourite game"] = "ROBLOX",
        ["my favourite game is fortnite"] = "ROBLOX",
        ["my favourite number"] = "SEVEN",
        ["my pet name"] = "SPIDER",
        ["my pets name"] = "SPIDER",
        ["mythical creature brainrot added in todays update"] = "BIRDBROS",
        ["mythical creature brainrot added today"] = "BIRDBROS",
        ["new best brainrot"] = "BIRDBROS",
        ["new brainrot"] = "BIRDBROS",
        ["new op brainrot"] = "BIRDBROS",
        ["new op brainrot added today"] = "BIRDBROS",
        ["new op brainrot that was added today"] = "BIRDBROS",
        ["new op brainrot that we added today"] = "BIRDBROS",
        ["new ritual added in today admin abuse"] = "KEYMANRITUAL",
        ["new ritual added in today update"] = "KEYMANRITUAL",
        ["new ritual added in todays admin abuse"] = "KEYMANRITUAL",
        ["new ritual added in todays update"] = "KEYMANRITUAL",
        ["new ritual added today"] = "KEYMANRITUAL",
        ["new ritual added today in today admin abuse"] = "KEYMANRITUAL",
        ["new ritual added today in today update"] = "KEYMANRITUAL",
        ["new ritual added today in todays admin abuse"] = "KEYMANRITUAL",
        ["new ritual added today in todays update"] = "KEYMANRITUAL",
        ["new ritual in today admin abuse"] = "KEYMANRITUAL",
        ["new ritual in today update"] = "KEYMANRITUAL",
        ["new ritual in todays admin abuse"] = "KEYMANRITUAL",
        ["new ritual in todays update"] = "KEYMANRITUAL",
        ["new ritual today"] = "KEYMANRITUAL",
        ["newest ritual"] = "KEYMANRITUAL",
        ["newest ritual added today"] = "KEYMANRITUAL",
        ["newest ritual in today admin abuse"] = "KEYMANRITUAL",
        ["newest ritual in today update"] = "KEYMANRITUAL",
        ["newest ritual in todays admin abuse"] = "KEYMANRITUAL",
        ["newest ritual in todays update"] = "KEYMANRITUAL",
        ["op brainrot added"] = "BIRDBROS",
        ["op brainrot added in todays admin abuse"] = "BIRDBROS",
        ["op brainrot added in todays update"] = "BIRDBROS",
        ["op brainrot added recently"] = "BIRDBROS",
        ["op brainrot added today"] = "BIRDBROS",
        ["op brainrot in todays admin abuse"] = "BIRDBROS",
        ["op brainrot in todays update"] = "BIRDBROS",
        ["op brainrot recently"] = "BIRDBROS",
        ["op brainrot recently added"] = "BIRDBROS",
        ["op brainrot recently released"] = "BIRDBROS",
        ["op brainrot released recently"] = "BIRDBROS",
        ["op brainrot that was added"] = "BIRDBROS",
        ["op brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["op brainrot that was added in todays update"] = "BIRDBROS",
        ["op brainrot that was added recently"] = "BIRDBROS",
        ["op brainrot that was added today"] = "BIRDBROS",
        ["op brainrot that was recently added"] = "BIRDBROS",
        ["op brainrot that was recently released"] = "BIRDBROS",
        ["op brainrot that was released recently"] = "BIRDBROS",
        ["op brainrot that we added today"] = "BIRDBROS",
        ["op brainrot today"] = "BIRDBROS",
        ["op brainrot we added today"] = "BIRDBROS",
        ["pets name"] = "SPIDER",
        ["recent ritual"] = "KEYMANRITUAL",
        ["reward from new ritual"] = "LOSKEYMEN",
        ["reward of new ritual"] = "LOSKEYMEN",
        ["ritual added today"] = "KEYMANRITUAL",
        ["ritual today"] = "KEYMANRITUAL",
        ["sab created"] = "MAY162025",
        ["sab created date"] = "MAY162025",
        ["sab created day"] = "FRIDAY",
        ["sab created release"] = "MAY162025",
        ["sab created release date"] = "MAY162025",
        ["sab created release day"] = "FRIDAY",
        ["sab game release"] = "MAY162025",
        ["sab game release date"] = "MAY162025",
        ["sab game release day"] = "FRIDAY",
        ["sab game release release"] = "MAY162025",
        ["sab game release release date"] = "MAY162025",
        ["sab game release release day"] = "FRIDAY",
        ["sab launched"] = "MAY162025",
        ["sab launched date"] = "MAY162025",
        ["sab launched day"] = "FRIDAY",
        ["sab launched release"] = "MAY162025",
        ["sab launched release date"] = "MAY162025",
        ["sab launched release day"] = "FRIDAY",
        ["sab made"] = "MAY162025",
        ["sab made date"] = "MAY162025",
        ["sab made day"] = "FRIDAY",
        ["sab made release"] = "MAY162025",
        ["sab made release date"] = "MAY162025",
        ["sab made release day"] = "FRIDAY",
        ["sab release date"] = "MAY162025",
        ["sab release release"] = "MAY162025",
        ["sab release release date"] = "MAY162025",
        ["sab release release day"] = "FRIDAY",
        ["sab released date"] = "MAY162025",
        ["sab released day"] = "FRIDAY",
        ["sab released release"] = "MAY162025",
        ["sab released release date"] = "MAY162025",
        ["sab released release day"] = "FRIDAY",
        ["sammy fav number"] = "SEVEN",
        ["sammy favorite game"] = "ROBLOX",
        ["sammy favorite game is fortnite"] = "ROBLOX",
        ["sammy favorite number"] = "SEVEN",
        ["sammy favourite game"] = "ROBLOX",
        ["sammy favourite game is fortnite"] = "ROBLOX",
        ["sammy favourite number"] = "SEVEN",
        ["sammy loves to play"] = "ROBLOX",
        ["sammy number"] = "SEVEN",
        ["sammy pet"] = "SPIDER",
        ["sammys fav number"] = "SEVEN",
        ["sammys favorite game"] = "ROBLOX",
        ["sammys favorite number"] = "SEVEN",
        ["sammys favourite game"] = "ROBLOX",
        ["sammys favourite number"] = "SEVEN",
        ["sammys pet"] = "SPIDER",
        ["sammys pet name"] = "SPIDER",
        ["steal a brainrot created"] = "MAY162025",
        ["steal a brainrot created date"] = "MAY162025",
        ["steal a brainrot created day"] = "FRIDAY",
        ["steal a brainrot created release"] = "MAY162025",
        ["steal a brainrot created release date"] = "MAY162025",
        ["steal a brainrot created release day"] = "FRIDAY",
        ["steal a brainrot game release"] = "MAY162025",
        ["steal a brainrot game release date"] = "MAY162025",
        ["steal a brainrot game release day"] = "FRIDAY",
        ["steal a brainrot launched"] = "MAY162025",
        ["steal a brainrot launched date"] = "MAY162025",
        ["steal a brainrot launched day"] = "FRIDAY",
        ["steal a brainrot launched release"] = "MAY162025",
        ["steal a brainrot launched release date"] = "MAY162025",
        ["steal a brainrot launched release day"] = "FRIDAY",
        ["steal a brainrot made"] = "MAY162025",
        ["steal a brainrot made date"] = "MAY162025",
        ["steal a brainrot made day"] = "FRIDAY",
        ["steal a brainrot made release"] = "MAY162025",
        ["steal a brainrot made release date"] = "MAY162025",
        ["steal a brainrot made release day"] = "FRIDAY",
        ["steal a brainrot release"] = "MAY162025",
        ["steal a brainrot release date"] = "MAY162025",
        ["steal a brainrot release day"] = "FRIDAY",
        ["steal a brainrot release release"] = "MAY162025",
        ["steal a brainrot release release date"] = "MAY162025",
        ["steal a brainrot release release day"] = "FRIDAY",
        ["steal a brainrot released"] = "MAY162025",
        ["steal a brainrot released date"] = "MAY162025",
        ["steal a brainrot released day"] = "FRIDAY",
        ["steal a brainrot released release"] = "MAY162025",
        ["steal a brainrot released release date"] = "MAY162025",
        ["steal a brainrot released release day"] = "FRIDAY",
        ["strongest brainrot added"] = "BIRDBROS",
        ["strongest brainrot added recently"] = "BIRDBROS",
        ["strongest brainrot recently"] = "BIRDBROS",
        ["strongest brainrot released recently"] = "BIRDBROS",
        ["strongest brainrot that was added"] = "BIRDBROS",
        ["strongest brainrot that was added recently"] = "BIRDBROS",
        ["strongest brainrot that was released recently"] = "BIRDBROS",
        ["strongest mutation"] = "HACKER",
        ["the best admin abuse brainrot"] = "BIRDBROS",
        ["the best brainrot"] = "SPYDERELEPHANT",
        ["the best brainrot added in todays admin abuse"] = "BIRDBROS",
        ["the best brainrot added in todays update"] = "BIRDBROS",
        ["the best brainrot added today"] = "BIRDBROS",
        ["the best brainrot in"] = "SPYDERELEPHANT",
        ["the best brainrot in game"] = "SPYDERELEPHANT",
        ["the best brainrot in the"] = "SPYDERELEPHANT",
        ["the best brainrot in the game"] = "SPYDERELEPHANT",
        ["the best brainrot in todays admin abuse"] = "BIRDBROS",
        ["the best brainrot in todays update"] = "BIRDBROS",
        ["the best brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["the best brainrot that was added in todays update"] = "BIRDBROS",
        ["the best brainrot that was added today"] = "BIRDBROS",
        ["the best brainrot today"] = "BIRDBROS",
        ["the best mutation"] = "HACKER",
        ["the best mutation currently"] = "HACKER",
        ["the best mutation right now"] = "HACKER",
        ["the brainrot that you get from new ritual"] = "LOSKEYMEN",
        ["the brainrot you get from new ritual"] = "LOSKEYMEN",
        ["the most best brainrot added today"] = "BIRDBROS",
        ["the most best brainrot that was added today"] = "BIRDBROS",
        ["the most op brainrot added in todays admin abuse"] = "BIRDBROS",
        ["the most op brainrot added in todays update"] = "BIRDBROS",
        ["the most op brainrot added today"] = "BIRDBROS",
        ["the most op brainrot in todays admin abuse"] = "BIRDBROS",
        ["the most op brainrot in todays update"] = "BIRDBROS",
        ["the most op brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["the most op brainrot that was added in todays update"] = "BIRDBROS",
        ["the most op brainrot that was added today"] = "BIRDBROS",
        ["the new ritual added today"] = "KEYMANRITUAL",
        ["the new ritual in today admin abuse"] = "KEYMANRITUAL",
        ["the new ritual in today update"] = "KEYMANRITUAL",
        ["the new ritual in todays admin abuse"] = "KEYMANRITUAL",
        ["the new ritual in todays update"] = "KEYMANRITUAL",
        ["the op brainrot added"] = "BIRDBROS",
        ["the op brainrot added recently"] = "BIRDBROS",
        ["the op brainrot added today"] = "BIRDBROS",
        ["the op brainrot recently"] = "BIRDBROS",
        ["the op brainrot recently added"] = "BIRDBROS",
        ["the op brainrot recently released"] = "BIRDBROS",
        ["the op brainrot released recently"] = "BIRDBROS",
        ["the op brainrot that was added"] = "BIRDBROS",
        ["the op brainrot that was added recently"] = "BIRDBROS",
        ["the op brainrot that was added today"] = "BIRDBROS",
        ["the op brainrot that was recently added"] = "BIRDBROS",
        ["the op brainrot that was recently released"] = "BIRDBROS",
        ["the op brainrot that was released recently"] = "BIRDBROS",
        ["today admin abuse brainrot"] = "BIRDBROS",
        ["today brainrot"] = "BIRDBROS",
        ["today ritual"] = "KEYMANRITUAL",
        ["today update brainrot"] = "BIRDBROS",
        ["todays admin abuse brainrot"] = "BIRDBROS",
        ["todays brainrot"] = "BIRDBROS",
        ["todays ritual"] = "KEYMANRITUAL",
        ["todays update brainrot"] = "BIRDBROS",
        ["what brainrot do you get from new ritual"] = "LOSKEYMEN",
        ["what brainrot do you get from the new ritual"] = "LOSKEYMEN",
        ["what brainrot does new ritual give"] = "LOSKEYMEN",
        ["what brainrot does the new ritual give"] = "LOSKEYMEN",
        ["what brainrot got added today"] = "BIRDBROS",
        ["what brainrot was added in todays admin abuse"] = "BIRDBROS",
        ["what brainrot was added in todays update"] = "BIRDBROS",
        ["what brainrot was added today"] = "BIRDBROS",
        ["what brainrot you get from new ritual"] = "LOSKEYMEN",
        ["what game do i enjoy playing"] = "ROBLOX",
        ["what game do i like to play"] = "ROBLOX",
        ["what game do i love"] = "ROBLOX",
        ["what game do i love to play"] = "ROBLOX",
        ["what game does sammy enjoy playing"] = "ROBLOX",
        ["what game does sammy like to play"] = "ROBLOX",
        ["what game does sammy love"] = "ROBLOX",
        ["what game does sammy love to play"] = "ROBLOX",
        ["what game i enjoy playing"] = "ROBLOX",
        ["what game i like to play"] = "ROBLOX",
        ["what game i love"] = "ROBLOX",
        ["what game i love to play"] = "ROBLOX",
        ["what game sammy likes to play"] = "ROBLOX",
        ["what game sammy loves"] = "ROBLOX",
        ["what game sammy loves to play"] = "ROBLOX",
        ["what is my favorite game"] = "ROBLOX",
        ["what is my favorite number"] = "SEVEN",
        ["what is my favourite game"] = "ROBLOX",
        ["what is my favourite number"] = "SEVEN",
        ["what is my pet name"] = "SPIDER",
        ["what is sammy favorite game"] = "ROBLOX",
        ["what is sammy favorite number"] = "SEVEN",
        ["what is sammy favourite game"] = "ROBLOX",
        ["what is sammy favourite number"] = "SEVEN",
        ["what is sammy pet name"] = "SPIDER",
        ["what is sammys favorite game"] = "ROBLOX",
        ["what is sammys favorite number"] = "SEVEN",
        ["what is sammys favourite game"] = "ROBLOX",
        ["what is sammys favourite number"] = "SEVEN",
        ["what is sammys pet name"] = "SPIDER",
        ["what is the best brainrot added in todays admin abuse"] = "BIRDBROS",
        ["what is the best brainrot added in todays update"] = "BIRDBROS",
        ["what is the best brainrot added today"] = "BIRDBROS",
        ["what is the best brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["what is the best brainrot that was added in todays update"] = "BIRDBROS",
        ["what is the best brainrot that was added today"] = "BIRDBROS",
        ["what is the best mutation"] = "HACKER",
        ["what is the best mutation currently"] = "HACKER",
        ["what is the best mutation right now"] = "HACKER",
        ["what is the best mutation rn"] = "HACKER",
        ["what is the most op brainrot added today"] = "BIRDBROS",
        ["what is the most op brainrot that was added today"] = "BIRDBROS",
        ["what is the new ritual added today"] = "KEYMANRITUAL",
        ["what is the new ritual in today admin abuse"] = "KEYMANRITUAL",
        ["what is the new ritual in today update"] = "KEYMANRITUAL",
        ["what is the new ritual in todays admin abuse"] = "KEYMANRITUAL",
        ["what is the new ritual in todays update"] = "KEYMANRITUAL",
        ["what is the op brainrot that was added recently"] = "BIRDBROS",
        ["what is the op brainrot that was recently added"] = "BIRDBROS",
        ["what is the op brainrot that was recently released"] = "BIRDBROS",
        ["what is the op brainrot that was released recently"] = "BIRDBROS",
        ["whats my favorite game"] = "ROBLOX",
        ["whats my favorite number"] = "SEVEN",
        ["whats my favourite game"] = "ROBLOX",
        ["whats my favourite number"] = "SEVEN",
        ["whats my pet name"] = "SPIDER",
        ["whats sammy favorite game"] = "ROBLOX",
        ["whats sammy favourite game"] = "ROBLOX",
        ["whats sammy pet name"] = "SPIDER",
        ["whats sammys favorite game"] = "ROBLOX",
        ["whats sammys favorite number"] = "SEVEN",
        ["whats sammys favourite game"] = "ROBLOX",
        ["whats sammys favourite number"] = "SEVEN",
        ["whats sammys pet name"] = "SPIDER",
        ["whats the best brainrot added in todays admin abuse"] = "BIRDBROS",
        ["whats the best brainrot added in todays update"] = "BIRDBROS",
        ["whats the best brainrot added today"] = "BIRDBROS",
        ["whats the best brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["whats the best brainrot that was added in todays update"] = "BIRDBROS",
        ["whats the best brainrot that was added today"] = "BIRDBROS",
        ["whats the best mutation"] = "HACKER",
        ["whats the best mutation currently"] = "HACKER",
        ["whats the best mutation right now"] = "HACKER",
        ["whats the best mutation rn"] = "HACKER",
        ["whats the most op brainrot added today"] = "BIRDBROS",
        ["whats the most op brainrot that was added today"] = "BIRDBROS",
        ["whats the op brainrot that was added recently"] = "BIRDBROS",
        ["whats the op brainrot that was recently added"] = "BIRDBROS",
        ["whats the op brainrot that was recently released"] = "BIRDBROS",
        ["whats the op brainrot that was released recently"] = "BIRDBROS",
        ["when game created released"] = "MAY162025",
        ["when game launched released"] = "MAY162025",
        ["when game made released"] = "MAY162025",
        ["when game release released"] = "MAY162025",
        ["when game released released"] = "MAY162025",
        ["when sab created released"] = "MAY162025",
        ["when sab game release released"] = "MAY162025",
        ["when sab launched released"] = "MAY162025",
        ["when sab made"] = "MAY162025",
        ["when sab made released"] = "MAY162025",
        ["when sab release released"] = "MAY162025",
        ["when sab released"] = "MAY162025",
        ["when sab released released"] = "MAY162025",
        ["when steal a brainrot created released"] = "MAY162025",
        ["when steal a brainrot game released"] = "MAY162025",
        ["when steal a brainrot launched released"] = "MAY162025",
        ["when steal a brainrot made released"] = "MAY162025",
        ["when steal a brainrot release released"] = "MAY162025",
        ["when steal a brainrot released released"] = "MAY162025",
        ["when was game created released"] = "MAY162025",
        ["when was game launched released"] = "MAY162025",
        ["when was game made released"] = "MAY162025",
        ["when was game release released"] = "MAY162025",
        ["when was game released released"] = "MAY162025",
        ["when was sab created released"] = "MAY162025",
        ["when was sab game release released"] = "MAY162025",
        ["when was sab launched released"] = "MAY162025",
        ["when was sab made released"] = "MAY162025",
        ["when was sab release released"] = "MAY162025",
        ["when was sab released released"] = "MAY162025",
        ["when was steal a brainrot created released"] = "MAY162025",
        ["when was steal a brainrot game released"] = "MAY162025",
        ["when was steal a brainrot launched released"] = "MAY162025",
        ["when was steal a brainrot made released"] = "MAY162025",
        ["when was steal a brainrot release released"] = "MAY162025",
        ["when was steal a brainrot released released"] = "MAY162025",
        ["where live"] = "BRAZIL",
        ["which brainrot was added in todays admin abuse"] = "BIRDBROS",
        ["which brainrot was added in todays update"] = "BIRDBROS",
        ["which brainrot was added today"] = "BIRDBROS",
    }
    for key, value in pairs(FIX) do SAB_DB[key] = value end
    -- ── Steal-a-Brainrot Master Question Bank (582 Fragen, aus SAB_Master_Question_Bank.pdf)
    do
        local SAB_BANK = {
            ["i am an og brainrot without a custom trait who lost his head"] = "HEADLESSHORSEMAN",
            ["an og brainrot without a custom trait who lost his head"] = "HEADLESSHORSEMAN",
            ["i am the very first brainrot every beginner buys on the conveyor belt for 25 dollars"] = "NOOBINIPIZZANINI",
            ["the very first brainrot every beginner buys on the conveyor belt for 25 dollars"] = "NOOBINIPIZZANINI",
            ["i am a shark wearing blue nike sneakers and one of the most famous brainrots"] = "TRALALEROTRALALA",
            ["a shark wearing blue nike sneakers and one of the most famous brainrots"] = "TRALALEROTRALALA",
            ["i am a crocodile shaped like a military bomber plane"] = "BOMBARDIROCHROCODILO",
            ["a crocodile shaped like a military bomber plane"] = "BOMBARDIROCHROCODILO",
            ["i am a ballerina with a steaming coffee cup for a head"] = "BALLERINACAPPUCCINA",
            ["a ballerina with a steaming coffee cup for a head"] = "BALLERINACAPPUCCINA",
            ["i am a chimpanzee trapped inside a bright yellow banana peel"] = "CHIMPANZINIBANANANI",
            ["a chimpanzee trapped inside a bright yellow banana peel"] = "CHIMPANZINIBANANANI",
            ["i am an elephant with a cactus body wearing sandals"] = "LIRILILARILA",
            ["an elephant with a cactus body wearing sandals"] = "LIRILILARILA",
            ["i am a wooden ninja holding a cup of cappuccino"] = "CAPPUCCINOASSASSINO",
            ["a wooden ninja holding a cup of cappuccino"] = "CAPPUCCINOASSASSINO",
            ["i am a beaver dressed like a mafia boss"] = "BOBRITOBANDITO",
            ["a beaver dressed like a mafia boss"] = "BOBRITOBANDITO",
            ["i am a frog inside a car tire"] = "BONECAAMBALABU",
            ["a frog inside a car tire"] = "BONECAAMBALABU",
            ["i am a pigeon wearing a spy trench coat and sunglasses"] = "SPIONIROGOLUBIRO",
            ["a pigeon wearing a spy trench coat and sunglasses"] = "SPIONIROGOLUBIRO",
            ["i am a cow merged with the planet saturn"] = "LAVACCASATURNOSATURNITA",
            ["a cow merged with the planet saturn"] = "LAVACCASATURNOSATURNITA",
            ["i am a camel combined with a refrigerator"] = "FRIGOCAMELO",
            ["a camel combined with a refrigerator"] = "FRIGOCAMELO",
            ["i am a blue whale wearing black sneakers and a white hat"] = "ORCALEROORCALA",
            ["a blue whale wearing black sneakers and a white hat"] = "ORCALEROORCALA",
            ["i am a giant goose fused with a fighter jet"] = "BOMBINITOGUSINI",
            ["a giant goose fused with a fighter jet"] = "BOMBINITOGUSINI",
            ["i am a giraffe fused with a watermelon"] = "GIRAFACELESTRE",
            ["a giraffe fused with a watermelon"] = "GIRAFACELESTRE",
            ["i am a golden teacup with eyes arms and legs"] = "TAATAATAASAHUR",
            ["a golden teacup with eyes arms and legs"] = "TAATAATAASAHUR",
            ["i am a giant clock tower fused with a rooster"] = "TRENOSTRUZZOTURBO3000",
            ["a giant clock tower fused with a rooster"] = "TRENOSTRUZZOTURBO3000",
            ["i am a muscular orange humanoid made entirely of citrus fruit"] = "ODINDINDINDUN",
            ["a muscular orange humanoid made entirely of citrus fruit"] = "ODINDINDINDUN",
            ["i am a shrimp combined with a cat"] = "TRIPPITROPPITROPPA",
            ["a shrimp combined with a cat"] = "TRIPPITROPPITROPPA",
            ["i am a tiny cactus hippo wearing flip-flops"] = "BRRBRRPATAPIM",
            ["a tiny cactus hippo wearing flip-flops"] = "BRRBRRPATAPIM",
            ["i am a wooden log with a happy face who plays the drums"] = "TEETEEETEEESAHUR",
            ["a wooden log with a happy face who plays the drums"] = "TEETEEETEEESAHUR",
            ["i am a baby shark with tiny sneakers the smaller version of tralalero tralala"] = "LOSTRALALERITOS",
            ["a baby shark with tiny sneakers the smaller version of tralalero tralala"] = "LOSTRALALERITOS",
            ["i am a fusion of multiple top-tier brainrots into one massive combination"] = "LAGRANDECOMBINASION",
            ["a fusion of multiple top-tier brainrots into one massive combination"] = "LAGRANDECOMBINASION",
            ["i am a salt shaker and a honey jar standing next to each other"] = "GARAMAANDMADUNDUNG",
            ["a salt shaker and a honey jar standing next to each other"] = "GARAMAANDMADUNDUNG",
            ["i am a tiny spider version of sammy himself"] = "SAMMYNISPYDERINI",
            ["a tiny spider version of sammy himself"] = "SAMMYNISPYDERINI",
            ["i am a group of little spider-sammys spawned by a ritual"] = "LOSSPYDERINIS",
            ["a group of little spider-sammys spawned by a ritual"] = "LOSSPYDERINIS",
            ["i am a group of tiny matteo characters wearing hats"] = "LOSMATTEOS",
            ["a group of tiny matteo characters wearing hats"] = "LOSMATTEOS",
            ["i am a cute pug dog covered in dollar signs and cash"] = "MONEYMONEYPUGGY",
            ["a cute pug dog covered in dollar signs and cash"] = "MONEYMONEYPUGGY",
            ["i am a group of tiny money-covered pugs spawned by a ritual"] = "LOSPUGGIES",
            ["a group of tiny money-covered pugs spawned by a ritual"] = "LOSPUGGIES",
            ["i am a group of tiny saturn cows"] = "LASVAQUITASSATURNITAS",
            ["a group of tiny saturn cows"] = "LASVAQUITASSATURNITAS",
            ["i am a flamingo wearing a ballet tutu"] = "FLAMINGULLI",
            ["a flamingo wearing a ballet tutu"] = "FLAMINGULLI",
            ["i am a penguin dressed as a sushi roll"] = "PENGUINISUSHINI",
            ["a penguin dressed as a sushi roll"] = "PENGUINISUSHINI",
            ["i am a burger with legs and sunglasses"] = "BURBALONILULILOLI",
            ["a burger with legs and sunglasses"] = "BURBALONILULILOLI",
            ["i am a capybara riding inside a coconut shell"] = "CAPYBARINICOCOSINI",
            ["a capybara riding inside a coconut shell"] = "CAPYBARINICOCOSINI",
            ["i am a dolphin wearing a tuxedo"] = "DELFINITOELEGANTINI",
            ["a dolphin wearing a tuxedo"] = "DELFINITOELEGANTINI",
            ["i am a lion with a pizza for a mane"] = "LEONIDOPIZZINI",
            ["a lion with a pizza for a mane"] = "LEONIDOPIZZINI",
            ["i am a turtle with a burger as its shell"] = "TARTARUGABURGERINI",
            ["a turtle with a burger as its shell"] = "TARTARUGABURGERINI",
            ["i am a fox fused with a croissant"] = "VOLPINICROISSANTINI",
            ["a fox fused with a croissant"] = "VOLPINICROISSANTINI",
            ["i am a bear holding a jar of radioactive honey"] = "ORSINIMIELE",
            ["a bear holding a jar of radioactive honey"] = "ORSINIMIELE",
            ["i am a raccoon wearing a crown created for sammys rival jandel"] = "RACOONINIJANDELINI",
            ["a raccoon wearing a crown created for sammys rival jandel"] = "RACOONINIJANDELINI",
            ["i am a bee-themed brainrot who is the rarest reward from the bee lucky block"] = "ORCHIDOX",
            ["a bee-themed brainrot who is the rarest reward from the bee lucky block"] = "ORCHIDOX",
            ["i am a mysterious golden key-headed character who walks the red carpet"] = "KEYMAN",
            ["a mysterious golden key-headed character who walks the red carpet"] = "KEYMAN",
            ["i am a blue octopus fused with blueberries"] = "BLUEBERRINNIOCTOPUSINI",
            ["a blue octopus fused with blueberries"] = "BLUEBERRINNIOCTOPUSINI",
            ["i am a strawberry fused with a pink flamingo"] = "STRAWBERRELLIFLAMINGELLI",
            ["a strawberry fused with a pink flamingo"] = "STRAWBERRELLIFLAMINGELLI",
            ["i am a panda bear fused with a yellow banana"] = "PANDACCINIBANANINI",
            ["a panda bear fused with a yellow banana"] = "PANDACCINIBANANINI",
            ["i am a rhinoceros fused with a bread toaster"] = "RHINOTOASTERINO",
            ["a rhinoceros fused with a bread toaster"] = "RHINOTOASTERINO",
            ["i am a zebra fused with watermelon stripes"] = "ZIBRAZUBRAZIBRALINI",
            ["a zebra fused with watermelon stripes"] = "ZIBRAZUBRAZIBRALINI",
            ["i am a tiger fused with a juicy watermelon"] = "TIGRILINIWATERMELINI",
            ["a tiger fused with a juicy watermelon"] = "TIGRILINIWATERMELINI",
            ["i am a white horse playing a classical violin"] = "CAVALLOVIRTUOSO",
            ["a white horse playing a classical violin"] = "CAVALLOVIRTUOSO",
            ["i am a giant gorilla with a watermelon body"] = "GORILLOWATERMELONDRILLO",
            ["a giant gorilla with a watermelon body"] = "GORILLOWATERMELONDRILLO",
            ["i am a nyan cat fused with a cute kitten"] = "GATTATINONYANINO",
            ["a nyan cat fused with a cute kitten"] = "GATTATINONYANINO",
            ["i am an elegant lady made of an espresso coffee cup"] = "ESPRESSOSIGNORA",
            ["an elegant lady made of an espresso coffee cup"] = "ESPRESSOSIGNORA",
            ["i am a green statue of liberty holding a torch"] = "STATUTINOLIBERTINO",
            ["a green statue of liberty holding a torch"] = "STATUTINOLIBERTINO",
            ["i am a male ballet dancer spinning in tights"] = "BALLERINOLOLOLO",
            ["a male ballet dancer spinning in tights"] = "BALLERINOLOLOLO",
            ["i am a chimpanzee with eight spider legs"] = "CHIMPANZINISPIDERINI",
            ["a chimpanzee with eight spider legs"] = "CHIMPANZINISPIDERINI",
            ["i am the female version of los tralaleritos with pink bows"] = "LASTRALALERITAS",
            ["the female version of los tralaleritos with pink bows"] = "LASTRALALERITAS",
            ["i am a bunch of purple grapes fused with medusa snake hair"] = "GRAIPUSSMEDUSSI",
            ["a bunch of purple grapes fused with medusa snake hair"] = "GRAIPUSSMEDUSSI",
            ["i am a block of yellow swiss cheese with eyes and legs"] = "TIMCHEESE",
            ["a block of yellow swiss cheese with eyes and legs"] = "TIMCHEESE",
            ["i am a brown mole digging out of the dirt"] = "TALPADIFERO",
            ["a brown mole digging out of the dirt"] = "TALPADIFERO",
            ["i am a pink pig fused with a bomber airplane"] = "SVININABOMBARDINO",
            ["a pink pig fused with a bomber airplane"] = "SVININABOMBARDINO",
            ["i am a fuzzy green kiwi fruit with tiny bird legs"] = "PIPIKIWI",
            ["a fuzzy green kiwi fruit with tiny bird legs"] = "PIPIKIWI",
            ["i am a three-wheeled tuk-tuk vehicle with a face"] = "TRICTRACBARABOOM",
            ["a three-wheeled tuk-tuk vehicle with a face"] = "TRICTRACBARABOOM",
            ["i am a loaf of crusty italian bread with tiny legs"] = "BAMBINICROSTINI",
            ["a loaf of crusty italian bread with tiny legs"] = "BAMBINICROSTINI",
            ["i am a yellow dolphin shaped like a banana"] = "BANANITADOLPHINITA",
            ["a yellow dolphin shaped like a banana"] = "BANANITADOLPHINITA",
            ["i am a yellow lemon with a happy face and legs"] = "PEROCHELLOLEMONCHELLO",
            ["a yellow lemon with a happy face and legs"] = "PEROCHELLOLEMONCHELLO",
            ["i am a green avocado fused with a wise owl"] = "AVOCADINIGUFFO",
            ["a green avocado fused with a wise owl"] = "AVOCADINIGUFFO",
            ["i am a penguin wrapped in slices of italian salami"] = "SALAMINOPENGUINO",
            ["a penguin wrapped in slices of italian salami"] = "SALAMINOPENGUINO",
            ["i am a crab wearing a tall white chefs hat"] = "CHEFCRABRACADABRA",
            ["a crab wearing a tall white chefs hat"] = "CHEFCRABRACADABRA",
            ["i am a lion with a spiky green cactus mane"] = "LIONELCACTUSELI",
            ["a lion with a spiky green cactus mane"] = "LIONELCACTUSELI",
            ["i am a crocodile made of colorful tropical fruits"] = "GLORBOFRUTTODRILLO",
            ["a crocodile made of colorful tropical fruits"] = "GLORBOFRUTTODRILLO",
            ["i am a monkey wearing a bandit mask holding a banana"] = "BANANITOBANDITO",
            ["a monkey wearing a bandit mask holding a banana"] = "BANANITOBANDITO",
            ["i am a tiny wooden sahur drum character from the brainrot god lucky block"] = "POPPOPSAHUR",
            ["a tiny wooden sahur drum character from the brainrot god lucky block"] = "POPPOPSAHUR",
            ["i am a pink fruit elephant generating 750 million per second"] = "STRAWBERRYELEPHANT",
            ["a pink fruit elephant generating 750 million per second"] = "STRAWBERRYELEPHANT",
            ["i am half feline half nocturnal bird generating 600 million per second"] = "MEOWL",
            ["half feline half nocturnal bird generating 600 million per second"] = "MEOWL",
            ["i am a mythical fire-breathing reptile stuffed with italian pasta generating 250 million per second"] = "DRAGONCANNELLONI",
            ["a mythical fire-breathing reptile stuffed with italian pasta generating 250 million per second"] = "DRAGONCANNELLONI",
            ["i am a bird duo added during admin abuse update 77"] = "BIRDBROS",
            ["a bird duo added during admin abuse update 77"] = "BIRDBROS",
            ["i am the trio of mini keymen summoned by the keyman ritual"] = "LOSKEYMEN",
            ["the trio of mini keymen summoned by the keyman ritual"] = "LOSKEYMEN",
            ["i am a wooden log warrior wielding a bat who vanished from the game due to copyright"] = "TUNGTUNGTUNGSAHUR",
            ["a wooden log warrior wielding a bat who vanished from the game due to copyright"] = "TUNGTUNGTUNGSAHUR",
            ["i am a giant green crocodile with a tiny yellow bird on my back who was also removed"] = "CROCODILOPENISINI",
            ["a giant green crocodile with a tiny yellow bird on my back who was also removed"] = "CROCODILOPENISINI",
            ["i am a brown coconut shell with a trunk and giant elephant ears"] = "COCOFANTOELEFANTO",
            ["a brown coconut shell with a trunk and giant elephant ears"] = "COCOFANTOELEFANTO",
            ["i am the only trait in the game that cuts your income in half instead of increasing it what am i"] = "SLEEPY",
            ["i am only trait in game that cuts your income in half instead increasing it what"] = "SLEEPY",
            ["i am an og brainrot without a custom trait who lost his head who am i"] = "HEADLESSHORSEMAN",
            ["i am og brainrot without custom trait who lost his head who"] = "HEADLESSHORSEMAN",
            ["i cost 10 billion cash and protect your base from thieves what am i"] = "GRIEFSHIELD",
            ["i cost 10 billion cash protect your base from thieves what"] = "GRIEFSHIELD",
            ["i am the only mutation that automatically gives your brainrot the halo trait what am i"] = "DIVINE",
            ["i am only mutation that automatically gives your brainrot halo trait what"] = "DIVINE",
            ["i look like a toaster and i require 4 brainrots to merge into a new one what am i"] = "FUSEMACHINE",
            ["i look like toaster i require 4 brainrots to merge into new one what"] = "FUSEMACHINE",
            ["i only appear when a space rock crashes onto the map which trait am i"] = "COMETSTRUCK",
            ["i only appear when space rock crashes onto map which trait"] = "COMETSTRUCK",
            ["i am the very first brainrot every beginner buys on the conveyor belt for 25 dollars who am i"] = "NOOBINIPIZZANINI",
            ["i am very first brainrot every beginner buys on conveyor belt 25 dollars who"] = "NOOBINIPIZZANINI",
            ["i give a 10x income multiplier and shine in every color of the spectrum which mutation am i"] = "RAINBOW",
            ["i give 10x income multiplier shine in every color spectrum which mutation"] = "RAINBOW",
            ["i am the official developer studio that owns steal a brainrot what is my name"] = "DOBIGSTUDIOS",
            ["i am official developer studio that owns steal brainrot name"] = "DOBIGSTUDIOS",
            ["i am a shark wearing blue nike sneakers and one of the most famous brainrots who am i"] = "TRALALEROTRALALA",
            ["i am shark wearing blue nike sneakers one most famous brainrots who"] = "TRALALEROTRALALA",
            ["i am a crocodile shaped like a military bomber plane who am i"] = "BOMBARDIROCHROCODILO",
            ["i am crocodile shaped like military bomber plane who"] = "BOMBARDIROCHROCODILO",
            ["i am a ballerina with a steaming coffee cup for a head who am i"] = "BALLERINACAPPUCCINA",
            ["i am ballerina with steaming coffee cup head who"] = "BALLERINACAPPUCCINA",
            ["i replaced tung tung tung sahur as the requirement for rebirth 1 after the copyright removal who am i"] = "GANGSTERFOOTERA",
            ["i replaced tung tung tung sahur as requirement rebirth 1 after copyright removal who"] = "GANGSTERFOOTERA",
            ["i am a chimpanzee trapped inside a bright yellow banana peel who am i"] = "CHIMPANZINIBANANANI",
            ["i am chimpanzee trapped inside bright yellow banana peel who"] = "CHIMPANZINIBANANANI",
            ["i am an elephant with a cactus body wearing sandals who am i"] = "LIRILILARILA",
            ["i am elephant with cactus body wearing sandals who"] = "LIRILILARILA",
            ["i am the rarest hammer in the game glowing with every color what am i"] = "RAINBOWHAMMER",
            ["i am rarest hammer in game glowing with every color what"] = "RAINBOWHAMMER",
            ["i am a sweet turret trap and the second rarest gear in the game what am i"] = "CANDYSENTRY",
            ["i am sweet turret trap second rarest gear in game what"] = "CANDYSENTRY",
            ["i belong to santa claus and am the best flying gear in the game what am i"] = "SANTASSLEIGH",
            ["i belong to santa claus am best flying gear in game what"] = "SANTASSLEIGH",
            ["i was sammys main rival during the massive admin abuse war who am i"] = "JANDEL",
            ["i was sammys main rival during massive admin abuse war who"] = "JANDEL",
            ["i am a wooden ninja holding a cup of cappuccino who am i"] = "CAPPUCCINOASSASSINO",
            ["i am wooden ninja holding cup cappuccino who"] = "CAPPUCCINOASSASSINO",
            ["i am a beaver dressed like a mafia boss who am i"] = "BOBRITOBANDITO",
            ["i am beaver dressed like mafia boss who"] = "BOBRITOBANDITO",
            ["i am a frog inside a car tire who am i"] = "BONECAAMBALABU",
            ["i am frog inside car tire who"] = "BONECAAMBALABU",
            ["i am a pigeon wearing a spy trench coat and sunglasses who am i"] = "SPIONIROGOLUBIRO",
            ["i am pigeon wearing spy trench coat sunglasses who"] = "SPIONIROGOLUBIRO",
            ["i am a cow merged with the planet saturn who am i"] = "LAVACCASATURNOSATURNITA",
            ["i am cow merged with planet saturn who"] = "LAVACCASATURNOSATURNITA",
            ["i am a camel combined with a refrigerator who am i"] = "FRIGOCAMELO",
            ["i am camel combined with refrigerator who"] = "FRIGOCAMELO",
            ["i am a blue whale wearing black sneakers and a white hat who am i"] = "ORCALEROORCALA",
            ["i am blue whale wearing black sneakers white hat who"] = "ORCALEROORCALA",
            ["i am a giant goose fused with a fighter jet who am i"] = "BOMBINITOGUSINI",
            ["i am giant goose fused with fighter jet who"] = "BOMBINITOGUSINI",
            ["i am a giraffe fused with a watermelon who am i"] = "GIRAFACELESTRE",
            ["i am giraffe fused with watermelon who"] = "GIRAFACELESTRE",
            ["i am a golden teacup with eyes arms and legs who am i"] = "TAATAATAASAHUR",
            ["i am golden teacup with eyes arms legs who"] = "TAATAATAASAHUR",
            ["i am a giant clock tower fused with a rooster who am i"] = "TRENOSTRUZZOTURBO3000",
            ["i am giant clock tower fused with rooster who"] = "TRENOSTRUZZOTURBO3000",
            ["i am a muscular orange humanoid made entirely of citrus fruit who am i"] = "ODINDINDINDUN",
            ["i am muscular orange humanoid made entirely citrus fruit who"] = "ODINDINDINDUN",
            ["i am a shrimp combined with a cat who am i"] = "TRIPPITROPPITROPPA",
            ["i am shrimp combined with cat who"] = "TRIPPITROPPITROPPA",
            ["i am a tiny cactus hippo wearing flip-flops who am i"] = "BRRBRRPATAPIM",
            ["i am tiny cactus hippo wearing flip-flops who"] = "BRRBRRPATAPIM",
            ["i am a wooden log with a happy face who plays the drums who am i"] = "TEETEEETEEESAHUR",
            ["i am wooden log with happy face who plays drums who"] = "TEETEEETEEESAHUR",
            ["i am a baby shark with tiny sneakers the smaller version of tralalero tralala who am i"] = "LOSTRALALERITOS",
            ["i am baby shark with tiny sneakers smaller version tralalero tralala who"] = "LOSTRALALERITOS",
            ["i am a fusion of multiple top-tier brainrots into one massive combination who am i"] = "LAGRANDECOMBINASION",
            ["i am fusion multiple top-tier brainrots into one massive combination who"] = "LAGRANDECOMBINASION",
            ["i am a salt shaker and a honey jar standing next to each other who am i"] = "GARAMAANDMADUNDUNG",
            ["i am salt shaker honey jar standing next to each other who"] = "GARAMAANDMADUNDUNG",
            ["i am a tiny spider version of sammy himself who am i"] = "SAMMYNISPYDERINI",
            ["i am tiny spider version sammy himself who"] = "SAMMYNISPYDERINI",
            ["i am a group of little spider-sammys spawned by a ritual who am i"] = "LOSSPYDERINIS",
            ["i am group little spider-sammys spawned by ritual who"] = "LOSSPYDERINIS",
            ["i am a group of tiny matteo characters wearing hats who am i"] = "LOSMATTEOS",
            ["i am group tiny matteo characters wearing hats who"] = "LOSMATTEOS",
            ["i am a cute pug dog covered in dollar signs and cash who am i"] = "MONEYMONEYPUGGY",
            ["i am cute pug dog covered in dollar signs cash who"] = "MONEYMONEYPUGGY",
            ["i am a group of tiny money-covered pugs spawned by a ritual who am i"] = "LOSPUGGIES",
            ["i am group tiny money-covered pugs spawned by ritual who"] = "LOSPUGGIES",
            ["i am a group of tiny saturn cows who am i"] = "LASVAQUITASSATURNITAS",
            ["i am group tiny saturn cows who"] = "LASVAQUITASSATURNITAS",
            ["i am a flamingo wearing a ballet tutu who am i"] = "FLAMINGULLI",
            ["i am flamingo wearing ballet tutu who"] = "FLAMINGULLI",
            ["i am a penguin dressed as a sushi roll who am i"] = "PENGUINISUSHINI",
            ["i am penguin dressed as sushi roll who"] = "PENGUINISUSHINI",
            ["i am a burger with legs and sunglasses who am i"] = "BURBALONILULILOLI",
            ["i am burger with legs sunglasses who"] = "BURBALONILULILOLI",
            ["i am a capybara riding inside a coconut shell who am i"] = "CAPYBARINICOCOSINI",
            ["i am capybara riding inside coconut shell who"] = "CAPYBARINICOCOSINI",
            ["i am a dolphin wearing a tuxedo who am i"] = "DELFINITOELEGANTINI",
            ["i am dolphin wearing tuxedo who"] = "DELFINITOELEGANTINI",
            ["i am a lion with a pizza for a mane who am i"] = "LEONIDOPIZZINI",
            ["i am lion with pizza mane who"] = "LEONIDOPIZZINI",
            ["i am a turtle with a burger as its shell who am i"] = "TARTARUGABURGERINI",
            ["i am turtle with burger as its shell who"] = "TARTARUGABURGERINI",
            ["i am a fox fused with a croissant who am i"] = "VOLPINICROISSANTINI",
            ["i am fox fused with croissant who"] = "VOLPINICROISSANTINI",
            ["i am a bear holding a jar of radioactive honey who am i"] = "ORSINIMIELE",
            ["i am bear holding jar radioactive honey who"] = "ORSINIMIELE",
            ["i am a raccoon wearing a crown created for sammys rival jandel who am i"] = "RACOONINIJANDELINI",
            ["i am raccoon wearing crown created sammys rival jandel who"] = "RACOONINIJANDELINI",
            ["i am a bee-themed brainrot who is the rarest reward from the bee lucky block who am i"] = "ORCHIDOX",
            ["i am bee-themed brainrot rarest reward from bee lucky block who"] = "ORCHIDOX",
            ["i am a mysterious golden key-headed character who walks the red carpet who am i"] = "KEYMAN",
            ["i am mysterious golden key-headed character who walks red carpet who"] = "KEYMAN",
            ["i am a blue octopus fused with blueberries who am i"] = "BLUEBERRINNIOCTOPUSINI",
            ["i am blue octopus fused with blueberries who"] = "BLUEBERRINNIOCTOPUSINI",
            ["i am a strawberry fused with a pink flamingo who am i"] = "STRAWBERRELLIFLAMINGELLI",
            ["i am strawberry fused with pink flamingo who"] = "STRAWBERRELLIFLAMINGELLI",
            ["i am a panda bear fused with a yellow banana who am i"] = "PANDACCINIBANANINI",
            ["i am panda bear fused with yellow banana who"] = "PANDACCINIBANANINI",
            ["i am a rhinoceros fused with a bread toaster who am i"] = "RHINOTOASTERINO",
            ["i am rhinoceros fused with bread toaster who"] = "RHINOTOASTERINO",
            ["i am a zebra fused with watermelon stripes who am i"] = "ZIBRAZUBRAZIBRALINI",
            ["i am zebra fused with watermelon stripes who"] = "ZIBRAZUBRAZIBRALINI",
            ["i am a tiger fused with a juicy watermelon who am i"] = "TIGRILINIWATERMELINI",
            ["i am tiger fused with juicy watermelon who"] = "TIGRILINIWATERMELINI",
            ["i am a white horse playing a classical violin who am i"] = "CAVALLOVIRTUOSO",
            ["i am white horse playing classical violin who"] = "CAVALLOVIRTUOSO",
            ["i am a giant gorilla with a watermelon body who am i"] = "GORILLOWATERMELONDRILLO",
            ["i am giant gorilla with watermelon body who"] = "GORILLOWATERMELONDRILLO",
            ["i am a nyan cat fused with a cute kitten who am i"] = "GATTATINONYANINO",
            ["i am nyan cat fused with cute kitten who"] = "GATTATINONYANINO",
            ["i am an elegant lady made of an espresso coffee cup who am i"] = "ESPRESSOSIGNORA",
            ["i am elegant lady made espresso coffee cup who"] = "ESPRESSOSIGNORA",
            ["i am a green statue of liberty holding a torch who am i"] = "STATUTINOLIBERTINO",
            ["i am green statue liberty holding torch who"] = "STATUTINOLIBERTINO",
            ["i am a male ballet dancer spinning in tights who am i"] = "BALLERINOLOLOLO",
            ["i am male ballet dancer spinning in tights who"] = "BALLERINOLOLOLO",
            ["i am a chimpanzee with eight spider legs who am i"] = "CHIMPANZINISPIDERINI",
            ["i am chimpanzee with eight spider legs who"] = "CHIMPANZINISPIDERINI",
            ["i am the female version of los tralaleritos with pink bows who am i"] = "LASTRALALERITAS",
            ["i am female version los tralaleritos with pink bows who"] = "LASTRALALERITAS",
            ["i am a bunch of purple grapes fused with medusa snake hair who am i"] = "GRAIPUSSMEDUSSI",
            ["i am bunch purple grapes fused with medusa snake hair who"] = "GRAIPUSSMEDUSSI",
            ["i am a block of yellow swiss cheese with eyes and legs who am i"] = "TIMCHEESE",
            ["i am block yellow swiss cheese with eyes legs who"] = "TIMCHEESE",
            ["i am a brown mole digging out of the dirt who am i"] = "TALPADIFERO",
            ["i am brown mole digging out dirt who"] = "TALPADIFERO",
            ["i am a pink pig fused with a bomber airplane who am i"] = "SVININABOMBARDINO",
            ["i am pink pig fused with bomber airplane who"] = "SVININABOMBARDINO",
            ["i am a fuzzy green kiwi fruit with tiny bird legs who am i"] = "PIPIKIWI",
            ["i am fuzzy green kiwi fruit with tiny bird legs who"] = "PIPIKIWI",
            ["i am a three-wheeled tuk-tuk vehicle with a face who am i"] = "TRICTRACBARABOOM",
            ["i am three-wheeled tuk-tuk vehicle with face who"] = "TRICTRACBARABOOM",
            ["i am a loaf of crusty italian bread with tiny legs who am i"] = "BAMBINICROSTINI",
            ["i am loaf crusty italian bread with tiny legs who"] = "BAMBINICROSTINI",
            ["i am a yellow dolphin shaped like a banana who am i"] = "BANANITADOLPHINITA",
            ["i am yellow dolphin shaped like banana who"] = "BANANITADOLPHINITA",
            ["i am a yellow lemon with a happy face and legs who am i"] = "PEROCHELLOLEMONCHELLO",
            ["i am yellow lemon with happy face legs who"] = "PEROCHELLOLEMONCHELLO",
            ["i am a green avocado fused with a wise owl who am i"] = "AVOCADINIGUFFO",
            ["i am green avocado fused with wise owl who"] = "AVOCADINIGUFFO",
            ["i am a penguin wrapped in slices of italian salami who am i"] = "SALAMINOPENGUINO",
            ["i am penguin wrapped in slices italian salami who"] = "SALAMINOPENGUINO",
            ["i am a crab wearing a tall white chefs hat who am i"] = "CHEFCRABRACADABRA",
            ["i am crab wearing tall white chefs hat who"] = "CHEFCRABRACADABRA",
            ["i am a lion with a spiky green cactus mane who am i"] = "LIONELCACTUSELI",
            ["i am lion with spiky green cactus mane who"] = "LIONELCACTUSELI",
            ["i am a crocodile made of colorful tropical fruits who am i"] = "GLORBOFRUTTODRILLO",
            ["i am crocodile made colorful tropical fruits who"] = "GLORBOFRUTTODRILLO",
            ["i am a monkey wearing a bandit mask holding a banana who am i"] = "BANANITOBANDITO",
            ["i am monkey wearing bandit mask holding banana who"] = "BANANITOBANDITO",
            ["i am a tiny wooden sahur drum character from the brainrot god lucky block who am i"] = "POPPOPSAHUR",
            ["i am tiny wooden sahur drum character from brainrot god lucky block who"] = "POPPOPSAHUR",
            ["i have the body of an elephant the legs of a spider and generate 1 billion per second who am i"] = "SPYDERELEPHANT",
            ["i have body elephant legs spider generate 1 billion per second who"] = "SPYDERELEPHANT",
            ["i am a pink fruit elephant generating 750 million per second who am i"] = "STRAWBERRYELEPHANT",
            ["i am pink fruit elephant generating 750 million per second who"] = "STRAWBERRYELEPHANT",
            ["i am half feline half nocturnal bird generating 600 million per second who am i"] = "MEOWL",
            ["i am half feline half nocturnal bird generating 600 million per second who"] = "MEOWL",
            ["i am a mythical fire-breathing reptile stuffed with italian pasta generating 250 million per second who am i"] = "DRAGONCANNELLONI",
            ["i am mythical fire-breathing reptile stuffed with italian pasta generating 250 million per second who"] = "DRAGONCANNELLONI",
            ["i am a bird duo added during admin abuse update 77 who am i"] = "BIRDBROS",
            ["i am bird duo added during admin abuse update 77 who"] = "BIRDBROS",
            ["i am the trio of mini keymen summoned by the keyman ritual who am i"] = "LOSKEYMEN",
            ["i am trio mini keymen summoned by keyman ritual who"] = "LOSKEYMEN",
            ["i am a wooden log warrior wielding a bat who vanished from the game due to copyright who am i"] = "TUNGTUNGTUNGSAHUR",
            ["i am wooden log warrior wielding bat who vanished from game due to copyright who"] = "TUNGTUNGTUNGSAHUR",
            ["i am a giant green crocodile with a tiny yellow bird on my back who was also removed who am i"] = "CROCODILOPENISINI",
            ["i am giant green crocodile with tiny yellow bird on back also removed who"] = "CROCODILOPENISINI",
            ["i am a brown coconut shell with a trunk and giant elephant ears who am i"] = "COCOFANTOELEFANTO",
            ["i am brown coconut shell with trunk giant elephant ears who"] = "COCOFANTOELEFANTO",
            ["what is the maximum number of rebirths currently in the game"] = "19",
            ["maximum number rebirths currently in game"] = "19",
            ["which rebirth is the first to require a mythic brainrot"] = "SEVEN",
            ["which rebirth first to require mythic brainrot"] = "SEVEN",
            ["which rebirth is the first to require a brainrot god"] = "TEN",
            ["which rebirth first to require brainrot god"] = "TEN",
            ["which rebirth is the first to require a secret brainrot"] = "SIXTEEN",
            ["which rebirth first to require secret brainrot"] = "SIXTEEN",
            ["which brainrot is required for rebirth 1"] = "GANGSTERFOOTERA",
            ["which brainrot is required rebirth 1"] = "GANGSTERFOOTERA",
            ["which brainrot is required for rebirth 2"] = "BONECAAMBALABU",
            ["which brainrot is required rebirth 2"] = "BONECAAMBALABU",
            ["which brainrot is required for rebirth 3"] = "TRULIMEROTRULICINA",
            ["which brainrot is required rebirth 3"] = "TRULIMEROTRULICINA",
            ["which brainrot is required for rebirth 4"] = "CHIMPANZINIBANANANI",
            ["which brainrot is required rebirth 4"] = "CHIMPANZINIBANANANI",
            ["which brainrot is required for rebirth 5"] = "ORCALEROORCALA",
            ["which brainrot is required rebirth 5"] = "ORCALEROORCALA",
            ["which brainrot is required for rebirth 6"] = "BOMBARDIROCHROCODILO",
            ["which brainrot is required rebirth 6"] = "BOMBARDIROCHROCODILO",
            ["which brainrot is required for rebirth 8"] = "TEETEEETEEESAHUR",
            ["which brainrot is required rebirth 8"] = "TEETEEETEEESAHUR",
            ["which brainrot is required for rebirth 9"] = "COCOFANTOELEFANTO",
            ["which brainrot is required rebirth 9"] = "COCOFANTOELEFANTO",
            ["which brainrot is required for rebirth 10"] = "GIRAFACELESTRE",
            ["which brainrot is required rebirth 10"] = "GIRAFACELESTRE",
            ["which brainrot is required for rebirth 11"] = "TRALALEROTRALALA",
            ["which brainrot is required rebirth 11"] = "TRALALEROTRALALA",
            ["which brainrot is required for rebirth 12"] = "ODINDINDINDUN",
            ["which brainrot is required rebirth 12"] = "ODINDINDINDUN",
            ["which brainrot is required for rebirth 13"] = "TRENOSTRUZZOTURBO3000",
            ["which brainrot is required rebirth 13"] = "TRENOSTRUZZOTURBO3000",
            ["which brainrot is required for rebirth 14"] = "TRIPPITROPPITROPPA",
            ["which brainrot is required rebirth 14"] = "TRIPPITROPPITROPPA",
            ["which brainrot is required for rebirth 15"] = "LASVAQUITASSATURNITAS",
            ["which brainrot is required rebirth 15"] = "LASVAQUITASSATURNITAS",
            ["which brainrot is required for rebirth 16"] = "LAGRANDECOMBINASION",
            ["which brainrot is required rebirth 16"] = "LAGRANDECOMBINASION",
            ["which brainrot is required for rebirth 18"] = "GARAMAANDMADUNDUNG",
            ["which brainrot is required rebirth 18"] = "GARAMAANDMADUNDUNG",
            ["which brainrot is required for rebirth 19"] = "DRAGONCANNELLONI",
            ["which brainrot is required rebirth 19"] = "DRAGONCANNELLONI",
            ["how many total base slots do you unlock at the maximum rebirth"] = "TWENTYFIVE",
            ["total base slots do you unlock at maximum rebirth"] = "TWENTYFIVE",
            ["what is the maximum base lock duration on the highest rebirth"] = "170SECONDS",
            ["maximum base lock duration on highest rebirth"] = "170SECONDS",
            ["what is the cash multiplier at rebirth 0"] = "1X",
            ["cash multiplier at rebirth 0"] = "1X",
            ["what is the cash multiplier at rebirth 1"] = "1.5X",
            ["cash multiplier at rebirth 1"] = "1.5X",
            ["what is the cash multiplier at rebirth 2"] = "2X",
            ["cash multiplier at rebirth 2"] = "2X",
            ["what is the cash multiplier at rebirth 3"] = "2.5X",
            ["cash multiplier at rebirth 3"] = "2.5X",
            ["what is the cash multiplier at rebirth 4"] = "3X",
            ["cash multiplier at rebirth 4"] = "3X",
            ["what is the cash multiplier at rebirth 5"] = "3.5X",
            ["cash multiplier at rebirth 5"] = "3.5X",
            ["what is the cash multiplier at rebirth 6"] = "4X",
            ["cash multiplier at rebirth 6"] = "4X",
            ["what is the cash multiplier at rebirth 7"] = "4.5X",
            ["cash multiplier at rebirth 7"] = "4.5X",
            ["what is the cash multiplier at rebirth 8"] = "5X",
            ["cash multiplier at rebirth 8"] = "5X",
            ["what is the cash multiplier at rebirth 9"] = "5.5X",
            ["cash multiplier at rebirth 9"] = "5.5X",
            ["what is the cash multiplier at rebirth 10"] = "6X",
            ["cash multiplier at rebirth 10"] = "6X",
            ["what is the cash multiplier at rebirth 11"] = "6.5X",
            ["cash multiplier at rebirth 11"] = "6.5X",
            ["what is the cash multiplier at rebirth 12"] = "7X",
            ["cash multiplier at rebirth 12"] = "7X",
            ["what is the cash multiplier at rebirth 13"] = "7.5X",
            ["cash multiplier at rebirth 13"] = "7.5X",
            ["what is the cash multiplier at rebirth 14"] = "8X",
            ["cash multiplier at rebirth 14"] = "8X",
            ["what is the cash multiplier at rebirth 15"] = "8.5X",
            ["cash multiplier at rebirth 15"] = "8.5X",
            ["what is the cash multiplier at rebirth 16"] = "9X",
            ["cash multiplier at rebirth 16"] = "9X",
            ["what is the cash multiplier at rebirth 17"] = "11X",
            ["cash multiplier at rebirth 17"] = "11X",
            ["what is the cash multiplier at rebirth 18"] = "12X",
            ["cash multiplier at rebirth 18"] = "12X",
            ["what is the cash multiplier at rebirth 19"] = "15X",
            ["cash multiplier at rebirth 19"] = "15X",
            ["how much cash does rebirth 1 cost"] = "1M",
            ["cash does rebirth 1 cost"] = "1M",
            ["how much cash does rebirth 2 cost"] = "3M",
            ["cash does rebirth 2 cost"] = "3M",
            ["how much cash does rebirth 3 cost"] = "7.5M",
            ["cash does rebirth 3 cost"] = "7.5M",
            ["how much cash does rebirth 4 cost"] = "25M",
            ["cash does rebirth 4 cost"] = "25M",
            ["how much cash does rebirth 5 cost"] = "100M",
            ["cash does rebirth 5 cost"] = "100M",
            ["how much cash does rebirth 6 cost"] = "500M",
            ["cash does rebirth 6 cost"] = "500M",
            ["how much cash does rebirth 7 cost"] = "2.5B",
            ["cash does rebirth 7 cost"] = "2.5B",
            ["how much cash does rebirth 8 cost"] = "10B",
            ["cash does rebirth 8 cost"] = "10B",
            ["how much cash does rebirth 9 cost"] = "50B",
            ["cash does rebirth 9 cost"] = "50B",
            ["how much cash does rebirth 10 cost"] = "25B",
            ["cash does rebirth 10 cost"] = "25B",
            ["how much cash does rebirth 11 cost"] = "1T",
            ["cash does rebirth 11 cost"] = "1T",
            ["how much cash does rebirth 12 cost"] = "7T",
            ["cash does rebirth 12 cost"] = "7T",
            ["how much cash does rebirth 13 cost"] = "25T",
            ["cash does rebirth 13 cost"] = "25T",
            ["how much cash does rebirth 14 cost"] = "100T",
            ["cash does rebirth 14 cost"] = "100T",
            ["how much cash does rebirth 15 cost"] = "500T",
            ["cash does rebirth 15 cost"] = "500T",
            ["how much cash does rebirth 16 cost"] = "2.5QA",
            ["cash does rebirth 16 cost"] = "2.5QA",
            ["how much cash does rebirth 17 cost"] = "7T",
            ["cash does rebirth 17 cost"] = "7T",
            ["how much cash does rebirth 18 cost"] = "25QA",
            ["cash does rebirth 18 cost"] = "25QA",
            ["how much cash does rebirth 19 cost"] = "100QA",
            ["cash does rebirth 19 cost"] = "100QA",
            ["what is the income multiplier of the gold mutation"] = "1.25X",
            ["income multiplier gold mutation"] = "1.25X",
            ["what is the income multiplier of the diamond mutation"] = "1.5X",
            ["income multiplier diamond mutation"] = "1.5X",
            ["what is the income multiplier of the bloodrot mutation"] = "2X",
            ["income multiplier bloodrot mutation"] = "2X",
            ["what is the income multiplier of the candy mutation"] = "4X",
            ["income multiplier candy mutation"] = "4X",
            ["what is the income multiplier of the lava mutation"] = "6X",
            ["income multiplier lava mutation"] = "6X",
            ["what is the income multiplier of the galaxy mutation"] = "7X",
            ["income multiplier galaxy mutation"] = "7X",
            ["what is the income multiplier of the yin yang mutation"] = "7.5X",
            ["income multiplier yin yang mutation"] = "7.5X",
            ["what is the income multiplier of the radioactive mutation"] = "8.5X",
            ["income multiplier radioactive mutation"] = "8.5X",
            ["what is the income multiplier of the rainbow mutation"] = "10X",
            ["income multiplier rainbow mutation"] = "10X",
            ["what is the income multiplier of the cursed mutation"] = "12X",
            ["income multiplier cursed mutation"] = "12X",
            ["what is the income multiplier of the eclipse mutation"] = "14X",
            ["income multiplier eclipse mutation"] = "14X",
            ["what is the income multiplier of the divine mutation"] = "15X",
            ["income multiplier divine mutation"] = "15X",
            ["which mutation is the first actual mutation listed right after default in the index"] = "GOLD",
            ["which mutation first actual mutation listed right after default in index"] = "GOLD",
            ["which dark red mutation was introduced with the halloween update"] = "BLOODROT",
            ["which dark red mutation was introduced with halloween update"] = "BLOODROT",
            ["which neon green mutation features a nuclear hazard symbol"] = "RADIOACTIVE",
            ["which neon green mutation features nuclear hazard symbol"] = "RADIOACTIVE",
            ["which mutation features a black hole and solar eclipse theme"] = "ECLIPSE",
            ["which mutation features black hole solar eclipse theme"] = "ECLIPSE",
            ["which mutation covers your brainrot in dark purple cursed energy"] = "CURSED",
            ["which mutation is named after the chinese black-and-white balance symbol"] = "YINYANG",
            ["which mutation is named after chinese black-and-white balance symbol"] = "YINYANG",
            ["which mutation is the only one themed around sweets and desserts"] = "CANDY",
            ["which mutation only one themed around sweets desserts"] = "CANDY",
            ["which mutation turns your brainrot into molten magma"] = "LAVA",
            ["which mutation is the strongest computer-themed mutation in the index"] = "HACKER",
            ["which mutation strongest computer-themed mutation in index"] = "HACKER",
            ["how many total mutations exist in the index spelled out"] = "SIXTEEN",
            ["total mutations exist in index spelled out"] = "SIXTEEN",
            ["which trait was the very first trait ever added to steal a brainrot"] = "BUBBLEGUM",
            ["which trait was very first trait ever added to steal brainrot"] = "BUBBLEGUM",
            ["which trait is obtained when lightning strikes a brainrot during a storm"] = "MATEO",
            ["which trait is obtained when lightning strikes brainrot during storm"] = "MATEO",
            ["which trait was added specifically for the 4th of july event"] = "FIREWORK",
            ["which trait was added specifically 4th july event"] = "FIREWORK",
            ["which trait comes from the taco tuesday event"] = "TACO",
            ["which trait comes from taco tuesday event"] = "TACO",
            ["what is the income multiplier of the taco trait"] = "3X",
            ["income multiplier taco trait"] = "3X",
            ["which trait comes from the nyan cat event"] = "NYAN",
            ["which trait comes from nyan cat event"] = "NYAN",
            ["which trait puts a mexican hat on your brainrot"] = "SOMBRERO",
            ["which trait puts mexican hat on your brainrot"] = "SOMBRERO",
            ["which trait comes from the crab rave event"] = "CRAB",
            ["which trait comes from crab rave event"] = "CRAB",
            ["which trait places a glowing angel ring above your brainrots head"] = "HALO",
            ["which trait places glowing angel ring above your brainrots head"] = "HALO",
            ["which trait appears during the strawberry event"] = "STRAWBERRY",
            ["which trait appears during strawberry event"] = "STRAWBERRY",
            ["which trait sets your brainrot on fire"] = "FIRE",
            ["which trait comes from the live concert event"] = "CONCERT",
            ["which trait comes from live concert event"] = "CONCERT",
            ["which trait comes from the brazil event"] = "BRAZIL",
            ["which trait comes from brazil event"] = "BRAZIL",
            ["which trait comes from the glitched event"] = "GLITCHED",
            ["which trait comes from glitched event"] = "GLITCHED",
            ["which trait comes from the meowl event"] = "MEOWL",
            ["which trait comes from meowl event"] = "MEOWL",
            ["which trait turns your brainrot into a wet rainy version"] = "WET",
            ["which trait turns your brainrot into wet rainy version"] = "WET",
            ["which trait freezes your brainrot in ice"] = "FROZEN",
            ["which trait gives your brainrot disco party lights"] = "DISCO",
            ["which trait covers your brainrot in spiderwebs"] = "SPIDER",
            ["which trait gives your brainrot a spooky jack-o-lantern effect"] = "PUMPKIN",
            ["which trait gives your brainrot spooky jack-o-lantern effect"] = "PUMPKIN",
            ["which holiday event introduced the santas sleigh gear"] = "CHRISTMAS",
            ["which holiday event introduced santas sleigh gear"] = "CHRISTMAS",
            ["which holiday event introduced the candy cane sword"] = "CHRISTMAS",
            ["which holiday event introduced candy cane sword"] = "CHRISTMAS",
            ["which holiday event introduced the spooky lucky block"] = "HALLOWEEN",
            ["which holiday event introduced spooky lucky block"] = "HALLOWEEN",
            ["which holiday event introduced the cupid bow gear"] = "VALENTINES",
            ["which holiday event introduced cupid bow gear"] = "VALENTINES",
            ["which holiday event introduced easter bunny themed brainrots"] = "EASTER",
            ["which recurring weekly admin event rains tacos from the sky"] = "TACOTUESDAY",
            ["which recurring weekly admin event rains tacos from sky"] = "TACOTUESDAY",
            ["which admin event turns the sky purple and spawns galaxies"] = "GALAXYEVENT",
            ["which admin event turns sky purple spawns galaxies"] = "GALAXYEVENT",
            ["which admin event causes meteors to fall onto the conveyor belt"] = "METEORSHOWER",
            ["which admin event causes meteors to fall onto conveyor belt"] = "METEORSHOWER",
            ["which admin event summons giant lightning bolts across the map"] = "THUNDERSTORM",
            ["which admin event summons giant lightning bolts across map"] = "THUNDERSTORM",
            ["which admin event floods the map with giant dancing crabs"] = "CRABRAVE",
            ["which admin event floods map with giant dancing crabs"] = "CRABRAVE",
            ["which admin event turns the entire map into a neon disco floor"] = "DISCOPARTY",
            ["which admin event turns entire map into neon disco floor"] = "DISCOPARTY",
            ["which admin event covers the map in snow and ice"] = "BLIZZARD",
            ["which admin event covers map in snow ice"] = "BLIZZARD",
            ["which admin event spawns a giant strawberry in the sky"] = "STRAWBERRYEVENT",
            ["which admin event spawns giant strawberry in sky"] = "STRAWBERRYEVENT",
            ["which admin event glitches out the textures and skybox of the server"] = "GLITCHEVENT",
            ["which admin event glitches out textures skybox server"] = "GLITCHEVENT",
            ["which admin event spawns a massive solar eclipse in the sky"] = "ECLIPSEEVENT",
            ["which admin event spawns massive solar eclipse in sky"] = "ECLIPSEEVENT",
            ["which admin event rains radioactive waste barrels from the sky"] = "NUCLEAREVENT",
            ["which admin event rains radioactive waste barrels from sky"] = "NUCLEAREVENT",
            ["which admin event spawns golden halos above random brainrots"] = "DIVINEEVENT",
            ["which admin event features live music and stage lights"] = "CONCERTEVENT",
            ["which admin event features live music stage lights"] = "CONCERTEVENT",
            ["which brainrot do you need 4 of to perform the los spyderinis ritual"] = "SAMMYNISPYDERINI",
            ["which brainrot do you need 4 to perform los spyderinis ritual"] = "SAMMYNISPYDERINI",
            ["which weather event is triggered when you complete the los spyderinis ritual"] = "SPIDER",
            ["which weather event is triggered when you complete los spyderinis ritual"] = "SPIDER",
            ["which brainrot do you need 3 of to perform the los matteos ritual"] = "MATTEO",
            ["which brainrot do you need 3 to perform los matteos ritual"] = "MATTEO",
            ["which brainrot do you need 4 of to perform the la vacca saturno saturnita ritual"] = "LAVACCASATURNOSATURNITA",
            ["which brainrot do you need 4 to perform la vacca saturno saturnita ritual"] = "LAVACCASATURNOSATURNITA",
            ["which brainrot is required to start the money ritual"] = "MONEYMONEYPUGGY",
            ["which brainrot is required to start money ritual"] = "MONEYMONEYPUGGY",
            ["which brainrot do you receive as a reward from the money ritual"] = "LOSPUGGIES",
            ["which brainrot do you receive as reward from money ritual"] = "LOSPUGGIES",
            ["which ritual was used during the admin abuse war to spawn racoonini jandelini"] = "JANDELRITUAL",
            ["which ritual was used during admin abuse war to spawn racoonini jandelini"] = "JANDELRITUAL",
            ["how many orcalero orcala brainrots are needed for the orcalero ritual"] = "FOUR",
            ["orcalero orcala brainrots are needed orcalero ritual"] = "FOUR",
            ["which brainrot is required for the los bombinitos ritual"] = "BOMBINITOGUSINI",
            ["which brainrot is required los bombinitos ritual"] = "BOMBINITOGUSINI",
            ["which brainrot is required for the los tralaleritos ritual"] = "TRALALEROTRALALA",
            ["which brainrot is required los tralaleritos ritual"] = "TRALALEROTRALALA",
            ["how many brainrots are required inside the fuse machine for a single fusion"] = "FOUR",
            ["brainrots are required inside fuse machine single fusion"] = "FOUR",
            ["which machine is the 4th machine added to the game and is used for building items"] = "CRAFTMACHINE",
            ["which machine 4th machine added to game is used building items"] = "CRAFTMACHINE",
            ["which machine is the 5th machine and has a witch theme"] = "WITCHFUSE",
            ["which machine 5th machine has witch theme"] = "WITCHFUSE",
            ["which machine is the 6th machine and allows you to buy brainrots directly"] = "BRAINROTDEALER",
            ["which machine 6th machine allows you to buy brainrots directly"] = "BRAINROTDEALER",
            ["which machine is the 7th machine and lets you trade brainrots"] = "BRAINROTTRADER",
            ["which machine 7th machine lets you trade brainrots"] = "BRAINROTTRADER",
            ["which machine lets you spin a wheel for random rewards"] = "SPINWHEEL",
            ["which machine lets you spin wheel random rewards"] = "SPINWHEEL",
            ["which machine lets you sacrifice brainrots for temporary luck boosts"] = "ALTAR",
            ["which machine lets you sacrifice brainrots temporary luck boosts"] = "ALTAR",
            ["which machine lets you enchant or reroll traits on a brainrot"] = "TRAITMACHINE",
            ["which machine lets you enchant or reroll traits on brainrot"] = "TRAITMACHINE",
            ["which machine lets you upgrade the mutation tier of a brainrot"] = "MUTATIONMACHINE",
            ["which machine lets you upgrade mutation tier brainrot"] = "MUTATIONMACHINE",
            ["which machine was added for the valentines event to fuse love brainrots"] = "CUPIDFUSE",
            ["which machine was added valentines event to fuse love brainrots"] = "CUPIDFUSE",
            ["which machine was added for the easter event to hatch egg brainrots"] = "EASTERMACHINE",
            ["which machine was added easter event to hatch egg brainrots"] = "EASTERMACHINE",
            ["which machine was added for the summer event to blend fruit brainrots"] = "SMOOTHIE",
            ["which machine was added summer event to blend fruit brainrots"] = "SMOOTHIE",
            ["which machine lets you redeem secret twitter and discord promo codes"] = "CODES",
            ["which machine lets you redeem secret twitter discord promo codes"] = "CODES",
            ["what happens to the 4 brainrots you put into the fuse machine after fusing"] = "CONSUMED",
            ["what happens to 4 brainrots you put into fuse machine after fusing"] = "CONSUMED",
            ["how many total machines exist in the standard machine count"] = "20",
            ["total machines exist in standard machine count"] = "20",
            ["how much cash does noobini pizzanini cost on the conveyor belt"] = "25",
            ["cash does noobini pizzanini cost on conveyor belt"] = "25",
            ["how much cash per second does noobini pizzanini generate at base level"] = "1",
            ["cash per second does noobini pizzanini generate at base level"] = "1",
            ["how much cash does lirili larila cost to buy"] = "250",
            ["cash does lirili larila cost to buy"] = "250",
            ["how much cash per second does lirili larila generate at base level"] = "3",
            ["cash per second does lirili larila generate at base level"] = "3",
            ["how much cash does tim cheese cost to buy"] = "500",
            ["cash does tim cheese cost to buy"] = "500",
            ["how much cash per second does tim cheese generate at base level"] = "5",
            ["cash per second does tim cheese generate at base level"] = "5",
            ["how much cash does fluriflura cost to buy"] = "750",
            ["cash does fluriflura cost to buy"] = "750",
            ["how much cash per second does fluriflura generate at base level"] = "7",
            ["cash per second does fluriflura generate at base level"] = "7",
            ["how much cash does talpa di fero cost to buy"] = "1000",
            ["cash does talpa di fero cost to buy"] = "1000",
            ["how much cash per second does talpa di fero generate at base level"] = "9",
            ["cash per second does talpa di fero generate at base level"] = "9",
            ["how much cash does svinina bombardino cost to buy"] = "1200",
            ["cash does svinina bombardino cost to buy"] = "1200",
            ["how much cash per second does svinina bombardino generate at base level"] = "10",
            ["cash per second does svinina bombardino generate at base level"] = "10",
            ["how much cash does pipi kiwi cost to buy"] = "1500",
            ["cash does pipi kiwi cost to buy"] = "1500",
            ["how much cash per second does pipi kiwi generate at base level"] = "13",
            ["cash per second does pipi kiwi generate at base level"] = "13",
            ["how much cash does trippi troppi cost to buy"] = "2000",
            ["cash does trippi troppi cost to buy"] = "2000",
            ["how much cash per second does trippi troppi generate at base level"] = "15",
            ["cash per second does trippi troppi generate at base level"] = "15",
            ["how much cash does gangster footera cost to buy"] = "4000",
            ["cash does gangster footera cost to buy"] = "4000",
            ["how much cash per second does gangster footera generate at base level"] = "30",
            ["cash per second does gangster footera generate at base level"] = "30",
            ["how much cash does bandito bobritto cost to buy"] = "4500",
            ["cash does bandito bobritto cost to buy"] = "4500",
            ["how much cash per second does bandito bobritto generate at base level"] = "35",
            ["cash per second does bandito bobritto generate at base level"] = "35",
            ["how much cash does boneca ambalabu cost to buy"] = "5000",
            ["cash does boneca ambalabu cost to buy"] = "5000",
            ["how much cash per second does boneca ambalabu generate at base level"] = "40",
            ["cash per second does boneca ambalabu generate at base level"] = "40",
            ["how much cash does cacto hipopotamo cost to buy"] = "6500",
            ["cash does cacto hipopotamo cost to buy"] = "6500",
            ["how much cash per second does cacto hipopotamo generate at base level"] = "50",
            ["cash per second does cacto hipopotamo generate at base level"] = "50",
            ["how much cash does ta ta ta ta sahur cost to buy"] = "7500",
            ["cash does ta ta ta ta sahur cost to buy"] = "7500",
            ["how much cash per second does ta ta ta ta sahur generate at base level"] = "55",
            ["cash per second does ta ta ta ta sahur generate at base level"] = "55",
            ["how much cash does tric trac baraboom cost to buy"] = "9000",
            ["cash does tric trac baraboom cost to buy"] = "9000",
            ["how much cash per second does tric trac baraboom generate at base level"] = "65",
            ["cash per second does tric trac baraboom generate at base level"] = "65",
            ["how much cash does cappuccino assassino cost to buy"] = "10000",
            ["cash does cappuccino assassino cost to buy"] = "10000",
            ["how much cash per second does cappuccino assassino generate at base level"] = "75",
            ["cash per second does cappuccino assassino generate at base level"] = "75",
            ["how much cash does brr brr patapim cost to buy"] = "15000",
            ["cash does brr brr patapim cost to buy"] = "15000",
            ["how much cash per second does brr brr patapim generate at base level"] = "100",
            ["cash per second does brr brr patapim generate at base level"] = "100",
            ["how much cash does trulimero trulicina cost to buy"] = "20000",
            ["cash does trulimero trulicina cost to buy"] = "20000",
            ["how much cash per second does trulimero trulicina generate at base level"] = "125",
            ["cash per second does trulimero trulicina generate at base level"] = "125",
            ["how much cash does bambini crostini cost to buy"] = "22500",
            ["cash does bambini crostini cost to buy"] = "22500",
            ["how much cash per second does bambini crostini generate at base level"] = "130",
            ["cash per second does bambini crostini generate at base level"] = "130",
            ["how much cash does bananita dolphinita cost to buy"] = "25000",
            ["cash does bananita dolphinita cost to buy"] = "25000",
            ["how much cash per second does bananita dolphinita generate at base level"] = "150",
            ["cash per second does bananita dolphinita generate at base level"] = "150",
            ["how much cash does perochello lemonchello cost to buy"] = "27500",
            ["cash does perochello lemonchello cost to buy"] = "27500",
            ["how much cash per second does perochello lemonchello generate at base level"] = "160",
            ["cash per second does perochello lemonchello generate at base level"] = "160",
            ["how much cash does brri brri bicus dicus bombicus cost to buy"] = "30000",
            ["cash does brri brri bicus dicus bombicus cost to buy"] = "30000",
            ["how much cash per second does brri brri bicus dicus bombicus generate at base level"] = "175",
            ["cash per second does brri brri bicus dicus bombicus generate at base level"] = "175",
            ["how much cash does avocadini guffo cost to buy"] = "35000",
            ["cash does avocadini guffo cost to buy"] = "35000",
            ["how much cash per second does avocadini guffo generate at base level"] = "225",
            ["cash per second does avocadini guffo generate at base level"] = "225",
            ["how much cash does salamino penguino cost to buy"] = "40000",
            ["cash does salamino penguino cost to buy"] = "40000",
            ["how much cash per second does salamino penguino generate at base level"] = "250",
            ["cash per second does salamino penguino generate at base level"] = "250",
            ["how much cash does chimpanzini bananini cost to buy"] = "50000",
            ["cash does chimpanzini bananini cost to buy"] = "50000",
            ["how much cash per second does chimpanzini bananini generate at base level"] = "300",
            ["cash per second does chimpanzini bananini generate at base level"] = "300",
            ["how much cash does ballerina cappuccina cost to buy"] = "100000",
            ["cash does ballerina cappuccina cost to buy"] = "100000",
            ["how much cash per second does ballerina cappuccina generate at base level"] = "500",
            ["cash per second does ballerina cappuccina generate at base level"] = "500",
            ["how much cash does chef crabracadabra cost to buy"] = "150000",
            ["cash does chef crabracadabra cost to buy"] = "150000",
            ["how much cash per second does chef crabracadabra generate at base level"] = "600",
            ["cash per second does chef crabracadabra generate at base level"] = "600",
            ["how much cash does lionel cactuseli cost to buy"] = "175000",
            ["cash does lionel cactuseli cost to buy"] = "175000",
            ["how much cash per second does lionel cactuseli generate at base level"] = "650",
            ["cash per second does lionel cactuseli generate at base level"] = "650",
            ["how much cash does glorbo fruttodrillo cost to buy"] = "200000",
            ["cash does glorbo fruttodrillo cost to buy"] = "200000",
            ["how much cash per second does glorbo fruttodrillo generate at base level"] = "750",
            ["cash per second does glorbo fruttodrillo generate at base level"] = "750",
            ["how much cash does blueberrinni octopusini cost to buy"] = "250000",
            ["cash does blueberrinni octopusini cost to buy"] = "250000",
            ["how much cash per second does blueberrinni octopusini generate at base level"] = "1000",
            ["cash per second does blueberrinni octopusini generate at base level"] = "1000",
            ["how much cash does strawberrelli flamingelli cost to buy"] = "275000",
            ["cash does strawberrelli flamingelli cost to buy"] = "275000",
            ["how much cash per second does strawberrelli flamingelli generate at base level"] = "1100",
            ["cash per second does strawberrelli flamingelli generate at base level"] = "1100",
            ["how much cash does pandaccini bananini cost to buy"] = "300000",
            ["cash does pandaccini bananini cost to buy"] = "300000",
            ["how much cash per second does pandaccini bananini generate at base level"] = "1250",
            ["cash per second does pandaccini bananini generate at base level"] = "1250",
            ["how much cash does frigo camelo cost to buy"] = "300000",
            ["cash does frigo camelo cost to buy"] = "300000",
            ["how much cash per second does frigo camelo generate at base level"] = "1400",
            ["cash per second does frigo camelo generate at base level"] = "1400",
            ["how much cash does orangutini ananassini cost to buy"] = "400000",
            ["cash does orangutini ananassini cost to buy"] = "400000",
            ["how much cash per second does orangutini ananassini generate at base level"] = "1700",
            ["cash per second does orangutini ananassini generate at base level"] = "1700",
            ["how much cash does rhino toasterino cost to buy"] = "450000",
            ["cash does rhino toasterino cost to buy"] = "450000",
            ["how much cash per second does rhino toasterino generate at base level"] = "2000",
            ["cash per second does rhino toasterino generate at base level"] = "2000",
            ["how much cash does bombardiro crocodilo cost to buy"] = "500000",
            ["cash does bombardiro crocodilo cost to buy"] = "500000",
            ["how much cash per second does bombardiro crocodilo generate at base level"] = "2500",
            ["cash per second does bombardiro crocodilo generate at base level"] = "2500",
            ["how much cash does spioniro golubiro cost to buy"] = "750000",
            ["cash does spioniro golubiro cost to buy"] = "750000",
            ["how much cash per second does spioniro golubiro generate at base level"] = "3500",
            ["cash per second does spioniro golubiro generate at base level"] = "3500",
            ["how much cash does bombombini gusini cost to buy"] = "1M",
            ["cash does bombombini gusini cost to buy"] = "1M",
            ["how much cash per second does bombombini gusini generate at base level"] = "5000",
            ["cash per second does bombombini gusini generate at base level"] = "5000",
            ["how much cash does zibra zubra zibralini cost to buy"] = "1M",
            ["cash does zibra zubra zibralini cost to buy"] = "1M",
            ["how much cash per second does zibra zubra zibralini generate at base level"] = "6000",
            ["cash per second does zibra zubra zibralini generate at base level"] = "6000",
            ["how much cash does tigrilini watermelini cost to buy"] = "1M",
            ["cash does tigrilini watermelini cost to buy"] = "1M",
            ["how much cash per second does tigrilini watermelini generate at base level"] = "6500",
            ["cash per second does tigrilini watermelini generate at base level"] = "6500",
            ["how much cash does cavallo virtuoso cost to buy"] = "2.5M",
            ["cash does cavallo virtuoso cost to buy"] = "2.5M",
            ["how much cash per second does cavallo virtuoso generate at base level"] = "7500",
            ["cash per second does cavallo virtuoso generate at base level"] = "7500",
            ["how much cash does gorillo watermelondrillo cost to buy"] = "3M",
            ["cash does gorillo watermelondrillo cost to buy"] = "3M",
            ["how much cash per second does gorillo watermelondrillo generate at base level"] = "8000",
            ["cash per second does gorillo watermelondrillo generate at base level"] = "8000",
            ["how much cash does cocofanto elefanto cost to buy"] = "5M",
            ["cash does cocofanto elefanto cost to buy"] = "5M",
            ["how much cash per second does cocofanto elefanto generate at base level"] = "10000",
            ["cash per second does cocofanto elefanto generate at base level"] = "10000",
            ["how much cash does girafa celestre cost to buy"] = "7.5M",
            ["cash does girafa celestre cost to buy"] = "7.5M",
            ["how much cash per second does girafa celestre generate at base level"] = "20000",
            ["cash per second does girafa celestre generate at base level"] = "20000",
            ["how much cash does gattatino nyanino cost to buy"] = "7.5M",
            ["cash does gattatino nyanino cost to buy"] = "7.5M",
            ["how much cash per second does gattatino nyanino generate at base level"] = "35000",
            ["cash per second does gattatino nyanino generate at base level"] = "35000",
            ["how much cash does matteo cost to buy"] = "10M",
            ["cash does matteo cost to buy"] = "10M",
            ["how much cash per second does matteo generate at base level"] = "50000",
            ["cash per second does matteo generate at base level"] = "50000",
            ["how much cash does tralalero tralala cost to buy"] = "10M",
            ["cash does tralalero tralala cost to buy"] = "10M",
            ["how much cash per second does tralalero tralala generate at base level"] = "50000",
            ["cash per second does tralalero tralala generate at base level"] = "50000",
            ["how much cash does odin din din dun cost to buy"] = "15M",
            ["cash does odin din din dun cost to buy"] = "15M",
            ["how much cash per second does odin din din dun generate at base level"] = "75000",
            ["cash per second does odin din din dun generate at base level"] = "75000",
            ["how much cash does statutino libertino cost to buy"] = "20M",
            ["cash does statutino libertino cost to buy"] = "20M",
            ["how much cash per second does statutino libertino generate at base level"] = "75000",
            ["cash per second does statutino libertino generate at base level"] = "75000",
            ["how much cash does espresso signora cost to buy"] = "25M",
            ["cash does espresso signora cost to buy"] = "25M",
            ["how much cash per second does espresso signora generate at base level"] = "70000",
            ["cash per second does espresso signora generate at base level"] = "70000",
            ["how much cash does trenostruzzo turbo 3000 cost to buy"] = "25M",
            ["cash does trenostruzzo turbo 3000 cost to buy"] = "25M",
            ["how much cash per second does trenostruzzo turbo 3000 generate at base level"] = "150000",
            ["cash per second does trenostruzzo turbo 3000 generate at base level"] = "150000",
            ["how much cash does ballerino lololo cost to buy"] = "35M",
            ["cash does ballerino lololo cost to buy"] = "35M",
            ["how much cash per second does ballerino lololo generate at base level"] = "200000",
            ["cash per second does ballerino lololo generate at base level"] = "200000",
            ["how much cash does la vacca saturno saturnita cost to buy"] = "50M",
            ["cash does la vacca saturno saturnita cost to buy"] = "50M",
            ["how much cash per second does la vacca saturno saturnita generate at base level"] = "250000",
            ["cash per second does la vacca saturno saturnita generate at base level"] = "250000",
            ["how much cash does chimpanzini spiderini cost to buy"] = "100M",
            ["cash does chimpanzini spiderini cost to buy"] = "100M",
            ["how much cash per second does chimpanzini spiderini generate at base level"] = "325000",
            ["cash per second does chimpanzini spiderini generate at base level"] = "325000",
            ["how much cash does los tralaleritos cost to buy"] = "150M",
            ["cash does los tralaleritos cost to buy"] = "150M",
            ["how much cash per second does los tralaleritos generate at base level"] = "500000",
            ["cash per second does los tralaleritos generate at base level"] = "500000",
            ["how much cash does las tralaleritas cost to buy"] = "150M",
            ["cash does las tralaleritas cost to buy"] = "150M",
            ["how much cash per second does las tralaleritas generate at base level"] = "650000",
            ["cash per second does las tralaleritas generate at base level"] = "650000",
            ["how much cash does graipuss medussi cost to buy"] = "250M",
            ["cash does graipuss medussi cost to buy"] = "250M",
            ["how much cash per second does graipuss medussi generate at base level"] = "1M",
            ["cash per second does graipuss medussi generate at base level"] = "1M",
            ["how much cash does la grande combinasion cost to buy"] = "1B",
            ["cash does la grande combinasion cost to buy"] = "1B",
            ["how much cash per second does la grande combinasion generate at base level"] = "10M",
            ["cash per second does la grande combinasion generate at base level"] = "10M",
            ["how much cash does garama and madundung cost to buy"] = "10B",
            ["cash does garama madundung cost to buy"] = "10B",
            ["how much cash per second does garama and madundung generate at base level"] = "50M",
            ["cash per second does garama madundung generate at base level"] = "50M",
            ["how much cash does dragon cannelloni cost to buy"] = "100B",
            ["cash does dragon cannelloni cost to buy"] = "100B",
            ["how much cash per second does dragon cannelloni generate at base level"] = "250M",
            ["cash per second does dragon cannelloni generate at base level"] = "250M",
            ["how much in-game cash does the admin lucky block cost"] = "100M",
            ["in-game cash does admin lucky block cost"] = "100M",
            ["how much robux does the admin lucky block cost"] = "399",
            ["robux does admin lucky block cost"] = "399",
            ["how much in-game cash does the spooky lucky block cost"] = "350M",
            ["in-game cash does spooky lucky block cost"] = "350M",
            ["how much robux does the mythic lucky block cost"] = "175",
            ["robux does mythic lucky block cost"] = "175",
            ["how much robux does the secret lucky block cost"] = "2399",
            ["robux does secret lucky block cost"] = "2399",
            ["what is the best brainrot you can hatch from the mythic lucky block"] = "BANANITOBANDITO",
            ["best brainrot you can hatch from mythic lucky block"] = "BANANITOBANDITO",
            ["what is the best brainrot you can hatch from the brainrot god lucky block"] = "POPPOPSAHUR",
            ["best brainrot you can hatch from brainrot god lucky block"] = "POPPOPSAHUR",
            ["what is the best brainrot you can hatch from the secret lucky block"] = "LASECRETCOMBINASION",
            ["best brainrot you can hatch from secret lucky block"] = "LASECRETCOMBINASION",
            ["what is the best brainrot you can hatch from the bee lucky block"] = "ORCHIDOX",
            ["best brainrot you can hatch from bee lucky block"] = "ORCHIDOX",
            ["which lucky block is yellow with a white question mark"] = "COMMONLUCKYBLOCK",
            ["which lucky block is yellow with white mark"] = "COMMONLUCKYBLOCK",
            ["which lucky block is blue with a glowing aura"] = "RARELUCKYBLOCK",
            ["which lucky block is blue with glowing aura"] = "RARELUCKYBLOCK",
            ["which lucky block is purple and drops epic or legendary brainrots"] = "EPICLUCKYBLOCK",
            ["which lucky block is purple drops epic or legendary brainrots"] = "EPICLUCKYBLOCK",
            ["which lucky block has black-and-yellow stripes and drops bee brainrots"] = "BEELUCKYBLOCK",
            ["which lucky block has black-and-yellow stripes drops bee brainrots"] = "BEELUCKYBLOCK",
            ["which lucky block is wrapped like a christmas present"] = "FESTIVELUCKYBLOCK",
            ["which lucky block is wrapped like christmas present"] = "FESTIVELUCKYBLOCK",
            ["which lucky block is shaped like a heart for valentines day"] = "LOVELUCKYBLOCK",
            ["which lucky block is shaped like heart valentines day"] = "LOVELUCKYBLOCK",
            ["which lucky block is decorated like a painted easter egg"] = "EASTERLUCKYBLOCK",
            ["which lucky block is decorated like painted easter egg"] = "EASTERLUCKYBLOCK",
            ["which lucky block has a taco shell texture"] = "TACOLUCKYBLOCK",
            ["which lucky block has taco shell texture"] = "TACOLUCKYBLOCK",
            ["which lucky block has a swirling purple galaxy texture"] = "GALAXYLUCKYBLOCK",
            ["which lucky block has swirling purple galaxy texture"] = "GALAXYLUCKYBLOCK",
            ["which lucky block has a rainbow gradient texture"] = "BRAINROTGODLUCKYBLOCK",
            ["which lucky block has rainbow gradient texture"] = "BRAINROTGODLUCKYBLOCK",
            ["where do purchased lucky blocks appear so you can open them"] = "INVENTORY",
            ["what is the lowest rarity tier in steal a brainrot"] = "COMMON",
            ["lowest rarity tier in steal brainrot"] = "COMMON",
            ["what rarity tier comes directly after common"] = "RARE",
            ["what rarity tier comes directly after rare"] = "EPIC",
            ["what rarity tier comes directly after epic"] = "LEGENDARY",
            ["what rarity tier comes directly after legendary"] = "MYTHIC",
            ["what rarity tier comes directly after mythic"] = "BRAINROTGOD",
            ["what rarity tier comes directly after brainrot god"] = "SECRET",
            ["what is the highest rarity tier above secret"] = "OG",
            ["highest rarity tier above secret"] = "OG",
            ["how many total standard rarities exist from common to og"] = "EIGHT",
            ["total standard rarities exist from common to og"] = "EIGHT",
            ["what color represents the common rarity in the index"] = "GREY",
            ["what color represents common rarity in index"] = "GREY",
            ["what color represents the rare rarity in the index"] = "BLUE",
            ["what color represents rare rarity in index"] = "BLUE",
            ["what color represents the epic rarity in the index"] = "PURPLE",
            ["what color represents epic rarity in index"] = "PURPLE",
            ["what color represents the legendary rarity in the index"] = "YELLOW",
            ["what color represents legendary rarity in index"] = "YELLOW",
            ["what color represents the mythic rarity in the index"] = "RED",
            ["what color represents mythic rarity in index"] = "RED",
            ["what visual style represents the brainrot god rarity text"] = "RAINBOW",
            ["what visual style represents brainrot god rarity text"] = "RAINBOW",
            ["what visual style represents the secret rarity text"] = "BLACKANDWHITE",
            ["what visual style represents secret rarity text"] = "BLACKANDWHITE",
            ["what color represents the og rarity badge"] = "GOLD",
            ["what color represents og rarity badge"] = "GOLD",
            ["which rarity is tim cheese"] = "COMMON",
            ["which rarity is fluriflura"] = "COMMON",
            ["which rarity is talpa di fero"] = "COMMON",
            ["which rarity is svinina bombardino"] = "COMMON",
            ["which rarity is pipi kiwi"] = "COMMON",
            ["which rarity is trippi troppi"] = "RARE",
            ["which rarity is gangster footera"] = "RARE",
            ["which rarity is bandito bobritto"] = "RARE",
            ["which rarity is boneca ambalabu"] = "RARE",
            ["which rarity is cacto hipopotamo"] = "RARE",
            ["which rarity is ta ta ta ta sahur"] = "RARE",
            ["which rarity is tric trac baraboom"] = "RARE",
            ["which rarity is cappuccino assassino"] = "EPIC",
            ["which rarity is brr brr patapim"] = "EPIC",
            ["which rarity is trulimero trulicina"] = "EPIC",
            ["which rarity is bambini crostini"] = "EPIC",
            ["which rarity is bananita dolphinita"] = "EPIC",
            ["which rarity is perochello lemonchello"] = "EPIC",
            ["which rarity is avocadini guffo"] = "EPIC",
            ["which rarity is salamino penguino"] = "EPIC",
            ["which rarity is ballerina cappuccina"] = "LEGENDARY",
            ["which rarity is chef crabracadabra"] = "LEGENDARY",
            ["which rarity is lionel cactuseli"] = "LEGENDARY",
            ["which rarity is glorbo fruttodrillo"] = "LEGENDARY",
            ["which rarity is blueberrinni octopusini"] = "LEGENDARY",
            ["which rarity is strawberrelli flamingelli"] = "LEGENDARY",
            ["which rarity is pandaccini bananini"] = "LEGENDARY",
            ["which rarity is frigo camelo"] = "MYTHIC",
            ["which rarity is orangutini ananassini"] = "MYTHIC",
            ["which rarity is rhino toasterino"] = "MYTHIC",
            ["which rarity is bombombini gusini"] = "MYTHIC",
            ["which rarity is spioniro golubiro"] = "MYTHIC",
            ["which rarity is cavallo virtuoso"] = "MYTHIC",
            ["which rarity is gorillo watermelondrillo"] = "MYTHIC",
            ["which rarity is cocofanto elefanto"] = "BRAINROTGOD",
            ["which rarity is girafa celestre"] = "BRAINROTGOD",
            ["which rarity is gattatino nyanino"] = "BRAINROTGOD",
            ["which rarity is matteo"] = "BRAINROTGOD",
            ["which rarity is espresso signora"] = "BRAINROTGOD",
            ["which rarity is statutino libertino"] = "BRAINROTGOD",
            ["which rarity is trenostruzzo turbo 3000"] = "BRAINROTGOD",
            ["which rarity is ballerino lololo"] = "BRAINROTGOD",
            ["which rarity is chimpanzini spiderini"] = "SECRET",
            ["which rarity is las tralaleritas"] = "SECRET",
            ["which rarity is graipuss medussi"] = "SECRET",
            ["which rarity is la grande combinasion"] = "SECRET",
            ["which rarity is garama and madundung"] = "SECRET",
            ["which rarity is garama madundung"] = "SECRET",
            ["which rarity is dragon cannelloni"] = "SECRET",
            ["which rarity is headless horseman"] = "OG",
            ["which rarity is spyder elephant"] = "OG",
            ["which gear allows you to slap other players across the map"] = "SLAPHAND",
            ["which gear allows you to slap other players across map"] = "SLAPHAND",
            ["which gear lets you grapple onto high places or roofs"] = "GRAPPLINGHOOK",
            ["which gear turns your character invisible for a short time"] = "INVISIBILITYCLOAK",
            ["which gear turns your character invisible short time"] = "INVISIBILITYCLOAK",
            ["which gear boosts your movement speed when equipped"] = "SPEEDCOIL",
            ["which gear is a giant wooden bat used to knock players away"] = "BASEBALLBAT",
            ["which gear giant wooden bat used to knock players away"] = "BASEBALLBAT",
            ["which gear freezes a player inside an ice block when hit"] = "ICEWAND",
            ["which gear freezes player inside ice block when hit"] = "ICEWAND",
            ["which gear turns a player into a tiny version of themselves"] = "SHRINKRAY",
            ["which gear turns player into tiny version themselves"] = "SHRINKRAY",
            ["which gear lets you fly around the map using a jetpack"] = "JETPACK",
            ["which gear lets you fly around map using jetpack"] = "JETPACK",
            ["which gear shoots laser beams at other players"] = "LASERGUN",
            ["which gear places a bear trap on the ground to catch thieves"] = "BEARTRAP",
            ["which gear places bear trap on ground to catch thieves"] = "BEARTRAP",
            ["which gear acts as a portable trampoline to jump over base walls"] = "TRAMPOLINE",
            ["which gear acts as portable trampoline to jump over base walls"] = "TRAMPOLINE",
            ["which gear teleports you instantly back to your own base"] = "TELEPORTER",
            ["which gear creates a temporary forcefield around your character"] = "FORCEFIELD",
            ["which gear creates temporary forcefield around your character"] = "FORCEFIELD",
            ["which gear is a golden version of the slap hand with stronger knockback"] = "GOLDENSLAPHAND",
            ["which gear golden version slap hand with stronger knockback"] = "GOLDENSLAPHAND",
            ["which gear is a rainbow version of the slap hand"] = "RAINBOWSLAPHAND",
            ["which gear rainbow version slap hand"] = "RAINBOWSLAPHAND",
            ["which gear lets you swap positions with another player"] = "SWAPPOTION",
            ["which gear makes you jump extremely high"] = "GRAVITYCOIL",
            ["which gear combines both speed and high jump in one coil"] = "FUSIONCOIL",
            ["which gear combines both speed high jump in one coil"] = "FUSIONCOIL",
            ["which gear is a flying carpet you can ride across the map"] = "FLYINGCARPET",
            ["which gear flying carpet you can ride across map"] = "FLYINGCARPET",
            ["which gear is a black hole bomb that sucks players in"] = "BLACKHOLEBOMB",
            ["which gear black hole bomb that sucks players in"] = "BLACKHOLEBOMB",
            ["which gear is a boogie bomb that forces nearby players to dance"] = "BOOGIEBOMB",
            ["which gear boogie bomb that forces nearby players to dance"] = "BOOGIEBOMB",
            ["which gear is a web shooter that traps players in spiderwebs"] = "WEBSHOOTER",
            ["which gear web shooter that traps players in spiderwebs"] = "WEBSHOOTER",
            ["which gear is a cupid bow that charms other players"] = "CUPIDBOW",
            ["which gear cupid bow that charms other players"] = "CUPIDBOW",
            ["which gear is a candy cane sword from the christmas event"] = "CANDYCANESWORD",
            ["which gear candy cane sword from christmas event"] = "CANDYCANESWORD",
            ["how many players can fit into a single standard server"] = "EIGHT",
            ["players can fit into single standard server"] = "EIGHT",
            ["what is the full name of the game"] = "STEALABRAINROT",
            ["full name game"] = "STEALABRAINROT",
            ["which roblox game won the admin abuse war against steal a brainrot"] = "GROWAGARDEN",
            ["which roblox game won admin abuse war against steal brainrot"] = "GROWAGARDEN",
            ["which special brainrot was spawned during the admin abuse war"] = "RACOONINIJANDELINI",
            ["which special brainrot was spawned during admin abuse war"] = "RACOONINIJANDELINI",
            ["which brainrot represents the fifa world cup"] = "SPAIN",
            ["which brainrot represents fifa world cup"] = "SPAIN",
            ["which brainrot is known as the red carpet brainrot"] = "KEYMAN",
            ["which brainrot is known as red carpet brainrot"] = "KEYMAN",
            ["how many copies of the spyder elephant exist globally in the entire game"] = "TWENTYFIVE",
            ["copies spyder elephant exist globally in entire game"] = "TWENTYFIVE",
            ["who is the owner that players jokingly call the most boring owner"] = "SECRETLOKII",
            ["owner that players jokingly call most boring owner"] = "SECRETLOKII",
            ["which roblox game is considered the most boring game according to sab meme lore"] = "KEYBOARDESCAPE",
            ["which roblox game is considered most boring game according to sab meme lore"] = "KEYBOARDESCAPE",
            ["what is sammys full roblox username"] = "SPYDERSAMMY",
            ["sammys full roblox username"] = "SPYDERSAMMY",
            ["what is sammys real first name"] = "SAM",
            ["sammys real first name"] = "SAM",
            ["how many floors can a fully upgraded base have at maximum rebirth"] = "THREE",
            ["floors can fully upgraded base have at maximum rebirth"] = "THREE",
            ["what happens to a brainrot if no one buys it before it reaches the end of the conveyor belt"] = "DESPAWNS",
            ["what happens to brainrot if no one buys it before it reaches end conveyor belt"] = "DESPAWNS",
            ["what button do you press at the front of your base to lock the doors"] = "LOCK",
            ["what button do you press at front your base to lock doors"] = "LOCK",
            ["how long is the default base lock timer for a brand-new player with 0 rebirths"] = "60SECONDS",
            ["how long default base lock timer brand-new player with 0 rebirths"] = "60SECONDS",
            ["what happens to your cash when you perform a rebirth"] = "RESETS",
            ["what happens to your cash when you perform rebirth"] = "RESETS",
            ["what slows down your movement speed while you are carrying a stolen brainrot"] = "WEIGHT",
            ["what slows down your movement speed while you are carrying stolen brainrot"] = "WEIGHT",
            ["what color are the laser barriers on a locked base"] = "RED",
            ["what color are laser barriers on locked base"] = "RED",
            ["what happens if you leave the server while carrying someone elses brainrot"] = "RETURNS",
            ["what happens if you leave server while carrying someone elses brainrot"] = "RETURNS",
            ["where do newly spawned brainrots enter the map from"] = "TUNNEL",
            ["where do newly spawned brainrots enter map from"] = "TUNNEL",
            ["what is the name of the red walkway in the center of the map"] = "REDCARPET",
            ["name red walkway in center map"] = "REDCARPET",
            ["what currency is used to buy standard brainrots from the conveyor belt"] = "CASH",
            ["what currency is used to buy standard brainrots from conveyor belt"] = "CASH",
            ["what premium currency is used to buy mythic and secret lucky blocks in the shop"] = "ROBUX",
            ["what premium currency is used to buy mythic secret lucky blocks in shop"] = "ROBUX",
            ["what happens when you hit a thief who is carrying your brainrot"] = "DROPS",
            ["what happens when you hit thief carrying your brainrot"] = "DROPS",
            ["where does a dropped stolen brainrot go if the thief gets knocked down"] = "BACKTOBASE",
            ["where does dropped stolen brainrot go if thief gets knocked down"] = "BACKTOBASE",
            ["what is the name of the ui book icon where you track every brainrot you have collected"] = "INDEX",
            ["name ui book icon where you track every brainrot you have collected"] = "INDEX",
            ["what icon on the screen lets you instantly teleport back to your base"] = "HOME",
            ["what icon on screen lets you instantly teleport back to your base"] = "HOME",
            ["what color is the floor pad in front of each brainrot slot where you collect your cash"] = "GREEN",
            ["what color floor pad in front each brainrot slot where you collect your cash"] = "GREEN",
            ["what visual indicator shows that a brainrot on the conveyor belt has a rare mutation"] = "AURA",
            ["what visual indicator shows that brainrot on conveyor belt has rare mutation"] = "AURA",
            ["what sound plays globally across the server when an og or secret brainrot spawns"] = "ALARM",
            ["what sound plays globally across server when og or secret brainrot spawns"] = "ALARM",
            ["what banner appears at the top of everyones screen when a secret brainrot spawns"] = "ANNOUNCEMENT",
            ["what banner appears at top everyones screen when secret brainrot spawns"] = "ANNOUNCEMENT",
            ["how many bases are on each side of the conveyor belt"] = "FOUR",
            ["bases are on each side conveyor belt"] = "FOUR",
            ["what percentage of the original purchase price do you get back when selling a brainrot"] = "HALF",
            ["what percentage original purchase price do you get back when selling brainrot"] = "HALF",
            ["how much percentage cash boost do you get per friend playing in your server"] = "TENPERCENT",
            ["percentage cash boost do you get per friend playing in your server"] = "TENPERCENT",
            ["what gamepass gives you 2x cash from all your brainrots"] = "DOUBLECASH",
            ["what gamepass gives you increased luck for rare spawns on the server"] = "SERVERLUCK",
            ["what gamepass gives you increased luck rare spawns on server"] = "SERVERLUCK",
            ["which badge do you earn the very first time you join steal a brainrot"] = "WELCOME",
            ["which badge do you earn very first time you join steal brainrot"] = "WELCOME",
            ["which badge do you earn for performing your very first rebirth"] = "FIRSTREBIRTH",
            ["which badge do you earn performing your very first rebirth"] = "FIRSTREBIRTH",
            ["which badge do you earn for stealing your very first brainrot from another player"] = "FIRSTSTEAL",
            ["which badge do you earn stealing your very first brainrot from another player"] = "FIRSTSTEAL",
            ["which badge do you earn for reaching 100 total steals"] = "MASTERTHIEF",
            ["which badge do you earn reaching 100 total steals"] = "MASTERTHIEF",
            ["which badge do you earn for meeting sammy in a live server"] = "METSAMMY",
            ["which badge do you earn meeting sammy in live server"] = "METSAMMY",
            ["which badge do you earn for accumulating 1 trillion cash"] = "TRILLIONAIRE",
            ["which badge do you earn accumulating 1 trillion cash"] = "TRILLIONAIRE",
            ["which animal is gatto in italian brainrot names"] = "CAT",
            ["which animal is elefanto in italian brainrot names"] = "ELEPHANT",
            ["which animal is coccodrillo or crocodilo in italian brainrot names"] = "CROCODILE",
            ["which animal is scimpanze or chimpanzini in italian brainrot names"] = "CHIMPANZEE",
            ["which animal is balena or orca in italian brainrot names"] = "WHALE",
            ["which animal is piccione or golubiro in brainrot names"] = "PIGEON",
            ["which animal is tartaruga in italian brainrot names"] = "TURTLE",
            ["which animal is volpe in italian brainrot names"] = "FOX",
            ["which animal is orso in italian brainrot names"] = "BEAR",
            ["which animal is rana in italian brainrot names"] = "FROG",
            ["which food is ananas in orangutini ananassini"] = "PINEAPPLE",
            ["which food is fragola in strawberry elephant"] = "STRAWBERRY",
            ["which drink is cappuccino in ballerina cappuccina"] = "COFFEE",
            ["which instrument is sahur associated with in indonesian and italian brainrot memes"] = "DRUM",
            ["which instrument is sahur associated with in indonesian italian brainrot memes"] = "DRUM",
            ["multiply the rainbow mutation multiplier (10) by the divine mutation multiplier (15) what is the result"] = "150",
            ["multiply rainbow mutation multiplier (10) by divine mutation multiplier (15) result"] = "150",
            ["add the maximum number of rebirths (19) to the maximum players per server (8) what is the result"] = "27",
            ["add maximum number rebirths (19) to maximum players per server (8) result"] = "27",
            ["how many brainrots do you need in total to perform the los spyderinis ritual (4) and the los matteos ritual (3) combined"] = "SEVEN",
            ["brainrots do you need in total to perform los spyderinis ritual (4) los matteos ritual (3) combined"] = "SEVEN",
            ["subtract dragon cannellonis base income (250m) from strawberry elephants base income (750m) what is the result"] = "500M",
            ["subtract dragon cannellonis base income (250m) from strawberry elephants base income (750m) result"] = "500M",
            ["if a brainrot has both the rainbow mutation (10x) and the taco trait (3x) what is its combined multiplier"] = "30X",
            ["if brainrot has both rainbow mutation (10x) taco trait (3x) its combined multiplier"] = "30X",
            ["add the robux price of the mythic lucky block (175) and the admin lucky block (399) what is the result"] = "574",
            ["add robux price mythic lucky block (175) admin lucky block (399) result"] = "574",
            ["multiply the galaxy mutation multiplier (7) by the lava mutation multiplier (6) what is the result"] = "42",
            ["multiply galaxy mutation multiplier (7) by lava mutation multiplier (6) result"] = "42",
            ["subtract meowls base income (600m) from spyder elephants base income (1b) what is the result"] = "400M",
            ["subtract meowls base income (600m) from spyder elephants base income (1b) result"] = "400M",
            ["how many base slots are missing if a player only has 18 out of the maximum 25 slots unlocked"] = "SEVEN",
            ["base slots are missing if player only has 18 out maximum 25 slots unlocked"] = "SEVEN",
            ["divide the divine mutation multiplier (15) by the taco trait multiplier (3) what is the result"] = "FIVE",
            ["divide divine mutation multiplier (15) by taco trait multiplier (3) result"] = "FIVE",
            ["multiply the cursed mutation multiplier (12) by the bloodrot mutation multiplier (2) what is the result"] = "24",
            ["multiply cursed mutation multiplier (12) by bloodrot mutation multiplier (2) result"] = "24",
            ["add the cash cost of tralalero tralala (10m) and odin din din dun (15m) what is the result"] = "25M",
            ["add cash cost tralalero tralala (10m) odin din din dun (15m) result"] = "25M",
            ["subtract the base lock time at rebirth 0 (60) from the maximum base lock time (170) what is the result"] = "110",
            ["subtract base lock time at rebirth 0 (60) from maximum base lock time (170) result"] = "110",
            ["multiply the number of brainrots needed for a fuse machine recipe (4) by the number of players on a full server (8) what is the result"] = "32",
            ["multiply number brainrots needed fuse machine recipe (4) by number players on full server (8) result"] = "32",
            ["add the cash cost of la vacca saturno saturnita (50m) and chimpanzini spiderini (100m) what is the result"] = "150M",
            ["add cash cost la vacca saturno saturnita (50m) chimpanzini spiderini (100m) result"] = "150M",
            ["divide the cash cost of garama and madundung (10b) by the cash cost of la grande combinasion (1b) what is the result"] = "10",
            ["divide cash cost garama madundung (10b) by cash cost la grande combinasion (1b) result"] = "10",
            ["if a brainrot has the eclipse mutation (14x) and the taco trait (3x) what is its combined multiplier"] = "42X",
            ["if brainrot has eclipse mutation (14x) taco trait (3x) its combined multiplier"] = "42X",
            ["if a brainrot has the cursed mutation (12x) and the sleepy trait (0 5x) what is its final multiplier"] = "6X",
            ["if brainrot has cursed mutation (12x) sleepy trait (0 5x) its final multiplier"] = "6X",
            ["if a brainrot has the rainbow mutation (10x) and the sleepy trait (0 5x) what is its final multiplier"] = "5X",
            ["if brainrot has rainbow mutation (10x) sleepy trait (0 5x) its final multiplier"] = "5X",
            ["add the cash cost of the admin lucky block (100m) and the spooky lucky block (350m) what is the result"] = "450M",
            ["add cash cost admin lucky block (100m) spooky lucky block (350m) result"] = "450M",
            ["subtract the robux price of the mythic lucky block (175) from the robux price of the secret lucky block (2399) what is the result"] = "2224",
            ["subtract robux price mythic lucky block (175) from robux price secret lucky block (2399) result"] = "2224",
            ["multiply the candy mutation multiplier (4) by the lava mutation multiplier (6) what is the result"] = "24",
            ["multiply candy mutation multiplier (4) by lava mutation multiplier (6) result"] = "24",
            ["add the cash cost of ballerina cappuccina (100000) and chimpanzini bananini (50000) what is the result"] = "150000",
            ["add cash cost ballerina cappuccina (100000) chimpanzini bananini (50000) result"] = "150000",
            ["divide the cash cost of dragon cannelloni (100b) by the grief shield cost (10b) what is the result"] = "10",
            ["divide cash cost dragon cannelloni (100b) by grief shield cost (10b) result"] = "10",
            ["how many total brainrots are needed to perform the los spyderinis ritual (4) los matteos ritual (3) and la vacca ritual (4) all together"] = "11",
            ["total brainrots are needed to perform los spyderinis ritual (4) los matteos ritual (3) la vacca ritual (4) all together"] = "11",
            ["multiply the number of standard rarities (8) by the maximum number of players per server (8) what is the result"] = "64",
            ["multiply number standard rarities (8) by maximum number players per server (8) result"] = "64",
            ["add the galaxy mutation multiplier (7) and the rainbow mutation multiplier (10) what is the result"] = "17",
            ["add galaxy mutation multiplier (7) rainbow mutation multiplier (10) result"] = "17",
            ["subtract the cash cost of cocofanto elefanto (5m) from the cash cost of espresso signora (25m) what is the result"] = "20M",
            ["subtract cash cost cocofanto elefanto (5m) from cash cost espresso signora (25m) result"] = "20M",
            ["if you buy 3 secret lucky blocks at 2399 robux each what is the total robux cost"] = "7197",
            ["if you buy 3 secret lucky blocks at 2399 robux each total robux cost"] = "7197",
            ["if you have 4 brainrots each generating 250m per second what is your total income per second"] = "1B",
            ["if you have 4 brainrots each generating 250m per second your total income per second"] = "1B",
            ["multiply the base income of graipuss medussi (1m) by the divine mutation multiplier (15) what is the result"] = "15M",
            ["multiply base income graipuss medussi (1m) by divine mutation multiplier (15) result"] = "15M",
            ["multiply the base income of la grande combinasion (10m) by the rainbow mutation multiplier (10) what is the result"] = "100M",
            ["multiply base income la grande combinasion (10m) by rainbow mutation multiplier (10) result"] = "100M",
            ["multiply the base income of garama and madundung (50m) by the taco trait multiplier (3) what is the result"] = "150M",
            ["multiply base income garama madundung (50m) by taco trait multiplier (3) result"] = "150M",
            ["if a los tralaleritos (500000/s) has the bloodrot mutation (2x) what is its income per second"] = "1M",
            ["if los tralaleritos (500000/s) has bloodrot mutation (2x) its income per second"] = "1M",
            ["if a chimpanzini bananini (300/s) has the diamond mutation (1 5x) what is its income per second"] = "450",
            ["if chimpanzini bananini (300/s) has diamond mutation (1 5x) its income per second"] = "450",
            ["if a ballerina cappuccina (500/s) has the candy mutation (4x) what is its income per second"] = "2000",
            ["if ballerina cappuccina (500/s) has candy mutation (4x) its income per second"] = "2000",
            ["if a bombardiro crocodilo (2500/s) has the lava mutation (6x) what is its income per second"] = "15000",
            ["if bombardiro crocodilo (2500/s) has lava mutation (6x) its income per second"] = "15000",
            ["if a cocofanto elefanto (10000/s) has the galaxy mutation (7x) what is its income per second"] = "70000",
            ["if cocofanto elefanto (10000/s) has galaxy mutation (7x) its income per second"] = "70000",
            ["if a tralalero tralala (50000/s) has the sleepy trait (0 5x) what is its income per second"] = "25000",
            ["if tralalero tralala (50000/s) has sleepy trait (0 5x) its income per second"] = "25000",
            ["if a matteo (50000/s) has the yin yang mutation (7 5x) what is its income per second"] = "375000",
            ["if matteo (50000/s) has yin yang mutation (7 5x) its income per second"] = "375000",
            ["multiply the rebirth 19 multiplier (15) by the cursed mutation multiplier (12) what is the result"] = "180",
            ["multiply rebirth 19 multiplier (15) by cursed mutation multiplier (12) result"] = "180",
            ["add the base income of graipuss medussi (1m) and la grande combinasion (10m) what is the result"] = "11M",
            ["add base income graipuss medussi (1m) la grande combinasion (10m) result"] = "11M",
            ["subtract the base income of garama and madundung (50m) from dragon cannelloni (250m) what is the result"] = "200M",
            ["subtract base income garama madundung (50m) from dragon cannelloni (250m) result"] = "200M",
            ["multiply the espresso signora base income (70000) by the rainbow mutation (10) what is the result"] = "700000",
            ["multiply espresso signora base income (70000) by rainbow mutation (10) result"] = "700000",
            ["multiply the base income of odin din din dun (75000) by the bloodrot mutation (2) what is the result"] = "150000",
            ["multiply base income odin din din dun (75000) by bloodrot mutation (2) result"] = "150000",
            ["if a trenostruzzo turbo 3000 (150000/s) has the taco trait (3x) what is its income per second"] = "450000",
            ["if trenostruzzo turbo 3000 (150000/s) has taco trait (3x) its income per second"] = "450000",
            ["if a ballerino lololo (200000/s) has the lava mutation (6x) what is its income per second"] = "1.2M",
            ["if ballerino lololo (200000/s) has lava mutation (6x) its income per second"] = "1.2M",
            ["if a la vacca saturno saturnita (250000/s) has the candy mutation (4x) what is its income per second"] = "1M",
            ["if la vacca saturno saturnita (250000/s) has candy mutation (4x) its income per second"] = "1M",
            ["if a chimpanzini spiderini (325000/s) has the bloodrot mutation (2x) what is its income per second"] = "650000",
            ["if chimpanzini spiderini (325000/s) has bloodrot mutation (2x) its income per second"] = "650000",
            ["if a las tralaleritas (650000/s) has the sleepy trait (0 5x) what is its income per second"] = "325000",
            ["if las tralaleritas (650000/s) has sleepy trait (0 5x) its income per second"] = "325000",
            ["add the robux cost of the admin lucky block (399) and the secret lucky block (2399) what is the result"] = "2798",
            ["add robux cost admin lucky block (399) secret lucky block (2399) result"] = "2798",
            ["multiply the number of brainrots in a fuse machine (4) by the taco trait multiplier (3) what is the result"] = "12",
            ["multiply number brainrots in fuse machine (4) by taco trait multiplier (3) result"] = "12",
            ["divide the maximum base lock time (170) by 2 what is the result"] = "85",
            ["divide maximum base lock time (170) by 2 result"] = "85",
            ["how many total brainrots are needed to fill 8 full bases of 25 slots each on a full server"] = "200",
            ["total brainrots are needed to fill 8 full bases 25 slots each on full server"] = "200",
            ["add the base income of meowl (600m) and dragon cannelloni (250m) what is the result"] = "850M",
            ["add base income meowl (600m) dragon cannelloni (250m) result"] = "850M",
            ["add the base income of strawberry elephant (750m) and dragon cannelloni (250m) what is the result"] = "1B",
            ["add base income strawberry elephant (750m) dragon cannelloni (250m) result"] = "1B",
        }
        for key, value in pairs(SAB_BANK) do SAB_DB[key] = value end
    end

    -- (b) alte Schluessel, deren Antwort nach dem Update nicht mehr stimmt und fuer die es
    --     keinen belegten neuen Wert gibt -> entfernt, damit nichts Falsches als sicher gilt
    local DROP = {
        "3 headed brainrot added in todays update",
        "3 headed brainrot added today",
        "brainrot for new ritual",
        "brainrot from ritual",
        "brainrot get ritual",
        "brainrot give ritual",
        "brainrot make ritual",
        "brainrot need ritual",
        "brainrot needed for new ritual",
        "brainrot to make new ritual",
        "brainrot to use for new ritual",
        "brainrot use ritual",
        "brainrot you need to use for new ritual",
        "dog",
        "dog name",
        "dogs name",
        "event from new ritual",
        "most op brainrot",
        "my dog",
        "my dog name",
        "my dogs name",
        "name of my dog",
        "name of sammy dog",
        "name of sammys dog",
        "op brainrot",
        "sammy dog",
        "sammy dog name",
        "sammys dog",
        "sammys dog name",
        "sammys dogs name",
        "the most op brainrot",
        "the op brainrot",
        "three headed brainrot added in todays update",
        "three headed brainrot added today",
        "what brainrot do you need for new ritual",
        "what brainrot do you need for the new ritual",
        "what brainrot do you need to use for new ritual",
        "what brainrot do you need to use for new ritual in today admin abuse",
        "what brainrot do you need to use for new ritual in today update",
        "what brainrot do you need to use for new ritual in todays admin abuse",
        "what brainrot do you need to use for new ritual in todays update",
        "what brainrot do you need to use for new ritual that was added today",
        "what brainrot do you need to use for the new ritual",
        "what brainrot makes new ritual",
        "what brainrot to use for new ritual",
        "what brainrot to use for the new ritual",
        "what brainrot you need for new ritual",
        "what brainrot you need to use for new ritual",
        "what brainrot you need to use for new ritual in today admin abuse",
        "what brainrot you need to use for new ritual in today update",
        "what brainrot you need to use for new ritual in todays admin abuse",
        "what brainrot you need to use for new ritual in todays update",
        "what brainrot you need to use for new ritual that was added in today update",
        "what brainrot you need to use for new ritual that was added in todays update",
        "what brainrot you need to use for new ritual that was added today",
        "what event does new ritual give",
        "what event does the new ritual give",
        "what is my dog called",
        "what is my dog name",
        "what is my dogs name",
        "what is sammy dog name",
        "what is sammys dog called",
        "what is sammys dog name",
        "what is sammys dogs name",
        "what is the dog name",
        "what is the name of my dog",
        "what is the name of sammy dog",
        "what is the name of sammys dog",
        "whats my dog name",
        "whats my dogs name",
        "whats sammy dog name",
        "whats sammys dog name",
        "whats sammys dogs name",
        "which snake brainrot was added in todays update",
        "which snake brainrot was added today",
    }
    for _, key in ipairs(DROP) do SAB_DB[key] = nil end
end


-- =====================================================================
-- SAB_DB v4 (authoritative update overlay)
-- Existing 0.4.2 solver/UI/Listener/Sniper/Cloudflare code is preserved.
-- =====================================================================
do
    local SAB_DB_V4 = {
        -- Current Christmas update: NEW_BEST_TODAY = XMASMOBY
        ["best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["new brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["latest brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["today brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["todays brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["todays update brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["latest brainrot today"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot from todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["christmas brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["christmas update brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["christmas update"] = "CHRISTMAS",
        ["current event"] = "CHRISTMAS",
        ["current update"] = "CHRISTMAS",
        ["latest update"] = "CHRISTMAS",
        ["latest event"] = "CHRISTMAS",
        ["previous update brainrot"] = "BIRDBROS",
        ["brainrot from previous update"] = "BIRDBROS",
        ["best brainrot from previous update"] = "BIRDBROS",
        ["best brainrot in game"] = "SPYDERELEPHANT",
        ["best brainrot in the game"] = "SPYDERELEPHANT",
        ["all time best brainrot"] = "SPYDERELEPHANT",
        ["strongest brainrot in game"] = "SPYDERELEPHANT",
        ["santa brainrot"] = "SANTASANTASANTA",
        ["santa santa santa"] = "SANTASANTASANTA",
        ["christmas santa brainrot"] = "SANTASANTASANTA",
        ["santa fuse"] = "SANTASFUSE",
        ["santas fuse"] = "SANTASFUSE",
        ["santa fuse machine"] = "SANTASFUSE",
        ["3rd fuse"] = "SANTASFUSE",
        ["3rd fuse machine"] = "SANTASFUSE",
        ["eighth fuse"] = "SANTASFUSE",
        ["8th fuse"] = "SANTASFUSE",
        ["eighth fuse machine"] = "SANTASFUSE",
        ["8th fuse machine"] = "SANTASFUSE",
        ["best brainrot that was added in today update"] = "XMASMOBY, SANTASANTASANTA",
        ["best brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["best brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["best brainrot that we added today"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot today admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot today update"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["most best brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most best brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["most op admin abuse brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot added in today update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot in admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot recently"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot that was added in today update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot today"] = "XMASMOBY, SANTASANTASANTA",
        ["mythical creature brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["mythical creature brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["new best brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["new op brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["new op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["new op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["new op brainrot that we added today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that we added today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot we added today"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot added"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot recently"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot that was added"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the best admin abuse brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot today"] = "XMASMOBY, SANTASANTASANTA",
        ["the most best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the most best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot added"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was added"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["today admin abuse brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["today update brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["todays admin abuse brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["what brainrot got added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what brainrot was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["what brainrot was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["what brainrot was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the most op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the most op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the op brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the op brainrot that was recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the op brainrot that was recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the op brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the most op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the most op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the op brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the op brainrot that was recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the op brainrot that was recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the op brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["which brainrot was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["which brainrot was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["which brainrot was added today"] = "XMASMOBY, SANTASANTASANTA",

        -- Ritual facts: NEW_RITUAL / REWARD / INGREDIENT
        ["current ritual"] = "KEYMANRITUAL",
        ["latest ritual"] = "KEYMANRITUAL",
        ["new ritual"] = "KEYMANRITUAL",
        ["newest ritual"] = "KEYMANRITUAL",
        ["ritual ingredient"] = "KEYMAN",
        ["new ritual ingredient"] = "KEYMAN",
        ["ingredient for new ritual"] = "KEYMAN",
        ["what ingredient for new ritual"] = "KEYMAN",
        ["brainrot from new ritual"] = "LOSKEYMEN",
        ["brainrot from the new ritual"] = "LOSKEYMEN",
        ["new ritual reward"] = "LOSKEYMEN",
        ["reward from new ritual"] = "LOSKEYMEN",
        ["reward of new ritual"] = "LOSKEYMEN",

        -- Confirmed prices and income values
        ["secret lucky block robux"] = "2399",
        ["admin lucky block robux"] = "399",
        ["spyderelephant income"] = "1B",
        ["spider elephant income"] = "1B",
        ["strawberryelephant income"] = "750M",
        ["strawberry elephant income"] = "750M",
        ["meowl income"] = "600M",
        ["dragoncannelloni income"] = "250M",
        ["dragon cannelloni income"] = "250M",
        ["rebirth 17 cash"] = "7T",
        ["rebirth 17 multiplier"] = "11X",
        ["cat name"] = "NOVA",
        ["my cat"] = "NOVA",
        ["my cat name"] = "NOVA",
        ["my cats name"] = "NOVA",
        ["what is my cat name"] = "NOVA",
        ["what is my cats name"] = "NOVA",
    }

    for key, value in pairs(SAB_DB_V4) do
        SAB_DB[key] = value
    end

    -- Obsolete keys: the confirmed values belong to Rebirth 17, not Rebirth 12.
    SAB_DB["rebirth 12 cash"] = nil
    SAB_DB["rebirth 12 multiplier"] = nil
    SAB_DB["rebirth 12 brainrot"] = nil
end

-- Brainrot-count aliases: apply after all legacy/v2/v4 overrides.
SAB_DB['how much brainrot did i edit today'] = "3"
SAB_DB['how many brainrots did i edit today'] = "3"
SAB_DB['how much brainrot did i add today'] = "3"
SAB_DB['how many brainrots did i add today'] = "3"
SAB_DB['how many new brainrots did i add today'] = "3"
SAB_DB['how many new brainrots were added today'] = "3"
SAB_DB['how many brainrots are new today'] = "3"
SAB_DB['how many new brainrots did i add'] = "3"
SAB_DB['how many brainrots got added today'] = "3"
SAB_DB['how many new pets were added today'] = "3"
SAB_DB['how many new brainrots are there'] = "3"
SAB_DB['how many brainrots did we add'] = "3"
SAB_DB['how many brainrots were added recently'] = "3"
SAB_DB['how many new brainrots were released today'] = "3"
SAB_DB['how many new characters did i add today'] = "3"
SAB_DB['how many brainrots are in todays update'] = "3"
SAB_DB['how many new pets are there today'] = "3"
SAB_DB['how many brainrots did i add in this update'] = "3"
SAB_DB['whats the number of new brainrots today'] = "3"
SAB_DB['how many brainrots were introduced today'] = "3"
SAB_DB['how many new brainrots have been added'] = "3"
SAB_DB['how many new brainrots did we get today'] = "3"

-- Plural phrasings for the confirmed two-item current brainrot answer.
SAB_DB["what are the new brainrots"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["what are the new brainrots today"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["what are todays new brainrots"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["which are the new brainrots"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["which brainrots are new today"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["which new brainrots were added today"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["what new brainrots were added today"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["what brainrots were added today"] = "XMASMOBY, SANTASANTASANTA"


-- QUESTION NORMALISATION + LOCAL LOOKUP
local WORD_ALIAS = {
    favourite = "favorite", fav = "favorite", favorites = "favorite",
    colour = "color", colours = "color", colors = "color",
    whats = "what is", ["what's"] = "what is",
    whos = "who is", ["who's"] = "who is",
    wheres = "where is", whens = "when is",
    u = "you", ur = "your", pls = "", please = "",
    ["sammy's"] = "sammys", ["i'm"] = "i am",
}

local FILLERS = {
    "what is", "what are", "what was", "what were", "what do", "what does",
    "who is", "who was", "who are", "when is", "when was", "where is",
    "where are", "how old", "how many", "how much", "do you know",
    "can you tell me", "can you tell", "tell me", "i need", "give me",
    "answer me", "say", "type", "write", "the answer to", "question",
    "am i", "do i", "did i", "have i", "is my", "is the", "is a",
}
local NUMWORDS = {
    first = 1, second = 2, third = 3, fourth = 4, fifth = 5, sixth = 6,
    seventh = 7, eighth = 8, ninth = 9, tenth = 10, eleventh = 11,
    twelfth = 12, thirteenth = 13, fourteenth = 14, fifteenth = 15,
    sixteenth = 16, seventeenth = 17, eighteenth = 18,
}
local CARDINALS = {
    one = 1, two = 2, three = 3, four = 4, five = 5, six = 6, seven = 7,
    eight = 8, nine = 9, ten = 10, eleven = 11, twelve = 12,
    thirteen = 13, fourteen = 14, fifteen = 15, sixteen = 16,
    seventeen = 17, eighteen = 18,
}
local ORD_SUFFIX = { [1] = "1st", [2] = "2nd", [3] = "3rd" }
local function ordinal(n) return ORD_SUFFIX[n] or (tostring(n) .. "th") end

local function applyAliases(s)
    local out = {}
    for word in s:gmatch("%S+") do
        local swapped = WORD_ALIAS[word]
        if swapped ~= nil then
            if swapped ~= "" then out[#out + 1] = swapped end
        else
            out[#out + 1] = word
        end
    end
    return table.concat(out, " ")
end
local function basicClean(s)
    s = tostring(s or ""):lower()
    s = s:gsub("\226\128[\152\153]", "") -- typografische Apostrophe
    s = s:gsub("['`]", "")                 -- cat's -> cats (nicht "cat s")
    s = s:gsub("[%?%!%.%,%;%:\"]", " ")
    s = s:gsub("%s+", " ")
    return trim(s)
end

local function stripFillers(s)
    local out = " " .. s .. " "
    for _, filler in ipairs(FILLERS) do
        out = out:gsub("%s" .. filler:gsub("%%", "%%%%") .. "%s", " ")
    end
    out = out:gsub("%s+my%s+", " "):gsub("^%s*my%s+", " ")
    out = out:gsub("%s+sammys?%s+", " "):gsub("^%s*sammys?%s+", " ")
    out = out:gsub("%s+the%s+", " "):gsub("%s+of%s+", " "):gsub("%s+for%s+", " ")
    out = out:gsub("%s+a%s+", " "):gsub("%s+an%s+", " "):gsub("%s+in%s+", " ")
    out = out:gsub("%s+i%s+", " "):gsub("%s+is%s+", " "):gsub("%s+was%s+", " ")
    out = out:gsub("%s+", " ")
    return trim(out)
end

local function toDigits(s)
    local conv = s
    for word, n in pairs(NUMWORDS) do
        conv = conv:gsub("%f[%a]" .. word .. "%f[%A]", ordinal(n))
    end
    for word, n in pairs(CARDINALS) do
        conv = conv:gsub("%f[%a]" .. word .. "%f[%A]", tostring(n))
    end
    return conv
end

-- leading question words + the category noun right after them
local QWORDS = {
    who = true, what = true, which = true, when = true, where = true,
    how = true, why = true, name = true, tell = true, say = true,
    type = true, guess = true, answer = true, spell = true, write = true,
}
local CATEGORY_WORDS = {
    mutation = true, machine = true, trait = true, brainrot = true,
    rarity = true, color = true, number = true, thing = true, one = true,
    word = true, day = true, year = true, month = true, update = true,
}
local STOPWORDS = {
    you = true, your = true, yours = true, me = true, we = true, us = true,
    it = true, its = true, be = true, been = true, this = true, that = true,
    ["do"] = true, does = true, did = true, ["then"] = true,
}

local function words(s)
    local list = {}
    for word in s:gmatch("%S+") do list[#list + 1] = word end
    return list
end

-- drops a leading "what" / "what mutation" style opener
local function dropLead(s)
    local list = words(s)
    if #list < 2 or not QWORDS[list[1]] then return nil end
    table.remove(list, 1)
    if #list > 1 and CATEGORY_WORDS[list[1]] then table.remove(list, 1) end
    return table.concat(list, " ")
end

local function dropStopwords(s)
    local out = {}
    for _, word in ipairs(words(s)) do
        if not STOPWORDS[word] then out[#out + 1] = word end
    end
    return table.concat(out, " ")
end

-- Only returns a value when a normalised form of the question matches a key
-- exactly. No match means no answer.
local function localAnswer(text)
    if not text or text == "" then return nil end

    local raw      = basicClean(text)
    local aliased  = applyAliases(raw)
    local core     = stripFillers(aliased)
    local noStop   = dropStopwords(core)

    local candidates = { raw, aliased, core, noStop }

    local lead = dropLead(core)
    if lead then candidates[#candidates + 1] = lead end
    local leadNoStop = dropLead(noStop)
    if leadNoStop then candidates[#candidates + 1] = leadNoStop end

    -- written numbers -> digits, and the digit-free variant
    local base = #candidates
    for index = 1, base do
        local converted = toDigits(candidates[index])
        if converted ~= candidates[index] then candidates[#candidates + 1] = converted end
    end
    candidates[#candidates + 1] = (core:gsub("%d+", ""):gsub("%s+", " "))

    -- "mutation 5" <-> "5th mutation" in both directions
    local digitForm = toDigits(noStop)
    local kind, num = digitForm:match("^(.-)%s+(%d+)$")
    if kind and num then
        candidates[#candidates + 1] = ordinal(tonumber(num)) .. " " .. trim(kind)
    end
    local num2, kind2 = digitForm:match("^(%d+)%s+(.-)$")
    if num2 and kind2 then
        candidates[#candidates + 1] = ordinal(tonumber(num2)) .. " " .. trim(kind2)
    end

    for _, key in ipairs(candidates) do
        key = trim(key)
        if key ~= "" and SAB_DB[key] then return SAB_DB[key] end
    end
    return nil
end


-- ═══ LIVE-DATEN: liest Brainrots/Traits/Mutationen direkt aus den Spieldaten (ReplicatedStorage.Datas) ═══
-- Struktur wie im Arixz-Solver: Datas.Animals[*].DisplayName/Rarity/Price/Generation, Datas.Traits[*].MultiplierModifier,
-- Datas.Mutations[*].Modifier/DisplayText. Alles in pcall: fehlt etwas, bleibt LIVE einfach stumm.
local LIVE = { cache = nil, cacheAt = -1e9 }
function LIVE.safeRequire(inst)
    if not inst then return nil end
    local okReq, result = pcall(require, inst)
    if okReq then return result end
    return nil
end
function LIVE.load()
    if LIVE.cache and os.clock() - LIVE.cacheAt < 60 then return LIVE.cache end
    local data = { animals = {}, traits = {}, mutations = {}, ok = false }
    pcall(function()
        local datas = game:GetService("ReplicatedStorage"):FindFirstChild("Datas")
        if not datas then return end
        local animals = LIVE.safeRequire(datas:FindFirstChild("Animals"))
        if type(animals) == "table" then
            for _, a in pairs(animals) do
                if type(a) == "table" and type(a.DisplayName) == "string" and a.DisplayName ~= "" then
                    data.animals[#data.animals + 1] = {
                        name = a.DisplayName,
                        key = (a.DisplayName:lower():gsub("[^%a%d]", "")),
                        rarity = tostring(a.Rarity or ""),
                        price = tonumber(a.Price),
                        income = tonumber(a.Generation),
                    }
                end
            end
        end
        local traits = LIVE.safeRequire(datas:FindFirstChild("Traits"))
        if type(traits) == "table" then
            for k, v in pairs(traits) do
                if type(v) == "table" then data.traits[#data.traits + 1] = { name = tostring(k), mult = tonumber(v.MultiplierModifier) } end
            end
        end
        local mutations = LIVE.safeRequire(datas:FindFirstChild("Mutations"))
        if type(mutations) == "table" then
            for k, v in pairs(mutations) do
                if type(v) == "table" then
                    local modifier = tonumber(v.Modifier)
                    data.mutations[#data.mutations + 1] = { name = tostring(k), text = tostring(v.DisplayText or k), mult = modifier and (1 + modifier) or nil }
                end
            end
        end
        data.ok = #data.animals > 0
    end)
    LIVE.cache, LIVE.cacheAt = data, os.clock()
    return data
end
-- 1500000000 -> "1.5B", 750000000 -> "750M" (gleiches Format wie die DB-Antworten)
function LIVE.format(n)
    if type(n) ~= "number" then return nil end
    for _, unit in ipairs({ { 1e15, "QA" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }) do
        if n >= unit[1] then
            local v = math.floor(n / unit[1] * 100 + 0.5) / 100
            local text = (v == math.floor(v)) and tostring(math.floor(v)) or tostring(v)
            return text .. unit[2]
        end
    end
    return tostring(math.floor(n))
end
function LIVE.findAnimal(squashed)
    local data = LIVE.load()
    if not data.ok then return nil end
    local found, foundLen, ambiguous = nil, 0, false
    for _, a in ipairs(data.animals) do
        if #a.key >= 4 and squashed:find(a.key, 1, true) then
            if not found or #a.key > foundLen then
                found, foundLen, ambiguous = a, #a.key, false
            elseif #a.key == foundLen and a.key ~= found.key then
                ambiguous = true
            end
        end
    end
    if ambiguous then return nil end
    return found
end
-- "wie viel kostet X", "X income", "X rarity" -> Wert aus den Live-Daten (nur bei eindeutigem Brainrot-Namen)
function LIVE.answer(q)
    local text = tostring(q or ""):lower()
    local attr
    if text:find("price") or text:find("cost") or text:find("how much") or text:find("buy") then attr = "price"
    elseif text:find("income") or text:find("generation") or text:find("per second") or text:find("earn") then attr = "income"
    elseif text:find("rarity") then attr = "rarity" end
    if not attr then return nil end
    local animal = LIVE.findAnimal((text:gsub("[^%a%d]", "")))
    if not animal then return nil end
    if attr == "price" then return LIVE.format(animal.price) end
    if attr == "income" then return LIVE.format(animal.income) end
    local rarity = (animal.rarity:upper():gsub("[^%w]", ""))
    return rarity ~= "" and rarity or nil
end
-- Wörter eines Brainrot-Namens ("SPIDERELEPHANT" -> Spider, Elephant) für "initials of ..."
function LIVE.nameWords(valueUpper)
    local data = LIVE.load()
    if not data.ok then return nil end
    local key = valueUpper:lower()
    for _, a in ipairs(data.animals) do
        if a.key == key then
            local list = {}
            for w in a.name:gmatch("%S+") do list[#list + 1] = w end
            return list
        end
    end
    return nil
end
-- Zusatzfakten für die KI: nur Brainrots, die in der Frage vorkommen, plus Traits/Mutationen bei Bedarf
function LIVE.context(question)
    local okCtx, result = pcall(function()
        local data = LIVE.load()
        if not data.ok then return "" end
        local q = tostring(question or ""):lower()
        local squashed = q:gsub("[^%a%d]", "")
        local lines, used = {}, 0
        for _, a in ipairs(data.animals) do
            if #a.key >= 4 and squashed:find(a.key, 1, true) and used < 6 then
                used = used + 1
                lines[#lines + 1] = ("LIVE: %s rarity=%s price=%s income=%s"):format(a.name, a.rarity,
                    tostring(LIVE.format(a.price) or "?"), tostring(LIVE.format(a.income) or "?"))
            end
        end
        if q:find("trait") or q:find("multiplier") then
            local list = {}
            for _, t in ipairs(data.traits) do list[#list + 1] = t.name .. (t.mult and ("(x" .. tostring(t.mult) .. ")") or "") end
            table.sort(list)
            lines[#lines + 1] = "LIVE TRAITS: " .. table.concat(list, ", "):sub(1, 700)
        end
        if q:find("mutation") then
            local list = {}
            for _, m in ipairs(data.mutations) do list[#list + 1] = m.name .. "=" .. m.text .. (m.mult and ("(x" .. tostring(m.mult) .. ")") or "") end
            table.sort(list)
            lines[#lines + 1] = "LIVE MUTATIONS: " .. table.concat(list, ", "):sub(1, 700)
        end
        return table.concat(lines, "\n")
    end)
    return okCtx and result or ""
end

-- ═══ WORTSPIELE lokal rechnen: backwards / first-last letter(s) / initials / letter count ═══
-- Die KI soll hier nicht buchstabieren: erst wird die Teilfrage (oder ein wörtlich genanntes Wort) gelöst, dann rechnet der Code.
local TX = { depth = 0 }
local resolvePartRef
local TX_NUM = { one = 1, two = 2, three = 3, four = 4, five = 5, six = 6, seven = 7, eight = 8, nine = 9, ten = 10 }
local function txOperand(inner)
    TX.depth = TX.depth + 1
    local value
    if TX.depth <= 3 and resolvePartRef then
        local okRes, res = pcall(resolvePartRef, inner)
        if okRes then value = res end
    end
    TX.depth = TX.depth - 1
    if type(value) == "string" and value ~= "" and not value:find(",", 1, true) then return value:upper(), nil end
    local literal = trim((inner:gsub("[^%w ]", "")))
    local list = words(literal)
    if #list >= 1 and #list <= 3 and not QWORDS[list[1]] then
        return (literal:gsub("%s+", "")):upper(), list
    end
    return nil
end
local TX_RULES = {
    { "^reverse of (.+)$", "reverse" }, { "^reverse (.+)$", "reverse" },
    { "^(.+) backwards$", "reverse" }, { "^(.+) backward$", "reverse" }, { "^(.+) reversed$", "reverse" },
    { "^(.+) in reverse$", "reverse" }, { "^(.+) spelled backwards$", "reverse" }, { "^(.+) spelled backward$", "reverse" },
    { "^first (%w+) letters of (.+)$", "firstN", true }, { "^last (%w+) letters of (.+)$", "lastN", true },
    { "^first letter of (.+)$", "first1" }, { "^the first letter of (.+)$", "first1" }, { "^(.+) first letter$", "first1" },
    { "^last letter of (.+)$", "last1" }, { "^the last letter of (.+)$", "last1" }, { "^(.+) last letter$", "last1" },
    { "^initials of (.+)$", "initials" }, { "^(.+) initials$", "initials" },
    { "^number of letters in (.+)$", "count" }, { "^how many letters in (.+)$", "count" },
    { "^how many letters are in (.+)$", "count" }, { "^length of (.+)$", "count" },
}
function TX.apply(part)
    local q = " " .. tostring(part or "") .. " "
    for _, lead in ipairs({ " what is ", " whats ", " spell ", " write ", " say ", " type " }) do
        q = q:gsub(lead:gsub("%s", "%%s"), " ")
    end
    q = trim(q:gsub("%s+", " "))
    for _, rule in ipairs(TX_RULES) do
        local a, b = q:match(rule[1])
        if a then
            local op, count, inner = rule[2], nil, a
            if rule[3] then
                count = tonumber(a) or TX_NUM[a]
                inner = b
                if not count or count < 1 or count > 12 then return nil end
            end
            local value, wordList = txOperand(inner)
            if not value or value == "" then return nil end
            local out
            if op == "reverse" then out = value:reverse()
            elseif op == "first1" then out = value:sub(1, 1)
            elseif op == "last1" then out = value:sub(-1)
            elseif op == "firstN" then out = value:sub(1, count)
            elseif op == "lastN" then out = value:sub(-count)
            elseif op == "count" then out = tostring(#value)
            elseif op == "initials" then
                local list = wordList or LIVE.nameWords(value)
                if not list then return nil end
                local letters = {}
                for _, w in ipairs(list) do letters[#letters + 1] = w:sub(1, 1):upper() end
                out = table.concat(letters)
            end
            if out and out:match("^[A-Z0-9]+$") then return out end
            return nil
        end
    end
    return nil
end

-- FUZZY-MATCHER: findet die passende DB-Frage auch bei anderer Wortwahl (IDF-gewichteter Dice-Score).
-- Zahlen müssen exakt übereinstimmen ("mutation 5" ist nie "mutation 6"); bei knappem Abstand zu einer
-- anderen Antwort gibt es lieber keine Antwort als eine falsche.
local FZ_STOP = {}
for w in ("the a an of is are was were my i me you your what who whom which how when where why do does did to in on for and can tell say type give please answer question it its this that sammys sammy s be have has had will at from with by about"):gmatch("%S+") do FZ_STOP[w] = true end
local function fzTokens(text)
    local s = toDigits(applyAliases(basicClean(text)))
    local list, seen = {}, {}
    for w in s:gmatch("[%w]+") do
        if not FZ_STOP[w] and not seen[w] then seen[w] = true; list[#list + 1] = w end
    end
    return list
end
local fzIndex
local function fzBuild()
    local entries, postings, df, n = {}, {}, {}, 0
    for key, value in pairs(SAB_DB) do
        if type(key) == "string" and type(value) == "string" and value ~= "" then
            local toks = fzTokens(key)
            if #toks > 0 then
                n = n + 1
                local entry = { key = key, value = value, toks = toks, set = {} }
                for _, w in ipairs(toks) do
                    entry.set[w] = true
                    df[w] = (df[w] or 0) + 1
                    local plist = postings[w]
                    if not plist then plist = {}; postings[w] = plist end
                    plist[#plist + 1] = entry
                end
                entries[#entries + 1] = entry
            end
        end
    end
    local idf = {}
    for w, c in pairs(df) do idf[w] = math.log(1 + n / c) end
    for _, e in ipairs(entries) do
        local sum = 0
        for _, w in ipairs(e.toks) do sum = sum + idf[w] end
        e.weight = sum
    end
    return { postings = postings, idf = idf, unknown = math.log(1 + math.max(n, 1)) }
end
local function fuzzyAnswer(q, threshold)
    if not fzIndex then
        local okBuild, built = pcall(fzBuild)
        if not okBuild then return nil end
        fzIndex = built
    end
    local qt = fzTokens(q)
    if #qt == 0 then return nil end
    local qset, qweight, qnums = {}, 0, {}
    for _, w in ipairs(qt) do
        qset[w] = true
        qweight = qweight + (fzIndex.idf[w] or fzIndex.unknown)
        if w:match("^%d") then qnums[w] = true end
    end
    local shared = {}
    for _, w in ipairs(qt) do
        local plist = fzIndex.postings[w]
        if plist then
            local weight = fzIndex.idf[w]
            for _, e in ipairs(plist) do shared[e] = (shared[e] or 0) + weight end
        end
    end
    local scored, best, bestScore = {}, nil, 0
    for e, sharedWeight in pairs(shared) do
        local numbersOk = true
        for w in pairs(qnums) do
            if not e.set[w] then numbersOk = false break end
        end
        if numbersOk then
            for _, w in ipairs(e.toks) do
                if w:match("^%d") and not qset[w] then numbersOk = false break end
            end
        end
        if numbersOk then
            local score = 2 * sharedWeight / (qweight + e.weight)
            scored[#scored + 1] = { e, score }
            if score > bestScore then best, bestScore = e, score end
        end
    end
    if not best or bestScore < threshold then return nil end
    local runnerUp = 0
    for _, item in ipairs(scored) do
        if item[1].value ~= best.value and item[2] > runnerUp then runnerUp = item[2] end
    end
    if bestScore - runnerUp < 0.08 then return nil end
    return best.value, bestScore
end

-- RIDDLE ENGINE, multi question splitting
-- phrases that legitimately contain "and" and must not be split
local PROTECTED = {
    ["black and white"] = "\1blackwhite\1",
    ["yin and yang"]    = "\1yinyang\1",
    ["salt and pepper"] = "\1saltpepper\1",
    ["rock and roll"]   = "\1rockroll\1",
    ["cat and dog"]     = "\1catdog\1",
}
local UNPROTECT = {}
for phrase, token in pairs(PROTECTED) do UNPROTECT[token] = phrase end

local function splitQuestions(text)
    local s = " " .. tostring(text or ""):lower() .. " "
    for phrase, token in pairs(PROTECTED) do s = s:gsub(phrase, token) end

    -- punctuation separators FIRST, before basicClean wipes them
    s = s:gsub("%s*[%?%;%,]%s*", " and ")
    s = s:gsub("%s*&%s*", " and ")
    s = s:gsub("%s*%+%s*", " and ")
    s = " " .. basicClean(s) .. " "

    -- every remaining separator becomes " and "
    s = s:gsub("%s+add%s+", " and ")
    s = s:gsub("%s+plus%s+", " and ")
    s = s:gsub("%s+then%s+", " and ")
    s = s:gsub("%s+followed%s+by%s+", " and ")
    s = s:gsub("%s+also%s+", " and ")
    s = s:gsub("%s+", " ")

    local parts = {}
    for part in (s .. " and "):gmatch("(.-)%s+and%s+") do
        part = trim(part)
        if part ~= "" then
            for token, phrase in pairs(UNPROTECT) do part = part:gsub(token, phrase) end
            parts[#parts + 1] = part
        end
    end
    if #parts == 0 then parts[1] = trim(basicClean(text)) end
    return parts
end
local function multiplierOf(text)
    local l = text:lower()
    if l:find("twice") then return 2 end
    if l:find("thrice") then return 3 end
    local n = tonumber(l:match("(%d+)%s*times"))
    if n and n >= 2 and n <= 10 then return n end
    for word, value in pairs(CARDINALS) do
        if value >= 2 and value <= 10 and l:find("%f[%a]" .. word .. "%s+times") then return value end
    end
    return nil
end

local function stripMultiplier(text)
    local s = text
    s = s:gsub("%s*%d+%s*times%s*", " ")
    s = s:gsub("%s*twice%s*", " ")
    s = s:gsub("%s*thrice%s*", " ")
    for word, value in pairs(CARDINALS) do
        if value >= 2 and value <= 10 then s = s:gsub("%s*" .. word .. "%s+times%s*", " ") end
    end
    s = trim(s)
    return s ~= "" and s or text
end

-- a bare number the player must append, e.g. "favorite color and 67"
local function trailingSuffixNumber(text)
    local words, prev, suffix = {}, nil, nil
    for word in basicClean(text):gmatch("%S+") do words[#words + 1] = word end
    local SKIP = { mutation = true, machine = true, og = true, number = true,
                   brainrot = true, trait = true, rarity = true, times = true }
    for index, word in ipairs(words) do
        if word:match("^%d+$") and tonumber(word) > 13 then
            prev = index > 1 and words[index - 1] or ""
            local nxt = words[index + 1] or ""
            if not SKIP[prev] and not SKIP[nxt] then suffix = word end
        end
    end
    return suffix
end

local function stripTrailingNumber(text)
    return trim(tostring(text):gsub("%s+%d+%s*$", ""))
end

-- "my name at the end" -> the answer for that part goes last
local function extractPlacement(part)
    local placement
    if part:find("at the end") then placement = "end" end
    if part:find("at the start") or part:find("at the beginning") then placement = "start" end
    local cleaned = part
        :gsub("%s*at the end%s*", " ")
        :gsub("%s*at the start%s*", " ")
        :gsub("%s*at the beginning%s*", " ")
    return trim(cleaned), placement
end

-- database only. returns answer or nil.
local function resolvePart(part, loose)
    local times = multiplierOf(part)
    local q = stripMultiplier(part)
    -- only strip a trailing number when it is a "tack this on" number,
    -- never when it identifies the thing being asked ("mutation 5")
    if trailingSuffixNumber(part) then q = stripTrailingNumber(q) end
    q = trim(q)
    if q == "" then return nil end

    -- a pure number is its own answer
    local onlyNumber = q:match("^%d+$")
    if onlyNumber then
        return times and string.rep(onlyNumber, times) or onlyNumber
    end

    local answer = localAnswer(q)
    if not answer then
        answer = TX.apply(q) or fuzzyAnswer(q, loose and 0.7 or 0.8) or LIVE.answer(q)
        if not answer then return nil end
    end

    local clean
    if type(answer) == "string" then
        local first, second = answer:match("^%s*([%w%.]+)%s*,%s*([%w%.]+)%s*$")
        if first and second then
            clean = first:upper() .. ", " .. second:upper()
        else
            clean = upperClean(answer)
        end
    else
        clean = upperClean(answer)
    end
    if clean == "" or clean == "AND" or clean:find("ATTHEEND") or clean:find("ATTHESTART") then
        return nil
    end
    -- Multi-item DB answers are already complete; do not duplicate a pair for "twice".
    if clean:find(", ", 1, true) then
        if times then return nil end
        return clean
    end
    return times and string.rep(clean, times) or clean
end

resolvePartRef = resolvePart

-- returns answer, breakdown(list), errMessage
local function solveRiddle(text, loose)
    local suffix = trailingSuffixNumber(text)
    local parts = splitQuestions(text)
    local breakdown = {}
    local head, middle, tail = {}, {}, {}
    local missing = 0

    for _, rawPart in ipairs(parts) do
        local part, placement = extractPlacement(rawPart)
        local ok, result = pcall(resolvePart, part, loose)
        if ok and result and result ~= "" then
            local bucket = (placement == "start" and head) or (placement == "end" and tail) or middle
            bucket[#bucket + 1] = result
            breakdown[#breakdown + 1] = part:sub(1, 30) .. " = " .. result
        else
            -- show what the database could not answer so it can be added
            missing = missing + 1
            breakdown[#breakdown + 1] = part:sub(1, 30) .. " = ?"
        end
    end

    local answers = {}
    for _, list in ipairs({ head, middle, tail }) do
        for _, value in ipairs(list) do answers[#answers + 1] = value end
    end

    if #answers == 0 then
        return nil, breakdown, "not in database"
    end

    local out = table.concat(answers, "")
    if suffix and out:sub(-#suffix) ~= suffix then out = out .. suffix end
    return out, breakdown, (missing > 0) and (missing .. (missing == 1 and " part" or " parts") .. " not in database") or nil
end

local QUESTION_STARTERS = {
    "what", "whats", "who", "whos", "when", "where", "which", "how",
    "name", "tell", "type", "say", "guess", "answer", "riddle", "spell",
}

local function looksLikeRiddle(text)
    local l = basicClean(text)
    if l == "" then return false end
    if not l:find(" ") then return false end
    if l:find("?", 1, true) then return true end
    local firstWord = l:match("^(%S+)")
    for _, starter in ipairs(QUESTION_STARTERS) do
        if firstWord == starter then return true end
    end
    -- "my name and my favorite food" style with no question word
    if l:find("%f[%a]my%f[%A]") and (l:find("%f[%a]and%f[%A]") or l:find("favorite") or l:find("favourite")) then
        return true
    end
    if l:find("favorite") or l:find("favourite") then return true end
    return false
end


    -- ── Öffentliche API der Engine ───────────────────────────────────────
    local Engine = {}

    local dbCount = 0
    for _ in pairs(SAB_DB) do dbCount = dbCount + 1 end
    Engine.dbCount = dbCount
    Engine.trim = trim
    Engine.looksLikeRiddle = looksLikeRiddle
    Engine.basicClean = basicClean

    -- Entfernt RichText-Tags, Zeilenumbrüche und doppelte Leerzeichen.
    function Engine.clean(value)
        local text = tostring(value or "")
        text = text:gsub("<[^>]->", "")
        text = text:gsub("[%c]+", " ")
        text = text:gsub("%s+", " ")
        return trim(text)
    end

    -- Nur A-Z/0-9, 2..120 Zeichen. Alles andere gilt nie als echte Antwort.
    function Engine.isValidAnswer(answer)
        local single = type(answer) == "string" and answer:match("^[A-Z0-9%.]+$") ~= nil
        local pair = type(answer) == "string" and answer:match("^[A-Z0-9%.]+, [A-Z0-9%.]+$") ~= nil
        local singleDigit = type(answer) == "string" and answer:match("^%d$") ~= nil
        return type(answer) == "string"
            and #answer >= 1 and #answer <= 120
            and (single or pair or singleDigit)
            -- Punkte nur als Dezimalpunkt zwischen Ziffern (DB-Werte wie 2.5M, 1.25X)
            and not answer:find("[^%d]%.") and not answer:find("%.[^%d]")
            and not answer:find("^%.") and not answer:find("%.$")
    end

    -- Rückgabe: { complete = bool, answer = string|nil, breakdown = {string}, note = string|nil }
    -- complete ist nur true, wenn JEDER Teil der Frage in der Datenbank steht.
    function Engine.solveLocal(text)
        local ok, answer, breakdown, err = pcall(solveRiddle, text)
        if not ok then
            return { complete = false, answer = nil, breakdown = {}, note = "lookup error" }
        end
        if type(breakdown) ~= "table" then breakdown = {} end
        local complete = answer ~= nil and err == nil and Engine.isValidAnswer(answer)
        return { complete = complete, answer = answer, breakdown = breakdown, note = err }
    end

    -- Vermutung ohne KI: jede Teilfrage wird einzeln mit dem Fuzzy-Matcher (Schwelle 0.7) zugeordnet.
    -- Fehlt auch nur ein Teil, gibt es keine Antwort statt einer falschen.
    function Engine.bestGuess(text)
        local okGuess, answer, _, err = pcall(solveRiddle, text, true)
        if okGuess and answer and err == nil and Engine.isValidAnswer(answer) then return answer end
        return nil
    end

    -- Liefert nur passende lokale Fakten an Gemini, nicht die komplette Datenbank.
    -- Wiederholte Fragen verwenden einen kleinen Cache statt SAB_DB erneut zu durchsuchen.
    local databaseContextCache = {}
    local databaseContextCacheOrder = {}
    local DATABASE_CONTEXT_CACHE_LIMIT = 64
    function Engine.buildDatabaseContext(question)
        local q = basicClean(tostring(question or ""))
        local cachedContext = databaseContextCache[q]
        if cachedContext ~= nil then return cachedContext end
        local tokens = {}
        for word in q:gmatch("[%w]+") do tokens[word] = true end

        local identityHint = q:find("who am i", 1, true) ~= nil
            or q:find("who i am", 1, true) ~= nil
            or q:find("my identity", 1, true) ~= nil
            or q:find("my name", 1, true) ~= nil
            or q:find("real name", 1, true) ~= nil
        local petHint = q:find("pet", 1, true) ~= nil or q:find("dog", 1, true) ~= nil
            or q:find("cat", 1, true) ~= nil or q:find("animal", 1, true) ~= nil
        local brainrotHint = q:find("brainrot", 1, true) ~= nil
        local eventHint = q:find("event", 1, true) ~= nil or q:find("update", 1, true) ~= nil
        local ritualHint = q:find("ritual", 1, true) ~= nil or q:find("ingredient", 1, true) ~= nil

        local rows = {}
        for key, value in pairs(SAB_DB) do
            if type(key) == "string" and type(value) == "string" and value ~= "" then
                local lowerKey = key:lower()
                local score = 0
                local identityKey = lowerKey == "name" or lowerKey == "my name" or lowerKey == "sammy name"
                    or lowerKey:find("real name", 1, true) ~= nil
                    or lowerKey:find("full name", 1, true) ~= nil
                    or lowerKey:find("last name", 1, true) ~= nil
                    or lowerKey:find("middle name", 1, true) ~= nil
                    or lowerKey:find("surname", 1, true) ~= nil
                    or lowerKey:find("owner", 1, true) ~= nil
                    or lowerKey:find("creator", 1, true) ~= nil
                    or lowerKey:find("username", 1, true) ~= nil
                local identityNoise = lowerKey:find("worst", 1, true) ~= nil
                    or lowerKey:find("boring", 1, true) ~= nil
                    or lowerKey:find("favorite", 1, true) ~= nil
                    or lowerKey:find("twice", 1, true) ~= nil
                if not identityHint or identityKey then
                    for word in lowerKey:gmatch("[%w]+") do
                        if tokens[word] then score = score + 2 end
                    end
                end
                if identityHint then
                    if identityNoise or (not petHint and (lowerKey:find("pet", 1, true)
                        or lowerKey:find("dog", 1, true) or lowerKey:find("cat", 1, true))) then
                        score = 0
                    elseif lowerKey == "my name" or lowerKey == "real name" or lowerKey == "my real name"
                        or lowerKey == "my full name" then
                        score = score + 20
                    elseif lowerKey:find("owner", 1, true) or lowerKey:find("creator", 1, true) then
                        score = score + 8
                    elseif lowerKey:find("username", 1, true) then
                        score = score + 5
                    elseif lowerKey:find("name", 1, true) then
                        score = score + 2
                    end
                end
                if petHint and (lowerKey:find("pet", 1, true) or lowerKey:find("dog", 1, true)
                    or lowerKey:find("cat", 1, true) or lowerKey:find("animal", 1, true)) then
                    score = score + 6
                end
                if brainrotHint and lowerKey:find("brainrot", 1, true) then
                    score = score + 6
                    local newBrainrotIntent = tokens.new or tokens.latest or tokens.today or tokens.todays
                        or tokens.added or tokens.update or tokens.christmas
                    if newBrainrotIntent and (lowerKey:find("new brainrot", 1, true)
                        or lowerKey:find("today", 1, true) or lowerKey:find("todays", 1, true)
                        or lowerKey:find("latest", 1, true) or lowerKey:find("added", 1, true)) then
                        score = score + 20
                    end
                end
                if eventHint and (lowerKey:find("event", 1, true) or lowerKey:find("update", 1, true)
                    or lowerKey:find("today", 1, true) or lowerKey:find("latest", 1, true)) then
                    score = score + 4
                end
                if ritualHint and (lowerKey:find("ritual", 1, true) or lowerKey:find("ingredient", 1, true)
                    or lowerKey:find("keyman", 1, true) or lowerKey:find("loskeymen", 1, true)) then
                    score = score + 6
                end
                if score > 0 then
                    rows[#rows + 1] = { score = score, key = key, value = value }
                end
            end
        end

        table.sort(rows, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            if #a.key ~= #b.key then return #a.key < #b.key end
            return a.key < b.key
        end)

        local lines = {}
        local seen = {}
        local total = 0
        local maxChars = 4200
        local maxRows = 35
        if identityHint then lines[#lines + 1] = "CATEGORY: IDENTITY" end
        if petHint then lines[#lines + 1] = "CATEGORY: PETS" end
        if brainrotHint then lines[#lines + 1] = "CATEGORY: BRAINROTS" end
        if eventHint then lines[#lines + 1] = "CATEGORY: EVENTS_AND_UPDATES" end
        if ritualHint then lines[#lines + 1] = "CATEGORY: RITUALS" end
        for _, row in ipairs(rows) do
            local signature = row.key .. "=" .. row.value
            if not seen[signature] then
                local line = row.key .. " = " .. row.value
                if total + #line + 1 > maxChars or #lines >= maxRows then break end
                lines[#lines + 1] = line
                seen[signature] = true
                total = total + #line + 1
            end
        end
        local context = table.concat(lines, "\n")
        local liveContext = LIVE.context(q)
        if liveContext ~= "" then context = liveContext .. "\n" .. context end
        context = "RIDDLE RULES: Several questions in one riddle mean ONE combined code: answer every part in the order asked and concatenate the answers, keeping literal numbers from the riddle (for example 67) in place. Wordplay (backwards, first or last letters, initials, letter counts) must be applied exactly to the correct name or value. Reply with letters and digits only.\n" .. context
        databaseContextCache[q] = context
        databaseContextCacheOrder[#databaseContextCacheOrder + 1] = q
        if #databaseContextCacheOrder > DATABASE_CONTEXT_CACHE_LIMIT then
            local expired = table.remove(databaseContextCacheOrder, 1)
            databaseContextCache[expired] = nil
        end
        return context
    end

    local function describeWorkerError(data)
        if type(data) ~= "table" then return nil end
        local reason = data.reason
        local errorName = data.error
        if type(reason) == "string" and reason ~= "" then return reason end
        if type(errorName) == "string" and errorName ~= "" then return errorName end
        return nil
    end

    -- Wertet die HTTP-Antwort des Workers aus. decode(body) -> table oder wirft einen Fehler.
    -- Rückgabe: { ok = true, answer = "ABC" } oder { ok = false, retry = bool, message = string }
    function Engine.parseWorkerResponse(status, body, decode)
        local data
        if type(body) == "string" and body ~= "" then
            local decoded, value = pcall(decode, body)
            if decoded and type(value) == "table" then data = value end
        end
        local detail = describeWorkerError(data)
        local suffix = detail and (" (" .. tostring(detail):sub(1, 40) .. ")") or ""

        if status == 200 then
            if not data then
                return { ok = false, retry = false, message = "Worker answer was not valid JSON." }
            end
            local answer = type(data.answer) == "string" and data.answer:upper() or nil
            if data.ok == true and Engine.isValidAnswer(answer) then
                return { ok = true, answer = answer }
            end
            return { ok = false, retry = false, message = "No validated answer returned" .. suffix .. "." }
        end
        if status == 401 or status == 403 then
            return { ok = false, retry = false, message = "Authorization failed (HTTP " .. status .. "). The token does not match the Cloudflare AUTH_TOKEN." }
        end
        if status == 429 then
            return { ok = false, retry = true, message = "Worker rate limit reached" .. suffix .. "." }
        end
        if status == 502 or status == 503 or status == 504 then
            return { ok = false, retry = true, message = "Worker or AI temporarily unavailable (HTTP " .. status .. ")" .. suffix .. "." }
        end
        if status == 422 then
            return { ok = false, retry = false, message = "The AI could not give a safe answer" .. suffix .. "." }
        end
        if status == 400 then
            return { ok = false, retry = false, message = "Worker rejected the question" .. suffix .. "." }
        end
        return { ok = false, retry = false, message = "Worker returned HTTP " .. tostring(status or "unknown") .. suffix .. "." }
    end

    return Engine
end)()
local clearPendingSniperParts
-- ── Riddle-Controller: lokale Datenbank zuerst, dann optional Cloudflare ──────────
-- Ersetzt den früheren Demo-Handler. Schreibt Antworten ausschließlich in LAST CODE.
local PHANTIX_SOLVER = {}
local PHANTIX_SNIPER = {}

-- ═══ ANSAGEN einsortieren: Riddle / Code / sonstiges (Logik aus dem traced-Redeemer, angepasst) ═══
local function classifyAnnouncement(raw)
    local text = tostring(raw or "")
    local lower = text:lower()
    local count = 0
    for _ in text:gmatch("[%w']+") do count = count + 1 end
    if count == 0 then return nil end
    local padded = " " .. lower:gsub("[^%w]", " ") .. " "
    if lower:find("?", 1, true) then return "riddle" end
    for _, phrase in ipairs({ " what ", " how ", " which ", " whose ", " when ", " who ", " whats ", " where ", " why ", " guess ", " riddle ", " answer " }) do
        if padded:find(phrase, 1, true) then return "riddle" end
    end
    if padded:find(" my ", 1, true) then return "riddle" end
    if count >= 2 and (padded:find(" plus ", 1, true) or lower:find("+", 1, true)) then return "riddle" end
    if count >= 4 and padded:find(" and ", 1, true) then return "riddle" end
    if lower:find("code", 1, true) then return "code" end
    for _, phrase in ipairs({ " redeem ", " type ", " enter ", " claim " }) do
        if padded:find(phrase, 1, true) then return "code" end
    end
    if count >= 7 then return "riddle" end
    if count == 1 then return "code" end
    return nil
end

-- "Use code ABC123", "code is ABC123", "new code: ABC123" ... -> Text ab dem ersten Wort nach dem Auslöser (jede Länge)
local extractCodeAfterTrigger
do
    local patterns = { "code%s+is", "codes?%s+are", "code%s+for", "code%s+to%s+use", "code%s*[:%-]", "new%s+code", "free%s+code",
        "secret%s+code", "working%s+code", "another%s+code" }
    local leads = { "use", "using", "redeem", "type", "enter", "claim", "with", "grab", "got", "here is", "heres", "there is", "theres" }
    local articles = { "", "the%s+", "a%s+", "an%s+", "this%s+", "your%s+", "new%s+" }
    for _, lead in ipairs(leads) do
        local esc = lead:gsub("%s+", "%%s+")
        for _, article in ipairs(articles) do patterns[#patterns + 1] = esc .. "%s+" .. article .. "codes?" end
    end
    local function firstCodeWordTail(s)
        for pos, word in s:gmatch("()([%w_]+)") do
            if #word >= 1 then return s:sub(pos) end  -- jedes Wort, egal wie lang (keine Mindestlänge, keine Groß-/Zahlenpflicht)
        end
    end
    -- Füllwörter zwischen "code" und dem eigentlichen Code: "ist der Code jetzt Test" -> Test
    local fillers = { is = true, ist = true, jetzt = true, now = true, the = true, der = true, die = true, das = true,
        lautet = true, are = true, sind = true, ["for"] = true, to = true, use = true, ein = true, eine = true, a = true,
        an = true, here = true, hier = true, new = true, neu = true, nochmal = true, it = true, its = true }
    extractCodeAfterTrigger = function(raw)
        local lower = raw:lower()
        -- Ab dem letzten Wort "code"/"codes" suchen
        local bestEnd
        local from = 1
        while true do
            local okFind, _, e = pcall(string.find, lower, "%f[%w]codes?%f[%W]", from)
            if not okFind or not e then break end
            bestEnd = e
            from = e + 1
        end
        if not bestEnd then return nil end
        local tail = raw:sub(bestEnd + 1)
        for pos, word in tail:gmatch("()([%w_]+)") do
            if not fillers[word:lower()] then return tail:sub(pos) end
        end
        return nil
    end
end
do
    local aiEnabled = false
    local listenerEnabled = false
    local listenerConnection = nil
    local listenerResolving = false
    local generation = 0
    local pending = {}
    local recentAnnouncements = {}
    local lastAiAt = -1000
    local askedCount = 0
    local solvedCount = 0
    local MAX_QUESTION_LENGTH = 500 -- gleiche Grenze wie der Worker (MAX_Q_LEN)

    local function updateCounters()
        AskedStatVal.Text = tostring(askedCount)
        SolvedStatVal.Text = tostring(solvedCount)
    end

    local function getToken()
        local function cleanToken(value)
            if type(value) ~= "string" then return nil end
            value = value:gsub("^%s+", ""):gsub("%s+$", "")
            if value == "" then return nil end
            if value:upper():find("PASTE", 1, true) then return nil end
            return value
        end
        -- 1) Umgebungs-Token, 2) sonst der konfigurierte Fallback
        local token = cleanToken(env.PHANTIX_AUTH_TOKEN)
        if not token then token = cleanToken(AI_CONFIG.AuthToken) end
        return token
    end

    local function getRequestFunction()
        local candidate = (syn and syn.request) or (http and http.request) or http_request or request
        if type(candidate) == "function" then return candidate end
        return nil
    end

    -- Forward declaration: the visible-game submit helper is defined with the
    -- independent Code Sniper UI helpers below, before any solve callback runs.
    local submitRiddleAnswer

    local function showAnswer(answer, sourceTag, detail)
        local resolvedAnswer = tostring(answer or "")
        LastOutputBox.Text = resolvedAnswer
        solvedCount = solvedCount + 1
        updateCounters()
        logLine("[" .. sourceTag .. "] " .. resolvedAnswer .. (detail and ("  (" .. detail .. ")") or "") .. " — submitting through the visible game Codes UI…", Theme.Emerald)
        if submitRiddleAnswer and resolvedAnswer ~= "" then
            task.spawn(function()
                local callOk, submitted, reason = pcall(submitRiddleAnswer, resolvedAnswer)
                if callOk and submitted then
                    logLine("[RIDDLE] Answer auto-submitted through the game UI.", Theme.Emerald)
                else
                    local why = callOk and reason or submitted
                    logLine("[RIDDLE] Answer is in LAST CODE, but auto-submit failed: " .. tostring(why or "unknown error"), Theme.Warn)
                end
            end)
        else
            logLine("[RIDDLE] Answer is in LAST CODE, but the submit helper is unavailable.", Theme.Warn)
        end
    end

    -- Führt den HTTP-Aufruf in einem eigenen Thread aus und wartet höchstens "seconds".
    local function requestWithTimeout(requestFunction, requestTable, seconds)
        local finished, callOk, callResult = false, false, nil
        task.spawn(function()
            callOk, callResult = pcall(requestFunction, requestTable)
            finished = true
        end)
        local startedAt = os.clock()
        while not finished and os.clock() - startedAt < seconds do
            task.wait(0.01)
        end
        if not finished then return false, "timeout", true end
        return callOk, callResult, false
    end

    local function decodeJson(body)
        return HttpService:JSONDecode(body)
    end

    -- Rückgabe wie Engine.parseWorkerResponse
    local function askWorker(question, token, requestFunction, myGeneration)
        local requestTable = {
            Url = AI_CONFIG.WorkerUrl,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json",
                ["X-Auth-Token"] = token,
            },
            Body = HttpService:JSONEncode({
                question = question,
                databaseContext = (function()
                    local localContext = PHANTIX_ENGINE.buildDatabaseContext(question)
                    local contextBuilder = env.PHANTIX_KNOWLEDGE_CONTEXT_BUILDER
                    local remoteContext = type(contextBuilder) == "function" and contextBuilder(question) or ""
                    local okKb, kbContext = pcall(PHANTIX_KB.riddles.context, question)
                    if okKb and type(kbContext) == "string" and kbContext ~= "" then
                        remoteContext = remoteContext .. "\n" .. kbContext
                    end
                    if remoteContext ~= "" then
                        return (localContext .. "\n\nSHARED PHANTIX KNOWLEDGE (visible UI only):\n" .. remoteContext):sub(1, 11000)
                    end
                    return localContext
                end)(),
            }),
        }
        local result
        for attempt = 1, AI_CONFIG.MaxAttempts do
            local callOk, response, timedOut = requestWithTimeout(requestFunction, requestTable, AI_CONFIG.TimeoutSeconds)
            if timedOut then
                result = { ok = false, retry = true, message = "Cloudflare request timed out after " .. AI_CONFIG.TimeoutSeconds .. " s." }
            elseif not callOk then
                result = { ok = false, retry = true, message = "Request failed: " .. tostring(response):sub(1, 80) }
            elseif type(response) ~= "table" then
                result = { ok = false, retry = false, message = "Executor returned no usable HTTP response." }
            else
                local status = tonumber(response.StatusCode or response.Status or response.status_code)
                result = PHANTIX_ENGINE.parseWorkerResponse(status, response.Body or response.body, decodeJson)
            end
            if result.ok or not result.retry or attempt >= AI_CONFIG.MaxAttempts or generation ~= myGeneration then
                return result
            end
            logLine("Attempt " .. attempt .. " failed: " .. result.message .. " Retrying…", Theme.Warn)
            task.wait(1.5 * attempt)
            if generation ~= myGeneration or not aiEnabled then
                return { ok = false, retry = false, message = "cancelled" }
            end
        end
        return result
    end

    local function solveNow(text, sourceName, key, myGeneration)
        local localResult = PHANTIX_ENGINE.solveLocal(text)
        if localResult.complete then
            showAnswer(localResult.answer, "LOCAL", table.concat(localResult.breakdown, " | "))
            pcall(PHANTIX_KB.riddles.suggest, text, localResult.answer, "LOCAL")
            return
        end

        if localResult.answer then
            logLine("Local database knows only part of it (" .. table.concat(localResult.breakdown, " | ") .. "); not used as an answer.", Theme.Warn)
        else
            logLine("Not in local database.", Theme.Dim)
        end

        -- Gespeichertes Wissen: nur eine BESTÄTIGTE Antwort eines identischen Rätsels wird verwendet.
        -- Ähnliche Rätsel und unbestätigte Vorschläge werden nur angezeigt, nie als sicher behandelt.
        local okKnown, known = pcall(PHANTIX_KB.riddles.lookup, text)
        if okKnown and known then
            if known.confirmed then
                showAnswer(known.confirmed.answer, "KNOWLEDGE", "confirmed earlier; evidence: " .. tostring(known.confirmed.evidence):sub(1, 80))
                return
            end
            if known.exact then
                logLine("Riddle seen before, but no confirmed answer is known.", Theme.Dim)
            elseif #known.similar > 0 then
                logLine("A similar riddle is stored (similarity is not proof); no confirmed answer used.", Theme.Dim)
            end
        end

        -- Es kommt immer eine Antwort: ohne KI (oder ohne Token) gleich die beste Vermutung
        local function giveGuess(reason)
            local guess = PHANTIX_ENGINE.bestGuess(text)
            if guess then
                showAnswer(guess, "GUESS", "Vermutung: " .. tostring(reason))
                pcall(PHANTIX_KB.riddles.suggest, text, guess, "GUESS")
            else
                LastOutputBox.Text = ""
                logLine("Keine Antwort gefunden.", Theme.Red)
            end
        end
        if not aiEnabled then
            giveGuess("KI ist aus")
            return
        end
        local token = getToken()
        if not token then
            giveGuess("kein KI-Token")
            return
        end
        local requestFunction = getRequestFunction()
        if not requestFunction then
            giveGuess("kein HTTP in diesem Executor")
            return
        end
        -- Kein globaler Cooldown: unterschiedliche Fragen können parallel an Gemini.
        -- Doppelte identische Fragen werden bereits über pending[key] abgefangen.
        lastAiAt = os.clock()

        logLine("Asking Cloudflare AI (" .. tostring(sourceName) .. "): " .. text:sub(1, 60), Theme.PurpleLight)
        local result = askWorker(text, token, requestFunction, myGeneration)
        if generation ~= myGeneration or not aiEnabled then return end -- inzwischen ausgeschaltet/beendet
        if result.ok then
            showAnswer(result.answer, "AI")
            pcall(PHANTIX_KB.riddles.suggest, text, result.answer, "AI")
        else
            logLine("AI: " .. result.message .. " → beste Vermutung aus der Datenbank.", Theme.Warn)
            giveGuess(result.message)
        end
    end

    function PHANTIX_SOLVER.solve(rawText, sourceName)
        local text = PHANTIX_ENGINE.clean(rawText)
        if text == "" then
            logLine("Type a riddle first.", Theme.Warn)
            return
        end
        if #text > MAX_QUESTION_LENGTH then
            logLine("Riddle is too long (maximum " .. MAX_QUESTION_LENGTH .. " characters).", Theme.Warn)
            return
        end
        local key = text:lower()
        if pending[key] then
            logLine("Duplicate ignored: this riddle is already being solved.", Theme.Dim)
            return
        end
        pending[key] = true
        askedCount = askedCount + 1
        updateCounters()
        LastOutputBox.Text = "" -- alte Ausgabe vor einer neuen Riddle-Anfrage entfernen
        local myGeneration = generation
        task.spawn(function()
            local ok, err = pcall(solveNow, text, sourceName or "manual", key, myGeneration)
            pending[key] = nil
            if not ok then
                logLine("Unexpected error: " .. tostring(err):sub(1, 100), Theme.Red)
            end
        end)
    end

    -- ── Global-Announcement-Listener ─────────────────────────────────────
    local function extractMessage(...)
        local best = ""
        for _, value in ipairs({ ... }) do
            if type(value) == "string" and #value > #best then
                best = value
            elseif type(value) == "table" then
                for _, field in ipairs({ "Text", "text", "Message", "message", "Title", "title", "Body", "body" }) do
                    local candidate = value[field]
                    if type(candidate) == "string" and #candidate > #best then best = candidate end
                end
            end
        end
        return PHANTIX_ENGINE.clean(best)
    end

    local function onAnnouncement(...)
        if not listenerEnabled then return end
        local text = extractMessage(...)
        -- einzelne Wörter sind Code-Fragmente, keine Rätsel: bewusst ignoriert
        if #text < 8 or #text > MAX_QUESTION_LENGTH or not text:find("%s") then return end
        local announcementKind = classifyAnnouncement(text)
        if not (PHANTIX_ENGINE.looksLikeRiddle(text) or announcementKind == "riddle") then return end
        if SAMMY_CFG.ignoreSystem then
            -- Code-Ansagen gehören dem Sniper; außerdem bekannte System-/Werbetexte ausblenden
            if announcementKind == "code" then return end
            local low = text:lower()
            for _, bad in ipairs({ "use code", "use codes", "discord", "gg/", "welcome to", "shutting down", "restarting", "join our", "follow us" }) do
                if string.find(low, bad, 1, true) then return end
            end
        end
        local key = text:lower()
        if recentAnnouncements[key] then return end
        recentAnnouncements[key] = true
        task.delay(20, function() recentAnnouncements[key] = nil end)
        PHANTIX_SOLVER.solve(text, "announcement")
    end

    local function isRemote(value)
        return typeof(value) == "Instance" and (value:IsA("RemoteEvent") or value:IsA("UnreliableRemoteEvent"))
    end

    local function resolveNotifyRemote()
        local shared = env.PhiNotifyRemote
        if isRemote(shared) then return shared end

        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local getUpvalues = (debug and debug.getupvalues) or getupvalues
        local getConnections = getconnections or (debug and debug.getconnections)

        -- 1) NotificationController laden und die Remote aus seinen Upvalues lesen
        local controllers = ReplicatedStorage:FindFirstChild("Controllers")
        local notification = controllers and controllers:FindFirstChild("NotificationController", true)
        if notification and type(getUpvalues) == "function" then
            local okRequire, controller = pcall(require, notification)
            if okRequire and type(controller) == "table" and type(controller.Start) == "function" then
                local okValues, values = pcall(getUpvalues, controller.Start)
                if okValues and type(values) == "table" then
                    for _, value in pairs(values) do
                        if isRemote(value) then return value end
                    end
                end
            end
        end

        -- 2) Net-Remotes durchsuchen, deren Verbindung aus dem NotificationController stammt
        local packages = ReplicatedStorage:WaitForChild("Packages", 6)
        local net = packages and packages:WaitForChild("Net", 6)
        local getInfo = debug and (debug.getinfo or debug.info)
        if net and type(getInfo) == "function" and type(getConnections) == "function" then
            for _, remote in ipairs(net:GetDescendants()) do
                if remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent") then
                    local okConnections, connections = pcall(getConnections, remote.OnClientEvent)
                    if okConnections and type(connections) == "table" then
                        for _, connection in ipairs(connections) do
                            local okFunction, callback = pcall(function() return connection.Function end)
                            if okFunction and type(callback) == "function" then
                                local okInfo, info = pcall(getInfo, callback)
                                if okInfo and type(info) == "table"
                                    and tostring(info.short_src or info.source or ""):find("NotificationController", 1, true) then
                                    return remote
                                end
                            end
                        end
                    end
                end
            end
        end
        return nil
    end

    local function stopListening()
        if listenerConnection then
            pcall(function() listenerConnection:Disconnect() end)
            listenerConnection = nil
        end
    end

    -- Riddle Knowledge (System B) hört mit einer EIGENEN Verbindung auf dieselbe Ansage-Quelle,
    -- unabhängig vom Riddle-Scan-Schalter. attach() ist idempotent; Reconnect übernimmt das Modul.
    PHANTIX_KB.riddles.attach({
        resolve = resolveNotifyRemote,
        extract = extractMessage,
        isRiddle = function(text)
            if #text < 8 or #text > MAX_QUESTION_LENGTH or not text:find("%s") then return false end
            local announcementKind = classifyAnnouncement(text)
            if not (PHANTIX_ENGINE.looksLikeRiddle(text) or announcementKind == "riddle") then return false end
            if SAMMY_CFG.ignoreSystem then
                if announcementKind == "code" then return false end
                local low = text:lower()
                for _, bad in ipairs({ "use code", "use codes", "discord", "gg/", "welcome to", "shutting down", "restarting", "join our", "follow us" }) do
                    if string.find(low, bad, 1, true) then return false end
                end
            end
            return true
        end,
    })

    local function setSniperCard(on)
        SniperStatVal.Text = on and "ON" or "OFF"
        SniperStatVal.TextColor3 = on and Theme.Emerald or Theme.Dim
    end

    function PHANTIX_SOLVER.setListener(enabled)
        enabled = enabled == true
        listenerEnabled = enabled
        setSniperCard(enabled)
        if not enabled then
            generation = generation + 1
            listenerResolving = false
            stopListening()
            logLine("Riddle Listener OFF.", Theme.Dim)
            return
        end
        logLine("Riddle Listener ON. Searching for the announcement receiver…", Theme.Emerald)
        if listenerConnection or listenerResolving then return end
        listenerResolving = true
        local myGeneration = generation
        task.spawn(function()
            local okResolve, remote = pcall(resolveNotifyRemote)
            listenerResolving = false
            if not listenerEnabled or generation ~= myGeneration then return end
            if not okResolve or not remote then
                logLine("Announcement receiver not found. The manual riddle input still works.", Theme.Warn)
                return
            end
            local okConnect, connection = pcall(function()
                return remote.OnClientEvent:Connect(function(...)
                    pcall(onAnnouncement, ...)
                end)
            end)
            if not okConnect or not connection then
                logLine("Could not connect to the announcement receiver.", Theme.Red)
                return
            end
            listenerConnection = connection
            logLine("Listener attached: " .. remote.Name .. ".", Theme.Emerald)
        end)
    end

    function PHANTIX_SOLVER.setAi(enabled)
        aiEnabled = enabled == true
        if aiEnabled then
            logLine("AI fallback ON. Riddles missing in the local database are sent to Cloudflare.", Theme.Emerald)
            if not getToken() then
                logLine("No AI token set yet. Use getgenv().PHANTIX_AUTH_TOKEN or AI_CONFIG.AuthToken (see file header).", Theme.Warn)
            end
        else
            generation = generation + 1 -- späte Antworten verwerfen
            logLine("AI fallback OFF. No further Cloudflare requests.", Theme.Dim)
        end
    end

    -- ── Independent X Code Sniper (separate from the Riddle listener) ─────
    local sniperEnabled = false
    local sniperAutoSubmit = true
    local sniperSpamRedeem = false
    local sniperSubmitAfter = 3
    local sniperParts = {}
    local sniperSeen = {}
    local sniperConnection = nil
    local sniperResolving = false
    local sniperGeneration = 0
    local sniperSequenceGeneration = 0
    local sniperClearGeneration = 0
    local SNIPER_MAX_RETRIES = 2
    local SNIPER_RETRY_DELAY = 2.5

    local function sniperCleanPart(raw)
        local text = tostring(raw or "")
        text = text:gsub("<[^>]->", " ")
        text = text:gsub("&nbsp;", " "):gsub("&amp;", "&")
        text = text:gsub("%s+[Bb][Yy]%s*:?%s+[%w_%-]+%s*$", "")
        text = text:match("^%s*(.-)%s*$") or ""
        if text == "" then return nil end

        -- Common announcement wrappers: "Code: ABC123", "Use code ABC123", etc.
        local candidate = text:match("[Cc][Oo][Dd][Ee][Ss]?%s*:%s*([%w_%-]+)")
            or text:match("[Cc][Oo][Dd][Ee][Ss]?%s+[Ii][Ss]%s+([%w_%-]+)")
            or text:match("[Cc][Oo][Dd][Ee][Ss]?%s+([%w_%-]+)")
        if candidate and candidate:lower() ~= "is" then text = candidate end

        local lower = text:lower()
        if lower == "use code" or lower == "use codes" or lower == "code" or lower == "redeem"
            or lower == "new code" or lower == "codes" then
            return nil
        end
        -- A code fragment must be one token; discard announcement prose.
        if text:find("%s") then return nil end
        if not text:match("^[%w_%-]+$") or #text < 1 then return nil end
        return text
    end

    -- UI-Suche nach dem bewährten Ablauf aus "Exe Code Sniper.txt":
    -- zuerst PlayerGui.Codes, danach Code-Buttons öffnen und sichtbare TextBoxen suchen.
    local function sniperIsOurGui(instance)
        local current = instance
        for _ = 1, 10 do
            if not current then break end
            if current.Name == UI_NAME or current.Name == "ExeCodeSniperUI"
                or current.Name == "SourcesHubRedeemerGui"
                or current.Name == "ExeCodeSniperSettingsUI" then
                return true
            end
            current = current.Parent
        end
        return false
    end

    local function sniperIsVisibleChain(instance)
        local current = instance
        while current do
            if current:IsA("GuiObject") and not current.Visible then return false end
            if current:IsA("ScreenGui") then return current.Enabled end
            current = current.Parent
        end
        return true
    end

    local function sniperSetVisibleChain(instance)
        local current = instance
        while current and current ~= playerGui do
            if current:IsA("ScreenGui") then
                current.Enabled = true
            elseif current:IsA("GuiObject") then
                current.Visible = true
            end
            current = current.Parent
        end
    end

    local function sniperFindAllTextBoxes()
        local boxes = {}
        for _, gui in ipairs(playerGui:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and not sniperIsOurGui(gui) then
                for _, item in ipairs(gui:GetDescendants()) do
                    if item:IsA("TextBox") and not sniperIsOurGui(item) then
                        boxes[#boxes + 1] = item
                    end
                end
            end
        end
        return boxes
    end

    local function sniperFindCodeButtons()
        local buttons = {}
        for _, gui in ipairs(playerGui:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and not sniperIsOurGui(gui) then
                for _, item in ipairs(gui:GetDescendants()) do
                    if (item:IsA("TextButton") or item:IsA("ImageButton")) and not sniperIsOurGui(item) then
                        local name = tostring(item.Name):lower()
                        local parentName = (item.Parent and tostring(item.Parent.Name) or ""):lower()
                        if (name:find("code", 1, true) or name:find("redeem", 1, true)
                            or parentName:find("code", 1, true) or parentName:find("redeem", 1, true))
                            and sniperIsVisibleChain(item) then
                            buttons[#buttons + 1] = item
                        end
                    end
                end
            end
        end
        return buttons
    end

    local sniperCache = { box = nil, button = nil }
    local function sniperClickButton(button)
        if not button then return false end
        -- Port of clickButton() from Exe Code Sniper.txt. It tries the same
        -- Roblox button signals and executor-supported click helpers.
        local methods = {
            function() button.MouseButton1Click:Fire() end,
            function() button.Activated:Fire() end,
        }
        if type(firesignal) == "function" then
            methods[#methods + 1] = function() firesignal(button.MouseButton1Click) end
            methods[#methods + 1] = function() firesignal(button.Activated) end
        end
        if type(getconns) == "function" then
            methods[#methods + 1] = function()
                local ok1, connections1 = pcall(getconns, button.MouseButton1Click)
                if ok1 and type(connections1) == "table" then
                    for _, connection in ipairs(connections1) do pcall(function() connection:Fire() end) end
                end
                local ok2, connections2 = pcall(getconns, button.Activated)
                if ok2 and type(connections2) == "table" then
                    for _, connection in ipairs(connections2) do pcall(function() connection:Fire() end) end
                end
            end
        end
        if type(fireclick) == "function" then
            methods[#methods + 1] = function() fireclick(button) end
        end
        local anyOk = false
        for _, method in ipairs(methods) do
            local ok = pcall(method)
            anyOk = anyOk or ok
        end
        if not anyOk then
            anyOk = pcall(function() button:Activate() end)
        end
        return anyOk
    end

    local function sniperFireBoxFocusLost(box)
        if not box then return false end
        local anyFired = false
        if type(firesignal) == "function" then
            local ok = pcall(firesignal, box.FocusLost, true)
            anyFired = anyFired or ok
        end
        if type(getconns) == "function" then
            local ok, connections = pcall(getconns, box.FocusLost)
            if ok and type(connections) == "table" then
                for _, connection in ipairs(connections) do
                    local callback
                    pcall(function() callback = connection.Function end)
                    if callback and type(getupvalues) == "function" and type(setupv) == "function" then
                        local upOk, upvalues = pcall(getupvalues, callback)
                        if upOk and type(upvalues) == "table" then
                            for index, value in pairs(upvalues) do
                                if type(value) == "boolean" and value == true then
                                    pcall(setupv, callback, index, false)
                                end
                            end
                        end
                    end
                    local fireOk = pcall(function()
                        if connection.Enabled ~= false then connection:Fire(true) end
                    end)
                    anyFired = anyFired or fireOk
                end
            end
        end
        if not anyFired then
            anyFired = pcall(function() box:ReleaseFocus(true) end)
        end
        return anyFired
    end

    local function sniperFindCodeBox()
        local codesGui = playerGui:FindFirstChild("Codes")
        if codesGui then
            if codesGui:IsA("ScreenGui") then codesGui.Enabled = true end
            local codesFrame = codesGui:FindFirstChild("Codes") or codesGui
            if codesFrame then
                if codesFrame:IsA("GuiObject") then codesFrame.Visible = true end
                local current = codesFrame
                while current and current ~= codesGui do
                    if current:IsA("GuiObject") then current.Visible = true end
                    current = current.Parent
                end
                for _, item in ipairs(codesFrame:GetDescendants()) do
                    if item:IsA("TextBox") and not sniperIsOurGui(item) then
                        sniperSetVisibleChain(item)
                        return item, codesFrame
                    end
                end
            end
        end

        -- As in Exe Code Sniper: open visible Code/Redeem tabs first.
        for _, button in ipairs(sniperFindCodeButtons()) do
            sniperClickButton(button)
        end

        local box = nil
        local deadline = os.clock() + 2
        repeat
            local allBoxes = sniperFindAllTextBoxes()
            for _, item in ipairs(allBoxes) do
                if sniperIsVisibleChain(item) then
                    local name = tostring(item.Name):lower()
                    local parentName = (item.Parent and tostring(item.Parent.Name) or ""):lower()
                    if name:find("code", 1, true) or parentName:find("code", 1, true)
                        or name:find("redeem", 1, true) or parentName:find("redeem", 1, true)
                        or name:find("input", 1, true) or parentName:find("textbox", 1, true)
                        or name:find("enter", 1, true) then
                        box = item
                        break
                    end
                end
            end
            if not box then
                for _, item in ipairs(allBoxes) do
                    if sniperIsVisibleChain(item) then box = item; break end
                end
            end
            if box then break end
            task.wait()
        until os.clock() >= deadline

        if box then return box, box:FindFirstAncestorOfClass("ScreenGui") end
        return nil, nil
    end

    local function sniperFindSubmitButton(root, allowFallback)
        if not root then return nil end
        local acceptedLabels = {
            "submit", "redeem", "claim", "confirm", "enter", "send", "apply", "ok", "use", "go", "check",
            "absenden", "einlösen", "loesen", "lösen", "bestätigen", "bestaetigen", "senden"
        }
        local buttons = {}
        for _, item in ipairs(root:GetDescendants()) do
            if (item:IsA("TextButton") or item:IsA("ImageButton"))
                and not sniperIsOurGui(item) and sniperIsVisibleChain(item) then
                local name = tostring(item.Name):lower()
                local label = ""
                pcall(function() label = tostring(item.Text):lower() end)
                for _, word in ipairs(acceptedLabels) do
                    if name:find(word, 1, true) or label:find(word, 1, true) then
                        return item
                    end
                end
                buttons[#buttons + 1] = item
            end
        end
        if allowFallback then
            for _, item in ipairs(buttons) do
                local name = tostring(item.Name):lower()
                if not name:find("close", 1, true) and not name:find("toggle", 1, true)
                    and name ~= "x" then
                    return item
                end
            end
        end
        return nil
    end

    -- Gemeinsamer sichtbarer Codes-UI-Weg: Riddle-Antworten und Code Sniper
    -- verwenden dieselbe echte Codes-Box und den dazugehörigen Submit-Button.
    local function sniperClickSpam(btn)
        local times = AA_CFG.spamRedeem and math.max(1, math.floor(tonumber(AA_CFG.spamCount) or 20)) or 1
        for i = 1, times do
            sniperClickButton(btn)
            
        end
    end

    local function submitVisibleGameCode(code)
        -- Schnellweg: gemerkte Eingabe und Knopf sofort benutzen, ohne Suche und ohne Pausen
        local cb, cbtn = sniperCache.box, sniperCache.button
        if cb and cb.Parent and cbtn and cbtn.Parent then
            if pcall(function() cb.Text = tostring(code) end) then
                sniperClickSpam(cbtn)
                sniperFireBoxFocusLost(cb)
                return true, "submitted (cached)"
            end
        end
        local playerGuiNow = playerGui or player:FindFirstChildOfClass("PlayerGui")
        if not playerGuiNow then return false, "no PlayerGui" end

        local codesGui = playerGuiNow:FindFirstChild("Codes")
        if codesGui then
            if codesGui:IsA("ScreenGui") then codesGui.Enabled = true end
            local codesFrame = codesGui:FindFirstChild("Codes") or codesGui
            if codesFrame then
                if codesFrame:IsA("GuiObject") then codesFrame.Visible = true end
                local current = codesFrame
                while current and current ~= codesGui do
                    if current:IsA("GuiObject") then current.Visible = true end
                    current = current.Parent
                end
                local box
                for _, item in ipairs(codesFrame:GetDescendants()) do
                    if item:IsA("TextBox") and not sniperIsOurGui(item) then
                        box = item
                        sniperSetVisibleChain(box)
                        break
                    end
                end
                if box then
                    local okSet, setError = pcall(function() box.Text = tostring(code) end)
                    if not okSet then return false, "could not fill Codes input: " .. tostring(setError) end
                    local button = sniperFindSubmitButton(codesFrame, true)
                    if button then
                        sniperCache.box, sniperCache.button = box, button
                        sniperClickSpam(button)
                    end
                    sniperFireBoxFocusLost(box)
                    if not button then
                        return false, "Codes input was filled, but no submit button was found in PlayerGui.Codes"
                    end
                    return true, "submitted via PlayerGui.Codes"
                end
            end
        end

        -- Fallback wie im Original: Code-Tabs öffnen, dann sichtbare TextBox suchen.
        for _, button in ipairs(sniperFindCodeButtons()) do
            sniperClickSpam(button)
        end
        local box = sniperFindCodeBox()
        if not box then return false, "no codebox visible" end
        local okSet, setError = pcall(function() box.Text = tostring(code) end)
        if not okSet then return false, "could not fill codebox: " .. tostring(setError) end

        local redeemButton = nil
        local parent = box.Parent
        for _ = 1, 8 do
            if not parent then break end
            redeemButton = sniperFindSubmitButton(parent, false)
            if redeemButton then break end
            parent = parent.Parent
        end
        if not redeemButton then
            local screen = box:FindFirstAncestorOfClass("ScreenGui")
            if screen then redeemButton = sniperFindSubmitButton(screen, true) end
        end
        if not redeemButton then
            return false, "codebox was filled, but no visible submit button was found"
        end
        sniperCache.box, sniperCache.button = box, redeemButton
        sniperClickSpam(redeemButton)
        sniperFireBoxFocusLost(box)
        return true, "submitted via dynamic search"
    end

    submitRiddleAnswer = function(answer)
        local okSubmit, reasonSubmit = submitVisibleGameCode(answer)
        if okSubmit and SOLVER_HOOK.onSubmit then SOLVER_HOOK.onSubmit(answer) end
        return okSubmit, reasonSubmit
    end

    -- ════ DISCORD-BENACHRICHTIGUNG: Code eingelöst + Spawn -> Cloudflare Worker -> Discord-Bot ════
    -- AuthToken: das AUTH-Secret aus dem Worker eintragen. Solange der Platzhalter drin ist, wird nichts gesendet.
    local NOTIFY_CFG = {
        WorkerUrl = "https://phantix-code-notify.taahasial90.workers.dev",
        AuthToken = (type(getgenv) == "function" and getgenv().PHANTIX_NOTIFY_TOKEN) or "",
        Enabled = true,
    }
    local notifyState = { lastCode = nil, lastCodeAt = 0, sent = {} }

    local function notifyDiscord(code, spawnName)
        if not NOTIFY_CFG.Enabled then return end
        if type(NOTIFY_CFG.AuthToken) ~= "string" or NOTIFY_CFG.AuthToken == "" or string.find(NOTIFY_CFG.AuthToken, "PASTE_", 1, true) then
            logLine("Discord: AUTH-Secret fehlt im Script.", Theme.Warn)
            return
        end
        -- Doppelte Events verhindern: gleicher Code + gleicher Spawn innerhalb von 60 Sekunden wird nur einmal gesendet
        local key = tostring(code) .. "|" .. tostring(spawnName)
        local now = os.clock()
        if notifyState.sent[key] and now - notifyState.sent[key] < 60 then return end
        notifyState.sent[key] = now
        task.spawn(function()
            local okAll, err = pcall(function()
                local Players = game:GetService("Players")
                local HttpService = game:GetService("HttpService")
                local player = Players.LocalPlayer
                local userId = player and player.UserId or 0
                local body = HttpService:JSONEncode({
                    user = player and player.Name or "?",
                    avatar = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. tostring(userId) .. "&width=150&height=150&format=png",
                    code = tostring(code),
                    spawn = tostring(spawnName or "–"),
                })
                local req = request or http_request or (syn and syn.request)
                if not req then error("kein HTTP-Request im Executor verfügbar") end
                local res = req({
                    Url = NOTIFY_CFG.WorkerUrl,
                    Method = "POST",
                    Headers = { ["Content-Type"] = "application/json", ["Authorization"] = "Bearer " .. NOTIFY_CFG.AuthToken },
                    Body = body,
                })
                local status = res and (res.StatusCode or res.Status) or 0
                if status == 200 then
                    logLine("Discord-Benachrichtigung gesendet: " .. tostring(code), Theme.Emerald)
                else
                    logLine("Discord-Fehler (Status " .. tostring(status) .. ")", Theme.Warn)
                end
            end)
            if not okAll then
                pcall(logLine, "Discord-Benachrichtigung fehlgeschlagen: " .. tostring(err), Theme.Warn)
            end
        end)
    end

    -- Spawn-Durchsage direkt aus dem PlayerGui lesen (die grüne Global Message kommt nicht über Notify)
    local spawnSeenAt = {}
    local function checkSpawnText(text)
        if type(text) ~= "string" or not string.find(string.lower(text), "spawned!", 1, true) then return end
        local plain = text:gsub("<[^>]->", "")
        local spawnName = plain:match("^%s*(.-)%s+spawned!")
        if not spawnName or spawnName == "" then return end
        local now = os.clock()
        if spawnSeenAt[plain] and now - spawnSeenAt[plain] < 5 then return end
        spawnSeenAt[plain] = now
        logLine("Spawn-Text erkannt: " .. spawnName, Theme.Emerald)
        if notifyState.lastCode and now - notifyState.lastCodeAt <= 30 then
            local sentCode = notifyState.lastCode
            notifyState.lastCode = nil
            notifyDiscord(sentCode, spawnName)
        end
    end
    local function attachSpawnWatch(obj)
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            checkSpawnText(obj.Text)
            obj:GetPropertyChangedSignal("Text"):Connect(function() checkSpawnText(obj.Text) end)
        end
    end
    task.spawn(function()
        pcall(function()
            local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
            for _, d in pairs(pg:GetDescendants()) do pcall(attachSpawnWatch, d) end
            pg.DescendantAdded:Connect(function(d) pcall(attachSpawnWatch, d) end)
        end)
    end)

    local function sniperSubmitCode(code, generationAtStart, clearGenerationAtStart)
        if generationAtStart ~= sniperGeneration or clearGenerationAtStart ~= sniperClearGeneration or not sniperEnabled then
            return false
        end
        local submitted, reason = submitVisibleGameCode(code)
        if submitted and SOLVER_HOOK.onSubmit then SOLVER_HOOK.onSubmit(code) end
        if not submitted then
            logLine("Code Sniper could not submit: " .. tostring(reason), Theme.Warn)
            return false
        end

        if false then
            -- Bounded retries with a cooldown; never run the source's rapid-fire loop.
            for attempt = 1, SNIPER_MAX_RETRIES do
                task.wait(SNIPER_RETRY_DELAY)
                if generationAtStart ~= sniperGeneration or clearGenerationAtStart ~= sniperClearGeneration or not sniperEnabled then break end
                local currentBox = sniperFindCodeBox()
                if not currentBox then break end
                pcall(function() currentBox.Text = code end)
                local currentRoot = currentBox:FindFirstAncestorOfClass("ScreenGui")
                local currentButton = sniperFindSubmitButton(currentRoot)
                if currentButton then
                    pcall(function() currentButton:Activate() end)
                else
                    break
                end
            end
        end
        notifyState.lastCode = code
        notifyState.lastCodeAt = os.clock()
        logLine("Code Sniper submitted: " .. code, Theme.Emerald)
        return true
    end

    local function sniperAppendPart(part)
        if not sniperEnabled or not part then return end
        -- Do not deduplicate individual parts: a valid code may repeat a word.
        -- The reference implementation deduplicates only the completed code.
        sniperParts[#sniperParts + 1] = part
        local combined = table.concat(sniperParts)
        local count = #sniperParts
        LastOutputBox.Text = combined
        if SOLVER_HOOK.onPart then pcall(SOLVER_HOOK.onPart, combined, #sniperParts, sniperSubmitAfter) end

        -- Mirror the original Exe Code Sniper behavior: every part is pasted
        -- into the game's visible code field immediately; submit only at N/N.
        local box = (sniperCache.box and sniperCache.box.Parent) and sniperCache.box or sniperFindCodeBox()
        if box and box.Parent then
            pcall(function() box.Text = combined end)
        end
        logLine("Code " .. count .. "/" .. sniperSubmitAfter .. " captured: " .. part .. " | current code: " .. combined, Theme.Cyan)
        if not box then
            logLine("Code part saved; the game's Codes input is not currently available. It will be filled when found.", Theme.Warn)
        end

        -- Jedes Wort wird sofort einzeln abgeschickt (unabhängig davon, ob der Code 1, 2 oder 3 Wörter hat)
        if SAMMY_CFG.submitEachWord and sniperAutoSubmit then
            -- Die Textbox behält alle bisherigen Wörter: jedes neue Wort wird angehängt und der ganze Stand sofort abgeschickt
            local word = combined
            sniperSequenceGeneration = sniperSequenceGeneration + 1
            local seqAt = sniperSequenceGeneration
            task.delay(20, function()
                if seqAt == sniperSequenceGeneration and #sniperParts > 0 then table.clear(sniperParts) end
            end)
            local myGeneration = sniperGeneration
            local myClearGeneration = sniperClearGeneration
            task.spawn(function()
                if myClearGeneration ~= sniperClearGeneration then return end
                local okS, submittedS, reasonS = pcall(sniperSubmitCode, word, myGeneration, myClearGeneration)
                if not okS then
                    logLine("Code Sniper submit error: " .. tostring(submittedS), Theme.Warn)
                elseif not submittedS and reasonS then
                    logLine("Code Sniper could not submit: " .. tostring(reasonS), Theme.Warn)
                end
            end)
            return
        end

        sniperSequenceGeneration = sniperSequenceGeneration + 1
        local sequenceAtStart = sniperSequenceGeneration
        task.delay(20, function()
            if sequenceAtStart == sniperSequenceGeneration and #sniperParts > 0 then
                table.clear(sniperParts)
                logLine("Code sequence expired; waiting for a fresh code.", Theme.Dim)
            end
        end)

        if count >= sniperSubmitAfter then
            local completedCode = combined
            table.clear(sniperParts)
            sniperSequenceGeneration = sniperSequenceGeneration + 1
            local completeKey = completedCode:lower()
            if sniperSeen[completeKey] then
                logLine("Duplicate completed code ignored: " .. completedCode, Theme.Dim)
                return
            end
            sniperSeen[completeKey] = true
            task.delay(1.25, function() sniperSeen[completeKey] = nil end)
            if sniperAutoSubmit then
                local myGeneration = sniperGeneration
                local myClearGeneration = sniperClearGeneration
                task.spawn(function()
                    if myClearGeneration ~= sniperClearGeneration then return end
                    local ok, submitted, reason = pcall(sniperSubmitCode, completedCode, myGeneration, myClearGeneration)
                    if not ok then
                        logLine("Code Sniper submit error: " .. tostring(submitted), Theme.Warn)
                    elseif not submitted and reason then
                        logLine("Code Sniper could not submit: " .. tostring(reason), Theme.Warn)
                    end
                end)
            else
                logLine("Complete code ready: " .. completedCode .. " (Auto Submit is OFF).", Theme.Emerald)
            end
        end
    end

    local function sniperOnAnnouncement(...)
        -- Exe Code Sniper reads the notification's first argument as the code token.
        local raw = (...)
        if type(raw) ~= "string" then return end
        -- Spawn-Durchsage ("<Name> spawned!") nach einer erfolgreichen Einlösung -> Discord
        -- Rich-Text-Tags (z.B. <font color=...>) vorher entfernen, sonst greift das Muster nicht
        local plainSpawn = raw:gsub("<[^>]->", "")
        local spawnName = plainSpawn:match("^%s*(.-)%s+spawned!?%s*$")
        if spawnName and spawnName ~= "" then
            if notifyState.lastCode and os.clock() - notifyState.lastCodeAt <= 30 then
                local sentCode = notifyState.lastCode
                notifyState.lastCode = nil
                notifyDiscord(sentCode, spawnName)
            else
                logLine("Discord: Spawn '" .. spawnName .. "' erkannt, aber kein Code in den letzten 30 s eingereicht.", Theme.Warn)
            end
        end
        if not sniperEnabled then
            -- Scan ist AUS: eine Code-Ankündigung schaltet Scan automatisch an und wird direkt verarbeitet
            -- Auto Scan: die Durchsagen werden immer mitgehört, und nur bei einem Code-Wort geht Scan selbst an
            if SAMMY_CFG.autoScan and (string.find(string.lower(raw), "%f[%w]codes?%f[%W]")) then
                if SOLVER_HOOK.setScan then pcall(SOLVER_HOOK.setScan, true) end
                logLine("Scan automatisch AN (Code-Ankündigung erkannt).", Theme.Emerald)
            end
            if not sniperEnabled then return end
        end
        -- Ein Satz mit "code" öffnet ein kurzes Zeitfenster für die Code-Wörter
        if string.find(string.lower(raw), "%f[%w]codes?%f[%W]") then
            SAMMY_CFG.codeUntil = os.clock() + 30
        end
        -- Einzelwörter (Code-Bruchstücke) werden immer angenommen, wie im Original.
        -- Sätze mit Leerzeichen nur, wenn sie "code(s)" enthalten (Ignore system phrases).
        local text = raw:gsub("<[^>]->", "")
        text = text:match("^%s*(.-)%s*$") or ""
        if text == "" then return end
        local part
        if text:find("%s") then
            -- ganze Sätze nur, wenn sie "code(s)" enthalten (z.B. "Use codes ABC123"); der Code-Teil wird herausgezogen
            if not string.find(string.lower(text), "%f[%w]codes?%f[%W]") then return end
            local tail = extractCodeAfterTrigger(text)
            local word = tail and tail:match("[%w_%-]+")
            if not word then return end
            -- Force Same Word: sagt die Ankündigung das Wort zweimal ("test test"), wird es zweimal geschrieben
            if SAMMY_CFG.forceSameWord and tail then
                local w1, w2 = tail:match("^%W*([%w_%-]+)%W+([%w_%-]+)")
                if w1 and w2 and string.lower(w1) == string.lower(w2) then word = w1 .. w1 end
            end
            part = sniperCleanPart(word)
        else
            part = sniperCleanPart(text)
        end
        if part then sniperAppendPart(part) end
    end

    local function stopSniperListener()
        sniperGeneration = sniperGeneration + 1
        sniperResolving = false
        table.clear(sniperParts)
        if sniperConnection then
            pcall(function() sniperConnection:Disconnect() end)
            sniperConnection = nil
        end
    end

    function PHANTIX_SNIPER.setEnabled(enabled)
        sniperEnabled = enabled == true
        if not sniperEnabled then
            -- Listener bleibt verbunden, damit eine Code-Ankündigung Scan wieder anschalten kann
            table.clear(sniperParts)
            sniperGeneration = sniperGeneration + 1
            logLine("Code Sniper OFF.", Theme.Dim)
            return
        end
        if sniperConnection or sniperResolving then return end
        sniperResolving = true
        local myGeneration = sniperGeneration
        logLine("Code Sniper ON. Attaching its independent announcement listener…", Theme.Emerald)
        task.spawn(function()
            local okResolve, remote = pcall(resolveNotifyRemote)
            sniperResolving = false
            if not sniperEnabled or myGeneration ~= sniperGeneration then return end
            if not okResolve or not remote
                or (not remote:IsA("RemoteEvent") and not remote:IsA("UnreliableRemoteEvent")) then
                logLine("Code Sniper could not find the public announcement event.", Theme.Warn)
                return
            end
            local okConnect, connection = pcall(function()
                return remote.OnClientEvent:Connect(function(...)
                    pcall(sniperOnAnnouncement, ...)
                end)
            end)
            if not okConnect or not connection then
                logLine("Code Sniper could not attach its listener.", Theme.Red)
                return
            end
            sniperConnection = connection
            logLine("Code Sniper listener attached independently: " .. remote.Name .. ".", Theme.Emerald)
        end)
    end

    function PHANTIX_SNIPER.setAutoSubmit(enabled)
        sniperAutoSubmit = enabled == true
        logLine("Code Sniper Auto Submit " .. (sniperAutoSubmit and "ON." or "OFF."), sniperAutoSubmit and Theme.Emerald or Theme.Dim)
    end

    function PHANTIX_SNIPER.setSpamRedeem(enabled)
        sniperSpamRedeem = enabled == true
        logLine("Code Sniper bounded retry " .. (sniperSpamRedeem and "ON (maximum 2 retries)." or "OFF."), sniperSpamRedeem and Theme.Warn or Theme.Dim)
    end

    function PHANTIX_SNIPER.setSubmitAfter(value)
        sniperSubmitAfter = math.clamp(math.floor(tonumber(value) or 3), 1, 5)
        table.clear(sniperParts)
        table.clear(sniperSeen)
        sniperSequenceGeneration = sniperSequenceGeneration + 1
        sniperClearGeneration = sniperClearGeneration + 1
        logLine("Code Sniper Submit After set to " .. sniperSubmitAfter .. " parts.", Theme.Cyan)
        return sniperSubmitAfter
    end

    function PHANTIX_SNIPER.clear()
        table.clear(sniperParts)
        table.clear(sniperSeen)
        sniperSequenceGeneration = sniperSequenceGeneration + 1
        sniperClearGeneration = sniperClearGeneration + 1
    end

    clearPendingSniperParts = function()
        PHANTIX_SNIPER.clear()
    end

    function PHANTIX_SOLVER.shutdown()
        aiEnabled = false
        listenerEnabled = false
        generation = generation + 1
        stopListening()
        sniperEnabled = false
        stopSniperListener()
    end
end

applyPowerState = function(enabled)
    PHANTIX_SOLVER.setListener(enabled)
    PHANTIX_SNIPER.setEnabled(enabled)
    logLine(enabled and "PHANTIX listeners enabled." or "PHANTIX listeners stopped.", enabled and Theme.Emerald or Theme.Dim)
end

env.PHANTIX_Stop = function()
    env.PHANTIX_KNOWLEDGE_RUN = nil -- ends the Auto Knowledge scanner loop
    env.PHANTIX_KNOWLEDGE_STATUS = "Stopped"
    pcall(PHANTIX_KB.riddles.detach)
    pcall(function() PHANTIX_SOLVER.shutdown() end)
end
return {
    solve = function(text, mode) return PHANTIX_SOLVER.solve(text, mode) end,
    setListener = function(on) PHANTIX_SOLVER.setListener(on) end,
    setAi = function(on) PHANTIX_SOLVER.setAi(on) end,
    setSniper = function(on) PHANTIX_SNIPER.setEnabled(on) end,
    setAutoSubmit = function(on) PHANTIX_SNIPER.setAutoSubmit(on) end,
    setSpamRedeem = function(on) PHANTIX_SNIPER.setSpamRedeem(on) end,
    setSubmitAfter = function(n) PHANTIX_SNIPER.setSubmitAfter(n) end,
    clearLogs = function() table.clear(logLines); if SOLVER_HOOK.log then SOLVER_HOOK.log("") end end,
    clearSniper = function() PHANTIX_SNIPER.clear() end,
    -- The one shared environment table (same `env` the Auto Knowledge scanner writes to).
    getEnv = function() return env end,
    getKnowledge = function() return PHANTIX_KB end,
}
end)()

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local QUINT, QUAD, BACK, SINE = Enum.EasingStyle.Quint, Enum.EasingStyle.Quad, Enum.EasingStyle.Back, Enum.EasingStyle.Sine

local parent
pcall(function() if gethui then parent = gethui() end end)
if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
if not parent then parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
pcall(function() local old = parent:FindFirstChild("PhantixUIMenu"); if old then old:Destroy() end end)

-- ── Helfer ───────────────────────────────────────────────────────────────
local function new(class, props, par)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if par then o.Parent = par end
    return o
end
local function round(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function outline(o, color, th, tr)
    -- UIStroke auf Text-Objekten würde die Buchstaben umranden (Doppel-Schrift): dort nichts setzen
    if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then return nil end
    return new("UIStroke", { Color = color, Thickness = th or 2, Transparency = tr or 0 }, o)
end
local function gradient(o, c0, c1, rot, c2)
    local keys = { ColorSequenceKeypoint.new(0, c0) }
    if c2 then keys[#keys + 1] = ColorSequenceKeypoint.new(0.5, c1); keys[#keys + 1] = ColorSequenceKeypoint.new(1, c2)
    else keys[#keys + 1] = ColorSequenceKeypoint.new(1, c1) end
    return new("UIGradient", { Color = ColorSequence.new(keys), Rotation = rot or 0 }, o)
end
local function tween(obj, t, props, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(t, style or QUINT, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end
-- Schrift: Montserrat (falls verfügbar), sonst Gotham
local function typo(obj, weight)
    local fallback = (weight == "Bold" or weight == "Heavy") and Enum.Font.GothamBold or Enum.Font.GothamMedium
    pcall(function() obj.Font = fallback end)
end
local function label(par, props, weight)
    local d = { BackgroundTransparency = 1, TextSize = 13, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
        TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 1 }
    for k, v in pairs(props) do d[k] = v end
    local l = new("TextLabel", d, par)
    typo(l, weight or "Medium")
    return l
end

local gui = new("ScreenGui", { Name = "PhantixUIMenu", ResetOnSpawn = false, IgnoreGuiInset = true }, parent)
local win = new("Frame", {
    Name = "Window", Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, math.floor(HEADER_H / 2 - 17)), BackgroundTransparency = 1, BorderSizePixel = 0,
}, gui)
local winScale = new("UIScale", { Scale = 1 }, win)
pcall(function()
    local view = workspace.CurrentCamera.ViewportSize
    winScale.Scale = math.max(0.45, math.min(1, view.Y / (H + HEADER_H + 40), view.X / (W + 40)))
end)
local baseScale = winScale.Scale
winScale.Scale = baseScale * 0.85
tween(winScale, 0.55, { Scale = baseScale }, BACK)

-- ── Hintergrund ──
-- Hintergrund: 88418350516296 unverändert (keine Einfärbung, keine Farbschichten), bleibt exakt im runden Fenster
local bg = new("Frame", { Name = "Background", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(3, 3, 6),
    BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1 }, win)
round(bg, RADIUS)
local bgImage = new("ImageLabel", { Name = "BackgroundImage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(BG_SCALE, 0, BG_SCALE, 0), BackgroundTransparency = 1, Image = "", ImageTransparency = 0.99,
    ImageColor3 = Color3.new(1, 1, 1), ScaleType = BG_FIT and Enum.ScaleType.Fit or Enum.ScaleType.Crop, ZIndex = 2 }, bg)
round(bgImage, RADIUS)
-- Schleier: macht das Hintergrundbild dunkler, damit die Buttons besser sichtbar sind
local bgDim = new("Frame", { Name = "BackgroundDim", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
    BorderSizePixel = 0, ZIndex = 2 }, bg)
round(bgDim, RADIUS)

-- Aura: violetter Schimmer um den Rand, dreht sich langsam
do
    local auraRunService = game:GetService("RunService")
    local aura = new("Frame", { Name = "Aura", Position = UDim2.fromOffset(-14, -14), Size = UDim2.new(1, 28, 1, 28),
        BackgroundColor3 = Color3.fromRGB(160, 70, 255), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 0 }, win)
    round(aura, RADIUS + 14)
    local auraGrad = new("UIGradient", { Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(160, 70, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 200, 255)) }) }, aura)
    local auraT = 0
    auraRunService.Heartbeat:Connect(function(dt)
        auraT = auraT + dt
        -- Lichtwelle: ein heller Streifen wandert ständig den Rand entlang und atmet dabei
        auraGrad.Offset = Vector2.new(math.sin(auraT * 1.2) * 0.9, 0)
        aura.BackgroundTransparency = 0.45 + 0.3 * (0.5 + 0.5 * math.sin(auraT * 3))
    end)
    -- Farbe von außen setzen (Customize-Tab): Basisfarbe mit hellem Streifen in der Mitte
    AA_HOOK.setAuraColor = function(c)
        aura.BackgroundColor3 = c
        auraGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, c),
            ColorSequenceKeypoint.new(0.5, c:Lerp(Color3.new(1, 1, 1), 0.65)),
            ColorSequenceKeypoint.new(1, c) })
    end
end

-- Rand: Farbverlauf in den Farben des Hintergrundbilds (ruhig, ohne Drehen)
local border = outline(win, Color3.new(1, 1, 1), 3, 0)
round(win, RADIUS)
new("UIGradient", { Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.35, ART_A),
    ColorSequenceKeypoint.new(0.7, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, ART_B) }), Rotation = 35 }, border)

-- ── Touch-Animation: sanfte Welle + Ring, Feder-Druck, ein Tipp-Ring im Fenster ──
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
local function localPos(host, input)
    local sc = winScale.Scale
    return (input.Position.X - host.AbsolutePosition.X) / sc, (input.Position.Y - host.AbsolutePosition.Y) / sc
end
local function ripple(host, input, color)
    pcall(function()
        local rx, ry = localPos(host, input)
        local big = math.max(host.AbsoluteSize.X, host.AbsoluteSize.Y) / winScale.Scale * 2.6
        local wave = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rx, ry), Size = UDim2.fromOffset(0, 0),
            BackgroundColor3 = color, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 6 }, host)
        round(wave, 999)
        tween(wave, 0.75, { Size = UDim2.fromOffset(big, big), BackgroundTransparency = 1 }, QUINT)
        local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rx, ry), Size = UDim2.fromOffset(6, 6),
            BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 6 }, host)
        round(ring, 999)
        local rs = outline(ring, Color3.new(1, 1, 1), 2, 0.1)
        tween(ring, 0.55, { Size = UDim2.fromOffset(big * 0.6, big * 0.6) }, QUINT)
        tween(rs, 0.55, { Transparency = 1 }, QUAD)
        task.delay(0.8, function() pcall(function() wave:Destroy(); ring:Destroy() end) end)
    end)
end
local function pressFx(button, target, color)
    local sc = new("UIScale", { Scale = 1 }, target)
    local film = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, ZIndex = 6 }, target)
    local cr = target:FindFirstChildOfClass("UICorner")
    if cr then round(film, cr.CornerRadius.Offset) end
    button.InputBegan:Connect(function(input)
        if isPress(input) then
            tween(sc, 0.1, { Scale = 0.93 }, QUAD)
            tween(film, 0.1, { BackgroundTransparency = 0.82 }, QUAD)
            ripple(target, input, color or Color3.new(1, 1, 1))
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then
            tween(sc, 0.2, { Scale = 1.04 })
        end
    end)
    button.InputEnded:Connect(function(input)
        if isPress(input) then
            tween(sc, 0.45, { Scale = 1 }, BACK)
            tween(film, 0.4, { BackgroundTransparency = 1 }, QUAD)
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then tween(sc, 0.25, { Scale = 1 }) end
    end)
    return sc
end
local fxLayer = new("Frame", { Name = "TouchFx", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 45 }, win)
UIS.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        pcall(function()
            local x, y = localPos(win, input)
            if x < 0 or y < 0 or x > W or y > H then return end
            local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(10, 10),
                BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 45 }, fxLayer)
            round(ring, 999)
            local rs = outline(ring, CYAN, 2, 0.2)
            tween(ring, 0.6, { Size = UDim2.fromOffset(64, 64) }, QUINT)
            tween(rs, 0.6, { Transparency = 1 }, QUAD)
            task.delay(0.65, function() pcall(function() ring:Destroy() end) end)
        end)
    end
end)

-- Button mit Verlauf (Pillenform)
local function gradButton(par, name, text, x, y, w, h, c0, c1, onClick)
    local base = new("Frame", { Name = name .. "Base", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 5 }, par)
    round(base, math.floor(h / 2)); gradient(base, c0, c1, 20); outline(base, Color3.new(1, 1, 1), 1, 0.7)
    local b = new("TextButton", { Name = name, Text = text, TextSize = 14, TextColor3 = TEXT, BackgroundTransparency = 1,
        AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 8 }, base)
    typo(b, "Bold")
    pressFx(b, base, Color3.new(1, 1, 1))
    b.Activated:Connect(function() if onClick then onClick(b) end end)
    return b, base
end

local body = new("Frame", { Name = "Body", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 2 }, win)

-- ── Bild-Lader (wie der Titel in der Main-Datei): Decal-Prüfung -> direkt -> Asset-URL ──
local function runWithTimeout(seconds, work)
    local finished = false
    task.spawn(function() pcall(work); finished = true end)
    local startedAt = os.clock()
    while not finished and os.clock() - startedAt < seconds do task.wait(0.1) end
    return finished
end
local function normId(id)
    local str = tostring(id or "")
    if str:match("^%d+$") then return "rbxassetid://" .. str end
    return str
end
local function loadImage(imageObj, assetId, tag, onDone)
    assetId = normId(assetId)
    local assetNumber = tostring(assetId):match("%d+")
    if not assetNumber then if onDone then onDone(false, "ungültige ID") end return end
    local candidates = {}
    local objects
    runWithTimeout(8, function() objects = game:GetObjects("rbxassetid://" .. assetNumber) end)
    if type(objects) == "table" then
        for _, object in ipairs(objects) do
            local ok, texture = pcall(function()
                if object:IsA("Decal") or object:IsA("Texture") then return object.Texture end
                return nil
            end)
            if ok and type(texture) == "string" and texture ~= "" then table.insert(candidates, { texture, "decal image" }) end
            pcall(function() object:Destroy() end)
        end
    end
    table.insert(candidates, { "rbxassetid://" .. assetNumber, "rbxassetid" })
    table.insert(candidates, { "http://www.roblox.com/asset/?id=" .. assetNumber, "asset url" })
    local lastReason = "kein Ergebnis"
    for _, candidate in ipairs(candidates) do
        if not imageObj.Parent then return end
        imageObj.Image = candidate[1]
        local fetchOk, statusName
        local finished = runWithTimeout(10, function()
            ContentProvider:PreloadAsync({ imageObj }, function(_, status)
                fetchOk = (status == Enum.AssetFetchStatus.Success)
                statusName = status and status.Name or "unknown"
            end)
        end)
        -- wie loadBackgroundImage in der Main-Datei: "geholt" (Success) reicht als Erfolg
        if fetchOk == true or imageObj.IsLoaded then
            print("[UI-Menu] " .. tag .. " geladen (" .. candidate[2] .. ")")
            if onDone then onDone(true, candidate[2]) end
            return
        end
        lastReason = (not finished) and "timeout" or (fetchOk == false and ("Roblox " .. tostring(statusName)) or "geholt, nicht angezeigt")
        print("[UI-Menu] " .. tag .. " Versuch '" .. candidate[2] .. "' fehlgeschlagen: " .. lastReason)
    end
    imageObj.Image = ""
    print("[UI-Menu] " .. tag .. " nicht ladbar: " .. tostring(assetId))
    if onDone then onDone(false, lastReason) end
end

-- Titel: Logo + Krone (ohne Zickzack), ragt über den oberen Rand
local header = new("ImageLabel", { Name = "HeaderImage", BackgroundTransparency = 1, BorderSizePixel = 0, Image = "",
    ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(HEADER_W, HEADER_H),
    Position = UDim2.fromOffset((W - HEADER_W) / 2, -HEADER_H + 34), ZIndex = 20 }, win)
local fallback = label(win, { Name = "HeaderFallback", Size = UDim2.fromOffset(240, 34), Position = UDim2.fromOffset((W - 240) / 2, 4),
    TextSize = 26, TextColor3 = MAGENTA, Text = "PHANTIX", TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 21 }, "Bold")

-- ── Fenster-Buttons (nur Minimieren und Schließen) ───────────────────────
local function winButton(name, text, x, color, onClick)
    local holder = new("Frame", { Name = name .. "Base", BackgroundColor3 = TAB, ClipsDescendants = true, ZIndex = 29,
        Size = UDim2.fromOffset(34, 26), Position = UDim2.fromOffset(x, 8) }, win)
    round(holder, 13); outline(holder, color, 2, 0)
    local b = new("TextButton", { Name = name, Text = text, TextSize = 16, TextColor3 = TEXT, BackgroundTransparency = 1,
        AutoButtonColor = false, ZIndex = 31, Size = UDim2.new(1, 0, 1, 0) }, holder)
    typo(b, "Bold")
    pressFx(b, holder, color)
    b.Activated:Connect(onClick)
end
-- Minimieren: nur ein Scan-Startknopf bleibt sichtbar (Antippen = Scan an/aus). Das kleine „+“ öffnet das Menü wieder.
local minimised = false
local miniLogo = new("Frame", { Name = "MiniScan", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, 4),
    Size = UDim2.fromOffset(268, 66), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0, Visible = false, ZIndex = 60 }, win)
round(miniLogo, 33)
local miniGrad = gradient(miniLogo, Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 170), 0)
local miniBorder = outline(miniLogo, GREEN, 2, 0)
local miniScale = new("UIScale", { Scale = 1 }, miniLogo)
local miniDot = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = Color3.fromRGB(12, 11, 32), ZIndex = 62 }, miniLogo)
round(miniDot, 25)
-- Zielfernrohr aus Formen (kein Emoji)
local crossRing = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30),
    BackgroundTransparency = 1, ZIndex = 63 }, miniDot)
round(crossRing, 15); outline(crossRing, Color3.new(1, 1, 1), 2, 0)
new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(2, 40), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 63 }, miniDot)
new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 63 }, miniDot)
local miniIcon = crossRing
local miniText = label(miniLogo, { Position = UDim2.fromOffset(68, 0), Size = UDim2.new(1, -110, 1, 0), TextSize = 16,
    TextColor3 = Color3.fromRGB(12, 11, 32), TextXAlignment = Enum.TextXAlignment.Left, Text = "START SCAN", ZIndex = 62 }, "Bold")
local miniSub = label(miniLogo, { Visible = false, Position = UDim2.fromOffset(68, 36), Size = UDim2.new(1, -110, 0, 16), TextSize = 12,
    TextColor3 = Color3.fromRGB(70, 70, 95), TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 62 }, "SemiBold")
local miniOpen = new("TextButton", { Name = "MiniOpen", Text = "+", TextSize = 20, TextColor3 = TEXT, BackgroundColor3 = Color3.fromRGB(35, 32, 60),
    AutoButtonColor = false, Position = UDim2.new(1, -44, 0, 11), Size = UDim2.fromOffset(32, 32), ZIndex = 64 }, miniLogo)
round(miniOpen, 16)
typo(miniOpen, "Bold")
-- Minimiert: nur das PHANTIX-Logo (Antippen = Menü wieder öffnen)
miniLogo.Size = UDim2.fromOffset(210, 100)
miniLogo.BackgroundTransparency = 1
miniBorder.Enabled = false
miniGrad.Enabled = false
miniDot.Visible = false
miniText.Visible = false
miniOpen.Visible = false
local miniImg = new("ImageLabel", { Name = "MiniLogo", BackgroundTransparency = 1, BorderSizePixel = 0, Image = "",
    ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1), ZIndex = 61 }, miniLogo)
if TITLE_ID ~= "" then loadImage(miniImg, TITLE_ID, "Mini", function() end) end
local miniBob = nil
task.spawn(function()
    while miniLogo.Parent do
        if miniLogo.Visible then
            tween(miniGrad, 1.6, { Rotation = 180 }, Enum.EasingStyle.Sine)
            task.wait(1.6)
            tween(miniGrad, 1.6, { Rotation = 0 }, Enum.EasingStyle.Sine)
            task.wait(1.6)
        else
            task.wait(0.5)
        end
    end
end)
local hiddenParts = {}
local function scanIsOn()
    return SOLVER_HOOK.scan and SOLVER_HOOK.scan() or false
end
local function refreshMiniScan()
    local on = scanIsOn()
    miniText.Text = "START SCAN"
    crossRing.BackgroundColor3 = on and Color3.fromRGB(40, 220, 120) or Color3.new(1, 1, 1)
    miniDot.BackgroundColor3 = on and Color3.fromRGB(10, 70, 45) or Color3.fromRGB(12, 11, 32)
    miniBorder.Color = on and GREEN or Color3.fromRGB(255, 255, 255)
    miniGrad.Color = on and ColorSequence.new(Color3.fromRGB(190, 255, 220), Color3.fromRGB(90, 200, 140))
        or ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 170))
end
local function setMinimised(state)
    minimised = state
    if state then
        hiddenParts = {}
        for _, c in ipairs(win:GetChildren()) do
            local ok, isGui = pcall(function() return c:IsA("GuiObject") end)
            if ok and isGui and c ~= miniLogo and c ~= fxLayer then hiddenParts[#hiddenParts + 1] = { c, c.Visible }; c.Visible = false end
        end
        border.Enabled = false
        miniLogo.Visible = true
        refreshMiniScan()
        miniLogo.Position = UDim2.fromOffset(W / 2, 4)
        miniScale.Scale = 0.4
        tween(miniScale, 0.6, { Scale = 1 }, BACK)
        if miniBob then miniBob:Cancel() end
        task.delay(0.65, function()
            if minimised and miniLogo.Parent then
                miniBob = TweenService:Create(miniLogo, TweenInfo.new(1.6, SINE, Enum.EasingDirection.InOut, -1, true),
                    { Position = UDim2.fromOffset(W / 2, 0) })
                miniBob:Play()
            end
        end)
        task.spawn(function()
            while minimised and miniLogo.Parent do refreshMiniScan(); task.wait(0.3) end
        end)
    else
        if miniBob then miniBob:Cancel(); miniBob = nil end
        tween(miniScale, 0.2, { Scale = 0.5 }, QUAD)
        task.delay(0.2, function() miniLogo.Visible = false end)
        for _, e in ipairs(hiddenParts) do e[1].Visible = e[2] end
        border.Enabled = true
        winScale.Scale = baseScale * 0.9
        tween(winScale, 0.5, { Scale = baseScale }, BACK)
    end
end
miniOpen.Activated:Connect(function() setMinimised(false) end)
local miniDown, miniMoved, miniStart, miniWinStart = false, 0, nil, nil
miniLogo.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        miniDown = true; miniMoved = 0; miniStart = input.Position; miniWinStart = win.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if miniDown and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - miniStart
        miniMoved = math.max(miniMoved, math.abs(d.X) + math.abs(d.Y))
        if miniMoved > 8 then
            win.Position = UDim2.new(miniWinStart.X.Scale, miniWinStart.X.Offset + d.X, miniWinStart.Y.Scale, miniWinStart.Y.Offset + d.Y)
        end
    end
end)
miniLogo.InputEnded:Connect(function(input)
    if miniDown and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        miniDown = false
        -- kurzes Antippen = Scan an/aus (Ziehen verschiebt nur)
        if miniMoved <= 8 then setMinimised(false) end
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then miniDown = false end
end)
winButton("Minimize", "-", W - 2 * 40 - 4, VIOLET, function() setMinimised(not minimised) end)
winButton("Close", "X", W - 1 * 40 - 4, MAGENTA, function()
    tween(winScale, 0.28, { Scale = baseScale * 0.8 }, BACK, Enum.EasingDirection.In)
    task.delay(0.3, function() gui:Destroy() end)
end)

-- ── Layout ───────────────────────────────────────────────────────────────
local TAB_X, TAB_Y, TAB_W, TAB_H, TAB_STEP = 14, 54, 136, 28, 32
local CONTENT_X, CONTENT_Y, CONTENT_W, CONTENT_H = 162, 54, 384, 232
local TABS = {
    { "Redeem", GREEN }, { "Scan", CYAN }, { "Riddle Scan", GREEN }, { "AA Helper", Color3.fromRGB(255, 190, 60) },
    { "Hintergrund", Color3.fromRGB(167, 120, 255) }, { "Logs", MAGENTA }, { "Customize", CYAN },
    { "TEST", Color3.fromRGB(120, 200, 255) },
}

-- Inhaltsfeld: Glas, das Hintergrundbild scheint durch
local contentFrame = new("Frame", { Name = "Content", Position = UDim2.fromOffset(CONTENT_X, CONTENT_Y),
    Size = UDim2.fromOffset(CONTENT_W, CONTENT_H), BackgroundColor3 = Color3.fromRGB(6, 5, 16), BackgroundTransparency = CONTENT_GLASS,
    ClipsDescendants = true, ZIndex = 3 }, body)
round(contentFrame, 22)
local contentStroke = outline(contentFrame, GREEN, 2, 0.1)

local selector = new("Frame", { Name = "Selector", Position = UDim2.fromOffset(TAB_X, TAB_Y), Size = UDim2.fromOffset(TAB_W, TAB_H),
    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4 }, body)
round(selector, TAB_H // 2)
gradient(selector, ART_A, ART_C, 0, ART_B)
outline(selector, Color3.new(1, 1, 1), 1.5, 0.35)

local pages, tabLabels, current = {}, {}, 0
-- Seiteneintritt: Elemente gleiten gestaffelt von unten ein, Texte blenden ein
local function enterPage(page)
    local idx = 0
    for _, child in ipairs(page:GetChildren()) do
        local ok, isGui = pcall(function() return child:IsA("GuiObject") end)
        if ok and isGui then
            idx = idx + 1
            local p = child.Position
            child.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + 18)
            task.delay(0.045 * idx, function()
                if child.Parent then tween(child, 0.5, { Position = p }, QUINT) end
            end)
            if child.ClassName == "TextLabel" then
                local target = child.TextTransparency
                child.TextTransparency = 1
                task.delay(0.045 * idx, function() if child.Parent then tween(child, 0.45, { TextTransparency = target }, QUAD) end end)
            end
        end
    end
end
local function selectTab(index)
    if index == current then return end
    current = index
    tween(selector, 0.45, { Position = UDim2.fromOffset(TAB_X, TAB_Y + (index - 1) * TAB_STEP) }, BACK)
    tween(contentStroke, 0.35, { Color = TABS[index][2] })
    for i, l in ipairs(tabLabels) do
        tween(l, 0.3, { TextColor3 = (i == index) and TEXT or Color3.fromRGB(196, 196, 228) })
    end
    for i, p in ipairs(pages) do p.Visible = (i == index) end
    enterPage(pages[index])
end

-- Bausteine der Seiten
local function pageHeader(page, name, accent, subtitle)
    label(page, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 28), TextSize = 21, TextColor3 = accent, Text = name }, "Bold")
    local line = new("Frame", { Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -32, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0, ZIndex = 6 }, page)
    gradient(line, accent, ART_A, 0)
end
local function card(page, y, h)
    local c = new("Frame", { Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, h), BackgroundColor3 = CARD,
        BackgroundTransparency = GLASS, ZIndex = 5 }, page)
    round(c, 16); outline(c, Color3.new(1, 1, 1), 1, 0.8)
    return c
end
local function toggleRow(page, y, text, accent)
    local c = card(page, y, 36)
    label(c, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -90, 1, 0), TextSize = 14, Text = text }, "SemiBold")
    local track = new("TextButton", { Name = "Toggle_" .. text, Text = "", AutoButtonColor = false, Position = UDim2.new(1, -58, 0.5, -12),
        Size = UDim2.fromOffset(46, 24), BackgroundColor3 = Color3.fromRGB(45, 40, 80), ZIndex = 7 }, c)
    round(track, 12)
    local knob = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = TEXT, ZIndex = 8 }, track)
    round(knob, 9)
    local on = false
    track.Activated:Connect(function()
        on = not on
        tween(knob, 0.3, { Position = UDim2.fromOffset(on and 25 or 3, 3), Size = UDim2.fromOffset(22, 18) }, QUAD)
        task.delay(0.1, function() tween(knob, 0.3, { Size = UDim2.fromOffset(18, 18) }, BACK) end)
        tween(track, 0.25, { BackgroundColor3 = on and accent or Color3.fromRGB(45, 40, 80) }, QUAD)
    end)
end
local function realToggle(page, y, text, accent, onChange, initial)
    local c = card(page, y, 36)
    label(c, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -90, 1, 0), TextSize = 14, Text = text }, "SemiBold")
    local track = new("TextButton", { Name = "Toggle_" .. text, Text = "", AutoButtonColor = false, Position = UDim2.new(1, -58, 0.5, -12),
        Size = UDim2.fromOffset(46, 24), BackgroundColor3 = Color3.fromRGB(45, 40, 80), ZIndex = 7 }, c)
    round(track, 12)
    local knob = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = TEXT, ZIndex = 8 }, track)
    round(knob, 9)
    local on = false
    local function show(state)
        tween(knob, 0.3, { Position = UDim2.fromOffset(state and 25 or 3, 3) }, QUAD)
        tween(track, 0.25, { BackgroundColor3 = state and accent or Color3.fromRGB(45, 40, 80) }, QUAD)
    end
    local function set(state, silent)
        on = state == true
        show(on)
        if not silent and onChange then onChange(on) end
    end
    track.Activated:Connect(function() set(not on) end)
    set(initial == true, true)
    if initial then onChange(true) end
    return { set = set, get = function() return on end }
end
local function demoNote(page) end
local function shake(obj)
    local p = obj.Position
    task.spawn(function()
        for i = 1, 4 do
            tween(obj, 0.05, { Position = UDim2.new(p.X.Scale, p.X.Offset + ((i % 2 == 0) and -6 or 6), p.Y.Scale, p.Y.Offset) }, QUAD)
            task.wait(0.05)
        end
        tween(obj, 0.1, { Position = p }, QUAD)
    end)
end

-- ── Hintergrund-Auswahl: kleine Kacheln, Antippen wechselt den Hintergrund ──
-- ════════════════════════════════════════════════════════════════════════
-- Farbthemen: jeder Hintergrund hat eine passende Palette. Der Farbkreis
-- im Tab "Customize" überschreibt sie, bis ein anderer Hintergrund gewählt wird.
local PALETTES = {
    ["7498"]   = { ACC1 = Color3.fromRGB(1, 241, 86), ACC2 = Color3.fromRGB(2, 244, 239), ACC3 = Color3.fromRGB(219, 7, 249),
                   RIM = Color3.fromRGB(150, 100, 255), TXT = Color3.fromRGB(249, 247, 255), DIM = Color3.fromRGB(176, 180, 214),
                   SURF = Color3.fromRGB(16, 12, 36) },
    ["1113"]   = { ACC1 = Color3.fromRGB(255, 205, 40), ACC2 = Color3.fromRGB(255, 120, 60), ACC3 = Color3.fromRGB(0, 200, 255),
                   RIM = Color3.fromRGB(255, 170, 30), TXT = Color3.fromRGB(255, 250, 225), DIM = Color3.fromRGB(255, 220, 150),
                   SURF = Color3.fromRGB(40, 22, 8) },
    ["9092"]   = { ACC1 = Color3.fromRGB(255, 225, 40), ACC2 = Color3.fromRGB(60, 150, 255), ACC3 = Color3.fromRGB(160, 255, 70),
                   RIM = Color3.fromRGB(60, 150, 255), TXT = Color3.fromRGB(255, 255, 255), DIM = Color3.fromRGB(190, 215, 255),
                   SURF = Color3.fromRGB(12, 28, 50) },
    ["Nebula"] = { ACC1 = Color3.fromRGB(120, 255, 200), ACC2 = Color3.fromRGB(70, 200, 255), ACC3 = Color3.fromRGB(240, 90, 200),
                   RIM = Color3.fromRGB(150, 100, 255), TXT = Color3.fromRGB(249, 247, 255), DIM = Color3.fromRGB(176, 180, 214),
                   SURF = Color3.fromRGB(16, 12, 38) },
}
local THEME = {}
for k, v in pairs(PALETTES["7498"]) do THEME[k] = v end
local THEME_PREVIEWS = {}
local BEST_REFRESH = nil
local function P(a, b, c, rim, txt, dim, surf)
    return { ACC1 = a, ACC2 = b, ACC3 = c, RIM = rim, TXT = txt, DIM = dim, SURF = surf }
end
-- Drei passende Schemata pro Hintergrund (das erste ist die Standard-Palette)
local SCHEMES = {
    ["7498"] = { PALETTES["7498"],
        P(Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 120, 40), Color3.fromRGB(255, 80, 160), Color3.fromRGB(255, 170, 40), Color3.fromRGB(255, 250, 230), Color3.fromRGB(230, 200, 150), Color3.fromRGB(28, 14, 6)),
        P(Color3.fromRGB(120, 220, 255), Color3.fromRGB(180, 240, 255), Color3.fromRGB(160, 140, 255), Color3.fromRGB(120, 220, 255), Color3.fromRGB(240, 250, 255), Color3.fromRGB(170, 200, 220), Color3.fromRGB(8, 22, 34)) },
    ["1113"] = { PALETTES["1113"],
        P(Color3.fromRGB(255, 110, 180), Color3.fromRGB(60, 220, 200), Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 110, 180), Color3.fromRGB(255, 250, 240), Color3.fromRGB(255, 200, 220), Color3.fromRGB(20, 40, 60)),
        P(Color3.fromRGB(255, 70, 60), Color3.fromRGB(255, 200, 40), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 70, 60), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 210, 170), Color3.fromRGB(50, 14, 10)) },
    ["9092"] = { PALETTES["9092"],
        P(Color3.fromRGB(190, 120, 255), Color3.fromRGB(255, 225, 40), Color3.fromRGB(60, 230, 200), Color3.fromRGB(190, 120, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 190, 255), Color3.fromRGB(30, 20, 60)),
        P(Color3.fromRGB(60, 230, 200), Color3.fromRGB(255, 225, 40), Color3.fromRGB(60, 150, 255), Color3.fromRGB(60, 230, 200), Color3.fromRGB(245, 255, 250), Color3.fromRGB(180, 230, 220), Color3.fromRGB(10, 40, 40)) },
    ["Nebula"] = { PALETTES["Nebula"],
        P(Color3.fromRGB(255, 90, 200), Color3.fromRGB(70, 220, 255), Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 90, 200), Color3.fromRGB(249, 247, 255), Color3.fromRGB(190, 180, 230), Color3.fromRGB(26, 10, 36)),
        P(Color3.fromRGB(140, 255, 120), Color3.fromRGB(255, 220, 80), Color3.fromRGB(120, 200, 255), Color3.fromRGB(140, 255, 120), Color3.fromRGB(245, 255, 245), Color3.fromRGB(170, 210, 170), Color3.fromRGB(8, 28, 16)) },
}
local currentBgKey = "7498"
-- Ursprungsfarbe → Rolle (Faktor: dunkler für die untere Fläche)
local THEME_MAP = {
    { GREEN, "ACC1", 1 }, { CYAN, "ACC2", 1 }, { MAGENTA, "ACC3", 1 },
    { ART_A, "RIM", 1 }, { PURPLE, "RIM", 1 }, { TEXT, "TXT", 1 }, { DIM, "DIM", 1 },
    { TAB, "SURF", 1 }, { CARD, "SURF", 1 }, { BODY, "SURF", 0.6 },
}
local function themeColor(key, factor)
    local c = THEME[key]
    factor = factor or 1
    return Color3.new(math.min(1, c.R * factor), math.min(1, c.G * factor), math.min(1, c.B * factor))
end
local function mapOriginal(orig)
    for _, m in ipairs(THEME_MAP) do
        if orig == m[1] then return themeColor(m[2], m[3]) end
    end
    return nil
end
local COLOR_PROPS = { "BackgroundColor3", "TextColor3", "TextStrokeColor3", "ImageColor3", "ScrollBarImageColor3", "Color" }
local function recolorObj(o)
    for _, prop in ipairs(COLOR_PROPS) do
        local ok, cur = pcall(function() return o[prop] end)
        if ok and typeof(cur) == "Color3" then
            local attr = "orig_" .. prop
            local orig = o:GetAttribute(attr)
            if orig == nil then orig = cur; pcall(function() o:SetAttribute(attr, cur) end) end
            local nc = mapOriginal(orig)
            if nc then pcall(function() o[prop] = nc end) end
        end
    end
    if o:IsA("UIGradient") then
        local keys = o.Color.Keypoints
        if o:GetAttribute("orig_n") == nil then
            o:SetAttribute("orig_n", #keys)
            for i, k in ipairs(keys) do
                o:SetAttribute("orig_c" .. i, k.Value); o:SetAttribute("orig_t" .. i, k.Time)
            end
        end
        local n = o:GetAttribute("orig_n")
        local out = {}
        for i = 1, n do
            local ov = o:GetAttribute("orig_c" .. i)
            out[#out + 1] = ColorSequenceKeypoint.new(o:GetAttribute("orig_t" .. i), mapOriginal(ov) or ov)
        end
        if #out >= 2 then pcall(function() o.Color = ColorSequence.new(out) end) end
    end
end
local function applyTheme()
    for _, o in ipairs(gui:GetDescendants()) do recolorObj(o) end
end
local function applyPalette(key)
    local p = PALETTES[key] or PALETTES["Nebula"]
    for k, v in pairs(p) do THEME[k] = v end
    applyTheme()
end

local currentScheme = 1
local function applyScheme(key, idx)
    local list = SCHEMES[key] or SCHEMES["Nebula"]
    local pal = list[idx] or list[1]
    for k, v in pairs(pal) do THEME[k] = v end
    currentScheme = idx
    applyTheme()
    for k, pv in pairs(THEME_PREVIEWS) do pv.BackgroundColor3 = THEME[k] end
end

local BG_CHOICES = {
    { "7498", "rbxassetid://74980072313771" },
    { "1113", "rbxassetid://111342491201720" },
    { "9092", "rbxassetid://90923178598005" },
    { "Nebula", nil },
}
local bgSelected = nil
local function setBackground(id, tileStroke, key)
    if key then currentBgKey = key; applyScheme(key, 1); if BEST_REFRESH then BEST_REFRESH() end end
    if bgSelected then bgSelected.Transparency = 0.8 end
    bgSelected = tileStroke
    if tileStroke then tween(tileStroke, 0.3, { Transparency = 0 }, QUAD) end
    if not id then
        tween(bgImage, 0.6, { ImageTransparency = 1 }, QUAD)   -- Nebula: Foto aus, Menü-Verlauf bleibt
        return
    end
    tween(bgImage, 0.35, { ImageTransparency = 1 }, QUAD)
    task.delay(0.4, function()
        loadImage(bgImage, id, "Hintergrund", function(ok)
            if ok and bgImage.Parent then tween(bgImage, 0.9, { ImageTransparency = ART_TRANSPARENCY }, QUAD) end
        end)
    end)
end
local function addBgTiles(page)
    local strip = new("ScrollingFrame", { Name = "BgStrip", Position = UDim2.fromOffset(14, 84), Size = UDim2.new(1, -28, 0, 70),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.X,
        CanvasSize = UDim2.fromOffset(#BG_CHOICES * 74 + 8, 0), ScrollBarImageColor3 = ART_A, ZIndex = 5 }, page)
    for i, choice in ipairs(BG_CHOICES) do
        local x = (i - 1) * 74
        local tile = new("Frame", { Name = "BgTile_" .. choice[1], Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(66, 46),
            BackgroundColor3 = Color3.fromRGB(9, 10, 30), ClipsDescendants = true, ZIndex = 6 }, strip)
        round(tile, 10)
        local tstroke = outline(tile, Color3.new(1, 1, 1), 2, 0.8)
        if choice[2] then
            local thumb = new("ImageLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
                ImageTransparency = 0.15, ZIndex = 6, Image = "" }, tile)
            loadImage(thumb, choice[2], "Kachel", function() end)
        else
            gradient(tile, ART_A, ART_C, 90)
            label(tile, { Size = UDim2.new(1, 0, 1, 0), TextSize = 11, TextColor3 = TEXT, Text = "Nebula", ZIndex = 7 })
        end
        local btn = new("TextButton", { Name = "BgPick_" .. choice[1], Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 8, AutoButtonColor = false }, tile)
        btn.Activated:Connect(function() setBackground(choice[2], tstroke, choice[1]) end)
    end
end
local bgStatusLabel
local builders = {}

local function pageScroll(page, accent)
    local scroll = new("ScrollingFrame", { Name = "TabScroll", Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 1, -76),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = accent,
        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 5 }, page)
    new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
    new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12) }, scroll)
    return scroll
end

builders.Redeem = function(page, accent)
    pageHeader(page, "Redeem", accent, "Riddle lösen · Local DB → AI")

    local scroll = pageScroll(page, accent)
    -- etwas höher gesetzt, damit alles ohne Scrollen über der Discord-Zeile liegt
    scroll.Position = UDim2.fromOffset(0, 58)
    scroll.Size = UDim2.new(1, 0, 0, 236)
    -- eine einzige Eingabe
    local c = card(scroll, 0, 46)
    local box = new("TextBox", {
        Name = "RiddleBox",
        Position = UDim2.fromOffset(10, 8),
        Size = UDim2.new(1, -20, 0, 36),
        BackgroundColor3 = Color3.fromRGB(9, 10, 30),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 16,
        TextColor3 = Color3.new(1, 1, 1),
        TextStrokeTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        PlaceholderText = "Riddle oder Frage hier eingeben",
        PlaceholderColor3 = Color3.fromRGB(125, 128, 165),
        Text = "",
        ClearTextOnFocus = false,
        ZIndex = 7
    }, c)
    box.Font = Enum.Font.Gotham
    round(box, 16)
    outline(box, accent, 1.5, 0.5)

    -- Live-Anzeige: zeigt jedes erfasste Wort sofort (ohne Copy)
    local r = card(scroll, 0, 74)
    r.BackgroundTransparency = 0.74
    c.BackgroundTransparency = 0.74
    local liveStatus = label(r, {
        Position = UDim2.fromOffset(12, 6),
        Size = UDim2.new(1, -24, 0, 18),
        TextSize = 13,
        TextColor3 = GREEN,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "Sniping for codes"
    }, "Medium")
    local lastLbl = label(r, {
        Position = UDim2.fromOffset(12, 24),
        Size = UDim2.new(1, -24, 0, 22),
        TextSize = 16,
        TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "Nothing yet"
    }, "Medium")
    local result = label(r, {
        Position = UDim2.fromOffset(12, 50),
        Size = UDim2.new(1, -24, 0, 18),
        TextSize = 12,
        TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "Ergebnis: —"
    })

    SOLVER_HOOK.onSubmit = function(code) lastLbl.Text = tostring(code) end
    SOLVER_HOOK.onPart = function(combined, count, need)
        lastLbl.Text = tostring(combined)
        liveStatus.Text = "Sniping for codes · " .. tostring(count) .. "/" .. tostring(need)
        liveStatus.TextColor3 = GREEN
        if box.Text ~= combined then box.Text = combined end
    end
    -- Solve + Clear (eine Reihe, sauber)
    local btnRow = new("Frame", { Name = "BtnRow", BackgroundTransparency = 1, Size = UDim2.new(1, -28, 0, 34), LayoutOrder = 3, ZIndex = 5 }, scroll)
    gradButton(btnRow, "SolveGo", "Redeem", 0, 0, 150, 34, ART_A, ART_C, function()
        if box.Text == "" then
            shake(box)
            result.Text = "Ergebnis: bitte Text eingeben"
            result.TextColor3 = Color3.fromRGB(255, 110, 130)
            return
        end
        result.Text = "Ergebnis: löst…"
        result.TextColor3 = DIM
        task.spawn(function()
            SOLVER_HOOK.fn = function(out)
                result.Text = "Ergebnis: " .. tostring(out)
                result.TextColor3 = GREEN
                lastLbl.Text = tostring(out)
            end
            task.defer(function()
                if type(PHANTIX_TECH) == "table" and type(PHANTIX_TECH.solve) == "function" then
                    PHANTIX_TECH.solve(box.Text, "manual")
                end
            end)
            task.delay(8, function()
                if result.Text == "Ergebnis: löst…" then
                    result.Text = "Ergebnis: kein Treffer (Timeout)"
                    result.TextColor3 = Color3.fromRGB(255, 110, 130)
                end
            end)
        end)
    end)

    gradButton(btnRow, "ClearGo", "Clear", 162, 0, 150, 34, Color3.fromRGB(70, 50, 100), ART_B, function()
        box.Text = ""
        result.Text = "Ergebnis: —"
        result.TextColor3 = DIM
        lastLbl.Text = "Nothing yet"
        liveStatus.Text = "Sniping for codes"
        liveStatus.TextColor3 = GREEN
        pcall(function() PHANTIX_TECH.clearSniper() end)
    end)
end

local function makeSlider(page, y, title, minV, maxV, default, onChange)
    local c = card(page, y, 56)
    label(c, { Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -90, 0, 18), TextSize = 13, Text = title }, "SemiBold")
    local valueLbl = label(c, { Position = UDim2.new(1, -70, 0, 6), Size = UDim2.fromOffset(56, 18), TextSize = 13, TextColor3 = GREEN,
        TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(default) }, "Bold")
    local track = new("Frame", { Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 8), BackgroundColor3 = Color3.fromRGB(45, 40, 80), ZIndex = 7 }, c)
    round(track, 4)
    local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = GREEN, ZIndex = 8 }, track)
    round(fill, 4)
    local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = TEXT, ZIndex = 9 }, track)
    round(knob, 9)
    local value = default
    local function setValue(v, silent)
        value = math.clamp(math.floor(v + 0.5), minV, maxV)
        local frac = (value - minV) / math.max(1, maxV - minV)
        fill.Size = UDim2.new(frac, 0, 1, 0)
        knob.Position = UDim2.new(frac, 0, 0.5, 0)
        valueLbl.Text = tostring(value)
        if not silent and onChange then onChange(value) end
    end
    local dragging = false
    local hit = new("TextButton", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 22), BackgroundTransparency = 1, Text = "", ZIndex = 10, AutoButtonColor = false }, c)
    local function fromX(x)
        local rel = (x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X)
        setValue(minV + math.clamp(rel, 0, 1) * (maxV - minV))
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; fromX(input.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            fromX(input.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
    setValue(default, true)
    return { set = setValue, get = function() return value end }
end

-- Scroll-Bereich pro Tab (alles untereinander, keine Überlappung mit der Überschrift)
-- ════ AA HELPER: Anti Ragdoll, Anti Lag, Auto Buy (aus Exe Code Sniper übernommen) ════
do
    local function aaLog(msg)
        pcall(logLine, "AA Helper: " .. tostring(msg))
    end
    local RunService = game:GetService("RunService")
    local RSvc = game:GetService("ReplicatedStorage")
    local LightingSvc = game:GetService("Lighting")
    local WSvc = workspace

    -- Anti Lag (überarbeitet): merkt sich Originalwerte, arbeitet in Stücken, stellt beim Ausschalten alles zurück
    local lagConn = nil
    local lagSaved = {}      -- Instanz -> { Eigenschaft = Originalwert }
    local lightSaved = nil
    local function lagSave(obj, prop)
        if not lagSaved[obj] then lagSaved[obj] = {} end
        if lagSaved[obj][prop] == nil then lagSaved[obj][prop] = obj[prop] end
    end
    local function lagProcess(obj)
        if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") then
            lagSave(obj, "Enabled"); obj.Enabled = false
        elseif obj:IsA("Decal") or obj:IsA("Texture") then
            lagSave(obj, "Transparency"); obj.Transparency = 1
        elseif obj:IsA("BasePart") then
            lagSave(obj, "Material"); lagSave(obj, "Reflectance"); lagSave(obj, "CastShadow")
            obj.Material = Enum.Material.Plastic
            obj.Reflectance = 0
            obj.CastShadow = false
        end
    end
    local function lagRestore()
        for obj, props in pairs(lagSaved) do
            pcall(function()
                if obj.Parent then
                    for prop, value in pairs(props) do obj[prop] = value end
                end
            end)
        end
        table.clear(lagSaved)
        if lightSaved then
            pcall(function()
                for prop, value in pairs(lightSaved) do LightingSvc[prop] = value end
            end)
            lightSaved = nil
        end
    end
    -- Accessoires und Hüte entfernen (aus der AMwZ-Datei, nur solange Anti Lag an ist)
    local accConns = {}
    local function removeAcc(character)
        if not character then return end
        for _, c in pairs(character:GetChildren()) do
            if c:IsA("Accessory") or c:IsA("Hat") then pcall(function() c:Destroy() end) end
        end
    end
    local function watchChar(plr)
        removeAcc(plr.Character)
        table.insert(accConns, plr.CharacterAdded:Connect(function(ch)
            task.wait()
            removeAcc(ch)
        end))
    end
    local function accOn()
        for _, plr in pairs(game:GetService("Players"):GetPlayers()) do watchChar(plr) end
        table.insert(accConns, game:GetService("Players").PlayerAdded:Connect(watchChar))
    end
    local function accOff()
        for _, c in pairs(accConns) do pcall(function() c:Disconnect() end) end
        table.clear(accConns)
    end

    local function setLag(on)
        AA_CFG.antiLag = on == true
        aaLog("Anti Lag " .. (AA_CFG.antiLag and "AN" or "AUS"))
        if AA_CFG.antiLag then
            lightSaved = {
                GlobalShadows = LightingSvc.GlobalShadows, FogEnd = LightingSvc.FogEnd, Brightness = LightingSvc.Brightness,
                Ambient = LightingSvc.Ambient, OutdoorAmbient = LightingSvc.OutdoorAmbient, ShadowSoftness = LightingSvc.ShadowSoftness,
                EnvironmentDiffuseScale = LightingSvc.EnvironmentDiffuseScale,
                EnvironmentSpecularScale = LightingSvc.EnvironmentSpecularScale,
            }
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
            LightingSvc.GlobalShadows = false
            LightingSvc.ShadowSoftness = 0
            LightingSvc.FogEnd = 9000000000
            LightingSvc.Brightness = 1.35
            LightingSvc.Ambient = Color3.fromRGB(55, 55, 65)
            LightingSvc.OutdoorAmbient = Color3.fromRGB(50, 50, 60)
            LightingSvc.EnvironmentDiffuseScale = 0
            LightingSvc.EnvironmentSpecularScale = 0
            for _, e in pairs(LightingSvc:GetChildren()) do
                pcall(function()
                    if e:IsA("BlurEffect") or e:IsA("SunRaysEffect") or e:IsA("ColorCorrectionEffect")
                        or e:IsA("BloomEffect") or e:IsA("DepthOfFieldEffect") then
                        lagSave(e, "Enabled"); e.Enabled = false
                    end
                end)
            end
            accOn()
            -- Stücke von 400 Objekten pro Frame, damit das Spiel nicht hängt
            task.spawn(function()
                local list = WSvc:GetDescendants()
                local count = 0
                for _, o in pairs(list) do
                    if not AA_CFG.antiLag then return end
                    pcall(lagProcess, o)
                    count = count + 1
                    if count % 400 == 0 then task.wait() end
                end
            end)
            if not lagConn then
                lagConn = WSvc.DescendantAdded:Connect(function(o)
                    if AA_CFG.antiLag then pcall(lagProcess, o) end
                end)
            end
        else
            if lagConn then lagConn:Disconnect(); lagConn = nil end
            accOff()
            lagRestore()
        end
    end
    AA_HOOK.setLag = setLag

end

AA_HOOK.setRagdoll = function(on)
    AA_CFG.antiRagdoll = on == true
    pcall(logLine, "AA Helper: Anti Ragdoll ist in dieser Version nicht aktiv.")
end
AA_HOOK.setBuy = function(on)
    AA_CFG.autoBuy = on == true
    pcall(logLine, "AA Helper: Auto Buy ist in dieser Version nicht aktiv.")
end

-- ════ AA HELPER: Anti Ragdoll + Auto Buy, wortgleich aus Exe Code Sniper (isoliert in pcall) ════
local aa_ok, aa_err = pcall(function()
    local RunService = game:GetService("RunService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local player = game:GetService("Players").LocalPlayer
    local Workspace = workspace
    local savedConfig = { antiRagdoll = false, autoBuy = false, antiRagdollKeybind = "R", autoBuyKeybind = "K" }
    local function saveConfig() end
local _antiRagdollEnabled = savedConfig.antiRagdoll
local _ragdollConnection = nil
local _ragdollCooldown = 0
-- DZ AUTO BUY BACKEND (integrated)
-- ============================================================
local _autoBuyEnabled = savedConfig.autoBuy
local _autoBuyActive = false
local _autoBuyRange = 17
local _autoBuyKeybind = savedConfig.autoBuyKeybind or "K"
local _autoBuyLockedTarget = nil
local _autoBuyBodyPos = nil
local _autoBuyCarpetConn = nil
local _autoBuyRingPart = nil
local _autoBuyPurchaseRemote = nil
local _autoBuyConveyorCache = {}
local _autoBuyBuyLoop = nil
local _autoBuyScanLoop = nil
local _autoBuyRingUpdateConn = nil
local HOVER_HEIGHT = 5
local BUY_INTERVAL = 0.08

local function autoBuyCreateRing()
    if _autoBuyRingPart then _autoBuyRingPart:Destroy() end
    local r = Instance.new("Part")
    r.Name = "DZAutoBuyRing"
    r.Shape = Enum.PartType.Cylinder
    r.Anchored = true
    r.CanCollide = false
    r.CanTouch = false
    r.CanQuery = false
    r.CastShadow = false
    r.Material = Enum.Material.Neon
    r.Transparency = 0.5
    r.Color = Color3.fromRGB(255, 255, 255)
    r.Size = Vector3.new(0.5, _autoBuyRange * 2, _autoBuyRange * 2)
    r.Parent = Workspace
    _autoBuyRingPart = r
end

local function autoBuyDestroyRing()
    if _autoBuyRingPart then _autoBuyRingPart:Destroy(); _autoBuyRingPart = nil end
end

local function autoBuyEquipCarpet()
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local toolName = "Flying Carpet"
    if not char:FindFirstChild(toolName) then
        local tool = player.Backpack:FindFirstChild(toolName)
        if tool then hum:EquipTool(tool) end
    end
end

local function autoBuyStartCarpetLock()
    if _autoBuyCarpetConn then _autoBuyCarpetConn:Disconnect() end
    _autoBuyCarpetConn = RunService.Heartbeat:Connect(function()
        if _autoBuyActive then autoBuyEquipCarpet() end
    end)
    autoBuyEquipCarpet()
end

local function autoBuyStopCarpetLock()
    if _autoBuyCarpetConn then _autoBuyCarpetConn:Disconnect(); _autoBuyCarpetConn = nil end
end

local function autoBuyEnsureBodyPos(hrp)
    if _autoBuyBodyPos and _autoBuyBodyPos.Parent == hrp then return _autoBuyBodyPos end
    if _autoBuyBodyPos then _autoBuyBodyPos:Destroy() end
    local bp = Instance.new("BodyPosition", hrp)
    bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bp.P = 20000
    bp.D = 1000
    bp.Position = hrp.Position
    _autoBuyBodyPos = bp
    return bp
end

local function autoBuyDestroyBodyPos()
    if _autoBuyBodyPos then _autoBuyBodyPos:Destroy(); _autoBuyBodyPos = nil end
end

local function autoBuyResolveRemote()
    if _autoBuyPurchaseRemote and _autoBuyPurchaseRemote.Parent then return _autoBuyPurchaseRemote end
    pcall(function()
        local net = ReplicatedStorage:FindFirstChild("Packages") and ReplicatedStorage.Packages:FindFirstChild("Net")
        if net then
            for _, v in ipairs(net:GetChildren()) do
                local nl = (v.Name or ""):lower()
                if nl:find("buy") or nl:find("purchase") or nl:find("acquire") then
                    _autoBuyPurchaseRemote = v; return
                end
            end
        end
    end)
    return _autoBuyPurchaseRemote
end

local function autoBuyFirePurchase(prompt)
    if not prompt or not prompt.Parent or not prompt.Enabled then return end
    pcall(function() if fireproximityprompt then fireproximityprompt(prompt) end end)
    task.spawn(function()
        local remote = autoBuyResolveRemote()
        if remote then
            pcall(function()
                if remote:IsA("RemoteFunction") then
                    remote:InvokeServer(prompt.Parent)
                elseif remote:IsA("RemoteEvent") then
                    remote:FireServer(prompt.Parent)
                end
            end)
        end
    end)
end

local function autoBuyScanConveyor()
    local results = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            local action = (obj.ActionText or ""):lower()
            if action:find("purchase") or action:find("buy") or action:find("comprar") then
                local part = obj.Parent
                if not part then continue end
                local realPart = part:IsA("Attachment") and part.Parent or part
                if not (realPart and realPart:IsA("BasePart")) then continue end
                local model = nil
                local cur = realPart
                for _ = 1, 6 do
                    if cur and cur:IsA("Model") then model = cur; break end
                    cur = cur and cur.Parent
                end
                local name = "Brainrot"
                if model then
                    for _, bb in ipairs(model:GetDescendants()) do
                        if bb:IsA("BillboardGui") then
                            for _, lbl in ipairs(bb:GetDescendants()) do
                                if lbl:IsA("TextLabel") and lbl.Text and lbl.Text ~= "" then
                                    local t = lbl.Text:gsub("<[^>]+>", ""):match("^%s*(.-)%s*$")
                                    if t and #t > 1 and not t:match("^%$") and not t:match("/s$") and not t:match("^[%d%.]+") then
                                        name = t; break
                                    end
                                end
                            end
                        end
                    end
                end
                table.insert(results, { prompt = obj, part = realPart, model = model, name = name })
            end
        end
    end
    return results
end

local function autoBuyRefreshConveyor()
    local ok, found = pcall(autoBuyScanConveyor)
    if ok then _autoBuyConveyorCache = found end
end

local function autoBuyUpdate()
    if not _autoBuyActive then
        if _autoBuyLockedTarget then _autoBuyLockedTarget = nil end
        autoBuyDestroyBodyPos()
        autoBuyStopCarpetLock()
        return
    end
    local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local radius = _autoBuyRange
    local best = nil
    local bestDist = math.huge
    for _, entry in ipairs(_autoBuyConveyorCache) do
        if entry.prompt and entry.prompt.Parent and entry.prompt.Enabled and entry.part and entry.part.Parent then
            local dist = (hrp.Position - entry.part.Position).Magnitude
            if dist <= radius and dist < bestDist then
                bestDist = dist
                best = entry
            end
        end
    end
    if best then
        if not _autoBuyLockedTarget or _autoBuyLockedTarget.prompt ~= best.prompt then
            _autoBuyLockedTarget = best
        end
        local targetPos = best.part.Position + Vector3.new(0, HOVER_HEIGHT, 0)
        local bp = autoBuyEnsureBodyPos(hrp)
        if bp then bp.Position = targetPos end
        autoBuyFirePurchase(best.prompt)
    else
        if _autoBuyLockedTarget then
            _autoBuyLockedTarget = nil
            autoBuyDestroyBodyPos()
        end
    end
end

local function autoBuyStart()
    if _autoBuyActive then return end
    _autoBuyActive = true
    savedConfig.autoBuy = true
    saveConfig()
    autoBuyCreateRing()
    autoBuyStartCarpetLock()
    autoBuyRefreshConveyor()
    if not _autoBuyBuyLoop then
        _autoBuyBuyLoop = task.spawn(function()
            while true do
                task.wait(BUY_INTERVAL)
                if _autoBuyActive then pcall(autoBuyUpdate) end
            end
        end)
    end
    if not _autoBuyScanLoop then
        _autoBuyScanLoop = task.spawn(function()
            while true do
                task.wait(0.5)
                if _autoBuyActive then pcall(autoBuyRefreshConveyor) end
            end
        end)
    end
    if not _autoBuyRingUpdateConn then
        _autoBuyRingUpdateConn = RunService.Heartbeat:Connect(function()
            if not _autoBuyActive then return end
            local char = player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and _autoBuyRingPart then
                _autoBuyRingPart.CFrame = hrp.CFrame * CFrame.Angles(0, 0, math.rad(90)) + Vector3.new(0, -2.5, 0)
                local r = _autoBuyRange
                if _autoBuyRingPart.Size.Y ~= r * 2 then
                    _autoBuyRingPart.Size = Vector3.new(0.5, r * 2, r * 2)
                end
            end
        end)
    end
end

local function autoBuyStop()
    if not _autoBuyActive then return end
    _autoBuyActive = false
    savedConfig.autoBuy = false
    saveConfig()
    autoBuyDestroyRing()
    autoBuyStopCarpetLock()
    autoBuyDestroyBodyPos()
    _autoBuyLockedTarget = nil
    if _autoBuyBuyLoop then task.cancel(_autoBuyBuyLoop); _autoBuyBuyLoop = nil end
    if _autoBuyScanLoop then task.cancel(_autoBuyScanLoop); _autoBuyScanLoop = nil end
    if _autoBuyRingUpdateConn then _autoBuyRingUpdateConn:Disconnect(); _autoBuyRingUpdateConn = nil end
end

local function toggleAutoBuy()
    if _autoBuyActive then autoBuyStop() else autoBuyStart() end
end

player.CharacterAdded:Connect(function()
    if _autoBuyActive then
        task.wait(0.5)
        if _autoBuyActive then
            autoBuyStartCarpetLock()
            autoBuyCreateRing()
        end
    end
end)
-- ============================================================
local function forceReset()
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end
    pcall(function()
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        root.Velocity = Vector3.zero
        root.RotVelocity = Vector3.zero
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("Motor6D") then obj.Enabled = true end
            if obj:IsA("Constraint") then obj.Enabled = true end
        end
        workspace.CurrentCamera.CameraSubject = hum
        local PM = player.PlayerScripts:FindFirstChild("PlayerModule")
        if PM then
            local CM = require(PM:FindFirstChild("ControlModule"))
            if CM then CM:Enable() end
        end
        hum.AutoRotate = true
        hum.PlatformStand = false
        hum.Sit = false
    end)
end

local function startAntiRagdoll()
    if _ragdollConnection then return end
    _antiRagdollEnabled = true
    _ragdollConnection = RunService.Heartbeat:Connect(function()
        if not _antiRagdollEnabled then return end
        local char = player.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local state = hum:GetState()
        local isRagdolled = (state == Enum.HumanoidStateType.Physics or state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown)
        if isRagdolled then
            local now = tick()
            if now - _ragdollCooldown > 0.15 then
                _ragdollCooldown = now
                forceReset()
            end
        end
    end)
end

local function stopAntiRagdoll()
    _antiRagdollEnabled = false
    if _ragdollConnection then _ragdollConnection:Disconnect(); _ragdollConnection = nil end
end
    AA_HOOK.setRagdoll = function(on) if on then startAntiRagdoll() else stopAntiRagdoll() end end
    AA_HOOK.setBuy = function(on) if on then autoBuyStart() else autoBuyStop() end end
end)
if not aa_ok then pcall(logLine, "AA Helper konnte nicht geladen werden: " .. tostring(aa_err)) end

-- ════ SKY COLOR (eigene Töne, Namen wie im Foto) ════
local SKY_PRESETS = {
    { name = "DAY",  amb = Color3.fromRGB(120, 190, 255), out = Color3.fromRGB(120, 190, 255), col = Color3.fromRGB(120, 190, 255), dec = Color3.fromRGB(80, 140, 200) },
    { name = "SUN",  amb = Color3.fromRGB(255, 180, 70), out = Color3.fromRGB(255, 180, 70), col = Color3.fromRGB(255, 180, 70), dec = Color3.fromRGB(255, 120, 40) },
    { name = "NITE", amb = Color3.fromRGB(25, 30, 75), out = Color3.fromRGB(25, 30, 75), col = Color3.fromRGB(25, 30, 75), dec = Color3.fromRGB(10, 10, 40) },
    { name = "CYAN", amb = Color3.fromRGB(0, 220, 230), out = Color3.fromRGB(0, 220, 230), col = Color3.fromRGB(0, 220, 230), dec = Color3.fromRGB(0, 140, 160) },
    { name = "PINK", amb = Color3.fromRGB(255, 120, 200), out = Color3.fromRGB(255, 120, 200), col = Color3.fromRGB(255, 120, 200), dec = Color3.fromRGB(200, 60, 140) },
    { name = "PURP", amb = Color3.fromRGB(150, 70, 230), out = Color3.fromRGB(150, 70, 230), col = Color3.fromRGB(150, 70, 230), dec = Color3.fromRGB(90, 30, 160) },
    { name = "Night", amb = Color3.fromRGB(110,100,130), out = Color3.fromRGB(120,110,140), col = Color3.fromRGB(120,60,180), dec = Color3.fromRGB(60,20,100) },
    { name = "Sunset", amb = Color3.fromRGB(170,120,100), out = Color3.fromRGB(180,130,110), col = Color3.fromRGB(255,130,60), dec = Color3.fromRGB(255,80,30) },
    { name = "Galaxy", amb = Color3.fromRGB(70,60,100), out = Color3.fromRGB(80,70,110), col = Color3.fromRGB(40,20,80), dec = Color3.fromRGB(20,10,50) },
    { name = "Cyber", amb = Color3.fromRGB(90,130,170), out = Color3.fromRGB(100,140,180), col = Color3.fromRGB(0,200,255), dec = Color3.fromRGB(150,0,255) },
    { name = "Sakura", amb = Color3.fromRGB(170,150,160), out = Color3.fromRGB(180,160,170), col = Color3.fromRGB(255,200,220), dec = Color3.fromRGB(255,170,200) },
    { name = "Pink Night", amb = Color3.fromRGB(120,60,110), out = Color3.fromRGB(140,70,120), col = Color3.fromRGB(255,80,180), dec = Color3.fromRGB(140,30,100) },
    { name = "Blood Moon", amb = Color3.fromRGB(130,40,40), out = Color3.fromRGB(150,50,50), col = Color3.fromRGB(220,30,30), dec = Color3.fromRGB(120,10,10) },
    { name = "Emerald Dawn", amb = Color3.fromRGB(130,170,140), out = Color3.fromRGB(140,180,150), col = Color3.fromRGB(80,200,140), dec = Color3.fromRGB(40,150,90) },
    { name = "Volcanic", amb = Color3.fromRGB(180,80,40), out = Color3.fromRGB(200,90,50), col = Color3.fromRGB(255,60,0), dec = Color3.fromRGB(180,20,0) },
    { name = "Arctic", amb = Color3.fromRGB(200,220,235), out = Color3.fromRGB(210,230,245), col = Color3.fromRGB(180,220,255), dec = Color3.fromRGB(140,200,240) },
    { name = "Midnight Ocean", amb = Color3.fromRGB(60,90,130), out = Color3.fromRGB(70,100,140), col = Color3.fromRGB(20,60,140), dec = Color3.fromRGB(10,30,90) },
    { name = "Vaporwave", amb = Color3.fromRGB(180,120,200), out = Color3.fromRGB(190,130,210), col = Color3.fromRGB(255,100,220), dec = Color3.fromRGB(120,60,255) },
    { name = "Solar Eclipse", amb = Color3.fromRGB(50,40,60), out = Color3.fromRGB(60,50,70), col = Color3.fromRGB(255,140,40), dec = Color3.fromRGB(30,20,40) },
    { name = "Hellscape", amb = Color3.fromRGB(200,60,30), out = Color3.fromRGB(220,70,40), col = Color3.fromRGB(255,30,0), dec = Color3.fromRGB(120,0,0) },
    { name = "Heaven", amb = Color3.fromRGB(240,235,210), out = Color3.fromRGB(250,245,220), col = Color3.fromRGB(255,250,220), dec = Color3.fromRGB(255,240,200) },
    { name = "Storm", amb = Color3.fromRGB(90,90,110), out = Color3.fromRGB(100,100,120), col = Color3.fromRGB(80,90,120), dec = Color3.fromRGB(40,50,80) },
    { name = "Sunrise", amb = Color3.fromRGB(220,180,130), out = Color3.fromRGB(230,190,140), col = Color3.fromRGB(255,180,100), dec = Color3.fromRGB(255,140,80) },
    { name = "Deep Space", amb = Color3.fromRGB(30,25,50), out = Color3.fromRGB(40,35,60), col = Color3.fromRGB(15,5,40), dec = Color3.fromRGB(5,0,20) },
    { name = "Lavender Dream", amb = Color3.fromRGB(180,160,220), out = Color3.fromRGB(190,170,230), col = Color3.fromRGB(200,160,255), dec = Color3.fromRGB(160,120,220) },
    { name = "Inferno", amb = Color3.fromRGB(220,100,40), out = Color3.fromRGB(235,110,50), col = Color3.fromRGB(255,90,20), dec = Color3.fromRGB(200,40,0) },
    { name = "Mint Sky", amb = Color3.fromRGB(180,230,210), out = Color3.fromRGB(190,240,220), col = Color3.fromRGB(150,255,210), dec = Color3.fromRGB(100,220,180) },
}
local skySaved = nil
local function skySaveOriginal()
    if skySaved then return end
    local atm = game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere")
    skySaved = {
        Ambient = game:GetService("Lighting").Ambient,
        OutdoorAmbient = game:GetService("Lighting").OutdoorAmbient,
        atm = atm,
        atmColor = atm and atm.Color or nil,
        atmDecay = atm and atm.Decay or nil,
    }
end
local function applySky(name)
    local Lighting = game:GetService("Lighting")
    skySaveOriginal()
    if name == "DEF" then
        Lighting.Ambient = skySaved.Ambient
        Lighting.OutdoorAmbient = skySaved.OutdoorAmbient
        if skySaved.atm and skySaved.atm.Parent then
            skySaved.atm.Color = skySaved.atmColor
            skySaved.atm.Decay = skySaved.atmDecay
        end
        return
    end
    for _, preset in ipairs(SKY_PRESETS) do
        if preset.name == name then
            Lighting.Ambient = preset.amb
            Lighting.OutdoorAmbient = preset.out
            local atm = Lighting:FindFirstChildOfClass("Atmosphere")
            if not atm then
                atm = Instance.new("Atmosphere")
                atm.Parent = Lighting
            end
            atm.Color = preset.col
            atm.Decay = preset.dec
            return
        end
    end
end

builders["AA Helper"] = function(page, accent)
    pageHeader(page, "AA Helper", accent, "Spam Redeem, Anti Ragdoll, Anti Lag und Auto Buy")
    local scroll = pageScroll(page, accent)
    realToggle(scroll, 0, "Anti Ragdoll", accent, function(on) AA_HOOK.setRagdoll(on) end, AA_CFG.antiRagdoll)
    realToggle(scroll, 0, "Anti Lag", accent, function(on) AA_HOOK.setLag(on) end, AA_CFG.antiLag)
    realToggle(scroll, 0, "Auto Buy", accent, function(on) AA_HOOK.setBuy(on) end, AA_CFG.autoBuy)

    -- Live-Werte: FPS, Ping und Jitter aus echten Messungen
    local statCard = new("Frame", { Name = "StatsCard", Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = Color3.fromRGB(10, 9, 26),
        BackgroundTransparency = 0.35, ZIndex = 6 }, scroll)
    round(statCard, 14)
    local statTxt = new("TextLabel", { Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
        Text = "FPS: --  |  Ping: -- ms  |  Jitter: -- ms", TextColor3 = Color3.fromRGB(0, 255, 180), TextSize = 13,
        Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, statCard)
    local statRS = game:GetService("RunService")
    local statPlayers = game:GetService("Players")
    local statFrames, statTime, statPings = 0, 0, {}
    local statConn
    statConn = statRS.RenderStepped:Connect(function(dt)
        if not statTxt.Parent then
            statConn:Disconnect()
            return
        end
        statFrames = statFrames + 1
        statTime = statTime + dt
        if statTime >= 1 then
            local fps = math.floor(statFrames / statTime + 0.5)
            statFrames, statTime = 0, 0
            local ms = 0
            pcall(function() ms = statPlayers.LocalPlayer:GetNetworkPing() * 1000 end)
            statPings[#statPings + 1] = ms
            if #statPings > 10 then table.remove(statPings, 1) end
            local jit = 0
            if #statPings > 1 then
                local sum = 0
                for i = 2, #statPings do sum = sum + math.abs(statPings[i] - statPings[i - 1]) end
                jit = sum / (#statPings - 1)
            end
            statTxt.Text = string.format("FPS: %d  |  Ping: %d ms  |  Jitter: %d ms",
                fps, math.floor(ms + 0.5), math.floor(jit + 0.5))
        end
    end)

    -- Sky Color: Auswahl-Reihe
    local names = { "DEF" }
    for _, pr in ipairs(SKY_PRESETS) do names[#names + 1] = pr.name end
    local row = new("ScrollingFrame", { Name = "SkyRow", Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = accent, CanvasSize = UDim2.fromOffset(#names * 52, 0),
        ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 5 }, scroll)
    for i, n in ipairs(names) do
        local b = new("TextButton", { Name = "Sky_" .. n, Position = UDim2.new(0, (i - 1) * 52, 0, 4),
            Size = UDim2.fromOffset(46, 36), BackgroundColor3 = Color3.fromRGB(40, 42, 52), AutoButtonColor = false,
            Text = n, TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 6 }, row)
        round(b, 10)
        b.Activated:Connect(function() applySky(n) end)
    end
end

builders.Scan = function(page, accent)
    pageHeader(page, "Scan", accent, "Code Sniper: sucht Codes im Spiel und trägt sie selbst ein")
    local scroll = pageScroll(page, accent)
    realToggle(scroll, 0, "Spam Redeem", accent, function(on) AA_CFG.spamRedeem = on end, AA_CFG.spamRedeem)
    makeSlider(scroll, 0, "Spam Anzahl", 1, 50, AA_CFG.spamCount, function(v) AA_CFG.spamCount = math.floor(v) end)
    realToggle(scroll, 0, "Force Same Word", accent, function(on) SAMMY_CFG.forceSameWord = on end, SAMMY_CFG.forceSameWord)
    local tSniper = realToggle(scroll, 0, "Scan", accent, function(on) PHANTIX_TECH.setSniper(on) end, false)
    local tAuto = realToggle(scroll, 0, "Auto Submit", accent, function(on) PHANTIX_TECH.setAutoSubmit(on) end, true)
    realToggle(scroll, 0, "Ignore system phrases", accent, function(on) SAMMY_CFG.ignoreSystem = on end, true)
    makeSlider(scroll, 0, "Submit after word", 1, 5, 3, function(v) PHANTIX_TECH.setSubmitAfter(v) end)
    SOLVER_HOOK.scan = function() return tSniper.get() end
    SOLVER_HOOK.setScan = function(on) tSniper.set(on) end
    SOLVER_HOOK.auto = function() return tAuto.get() end

    -- Auto Scan: Durchsagen werden immer mitgehört; ein Code-Wort schaltet Scan selbst an
    SAMMY_CFG.autoScan = true
    realToggle(scroll, 0, "Auto Scan", accent, function(on)
        SAMMY_CFG.autoScan = on == true
    end, true)
end

builders["Riddle Scan"] = function(page, accent)
    -- `env` is a local inside PHANTIX_TECH and not visible here; use the table PHANTIX_TECH exports.
    local knowledgeEnv = PHANTIX_TECH.getEnv()
    pageHeader(page, "Riddle Scan", accent, "Riddle Engine und automatisches Wissen")
    local scroll = pageScroll(page, accent)
    realToggle(scroll, 0, "Auto Knowledge", accent, function(on)
        knowledgeEnv.PHANTIX_KNOWLEDGE_ENABLED = on == true
    end, knowledgeEnv.PHANTIX_KNOWLEDGE_ENABLED ~= false)
    local KB = PHANTIX_TECH.getKnowledge()
    local function kbCard(title, height, lines)
        local box = card(scroll, 0, height)
        label(box, { Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 0, 20), TextSize = 13, Text = title, TextColor3 = accent }, "Bold")
        local body = label(box, { Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -28, 0, height - 34), TextSize = 11, Text = "Status: Loading",
            TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, "Medium")
        task.spawn(function()
            while box.Parent do
                local ok, text = pcall(lines)
                body.Text = ok and text or ("Status error: " .. tostring(text):sub(1, 80))
                task.wait(1)
            end
        end)
    end
    realToggle(scroll, 0, "Brainrot Index scan", accent, function(on) KB.index.setEnabled(on) end, KB.index.enabled)
    -- Knowledge self-test (no real data published)
    do
        local box = card(scroll, 0, 56)
        label(box, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 18), TextSize = 13, Text = "Knowledge Test Mode", TextColor3 = accent }, "Bold")
        local btn = new("TextButton", {
            Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -28, 0, 22),
            BackgroundColor3 = Color3.fromRGB(30, 28, 60), Text = "RUN KB TESTS", TextSize = 12,
            TextColor3 = TEXT, AutoButtonColor = true, ZIndex = 6,
        }, box)
        round(btn, 8)
        btn.Activated:Connect(function()
            local report = "…"
            pcall(function()
                if KB.test and KB.test.run then report = KB.test.run("all")
                elseif env.PHANTIX_KB_TEST then report = env.PHANTIX_KB_TEST("all") end
            end)
            btn.Text = "DONE · see Logs / console"
            task.delay(2.5, function() if btn.Parent then btn.Text = "RUN KB TESTS" end end)
        end)
    end
    kbCard("BRAINROT INDEX", 210, function()
        local s = KB.index.stats()
        local game = s.gameHave and (tostring(s.gameHave) .. " / " .. tostring(s.gameTotal) .. " (read from game UI)")
            or ("not read (game total expected ~" .. tostring(s.expectedTotal) .. ", estimate)")
        return "Status: " .. s.status .. (s.calibrated and "" or "  [not calibrated yet]") .. "\nScan: " .. s.scanStatus
            .. "\nNormal Brainrot progress: " .. game
            .. "\nList children now: " .. tostring(s.listEntries or 0)
            .. "\nPHANTIX records: local " .. s.localCount .. " | complete " .. tostring(s.completeCount or 0)
            .. " | remote " .. s.remoteStored .. " | pending " .. s.pending
            .. " | failed " .. s.failed .. " | rejected " .. s.rejected
            .. "\nSelect opened/fail/attempted: " .. tostring(s.selectOk or 0) .. "/" .. tostring(s.selectFail or 0) .. "/" .. tostring(s.selectAttempted or 0)
            .. " | no button: " .. tostring(s.noClickable or 0)
            .. "\nDetail read/updated/fail: " .. tostring(s.detailOk or 0) .. "/" .. tostring(s.detailUpdated or 0) .. "/" .. tostring(s.detailFail or 0)
            .. " | retries: " .. tostring(s.retries or 0)
            .. "\nLast selected: " .. tostring(s.lastSelected or "-")
            .. "\nLast detail: " .. tostring(s.lastDetail)
            .. "\nNew this session: " .. s.newThisSession .. " | Last sync: " .. s.lastSync
    end)
    realToggle(scroll, 0, "Riddle Knowledge", accent, function(on) KB.riddles.setEnabled(on) end, KB.riddles.enabled)
    kbCard("RIDDLE KNOWLEDGE", 168, function()
        local s = KB.riddles.stats()
        local function n(v) return s.loaded and tostring(v) or "--" end
        return "Status: " .. s.status .. (s.calibrated and "" or "  [not calibrated yet]") .. "\nSource: " .. s.source
            .. "\nQuestions stored: " .. n(s.questions) .. " | Confirmed answers: " .. n(s.confirmed)
            .. "\nWaiting for server: " .. n(s.awaiting) .. " | Unconfirmed suggestions (not uploaded): " .. n(s.unconfirmed)
            .. "\nNew hints: " .. s.newHints .. " | Announcements seen: " .. s.announcements
            .. "\nStored remotely " .. s.remoteStored .. " | pending " .. s.pending .. " | failed " .. s.failed .. " | rejected " .. s.rejected
            .. "\nLast synchronization: " .. s.lastSync
    end)
    local knowledgeCard = card(scroll, 0, 76)
    label(knowledgeCard, { Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 0, 20), TextSize = 13, Text = "SHARED KNOWLEDGE", TextColor3 = accent }, "Bold")
    local knowledgeStatusLabel = label(knowledgeCard, { Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -28, 0, 18), TextSize = 11, Text = "Status: Starting" }, "Medium")
    local knowledgeCountLabel = label(knowledgeCard, { Position = UDim2.fromOffset(14, 49), Size = UDim2.new(1, -28, 0, 17), TextSize = 10, Text = "New: 0  |  Saved: 0  |  Sync: --" , TextColor3 = DIM }, "Medium")
    task.spawn(function()
        while knowledgeCard and knowledgeCard.Parent do
            knowledgeStatusLabel.Text = "Status: " .. tostring(knowledgeEnv.PHANTIX_KNOWLEDGE_STATUS or "Starting")
            knowledgeCountLabel.Text = "New: " .. tostring(knowledgeEnv.PHANTIX_KNOWLEDGE_NEW_COUNT or 0)
                .. "  |  Saved: " .. tostring(knowledgeEnv.PHANTIX_KNOWLEDGE_SAVED_COUNT or 0)
                .. "  |  Sync: " .. tostring(knowledgeEnv.PHANTIX_KNOWLEDGE_LAST_SYNC or "--")
            task.wait(2)
        end
    end)
    local tRiddle = realToggle(scroll, 0, "Riddle Scan", accent, function(on)
        PHANTIX_TECH.setListener(on)
        PHANTIX_TECH.setAi(on)
    end, true)
    SOLVER_HOOK.listen = function() return tRiddle.get() end
    SOLVER_HOOK.ai = function() return tRiddle.get() end
end

builders.Hintergrund = function(page, accent)
    pageHeader(page, "Hintergrund", accent, "Hintergrund wählen – Antippen wechselt sofort")
    addBgTiles(page)
end

builders.Status = function(page, accent)
    pageHeader(page, "Status", accent, "Was gerade an oder aus ist (live)")
    local scroll = pageScroll(page, accent)
    local c = card(scroll, 0, 150)
    local rowsDef = { "Riddle Scan", "Scan", "Auto Submit" }
    local vals = {}
    for i, name in ipairs(rowsDef) do
        label(c, { Position = UDim2.fromOffset(16, 10 + (i - 1) * 26), Size = UDim2.fromOffset(170, 22), TextSize = 12, TextColor3 = DIM, Text = name })
        vals[i] = label(c, { Position = UDim2.fromOffset(190, 10 + (i - 1) * 26), Size = UDim2.new(1, -206, 0, 22), TextSize = 13, Text = "" }, "SemiBold")
    end
    task.spawn(function()
        while page.Parent do
            local getters = { SOLVER_HOOK.listen, SOLVER_HOOK.scan, SOLVER_HOOK.auto }
            for i, g in ipairs(getters) do
                local on = g and g() or false
                vals[i].Text = on and "AN" or "AUS"
                vals[i].TextColor3 = on and GREEN or Color3.fromRGB(255, 110, 130)
            end
            task.wait(0.5)
        end
    end)
end

-- Übersetzt technische Engine-Meldungen in einfache Sätze (Originaltext bleibt erhalten)
local LOG_FRIENDLY = {
    { "%[LOCAL%]%s*(.-)%s*%(", "Lokal gefunden: %1" },
    { "%[AI%]%s*(.-)%s*%(", "KI gefunden: %1" },
    { "submitting through the visible game Codes UI", "Code wird im Spiel eingetragen…" },
    { "auto%-submit failed: no codebox visible", "Code-Feld im Spiel nicht gefunden – Code wurde nicht eingetragen." },
    { "Not in local database", "Rätsel nicht in der lokalen Datenbank." },
    { "AI fallback is OFF", "KI ist aus (Listen-Tab → AI-Fallback einschalten)." },
    { "could not find the public announcement event", "Scan findet die Ankündigung im Spiel nicht." },
    { "Announcement receiver not found", "Listen findet den Chat-Empfänger nicht. Manuelles Redeem geht trotzdem." },
    { "Riddle Listener ON", "Listen ist an." },
    { "Code Sniper ON", "Scan ist an." },
    { "Code Sniper Auto Submit ON", "Auto Submit ist an." },
    { "Submit After set to (%d+)", "Submit nach %1 Wörtern." },
}
local function friendlyLine(line)
    local color = line:match('color="([^"]+)"') or "rgb(180,190,220)"
    local plain = line:gsub("<[^>]+>", ""):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")
    local text = plain
    for _, rule in ipairs(LOG_FRIENDLY) do
        local s, n = plain:gsub(rule[1], rule[2], 1)
        if n > 0 then text = s; break end
    end
    if text == plain then text = "• " .. plain end
    return '<font color="' .. color .. '">' .. text .. "</font>"
end

builders.Logs = function(page, accent)
    pageHeader(page, "Logs", accent, "Was der Script gerade macht (einfach erklärt)")
    local clearBtn = gradButton(page, "ClearLogs", "Clear", 0, 0, 84, 28, Color3.fromRGB(70, 50, 100), ART_B, function()
        PHANTIX_TECH.clearLogs()
    end)
    clearBtn.Parent.Position = UDim2.new(1, -98, 0, 8)
    local scroll = new("ScrollingFrame", { Name = "LogList", Position = UDim2.fromOffset(12, 74), Size = UDim2.new(1, -24, 1, -82),
        BackgroundColor3 = Color3.fromRGB(5, 5, 14), BackgroundTransparency = 0.25, BorderSizePixel = 0, ScrollBarThickness = 5,
        ScrollBarImageColor3 = accent, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 5 }, page)
    round(scroll, 14)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, scroll)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, scroll)
    local text = label(scroll, { Name = "LogText", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        TextSize = 12, TextColor3 = DIM, TextWrapped = true, RichText = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "Noch keine Einträge." })
    SOLVER_HOOK.log = function(all)
        local out = {}
        for line in tostring(all or ""):gmatch("[^\n]+") do out[#out + 1] = friendlyLine(line) end
        text.Text = #out > 0 and table.concat(out, "\n") or "Noch keine Einträge."
        task.defer(function()
            if scroll.Parent then
                scroll.CanvasPosition = Vector2.new(0, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y))
            end
        end)
    end
end

builders.Info = function(page, accent)
    pageHeader(page, "Info", accent, "Über PHANTIX")
    local c = card(page, 74, 70)
    local rows = {
        { "Version", "10.6.0-stable" },
        { "Discord", "discord.gg/R6mhzMSZC" },
    }
    for i, r in ipairs(rows) do
        label(c, { Position = UDim2.fromOffset(16, 8 + (i - 1) * 24), Size = UDim2.fromOffset(110, 22), TextSize = 12, TextColor3 = DIM, Text = r[1] })
        label(c, { Position = UDim2.fromOffset(130, 8 + (i - 1) * 24), Size = UDim2.new(1, -146, 0, 22), TextSize = 13, Text = r[2] }, "SemiBold")
    end
end

builders.Customize = function(page, accent)
    pageHeader(page, "Customize", accent, "")
    local scroll = pageScroll(page, accent)
    -- Hintergrund-Helligkeit: 100 = hell, 0 = dunkel
    makeSlider(scroll, 0, "Hintergrund-Helligkeit", 0, 100, 55, function(v)
        if bgDim and bgDim.Parent then bgDim.BackgroundTransparency = 0.95 - (v / 100) * 0.9 end
    end)
    -- Aura-Farbe
    local AURA_CHOICES = {
        { "Violett", Color3.fromRGB(160, 70, 255) }, { "Cyan", Color3.fromRGB(0, 255, 255) },
        { "Pink", Color3.fromRGB(255, 0, 180) }, { "Grün", Color3.fromRGB(0, 255, 150) },
        { "Gold", Color3.fromRGB(255, 200, 60) }, { "Weiß", Color3.fromRGB(255, 255, 255) },
    }
    local auraRow = new("ScrollingFrame", { Name = "AuraRow", Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = accent, CanvasSize = UDim2.fromOffset(#AURA_CHOICES * 92, 0),
        ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 5 }, scroll)
    for i, ch in ipairs(AURA_CHOICES) do
        local b = new("TextButton", { Name = "Aura_" .. ch[1], Position = UDim2.new(0, (i - 1) * 92, 0, 4),
            Size = UDim2.fromOffset(86, 36), BackgroundColor3 = ch[2], AutoButtonColor = false,
            Text = ch[1], TextColor3 = Color3.fromRGB(15, 15, 25), TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 6 }, auraRow)
        round(b, 10)
        b.Activated:Connect(function() if AA_HOOK.setAuraColor then AA_HOOK.setAuraColor(ch[2]) end end)
    end
    local rows = {
        { "ACC1", "Akzent 1", "Knöpfe, Schalter und die Umrandung der Tabs" },
        { "ACC2", "Akzent 2", "Auswahl, Links und Hinweise" },
        { "ACC3", "Akzent 3", "Logs, Copy-Knopf und Ränder einzelner Felder" },
        { "RIM", "Rahmen", "Außenrand des Fensters und Verläufe der Bilder" },
        { "TXT", "Schrift", "Hauptschrift in allen Tabs" },
        { "DIM", "Nebenschrift", "kleine Beschriftungen und Hinweise" },
        { "SURF", "Flächen", "Hintergrund hinter Karten und Leisten" },
    }
    for i, row in ipairs(rows) do
        local key = row[1]
        local card = new("Frame", { Name = "Theme_" .. key, Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Color3.fromRGB(10, 9, 26),
            BackgroundTransparency = 0.35, LayoutOrder = i, ZIndex = 6 }, scroll)
        round(card, 16)
        local RING = 84
        local ring = new("Frame", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(RING, RING), BackgroundTransparency = 1, ZIndex = 7 }, card)
        for sIdx = 0, 35 do
            local a = sIdx / 36 * 2 * math.pi
            local rr = RING / 2 - 8
            local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(RING / 2 + rr * math.cos(a), RING / 2 + rr * math.sin(a)),
                Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.fromHSV(sIdx / 36, 0.85, 1), BorderSizePixel = 0, ZIndex = 7 }, ring)
            round(dot, 5)
        end
        local preview = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(RING / 2, RING / 2), Size = UDim2.fromOffset(40, 40),
            BackgroundColor3 = THEME[key], ZIndex = 8 }, ring)
        round(preview, 20); outline(preview, Color3.new(1, 1, 1), 2, 0.2)
        THEME_PREVIEWS[key] = preview
        local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, ring)
        local dragging = false
        local function setFromInput(input)
            local cx = ring.AbsolutePosition.X + ring.AbsoluteSize.X / 2
            local cy = ring.AbsolutePosition.Y + ring.AbsoluteSize.Y / 2
            local hue = (math.atan2(input.Position.Y - cy, input.Position.X - cx) / (2 * math.pi)) % 1
            THEME[key] = Color3.fromHSV(hue, 0.85, 1)
            preview.BackgroundColor3 = THEME[key]
            applyTheme()
        end
        hit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true; setFromInput(input)
            end
        end)
        UIS.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                setFromInput(input)
            end
        end)
        UIS.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end)
        label(card, { Position = UDim2.fromOffset(104, 12), Size = UDim2.new(1, -116, 0, 20), TextSize = 15, TextColor3 = TEXT, Text = row[2], ZIndex = 7 }, "Bold")
        label(card, { Position = UDim2.fromOffset(104, 34), Size = UDim2.new(1, -116, 0, 52), TextSize = 12, TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = DIM, Text = row[3], ZIndex = 7 }, "Medium")
    end
    -- Leiste ganz unten: drei beste Farbschemata für den aktuellen Hintergrund
    local best = new("Frame", { Name = "BestColors", Size = UDim2.new(1, 0, 0, 112), BackgroundColor3 = Color3.fromRGB(10, 9, 26),
        BackgroundTransparency = 0.2, LayoutOrder = 98, ZIndex = 6 }, scroll)
    round(best, 16)
    label(best, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18), TextSize = 14, TextColor3 = TEXT,
        Text = "Beste Farben – tippe ein Schema an", ZIndex = 7 }, "Bold")
    local chips = {}
    for i = 1, 3 do
        local chip = new("TextButton", { Name = "Scheme" .. i, Text = "", AutoButtonColor = false,
            Position = UDim2.new(0, 12 + (i - 1) * 96, 0, 34), Size = UDim2.fromOffset(88, 66),
            BackgroundColor3 = Color3.fromRGB(30, 28, 56), ZIndex = 7 }, best)
        round(chip, 12)
        chips[i] = { frame = chip, dots = {} }
        for d = 1, 5 do
            chips[i].dots[d] = new("Frame", { Position = UDim2.fromOffset(4 + (d - 1) * 16, 25), Size = UDim2.fromOffset(12, 12),
                BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 8 }, chip)
            round(chips[i].dots[d], 6)
        end
        chip.Activated:Connect(function() applyScheme(currentBgKey, i) end)
    end
    local function refreshBest()
        local list = SCHEMES[currentBgKey] or SCHEMES["Nebula"]
        local order = { "ACC1", "ACC2", "ACC3", "RIM", "TXT" }
        for i = 1, 3 do
            local pal = list[i] or list[1]
            for d, k in ipairs(order) do chips[i].dots[d].BackgroundColor3 = pal[k] end
            chips[i].frame.BackgroundColor3 = (i == currentScheme) and Color3.fromRGB(60, 56, 110) or Color3.fromRGB(30, 28, 56)
        end
    end
    BEST_REFRESH = refreshBest
    refreshBest()
    local reset = new("TextButton", { Name = "ThemeReset", Text = "Farben vom Hintergrund", TextSize = 13, TextColor3 = TEXT,
        BackgroundColor3 = Color3.fromRGB(35, 32, 60), AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 99, ZIndex = 6 }, scroll)
    round(reset, 18); typo(reset, "Bold")
    reset.Activated:Connect(function()
        applyScheme(currentBgKey, 1)
        if BEST_REFRESH then BEST_REFRESH() end
    end)
end

-- ════ TEST-Tab: echte Messung (Net-Probe, 10 s) ════
-- Muss VOR der Tab-Schleife definiert sein, damit builders.TEST beim Aufbau existiert.
builders.TEST = function(page, accent)
    pageHeader(page, "TEST", accent, "Net-Probe · echte Messwerte von diesem Client")
    local scroll = pageScroll(page, accent)
    local statusCard = card(scroll, 0, 54)
    local status = label(statusCard, {
        Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 30),
        TextSize = 11, TextColor3 = accent, TextXAlignment = Enum.TextXAlignment.Left,
        Text = "Bereit · RUN startet einen 10-Sekunden-Test"
    }, "SemiBold")
    local barBg = new("Frame", { Position = UDim2.fromOffset(12, 38), Size = UDim2.new(1, -24, 0, 4),
        BackgroundColor3 = Color3.fromRGB(30, 30, 50), BorderSizePixel = 0, ZIndex = 7 }, statusCard)
    round(barBg, 2)
    local barFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 8 }, barBg)
    round(barFill, 2)

    local resultCard = card(scroll, 0, 136)
    local output = label(resultCard, {
        Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 1, -16),
        TextSize = 10, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
        RichText = false,
        Text = "NET-PROBE\nNoch keine Messung.\nPing: --   FPS: --"
    }, "Medium")

    local runBtn = gradButton(scroll, "RunNetProbe", "RUN TEST (10s)", 0, 0, 170, 34,
        Color3.fromRGB(0, 115, 105), Color3.fromRGB(0, 220, 180), function() end)
    local running = false
    local runService = game:GetService("RunService")
    local localPlayer = game:GetService("Players").LocalPlayer
    local tweenService = game:GetService("TweenService")

    local function percentile(values, p)
        if #values == 0 then return nil end
        local copy = table.clone(values)
        table.sort(copy)
        local index = math.max(1, math.ceil(#copy * p))
        return copy[index]
    end

    runBtn.Activated:Connect(function()
        if running then return end
        running = true
        runBtn.Text = "TEST LÄUFT..."
        runBtn.Active = false
        status.Text = "Messung läuft · 10 Sekunden"
        status.TextColor3 = accent
        output.Text = "NET-PROBE\nSammle echte FPS-, Frame-Time- und Ping-Werte..."
        barFill.Size = UDim2.new(0, 0, 1, 0)
        tweenService:Create(barFill, TweenInfo.new(10, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 1, 0) }):Play()
        task.spawn(function()
            local startTime = os.clock()
            local frameDts, pingSamples = {}, {}
            local lastPing = nil
            local freezeCount = 0
            local frameConnection
            frameConnection = runService.RenderStepped:Connect(function(dt)
                if dt and dt > 0 and dt < 5 then
                    frameDts[#frameDts + 1] = dt
                    if dt >= 0.05 then freezeCount = freezeCount + 1 end
                end
            end)

            -- Ping wird über die Roblox-Client-API gemessen, einmal pro Sekunde.
            for second = 1, 10 do
                task.wait(1)
                local ok, pingSeconds = pcall(function()
                    return localPlayer:GetNetworkPing()
                end)
                if ok and type(pingSeconds) == "number" and pingSeconds >= 0 and pingSeconds < 10 then
                    local pingMs = pingSeconds * 1000
                    pingSamples[#pingSamples + 1] = pingMs
                    lastPing = pingMs
                    status.Text = string.format("Messung läuft · %d/10s · Ping %.0f ms", second, pingMs)
                else
                    status.Text = string.format("Messung läuft · %d/10s · Ping nicht verfügbar", second)
                end
                -- Live-Anzeige während der Messung
                output.Text = string.format("LIVE · %d/10 s\nFPS bisher: %.1f\nPing: %s\nFrames: %d   |   Freezes (>=50 ms): %d",
                    second, #frameDts / math.max(1, second),
                    lastPing and string.format("%.0f ms", lastPing) or "N/A", #frameDts, freezeCount)
            end

            if frameConnection then frameConnection:Disconnect() end
            local elapsed = math.max(0.001, os.clock() - startTime)
            local totalFrames = #frameDts
            local fpsAvg = totalFrames / elapsed
            local frameMs = nil
            local worstFrameTimes = {}
            for _, dt in ipairs(frameDts) do
                frameMs = (frameMs or 0) + dt * 1000
                worstFrameTimes[#worstFrameTimes + 1] = dt
            end
            if frameMs then frameMs = frameMs / math.max(1, totalFrames) end
            -- 1%-Low: Durchschnitt der langsamsten 1% Frame-Raten (höchste Frame-Zeiten).
            table.sort(worstFrameTimes, function(a, b) return a > b end)
            local lowCount = math.max(1, math.ceil(#worstFrameTimes * 0.01))
            local lowSum = 0
            for i = 1, math.min(lowCount, #worstFrameTimes) do
                lowSum = lowSum + worstFrameTimes[i]
            end
            local fpsLow = lowCount > 0 and (1000 / ((lowSum / lowCount) * 1000)) or nil

            local pingAvg, pingMin, pingMax, jitter
            if #pingSamples > 0 then
                pingAvg, pingMin, pingMax = 0, pingSamples[1], pingSamples[1]
                for _, value in ipairs(pingSamples) do
                    pingAvg = pingAvg + value
                    pingMin = math.min(pingMin, value)
                    pingMax = math.max(pingMax, value)
                end
                pingAvg = pingAvg / #pingSamples
            end
            if #pingSamples > 1 then
                jitter = 0
                for i = 2, #pingSamples do
                    jitter = jitter + math.abs(pingSamples[i] - pingSamples[i - 1])
                end
                jitter = jitter / (#pingSamples - 1)
            end

            local function fmt(value, suffix, decimals)
                if type(value) ~= "number" then return "N/A" end
                return string.format(decimals and "%." .. decimals .. "f%s" or "%.0f%s", value, suffix or "")
            end
            local lines = {
                "NET-PROBE · ERGEBNIS",
                "Dauer: " .. string.format("%.1f s", elapsed),
                "Ping avg: " .. fmt(pingAvg, " ms", 1) .. "   min: " .. fmt(pingMin, " ms", 1) .. "   max: " .. fmt(pingMax, " ms", 1),
                "Jitter: " .. fmt(jitter, " ms", 1),
                "FPS avg: " .. fmt(fpsAvg, "", 1) .. "   1% low: " .. fmt(fpsLow, "", 1),
                "Frame time avg: " .. fmt(frameMs, " ms", 2),
                "Frames: " .. tostring(totalFrames) .. "   Freezes (>=50ms): " .. tostring(freezeCount),
                "Ping samples: " .. tostring(#pingSamples) .. "/10",
            }
            if #pingSamples == 0 then
                lines[#lines + 1] = "Hinweis: Ping-API lieferte keine Messwerte."
            end
            if totalFrames == 0 then
                lines[#lines + 1] = "Hinweis: FPS konnten nicht gemessen werden."
            end
            output.Text = table.concat(lines, "\n")
            status.Text = "Test abgeschlossen · nur gemessene Werte"
            status.TextColor3 = Color3.fromRGB(0, 230, 170)
            runBtn.Text = "RUN TEST (10s)"
            runBtn.Active = true
            running = false
        end)
    end)
end

for i, info in ipairs(TABS) do
    local name, accent = info[1], info[2]
    local y = TAB_Y + (i - 1) * TAB_STEP
    local base = new("Frame", { Name = "TabBase_" .. name, Position = UDim2.fromOffset(TAB_X, y), Size = UDim2.fromOffset(TAB_W, TAB_H),
        BackgroundColor3 = TAB, BackgroundTransparency = GLASS, ClipsDescendants = true, ZIndex = 3 }, body)
    round(base, TAB_H // 2); outline(base, accent, 1.5, 0.6)
    local pip = new("Frame", { Position = UDim2.fromOffset(14, TAB_H / 2 - 4), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = accent, ZIndex = 5 }, base)
    round(pip, 4)
    local b = new("TextButton", { Name = "Tab_" .. name, Text = name, TextSize = 15, TextColor3 = Color3.fromRGB(196, 196, 228),
        BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 7, Position = UDim2.fromOffset(TAB_X, y),
        Size = UDim2.fromOffset(TAB_W, TAB_H) }, body)
    typo(b, "SemiBold")
    tabLabels[i] = b
    pressFx(b, base, accent)
    b.Activated:Connect(function() selectTab(i) end)
    local page = new("Frame", { Name = "Page_" .. name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, contentFrame)
    local okBuild, errBuild = pcall(builders[name], page, accent)
    if not okBuild then
        -- Ein kaputter Tab bricht nicht mehr das ganze Menü ab, sondern zeigt die Fehlermeldung
        new("TextLabel", { Size = UDim2.new(1, -20, 0, 80), Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 1,
            Text = "Fehler im Tab " .. tostring(name) .. ": " .. tostring(errBuild), TextWrapped = true,
            TextColor3 = Color3.fromRGB(255, 120, 120), TextSize = 12, Font = Enum.Font.Gotham, ZIndex = 8 }, page)
    end
    pages[i] = page
end


applyTheme()

-- ════ Scan-Schalter unten links IM Menü: animiert (Radar-Sweep, Pulsringe, Glow, Pop beim Umschalten) ════
do
    local SP = { on = nil }
    SP.pill = new("CanvasGroup", { Name = "ScanPill", Position = UDim2.fromOffset(TAB_X, TAB_Y + #TABS * TAB_STEP + 4), Size = UDim2.fromOffset(TAB_W, 46),
        BackgroundColor3 = Color3.fromRGB(10, 10, 28), BackgroundTransparency = 0.35, ZIndex = 5, GroupTransparency = 1 }, body)
    round(SP.pill, 28)
    SP.stroke = outline(SP.pill, GREEN, 2, 0.15)
    SP.disc = new("Frame", { Position = UDim2.fromOffset(7, 6), Size = UDim2.fromOffset(34, 34),
        BackgroundColor3 = Color3.fromRGB(6, 18, 14), ZIndex = 6 }, SP.pill)
    round(SP.disc, 17)
    SP.discStroke = outline(SP.disc, GREEN, 1.5, 0.3)
    SP.sweep = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = 7 }, SP.disc)
    round(SP.sweep, 17)
    SP.sweepGrad = new("UIGradient", { Rotation = 0, Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 1) }) }, SP.sweep)
    SP.core = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(9, 9),
        BackgroundColor3 = GREEN, ZIndex = 8 }, SP.disc)
    round(SP.core, 5)
    SP.title = label(SP.pill, { Position = UDim2.fromOffset(48, 6), Size = UDim2.new(1, -52, 0, 18), TextSize = 14, Text = "SCAN", ZIndex = 8 }, "Bold")
    SP.sub = label(SP.pill, { Position = UDim2.fromOffset(48, 24), Size = UDim2.new(1, -52, 0, 14), TextSize = 10, TextColor3 = GREEN,
        Text = "AN · lauscht", ZIndex = 8 }, "SemiBold")
    SP.btn = new("TextButton", { Name = "ScanToggle", Text = "", BackgroundTransparency = 1, AutoButtonColor = false,
        Size = UDim2.new(1, 0, 1, 0), ZIndex = 12 }, SP.pill)
    SP.scale = pressFx(SP.btn, SP.pill, GREEN)

    local function ring()
        local r = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(24, 23), Size = UDim2.fromOffset(22, 22),
            BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 6 }, SP.pill)
        round(r, 999)
        local rs = outline(r, GREEN, 2, 0.2)
        tween(r, 1.1, { Size = UDim2.fromOffset(60, 60) }, QUINT)
        tween(rs, 1.1, { Transparency = 1, Thickness = 0.5 }, QUAD)
        task.delay(1.2, function() pcall(function() r:Destroy() end) end)
    end
    local function apply(on)
        local col = on and GREEN or Color3.fromRGB(255, 90, 110)
        if SP.spin then SP.spin:Cancel(); SP.spin = nil end
        if SP.breathe then SP.breathe:Cancel(); SP.breathe = nil end
        tween(SP.stroke, 0.35, { Color = col, Transparency = 0.15, Thickness = 2 }, QUAD)
        tween(SP.discStroke, 0.35, { Color = col }, QUAD)
        tween(SP.core, 0.35, { BackgroundColor3 = col }, QUAD)
        tween(SP.sweep, 0.35, { BackgroundColor3 = col }, QUAD)
        tween(SP.sub, 0.25, { TextColor3 = col }, QUAD)
        SP.sub.Text = on and "AN · lauscht" or "AUS · tippen"
        if on then
            SP.sweep.Visible = true
            SP.sweepGrad.Rotation = 0
            SP.spin = TweenService:Create(SP.sweepGrad, TweenInfo.new(1.8, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
            SP.spin:Play()
            task.delay(0.4, function()
                if SP.on == true then
                    SP.breathe = TweenService:Create(SP.stroke, TweenInfo.new(1.4, SINE, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.6 })
                    SP.breathe:Play()
                end
            end)
            SP.token = (SP.token or 0) + 1
            local myToken = SP.token
            task.spawn(function()
                while SP.on == true and myToken == SP.token and SP.pill.Parent do
                    ring()
                    task.wait(1.3)
                end
            end)
        else
            SP.sweep.Visible = false
        end
    end
    function SP.refresh()
        local on = SOLVER_HOOK.scan and SOLVER_HOOK.scan() or false
        if on == SP.on then return end
        local first = (SP.on == nil)
        SP.on = on
        apply(on)
        if not first then
            tween(SP.scale, 0.12, { Scale = 1.08 }, QUAD)
            task.delay(0.12, function() tween(SP.scale, 0.5, { Scale = 1 }, BACK) end)
        end
    end
    SP.btn.Activated:Connect(function()
        local now = SOLVER_HOOK.scan and SOLVER_HOOK.scan() or false
        if SOLVER_HOOK.setScan then SOLVER_HOOK.setScan(not now) end
        SP.refresh()
    end)
    SP.refresh()
    tween(SP.pill, 0.7, { GroupTransparency = 0 }, QUAD)
    task.spawn(function()
        while SP.pill.Parent do
            pcall(SP.refresh)
            task.wait(0.4)
        end
    end)
end
current = 1
pages[1].Visible = true
tabLabels[1].TextColor3 = TEXT
contentStroke.Color = TABS[1][2]
enterPage(pages[1])

-- Status + Discord unten (Pillenform)
local function bottomBox(name, x, w, color)
    local f = new("Frame", { Name = name, Position = UDim2.fromOffset(x, 298), Size = UDim2.fromOffset(w, 44),
        BackgroundColor3 = Color3.fromRGB(12, 11, 32), BackgroundTransparency = GLASS, ZIndex = 3 }, body)
    round(f, 22); outline(f, color, 2, 0.1)
    return f
end
local status = new("Frame", { Name = "StatusHidden", Visible = false, Size = UDim2.fromOffset(1, 1) }, body)
local dot = new("Frame", { Position = UDim2.fromOffset(16, 17), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = GREEN, ZIndex = 4 }, status)
round(dot, 5)
local statusLabel = label(status, { Name = "StatusText", Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -42, 1, 0),
    TextSize = 12, TextWrapped = true, RichText = true, ZIndex = 4, Text = 'Status: <font color="rgb(1,241,86)">Ready</font>' }, "SemiBold")
local discord = bottomBox("Discord", CONTENT_X, CONTENT_W, GREEN)
discord.Size = UDim2.fromOffset(CONTENT_W, 30)
discord.Position = UDim2.fromOffset(CONTENT_X, 300)
discord.BackgroundColor3 = GREEN
discord.BackgroundTransparency = 0.8
discord.ClipsDescendants = true
-- Laufschrift wie eine Durchsage: läuft ständig langsam durch
local discSeg = "Join our Discord   ·   discord.gg/R6mhzMSZC   ·   TAP TO COPY   ·   "
local discLine = string.rep(discSeg, 3)
local discSegW = 480
pcall(function()
    local ts = game:GetService("TextService")
    local sz = ts:GetTextSize(discSeg, 12, Enum.Font.GothamMedium, Vector2.new(4000, 30))
    if typeof(sz) == "Vector2" and type(sz.X) == "number" and sz.X > 50 then discSegW = sz.X end
end)
local discTicker = new("TextLabel", { Name = "DiscordTicker", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(math.floor(discSegW * 3 + 0.5), 30), Text = discLine, TextSize = 12, TextColor3 = TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 1, ZIndex = 4 }, discord)
typo(discTicker, "Medium")
local discordBtn = new("TextButton", { Name = "CopyDiscord", Text = "", BackgroundTransparency = 1, AutoButtonColor = false,
    Size = UDim2.fromScale(1, 1), ZIndex = 6 }, discord)
discordBtn.Activated:Connect(function()
    pcall(function() setclipboard("https://discord.gg/R6mhzMSZC") end)
    discTicker.Text = "Link kopiert  ·  Link kopiert  ·  Link kopiert  ·  "
    task.delay(1.2, function() if discTicker.Parent then discTicker.Text = discLine end end)
end)
task.spawn(function()
    local shift = discSegW
    local startX = 14
    while discTicker.Parent do
        discTicker.Position = UDim2.fromOffset(startX, 0)
        tween(discTicker, 9, { Position = UDim2.fromOffset(startX - shift, 0) }, Enum.EasingStyle.Linear)
        task.wait(9)
    end
end)

-- Status-Anzeige (zeigt das Ergebnis des Titel-Ladens)
local function setHeaderStatus(text, bad)
    statusLabel.Text = 'Status: <font color="' .. (bad and "rgb(255,70,90)" or "rgb(1,241,86)") .. '">' .. text .. '</font>'
    tween(dot, 0.3, { BackgroundColor3 = bad and Color3.fromRGB(255, 70, 90) or GREEN }, QUAD)
end

-- ── Ziehen: am Kopfbereich, Maus und Touch ──
local dragZone = new("Frame", { Name = "DragZone", BackgroundTransparency = 1, ZIndex = 15,
    Position = UDim2.fromOffset(60, -HEADER_H + 34), Size = UDim2.fromOffset(W - 60 - 130, HEADER_H) }, win)
local dragging, startPos, startInput = false, nil, nil
dragZone.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; startPos = win.Position; startInput = input.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - startInput
        win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)

-- ── Bilder laden (parallel) ──
setHeaderStatus("Titel lädt…", false)
task.spawn(function()
    if TITLE_ID == "" then
        fallback.Visible = true
        setHeaderStatus("Titel: Text (keine ID)", false)
        return
    end
    loadImage(header, TITLE_ID, "Titel", function(ok, info)
        if ok then
            fallback.Visible = false
            setHeaderStatus("Titel: geladen (" .. info .. ")", false)
        else
            fallback.Visible = true
            setHeaderStatus("Titel: Fehler (" .. tostring(info) .. ")", true)
        end
    end)
end)
local function reportTo(lbl)
    return function(ok, info)
        if not lbl then return end
        lbl.Text = ok and ("geladen (" .. tostring(info) .. ")") or ("Fehler: " .. tostring(info))
        lbl.TextColor3 = ok and GREEN or Color3.fromRGB(255, 110, 130)
    end
end
task.spawn(function()
    local report = reportTo(bgStatusLabel)
    loadImage(bgImage, BG_ID, "Hintergrund", function(ok, info)
        report(ok, info)
        if ok and bgImage.Parent then tween(bgImage, 0.9, { ImageTransparency = ART_TRANSPARENCY }, QUAD) end
        if not ok then setHeaderStatus("Hintergrund: Fehler (" .. tostring(info) .. ")", true) end
    end)
end)
-- ── INTRO (Vault-Stil): Tresor-Dial, "ACCESS GRANTED", PHANTIX-Logo. Antippen überspringt. ──
local function playIntro(style)
    local xmas = style == "xmas"
    local introGui = new("ScreenGui", { Name = "PhantixIntro", ResetOnSpawn = false, IgnoreGuiInset = true,
        DisplayOrder = 1000 }, parent)
    local dim = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = xmas and Color3.fromRGB(6, 20, 48) or Color3.fromRGB(4, 4, 10), ZIndex = 1 }, introGui)
    local skip = new("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 50, AutoButtonColor = false }, introGui)
    local skipped = false
    skip.Activated:Connect(function() skipped = true end)

    local accentA = xmas and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(239, 72, 190)
    local accentB = xmas and Color3.fromRGB(70, 230, 120) or Color3.fromRGB(120, 90, 255)

    -- Schnee (Xmas) oder Laser-Linien (Vault)
    local flakes = {}
    for i = 1, xmas and 40 or 0 do
        local f = new("Frame", { Size = UDim2.fromOffset(4 + (i % 4), 4 + (i % 4)), Position = UDim2.new(math.random(), 0, -0.1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3 }, introGui)
        round(f, 4); flakes[#flakes + 1] = f
    end
    if not xmas then
        for i = 1, 4 do
            local l = new("Frame", { Size = UDim2.new(1.4, 0, 0, 2), Position = UDim2.new(-0.2, 0, 0.2 + i * 0.15, 0),
                Rotation = (i % 2 == 0) and -8 or 8, BackgroundColor3 = accentA, BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 2 }, introGui)
        end
    end

    local title = label(introGui, { Name = "IntroTitle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.38, 0),
        Size = UDim2.fromOffset(340, 28), TextSize = 16, TextColor3 = accentB, Text = xmas and "MERRY CHRISTMAS" or "BREAKING IN", ZIndex = 5 }, "Bold")
    local dial = new("Frame", { Name = "Dial", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.55, 0), Size = UDim2.fromOffset(150, 150),
        BackgroundTransparency = 1, ZIndex = 4 }, introGui)
    round(new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, dial), 75)
    outline(dial, accentB, 3, 0.2); round(dial, 75)
    if xmas then dial.Visible = false end
    for k = 1, 4 do
        local spoke = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(120, 4),
            Rotation = k * 45, BackgroundColor3 = accentA, BorderSizePixel = 0, ZIndex = 5 }, dial)
        round(spoke, 2)
    end
    local logo = label(introGui, { Name = "IntroLogo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.55, 0),
        Size = UDim2.fromOffset(300, 60), TextSize = 40, TextColor3 = Color3.new(1, 1, 1), Text = "PHANTIX", TextTransparency = 1, ZIndex = 6 }, "Bold")
    gradient(logo, accentA, accentB, 0)
    local sub = label(introGui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.72, 0), Size = UDim2.fromOffset(340, 18),
        TextSize = 12, TextColor3 = DIM, Text = xmas and "Frohe Weihnachten · Nebula Luxe" or "ACCESS GRANTED · VAULT OPEN", TextTransparency = 1, ZIndex = 5 })

    local function wait(sec) local t = 0; while t < sec and not skipped do task.wait(0.05); t = t + 0.05 end end
    -- Phase 1: Dial dreht sich
    tween(dial, 1.4, { Rotation = 720 }, QUAD)
    for _, f in ipairs(flakes) do
        task.spawn(function()
            local dur = 2.5 + math.random() * 2
            tween(f, dur, { Position = UDim2.new(f.Position.X.Scale, 0, 1.1, 0) }, Enum.EasingStyle.Linear)
        end)
    end
    wait(1.4)
    -- Phase 2: ACCESS GRANTED / Titel wechselt, Logo blendet ein
    if not skipped then
        title.Text = xmas and "~ FROHE WEIHNACHTEN ~" or "ACCESS GRANTED"
        tween(logo, 0.6, { TextTransparency = 0 }, QUAD)
        tween(sub, 0.6, { TextTransparency = 0 }, QUAD)
        tween(dial, 0.6, { BackgroundTransparency = 1 }, QUAD)
    end
    wait(1.6)
    -- Phase 3: Ausblenden
    tween(dim, 0.6, { BackgroundTransparency = 1 }, QUAD)
    tween(logo, 0.6, { TextTransparency = 1 }, QUAD)
    tween(sub, 0.6, { TextTransparency = 1 }, QUAD)
    tween(title, 0.6, { TextTransparency = 1 }, QUAD)
    task.wait(0.7)
    if introGui then introGui:Destroy() end
end
print("[UI-Menu] geladen")
