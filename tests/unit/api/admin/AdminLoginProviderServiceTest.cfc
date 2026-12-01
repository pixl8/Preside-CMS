component extends="tests.resources.HelperObjects.PresideBddTestCase" {

	function run() {
		describe( "renderProviderLoginPrompt()", function(){
			it( "should call the login provider's handler by convention, returning the string result", function(){
				var service      = _getService();
				var provider     = "preside";
				var rendered     = CreateUUId();
				var postLoginUrl = "https://#CreateUUId()#/";
				var position     = 4;

				mockColdbox.$( "renderViewlet" ).$args(
					  event = "admin.loginProvider.#provider#.prompt"
					, args  = { position=position, postLoginUrl=postLoginUrl }
				).$results( rendered );
				mockColdbox.$( "viewletExists" ).$args( "admin.loginProvider.#provider#.prompt" ).$results( true );

				expect( service.renderProviderLoginPrompt(
					  provider     = provider
					, postLoginUrl = postLoginUrl
					, position     = position
				) ).toBe( rendered );
			} );

			it( "should throw an informative error when the login provider's handler does not exist", function(){
				var service      = _getService();
				var provider     = "google";
				var postLoginUrl = "https://#CreateUUId()#/";
				var position     = 1;

				mockColdbox.$( "viewletExists" ).$args( "admin.loginProvider.#provider#.prompt" ).$results( false );

				expect( function() {
					service.renderProviderLoginPrompt(
						  provider     = provider
						, postLoginUrl = postLoginUrl
						, position     = position
					);
				} ).toThrow( "preside.admin.login.provider.not.found" );
			} );
		});

		describe( "isProviderEnabled()", function(){
			it( "should return whether or not the provider is in list of configured providers", function(){
				var service = _getService();
				var providers = [ "test", "providers" ];

				mockColdbox.$( "getSetting" ).$args( "adminLoginProviders" ).$results( providers );

				expect( service.isProviderEnabled( "test" ) ).toBeTrue();
				expect( service.isProviderEnabled( "providers" ) ).toBeTrue();
				expect( service.isProviderEnabled( CreateUUId() ) ).toBeFalse();
			} );
		} );

		describe( "listProvidersForUserForm()", function(){
			it( "should return all configured providers when preside is not restricted", function(){
				var service = _getService( providers=[ "preside", "sso" ], restrictPreside=false );

				expect( ArrayToList( service.listProvidersForUserForm( userId="" ) ) ).toBe( "preside,sso" );
			} );

			it( "should omit preside on add form when restriction is enabled and an SSO provider exists", function(){
				var service = _getService( providers=[ "preside", "sso" ], restrictPreside=true );

				expect( ArrayToList( service.listProvidersForUserForm( userId="" ) ) ).toBe( "sso" );
			} );

			it( "should omit preside when editing a non-system user under restriction", function(){
				var service = _getService(
					  providers       = [ "preside", "sso" ]
					, restrictPreside = true
					, systemUserId    = "system-user-id"
				);

				expect( ArrayToList( service.listProvidersForUserForm( userId="other-user" ) ) ).toBe( "sso" );
			} );

			it( "should keep preside when editing the system user under restriction", function(){
				var service = _getService(
					  providers       = [ "preside", "sso" ]
					, restrictPreside = true
					, systemUserId    = "system-user-id"
				);

				expect( ArrayToList( service.listProvidersForUserForm( userId="system-user-id" ) ) ).toBe( "preside,sso" );
			} );

			it( "should not restrict when only preside is configured", function(){
				var service = _getService( providers=[ "preside" ], restrictPreside=true );

				expect( ArrayToList( service.listProvidersForUserForm( userId="" ) ) ).toBe( "preside" );
			} );
		} );

		describe( "getDefaultAllowedLoginProvidersForNewUser()", function(){
			it( "should default to preside when available and not restricted", function(){
				var service = _getService( providers=[ "preside", "sso" ], restrictPreside=false );

				expect( service.getDefaultAllowedLoginProvidersForNewUser() ).toBe( "preside" );
			} );

			it( "should default to the first non-preside provider when preside is restricted", function(){
				var service = _getService( providers=[ "preside", "sso" ], restrictPreside=true );

				expect( service.getDefaultAllowedLoginProvidersForNewUser() ).toBe( "sso" );
			} );

			it( "should default to none when no providers are available", function(){
				var service = _getService( providers=[], restrictPreside=false );

				expect( service.getDefaultAllowedLoginProvidersForNewUser() ).toBe( "none" );
			} );
		} );

		describe( "normaliseAllowedLoginProviders()", function(){
			it( "should convert empty values to none", function(){
				var service = _getService();

				expect( service.normaliseAllowedLoginProviders( "" ) ).toBe( "none" );
				expect( service.normaliseAllowedLoginProviders() ).toBe( "none" );
			} );

			it( "should leave non-empty lists unchanged", function(){
				var service = _getService();

				expect( service.normaliseAllowedLoginProviders( "preside,sso" ) ).toBe( "preside,sso" );
				expect( service.normaliseAllowedLoginProviders( "none" ) ).toBe( "none" );
			} );
		} );

		describe( "prepareAllowedLoginProvidersForSave()", function(){
			it( "should normalise empty submit to none", function(){
				var service = _getService( providers=[ "preside", "sso" ], restrictPreside=false );

				expect( service.prepareAllowedLoginProvidersForSave( providers="", userId="" ) ).toBe( "none" );
			} );

			it( "should strip preside for non-system users when restricted", function(){
				var service = _getService(
					  providers       = [ "preside", "sso" ]
					, restrictPreside = true
					, systemUserId    = "system-user-id"
				);

				expect( service.prepareAllowedLoginProvidersForSave(
					  providers = "preside,sso"
					, userId    = "other-user"
				) ).toBe( "sso" );
			} );

			it( "should return none when stripping preside leaves nothing", function(){
				var service = _getService(
					  providers       = [ "preside", "sso" ]
					, restrictPreside = true
					, systemUserId    = "system-user-id"
				);

				expect( service.prepareAllowedLoginProvidersForSave(
					  providers = "preside"
					, userId    = ""
				) ).toBe( "none" );
			} );

			it( "should allow preside for the system user when restricted", function(){
				var service = _getService(
					  providers       = [ "preside", "sso" ]
					, restrictPreside = true
					, systemUserId    = "system-user-id"
				);

				expect( service.prepareAllowedLoginProvidersForSave(
					  providers = "preside"
					, userId    = "system-user-id"
				) ).toBe( "preside" );
			} );
		} );

		describe( "listProviderOptionsForUserForm()", function(){
			it( "should return id and title for each visible provider", function(){
				var service = _getService( providers=[ "preside", "sso" ], restrictPreside=false );
				var options = [];

				service.$( "getProviderTitle" ).$callback( function( required string providerId ) {
					return arguments.providerId & "-title";
				} );

				options = service.listProviderOptionsForUserForm();

				expect( options.len() ).toBe( 2 );
				expect( options[ 1 ].id ).toBe( "preside" );
				expect( options[ 1 ].title ).toBe( "preside-title" );
				expect( options[ 2 ].id ).toBe( "sso" );
				expect( options[ 2 ].title ).toBe( "sso-title" );
			} );
		} );
	}

	private any function _getService(
		  array   providers       = [ "preside" ]
		, boolean restrictPreside = false
		, string  systemUserId    = "system-user-id"
	) {
		var service = createMock( object=new preside.system.services.admin.AdminLoginProviderService() );

		mockColdbox      = CreateStub();
		mockLoginService = CreateStub();
		mockHelpers      = { isTrue=function( required any value ) {
			return IsBoolean( arguments.value ) && arguments.value;
		} };

		mockColdbox.$( "getSetting" ).$args( "adminLoginProviders" ).$results( arguments.providers );
		mockLoginService.$( "getSystemUserId", arguments.systemUserId );

		var restrictFlag = arguments.restrictPreside;

		service.$( "$getColdbox", mockColdbox );
		service.$( "$raiseError" );
		service.$( "$getPresideSetting" ).$callback( function( category, setting, default ) {
			if ( arguments.setting == "restrict_preside_login_to_system_user" ) {
				return restrictFlag;
			}
			return arguments.default ?: "";
		} );
		service.$( "$translateResource" ).$callback( function( uri, defaultValue ) {
			return arguments.defaultValue ?: arguments.uri;
		} );
		service.$property( propertyName="$helpers", mock=mockHelpers );
		service.$property( propertyName="loginService", mock=mockLoginService );

		return service;
	}

}
