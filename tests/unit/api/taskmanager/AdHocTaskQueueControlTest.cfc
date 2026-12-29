component extends="testbox.system.BaseSpec" {

	public void function run() {
		describe( "Running a queued ad-hoc task straight away", function(){
			it( "should claim the queued task and submit it to the thread pool once", function(){
				var service = _getService();
				var taskId  = CreateUUId();

				mockTaskDao.$( "updateData", 1 );
				service.$( "runTaskInThread" );

				expect( service.runQueuedTaskNow( taskId ) ).toBeTrue();
				expect( mockTaskDao.$callLog().updateData[ 1 ] ).toBe( {
					  filter = { id=taskId, status=[ "pending", "requeued" ] }
					, data   = { status="locked", next_attempt_date=nowish }
				} );
				expect( ArrayLen( service.$callLog().runTaskInThread ) ).toBe( 1 );
			} );

			it( "should not submit the task when the scheduler or another user has already claimed it", function(){
				var service = _getService();

				mockTaskDao.$( "updateData", 0 );
				service.$( "runTaskInThread" );

				expect( service.runQueuedTaskNow( CreateUUId() ) ).toBeFalse();
				expect( ArrayLen( service.$callLog().runTaskInThread ) ).toBe( 0 );
			} );

			it( "should not run a second submission of a task that has already finished", function(){
				for( var status in [ "succeeded", "failed", "cancelled" ] ) {
					var service = _getService();
					var taskId  = CreateUUId();

					_mockTaskStatuses( service, taskId, [ status ] );
					mockColdbox.$( "runEvent" );
					service.$( "markTaskAsRunning", true );

					expect( service.runTask( taskId ) ).toBeFalse();
					expect( ArrayLen( service.$callLog().markTaskAsRunning ) ).toBe( 0 );
					expect( ArrayLen( mockColdbox.$callLog().runEvent ) ).toBe( 0 );
				}
			} );
		} );

		describe( "Retrying a failed ad-hoc task", function(){
			it( "should requeue the task so that the scheduler picks it up immediately", function(){
				var service = _getService();
				var taskId  = CreateUUId();

				mockTaskDao.$( "updateData", 1 );

				expect( service.retryFailedTask( taskId ) ).toBeTrue();
				expect( mockTaskDao.$callLog().updateData[ 1 ] ).toBe( {
					  filter = { id=taskId, status=[ "failed" ] }
					, data   = { status="requeued", next_attempt_date=nowish, finished_on=nowish }
				} );
			} );

			it( "should report that nothing was requeued when the task is no longer failed", function(){
				var service = _getService();

				mockTaskDao.$( "updateData", 0 );

				expect( service.retryFailedTask( CreateUUId() ) ).toBeFalse();
			} );
		} );

		describe( "Cancelling an ad-hoc task", function(){
			it( "should keep the record as cancelled when asked to, even if the task discards on completion", function(){
				var service = _getService();
				var taskId  = CreateUUId();

				service.$( "getTask", QueryNew( "discard_on_complete,disable_cancel,discard_after_interval", "bit,bit,int", [ [ true, false, 0 ] ] ) );
				service.$( "discardTask", true );
				mockTaskDao.$( "updateData", 1 );

				expect( service.cancelTask( taskId=taskId, keepRecord=true ) ).toBeTrue();
				expect( ArrayLen( service.$callLog().discardTask ) ).toBe( 0 );
				expect( mockTaskDao.$callLog().updateData[ 1 ] ).toBe( {
					  filter = { id=taskId, status=[ "pending", "locked", "running", "requeued" ] }
					, data   = { status="cancelled", finished_on=nowish }
				} );
			} );

			it( "should still discard the record by default for tasks that discard on completion", function(){
				var service = _getService();

				service.$( "getTask", QueryNew( "discard_on_complete,disable_cancel,discard_after_interval", "bit,bit,int", [ [ true, false, 0 ] ] ) );
				service.$( "discardTask", true );

				expect( service.cancelTask( CreateUUId() ) ).toBeTrue();
				expect( ArrayLen( service.$callLog().discardTask ) ).toBe( 1 );
			} );

			it( "should refuse when the task does not allow cancellation", function(){
				var service = _getService();

				service.$( "getTask", QueryNew( "discard_on_complete,disable_cancel,discard_after_interval", "bit,bit,int", [ [ false, true, 0 ] ] ) );
				mockTaskDao.$( "updateData", 1 );

				expect( service.cancelTask( taskId=CreateUUId(), keepRecord=true ) ).toBeFalse();
				expect( ArrayLen( mockTaskDao.$callLog().updateData ) ).toBe( 0 );
			} );

			it( "should leave the task cancelled when its handler finishes normally afterwards", function(){
				var service = _getService();
				var taskId  = CreateUUId();

				_mockTaskStatuses( service, taskId, [ "locked", "cancelled" ] );
				mockColdbox.$( "runEvent", true );
				service.$( "markTaskAsRunning", true );
				service.$( "completeTask" );
				service.$( "failTask" );

				expect( service.runTask( taskId ) ).toBeFalse();
				expect( ArrayLen( service.$callLog().completeTask ) ).toBe( 0 );
				expect( ArrayLen( service.$callLog().failTask ) ).toBe( 0 );
			} );

			it( "should leave the task cancelled when its handler throws afterwards", function(){
				var service = _getService();
				var taskId  = CreateUUId();

				_mockTaskStatuses( service, taskId, [ "locked", "cancelled" ] );
				mockColdbox.$( method="runEvent", throwException=true, throwType="test.error", throwMessage="boo" );
				service.$( "markTaskAsRunning", true );
				service.$( "$raiseError" );
				service.$( "failTask" );

				expect( service.runTask( taskId ) ).toBeFalse();
				expect( ArrayLen( service.$callLog().failTask ) ).toBe( 0 );
			} );
		} );

		describe( "Counting ad-hoc tasks for each tab", function(){
			it( "should add up every status that belongs to a tab and default the rest to zero", function(){
				var service = _getService();

				mockTaskDao.$( "selectData", QueryNew( "status,task_count", "varchar,int", [
					  [ "pending"  , 3 ]
					, [ "requeued" , 2 ]
					, [ "locked"   , 1 ]
					, [ "running"  , 4 ]
					, [ "succeeded", 10 ]
					, [ "cancelled", 5 ]
				] ) );

				expect( service.getTaskCountsByStatusGroup() ).toBe( { running=5, queued=5, finished=15, errors=0 } );
			} );

			it( "should return no statuses for an unknown tab", function(){
				expect( _getService().getStatusesForGroup( "nonsense" ) ).toBe( [] );
			} );
		} );

		describe( "Working out the attempt shown while a task is retrying", function(){
			it( "should show the upcoming attempt out of the total of all configured tries", function(){
				expect( _retryInfo( 1, [ { tries=3, interval=5 }, { tries=2, interval=30 } ] ) ).toBe( { attempt=2, maxAttempts=5 } );
			} );

			it( "should not show a limit once manual retries go past the configured tries", function(){
				expect( _retryInfo( 3, [ { tries=3, interval=5 } ] ) ).toBe( { attempt=4, maxAttempts=0 } );
			} );

			it( "should not show a limit when no retries are configured", function(){
				expect( _retryInfo( 1, [] ) ).toBe( { attempt=2, maxAttempts=0 } );
			} );
		} );

		describe( "Naming an ad-hoc task", function(){
			it( "should fall back to a readable event name when the task has no title", function(){
				var service = _getServiceWithTranslations( {} );

				expect( service.translateTaskTitle( title="", event="discourse.adhoctasks.syncContactToDiscourse" ) ).toBeWithCase( "Sync contact to discourse" );
				expect( service.translateTaskTitle( title=" ", event="general._performAsyncDbMigrations" ) ).toBeWithCase( "Perform async db migrations" );
				expect( service.translateTaskTitle( title="", event="errors.generateStaticErrorPageInBgThread" ) ).toBeWithCase( "Generate static error page" );
				expect( service.translateTaskTitle( title="", event="reports.exportCRMReportInBackgroundThread" ) ).toBeWithCase( "Export CRM report" );
				expect( service.translateTaskTitle( title="", event="single" ) ).toBeWithCase( "Single" );
			} );

			it( "should use the label translated for the event when the task has no title", function(){
				var service = _getServiceWithTranslations( { "adhoctasks:event.admin.systemalerts.runcheck.title"="Run system alert check" } );

				expect( service.translateTaskTitle( title="", event="admin.systemAlerts.runCheck" ) ).toBe( "Run system alert check" );
			} );

			it( "should prefer the title of the task, translated or plain", function(){
				var service = _getServiceWithTranslations( { "cms:export.title"="Export data", "adhoctasks:event.some.event.title"="Event label" } );

				expect( service.translateTaskTitle( title="cms:export.title", event="some.event" ) ).toBe( "Export data" );
				expect( service.translateTaskTitle( title="Refresh membership for list: Members", event="some.event" ) ).toBe( "Refresh membership for list: Members" );
			} );

			it( "should not show a translation key that has no translation", function(){
				expect( _getServiceWithTranslations( {} ).translateTaskTitle( title="cms:missing.title", event="some.exportThings" ) ).toBe( "Export things" );
			} );
		} );
	}

	private struct function _retryInfo( required numeric attemptCount, required array retryInterval ) {
		var service = _getService();

		service.$( "getTask", QueryNew( "attempt_count,retry_interval", "int,varchar", [ [ arguments.attemptCount, SerializeJson( arguments.retryInterval ) ] ] ) );

		return service.getRetryAttemptInfo( CreateUUId() );
	}

	private void function _mockTaskStatuses( required any service, required string taskId, required array statuses ) {
		var results = [];

		for( var status in arguments.statuses ) {
			ArrayAppend( results, QueryNew( "event,event_args,status,web_owner", "varchar,varchar,varchar,varchar", [ [ "some.event", "{}", status, "" ] ] ) );
		}

		arguments.service.$( "getTask" ).$args( arguments.taskId ).$results( argumentCollection=results );
		arguments.service.$( "_getTaskProgressReporter", CreateStub() );
		arguments.service.$( "_getTaskLogger", CreateStub().$( "error" ) );
	}

	private any function _getServiceWithTranslations( required struct translations ) {
		var service      = _getService();
		var translations = arguments.translations;

		service.$( method="$translateResource", callback=function( uri, defaultValue ){
			return translations[ arguments.uri ] ?: arguments.defaultValue;
		} );

		return service;
	}

	private any function _getService() {
		variables.mockTaskDao = CreateStub();
		variables.mockColdbox = CreateStub();
		variables.nowish      = DateAdd( "d", 1, Now() );

		var mockRequestContext = CreateStub();
		var service            = CreateMock( object=new preside.system.services.taskmanager.AdHocTaskManagerService(
			  siteService       = CreateStub()
			, logger            = CreateStub()
			, threadUtil        = CreateStub()
			, executor          = CreateStub()
			, staleTaskSettings = {}
		) );

		mockRequestContext.$( "setUseQueryCache" );
		mockRequestContext.$( "isBackgroundThread", true );
		mockRequestContext.$( "setValue" );

		service.$( "$getPresideObject", mockTaskDao );
		service.$( "$getColdbox", mockColdbox );
		service.$( "$getRequestContext", mockRequestContext );
		service.$( "_now", nowish );
		service.$( "_setRequestState" );

		return service;
	}

}
