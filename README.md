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
console. All the circles are kept in one group, `NCPR_CUTOUTS`. Every run
checks the layer first: a circle moved off its hole, a circle of the wrong
radius and a second circle on the same hole are reported and removed; a
correct circle outside the group is taken into it; then the missing circles
are drawn. One run is one undo step. Shapes of that layer which sit on no tab
hole are never touched, and layer visibility is not changed.

**Use.** Add one line to `allegro.ilinit`:

    load("C:\\path\\to\\ncpr_cutouts.il")

Then choose Add > NC Panel Route cutouts, or type `add ncpr cutouts`.
`skill NCPR_List()` prints what is on the board without changing it;
`skill NCPR_Delete()` removes the group's circles. The settings
(`NCPR_Oversize`, `NCPR_Tol`, `NCPR_FixStrays`, `NCPR_Adopt`, ...) are at the
top of the file; each load sets them back, so set your own after the `load`
line.

Tested without a window in Allegro 24.1 and 25.1. Not affiliated with
Cadence. MIT licence.
