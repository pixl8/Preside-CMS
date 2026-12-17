component extends="testbox.system.BaseSpec" {

	function run() {

		describe( "Saving an edited folder that fails validation", function(){

			it( "should redirect back to the edit folder form for the same folder", function(){
				var handler = _getHandler( validated=false );
				var event   = _getMockEvent();

				expect( function(){
					handler.editFolderAction( event=event, rc={ id="folder-1", folder="folder-1" }, prc=_getPrc() );
				} ).toThrow( type="TestRedirect" );

				expect( _getRedirectUrl( handler ) ).toBe( "assetManager.editFolder?folder=folder-1&id=folder-1" );
			} );

		} );

		describe( "Saving an edited folder when the folder service throws", function(){

			it( "should redirect back to the edit folder form for the same folder", function(){
				var handler = _getHandler( validated=true, serviceThrows=true );
				var event   = _getMockEvent();

				expect( function(){
					handler.editFolderAction( event=event, rc={ id="folder-1", folder="folder-1" }, prc=_getPrc() );
				} ).toThrow( type="TestRedirect" );

				expect( _getRedirectUrl( handler ) ).toBe( "assetManager.editFolder?folder=folder-1&id=folder-1" );
			} );

		} );

		describe( "Saving a folder location that fails validation", function(){

			it( "should redirect back to the set folder location form for the same folder", function(){
				var handler = _getHandler( validated=false );
				var event   = _getMockEvent();

				expect( function(){
					handler.setFolderLocationAction( event=event, rc={ folder="folder-1" }, prc=_getPrc() );
				} ).toThrow( type="TestRedirect" );

				expect( _getRedirectUrl( handler ) ).toBe( "assetManager.setfolderlocation?folder=folder-1&id=folder-1" );
			} );

		} );

		describe( "Saving a folder location when the folder service throws", function(){

			it( "should redirect back to the set folder location form for the same folder", function(){
				var handler = _getHandler( validated=true, serviceThrows=true );
				var event   = _getMockEvent();

				expect( function(){
					handler.setFolderLocationAction( event=event, rc={ folder="folder-1" }, prc=_getPrc() );
				} ).toThrow( type="TestRedirect" );

				expect( _getRedirectUrl( handler ) ).toBe( "assetManager.setfolderlocation?folder=folder-1&id=folder-1" );
			} );

		} );

		describe( "Saving a valid edited folder", function(){

			it( "should save the folder and redirect to the folder listing", function(){
				var handler = _getHandler( validated=true );
				var event   = _getMockEvent();

				expect( function(){
					handler.editFolderAction( event=event, rc={ id="folder-1", folder="folder-1" }, prc=_getPrc() );
				} ).toThrow( type="TestRedirect" );

				expect( _getRedirectUrl( handler ) ).toBe( "assetManager?folder=folder-1" );
				expect( ArrayLen( variables.lastAssetManagerService.$callLog().editFolder ) ).toBe( 1 );
			} );

		} );

	}

	private any function _getHandler( boolean validated=true, boolean serviceThrows=false ) {
		var handler                  = createMock( variables.handlerPath ?: "preside.system.handlers.admin.AssetManager" );
		var validationResult         = createStub();
		var assetManagerService      = createStub();
		var messageBox               = createStub();
		var websitePermissionService = createStub();

		validationResult.$( "validated", arguments.validated );
		messageBox.$( "error" );
		messageBox.$( "info" );
		websitePermissionService.$( "syncContextPermissions" );

		if ( arguments.serviceThrows ) {
			assetManagerService.$( "editFolder" ).$throws( type="TestServiceError" );
			assetManagerService.$( "setFolderLocation" ).$throws( type="TestServiceError" );
		} else {
			assetManagerService.$( "editFolder" );
			assetManagerService.$( "setFolderLocation" );
		}

		handler.$property( propertyName="assetManagerService", mock=assetManagerService );
		handler.$property( propertyName="messageBox", mock=messageBox );
		handler.$property( propertyName="websitePermissionService", mock=websitePermissionService );
		handler.$( "_checkPermissions" );
		handler.$( "validateForm", validationResult );
		handler.$( "translateResource", "translated" );
		handler.$( "isFeatureEnabled", false );
		handler.$( "logError" );
		handler.$( "setNextEvent" ).$throws( type="TestRedirect" );
		variables.lastAssetManagerService = assetManagerService;

		return handler;
	}

	private any function _getMockEvent() {
		var event = createStub();

		event.$( "getCollectionForForm", { label="My folder" } );
		event.$( "getAdminUserId", "admin-1" );
		event.$( "buildAdminLink" ).$callback( function(){
			var qs = arguments.querystring ?: ( arguments.queryString ?: "" );
			return arguments.linkTo & ( Len( qs ) ? "?" & qs : "" );
		} );

		return event;
	}

	private struct function _getPrc() {
		return {
			  rootFolderId = "root-folder"
			, folder       = QueryNew( "id,label", "varchar,varchar", [ [ "folder-1", "My folder" ] ] )
		};
	}

	private string function _getRedirectUrl( required any handler ) {
		var calls = arguments.handler.$callLog().setNextEvent;

		return calls[ ArrayLen( calls ) ].url ?: "";
	}

}
