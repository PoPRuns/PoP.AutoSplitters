state("DeSmuME_0.9.9_x64")
{
    uint frameCount : 0x51D04A8; // Emulator frame counter
    uint mapPathPtr : 0x5325E20; // Path of the current map (NDS 0x02149970), as an emulated NDS address
    byte mapLoaded  : 0x531EE14; // Display enabled (NDS 0x02142964): 0 while loading a map, 1 once it is running
    ulong progress  : 0x5325B76; // Level completion record (NDS 0x021496C6): 16 bits for each of the 4 zones
}

startup
{
    vars.framesPassed = 0;
    refreshRate = 120;
    vars.PlatformFrameRate = 59.82609828808082;

    vars.oldMap = "";
    vars.currentMap = "";

    // Mask for the bits of progress that only change when a level is finished, not when it is quit
    vars.progressMask = 0x87FF87FF87FF87FFUL;
    vars.progressOnEntry = 0UL;
    vars.finishedLevel = false;

    // start_map = main menu, map_zX_mm = hub, marchand = shop, anything else is a level
    vars.isLevel = (Func<string, bool>)(map => { return
        map != "" &&
        map != "start_map" &&
        map != "marchand" &&
        !map.EndsWith("_mm");
    });

    if (timer.CurrentTimingMethod != TimingMethod.GameTime) {
        DialogResult mbox = MessageBox.Show(timer.Form,
        "This game uses an in-game timer as the primary timing method.\nWould you like to switch to Game Time?",
        "LiveSplit | Prince of Persia: The Forgotten Sands (DS)",
        MessageBoxButtons.YesNo);

        if (mbox == DialogResult.Yes) {
            timer.CurrentTimingMethod = TimingMethod.GameTime;
        }
    }
}

init
{
    vars.oldMap = "";
    vars.currentMap = "";
    vars.finishedLevel = false;

    IntPtr mainRam = modules.First().BaseAddress + 0x51DC4B0;

    vars.readMap = (Func<uint, string>)(mapPathPtr => {
        IntPtr pathObject = mainRam + (int)(mapPathPtr & 0x3FFFFF);
        int length = memory.ReadValue<int>(pathObject + 0x4);
        if (length <= 0 || length > 64) return "";

        string path = memory.ReadString(pathObject + 0x10, ReadStringType.ASCII, length) ?? "";
        return path.StartsWith("./3d/level/") ? path.Split('/').Last().ToLower() : "";
    });
}

update
{
    vars.oldMap = vars.currentMap;
    vars.finishedLevel = false;

    if (current.frameCount <= 300) {
        vars.oldMap = "";
        vars.currentMap = "";
    }
    else if (current.mapLoaded == 0 || vars.currentMap == "") {
        string map = vars.readMap(current.mapPathPtr);
        if (map != "" && map != vars.currentMap) {
            ulong progress = current.progress & vars.progressMask;
            vars.finishedLevel = vars.isLevel(vars.oldMap) && progress != vars.progressOnEntry;
            vars.progressOnEntry = progress;
            vars.currentMap = map;
        }
    }
}

start
{
    return vars.oldMap != "" && vars.isLevel(vars.currentMap) &&
        old.mapLoaded == 0 && current.mapLoaded == 1;
}

onStart
{
    vars.framesPassed = 0;
}

isLoading
{
    return true;
}

gameTime
{
    if (current.frameCount > old.frameCount) {
        vars.framesPassed += (current.frameCount - old.frameCount);
    }
    return TimeSpan.FromMilliseconds((1000 * vars.framesPassed) / vars.PlatformFrameRate);
}

split
{
    return vars.finishedLevel;
}
