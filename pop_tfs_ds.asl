state("DeSmuME_0.9.9_x64") { }

startup
{
    const int UnknownMap = 0;
    const int MainMenu = 1;
    const int Hub = 2;
    const int Shop = 3;
    const int Level = 4; // Level and onwards are gameplay
    const int Boss = 5;
    const int FinalBoss = 6;

    Func<int, string> GetMapString = map =>
    {
        switch (map)
        {
        case MainMenu:  return "MainMenu";
        case Hub:       return "Hub";
        case Shop:      return "Shop";
        case Level:     return "Level";
        case Boss:      return "Boss";
        case FinalBoss: return "FinalBoss";
        default:        return "UnknownMap";
        }
    };

#region GAME MEMORY

    // =================================================================================================================
    // ================================================== GAME MEMORY ==================================================
    // =================================================================================================================

#region state variables

    // ================================================== state variables ==================================================

    // for each state, if the corresponding "Exists" variable is false, then it will either have a default value or the last valid value
    uint FrameCount = 0,   PrevFrameCount = 0;    bool FrameCountExists = false,    PrevFrameCountExists = false;
    byte NotLoading = 0,   PrevNotLoading = 0;    bool NotLoadingExists = false,    PrevNotLoadingExists = false; // 0 while loading, 1 otherwise
    byte Cutscene = 0,     PrevCutscene = 0;      bool CutsceneExists = false,      PrevCutsceneExists = false; // 2 in cutscene, 0 otherwise
    ulong Progress = 0,    PrevProgress = 0;      bool ProgressExists = false,      PrevProgressExists = false; // 16 bits for each of the 4 zones
    long MapPtr = 0,       PrevMapPtr = 0;        bool MapPtrExists = false,        PrevMapPtrExists = false;
    int MapSlugLength = 0, PrevMapSlugLength = 0; bool MapSlugLengthExists = false, PrevMapSlugLengthExists = false; // we only update this on MapPtr change
    string MapSlug = null, PrevMapSlug = null;    bool MapSlugExists = false,       PrevMapSlugExists = false; // we only update this on MapPtr change
#endregion

#region functions

    // ================================================== functions ==================================================

    long BasePtr = 0;
    bool Is64Bit = false;

    // we use long[] instead of DeepPointer because DeepPointer does not support 64-bit offsets which we need to dereference NDS pointers
    long[] FrameCountDptr = null;
    long[] NotLoadingDptr = null;
    long[] CutsceneDptr = null;
    long[] ProgressDptr = null;
    long[] MapPtrDptr = null;
    long[] MapSlugLengthDptr = null;
    long[] MapSlugDptr = null;

    Action CreatePointers = () =>
    {
        BasePtr = game.MainModule.BaseAddress.ToInt64();
        Is64Bit = game.Is64Bit();

        const long MainRam =  0x051DC4B0;
        const long NdsDelta = 0x02000000;
        const long NdsOffset = (long)(MainRam - NdsDelta); // 0x031DC4B0

        FrameCountDptr    = new long[] { 0x51D04A8 };
        NotLoadingDptr    = new long[] { 0x531EE14 };                             // NDS 0x02142964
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
        PrevNotLoading    = NotLoading;    PrevNotLoadingExists    = NotLoadingExists;
        PrevCutscene      = Cutscene;      PrevCutsceneExists      = CutsceneExists;
        PrevProgress      = Progress;      PrevProgressExists      = ProgressExists;
        PrevMapPtr        = MapPtr;        PrevMapPtrExists        = MapPtrExists;
        PrevMapSlugLength = MapSlugLength; PrevMapSlugLengthExists = MapSlugLengthExists;
        PrevMapSlug       = MapSlug;       PrevMapSlugExists       = MapSlugExists;

        IntPtr? ptr;
        FrameCountExists    = (ptr = Deref(FrameCountDptr))    != null && game.ReadValue(ptr.Value, out FrameCount);
        NotLoadingExists    = (ptr = Deref(NotLoadingDptr))    != null && game.ReadValue(ptr.Value, out NotLoading);
        CutsceneExists      = (ptr = Deref(CutsceneDptr))      != null && game.ReadValue(ptr.Value, out Cutscene);
        ProgressExists      = (ptr = Deref(ProgressDptr))      != null && game.ReadValue(ptr.Value, out Progress);
        MapPtrExists        = (ptr = Deref(MapPtrDptr))        != null && game.ReadValue(ptr.Value, out MapPtr);
        if (MapPtr != PrevMapPtr)
        {
        MapSlugLengthExists = (ptr = Deref(MapSlugLengthDptr)) != null && game.ReadValue(ptr.Value, out MapSlugLength);
        MapSlugExists       = (ptr = Deref(MapSlugDptr))       != null && game.ReadString(ptr.Value, ReadStringType.ASCII, MapSlugLength, out MapSlug);
        }
    };
#endregion
#endregion

#region STARTUP SCRIPT

    // ====================================================================================================================
    // ================================================== STARTUP SCRIPT ==================================================
    // ====================================================================================================================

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

    refreshRate = 120;

    long FramesPassed = 0;
    int CurrentMap = UnknownMap;
    ulong ProgressOnEntry = 0;
    bool FinishedLevel = false;

    const ulong ProgressMask = 0x87FF87FF87FF87FFUL;

    Action UpdateMap = () =>
    {
        if (MapSlug == null)
        {
            CurrentMap = UnknownMap;
            goto Debug;
        }
        int lastSlashIndex = MapSlug.LastIndexOf('/');
        if (lastSlashIndex < 0)
        {
            CurrentMap = UnknownMap;
            goto Debug;
        }
        string map = MapSlug.Substring(lastSlashIndex + 1);

        // start_map: main menu, marchand: shop, map_zX_mm: hub of zone X
        // Levels: map_zX_YY, map_zX_boss, map_zX_dsi, map_chariot_zX_...
        if (map == "start_map")         CurrentMap = MainMenu;
        else if (map == "marchand")     CurrentMap = Shop;
        else if (map.EndsWith("_mm"))   CurrentMap = Hub;
        else if (map == "map_z4_boss")  CurrentMap = FinalBoss;
        else if (map.EndsWith("_boss")) CurrentMap = Boss;
        else                            CurrentMap = Level;
    Debug:
        print("Map entered: " + GetMapString(CurrentMap) + " (" + MapSlug + ")");
    };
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
        CreatePointers();
    };
    vars.Init = Init;
#endregion

#region update

    // ================================================== update ==================================================

    Func<bool> Update = () =>
    {
        UpdateMemory();
        FinishedLevel = false;
        ulong progress = Progress & ProgressMask;
        if (PrevMapPtr != MapPtr)
        {
            FinishedLevel = CurrentMap == Level && progress != ProgressOnEntry;
            ProgressOnEntry = progress;
            UpdateMap();
        }
        else
            FinishedLevel =
                (CurrentMap == Boss && PrevNotLoading == 1 && PrevCutscene != 2 && Cutscene == 2) ||
                (CurrentMap == FinalBoss && PrevNotLoading == 1 && NotLoading == 0 && progress != ProgressOnEntry);

        return true;
    };
    vars.Update = Update;
#endregion

#region onStart

    // ================================================== onStart ==================================================

    Action OnStart = () => FramesPassed = 0;
    vars.OnStart = OnStart;
#endregion

#region start

    // ================================================== start ==================================================

    Func<bool> Start = () => CurrentMap >= Level && PrevNotLoading == 0 && NotLoading == 1;
    vars.Start = Start;
#endregion

#region gameTime

    // ================================================== gameTime ==================================================

    Func<TimeSpan> GameTime = () =>
    {
        const double PlatformFrameRate = 59.82609828808082;
        const double FrameMs = 1000 / PlatformFrameRate;

        if (FrameCount > PrevFrameCount)
            FramesPassed += FrameCount - PrevFrameCount;
        return TimeSpan.FromMilliseconds(FramesPassed * FrameMs);
    };
    vars.GameTime = GameTime;
#endregion

#region split

    // ================================================== split ==================================================

    Func<bool> Split = () => FinishedLevel;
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
