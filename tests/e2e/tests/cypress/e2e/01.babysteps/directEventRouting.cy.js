const adminLoginPattern = /First time setup|name="loginId"/;

const expectHomepage = ( response ) => {
	expect( response.body ).to.include( '<h1>Homepage</h1>' );
	expect( response.body ).not.to.match( adminLoginPattern );
};

const postForm = ( url, body ) => cy.request( {
	  method : 'POST'
	, url    : url
	, form   : true
	, body   : body
} );

describe( 'direct event routing', () => {
	it( 'should ignore an event query parameter when serving the homepage', () => {
		cy.request( '/?event=admin.login.login' ).then( expectHomepage );
	} );

	it( 'should ignore an event form parameter when serving the homepage', () => {
		postForm( '/', { event : 'admin.login.login' } ).then( expectHomepage );
	} );

	it( 'should ignore handler and action query parameters when serving the homepage', () => {
		cy.request( '/?handler=admin.login&action=login' ).then( expectHomepage );
	} );

	it( 'should ignore a handler query parameter without an action when serving the homepage', () => {
		cy.request( '/?handler=admin.login' ).then( expectHomepage );
	} );

	it( 'should ignore module, handler and action query parameters when serving the homepage', () => {
		cy.request( '/?module=admin&handler=login&action=login' ).then( expectHomepage );
	} );

	it( 'should ignore handler and action form parameters when serving the homepage', () => {
		postForm( '/', { handler : 'admin.login', action : 'login' } ).then( expectHomepage );
	} );

	it( 'should continue to serve the admin login through its path route', () => {
		cy.request( '/admin/login/' ).then( ( response ) => {
			expect( response.body ).to.match( adminLoginPattern );
		} );
	} );

	it( 'should continue to serve the admin login through its path route when an event is given', () => {
		cy.request( '/admin/login/?event=general.notFound' ).then( ( response ) => {
			expect( response.body ).to.match( adminLoginPattern );
		} );
	} );

	it( 'should continue to serve the admin login through its path route when handler and action are given', () => {
		cy.request( '/admin/login/?handler=general&action=notFound' ).then( ( response ) => {
			expect( response.body ).to.match( adminLoginPattern );
		} );
	} );
} );
