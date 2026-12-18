-- Run in Studio Edit Mode. Pass a quarantined import via Selection, or scan the place with no selection.
local RunService = game:GetService("RunService")
assert(RunService:IsStudio() and not RunService:IsRunning(), "Run the security scan in Studio Edit Mode")

local selected = game:GetService("Selection"):Get()
local roots = if #selected > 0 then selected else {game}
local visited = {}
local scripts, confirmed, review = 0, 0, 0

local function scan(instance)
    if visited[instance] then return end
    visited[instance] = true
    if instance:IsA("LuaSourceContainer") then
        scripts += 1
        local ok, source = pcall(function() return instance.Source:lower() end)
        local verdict
        if ok and ((source:find("answerplatform", 1, true) and source:find("foldertemplate:clone()", 1, true))
            or (source:find("rowfold", 1, true) and source:find("troubleshootcontent", 1, true))) then
            verdict = "RECOVER PAYLOAD"
        elseif not ok then
            verdict = "UNREADABLE"
        elseif #selected > 0 or source:match("require%s*%(%s*%d+")
            or source:find("loadstring", 1, true) or source:find("getfenv", 1, true)
            or source:find("setfenv", 1, true) or source:find("httpservice", 1, true)
            or source:find("uiblox", 1, true) or source:match("\\%d%d%d\\%d%d%d\\%d%d%d") then
            verdict = "REVIEW SCRIPT"
        end
        if verdict then
            if verdict == "RECOVER PAYLOAD" then confirmed += 1 else review += 1 end
            warn("[DeckSecurity]", verdict, instance:GetFullName())
        end
    elseif instance:IsA("ScreenGui") then
        local rows = {}
        for key, value in instance:GetAttributes() do
            local index = tonumber(key:match("^Row(%d+)$"))
            if index and type(value) == "string" then rows[index] = value end
        end
        local text = {}
        for index = 1, 100 do text[index] = rows[index] or "" end
        local joined = table.concat(text, " "):lower()
        if joined:find("0x89af2", 1, true) and joined:find("workspace verification", 1, true) then
            confirmed += 1
            warn("[DeckSecurity] RECOVER GUI", instance:GetFullName())
        end
    end
end

for _, root in roots do
    scan(root)
    for _, instance in root:GetDescendants() do scan(instance) end
end
print(string.format("[DeckSecurity] Scripts=%d Recover=%d Review=%d", scripts, confirmed, review))
return {scripts = scripts, recover = confirmed, review = review}
