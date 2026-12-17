describe( "Admin login security audit", () => {
	beforeEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			  login_max_attempts       : "2"
			, login_lockout_by_account : "1"
			, login_lockout_by_ip      : "0"
		} );
	} );

	afterEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	it( "CP-119: lockouts are recorded in the audit trail (admin)", () => {
		const lockTarget = "cp119-audit-lock@example.com";

		cy.request( "/admin/login/logout/" );
		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "audit-bad-1" } );
		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "audit-bad-2" } );

		cy.ensureAdminLoggedInForSettings();

		cy.visit( "/admin/audittrail/" );
		cy.get( "body" ).should( ( $body ) => {
			const text = $body.text();
			expect(
				text.includes( "Login lockout" ) || text.includes( "Admin login lockout triggered" )
				, "audit trail should mention login lockout"
			).to.eq( true );
			expect(
				text.includes( "Anonymous" )
				, "unknown-login lockout should be attributed to Anonymous, not System administrator"
			).to.eq( true );
		} );
	} );
} );
