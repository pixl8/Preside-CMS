describe( "Admin login method restrictions", () => {
	const qa = {
		  loginId : "cp110-nologin"
		, email   : "cp110-nologin@example.com"
		, knownAs : "CP110 NoLogin"
	};

	before( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.createAdminQaUserViaUi( {
			  loginId               : qa.loginId
			, email                 : qa.email
			, knownAs               : qa.knownAs
			, allowedLoginProviders : "none"
		} );
		cy.request( {
			  url              : "/admin/login/logout/"
			, failOnStatusCode : false
		} );
	} );

	it( "CP-110: no-login user cannot authenticate with preside password (admin)", () => {
		cy.postAdminLoginAttempt( {
			  loginId        : qa.loginId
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

	it( "CP-109: no-login user forgotten password shows uniform confirmation (admin)", () => {
		cy.postAdminForgottenPassword( { loginId: qa.loginId } ).then( ( response ) => {
			const body = typeof response.body === "string" ? response.body : "";
			expect( body ).to.include( "data-testid=\"password-reset-confirmation\"" );
			expect( body.toLowerCase() ).not.to.include( "could not be found" );
		} );
	} );

	it( "CP-108: sso-only allow-list denies preside password login (admin)", () => {
		const ssoUser = {
			  loginId : "cp108-ssoonly"
			, email   : "cp108-ssoonly@example.com"
			, knownAs : "CP108 SsoOnly"
		};

		cy.ensureAdminLoggedInForSettings();
		cy.createAdminQaUserViaUi( {
			  loginId               : ssoUser.loginId
			, email                 : ssoUser.email
			, knownAs               : ssoUser.knownAs
			, allowedLoginProviders : "sso"
		} );

		cy.request( {
			  url              : "/admin/login/logout/"
			, failOnStatusCode : false
		} );

		cy.postAdminLoginAttempt( {
			  loginId        : ssoUser.loginId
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
