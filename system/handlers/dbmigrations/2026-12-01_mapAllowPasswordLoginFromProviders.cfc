/**
 * Map legacy allowed_login_providers values onto allow_password_login.
 *
 * blank / contains "preside" → true
 * "none" or list without "preside" → false
 *
 * Also sets allow_password_login=true for passworded users when the flag
 * is still null and the legacy list is blank (Preside password available).
 *
 * @feature admin
 */
component {

	private void function run() {
		var userDao = getPresideObject( "security_user" );

		userDao.updateData(
			  filter       = "( allowed_login_providers is null or allowed_login_providers = :emptyProviders or allowed_login_providers like :presideExact or allowed_login_providers like :presideStart or allowed_login_providers like :presideMid or allowed_login_providers like :presideEnd )"
			, filterParams = {
				  emptyProviders = ""
				, presideExact   = "preside"
				, presideStart   = "preside,%"
				, presideMid     = "%,preside,%"
				, presideEnd     = "%,preside"
			  }
			, data         = { allow_password_login=true }
		);

		userDao.updateData(
			  filter       = "allowed_login_providers = :noneProviders or ( allowed_login_providers is not null and allowed_login_providers != :emptyProviders and allowed_login_providers not like :presideExact and allowed_login_providers not like :presideStart and allowed_login_providers not like :presideMid and allowed_login_providers not like :presideEnd )"
			, filterParams = {
				  noneProviders  = "none"
				, emptyProviders = ""
				, presideExact   = "preside"
				, presideStart   = "preside,%"
				, presideMid     = "%,preside,%"
				, presideEnd     = "%,preside"
			  }
			, data         = { allow_password_login=false }
		);

		userDao.updateData(
			  filter       = "password is not null and password != :emptyPassword and allow_password_login is null and ( allowed_login_providers is null or allowed_login_providers = :emptyProviders )"
			, filterParams = {
				  emptyPassword  = ""
				, emptyProviders = ""
			  }
			, data         = { allow_password_login=true }
		);
	}

}
