; ncpr_cutouts.il   version 1.3, 15.12.2026
;
; Authors: Karlson_RWA and Claude
; SPDX-License-Identifier: MIT
; The licence text is the LICENSE file of the repository.
;
; For Allegro PCB Editor. Tested in 24.1 and 25.1, without a window.
;
; What it does. The TBX toolbox command NC Panel Route (tbx ncedit) adds break-away
; mill tabs to a panel and drills their separation holes as vias of padstacks named
; MILLTAB_HOLE_<size>. Soldermask covers those holes, so a 3D export leaves them out
; and the mechanical side gets a panel with solid tabs. This file draws an unfilled
; circle in BOARD GEOMETRY/CUTOUT over every such hole, of the finished drill
; diameter of its padstack, so that the 3D export cuts the holes.
;
; Install: one line in allegro.ilinit,
;     load("<folder>/ncpr_cutouts.il")
; or the same in the Allegro command line:  skill load("<folder>/ncpr_cutouts.il")
; Nothing else needs to sit beside the file. Loading it again (after an edit, say)
; replaces the code; no restart is needed.
;
; Use:
;     add ncpr cutouts        the command; also the menu item Add - NC Panel Route
;                             cutouts, inserted right above the stock Text item (what
;                             another file inserts there later comes between). A run of
;                             the command is one undo step: Ctrl+Z takes it back whole,
;                             unless a call was typed as skill ... after it (below)
;     skill NCPR_List()       what is on the board now; changes nothing, the select
;                             set included
;     skill NCPR_Audit()      the same as a property list (see NCPR_Audit below)
;     skill NCPR_Delete()     delete every shape of the CUTOUT layer in the group - its
;                             circles and any other put into it - and the group itself;
;                             anything else in the group stays
;     skill NCPR_Cutouts()    a run, as the command makes it; NCPR_Cutouts( 0.05) makes
;                             every circle 0.05 wider per side, in user units
; What is typed as skill ... is no undo step: Allegro's skill command records none, so
; Ctrl+Z does not take back NCPR_Cutouts() or NCPR_Delete() typed that way. Nor does
; Ctrl+Z reach past such a call: after one - skill NCPR_List() or skill 1+1 alike - it
; no longer takes back the run of the command before it, not even twice (all measured
; without a window in 24.1 and 25.1). For wider circles that Ctrl+Z can take back, set
; NCPR_Oversize and run the command. All circles of all runs are one group,
; NCPR_CUTOUTS; to remove them: NCPR_Delete(), or Find Filter = Groups, pick a
; circle, Delete. Without the group - circles drawn before there was one -
; NCPR_Delete() deletes every circle of the CUTOUT layer centred on a mill-tab hole,
; whoever drew it; a shape that is not a circle stays.
;
; Every run checks the group before it draws. A circle dragged off its hole,
; stretched to a wrong radius, or doubled would put a wrong hole into the 3D model,
; which is worse than none: such circles are named in the console and deleted, and so
; are a shape of the group that is not a circle and a circle of the group on a hole
; that gets none (see "Not supported"). A correct circle on a hole but outside the
; group is taken into the group, not drawn again. Any other shape of the CUTOUT layer
; outside the group whose centre is on a mill-tab hole - a second circle, one of a
; wrong radius, a square - is named and deleted the same way. A shape of the layer
; outside the group on no mill-tab hole (a cutout of your own) is never touched, nor is
; one outside the group on a hole that gets no circle, nor anything in the group that
; is not a shape of the CUTOUT layer. A shape of the layer in the group counts as one of
; its cutouts, whoever drew it: on no hole, it is deleted as moved away. When the mill
; tabs are gone, the circles the group still holds are deleted. Two mill-tab vias on
; one point are one hole: it gets the circle of the widest round drill there, or none
; when one of them is not one round drill, in whatever order the database answers
; them. So a run ends with exactly one correct circle on each hole that gets one. A
; circle is a shape whose every segment is an arc of one centre and one radius. Centres
; and radii match within NCPR_Tol, never finer than one database unit: a 2-decimal
; design stores a radius of 0.275 as 0.28, and that still counts as right. Vias and
; circles are found whether their layers are visible or not, and visibility is left as
; it is. Called from SKILL, or typed as skill ..., a run, NCPR_List and the others
; leave the select set as it was, a group selected as a whole included, but for what
; they delete. Starting the command - the menu item, or add ncpr cutouts - empties it:
; Allegro does that for a command of the interactive kind, which a command must be to
; be one undo step; an empty command registered the same way empties it too, one of
; the general kind does not (measured without a window in 24.1 and 25.1).
;
; Settings - globals, set back to these values each time the file loads, so set
; them after the load line:
;     NCPR_CutLayer   "BOARD GEOMETRY/CUTOUT"   where the circles go
;     NCPR_GroupName  "NCPR_CUTOUTS"            the one group for all of them
;     NCPR_Oversize   0.0                       extra radius per side, user units
;     NCPR_FixStrays  t                         nil = only name bad circles, keep them
;     NCPR_Adopt      t                         nil = leave correct ungrouped circles out
;     NCPR_Tol        0.001                     centre and radius tolerance, user units
;     NCPR_PadRex     "^MILLTAB_HOLE"           which padstack names are mill-tab holes
; Write a decimal with a point: NCPR_Oversize = 0,05 is read as 0, without a word.
;
; Not supported: a hole that is not one round drill at the via's centre - a slot, a
; square drill, a multi-drill, a drill offset from the via, or any of these on the point
; of a round one - gets no circle, since a round one would be a wrong hole; the run
; names it and goes on, and NCPR_List counts it apart from the missing circles.
;
; For whoever edits the code - found the hard way, keep it in mind before changing:
;  - BOARD GEOMETRY/CUTOUT takes no lines (SPMHDB-183), so the circle is a shape, not
;    axlDBCreateCircle; no filled shapes either (SPMHDB-185); and a circle with an
;    edge width is not created at all (measured in 24.1 and 25.1), so the edge is 0;
;  - the group is looked up with axlSelectByName: the design's ->groups, once read,
;    does not show a group made later in the same transaction, and a shape's ->groups
;    is nil; axlDBFindByName finds no groups (measured in 24.1 and 25.1);
;  - axlAddSelectAll sees only what is visible unless the find filter's ?enabled
;    list has "INVISIBLE";
;  - axlDBGetShapes prints a warning for a layer that does not exist and answers the
;    shapes of every subclass for a class name (measured in 24.1 and 25.1), hence
;    axlIsLayer before it;
;  - a slot answers its width as drillDiameter - not 0, as the database types page of
;    the SKILL reference says - and holeType "oval slot" or "rectangle slot"; a square
;    drill answers its side, a multi-drill one drill of its grid (measured in 24.1 and
;    25.1): so the hole type, multiDrillData and drillOffset decide whether a circle is
;    drawn, not the diameter alone;
;  - return() only inside a prog of the same procedure: inside a let it raises, or,
;    called from someone else's prog, silently leaves that one;
;  - an Allegro without a window still has its menu: axlUIMenuFind, axlUIMenuInsert
;    and axlUIMenuDump work there (measured in 24.1 and 25.1), so loading the file
;    headless inserts the menu item too;
;  - an object deleted while selected leaves the select set by itself (measured in
;    24.1 and 25.1), so a select set put back before a run deletes holds nothing
;    deleted afterwards; axlAddSelectObject puts back a line or a shape after the find
;    filter was set to vias only, but a group selected as a whole only under a filter
;    of groups alone - under vias only it adds nothing, under "ALLTYPES" the group's
;    members (measured in 24.1 and 25.1), hence _NCPRPutBack;
;  - a function typed as skill ... is no undo step, a command registered with ?undo t
;    is one (measured in 24.1 and 25.1), and after a typed one undo no longer reaches
;    the run of the command before it (measured without a window in 24.1 and 25.1, with
;    skill 1+1 too); ?undo works for the interactive kind only (the SKILL reference,
;    axlCmdRegister), and starting such a command empties the select set, a general
;    one keeps it (measured without a window in 24.1 and 25.1).
;
; History
;   1.0  (2026-12-15) the standalone version of ncpr_cutouts 1.6 of the ESKD_TEXT
;        repository; unlike 1.6, a hole that is not one round drill at the via's
;        centre gets no circle (1.6 drew one of its drillDiameter)
;   1.1  (2026-12-15) after the first acceptance round: a shape that is not a circle
;        is never taken for a correct cutout (1.0 took a square the drill's width for
;        one); two mill-tab vias on one point get one circle (1.0 replaced one at
;        every run); a circle of the group on a hole that gets none is named for that,
;        not as resized; the select set is put back; NCPR_Delete without the group
;        deletes circles only; the header says what typed skill calls cannot undo
;   1.2  (2026-12-15) after the second acceptance round: two vias on one point are one
;        hole by what is drilled there, not by the order they are found in - no circle
;        when one is not one round drill, else the circle of the widest drill (1.1 took
;        the first via found, and its message promised a circle to a slot); NCPR_List
;        and NCPR_Audit count a hole that gets no circle apart from the missing ones;
;        the header and README say what a shape in the group on no hole gets and that
;        starting the command empties the select set
;   1.3  (2026-12-15) after the third acceptance round: a group selected as a whole
;        stays selected after NCPR_List, NCPR_Audit and a run (1.2 dropped it from the
;        select set); the header and README say that NCPR_Delete deletes every shape of
;        the layer in the group, not only its circles, and that after a call typed as
;        skill ... Ctrl+Z no longer takes back the run of the command before it

NCPR_ScriptVersion = "1.3"		; plain assignment: a reload must report the version it loaded

;---- menu parameters
defvar( NCPR_CommandName	"add ncpr cutouts")
defvar( NCPR_CommandVisible	"NC Panel Route cutouts")

;---- user settings
defvar( NCPR_CutLayer		"BOARD GEOMETRY/CUTOUT")	; where the circles go
defvar( NCPR_GroupName		"NCPR_CUTOUTS")				; one group for all of them
defvar( NCPR_Oversize		0.0)						; extra radius per side, user units
defvar( NCPR_FixStrays		t)							; t = delete bad cutouts, nil = only report
defvar( NCPR_Adopt			t)							; t = pull correct ungrouped circles into the group
defvar( NCPR_Tol			0.001)						; centre/radius match tolerance, never finer than the database
defvar( NCPR_PadRex			"^MILLTAB_HOLE")			; ncedit padstack prefix


;============================================================================
;  helpers
;============================================================================

; One database unit in design units: 1e-4 on a 4-decimal mm design, 0.01 on a
; 2-decimal one. axlDBGetDesignUnits answers (units accuracy dbuperuu); the accuracy
; alone is not enough - the reference's own example is ("microns" 4 2000).
procedure( _NCPRDbUnit()
	1.0 / caddr( axlDBGetDesignUnits())
)

; The match tolerance: NCPR_Tol, but never finer than the database can store - a length
; rounded to the grid is off by up to half a unit, and a radius taken from the two
; rounded sides of a box by up to a whole one.
procedure( _NCPRTol()
	max( float( NCPR_Tol) _NCPRDbUnit())
)

; tol: _NCPRTol() unless the caller has it already (it asks the design for its units)
procedure( _NCPRSamePoint( p1 p2 @optional (tol _NCPRTol()))
	(abs( xCoord( p1) - xCoord( p2)) <= tol) && (abs( yCoord( p1) - yCoord( p2)) <= tol)
)

procedure( _NCPRSameLen( f1 f2)
	abs( f1 - f2) <= _NCPRTol()
)

; The radius of a shape that is a circle - every segment an arc of one centre and one
; radius: Allegro draws a circle as one arc, but two halves make one too - or nil for
; any other shape. A square as wide as the drill is no cutout for a round hole, though
; its box is that of the circle (1.0 took the half width of the box for a radius).
procedure( _NCPRCircleR( o_shape)
	let( (segs a)
		segs = o_shape->segments
		a = car( segs)
		when( segs && forall( sg segs sg->objType == "arc")
				&& forall( sg cdr( segs) _NCPRSamePoint( sg->xy a->xy) && _NCPRSameLen( sg->radius a->radius))
			a->radius
		)
	)
)

; "r=0.3", or "not a circle": how the console names a shape it reports
procedure( _NCPRRText( o_shape)
	let( (r)
		r = _NCPRCircleR( o_shape)
		if( r sprintf( nil "r=%L" r) "not a circle")
	)
)

; The radius this via's cutout must have: half the finished drill plus the oversize - or
; nil when the hole is not one round drill at the via's centre, as a circle would be a
; wrong hole there (see the notes at the top).
procedure( _NCPRWantR( o_via @optional (oversize NCPR_Oversize))
	let( (def d off)
		def = o_via->definition
		d   = and( def def->drillDiameter)
		off = and( def def->drillOffset)
		if( d && d > 0.0 && def->holeType == "circle_drill" && null( def->multiDrillData)
				&& (null( off) || (xCoord( off) == 0.0 && yCoord( off) == 0.0))
		then float(d) / 2.0 + float(oversize)
		else nil)
	)
)

; the via sitting under a shape's centre, or nil
procedure( _NCPRViaUnder( o_shape l_vias)
	let( (c)
		c = axlMidPointLine( o_shape->bBox)
		car( setof( v l_vias _NCPRSamePoint( v->xy c)))
	)
)

; One via per hole. Two mill-tab vias on one point drill one hole; a circle for each
; would be a second circle on it, which the next run deletes and draws again, run after
; run (1.0 did). The via that stands for the hole is chosen by what is drilled there, not
; by the order the database answers the vias in (1.1 took the first found): one that is
; not one round drill, if there is one - the hole then gets no circle, a round one would
; be a wrong hole - else the widest round drill, which is the hole. Answers
; ( l_holes l_twins ): the vias that stand for a hole each, and ( via its_hole ) pairs.
procedure( _NCPRHoles( l_vias)
	let( (tol points pt rep holes twins)
		tol = _NCPRTol()
; the vias of each point, in the order found; a via joins the point of the first via
; of a point it is within tol of
		foreach( v l_vias
			pt = car( exists( q points _NCPRSamePoint( car( q)->xy v->xy tol)))
			if( pt
			then nconc( pt list( v))
			else points = cons( list( v) points))
		)
		foreach( q reverse( points)
			rep = car( setof( v q null( _NCPRWantR( v 0.0))))
			unless( rep
				rep = car( q)
				foreach( v cdr( q)
					when( _NCPRWantR( v 0.0) > _NCPRWantR( rep 0.0)  rep = v)))
			holes = cons( rep holes)
			foreach( v q  unless( eq( v rep)  twins = cons( list( v rep) twins)))
		)
		list( reverse( holes) reverse( twins))
	)
)

procedure( _NCPRLayerOk()
	if( axlIsLayer( NCPR_CutLayer)
	then t
	else
		printf( "!ERROR - layer '%s' does not exist.\n", NCPR_CutLayer)
		nil
	)
)


;============================================================================
;  find - by the database, not by what the colour settings show
;============================================================================

; Put a select set back as it was. axlAddSelectObject puts back a via, a line or a shape
; after the find filter was set to vias only, but a group selected as a whole only under
; a filter of groups alone: under vias only or "NOALL" it adds nothing, under "ALLTYPES"
; the group's members (measured in 24.1 and 25.1). So the other objects go back under
; the vias-only filter, then the groups under one of groups alone - SKILL's own filters
; both; the user's Find Filter is not touched.
procedure( _NCPRPutBack( l_sel)
	let( (grps rest)
		grps = setof( o l_sel o->objType == "group")
		rest = setof( o l_sel o->objType != "group")
		when( rest
			axlSetFindFilter( ?enabled list( "NOALL" "VIAS" "INVISIBLE") ?onButtons list( "NOALL" "VIAS"))
			axlAddSelectObject( rest))
		when( grps
			axlSetFindFilter( ?enabled list( "NOALL" "GROUPS") ?onButtons list( "NOALL" "GROUPS"))
			axlAddSelectObject( grps))
	)
)

; Every via whose padstack name matches NCPR_PadRex, visible or not: axlAddSelectAll
; alone sees only what the colour settings show, "INVISIBLE" in ?enabled lifts that. The
; filter set here is SKILL's own - the user's Find Filter is not touched. The select set
; is put back as it was (1.0 left it empty, NCPR_List too).
procedure( _NCPRFindVias()
	let( (was sel)
		was = axlGetSelSet()
		axlClearSelSet()
		axlSetFindFilter( ?enabled list( "NOALL" "VIAS" "INVISIBLE") ?onButtons list( "NOALL" "VIAS"))
		axlAddSelectAll()
		sel = axlGetSelSet()
		axlClearSelSet()
		_NCPRPutBack( was)
		setof( v sel
			stringp( v->name) && rexMatchp( NCPR_PadRex upperCase( v->name))
		)
	)
)

; Every shape on the CUTOUT layer, visible or not.
procedure( _NCPRLayerShapes()
	if( axlIsLayer( NCPR_CutLayer) axlDBGetShapes( NCPR_CutLayer) nil)
)

; The group (any case of its name), or nil, asked of the database each time.
; axlSelectByName also SELECTS what it finds, so the select set is put back as it was.
procedure( _NCPRFindGroup()
	let( (old r)
		old = axlGetSelSet()
		r = car( errset( axlSelectByName( "GROUP" NCPR_GroupName)))
		axlClearSelSet()
		_NCPRPutBack( old)
		car( r)
	)
)

; a cutout this script could have made: a shape on the CUTOUT layer
procedure( _NCPRIsCutout( o)
	stringp( o->layer) && (upperCase( o->layer) == upperCase( NCPR_CutLayer))
		&& member( o->objType '("shape" "polygon")) && t
)

procedure( _NCPRGroupMembers()
	let( (grp)
		grp = _NCPRFindGroup()
		if( grp then car( errset( grp->groupMembers)) else nil)
	)
)

procedure( _NCPRGroupShapes()
	setof( m _NCPRGroupMembers() _NCPRIsCutout( m))
)


;============================================================================
;  audit - sort every circle on the layer into one of these buckets
;
;  Returns a disembodied property list:
;	 ->good		group cutouts that sit on a hole with the right radius
;	 ->stray	group cutouts with no milltab hole under them (moved away)
;	 ->resized	group cutouts on a hole but of a wrong radius, not a circle, or on a
;				hole that gets no circle (not one round drill)
;	 ->dupe		group cutouts doubling a hole already covered
;	 ->adopt	correct circles on the layer that are NOT in the group
;	 ->outside	other shapes on the layer, NOT in the group, centred on a milltab hole
;				that gets a circle: a second circle on a covered hole, a wrong radius,
;				a shape that is not a circle (removed like ->stray)
;	 ->missing	holes that get a circle and have no correct one (one via for each)
;	 ->unsupported	holes that get no circle: not one round drill at the via's centre
;				(one via for each; see "Not supported" at the top)
;	 ->foreign	group members that are not shapes on the CUTOUT layer (left alone)
;  A second via on the point of another is no hole of its own (see _NCPRHoles).
;============================================================================

procedure( NCPR_Audit( @optional (oversize NCPR_Oversize))
	let( (vias members layer v wantR gotR (covered nil) (r ncons(nil)))
		vias    = car( _NCPRHoles( _NCPRFindVias()))
		members = _NCPRGroupShapes()
		layer   = _NCPRLayerShapes()
		r->good = nil  r->stray = nil  r->resized = nil
		r->dupe = nil  r->adopt = nil  r->missing = nil  r->outside = nil  r->unsupported = nil
		r->foreign = setof( m _NCPRGroupMembers() !_NCPRIsCutout( m))

; --- group cutouts: on a hole? not taken already? right size?
		foreach( s members
			v = _NCPRViaUnder( s vias)
			cond(
				( null(v)			r->stray = cons( s r->stray))
				( memq( v covered)	r->dupe  = cons( s r->dupe))
				( t
					wantR = _NCPRWantR( v oversize)
					gotR  = _NCPRCircleR( s)
					if( wantR && gotR && _NCPRSameLen( gotR wantR)
						then
							r->good = cons( s r->good)
							covered = cons( v covered)
						else r->resized = cons( s r->resized)
		)	)	)	)

; --- shapes on the layer that are not ours: on no milltab hole - the user's, left alone;
; on a hole - a correct circle where the hole has none yet is adopted, anything else is bad.
; A hole that is not one round drill (a slot, say) gets no cutout from us, so what sits on it stays.
		foreach( s layer
			unless( memq( s members)
				v = _NCPRViaUnder( s vias)
				wantR = v && _NCPRWantR( v oversize)
				when( wantR
					gotR  = _NCPRCircleR( s)
					if( and( gotR null( memq( v covered)) _NCPRSameLen( gotR wantR))
						then
							r->adopt = cons( s r->adopt)
							covered  = cons( v covered)
						else r->outside = cons( s r->outside)
		)	)	)	)

; --- holes left without a correct circle, and holes that get none (1.1 counted those
; as missing too)
		r->missing     = setof( v vias _NCPRWantR( v oversize) && null( memq( v covered)))
		r->unsupported = setof( v vias null( _NCPRWantR( v oversize)))
		r
	)
)


;============================================================================
;  report - what is on the board right now (changes nothing, visibility included)
;============================================================================

procedure( NCPR_List()
	let( (a vias twins)
		vias = _NCPRFindVias()
		a    = NCPR_Audit()
		twins = cadr( _NCPRHoles( vias))
		printf( "\n=== ncedit milltab vias: %d ===\n", length(vias))
		foreach( v vias
			printf( "  %-20s @ %-18L  drill=%L  hole=%L\n",
					v->name, v->xy,
					(v->definition && v->definition->drillDiameter),
					(v->definition && v->definition->holeType))
		)
		when( twins
			printf( "  %d of them on the point of another: one hole with it\n", length( twins)))
		printf( "=== group '%s': %s ===\n",
				NCPR_GroupName, if( _NCPRFindGroup() "exists" "not created yet"))
		printf( "  in place      : %d\n", length(a->good))
		printf( "  moved away    : %d\n", length(a->stray))
		printf( "  wrong radius  : %d\n", length(a->resized))
		printf( "  duplicated    : %d\n", length(a->dupe))
		printf( "  to be adopted : %d\n", length(a->adopt))
		printf( "  bad, outside  : %d (not in the group, on a hole)\n", length(a->outside))
		printf( "  missing       : %d\n", length(a->missing))
		when( a->unsupported
			printf( "  no circle     : %d (not one round drill at the via's centre)\n", length(a->unsupported)))
		printf( "  not cutouts   : %d (left alone)\n\n", length(a->foreign))
		foreach( s a->stray
			printf( "  ! moved       : @ %L  %s\n", axlMidPointLine(s->bBox), _NCPRRText(s)))
		foreach( s a->resized
			printf( "  ! wrong radius: @ %L  %s\n", axlMidPointLine(s->bBox), _NCPRRText(s)))
		foreach( s a->dupe
			printf( "  ! duplicate   : @ %L  %s\n", axlMidPointLine(s->bBox), _NCPRRText(s)))
		foreach( s a->outside
			printf( "  ! outside     : @ %L  %s\n", axlMidPointLine(s->bBox), _NCPRRText(s)))
		a
	)
)


;============================================================================
;  create
;============================================================================

; prog, not let: the early exits return from THIS procedure. A return() inside a let has no
; prog of its own - it raises "can only be used within a prog", or, called from someone
; else's prog, silently leaves THAT one.
procedure( NCPR_Cutouts( @optional (oversize NCPR_Oversize))
	prog( (vias hv v a mark grp bad r path res made killed skipped fresh)
		made = 0  killed = 0  skipped = 0  fresh = nil
		unless( _NCPRLayerOk()  return( nil))

		vias = _NCPRFindVias()
		unless( vias
; no holes: nothing to make - but cutouts the group still holds now cut where nothing is
			unless( _NCPRGroupShapes()
				printf( "!WARNING - no ncedit milltab vias found. Run  skill NCPR_List()  to see why.\n")
				return( nil)
			)
			printf( "!WARNING - no ncedit milltab vias found, but group '%s' still holds cutouts.\n", NCPR_GroupName)
		)

		a   = NCPR_Audit( oversize)
		bad = append( a->stray append( a->resized append( a->dupe a->outside)))
; the vias that stand for a hole, as the audit took them: the messages below name the
; hole by these, not by a twin of another drill on its point
		hv  = _NCPRHoles( vias)

; --- two vias on one point: one hole (the audit counted one) - the circle of the widest
; round drill there, or none when a drill there is not one round drill (see _NCPRHoles)
		foreach( tw cadr( hv)
			cond(
				( null( _NCPRWantR( cadr( tw) oversize))
					printf( "!WARNING - %s @ %L sits on %s, which is not one round drill: the hole gets no circle.\n",
							car( tw)->name, car( tw)->xy, cadr( tw)->name))
				( equal( _NCPRWantR( car( tw) oversize) _NCPRWantR( cadr( tw) oversize))
					printf( "!NOTE - %s @ %L sits on another milltab via: one hole, one circle.\n",
							car( tw)->name, car( tw)->xy))
				( t
					printf( "!WARNING - %s @ %L sits on %s, of a wider drill: the hole gets the circle of %s.\n",
							car( tw)->name, car( tw)->xy, cadr( tw)->name, cadr( tw)->name))))

; --- complain loudly: a cutout in the wrong place is worse than none at all
		foreach( s a->stray
			printf( "!WARNING - a cutout of group '%s' sits at %L with no milltab hole under it (moved?).\n",
					NCPR_GroupName, axlMidPointLine(s->bBox)))
		foreach( s a->resized
			v = _NCPRViaUnder( s car( hv))
			cond(
				( null( _NCPRWantR( v oversize))
					printf( "!WARNING - a cutout of group '%s' at %L is on a hole that gets no circle (hole %L, drill %L).\n",
							NCPR_GroupName, axlMidPointLine(s->bBox), (v->definition && v->definition->holeType),
							(v->definition && v->definition->drillDiameter)))
				( null( _NCPRCircleR( s))
					printf( "!WARNING - a cutout of group '%s' at %L is not a circle.\n",
							NCPR_GroupName, axlMidPointLine(s->bBox)))
				( t
					printf( "!WARNING - a cutout of group '%s' at %L has radius %L (resized?).\n",
							NCPR_GroupName, axlMidPointLine(s->bBox), _NCPRCircleR(s)))
			)
		)
		foreach( s a->dupe
			printf( "!WARNING - a second cutout of group '%s' on the hole at %L.\n",
					NCPR_GroupName, axlMidPointLine(s->bBox)))
		foreach( s a->outside
			v = _NCPRViaUnder( s car( hv))
			if( _NCPRCircleR( s)
			then
				printf( "!WARNING - a shape outside group '%s' on the hole at %L has radius %L (the hole needs %L%s).\n",
						NCPR_GroupName, axlMidPointLine(s->bBox), _NCPRCircleR(s), _NCPRWantR( v oversize),
						if( _NCPRSameLen( _NCPRCircleR(s) _NCPRWantR( v oversize)) ", and it has its cutout already" ""))
			else
				printf( "!WARNING - a shape outside group '%s' on the hole at %L is not a circle (the hole needs radius %L).\n",
						NCPR_GroupName, axlMidPointLine(s->bBox), _NCPRWantR( v oversize))))
		when( a->foreign
			printf( "!NOTE - group '%s' also holds %d object(s) that are not cutouts; left alone.\n",
					NCPR_GroupName, length( a->foreign)))
		when( and( bad null( NCPR_FixStrays))
			printf( "           NCPR_FixStrays is nil, so they are left alone - fix them by hand.\n"))

		mark = axlDBTransactionStart()
		unless( mark
			printf( "!ERROR - cannot start a database transaction.\n")
			return( nil)
		)

; --- throw the bad ones out
		when( bad && NCPR_FixStrays
			axlDeleteObject( bad)
			killed = length(bad)
		)

; --- the holes that get no circle, named
		foreach( v a->unsupported
			printf( "!WARNING - %s @ %L: hole %L, drill %L - not one round drill at the via's centre, so no circle; skipped.\n",
					v->name, v->xy, (v->definition && v->definition->holeType),
					(v->definition && v->definition->drillDiameter))
			skipped = skipped + 1
		)

; --- draw the missing ones: unfilled, no edge width - the only kind the CUTOUT layer takes
		foreach( v a->missing
			r = _NCPRWantR( v oversize)
			path = axlPathStartCircle( list(v->xy r) 0.0)
			res  = and( path axlDBCreateShape( path nil NCPR_CutLayer nil nil))
			if( res
				then
					made  = made + 1
					fresh = cons( car(res) fresh)
				else
					printf( "!WARNING - could not create a circle at %L r=%L.\n", v->xy, r)
					skipped = skipped + 1
		)	)

; --- one group for every run: create it once, then keep adding to it
		when( NCPR_Adopt fresh = append( fresh a->adopt))
		when( fresh
			grp = _NCPRFindGroup()
			unless( grp
				grp = axlDBCreateGroup( NCPR_GroupName, "generic", nil)
				unless( grp
					printf( "!WARNING - could not create group '%s' - the cutouts would not be grouped.\n", NCPR_GroupName)
			)	)
			when( grp
				unless( axlDBAddGroupObjects( grp, fresh)
					printf( "!WARNING - could not add the new cutouts to group '%s'.\n", NCPR_GroupName)
		)	)	)

		axlDBTransactionCommit( mark)
		axlUIWUpdate( nil)

		printf( "ncpr cutouts:  created %d,  in place %d,  removed %d,  adopted %d,  skipped %d  ->  group %s\n",
				made, length(a->good), killed, if( NCPR_Adopt length(a->adopt) 0), skipped, NCPR_GroupName)
		return( made)
	)
)


;============================================================================
;  delete - the group's cutouts; anything else in the group stays, ungrouped
;============================================================================

procedure( NCPR_Delete()
	let( (grp kill mark n)
		grp  = _NCPRFindGroup()
		kill = _NCPRGroupShapes()
; fallback for cutouts made before the grouping existed: the circles centred on a milltab
; hole, whoever drew them; a shape that is not a circle is none of ours (1.0 deleted it)
		unless( grp
			let( (vias)
				vias = _NCPRFindVias()
				kill = setof( s _NCPRLayerShapes() _NCPRCircleR( s) && _NCPRViaUnder( s vias))
		)	)
		n = length(kill)
		if( n > 0 || grp
			then
				mark = axlDBTransactionStart()
				when( kill  axlDeleteObject( kill))
				when( grp errset( axlDBDisbandGroup( grp)))
				axlDBTransactionCommit( mark)
				axlUIWUpdate( nil)
				printf( "ncpr cutouts:  deleted %d shape(s)%s\n", n, if( grp "  (group disbanded)" ""))
			else
				printf( "ncpr cutouts:  nothing to delete.\n")
		)
		n
	)
)


;============================================================================
;  command, menu, load
;============================================================================

procedure( NCPR_start( @rest args)
	NCPR_Cutouts()
	t
)

; Is the menu item there? By its command, which is what axlUIMenuFind's second argument
; means, then by the label it shows, which needs 'displayText. Either lookup may raise
; when there is no menu. Without a window the lookup by label answers whatever the
; lookup before it answered (measured in 24.1 and 25.1), so there only the command counts.
procedure( _NCPRMenuFound( t_command t_label)
	let( (found)
		found = nil
		errset( found = axlUIMenuFind( nil t_command))
		unless( found
			errset( found = axlUIMenuFind( nil t_label 'displayText))
		)
		found && t
	)
)

; Insert the item (t_label t_command) just above the item that runs t_anchor, unless it
; is in the menu already: loading the file twice must not add it twice. t when it inserted.
; Without a window Allegro keeps one item per command anyway: a second axlUIMenuInsert
; of a command already in the menu adds no item, the one there takes the new label
; (measured in 24.1 and 25.1). What a window's menu does is not known.
procedure( _NCPRMenuInsert( t_anchor t_label t_command)
	prog( (q)
		when( _NCPRMenuFound( t_command t_label)  return( nil))
		q = nil
		errset( q = axlUIMenuFind( nil t_anchor))
		unless( q  return( nil))
		axlUIMenuInsert( q t_label t_command)
		return( t)
	)
)

; above the stock "Text" item of Add; as a 'menu trigger it brings the item back after
; a menu reload
procedure( NCPR_menuTrig1( t_menufile)
	_NCPRMenuInsert( "add text" NCPR_CommandVisible NCPR_CommandName)
)

; One line on load when this Allegro is not one the file was tested in. The list holds
; numbers, as axlVersion( 'version) returns them (24.1, 25.1).
procedure( _NCPRCheckAllegro( l_tested)
	let( (v)
		v = axlVersion( 'version)
		if( exists( x l_tested numberp( v) && (abs( v - x) < 0.001))
		then t
		else
			printf( "!WARNING - ncpr cutouts was tested in Allegro %s; this is %L.\n"
				buildString( foreach( mapcar x l_tested sprintf( nil "%g" x)) ", ") v)
			nil
		)
	)
)

axlCmdRegister( NCPR_CommandName 'NCPR_start ?cmdType "interactive" ?undo t)
NCPR_menuTrig1( "none")
; the 'menu trigger, registered once: the old registration goes first, axlTriggerSet
; warns "already registered" otherwise
errset( axlTriggerClear( 'menu 'NCPR_menuTrig1))
axlTriggerSet( 'menu 'NCPR_menuTrig1)
printf( "\n*** ncpr cutouts script  -  version %s  -  loaded ***\n\n" NCPR_ScriptVersion)
_NCPRCheckAllegro( '(24.1 25.1))
