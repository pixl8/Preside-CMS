/**
 * @feature admin and adhocTasks
 */
component extends="preside.system.base.AdminHandler" {

	property name="adHocTaskManagerService" inject="adHocTaskManagerService";

	variables._listingFields = [ "title", "status", "datecreated", "attempt_count", "next_attempt_date", "started_on", "finished_on", "admin_owner" ];

	private boolean function checkPermission( event, rc, prc, args={} ) {
		var key           = args.key ?: "";
		var isListing     = event.getCurrentEvent() == "admin.datamanager.getObjectRecordsForAjaxDataTables";
		var hasPermission = ( key == "navigate" || ( key == "read" && isListing ) ) && hasCmsPermission( "adhocTaskManager.navigate" );

		if ( !hasPermission && IsTrue( args.throwOnError ?: true ) ) {
			event.adminAccessDenied();
		}

		return hasPermission;
	}

	private string function buildListingLink( event, rc, prc, args={} ) {
		return event.buildAdminLink( linkTo="adhocTaskManager" );
	}

	private string function getAdditionalQueryStringForBuildAjaxListingLink( event, rc, prc, args={} ) {
		return "taskGroup=" & UrlEncodedFormat( args.taskGroup ?: ( prc.activeTab ?: "running" ) );
	}

	private void function preFetchRecordsForGridListing( event, rc, prc, args={} ) {
		var group      = rc.taskGroup ?: "";
		var statuses   = adHocTaskManagerService.getStatusesForGroup( group );
		var gridFields = [];

		if ( !ArrayLen( statuses ) ) {
			group    = "running";
			statuses = adHocTaskManagerService.getStatusesForGroup( group );
		}

		for( var field in args.gridFields ) {
			if ( ArrayFindNoCase( _listingFields, field ) ) {
				ArrayAppend( gridFields, field );
			}
		}

		args.gridFields        = gridFields;
		args.extraSelectFields = [ "status as task_status", "event", "title_args", "disable_cancel", "admin_owner as owner_id" ];
		args.extraFilters      = [ { filter={ status=statuses } } ];

		if ( group == "queued" ) {
			args.orderBy = "case when next_attempt_date < :queue_date then 0 when next_attempt_date is null then 2 else 1 end, case when next_attempt_date < :queue_date then null else next_attempt_date end, attempt_count, datecreated";
			ArrayAppend( args.extraFilters, {
				  filter       = "( :queue_date is not null )"
				, filterParams = { queue_date={ type="cf_sql_timestamp", value=Now() } }
			} );
		} else if ( !ArrayFindNoCase( _listingFields, ListFirst( args.orderBy ?: "", " " ) ) ) {
			args.orderBy = "datecreated desc";
		}
	}

	private void function postFetchRecordsForGridListing( event, rc, prc, args={} ) {
		var records = args.records ?: QueryNew( "" );

		for( var record in records ) {
			QuerySetCell( records, "title", adHocTaskManagerService.translateTaskTitle(
				  title     = record.title
				, titleArgs = record.title_args
				, event     = record.event
			), QueryCurrentRow( records ) );
		}
	}

	private array function getRecordActionsForGridListing( event, rc, prc, args={} ) {
		var record      = args.record ?: {};
		var actions     = [];
		var status      = record.task_status ?: "";
		var queryString = "taskId=" & ( record.id ?: "" );
		var activeTab   = ArrayLen( adHocTaskManagerService.getStatusesForGroup( rc.taskGroup ?: "" ) ) ? LCase( rc.taskGroup ) : "running";
		var isOwner     = Len( record.owner_id ?: "" ) && record.owner_id == event.getAdminUserId();
		var isQueued    = ArrayFindNoCase( adHocTaskManagerService.getStatusesForGroup( "queued"  ), status ) > 0;
		var isRunning   = ArrayFindNoCase( adHocTaskManagerService.getStatusesForGroup( "running" ), status ) > 0;
		var canRun      = hasCmsPermission( "adhocTaskManager.runtask" );
		var canCancel   = !IsTrue( record.disable_cancel ?: "" ) && ( isOwner || hasCmsPermission( "adhocTaskManager.canceltask" ) );

		if ( isOwner || hasCmsPermission( "adhocTaskManager.viewtask" ) ) {
			ArrayAppend( actions, {
				  link       = event.buildAdminLink( linkTo="adhocTaskManager.progress", queryString=queryString & "&viewLog=true&tab=" & activeTab )
				, icon       = "fa-eye"
				, contextKey = "v"
				, title      = translateResource( "cms:adhoctaskmanager.action.view" )
			} );
		}

		if ( canRun && isQueued ) {
			ArrayAppend( actions, {
				  link       = event.buildAdminLink( linkTo="adhocTaskManager.runTaskAction", queryString=queryString )
				, icon       = "fa-play green"
				, contextKey = "r"
				, class      = "confirmation-prompt"
				, title      = translateResource( "cms:adhoctaskmanager.action.run.prompt" )
			} );
		}

		if ( canRun && status == "failed" ) {
			ArrayAppend( actions, {
				  link       = event.buildAdminLink( linkTo="adhocTaskManager.retryTaskAction", queryString=queryString )
				, icon       = "fa-rotate-right blue"
				, contextKey = "r"
				, title      = translateResource( "cms:adhoctaskmanager.action.retry" )
			} );
		}

		if ( canCancel && ( isQueued || isRunning ) ) {
			ArrayAppend( actions, {
				  link       = event.buildAdminLink( linkTo="adhocTaskManager.cancelTaskAction", queryString=queryString & "&fromListing=true" )
				, icon       = "fa-ban red"
				, contextKey = "c"
				, class      = "confirmation-prompt"
				, title      = translateResource( "cms:adhoctaskmanager.progress.cancel.task.prompt" )
			} );
		}

		return actions;
	}

}
