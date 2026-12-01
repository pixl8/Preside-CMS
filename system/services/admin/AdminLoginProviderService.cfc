/**
 * @presideService true
 * @singleton      true
 * @feature        admin
 */
component {

	property name="loginService" inject="loginService";

// CONSTRUCTOR
	public any function init() {
		return this;
	}

// PUBLIC API METHODS
	public string function renderProviderLoginPrompt(
		  required string  provider
		, required string  postLoginUrl
		, required numeric position
	) {
		var viewletEvent = "admin.loginProvider.#provider#.prompt";
		var coldbox      = $getColdbox();

		if ( coldbox.viewletExists( viewletEvent ) ) {
			return coldbox.renderViewlet( event=viewletEvent, args={
				  postLoginUrl = arguments.postLoginUrl
				, position     = arguments.position
			} );
		}

		throw( type="preside.admin.login.provider.not.found", message="The login provider, [#provider#], has not implemented a 'admin.loginProvider.#provider#.prompt' viewlet. All providers must provide this handler to be user accessible from the login prompt." );
	}

	public boolean function isProviderEnabled( required string provider ) {
		var providers = listProviders();

		return ArrayFindNoCase( providers, arguments.provider );
	}

	public array function listProviders() {
		var providers = $getColdbox().getSetting( "adminLoginProviders" );

		return IsArray( providers ) ? providers : [];
	}

	/**
	 * Returns provider option structs for the admin user form checkbox list.
	 * Each item: { id, title }
	 *
	 * @userId Empty for add form; when set, used to decide whether preside may be shown under restriction.
	 */
	public array function listProviderOptionsForUserForm( string userId="" ) {
		var options   = [];
		var providers = listProvidersForUserForm( userId=arguments.userId );

		for( var providerId in providers ) {
			options.append( {
				  id    = providerId
				, title = getProviderTitle( providerId )
			} );
		}

		return options;
	}

	public array function listProvidersForUserForm( string userId="" ) {
		var providers = Duplicate( listProviders() );

		if ( !shouldShowPresideProviderForUser( userId=arguments.userId ) ) {
			providers = providers.filter( function( providerId ) {
				return CompareNoCase( providerId, "preside" ) != 0;
			} );
		}

		return providers;
	}

	public boolean function hasNonPresideProvider() {
		for( var providerId in listProviders() ) {
			if ( CompareNoCase( providerId, "preside" ) != 0 ) {
				return true;
			}
		}

		return false;
	}

	public boolean function isRestrictPresideToSystemUserEnabled() {
		if ( !$helpers.isTrue( $getPresideSetting( "admin-login-security", "restrict_preside_login_to_system_user", false ) ) ) {
			return false;
		}

		return hasNonPresideProvider();
	}

	public boolean function shouldShowPresideProviderForUser( string userId="" ) {
		if ( !isRestrictPresideToSystemUserEnabled() ) {
			return true;
		}

		if ( !Len( Trim( arguments.userId ) ) ) {
			return false;
		}

		return arguments.userId == loginService.getSystemUserId();
	}

	public string function getProviderTitle( required string providerId ) {
		return $translateResource(
			  uri          = "admin.loginProviders:#arguments.providerId#.title"
			, defaultValue = arguments.providerId
		);
	}

	public string function getDefaultAllowedLoginProvidersForNewUser() {
		var providers = listProvidersForUserForm( userId="" );

		if ( !providers.len() ) {
			return "none";
		}

		if ( ArrayFindNoCase( providers, "preside" ) ) {
			return "preside";
		}

		return providers[ 1 ];
	}

	public string function normaliseAllowedLoginProviders( string providers="" ) {
		var value = Trim( arguments.providers ?: "" );

		if ( !Len( value ) ) {
			return "none";
		}

		return value;
	}

	public string function prepareAllowedLoginProvidersForSave(
		  string providers = ""
		, string userId    = ""
	) {
		var value = normaliseAllowedLoginProviders( arguments.providers );

		if ( value == "none" ) {
			return value;
		}

		if ( shouldShowPresideProviderForUser( userId=arguments.userId ) ) {
			return value;
		}

		var filtered = ListToArray( value ).filter( function( providerId ) {
			return CompareNoCase( Trim( providerId ), "preside" ) != 0;
		} );

		if ( !filtered.len() ) {
			return "none";
		}

		return ArrayToList( filtered );
	}

}