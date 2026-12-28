# Project Reverse

![Project Reverse](42/poster.png)

A mod for Project Zomboid Build 42 that adds the Time Traveler, an occupation with four traits of its own.

This page is for developers. For players: [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3865025474), [Description](DESCRIPTION.md) and [Changelog](CHANGELOG.md).

## Run it from source

You need Project Zomboid 42.23.0 or newer.

1. Open a terminal in the folder `Zomboid/mods` in your user folder and clone the repository there:

   ```
   git clone https://github.com/skaraam/pz-project-reverse.git ProjectReverse
   ```

2. Turn the mod on in the game's mod list
3. Start a new game for testing, so that your real saves stay safe

If you also have the mod from the Steam Workshop, the game uses that copy. Unsubscribe while you work on this one.

## Where things are

| What | Where |
|---|---|
| Traits, one file each | `42/media/lua/shared/ProjectReverse` |
| Effects, warnings, options and debug menu | `42/media/lua/client/ProjectReverse` |
| Occupation and traits for the game | `42/media/scripts`, `42/media/registries.lua` |
| Sandbox settings | `42/media/sandbox-options.txt` |
| Texts | `42/media/lua/shared/Translate` |
| Icons | `42/media/ui/Traits`, `42/media/textures` |

`mod.info` and the pictures for the mod list are in `42`.

## How it works

| Trait | File | In short |
|---|---|---|
| Two Minds | `TwoMinds.lua` | Adds extra XP after the game has added the normal XP, and changes panic and mood |
| Finally Understood | `CarePackages.lua` | Looks for a need once every in-game minute. `PR.NEEDS` lists the needs, the most urgent first |
| Premonition | `EarlyWarning.lua`, `LastVision.lua`, `SecondChance.lua` | Warning, the attack that misses, and coming back after death |
| Knowledge from the Future | `Knowledge.lua` | Teaches every blueprint that a mod has added |

- `Common.lua` has the helpers that all traits share, and `Log.lua` has the settings and the log
- What belongs to a character is saved with the character. The memory for Second Chance is saved with the world
- The game reads an occupation's trait points only once, so `Points.lua` makes the occupation again when the character screen opens

## Debugging

The mod writes to `Zomboid/console.txt` in your user folder. Each line looks like this:

```
[ProjectReverse] level=INFO event=care_package
```

- **Log level:** Options, Mods, Project Reverse. The levels are TRACE, DEBUG, INFO, WARN and ERROR
- **Debug menu:** in the same place, off by default. Right-click the ground to trigger each trait
- In code that runs in every frame, ask `ProjectReverse.logs("DEBUG")` before you build a message

## Use it in your mod

Your mod can add its own blueprints to Knowledge from the Future. Call this for each recipe, with its name without the module:

```lua
Events.OnGameStart.Add(function()
    if ProjectReverse and ProjectReverse.addBlueprint then ProjectReverse.addBlueprint("MyRecipe") end
end)
```

This function won't change, so mods that use it keep working.

## Translations

Copy the folder `42/media/lua/shared/Translate/EN`, name it after your language as the game does, and translate the texts on the right side. Keep `%1`, `%2` and `<br>` as they are. A percent sign in `IG_UI.json` is written `%%`.

## Contributing

- **Bugs:** [open an issue](https://github.com/skaraam/pz-project-reverse/issues) with what you did, what happened, the game's version, your other mods, and the lines with `[ProjectReverse]` from `console.txt`
- **Changes:** open a pull request. Keep it to one topic and say how you tried it in the game
- **Code:** everything is in the global table `ProjectReverse`. Hook into the game's functions and don't replace whole files of the game
- **Your own work only:** no code or art copied from the game or from other mods
- Contributions are under the same license as the mod

## License

Copyright (C) 2026 skaraam

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the [GNU General Public License](LICENSE) for more details.
