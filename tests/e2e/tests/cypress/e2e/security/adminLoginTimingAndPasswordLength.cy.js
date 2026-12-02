describe( "Admin login timing and password length", () => {
	beforeEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	afterEach( () => {
		cy.ensureAdminLoggedInForSettings();
		cy.restoreAdminLoginSecuritySettings();
	} );

	it( "CP-112: over-length password on login is rejected without granting access (admin)", () => {
		cy.env( [ "ADMIN_SUPERUSER_EMAIL" ] ).then( ( { ADMIN_SUPERUSER_EMAIL } ) => {
			const longPassword = "x".repeat( 200 );
			cy.postAdminLoginAttempt( {
				  loginId  : ADMIN_SUPERUSER_EMAIL
				, password : longPassword
			} ).then( ( response ) => {
				expect( response.status ).to.be.oneOf( [ 200, 302 ] );
				const location = response.headers.location || "";
				if ( response.status === 302 ) {
					expect( location ).to.include( "/admin/login" );
					expect( location ).not.to.match( /\/admin\/(?!login)/ );
				}
			} );
		} );
	} );

	it( "CP-116: unknown login id failure timing is comparable to wrong password (admin)", () => {
		cy.env( [ "ADMIN_SUPERUSER_EMAIL" ] ).then( ( { ADMIN_SUPERUSER_EMAIL } ) => {
			const samples = 3;
			const timeLogin = ( loginId, password ) => {
				const started = Date.now();
				return cy.postAdminLoginAttempt( { loginId, password } ).then( () => Date.now() - started );
			};

			const wrongTimes = [];
			const unknownTimes = [];

			Cypress._.times( samples, ( i ) => {
				timeLogin( ADMIN_SUPERUSER_EMAIL, `wrong-password-${ i }` ).then( ( ms ) => { wrongTimes.push( ms ); } );
				timeLogin( `unknown-user-${ i }@example.com`, "whatever" ).then( ( ms ) => { unknownTimes.push( ms ); } );
			} );

			cy.then( () => {
				const avg = ( arr ) => arr.reduce( ( a, b ) => a + b, 0 ) / arr.length;
				const wrongAvg = avg( wrongTimes );
				const unknownAvg = avg( unknownTimes );
				const ratio = Math.max( wrongAvg, unknownAvg ) / Math.max( 1, Math.min( wrongAvg, unknownAvg ) );
				expect( ratio, `wrong=${ wrongAvg }ms unknown=${ unknownAvg }ms` ).to.be.lessThan( 4 );
			} );
		} );
	} );

	it( "CP-118: successful login behaviour is unchanged (admin)", () => {
		cy.env( [ "ADMIN_SUPERUSER_EMAIL", "ADMIN_SUPERUSER_PASSWORD" ] ).then( ( { ADMIN_SUPERUSER_EMAIL, ADMIN_SUPERUSER_PASSWORD } ) => {
			cy.postAdminLoginAttempt( {
				  loginId         : ADMIN_SUPERUSER_EMAIL
				, password        : ADMIN_SUPERUSER_PASSWORD
				, followRedirect  : false
			} ).then( ( response ) => {
				expect( response.status ).to.eq( 302 );
				expect( response.headers.location || "" ).to.match( /\/admin\// );
			} );
		} );
	} );
} );
