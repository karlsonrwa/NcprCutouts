; ncpr_cutouts.il   version 1.0, 15.12.2026
;
; Authors: Karlson_RWA and Claude
; SPDX-License-Identifier: MIT (see the LICENSE file)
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
;                             cutouts, right above the stock Text item
;     skill NCPR_Cutouts()    the same; NCPR_Cutouts( 0.05) makes every circle 0.05
;                             wider per side, in user units
;     skill NCPR_List()       what is on the board now; changes nothing
;     skill NCPR_Audit()      the same as a property list (see NCPR_Audit below)
;     skill NCPR_Delete()     delete the circles of the group and the group itself
; A run is one undo step, and all circles of all runs are one group, NCPR_CUTOUTS:
; Ctrl+Z, NCPR_Delete(), or Find Filter = Groups, pick a circle, Delete.
;
; Every run checks the group before it draws. A circle dragged off its hole,
; stretched to a wrong radius, or doubled would put a wrong hole into the 3D model,
; which is worse than none: such circles are named in the console and deleted. A
; correct circle on a hole but outside the group is taken into the group, not drawn
; again. Any other shape of the CUTOUT layer outside the group whose centre is on a
; mill-tab hole - a second circle, or one of a wrong radius - is named and deleted the
; same way. A shape of the layer on no mill-tab hole (a cutout of your own) is never
; touched, nor is anything in the group that is not a shape of the CUTOUT layer. When
; the mill tabs are gone, the circles the group still holds are deleted. So a run ends
; with exactly one correct circle per hole. Centres and radii match within NCPR_Tol,
; never finer than one database unit: a 2-decimal design stores a radius of 0.275 as
; 0.28, and that still counts as right. Vias and circles are found whether their
; layers are visible or not, and visibility is left as it is.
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
;
; Not supported: a hole that is not one round drill at the via's centre - a slot, a
; square drill, a multi-drill, a drill offset from the via - gets no circle, since a
; round one would be a wrong hole; the run names it and goes on.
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
;    headless inserts the menu item too.
;
; History
;   1.0  (2026-12-15) the standalone version of ncpr_cutouts 1.6 of the ESKD_TEXT
;        repository; unlike 1.6, a hole that is not one round drill at the via's
;        centre gets no circle (1.6 drew one of its drillDiameter)

NCPR_ScriptVersion = "1.0"		; plain assignment: a reload must report the version it loaded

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

procedure( _NCPRSamePoint( p1 p2)
	let( (tol)
		tol = _NCPRTol()
		(abs( xCoord( p1) - xCoord( p2)) <= tol) && (abs( yCoord( p1) - yCoord( p2)) <= tol)
	)
)

procedure( _NCPRSameLen( f1 f2)
	abs( f1 - f2) <= _NCPRTol()
)

; The radius of a circular shape: from its one circular segment when it has one, else from
; its box.
procedure( _NCPRShapeR( o_shape)
	let( (segs bb)
		segs = o_shape->segments
		if( segs && !cdr( segs) && (car( segs)->objType == "arc") && car( segs)->isCircle
		then car( segs)->radius
		else
			bb = o_shape->bBox
			(xCoord( cadr( bb)) - xCoord( car( bb))) / 2.0
		)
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

; Every via whose padstack name matches NCPR_PadRex, visible or not: axlAddSelectAll
; alone sees only what the colour settings show, "INVISIBLE" in ?enabled lifts that. The
; filter set here is SKILL's own - the user's Find Filter is not touched. The select set
; is left empty.
procedure( _NCPRFindVias()
	let( (sel)
		axlClearSelSet()
		axlSetFindFilter( ?enabled list( "NOALL" "VIAS" "INVISIBLE") ?onButtons list( "NOALL" "VIAS"))
		axlAddSelectAll()
		sel = axlGetSelSet()
		axlClearSelSet()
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
		when( old  axlAddSelectObject( old))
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
;	 ->resized	group cutouts on a hole but with a wrong radius
;	 ->dupe		group cutouts doubling a hole already covered
;	 ->adopt	correct circles on the layer that are NOT in the group
;	 ->outside	other shapes on the layer, NOT in the group, centred on a milltab hole:
;				a second circle on a covered hole, or a wrong radius (removed like ->stray)
;	 ->missing	vias that have no correct circle at all
;	 ->foreign	group members that are not shapes on the CUTOUT layer (left alone)
;============================================================================

procedure( NCPR_Audit( @optional (oversize NCPR_Oversize))
	let( (vias members layer v wantR gotR (covered nil) (r ncons(nil)))
		vias    = _NCPRFindVias()
		members = _NCPRGroupShapes()
		layer   = _NCPRLayerShapes()
		r->good = nil  r->stray = nil  r->resized = nil
		r->dupe = nil  r->adopt = nil  r->missing = nil  r->outside = nil
		r->foreign = setof( m _NCPRGroupMembers() !_NCPRIsCutout( m))

; --- group cutouts: on a hole? not taken already? right size?
		foreach( s members
			v = _NCPRViaUnder( s vias)
			cond(
				( null(v)			r->stray = cons( s r->stray))
				( memq( v covered)	r->dupe  = cons( s r->dupe))
				( t
					wantR = _NCPRWantR( v oversize)
					gotR  = _NCPRShapeR( s)
					if( wantR && _NCPRSameLen( gotR wantR)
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
					gotR  = _NCPRShapeR( s)
					if( and( null( memq( v covered)) _NCPRSameLen( gotR wantR))
						then
							r->adopt = cons( s r->adopt)
							covered  = cons( v covered)
						else r->outside = cons( s r->outside)
		)	)	)	)

; --- vias left without a correct circle
		r->missing = setof( v vias null( memq( v covered)))
		r
	)
)


;============================================================================
;  report - what is on the board right now (changes nothing, visibility included)
;============================================================================

procedure( NCPR_List()
	let( (a vias)
		vias = _NCPRFindVias()
		a    = NCPR_Audit()
		printf( "\n=== ncedit milltab vias: %d ===\n", length(vias))
		foreach( v vias
			printf( "  %-20s @ %-18L  drill=%L  hole=%L\n",
					v->name, v->xy,
					(v->definition && v->definition->drillDiameter),
					(v->definition && v->definition->holeType))
		)
		printf( "=== group '%s': %s ===\n",
				NCPR_GroupName, if( _NCPRFindGroup() "exists" "not created yet"))
		printf( "  in place      : %d\n", length(a->good))
		printf( "  moved away    : %d\n", length(a->stray))
		printf( "  wrong radius  : %d\n", length(a->resized))
		printf( "  duplicated    : %d\n", length(a->dupe))
		printf( "  to be adopted : %d\n", length(a->adopt))
		printf( "  bad, outside  : %d (not in the group, on a hole)\n", length(a->outside))
		printf( "  missing       : %d\n", length(a->missing))
		printf( "  not cutouts   : %d (left alone)\n\n", length(a->foreign))
		foreach( s a->stray
			printf( "  ! moved       : @ %L  r=%L\n", axlMidPointLine(s->bBox), _NCPRShapeR(s)))
		foreach( s a->resized
			printf( "  ! wrong radius: @ %L  r=%L\n", axlMidPointLine(s->bBox), _NCPRShapeR(s)))
		foreach( s a->dupe
			printf( "  ! duplicate   : @ %L  r=%L\n", axlMidPointLine(s->bBox), _NCPRShapeR(s)))
		foreach( s a->outside
			printf( "  ! outside     : @ %L  r=%L\n", axlMidPointLine(s->bBox), _NCPRShapeR(s)))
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
	prog( (vias v a mark grp bad r path res made killed skipped fresh)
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

; --- complain loudly: a cutout in the wrong place is worse than none at all
		foreach( s a->stray
			printf( "!WARNING - a cutout of group '%s' sits at %L with no milltab hole under it (moved?).\n",
					NCPR_GroupName, axlMidPointLine(s->bBox)))
		foreach( s a->resized
			printf( "!WARNING - a cutout of group '%s' at %L has radius %L (resized?).\n",
					NCPR_GroupName, axlMidPointLine(s->bBox), _NCPRShapeR(s)))
		foreach( s a->dupe
			printf( "!WARNING - a second cutout of group '%s' on the hole at %L.\n",
					NCPR_GroupName, axlMidPointLine(s->bBox)))
		foreach( s a->outside
			v = _NCPRViaUnder( s vias)
			printf( "!WARNING - a shape outside group '%s' on the hole at %L has radius %L (the hole needs %L%s).\n",
					NCPR_GroupName, axlMidPointLine(s->bBox), _NCPRShapeR(s), _NCPRWantR( v oversize),
					if( _NCPRSameLen( _NCPRShapeR(s) _NCPRWantR( v oversize)) ", and it has its cutout already" "")))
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

; --- draw the missing ones: unfilled, no edge width - the only kind the CUTOUT layer takes
		foreach( v a->missing
			r = _NCPRWantR( v oversize)
			if( null(r)
				then
					printf( "!WARNING - %s @ %L: hole %L, drill %L - not one round drill at the via's centre, so no circle; skipped.\n",
							v->name, v->xy, (v->definition && v->definition->holeType),
							(v->definition && v->definition->drillDiameter))
					skipped = skipped + 1
				else
					path = axlPathStartCircle( list(v->xy r) 0.0)
					res  = and( path axlDBCreateShape( path nil NCPR_CutLayer nil nil))
					if( res
						then
							made  = made + 1
							fresh = cons( car(res) fresh)
						else
							printf( "!WARNING - could not create a circle at %L r=%L.\n", v->xy, r)
							skipped = skipped + 1
		)	)	)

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
; fallback for cutouts made before the grouping existed: match by position
		unless( grp
			let( (vias)
				vias = _NCPRFindVias()
				kill = setof( s _NCPRLayerShapes() _NCPRViaUnder( s vias))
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
