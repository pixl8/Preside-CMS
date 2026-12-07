const forgedComment = '<!--dv:admin.login.index()(private=true,prePostExempt=true)-->';
const markerToken   = 'PRESIDECMS-3437';

const fetchHomepage = () => cy.request( {
	  url              : '/'
	, failOnStatusCode : false
	, followRedirect   : false
} );

const expectRenderedHomepage = ( response ) => {
	const body = typeof response.body === 'string' ? response.body : '';

	expect( response.status, 'homepage status' ).to.eq( 200 );
	expect( body, 'homepage rendered' ).to.include( '<h1>Homepage</h1>' );
	expect( body, 'probe region rendered' ).to.include( 'id="e2e-delayed-viewlet-probe"' );
	expect( body, 'signed delayed viewlet rendered' ).to.include( 'id="e2e-delayed-viewlet-marker"' );
	expect( body, 'signed delayed viewlet token' ).to.include( markerToken );
	expect( body, 'forged delayed viewlet comment removed' ).to.not.include( forgedComment );
	expect( body, 'no delayed viewlet comment left in the response' ).to.not.include( '<!--dv:' );
	expect( body, 'forged comment must not render the admin login form' ).to.not.include( 'name="loginId"' );
};

describe( 'Delayed viewlet signing', () => {
	it( 'CP-146: ignores a forged delayed viewlet comment (frontend)', () => {
		cy.log( 'Step 1: request the homepage, which contains a forged delayed viewlet comment' );
		fetchHomepage().then( expectRenderedHomepage );
	} );

	it( 'CP-147: renders a signed delayed viewlet from the page cache (frontend)', () => {
		cy.log( 'Step 1: request the homepage so the page cache can store it' );
		fetchHomepage().then( expectRenderedHomepage );

		cy.log( 'Step 2: request the homepage again and confirm the cached page still renders the signed viewlet' );
		fetchHomepage().then( ( response ) => {
			expectRenderedHomepage( response );
			expect( response.headers[ 'x-cache' ], 'second response is a cache hit' ).to.eq( 'HIT' );
		} );
	} );
} );
