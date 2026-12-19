state("POP") { }
state("POP2") { }
state("POP3") { }

// Data structures:
// record class Setting: bool Default, string Slug, List<string> EventSlugs, string Description, string? ToolTip, string? ParentSlug
// record class Event:   int EventType, string Slug, List<string> SettingSlugs, int[]? HashCodes, Func<bool> Condition, Action<bool> PostAction

// Data structures as tuples:
// Setting: Tuple<bool, string, List<string>, string, string, string>
// Event:   Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>

// any temporary object that is not needed after startup should be marked with a "GC" comment and set to null before startup finishes
startup
{
    const int NoGame = 0;
    const int SoT = 1;
    const int WW = 2;
    const int T2T = 3;
    const int GameCount = 4;

#region GAME MEMORY

    // =================================================================================================================
    // ================================================== GAME MEMORY ==================================================
    // =================================================================================================================

#region Trilogy

    // ================================================== Trilogy ==================================================

    float PosX = 0f,         PrevPosX = 0f;           bool PosXExists = false,            PrevPosXExists = false;
    float PosY = 0f,         PrevPosY = 0f;           bool PosYExists = false,            PrevPosYExists = false;
    float PosZ = 0f,         PrevPosZ = 0f;           bool PosZExists = false,            PrevPosZExists = false;

    float XCam = 0f,         PrevXCam = 0f;           bool XCamExists = false,            PrevXCamExists = false;
    float YCam = 0f,         PrevYCam = 0f;           bool YCamExists = false,            PrevYCamExists = false;
#endregion

#region SoT

    // ================================================== SoT ==================================================

    // Some memory value that reliably changes when 'New Game' is pressed.
    int StartValue = 0,      PrevStartValue = 0;      bool StartValueExists = false,      PrevStartValueExists = false;

    // The Vizier's health where 0 is unharmed and 4 is dead.
    int VizierHealth = 0,    PrevVizierHealth = 0;    bool VizierHealthExists = false,    PrevVizierHealthExists = false;

    // Sand Capacity
    int MaxSands = 0,        PrevMaxSands = 0;        bool MaxSandsExists = false,        PrevMaxSandsExists = false;
    int SandPieces = 0,      PrevSandPieces = 0;      bool SandPiecesExists = false,      PrevSandPiecesExists = false;

    // 1 when rewinding, 0 otherwise
    byte Rewind = 0,         PrevRewind = 0;          bool RewindExists = false,          PrevRewindExists = false;
#endregion

#region WW

    // ================================================== WW ==================================================

    // This variable is 0 during gameplay, 1 in cutscenes, 2 when a cutscene ends
    int Cutscene = 0,        PrevCutscene = 0;        bool CutsceneExists = false,        PrevCutsceneExists = false;

    // Story counter/gate/value
    int StoryValue = 0,      PrevStoryValue = 0;      bool StoryValueExists = false,      PrevStoryValueExists = false;

    // A value that changes reliably depending on which weapon you pick up
    int SecondaryWeapon = 0, PrevSecondaryWeapon = 0; bool SecondaryWeaponExists = false, PrevSecondaryWeaponExists = false;

    // The address used for most bosses' health
    int BossHealth = 0,      PrevBossHealth = 0;      bool BossHealthExists = false,      PrevBossHealthExists = false;

    // Currently loaded area id (changes with every load trigger)
    int MapId = 0,           PrevMapId = 0;           bool MapIdExists = false,           PrevMapIdExists = false;

    // State of the prince (11 is drinking)
    int PrinceState = 0,     PrevPrinceState = 0;     bool PrinceStateExists = false,     PrevPrinceStateExists = false;

    // Gallery trackers
    ulong ChestBits = 0,     PrevChestBits = 0;       bool ChestBitsExists = false,       PrevChestBitsExists = false;
    ulong WeaponBits = 0,    PrevWeaponBits = 0;      bool WeaponBitsExists = false,      PrevWeaponBitsExists = false;

    // Unscaled ticks, but goes back with rewind
    ulong PhysicsTicks = 0,  PrevPhysicsTicks = 0;    bool PhysicsTicksExists = false,    PrevPhysicsTicksExists = false;

    // Slows down during slomo, but runs perfectly while rewinding
    ulong ScaledTicks = 0,   PrevScaledTicks = 0;     bool ScaledTicksExists = false,     PrevScaledTicksExists = false;

    // Multiplier used by the game to convert ticks to seconds
    float TickMul = 0f,      PrevTickMul = 0f;        bool TickMulExists = false,         PrevTickMulExists = false;
#endregion

#region T2T

    // ================================================== T2T ==================================================
    
    int PrinceAction = 0,    PrevPrinceAction = 0;    bool PrinceActionExists = false,    PrevPrinceActionExists = false;
    int SaveLoad = 0,        PrevSaveLoad = 0;        bool SaveLoadExists = false,        PrevSaveLoadExists = false;
#endregion

#region functions

    // ================================================== functions ==================================================

    DeepPointer PosXPtr = null;
    DeepPointer PosYPtr = null;
    DeepPointer PosZPtr = null;
    DeepPointer XCamPtr = null;
    DeepPointer YCamPtr = null;

    DeepPointer StartValuePtr = null;
    DeepPointer VizierHealthPtr = null;
    DeepPointer MaxSandsPtr = null;
    DeepPointer SandPiecesPtr = null;
    DeepPointer RewindPtr = null;
    DeepPointer CutscenePtr = null;
    DeepPointer StoryValuePtr = null;
    DeepPointer SecondaryWeaponPtr = null;
    DeepPointer BossHealthPtr = null;
    DeepPointer MapIdPtr = null;
    DeepPointer PrinceStatePtr = null;
    DeepPointer ChestBitsPtr = null;
    DeepPointer WeaponBitsPtr = null;
    DeepPointer PhysicsTicksPtr = null;
    DeepPointer ScaledTicksPtr = null;
    DeepPointer TickMulPtr = null;
    DeepPointer PrinceActionPtr = null;
    DeepPointer SaveLoadPtr = null;

    Action[] CreatePointers_ = new Action[GameCount];

    CreatePointers_[SoT] = () =>
    {
        IntPtr moduleBase = game.MainModule.BaseAddress;
        DeepPointer.DerefType derefType = game.Is64Bit() ? DeepPointer.DerefType.Bit64 : DeepPointer.DerefType.Bit32;

        StartValuePtr   = new DeepPointer(moduleBase + 0x6BC980, derefType);
        PosXPtr         = new DeepPointer(moduleBase + 0x699474, derefType, 0xC, 0x30);
        PosYPtr         = new DeepPointer(moduleBase + 0x699474, derefType, 0xC, 0x34);
        PosZPtr         = new DeepPointer(moduleBase + 0x699474, derefType, 0xC, 0x38);
        XCamPtr         = new DeepPointer(moduleBase + 0x6DA1B0, derefType, 0xC, 0x30);
        VizierHealthPtr = new DeepPointer(moduleBase + 0x40E518, derefType, 0x6C, 0x18, 0x4, 0x44, 0x0);
        MaxSandsPtr     = new DeepPointer(moduleBase + 0x6DB8F4, derefType, 0x0);
        SandPiecesPtr   = new DeepPointer(moduleBase + 0x6DB89C, derefType, 0x0);
        RewindPtr       = new DeepPointer(moduleBase + 0x6DC46C, derefType, 0x138);
    };

    CreatePointers_[WW] = () =>
    {
        IntPtr moduleBase = game.MainModule.BaseAddress;
        DeepPointer.DerefType derefType = game.Is64Bit() ? DeepPointer.DerefType.Bit64 : DeepPointer.DerefType.Bit32;

        CutscenePtr        = new DeepPointer(moduleBase + 0x9665D0, derefType, 0x18, 0x4, 0x48, 0xE0);
        StoryValuePtr      = new DeepPointer(moduleBase + 0x523578, derefType);
        SecondaryWeaponPtr = new DeepPointer(moduleBase + 0x53F8F0, derefType, 0x4, 0x164, 0xC, 0x364);
        BossHealthPtr      = new DeepPointer(moduleBase + 0x90C418, derefType, 0x18, 0x4, 0x48, 0x198);
        PosXPtr            = new DeepPointer(moduleBase + 0x90C414, derefType, 0x18, 0x0, 0x4, 0x20, 0x30);
        PosYPtr            = new DeepPointer(moduleBase + 0x90C414, derefType, 0x18, 0x0, 0x4, 0x20, 0x34);
        PosZPtr            = new DeepPointer(moduleBase + 0x90C414, derefType, 0x18, 0x0, 0x4, 0x20, 0x38);
        MapIdPtr           = new DeepPointer(moduleBase + 0x523594, derefType);
        PrinceStatePtr     = new DeepPointer(moduleBase + 0x90C414, derefType, 0x18, 0x4, 0x48, 0x3F8);
        ChestBitsPtr       = new DeepPointer(moduleBase + 0x8D2EA8, derefType);
        WeaponBitsPtr      = new DeepPointer(moduleBase + 0x8D2EB0, derefType);
        PhysicsTicksPtr    = new DeepPointer(moduleBase + 0x5409A0, derefType);
        ScaledTicksPtr     = new DeepPointer(moduleBase + 0x540990, derefType);
        TickMulPtr         = new DeepPointer(moduleBase + 0x4BDF1C, derefType);
    };

    CreatePointers_[T2T] = () =>
    {
        IntPtr moduleBase = game.MainModule.BaseAddress;
        DeepPointer.DerefType derefType = game.Is64Bit() ? DeepPointer.DerefType.Bit64 : DeepPointer.DerefType.Bit32;

        PosXPtr         = new DeepPointer(moduleBase + 0xA2A498, derefType, 0xC, 0x30);
        PosYPtr         = new DeepPointer(moduleBase + 0xA2A498, derefType, 0xC, 0x34);
        PosZPtr         = new DeepPointer(moduleBase + 0xA2A498, derefType, 0xC, 0x38);
        XCamPtr         = new DeepPointer(moduleBase + 0x928548, derefType);
        YCamPtr         = new DeepPointer(moduleBase + 0x928554, derefType);
        PrinceActionPtr = new DeepPointer(moduleBase + 0x5EBD78, derefType, 0x30, 0x18, 0x4, 0x48, 0x7F0);
        SaveLoadPtr     = new DeepPointer(moduleBase + 0x603880, derefType);
    };

    CreatePointers_[NoGame] = () => { };

    Action CreatePointers = CreatePointers_[NoGame];

    Action[] UpdateMemory_ = new Action[GameCount];

    UpdateMemory_[SoT] = () =>
    {
        PrevStartValue   = StartValue;   PrevStartValueExists   = StartValueExists;
        PrevPosX         = PosX;         PrevPosXExists         = PosXExists;
        PrevPosY         = PosY;         PrevPosYExists         = PosYExists;
        PrevPosZ         = PosZ;         PrevPosZExists         = PosZExists;
        PrevXCam         = XCam;         PrevXCamExists         = XCamExists;
        PrevVizierHealth = VizierHealth; PrevVizierHealthExists = VizierHealthExists;
        PrevMaxSands     = MaxSands;     PrevMaxSandsExists     = MaxSandsExists;
        PrevSandPieces   = SandPieces;   PrevSandPiecesExists   = SandPiecesExists;
        PrevRewind       = Rewind;       PrevRewindExists       = RewindExists;

        StartValueExists   = StartValuePtr  .Deref(game, out StartValue);
        PosXExists         = PosXPtr        .Deref(game, out PosX);
        PosYExists         = PosYPtr        .Deref(game, out PosY);
        PosZExists         = PosZPtr        .Deref(game, out PosZ);
        XCamExists         = XCamPtr        .Deref(game, out XCam);
        VizierHealthExists = VizierHealthPtr.Deref(game, out VizierHealth);
        MaxSandsExists     = MaxSandsPtr    .Deref(game, out MaxSands);
        SandPiecesExists   = SandPiecesPtr  .Deref(game, out SandPieces);
        RewindExists       = RewindPtr      .Deref(game, out Rewind);
    };

    UpdateMemory_[WW] = () =>
    {
        PrevCutscene        = Cutscene;        PrevCutsceneExists        = CutsceneExists;
        PrevStoryValue      = StoryValue;      PrevStoryValueExists      = StoryValueExists;
        PrevSecondaryWeapon = SecondaryWeapon; PrevSecondaryWeaponExists = SecondaryWeaponExists;
        PrevBossHealth      = BossHealth;      PrevBossHealthExists      = BossHealthExists;
        PrevPosX            = PosX;            PrevPosXExists            = PosXExists;
        PrevPosY            = PosY;            PrevPosYExists            = PosYExists;
        PrevPosZ            = PosZ;            PrevPosZExists            = PosZExists;
        PrevMapId           = MapId;           PrevMapIdExists           = MapIdExists;
        PrevPrinceState     = PrinceState;     PrevPrinceStateExists     = PrinceStateExists;
        PrevChestBits       = ChestBits;       PrevChestBitsExists       = ChestBitsExists;
        PrevWeaponBits      = WeaponBits;      PrevWeaponBitsExists      = WeaponBitsExists;
        PrevPhysicsTicks    = PhysicsTicks;    PrevPhysicsTicksExists    = PhysicsTicksExists;
        PrevScaledTicks     = ScaledTicks;     PrevScaledTicksExists     = ScaledTicksExists;
        PrevTickMul         = TickMul;         PrevTickMulExists         = TickMulExists;

        CutsceneExists        = CutscenePtr       .Deref(game, out Cutscene);
        StoryValueExists      = StoryValuePtr     .Deref(game, out StoryValue);
        SecondaryWeaponExists = SecondaryWeaponPtr.Deref(game, out SecondaryWeapon);
        BossHealthExists      = BossHealthPtr     .Deref(game, out BossHealth);
        PosXExists            = PosXPtr           .Deref(game, out PosX);
        PosYExists            = PosYPtr           .Deref(game, out PosY);
        PosZExists            = PosZPtr           .Deref(game, out PosZ);
        MapIdExists           = MapIdPtr          .Deref(game, out MapId);
        PrinceStateExists     = PrinceStatePtr    .Deref(game, out PrinceState);
        ChestBitsExists       = ChestBitsPtr      .Deref(game, out ChestBits);
        WeaponBitsExists      = WeaponBitsPtr     .Deref(game, out WeaponBits);
        PhysicsTicksExists    = PhysicsTicksPtr   .Deref(game, out PhysicsTicks);
        ScaledTicksExists     = ScaledTicksPtr    .Deref(game, out ScaledTicks);
        TickMulExists         = TickMulPtr        .Deref(game, out TickMul);
    };

    UpdateMemory_[T2T] = () =>
    {
        PrevPosX         = PosX;         PrevPosXExists         = PosXExists;
        PrevPosY         = PosY;         PrevPosYExists         = PosYExists;
        PrevPosZ         = PosZ;         PrevPosZExists         = PosZExists;
        PrevXCam         = XCam;         PrevXCamExists         = XCamExists;
        PrevYCam         = YCam;         PrevYCamExists         = YCamExists;
        PrevPrinceAction = PrinceAction; PrevPrinceActionExists = PrinceActionExists;
        PrevSaveLoad     = SaveLoad;     PrevSaveLoadExists     = SaveLoadExists;

        PosXExists         = PosXPtr        .Deref(game, out PosX);
        PosYExists         = PosYPtr        .Deref(game, out PosY);
        PosZExists         = PosZPtr        .Deref(game, out PosZ);
        XCamExists         = XCamPtr        .Deref(game, out XCam);
        YCamExists         = YCamPtr        .Deref(game, out YCam);
        PrinceActionExists = PrinceActionPtr.Deref(game, out PrinceAction);
        SaveLoadExists     = SaveLoadPtr    .Deref(game, out SaveLoad);
    };

    UpdateMemory_[NoGame] = () => { };

    Action UpdateMemory = UpdateMemory_[NoGame];
#endregion
#endregion

#region FUNCTION DEFINITIONS

    // ==========================================================================================================================
    // ================================================== FUNCTION DEFINITIONS ==================================================
    // ==========================================================================================================================

#region coordinate checks

    // ================================================== coordinate checks ==================================================

    // every position check is a box; these check the current and the previous position, and entering and leaving the box

    Func<float, float, float, float, float, float, bool> InXyzBoundsOld = (xMin, xMax, yMin, yMax, zMin, zMax)
    =>
        PrevPosX >= xMin && PrevPosX <= xMax &&
        PrevPosY >= yMin && PrevPosY <= yMax &&
        PrevPosZ >= zMin && PrevPosZ <= zMax;

    Func<float, float, float, float, float, float, bool> InXyzBoundsCurrent = (xMin, xMax, yMin, yMax, zMin, zMax)
    =>
        PosX >= xMin && PosX <= xMax &&
        PosY >= yMin && PosY <= yMax &&
        PosZ >= zMin && PosZ <= zMax;

    Func<float, float, float, float, float, float, bool> InXyzBoundsOldOnly = (xMin, xMax, yMin, yMax, zMin, zMax)
    =>
        PrevPosX >= xMin && PrevPosX <= xMax &&
        PrevPosY >= yMin && PrevPosY <= yMax &&
        PrevPosZ >= zMin && PrevPosZ <= zMax &&
        !(PosX >= xMin && PosX <= xMax &&
          PosY >= yMin && PosY <= yMax &&
          PosZ >= zMin && PosZ <= zMax);

    Func<float, float, float, float, float, float, bool> InXyzBoundsCurrentOnly = (xMin, xMax, yMin, yMax, zMin, zMax)
    =>
        !(PrevPosX >= xMin && PrevPosX <= xMax &&
          PrevPosY >= yMin && PrevPosY <= yMax &&
          PrevPosZ >= zMin && PrevPosZ <= zMax) &&
        PosX >= xMin && PosX <= xMax &&
        PosY >= yMin && PosY <= yMax &&
        PosZ >= zMin && PosZ <= zMax;

    // the six bounds (xMin, xMax, yMin, yMax, zMin, zMax) of the box described by the position attributes of the XML files.
    // Each axis takes a lower and upper bound (XMin, XMax), or a coordinate (X) that is exact unless Range (or XyRange / ZRange) surrounds it.
    // An axis with none of these is not checked: its bounds are infinite.
    Func<Dictionary<string, float>, float[]> GetPositionBox = attributes =>
    {
        var box = new List<float>();
        foreach (string axis in new string[] {"X", "Y", "Z"})
        {
            float range;
            float min = float.NegativeInfinity;
            float max = float.PositiveInfinity;
            if (!attributes.TryGetValue("Range", out range))
                attributes.TryGetValue(axis == "Z" ? "ZRange" : "XyRange", out range);
            if (attributes.ContainsKey(axis))
            {
                min = attributes[axis] - range;
                max = attributes[axis] + range;
            }
            if (attributes.ContainsKey(axis + "Min"))
                min = attributes[axis + "Min"];
            if (attributes.ContainsKey(axis + "Max"))
                max = attributes[axis + "Max"];
            box.Add(min);
            box.Add(max);
        }
        return box.ToArray();
    };
#endregion

#region runtime hash code computations

    // ================================================== runtime hash code computations ==================================================

    // general hashing

    const uint FnvPrime = 0x01000193;   // https://en.wikipedia.org/wiki/Fowler%E2%80%93Noll%E2%80%93Vo_hash_function#FNV_prime

    // xyz hashing

    // see the hashing section in DOCUMENTATION.md for guidance on what bucket size to choose for each game
    const float BucketSize = 20f; // <---------------------------------------------------------------------------------------------------- game-specific

    const uint XyzSeed = 17;
    Func<int> GetXyzHashCodeCurrent = () =>
    {
        uint hash = XyzSeed;
        hash = hash * FnvPrime + (uint)(int)Math.Floor(PosX / BucketSize);
        hash = hash * FnvPrime + (uint)(int)Math.Floor(PosY / BucketSize);
        hash = hash * FnvPrime + (uint)(int)Math.Floor(PosZ / BucketSize);
        return (int)hash;
    };
#endregion

#region one-time hash code computations

    // ================================================== one-time hash code computations ==================================================

    // general hashing

    // do not call at run time; rather make a separate runtime version of this method that uses a const seed and unrolls the loop and inlines individual hash code computations
    // e.g. see GetXyzHashCodeCurrent above; seed should be a different prime number for each implementation, (optimally of the form 2^n +/- 1, but it's not a big deal)
    Func<uint, int[], int> ScrambleHashCodes = (seed, hashCodes) =>
    {
        uint hash = seed;
        foreach (int hashCode in hashCodes)
            hash = hash * FnvPrime + (uint)hashCode;
        return (int)hash;
    };

    Func<uint, int[], int[]> HashHashes = (seed, weakHashes) => weakHashes.Select(weakHash => ScrambleHashCodes(seed, new int[] {weakHash})).ToArray();

    // xyz hashing

    Func<float, int> GetCoordHashCode = coord => (int)Math.Floor(coord / BucketSize);

    Func<float, float, float, float, float, float, int[]> HashXyzBounds = (xMin, xMax, yMin, yMax, zMin, zMax) =>
    {
        int minXBucket = GetCoordHashCode(xMin);
        int maxXBucket = GetCoordHashCode(xMax);
        int xBucketCount = maxXBucket - minXBucket + 1;
        int minYBucket = GetCoordHashCode(yMin);
        int maxYBucket = GetCoordHashCode(yMax);
        int yBucketCount = maxYBucket - minYBucket + 1;
        int minZBucket = GetCoordHashCode(zMin);
        int maxZBucket = GetCoordHashCode(zMax);
        int zBucketCount = maxZBucket - minZBucket + 1;
        int bucketCount = xBucketCount * yBucketCount * zBucketCount;
        int[] hashCodes = new int[bucketCount];
        int index = 0;
        for (int x = 0; x < xBucketCount; x++)
        {
            for (int y = 0; y < yBucketCount; y++)
            {
                for (int z = 0; z < zBucketCount; z++)
                {
                    int xHashCode = minXBucket + x;
                    int yHashCode = minYBucket + y;
                    int zHashCode = minZBucket + z;
                    int hashCode = ScrambleHashCodes(XyzSeed, new int[] {xHashCode, yHashCode, zHashCode});
                    hashCodes[index] = hashCode;
                    index++;
                }
            }
        }
        return hashCodes;
    };

    Func<float, float, float, float, int[]> HashXyzRange = (x, y, z, range) => HashXyzBounds(x - range, x + range, y - range, y + range, z - range, z + range);
    Func<float, float, float, float, float, int[]> HashXyZRange = (x, y, z, xyRange, zRange) => HashXyzBounds(x - xyRange, x + xyRange, y - xyRange, y + xyRange, z - zRange, z + zRange);
    Func<float, float, float, int[]> HashXyzExact = (x, y, z) => HashXyzBounds(x, x, y, y, z, z);
#endregion

#region startup functions and helper variables

    // ================================================== startup functions and helper variables ==================================================

    // we use the name mySettings to prevent conflict with the LiveSplit variable "settings"
    // Key: SettingSlug; Value: Setting
    var mySettings = new Dictionary<string, Tuple<bool, string, List<string>, string, string, string>>(); // GC
    Action<bool, string, List<string>, string, string, string> AddSetting = (@default, slug, eventSlugs, description, toolTip, parentSlug) =>
    {
        if (mySettings.ContainsKey(slug))
            throw new Exception("Internal exception (ASL): setting " + slug + " has already been added.");
        mySettings.Add(slug, Tuple.Create(@default, slug, eventSlugs, description, toolTip, parentSlug));
        settings.Add(slug, @default, description, parentSlug);
        settings.SetToolTip(slug, toolTip);
    };

    const int StartEvent = 0;
    const int ResetEvent = 1;
    const int SplitEvent = 2;
    const int MiscEvent = 3;

    // Key: EventSlug; Value: Event
    var eventMaps = new Dictionary<string, Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>[GameCount]; // GC
    for (int i = 0; i < GameCount; i++)
        eventMaps[i] = new Dictionary<string, Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>();
    var events = new Dictionary<string, Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>(); // GC
    Action<bool> emptyPostAction = _ => { };
    Action<int, string, List<string>, int[], Func<bool>, Action<bool>, int> AddEventBase = // <------------------------------------------------- functions below are game-specific
        (eventType, slug, settingSlugs, hashCodes, condition, postAction, gameType) =>
    {
        if (events.ContainsKey(slug))
            throw new Exception("Internal exception (ASL): event " + slug + " has already been added.");
        Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>> myEvent =
            Tuple.Create(eventType, slug, settingSlugs, hashCodes, condition, postAction);
        events.Add(slug, myEvent);
        eventMaps[gameType].Add(slug, myEvent);
    };

    Action<int, string, List<string>, int[], Func<bool>, Action<bool>> AddEventSoT =
        (eventType, slug, settingSlugs, hashCodes, condition, postAction)
        => AddEventBase(eventType, slug, settingSlugs, hashCodes, condition, postAction, SoT);

    Action<int, string, List<string>, int[], Func<bool>, Action<bool>> AddEventWW =
        (eventType, slug, settingSlugs, hashCodes, condition, postAction)
        => AddEventBase(eventType, slug, settingSlugs, hashCodes, condition, postAction, WW);

    Action<int, string, List<string>, int[], Func<bool>, Action<bool>> AddEventT2T =
        (eventType, slug, settingSlugs, hashCodes, condition, postAction)
        => AddEventBase(eventType, slug, settingSlugs, hashCodes, condition, postAction, T2T);

    Func<int, string> GetEventString = eventType =>
    {
        switch (eventType)
        {
        case StartEvent: return "StartEvent";
        case ResetEvent: return "ResetEvent";
        case SplitEvent: return "SplitEvent";
        case MiscEvent:  return "MiscEvent";
        default:         return "UnknownEvent";
        }
    };

    Func<int, string> GetGameTypeString = gameType =>
    {
        switch (gameType)
        {
        case NoGame: return "NoGame";
        case SoT:    return "SoT";
        case WW:     return "WW";
        case T2T:    return "T2T";
        default:     return "UnknownGame";
        }
    };
#endregion

#region runtime functions and helper variables

    // ================================================== runtime functions and helper variables ==================================================

    // Key: Hash; Value: EventList
    var EventHashMaps = new Dictionary<int, List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>>[GameCount];
    for (int i = 0; i < GameCount; i++)
        EventHashMaps[i] = new Dictionary<int, List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>>();
    var EventHashMap = EventHashMaps[NoGame];

    // List<Event>
    var OtherEventLists = new List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>[GameCount];
    for (int i = 0; i < GameCount; i++)
        OtherEventLists[i] = new List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>();
    var OtherEvents = OtherEventLists[NoGame];

    int CurrentGame = NoGame;
    Action<int> ConfigureGameType = gameType =>
    {
        CurrentGame = gameType;
        EventHashMap = EventHashMaps[gameType];
        OtherEvents = OtherEventLists[gameType];
        CreatePointers = CreatePointers_[gameType];
        UpdateMemory = UpdateMemory_[gameType];
        print("Configuration for " + GetGameTypeString(gameType) + " done.");
    };

    HashSet<string> CompletedEvents = null;

    // update block sets this to an event that is not in CompletedEvents and has been triggered on this cycle
    Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>> TriggeredEvent = null;

    Action OnReset = null;
    Func<int, bool> CheckEvent = eventType =>
    {
        if (TriggeredEvent == null)
            return false;
        if (TriggeredEvent.Item1 != eventType)
            return false;
        bool eventTypeEnabled = true;
        switch (eventType)
        {
        case StartEvent: eventTypeEnabled = settings.StartEnabled; break;
        case ResetEvent: eventTypeEnabled = settings.ResetEnabled; break;
        case SplitEvent: eventTypeEnabled = settings.SplitEnabled; break;
        }
        bool eventSetting = false;
        if (eventTypeEnabled)
        {
            if (TriggeredEvent.Item3.Count == 0)
                eventSetting = true;
            else foreach (string settingSlug in TriggeredEvent.Item3)
            {
                if (settings[settingSlug])
                {
                    eventSetting = true;
                    break;
                }
            }
        }
        CompletedEvents.Add(TriggeredEvent.Item2);
        TriggeredEvent.Item6(eventSetting);
        print(GetEventString(eventType) + " " + TriggeredEvent.Item2 + " " + eventSetting);
        if (eventType == StartEvent && !eventSetting) // if start is not enabled then the timer won't start and so a reset will never happen,
            OnReset(); // and then start won't work even when it does get enabled; so we manually simulate a reset condition to clear CompletedEvents
        return eventSetting;
    };
#endregion

#region config file functions and helper variables

    // ================================================== config file functions and helper variables ==================================================

    // adds the <Setting> elements nested in an XML element through AddSetting, with parentSlug as the parent of the outermost ones
    Action<System.Xml.Linq.XElement, string> LoadSettings = null;
    LoadSettings = (parent, parentSlug) =>
    {
        foreach (System.Xml.Linq.XElement element in parent.Elements("Setting"))
        {
            string slug             = (string)element.Attribute("Id");
            List<string> eventSlugs = ((string)element.Attribute("Events") ?? "").Split(new char[] {','}, StringSplitOptions.RemoveEmptyEntries).ToList();
            AddSetting((string)element.Attribute("State") == "true", slug, eventSlugs, (string)element.Attribute("Label"), (string)element.Attribute("ToolTip"), parentSlug);
            LoadSettings(element, slug);
        }
    };

    // the memory variables are fields of the object that holds the variables shared between lambdas; any lambda using one of them leads to it
    object gameMemory = new Func<float>(() => PosX).Target; // GC

    // Key: Position attribute; Value: the check of the position box
    var positionChecks = new Dictionary<string, Delegate> // GC
    {
        {"Current",     InXyzBoundsCurrent},
        {"Old",         InXyzBoundsOld},
        {"CurrentOnly", InXyzBoundsCurrentOnly},
        {"OldOnly",     InXyzBoundsOldOnly}
    };
    var positionNames = new string[] {"X", "Y", "Z", "Range", "XyRange", "ZRange", "XMin", "XMax", "YMin", "YMax", "ZMin", "ZMax"}; // GC

    // Key: filter suffix; Value: comparison
    var filterOperators = new Dictionary<string, System.Linq.Expressions.ExpressionType> // GC
    {
        {"",        System.Linq.Expressions.ExpressionType.Equal},
        {"Not",     System.Linq.Expressions.ExpressionType.NotEqual},
        {"Below",   System.Linq.Expressions.ExpressionType.LessThan},
        {"AtMost",  System.Linq.Expressions.ExpressionType.LessThanOrEqual},
        {"Above",   System.Linq.Expressions.ExpressionType.GreaterThan},
        {"AtLeast", System.Linq.Expressions.ExpressionType.GreaterThanOrEqual}
    };

    // one filter, such as PosX_Below="1", tested on the current variables (prefix "") or those of the previous update (prefix "Prev")
    Func<Tuple<string, object[]>, string, System.Linq.Expressions.Expression> BuildFilter = (filter, prefix) =>
    {
        string[] parts = filter.Item1.Split('_');
        string suffix  = parts.Length > 1 ? parts[1] : "";
        System.Reflection.FieldInfo field = gameMemory.GetType().GetField(prefix + parts[0]);
        if (field == null || !filterOperators.ContainsKey(suffix))
            throw new Exception("Internal exception (ASL): unknown event filter " + prefix + filter.Item1 + ".");
        System.Linq.Expressions.Expression variable = System.Linq.Expressions.Expression.Field(System.Linq.Expressions.Expression.Constant(gameMemory), field);

        // a list means any of its values, except for Not, where it means none of them
        return filter.Item2
            .Select(value => (System.Linq.Expressions.Expression)System.Linq.Expressions.Expression.MakeBinary(filterOperators[suffix], variable,
                System.Linq.Expressions.Expression.Constant(Convert.ChangeType(value, field.FieldType, System.Globalization.CultureInfo.InvariantCulture), field.FieldType)))
            .Aggregate((left, right) => suffix == "Not" ? System.Linq.Expressions.Expression.AndAlso(left, right) : System.Linq.Expressions.Expression.OrElse(left, right));
    };

    // loads the settings and events of Components/<fileName>, whose header comment describes the attributes;
    // the filters of each event are compiled into one function here, so the update loop only runs compiled code
    Action<string, string, Action<int, string, List<string>, int[], Func<bool>, Action<bool>>> LoadConfigFile = (fileName, parentSlug, addEvent) =>
    {
        if (!File.Exists("Components/" + fileName))
            throw new FileNotFoundException(fileName + " not found in Components/.");
        System.Xml.Linq.XElement root = System.Xml.Linq.XDocument.Load("Components/" + fileName).Root;
        // multipop puts the settings of each game under the category declared in <MultiPoP>
        if (parentSlug != null)
            LoadSettings(root.Element("MultiPoP"), null);
        LoadSettings(root.Element("Settings"), parentSlug);

        foreach (System.Xml.Linq.XElement element in root.Element("Events").Elements("Event"))
        {
            string slug = (string)element.Attribute("Id");
            int eventType;
            switch ((string)element.Attribute("Type"))
            {
            case "Start": eventType = StartEvent; break;
            case "Reset": eventType = ResetEvent; break;
            case "Split": eventType = SplitEvent; break;
            case "Misc":  eventType = MiscEvent;  break;
            default: throw new Exception("Internal exception (ASL): event " + slug + " has an unknown type.");
            }

            var filters  = new List<Tuple<string, object[]>>();
            var position = new Dictionary<string, float>();
            foreach (System.Xml.Linq.XAttribute attribute in element.Attributes())
            {
                string name = attribute.Name.LocalName;
                if (positionNames.Contains(name))
                    position.Add(name, float.Parse(attribute.Value, System.Globalization.CultureInfo.InvariantCulture));
                else if (name != "Type" && name != "Id" && name != "Position" && name != "OnEnter" && name != "Repeatable")
                    filters.Add(Tuple.Create(name, (object[])attribute.Value.Split(',')));
            }

            float[] box = null;
            int[] hashCodes = null;
            if (position.Count > 0)
            {
                box = GetPositionBox(position);
                if (box.All(float.IsInfinity))
                    throw new Exception("Internal exception (ASL): event " + slug + " has a range but no coordinate.");
                // only a box that is bounded on every axis can be put in hash buckets
                if (!box.Any(float.IsInfinity))
                    hashCodes = HashXyzBounds(box[0], box[1], box[2], box[3], box[4], box[5]);
            }
            if (hashCodes == null && filters.Any(filter => filter.Item1 == "MapId"))
            {
                hashCodes = filters.First(filter => filter.Item1 == "MapId").Item2
                    .Select(value => Convert.ToInt32(value, System.Globalization.CultureInfo.InvariantCulture)).ToArray();
            }

            if (box == null && filters.Count == 0)
                throw new Exception("Internal exception (ASL): event " + slug + " has no filters.");
            // the position box (if there is one) and all the filters pass
            Func<Delegate, string, System.Linq.Expressions.Expression> AllPass = (positionCheck, prefix) =>
            {
                List<System.Linq.Expressions.Expression> tests = filters.Select(filter => BuildFilter(filter, prefix)).ToList();
                if (box != null)
                    tests.Insert(0, System.Linq.Expressions.Expression.Invoke(System.Linq.Expressions.Expression.Constant(positionCheck), box.Select(bound => (System.Linq.Expressions.Expression)System.Linq.Expressions.Expression.Constant(bound))));
                return tests.Aggregate((left, right) => System.Linq.Expressions.Expression.AndAlso(left, right));
            };
            System.Linq.Expressions.Expression condition = AllPass(positionChecks[(string)element.Attribute("Position") ?? "Current"], "");
            if ((string)element.Attribute("OnEnter") == "true")
                condition = System.Linq.Expressions.Expression.AndAlso(condition, System.Linq.Expressions.Expression.Not(AllPass(InXyzBoundsOld, "Prev")));

            Action<bool> postAction = emptyPostAction;
            if ((string)element.Attribute("Repeatable") == "true")
                postAction = _ => CompletedEvents.Remove(slug);
            addEvent(eventType, slug, new List<string>(), hashCodes, System.Linq.Expressions.Expression.Lambda<Func<bool>>(condition).Compile(), postAction);
        }
    };
#endregion

#region game-specific functions and helper variables

    // ================================================== game-specific functions and helper variables ==================================================

    int CurrentRun = NoGame; // this differs from CurrentGame in that it is NoGame between runs even when a game is opened
    TimeSpan GameTimeAtCurrentRunStart = TimeSpan.Zero;

    Action StartRun = () =>
    {
        CurrentRun = CurrentGame;
        GameTimeAtCurrentRunStart = timer.CurrentTime.GameTime ?? TimeSpan.Zero;
        print("Run started: " + GetGameTypeString(CurrentRun));
    };

    Action EndRun = () =>
    {
        int run = CurrentRun;
        CurrentRun = NoGame;
        print("Run ended: " + GetGameTypeString(run));
    };

    // multipop runs the games one after the other, so it adds their events differently:
    //      - each start event becomes two: one that starts the timer, and a "...Split" one that splits when the timer is already running
    //      - the reset events of the games are left out
    //      - the events that finish a game also end the run
    var runEndingSlugs = new string[] {"SoTEndVizier", "SoTEndCredits", "Dahaka", "kaileena", "MentalRealm"}; // GC
    Func<Action<int, string, List<string>, int[], Func<bool>, Action<bool>>, string, string[], Action<int, string, List<string>, int[], Func<bool>, Action<bool>>> ForMultiPoP =
        (addEvent, gameName, startSplitSlugs) => (eventType, slug, settingSlugs, hashCodes, condition, postAction) =>
    {
        if (eventType == StartEvent)
        {
            string startSlug = gameName + slug;
            string splitSlug = startSlug + "Split";
            addEvent(StartEvent, startSlug, new List<string>(), hashCodes, () => timer.CurrentPhase == TimerPhase.NotRunning && condition(),
                _ => { foreach (string other in startSplitSlugs) CompletedEvents.Add(other); });
            addEvent(SplitEvent, splitSlug, new List<string>(), hashCodes, () => timer.CurrentPhase != TimerPhase.NotRunning && condition(),
                _ => { foreach (string other in startSplitSlugs) if (other != splitSlug) CompletedEvents.Add(other); StartRun(); });
        }
        else if (eventType != ResetEvent)
        {
            if (runEndingSlugs.Contains(slug))
                postAction = _ => EndRun();
            addEvent(eventType, slug, settingSlugs, hashCodes, condition, postAction);
        }
    };

    // SoT

    int SoTSandClouds = -1;

    // WW

    // Gallery / tracker helpers (Hamming weight algorithm)
    Func<ulong, int> WWCountBits = (x) =>
    {
        x = x - ((x >> 1) & 0x5555555555555555UL);
        x = (x & 0x3333333333333333UL) + ((x >> 2) & 0x3333333333333333UL);
        x = (x + (x >> 4)) & 0x0F0F0F0F0F0F0F0FUL;
        x = x + (x >> 8);
        x = x + (x >> 16);
        x = x + (x >> 32);
        return (int)(x & 0x7F);
    };

    const ulong WWChestMask        = 0x0003FFFFFFFFFFFFUL;
    const ulong WWWeaponMask       = 0x37CFFFFFFFFFFFFEUL;
    const ulong WWMainWeaponMask   = 0x37C0000000000000UL;
    const ulong WWSwordMask        = 0x0005FFFF00000000UL;
    const ulong WWAxeMask          = 0x0002000000003FFEUL;
    const ulong WWMaceMask         = 0x000000000FF00000UL;
    const ulong WWDaggerMask       = 0x00000000000FC000UL;
    const ulong WWSecretWeaponMask = 0x00080000F0000000UL;

    // we set non-zero values to force an update on first game launch when they're all set to 0
    int WWStoryGate           = -1;
    ulong WWVirtualChestBits  = ulong.MaxValue; // virtual means before mask is applied
    ulong WWMaskedChestBits   = ulong.MaxValue;
    ulong WWVirtualWeaponBits = ulong.MaxValue;
    ulong WWMaskedWeaponBits  = ulong.MaxValue;
    ulong WWMainWeaponBits    = ulong.MaxValue;
    ulong WWSwordBits         = ulong.MaxValue;
    ulong WWAxeBits           = ulong.MaxValue;
    ulong WWMaceBits          = ulong.MaxValue;
    ulong WWDaggerBits        = ulong.MaxValue;
    ulong WWSecretWeaponBits  = ulong.MaxValue;

    string WWMaxChests        = WWCountBits(WWChestMask).ToString();
    string WWMaxWeapons       = WWCountBits(WWWeaponMask).ToString();
    string WWMaxMainWeapons   = WWCountBits(WWMainWeaponMask).ToString();
    string WWMaxSwords        = WWCountBits(WWSwordMask).ToString();
    string WWMaxAxes          = WWCountBits(WWAxeMask).ToString();
    string WWMaxMaces         = WWCountBits(WWMaceMask).ToString();
    string WWMaxDaggers       = WWCountBits(WWDaggerMask).ToString();
    string WWMaxSecretWeapons = WWCountBits(WWSecretWeaponMask).ToString();
    string WWMaxCollectibles  = (WWCountBits(WWChestMask) + WWCountBits(WWWeaponMask)).ToString();

    ulong WWIgtValue = 0;
#endregion
#endregion

#region STARTUP SCRIPT

    // ====================================================================================================================
    // ================================================== STARTUP SCRIPT ==================================================
    // ====================================================================================================================

    refreshRate = 120;

    LoadConfigFile("settings_pop_sot.xml", "MultiPoPSoT", ForMultiPoP(AddEventSoT, "SoT", new string[] {"SoTStartSplit"}));
    LoadConfigFile("settings_pop_ww.xml",  "MultiPoPWW",  ForMultiPoP(AddEventWW,  "WW",  new string[] {"WWStartSplit"}));
    LoadConfigFile("settings_pop_t2t.xml", "MultiPoPT2T", ForMultiPoP(AddEventT2T, "T2T", new string[] {"T2TStartLoadSplit", "T2TStartNewSplit"}));

#region apply configured setting-event links

    // ================================================== apply configured setting-event links ==================================================

    // add each setting that references an event to that event's settings list,
    // or throw an exception if a setting points to an event that doesn't exist
    foreach (var setting in mySettings.Values)
    {
        foreach (string eventSlug in setting.Item3)
        {
            // for some reason if a type declaration has both a "?" and an "@" it breaks the colour scheme for the rest of the script when using the VSCode ASL plugin
            // which is why here specifically we name the variable "myEvent" instead of "@event"
            Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>> myEvent;
            if (!events.TryGetValue(eventSlug, out myEvent))
                throw new Exception("Internal exception (ASL): cannot write event " + eventSlug + " to setting " + setting.Item2 + " because this event doesn't exist");
            myEvent.Item3.Add(setting.Item2);
        }
    }

    var slugsTemp = new HashSet<string>(); // GC

    // add each event that references a setting to that setting's events list,
    // or throw an exception if an event points to a setting that doesn't exist
    // and remove duplicate settings from each event's settings list
    foreach (var @event in events.Values)
    {
        foreach (string settingSlug in @event.Item3)
        {
            Tuple<bool, string, List<string>, string, string, string> setting;
            if (!mySettings.TryGetValue(settingSlug, out setting))
                throw new Exception("Internal exception (ASL): cannot write setting " + settingSlug + " to event " + @event.Item2 + " because this setting doesn't exist");
            setting.Item3.Add(@event.Item2);
            slugsTemp.Add(settingSlug);
        }
        @event.Item3.Clear();
        @event.Item3.AddRange(slugsTemp);
        @event.Item3.TrimExcess();
        slugsTemp.Clear();
    }

    // remove duplicate events from each setting's events list
    foreach (var setting in mySettings.Values)
    {
        foreach (string eventSlug in setting.Item3)
            slugsTemp.Add(eventSlug);
        setting.Item3.Clear();
        setting.Item3.AddRange(slugsTemp);
        setting.Item3.TrimExcess();
        slugsTemp.Clear();
    }
#endregion

#region apply configured events

    // ================================================== apply configured events ==================================================

    // fill EventHashMap and OtherEvents for each game type
    int myGameType = -1;
    foreach (var @event in eventMaps.SelectMany(eventMap => { myGameType++; return eventMap.Values; }))
    {
        var eventHashMap = EventHashMaps[myGameType];
        var otherEvents = OtherEventLists[myGameType];
        if (@event.Item4 == null)
        {
            otherEvents.Add(@event);
            continue;
        }
        foreach (int hashCode in @event.Item4)
        {
            List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>> localEvents;
            if (eventHashMap.TryGetValue(hashCode, out localEvents))
            {
                localEvents.Add(@event);
                continue;
            }
            eventHashMap.Add(hashCode, new List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>> {@event});
        }
    }

    // since most of the lists in EventHashMap contain only one value and likely have a capacity of 4, it is worth reducing the capacity of the lists
    //      to the actual desired size and reduce memory usage from these lists by almost 4 times
    foreach (var bucket in EventHashMaps.SelectMany(eventMap => eventMap.Values))
        bucket.TrimExcess();

    foreach (var bucket in OtherEventLists)
        bucket.TrimExcess();

    // allocate a large enough capacity at startup so that the CompletedEvents hashset does not need to be reallocated as it grows during runtime
    CompletedEvents = new HashSet<string>(events.Count);
#endregion

#region debug

    // ================================================== debug ==================================================

    var infoBuilder = new StringBuilder(); // GC
    var settingsWithNoEvents = new List<string>(); // GC
    var eventsWithNoSettings = new List<string>(); // GC

    infoBuilder.AppendLine();

    // settings and events

    infoBuilder.AppendLine("Settings detected:");
    infoBuilder.AppendLine("\t" + "{Default} {Setting}".PadRight(36) + " : " + "{Parent}".PadRight(30) + " => {Count:[..Events]}");
    foreach (var setting in mySettings.Values)
    {
        if (setting.Item3.Count == 0)
            settingsWithNoEvents.Add(setting.Item2);
        infoBuilder.AppendLine("\t" + setting.Item1.ToString().PadRight(5) + " " + setting.Item2.PadRight(30) + " : " + (setting.Item6 ?? "{null}").PadRight(30)
            + " => " + setting.Item3.Count + ":[" + string.Join(", ", setting.Item3) + "]");
    }
    infoBuilder.AppendLine("Total settings: " + mySettings.Count);
    infoBuilder.AppendLine();

    infoBuilder.AppendLine("Events detected:");
    infoBuilder.AppendLine("\t" + "{EventType}     {Event}".PadRight(46) + " {HasHash} => {Count:[..Settings]}");
    foreach (var @event in events.Values)
    {
        if (@event.Item3.Count == 0)
            eventsWithNoSettings.Add(@event.Item2);
        infoBuilder.AppendLine("\t" + GetEventString(@event.Item1).PadRight(15) + " " + @event.Item2.PadRight(30) + " " + (@event.Item4 != null).ToString().PadRight(5)
            + " => " + @event.Item3.Count + ":[" + string.Join(", ", @event.Item3) + "]");
    }
    infoBuilder.AppendLine("Total events: " + events.Count);
    infoBuilder.AppendLine();

    infoBuilder.AppendLine("Settings with no events: (total=" + settingsWithNoEvents.Count + ")");
    foreach (string settingSlug in settingsWithNoEvents)
        infoBuilder.AppendLine("\t" + settingSlug);
    infoBuilder.AppendLine();

    infoBuilder.AppendLine("Events with no settings: (total=" + eventsWithNoSettings.Count + ")");
    foreach (string eventSlug in eventsWithNoSettings)
        infoBuilder.AppendLine("\t" + eventSlug);
    infoBuilder.AppendLine();

    // buckets

    infoBuilder.AppendLine("Bucket size: " + BucketSize);
    infoBuilder.AppendLine();

    for (myGameType = 0; myGameType < GameCount; myGameType++)
    {
        if (myGameType == NoGame)
            continue;

        infoBuilder.AppendLine(GetGameTypeString(myGameType) + ":");
        infoBuilder.AppendLine();

        var eventHashMap = EventHashMaps[myGameType];
        var otherEvents = OtherEventLists[myGameType];

        // the hash map count is how many keys it actually stores
        // while its capacity is the total number of keys that it can hold based on how much memory it has been allocated
        int eventHashMapCapacity;
        Array backingArray =
            (Array)
            typeof(Dictionary<int, List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>>)
            .GetField("entries", BindingFlags.NonPublic | BindingFlags.Instance)
            .GetValue(eventHashMap);
        eventHashMapCapacity = backingArray != null ? backingArray.Length : 0;
        infoBuilder.AppendLine("\tEventHashMap capacity: " + eventHashMap.Count + "/" + eventHashMapCapacity);
        infoBuilder.AppendLine("\tOtherEvents capacity: " + otherEvents.Count + "/" + otherEvents.Capacity);
        infoBuilder.AppendLine();

        int collisionSum = 0;
        int maxEventsPerBucket = 0;
        double avgEventsPerBucket;
        var bucketGroupsPerEventCount = new List<List<List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>>>();
        var bucketCountsPerEventCount = new List<int>();
        const int MinEventCountPerBucketToCompute = 2; // change to a higher number if startup script lags or debug info gets too spammy
        foreach (var bucket in eventHashMap.Values)
        {
            collisionSum += bucket.Count;
            if (bucket.Count >= maxEventsPerBucket)
                maxEventsPerBucket = bucket.Count;
            for (int i = bucketGroupsPerEventCount.Count; i <= bucket.Count; i++)
            {
                bucketGroupsPerEventCount.Add(new List<List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>>());
                bucketCountsPerEventCount.Add(0);
            }
            if (bucket.Count >= MinEventCountPerBucketToCompute)
                bucketGroupsPerEventCount[bucket.Count].Add(bucket);
            bucketCountsPerEventCount[bucket.Count]++;
        }
        avgEventsPerBucket = (double)collisionSum / (double)eventHashMap.Count;

        infoBuilder.AppendLine("\tAverage events per bucket: " + avgEventsPerBucket);
        infoBuilder.AppendLine("\tMaximum events per bucket: " + maxEventsPerBucket);
        infoBuilder.AppendLine();

        for (int i = bucketGroupsPerEventCount.Count - 1; i >= 1; i--)
        {
            bool omit = i < MinEventCountPerBucketToCompute;
            infoBuilder.AppendLine("\tBuckets with " + i + " events (total=" + bucketCountsPerEventCount[i] + "):" + (omit ? " (omitted)\r\n" : string.Empty));
            if (omit)
                continue;
            foreach (var bucket in bucketGroupsPerEventCount[i])
                infoBuilder.AppendLine("\t\t[" + string.Join(", ", bucket.Select(@event => @event.Item2)) + "]");
            infoBuilder.AppendLine();
        }

        infoBuilder.AppendLine("\tNon-hash-based events: (total=" + otherEvents.Count + ")");
        foreach (var @event in otherEvents)
            infoBuilder.AppendLine("\t\t" + @event.Item2);
        infoBuilder.AppendLine();
    }

    print(infoBuilder.ToString());
#endregion

#region timing method prompt

    // ================================================== timing method prompt ==================================================

    if (timer.CurrentTimingMethod != TimingMethod.GameTime)
    {
        DialogResult mbox = MessageBox.Show(timer.Form,
        "This game uses an in-game timer as the primary timing method.\nWould you like to switch to Game Time?",
        "LiveSplit | Multi-Prince of Persia-Runs",
        MessageBoxButtons.YesNo);

        if (mbox == DialogResult.Yes)
            timer.CurrentTimingMethod = TimingMethod.GameTime;
    }
#endregion

#region cleanup

    // ================================================== cleanup ==================================================

    // de-reference unneeded collections to allow for garbage collection
    mySettings = null;
    events = null;
    eventMaps = null;
    slugsTemp = null;
    infoBuilder = null;
    settingsWithNoEvents = null;
    eventsWithNoSettings = null;
    gameMemory = null;
    positionChecks = null;
    positionNames = null;
    filterOperators = null;
    runEndingSlugs = null;

    GC.Collect();
#endregion
#endregion

#region RUNTIME ACTIONS

    // =====================================================================================================================
    // ================================================== RUNTIME ACTIONS ==================================================
    // =====================================================================================================================

#region init

    // ================================================== init ==================================================

    Action<object, Process> Init = (newSettings, newGame) =>
    {
        settings = newSettings;
        game = newGame;

        switch (game.ProcessName.ToLower())
        {
        case "pop":  ConfigureGameType(SoT);                                     break;
        case "pop2": ConfigureGameType(WW);                                      break;
        case "pop3": ConfigureGameType(T2T);                                     break;
        default:     print("WARNING: Unknown game process " + game.ProcessName); break;
        }

        CreatePointers();
    };
    vars.Init = Init;
#endregion

#region exit

    // ================================================== exit ==================================================

    Action Exit = () => ConfigureGameType(NoGame);
    vars.Exit = Exit;
#endregion

#region onStart

    // ================================================== onStart ==================================================

    Action OnStart = () => StartRun();
    vars.OnStart = OnStart;
#endregion

#region onReset

    // ================================================== onReset ==================================================

    OnReset = () =>
    {
        CompletedEvents.Clear();
        print("CompletedEvents cleared.");
        WWIgtValue = 0;
        EndRun();
    };
    vars.OnReset = OnReset;
#endregion

#region update

    // ================================================== update ==================================================

    var EmptyEventList = new List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>>();
    Func<bool> Update = () =>
    {
        UpdateMemory();

        // set custom variables
        switch (CurrentGame)
        {
        case SoT:
            int sandClouds = (MaxSands - 4) * 8 + SandPieces;
            sandClouds = sandClouds > 0 ? sandClouds : 0;
            if (SoTSandClouds != (SoTSandClouds = sandClouds))                                            timer.Run.Metadata.SetCustomVariable("sandClouds", SoTSandClouds + " / 48");
            break;
        case WW:
            bool collectiblesUpdated = false;
            if (WWStoryGate         != (WWStoryGate         = StoryValue))                                timer.Run.Metadata.SetCustomVariable("storyGate",     WWStoryGate.ToString());
            if (WWVirtualChestBits  != (WWVirtualChestBits  = ChestBits)  && WWMaskedChestBits  != (WWMaskedChestBits  = WWChestMask  & WWVirtualChestBits)  && (collectiblesUpdated = true))
                                                                                                          timer.Run.Metadata.SetCustomVariable("chests",        WWCountBits(WWMaskedChestBits)        + " / " + WWMaxChests);
            if (WWVirtualWeaponBits != (WWVirtualWeaponBits = WeaponBits) && WWMaskedWeaponBits != (WWMaskedWeaponBits = WWWeaponMask & WWVirtualWeaponBits) && (collectiblesUpdated = true))
            {
                if (WWMainWeaponBits   != (WWMainWeaponBits   = WWMainWeaponMask   & WWMaskedWeaponBits)) timer.Run.Metadata.SetCustomVariable("mainWeapons",   WWCountBits(WWMainWeaponBits)   + " / " + WWMaxMainWeapons);
                if (WWSwordBits        != (WWSwordBits        = WWSwordMask        & WWMaskedWeaponBits)) timer.Run.Metadata.SetCustomVariable("swords",        WWCountBits(WWSwordBits)        + " / " + WWMaxSwords);
                if (WWAxeBits          != (WWAxeBits          = WWAxeMask          & WWMaskedWeaponBits)) timer.Run.Metadata.SetCustomVariable("axes",          WWCountBits(WWAxeBits)          + " / " + WWMaxAxes);
                if (WWMaceBits         != (WWMaceBits         = WWMaceMask         & WWMaskedWeaponBits)) timer.Run.Metadata.SetCustomVariable("maces",         WWCountBits(WWMaceBits)         + " / " + WWMaxMaces);
                if (WWDaggerBits       != (WWDaggerBits       = WWDaggerMask       & WWMaskedWeaponBits)) timer.Run.Metadata.SetCustomVariable("daggers",       WWCountBits(WWDaggerBits)       + " / " + WWMaxDaggers);
                if (WWSecretWeaponBits != (WWSecretWeaponBits = WWSecretWeaponMask & WWMaskedWeaponBits)) timer.Run.Metadata.SetCustomVariable("secretWeapons", WWCountBits(WWSecretWeaponBits) + " / " + WWMaxSecretWeapons);
            }
            if (collectiblesUpdated)
            {
                int chests = WWCountBits(WWMaskedChestBits);
                int weapons = WWCountBits(WWMaskedWeaponBits);
                int total = chests + weapons;
                string collectiblesText = total + "/" + WWMaxCollectibles + "\u2009-\u2009C:" + chests + ",\u2009W:" + weapons;
                                                                                                          timer.Run.Metadata.SetCustomVariable("collectibles",  collectiblesText);
            }
            break;
        }

        TriggeredEvent = null;
        int xyzHashCode = GetXyzHashCodeCurrent();
        int mapHashCode = 0;
        switch (CurrentGame)
        {
        case WW: mapHashCode = MapId; break;
        }
        List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>> localXyzEvents;
        List<Tuple<int, string, List<string>, int[], Func<bool>, Action<bool>>> localMapEvents;
        EventHashMap.TryGetValue(xyzHashCode, out localXyzEvents);
        EventHashMap.TryGetValue(mapHashCode, out localMapEvents);
        localXyzEvents = localXyzEvents ?? EmptyEventList;
        localMapEvents = localMapEvents ?? EmptyEventList;

        // print local events:
        //if (localXyzEvents.Count > 0) print("xyz: " + string.Join(", ", localXyzEvents.Select(@event => @event.Item2)));
        //if (localMapEvents.Count > 0) print("map: " + string.Join(", ", localMapEvents.Select(@event => @event.Item2)));

        // Concat function means we iterate through the lists one after the other; it does not create a concatenated list
        foreach (var @event in localXyzEvents.Concat(localMapEvents).Concat(OtherEvents))
        {
            if (!CompletedEvents.Contains(@event.Item2) && @event.Item5())
            {
                TriggeredEvent = @event;
                break;
            }
        }

        return true;
    };
    vars.Update = Update;
#endregion

#region start

    // ================================================== start ==================================================

    Func<bool> Start = () => CheckEvent(StartEvent);
    vars.Start = Start;
#endregion

#region split

    // ================================================== split ==================================================

    Func<bool> Split = () =>
    {
        CheckEvent(MiscEvent);
        return CheckEvent(SplitEvent);
    };
    vars.Split = Split;
#endregion

#region isLoading

    // ================================================== isLoading ==================================================

    Func<bool> IsLoading = () =>
    {
        switch (CurrentRun)
        {
        case NoGame: return true;
        case SoT:    return false;
        case WW:     return true;
        case T2T:    return false;
        default:     return false;
        }
    };
    vars.IsLoading = IsLoading;
#endregion

#region gameTime

    // ================================================== gameTime ==================================================

    Func<TimeSpan?> GameTime = () =>
    {
        if (CurrentRun != CurrentGame)
            return null;
        switch (CurrentRun)
        {
        case NoGame:
            return null;
        case SoT:
            return null;
        case WW:
            if (PhysicsTicks >= PrevPhysicsTicks)
                WWIgtValue += PhysicsTicks - PrevPhysicsTicks;
            else if (ScaledTicks >= PrevScaledTicks)
                WWIgtValue += ScaledTicks - PrevScaledTicks;
            return GameTimeAtCurrentRunStart + TimeSpan.FromSeconds(WWIgtValue * TickMul);
        case T2T:
            return null;
        default:
            return null;
        }
    };
    vars.GameTime = GameTime;
#endregion
#endregion

    print("multipop.asl " + DateTime.Now.ToString());
}

init
{
    vars.Init(settings, game);
}

exit
{
    vars.Exit();
}

onStart
{
    vars.OnStart();
}

onReset
{
    vars.OnReset();
}

// note that the update block - along with every other block except startup and shutdown - does not run when LiveSplit is not hooked to any game process
update
{
    return vars.Update();
}

start
{
    return vars.Start();
}

split
{
    return vars.Split();
}

isLoading
{
    return vars.IsLoading();
}

gameTime
{
    return vars.GameTime();
}