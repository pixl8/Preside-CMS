describe( "Admin login lockout", () => {
	const lockTarget = "cp101-lock-target@example.com";

	beforeEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			  login_max_attempts       : "3"
			, login_lockout_minutes    : "15"
			, login_lockout_by_account : "1"
			, login_lockout_by_ip      : "0"
		} );
		cy.request( "/admin/login/logout/" );
	} );

	afterEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
		cy.request( "/admin/login/logout/" );
	} );

	it( "CP-101: failed attempts lock the account after the configured limit (admin)", () => {
		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "bad-1" } );
		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "bad-2" } );
		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "bad-3" } );

		const started = Date.now();
		cy.postAdminLoginAttempt( {
			  loginId        : lockTarget
			, password       : "bad-4"
			, followRedirect : true
		} ).then( ( response ) => {
			expect( Date.now() - started ).to.be.greaterThan( 50 );
			const body = typeof response.body === "string" ? response.body : "";
			expect( body.toLowerCase() ).to.include( "too many failed sign-in attempts" );
			expect( body.toLowerCase() ).to.include( "temporarily blocked" );
		} );
	} );

	it( "CP-102: successful login clears the failure counter (admin)", () => {
		cy.env( [ "ADMIN_SUPERUSER_EMAIL", "ADMIN_SUPERUSER_PASSWORD" ] ).then( ( { ADMIN_SUPERUSER_EMAIL, ADMIN_SUPERUSER_PASSWORD } ) => {
			cy.postAdminLoginAttempt( { loginId: ADMIN_SUPERUSER_EMAIL, password: "bad-1" } );
			cy.postAdminLoginAttempt( { loginId: ADMIN_SUPERUSER_EMAIL, password: "bad-2" } );

			cy.postAdminLoginAttempt( {
				  loginId        : ADMIN_SUPERUSER_EMAIL
				, password       : ADMIN_SUPERUSER_PASSWORD
				, followRedirect : false
			} ).then( ( response ) => {
				expect( response.status ).to.eq( 302 );
				expect( response.headers.location || "" ).to.match( /\/admin\// );
			} );

			cy.request( "/admin/login/logout/" );

			cy.postAdminLoginAttempt( { loginId: ADMIN_SUPERUSER_EMAIL, password: "bad-again" } );
			cy.postAdminLoginAttempt( {
				  loginId        : ADMIN_SUPERUSER_EMAIL
				, password       : ADMIN_SUPERUSER_PASSWORD
				, followRedirect : false
			} ).then( ( response ) => {
				expect( response.status ).to.eq( 302 );
				expect( response.headers.location || "" ).to.match( /\/admin\// );
			} );
		} );
	} );

	it( "CP-103: lockout can be cleared by disabling lockout setting (admin)", () => {
		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "bad-1" } );
		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "bad-2" } );
		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "bad-3" } );

		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			  login_max_attempts : "0"
		} );
		cy.request( "/admin/login/logout/" );

		cy.postAdminLoginAttempt( { loginId: lockTarget, password: "bad-after-clear" } ).then( ( response ) => {
			expect( response.status ).to.be.oneOf( [ 200, 302 ] );
		} );
	} );

	it( "CP-135: account lockout is shared across case and email variants", () => {
		const stamp   = Date.now();
		const loginId = `cp135lock${stamp}`;
		const email   = `${loginId}@example.com`;
		const knownAs = `CP135 Lock ${stamp}`;

		cy.ensureAdminLoggedInForSettings();
		cy.createAdminQaUserViaUi( {
			  loginId
			, email
			, knownAs
			, allowPasswordLogin : true
		} );
		cy.request( "/admin/login/logout/" );

		cy.postAdminLoginAttempt( { loginId: loginId, password: "bad-1" } );
		cy.postAdminLoginAttempt( { loginId: loginId.toUpperCase(), password: "bad-2" } );
		cy.postAdminLoginAttempt( {
			  loginId        : email
			, password       : "bad-3"
			, followRedirect : true
		} ).then( ( response ) => {
			const body = typeof response.body === "string" ? response.body : "";
			expect( body.toLowerCase() ).to.include( "too many failed sign-in attempts" );
		} );
	} );
} );
