# ncpr_cutouts

A SKILL add-on for Allegro PCB Editor that draws a cutout over every
break-away tab hole that the Productivity Toolbox module NC Panel Route
(`tbx ncedit`) puts on a panel, so that a 3D export of the panel shows the
tabs perforated.

**Why.** NC Panel Route places the separation holes as vias of padstacks
named `MILLTAB_HOLE_<size>`, and soldermask covers them. A 3D export does not
cut such holes, so the mechanical model gets solid tabs.

**What it does.** Over each of these vias it draws an unfilled circle on
`BOARD GEOMETRY/CUTOUT`, with the finished drill diameter of the padstack.
A hole that is not one round drill at the via's centre (a slot, a square
drill, a multi-drill, an offset drill) gets no circle and is named in the
console. Two vias on one point are one hole: it gets the circle of the
wider drill, or none if one of them is not one round drill. All the circles
are kept in one group, `NCPR_CUTOUTS`. Every run checks the layer first: a
shape of the group on no tab hole is removed as moved away, and so is any
shape on a round tab hole that is not its right circle (the wrong radius, a
second circle, a shape that is not a circle at all), each named in the
console; a correct circle outside the group is taken into it; then the
missing circles are drawn. Shapes of that layer outside the group which sit
on no tab hole are never touched, and layer visibility is not changed.

**Use.** Add one line to `allegro.ilinit`:

    load("C:\\path\\to\\ncpr_cutouts.il")

Then choose Add > NC Panel Route cutouts, or type `add ncpr cutouts`; a run
of the command is one undo step. Allegro empties the select set when the
command starts, as it does for an empty command registered the same way;
the calls typed as `skill ...` leave it as it was. `skill NCPR_List()`
prints what is on the board without changing it, the holes that get no
circle apart from the missing circles; `skill NCPR_Delete()` removes every
shape of that layer in the group, the circles and any other put into it,
then the group (with no group, every circle centred on a tab hole). A call
typed as `skill ...` is not an undo step: Ctrl+Z does not take it back, and
after one, even `skill NCPR_List()`, Ctrl+Z no longer takes back the run of
the command before it. The settings (`NCPR_Oversize`, `NCPR_Tol`,
`NCPR_FixStrays`, `NCPR_Adopt`, ...) are at the top of the file; each load
sets them back, so set your own after the `load` line. Write decimals with
a point: `NCPR_Oversize = 0,05` is read as 0, without a word.

Tested without a window in Allegro 24.1 and 25.1. Not affiliated with
Cadence. MIT licence.
