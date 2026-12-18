import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

if (!process.argv[2]) throw new Error('Pass the path to luau-web/src/index.js');
const { LuauState } = await import(pathToFileURL(path.resolve(process.argv[2])));
const state = await LuauState.createAsync();
const wrap = (name, file) => `local ${name} = (function()\n${fs.readFileSync(file, 'utf8')}\nend)()`;
try {
    const panel = 'src/ReplicatedStorage/Modules/ProgressionPanel.luau';
    state.loadstring(fs.readFileSync(panel, 'utf8'), panel, true);
    const views = 'src/ReplicatedStorage/Modules/PlayerProgressionViews.luau';
    state.loadstring(fs.readFileSync(views, 'utf8'), views, true);
    const finalOnly = process.argv.includes('--final-only');
    const chunk = [
        wrap('catalog', 'src/ServerScriptService/ProgressionCatalog.luau'),
        'local script = {Parent = {ProgressionCatalog = "ProgressionCatalog"}}',
        'local function require(name) assert(name == "ProgressionCatalog"); return catalog end',
        wrap('progression', 'src/ServerScriptService/ProgressionState.luau'),
        wrap('attendance', 'src/ServerScriptService/DailyAttendance.luau'),
        'script.Parent.ProgressionState, script.Parent.DailyAttendance = "ProgressionState", "DailyAttendance"',
        'local function require(name) return assert(({ProgressionState = progression, DailyAttendance = attendance})[name]) end',
        wrap('claims', 'src/ServerScriptService/ProgressionClaimDraft.luau'),
        wrap('index', 'src/ReplicatedStorage/Modules/ProgressionUnitIndex.luau'),
        wrap('registry', 'src/ReplicatedStorage/Modules/UnitLoadout.luau'),
        wrap('test', 'tests/Progression.spec.luau'),
        ...(finalOnly ? [] : ['test(progression, attendance, index, registry.units, claims)']),
        wrap('xpConfig', 'src/ServerScriptService/PlayerXPConfig.luau'),
        'local script = {Parent = {PlayerXPConfig = "PlayerXPConfig"}}',
        'local function require(name) assert(name == "PlayerXPConfig"); return xpConfig end',
        wrap('xp', 'src/ServerScriptService/PlayerXP.luau'),
        wrap('history', 'src/ServerScriptService/PlayerMatchHistory.luau'),
        wrap('stats', 'src/ServerScriptService/PlayerStatistics.luau'),
        wrap('tutorial', 'src/ReplicatedStorage/Modules/PlayerTutorial.luau'),
        'local script = {Parent = {ProgressionState = "Quest", PlayerXP = "XP", PlayerStatistics = "Stats", PlayerMatchHistory = "History", ProgressionClaimDraft = "Claims"}}',
        'local function require(name) return assert(({Quest = progression, XP = xp, Stats = stats, History = history, Claims = claims})[name]) end',
        wrap('adapter', 'src/ServerScriptService/ProgressionAdapter.luau'),
        wrap('testPhase2', 'tests/ProgressionPhase2.spec.luau'),
        ...(finalOnly ? [] : ['testPhase2(xp, history, stats, tutorial, registry.units, adapter)']),
        'local game = {GetService = function(_, service) assert(service == "RunService"); return {IsStudio = function() return true end} end}',
        wrap('events', 'src/ServerScriptService/ProgressionEvents.luau'),
        wrap('finalQA', 'tests/FinalBackendQA.spec.luau'),
        'finalQA(adapter, progression, attendance, events, registry.units)',
    ].join('\n');
    await state.loadstring(chunk, 'Progression.spec', true)();
    console.log(finalOnly ? 'PASS: final backend fixtures' : 'PASS: progression and final backend fixtures');
} finally {
    state.destroy();
}
