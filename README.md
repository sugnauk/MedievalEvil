# Medieval Evil
An original isometric medieval crime sandbox built in Godot 4.3.

**Play:** https://sugnauk.github.io/MedievalEvil/  
**Build status:** https://github.com/sugnauk/MedievalEvil/actions

## Campaign
Start in Old Town. Visit the Market contract board, or explore and steal valuables. Eight progressively harder contracts culminate in the King. Completing the campaign unlocks repeatable contracts. Return to the safehouse with low heat to bank rewards and restore health. Capture loses unbanked loot and up to 25 banked gold; campaign progress and purchases persist.

## Controls
- WASD: camera-relative movement
- Shift: sprint (uses stamina)
- Ctrl: dodge
- Space: melee attack
- F: timed parry
- E: interact with nearby locations, stashes and disguises
- Q / Tab: rotate camera
- M: zoom out for city overview
- Esc: menu
- R: return to safehouse / restart current attempt
- 1: original outfit; 2–5: change to unlocked outfits near the safehouse while safe

## World
Six districts: Old Town, Market, Palace, Abbey, Barracks and Docks. Guards patrol, investigate and pursue using grid-based navigation. Disguises affect restricted-area access. Day/night changes guard visibility; city events alter local detection. Citizens flee nearby incidents. High heat attracts elite reinforcements.

Spend banked gold at the fence on blade, armour and boot upgrades. The healer offers paid recovery. Saves use Godot's user:// storage (browser persistence depends on browser settings).

## Development
Open project.godot in Godot 4.3 and press F5. No external assets. GitHub Actions downloads the matching editor/templates, checks scripts, runs a startup smoke test and exports a single-threaded Web build for Pages.

## Known limitations
This is an expanded gameplay alpha, not a release-ready commercial game. Art is original procedural blockout geometry, not finished pixel-art models. NPC routines, combat, target behaviour, city events and disguise permissions are simplified. There are no enterable interiors, parkour, faction diplomacy, audio or mobile controls yet. Manual browser gameplay testing is still required.
