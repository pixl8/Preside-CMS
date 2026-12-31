/**
 * Service class to provide API methods related to
 * CMS admin login and user sessions. See [[cmspermissioning]]
 * for a full guide to CMS admin users.
 *
 * @presideService true
 * @singleton      true
 * @autodoc        true
 * @feature        admin
 */
component displayName="Admin login service" {

	property name="dummySessionStorage" inject="dummySessionStorage";

// CONSTRUCTOR
	/**
	 * @sessionStorage.inject      sessionStorage
	 * @bCryptService.inject       BCryptService
	 * @systemUserList.inject      coldbox:setting:system_users
	 * @userDao.inject             presidecms:object:security_user
	 * @emailService.inject        emailService
	 * @cookieService.inject       cookieService
	 * @googleAuthenticator.inject googleAuthenticator
	 * @qrCodeGenerator.inject     qrCodeGenerator
	 */
	public any function init(
		  required any    sessionStorage
		, required any    bCryptService
		, required string systemUserList
		, required any    userDao
		, required any    emailService
		, required any    cookieService
		, required any    googleAuthenticator
		, required any    qrCodeGenerator
		,          string sessionKey      = "admin_user"
		,          string twoFaSessionKey = "admin_user_authenticated_with_2fa"
	) {
		_setSessionStorage( arguments.sessionStorage );
		_setBCryptService( arguments.bCryptService );
		_setSystemUserList( arguments.systemUserList );
		_setUserDao( arguments.userDao );
		_setSessionKey( arguments.sessionKey );
		_setTwoFaSessionKey( arguments.twoFaSessionKey );
		_setGoogleAuthenticator( arguments.googleAuthenticator );
		_setEmailService( arguments.emailService );
		_setCookieService( arguments.cookieService );
		_setQrCodeGenerator( arguments.qrCodeGenerator );
		_setRememberMeCookieKey( "_presidecms-admin-persist" );
		_setTwoFactorAuthCookiePersistKey( "_presidecms-admin-tfa-persist" );

		return this;
	}

// PUBLIC METHODS
	/**
	 * Attempts CMS admin login with login ID and password. Returns true on success,
	 * false otherwise. See [[cmspermissioning]]
	 * for a full guide to CMS admin users.
	 *
	 * @autodoc
	 * @loginId.hint  User provided login ID / email address
	 * @password.hint User provided password
	 *
	 */
	public boolean function login(
		  required string  loginId
		,          string  password             = ""
		,          boolean rememberLogin        = false
		,          numeric rememberExpiryInDays = 9
		,          boolean skipPasswordCheck    = false
		,          boolean recordLogin          = true
		,          string  loginProvider         = "preside"
	) {
		var ipAddress = _getClientIp();
		var usr       = _getUserByLoginId( arguments.loginId );
		var success   = false;

		if ( isLoginLockedOut( loginId=arguments.loginId, ipAddress=ipAddress, userId=usr.recordCount ? usr.id : "" ) ) {
			_runDummyPasswordCheck();
			return false;
		}

		if ( !_passwordLengthAllowed( arguments.password ) ) {
			_runDummyPasswordCheck();
			_recordFailedLoginAttempt( loginId=arguments.loginId, ipAddress=ipAddress, userId=usr.recordCount ? usr.id : "" );
			return false;
		}

		if ( !usr.recordCount ) {
			_runDummyPasswordCheck();
			_recordFailedLoginAttempt( loginId=arguments.loginId, ipAddress=ipAddress );
			return false;
		}

		if ( !arguments.skipPasswordCheck && arguments.loginProvider == "preside" && !isPasswordLoginAllowedForUser( userRecord=usr ) ) {
			_runDummyPasswordCheck();
			$audit(
				  userId = usr.id
				, source = "login"
				, action = "login_method_denied"
				, type   = "user"
				, detail = { login_provider="preside" }
			);
			_raiseAdminLoginSecurityAlert(
				  eventType = "login_method_denied"
				, loginId   = arguments.loginId
				, ipAddress = ipAddress
				, userId    = usr.id
				, detail    = { login_provider="preside" }
			);
			_recordFailedLoginAttempt( loginId=arguments.loginId, ipAddress=ipAddress, userId=usr.id );
			return false;
		}

		success = arguments.skipPasswordCheck || _getBCryptService().checkPw( arguments.password, usr.password ?: "" );

		if ( success ) {
			_clearLoginLockout( loginId=arguments.loginId, ipAddress=ipAddress, userId=usr.id );
			_persistUserSession( usr );

			if ( arguments.recordLogin ) {
				this.recordLogin();
			}

			if ( arguments.rememberLogin ) {
				_setRememberMeCookie( userId=usr.id, loginId=usr.login_id, expiry=arguments.rememberExpiryInDays );
			}

			if ( arguments.skipPasswordCheck && CompareNoCase( arguments.loginProvider, "preside" ) != 0 ) {
				_maybeDisablePasswordLoginAfterSsoProvision( userRecord=usr );
			}
		} else {
			$audit(
				  userId = usr.id
				, source = "login"
				, action = "login_failure"
				, type   = "user"
			);
			_recordFailedLoginAttempt( loginId=arguments.loginId, ipAddress=ipAddress, userId=usr.id );
		}

		return success;
	}

	/**
	 * Validates the logged in user's password
	 *
	 * @autodoc
	 * @password.hint the user provided password
	 */
	public boolean function isPasswordCorrect( required string password ) {
		var userId = getLoggedInUserId();

		if ( !userId.len() ) {
			return false;
		}

		var usr = _getUserDao().selectData( id=userId, selectFields=[ "password" ] );

		return usr.recordCount && _getBCryptService().checkPw( arguments.password, usr.password );
	}

	/**
	 * Logs the currently logged in user session
	 * out of the CMS admin. See [[cmspermissioning]]
	 * for a full guide to CMS admin users.
	 *
	 * @autodoc
	 */
	public void function logout() {
		if ( isLoggedIn() ) {
			recordLogout();
			_destroyUserSession();
			_deleteRememberMeCookie();
		}
	}

	/**
	 * Returns whether or not the current request
	 * is for a user who is logged into the CMS admin.
	 * See [[cmspermissioning]] for a full guide to CMS admin users.
	 *
	 * @autodoc
	 */
	public boolean function isLoggedIn() {
		return _getSessionStorage().exists( name=_getSessionKey() ) || _autoLogin();
	}

	/**
	 * Returns a structure of user details of the
	 * currently logged in CMS admin user.
	 * The structure will contain a key for every property in
	 * the [[presideobject-security_user]] object.
	 * If no user is logged in, an empty structure will be returned.
	 * \n
	 * See [[cmspermissioning]] for a full guide to CMS admin users.
	 *
	 * @autodoc
	 *
	 */
	public struct function getLoggedInUserDetails() {
		if ( !StructKeyExists( request, "__presideCmsAminUserDetails" ) ) {
			var userId = getLoggedInUserId();

			if ( Len( Trim( userId ?: "" ) ) ) {
				var userRecord = _getUserDao().selectData( id=userId );
				if ( userRecord.recordCount ) {
					for( var u in userRecord ) {
						request.__presideCmsAminUserDetails = u; break;  // query row to struct hack
					}

					request.__presideCmsAminUserDetails.delete( "password" );
				} else {
					request.__presideCmsAminUserDetails = {};
				}
			} else {
				request.__presideCmsAminUserDetails = {};
			}
		}

		return request.__presideCmsAminUserDetails;
	}

	/**
	 * Returns the id of the logged in CMS admin user. If no user
	 * is logged in, returns an empty string.
	 * See [[cmspermissioning]] for a full guide to CMS admin users.
	 *
	 * @autodoc
	 *
	 */
	public string function getLoggedInUserId() {
		var userId = _getSessionStorage().getVar( name=_getSessionKey(), default="" );

		return userId ?: "";
	}

	/**
	 * Returns whether or not the logged in user is a "System user".
	 * See [[cmspermissioning]] for a full guide to CMS admin users.
	 *
	 * @autodoc
	 *
	 */
	public boolean function isSystemUser() {
		return isLoggedIn() and ListFindNoCase( _getSystemUserList(), getLoggedInUserDetails().login_id );
	}

	public string function getSystemUserId() {
		var systemUser = ListFirst( _getSystemUserList() );
		var usr        = _getUserDao().selectData(
			  selectFields = [ "id" ]
			, filter       = { login_id = systemUser }
		);

		if ( usr.recordCount ) {
			return usr.id;
		}

		return _getUserDao().insertData( {
			  known_as      = "System administrator"
			, login_id      = systemUser
			, password      = ""
			, email_address = ""
		} );
	}

	public boolean function isUserDatabaseNotConfigured() {
		var systemUserid = getSystemUserId();
		var user         = _getUserDao().selectData( selectFields=[ "id", "password" ], maxRows=2 );

		return user.recordCount == 1 && !Len( Trim( user.password ) ) && user.id == systemUserid;
	}

	public boolean function firstTimeUserSetup( required string emailAddress, required string password ) {
		var userId = getSystemUserId();
		var result = _getUserDao().updateData( id=getSystemUserId(), data={
			  email_address = arguments.emailAddress
			, password      = _getBCryptService().hashPw( arguments.password )
		} );

		$audit(
			  userId   = userId
			, source   = "login"
			, action   = "firsttime_setup"
			, type     = "user"
		);

		return result;
	}

	public boolean function isShowNonLiveEnabled() {
		if ( isLoggedIn() ) {
			var showDrafts = _getSessionStorage().getVar( name="_presideAdminShowNonLiveContent", default="" );

			if ( IsBoolean( showDrafts ) ) {
				return showDrafts;
			}

			showDrafts = $getColdbox().getSetting( name="showNonLiveContentByDefault", defaultValue="" );

			return IsBoolean( showDrafts ) ? showDrafts : true;
		}

		return false;
	}

	public void function toggleShowNonLiveContent() {
		if ( isLoggedIn() ) {
			_getSessionStorage().setVar( name="_presideAdminShowNonLiveContent", value=!isShowNonLiveEnabled() );
		}
	}

	/**
	 * Queues a background task that sends password reset instructions to the supplied user, if eligible.
	 * Every request does the same work here whether or not the user exists, so response time does not
	 * reveal which accounts exist.
	 *
	 * @autodoc
	 * @loginId.hint   Either the email address or login id of the user
	 * @ipAddress.hint IP address of the requester, used for security alerts
	 */
	public void function queuePasswordResetInstructions( required string loginId, string ipAddress=_getClientIp() ) {
		_runDummyPasswordCheck();
		_runDummyPasswordHashForTiming();

		try {
			$createTask(
				  event             = "adminLoginSecurityTasks.sendQueuedPasswordResetInstructions"
				, args              = { loginId=arguments.loginId, ipAddress=arguments.ipAddress }
				, runNow            = true
				, discardOnComplete = true
			);
		} catch ( any e ) {
			$raiseError( e );
			sendPasswordResetInstructions( loginId=arguments.loginId, ipAddress=arguments.ipAddress );
		}
	}

	/**
	 * Sends password reset instructions to the supplied user. Returns true if successful, false otherwise.
	 *
	 * @autodoc
	 * @loginId.hint   Either the email address or login id of the user
	 * @ipAddress.hint IP address of the requester, used for security alerts
	 */
	public boolean function sendPasswordResetInstructions( required string loginId, string ipAddress=_getClientIp() ) {
		var userRecord = _getUserByLoginId( arguments.loginId );
		var sent       = false;

		if ( !userRecord.recordCount ) {
			return false;
		}

		if ( isPasswordLoginAllowedForUser( userRecord=userRecord ) ) {
			try {
				var tokenInfo  = createLoginResetToken( userRecord.id );
				var resetToken = "#tokenInfo.resetToken#-#tokenInfo.resetKey#";

				sendResetCmsPasswordEmail( userId=userRecord.id, resetToken=resetToken );

				$audit(
					  source         = "login"
					, action         = "password_reset_instructions_sent"
					, type           = "user"
					, recordId       = userRecord.id
					, userIp         = arguments.ipAddress
					, allowAnonymous = true
				);

				sent = true;
			} catch ( any e ) {
				$raiseError( e );
			}
		} else {
			$audit(
				  userId = userRecord.id
				, source = "login"
				, action = "login_method_denied"
				, type   = "user"
				, detail = { login_provider="preside", context="password_reset" }
				, userIp = arguments.ipAddress
			);
			_raiseAdminLoginSecurityAlert(
				  eventType = "login_method_denied"
				, loginId   = arguments.loginId
				, ipAddress = arguments.ipAddress
				, userId    = userRecord.id
				, detail    = { login_provider="preside", context="password_reset" }
			);
		}

		return sent;
	}

	/**
	 * Sends a previously prepared admin password reset email.
	 *
	 * @autodoc
	 */
	public void function sendResetCmsPasswordEmail( required string userId, required string resetToken ) {
		if ( !Len( Trim( arguments.userId ) ) || !Len( Trim( arguments.resetToken ) ) ) {
			return;
		}

		_getEmailService().send(
			  template    = "resetCMSPassword"
			, recipientId = arguments.userId
			, args        = { resetToken=arguments.resetToken }
		);
	}

	public boolean function isPasswordResetRateLimited( string ipAddress=_getClientIp() ) {
		var maxAttempts = Val( $getPresideSetting( "admin-login-security", "password_reset_max_attempts", 0 ) );

		if ( maxAttempts <= 0 ) {
			return false;
		}

		var windowSeconds = Val( $getPresideSetting( "admin-login-security", "password_reset_window_seconds", 300 ) );
		var state         = _getLoginSecurityState(
			  stateType = "password_reset_ip"
			, stateKey  = _loginSecurityStateKey( arguments.ipAddress )
		);

		if ( !state.recordCount ) {
			return false;
		}

		if ( DateDiff( "s", state.window_start, Now() ) >= windowSeconds ) {
			return false;
		}

		return Val( state.attempt_count ) >= maxAttempts;
	}

	public void function recordPasswordResetRequest( string ipAddress=_getClientIp() ) {
		var maxAttempts = Val( $getPresideSetting( "admin-login-security", "password_reset_max_attempts", 0 ) );

		if ( maxAttempts <= 0 ) {
			return;
		}

		var windowSeconds = Val( $getPresideSetting( "admin-login-security", "password_reset_window_seconds", 300 ) );
		var stateType     = "password_reset_ip";
		var stateKey      = _loginSecurityStateKey( arguments.ipAddress );
		var state         = _getLoginSecurityState( stateType=stateType, stateKey=stateKey );
		var now           = Now();
		var expires       = DateAdd( "s", windowSeconds, now );
		var attemptCount  = 1;

		if ( state.recordCount && DateDiff( "s", state.window_start, now ) < windowSeconds ) {
			attemptCount = Val( state.attempt_count ) + 1;
			_updateLoginSecurityState(
				  stateType = stateType
				, stateKey  = stateKey
				, data      = {
					  attempt_count = attemptCount
					, expires       = expires
				  }
			);
		} else {
			_upsertLoginSecurityState(
				  stateType = stateType
				, stateKey  = stateKey
				, data      = {
					  attempt_count = 1
					, is_locked     = false
					, window_start  = now
					, expires       = expires
				  }
			);
		}

		if ( attemptCount >= maxAttempts ) {
			$audit(
				  userId         = ""
				, source         = "login"
				, action         = "password_reset_rate_limited"
				, type           = "user"
				, detail         = { ip_address=arguments.ipAddress, count=attemptCount }
				, allowAnonymous = true
			);
			_raiseAdminLoginSecurityAlert(
				  eventType = "password_reset_rate_limited"
				, ipAddress = arguments.ipAddress
				, detail    = { ip_address=arguments.ipAddress, count=attemptCount }
			);
		}
	}

	public boolean function isLoginLockedOut(
		  string loginId   = ""
		, string ipAddress = _getClientIp()
		, string userId    = ""
	) {
		var maxAttempts = Val( $getPresideSetting( "admin-login-security", "login_max_attempts", 0 ) );

		if ( maxAttempts <= 0 ) {
			return false;
		}

		if ( $helpers.isTrue( $getPresideSetting( "admin-login-security", "login_lockout_by_account", true ) ) && ( Len( Trim( arguments.loginId ) ) || Len( Trim( arguments.userId ) ) ) ) {
			if ( !Len( Trim( arguments.userId ) ) && Len( Trim( arguments.loginId ) ) ) {
				var usr = _getUserByLoginId( arguments.loginId );
				if ( usr.recordCount ) {
					arguments.userId = usr.id;
				}
			}

			if ( _isLoginSecurityStateLocked(
				  stateType = "login_user"
				, stateKey  = _accountLockoutStateKey( loginId=arguments.loginId, userId=arguments.userId )
			) ) {
				return true;
			}
		}

		if ( $helpers.isTrue( $getPresideSetting( "admin-login-security", "login_lockout_by_ip", false ) ) && Len( Trim( arguments.ipAddress ) ) ) {
			if ( _isLoginSecurityStateLocked( stateType="login_ip", stateKey=_loginSecurityStateKey( arguments.ipAddress ) ) ) {
				return true;
			}
		}

		return false;
	}

	public void function clearLoginLockout( string loginId="", string ipAddress="", string userId="" ) {
		_clearLoginLockout( argumentCollection=arguments );
	}

	public void function runDummyPasswordCheckForTiming() {
		_runDummyPasswordCheck();
	}

	/**
	 * Whether the user may authenticate with the Preside password login provider.
	 * SSO / other providers are always allowed separately.
	 *
	 * @autodoc
	 */
	public boolean function isPasswordLoginAllowedForUser( required any userRecord ) {
		var allowed = true;
		var userId  = "";

		if ( IsQuery( arguments.userRecord ) ) {
			if ( !arguments.userRecord.recordCount ) {
				return false;
			}
			userId = arguments.userRecord.id ?: "";
			if ( StructKeyExists( arguments.userRecord, "allow_password_login" ) ) {
				allowed = arguments.userRecord.allow_password_login;
			}
		} else if ( IsStruct( arguments.userRecord ) ) {
			userId = arguments.userRecord.id ?: "";
			if ( StructKeyExists( arguments.userRecord, "allow_password_login" ) ) {
				allowed = arguments.userRecord.allow_password_login;
			}
		}

		if ( isRestrictPasswordLoginToSystemUserEnabled() ) {
			if ( !Len( Trim( userId ) ) || userId != getSystemUserId() ) {
				return false;
			}
		}

		if ( IsNull( allowed ) || ( IsSimpleValue( allowed ) && !Len( Trim( allowed ) ) ) ) {
			return true;
		}

		return $helpers.isTrue( allowed );
	}

	public boolean function isRestrictPasswordLoginToSystemUserEnabled() {
		if ( !$helpers.isTrue( $getPresideSetting( "admin-login-security", "restrict_preside_login_to_system_user", false ) ) ) {
			return false;
		}

		return _hasNonPresideLoginProvider();
	}

	public boolean function getDefaultAllowPasswordLoginForNewUser() {
		return !isRestrictPasswordLoginToSystemUserEnabled();
	}

	public boolean function canEditAllowPasswordLoginForUser( string userId="" ) {
		if ( !isRestrictPasswordLoginToSystemUserEnabled() ) {
			return true;
		}

		if ( !Len( Trim( arguments.userId ) ) ) {
			return false;
		}

		return arguments.userId == getSystemUserId();
	}

	/**
	 * @autodoc
	 * Resends new token to expired token and reminds them the token is expired
	 */
	public boolean function resendPasswordResetInstructions( required string userId ) {
		var tokenInfo = createLoginResetToken( arguments.userId );

		_getEmailService().send(
			  template    = "resetCmsPasswordForTokenExpiry"
			, recipientId = arguments.userId
			, args        = { resetToken = "#tokenInfo.resetToken#-#tokenInfo.resetKey#" }
		);

		$audit(
			  source         = "login"
			, action         = "password_reset_instructions_sent"
			, type           = "user"
			, recordId       = arguments.userId
			, allowAnonymous = true
		);

		return true;
	}

	/**
	 * Sends a welcome email to the given user with password reset instructions
	 *
	 * @autodoc
	 * @userId.hint ID of the user to send the welcome email to
	 * @welcomeMessage.hint User supplied welcome message
	 */
	public boolean function sendWelcomeEmail( required string userId, required string createdBy, string welcomeMessage="" ) {
		var userRecord = _getUserDao().selectData( id=arguments.userId );

		if ( userRecord.recordCount && isPasswordLoginAllowedForUser( userRecord=userRecord ) ) {
			var tokenInfo = createLoginResetToken( userRecord.id );

			_getEmailService().send(
				  template    = "cmsWelcome"
				, recipientId = arguments.userId
				, args        = {
					  resetToken     = "#tokenInfo.resetToken#-#tokenInfo.resetKey#"
					, expires        = tokenInfo.resetExpiry
					, welcomeMessage = arguments.welcomeMessage
					, createdBy      = arguments.createdBy
				}
			);

			$audit(
				  userId = userRecord.id
				, source = "login"
				, action = "welcome_email_sent"
				, type   = "user"
				, detail = { message = arguments.welcomeMessage, createdBy=arguments.createdBy }
			);

			return true;
		}

		return false;
	}

	/**
	 * Creates a login reset token for a user and return a struct with token details.
	 * Struct keys are: resetToken, resetKey and resetExpiry
	 *
	 * @autodoc
	 * @userId.hint ID of the user to create a reset token for
	 */
	public struct function createLoginResetToken( required string userId ) {
		var resetToken       = _createTemporaryResetToken();
		var resetKey         = _createTemporaryResetKey();
		var hashedResetKey   = _getBCryptService().hashPw( resetKey );
		var resetTokenExpiry = _createTemporaryResetTokenExpiry();

		_getUserDao().updateData( id=arguments.userId, data={
			  reset_password_token        = resetToken
			, reset_password_key          = hashedResetKey
			, reset_password_token_expiry = resetTokenExpiry
		} );

		return {
			  resetToken  = resetToken
			, resetKey    = resetKey
			, resetExpiry = resetTokenExpiry
		};
	}

	/**
	 * Validates a password reset token that has been passed through the URL after
	 * a user has followed 'reset password' link in instructional email.
	 *
	 * @autodoc
	 * @token.hint The token to validate
	 */
	public boolean function validateResetPasswordToken( required string token ) {
		var record = _getUserRecordByPasswordResetToken( arguments.token );

		return record.recordCount == 1;
	}

	/**
	 * Resets a password by looking up the supplied password reset token and encrypting the supplied password
	 *
	 * @autodoc
	 * @token.hint    The temporary reset password token to look the user up with
	 * @password.hint The new password
	 */
	public boolean function resetPassword( required string token, required string password ) {
		var record = _getUserRecordByPasswordResetToken( arguments.token );

		if ( record.recordCount ) {
			var hashedPw = _getBCryptService().hashPw( password );
			var updated  = _getUserDao().updateData(
				  id   = record.id
				, data = { password=hashedPw, reset_password_token="", reset_password_key="", reset_password_token_expiry="" }
			);

			$audit(
				  userId   = record.id
				, source   = "reset_password"
				, action   = "reset_password_success"
				, type     = "user"
			);

			return updated;
		}
		return false;
	}

	/**
	 * Sets the last logged in date for the logged in user
	 *
	 * @autodoc
	 */
	public boolean function recordLogin() {
		var userId = getLoggedInUserId();

		$audit(
			  userId   = userId
			, source   = "login"
			, action   = "login_success"
			, type     = "user"
		);

		return !Len( Trim( userId ) ) ? false : _getUserDao().updateData( id=userId, data={
			last_logged_in = Now()
		} );
	}

	/**
	 * Sets the last logged out date for the logged in user. Note, must be
	 * called before logging the user out
	 *
	 * @autodoc
	 */
	public boolean function recordLogout() {
		var userId = getLoggedInUserId();

		$audit(
			  userId   = userId
			, source   = "logout"
			, action   = "logout_success"
			, type     = "user"
		);

		return !Len( Trim( userId ) ) ? false : _getUserDao().updateData( id=userId, data={
			last_logged_out = Now()
		} );
	}

	/**
	 * Records the visit for the currently logged in user
	 * Currently, all this does is to set the last request made datetime value
	 *
	 * @autodoc
	 */
	public boolean function recordVisit() {
		var userId = getLoggedInUserId();

		return !Len( Trim( userId ) ) ? false : _getUserDao().updateData( id=userId, data={
			last_request_made = Now()
		} );
	}


	/**
	 * Returns whether or not two factor authentication is required
	 * for the current user. This is a combination of whether or not
	 * the feature is enabled, whether or not authentication is enabled
	 * for the admin, whether or not authentication is enforced or enabled
	 * by the user and whether or not the user is already authenticated.
	 *
	 * @autodoc
	 */
	public boolean function twoFactorAuthenticationRequired() {
		if ( isTwoFactorAuthenticated() ) {
			return false;
		}

		if ( !$isFeatureEnabled( "twoFactorAuthentication" ) ) {
			return false;
		}

		var configuration = $getPresideCategorySettings( "admin-login-security" );
		var adminEnabled  = IsBoolean( configuration.tfa_enabled  ?: "" ) && configuration.tfa_enabled;
		var adminEnforced = IsBoolean( configuration.tfa_enforced ?: "" ) && configuration.tfa_enforced;

		return adminEnabled && ( adminEnforced || isTwoFactorAuthenticationEnabledForUser() );
	}

	/**
	 * Returns whether or not the logged in user
	 * has been authenticated with two factor
	 * authentication.
	 *
	 * @autodoc
	 */
	public boolean function isTwoFactorAuthenticated() {
		var authenticated = _getSessionStorage().getVar( name=_getTwoFaSessionKey(), default="" );

		if ( IsBoolean( authenticated ?: "" ) && authenticated ) {
			return true;
		}

		var tfaTrustPeriod = Val( $getPresideSetting( "admin-login-security", "tfa_trust_period", 7 ) );
		if ( !tfaTrustPeriod ) {
			return false;
		}

		var tfaLoginRecord = $getPresideObject( "security_user_two_factor_login_record" ).selectData(
			  selectFields = [ "logged_in_date" ]
			, filter       = {
				  security_user = getLoggedInUserId()
				, id            = _getCookieService().getVar( name=_getTwoFactorAuthCookiePersistKey(), default="" )
			}
		);

		if ( !tfaLoginRecord.recordCount ) {
			return false;
		}

		if ( DateDiff( 'd', tfaLoginRecord.logged_in_date, Now() ) <= tfaTrustPeriod ) {
			_getSessionStorage().setVar( name=_getTwoFaSessionKey(), value=true );
			return true;
		}

		return false;

	}

	/**
	 * Returns the logged in user's secret two factor
	 * authentication key
	 *
	 * @autodoc
	 *
	 */
	public string function getTwoFactorAuthenticationKey() {
		var details = getLoggedInUserDetails();

		return details.two_step_auth_key ?: "";
	}

	/**
	 * Returns whether or not two factor authentication
	 * has been setup for the logged in user
	 *
	 * @autodoc
	 *
	 */
	public boolean function isTwoFactorAuthenticationSetupForUser() {
		var details      = getLoggedInUserDetails();
		var keyGenerated = Len( Trim( details.two_step_auth_key ?: "" ) );
		var keyUsed      = IsBoolean( details.two_step_auth_key_in_use ?: "" ) && details.two_step_auth_key_in_use;

		return keyGenerated && keyUsed;
	}

	/**
	 * Returns whether or not two factor authentication
	 * is enabled for the admin
	 *
	 * @autodoc
	 *
	 */
	public boolean function isTwoFactorAuthenticationEnabled() {
		var adminEnabled = $getPresideSetting( "admin-login-security", "tfa_enabled" );

		return $isFeatureEnabled( "twoFactorAuthentication" ) && IsBoolean( adminEnabled ) && adminEnabled;
	}

	/**
	 * Returns whether or not two factor authentication
	 * is enabled for the logged in user specifically
	 *
	 * @autodoc
	 *
	 */
	public boolean function isTwoFactorAuthenticationEnabledForUser() {
		var details = getLoggedInUserDetails();

		return IsBoolean( details.two_step_auth_enabled ?: "" ) && details.two_step_auth_enabled;
	}


	/**
	 * Generates, saves and returns a new two factor authentication
	 * key for the logged in user
	 *
	 * @autodoc
	 */
	public string function generateTwoFactorAuthenticationKey() {
		var userId = getLoggedInUserId();

		if ( !Len( Trim( userId ) ) ) {
			return "";
		}

		var userRecord = _getUserDao().selectData( id=userId, selectFields=[ "login_id", "password" ] );
		var key        = _getGoogleAuthenticator().generateKey( password=Hash( SerializeJson( userRecord ) ) );

		_getUserDao().updateData( id=userId, data={
			  two_step_auth_key         = key
			, two_step_auth_key_created = Now()
		} );

		return key;
	}

	/**
	 * Returns base64 encoded image of QR code for the given authentication key
	 *
	 * @audotoc
	 * @key.hint  Private authenticator key
	 * @size.hint Size of the image (pixels)
	 */
	public string function getTwoFactorAuthenticationQrCodeImage( required string key, numeric size=125 ) {
		var userDetails     = getLoggedInUserDetails()
		var applicationName = $getPresideSetting( "admin-login-security", "tfa_app_name" );

		if ( !Len( Trim( applicationName ) ) ) {
			applicationName = "PresideCMS";
		}

		var qrCodeUrl = _getGoogleAuthenticator().getOtpUrl(
			  applicationName = applicationName
			, email           = userDetails.email_address ?: ""
			, key             = arguments.key
		);

		return toBase64( _getQrCodeGenerator().generateQrCode( input=qrCodeUrl, size=arguments.size ) );

	}

	/**
	 * Attempts authentication using a one time secret token
	 * generated by google authenticator app for the currently
	 * logged in user. Returns true on success.
	 *
	 * @autodoc
	 * @token.hint     The user provided one time token (should have been generated by authenticator app)
	 *
	 */
	public boolean function attemptTwoFactorAuthentication( required string token ) {
		var userId = getLoggedInUserId();
		var key    = getTwoFactorAuthenticationKey();

		if ( !key.len() ) {
			return false;
		}

		var authenticated = _getGoogleAuthenticator().verifyGoogleToken(
			  base32Secret = key
			, userValue    = arguments.token
			, grace        = 1
		);

		if ( authenticated ) {
			_getUserDao().updateData( id=userId, data={
				two_step_auth_key_in_use = true
			} );

			var tfaTrustPeriod = Val( $getPresideSetting( "admin-login-security", "tfa_trust_period", 7 ) );
			var loginRecordId  = $getPresideObject( "security_user_two_factor_login_record" ).insertData( {
				  security_user  = userId
				, logged_in_date = Now()
			} );

			_getCookieService().setVar(
				  name     = _getTwoFactorAuthCookiePersistKey()
				, value    = loginRecordId
				, expires  = DateAdd( "d", tfaTrustPeriod, Now() )
				, httpOnly = true
			);

			$audit(
				  userId = userId
				, source = "login"
				, action = "login_2fa_success"
				, type   = "user"
			);
		} else {
			$audit(
				  userId = userId
				, source = "login"
				, action = "login_2fa_failure"
				, type   = "user"
			);
		}

		_getSessionStorage().setVar( name=_getTwoFaSessionKey(), value=authenticated );

		return authenticated;
	}

	/**
	 * Enables 2FA for the logged in user
	 *
	 * @autodoc
	 *
	 */
	public void function enableTwoFactorAuthenticationForUser() {
		var userId = getLoggedInUserId();

		if ( userId.len() ) {
			_getUserDao().updateData( id=userId, data={ two_step_auth_enabled=true } );
		}
	}

	/**
	 * Disables 2FA for the logged in user
	 *
	 * @autodoc
	 *
	 */
	public void function disableTwoFactorAuthenticationForUser( string userId=getLoggedInUserId() ) {
		if ( arguments.userId.len() ) {
			_getUserDao().updateData( id=userId, data={
				  two_step_auth_enabled     = false
				, two_step_auth_key         = ""
				, two_step_auth_key_created = ""
				, two_step_auth_key_in_use  = ""
			} );
		}
	}

	/**
	 * Allows external services to create users on the fly
	 * if they do not already exist based on the loginId. Useful
	 * for single sign on extensions, for example.
	 *
	 * @autodoc true
	 * @loginId Login ID or email address with which to match any existing users in the system
	 * @data    Additional fields to set on the user when creating/updating existing user
	 */
	public string function getOrCreateUser( required string loginId, struct data={} ) {
		var existingUser = _getUserByLoginId( arguments.loginId );

		if ( existingUser.recordCount ) {
			_getUserDao().updateData(
				  id   = existingUser.id
				, data = arguments.data
			);

			return existingUser.id;
		}

		arguments.data.login_id      = arguments.data.login_id      ?: arguments.loginId;
		arguments.data.email_address = arguments.data.email_address ?: arguments.loginId;

		return _getUserDao().insertData( arguments.data );
	}

// PRIVATE HELPERS
	private void function _persistUserSession( required query usr ) {
		request.delete( "__presideCmsAminUserDetails" );
		_getSessionStorage().setVar( name=_getSessionKey(), value=arguments.usr.id );
		_preventSessionFixation();
	}

	private void function _destroyUserSession() {
		_getSessionStorage().deleteVar( name=_getSessionKey() );
		_getSessionStorage().deleteVar( name=_getTwoFaSessionKey() );
		_preventSessionFixation();
	}

	private query function _getUserByLoginId( required string loginId ) {
		return _getUserDao().selectData(
			  filter       = "( login_id = :login_id or email_address = :login_id ) and active = '1'"
			, filterParams = { login_id = arguments.loginId }
			, useCache     = false
		);
	}

	private void function _setRememberMeCookie( required string userId, required string loginId, required string expiry ) {
		var cookieValue = {
			  loginId = arguments.loginId
			, expiry  = arguments.expiry
			, series  = _createNewLoginTokenSeries()
			, token   = _createNewLoginToken()
		};

		$getPresideObject( "security_user_login_token" ).insertData( data={
			  user   = arguments.userId
			, series = cookieValue.series
			, token  = _getBCryptService().hashPw( cookieValue.token )
		} );

		_getCookieService().setVar(
			  name     = _getRememberMeCookieKey()
			, value    = cookieValue
			, expires  = arguments.expiry
			, httpOnly = true
		);
	}

	private void function _deleteRememberMeCookie() {
		if ( _getCookieService().exists( _getRememberMeCookieKey() ) ) {
			var cookieValue = _readRememberMeCookie();

			if ( Len( cookieValue.series ?: "" ) ) {
				$getPresideObject( "security_user_login_token" ).deleteData( filter={ series = cookieValue.series } );
			}

			_getCookieService().deleteVar( _getRememberMeCookieKey() );
		}
	}

	private struct function _readRememberMeCookie() {
		var cookieValue = _getCookieService().getVar( _getRememberMeCookieKey(), {} );

		if ( IsStruct( cookieValue ) ) {
			var keys = cookieValue.keyArray()
			keys.sort( "textNoCase" );

			if ( keys.toList() == "expiry,loginId,series,token" ) {
				return cookieValue;
			}
		}

		return {};
	}

	private boolean function _autoLogin() {
		if ( StructKeyExists( request, "_presideAdminAutoLoginResult" ) ) {
			return request._presideAdminAutoLoginResult;
		}

		request._presideAdminAutoLoginResult = false;

		if ( _getCookieService().exists( _getRememberMeCookieKey() ) ) {
			var cookieValue = _readRememberMeCookie();
			var user        = _getUserRecordFromCookie( cookieValue );

			if ( user.recordcount ) {
				_persistUserSession( user );

				request._presideAdminAutoLoginResult = true;
				return true;
			}

			_deleteRememberMeCookie();
		}

		return false;
	}

	private query function _getUserRecordFromCookie( required struct cookieValue ) {
		if ( StructCount( arguments.cookieValue ) ) {
			var tokenRecord = $getPresideObject( "security_user_login_token" ).selectData(
				  selectFields = [ "security_user_login_token.id", "security_user_login_token.token", "security_user.login_id" ]
				, filter       = { series = arguments.cookieValue.series }
			);

			if ( tokenRecord.recordCount && tokenRecord.login_id == arguments.cookieValue.loginId ) {
				if ( _getBCryptService().checkPw( arguments.cookieValue.token, tokenRecord.token ) ) {
					_recycleLoginToken( tokenRecord.id, arguments.cookieValue );
					return _getUserByLoginId( tokenRecord.login_id );
				}

				$getPresideObject( "security_user_login_token" ).deleteData( id=tokenRecord.id );
			}
		}

		return QueryNew('');
	}

	private void function _recycleLoginToken( required string tokenId, required struct cookieValue ) {
		arguments.cookieValue.token = _createNewLoginToken();

		$getPresideObject( "security_user_login_token" ).updateData(
			  id   = arguments.tokenId
			, data = { token = _getBCryptService().hashPw( arguments.cookieValue.token ) }
		);

		_getCookieService().setVar(
			  name     = _getRememberMeCookieKey()
			, value    = arguments.cookieValue
			, expires  = arguments.cookieValue.expiry
			, httpOnly = true
		);
	}

	private string function _createNewLoginTokenSeries() {
		return _createRandomToken();
	}

	private string function _createNewLoginToken() {
		return _createRandomToken();
	}

	private string function _createTemporaryResetToken() {
		return _createRandomToken();
	}

	private string function _createTemporaryResetKey() {
		return _createRandomToken();
	}

	private string function _createRandomToken() {
		var chars    = ListToArray( Replace( CreateUUId(), "-", "", "all" ), "" );
		var token = "";

		while( chars.len() ){
			var position = RandRange( 1, chars.len(), "SHA1PRNG" );

			if ( RandRange( 1, 2, "SHA1PRNG" ) == 1 ) {
				token &= LCase( chars[ position ] );
			} else {
				token &= chars[ position ];
			}

			chars.deleteAt( position );
		}

		return token;
	}

	private date function _createTemporaryResetTokenExpiry() {
		return DateAdd( "n", 2880, Now() );
	}

	private query function _getUserRecordByPasswordResetToken( required string token ) {
		var t = ListFirst( arguments.token, "-" );
		var k = ListLast( arguments.token, "-" );

		if( isEmpty( t ) || isEmpty( k ) ){
			return QueryNew('');
		}

		var record = _getUserDao().selectData(
			  selectFields = [ "id", "reset_password_key", "reset_password_token_expiry" ]
			, filter       = { reset_password_token = t }
		);

		if ( !record.recordCount ) {
			return record;
		}

		if ( Now() > record.reset_password_token_expiry || !_getBCryptService().checkPw( k, record.reset_password_key ) ) {
			_getUserDao().updateData(
				  id     = record.id
				, data   = { reset_password_token="", reset_password_key="", reset_password_token_expiry="" }
			);

			var resendToken = $getPresideSetting( category="email", setting="resendtoken", default=false );
			if ( IsBoolean( resendToken ) && resendToken ){
				resendPasswordResetInstructions( record.id );
			}

			return QueryNew('');
		}

		return record;
	}

	private void function _preventSessionFixation() {
		_getSessionStorage().rotate();
	}

	private boolean function _passwordLengthAllowed( required string password ) {
		var maxLength = Val( $getPresideSetting( "admin-login-security", "max_login_password_length", 72 ) );

		if ( maxLength <= 0 ) {
			return true;
		}

		return Len( arguments.password ) <= maxLength;
	}

	private void function _runDummyPasswordCheck() {
		_getBCryptService().checkPw( "preside-admin-login-timing", _getDummyPasswordHash() );
	}

	private void function _runDummyPasswordHashForTiming() {
		_getBCryptService().hashPw( "preside-admin-reset-timing" );
	}

	private string function _getDummyPasswordHash() {
		if ( !Len( Trim( variables._dummyPasswordHash ?: "" ) ) ) {
			variables._dummyPasswordHash = _getBCryptService().hashPw( "preside-admin-login-timing" );
		}

		return variables._dummyPasswordHash;
	}

	private void function _recordFailedLoginAttempt(
		  string loginId   = ""
		, string ipAddress = ""
		, string userId    = ""
	) {
		var maxAttempts = Val( $getPresideSetting( "admin-login-security", "login_max_attempts", 0 ) );

		if ( maxAttempts <= 0 ) {
			return;
		}

		var lockoutMinutes = Val( $getPresideSetting( "admin-login-security", "login_lockout_minutes", 15 ) );

		if ( $helpers.isTrue( $getPresideSetting( "admin-login-security", "login_lockout_by_account", true ) ) && ( Len( Trim( arguments.loginId ) ) || Len( Trim( arguments.userId ) ) ) ) {
			_incrementAndMaybeLock(
				  stateType      = "login_user"
				, stateKey       = _accountLockoutStateKey( loginId=arguments.loginId, userId=arguments.userId )
				, maxAttempts    = maxAttempts
				, lockoutMinutes = lockoutMinutes
				, userId         = arguments.userId
				, detail         = { login_id=arguments.loginId }
			);
		}

		if ( $helpers.isTrue( $getPresideSetting( "admin-login-security", "login_lockout_by_ip", false ) ) && Len( Trim( arguments.ipAddress ) ) ) {
			_incrementAndMaybeLock(
				  stateType      = "login_ip"
				, stateKey       = _loginSecurityStateKey( arguments.ipAddress )
				, maxAttempts    = maxAttempts
				, lockoutMinutes = lockoutMinutes
				, userId         = arguments.userId
				, detail         = { ip_address=arguments.ipAddress }
			);
		}
	}

	private void function _incrementAndMaybeLock(
		  required string  stateType
		, required string  stateKey
		, required numeric maxAttempts
		, required numeric lockoutMinutes
		,          string  userId = ""
		,          struct  detail = {}
	) {
		var state        = _getLoginSecurityState( stateType=arguments.stateType, stateKey=arguments.stateKey );
		var now          = Now();
		var expires      = DateAdd( "n", Max( 1, arguments.lockoutMinutes ), now );
		var attemptCount = 1;
		var isLocked     = false;

		if ( state.recordCount && state.expires >= now ) {
			attemptCount = Val( state.attempt_count ) + 1;
			isLocked     = $helpers.isTrue( state.is_locked );
		}

		if ( attemptCount >= arguments.maxAttempts ) {
			isLocked = true;
		}

		_upsertLoginSecurityState(
			  stateType = arguments.stateType
			, stateKey  = arguments.stateKey
			, data      = {
				  attempt_count = attemptCount
				, is_locked     = isLocked
				, window_start  = now
				, expires       = expires
			  }
		);

		if ( isLocked && attemptCount == arguments.maxAttempts ) {
			$audit(
				  userId         = arguments.userId
				, source         = "login"
				, action         = "login_lockout"
				, type           = "user"
				, detail         = arguments.detail
				, allowAnonymous = true
			);
			_raiseAdminLoginSecurityAlert(
				  eventType = "login_lockout"
				, loginId   = arguments.detail.login_id   ?: ""
				, ipAddress = arguments.detail.ip_address ?: ""
				, userId    = arguments.userId
				, detail    = arguments.detail
			);

			if ( arguments.stateType == "login_user" && Len( Trim( arguments.userId ) ) ) {
				_sendAdminLoginLockoutEmail(
					  userId          = arguments.userId
					, loginId         = arguments.detail.login_id ?: ""
					, lockoutMinutes  = arguments.lockoutMinutes
				);
			}
		}
	}

	private void function _raiseAdminLoginSecurityAlert(
		  required string eventType
		,          string loginId   = ""
		,          string ipAddress = ""
		,          string userId    = ""
		,          struct detail    = {}
	) {
		try {
			$createNotification(
				  topic = "AdminLoginSecurityAlert"
				, type  = "ALERT"
				, data  = {
					  event_type = arguments.eventType
					, login_id   = arguments.loginId
					, ip_address = arguments.ipAddress
					, user_id    = arguments.userId
					, detail     = arguments.detail
				  }
			);
		} catch ( any e ) {
			$raiseError( e );
		}
	}

	private void function _sendAdminLoginLockoutEmail(
		  required string  userId
		,          string  loginId        = ""
		,          numeric lockoutMinutes = 0
	) {
		if ( !Len( Trim( arguments.userId ) ) ) {
			return;
		}

		try {
			_getEmailService().send(
				  template    = "adminLoginLockout"
				, recipientId = arguments.userId
				, args        = {
					  login_id         = arguments.loginId
					, lockout_minutes  = arguments.lockoutMinutes
				  }
			);
		} catch ( any e ) {
			$raiseError( e );
		}
	}

	private void function _clearLoginLockout( string loginId="", string ipAddress="", string userId="" ) {
		if ( !Len( Trim( arguments.userId ) ) && Len( Trim( arguments.loginId ) ) ) {
			var usr = _getUserByLoginId( arguments.loginId );
			if ( usr.recordCount ) {
				arguments.userId = usr.id;
			}
		}

		if ( Len( Trim( arguments.userId ) ) ) {
			_deleteLoginSecurityState(
				  stateType = "login_user"
				, stateKey  = _accountLockoutStateKey( userId=arguments.userId )
			);
		}

		if ( Len( Trim( arguments.loginId ) ) ) {
			_deleteLoginSecurityState(
				  stateType = "login_user"
				, stateKey  = _loginSecurityStateKey( arguments.loginId )
			);
		}

		if ( Len( Trim( arguments.ipAddress ) ) ) {
			_deleteLoginSecurityState(
				  stateType = "login_ip"
				, stateKey  = _loginSecurityStateKey( arguments.ipAddress )
			);
		}
	}

	private boolean function _isLoginSecurityStateLocked( required string stateType, required string stateKey ) {
		var state = _getLoginSecurityState( stateType=arguments.stateType, stateKey=arguments.stateKey );

		return state.recordCount
			&& $helpers.isTrue( state.is_locked )
			&& state.expires >= Now();
	}

	private query function _getLoginSecurityState( required string stateType, required string stateKey ) {
		return $getPresideObject( "admin_login_security_state" ).selectData(
			  filter       = { state_type=arguments.stateType, state_key=arguments.stateKey }
			, useCache     = false
			, selectFields = [ "state_type", "state_key", "attempt_count", "is_locked", "window_start", "expires" ]
		);
	}

	private void function _upsertLoginSecurityState(
		  required string stateType
		, required string stateKey
		, required struct data
	) {
		var existing = _getLoginSecurityState( stateType=arguments.stateType, stateKey=arguments.stateKey );
		var payload  = Duplicate( arguments.data );

		payload.state_type = arguments.stateType;
		payload.state_key  = arguments.stateKey;

		if ( existing.recordCount ) {
			_updateLoginSecurityState(
				  stateType = arguments.stateType
				, stateKey  = arguments.stateKey
				, data      = payload
			);
		} else {
			try {
				$getPresideObject( "admin_login_security_state" ).insertData( data=payload );
			} catch ( any e ) {
				_updateLoginSecurityState(
					  stateType = arguments.stateType
					, stateKey  = arguments.stateKey
					, data      = payload
				);
			}
		}
	}

	private void function _updateLoginSecurityState(
		  required string stateType
		, required string stateKey
		, required struct data
	) {
		$getPresideObject( "admin_login_security_state" ).updateData(
			  filter = { state_type=arguments.stateType, state_key=arguments.stateKey }
			, data   = arguments.data
		);
	}

	private void function _deleteLoginSecurityState( required string stateType, required string stateKey ) {
		$getPresideObject( "admin_login_security_state" ).deleteData(
			filter = { state_type=arguments.stateType, state_key=arguments.stateKey }
		);
	}

	private string function _accountLockoutStateKey( string loginId="", string userId="" ) {
		if ( Len( Trim( arguments.userId ) ) ) {
			return _loginSecurityStateKey( "uid:" & arguments.userId );
		}

		return _loginSecurityStateKey( arguments.loginId );
	}

	private string function _loginSecurityStateKey( required string value ) {
		return LCase( Hash( LCase( Trim( arguments.value ) ) ) );
	}

	private string function _getClientIp() {
		try {
			return $getRequestContext().getClientIp();
		} catch( any e ) {
			return Trim( ListFirst( cgi.remote_addr ?: "" ) );
		}
	}

	private void function _maybeDisablePasswordLoginAfterSsoProvision( required query userRecord ) {
		var password = arguments.userRecord.password ?: "";

		if ( Len( Trim( password ) ) || !isPasswordLoginAllowedForUser( userRecord=arguments.userRecord ) ) {
			return;
		}

		_getUserDao().updateData(
			  id   = arguments.userRecord.id
			, data = { allow_password_login=false }
		);
	}

	private boolean function _hasNonPresideLoginProvider() {
		var providers = $getColdbox().getSetting( "adminLoginProviders" );

		if ( !IsArray( providers ) ) {
			return false;
		}

		for( var providerId in providers ) {
			if ( CompareNoCase( providerId, "preside" ) != 0 ) {
				return true;
			}
		}

		return false;
	}

// GETTERS AND SETTERS
	private any function _getSessionStorage() {
		if ( $getRequestContext().isBackgroundThread() ) {
			return dummySessionStorage;
		}
		return _sessionStorage;
	}
	private void function _setSessionStorage( required any sessionStorage ) {
		_sessionStorage = arguments.sessionStorage;
	}

	private any function _getBCryptService() {
		return _bCryptService;
	}
	private void function _setBCryptService( required any bCryptService ) {
		_bCryptService = arguments.bCryptService;
	}

	private string function _getSessionKey() {
		return _sessionKey;
	}
	private void function _setSessionKey( required string sessionKey ) {
		_sessionKey = arguments.sessionKey;
	}

	private string function _getTwoFaSessionKey() {
		return _twoFaSessionKey;
	}
	private void function _setTwoFaSessionKey( required string twoFaSessionKey ) {
		_twoFaSessionKey = arguments.twoFaSessionKey;
	}

	private any function _getUserDao() {
		return _userDao;
	}
	private void function _setUserDao( required any userDao ) {
		_userDao = arguments.userDao;
	}

	private string function _getSystemUserList() {
		return _systemUserList;
	}
	private void function _setSystemUserList( required string systemUserList ) {
		_systemUserList = arguments.systemUserList;
	}

	private any function _getEmailService() {
		return _emailService;
	}
	private void function _setEmailService( required any emailService ) {
		_emailService = arguments.emailService;
	}

	private any function _getCookieService() {
		return _cookieService;
	}
	private void function _setCookieService( required any cookieService ) {
		_cookieService = arguments.cookieService;
	}

	private any function _getGoogleAuthenticator() {
		return _googleAuthenticator;
	}
	private void function _setGoogleAuthenticator( required any googleAuthenticator ) {
		_googleAuthenticator = arguments.googleAuthenticator;
	}

	private any function _getQrCodeGenerator() {
		return _qrCodeGenerator;
	}
	private void function _setQrCodeGenerator( required any qrCodeGenerator ) {
		_qrCodeGenerator = arguments.qrCodeGenerator;
	}

	private string function _getRememberMeCookieKey() {
		return _rememberMeCookieKey;
	}
	private void function _setRememberMeCookieKey( required string rememberMeCookieKey ) {
		_rememberMeCookieKey = arguments.rememberMeCookieKey;
	}

	private any function _getTwoFactorAuthCookiePersistKey(){
		return variables._twoFactorAuthCookieKey;
	}

	private void function _setTwoFactorAuthCookiePersistKey( required any twoFactorAuthCookieKey ){
		variables._twoFactorAuthCookieKey = arguments.twoFactorAuthCookieKey;
	}

}