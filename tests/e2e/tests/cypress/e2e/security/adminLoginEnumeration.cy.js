describe( "Admin forgotten password enumeration", () => {
	it( "CP-105: forgotten password never shows login-id-not-found (admin)", () => {
		cy.postAdminForgottenPassword( { loginId: "superuser@example.com" } ).then( ( known ) => {
			expect( known.status ).to.be.oneOf( [ 200, 302 ] );
			const knownBody = typeof known.body === "string" ? known.body : "";
			expect( knownBody ).to.include( "data-testid=\"password-reset-confirmation\"" );
			expect( knownBody.toLowerCase() ).not.to.include( "could not be found" );
		} );

		cy.postAdminForgottenPassword( { loginId: "definitely-unknown-user-xyz@example.com" } ).then( ( unknown ) => {
			expect( unknown.status ).to.be.oneOf( [ 200, 302 ] );
			const unknownBody = typeof unknown.body === "string" ? unknown.body : "";
			expect( unknownBody ).to.include( "data-testid=\"password-reset-confirmation\"" );
			expect( unknownBody.toLowerCase() ).not.to.include( "could not be found" );
		} );
	} );

	it( "CP-107: forgotten password response timing is comparable for known and unknown ids (admin)", () => {
		const samples = 3;
		const timeRequest = ( loginId ) => {
			const started = Date.now();
			return cy.postAdminForgottenPassword( { loginId, followRedirect: true } ).then( () => Date.now() - started );
		};

		const knownTimes = [];
		const unknownTimes = [];

		Cypress._.times( samples, ( i ) => {
			timeRequest( "superuser@example.com" ).then( ( ms ) => { knownTimes.push( ms ); } );
			timeRequest( `unknown-timing-${ i }@example.com` ).then( ( ms ) => { unknownTimes.push( ms ); } );
		} );

		cy.then( () => {
			const avg = ( arr ) => arr.reduce( ( a, b ) => a + b, 0 ) / arr.length;
			const knownAvg = avg( knownTimes );
			const unknownAvg = avg( unknownTimes );
			const ratio = Math.max( knownAvg, unknownAvg ) / Math.max( 1, Math.min( knownAvg, unknownAvg ) );
			expect( ratio, `known=${ knownAvg }ms unknown=${ unknownAvg }ms` ).to.be.lessThan( 4 );
		} );
	} );
} );
