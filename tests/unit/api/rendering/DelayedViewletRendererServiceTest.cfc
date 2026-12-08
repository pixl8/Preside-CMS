component extends="tests.resources.HelperObjects.PresideBddTestCase"{

	function run(){
		describe( "renderDelayedViewlets()", function(){
			it( "should recursively replace delayed viewlet markup with dynamically rendered versions of the viewlet until there are no more viewlet markup tags left in the given content", function(){
				var service    = _getService();
				var complexArg = { test="this" };
				var dvs        = [
					  service.renderDelayedViewletTag( event="test.viewlet", args={ arg1=true, arg2="33e10", arg3=complexArg }, private=true, prePostExempt=false )
					, service.renderDelayedViewletTag( event="another.test.viewlet", args={ arg3=false }, private=true, prePostExempt=true )
					, service.renderDelayedViewletTag( event="nested.viewlet", args={}, private=false, prePostExempt=false )
				];
				var replacements = {
					  "#dvs[1]#" = CreateUUId()
					, "#dvs[2]#" = "Test #dvs[3]#"
					, "#dvs[3]#" = CreateUUId()
				};
				var content = "Lorem ipsum dolor sit amet, consectetur adipisicing elit, sed do eiusmod
tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam,
#dvs[1]# exercitation ullamco laboris nisi ut aliquip ex ea commodo
consequat. Duis aute irure dolor in reprehenderit in #dvs[1]# voluptate velit esse
cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non
proident, sunt in #dvs[2]# culpa qui officia deserunt mollit anim id est laborum.";
				var expected = "Lorem ipsum dolor sit amet, consectetur adipisicing elit, sed do eiusmod
tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam,
#replacements[ dvs[1] ]#==RICHRENDERED exercitation ullamco laboris nisi ut aliquip ex ea commodo
consequat. Duis aute irure dolor in reprehenderit in #replacements[ dvs[1] ]#==RICHRENDERED voluptate velit esse
cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non
proident, sunt in Test #replacements[ dvs[3] ]#==RICHRENDERED==RICHRENDERED culpa qui officia deserunt mollit anim id est laborum.";

				mockColdbox.$( "renderViewlet" ).$args(
					  event         = "test.viewlet"
					, args          = { arg1=true, arg2='33e10', arg3=complexArg }
					, private       = true
					, prepostExempt = false
					, delayed       = false
				).$results( replacements[ dvs[1] ] );
				mockColdbox.$( "renderViewlet" ).$args(
					  event         = "another.test.viewlet"
					, args          = { arg3=false }
					, private       = true
					, prepostExempt = true
					, delayed       = false
				).$results( replacements[ dvs[2] ] );
				mockColdbox.$( "renderViewlet" ).$args(
					  event         = "nested.viewlet"
					, args          = {}
					, private       = false
					, prepostExempt = false
					, delayed       = false
				).$results( replacements[ dvs[3] ] );

				for( var replacementKey in replacements ) {
					mockContentRenderer.$( "render" ).$args(
						  renderer = "richeditor"
						, data     = replacements[ replacementKey ]
						, args     = { isDelayedViewlet=true }
					).$results( replacements[ replacementKey ] & "==RICHRENDERED" );
				}


				expect( service.renderDelayedViewlets( content ) ).toBe( expected );
			} );

			it( "renders a tag it signed", function(){
				var service = _getService();
				var tag     = service.renderDelayedViewletTag(
					  event         = "test.viewlet"
					, args          = { label="hello" }
					, private       = true
					, prePostExempt = false
				);

				mockColdbox.$( "renderViewlet" ).$args(
					  event         = "test.viewlet"
					, args          = { label="hello" }
					, private       = true
					, prePostExempt = false
					, delayed       = false
				).$results( "rendered-viewlet" );
				mockContentRenderer.$( "render" ).$args(
					  renderer = "richeditor"
					, data     = "rendered-viewlet"
					, args     = { isDelayedViewlet=true }
				).$results( "rendered-viewlet==RICHRENDERED" );

				expect( ReFind( "\(private=true,prePostExempt=false\)\(s=[A-Za-z0-9_-]+\)-->$", tag ) ).toBeGT( 0 );
				expect( service.renderDelayedViewlets( "before" & tag & "after" ) ).toBe( "beforerendered-viewlet==RICHRENDEREDafter" );
			} );

			it( "renders a signed tag whose event name contains a hyphen", function(){
				var service = _getService();
				var tag     = service.renderDelayedViewletTag(
					  event         = "page-types.first_time_login_page.index"
					, args          = {}
					, private       = true
					, prePostExempt = false
				);

				mockColdbox.$( "renderViewlet" ).$args(
					  event         = "page-types.first_time_login_page.index"
					, args          = {}
					, private       = true
					, prePostExempt = false
					, delayed       = false
				).$results( "rendered-page" );
				mockContentRenderer.$( "render" ).$args(
					  renderer = "richeditor"
					, data     = "rendered-page"
					, args     = { isDelayedViewlet=true }
				).$results( "rendered-page==RICHRENDERED" );

				expect( service.renderDelayedViewlets( "before" & tag & "after" ) ).toBe( "beforerendered-page==RICHRENDEREDafter" );
			} );

			it( "removes a delayed viewlet comment that has no signature", function(){
				var service = _getService();
				var tag     = "<!--dv:admin.login.index()(private=true,prePostExempt=true)-->";

				mockColdbox.$( "renderViewlet", "EXECUTED" );

				expect( service.renderDelayedViewlets( "before" & tag & "after" ) ).toBe( "beforeafter" );
			} );

			it( "removes a delayed viewlet comment whose signature has been changed", function(){
				var service   = _getService();
				var tag       = service.renderDelayedViewletTag( event="test.viewlet", args={ label="hello" } );
				var signature = ReReplace( tag, "^.*\(s=([A-Za-z0-9_-]*)\)-->$", "\1" );
				var flipped   = ( Left( signature, 1 ) == "a" ? "b" : "a" ) & Mid( signature, 2 );
				var tampered  = ReReplace( tag, "\(s=[A-Za-z0-9_-]*\)-->$", "(s=#flipped#)-->" );

				mockColdbox.$( "renderViewlet", "EXECUTED" );

				expect( service.renderDelayedViewlets( "before" & tampered & "after" ) ).toBe( "beforeafter" );
			} );

			it( "removes a delayed viewlet comment whose event has been changed", function(){
				var service  = _getService();
				var tag      = service.renderDelayedViewletTag( event="test.viewlet", args={ label="hello" } );
				var tampered = Replace( tag, "<!--dv:test.viewlet(", "<!--dv:other.viewlet(" );

				mockColdbox.$( "renderViewlet", "EXECUTED" );

				expect( service.renderDelayedViewlets( "before" & tampered & "after" ) ).toBe( "beforeafter" );
			} );

			it( "removes a delayed viewlet comment whose arguments have been changed", function(){
				var service  = _getService();
				var tag      = service.renderDelayedViewletTag( event="test.viewlet", args={ label="hello" } );
				var tampered = ReReplace( tag, "label=[A-Za-z0-9+/=]+", "label=QQ" );

				mockColdbox.$( "renderViewlet", "EXECUTED" );

				expect( service.renderDelayedViewlets( "before" & tampered & "after" ) ).toBe( "beforeafter" );
			} );

			it( "removes a delayed viewlet comment whose private flag has been changed", function(){
				var service  = _getService();
				var tag      = service.renderDelayedViewletTag( event="test.viewlet", args={ label="hello" }, private=true, prePostExempt=true );
				var tampered = Replace( tag, "private=true", "private=false" );

				mockColdbox.$( "renderViewlet", "EXECUTED" );

				expect( service.renderDelayedViewlets( "before" & tampered & "after" ) ).toBe( "beforeafter" );
			} );

			it( "removes a delayed viewlet comment whose pre post exempt flag has been changed", function(){
				var service  = _getService();
				var tag      = service.renderDelayedViewletTag( event="test.viewlet", args={ label="hello" }, private=true, prePostExempt=true );
				var tampered = Replace( tag, "prePostExempt=true", "prePostExempt=false" );

				mockColdbox.$( "renderViewlet", "EXECUTED" );

				expect( service.renderDelayedViewlets( "before" & tampered & "after" ) ).toBe( "beforeafter" );
			} );

			it( "does not render a tag signed with a different key", function(){
				var service = _getService();
				var tag     = service.renderDelayedViewletTag( event="test.viewlet", args={ label="hello" } );
				var other   = _getService( { key=new preside.system.modules.cfsignatures.models.CfSignatures().generateKeys( "HS256" ), saveCount=0 } );

				mockColdbox.$( "renderViewlet", "EXECUTED" );

				expect( other.renderDelayedViewlets( "before" & tag & "after" ) ).toBe( "beforeafter" );
			} );
		} );

		describe( "renderDelayedViewletTag()", function(){
			it( "saves a signing key once and reuses the saved key", function(){
				var state   = { key="", saveCount=0 };
				var service = _getService( state );
				var tag     = service.renderDelayedViewletTag( event="test.viewlet", args={} );

				expect( state.saveCount ).toBe( 1 );
				expect( Len( state.key ) ).toBeGT( 0 );

				var again = service.renderDelayedViewletTag( event="test.viewlet", args={} );

				expect( state.saveCount ).toBe( 1 );
				expect( again ).toBe( tag );

				var second    = _getService( state );
				var secondTag = second.renderDelayedViewletTag( event="test.viewlet", args={} );

				expect( state.saveCount ).toBe( 1 );
				expect( secondTag ).toBe( tag );
			} );
		} );

		describe( "isViewletDelayedByDefault()", function(){
			it( "should return false when viewlet does not have a handler", function(){
				var service = _getService();
				var viewlet = "test.this.viewlet";

				mockColdbox.$( "handlerExists" ).$args( viewlet ).$results( false );
				mockColdbox.$( "handlerExists" ).$args( viewlet & ".index" ).$results( false );

				expect( service.isViewletDelayedByDefault( viewlet ) ).toBe( false );
			} );

			it( "should return false when viewlet has a handler that does not set any 'cacheable' attribute", function(){
				var service           = _getService();
				var viewlet           = "test.this.viewlet";
				var handlerMethodMeta = { name="viewlet", private=true };

				mockColdbox.$( "handlerExists" ).$args( viewlet ).$results( true );
				service.$( "_getHandlerMethodMeta" ).$args( viewlet ).$results( handlerMethodMeta );

				expect( service.isViewletDelayedByDefault( viewlet ) ).toBe( false );
			} );

			it( "should return true when viewlet has a hander that sets a 'cacheable' attribute that is set to false", function(){
				var service           = _getService();
				var viewlet           = "test.this.viewlet";
				var handlerMethodMeta = { name="viewlet", private=true, cacheable=false };

				mockColdbox.$( "handlerExists" ).$args( viewlet ).$results( true );
				service.$( "_getHandlerMethodMeta" ).$args( viewlet ).$results( handlerMethodMeta );

				expect( service.isViewletDelayedByDefault( viewlet ) ).toBe( true );
			} );

			it( "should return true when _default_ is passed as true and viewlet does not specify any 'cacheable' instruction", function(){
				var service           = _getService();
				var viewlet           = "test.this.viewlet";
				var handlerMethodMeta = { name="viewlet", private=true };

				mockColdbox.$( "handlerExists" ).$args( viewlet ).$results( true );
				service.$( "_getHandlerMethodMeta" ).$args( viewlet ).$results( handlerMethodMeta );

				expect( service.isViewletDelayedByDefault( viewlet, true ) ).toBe( true );
			} );

			it( "should not regard the fullPageCaching feature as part of its calculation", function(){
				var service           = _getService();
				var viewlet           = "test.this.viewlet";
				var handlerMethodMeta = { name="viewlet", private=true, cacheable=false };

				mockColdbox.$( "handlerExists" ).$args( viewlet ).$results( true );
				service.$( "_getHandlerMethodMeta" ).$args( viewlet ).$results( handlerMethodMeta );
				service.$( "$isFeatureEnabled" ).$args( "fullPageCaching" ).$results( false );
				service.$( "$isFeatureEnabled" ).$args( "delayedViewlets" ).$results( true );

				expect( service.isViewletDelayedByDefault( viewlet ) ).toBe( true );
			} );
		} );
	}

	private any function _getService( struct keyState ) {
		var state = arguments.keyState ?: { key="", saveCount=0 };

		variables.mockColdbox         = CreateStub();
		variables.mockContentRenderer = CreateEmptyMock( "preside.system.services.rendering.ContentRendererService" );

		var service = CreateMock( object=new preside.system.services.rendering.DelayedViewletRendererService(
			  defaultHandlerAction         = "index"
			, contentRendererService       = mockContentRenderer
			, dynamicFindAndReplaceService = new preside.system.services.rendering.DynamicFindAndReplaceService()
		) );
		var systemConfiguration = CreateStub();

		systemConfiguration.$( "saveSetting" ).$callback( function(){
			state.saveCount++;
			state.key = arguments.value ?: ( arguments[ 3 ] ?: "" );
			return "";
		} );
		service.$( "$getColdbox", mockColdbox );
		service.$( "$isFeatureEnabled", true );
		service.$( "$announceInterception" );
		service.$( "$getPresideSetting" ).$callback( function(){
			return state.key;
		} );
		service.$( "$getSystemConfigurationService", systemConfiguration );
		service.$property( propertyName="cfsignatures", mock=new preside.system.modules.cfsignatures.models.CfSignatures() );

		return service;
	}


}