component extends="testbox.system.BaseSpec" {

	public void function run() {
		describe( "Reporting failure from inside a task handler", function(){
			it( "should mark the task as failed while it is still running", function(){
				var taskId = CreateUUId();
				var error  = { message="something went wrong" };

				_getReporter( taskId, "running" ).failTask( error=error, forceRetry=true );

				expect( ArrayLen( mockService.$callLog().failTask ) ).toBe( 1 );
				expect( mockService.$callLog().failTask[ 1 ] ).toBe( { taskId=taskId, error=error, forceRetry=true } );
			} );

			it( "should leave a cancelled task alone", function(){
				_getReporter( CreateUUId(), "cancelled" ).failTask( error={ message="too late" } );

				expect( ArrayLen( mockService.$callLog().failTask ) ).toBe( 0 );
			} );

			it( "should not requeue a cancelled task even when a retry is forced", function(){
				_getReporter( CreateUUId(), "cancelled" ).failTask( forceRetry=true );

				expect( ArrayLen( mockService.$callLog().failTask ) ).toBe( 0 );
			} );

			it( "should do nothing when the task record has been discarded", function(){
				_getReporter( CreateUUId(), "" ).failTask();

				expect( ArrayLen( mockService.$callLog().failTask ) ).toBe( 0 );
			} );
		} );

		describe( "Checking for cancellation from inside a task handler", function(){
			it( "should only allow a running task to carry on", function(){
				expect( _getReporter( CreateUUId(), "running"   ).isCancelled() ).toBeFalse();
				expect( _getReporter( CreateUUId(), "cancelled" ).isCancelled() ).toBeTrue();
				expect( _getReporter( CreateUUId(), ""          ).isCancelled() ).toBeTrue();
			} );
		} );
	}

	private any function _getReporter( required string taskId, required string status ) {
		var rows = Len( arguments.status ) ? [ [ arguments.taskId, arguments.status ] ] : [];

		variables.mockService = CreateStub();
		mockService.$( "getTask", QueryNew( "id,status", "varchar,varchar", rows ) );
		mockService.$( "failTask" );

		return new preside.system.services.taskmanager.AdHocTaskProgressReporter(
			  adhocTaskManagerService = mockService
			, taskId                  = arguments.taskId
		);
	}

}
