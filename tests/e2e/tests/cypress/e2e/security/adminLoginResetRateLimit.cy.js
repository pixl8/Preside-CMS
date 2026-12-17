describe( "Admin forgotten password rate limiting", () => {
	beforeEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.saveAdminLoginSecuritySettings( {
			  password_reset_max_attempts   : "3"
			, password_reset_window_seconds : "300"
		} );
	} );

	afterEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	it( "CP-114: excess forgotten-password requests are throttled without enumerating (admin)", () => {
		cy.postAdminForgottenPassword( { loginId: "rate-1@example.com" } );
		cy.postAdminForgottenPassword( { loginId: "rate-2@example.com" } );
		cy.postAdminForgottenPassword( { loginId: "rate-3@example.com" } );

		cy.postAdminForgottenPassword( { loginId: "rate-4@example.com" } ).then( ( response ) => {
			const body = typeof response.body === "string" ? response.body : "";
			expect( body ).to.include( "data-testid=\"password-reset-confirmation\"" );
			expect( body.toLowerCase() ).not.to.include( "could not be found" );
		} );
	} );

	it( "CP-115: occasional legitimate resets still show confirmation (admin)", () => {
		cy.saveAdminLoginSecuritySettings( {
			  password_reset_max_attempts : "0"
		} );

		cy.env( [ "ADMIN_SUPERUSER_EMAIL" ] ).then( ( { ADMIN_SUPERUSER_EMAIL } ) => {
			cy.postAdminForgottenPassword( { loginId: ADMIN_SUPERUSER_EMAIL } ).then( ( response ) => {
				const body = typeof response.body === "string" ? response.body : "";
				expect( body ).to.include( "data-testid=\"password-reset-confirmation\"" );
			} );
		} );
	} );
} );
