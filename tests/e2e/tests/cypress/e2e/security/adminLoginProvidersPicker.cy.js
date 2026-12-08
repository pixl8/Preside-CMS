describe( "Admin allow password login flag", () => {
	const unique = Date.now();

	before( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	after( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	it( "defaults password login on for new users when restriction is off", () => {
		cy.ensureAdminLoggedInForSettings();
		cy.visit( "/admin/usermanager/addUser/" );
		cy.get( "input[name=allow_password_login][type=checkbox]" ).should( "be.checked" );
	} );

	it( "CP-111: can toggle password login off and deny preside password login", () => {
		const loginId = `cp111-toggle-${unique}`;

		cy.ensureAdminLoggedInForSettings();
		cy.createAdminQaUserViaUi( {
			  loginId            : loginId
			, email              : `${loginId}@example.com`
			, knownAs            : `CP111 Toggle ${unique}`
			, allowPasswordLogin : false
		} );

		cy.request( {
			  url              : "/admin/login/logout/"
			, failOnStatusCode : false
		} );

		cy.postAdminLoginAttempt( {
			  loginId        : loginId
			, password       : "Password1!"
			, followRedirect : false
		} ).then( ( response ) => {
			expect( response.status ).to.be.oneOf( [ 200, 302 ] );
			const location = response.headers.location || "";
			if ( response.status === 302 ) {
				expect( location ).to.include( "/admin/login" );
			}
		} );
	} );

	it( "hides password login on add when restrict-to-system-user is enabled", () => {
		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			restrict_preside_login_to_system_user : "1"
		} );

		cy.visit( "/admin/usermanager/addUser/" );
		cy.get( "input[name=allow_password_login]" ).should( "not.exist" );
	} );

	it( "keeps password login available when editing the system user under restriction", () => {
		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			restrict_preside_login_to_system_user : "1"
		} );

		cy.visit( "/admin/usermanager/users/" );
		cy.contains( "a", /sysadmin|System administrator/i ).first().click();
		cy.get( "body" ).then( ( $body ) => {
			const editHref = $body.find( "a[href*='editUser']" ).attr( "href" );
			if ( editHref ) {
				cy.visit( editHref );
			}
		} );
		cy.url().should( "include", "editUser" );
		cy.get( "input[name=allow_password_login][type=checkbox]" ).should( "exist" );
	} );

	it( "CP-137: restrict-to-system-user denies password login for non-system users", () => {
		const stamp   = Date.now();
		const loginId = `cp137restrict${stamp}`;
		const email   = `${loginId}@example.com`;
		const knownAs = `CP137 Restrict ${stamp}`;

		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			restrict_preside_login_to_system_user : "0"
		} );
		cy.createAdminQaUserViaUi( {
			  loginId
			, email
			, knownAs
			, allowPasswordLogin : true
		} );

		cy.saveAdminLoginSecuritySettings( {
			restrict_preside_login_to_system_user : "1"
		} );
		cy.request( "/admin/login/logout/" );

		cy.postAdminLoginAttempt( {
			  loginId        : loginId
			, password       : "Password1!"
			, followRedirect : false
		} ).then( ( response ) => {
			expect( response.status ).to.be.oneOf( [ 200, 302 ] );
			const location = response.headers.location || "";
			if ( response.status === 302 ) {
				expect( location ).to.include( "/admin/login" );
			}
		} );
	} );
} );
