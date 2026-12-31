component extends="testbox.system.BaseSpec" {

	function run() {

		describe( "downloading a file through a file link", function(){

			it( "should respond with not found when the link names a service that is not a storage provider", function(){
				var service = CreateObject( "component", "preside.system.services.fileStorage.StorageProviderService" );
				var handler = _getHandler( model=service );

				expect( _download( handler, { storageProvider="featureService", storagePath="/a/b.txt" } ) ).toBe( "notFound" );
			} );

			it( "should respond with not found when the link names something that does not exist", function(){
				var handler = _getHandler();

				handler.$( method="getModel", throwException=true, throwType="Injector.InstanceNotFoundException" );

				expect( _download( handler, { storageProvider="noSuchThing", storagePath="/a/b.txt" } ) ).toBe( "notFound" );
			} );

			it( "should not create an instance when the link names a component path", function(){
				var handler = _getHandler();

				expect( _download( handler, { storageProvider="preside.system.services.fileStorage.FileSystemStorageProvider", storagePath="/a/b.txt" } ) ).toBe( "notFound" );
				expect( handler.$never( "getModel" ) ).toBeTrue();
			} );

			it( "should respond with not found when the path steps outside the storage folder", function(){
				var handler = _getHandler();

				expect( _download( handler, { storageProvider="myStorageProvider", storagePath="/../private/private.txt" } ) ).toBe( "notFound" );
			} );

			it( "should respond with not found when the file does not exist", function(){
				var handler = _getHandler();

				expect( _download( handler, { storageProvider="myStorageProvider", storagePath="/nope.txt" } ) ).toBe( "notFound" );
			} );

			it( "should refuse a private file to a visitor who is not logged in to the admin", function(){
				var handler = _getHandler();

				expect( _download( handler, { storageProvider="myStorageProvider", storagePath="/private.txt", fileIsPrivate=true } ) ).toBe( "accessDenied" );
			} );

			it( "should serve a private file to a logged in admin user", function(){
				var handler = _getHandler();

				expect( _download( handler, { storageProvider="myStorageProvider", storagePath="/private.txt", fileIsPrivate=true }, true ) ).toBe( "served" );
			} );

			it( "should serve a public file to any visitor", function(){
				var handler = _getHandler();

				expect( _download( handler, { storageProvider="myStorageProvider", storagePath="/testFile.txt" } ) ).toBe( "served" );
			} );

		} );

	}

// PRIVATE HELPERS
	private any function _getHandler( any model=_getStorageProvider() ) {
		var handler          = createMock( "preside.system.handlers.core.FileDownload" );
		var fileTypesService = createStub();

		fileTypesService.$( "getAssetType", { serveAsAttachment=true, mimeType="text/plain" } );

		handler.$( "announceInterception" );
		handler.$( "getModel", arguments.model );
		handler.$( method="isFalse", callback=function( value ){
			return IsBoolean( arguments.value ) && !arguments.value;
		} );
		handler.$( method="_doBrowserEtagLookup", throwException=true, throwType="test.served" );
		handler.$property( propertyName="fileTypesService"      , mock=fileTypesService );
		handler.$property( propertyName="storageProviderService", mock=CreateObject( "component", "preside.system.services.fileStorage.StorageProviderService" ) );

		return handler;
	}

	private any function _getStorageProvider() {
		return CreateObject( "component", "preside.system.services.fileStorage.FileSystemStorageProvider" ).init(
			  rootDirectory    = "/tests/resources/fileStorage/storage/"
			, trashDirectory   = "/tests/resources/fileStorage/.trash/"
			, privateDirectory = "/tests/resources/fileStorage/private/"
		);
	}

	private string function _download( required any handler, required struct rc, boolean isAdminUser=false ) {
		var event = createStub();

		event.$( "isAdminUser", arguments.isAdminUser );
		event.$( method="notFound"    , throwException=true, throwType="test.notFound" );
		event.$( method="accessDenied", throwException=true, throwType="test.accessDenied" );

		try {
			arguments.handler.index( event=event, rc=arguments.rc, prc={} );
		} catch( any e ) {
			return ReReplace( e.type, "^test\.", "" );
		}

		return "";
	}

}
