/**
 * @feature admin
 */
component {

	private struct function prepareParameters(
		  string  login_id         = ""
		, numeric lockout_minutes  = 0
	) {
		return {
			  site_url         = event.getBaseUrl()
			, site_admin_url   = event.getBaseUrl() & event.getAdminPath()
			, login_id         = Trim( arguments.login_id )
			, lockout_minutes  = Val( arguments.lockout_minutes )
		};
	}

	private struct function getPreviewParameters() {
		return {
			  site_url         = event.getBaseUrl()
			, site_admin_url   = event.getBaseUrl() & event.getAdminPath()
			, login_id         = "jane.doe@example.com"
			, lockout_minutes  = 15
		};
	}

	private string function defaultSubject() {
		return "Your Preside admin account has been locked";
	}

	private string function defaultHtmlBody() {
		return renderView( view="/email/template/adminLoginLockout/defaultHtmlBody" );
	}

	private string function defaultTextBody() {
		return renderView( view="/email/template/adminLoginLockout/defaultTextBody" );
	}

}
