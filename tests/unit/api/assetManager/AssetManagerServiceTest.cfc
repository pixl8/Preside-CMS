component extends="testbox.system.BaseSpec"{

	function run(){
		describe( "getAssetUrl()", function(){
			it( "should return url stored against the asset database record", function(){
				var service  = _getService();
				var assetId  = CreateUUId();
				var assetUrl = "http://blah.com/#CreateUUId()#.jpg";
				var asset    = QueryNew( 'storage_path,asset_folder,asset_url,active_version', 'varchar,varchar,varchar,varchar', [["/blah/test",CreateUUId(),assetUrl,CreateUUId()]] );

				service.$( "getAsset" ).$args( id=assetId, selectFields=[ "storage_path", "asset_folder", "asset_url", "active_version" ] ).$results( asset );

				expect( service.getAssetUrl( assetId ) ).toBe( assetUrl );
			} );

			it( "should return url stored against the asset version database record when a specific version is supplied", function(){
				var service   = _getService();
				var assetId   = CreateUUId();
				var versionId = 485;
				var assetUrl  = "http://static.test.com/#CreateUUId()#.jpg";
				var asset     = QueryNew( 'storage_path,asset_folder,asset_url', 'varchar,varchar,varchar', [["/blah/test",CreateUUId(),assetUrl]] );

				service.$( "getAssetVersion" ).$args( assetId=assetId, versionId=versionId, selectFields=[ "asset_version.storage_path", "asset.asset_folder", "asset_version.asset_url" ] ).$results( asset );

				expect( service.getAssetUrl( id=assetId, versionId=versionId ) ).toBe( assetUrl );
			} );

			it( "should return an empty string when the asset is not found", function(){
				var service  = _getService();
				var assetId  = CreateUUId();
				var asset    = QueryNew( 'storage_path,asset_folder,asset_url,active_version' );

				service.$( "getAsset" ).$args( id=assetId, selectFields=[ "storage_path", "asset_folder", "asset_url", "active_version" ] ).$results( asset );

				expect( service.getAssetUrl( assetId ) ).toBe( "" );
			} );

			it( "should return a newly generated URL when one not set against the database record", function(){
				var service  = _getService();
				var assetId  = CreateUUId();
				var assetUrl = "http://blah.com/#CreateUUId()#.jpg";
				var asset    = QueryNew( 'storage_path,asset_folder,asset_url,active_version', 'varchar,varchar,varchar,varchar', [["/blah/test",CreateUUId(),"",CreateUUId()]] );

				service.$( "getAsset" ).$args( id=assetId, selectFields=[ "storage_path", "asset_folder", "asset_url", "active_version" ] ).$results( asset );
				service.$( "generateAssetUrl" ).$args(
					  id          = assetId
					, versionId   = asset.active_version
					, storagePath = asset.storage_path
					, folder      = asset.asset_folder
					, trashed     = false
				).$results( assetUrl );
				mockAssetDao.$( "updateData", 1 );
				mockAssetVersionDao.$( "updateData", 1 );

				expect( service.getAssetUrl( assetId ) ).toBe( assetUrl );
			} );

			it( "should save a newly generated URL against the asset when one not already set against the database record", function(){
				var service  = _getService();
				var assetId  = CreateUUId();
				var assetUrl = "http://blah.com/#CreateUUId()#.jpg";
				var asset    = QueryNew( 'storage_path,asset_folder,asset_url,active_version', 'varchar,varchar,varchar,varchar', [["/blah/test",CreateUUId(),"",CreateUUId()]] );

				service.$( "getAsset" ).$args( id=assetId, selectFields=[ "storage_path", "asset_folder", "asset_url", "active_version" ] ).$results( asset );
				service.$( "generateAssetUrl" ).$args(
					  id          = assetId
					, versionId   = asset.active_version
					, storagePath = asset.storage_path
					, folder      = asset.asset_folder
					, trashed     = false
				).$results( assetUrl );

				mockAssetDao.$( "updateData", 1 );
				mockAssetVersionDao.$( "updateData", 1 );

				expect( service.getAssetUrl( assetId ) ).toBe( assetUrl );

				var callLog = mockAssetDao.$callLog().updateData;
				expect( callLog.len() ).toBe( 1 );
				expect( callLog[1] ).toBe( { id=assetId, data={ asset_url=assetUrl } } );

				var callLog = mockAssetVersionDao.$callLog().updateData;
				expect( callLog.len() ).toBe( 1 );
				expect( callLog[1] ).toBe( { id=asset.active_version, data={ asset_url=assetUrl } } );
			} );

			it( "should save a newly generated URL against the asset version when one not already set against the database record and version id supplied", function(){
				var service   = _getService();
				var assetId   = CreateUUId();
				var versionId = CreateUUId();
				var assetUrl  = "/asset/#assetId#.#versionId#/";
				var asset     = QueryNew( 'storage_path,asset_folder,asset_url', 'varchar,varchar,varchar', [["/blah/test",CreateUUId(),""]] );

				service.$( "getAssetVersion" ).$args( assetId=assetId, versionId=versionId, selectFields=[ "asset_version.storage_path", "asset.asset_folder", "asset_version.asset_url" ] ).$results( asset );
				service.$( "generateAssetUrl" ).$args(
					  id          = assetId
					, versionId   = versionId
					, storagePath = asset.storage_path
					, folder      = asset.asset_folder
					, trashed     = false
				).$results( assetUrl );
				mockAssetVersionDao.$( "updateData", 1 );

				expect( service.getAssetUrl( id=assetId, versionId=versionId ) ).toBe( assetUrl );

				var callLog = mockAssetVersionDao.$callLog().updateData;
				expect( callLog.len() ).toBe( 1 );
				expect( callLog[1] ).toBe( { id=versionId, data={ asset_url=assetUrl } } );
			} );

		} );

		describe( "getDerivativeUrl()", function(){
			it( "should return an internal URL when no derivative DB record yet exists and queue the creation of the derivative", function(){
				var service    = _getService();
				var assetId    = CreateUUId();
				var derivative = "thumbnailyarh";
				var internalUrl = "/asset/#assetId#/#derivative#/blah/";

				service.$( "getAssetDerivative" ).$args(
					  assetId           = assetId
					, derivativeName    = derivative
					, versionId         = ""
					, selectFields      = [ "asset_derivative.id", "asset_derivative.asset_url", "asset_derivative.storage_path", "asset.asset_folder", "asset.active_version" ]
					, createIfNotExists = false
				).$results( QueryNew( '' ) );
				service.$( "getActiveAssetVersion", "" );
				service.$( "getDerivativeConfig", "" );
				service.$( "getDerivativeConfigHash", "" );
				service.$( "$isFeatureEnabled" ).$args( "assetQueue" ).$results( true );
				service.$( "getInternalAssetUrl" ).$args(
					  id         = assetId
					, versionId  = ""
					, derivative = derivative
					, trashed    = false
				).$results( internalUrl );
				mockAssetQueueService.$( "queueAssetGeneration" );

				expect( service.getDerivativeUrl( assetId=assetId, derivativeName=derivative ) ).toBe( internalUrl );

				var callLog = mockAssetQueueService.$callLog().queueAssetGeneration;

				expect( callLog.len() ).toBe( 1 );
				expect( callLog[ 1 ] ).toBe( {
					   assetId        = assetId
					 , derivativeName = derivative
					 , versionId      = ""
					 , configHash     = ""
				} );
			} );

			it( "should return an internal URL when no derivative DB record yet exists for specific asset version", function(){
				var service    = _getService();
				var assetId    = CreateUUId();
				var versionId  = CreateUUId();
				var derivative = "thumbnailyarh";
				var internalUrl = "/asset/#assetId#/#derivative#/blah/";

				service.$( "getActiveAssetVersion", "" );
				service.$( "getDerivativeConfig", "" );
				service.$( "getDerivativeConfigHash", "" );
				service.$( "$isFeatureEnabled" ).$args( "assetQueue" ).$results( false );
				service.$( "getAssetDerivative" ).$args(
					  assetId           = assetId
					, derivativeName    = derivative
					, versionId         = versionId
					, selectFields      = [ "asset_derivative.id", "asset_derivative.asset_url", "asset_derivative.storage_path", "asset.asset_folder", "asset.active_version" ]
					, createIfNotExists = false
				).$results( QueryNew( '' ) );
				service.$( "getInternalAssetUrl" ).$args(
					  id         = assetId
					, versionId  = versionId
					, derivative = derivative
					, trashed    = false
				).$results( internalUrl );

				expect( service.getDerivativeUrl( assetId=assetId, derivativeName=derivative, versionId=versionId ) ).toBe( internalUrl );
			} );

			it( "should return the saved URL against the DB record for the derivative if it exists", function(){
				var service          = _getService();
				var assetId          = CreateUUId();
				var derivative       = "thumbnailyarh";
				var savedUrl         = "/asset/#assetId#/#derivative#/#CreateUUId()#/";
				var derivativeRecord = QueryNew( 'id,asset_url,storage_path,asset_folder,active_version', 'varchar,varchar,varchar,varchar,varchar', [[ CreateUUId(), savedUrl, "/some/path",CreateUUId(),CreateUUId()]]);

				service.$( "getActiveAssetVersion", "" );
				service.$( "getDerivativeConfig", "" );
				service.$( "getDerivativeConfigHash", "" );
				service.$( "getAssetDerivative" ).$args(
					  assetId           = assetId
					, derivativeName    = derivative
					, versionId         = ""
					, selectFields      = [ "asset_derivative.id", "asset_derivative.asset_url", "asset_derivative.storage_path", "asset.asset_folder", "asset.active_version" ]
					, createIfNotExists = false
				).$results( derivativeRecord );

				expect( service.getDerivativeUrl( assetId=assetId, derivativeName=derivative ) ).toBe( savedUrl );
			} );

			it( "should generate and save the URL for the derivative when a DB record exists but no URL is stored", function(){
				var service          = _getService();
				var assetId          = CreateUUId();
				var derivative       = "thumbnailyarh";
				var generatedUrl     = "/asset/#assetId#/#derivative#/#CreateUUId()#/";
				var derivativeRecord = QueryNew( 'id,asset_url,storage_path,asset_folder,active_version', 'varchar,varchar,varchar,varchar,varchar', [[ CreateUUId(), "", "/some/path",CreateUUId(),CreateUUId()]]);

				service.$( "getActiveAssetVersion", "" );
				service.$( "getDerivativeConfig", "" );
				service.$( "getDerivativeConfigHash", "" );
				service.$( "getAssetDerivative" ).$args(
					  assetId           = assetId
					, derivativeName    = derivative
					, versionId         = ""
					, selectFields      = [ "asset_derivative.id", "asset_derivative.asset_url", "asset_derivative.storage_path", "asset.asset_folder", "asset.active_version" ]
					, createIfNotExists = false
				).$results( derivativeRecord );

				service.$( "generateAssetUrl" ).$args(
					  id          = assetId
					, storagePath = derivativeRecord.storage_path
					, folder      = derivativeRecord.asset_folder
					, derivative  = derivative
					, versionId   = ""
				).$results( generatedUrl );

				mockAssetDerivativeDao.$( "updateData", 1 );

				expect( service.getDerivativeUrl( assetId=assetId, derivativeName=derivative ) ).toBe( generatedUrl );

				var callLog = mockAssetDerivativeDao.$callLog().updateData;
				expect( callLog.len() ).toBe( 1 );
				expect( callLog[ 1 ] ).toBe( { id=derivativeRecord.id, data={ asset_url=generatedUrl } } );
			} );
		} );

		describe( "generateAssetUrl", function(){

			it( "should return public URL of asset as returned from the assets storage provider, when the asset has no access restrictions", function(){
				var service         = _getService();
				var assetId         = CreateUUId();
				var folder          = CreateUUId();
				var path            = "/blah/test.pdf";
				var storageProvider = CreateStub();
				var dummyUrl        = "https://www.static-site.com/" & CreateUUId();
				var permissions     = {
					  contextTree                        = [ assetId ]
					, restricted                         = false
					, fullLoginRequired                  = false
					, grantAcessToAllLoggedInUsers       = false
				};

				service.$( "getAssetPermissioningSettings" ).$args( assetId ).$results( permissions );
				service.$( "getStorageProviderForFolder" ).$args( folder ).$results( storageProvider );
				storageProvider.$( "getObjectUrl" ).$args( path ).$results( dummyUrl );

				expect( service.generateAssetUrl( id=assetId, storagePath=path, folder=folder ) ).toBe( dummyUrl );
			} );

			it( "should return internal URL of asset when its storage provider has no configured public URL", function(){
				var service         = _getService();
				var assetId         = CreateUUId();
				var folder          = CreateUUId();
				var path            = "/blah/test.pdf";
				var storageProvider = CreateStub();
				var storageUrl      = "";
				var internalUrl     = "/whatever/test/#CreateUUId()#/";
				var permissions     = {
					  contextTree                  = [ assetId ]
					, restricted                   = false
					, fullLoginRequired            = false
					, grantAcessToAllLoggedInUsers = false
				};

				service.$( "getAssetPermissioningSettings" ).$args( assetId ).$results( permissions );
				service.$( "getStorageProviderForFolder" ).$args( folder ).$results( storageProvider );
				service.$( "getInternalAssetUrl" ).$args( id=assetId, versionId="", trashed=false, derivative="" ).$results( internalUrl );
				storageProvider.$( "getObjectUrl" ).$args( path ).$results( storageUrl );

				expect( service.generateAssetUrl( id=assetId, storagePath=path, folder=folder ) ).toBe( internalUrl );
			} );

			it( "should return internal URL of asset when it has access restrictions", function(){
				var service         = _getService();
				var assetId         = CreateUUId();
				var folder          = CreateUUId();
				var path            = "/blah/test.pdf";
				var storageProvider = CreateStub();
				var internalUrl     = "/asset/#assetId#/";
				var permissions     = {
					  contextTree                        = [ assetId ]
					, restricted                         = true
					, fullLoginRequired                  = false
					, grantAcessToAllLoggedInUsers       = false
				};

				service.$( "getAssetPermissioningSettings" ).$args( assetId ).$results( permissions );
				service.$( "getInternalAssetUrl" ).$args( id=assetId, versionId="", trashed=false, derivative="" ).$results( internalUrl );

				expect( service.generateAssetUrl( id=assetId, storagePath=path, folder=folder ) ).toBe( internalUrl );
			} );

			it( "should return internal URL of asset when it is trashed", function(){
				var service         = _getService();
				var assetId         = CreateUUId();
				var folder          = CreateUUId();
				var path            = "/blah/test.pdf";
				var storageProvider = CreateStub();
				var storageUrl      = "";
				var internalUrl     = "/whatever/test/#CreateUUId()#/";

				service.$( "getInternalAssetUrl" ).$args( id=assetId, versionId="", trashed=true, derivative="" ).$results( internalUrl );

				expect( service.generateAssetUrl( id=assetId, storagePath=path, folder=folder, trashed=true ) ).toBe( internalUrl );
			} );

			it( "should check a derivative's permissions to determine public/internal URL checking when a derivative is also passed", function(){
				var service         = _getService();
				var assetId         = CreateUUId();
				var derivative      = CreateUUId();
				var folder          = CreateUUId();
				var path            = "/blah/test.pdf";
				var storageProvider = CreateStub();
				var dummyUrl        = "https://www.static-site.com/" & CreateUUId();

				service.$( "getStorageProviderForFolder" ).$args( folder ).$results( storageProvider );
				service.$( "isDerivativePubliclyAccessible" ).$args( derivative ).$results( true );
				storageProvider.$( "getObjectUrl" ).$args( path ).$results( dummyUrl );

				expect( service.generateAssetUrl( id=assetId, storagePath=path, folder=folder, derivative=derivative ) ).toBe( dummyUrl );
			} );

			it( "should ensure derivative is passed to internal URL calculation when derivative passed", function(){
				var service         = _getService();
				var assetId         = CreateUUId();
				var derivative      = CreateUUId();
				var folder          = CreateUUId();
				var path            = "/blah/test.pdf";
				var storageProvider = CreateStub();
				var internalUrl     = "/test/" & CreateUUId();
				var permissions     = {
					  contextTree                  = [ assetId ]
					, restricted                   = true
					, fullLoginRequired            = false
					, grantAcessToAllLoggedInUsers = false
				};

				service.$( "isDerivativePubliclyAccessible" ).$args( derivative ).$results( false );
				service.$( "getAssetPermissioningSettings" ).$args( assetId ).$results( permissions );
				service.$( "getInternalAssetUrl" ).$args(
					  id         = assetId
					, versionId  = ""
					, trashed    = false
					, derivative = derivative
				).$results( internalUrl );

				expect( service.generateAssetUrl( id=assetId, storagePath=path, folder=folder, derivative=derivative ) ).toBe( internalUrl );
			} );
		} );

		describe( "getInternalAssetUrl", function(){

			it( "should take the URL encoded form, /asset/{assetid}/, when no version id supplied", function(){
				var service = _getService();
				var assetId = CreateUUId();

				expect( service.getInternalAssetUrl( id=assetId ) ).toBe( "/asset/#UrlEncodedFormat( assetId )#/" );
			} );

			it( "should take the URL encoded form, /asset/{assetid}.{versionid}/, when version id supplied", function(){
				var service   = _getService();
				var assetId   = CreateUUId();
				var versionId = CreateUUId();

				expect( service.getInternalAssetUrl( id=assetId, versionId=versionId ) ).toBe( "/asset/#UrlEncodedFormat( assetId )#.#UrlEncodedFormat( versionId )#/" );
			} );

			it( "should add derivative id and signature to the URL when derivate details passed", function(){
				var service    = _getService();
				var assetId    = CreateUUId();
				var derivative = CreateUUId();
				var signature  = CreateUUId();

				service.$( "getDerivativeConfigSignature" ).$args( derivative ).$results( signature );

				expect( service.getInternalAssetUrl(
					  id         = assetId
					, derivative = derivative
				) ).toBe( "/asset/#UrlEncodedFormat( assetId )#/#UrlEncodedFormat( derivative )#/#UrlEncodedFormat( signature )#/" );
			} );

			it( "should prepend the assetId in the URL with the $ symbol when the asset is trashed", function(){
				var service = _getService();
				var assetId = CreateUUId();

				expect( service.getInternalAssetUrl( id=assetId, trashed=true ) ).toBe( "/asset/$#UrlEncodedFormat( assetId )#/" );
			} );

		} );

		describe( "getAssetDimensions", function(){

			it( "should return width and height from the asset derivative record if a derivative is supplied", function(){
				var service    = _getService();
				var assetId    = CreateUUId();
				var derivative = "myDerivative";

				service.$( "getActiveAssetVersion" ).$results( "" );
				service.$( "getAssetDerivative"    ).$results( queryNew( "width,height", "int,int", [ 100, 200 ] ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "width,height", "int,int", [ 300, 400 ] ) );
				service.$( "getAsset"              ).$results( queryNew( "width,height", "int,int", [ 500, 600 ] ) );

				expect( service.getAssetDimensions( id=assetId, derivativeName=derivative ) ).toBe( { width:100, height:200 } );
			} );

			it( "should estimate width and height based the asset record if derivative is supplied but has no dimensions", function(){
				var service    = _getService();
				var assetId    = CreateUUId();
				var derivative = "myDerivative";

				service.$( "getActiveAssetVersion" ).$results( "" );
				service.$( "getAssetDerivative"    ).$results( queryNew( "" ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "width,height", "int,int", [ 300, 400 ] ) );
				service.$( "getAsset"              ).$results( queryNew( "width,height", "int,int", [ 500, 600 ] ) );
				service.$( "_estimateDerivativeDimensions" ).$args( 500, 600, derivative ).$results( { width:50, height:60 } );

				expect( service.getAssetDimensions( id=assetId, derivativeName=derivative ) ).toBe( { width:50, height:60 } );
			} );

			it( "should estimate width and height based the asset version record if derivative is supplied but has no dimensions, and versions exist", function(){
				var service    = _getService();
				var assetId    = CreateUUId();
				var versionId  = CreateUUId();
				var derivative = "myDerivative";

				service.$( "getActiveAssetVersion" ).$results( versionId );
				service.$( "getAssetDerivative"    ).$results( queryNew( "" ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "width,height", "int,int", [ 300, 400 ] ) );
				service.$( "getAsset"              ).$results( queryNew( "width,height", "int,int", [ 500, 600 ] ) );
				service.$( "_estimateDerivativeDimensions" ).$args( 300, 400, derivative ).$results( { width:30, height:40 } );

				expect( service.getAssetDimensions( id=assetId, derivativeName=derivative ) ).toBe( { width:30, height:40 } );
			} );

			it( "should return width and height from the asset record if no derivative is supplied and no versions exist and no versionId is supplied", function(){
				var service = _getService();
				var assetId = CreateUUId();

				service.$( "getActiveAssetVersion" ).$results( "" );
				service.$( "getAssetDerivative"    ).$results( queryNew( "width,height", "int,int", [ 100, 200 ] ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "width,height", "int,int", [ 300, 400 ] ) );
				service.$( "getAsset"              ).$results( queryNew( "width,height", "int,int", [ 500, 600 ] ) );

				expect( service.getAssetDimensions( id=assetId ) ).toBe( { width:500, height:600 } );
			} );

			it( "should return width and height from the asset version record if no derivative is supplied and versions exist", function(){
				var service   = _getService();
				var assetId   = CreateUUId();
				var versionId = CreateUUId();

				service.$( "getActiveAssetVersion" ).$results( versionId );
				service.$( "getAssetDerivative"    ).$results( queryNew( "width,height", "int,int", [ 100, 200 ] ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "width,height", "int,int", [ 300, 400 ] ) );
				service.$( "getAsset"              ).$results( queryNew( "width,height", "int,int", [ 500, 600 ] ) );

				expect( service.getAssetDimensions( id=assetId ) ).toBe( { width:300, height:400 } );
			} );

			it( "should return width and height from the asset version record if no derivative is supplied and versionId is supplied", function(){
				var service   = _getService();
				var assetId   = CreateUUId();
				var versionId = CreateUUId();

				service.$( "getActiveAssetVersion" ).$results( "" );
				service.$( "getAssetDerivative"    ).$results( queryNew( "width,height", "int,int", [ 100, 200 ] ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "width,height", "int,int", [ 300, 400 ] ) );
				service.$( "getAsset"              ).$results( queryNew( "width,height", "int,int", [ 500, 600 ] ) );

				expect( service.getAssetDimensions( id=assetId, versionId=versionId ) ).toBe( { width:300, height:400 } );
			} );

			it( "should return an empty struct if versions do not exist and asset is not found or has no dimensions", function(){
				var service = _getService();
				var assetId = CreateUUId();

				service.$( "getActiveAssetVersion" ).$results( "" );
				service.$( "getAssetDerivative"    ).$results( queryNew( "width,height", "int,int", [ 100, 200 ] ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "width,height", "int,int", [ 300, 400 ] ) );
				service.$( "getAsset"              ).$results( queryNew( "" ) );

				expect( service.getAssetDimensions( id=assetId ) ).toBe( {} );
			} );

			it( "should return an empty struct if versions exist and asset version is not found or has no dimensions", function(){
				var service   = _getService();
				var assetId   = CreateUUId();
				var versionId = createUUID();

				service.$( "getActiveAssetVersion" ).$results( versionId );
				service.$( "getAssetDerivative"    ).$results( queryNew( "width,height", "int,int", [ 100, 200 ] ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "" ) );
				service.$( "getAsset"              ).$results( queryNew( "width,height", "int,int", [ 500, 600 ] ) );

				expect( service.getAssetDimensions( id=assetId ) ).toBe( {} );
			} );

			it( "should return an empty struct if versionId is supplied and asset version is not found or has no dimensions", function(){
				var service   = _getService();
				var assetId   = CreateUUId();
				var versionId = createUUID();

				service.$( "getActiveAssetVersion" ).$results( "" );
				service.$( "getAssetDerivative"    ).$results( queryNew( "width,height", "int,int", [ 100, 200 ] ) );
				service.$( "getAssetVersion"       ).$results( queryNew( "" ) );
				service.$( "getAsset"              ).$results( queryNew( "width,height", "int,int", [ 500, 600 ] ) );

				expect( service.getAssetDimensions( id=assetId, versionId=versionId ) ).toBe( {} );
			} );

		} );

		describe( "Auditing asset changes made in a background task", function(){

			it( "should record the supplied admin user when assets are moved", function(){
				var service  = _getService();
				var assetIds = [ CreateUUId(), CreateUUId() ];
				var folderId = CreateUUId();
				var userId   = CreateUUId();

				service.$( "$audit" );
				service.$( "getFolder", QueryNew( "id,label", "varchar,varchar", [ [ folderId, "Test folder" ] ] ) );
				service.$( "areAssetsAllowedInFolder", true );
				service.$( "ensureAssetsAreInCorrectLocation", true );
				mockAssetDao.$( "updateData", 1 );

				service.moveAssetsInBgThread( assetIds=assetIds, toFolder=folderId, auditUserId=userId );

				var auditCalls = service.$callLog()[ "$audit" ];

				expect( ArrayLen( auditCalls ) ).toBe( 1 );
				expect( auditCalls[ 1 ].action ).toBe( "move_assets" );
				expect( auditCalls[ 1 ].userId ).toBe( userId );
				expect( auditCalls[ 1 ].detail ).toBe( { assetIds=assetIds, toFolder=folderId } );
			} );

			it( "should record the supplied admin user when an asset is trashed", function(){
				var service = _getServiceForDeletion();
				var assetId = CreateUUId();
				var userId  = CreateUUId();

				mockAssetDao.$( "selectData", QueryNew( "id,storage_path,title,asset_folder,active_version", "varchar,varchar,varchar,varchar,varchar", [ [ assetId, "/test.png", "Test", "folder", "" ] ] ) );

				service.trashAsset( id=assetId, auditUserId=userId );

				var auditCalls = service.$callLog()[ "$audit" ];

				expect( ArrayLen( auditCalls ) ).toBe( 1 );
				expect( auditCalls[ 1 ].action ).toBe( "trash_asset" );
				expect( auditCalls[ 1 ].userId ).toBe( userId );
			} );

			it( "should record the supplied admin user when an asset is permanently deleted", function(){
				var service = _getServiceForDeletion();
				var assetId = CreateUUId();
				var userId  = CreateUUId();

				mockAssetDao.$( "selectData", QueryNew( "id,trashed_path,title,asset_folder", "varchar,varchar,varchar,varchar", [ [ assetId, "/test.png", "Test", "folder" ] ] ) );

				service.permanentlyDeleteAsset( id=assetId, auditUserId=userId );

				var auditCalls = service.$callLog()[ "$audit" ];

				expect( ArrayLen( auditCalls ) ).toBe( 1 );
				expect( auditCalls[ 1 ].action ).toBe( "permanently_delete_asset" );
				expect( auditCalls[ 1 ].userId ).toBe( userId );
			} );

			it( "should record the supplied admin user when assets are restored", function(){
				var service  = _getServiceForDeletion();
				var assetId  = CreateUUId();
				var folderId = CreateUUId();
				var userId   = CreateUUId();

				service.$( "getFolder", QueryNew( "id,label", "varchar,varchar", [ [ folderId, "Test folder" ] ] ) );
				service.$( "areAssetsAllowedInFolder", true );
				service.$( "getAsset", QueryNew( "original_title,file_name,asset_type,trashed_path,asset_folder,active_version", "varchar,varchar,varchar,varchar,varchar,varchar", [ [ "Test", "test", "png", "/trash.png", "folder", "" ] ] ) );
				service.$( "_restoreAssociatedFiles" );
				service.$( "_ensureUniqueTitle", "Test" );

				service.restoreAssets( assetIds=[ assetId ], folderId=folderId, auditUserId=userId );

				var auditCalls = service.$callLog()[ "$audit" ];

				expect( ArrayLen( auditCalls ) ).toBe( 1 );
				expect( auditCalls[ 1 ].action ).toBe( "restore_assets" );
				expect( auditCalls[ 1 ].userId ).toBe( userId );
				expect( auditCalls[ 1 ].detail ).toBe( { assetIds=[ assetId ], folderId=folderId } );
			} );

			it( "should record the logged in admin user when no admin user is supplied", function(){
				var service = _getServiceForDeletion();
				var assetId = CreateUUId();
				var userId  = CreateUUId();

				service.$( "$getAdminLoggedInUserId", userId );
				mockAssetDao.$( "selectData", QueryNew( "id,storage_path,title,asset_folder,active_version", "varchar,varchar,varchar,varchar,varchar", [ [ assetId, "/test.png", "Test", "folder", "" ] ] ) );

				service.trashAsset( assetId );

				expect( service.$callLog()[ "$audit" ][ 1 ].userId ).toBe( userId );
			} );
		} );

		describe( "Folder upload restrictions when no folder in the chain sets a max file size", function(){

			it( "should fall back to the configured system default max file size", function(){
				var service  = _getService( defaultMaxFileSize="25" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", {} );

				expect( service.getFolderRestrictions( id=folderId ).maxFileSize ).toBe( 25 );
			} );

			it( "should fall back to 10 MB when the configured system default is blank", function(){
				var service  = _getService( defaultMaxFileSize="" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", {} );

				expect( service.getFolderRestrictions( id=folderId ).maxFileSize ).toBe( 10 );
			} );

			it( "should treat a configured system default of zero as no limit", function(){
				var service  = _getService( defaultMaxFileSize="0" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings" ).$callback( function(){ return {}; } );
				service.$( "getFolder", QueryNew( "id,label", "varchar,varchar", [ [ folderId, "test" ] ] ) );
				mockAssetDao.$( "dataExists", false );

				expect( service.getDefaultMaxFileSize() ).toBe( 0 );
				expect( service.getFolderRestrictions( id=folderId ).maxFileSize ).toBe( 0 );
				expect( service.isAssetAllowedInFolder( type="pdf", size=500 * 1048576, folderId=folderId ) ).toBeTrue();
			} );

			it( "should still apply an ancestor folder limit when the system default is zero", function(){
				var service  = _getService( defaultMaxFileSize="0" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", { max_filesize_in_mb=5 } );
				service.$( "getFolder", QueryNew( "id,label", "varchar,varchar", [ [ folderId, "test" ] ] ) );
				mockAssetDao.$( "dataExists", false );

				expect( service.isAssetAllowedInFolder( type="pdf", size=6 * 1048576, folderId=folderId ) ).toBeFalse();
			} );

			it( "should use the max file size inherited from an ancestor folder over the system default", function(){
				var service  = _getService( defaultMaxFileSize="25" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", { max_filesize_in_mb=120 } );

				expect( service.getFolderRestrictions( id=folderId ).maxFileSize ).toBe( 120 );
			} );

			it( "should reject an upload larger than the configured system default", function(){
				var service  = _getService( defaultMaxFileSize="5" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", {} );
				service.$( "getFolder", QueryNew( "id,label", "varchar,varchar", [ [ folderId, "test" ] ] ) );
				mockAssetDao.$( "dataExists", false );

				expect( service.isAssetAllowedInFolder( type="pdf", size=6 * 1048576, folderId=folderId ) ).toBeFalse();

				service.$( "getCascadingFolderSettings", {} );

				expect( service.isAssetAllowedInFolder( type="pdf", size=4 * 1048576, folderId=folderId ) ).toBeTrue();
			} );

			it( "should accept an upload above the system default when an ancestor folder allows it", function(){
				var service  = _getService( defaultMaxFileSize="5" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", { max_filesize_in_mb=20 } );
				service.$( "getFolder", QueryNew( "id,label", "varchar,varchar", [ [ folderId, "test" ] ] ) );
				mockAssetDao.$( "dataExists", false );

				expect( service.isAssetAllowedInFolder( type="pdf", size=8 * 1048576, folderId=folderId ) ).toBeTrue();
			} );

			it( "should return the allowed file types inherited from an ancestor folder as period prefixed extensions", function(){
				var service  = _getService( defaultMaxFileSize="5" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", { allowed_filetypes="pdf" } );
				mockFileTypesService.$( "expandTypeList" ).$args( types=[ "pdf" ], prefixExtensionsWithPeriod=true ).$results( [ ".pdf" ] );

				expect( service.getFolderRestrictions( id=folderId ).allowedExtensions ).toBe( ".pdf" );
			} );

		} );

		describe( "Folder upload restrictions when a folder sets a max file size of zero", function(){

			it( "should return zero rather than the system default when the folder sets zero", function(){
				var service  = _getService( defaultMaxFileSize="25" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", { max_filesize_in_mb="0" } );

				expect( service.getFolderRestrictions( id=folderId ).maxFileSize ).toBe( 0 );
			} );

			it( "should allow an upload of any size into a folder that sets zero", function(){
				var service  = _getService( defaultMaxFileSize="5" );
				var folderId = CreateUUId();

				service.$( "getCascadingFolderSettings", { max_filesize_in_mb="0" } );
				service.$( "getFolder", QueryNew( "id,label", "varchar,varchar", [ [ folderId, "test" ] ] ) );
				mockAssetDao.$( "dataExists", false );

				expect( service.isAssetAllowedInFolder( type="pdf", size=500 * 1048576, folderId=folderId ) ).toBeTrue();
			} );

			it( "should inherit zero for a sub-folder with a blank max file size beneath a zero parent", function(){
				var service  = _getService( defaultMaxFileSize="5" );
				var childId  = CreateUUId();
				var parentId = CreateUUId();

				service.$( "getFolder", QueryNew( "id,max_filesize_in_mb,allowed_filetypes", "varchar,varchar,varchar", [ [ childId, "", "" ] ] ) );
				service.$( "getFolderAncestors", QueryNew( "id,max_filesize_in_mb,allowed_filetypes", "varchar,varchar,varchar", [ [ parentId, "0", "" ] ] ) );

				var cascaded = service.getCascadingFolderSettings( id=childId, settings=[ "max_filesize_in_mb", "allowed_filetypes" ] );

				expect( cascaded.max_filesize_in_mb ?: "" ).toBe( "0" );
				expect( service.getFolderRestrictions( id=childId ).maxFileSize ).toBe( 0 );
			} );

		} );
	}


	private any function _getServiceForDeletion() {
		var service             = _getService();
		var mockStorageProvider = CreateStub();

		mockStorageProvider.$( "softDeleteObject", "/trash.png" );
		mockStorageProvider.$( "deleteObject" );
		mockStorageProvider.$( "restoreObject" );

		service.$( "$audit" );
		service.$( "$raiseError" );
		service.$( "isAssetAccessRestricted", false );
		service.$( "getStorageProviderForFolder", mockStorageProvider );
		service.$( "_deleteAssociatedFiles" );
		mockAssetDao.$( "updateData", 1 );
		mockAssetDao.$( "deleteData", 1 );
		mockAssetVersionDao.$( "updateData", 1 );
		mockAssetVersionDao.$( "deleteData", 1 );
		mockAssetDerivativeDao.$( "updateData", 1 );
		mockAssetDerivativeDao.$( "deleteData", 1 );

		return service;
	}

	private any function _getService( string defaultMaxFileSize="10" ) {
		mockDefaultStorageProvider     = CreateStub();
		mockDocumentMetadataService    = CreateStub();
		mockStorageLocationService     = CreateStub();
		mockStorageProviderService     = CreateStub();
		mockAssetDao                   = CreateStub();
		mockAssetVersionDao            = CreateStub();
		mockAssetFolderDao             = CreateStub();
		mockAssetDerivativeDao         = CreateStub();
		mockAssetQueueService          = CreateStub();
		mockAssetMetaDao               = CreateStub();
		assetCache                     = CreateStub();
		mockDerivativeGeneratorService = CreateStub();
		mockfileTypesService           = CreateStub();
		configuredDerivatives          = {};
		configuredFolders              = {};

		var service = CreateObject( "preside.system.services.assetManager.AssetManagerService" );

		service = CreateMock( object=service );

		service.$( "$getPresideObject" ).$args( "asset"            ).$results( mockAssetDao           );
		service.$( "$getPresideObject" ).$args( "asset_version"    ).$results( mockAssetVersionDao    );
		service.$( "$getPresideObject" ).$args( "asset_folder"     ).$results( mockAssetFolderDao     );
		service.$( "$getPresideObject" ).$args( "asset_derivative" ).$results( mockAssetDerivativeDao );
		service.$( "$getPresideObject" ).$args( "asset_meta"       ).$results( mockAssetMetaDao       );
		service.$( "_setupSystemFolders" );
		service.$( "_migrateFromLegacyRecycleBinApproach" );
		service.$( "$isFeatureEnabled" ).$args( "assetManager" ).$results( true );

		assetCache.$( "clearByKeySnippet" );

		return service.init(
			  defaultStorageProvider     = mockDefaultStorageProvider
			, documentMetadataService    = mockDocumentMetadataService
			, storageLocationService     = mockStorageLocationService
			, storageProviderService     = mockStorageProviderService
			, assetQueueService          = mockAssetQueueService
			, derivativeGeneratorService = mockDerivativeGeneratorService
			, configuredDerivatives      = configuredDerivatives
			, fileTypesService           = mockFileTypesService
			, configuredFolders          = configuredFolders
			, renderedAssetCache         = assetCache
			, defaultMaxFileSize         = arguments.defaultMaxFileSize
		);

	}

}
