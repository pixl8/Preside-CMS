/**
 * @feature presideForms and admin
 */
component {

	property name="adminLoginProviderService" inject="adminLoginProviderService";

	public string function index( event, rc, prc, args={} ) {
		var userId = args.savedData.id ?: "";

		args.providers = adminLoginProviderService.listProviderOptionsForUserForm( userId=userId );

		if ( !Len( Trim( args.defaultValue ?: "" ) ) && !Len( Trim( userId ) ) ) {
			args.defaultValue = adminLoginProviderService.getDefaultAllowedLoginProvidersForNewUser();
		}

		if ( ( args.defaultValue ?: "" ) == "none" ) {
			args.defaultValue = "";
		}

		return renderView( view="/formcontrols/adminLoginProvidersPicker/index", args=args );
	}

}
