# RoNBotMultiplayer

**AI SWAT officers in *Ready or Not* co-op, commanded by every player.**

In single player you lead four AI officers. In co-op you get none, and only the
host can give orders. RoNBotMultiplayer brings the single-player squad into
co-op and lets **every player command it with the normal command menu**.

> Tested on Ready or Not (Steam) **1.5.3**, Unreal Engine 5.3, UE4SS 4.0.0.
> Steam version only.

## Features

- **Multiplayer only. Single player is left completely untouched**: no extra
  bots, no extra keys, no extra options in the locker or any other menu, no
  change to the game's own behavior. See *Multiplayer only* below.
- **Four AI officers in co-op**, spawned by the game's own code: same AI,
  same behavior, same loadouts as in single player.
- **Everyone can command the bots** with the usual command menu: stack up,
  breach and clear (all variants), open/close/wedge/pick-lock, scans,
  move, cover, fall in, hold, deploy shield, grenades, chemlights, search.
- **Customize the bots from the in-game locker, exactly like in single player**:
  the locker's squad dropdown (You, Alfa, Bravo, Charlie, Delta) also works in
  co-op, for both **Equipment** and **Customization** (looks). No files to edit.
- **Grenade visuals for guests**: thrown grenades, flashbang/stinger/gas
  effects and throw animations show up correctly on the other players' screens.
- If every player is down, the mission fails normally (the bots no longer keep
  it alive forever), and if the squad leader dies the role passes to a living
  player.

## Who needs the mod?

**Everyone who plays the mission**: the host and every guest. The host creates
and runs the bots; guests need the mod to send their orders to the host and to
see grenades correctly. A guest without the mod can still join and see the bots,
but cannot command them.

All players must use the **same version** of the mod.

## Installation (manual)

Do this on **every PC** that plays the mission (host and guests). It takes about
two minutes and needs no tools besides File Explorer.

### What is in the ZIP

```text
RoN-Bot-Multiplayer-x.y.z\
|-- README.md
|-- LICENSE
|-- RoN-Bot-Multiplayer\          <- the mod
|   |-- enabled.txt
|   `-- Scripts\main.lua
`-- ue4ss-runtime\              <- UE4SS, the framework the mod runs on
    |-- dwmapi.dll
    `-- ue4ss\ ...
```

### Step 1 - Close the game and unpack the ZIP

Close Ready or Not. Extract the ZIP **anywhere outside the game folder**
(for example your Desktop). Do not run anything from inside the ZIP.

### Step 2 - Find the game folder

In Steam, right click *Ready or Not*, then **Manage**, then **Browse local files**.
That opens the game folder, usually one of:

- `C:\Program Files (x86)\Steam\steamapps\common\Ready Or Not`
- `D:\SteamLibrary\steamapps\common\Ready Or Not` (a second drive)

Inside it, open `ReadyOrNot\Binaries\Win64\`. In this guide that folder is
called **Win64**. It contains `ReadyOrNotSteam-Win64-Shipping.exe`.

### Step 3 - Check if you already have UE4SS

Look inside **Win64**:

| What you see | What to do |
| --- | --- |
| A folder `ue4ss` **and** a file `dwmapi.dll` | You already have UE4SS. **Skip step 4.** |
| A file `UE4SS.dll` directly in **Win64** (not in a folder) | This is an old UE4SS layout. Move `UE4SS.dll`, `UE4SS-settings.ini`, `dwmapi.dll` and the `Mods` folder from **Win64** to a backup folder on your Desktop, then do step 4. |
| A `dwmapi.dll` but **no** `ue4ss` folder | It belongs to another program. Do not overwrite it; ask for help. |
| Neither | You have no UE4SS. Do step 4. |

If you already have UE4SS 3.x or 4.x, the mod should work with it. The mod was
tested with UE4SS **4.0.0 (experimental)**, which is the version bundled here.

### Step 4 - Install UE4SS (only if you do not have it)

Open `ue4ss-runtime` from the ZIP. Select **everything inside it**
(`dwmapi.dll` and the folder `ue4ss`) and copy it into **Win64**. When Windows
asks, merge folders. Afterwards you must have:

- `Win64\dwmapi.dll`
- `Win64\ue4ss\UE4SS.dll`
- `Win64\ue4ss\Mods\` (a folder)

Careful: do not end up with `Win64\ue4ss\ue4ss\...`. Copy the **contents** of
`ue4ss-runtime`, not the `ue4ss-runtime` folder itself.

### Step 5 - Remove conflicting mods

Mods that also spawn SWAT bots or relay their commands would create a second
squad and fight over the command channel. Look inside `Win64\ue4ss\Mods\` and
**move out** (do not delete, so you can restore them) any of these folders to a
backup folder outside the game:

- `ArmedUpNReady`
- `SwatAICoop`
- any other mod that adds AI teammates in co-op or edits SWAT commands

Mods unrelated to the SWAT AI can stay. The folders that come with UE4SS
(`BPModLoaderMod`, `Keybinds`, `shared`, and so on) must stay.

### Step 6 - Install the mod

Copy the folder **`RoN-Bot-Multiplayer`** from the ZIP into `Win64\ue4ss\Mods\`.
If an older version is already there, delete its folder first so no old file
remains. Older packages used the folder name `RoNBotMultiplayer`; remove that
folder too if present, so UE4SS does not load two copies of the mod.

Check that the file `Win64\ue4ss\Mods\RoN-Bot-Multiplayer\enabled.txt` exists.
It is empty on purpose: UE4SS loads a mod only if this file is present.
(If Windows hides file extensions, make sure it is not called `enabled.txt.txt`.)

The final result must look like this:

```text
Ready Or Not\ReadyOrNot\Binaries\Win64\
|-- ReadyOrNotSteam-Win64-Shipping.exe
|-- dwmapi.dll
`-- ue4ss\
    |-- UE4SS.dll
    |-- UE4SS-settings.ini
    `-- Mods\
        |-- BPModLoaderMod\ ...        (comes with UE4SS)
        |-- Keybinds\ ...              (comes with UE4SS)
        |-- shared\ ...                (comes with UE4SS)
        `-- RoN-Bot-Multiplayer\
            |-- enabled.txt
            `-- Scripts\
                `-- main.lua
```

### Step 7 - Check that it works

1. Start the game from Steam and get to the main menu.
2. Open `Win64\ue4ss\UE4SS.log` with Notepad.
3. Look for the line `[RoNBotMultiplayer] v0.0.0-dev loaded.`

If you see it, the mod is running. If not, see *Troubleshooting* below.

### Updating

Close the game, delete `Win64\ue4ss\Mods\RoN-Bot-Multiplayer`, and repeat step 6
with the new version. Do not touch UE4SS. Everyone in the match must update.
When upgrading from an older package, also remove the old
`Win64\ue4ss\Mods\RoNBotMultiplayer` folder if it exists.

## Multiplayer only

RoNBotMultiplayer is designed to be invisible outside multiplayer. It checks
whether you are in a multiplayer session (a co-op lobby or mission, as host or
guest) and does nothing otherwise:

| Where | What the mod does |
| --- | --- |
| **Single player** (campaign, offline missions, station) | **Nothing.** The game behaves exactly as without the mod: its own squad, its own locker with its native squad selector, no added keys, no added UI. |
| **Co-op lobby or mission** | Spawns the bots, relays commands, adds the bots to the locker's squad dropdown and applies the grenade fix for guests. |

You can keep the mod installed all the time: you do not need to remove it to play
single player.

## How to use

1. **Host** starts a co-op lobby as usual and starts the mission.
2. **After the squad appears**, everyone commands the bots with the normal
   command menu. Players with the mod send their orders to the host.

### Controls

**Host:** no added keys. Everything is the game's own: open the normal
**command menu**, pick the element (all, Red or Blue) with the **mouse wheel**,
and use **Z** for the default command, as in single player.

**Guests:** the stock game does not give guests the element selector or the Z
key (the squad panel shows `[Z]`, but pressing it does nothing). The mod adds
two keys, only for guests in multiplayer:

| Key | What it does |
| --- | --- |
| **F6** | Cycles the element that receives your orders: all, then Red, then Blue. The command menu is tinted gold (all), red or blue to show it; guests start on gold. |
| **Z** | Orders the squad to **fall in** ("In riga") for the selected element. It is a simple way to call the bots back. The squad follows **you**: you become the squad leader (the game's "fall in" follows the leader, which is the host by default). Not yet confirmed in a real match. |

- The command menu itself (middle mouse button, number keys) is the game's own.
  Guests see a shorter menu than the host (Acknowledged, Move to, Fall in, Cover,
  Hold, Use..., Search and secure).
- The squad follows **one player at a time**: whoever gave the last "fall in"
  (guest or host) becomes the squad leader. The squad leader is shared by all
  elements, so "fall in" cannot make Red follow one player and Blue another.
  Other orders (move, hold, ...) stay per element: Red and Blue can be given
  different orders by different players without cancelling each other, but the
  last order to the same element, or to all, wins.
- The guest's **Z** always sends "fall in". The host's Z picks an order from what
  you aim at (door, floor, ...); that behavior is not copied.
- Pressing Z also fires while you type a "z" in the chat. Avoid chatting while
  you are commanding.
- The mouse wheel cannot be used by guests. Trying to read it from the mod
  crashed the game on a map change, so it is intentionally not supported.
- These guest keys are new and have not been confirmed in a real match yet.
  Please report what you see (see *Troubleshooting*).
- Customize the bots in the **locker** (below).

### Changing the bots' equipment and looks

Only the **host** can change them, because the bots live on the host and use the
host's saved loadouts. Other players' lockers only affect their own character.

1. In the co-op lobby, open the locker.
2. Click the dropdown at the top (it says "You"). In single player it lists you
   and the four officers; **with this mod the same list appears in co-op**.
3. Pick **Alfa**, **Bravo**, **Charlie** or **Delta**.
4. In **Equipment** choose weapons, armor, helmet, grenades, and so on, or load a
   preset. In **Customization** change their uniform and looks.
5. Repeat for each officer. Everything saves per officer, like in single player.

The same saved loadouts and looks are used in single player.

If the game ever does not equip a bot from the locker, the mod notices (no
primary weapon 6 seconds after spawn) and applies the saved loadout itself.
You can turn this off with `FALLBACK_LOADOUT = false` in `Scripts/main.lua`.

### Options

At the top of `ue4ss\Mods\RoN-Bot-Multiplayer\Scripts\main.lua`:

| Option | Default | Meaning |
| --- | --- | --- |
| `ALWAYS_FOUR_BOTS` | `true` | Always 4 bots. Set to `false` to fill only the empty slots of a 5-person squad. |
| `SQUAD_SIZE` | `5` | Used only when `ALWAYS_FOUR_BOTS = false`. |
| `FALLBACK_LOADOUT` | `true` | Apply the locker loadout by hand if the game did not. |
| `AUTO_DEPLOY_SHIELD` | `true` | At mission start, if a bot carries a ballistic shield, order the squad to deploy it. |
| `DIAGNOSTICS` | `true` | Writes extra `diag:` lines in the log (command-menu internals) to help fix guest problems. Set it to `false` once everything works; it only reads game state. |

The guest keys are set in the "GUEST INPUT" section of the same file:
`GUEST_ELEMENT_KEY` (default `Key.F6`) and `GUEST_Z_DEFAULT` (`true`; set it to
`false` to leave Z unbound).

## Known limitations

- **Mirror under the door** works only for the host. There is no way to relay
  it from a guest.
- The host briefly sees the guests' relayed orders in the chat as `!rbm ...`
  lines. This is cosmetic; hiding them from the chat UI crashes the game.
- **Guests have no mouse-wheel element selector and no native Z.** The stock game
  never delivers them to a guest. The mod offers F6 and its own Z instead (see
  *Controls*); they are not yet confirmed in a real match. Each sent order shows
  the element it carried in the log (`menucmd <command> <element>`; 5 = all,
  1 = Red, 2 = Blue).
- **Guests see a shorter command menu** than the host and the host's
  context-sensitive Z is not available; the menu's sub-pages (such as "Use...")
  work.
- Opening a sub-menu on a guest also sends a harmless unknown order to the host
  (`unmapped CommandType`).
- Game updates can break the mod. The mapping between menu entries and
  commands was found by testing; if an entry does the wrong thing after a
  patch, see *Troubleshooting*.
- Long sessions with many missions can eventually crash UE4SS-based mods.
  Restart the game now and then.

## Troubleshooting

The log is `ReadyOrNot\Binaries\Win64\ue4ss\UE4SS.log`. Look for lines starting
with `[RoNBotMultiplayer]`.

| You see | Meaning |
| --- | --- |
| `humans=2 bots=4` (host) | The squad was requested. |
| `officer 1 ...: primary=...` (host) | Gear each bot actually has. |
| `fallback loadout ... applied` (host) | The mod equipped a bot by hand. |
| `sent: !rbm ...` (guest) | The order left the guest's PC. |
| `EXEC ... ok=true` (host) | The native call completed without a Lua error. Check the bot's action in game too. |
| `unmapped CommandType=N` / `not wired` (host) | A menu entry the mod does not know. Please report it with the number. |
| `EXEC ... ok=false` (host) | The native call raised a Lua error; check the error text in the log. |
| `guest element -> RED` (guest) | F6 changed the element; the next orders carry it. |
| `diag: ...` lines | Extra diagnostics (`DIAGNOSTICS = true`). When reporting a problem, send the whole `UE4SS.log`. |

| Problem | Fix |
| --- | --- |
| No `[RoNBotMultiplayer]` lines at all | UE4SS is not loading, or the mod is in the wrong folder (see the layout above). |
| No bots | The host must have the mod, and the lobby must be a co-op mission. |
| A guest's orders do nothing | The guest needs the mod, and the host must see `EXEC` lines. Same mod version on both. |
| Guest's orders always go to every bot | Press F6 until the menu frame turns red or blue, then give the order. |
| F6 or Z does nothing | The guest log must show `guest element ->` (F6) or `sent: !rbm menucmd 2 ...` (Z). If not, send the log. |
| Game crashes at start | Make sure there is only one UE4SS (remove any old `UE4SS.dll` placed directly in `Win64`). |

## Uninstallation (manual)

Close the game first.

**Remove only the mod** (keeps UE4SS and your other UE4SS mods):

1. Delete the folder `Win64\ue4ss\Mods\RoN-Bot-Multiplayer`.
2. If you moved other mods to a backup in step 5, put them back in
   `Win64\ue4ss\Mods\` if you still want them.

**Remove everything, including UE4SS** (only if no other mod needs it):

1. Delete the folder `Win64\ue4ss`.
2. Delete the file `Win64\dwmapi.dll`.

The mod does not change any game file, so nothing else needs to be restored. If
anything goes wrong, Steam's *Verify integrity of game files* restores the game
to its original state.

## How it works

1. The game has a hidden console variable, `a.RonSpawnSwatInIncompatibleMode`,
   that makes it spawn the SWAT squad even in multiplayer. The mod sets it just
   before the match starts (on the host only).
2. Guests cannot send SWAT orders in the stock game. The mod listens to the
   command menu on the guest's PC, packs the chosen command (a number, the
   element and a position) into a hidden chat message, and the host turns it
   into the matching `SWATManager` call. The game never routes the mouse wheel
   or Z to a guest's command menu, so the mod binds F6 and Z itself and keeps
   the chosen element for the orders it sends.
3. In the locker, the game builds the squad dropdown from a "solo lobby" list that
   co-op replaces with a players-only list. The mod swaps the co-op list for the
   solo one (only in multiplayer), so you can edit each officer like in single
   player. The host gets the bots' gear from that saved profile.

## Credits and license

RoNBotMultiplayer exists thanks to the work of these mods and projects:

- **[Armed Up 'N' Ready](https://github.com/RGB-Outl4w/ArmedUpNReady)** by
  RGB-Outl4w (MIT license). Source of the core idea and code: spawning the AI
  squad in co-op through the game's own `SpawnPolice` call and its hidden
  console variable, trimming the squad, and ending the mission when all
  players are down. Its copyright notice is kept in `LICENSE`.
- **[SWAT AI in Coop - Full Squad for Host and Client](https://www.nexusmods.com/readyornot/mods/8232)**
  (SwatAICoop v1.70) by cryptaudio. Source of code for the way orders travel from a
  guest to the host through a hidden chat message, the menu-command number
  map (stack, breach and scan families), the locker member selector and the
  client-side grenade replication fix.
- **[UE4SS](https://github.com/UE4SS-RE/RE-UE4SS)** (MIT license): the
  scripting framework everything runs on, bundled in `ue4ss-runtime` with its
  license.

See `LICENSE`. *Ready or Not* is a trademark of VOID Interactive. This is a
fan-made mod, not affiliated with or endorsed by VOID Interactive.
