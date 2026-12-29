/**
 * @feature admin and adhocTasks
 */
component extends="preside.system.base.AdminHandler" {

	property name="adHocTaskManagerService" inject="adHocTaskManagerService";
	property name="taskManagerService"      inject="taskManagerService";
	property name="logRendererUtil"         inject="logRendererUtil";

	public void function preHandler( event ) {
		super.preHandler( argumentCollection=arguments );

		var taskId          = rc.taskId ?: "";
		var canBrowse       = _checkPermissions( event, "navigate", false );
		var resultUrl       = event.buildAdminLink();
		var hideBreadCrumbs = isTrue( rc.hideBreadCrumbs ?: "" );

		if ( canBrowse ) {
			resultUrl = event.buildAdminLink( linkTo="adhocTaskManager", queryString="tab=" & _getListingTab( taskId, rc.tab ?: "" ) );
		} else if ( len( trim( taskId ) ) ) {
			var task  = adHocTaskManagerService.getTask( taskId );
			resultUrl = task.return_url.len() ? task.return_url : resultUrl;
		}
		if( !hideBreadCrumbs ){
			if ( canBrowse && isFeatureEnabled( "taskManager" ) && hasCmsPermission( "taskmanager.navigate" ) ) {
				event.addAdminBreadCrumb(
					  title = translateResource( "cms:taskmanager.breadcrumb" )
					, link  = event.buildAdminLink( linkTo="taskmanager" )
				);
			}
			event.addAdminBreadCrumb(
					title = translateResource( "cms:adhoctaskmanager.breadcrumb.title" )
				, link  = resultUrl
			);
		}

		prc.pageIcon     = "hourglass-2";
	}

// PUBLIC HANDLERS
	public void function index( event, rc, prc ) {
		_checkPermissions( event, "navigate" );

		prc.taskCounts   = adHocTaskManagerService.getTaskCountsByStatusGroup();
		prc.activeTab    = StructKeyExists( prc.taskCounts, rc.tab ?: "" ) ? LCase( rc.tab ) : "running";
		prc.canViewTasks = _checkPermissions( event, "viewtask", false );

		prc.pageTitle    = translateResource( "cms:adhoctaskmanager.page.title" );
		prc.pageSubTitle = translateResource( "cms:adhoctaskmanager.page.subtitle" );
	}

	public void function runTaskAction( event, rc, prc ) {
		_checkPermissions( event, "runtask" );

		var taskId = rc.taskId ?: "";

		if ( adHocTaskManagerService.runQueuedTaskNow( taskId ) ) {
			_auditTaskAction( event, "adhoctaskmanager_run_task", taskId );
			messageBox.info( translateResource( "cms:adhoctaskmanager.run.success" ) );
			setNextEvent( url=event.buildAdminLink( linkTo="adhocTaskManager", queryString="tab=running" ) );
		}

		messageBox.error( translateResource( "cms:adhoctaskmanager.run.error" ) );
		setNextEvent( url=event.buildAdminLink( linkTo="adhocTaskManager", queryString="tab=queued" ) );
	}

	public void function retryTaskAction( event, rc, prc ) {
		_checkPermissions( event, "runtask" );

		var taskId = rc.taskId ?: "";

		if ( adHocTaskManagerService.retryFailedTask( taskId ) ) {
			_auditTaskAction( event, "adhoctaskmanager_retry_task", taskId );
			messageBox.info( translateResource( "cms:adhoctaskmanager.retry.success" ) );
			setNextEvent( url=event.buildAdminLink( linkTo="adhocTaskManager", queryString="tab=queued" ) );
		}

		messageBox.error( translateResource( "cms:adhoctaskmanager.retry.error" ) );
		setNextEvent( url=event.buildAdminLink( linkTo="adhocTaskManager", queryString="tab=errors" ) );
	}

	public void function progress( event, rc, prc ) {
		var taskId = rc.taskId ?: "";

		prc.task = adHocTaskManagerService.getTask( taskId );
		if ( !prc.task.recordCount ) {
			event.notFound();
		}

		if ( !prc.task.admin_owner.len() || prc.task.admin_owner != event.getAdminUserId() ) {
			_checkPermissions( event, "viewtask" );
		}

		if ( prc.task.status == "succeeded" && prc.task.result_url.len() && !isTrue( rc.viewLog ?: "" ) ) {
			setNextEvent( url=prc.task.result_url );
		}

		var taskTitle = adHocTaskManagerService.translateTaskTitle(
			  title     = prc.task.title
			, titleArgs = prc.task.title_args
			, event     = prc.task.event
		);

		taskTitle = EncodeForHtml( taskTitle );

		prc.taskProgress = adHocTaskManagerService.getProgress( taskId );

		prc.taskProgress.statusLabel = _renderStatusLabel( taskId, prc.taskProgress.status );

		if ( _isWaiting( prc.taskProgress.status ) ) {
			prc.taskProgress.timeTaken = "&ndash;";
		} else {
			prc.taskProgress.timeTaken = renderContent( renderer="TaskTimeTaken", data=prc.taskProgress.timeTaken*1000, context=[ "accurate" ] );
		}

		if ( ListFindNoCase( "pending,locked", prc.taskProgress.status ) ) {
			prc.taskProgress.log       = logRendererUtil.renderLegacyLogs( translateResource( "cms:adhoctaskmanager.progress.pending.log" ) );
			prc.taskProgress.lineCount = 0;
		} else {
			if ( Len( prc.taskProgress.log ) ) {
				prc.taskProgress.lineCount = ListLen( prc.taskProgress.log, Chr( 10 ) );
				prc.taskProgress.log       = logRendererUtil.renderLegacyLogs( prc.taskProgress.log );
			} else {
				prc.taskProgress.lineCount = adhocTaskManagerService.getLogLineCount( prc.taskProgress.id );
				prc.taskProgress.log       = logRendererUtil.renderLogs( adhocTaskManagerService.getLogLines( prc.taskProgress.id ) );
			}
		}

		if ( isTrue( prc.task.disable_cancel ?: "" ) ) {
			prc.canCancel = false;
		} else {
			prc.canCancel = prc.taskProgress.status == "running" || _isWaiting( prc.taskProgress.status );
			prc.canCancel = prc.canCancel && ( prc.task.admin_owner == event.getAdminUserId() || hasCmsPermission( "adhocTaskManager.canceltask" ) );
		}

		prc.pageTitle    = translateResource( uri="cms:adhoctaskmanager.progress.page.title", data=[ taskTitle ] );
		prc.pageSubtitle = translateResource( uri="cms:adhoctaskmanager.progress.page.subtitle", data=[ taskTitle ] );

		event.addAdminBreadCrumb(
			  title = translateResource( uri="cms:adhoctaskmanager.progress.breadcrumb.title", data=[ taskTitle ] )
			, link  = ""
		);
	}

	public void function status( event, rc, prc ) {
		var taskId       = rc.taskId ?: "";
		var task         = adHocTaskManagerService.getTask( taskId );
		var taskProgress = adHocTaskManagerService.getProgress( taskId );
		var fetchAfter   = Val( rc.fetchAfterLines ?: "" );

		if ( !task.recordCount || StructIsEmpty( taskProgress ) ) {
			event.renderData(
				  type = "json"
				, data = {
					  id           = taskId
					, status       = "discarded"
					, progress     = 100
					, log          = ""
					, logLineCount = fetchAfter
					, resultUrl    = ""
					, statusLabel  = translateResource( "cms:adhoctaskmanager.progress.discarded" )
					, timeTaken    = translateResource( "cms:adhoctaskmanager.progress.discarded.message" )
				  }
			);
			return;
		}

		if ( !task.admin_owner.len() || task.admin_owner != event.getAdminUserId() ) {
			_checkPermissions( event, "viewtask" );
		}

		taskProgress.logLineCount = adhocTaskManagerService.getLogLineCount( taskId );
		taskProgress.log          = logRendererUtil.renderLogs( adhocTaskManagerService.getLogLines( taskId, fetchAfter ), fetchAfter );

		taskProgress.statusLabel = _renderStatusLabel( taskId, taskProgress.status );

		if ( _isWaiting( taskProgress.status ) ) {
			taskProgress.timeTaken = "&ndash;";
		} else {
			taskProgress.timeTaken = renderContent( renderer="TaskTimeTaken", data=taskProgress.timeTaken*1000, context=[ "accurate" ] );
		}


		event.renderData(
			  data = taskProgress
			, type = "json"
		);
	}

	public void function cancelTaskAction( event, rc, prc ) {
		var taskId       = rc.taskId ?: "";
		var task         = adHocTaskManagerService.getTask( taskId );
		var fromListing  = isTrue( rc.fromListing ?: "" );
		var resultUrl    = task.return_url.len() ? task.return_url : event.buildAdminLink();

		if ( isTrue ( task.disable_cancel ?: "" ) ) {
			event.adminAccessDenied();
		}

		if ( !task.admin_owner.len() || task.admin_owner != event.getAdminUserId() ) {
			_checkPermissions( event, "canceltask" );
		}

		var cancelled = adhocTaskManagerService.cancelTask( taskId=taskId, keepRecord=true );

		if ( cancelled ) {
			_auditTaskAction( event, "adhoctaskmanager_cancel_task", taskId );
		}

		if ( fromListing ) {
			if ( cancelled ) {
				messageBox.info( translateResource( "cms:adhoctaskmanager.cancel.success" ) );
			} else {
				messageBox.error( translateResource( "cms:adhoctaskmanager.cancel.error" ) );
			}
			resultUrl = event.buildAdminLink( linkTo="adhocTaskManager", queryString="tab=finished" );
		}

		setNextEvent( url=resultUrl );
	}

// PRIVATE HELPERS
	private boolean function _isWaiting( required string status ) {
		return ListFindNoCase( "pending,locked,requeued", arguments.status ) > 0;
	}

	private string function _renderStatusLabel( required string taskId, required string status ) {
		if ( arguments.status == "succeeded" ) {
			return translateResource( "cms:adhoctaskmanager.progress.finished" );
		}

		if ( arguments.status != "requeued" ) {
			return renderEnum( data=arguments.status, enum="adhocTaskStatus", property="title" );
		}

		var retryInfo = adHocTaskManagerService.getRetryAttemptInfo( arguments.taskId );

		if ( retryInfo.maxAttempts ) {
			return translateResource( uri="cms:adhoctaskmanager.progress.retrying", data=[ retryInfo.attempt, retryInfo.maxAttempts ] );
		}

		return translateResource( uri="cms:adhoctaskmanager.progress.retrying.nolimit", data=[ retryInfo.attempt ] );
	}

	private string function _getListingTab( required string taskId, required string requestedTab ) {
		if ( ArrayLen( adHocTaskManagerService.getStatusesForGroup( arguments.requestedTab ) ) ) {
			return LCase( arguments.requestedTab );
		}

		if ( Len( Trim( arguments.taskId ) ) ) {
			var status = adHocTaskManagerService.getTask( arguments.taskId ).status;

			for( var tab in [ "running", "queued", "finished", "errors" ] ) {
				if ( ArrayFindNoCase( adHocTaskManagerService.getStatusesForGroup( tab ), status ) ) {
					return tab;
				}
			}
		}

		return "running";
	}

	private void function _auditTaskAction( required any event, required string action, required string taskId ) {
		var task = adHocTaskManagerService.getTask( arguments.taskId );

		event.audit(
			  action   = arguments.action
			, type     = "adhoctaskmanager"
			, recordId = arguments.taskId
			, detail   = { title=adHocTaskManagerService.translateTaskTitle( title=task.title, titleArgs=task.title_args, event=task.event ) }
		);
	}

	private boolean function _checkPermissions( required any event, required string key, boolean throwOnError=true ) {
		var hasPermission = hasCmsPermission( "adhocTaskManager." & arguments.key );
		if ( !hasPermission && arguments.throwOnError ) {
			event.adminAccessDenied();
		}

		return hasPermission;
	}
}