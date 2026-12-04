# HidePortraitCombatText

Hides damage, heals, critical hits, misses, dodges and other combat feedback over the default **player portrait** in World of Warcraft Forever. Scrolling combat text, enemy damage numbers and other unit frames keep their existing behavior. The addon leaves combat text CVars, including `WorldTextScale_v2`, untouched. Suppression is enabled by default and has no addon dependencies.

**Version** `1.0.0` · **Client target** WoW Forever 1.60.1 · **TOC interface** `16001`

## Install and use

1. Extract `HidePortraitCombatText-1.0.0.zip` into `World of Warcraft/_forever_/Interface/AddOns/`. If you have more than one WoW install, use the Forever installation selected by your launcher.
2. Check that `HidePortraitCombatText.toc` is directly inside `AddOns/HidePortraitCombatText/`.
3. Start WoW Forever and check that **HidePortraitCombatText** is enabled under **Combat** in the AddOns list. Enter the game to activate suppression.

| Command | Action |
| --- | --- |
| `/hpct on` | Enable suppression and clear any currently visible portrait feedback. |
| `/hpct off` | Let subsequent hits and heals use the native portrait display. |
| `/hpct debug` | Show client version, build and interface, whether a saved setting loaded, hook and FontString status, and counts for hidden text and failed hide calls. |

The on/off preference is account-wide. Log out normally or use `/reload` to let the client write the setting.

## Troubleshooting

- **Addon missing or marked out of date.** Check the folder nesting and client. Run `/dump GetBuildInfo()` and compare the fourth return value to `16001`.
- **Text remains over the portrait.** Run `/hpct on`, take a hit or receive healing, then run `/hpct debug`. Include both diagnostic lines when reporting an issue. A missing FontString can indicate a replaced unit frame or a client UI change. Test with other unit-frame addons disabled to isolate the native portrait.
- **World damage numbers are missing.** Check the game’s combat text settings and addons that manage floating numbers, such as ClearViewForever. HidePortraitCombatText leaves those settings alone.
- **The setting resets.** Use `/hpct off`, log out normally, log back in and check whether debug reports “saved setting read at load: true”. A false value on the first installation is expected. Older Forever beta builds had a [client-side SavedVariables restore bug](https://github.com/ClassicWoWCommunity/forever-bugs/issues/34) reported fixed in build 70009.

## Compatibility and research

- **Client and API.** The latest published live Forever UI export located for this release identifies **1.60.1 build 71139**. ClearViewForever, NaowhForever and a Forever API export independently use interface `16001`. Forever (Camelot) uses modern UI code. Its interface number alone does not establish Classic API compatibility. [Forever UI export](https://github.com/Gethe/wow-ui-source/commit/d9c22e32cb240afb82bb2ecefbb78ef935333f59) · [ClearViewForever TOC](https://github.com/babunidev/ClearViewForever/blob/e4cd23bbf12270340cff952ec29b2f7c0b982db6/ClearViewForever.toc) · [NaowhForever TOC](https://github.com/naowh-gaming/NaowhForever/blob/1.8.0/NaowhForever.toc) · [Forever API reference](https://github.com/Atraeau/WoW-Addons)
- **Native feedback path.** The Camelot player frame calls `PlayerFrame_OnLoadBase`. That function registers `UNIT_COMBAT` for player and vehicle and binds `PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.HitIndicator.HitText`. `CombatFeedback_OnCombatEvent` formats and displays all the feedback categories on that same FontString. A secure post-hook hides only that region, confirmed against the native `feedbackText` binding. The addon subscribes only to initialization events and leaves combat event registration, CVars and frame layout to the client. [Camelot frame](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_UnitFrame/Camelot/PlayerFrame.lua) · [Player frame and event handler](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_UnitFrame/Mainline/PlayerFrame.lua) · [Feedback renderer](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_FrameXML/Mainline/CombatFeedback.lua)
- **ClearViewForever.** Its world-number controls use CVars and its optional target portrait uses its own FontString driven by `UNIT_COMBAT`. Both are separate from the native player portrait path. [ClearViewForever implementation](https://github.com/babunidev/ClearViewForever/tree/e4cd23bbf12270340cff952ec29b2f7c0b982db6)
- **Edit Mode and runtime limits.** Blizzard’s player frame is an Edit Mode system. The addon resolves the current native region on each feedback call and changes only its visibility. Compatibility assumes that the shipped client exposes the same renderer and permits addons to hide that FontString during combat. A live Forever client was unavailable for validation, including Edit Mode, taint and persistence across a full client restart. [Player frame XML](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_UnitFrame/Mainline/PlayerFrame.xml)

## Testing and packaging

From the repository root with Lua 5.1, Bash, `zip` and `unzip` installed:

```sh
luac5.1 -p HidePortraitCombatText.lua tests/test_addon.lua
lua5.1 tests/test_addon.lua
bash scripts/package.sh
```

The tests model Blizzard’s feedback call, default and saved settings, delayed initialization, unknown or inaccessible regions, and the slash commands. For an in-game check, compare incoming damage and healing with suppression on and off, confirm that scrolling text and enemy numbers still appear when enabled in game, and move/save the player frame in Edit Mode. Repeat after `/reload` and a full logout/login.

The GitHub Actions workflow runs checks and builds the CurseForge-ready ZIP on pull requests, version tags and manual runs. Download `HidePortraitCombatText-1.0.0.zip` from the GitHub release or extract it from the Actions artifact. Upload that ZIP to CurseForge and select the Forever game version. The ZIP contains one top-level `HidePortraitCombatText/` folder with the TOC, Lua source and MIT license.

## License

[MIT](LICENSE)
