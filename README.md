![Project Reverse](42/poster.png)

# Project Reverse

A mod for Project Zomboid Build 42.

*You died in the last city on Earth. You woke up in Kentucky on July 4, 1993, in someone else's body, with two lives in one mind.*

It adds a new occupation, the **Time Traveler**, with four traits that nobody else can have.

| Trait | What it does |
|---|---|
| Two Minds | You learn skills 1.5 times as fast, and zombies cause half the usual panic. But you are never quite content, and some nights bring bad dreams |
| Finally Understood | In dire need, your older self may send you a small package with what you need |
| Premonition | You sense zombies that sneak up on you. Once in a long while, a deadly attack misses. If you do die, your next Time Traveler is you again and remembers |
| Knowledge from the Future | You know every blueprint from the future that your other mods add, such as [Scrap Gadgets](https://github.com/skaraam/pz-scrap-gadgets) |

Every number is a sandbox setting.

## Requirements

- Project Zomboid 42.23.0 or newer
- Single-player

## Install

Copy this repository into `Zomboid/mods/ProjectReverse` in your user folder, so that the `42` folder is directly inside it. Then turn the mod on in the game.

## For mod authors

Your mod can add its own blueprints to Knowledge from the Future. Once all mods are loaded, call this for each recipe, with its name without the module:

```lua
Events.OnGameStart.Add(function()
    if ProjectReverse and ProjectReverse.addBlueprint then ProjectReverse.addBlueprint("MyRecipe") end
end)
```

## Where things are

| What | Where |
|---|---|
| Traits | `42/media/lua/shared/ProjectReverse` |
| Effects, warnings, options and debug menu | `42/media/lua/client/ProjectReverse` |
| Texts | `42/media/lua/shared/Translate` |
| Occupation and traits for the game | `42/media/scripts`, `42/media/registries.lua` |
