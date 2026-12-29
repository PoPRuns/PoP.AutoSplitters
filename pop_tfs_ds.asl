state("DeSmuME_0.9.9_x64") { }

startup
{
    const int MainMenu = 0;
    const int Hub = 1;
    const int Shop = 2;
    const int Level = 3; // Level and onwards are gameplay
    const int Boss = 4;
    const int FinalBoss = 5;

#region GAME MEMORY

    // =================================================================================================================
    // ================================================== GAME MEMORY ==================================================
    // =================================================================================================================

    uint FrameCount = 0, PrevFrameCount = 0;       // Emulator frame counter
    uint MapPathStrPtr = 0, PrevMapPathStrPtr = 0; // Path of the current map (NDS 0x02149970), as an emulated NDS address
    byte MapLoaded = 0, PrevMapLoaded = 0;         // Display enabled (NDS 0x02142964): 0 while loading a map, 1 once it is running
    byte Cutscene = 0, PrevCutscene = 0;           // Cutscene state (NDS 0x0214969C): 2 while a cutscene is playing
    ulong Progress = 0, PrevProgress = 0;          // Level completion record (NDS 0x021496C6): 16 bits for each of the 4 zones

    IntPtr MainRam = IntPtr.Zero;
    DeepPointer FrameCountPtr = null;
    DeepPointer MapPathStrPtrPtr = null;
    DeepPointer MapLoadedPtr = null;
    DeepPointer CutscenePtr = null;
    DeepPointer ProgressPtr = null;

    Action CreatePointers = () =>
    {
        IntPtr moduleBase = game.MainModule.BaseAddress;
        DeepPointer.DerefType derefType = game.Is64Bit() ? DeepPointer.DerefType.Bit64 : DeepPointer.DerefType.Bit32;

        MainRam          = moduleBase + 0x51DC4B0;
        FrameCountPtr    = new DeepPointer(moduleBase + 0x51D04A8, derefType);
        MapPathStrPtrPtr = new DeepPointer(moduleBase + 0x5325E20, derefType);
        MapLoadedPtr     = new DeepPointer(moduleBase + 0x531EE14, derefType);
        CutscenePtr      = new DeepPointer(moduleBase + 0x5325B4C, derefType);
        ProgressPtr      = new DeepPointer(moduleBase + 0x5325B76, derefType);
    };

    Action UpdateMemory = () =>
    {
        PrevFrameCount    = FrameCount;
        PrevMapPathStrPtr = MapPathStrPtr;
        PrevMapLoaded     = MapLoaded;
        PrevCutscene      = Cutscene;
        PrevProgress      = Progress;

        FrameCountPtr   .Deref(game, out FrameCount);
        MapPathStrPtrPtr.Deref(game, out MapPathStrPtr);
        MapLoadedPtr    .Deref(game, out MapLoaded);
        CutscenePtr     .Deref(game, out Cutscene);
        ProgressPtr     .Deref(game, out Progress);
    };

    Func<int> ReadMap = () =>
    {
        IntPtr pathObject = MainRam + (int)(MapPathStrPtr & 0x3FFFFF);
        int length = game.ReadValue<int>(pathObject + 0x4);
        if (length <= 0 || length > 64) return MainMenu;

        string path = game.ReadString(pathObject + 0x10, ReadStringType.ASCII, length) ?? "";
        if (!path.StartsWith("./3d/level/")) return MainMenu;

        int lastSlashIndex = path.LastIndexOf('/');
        string map = path.Substring(lastSlashIndex + 1);
        // start_map: main menu, marchand: shop, map_zX_mm: hub of zone X
        // Levels: map_zX_YY, map_zX_boss, map_zX_dsi, map_chariot_zX_...

        if (map == "start_map") return MainMenu;
        if (map == "marchand") return Shop;
        if (map.EndsWith("_mm")) return Hub;
        if (map == "map_z4_boss") return FinalBoss;
        if (map.EndsWith("_boss")) return Boss;
        return Level;
    };
#endregion

#region TIMING METHOD

    // ===================================================================================================================
    // ================================================== TIMING METHOD ==================================================
    // ===================================================================================================================

    if (timer.CurrentTimingMethod != TimingMethod.GameTime)
    {
        DialogResult mbox = MessageBox.Show(timer.Form,
        "This game uses an in-game timer as the primary timing method.\nWould you like to switch to Game Time?",
        "LiveSplit | Prince of Persia: The Forgotten Sands (DS)",
        MessageBoxButtons.YesNo);

        if (mbox == DialogResult.Yes)
        {
            timer.CurrentTimingMethod = TimingMethod.GameTime;
        }
    }
#endregion

#region CONSTANTS

    // ===============================================================================================================
    // ================================================== CONSTANTS ==================================================
    // ===============================================================================================================

    refreshRate = 120;

    const double PlatformFrameRate = 59.82609828808082;
    const double FrameMs = 1000 / PlatformFrameRate;

    const ulong ProgressMask = 0x87FF87FF87FF87FFUL;
#endregion

#region STATE

    // ===========================================================================================================
    // ================================================== STATE ==================================================
    // ===========================================================================================================

    long framesPassed = 0;
    int currentMap = MainMenu;
    ulong progressOnEntry = 0;
    bool finishedLevel = false;
#endregion

#region RUNTIME ACTIONS

    // =====================================================================================================================
    // ================================================== RUNTIME ACTIONS ==================================================
    // =====================================================================================================================

#region init

    // ================================================== init ==================================================

    Action<Process> Init = newGame =>
    {
        game = newGame;
        finishedLevel = false;

        CreatePointers();
        UpdateMemory();

        currentMap = ReadMap();
        progressOnEntry = Progress & ProgressMask;
    };
    vars.Init = Init;
#endregion

#region update

    // ================================================== update ==================================================

    Func<bool> Update = () =>
    {
        UpdateMemory();

        finishedLevel = false;

        if (FrameCount <= 300)
        {
            currentMap = MainMenu;
        }
        else if (PrevMapLoaded == 1 && MapLoaded == 0)
        {
            ulong progress = Progress & ProgressMask;
            finishedLevel = (currentMap == Level || currentMap == FinalBoss) && progress != progressOnEntry;
            progressOnEntry = progress;
            currentMap = ReadMap();
        }
        else if (currentMap == Boss && PrevMapLoaded == 1 && PrevCutscene != 2 && Cutscene == 2)
        {
            finishedLevel = true;
        }

        return true;
    };
    vars.Update = Update;
#endregion

#region onStart

    // ================================================== onStart ==================================================

    Action OnStart = () => framesPassed = 0;
    vars.OnStart = OnStart;
#endregion

#region start

    // ================================================== start ==================================================

    Func<bool> Start = () => currentMap >= Level && PrevMapLoaded == 0 && MapLoaded == 1;
    vars.Start = Start;
#endregion

#region gameTime

    // ================================================== gameTime ==================================================

    Func<TimeSpan> GameTime = () =>
    {
        if (FrameCount > PrevFrameCount)
        {
            framesPassed += FrameCount - PrevFrameCount;
        }
        return TimeSpan.FromMilliseconds(framesPassed * FrameMs);
    };
    vars.GameTime = GameTime;
#endregion

#region split

    // ================================================== split ==================================================

    Func<bool> Split = () => finishedLevel;
    vars.Split = Split;
#endregion
#endregion

    // Force garbage collection now so that it doesn't cause a lag spike after the run starts
    GC.Collect();

    print("pop_tfs_ds.asl " + DateTime.Now.ToString());
}

init
{
    vars.Init(game);
}

update
{
    return vars.Update();
}

start
{
    return vars.Start();
}

onStart
{
    vars.OnStart();
}

isLoading
{
    return true;
}

gameTime
{
    return vars.GameTime();
}

split
{
    return vars.Split();
}
