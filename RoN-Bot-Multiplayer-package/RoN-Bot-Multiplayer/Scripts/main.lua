-- =====================================================================
-- RoNBotMultiplayer v0.0.0-dev
-- AI SWAT bots in Ready or Not co-op (always four, as in single player),
-- commanded by every player.
--
-- Based on:
--   * Armed Up 'N' Ready (MIT, RGB-Outl4w): bot spawning through native
--     game code (SpawnPolice): AI, SWATManager registration and
--     loadouts match single player.
--   * SwatAICoop v1.70: client -> host commands through hidden chat,
--     native command-menu relay, per-member loadout selection in the
--     multiplayer locker, and client-side grenade replication fixes.
--
-- The host MUST have the mod. Clients install it to command the bots
-- (without it, they can still play normally and see the bots).
-- Roles are detected automatically: the host has the GameMode; clients do not.
--
-- No added keys. The multiplayer locker's native member dropdown also lists
-- the bots (as in single player); select the element (all/Red/Blue) with
-- the native command menu's mouse wheel.
-- =====================================================================

local UEHelpers = require("UEHelpers")

-- ============================ configuration ============================
-- true = always four bots, regardless of player count.
-- false = bots fill empty slots up to SQUAD_SIZE (as in Armed Up 'N' Ready).
local ALWAYS_FOUR_BOTS = true
-- true = if the game fails to equip a bot from the locker, apply its
-- Alpha..Delta loadout manually (see the fallback-loadout section).
local FALLBACK_LOADOUT = true
-- true = at mission start, if any bot carries a ballistic shield, give the
-- native "deploy shield" order so the shield bearer equips it immediately.
local AUTO_DEPLOY_SHIELD = true
local SQUAD_SIZE   = 5   -- used only when ALWAYS_FOUR_BOTS = false
local MAX_BOTS     = 4   -- SpawnPolice always creates four officers, never more
-- Native "spawn SWAT in multiplayer" switch (not flagged as a cheat).
local CVAR         = "a.RonSpawnSwatInIncompatibleMode"
local MS_PLAYING   = 2   -- EMatchState::MS_Playing
local CHAT_PREFIX  = "!rbm"
local AIM_DISTANCE = 800.0
-- Antispam: the same verb is sent at most once every N seconds.
-- Rapid chat RPC calls caused host crashes in SwatAICoop.
local SEND_MIN_INTERVAL = 0.5
-- ========================================================================

local function Log(msg)
    -- Logging must NEVER throw: an error inside ExecuteInGameThread
    -- aborts in native context and can crash the game.
    pcall(print, "[RoNBotMultiplayer] " .. tostring(msg) .. "\n")
end

local function Valid(o)
    if o == nil then return false end
    local ok, v = pcall(function() return o:IsValid() end)
    return ok and v == true
end

-- Hook parameters arrive as RemoteUnrealParam and must be unwrapped.
local function Unwrap(v)
    if type(v) == "userdata" then
        local hasGet = false
        pcall(function() hasGet = (v.get ~= nil) end)
        if hasGet then
            local ok, out = pcall(function() return v:get() end)
            if ok then return out end
            return nil
        end
    end
    return v
end

local _ksl
local function NameOf(o)
    if not _ksl then _ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") end
    local n = "none"
    if o then pcall(function() n = _ksl:GetObjectName(o):ToString() end) end
    return n
end

local function FullNameOf(o)
    local n = ""
    if o then pcall(function() n = o:GetFullName() end) end
    return n
end

-- ======================= per-world caches =======================
-- FindAllOf scans the entire GUObjectArray (~60 ms measured in SwatAICoop):
-- find the local PC and SWATManager once per map. A new PlayerController
-- is created on every map change, so its creation signals that all
-- caches pointing to the previous world must be invalidated.
local pcCache, mgrCache, cmdWidgetCache, doorList = nil, nil, nil, nil

local function ResetWorldCaches()
    pcCache, mgrCache, cmdWidgetCache, doorList = nil, nil, nil, nil
end


local function LocalPC()
    if Valid(pcCache) then return pcCache end
    pcCache = nil
    local pcs = FindAllOf("PlayerController")
    if not pcs then return nil end
    for i = 1, #pcs do
        local pc = pcs[i]
        -- The host also has client PCs: select the LOCAL controller,
        -- rather than the first result (UEHelpers.GetPlayerController gets this wrong).
        local ok, isLocal = pcall(function() return pc:IsValid() and pc:IsLocalPlayerController() end)
        if ok and isLocal then
            pcCache = pc
            return pc
        end
    end
    return nil
end

local function LocalPawn()
    local pc = LocalPC()
    if not pc then return nil end
    local pawn = nil
    pcall(function() pawn = pc.Pawn end)
    if Valid(pawn) then return pawn end
    return nil
end

-- The mod acts ONLY in multiplayer: no added bots, keys, UI options
-- or grenade replication in single player. Standalone = single player / offline.
local function IsMultiplayerSession()
    local pc = LocalPC()
    if not pc then return false end
    local ok, standalone = pcall(function()
        return UEHelpers.GetKismetSystemLibrary():IsStandalone(pc:GetWorld())
    end)
    return ok and standalone == false
end

-- Host = the local PC's world has an authoritative GameMode (server only).
local function IsHost()
    local pc = LocalPC()
    if not pc then return false end
    local ok, res = pcall(function() return pc:GetWorld().AuthorityGameMode:IsValid() end)
    return ok and res == true
end

local function SwatManager()
    if Valid(mgrCache) then return mgrCache end
    mgrCache = nil
    local m = FindFirstOf("SWATManager")
    if Valid(m) then mgrCache = m end
    return mgrCache
end

NotifyOnNewObject("/Script/ReadyOrNot.ReadyOrNotPlayerController", function()
    ResetWorldCaches()
end)

-- =====================================================================
-- HOST: BOT SPAWNING (from Armed Up 'N' Ready, unchanged logic)
-- =====================================================================
local CoopGM, PlayerCharacterCls
local ApplyFallbackLoadouts -- defined in the fallback-loadout section
local DeploySquadShields -- defined in the command-execution section
local keep = nil        -- bots to keep in this mission; nil = single player, leave untouched
local trimPending = false
local botMission = nil  -- full name of the CoopGM where we spawned bots

-- Return world, gm if obj belongs to a co-op match hosted on this machine.
local function coopHost(obj)
    local world = obj:GetWorld()
    if not world:IsValid() then return end -- class default objects
    local gm = world.AuthorityGameMode
    CoopGM = CoopGM or StaticFindObject("/Script/ReadyOrNot.CoopGM")
    if gm:IsValid() and gm:IsA(CoopGM) then return world, gm end -- excludes clients, station and PvP
end

local function countHumans(gm)
    local n, players = 0, gm.GameState.PlayerArray
    for i = 1, #players do
        if not players[i].bIsABot then n = n + 1 end
    end
    return n
end

-- Loadout diagnostics: print each bot's actual gear to verify
-- that native spawning used the locker loadouts (Alpha..Delta).
local function LogSquadLoadouts(gm)
    pcall(function()
        local spawned = gm.SpawnedSWATAI
        for i = 1, #spawned do
            local o = spawned[i]
            if Valid(o) then
                local sg = o.InventoryComp.SpawnedGear
                local function slot(f)
                    local n = "-"
                    pcall(function() n = NameOf(Unwrap(sg[f])) end)
                    return n
                end
                Log(string.format("officer %d %s: primary=%s secondary=%s armor=%s helmet=%s",
                    i, NameOf(o), slot("Primary"), slot("Secondary"), slot("Armor"), slot("Helmet")))
            end
        end
    end)
end

-- SpawnPolice always creates four officers, then teleports SpawnedSWATAI[0..3]
-- without checks: spawning fewer crashes. Remove excess bots afterwards,
-- as the native DestroySwatTeam cheat does: controller first, then pawn.
local function trim(gm)
    local spawned = gm.SpawnedSWATAI
    local kept = {}
    for i = 1, #spawned do
        local officer = spawned[i]
        if i <= keep then
            kept[#kept + 1] = officer
        elseif officer:IsValid() then
            if officer.Controller:IsValid() then officer.Controller:K2_DestroyActor() end
            officer:K2_DestroyActor()
        end
    end
    spawned:Empty() -- do not leave destroyed officers for the game to access
    for i, officer in ipairs(kept) do spawned[i] = officer end
    gm.GameState.TotalAIOfficers = #kept -- SpawnPolice had set this to 4
    gm.GameState.TotalOfficers = #kept + 1
    Log(string.format("trimmed squad to %d bots", #kept))
end

-- ACoopGM::StartMatch calls RespawnAllPlayers(), then SpawnPolice(), which reads
-- the CVAR. PlayerCharacter construction is the last opportunity to set it.
NotifyOnNewObject("/Script/ReadyOrNot.PlayerCharacter", function(character)
    local world, gm = coopHost(character)
    if not world then return end

    local ksl = UEHelpers.GetKismetSystemLibrary()
    if ksl:IsStandalone(world) then -- single player: vanilla behavior
        keep, botMission = nil, nil
        ksl:ExecuteConsoleCommand(world, CVAR .. " 0", nil)
        return
    end

    local humans = countHumans(gm)
    if ALWAYS_FOUR_BOTS then
        keep = MAX_BOTS -- no trimming: keep the entire native squad
    else
        keep = math.max(0, math.min(MAX_BOTS, SQUAD_SIZE - humans))
    end
    botMission = keep > 0 and gm:GetFullName() or nil
    ksl:ExecuteConsoleCommand(world, CVAR .. (keep > 0 and " 1" or " 0"), nil)
    Log(string.format("humans=%d bots=%d", humans, keep))
end)

NotifyOnNewObject("/Script/ReadyOrNot.SWATCharacter", function(officer)
    if not keep or trimPending then return end
    local world, gm = coopHost(officer)
    if not world then return end
    trimPending = true
    -- Let SpawnPolice and StartMatch finish before modifying the squad.
    ExecuteWithDelay(1000, function()
        ExecuteInGameThread(function()
            trimPending = false
            if not gm:IsValid() then return end
            if keep < MAX_BOTS then trim(gm) end
        end)
    end)
    -- Native equipment may arrive after spawning: check at +6 seconds.
    ExecuteWithDelay(6000, function()
        ExecuteInGameThread(function()
            if not gm:IsValid() then return end
            ApplyFallbackLoadouts(gm)
            -- fallback loadout is asynchronous: final diagnostics run later
            ExecuteWithDelay(8000, function()
                ExecuteInGameThread(function()
                    if gm:IsValid() then
                        LogSquadLoadouts(gm)
                        -- Run after the fallback loadout finished: the shield may
                        -- be added by it, so checking earlier could miss it.
                        DeploySquadShields(gm)
                    end
                end)
            end)
        end)
    end)
end)

-- =====================================================================
-- HOST: SQUAD LEADER AND MISSION END
-- =====================================================================
local function IsAlivePlayer(pawn)
    if not Valid(pawn) then return false end
    PlayerCharacterCls = PlayerCharacterCls or StaticFindObject("/Script/ReadyOrNot.PlayerCharacter")
    local ok, alive = pcall(function()
        return pawn:IsA(PlayerCharacterCls) and pawn:GetCurrentHealth() > 0
    end)
    return ok and alive == true
end

-- The AI squad leader (leader breach and follow-up clear) is the pawn in
-- USWATManager.SquadLeader plus the PlayerState bSquadLeader flag. Update
-- both and announce via ACoopGS's native multicast (from SwatAICoop).
local function SetSquadLeader(gm, newPS, newPawn)
    local mgr = SwatManager()
    if not (mgr and Valid(newPS) and Valid(newPawn)) then return false end
    local target = FullNameOf(newPS)
    pcall(function()
        local players = gm.GameState.PlayerArray
        for i = 1, #players do
            local ps = players[i]
            if Valid(ps) then ps.bSquadLeader = (FullNameOf(ps) == target) end
        end
    end)
    pcall(function() gm.GameState:Multicast_BroadcastNewSquadLeader(newPawn) end)
    local ok = pcall(function() mgr.SquadLeader = newPawn end)
    Log("squad leader -> " .. NameOf(newPS) .. " ok=" .. tostring(ok))
    return ok
end

-- ACoopGM::AreAllPlayersDead() counts AI officers as survivors: without
-- intervention, the mission would never end after all human players die.
-- If the squad leader dies, transfer leadership to the first living
-- player (host first), keeping leader commands available.
-- Remember the last assigned leader: if the write does not take effect,
-- do not retry or rebroadcast every second for the same pawn.
local lastLeaderSet = ""

local function WatchMission()
        local gm = UEHelpers.GetGameModeBase()
        if not gm:IsValid() or gm:GetFullName() ~= botMission then return end
        if gm:GetMatchState() ~= MS_PLAYING or gm.bMissionExfiltrated then return end

        -- UE4SS cannot index arrays returned by UFunction: use the property.
        local players = gm.GameState.PlayerArray
        local firstAlive = nil
        local hostPawn = LocalPawn()
        for i = 1, #players do
            local ps = players[i]
            local pawn = ps.PawnPrivate
            if IsAlivePlayer(pawn) then
                -- prefer the host as the fallback squad leader
                if not firstAlive or FullNameOf(pawn) == FullNameOf(hostPawn) then
                    firstAlive = { ps = ps, pawn = pawn }
                end
            end
        end

        if not firstAlive then
            Log("all players down, ending mission")
            botMission = nil
            gm:StartMissionEndTimer(false)
            return
        end

        local mgr = SwatManager()
        if mgr then
            local leader = nil
            pcall(function() leader = mgr.SquadLeader end)
            local candidate = FullNameOf(firstAlive.pawn)
            if IsAlivePlayer(leader) then
                lastLeaderSet = "" -- valid leader: allow reassignment after the next death
            elseif candidate ~= lastLeaderSet then
                lastLeaderSet = candidate
                SetSquadLeader(gm, firstAlive.ps, firstAlive.pawn)
            end
        end
end

LoopAsync(1000, function()
    if not botMission then return false end -- idle tick outside missions with bots
    ExecuteInGameThread(function()
        -- An unhandled error inside ExecuteInGameThread aborts in native context.
        local ok, err = pcall(WatchMission)
        if not ok then Log("mission watch error: " .. tostring(err)) end
    end)
    return false
end)

-- =====================================================================
-- HOST: EXECUTING CLIENT COMMANDS
-- =====================================================================
-- Elements (ETeamType): 1=RED, 2=BLUE, 5=GOLD (all). Values 0, 3 and 4 crash
-- or are not valid elements: never pass them to native commands.
local TEAM_NAMES = { [5] = "GOLD", [1] = "RED", [2] = "BLUE" }

-- Resolve grenade/launcher/breach-item classes from live instances
-- carried by officers; safer than hard-coding asset paths.
local grenadeClassCache = {}
local function ResolveGrenadeClass(keyword)
    local c = grenadeClassCache[keyword]
    if Valid(c) then return c end
    grenadeClassCache[keyword] = nil
    local all = FindAllOf("BaseGrenade")
    if all then
        for i = 1, #all do
            local g = all[i]
            if Valid(g) then
                local cn = ""
                pcall(function() cn = g:GetClass():GetFullName() end)
                if string.find(cn:lower(), keyword:lower(), 1, true) then
                    local cls = nil
                    pcall(function() cls = g:GetClass() end)
                    if Valid(cls) then grenadeClassCache[keyword] = cls return cls end
                end
            end
        end
    end
    return nil
end

local launcherClassCache = nil
local function ResolveOfficerLauncherClass(mgr)
    if Valid(launcherClassCache) then return launcherClassCache end
    launcherClassCache = nil
    pcall(function()
        local arr = mgr.SwatAI
        for i = 1, #arr do
            local items = arr[i].InventoryComp.InventoryItems
            for j = 1, #items do
                local it = items[j]
                if Valid(it) and it:GetClass():GetFullName():find("Launcher_", 1, true) then
                    launcherClassCache = it:GetClass()
                    return
                end
            end
        end
    end)
    return launcherClassCache
end

-- Double door: only the primary leaf owns StackUpPoints; commands on
-- the secondary leaf are acknowledged but never executed.
local function DoorStackPointCount(d)
    local n = 0
    pcall(function() n = n + #d.FrontLeftStackUpPoints end)
    pcall(function() n = n + #d.FrontRightStackUpPoints end)
    pcall(function() n = n + #d.BackLeftStackUpPoints end)
    pcall(function() n = n + #d.BackRightStackUpPoints end)
    return n
end

-- Pointers cannot cross the network: resolve the door by position.
local function ResolveDoorNear(x, y, z)
    if not (x and y and z) then return nil end
    local cands = {}
    local all = FindAllOf("Door")
    if all then
        for i = 1, #all do
            local d = all[i]
            if Valid(d) then
                local dl = nil
                pcall(function() dl = d:K2_GetActorLocation() end)
                if dl then
                    local dx, dy, dz = dl.X - x, dl.Y - y, dl.Z - z
                    local dist = dx * dx + dy * dy + dz * dz
                    if dist <= 400 * 400 then cands[#cands + 1] = { d = d, dist = dist } end
                end
            end
        end
    end
    table.sort(cands, function(a, b) return a.dist < b.dist end)
    for i = 1, #cands do
        if DoorStackPointCount(cands[i].d) > 0 then return cands[i].d end
    end
    return cands[1] and cands[1].d or nil
end

-- Menu CommandType -> GiveBreachAndClearCommand parameters,
-- empirically decoded from SwatAICoop. EDoorBreachType: 1=Open 2=Move
-- 3=Kick 4=Shotgun 5=Ram 6=C2. Family: base+0 clear, +1 flash, +2 stinger,
-- +3 gas, +4 launcher, +5 leader; 9-bang uses the DLC range. Shotgun swaps
-- leader/launcher (59/60). Family 73-78 = leader opens the door.
local BREACH_DEF = {}
do
    local fams = {
        { base = 37, bt = 2, n9 = 137 },
        { base = 43, bt = 1, n9 = 138 },
        { base = 49, bt = 3, n9 = 139 },
        { base = 55, bt = 4, n9 = 140, launcherCt = 60, leaderCt = 59 },
        { base = 61, bt = 5, n9 = 141 },
        { base = 67, bt = 6, n9 = 142 },
        { base = 73, bt = 1, n9 = 143, famLeader = true },
    }
    local GRENS = { [1] = "flashbang", [2] = "stinger", [3] = "csgas" }
    for _, f in ipairs(fams) do
        BREACH_DEF[f.base] = { bt = f.bt, famLeader = f.famLeader }
        for off, kw in pairs(GRENS) do
            BREACH_DEF[f.base + off] = { bt = f.bt, gren = kw, famLeader = f.famLeader }
        end
        BREACH_DEF[f.n9] = { bt = f.bt, gren = "9banger", famLeader = f.famLeader }
        BREACH_DEF[f.launcherCt or (f.base + 4)] = { bt = f.bt, launcher = true }
        BREACH_DEF[f.leaderCt or (f.base + 5)] = { bt = f.bt, leader = true }
    end
end

-- Stack: 19 auto, 20 split, 21 left, 22 right -> style 0..3.
local STACK_STYLE = { [19] = 0, [20] = 1, [21] = 2, [22] = 3 }
-- Scan: observed 1=pie, 2=slide, 3=peek. Mirror (25) has no client
-- path: GiveScanDoorCommand never deploys the optiwand.
local SCAN_METHOD = { [31] = 2, [32] = 1, [33] = 3 }

local function Exec(label, team, fn)
    local ok, err = pcall(fn)
    Log("EXEC " .. label .. " team=" .. tostring(TEAM_NAMES[team] or team)
        .. " ok=" .. tostring(ok) .. (ok and "" or (" " .. tostring(err))))
end

-- Mission start: if any bot carries a shield, issue the same native order as
-- menu command 104 (GiveDeployShield) to the whole squad (GOLD). Done once per
-- mission: botMission-style guard on the GameMode name.
local shieldDeployedFor = nil
DeploySquadShields = function(gm)
    if not AUTO_DEPLOY_SHIELD then return end
    local name = gm:GetFullName()
    if shieldDeployedFor == name then return end
    local mgr = SwatManager()
    if not mgr then return end

    local bearers = 0
    pcall(function()
        local arr = mgr.SwatAI
        for i = 1, #arr do
            local items = arr[i].InventoryComp.InventoryItems
            for j = 1, #items do
                local it = items[j]
                if Valid(it) and it:GetClass():GetFullName():lower():find("shield", 1, true) then
                    bearers = bearers + 1
                    break
                end
            end
        end
    end)
    if bearers == 0 then
        Log("auto shield: no bot carries a shield")
        return
    end
    shieldDeployedFor = name
    Log("auto shield: " .. bearers .. " bot(s) with shield, deploying")
    Exec("auto-shield", 5, function() mgr:GiveDeployShield(5) end)
end

local function ExecuteDoorCommand(mgr, team, parts)
    local ctype = tonumber(parts[3])
    local door = ResolveDoorNear(tonumber(parts[4]), tonumber(parts[5]), tonumber(parts[6]))
    if not door then Log("doorcmd " .. tostring(ctype) .. ": no door near sent location") return end

    -- The client sends the game trace's impact point on the door face and
    -- its normal (x,y * 100). The host uses the same data as the native menu
    -- so the squad stacks on the correct side.
    local nx = (tonumber(parts[10]) or 100) / 100.0
    local ny = (tonumber(parts[11]) or 0) / 100.0
    local len = math.sqrt(nx * nx + ny * ny)
    if len > 0.01 then nx, ny = nx / len, ny / len else nx, ny = 1.0, 0.0 end
    local n = { X = nx, Y = ny, Z = 0.0 }
    local loc = { X = tonumber(parts[7]) or 0, Y = tonumber(parts[8]) or 0, Z = tonumber(parts[9]) or 0 }

    if STACK_STYLE[ctype] then
        Exec("stackup", team, function() mgr:GiveStackUpCommand(door, team, loc, n, true, STACK_STYLE[ctype]) end)
    elseif ctype == 29 then
        Exec("opendoor", team, function() mgr:GiveOpenDoorCommand(door, team, loc) end)
    elseif ctype == 30 then
        Exec("closedoor", team, function() mgr:GiveCloseDoorCommand(door, team, loc) end)
    elseif ctype == 26 then
        Exec("wedge", team, function() mgr:GiveWedgeDoorCommand(door, team, loc, n) end)
    elseif ctype == 24 then
        Exec("removewedge", team, function() mgr:GiveRemoveWedgeCommand(door, team, loc, n) end)
    elseif ctype == 23 then
        Exec("picklock", team, function() mgr:GivePickLockCommand(door, team, loc) end)
    elseif SCAN_METHOD[ctype] then
        Exec("scan", team, function() mgr:GiveScanDoorCommand(door, team, loc, SCAN_METHOD[ctype]) end)
    elseif ctype == 25 then
        Log("mirror: host-only command, ignored")
    elseif BREACH_DEF[ctype] then
        local def = BREACH_DEF[ctype]
        if def.launcher then
            local lCls = ResolveOfficerLauncherClass(mgr)
            if not lCls then Log("breach " .. ctype .. ": no launcher in squad inventory") return end
            Exec("breach-launcher", team, function()
                mgr:GiveBreachAndClearCommand(door, def.bt, team, loc, lCls, nil, false, false, false, false, 0, true)
            end)
        else
            -- Slot 1 (DoorBreachItemClass) carries the GRENADE, not the device:
            -- the breach method comes from the type and officers' inventory alone.
            local gren = def.gren and ResolveGrenadeClass(def.gren) or nil
            -- bWithLeader = leader opens and the squad enters (family 73-78);
            -- bWithLeaderItem = leader enters first (per-family variants).
            local wl = def.famLeader == true
            local wli = (def.leader and not def.famLeader) == true
            Exec("breach " .. ctype, team, function()
                mgr:GiveBreachAndClearCommand(door, def.bt, team, loc, gren, nil, wl, wli, false, false, 0, true)
            end)
        end
    else
        Log("doorcmd type " .. tostring(ctype) .. ": not wired")
    end
end

local function ExecuteMenuCommand(mgr, team, parts)
    local ctype = tonumber(parts[3])
    local x, y, z = tonumber(parts[4]), tonumber(parts[5]), tonumber(parts[6])
    local loc = (x and y and z) and { X = x, Y = y, Z = z } or nil
    local GRENADE_KW = { [10] = "Flashbang", [11] = "Stinger", [12] = "CSGas", [136] = "9Banger" }

    if ctype == 2 then
        Exec("fallin", team, function() mgr:GiveFallInCommand(team, 0) end)
    elseif ctype == 8 then
        Exec("hold", team, function() mgr:GiveHoldCommand(team) end)
    elseif ctype == 104 then
        Exec("shield", team, function() mgr:GiveDeployShield(team) end)
    elseif not loc then
        Log("menucmd " .. tostring(ctype) .. ": no location")
    elseif ctype == 1 then
        Exec("move", team, function() mgr:GiveMoveCommand(team, loc) end)
    elseif ctype == 7 then
        Exec("cover", team, function() mgr:GiveCoverAreaCommand(team, loc) end)
    elseif ctype == 13 then
        Exec("chemlight", team, function() mgr:GiveDropChemlightAtLocation(team, loc) end)
    elseif ctype == 34 then
        Exec("search", team, function() mgr:GiveSearchAndSecureCommand(team, loc, false) end)
    elseif GRENADE_KW[ctype] then
        local cls = ResolveGrenadeClass(GRENADE_KW[ctype])
        if not cls then Log("deploy " .. GRENADE_KW[ctype] .. ": class not resolved") return end
        Exec("deploy " .. GRENADE_KW[ctype], team, function() mgr:GiveDeployGrenadeAtLocation(team, loc, cls) end)
    else
        Log("menucmd: unmapped CommandType=" .. tostring(ctype))
    end
end

local function ExecuteClientCommand(entry)
    -- The chat hook also runs on the sending client: only the host executes.
    if not IsHost() then return end

    local parts = {}
    for w in string.gmatch(entry.text, "%S+") do parts[#parts + 1] = w end
    local cmd = parts[2]

    -- Format: !rbm <verb> <ctype> <element> [arguments...]. The client reads
    -- the element from the native command menu (mouse wheel); remove it
    -- so the parsers below receive the original parameter layout.
    local team = tonumber(parts[4])
    if not TEAM_NAMES[team] then team = 5 end -- values outside the allowlist crash native commands
    table.remove(parts, 4)

    local mgr = SwatManager()
    if not mgr then Log("cmd ignored: no SWATManager") return end

    if cmd == "menucmd" and #parts >= 3 then
        ExecuteMenuCommand(mgr, team, parts)
    elseif cmd == "doorcmd" and #parts >= 11 then
        ExecuteDoorCommand(mgr, team, parts)
    else
        Log("unknown cmd: " .. tostring(entry.text))
    end
end

-- Queue: the hook only READS and enqueues. Writes or work inside the chat
-- hook crashed the host under repeated sends (SwatAICoop). Execute
-- the queued work on a clean stack.
local commandQueue = {}
LoopAsync(150, function()
    if #commandQueue == 0 then return false end
    ExecuteInGameThread(function()
        local batch = commandQueue
        commandQueue = {}
        for i = 1, #batch do
            local ok, err = pcall(ExecuteClientCommand, batch[i])
            if not ok then Log("command error: " .. tostring(err)) end
        end
    end)
    return false
end)

-- Hooks on /Script classes can fail if registered too early:
-- retry every 3 seconds until registration succeeds, then stop the loop.
local function RegisterHookWithRetry(path, label, fn)
    local done = false
    LoopAsync(3000, function()
        if done then return true end
        ExecuteInGameThread(function()
            if done then return end
            local ok = pcall(function() RegisterHook(path, fn) end)
            if ok then
                done = true
                Log(label .. " hook registered")
            end
        end)
        return false
    end)
end

RegisterHookWithRetry("/Script/ReadyOrNot.ReadyOrNotPlayerController:Server_SendChatMessage", "chat",
    function(self, ChatMessage)
        local text = nil
        pcall(function() text = ChatMessage:get().Message:ToString() end)
        if not text or string.sub(text, 1, #CHAT_PREFIX) ~= CHAT_PREFIX then return end
        local sender = ""
        pcall(function() sender = self:get():GetFullName() end)
        commandQueue[#commandQueue + 1] = { text = text, sender = sender }
    end)

-- =====================================================================
-- CLIENT: SENDING COMMANDS
-- =====================================================================
local lastSend = {}
local function SendCommand(text)
    if IsHost() then return false end
    -- Key = verb + first argument (e.g. "menucmd 21"): suppress duplicates only.
    -- Using only the verb dropped the second of two DIFFERENT menu commands
    -- issued close together (stack followed by breach).
    local key = text:match("^%S+%s+(%S+%s*%S*)") or text
    local now = os.clock()
    if lastSend[key] and (now - lastSend[key]) < SEND_MIN_INTERVAL then
        Log("send throttled: " .. key)
        return false
    end
    lastSend[key] = now
    local pc = LocalPC()
    if not pc then Log("no local PC") return false end
    local ok, err = pcall(function()
        pc:Server_SendChatMessage({
            SenderName = "RBM",
            Message = text,
            Args = "",
            UniqueNetIdStr = "",
            bKillfeed = false,
            bCommand = true,
            bLocal = false,
            -- TargetTeam=3 (no players in that team) hides the line on clients;
            -- the host briefly sees it. Removing it from the chat UI crashes
            -- or freezes the game (SwatAICoop v1.15-1.18): do not do that.
            TargetTeam = 3,
        })
    end)
    Log((ok and "sent: " or "send FAILED: ") .. (ok and text or tostring(err)))
    return ok
end

local function GetCameraRay()
    local pc = LocalPC()
    if not pc then return nil end
    local cam, loc, rot = nil, nil, nil
    pcall(function() cam = pc.PlayerCameraManager end)
    if not Valid(cam) then return nil end
    pcall(function() loc = cam:GetCameraLocation() end)
    pcall(function() rot = cam:GetCameraRotation() end)
    if not (loc and rot) then return nil end
    local fwd = UEHelpers.GetKismetMathLibrary():GetForwardVector(rot)
    return loc, fwd
end

local function GetCommandWidget()
    if Valid(cmdWidgetCache) then return cmdWidgetCache end
    cmdWidgetCache = nil
    local w = FindFirstOf("SwatCommandWidget")
    if Valid(w) then cmdWidgetCache = w end
    return cmdWidgetCache
end

-- Element selected with the native menu's mouse wheel (1=RED, 2=BLUE,
-- 5=GOLD). Read it when issuing the order. If the game keeps resetting
-- it to GOLD on clients (as observed in SwatAICoop), the log will show it.
local function CurrentElement()
    local v = 5
    local w = GetCommandWidget()
    if w then pcall(function() v = tonumber(tostring(w.ActiveTeamType)) end) end
    if not TEAM_NAMES[v] then v = 5 end
    return v
end

-- Aim point. Prefer the game trace's latest menu impact (stops at walls
-- and floors, as for the host). Previously this was always a fixed point
-- 8 m along the view direction, which could end up behind a wall.
-- Accept widget data only IN FRONT of the camera and within 50 m,
-- discarding stale impact points left over from previous commands.
local function GetAimPoint(preferMenuHit)
    local loc, fwd = GetCameraRay()
    local pawn = LocalPawn()
    if not (loc and pawn) then return nil end
    if preferMenuHit then
        local w = GetCommandWidget()
        local hit = nil
        pcall(function()
            local p = w.LastExecutedCommandContextualData.ImpactPoint
            hit = { X = p.X, Y = p.Y, Z = p.Z }
        end)
        if hit then
            local dx, dy, dz = hit.X - loc.X, hit.Y - loc.Y, hit.Z - loc.Z
            local along = dx * fwd.X + dy * fwd.Y + dz * fwd.Z
            local dist2 = dx * dx + dy * dy + dz * dz
            -- in front (along > 0), near the sight line (lateral offset < 1.5 m)
            if along > 50 and dist2 < 5000 * 5000 and (dist2 - along * along) < 150 * 150 then
                return hit
            end
        end
    end
    -- Fallback: fixed point along the view direction, with Z at foot level
    -- because navmesh projection needs a walkable point.
    local feet = pawn:K2_GetActorLocation()
    return { X = loc.X + fwd.X * AIM_DISTANCE, Y = loc.Y + fwd.Y * AIM_DISTANCE, Z = feet.Z }
end

-- CommandTypes targeting doors (stack/scan/wedge/open/close and all
-- open-and-clear/breach families, including the DLC 9-bang range).
local DOOR_TYPES = {}
do
    for _, v in ipairs({ 19, 20, 21, 22, 23, 24, 25, 26, 29, 30, 31, 32, 33,
                         137, 138, 139, 140, 141, 142, 143 }) do DOOR_TYPES[v] = true end
    for v = 37, 78 do DOOR_TYPES[v] = true end
end

-- Relay the client's native command menu: the white multiplayer menu uses
-- the same USwatCommandWidget as the host. OnCommandIssued provides
-- CommandType; attach the context (selected door and impact point) and send.
local menuQueue = {}
LoopAsync(100, function()
    if #menuQueue == 0 then return false end
    ExecuteInGameThread(function()
        local batch = menuQueue
        menuQueue = {}
        for i = 1, #batch do
            local ctype = batch[i]
            if DOOR_TYPES[ctype] then
                -- LastContextActor = door selected by the game (resolves double doors);
                -- LastExecutedCommandContextualData = trace impact on the door face.
                local w = GetCommandWidget()
                local dloc, imp, nx, ny = nil, nil, nil, nil
                local ctxDoor = nil
                if w then
                    pcall(function()
                        local ctx = w.LastContextActor
                        if Valid(ctx) then dloc = ctx:K2_GetActorLocation() ctxDoor = ctx end
                    end)
                    pcall(function()
                        local h = w.LastExecutedCommandContextualData
                        imp = { X = h.ImpactPoint.X, Y = h.ImpactPoint.Y, Z = h.ImpactPoint.Z }
                        nx, ny = h.ImpactNormal.X, h.ImpactNormal.Y
                    end)
                end
                -- The widget's contextual data can lag one command behind: after a
                -- move order the first door order carried the MOVE's impact point
                -- (~3400 uu from the door), so the squad was sent to a wrong
                -- location/side and just stood at the door. An impact point far
                -- from the door is stale: rebuild point and normal from the door
                -- itself, on the side the player is standing.
                if dloc and (not imp or not nx
                    or (imp.X - dloc.X) ^ 2 + (imp.Y - dloc.Y) ^ 2 > 300 * 300) then
                    local cam = GetCameraRay()
                    local fx, fy = 1.0, 0.0
                    pcall(function()
                        local f = ctxDoor:GetActorForwardVector()
                        fx, fy = f.X, f.Y
                    end)
                    local fl = math.sqrt(fx * fx + fy * fy)
                    if fl > 0.01 then fx, fy = fx / fl, fy / fl else fx, fy = 1.0, 0.0 end
                    -- face the normal towards the camera (the commander's side)
                    if cam and ((cam.X - dloc.X) * fx + (cam.Y - dloc.Y) * fy) < 0 then fx, fy = -fx, -fy end
                    Log("door command " .. tostring(ctype) .. ": stale/missing impact, rebuilt from door")
                    imp = { X = dloc.X + fx * 50, Y = dloc.Y + fy * 50, Z = dloc.Z }
                    nx, ny = fx, fy
                end
                if dloc and imp and nx then
                    SendCommand(string.format("%s doorcmd %d %d %.0f %.0f %.0f %.0f %.0f %.0f %d %d",
                        CHAT_PREFIX, ctype, CurrentElement(), dloc.X, dloc.Y, dloc.Z, imp.X, imp.Y, imp.Z,
                        math.floor(nx * 100 + 0.5), math.floor(ny * 100 + 0.5)))
                else
                    Log("door command " .. tostring(ctype) .. ": no door context from the menu")
                end
            else
                local p = GetAimPoint(true)
                if p then
                    SendCommand(string.format("%s menucmd %d %d %.0f %.0f %.0f", CHAT_PREFIX, ctype, CurrentElement(), p.X, p.Y, p.Z))
                else
                    SendCommand(string.format("%s menucmd %d %d", CHAT_PREFIX, ctype, CurrentElement()))
                end
            end
        end
    end)
    return false
end)

-- Only enqueue: FindAllOf finds nothing inside native hooks, and touching
-- objects is risky. The loop above performs the actual work.
RegisterHookWithRetry("/Script/ReadyOrNot.SwatCommandWidget:OnCommandIssued", "command-menu",
    function(self, Index, Command, bFromDefault)
        if IsHost() then return end -- the host uses the native menu directly
        local ctype = nil
        pcall(function() ctype = tonumber(tostring(Command:get().CommandType)) end)
        if ctype then menuQueue[#menuQueue + 1] = ctype end
    end)

-- =====================================================================
-- HOST: FALLBACK LOADOUT (experimental)
-- =====================================================================
-- The game should equip bots from locker loadouts (Alpha..Delta).
-- If a bot has no primary weapon 6 seconds after spawning, apply the
-- loadout saved in the profile (same approach as SwatAICoop, only when
-- needed, reading the live profile without a disk cache).
-- Split work into small units, one every 250 ms: spawning ~25 actors
-- in one frame crashed the host in SwatAICoop.
local FB_QUEUE, FB_HEAD = {}, 1
LoopAsync(250, function()
    if FB_HEAD > #FB_QUEUE then
        if #FB_QUEUE > 0 then FB_QUEUE, FB_HEAD = {}, 1 end
        return false
    end
    local fn = FB_QUEUE[FB_HEAD]
    FB_QUEUE[FB_HEAD] = false
    FB_HEAD = FB_HEAD + 1
    if fn then
        ExecuteInGameThread(function()
            local ok, err = pcall(fn)
            if not ok then Log("fallback loadout unit error: " .. tostring(err)) end
        end)
    end
    return false
end)

-- Profile loadout name by squad position (0=Alpha .. 3=Delta).
local FB_LOADOUT_BY_POS = { [0] = "defaultredone", [1] = "defaultredtwo",
                            [2] = "defaultblueone", [3] = "defaultbluetwo" }
local FB_SINGLES = { "Primary", "Secondary", "Armor", "Helmet", "HelmetMount",
                     "Facewear", "RandomGear", "LongTactical" }
-- { loadout field, InventoryComp.SpawnedGear field }
local FB_ARRAYS = { { "GrenadeSlots", "Grenades" }, { "TacticalSlots", "TacticalDevices" },
                    { "Miscelaneous", "Miscelaneous" } }
local FB_ATTS = {
    Primary = { "PrimaryScopeAttachment", "PrimaryMuzzleAttachment", "PrimaryUnderbarrelAttachment",
                "PrimaryOverbarrelAttachment", "PrimaryStockAttachment", "PrimaryGripAttachment",
                "PrimaryIlluminatorAttachment", "PrimaryAmmunitionAttachment" },
    Secondary = { "SecondaryScopeAttachment", "SecondaryMuzzleAttachment", "SecondaryUnderbarrelAttachment",
                  "SecondaryOverbarrelAttachment", "SecondaryStockAttachment", "SecondaryGripAttachment",
                  "SecondaryIlluminatorAttachment", "SecondaryAmmunitionAttachment" },
}

local function HasName(o)
    if o == nil then return false end
    local n = NameOf(o)
    return n ~= "none" and n ~= "None" and n ~= ""
end

-- TSubclassOf (wrapper) -> UClass. The wrapper does not support GetFullName:
-- try :Get() and validate the name with KismetSystemLibrary.
local function ClassOfProp(v)
    if v == nil then return nil end
    local u = Unwrap(v)
    if u == nil then return nil end
    local g = nil
    pcall(function() g = u:Get() end)
    if g ~= nil and HasName(g) then return g end
    if HasName(u) then return u end
    return nil
end

-- The live profile has readable class fields (old copies from previous
-- sessions retain readable names but contain dead pointers).
local function FindLiveProfile()
    local all = FindAllOf("MetaGameProfile")
    if not all then return nil end
    for i = 1, #all do
        local p = all[i]
        if Valid(p) then
            local readable = false
            pcall(function()
                local arr = p.Loadouts
                for j = 1, #arr do
                    if ClassOfProp(arr[j].Primary) then readable = true return end
                end
            end)
            if readable then return p end
        end
    end
    return nil
end

local function SpawnItem(pawn, cls)
    local GS = UEHelpers.GetGameplayStatics()
    local pl = pawn:K2_GetActorLocation()
    local t = {
        Rotation = { W = 1.0, X = 0.0, Y = 0.0, Z = 0.0 },
        Translation = { X = pl.X, Y = pl.Y, Z = pl.Z + 30.0 },
        Scale3D = { X = 1.0, Y = 1.0, Z = 1.0 },
    }
    local item = nil
    pcall(function()
        item = GS:BeginDeferredActorSpawnFromClass(pawn, cls, t, 1, pawn, 1)
        if not item:IsValid() then item = nil return end
        pcall(function() item:SetOwner(pawn) end)
        pcall(function() item.Instigator = pawn end)
        pcall(function() item:SetReplicates(true) end)
        pcall(function() item:SetReplicateMovement(true) end)
        GS:FinishSpawningActor(item, t, 1)
        pcall(function() item:SetActorHiddenInGame(false) end)
    end)
    if Valid(item) then return item end
    return nil
end

local function QueueFallbackLoadout(officer, loName)
    local profile = FindLiveProfile()
    if not profile then Log("fallback loadout: no readable MetaGameProfile") return end

    -- Snapshot class objects only, not the profile: work units execute
    -- 250 ms apart and the profile can change in between.
    local snap = { singles = {}, arrays = {}, atts = { Primary = {}, Secondary = {} } }
    local found = false
    pcall(function()
        local arr = profile.Loadouts
        for i = 1, #arr do
            local nm = ""
            pcall(function() nm = arr[i].Name:ToString() end)
            if nm == loName then
                found = true
                local lo = arr[i]
                for _, f in ipairs(FB_SINGLES) do snap.singles[f] = ClassOfProp(lo[f]) end
                for _, pair in ipairs(FB_ARRAYS) do
                    snap.arrays[pair[1]] = {}
                    pcall(function()
                        local sub = lo[pair[1]]
                        for j = 1, #sub do
                            local c = ClassOfProp(sub[j])
                            if c then snap.arrays[pair[1]][#snap.arrays[pair[1]] + 1] = c end
                        end
                    end)
                end
                for grp, fields in pairs(FB_ATTS) do
                    for _, f in ipairs(fields) do
                        local c = ClassOfProp(lo[f])
                        -- Null_* = "no attachment" placeholders: spawning them crashed SwatAICoop.
                        if c and string.sub(NameOf(c):lower(), 1, 5) ~= "null_" then
                            snap.atts[grp][#snap.atts[grp] + 1] = c
                        end
                    end
                end
                return
            end
        end
    end)
    if not found or not snap.singles.Primary then
        Log("fallback loadout: '" .. loName .. "' not found or empty in profile")
        return
    end

    local inv = nil
    pcall(function() inv = officer.InventoryComp end)
    if not Valid(inv) then return end
    local state = { primary = nil, secondary = nil, added = 0 }
    -- each unit rechecks the bot: it may die or disappear between executions
    local function push(fn)
        FB_QUEUE[#FB_QUEUE + 1] = function() if Valid(officer) then fn() end end
    end

    -- 1) individual items (weapons, armor, helmet...)
    push(function()
        local sg = inv.SpawnedGear
        for _, f in ipairs(FB_SINGLES) do
            local cls = snap.singles[f]
            if cls then
                local item = SpawnItem(officer, cls)
                if item and inv:AddInventoryItem(item) then
                    state.added = state.added + 1
                    pcall(function() sg[f] = item end)
                    if f == "Primary" then state.primary = item end
                    if f == "Secondary" then state.secondary = item end
                end
            end
        end
    end)
    -- 2) grenades, tactical devices and miscellaneous items
    push(function()
        local sg = inv.SpawnedGear
        for _, pair in ipairs(FB_ARRAYS) do
            for _, cls in ipairs(snap.arrays[pair[1]] or {}) do
                local item = SpawnItem(officer, cls)
                if item and inv:AddInventoryItem(item) then
                    state.added = state.added + 1
                    pcall(function() local g = sg[pair[2]]; g[#g + 1] = item end)
                end
            end
        end
    end)
    -- 3) weapon attachments, one per work unit
    for grp, weaponKey in pairs({ Primary = "primary", Secondary = "secondary" }) do
        for _, cls in ipairs(snap.atts[grp]) do
            push(function()
                local w = state[weaponKey]
                if Valid(w) then pcall(function() w:AddAttachment(cls, true) end) end
            end)
        end
    end
    -- 4) finish: refresh inventory and put the weapon in the bot's hands
    push(function()
        pcall(function() inv:OnRep_SpawnedGear() end)
        pcall(function() inv:OnRep_InventoryItems() end)
        pcall(function() inv:OnRep_EquippedItem() end)
        pcall(function() inv:RefreshInventory() end)
        pcall(function() inv:RefreshSpawnedGear() end)
        if Valid(state.primary) then pcall(function() inv:PutItemInHands(state.primary, true, true, false) end) end
        Log(string.format("fallback loadout '%s' applied to %s: %d items", loName, NameOf(officer), state.added))
    end)
end

ApplyFallbackLoadouts = function(gm)
    if not FALLBACK_LOADOUT then return end
    pcall(function()
        local spawned = gm.SpawnedSWATAI
        for i = 1, #spawned do
            local o = spawned[i]
            if Valid(o) then
                local primary = nil
                pcall(function() primary = Unwrap(o.InventoryComp.SpawnedGear.Primary) end)
                if not Valid(primary) then
                    local pos = nil
                    pcall(function() pos = tonumber(tostring(o.SquadPosition)) end)
                    local loName = FB_LOADOUT_BY_POS[pos or (i - 1)]
                    if loName then
                        Log("officer " .. i .. " has no primary: applying fallback loadout " .. loName)
                        QueueFallbackLoadout(o, loName)
                    end
                end
            end
        end
    end)
end

-- =====================================================================
-- NATIVE MEMBER DROPDOWN (multiplayer)
-- =====================================================================
-- W_Loadout_UnitSelect is the "You / Alfa / Bravo / Charlie / Delta" dropdown.
-- In single player SoloLobby = true and BuildSoloUnitList builds the list
-- (you + four bots); multiplayer sets SoloLobby = false and builds the player
-- list (BuildPlayerUnitList), containing only "You". Set SoloLobby to true
-- BEFORE the widget builds the list: selecting a bot then uses the game's
-- own path (OptionSelected -> OnEquippingUnitSelected), for both weapons
-- and Customization. The flag is already true in single player: no effect.
-- Do nothing outside multiplayer sessions.
local UNITSELECT = "/Game/Blueprints/Widgets/Loadout/V2/ButtonWidgets/W_Loadout_UnitSelect.W_Loadout_UnitSelect_C"
-- The log shows widget callbacks running AFTER the function finishes (observed
-- order: BuildPlayerUnitList, PopulateList, Initialize, Construct), so setting
-- SoloLobby to true there is too late: the player list has already been built.
-- Instead, just after BuildPlayerUnitList finishes (BEFORE PopulateList displays
-- it), call the game's solo/bot list builder to replace the player list.
local swapping = false
local function SwapToSquadList(self)
    if swapping then return end
    if not IsMultiplayerSession() then return end
    local w = Unwrap(self)
    if w == nil then return end
    swapping = true
    pcall(function()
        local before, after = -1, -1
        pcall(function() before = #w.AllUnitInfo end)
        pcall(function() w.SoloLobby = true end)
        local ok, err = pcall(function() w:BuildSoloUnitList() end)
        pcall(function() after = #w.AllUnitInfo end)
        Log("dropdown: player list (" .. tostring(before) .. " entries) replaced by squad list ("
            .. tostring(after) .. " entries) ok=" .. tostring(ok) .. (ok and "" or (" " .. tostring(err))))
    end)
    swapping = false
end
RegisterHookWithRetry(UNITSELECT .. ":BuildPlayerUnitList", "dropdown-BuildPlayerUnitList", SwapToSquadList)

-- =====================================================================
-- GRENADE REPLICATION (from SwatAICoop v0.14+, substantially unchanged)
-- AI grenade throws during breach/clear are designed for single player:
--   HOST: replicate the thrown proxy (flight visible to clients).
--   CLIENT: detonation FX at fuse expiry, advance the throw montage,
--           restore the pose at +2.2 seconds, hide used grenades.
-- =====================================================================
do
    local THROW_JUMP_POS = 6.6
    local THROW_RATE     = 1.3
    local THROW_MONTAGE_PATH = "/Game/ReadyOrNot/Animations/TP/swt_base/ai_actions/cleanup/montage/tp_swt_rif_swat_door_grenade_throw_faster_Montage.tp_swt_rif_swat_door_grenade_throw_faster_Montage"

    local throwMontage = nil
    local function GetThrowMontage()
        if Valid(throwMontage) then return throwMontage end
        pcall(function() throwMontage = StaticFindObject(THROW_MONTAGE_PATH) end)
        if Valid(throwMontage) then return throwMontage end
        pcall(function() throwMontage = LoadAsset(THROW_MONTAGE_PATH) end)
        if Valid(throwMontage) then return throwMontage end
        return nil
    end

    -- Dispatch by type: calling the wrong function for an FX type crashes.
    local function SpawnFXAt(worldCtx, fxAsset, loc)
        local cls = ""
        pcall(function() cls = fxAsset:GetClass():GetFullName() end)
        local rot = { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }
        local scale = { X = 1.0, Y = 1.0, Z = 1.0 }
        if string.find(cls, "NiagaraSystem") then
            return pcall(function()
                StaticFindObject("/Script/Niagara.Default__NiagaraFunctionLibrary")
                    :SpawnSystemAtLocation(worldCtx, fxAsset, loc, rot, scale, true, true, 0, false)
            end)
        elseif string.find(cls, "ParticleSystem") then
            return pcall(function()
                UEHelpers.GetGameplayStatics():SpawnEmitterAtLocation(worldCtx, fxAsset, loc, rot, scale, true, 0, true)
            end)
        end
        return false
    end

    -- "Ninebang_Thrown..." must match "NineBang_Flash_Grenade": ignore case.
    local function ResolveSourceGrenade(proxyName)
        local all = FindAllOf("BaseGrenade")
        if not all then return nil end
        local kw = proxyName:match("^([%w]+)_Thrown")
        local byKeyword = nil
        for i = 1, #all do
            local g = all[i]
            if Valid(g) then
                local t = nil
                pcall(function() t = Unwrap(g.Thrown) end)
                if Valid(t) and NameOf(t) == proxyName then return g end
                if kw and not byKeyword then
                    local cn = ""
                    pcall(function() cn = g:GetClass():GetFullName() end)
                    if string.find(cn:lower(), kw:lower(), 1, true) then byKeyword = g end
                end
            end
        end
        return byKeyword
    end

    local function FireDetonationFX(name, loc)
        local g = ResolveSourceGrenade(name)
        if not (Valid(g) and loc) then return end
        pcall(function()
            local parts = g.DetonationParticles
            for j = 1, #parts do
                local fx = Unwrap(parts[j])
                if Valid(fx) then SpawnFXAt(g, fx, loc) end
            end
        end)
    end

    local tracked = {}

    -- Only enqueue: writing bReplicates during native construction can crash.
    -- Setup runs one tick later in the loop.
    NotifyOnNewObject("/Script/ReadyOrNot.ThrownGrenade", function(obj)
        tracked[#tracked + 1] = { proxy = obj, t0 = os.clock() }
    end)

    NotifyOnNewObject("/Script/ReadyOrNot.ReadyOrNotPlayerController", function()
        tracked = {} -- map change: discard references to the previous world
    end)

    LoopAsync(100, function()
        if #tracked == 0 then return false end
        ExecuteInGameThread(function()
            if not IsMultiplayerSession() then tracked = {} return end
            local host = IsHost()
            for idx = #tracked, 1, -1 do
                local e = tracked[idx]
                local alive = Valid(e.proxy)
                local age = os.clock() - e.t0

                if host then
                    if not e.hostSetup then
                        e.hostSetup = true
                        pcall(function()
                            if alive then
                                e.proxy:SetReplicates(true)
                                e.proxy:SetReplicateMovement(true)
                            end
                        end)
                    end
                    if age >= 1.0 then table.remove(tracked, idx) end
                elseif (e.done and e.poseDone) or (not alive and e.done) or age > 15.0 then
                    table.remove(tracked, idx)
                elseif alive or e.thrower then
                    if alive then
                        e.name = e.name or NameOf(e.proxy)
                        if not e.thrower then pcall(function() e.thrower = Unwrap(e.proxy.ThrowInstigator) end) end
                        -- MESH position (simulates physics on the client);
                        -- fall back to actor position if the mesh does not respond
                        local okMesh = pcall(function()
                            local ml = Unwrap(e.proxy.StaticMesh):K2_GetComponentLocation()
                            e.loc = { X = ml.X, Y = ml.Y, Z = ml.Z }
                        end)
                        if not okMesh and not e.loc then
                            pcall(function()
                                local l = e.proxy:K2_GetActorLocation()
                                e.loc = { X = l.X, Y = l.Y, Z = l.Z }
                            end)
                        end
                        if not e.fuse then
                            local g = ResolveSourceGrenade(e.name)
                            pcall(function()
                                local dt = g.DetonationTime
                                if type(dt) == "number" and dt > 0 then e.fuse = dt end
                            end)
                        end
                    end

                    -- throw montage: advance the native one, otherwise play it
                    if not e.animDone and Valid(e.thrower) then
                        e.animDone = true
                        local advanced = false
                        pcall(function()
                            local anim = Unwrap(Unwrap(e.thrower.Mesh):GetAnimInstance())
                            local cur = Unwrap(anim:GetCurrentActiveMontage())
                            if Valid(cur) and string.find(NameOf(cur), "door_grenade_throw") then
                                anim:Montage_SetPosition(cur, THROW_JUMP_POS)
                                pcall(function() anim:Montage_SetPlayRate(cur, THROW_RATE) end)
                                advanced = true
                            end
                        end)
                        if not advanced then
                            local m = GetThrowMontage()
                            if m then
                                pcall(function() e.thrower:PlayAnimMontage(m, THROW_RATE, FName("None")) end)
                                pcall(function()
                                    Unwrap(Unwrap(e.thrower.Mesh):GetAnimInstance()):Montage_SetPosition(m, THROW_JUMP_POS)
                                end)
                            end
                        end
                    end

                    -- FX at fuse expiry (resolve afresh: the old wrapper points
                    -- to the object consumed during detonation)
                    if not e.done and age >= (e.fuse or 2.0) then
                        e.done = true
                        local name = e.name or ""
                        local loc = e.loc
                        FireDetonationFX(name, loc)
                        -- 9-bang detonates every 0.225 seconds: eight more bursts
                        if loc and string.find(name:lower(), "ninebang", 1, true) then
                            local locRef = { X = loc.X, Y = loc.Y, Z = loc.Z }
                            for b = 1, 8 do
                                ExecuteWithDelay(math.floor(b * 225), function()
                                    ExecuteInGameThread(function() FireDetonationFX(name, locRef) end)
                                end)
                            end
                        end
                    end

                    -- at +2.2 seconds: restore the primary weapon and hide used grenades
                    if not e.poseDone and age >= 2.2 and Valid(e.thrower) then
                        e.poseDone = true
                        local offName = NameOf(e.thrower)
                        pcall(function()
                            local inv = e.thrower.InventoryComp
                            local primary = Unwrap(inv.SpawnedGear.Primary)
                            if Valid(primary) then inv:PutItemInHands(primary, false, true, false) end
                        end)
                        local all = FindAllOf("BaseGrenade")
                        if all then
                            for i = 1, #all do
                                local g = all[i]
                                pcall(function()
                                    if Valid(g) and g.bUsed == true and NameOf(Unwrap(g:GetOwner())) == offName then
                                        g:SetActorHiddenInGame(true)
                                    end
                                end)
                            end
                        end
                    end
                end
            end
        end)
        return false
    end)
end

Log("v0.0.0-dev loaded.")
