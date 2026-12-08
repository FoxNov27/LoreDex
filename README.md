# LoreDex (WoW 1.12.1 / OctoWoW)

A Pokédex-inspired collection and reference addon for all world-placed lore books, memorial plaques, and readable objects in World of Warcraft 1.12.1 (including OctoWoW / TurtleWoW custom objects).

## Features
- **Blind Discovery System:** Undiscovered books appear as `???` and are automatically recorded with their zone, coordinates, discovery date, and full page content upon first interaction.
- **Native QuestLog Design:** Replicates the authentic Vanilla QuestLog layout featuring collapsible categories (`[+]`/`[-]`), status filters (*All*, *Found*, *Unknown*), and a discovery counter.
- **Custom Book Scraper & Export:** Newly discovered custom books are automatically filed and can be exported via `/ld export` as ready-to-use Lua entries for `Database.lua`.

## Slash Commands
- `/ld` or `/loredex` – Toggles the LoreDex window.
- `/ld export` – Opens the export window for newly discovered custom books.

## Installation
1. Download the repository and copy the `LoreDex` folder into `Interface\AddOns\`.
2. Make sure the folder is named exactly `LoreDex` (not `LoreDex-main`).
