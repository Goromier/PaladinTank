------------------------------------------------------------
-- Schutz-Helfer / Paladin Tank 0.1.1 – Goromier
-- Rotationshilfe fuer den Schutz-Paladin (WoW Forever):
--  * Grosses Symbol: naechste Faehigkeit, daneben die zwei danach
--  * Prioritaet wie im Guide (1 Ziel / AoE), Umschalten von Hand oder automatisch
--  * Cooldown-Leiste: Bollwerk, Gottesschild, Handauflegung, Segen des Schutzes,
--    Schnelles Richturteil – mit Warnung bei "Vorahnung"
--  * Warnungen: Zorn der Gerechtigkeit fehlt, kein Siegel, keine Aura, wenig Mana
-- Befehl: /schutz (auch /prottank) oeffnet das Menue, /schutz hilfe
------------------------------------------------------------
local ADDON, ns = ...
local VERSION = "0.1.3"

-- CLIENT_DE = Sprache des Spiels (fuer Zaubernamen), IS_DE = Anzeigesprache
local CLIENT_DE = (GetLocale() == "deDE")
local IS_DE = CLIENT_DE
local function L(de, en) return IS_DE and de or en end
local function AddonName() return L("Schutz-Helfer", "Paladin Tank") end

local DEFAULTS = {
  size        = 52,       -- grosses Symbol
  cdSize      = 30,       -- Cooldown-Leiste
  locked      = false,
  showQueue   = true,
  showCDs     = true,
  onlyCombat  = true,     -- nur im Kampf oder mit feindlichem Ziel zeigen
  mode        = "auto",   -- "auto", "single", "aoe"
  aoeAt       = 2,        -- ab so vielen Gegnern AoE (Auto)
  consecMana  = 25,       -- Weihe nur ab so viel Mana (%)
  manaWarn    = 15,       -- Warnung "Wenig Mana" unter (%)
  warnFury    = true,
  warnSeal    = true,
  warnAura    = true,
  warnMana    = true,
  sound       = false,
  lang        = "auto",
}

------------------------------------------------------------
-- Zauber. Im deutschen Spiel gelten die Namen aus dem Guide,
-- sonst der Name ueber die Zauber-ID (falls vorhanden) oder der englische.
------------------------------------------------------------
local SP = {
  furor    = { id = 20163, de = "Siegel des Furors",       en = "Seal of Fury",            tex = "Spell_Holy_SealOfFury" },
  richt    = { id = 20271, de = "Richturteil",             en = "Judgement",               tex = "Spell_Holy_RighteousFury" },
  weihe    = { id = 26573, de = "Weihe",                   en = "Consecration",            tex = "Spell_Holy_InnerFire" },
  hschild  = { id = 20925, de = "Heiliger Schild",         en = "Holy Shield",             tex = "Spell_Holy_BlessingOfProtection" },
  hstoss   = {             de = "Heiliger Stoß",           en = "Holy Strike",             tex = "Spell_Holy_HolyBolt" },
  exo      = { id = 879,   de = "Exorzismus",              en = "Exorcism",                tex = "Spell_Holy_Excorcism_02" },
  hdz      = { id = 24275, de = "Hammer des Zorns",        en = "Hammer of Wrath",         tex = "Ability_ThunderClap" },
  hzorn    = { id = 2812,  de = "Heiliger Zorn",           en = "Holy Wrath",              tex = "Spell_Holy_Excorcism" },
  zorn     = { id = 25780, de = "Zorn der Gerechtigkeit",  en = "Righteous Fury",          tex = "Spell_Holy_SealOfFury" },
  bollwerk = {             de = "Bollwerk des Templers",   en = "Bulwark of the Templar",  tex = "Spell_Holy_AvengersShield" },
  gschild  = { id = 642,   de = "Gottesschild",            en = "Divine Shield",           tex = "Spell_Holy_DivineIntervention" },
  hand     = { id = 633,   de = "Handauflegung",           en = "Lay on Hands",            tex = "Spell_Holy_LayOnHands" },
  sds      = { id = 1022,  de = "Segen des Schutzes",      en = "Blessing of Protection",  tex = "Spell_Holy_SealOfProtection" },
  schnell  = {             de = "Schnelles Richturteil",   en = "Swift Judgement",         tex = "Spell_Holy_RighteousFury" },
}

-- Auren des Paladins (fuer "Aura fehlt")
local AURAS = {
  { id = 465,   de = "Aura der Hingabe",                en = "Devotion Aura" },
  { id = 7294,  de = "Aura der Vergeltung",             en = "Retribution Aura" },
  { id = 19746, de = "Aura der Konzentration",          en = "Concentration Aura" },
  { id = 19876, de = "Aura des Schattenwiderstands",    en = "Shadow Resistance Aura" },
  { id = 19888, de = "Aura des Frostwiderstands",       en = "Frost Resistance Aura" },
  { id = 19891, de = "Aura des Feuerwiderstands",       en = "Fire Resistance Aura" },
  { id = 20218, de = "Aura der Heiligkeit",             en = "Sanctity Aura" },
}
-- Alle Siegel (fuer "Kein Siegel")
local SEALS = {
  { id = 20163, de = "Siegel des Furors",            en = "Seal of Fury" },
  { id = 21084, de = "Siegel der Rechtschaffenheit", en = "Seal of Righteousness" },
  { id = 21082, de = "Siegel des Kreuzfahrers",      en = "Seal of the Crusader" },
  { id = 20164, de = "Siegel der Gerechtigkeit",     en = "Seal of Justice" },
  { id = 20165, de = "Siegel des Lichts",            en = "Seal of Light" },
  { id = 20166, de = "Siegel der Weisheit",          en = "Seal of Wisdom" },
  { id = 20375, de = "Siegel des Befehls",           en = "Seal of Command" },
}
local FORBEARANCE = { id = 25771, de = "Vorahnung", en = "Forbearance" }

local ROT_SINGLE = { "furor", "richt", "weihe", "hschild", "hstoss", "exo", "hdz" }
local ROT_AOE    = { "furor", "richt", "weihe", "hzorn", "hschild", "hstoss", "exo" }
local CD_BAR     = { "bollwerk", "gschild", "hand", "sds", "schnell" }
local FORBEAR_KEYS = { bollwerk = true, gschild = true, sds = true }

local SEAL_DUR = 30            -- Ersatzwert fuer Siegel des Furors
local WARN_SOUND = (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959

------------------------------------------------------------
-- Hilfen (alles in pcall: im Kampf koennen Werte "geheim" sein)
------------------------------------------------------------
local CUA = C_UnitAuras
local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100" .. AddonName() .. ":|r " .. msg) end
local function pack(...) return { n = select("#", ...), ... } end
local function try(f, ...)
  if not f then return end
  local r = pack(pcall(f, ...))
  if r[1] then return unpack(r, 2, r.n) end
end

local function SpellName(id)
  if not id then return end
  if C_Spell and C_Spell.GetSpellName then
    local n = try(C_Spell.GetSpellName, id)
    if n then return n end
  end
  return (try(GetSpellInfo, id))
end

local function ClientName(t)
  if CLIENT_DE then return t.de end
  return SpellName(t.id) or t.en
end

local function KnowsName(name, id)
  if id and IsPlayerSpell and try(IsPlayerSpell, id) then return true end
  if C_Spell and C_Spell.GetSpellInfo then
    local info = try(C_Spell.GetSpellInfo, name)
    if info then return true end
  end
  if GetSpellInfo and try(GetSpellInfo, name) then return true end
  return false
end

local function SpellTex(s)
  local t
  if C_Spell and C_Spell.GetSpellTexture then t = try(C_Spell.GetSpellTexture, s.name) end
  if not t and GetSpellTexture then t = try(GetSpellTexture, s.name) end
  return t or ("Interface\\Icons\\" .. (s.tex or "INV_Misc_QuestionMark"))
end

local auraNames, sealNames = {}, {}
local nameToKey = {}       -- Zaubername -> key
local function ResolveSpells()
  wipe(nameToKey)
  for k, s in pairs(SP) do
    s.name  = ClientName(s)
    nameToKey[s.name] = k
    s.known = KnowsName(s.name, s.id)
    s.icon  = SpellTex(s)
  end
  wipe(auraNames); wipe(sealNames)
  for _, a in ipairs(AURAS) do auraNames[ClientName(a)] = true end
  for _, a in ipairs(SEALS) do sealNames[ClientName(a)] = true end
  FORBEARANCE.name = ClientName(FORBEARANCE)
end

-- Abklingzeiten: Ersatzwerte (Sek.), bis die echte Dauer einmal gelesen wurde
local CD_DEFAULT = {
  richt = 10, weihe = 8, hschild = 10, hstoss = 6, exo = 15, hdz = 6, hzorn = 60,
  bollwerk = 240, gschild = 240, hand = 1200, sds = 240, schnell = 60,
}
local castAt = {}          -- key -> Zeitpunkt des letzten Wirkens
local db                   -- Einstellungen (wird beim Login gesetzt)

-- NEU 0.1.3: Mit "Addon Schmiede: Paladin" teilen sich die Module das Gedaechtnis
local function Forge() return PaladinForge and PaladinForge.GetCD and PaladinForge or nil end

local function CDDur(key)
  local f = Forge()
  return (db and db.cdMem and db.cdMem[key]) or (f and f.GetCD(key)) or CD_DEFAULT[key] or 0
end

local function CDSeen(key)
  if db and db.cdSeen and db.cdSeen[key] then return true end
  local f = Forge()
  return f and f.CDSeen(key) or false
end

-- Siegeldauer: vom Siegel-Helfer gelernt (ueber den Kern), sonst Ersatzwert
local function SealDurNow(key)
  local f = Forge()
  return (f and f.SealDur(key)) or SEAL_DUR
end

-- Restliche Abklingzeit (ohne globale Abklingzeit): left, start, dauer
-- Im Kampf kann WoW Forever die Werte "geheim" liefern. Dann – und kurz
-- nach dem Wirken, bevor das Spiel die Abklingzeit meldet – zaehlt das
-- Addon selbst ab dem Wirken (UNIT_SPELLCAST_SUCCEEDED).
local function CDLeft(key)
  local sp = SP[key]
  if not sp then return 0 end
  local name, now = sp.name, GetTime()
  local s, d
  if C_Spell and C_Spell.GetSpellCooldown then
    local info = try(C_Spell.GetSpellCooldown, name)
    if type(info) == "table" then s, d = info.startTime, info.duration end
  end
  if s == nil and GetSpellCooldown then s, d = try(GetSpellCooldown, name) end
  if s == nil and sp.id and GetSpellCooldown then s, d = try(GetSpellCooldown, sp.id) end
  local ok, left, rs, rd = pcall(function()
    if s == nil or d == nil then error("unbekannt") end
    if d <= 1.6 then return 0 end
    return math.max(0, s + d - now), s + 0, d + 0
  end)
  -- eigene Zaehlung ab dem Wirken
  local c = castAt[key]
  local mine, dur = nil, CDDur(key)
  if c and dur > 0 and now < c + dur then mine = c + dur - now end
  if ok then
    if left > 0 then
      if db and rd then                                -- echte Dauer merken
        db.cdMem = db.cdMem or {}
        db.cdMem[key] = math.floor(rd + 0.5)
        db.cdSeen = db.cdSeen or {}
        db.cdSeen[key] = true                         -- Spiel meldet diese Abklingzeit
        local f = Forge()
        if f then f.LearnCD(key, rd) end
      end
      return left, rs, rd
    end
    -- Spiel meldet "bereit", obwohl gerade erst gewirkt: kurz der eigenen Zaehlung trauen
    -- Hat das Spiel diese Abklingzeit noch nie gemeldet, zaehlt das Addon selbst.
    if mine and (now - c < 1.5 or not CDSeen(key)) then return mine, c, dur end
    return 0
  end
  if mine then return mine, c, dur end
  return 0
end

-- Benutzbar? usable, noMana
local function Usable(name)
  local u, m
  if C_Spell and C_Spell.IsSpellUsable then u, m = try(C_Spell.IsSpellUsable, name) end
  if u == nil and m == nil and IsUsableSpell then u, m = try(IsUsableSpell, name) end
  if u == nil and m == nil then return true, false end
  -- geheime Werte nicht direkt pruefen: in echte true/false umwandeln
  local ok, uu, mm = pcall(function() return u and true or false, m and true or false end)
  if ok then return uu, mm end
  return true, false
end

local function InRange(name)
  local r
  if C_Spell and C_Spell.IsSpellInRange then r = try(C_Spell.IsSpellInRange, name, "target") end
  if r == nil and IsSpellInRange then r = try(IsSpellInRange, name, "target") end
  if r == 0 or r == false then return false end
  return true
end

local function ManaPct()
  local ok, p = pcall(function()
    local m = UnitPowerMax("player", 0)
    if not m or m <= 0 then return 100 end
    return UnitPower("player", 0) / m * 100
  end)
  return ok and p or 100
end

local function GetAura(unit, i, filter)
  if CUA and CUA.GetAuraDataByIndex then
    local ok, a = pcall(CUA.GetAuraDataByIndex, unit, i, filter)
    if ok then return type(a) == "table" and a or nil end
  end
  if UnitAura then
    local name, icon, _, _, dur, exp = try(UnitAura, unit, i, filter)
    if name ~= nil then return { name = name, icon = icon, duration = dur, expirationTime = exp } end
  end
end

-- Sucht einen Buff/Debuff nach Namen (Tabelle name->true oder einzelner Name)
-- Rueckgabe: gefunden, Restzeit (falls lesbar)
local function FindAura(names, filter)
  local single = type(names) == "string"
  for i = 1, 40 do
    local a = GetAura("player", i, filter or "HELPFUL")
    if not a then break end
    local hit, rem
    pcall(function()
      local n = a.name
      if (single and n == names) or (not single and names[n]) then
        hit = true
        if a.expirationTime and a.expirationTime > 0 then rem = a.expirationTime - GetTime() end
      end
    end)
    if hit then return true, rem end
  end
  return false
end

local function TargetEnemy()
  local ok, r = pcall(function()
    return UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")
  end)
  return ok and r
end

local function TargetUndeadDemon()
  local ok, r = pcall(function()
    local t = UnitCreatureType("target")
    return t == "Untoter" or t == "Dämon" or t == "Undead" or t == "Demon"
  end)
  return ok and r
end

------------------------------------------------------------
-- Zustand von Zorn, Siegel, Aura
-- Buffs werden gelesen; wenn das im Kampf nicht geht, zaehlt das Wirken.
------------------------------------------------------------
local track = { zorn = nil, seal = nil, aura = nil }   -- Ablaufzeit (aura: true)
local testUntil = 0

local function BuffUp(key, names, dur)
  local now = GetTime()
  local found, rem = FindAura(names)
  if found then
    if key == "aura" then track.aura = true
    else track[key] = now + ((rem and rem > 0) and rem or dur) end
    return true, rem
  end
  if not UnitAffectingCombat("player") then track[key] = nil return false end
  -- im Kampf: gemerkten Stand nehmen
  local t = track[key]
  if t == true then return true end
  if t and t > now then return true, t - now end
  return false
end

local function SealUp()      return BuffUp("seal", sealNames, SealDurNow()) end
local function FuryUp()      return BuffUp("zorn", SP.zorn.name, 1800) end
local function AuraUp()      return BuffUp("aura", auraNames, 0) end
local function FurorUp()
  local found, rem = FindAura(SP.furor.name)
  if found then return true, rem end
  if not UnitAffectingCombat("player") then return false end
  local t = track.furor
  if t and t > GetTime() then return true, t - GetTime() end
  return false
end

local function OnCast(spellID)
  local n = SpellName(spellID)
  if not n then return end
  local now = GetTime()
  pcall(function()
    if n == SP.zorn.name then track.zorn = now + 1800 end
    if sealNames[n] then track.seal = now + SealDurNow() end
    if n == SP.furor.name then track.furor = now + SealDurNow("furor") end
    if auraNames[n] then track.aura = true end
    local k = nameToKey[n]
    if k then castAt[k] = now end
  end)
end

------------------------------------------------------------
-- Gegner zaehlen (Auto-Modus)
-- 1) Kampflog, falls der Client ihn liefert  2) Namensplaketten
------------------------------------------------------------
local enemies = {}
local playerGUID
local HOSTILE = COMBATLOG_OBJECT_REACTION_HOSTILE or 0x40

local function OnCombatLog()
  pcall(function()
    local _, sub, _, sGUID, _, sFlags, _, dGUID, _, dFlags = CombatLogGetCurrentEventInfo()
    if sub == "UNIT_DIED" or sub == "UNIT_DESTROYED" then enemies[dGUID] = nil return end
    if dGUID == playerGUID and sFlags and bit.band(sFlags, HOSTILE) > 0 then
      enemies[sGUID] = GetTime()
    elseif sGUID == playerGUID and dFlags and bit.band(dFlags, HOSTILE) > 0 and sub:find("DAMAGE") then
      enemies[dGUID] = GetTime()
    end
  end)
end

local function CountEnemies()
  local now, n = GetTime(), 0
  for g, t in pairs(enemies) do
    if now - t > 4 then enemies[g] = nil else n = n + 1 end
  end
  local plates = 0
  pcall(function()
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
    for _, p in ipairs(C_NamePlate.GetNamePlates()) do
      local u = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit)
      if u and UnitCanAttack("player", u) and not UnitIsDead(u) and UnitAffectingCombat(u) then
        local st = UnitThreatSituation and UnitThreatSituation("player", u)
        if (st and st >= 1) or UnitIsUnit(u .. "target", "player") then plates = plates + 1 end
      end
    end
  end)
  return math.max(n, plates)
end

local function IsAoE()
  if db.mode == "aoe" then return true end
  if db.mode == "single" then return false end
  return CountEnemies() >= db.aoeAt
end

------------------------------------------------------------
-- Rotation: Liste nach Guide-Prioritaet
------------------------------------------------------------
local function Allowed(key, aoe, hasTarget, ud)
  local s = SP[key]
  if not s.known then return false end
  if key == "furor" then
    local up, rem = FurorUp()
    return not up or (rem and rem < 3)
  elseif key == "richt" or key == "hstoss" then
    return hasTarget
  elseif key == "weihe" then
    return ManaPct() >= db.consecMana
  elseif key == "exo" then
    return hasTarget and ud
  elseif key == "hzorn" then
    return ud
  elseif key == "hdz" then
    return hasTarget and not aoe
  end
  return true
end

-- Gibt bis zu 3 Faehigkeiten zurueck: zuerst die bereiten in Prioritaet,
-- dann die, die am ehesten wieder bereit sind.
local function NextSpells()
  local aoe = IsAoE()
  local list = aoe and ROT_AOE or ROT_SINGLE
  local hasTarget, ud = TargetEnemy(), TargetUndeadDemon()
  local ready, later = {}, {}
  for _, key in ipairs(list) do
    if Allowed(key, aoe, hasTarget, ud) then
      local s = SP[key]
      local usable, noMana = Usable(s.name)
      local left = CDLeft(key) or 0
      if usable or noMana then
        if left <= 0.3 and usable then ready[#ready + 1] = key
        else later[#later + 1] = { key = key, t = left } end
      end
    end
  end
  table.sort(later, function(a, b) return a.t < b.t end)
  for _, e in ipairs(later) do ready[#ready + 1] = e.key end
  return ready, aoe
end

------------------------------------------------------------
-- Oberflaeche
------------------------------------------------------------
local holder = CreateFrame("Frame", "SchutzHelferFrame", UIParent)
holder:SetMovable(true)
holder:SetClampedToScreen(true)
holder:SetSize(160, 60)
holder:Hide()

local ToggleMenu, UpdateMenu, SetMode

local handle = CreateFrame("Frame", nil, holder)
handle:SetHeight(14)
handle:SetPoint("BOTTOMLEFT", holder, "TOPLEFT", 0, 2)
handle:SetPoint("BOTTOMRIGHT", holder, "TOPRIGHT", 0, 2)
handle.bg = handle:CreateTexture(nil, "BACKGROUND")
handle.bg:SetAllPoints()
handle.bg:SetColorTexture(0.1, 0.1, 0.2, 0.8)
handle.text = handle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
handle.text:SetPoint("CENTER")
handle:EnableMouse(true)
handle:RegisterForDrag("LeftButton")
handle:SetScript("OnDragStart", function() holder:StartMoving() end)
handle:SetScript("OnDragStop", function()
  holder:StopMovingOrSizing()
  local p, _, rp, x, y = holder:GetPoint()
  db.point = { p, rp, x, y }
end)
handle:SetScript("OnMouseUp", function(_, btn)
  if btn == "RightButton" and ToggleMenu then ToggleMenu() end
end)

local function MakeIcon(parent)
  local b = CreateFrame("Frame", nil, parent)
  b.glow = b:CreateTexture(nil, "BACKGROUND")
  b.glow:SetPoint("TOPLEFT", -2, 2)
  b.glow:SetPoint("BOTTOMRIGHT", 2, -2)
  b.glow:SetColorTexture(0, 0, 0, 0.7)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
  b.cd:SetAllPoints()
  b.cd.noCooldownCount = true
  if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
  if b.cd.SetDrawEdge then b.cd:SetDrawEdge(false) end
  local ov = CreateFrame("Frame", nil, b)
  ov:SetAllPoints()
  ov:SetFrameLevel(b.cd:GetFrameLevel() + 2)
  -- FontStrings immer mit Vorlage anlegen (sonst "Font not set")
  b.time = ov:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  b.time:SetPoint("CENTER")
  b.time:SetTextColor(1, 1, 1)
  b.label = ov:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.label:SetPoint("BOTTOM", 0, 2)
  b:EnableMouse(true)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:SetScript("OnEnter", function(self)
    local s = self.key and SP[self.key]
    if not s then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(s.name, 1, 0.82, 0)
    if self.tip then GameTooltip:AddLine(self.tip, 1, 1, 1, true) end
    GameTooltip:AddLine(L("Menü: Rechtsklick auf die Leiste oder /schutz", "Menu: right-click the bar or /prottank"), 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  return b
end

local function SetCD(b, s, d)
  if b.cdStart == s and b.cdDur == d then return end
  if s and d and pcall(b.cd.SetCooldown, b.cd, s, d) then
    b.cdStart, b.cdDur = s, d
  end
end
local function ClearCD(b)
  if b.cdStart then
    if b.cd.Clear then b.cd:Clear() else b.cd:SetCooldown(0, 0) end
    b.cdStart, b.cdDur = nil, nil
  end
end

local main = MakeIcon(holder)
local q1, q2 = MakeIcon(holder), MakeIcon(holder)

-- Umschalter 1 Ziel / AoE / Auto
local modeBtn = CreateFrame("Button", nil, holder)
modeBtn:SetHeight(16)
modeBtn.bg = modeBtn:CreateTexture(nil, "BACKGROUND")
modeBtn.bg:SetAllPoints()
modeBtn.bg:SetColorTexture(0, 0, 0, 0.6)
modeBtn.text = modeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
modeBtn.text:SetPoint("CENTER")
modeBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
modeBtn:SetScript("OnClick", function(_, btn)
  if btn == "RightButton" then ToggleMenu() return end
  local nxt = { auto = "single", single = "aoe", aoe = "auto" }
  SetMode(nxt[db.mode] or "auto")
end)
modeBtn:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText(L("Modus", "Mode"), 1, 0.82, 0)
  GameTooltip:AddLine(L("Klick: Auto → 1 Ziel → AoE", "Click: Auto → Single → AoE"), 1, 1, 1)
  GameTooltip:AddLine(L("Auto: AoE ab ", "Auto: AoE from ") .. db.aoeAt .. L(" Gegnern", " enemies"), 0.8, 0.8, 0.8)
  GameTooltip:AddLine(L("Rechtsklick: Menü", "Right-click: menu"), 0.6, 0.6, 0.6)
  GameTooltip:Show()
end)
modeBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Hinweis ueber dem Symbol (z.B. "2× Heiliger Stoß")
local hint = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
hint:SetPoint("BOTTOM", main, "TOP", 0, 18)
hint:SetTextColor(0.4, 1, 0.4)

-- Cooldown-Leiste
local cdBar = CreateFrame("Frame", nil, holder)
local cdIcons = {}
for i, key in ipairs(CD_BAR) do
  local b = MakeIcon(cdBar)
  b.key = key
  cdIcons[i] = b
end
local forbearText = cdBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
forbearText:SetPoint("TOP", cdBar, "BOTTOM", 0, -3)
forbearText:SetTextColor(1, 0.3, 0.2)

-- Warnung in der Bildschirmmitte
local warnFrame = CreateFrame("Frame", "SchutzHelferWarn", UIParent)
warnFrame:SetSize(400, 40)
warnFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
warnFrame:SetFrameStrata("HIGH")
local warnText = warnFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
warnText:SetPoint("CENTER")
warnText:SetTextColor(1, 0.2, 0.1)
warnFrame:Hide()

local pending = false
local function Layout()
  local s, small, gap = db.size, math.floor(db.size * 0.62), 6
  main:SetSize(s, s)
  main:ClearAllPoints()
  main:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
  q1:SetSize(small, small); q2:SetSize(small, small)
  q1:ClearAllPoints(); q2:ClearAllPoints()
  q1:SetPoint("BOTTOMLEFT", main, "BOTTOMRIGHT", gap, 0)
  q2:SetPoint("LEFT", q1, "RIGHT", 4, 0)
  main.time:SetFont(STANDARD_TEXT_FONT, math.floor(s * 0.4), "OUTLINE")
  q1.time:SetFont(STANDARD_TEXT_FONT, math.floor(small * 0.42), "OUTLINE")
  q2.time:SetFont(STANDARD_TEXT_FONT, math.floor(small * 0.42), "OUTLINE")
  local w = db.showQueue and (s + gap + small * 2 + 4) or s
  if db.showQueue then q1:Show(); q2:Show() else q1:Hide(); q2:Hide() end
  modeBtn:ClearAllPoints()
  modeBtn:SetPoint("TOPLEFT", main, "BOTTOMLEFT", 0, -3)
  modeBtn:SetWidth(math.max(w, 80))
  local h = s + 3 + 16

  local c = db.cdSize
  local shown = 0
  for _, b in ipairs(cdIcons) do
    if SP[b.key].known or GetTime() < testUntil then
      b:SetSize(c, c)
      b:ClearAllPoints()
      b:SetPoint("LEFT", cdBar, "LEFT", shown * (c + 4), 0)
      b.time:SetFont(STANDARD_TEXT_FONT, math.floor(c * 0.42), "OUTLINE")
      b:Show()
      shown = shown + 1
    else
      b:Hide()
    end
  end
  cdBar:ClearAllPoints()
  cdBar:SetPoint("TOPLEFT", modeBtn, "BOTTOMLEFT", 0, -6)
  cdBar:SetSize(math.max(1, shown * (c + 4) - 4), c)
  if db.showCDs and shown > 0 then
    cdBar:Show()
    h = h + 6 + c + 14
    w = math.max(w, shown * (c + 4) - 4)
  else
    cdBar:Hide()
  end
  holder:SetSize(math.max(w, 80), h)
  if db.locked then handle:Hide() else handle:Show() end
end

------------------------------------------------------------
-- Zeichnen
------------------------------------------------------------
local lastWarn

local function ShowSpell(b, key, now, isMain)
  local s = key and SP[key]
  b.key = key
  if not s then
    b.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    b.icon:SetAlpha(0.25)
    b.time:SetText("")
    ClearCD(b)
    b.glow:SetColorTexture(0, 0, 0, 0.7)
    return
  end
  b.icon:SetTexture(s.icon)
  b.icon:SetAlpha(1)
  local left, cs, cd = CDLeft(key)
  local usable, noMana = Usable(s.name)
  if left and left > 0.3 then
    SetCD(b, cs, cd)
    b.time:SetFormattedText("%d", math.ceil(left))
    b.icon:SetVertexColor(0.7, 0.7, 0.7)
  else
    ClearCD(b)
    b.time:SetText("")
    b.icon:SetVertexColor(1, 1, 1)
  end
  if noMana then b.icon:SetVertexColor(0.4, 0.5, 1) end
  if isMain and (key == "richt" or key == "hstoss" or key == "exo" or key == "hdz") and not InRange(s.name) then
    b.icon:SetVertexColor(1, 0.3, 0.3)
  end
  if isMain then
    local p = 0.5 + 0.5 * math.sin(now * 6)
    if left and left <= 0.3 and usable then
      b.glow:SetColorTexture(1, 0.82, 0, 0.5 + 0.5 * p)
    else
      b.glow:SetColorTexture(0, 0, 0, 0.7)
    end
  end
  b.tip = nil
  if key == "furor" then b.tip = L("Beim Tanken immer aktiv halten.", "Keep it up while tanking.")
  elseif key == "weihe" then b.tip = L("Nur wenn das Mana reicht.", "Only if mana allows.")
  elseif key == "exo" or key == "hzorn" then b.tip = L("Nur gegen Untote & Dämonen.", "Undead & demons only.")
  elseif key == "hschild" then b.tip = L("Vor Heiliger Stoß zünden.", "Use before Holy Strike.") end
end

local function Warnings(now, testing)
  if testing then return L("ZORN DER GERECHTIGKEIT FEHLT!", "NO RIGHTEOUS FURY!") end
  if UnitIsDeadOrGhost("player") then return end
  local combat = UnitAffectingCombat("player")
  local relevant = combat or TargetEnemy()
  if not relevant then return end
  if db.warnFury and SP.zorn.known and not FuryUp() then
    return L("ZORN DER GERECHTIGKEIT FEHLT!", "NO RIGHTEOUS FURY!")
  end
  -- NEU 0.1.2: Zeigt der Siegel-Helfer schon "Kein Siegel", hier nicht doppelt warnen
  local sealElsewhere = PaladinForge and PaladinForge.SealWarnElsewhere and PaladinForge.SealWarnElsewhere()
  if db.warnSeal and combat and SP.richt.known and not SealUp() and not sealElsewhere then
    return L("KEIN SIEGEL!", "NO SEAL!")
  end
  if db.warnAura and not AuraUp() then
    return L("KEINE AURA!", "NO AURA!")
  end
  if db.warnMana and combat and ManaPct() < db.manaWarn then
    return L("WENIG MANA!", "LOW MANA!")
  end
end

local function DrawCDs(now)
  if not cdBar:IsShown() then return end
  local fb, fbRem = FindAura(FORBEARANCE.name, "HARMFUL")
  for _, b in ipairs(cdIcons) do
    if b:IsShown() then
      local s = SP[b.key]
      b.icon:SetTexture(s.icon)
      local left, cs, cd = CDLeft(b.key)
      if left and left > 0.3 then
        SetCD(b, cs, cd)
        if left >= 60 then b.time:SetFormattedText("%dm", math.ceil(left / 60))
        else b.time:SetFormattedText("%d", math.ceil(left)) end
        b.icon:SetVertexColor(0.6, 0.6, 0.6)
        b.glow:SetColorTexture(0, 0, 0, 0.7)
      else
        ClearCD(b)
        b.time:SetText("")
        b.icon:SetVertexColor(1, 1, 1)
        b.glow:SetColorTexture(0.1, 0.8, 0.1, 0.6)
      end
      b.tip = nil
      if fb and FORBEAR_KEYS[b.key] then
        b.icon:SetVertexColor(1, 0.25, 0.25)
        b.glow:SetColorTexture(1, 0.1, 0.05, 0.8)
        b.tip = L("Vorahnung aktiv: jetzt nicht nutzen!", "Forbearance active: don't use now!")
      end
    end
  end
  if fb then
    forbearText:SetText(L("Vorahnung", "Forbearance") .. (fbRem and string.format(" %d s", math.ceil(fbRem)) or ""))
  else
    forbearText:SetText("")
  end
end

local function ShouldShow(now)
  if not db.locked then return true end
  if now < testUntil then return true end
  if not db.onlyCombat then return true end
  return UnitAffectingCombat("player") or TargetEnemy()
end

local content = { main, q1, q2, modeBtn, cdBar, hint }
local function SetContentShown(on)
  for _, f in ipairs(content) do f:SetAlpha(on and 1 or 0) end
  modeBtn:EnableMouse(on)
  main:EnableMouse(on); q1:EnableMouse(on); q2:EnableMouse(on)
  for _, b in ipairs(cdIcons) do b:EnableMouse(on) end
end

local function Draw()
  local now = GetTime()
  local testing = now < testUntil
  local visible = ShouldShow(now)
  SetContentShown(visible)

  if visible then
    local list, aoe = NextSpells()
    if testing and #list == 0 then list = { "richt", "weihe", "hschild" } end
    ShowSpell(main, list[1], now, true)
    if db.showQueue then
      ShowSpell(q1, list[2], now)
      ShowSpell(q2, list[3], now)
    end
    local modeTxt = aoe and "AoE" or L("1 Ziel", "Single")
    if db.mode == "auto" then modeTxt = modeTxt .. " (Auto)" end
    modeBtn.text:SetText(modeTxt)
    if aoe then modeBtn.text:SetTextColor(1, 0.6, 0.2) else modeBtn.text:SetTextColor(0.6, 0.85, 1) end

    -- Heiliger Schild laeuft und Heiliger Stoss passt zweimal hinein?
    hint:SetText("")
    if SP.hschild.known and SP.hstoss.known then
      local up, rem = FindAura(SP.hschild.name)
      local hsLeft = CDLeft("hstoss") or 99
      if up and rem and rem > hsLeft + 1.5 then
        hint:SetText(L("2× Heiliger Stoß ins Schild-Fenster", "2× Holy Strike in Holy Shield window"))
      end
    end
    DrawCDs(now)
  end

  local w = Warnings(now, testing)
  if w then
    local p = 0.5 + 0.5 * math.sin(now * 8)
    warnText:SetText(w)
    warnFrame:SetAlpha(0.45 + 0.55 * p)
    warnFrame:Show()
    if w ~= lastWarn then
      lastWarn = w
      if db.sound then pcall(PlaySound, WARN_SOUND, "Master") end
    end
  else
    warnFrame:Hide()
    lastWarn = nil
  end
end

local elapsed = 0
holder:SetScript("OnUpdate", function(_, e)
  elapsed = elapsed + e
  if elapsed < 0.1 then return end
  elapsed = 0
  local ok, err = pcall(Draw)
  if not ok and not holder.errShown then
    holder.errShown = true                -- Fehler nur einmal melden
    Print("|cffff5050" .. L("Fehler (bitte melden): ", "Error (please report): ") .. tostring(err) .. "|r")
  end
end)

------------------------------------------------------------
-- Modus & Sprache
------------------------------------------------------------
SetMode = function(m)
  if m ~= "auto" and m ~= "single" and m ~= "aoe" then return end
  db.mode = m
  local names = { auto = "Auto", single = L("1 Ziel", "Single target"), aoe = "AoE" }
  Print(L("Modus: ", "Mode: ") .. names[m])
  if UpdateMenu then UpdateMenu() end
end

-- fuer Bindings.xml
function SchutzHelfer_ToggleMode()
  if not db then return end
  local nxt = { auto = "single", single = "aoe", aoe = "auto" }
  SetMode(nxt[db.mode] or "auto")
end
function SchutzHelfer_SetMode(m) if db then SetMode(m) end end

local function SetBindingNames()
  BINDING_HEADER_SCHUTZHELFER = AddonName()
  BINDING_NAME_SCHUTZHELFER_MODE   = L("Modus wechseln (Auto/1 Ziel/AoE)", "Cycle mode (Auto/Single/AoE)")
  BINDING_NAME_SCHUTZHELFER_SINGLE = L("Modus: 1 Ziel", "Mode: single target")
  BINDING_NAME_SCHUTZHELFER_AOE    = L("Modus: AoE", "Mode: AoE")
  BINDING_NAME_SCHUTZHELFER_AUTO   = L("Modus: Auto", "Mode: Auto")
end
SetBindingNames()

local function ApplyLanguage()
  if db.lang == "de" then IS_DE = true
  elseif db.lang == "en" then IS_DE = false
  else IS_DE = CLIENT_DE end
  handle.text:SetText(L("Schutz – ziehen", "Tank – drag"))
  SetBindingNames()
end

local function SetLanguage(lang)
  db.lang = lang
  ApplyLanguage()
  if UpdateMenu then UpdateMenu() end
  local names = { auto = L("Automatisch (Spielsprache)", "Automatic (game language)"), de = "Deutsch", en = "English" }
  Print(L("Sprache: ", "Language: ") .. names[lang])
end

------------------------------------------------------------
-- Menue (/schutz)
------------------------------------------------------------
local menu

local function DoReset()
  local lang = db.lang
  for k in pairs(db) do db[k] = nil end
  for k, v in pairs(DEFAULTS) do db[k] = v end
  db.lang = lang
  holder:ClearAllPoints()
  holder:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
  Layout()
  if UpdateMenu then UpdateMenu() end
  Print(L("Zurückgesetzt.", "Reset."))
end

local function StartTest()
  testUntil = GetTime() + 10
  Layout()
  C_Timer.After(10.2, Layout)
  Print(L("Vorschau läuft 10 Sek.", "Preview running for 10 sec."))
end

local function Edge(f, r, g, b)
  local function line(p1, p2, w, h)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetColorTexture(r, g, b, 1)
    t:SetPoint(p1); t:SetPoint(p2)
    if w then t:SetWidth(w) else t:SetHeight(h) end
  end
  line("TOPLEFT", "TOPRIGHT", nil, 2)
  line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
  line("TOPLEFT", "BOTTOMLEFT", 2, nil)
  line("TOPRIGHT", "BOTTOMRIGHT", 2, nil)
end

local function SmallButton(parent, text, w, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, 22)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  return b
end

local function Stepper(parent, y, onMinus, onPlus)
  local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t:SetPoint("TOPLEFT", 16, y - 4)
  SmallButton(parent, "-", 28, onMinus):SetPoint("TOPLEFT", 270, y)
  SmallButton(parent, "+", 28, onPlus):SetPoint("TOPLEFT", 304, y)
  return t
end

local function Check(parent, x, y, de, en, field, relayout)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", x, y)
  cb:SetScript("OnClick", function(self)
    db[field] = self:GetChecked() and true or false
    if relayout then Layout() end
    UpdateMenu()
  end)
  local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t:SetPoint("LEFT", cb, "RIGHT", 2, 0)
  cb.label, cb.de, cb.en, cb.field = t, de, en, field
  return cb
end

local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local function BuildMenu()
  menu = CreateFrame("Frame", "SchutzHelferMenu", UIParent)
  menu:SetSize(370, 520)
  menu:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  menu:SetFrameStrata("DIALOG")
  menu:SetMovable(true)
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  menu:RegisterForDrag("LeftButton")
  menu:SetScript("OnDragStart", menu.StartMoving)
  menu:SetScript("OnDragStop", menu.StopMovingOrSizing)
  tinsert(UISpecialFrames, "SchutzHelferMenu")

  local bg = menu:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.05, 0.05, 0.12, 0.94)
  Edge(menu, 0.8, 0.65, 0.1)

  menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  menu.title:SetPoint("TOP", 0, -12)
  local close = CreateFrame("Button", nil, menu, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)

  -- Modus
  local y = -44
  menu.modeText = menu:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  menu.modeText:SetPoint("TOPLEFT", 16, y - 4)
  menu.modeBtns = {}
  for j, m in ipairs({ "auto", "single", "aoe" }) do
    local b = SmallButton(menu, "", 78, function() SetMode(m) end)
    b:SetPoint("TOPLEFT", 110 + (j - 1) * 82, y)
    b.mode = m
    menu.modeBtns[j] = b
  end

  y = y - 34
  menu.sizeText = Stepper(menu, y,
    function() db.size = Clamp(db.size - 4, 32, 96); Layout(); UpdateMenu() end,
    function() db.size = Clamp(db.size + 4, 32, 96); Layout(); UpdateMenu() end)
  y = y - 28
  menu.cdSizeText = Stepper(menu, y,
    function() db.cdSize = Clamp(db.cdSize - 2, 20, 60); Layout(); UpdateMenu() end,
    function() db.cdSize = Clamp(db.cdSize + 2, 20, 60); Layout(); UpdateMenu() end)
  y = y - 28
  menu.aoeText = Stepper(menu, y,
    function() db.aoeAt = Clamp(db.aoeAt - 1, 2, 6); UpdateMenu() end,
    function() db.aoeAt = Clamp(db.aoeAt + 1, 2, 6); UpdateMenu() end)
  y = y - 28
  menu.consecText = Stepper(menu, y,
    function() db.consecMana = Clamp(db.consecMana - 5, 0, 80); UpdateMenu() end,
    function() db.consecMana = Clamp(db.consecMana + 5, 0, 80); UpdateMenu() end)
  y = y - 28
  menu.manaText = Stepper(menu, y,
    function() db.manaWarn = Clamp(db.manaWarn - 5, 0, 50); UpdateMenu() end,
    function() db.manaWarn = Clamp(db.manaWarn + 5, 0, 50); UpdateMenu() end)

  y = y - 36
  menu.checks = {
    Check(menu, 12,  y,       "Nächste 2 zeigen", "Show next 2", "showQueue", true),
    Check(menu, 190, y,       "Cooldown-Leiste", "Cooldown bar", "showCDs", true),
    Check(menu, 12,  y - 26,  "Nur im Kampf/mit Ziel", "Only in combat/target", "onlyCombat"),
    Check(menu, 190, y - 26,  "Fenster sperren", "Lock frame", "locked", true),
    Check(menu, 12,  y - 52,  "Warnung: Zorn", "Warn: Righteous Fury", "warnFury"),
    Check(menu, 190, y - 52,  "Warnung: Siegel", "Warn: seal", "warnSeal"),
    Check(menu, 12,  y - 78,  "Warnung: Aura", "Warn: aura", "warnAura"),
    Check(menu, 190, y - 78,  "Warnung: Mana", "Warn: mana", "warnMana"),
    Check(menu, 12,  y - 104, "Warnton", "Warning sound", "sound"),
  }

  y = y - 142
  menu.langText = menu:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  menu.langText:SetPoint("TOPLEFT", 16, y - 4)
  menu.langBtns = {}
  for j, opt in ipairs({ { "auto", "Auto" }, { "de", "Deutsch" }, { "en", "English" } }) do
    local lb = SmallButton(menu, opt[2], 78, function() SetLanguage(opt[1]) end)
    lb:SetPoint("TOPLEFT", 110 + (j - 1) * 82, y)
    lb.lang = opt[1]
    menu.langBtns[j] = lb
  end

  menu.note = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  menu.note:SetPoint("BOTTOM", 0, 44)
  menu.note:SetWidth(330)
  menu.note:SetTextColor(0.8, 0.8, 0.8)

  menu.btnTest = SmallButton(menu, "", 150, StartTest)
  menu.btnTest:SetPoint("BOTTOMLEFT", 16, 14)
  menu.btnReset = SmallButton(menu, "", 150, DoReset)
  menu.btnReset:SetPoint("BOTTOMRIGHT", -16, 14)

  menu:SetScript("OnShow", function() UpdateMenu() end)
  menu:Hide()            -- neue Fenster sind sichtbar
end

UpdateMenu = function()
  if not menu or not menu:IsShown() then return end
  menu.title:SetText(AddonName() .. L(" – Einstellungen", " – Settings"))
  menu.modeText:SetText(L("Modus:", "Mode:"))
  local mnames = { auto = "Auto", single = L("1 Ziel", "Single"), aoe = "AoE" }
  for _, b in ipairs(menu.modeBtns) do
    b:SetText(mnames[b.mode])
    if b.mode == db.mode then b:LockHighlight() else b:UnlockHighlight() end
  end
  menu.sizeText:SetText(L("Symbolgröße: ", "Icon size: ") .. db.size)
  menu.cdSizeText:SetText(L("Cooldown-Symbole: ", "Cooldown icons: ") .. db.cdSize)
  menu.aoeText:SetText(L("Auto-AoE ab Gegnern: ", "Auto AoE from enemies: ") .. db.aoeAt)
  menu.consecText:SetText(L("Weihe ab Mana: ", "Consecration from mana: ") .. db.consecMana .. " %")
  menu.manaText:SetText(L("Mana-Warnung unter: ", "Mana warning below: ") .. db.manaWarn .. " %")
  for _, cb in ipairs(menu.checks) do
    cb:SetChecked(db[cb.field] and true or false)
    cb.label:SetText(L(cb.de, cb.en))
  end
  menu.langText:SetText(L("Sprache:", "Language:"))
  for _, lb in ipairs(menu.langBtns) do
    if lb.lang == db.lang then lb:LockHighlight() else lb:UnlockHighlight() end
  end
  menu.btnTest:SetText(L("Vorschau", "Preview"))
  menu.btnReset:SetText(L("Zurücksetzen", "Reset"))
  menu.note:SetText(L("Fenster verschieben: entsperren und oben an der Leiste ziehen. Tasten: Tastaturbelegung > AddOns.",
                      "Move: unlock and drag the bar on top. Keys: Key Bindings > AddOns."))
end

ToggleMenu = function()
  if not db then return end
  if not menu then BuildMenu() end
  if menu:IsShown() then menu:Hide() else menu:Show() end
end

-- Eintrag unter Optionen > AddOns
local function RegisterOptions()
  local panel = CreateFrame("Frame")
  panel.name = AddonName()
  local t = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  t:SetPoint("TOPLEFT", 16, -16)
  t:SetText(AddonName() .. " " .. VERSION)
  local d = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
  d:SetWidth(520); d:SetJustifyH("LEFT")
  d:SetText(L("Rotationshilfe für Schutz-Paladine. Alle Einstellungen im eigenen Menü (/schutz).",
              "Rotation helper for Protection Paladins. All settings are in its own menu (/prottank)."))
  local b = SmallButton(panel, L("Menü öffnen", "Open menu"), 160, function()
    if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
    if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then InterfaceOptionsFrame:Hide() end
    if not menu or not menu:IsShown() then ToggleMenu() end
  end)
  b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -12)
  if Settings and Settings.RegisterCanvasLayoutCategory then
    pcall(function()
      local cat = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
      Settings.RegisterAddOnCategory(cat)
    end)
  elseif InterfaceOptions_AddCategory then
    pcall(InterfaceOptions_AddCategory, panel)
  end
end

------------------------------------------------------------
-- Befehle
------------------------------------------------------------
local function Help()
  local c = IS_DE and "/schutz" or "/prottank"
  Print(L("Befehle:", "Commands:"))
  Print(c .. "  – " .. L("Einstellungsmenü öffnen", "open settings menu"))
  Print(c .. L(" modus auto | ziel | aoe", " mode auto | single | aoe"))
  Print(c .. L(" sperren | entsperren", " lock | unlock"))
  Print(c .. L(" test  – Vorschau 10 Sek.", " test  – 10 sec preview"))
  Print(c .. L(" guide  – Guide-Fenster (Addon Tank-Guide)", " guide  – guide window (Tank Guide addon)"))
  Print(c .. L(" sprache auto | de | en", " language auto | de | en"))
  Print(c .. " status | reset")
  Print(L("Tasten belegen: Menü > Tastaturbelegung > AddOns > ", "Key bindings: Menu > Key Bindings > AddOns > ") .. AddonName())
end

local function Status()
  local function yn(v) return v and L("ja", "yes") or L("nein", "no") end
  local known = {}
  for _, k in ipairs({ "furor", "richt", "weihe", "hschild", "hstoss", "exo", "hdz", "hzorn", "zorn",
                       "bollwerk", "gschild", "hand", "sds", "schnell" }) do
    local s = SP[k]
    known[#known + 1] = (s.known and "|cff40ff40" or "|cffff5050") .. s.name .. "|r"
  end
  Print(L("Zauber: ", "Spells: ") .. table.concat(known, ", "))
  Print(L("Zorn: ", "Fury: ") .. yn(FuryUp()) .. " · " .. L("Siegel: ", "Seal: ") .. yn(SealUp()) ..
        " · Aura: " .. yn(AuraUp()) .. " · " .. L("Furor: ", "Fury seal: ") .. yn(FurorUp()))
  local cdl = CDLeft("richt") or 0
  Print(L("Richturteil: Abklingzeit ", "Judgement: cooldown ") .. string.format("%.1f", cdl) ..
        L(" Sek. (Dauer ", " sec (duration ") .. CDDur("richt") .. L(" Sek.)", " sec)"))
  Print(L("Gegner gezählt: ", "Enemies counted: ") .. CountEnemies() .. " · " .. L("Modus: ", "Mode: ") .. db.mode)
  Print(L("Im Kampf: ", "In combat: ") .. yn(UnitAffectingCombat("player")) ..
        " · Mana: " .. math.floor(ManaPct()) .. " %")
end

SLASH_SCHUTZHELFER1 = "/schutz"
SLASH_SCHUTZHELFER2 = "/prottank"
SlashCmdList.SCHUTZHELFER = function(msg)
  if not db then Print(L("Nur für Paladine aktiv.", "Only active on Paladins.")) return end
  local cmd, a = strsplit(" ", (msg or ""):lower():gsub("^%s+", ""), 2)
  if cmd == "modus" or cmd == "mode" then
    local map = { auto = "auto", ziel = "single", einzel = "single", single = "single", ["1"] = "single", aoe = "aoe" }
    if map[a or ""] then SetMode(map[a]) else Print(L("/schutz modus auto | ziel | aoe", "/prottank mode auto | single | aoe")) end
  elseif cmd == "aoe" or cmd == "auto" then SetMode(cmd)
  elseif cmd == "ziel" or cmd == "single" then SetMode("single")
  elseif cmd == "sperren" or cmd == "lock" then db.locked = true; Layout(); Print(L("Gesperrt.", "Locked."))
  elseif cmd == "entsperren" or cmd == "unlock" then db.locked = false; Layout(); Print(L("Entsperrt – oben an der Leiste ziehen.", "Unlocked – drag the bar on top."))
  elseif cmd == "test" then StartTest()
  elseif cmd == "guide" then
    if TankGuide_Toggle then TankGuide_Toggle()
    else Print(L("Das Addon Tank-Guide ist nicht geladen.", "The Tank Guide addon is not loaded.")) end
  elseif cmd == "status" then Status()
  elseif cmd == "sprache" or cmd == "language" or cmd == "lang" then
    local map = { auto = "auto", de = "de", deutsch = "de", german = "de", en = "en", english = "en", englisch = "en" }
    if map[a or ""] then SetLanguage(map[a]) else Print(L("/schutz sprache auto | de | en", "/prottank language auto | de | en")) end
  elseif cmd == "reset" then DoReset()
  elseif cmd == "hilfe" or cmd == "help" or cmd == "?" then Help()
  else ToggleMenu() end
  if UpdateMenu then UpdateMenu() end
end

------------------------------------------------------------
-- Ereignisse
------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, ...)
  if event == "PLAYER_LOGIN" then
    local _, class = UnitClass("player")
    if class ~= "PALADIN" then return end
    SchutzHelferDB = SchutzHelferDB or {}
    db = SchutzHelferDB
    for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
    if db.lang ~= "de" and db.lang ~= "en" then db.lang = "auto" end
    if db.mode ~= "single" and db.mode ~= "aoe" then db.mode = "auto" end
    playerGUID = UnitGUID("player")
    ApplyLanguage()
    ResolveSpells()
    holder:ClearAllPoints()
    if db.point then
      holder:SetPoint(db.point[1], UIParent, db.point[2], db.point[3], db.point[4])
    else
      holder:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
    end
    Layout()
    holder:Show()
    RegisterOptions()

    -- Einzeln geschuetzt: Forever kennt nicht jedes Ereignis (z. B. LEARNED_SPELL_IN_TAB)
    if not pcall(self.RegisterUnitEvent, self, "UNIT_SPELLCAST_SUCCEEDED", "player") then
      pcall(self.RegisterEvent, self, "UNIT_SPELLCAST_SUCCEEDED")
    end
    for _, e in ipairs({ "PLAYER_DEAD", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED",
                         "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE" }) do
      pcall(self.RegisterEvent, self, e)
    end
    -- Kampflog: nicht jeder Client erlaubt ihn Addons
    pcall(self.RegisterEvent, self, "COMBAT_LOG_EVENT_UNFILTERED")
    Print(L("geladen (", "loaded (") .. VERSION .. L("). Menü: /schutz – Hilfe: /schutz hilfe",
                                                     "). Menu: /prottank – Help: /prottank help"))
  elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
    OnCombatLog()
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    local unit, _, spellID = ...
    if unit ~= "player" then return end
    OnCast(spellID)
  elseif event == "PLAYER_DEAD" then
    track.zorn, track.seal, track.furor, track.aura = nil, nil, nil, nil
    wipe(enemies)
  elseif event == "PLAYER_REGEN_ENABLED" then
    wipe(enemies)
  elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or event == "LEARNED_SPELL_IN_SKILL_LINE" then
    ResolveSpells()
    Layout()
  end
end)
