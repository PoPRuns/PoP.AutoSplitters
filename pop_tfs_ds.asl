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

    uint FrameCount = 0,   PrevFrameCount = 0;    bool FrameCountExists = false,    PrevFrameCountExists = false;
    byte MapLoaded = 0,    PrevMapLoaded = 0;     bool MapLoadedExists = false,     PrevMapLoadedExists = false; // 0 while loading, 1 otherwise
    byte Cutscene = 0,     PrevCutscene = 0;      bool CutsceneExists = false,      PrevCutsceneExists = false; // 2 in cutscene, 0 otherwise
    ulong Progress = 0,    PrevProgress = 0;      bool ProgressExists = false,      PrevProgressExists = false; // 16 bits for each of the 4 zones
    long MapPtr = 0,       PrevMapPtr = 0;        bool MapPtrExists = false,        PrevMapPtrExists = false;
    int MapSlugLength = 0, PrevMapSlugLength = 0; bool MapSlugLengthExists = false, PrevMapSlugLengthExists = false; // only updates on MapPtr change
    string MapSlug = null, PrevMapSlug = null;    bool MapSlugExists = false,       PrevMapSlugExists = false; // only updates on MapPtr change

    long BasePtr = 0;
    bool Is64Bit = false;

    // we use long[] instead of DeepPointer because DeepPointer does not support 64-bit offsets which we need to dereference NDS pointers
    long[] FrameCountDptr = null;
    long[] MapLoadedDptr = null;
    long[] CutsceneDptr = null;
    long[] ProgressDptr = null;
    long[] MapPtrDptr = null;
    long[] MapSlugLengthDptr = null;
    long[] MapSlugDptr = null;

    Action CreatePointers = () =>
    {
        BasePtr = game.MainModule.BaseAddress.ToInt64();
        Is64Bit = game.Is64Bit();

        const ulong MainRam =  0x051DC4B0;
        const ulong NdsDelta = 0x02000000;
        const int NdsOffset = (int)(MainRam - NdsDelta); // 0x031DC4B0

        FrameCountDptr    = new long[] { 0x51D04A8 };
        MapLoadedDptr     = new long[] { 0x531EE14 };                             // NDS 0x02142964
        CutsceneDptr      = new long[] { 0x5325B4C };                             // NDS 0x0214969C
        ProgressDptr      = new long[] { 0x5325B76 };                             // NDS 0x021496C6
        MapPtrDptr        = new long[] { 0x5325E20 };                             // NDS 0x02149970
        MapSlugLengthDptr = new long[] { 0x5325E20, BasePtr + NdsOffset + 0x4 };  // NDS 0x02149970
        MapSlugDptr       = new long[] { 0x5325E20, BasePtr + NdsOffset + 0x10 }; // NDS 0x02149970
    };

    Func<long[], IntPtr?> Deref = dptr =>
    {
        IntPtr ptr = new IntPtr(BasePtr);
        for (int i = 0; i < dptr.Length - 1; i++)
            if (!game.ReadPointer(new IntPtr(ptr.ToInt64() + dptr[i]), Is64Bit, out ptr) || ptr == IntPtr.Zero)
                return null;
        return new IntPtr(ptr.ToInt64() + dptr[dptr.Length - 1]);
    };

    Action UpdateMemory = () =>
    {
        PrevFrameCount    = FrameCount;    PrevFrameCountExists    = FrameCountExists;
        PrevMapLoaded     = MapLoaded;     PrevMapLoadedExists     = MapLoadedExists;
        PrevCutscene      = Cutscene;      PrevCutsceneExists      = CutsceneExists;
        PrevProgress      = Progress;      PrevProgressExists      = ProgressExists;
        PrevMapPtr        = MapPtr;        PrevMapPtrExists        = MapPtrExists;
        PrevMapSlugLength = MapSlugLength; PrevMapSlugLengthExists = MapSlugLengthExists;
        PrevMapSlug       = MapSlug;       PrevMapSlugExists       = MapSlugExists;

        IntPtr? ptr;
        FrameCountExists    = (ptr = Deref(FrameCountDptr))    != null && game.ReadValue(ptr.Value, out FrameCount);
        MapLoadedExists     = (ptr = Deref(MapLoadedDptr))     != null && game.ReadValue(ptr.Value, out MapLoaded);
        CutsceneExists      = (ptr = Deref(CutsceneDptr))      != null && game.ReadValue(ptr.Value, out Cutscene);
        ProgressExists      = (ptr = Deref(ProgressDptr))      != null && game.ReadValue(ptr.Value, out Progress);
        MapPtrExists        = (ptr = Deref(MapPtrDptr))        != null && game.ReadValue(ptr.Value, out MapPtr);
        if (MapPtr != PrevMapPtr)
        {
        MapSlugLengthExists = (ptr = Deref(MapSlugLengthDptr)) != null && game.ReadValue(ptr.Value, out MapSlugLength);
        MapSlugExists       = (ptr = Deref(MapSlugDptr))       != null && game.ReadString(ptr.Value, ReadStringType.ASCII, MapSlugLength, out MapSlug);
        print("Map entered: " + MapSlug);
        }
    };

    Func<int> ReadMap = () =>
    {
        int lastSlashIndex = MapSlug.LastIndexOf('/');
        if (lastSlashIndex < 0) return MainMenu;
        string map = MapSlug.Substring(lastSlashIndex + 1);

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
