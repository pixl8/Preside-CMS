<!---@feature admin and adhocTasks--->
<cfscript>
	activeTab    = prc.activeTab  ?: "running";
	taskCounts   = prc.taskCounts ?: {};
	canViewTasks = IsTrue( prc.canViewTasks ?: "" );
	tabs         = [
		  { id="running" , icon="fa-play"                 }
		, { id="queued"  , icon="fa-hourglass-2"          }
		, { id="finished", icon="fa-check"                }
		, { id="errors"  , icon="fa-exclamation-triangle" }
	];
	gridFields   = {
		  running  = [ "title", "status", "started_on", "admin_owner" ]
		, queued   = [ "title", "status", "datecreated", "attempt_count", "next_attempt_date", "admin_owner" ]
		, finished = [ "title", "status", "started_on", "finished_on", "admin_owner" ]
		, errors   = [ "title", "attempt_count", "started_on", "finished_on", "admin_owner" ]
	};
	listingArgs  = {
		  gridFields      = gridFields[ activeTab ]
		, taskGroup       = activeTab
		, compact         = true
		, useMultiActions = false
		, allowFilter     = false
		, allowDataExport = false
		, clickableRows   = canViewTasks
	};

	if ( activeTab == "queued" ) {
		listingArgs.sortableFields = [ "none" ];
	}
</cfscript>

<cfoutput>
	<div class="tabbable">
		<ul class="nav nav-tabs">
			<cfloop array="#tabs#" index="i" item="tab">
				<li<cfif tab.id == activeTab> class="active"</cfif>>
					<a href="#event.buildAdminLink( linkTo="adhocTaskManager", queryString="tab=#tab.id#" )#">
						<i class="fa fa-fw #tab.icon#"></i>
						#translateResource( "cms:adhoctaskmanager.tab.#tab.id#" )#
						(#NumberFormat( Val( taskCounts[ tab.id ] ?: 0 ) )#)
					</a>
				</li>
			</cfloop>
		</ul>
		<div class="tab-content">
			<div class="tab-pane active">
				#objectDataTable( objectName="taskmanager_adhoc_task", args=listingArgs )#
			</div>
		</div>
	</div>
</cfoutput>
