# Michael Myers for Call of Duty 4

 ***ATTENTION: Requires GITHUB version for replaceFunc (will not work on current released codxe.xex)***

This mod turns Search and Destroy into a Michael Myers round. One player is picked as Myers, and the rest try to stay alive. Myers hunts them with a cleaver. Survivors spawn with fists and cannot damage players during the hunt.

When only one survivor remains, the game announces the 1v1 and enables team radar. The last survivor can kill Myers with a melee hit. If Myers wins the 1v1, the mode assigns the Myers role to the player recorded as Myers's first kill and moves the other Myers-side players back to the survivor side.

At the start of a round, Myers gets a short release countdown while survivors are held in place. The mode disables the bomb objectives and removes the normal Search and Destroy round, score, and time limits. It also uses a custom final killcam and post-round flow.

## Included files

- `mod.ff`, the compiled mod file
- `scripts/main.gsc`, round setup, Myers selection, grace period, and last-survivor logic
- `scripts/_hooks.gsc`, game hooks for damage, loadouts, teams, and round flow
- `scripts/_finalkillcam.gsc`, final killcam and intermission behavior
- `scripts/utils.gsc`, shared helper functions
- `maps/mp/gametypes/_rank.gsc`, the gametype override that starts the Myers scripts and handles rank/XP functions

## Gameplay dvars

Set these before the game starts. The script supplies the listed default when a dvar is unset.

| Dvar | Default | Effect |
| --- | ---: | --- |
| `m_graceperiod` | `15` | Seconds before Myers is released. Keep this above `0`; zero skips the release logic as well as the countdown. |
| `m_players_required` | `2` | Minimum number of active players needed before Myers selection begins. |
| `m_random_timer` | `15` | Seconds in the Myers selection countdown after enough players join. |
| `m_random_myers_each_game` | `0` | Set to `1` to choose a new Myers each game. At `0`, the selected player stays Myers between games unless they leave. |
| `mike_myers_team` | `axis` | Team used by the mode to identify Myers. Role assignment currently forces Myers onto Axis, so changing this may need matching script changes. |

For example, set `m_graceperiod 10` and `m_random_timer 5` to shorten the wait before play.

## Settings controlled by the script

The mode switches `g_gametype` to `sd` if needed. After prematch it sets the Search and Destroy time, round, win, and score limits to `0`, disables hardpoints, and changes the team names to Myers and Survivors. Those values are reset by the script, so edit `scripts/main.gsc` if you want different limits or team labels.

## Known Bugs
- Damage callbacks will need to be fixed to stop the weird death animation bug, I will push this eventually.
