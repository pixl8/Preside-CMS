/**
 * @feature emailCenter
 */
component {

	property name="presideObjectService" inject="presideObjectService";

	private boolean function isEnabled() {
		return isFeatureEnabled( "admin" ) && presideObjectService.objectExists( "security_user" ) && presideObjectService.fieldExists( "security_user", "allow_password_login" );
	}

	private void function run() {
		presideObjectService.updateData(
			  objectName = "security_user"
			, filter     = "password is not null and password != ''"
			, data       = { allow_password_login = true }
		);
	}

}
