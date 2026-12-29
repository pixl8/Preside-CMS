component extends="testbox.system.BaseSpec" {

	public void function run() {
		describe( "Actions offered against an ad-hoc task in the listing", function(){
			it( "should not offer run now or retry to a user without the run permission", function(){
				var permissions = [ "navigate", "viewtask", "canceltask" ];

				expect( _actions( "pending" , permissions ) ).toBe( "progress,cancelTaskAction" );
				expect( _actions( "requeued", permissions ) ).toBe( "progress,cancelTaskAction" );
				expect( _actions( "failed"  , permissions ) ).toBe( "progress" );
			} );

			it( "should offer run now on queued tasks and retry on failed tasks to a user with the run permission", function(){
				var permissions = [ "navigate", "viewtask", "runtask" ];

				expect( _actions( "pending"  , permissions ) ).toBe( "progress,runTaskAction" );
				expect( _actions( "requeued" , permissions ) ).toBe( "progress,runTaskAction" );
				expect( _actions( "failed"   , permissions ) ).toBe( "progress,retryTaskAction" );
				expect( _actions( "running"  , permissions ) ).toBe( "progress" );
				expect( _actions( "locked"   , permissions ) ).toBe( "progress" );
				expect( _actions( "succeeded", permissions ) ).toBe( "progress" );
				expect( _actions( "cancelled", permissions ) ).toBe( "progress" );
			} );

			it( "should not offer cancel without the cancel permission or when the task cannot be cancelled", function(){
				expect( _actions( "running", [ "navigate", "viewtask" ] ) ).toBe( "progress" );
				expect( _actions( "running", [ "navigate", "viewtask", "canceltask" ], true ) ).toBe( "progress" );
				expect( _actions( "running", [ "navigate", "viewtask", "canceltask" ] ) ).toBe( "progress,cancelTaskAction" );
			} );

			it( "should let the owner of a task view and cancel it but not run it", function(){
				expect( _actions( "pending", [ "navigate" ], false, "current-user" ) ).toBe( "progress,cancelTaskAction" );
				expect( _actions( "pending", [ "navigate" ], false, "other-user" ) ).toBe( "" );
			} );
		} );

		describe( "Direct requests to run or retry an ad-hoc task without the run permission", function(){
			it( "should be denied before the task is touched", function(){
				for( var action in [ "runTaskAction", "retryTaskAction" ] ) {
					var handler     = CreateMock( "preside.system.handlers.admin.AdHocTaskManager" );
					var mockService = CreateStub();
					var mockEvent   = CreateStub();

					mockService.$( "runQueuedTaskNow", true );
					mockService.$( "retryFailedTask", true );
					mockEvent.$( method="adminAccessDenied", throwException=true, throwType="access.denied", throwMessage="denied" );
					handler.$property( propertyName="adHocTaskManagerService", mock=mockService );
					handler.$( "hasCmsPermission", false );

					expect( function(){
						Invoke( handler, action, { event=mockEvent, rc={ taskId="some-task" }, prc={} } );
					} ).toThrow( "access.denied" );
					expect( ArrayLen( mockService.$callLog().runQueuedTaskNow ) ).toBe( 0 );
					expect( ArrayLen( mockService.$callLog().retryFailedTask ) ).toBe( 0 );
				}
			} );
		} );

		describe( "Reaching ad-hoc tasks from the scheduled tasks page", function(){
			it( "should offer a button when the feature and permission are available", function(){
				var rendered = _renderScheduledTasks( [ "taskManager", "adhocTasks" ], [ "taskmanager.navigate", "adhocTaskManager.navigate" ] );

				expect( rendered ).toInclude( "cms:taskmanager.adhoctasks.btn" );
			} );

			it( "should not offer the button when the ad-hoc tasks feature is disabled", function(){
				expect( _renderScheduledTasks( [ "taskManager" ], [ "taskmanager.navigate", "adhocTaskManager.navigate" ] ) ).notToInclude( "cms:taskmanager.adhoctasks.btn" );
			} );

			it( "should not offer the button without permission to browse ad-hoc tasks", function(){
				expect( _renderScheduledTasks( [ "taskManager", "adhocTasks" ], [ "taskmanager.navigate" ] ) ).notToInclude( "cms:taskmanager.adhoctasks.btn" );
			} );
		} );

		describe( "Returning to the ad-hoc task listing from a task", function(){
			it( "should go back to the tab the task was opened from, whatever its status is now", function(){
				expect( _listingTab( "queued", "succeeded" ) ).toBe( "queued" );
				expect( _listingTab( "Errors", "running" ) ).toBe( "errors" );
			} );

			it( "should use the tab that lists the task when the originating tab is missing or unknown", function(){
				expect( _listingTab( "", "locked" ) ).toBe( "running" );
				expect( _listingTab( "", "requeued" ) ).toBe( "queued" );
				expect( _listingTab( "", "cancelled" ) ).toBe( "finished" );
				expect( _listingTab( "nonsense&x=1", "failed" ) ).toBe( "errors" );
			} );
		} );

		describe( "Task manager menu item", function(){
			it( "should lead to whichever view the user can reach", function(){
				var both = [ "taskmanager.navigate", "adhocTaskManager.navigate" ];

				expect( _menuItem( [ "taskManager", "adhocTasks" ], both ) ).toBe( "taskmanager" );
				expect( _menuItem( [ "adhocTasks" ], both ) ).toBe( "adhocTaskManager" );
				expect( _menuItem( [ "taskManager" ], both ) ).toBe( "taskmanager" );
				expect( _menuItem( [ "taskManager", "adhocTasks" ], [ "adhocTaskManager.navigate" ] ) ).toBe( "adhocTaskManager" );
			} );

			it( "should be hidden when neither view can be reached", function(){
				expect( _menuItem( [ "taskManager" ], [ "adhocTaskManager.navigate" ] ) ).toBe( "hidden" );
				expect( _menuItem( [ "adhocTasks" ], [ "taskmanager.navigate" ] ) ).toBe( "hidden" );
				expect( _menuItem( [ "taskManager", "adhocTasks" ], [] ) ).toBe( "hidden" );
			} );
		} );
	}

	public boolean function isFeatureEnabled( required string feature ) {
		return ArrayFindNoCase( variables.enabledFeatures, arguments.feature ) > 0;
	}

	public boolean function hasCmsPermission( required string permissionKey ) {
		return ArrayFindNoCase( variables.grantedPermissions, arguments.permissionKey ) > 0;
	}

	public boolean function isTrue( required any value ) {
		return IsBoolean( arguments.value ) && arguments.value;
	}

	public string function translateResource( required string uri ) {
		return arguments.uri;
	}

	private string function _renderScheduledTasks( required array features, required array permissions ) {
		variables.enabledFeatures    = arguments.features;
		variables.grantedPermissions = arguments.permissions;
		variables.prc                = { taskGroups=[] };
		variables.event              = CreateStub().$( "buildAdminLink", "##" );

		var rendered = "";

		savecontent variable="rendered" {
			include "/preside/system/views/admin/taskmanager/index.cfm";
		}

		return rendered;
	}

	private string function _listingTab( required string requestedTab, required string status ) {
		var handler = CreateMock( "preside.system.handlers.admin.AdHocTaskManager" );
		var service = CreateMock( "preside.system.services.taskmanager.AdHocTaskManagerService" );

		service.$( "getTask", QueryNew( "status", "varchar", [ [ arguments.status ] ] ) );
		handler.$property( propertyName="adHocTaskManagerService", mock=service );
		MakePublic( handler, "_getListingTab" );

		return handler._getListingTab( "some-task", arguments.requestedTab );
	}

	private string function _menuItem( required array features, required array permissions ) {
		var features    = arguments.features;
		var permissions = arguments.permissions;
		var menuItem    = CreateMock( "preside.system.handlers.admin.layout.menuItem.Taskmanager" );
		var mockEvent   = CreateStub();

		menuItem.$( method="isFeatureEnabled", callback=function( feature ){ return ArrayFindNoCase( features, arguments[ 1 ] ) > 0; } );
		menuItem.$( method="hasCmsPermission", callback=function( key ){ return ArrayFindNoCase( permissions, arguments[ 1 ] ) > 0; } );
		mockEvent.$( method="buildAdminLink", callback=function( linkTo ){ return arguments.linkTo; } );
		MakePublic( menuItem, "includeForUser" );
		MakePublic( menuItem, "buildLink" );

		return menuItem.includeForUser( event=mockEvent, rc={}, prc={} ) ? menuItem.buildLink( event=mockEvent, rc={}, prc={} ) : "hidden";
	}

	private string function _actions(
		  required string  status
		, required array   permissions
		,          boolean disableCancel = false
		,          string  owner         = "other-user"
	) {
		var permissions = arguments.permissions;
		var handler     = CreateMock( "preside.system.handlers.admin.datamanager.taskmanager_adhoc_task" );
		var mockEvent   = CreateStub();
		var links       = [];

		mockEvent.$( "getAdminUserId", "current-user" );
		mockEvent.$( method="buildAdminLink", callback=function( linkTo, queryString ){ return ListLast( arguments.linkTo, "." ); } );
		handler.$property( propertyName="adHocTaskManagerService", mock=CreateMock( "preside.system.services.taskmanager.AdHocTaskManagerService" ) );
		handler.$( method="hasCmsPermission", callback=function( key ){ return ArrayFindNoCase( permissions, ListLast( arguments[ 1 ], "." ) ) > 0; } );
		handler.$( method="isTrue", callback=function( value ){ return IsBoolean( arguments[ 1 ] ) && arguments[ 1 ]; } );
		handler.$( "translateResource", "" );
		MakePublic( handler, "getRecordActionsForGridListing" );

		var actions = handler.getRecordActionsForGridListing( event=mockEvent, rc={}, prc={}, args={ record={
			  id             = "some-task"
			, task_status    = arguments.status
			, disable_cancel = arguments.disableCancel
			, owner_id       = arguments.owner
		} } );

		for( var action in actions ) {
			ArrayAppend( links, action.link );
		}

		return ArrayToList( links );
	}

}
