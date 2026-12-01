# Study materials

Things the researcher uses around a session. They are not part of the game.

## Questionnaires (`questionnaires/index.html`)

One offline page, opened in any browser (double-click the file). Fill it in right
after each level, on the study PC or a tablet next to it. Nothing is sent over the
network; answers stay in the browser until exported.

1. **Setup** (researcher): participant ID, department, level, level length,
   group number, and optionally the capture session ID and level run ID from
   the game's results screen or `manifest.json`. With the run ID the answers
   join the game logs exactly (without it the analysis takes the last run of
   that level for that department). Also: DYWA label condition, DLR-WAT
   language and which DLR-WAT scales to ask.
2. **DYWA** (Gampe, Hamann & Carstengerdes, 2026; DLR-IB-FL-BS-2026-89; GUI
   DOI 10.5281/zenodo.22890862). The participant draws one continuous workload
   curve over the level (y = 1 very low, 3 optimal, 5 very high; the x-axis
   shows only "Start of the level" and "End of the level", no minutes and no
   phases, as advised by Anja Gampe 06.11), then clicks on the curve to mark
   moments where workload went up or down and says what happened. The optimum
   is a dashed line with no coloured band around it (a band acts as a "norm"
   that biases the drawing; Anja Gampe 09.11). No example curve is shown.
   - **Label condition** (randomized by group, 06.11): `categories_and_text`
     offers the game-specific categories (`DYWA_CATEGORIES`) plus optional free
     text; `text_only` asks for free text only. With *By group* the page uses
     categories for odd group numbers and free text for even ones, so assign
     groups to sessions in a balanced way. Both conditions can also be forced.
     Pilots (advice 09.11): run the first groups with *Free text only* to see
     what players name on their own, then build less ambiguous categories from
     that. Categories that recur many times in a level ("many calls at once",
     "deadline running out") are hard to pin to one moment in time.
   - Saved: 101 curve points (`[progress, workload]`), the raw pen/mouse
     points, the annotations (`progress`, `workload`, `direction`,
     `categories`, `text`; `time_s` is only progress x level length),
     `label_condition`, `categories_offered`.
3. **DLR-WAT**, official wording and anchors: English (Brandenburger,
   Dressler & Grippenkoven, 2023, official English version) or German
   (Grippenkoven, Rodd & Brandenburger, 2018). Eight scales: a plain
   horizontal line with the anchor texts, centre = personal optimum. No
   numbers and no tick marks (09.11: answers cluster around ticks, so they act
   as a "norm"); the instruction sentence about the tick marks is left out. Information acquisition, knowledge retrieval, decision making,
   motor/physical, temporal demand and effort run 0-200 (100 = optimum, so
   underload and overload are both measurable). Frustration (100-200, 100 = not
   frustrated) and performance (0-100, 100 = very good) can only deviate in one
   direction; the page shows the form's note before them. Saved per scale: the
   value, `deviation_from_optimum` (value - 100), `items_asked`,
   `mental_workload_mean` (mean of the three mental scales, only when all three
   were asked) and `mean_of_asked`.
   - **Which scales** (06.11: primary dimensions every level, secondary only on
     some levels): tick the scales to ask under *DLR-WAT scales for this
     level*. Scales not asked are stored as missing, not as 100.

**In the game (01.12):** the game itself now asks DYWA and DLR-WAT after
every level run (`scripts/dywa_form.gd`, `scripts/dlr_wat_form.gd`), saved as
`<name>_level-<N>[_try-<k>]_survey.json` next to the level's files. Same
wording and scoring as this page, with Anja Gampe's advice of 19.11: tick marks
are shown but no scale has a mark until the player clicks; a small generic
example curve; free text only. This page stays as a fallback for sessions
outside the game; its default label condition is now *Free text only*.

The in-game NASA-TLX (after the last level) is unchanged. Anja's advice is to
pick one instrument; if the team settles on DLR-WAT, the in-game NASA-TLX can
be switched off in a later build.

**Temporal demand, English:** the official English anchors read "Too little
time / Optimal / Too much time", which puts the underload end ("too much
time") on the right, opposite to the other scales. Following Anja Gampe's
advice (09.11), the page uses the English translation of the German form
instead: hint and anchors in terms of underload / optimal / overload, like the
items before it (German: "Sehr stark unterbeansprucht / Optimal / Sehr stark
überbeansprucht"). So for every full scale, 0 = extreme underload and 200 =
extreme overload. The official English instruction has a typo ("asses"); the
page shows "assess".

Export with **Export all (JSON)** after each session and keep the file next to
the game's `research/` folder. **Export all (CSV)** gives one row per response
with the group, the DLR-WAT scores, the label condition and the DYWA curve at
every 10% of the level.

### Putting the DYWA curve on the level clock

Because the x-axis only shows start and end, a drawn point gives a share of the
level, not a time. `analysis/dywa_align.py` follows Anja Gampe's method: each
labelled event is pinned to the moment it really happened in the level, and the
curve between two pinned events is stretched or compressed to fit.

```bash
python analysis/dywa_align.py suggest --dywa answers.json --level <events.jsonl> [--level ...] --out dywa_anchors.csv
# open dywa_anchors.csv: check each label against the game log, edit or clear anchor_time_s
python analysis/dywa_align.py apply --dywa answers.json --anchors dywa_anchors.csv --level ... --out dywa_aligned.csv --plot dywa_figs
python analysis/run_analysis.py --level ... --dywa answers.json --dywa-anchors dywa_anchors.csv --out analysis_out
```

`suggest` pre-fills each label with the nearest game event of the same kind
(for example a blackout for "Storm, blackout or weather", an urgent or critical
own call for "Deadline running out"), keeping the labels in order. It is a
starting point only: matching a label to an event is the researcher's call,
and free-text labels only get suggestions from their direction. "Coordinating
with teammates" has no game event; use the text or the voice recording.

## Session protocol additions (client feedback 01.11)

- Record levels 1 and 2 as well as the hard levels: they are the low-load
  baseline for the per-player comparisons.
- Run Settings > Research > CHECK THIS STUDY PC on every PC before the session
  and keep the saved check. The `display` rows now also report the sampler rate
  and how well the sampled cursor matches the mouse events.
