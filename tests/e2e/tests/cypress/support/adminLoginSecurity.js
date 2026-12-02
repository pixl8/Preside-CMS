const defaultLoginSecuritySettings = {
	  rememberme_enabled              : "0"
	, rememberme_expiry_in_days       : "30"
	, tfa_enabled                     : "0"
	, tfa_enforced                    : "0"
	, tfa_trust_period                : "7"
	, login_max_attempts              : "0"
	, login_lockout_minutes           : "15"
	, login_lockout_by_account        : "1"
	, login_lockout_by_ip             : "0"
	, password_reset_max_attempts              : "0"
	, password_reset_window_seconds            : "300"
	, max_login_password_length                : "72"
	, restrict_preside_login_to_system_user    : "0"
};

Cypress.Commands.add( "ensureAdminLoggedInForSettings", () => {
	cy.request( {
		  url              : "/admin/login/logout/"
		, failOnStatusCode : false
	} );
	Cypress.session.clearAllSavedSessions();

	cy.visit( "/admin/login/" );
	cy.env( [ "ADMIN_SUPERUSER_EMAIL", "ADMIN_SUPERUSER_PASSWORD" ] ).then( ( { ADMIN_SUPERUSER_EMAIL, ADMIN_SUPERUSER_PASSWORD } ) => {
		cy.get( "body" ).then( ( $body ) => {
			const text = $body.text();

			if ( text.includes( "First time setup" ) ) {
				cy.get( "input[ name=email_address ]" ).should( "be.visible" ).type( ADMIN_SUPERUSER_EMAIL );
				cy.get( "input[ name=password ]" ).should( "be.visible" ).type( ADMIN_SUPERUSER_PASSWORD );
				cy.get( "input[ name=passwordConfirmation ]" ).should( "be.visible" ).type( ADMIN_SUPERUSER_PASSWORD );
				cy.get( "button.btn.btn-danger" ).should( "be.visible" ).should( "contain.text", "Setup user" ).click();
				cy.url().should( "include", "/login/" );
			}

			if ( $body.find( "input[ name=loginId ]" ).length ) {
				cy.get( "input[ name=loginId ]" ).clear().type( ADMIN_SUPERUSER_EMAIL );
				cy.get( "input[ name=password ]" ).clear().type( ADMIN_SUPERUSER_PASSWORD );
				cy.get( "button.btn.btn-primary" ).contains( "Enter" ).click();
			}
		} );

		cy.url().should( "include", "/admin/" );
		cy.location( "pathname" ).should( "not.include", "/admin/login" );
	} );
} );

Cypress.Commands.add( "saveAdminLoginSecuritySettings", ( settings = {} ) => {
	const values = { ...defaultLoginSecuritySettings, ...settings };

	cy.visit( "/admin/sysconfig/category/?id=admin-login-security" );
	cy.location( "pathname" ).should( "include", "/admin/sysconfig/" );
	cy.get( "form" ).should( "exist" ).then( ( $form ) => {
		const action = $form.attr( "action" ) || "/admin/sysconfig/saveCategoryAction/";

		expect( action, "sysconfig form action" ).to.match( /sysconfig/i );

		const formData = { id: "admin-login-security" };

		$form.serializeArray().forEach( ( field ) => {
			formData[ field.name ] = field.value;
		} );

		Object.keys( values ).forEach( ( name ) => {
			formData[ name ] = String( values[ name ] );
		} );

		cy.request( {
			  method : "POST"
			, url    : action
			, form   : true
			, body   : formData
		} );
	} );
} );

Cypress.Commands.add( "restoreAdminLoginSecuritySettings", () => {
	cy.saveAdminLoginSecuritySettings( defaultLoginSecuritySettings );
} );

Cypress.Commands.add( "postAdminLoginAttempt", ( { loginId, password, followRedirect = false } = {} ) => {
	expect( loginId, "loginId" ).to.be.a( "string" ).and.not.be.empty;
	expect( password, "password" ).to.be.a( "string" );

	return cy.request( {
		  method           : "POST"
		, url              : "/admin/login/login/"
		, form             : true
		, body             : { loginId, password }
		, failOnStatusCode : false
		, followRedirect
	} );
} );

Cypress.Commands.add( "postAdminForgottenPassword", ( { loginId, followRedirect = true } = {} ) => {
	expect( loginId, "loginId" ).to.be.a( "string" ).and.not.be.empty;

	cy.request( {
		  url              : "/admin/login/logout/"
		, failOnStatusCode : false
	} );
	Cypress.session.clearAllSavedSessions();

	return cy.request( {
		  method           : "POST"
		, url              : "/admin/login/sendResetInstructions/"
		, form             : true
		, body             : { loginId }
		, failOnStatusCode : false
		, followRedirect
	} );
} );

Cypress.Commands.add( "createAdminQaUserViaUi", ( {
	  loginId
	, email
	, knownAs
	, allowPasswordLogin
} = {} ) => {
	expect( loginId, "loginId" ).to.be.a( "string" ).and.not.be.empty;
	expect( email, "email" ).to.be.a( "string" ).and.not.be.empty;
	expect( knownAs, "knownAs" ).to.be.a( "string" ).and.not.be.empty;

	cy.visit( "/admin/usermanager/addUser/" );
	cy.get( "[name=email_address]" ).clear().type( email );
	cy.get( "[name=known_as]" ).clear().type( knownAs );
	cy.get( "[name=login_id]" ).clear().type( loginId );

	if ( typeof allowPasswordLogin === "boolean" ) {
		cy.get( "body" ).then( ( $body ) => {
			const $box = $body.find( "input[name=allow_password_login][type=checkbox]" );
			if ( $box.length ) {
				if ( allowPasswordLogin ) {
					cy.get( "input[name=allow_password_login][type=checkbox]" ).check( { force: true } );
				} else {
					cy.get( "input[name=allow_password_login][type=checkbox]" ).uncheck( { force: true } );
				}
			}
		} );
	}

	cy.get( "body" ).then( ( $body ) => {
		const $select = $body.find( "select[name=groups]" );
		if ( $select.length ) {
			const firstVal = $select.find( "option" ).not( "[value='']" ).first().val();
			if ( firstVal ) {
				cy.get( "select[name=groups]" ).select( firstVal, { force: true } );
			}
		}
	} );

	cy.get( "body" ).then( ( $body ) => {
		if ( $body.find( "[name=send_welcome][type=checkbox]" ).length ) {
			cy.get( "[name=send_welcome][type=checkbox]" ).uncheck( { force: true } );
		}
	} );

	cy.get( "form" ).first().submit();
} );

Cypress.Commands.add( "ensureAdminSubscribedToLoginSecurityAlerts", () => {
	cy.visit( "/admin/notifications/preferences/" );
	cy.get( "form#preferences-form, form.edit-object-form" ).should( "exist" ).then( ( $form ) => {
		const action = $form.attr( "action" ) || "/admin/notifications/savePreferencesAction/";
		const formData = {};

		$form.serializeArray().forEach( ( field ) => {
			if ( field.name === "subscriptions" ) {
				return;
			}
			formData[ field.name ] = field.value;
		} );

		formData.subscriptions = "all";

		cy.request( {
			  method : "POST"
			, url    : action
			, form   : true
			, body   : formData
		} );
	} );
} );

Cypress.Commands.add( "clearAdminUserLoginLockoutViaUi", ( { knownAs } = {} ) => {
	expect( knownAs, "knownAs" ).to.be.a( "string" ).and.not.be.empty;

	cy.visit( "/admin/usermanager/users/" );
	cy.contains( "a", knownAs ).click();
	cy.url().should( "include", "/usermanager/" );
	cy.get( "body" ).then( ( $body ) => {
		const editHref = $body.find( "a[href*='editUser']" ).attr( "href" );
		if ( editHref ) {
			cy.visit( editHref );
		}
	} );
	cy.get( "[name=clear_login_lockout]" ).then( ( $el ) => {
		if ( $el.filter( "[type=checkbox]" ).length ) {
			cy.get( "[name=clear_login_lockout][type=checkbox]" ).check( { force: true } );
		} else {
			cy.get( "[name=clear_login_lockout]" ).clear( { force: true } ).type( "1", { force: true } );
		}
	} );
	cy.get( "form" ).first().submit();
} );

export { defaultLoginSecuritySettings };
