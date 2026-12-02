describe( "Admin login security alerts", () => {
	const unknownLockTarget = "cp122-unknown-lock@example.com";

	beforeEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			  login_max_attempts       : "2"
			, login_lockout_minutes    : "15"
			, login_lockout_by_account : "1"
			, login_lockout_by_ip      : "0"
		} );
		cy.ensureAdminSubscribedToLoginSecurityAlerts();
	} );

	afterEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	it( "CP-122: lockout raises an admin security notification (admin)", () => {
		cy.request( "/admin/login/logout/" );
		cy.postAdminLoginAttempt( { loginId: unknownLockTarget, password: "alert-bad-1" } );
		cy.postAdminLoginAttempt( { loginId: unknownLockTarget, password: "alert-bad-2" } );

		cy.ensureAdminLoggedInForSettings();
		cy.visit( "/admin/notifications/" );
		cy.get( "body", { timeout: 20000 } ).should( ( $body ) => {
			const text = $body.text().toLowerCase();
			expect(
				text.includes( "admin login security alert" ) || text.includes( "admin login locked" )
				, "notifications listing should mention the admin login security alert"
			).to.eq( true );
		} );
	} );

	it( "CP-122: known-user lockout sends the lockout system email (admin)", () => {
		const stamp   = Date.now();
		const loginId = `cp122lock${stamp}`;
		const email   = `${loginId}@example.com`;
		const knownAs = `CP122 Lock ${stamp}`;

		cy.createAdminQaUserViaUi( {
			  loginId
			, email
			, knownAs
			, allowPasswordLogin : true
		} );

		cy.request( "/admin/login/logout/" );
		cy.postAdminLoginAttempt( { loginId: email, password: "alert-bad-1" } );
		cy.postAdminLoginAttempt( { loginId: email, password: "alert-bad-2" } );

		cy.ensureAdminLoggedInForSettings();
		cy.visit( "/admin/emailcenter/systemTemplates/logs/?template=adminLoginLockout" );
		cy.get( "body", { timeout: 20000 } ).should( ( $body ) => {
			const text = $body.text().toLowerCase();
			expect(
				text.includes( email.toLowerCase() ) || text.includes( "admin login lockout" )
				, "email send log should include the lockout template send for the locked user"
			).to.eq( true );
		} );
	} );
} );
