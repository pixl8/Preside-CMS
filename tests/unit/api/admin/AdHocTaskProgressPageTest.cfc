component extends="testbox.system.BaseSpec" {

	public void function run() {
		describe( "Status shown while watching an ad-hoc task", function(){
			it( "should name each state a task moves through", function(){
				expect( _label( "pending"   ) ).toBe( "adhocTaskStatus.pending" );
				expect( _label( "locked"    ) ).toBe( "adhocTaskStatus.locked" );
				expect( _label( "running"   ) ).toBe( "adhocTaskStatus.running" );
				expect( _label( "succeeded" ) ).toBe( "cms:adhoctaskmanager.progress.finished" );
				expect( _label( "failed"    ) ).toBe( "adhocTaskStatus.failed" );
				expect( _label( "cancelled" ) ).toBe( "adhocTaskStatus.cancelled" );
			} );

			it( "should show the attempt number and limit while a failed task waits to retry", function(){
				expect( _label( "requeued", { attempt=2, maxAttempts=3 } ) ).toBe( "cms:adhoctaskmanager.progress.retrying:2,3" );
			} );

			it( "should leave out the limit when the task has no retries configured", function(){
				expect( _label( "requeued", { attempt=2, maxAttempts=0 } ) ).toBe( "cms:adhoctaskmanager.progress.retrying.nolimit:2" );
			} );
		} );

		describe( "Polling a task whose record has gone", function(){
			it( "should tell the page to stop rather than raise an error", function(){
				var handler     = _getHandler();
				var mockService = CreateStub();
				var mockEvent   = CreateStub();

				mockService.$( "getTask", QueryNew( "id,status,admin_owner" ) );
				mockService.$( "getProgress", {} );
				mockEvent.$( "renderData" );
				handler.$property( propertyName="adHocTaskManagerService", mock=mockService );

				handler.status( event=mockEvent, rc={ taskId="gone", fetchAfterLines=4 }, prc={} );

				expect( ArrayLen( mockEvent.$callLog().renderData ) ).toBe( 1 );
				expect( mockEvent.$callLog().renderData[ 1 ].data.status ).toBe( "discarded" );
				expect( mockEvent.$callLog().renderData[ 1 ].data.logLineCount ).toBe( 4 );
				expect( mockEvent.$callLog().renderData[ 1 ].data.statusLabel ).toBe( "cms:adhoctaskmanager.progress.discarded" );
				expect( mockEvent.$callLog().renderData[ 1 ].data.timeTaken ).toBe( "cms:adhoctaskmanager.progress.discarded.message" );
			} );
		} );

		describe( "Records requested by the ad-hoc task listing", function(){
			it( "should only fetch the statuses that belong to the chosen tab", function(){
				expect( _fetchArgs( "running"  ).extraFilters[ 1 ].filter.status ).toBe( [ "locked", "running" ] );
				expect( _fetchArgs( "queued"   ).extraFilters[ 1 ].filter.status ).toBe( [ "pending", "requeued" ] );
				expect( _fetchArgs( "finished" ).extraFilters[ 1 ].filter.status ).toBe( [ "succeeded", "cancelled" ] );
				expect( _fetchArgs( "errors"   ).extraFilters[ 1 ].filter.status ).toBe( [ "failed" ] );
			} );

			it( "should fall back to running tasks for an unknown tab", function(){
				expect( _fetchArgs( "nonsense" ).extraFilters[ 1 ].filter.status ).toBe( [ "locked", "running" ] );
			} );

			it( "should ignore a requested sort order on the queued tab", function(){
				expect( _fetchArgs( "queued", "title desc" ).orderBy ).notToInclude( "title" );
				expect( _fetchArgs( "queued", "title desc" ).orderBy ).toMatch( "attempt_count, datecreated$" );
				expect( _fetchArgs( "errors", "title desc" ).orderBy ).toBe( "title desc" );
			} );

			it( "should never return task arguments, results or errors", function(){
				expect( _fetchArgs( "errors" ).gridFields ).toBe( [ "title" ] );
			} );
		} );
	}

	private any function _getHandler() {
		var handler = CreateMock( "preside.system.handlers.admin.AdHocTaskManager" );

		handler.$( method="translateResource", callback=function( uri, data=[] ){
			return ArrayLen( arguments.data ) ? arguments.uri & ":" & ArrayToList( arguments.data ) : arguments.uri;
		} );
		handler.$( method="renderEnum", callback=function( data, enum, property ){
			return arguments.enum & "." & arguments.data;
		} );

		return handler;
	}

	private string function _label( required string status, struct retryInfo={} ) {
		var handler     = _getHandler();
		var mockService = CreateStub();

		mockService.$( "getRetryAttemptInfo", arguments.retryInfo );
		handler.$property( propertyName="adHocTaskManagerService", mock=mockService );
		MakePublic( handler, "_renderStatusLabel" );

		return handler._renderStatusLabel( "some-task", arguments.status );
	}

	private struct function _fetchArgs( required string group, string orderBy="" ) {
		var handler   = CreateMock( "preside.system.handlers.admin.datamanager.taskmanager_adhoc_task" );
		var fetchArgs = { gridFields=[ "title", "event_args", "result", "last_error" ], orderBy=arguments.orderBy };

		handler.$property( propertyName="adHocTaskManagerService", mock=CreateMock( "preside.system.services.taskmanager.AdHocTaskManagerService" ) );
		MakePublic( handler, "preFetchRecordsForGridListing" );
		handler.preFetchRecordsForGridListing( event=CreateStub(), rc={ taskGroup=arguments.group }, prc={}, args=fetchArgs );

		return fetchArgs;
	}

}
