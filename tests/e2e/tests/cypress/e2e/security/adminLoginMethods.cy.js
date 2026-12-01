describe( "Admin password login restrictions", () => {
	const qa = {
		  loginId : "cp108-nopassword"
		, email   : "cp108-nopassword@example.com"
		, knownAs : "CP108 NoPassword"
	};

	before( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.createAdminQaUserViaUi( {
			  loginId            : qa.loginId
			, email              : qa.email
			, knownAs            : qa.knownAs
			, allowPasswordLogin : false
		} );
		cy.request( {
			  url              : "/admin/login/logout/"
			, failOnStatusCode : false
		} );
	} );

	it( "CP-108: password login disabled denies preside password; SSO prompt still available", () => {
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

		cy.visit( "/admin/login/" );
		cy.contains( "SSO login (test stub)" ).should( "exist" );
	} );

	it( "CP-109: password login disabled forgotten password shows uniform confirmation", () => {
		cy.postAdminForgottenPassword( { loginId: qa.loginId } ).then( ( response ) => {
			const body = typeof response.body === "string" ? response.body : "";
			expect( body ).to.include( "data-testid=\"password-reset-confirmation\"" );
			expect( body.toLowerCase() ).not.to.include( "could not be found" );
		} );
	} );
} );
