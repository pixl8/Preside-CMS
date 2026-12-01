describe( "Admin login providers picker", () => {
	const unique = Date.now();

	before( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	after( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	it( "defaults preside on for new users when restriction is off", () => {
		cy.ensureAdminLoggedInForSettings();
		cy.visit( "/admin/usermanager/addUser/" );
		cy.get( "input[name=allowed_login_providers][value=preside]" ).should( "be.checked" );
	} );

	it( "saves unchecked providers as none (no interactive login)", () => {
		const loginId = `cp-providers-none-${unique}`;

		cy.ensureAdminLoggedInForSettings();
		cy.createAdminQaUserViaUi( {
			  loginId               : loginId
			, email                 : `${loginId}@example.com`
			, knownAs               : `CP Providers None ${unique}`
			, allowedLoginProviders : "none"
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

	it( "hides preside on add when restrict-to-system-user is enabled", () => {
		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			restrict_preside_login_to_system_user : "1"
		} );

		cy.visit( "/admin/usermanager/addUser/" );
		cy.get( "input[name=allowed_login_providers][value=preside]" ).should( "not.exist" );
		cy.get( "input[name=allowed_login_providers][value=sso]" ).should( "exist" );
	} );

	it( "keeps preside available when editing the system user under restriction", () => {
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
		cy.get( "input[name=allowed_login_providers][value=preside]" ).should( "exist" );
	} );
} );
