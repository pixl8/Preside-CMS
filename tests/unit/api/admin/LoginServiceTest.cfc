<cfcomponent output="false" extends="tests.resources.HelperObjects.PresideTestCase">

	<cffunction name="beforeTests" access="public" returntype="any" output="false">
		<cfscript>
			_clearRecentPresideServiceFetch();
			_emptyDatabase();
			_dbSync();
			_setupTestData();

			sessionStorage  = new tests.resources.HelperObjects.TestSessionStorage();
			mockEmailService = getMockBox().createEmptyMock( "preside.system.services.email.EmailService" );
			mockCookieService = getMockBox().createEmptyMock( "preside.system.services.cfmlScopes.CookieService" );
			mockGoogleAuthenticator = getMockBox().createEmptyMock( "preside.system.services.authentication.GoogleAuthenticator" );
			mockQrCodeGenerator = getMockBox().createEmptyMock( "preside.system.services.qrcodes.QrCodeGenerator" );
			mockRequestContext = getMockBox().createStub();
			loginService = new preside.system.services.admin.loginService(
				  logger              = _getTestLogger()
				, userDao             = _getPresideObjectService( forceNewInstance=true ).getObject( "security_user" )
				, sessionStorage      = sessionStorage
				, bCryptService       = _getBCrypt()
				, systemUserList      = "sysadmin"
				, emailService        = mockEmailService
				, cookieService       = mockCookieService
				, googleAuthenticator = mockGoogleAuthenticator
				, qrCodeGenerator     = mockQrCodeGenerator
			);

			mockRequestContext.$( "isBackgroundThread", false );
			mockRequestContext.$( "getClientIp", "127.0.0.1" );
			mockLoginSecurityStateDao = getMockBox().createStub();
			mockLoginSecurityStateDao.$( "selectData", QueryNew( "state_type,state_key,attempt_count,is_locked,window_start,expires" ) );
			mockLoginSecurityStateDao.$( "insertData" );
			mockLoginSecurityStateDao.$( "updateData", 0 );
			mockLoginSecurityStateDao.$( "deleteData", 0 );

			loginService = getMockBox().createMock( object=loginService );
			loginService.$( "$audit" );
			loginService.$( "$createNotification" );
			loginService.$( "$raiseError" );
			loginService.$( "_autoLogin", false );
			loginService.$( "_deleteRememberMeCookie" );
			loginService.$( "$getRequestContext", mockRequestContext );
			loginService.$( "$getPresideSetting", 0 );
			loginService.$( "$getPresideObject", mockLoginSecurityStateDao );
			mockEmailService.$( "send" );
			loginService.$property( propertyName="$helpers", mock={ isTrue=function( required any value ) {
				return IsBoolean( arguments.value ) && arguments.value;
			} } );
		</cfscript>
	</cffunction>

	<cffunction name="afterTests" access="public" returntype="any" output="false">
		<cfscript>
			_wipeTestData();
		</cfscript>
	</cffunction>

	<cffunction name="setup" access="public" returntype="any" output="false">
		<cfscript>
			sessionStorage.clearAll();
			request.delete( "__presideCmsAminUserDetails" );
			loginService.$( "$getPresideSetting", 0 );

			for( var user in testUsers ) {
				_getPresideObjectService().updateData(
					  objectName = "security_user"
					, id         = user.id
					, data       = { allow_password_login=true }
				);
			}
		</cfscript>
	</cffunction>

	<cffunction name="teardown" access="public" returntype="any" output="false">
		<cfscript>
			sessionStorage.clearAll();
			request.delete( "__presideCmsAminUserDetails" );
		</cfscript>
	</cffunction>

<!--- tests --->
	<cffunction name="test01_login_shouldReturnFalse_ifLoginIdNotFound" returntype="void">
		<cfscript>
			super.assertFalse( loginService.login( loginId="a_bad_login_id", password=testUsers[1].pw ), "Login succeeded when the loginId should not have existed in the user store" );
		</cfscript>
	</cffunction>

	<cffunction name="test02_login_shouldReturnFalse_ifLoginIdFound_butPasswordIsIncorrect" returntype="void">
		<cfscript>
			super.assertFalse( loginService.login( loginId=testUsers[1].loginId, password=testUsers[2].pw ), "Login succeeded when the password check should have failed" );
		</cfscript>
	</cffunction>

	<cffunction name="test03_login_shouldReturnTrue_whenLoginIdAndPasswordAreCorrect" returntype="void">
		<cfscript>
			super.assert( loginService.login( loginId=testUsers[2].loginId, password=testUsers[2].pw ), "Login failed when credentials were correct" );
		</cfscript>
	</cffunction>

	<cffunction name="test04_isLoggedIn_shouldReturnFalse_whenNoOnLoggedIn" returntype="void">
		<cfscript>
			super.assertFalse( loginService.isLoggedIn(), "Is logged in returned true, when no sessions should exist." );
		</cfscript>
	</cffunction>

	<cffunction name="test05_isLoggedIn_shouldReturnTrue_whenLoggedInSessionExists" returntype="void">
		<cfscript>
			loginService.login( loginId=testUsers[4].loginId, password=testUsers[4].pw );

			super.assert( loginService.isLoggedIn(), "Is logged in returned false, even though a user session existed." );
		</cfscript>
	</cffunction>

	<cffunction name="test06_getLoggedInUserDetails_shouldReturnStoredDetailsOfLoggedInUser" returntype="void">
		<cfscript>
			var expected = { login_id=testUsers[2].loginId, email_address=testUsers[2].email, id=testUsers[2].id, known_as=testUsers[2].name };
			var result = "";

			loginService.login( loginId=testUsers[2].loginId, password=testUsers[2].pw );

			result = loginService.getLoggedInUserDetails();

			for( var key in expected ) {
				super.assertEquals( expected[ key ], result[ key ] );
			}
		</cfscript>
	</cffunction>

	<cffunction name="test07_getLoggedInUserDetails_shouldReturnEmptyStruct_whenUserIsNotLoggedIn" returntype="void">
		<cfscript>
			var result = "";

			result = loginService.getLoggedInUserDetails();

			super.assertEquals( {}, result );
		</cfscript>
	</cffunction>

	<cffunction name="test08_login_shouldOverrideCurrentlyLoggedInUser_whenUserIsAlreadyLoggedIn" returntype="void">
		<cfscript>
			var expected = testUsers[5].loginId;
			var result = "";

			loginService.login( loginId=testUsers[3].loginId, password=testUsers[3].pw );
			super.assertEquals( testUsers[3].loginId, loginService.getLoggedInUserDetails().login_id, "Test failed, initial user login did not register." );

			loginService.login( loginId=testUsers[5].loginId, password=testUsers[5].pw );
			result = loginService.getLoggedInUserDetails();

			super.assertEquals( expected, result.login_id );
		</cfscript>
	</cffunction>

	<cffunction name="test16_isSystemUser_shouldReturnFalse_whenLoggedInUserIsNotSystemUser" returntype="void">
		<cfscript>
			loginService.login( loginId=testUsers[2].loginId, password=testUsers[2].pw );

			super.assertFalse( loginService.isSystemUser(), "IsSystemUser() returned true for a non-system user" );
		</cfscript>
	</cffunction>

	<cffunction name="test17_isSystemUser_shouldReturnTrue_whenLoggedInUserIsSystemUser" returntype="void">
		<cfscript>
			loginService.login( loginId=testUsers[6].loginId, password=testUsers[6].pw );

			super.assert( loginService.isSystemUser(), "IsSystemUser() returned false for a system user" );
		</cfscript>
	</cffunction>

	<cffunction name="test18_isSystemUser_shouldReturnFalse_whenNoUserLoggedIn" returntype="void">
		<cfscript>
			super.assertFalse( loginService.isSystemUser(), "IsSystemUser() returned true when no one was logged in!" );
		</cfscript>
	</cffunction>

	<cffunction name="test19_logout_shouldLogYouOut" returntype="void">
		<cfscript>
			loginService.login( loginId=testUsers[6].loginId, password=testUsers[6].pw );
			super.assert( loginService.isLoggedIn(), "Test failed, couldn't log in!" );

			loginService.logout();
			super.assertFalse( loginService.isLoggedIn(), "User was not logged out" );
		</cfscript>
	</cffunction>

	<cffunction name="test20_login_shouldAllowLoginWithEmailAddress" returntype="void">
		<cfscript>
			loginService.login( loginId=testUsers[1].email, password=testUsers[1].pw );

			super.assert( loginService.isLoggedIn(), "Login with email failed" );
		</cfscript>
	</cffunction>

	<cffunction name="test21_getLoggedInUserId_shouldReturnTheIdOfTheLoggedInUser" returntype="void">
		<cfscript>
			loginService.login( loginId=testUsers[3].email, password=testUsers[3].pw );

			super.assertEquals( testUsers[3].id, loginService.getLoggedInUserId()  );
		</cfscript>
	</cffunction>

	<cffunction name="test22_getSystemUserId_shouldReturnIdOfFirstUserInConfiguredSystemUserList" returntype="void">
		<cfscript>
			super.assertEquals( testUsers[6].id, loginService.getSystemUserId() );
		</cfscript>
	</cffunction>

	<cffunction name="test23_getSystemUserId_shouldCreateSystemUserIfNoneExists" returntype="void">
		<cfscript>
			var usrId        = "";
			var usrDetails   = {};
			var loginSuccess = "";

			_wipeTestData();

			usrId = loginService.getSystemUserId();

			_wipeTestData();
			_setupTestData();

			assert( Len( Trim( usrId ) ) );
		</cfscript>
	</cffunction>

	<cffunction name="test24_login_shouldFail_whenPasswordExceedsMaxLength" returntype="void">
		<cfscript>
			loginService.$( "$getPresideSetting" ).$callback( function() {
				var settingName = arguments.setting ?: ( arguments[ 2 ] ?: "" );

				if ( settingName == "max_login_password_length" ) {
					return 10;
				}

				return arguments.default ?: ( arguments[ 3 ] ?: 0 );
			} );

			super.assertFalse(
				loginService.login( loginId=testUsers[1].loginId, password=RepeatString( "x", 20 ) )
				, "Login should fail for over-length passwords"
			);

			loginService.$( "$getPresideSetting", 0 );
		</cfscript>
	</cffunction>

	<cffunction name="test25_login_shouldFail_whenPasswordLoginDisabled" returntype="void">
		<cfscript>
			_getPresideObjectService().updateData(
				  objectName = "security_user"
				, id         = testUsers[1].id
				, data       = { allow_password_login=false }
			);

			super.assertFalse(
				loginService.login( loginId=testUsers[1].loginId, password=testUsers[1].pw, loginProvider="preside" )
				, "Login should fail when password login is disabled"
			);
		</cfscript>
	</cffunction>

	<cffunction name="test25b_login_shouldSucceed_withSkipPasswordCheck_whenPasswordLoginDisabled" returntype="void">
		<cfscript>
			_getPresideObjectService().updateData(
				  objectName = "security_user"
				, id         = testUsers[1].id
				, data       = { allow_password_login=false }
			);

			super.assert(
				loginService.login(
					  loginId           = testUsers[1].loginId
					, skipPasswordCheck = true
					, recordLogin       = false
					, loginProvider     = "preside"
				)
				, "Background/spoof login must not be blocked by allow_password_login"
			);
			super.assert( loginService.isLoggedIn() );

			var userAfter = _getPresideObjectService().selectData(
				  objectName   = "security_user"
				, id           = testUsers[1].id
				, selectFields = [ "allow_password_login" ]
			);
			super.assertFalse(
				  userAfter.allow_password_login ?: ""
				, "skipPasswordCheck with preside provider must not flip allow_password_login"
			);
		</cfscript>
	</cffunction>

	<cffunction name="test26_isPasswordLoginAllowedForUser_shouldDefaultTrueWhenMissing" returntype="void">
		<cfscript>
			super.assert(
				loginService.isPasswordLoginAllowedForUser(
					userRecord = {}
				)
			);
		</cfscript>
	</cffunction>

	<cffunction name="test27_isPasswordLoginAllowedForUser_shouldRespectFalse" returntype="void">
		<cfscript>
			super.assertFalse(
				loginService.isPasswordLoginAllowedForUser(
					userRecord = { allow_password_login=false }
				)
			);
		</cfscript>
	</cffunction>

	<cffunction name="test28_loginSecurityStateKey_shouldBeCaseInsensitive" returntype="void">
		<cfscript>
			makePublic( loginService, "_loginSecurityStateKey" );

			super.assertEquals(
				  loginService._loginSecurityStateKey( "Admin" )
				, loginService._loginSecurityStateKey( "admin" )
			);
		</cfscript>
	</cffunction>

	<cffunction name="test29_accountLockoutStateKey_shouldPreferUserId" returntype="void">
		<cfscript>
			makePublic( loginService, "_accountLockoutStateKey" );

			super.assertEquals(
				  loginService._accountLockoutStateKey( loginId="alice", userId="USER-1" )
				, loginService._accountLockoutStateKey( loginId="ALICE", userId="USER-1" )
			);
			super.assertEquals(
				  loginService._accountLockoutStateKey( loginId="alice@example.com", userId="USER-1" )
				, loginService._accountLockoutStateKey( loginId="alice", userId="USER-1" )
			);
			super.assertNotEquals(
				  loginService._accountLockoutStateKey( loginId="alice" )
				, loginService._accountLockoutStateKey( loginId="bob" )
			);
		</cfscript>
	</cffunction>

	<cffunction name="test30_isPasswordLoginAllowedForUser_shouldDenyNonSystemUserWhenRestricted" returntype="void">
		<cfscript>
			loginService.$( "isRestrictPasswordLoginToSystemUserEnabled", true );
			loginService.$( "getSystemUserId", testUsers[6].id );

			super.assertFalse(
				loginService.isPasswordLoginAllowedForUser(
					userRecord = { id=testUsers[1].id, allow_password_login=true }
				)
				, "Non-system users must not password-login when restrict is enabled"
			);

			super.assert(
				loginService.isPasswordLoginAllowedForUser(
					userRecord = { id=testUsers[6].id, allow_password_login=true }
				)
				, "System user should still be allowed when their flag is on"
			);

			super.assertFalse(
				loginService.isPasswordLoginAllowedForUser(
					userRecord = { id=testUsers[6].id, allow_password_login=false }
				)
				, "System user flag should still be respected under restrict"
			);

			loginService.$( "isRestrictPasswordLoginToSystemUserEnabled", false );
		</cfscript>
	</cffunction>

	<cffunction name="test31_login_shouldFail_forNonSystemUserWhenRestricted" returntype="void">
		<cfscript>
			loginService.$( "isRestrictPasswordLoginToSystemUserEnabled", true );
			loginService.$( "getSystemUserId", testUsers[6].id );

			super.assertFalse(
				loginService.login( loginId=testUsers[1].loginId, password=testUsers[1].pw, loginProvider="preside" )
				, "Login should fail for non-system users when restrict-to-system-user is enabled"
			);

			loginService.$( "isRestrictPasswordLoginToSystemUserEnabled", false );
		</cfscript>
	</cffunction>

	<cffunction name="test32_recordPasswordResetRequest_shouldAuditWithoutSystemUserActor" returntype="void">
		<cfscript>
			loginService.$( "$audit" );
			loginService.$( "$getPresideSetting" ).$callback( function() {
				var settingName = arguments.setting ?: ( arguments[ 2 ] ?: "" );

				if ( settingName == "password_reset_max_attempts" ) {
					return 1;
				}
				if ( settingName == "password_reset_window_seconds" ) {
					return 300;
				}

				return arguments.default ?: ( arguments[ 3 ] ?: 0 );
			} );

			loginService.recordPasswordResetRequest( ipAddress="203.0.113.10" );

			super.assert( ArrayLen( loginService.$callLog().$audit ?: [] ) >= 1 );
			var auditCall = loginService.$callLog().$audit[ 1 ];
			super.assertEquals( "", auditCall.userId ?: "" );
			super.assertEquals( "password_reset_rate_limited", auditCall.action ?: "" );
			super.assert( auditCall.allowAnonymous ?: false, "Rate limit audits must be recorded without an admin user" );

			loginService.$( "$getPresideSetting", 0 );
		</cfscript>
	</cffunction>

	<cffunction name="test33_queuePasswordResetInstructions_shouldQueueOneTaskWhetherOrNotUserExists" returntype="void">
		<cfscript>
			loginService.$( "$createTask", "task-id" );

			loginService.queuePasswordResetInstructions( loginId=testUsers[1].loginId, ipAddress="203.0.113.10" );
			loginService.queuePasswordResetInstructions( loginId="no-such-user", ipAddress="203.0.113.10" );

			var taskCalls = loginService.$callLog().$createTask;

			super.assertEquals( 2, ArrayLen( taskCalls ) );
			super.assertEquals( "adminLoginSecurityTasks.sendQueuedPasswordResetInstructions", taskCalls[ 1 ].event );
			super.assertEquals( taskCalls[ 1 ].event, taskCalls[ 2 ].event );
			super.assertEquals( testUsers[1].loginId, taskCalls[ 1 ].args.loginId );
			super.assertEquals( "no-such-user", taskCalls[ 2 ].args.loginId );
			super.assert( taskCalls[ 1 ].runNow && taskCalls[ 2 ].runNow );
		</cfscript>
	</cffunction>

	<cffunction name="test34_sendPasswordResetInstructions_shouldDoNothingForUnknownUser" returntype="void">
		<cfscript>
			mockEmailService.$reset();
			mockEmailService.$( "send" );

			super.assertFalse( loginService.sendPasswordResetInstructions( loginId="no-such-user", ipAddress="203.0.113.10" ) );
			super.assertEquals( 0, ArrayLen( mockEmailService.$callLog().send ) );
		</cfscript>
	</cffunction>

	<cffunction name="test35_sendPasswordResetInstructions_shouldEmailEligibleUser" returntype="void">
		<cfscript>
			mockEmailService.$reset();
			mockEmailService.$( "send" );

			super.assert( loginService.sendPasswordResetInstructions( loginId=testUsers[2].loginId, ipAddress="203.0.113.10" ) );
			super.assertEquals( 1, ArrayLen( mockEmailService.$callLog().send ) );
			super.assertEquals( testUsers[2].id, mockEmailService.$callLog().send[ 1 ].recipientId );
		</cfscript>
	</cffunction>

	<cffunction name="test36_login_shouldAuditLockoutForUnknownLoginId" returntype="void">
		<cfscript>
			loginService.$( "$audit" );
			loginService.$( "$getPresideSetting" ).$callback( function() {
				var settingName = arguments.setting ?: ( arguments[ 2 ] ?: "" );

				if ( settingName == "login_max_attempts" ) {
					return 1;
				}
				if ( settingName == "login_lockout_minutes" ) {
					return 15;
				}
				if ( settingName == "login_lockout_by_account" ) {
					return true;
				}

				return arguments.default ?: ( arguments[ 3 ] ?: 0 );
			} );

			super.assertFalse( loginService.login( loginId="no-such-user", password="whatever" ) );

			var auditCalls = loginService.$callLog().$audit ?: [];

			super.assertEquals( 1, ArrayLen( auditCalls ) );
			super.assertEquals( "login_lockout", auditCalls[ 1 ].action ?: "" );
			super.assertEquals( "", auditCalls[ 1 ].userId ?: "" );
			super.assert( auditCalls[ 1 ].allowAnonymous ?: false, "Lockout audits must be recorded without an admin user" );

			loginService.$( "$getPresideSetting", 0 );
		</cfscript>
	</cffunction>

	<cffunction name="test37_sendPasswordResetInstructions_shouldAuditRecipientAndRequesterIpWithoutNamingRecipientAsActor" returntype="void">
		<cfscript>
			loginService.$( "$audit" );
			mockEmailService.$reset();
			mockEmailService.$( "send" );

			super.assert( loginService.sendPasswordResetInstructions( loginId=testUsers[ 2 ].loginId, ipAddress="203.0.113.10" ) );

			var auditCalls = loginService.$callLog().$audit;

			super.assertEquals( 1, ArrayLen( auditCalls ) );
			super.assertEquals( "password_reset_instructions_sent", auditCalls[ 1 ].action );
			super.assertEquals( "", auditCalls[ 1 ].userId ?: "" );
			super.assertEquals( testUsers[ 2 ].id, auditCalls[ 1 ].recordId ?: "" );
			super.assertEquals( "203.0.113.10", auditCalls[ 1 ].userIp ?: "" );
			super.assert( auditCalls[ 1 ].allowAnonymous ?: false );
		</cfscript>
	</cffunction>

	<cffunction name="test38_resendPasswordResetInstructions_shouldAuditRecipientWithoutNamingRecipientAsActor" returntype="void">
		<cfscript>
			loginService.$( "$audit" );
			mockEmailService.$reset();
			mockEmailService.$( "send" );

			loginService.resendPasswordResetInstructions( testUsers[ 2 ].id );

			var auditCalls = loginService.$callLog().$audit;

			super.assertEquals( 1, ArrayLen( auditCalls ) );
			super.assertEquals( "", auditCalls[ 1 ].userId ?: "" );
			super.assertEquals( testUsers[ 2 ].id, auditCalls[ 1 ].recordId ?: "" );
			super.assert( auditCalls[ 1 ].allowAnonymous ?: false );
		</cfscript>
	</cffunction>

<!--- private --->
	<cffunction name="_wipeTestData" access="private" returntype="void" output="false">
		<cfscript>
			_deleteData( objectName="security_user", forceDeleteAll=true );
		</cfscript>
	</cffunction>

	<cffunction name="_setupTestData" access="private" returntype="void" output="false">
		<cfscript>
			variables.testUsers = [
				  { loginId="fred"    , pw="some%$p45%word" , name="Big Daddy"   , email="test1@test.com", id="" }
				, { loginId="james"   , pw="aN0THERP4$$word", name="007"         , email="test2@test.com", id="" }
				, { loginId="boris"   , pw="j0ns0n"         , name="Bendy Boris" , email="test3@test.com", id="" }
				, { loginId="pixl8"   , pw="1nter4ct!ve"    , name="Pixl8"       , email="test4@test.com", id="" }
				, { loginId="mandy"   , pw="sdfjlsdf84£rjs" , name="Patinkin"    , email="test5@test.com", id="" }
				, { loginId="sysadmin", pw="ajdlfjasfas&&^" , name="System Admin", email="test6@test.com", id="" }
			];
			for( var user in testUsers ){
				user.id = _insertData( objectName="security_user", data={ known_as=user.name, login_id=user.loginId, password=_bCryptPassword( user.pw ), email_address=user.email } );
			}
		</cfscript>
	</cffunction>
</cfcomponent>