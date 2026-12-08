/**
 * Service that deals with replacing 'delayed viewlet' markup in content with live evaluated
 * viewlet renders.
 *
 * @singleton      true
 * @presideservice true
 * @autodoc        true
 */
component {

	property name="cfsignatures" inject="cfsignatures@cfsignatures";

	variables.signingAlgorithm = "HS256";

// CONSTRUCTOR
	/**
	 * @defaultHandlerAction.inject         coldbox:fwsetting:eventAction
	 * @contentRendererService.inject       delayedInjector:contentRendererService
	 * @dynamicFindAndReplaceService.inject dynamicFindAndReplaceService
	 *
	 */
	public any function init( required string defaultHandlerAction, required any contentRendererService, required any dynamicFindAndReplaceService ) {
		_setDefaultHandlerAction( arguments.defaultHandlerAction );
		_setContentRendererService( arguments.contentRendererService );
		_setDynamicFindAndReplaceService( arguments.dynamicFindAndReplaceService );
		return this;
	}

// PUBLIC API METHODS
	/**
	 * Takes string content and injects dynamically rendered viewlets
	 * into locations that are marked up with delayed viewlet syntax
	 *
	 * @autodoc true
	 * @content The content to be parsed and injected with rendered viewlets
	 *
	 */
	public string function renderDelayedViewlets( required string content ) {
		if ( !$isFeatureEnabled( "delayedViewlets" ) ) {
			return arguments.content;
		}

		var eventNameRegex   = "[a-zA-Z0-9_.-]+";
		var encodedArgsRegex = "[a-zA-Z0-9%=,_\$\s\+\/]*";
		var signatureRegex   = "[A-Za-z0-9_-]+";
		var dvPattern        = "<!--dv:(#eventNameRegex#)\((#encodedArgsRegex#)\)\(private=(true|false),prePostExempt=(true|false)\)(?:\(s=(#signatureRegex#)\))?-->";
		var cb               = $getColdbox();
		var rendererSvc      = _getContentRendererService();
		var signatures       = cfsignatures;
		var signingKey       = _getSigningKey();
		var algorithm        = variables.signingAlgorithm;
		var interceptData    = {};

		interceptData.renderedContent =_getDynamicFindAndReplaceService().dynamicFindAndReplace( source=arguments.content, regexPattern=dvPattern, recurse=true, processor=function( captureGroups ){
			var eventName      = arguments.captureGroups[ 2 ] ?: "";
			var encodedArgs    = arguments.captureGroups[ 3 ] ?: "";
			var isPrivate      = arguments.captureGroups[ 4 ] ?: "";
			var prePostExempt  = arguments.captureGroups[ 5 ] ?: "";
			var signature      = arguments.captureGroups[ 6 ] ?: "";
			var payload        = _delayedViewletPayload( eventName, encodedArgs, isPrivate, prePostExempt );
			var signatureValid = false;

			try {
				signatureValid = signatures.verify(
					  signature    = signature
					, verifyingKey = signingKey
					, payload      = payload
					, algorithm    = algorithm
				);
			} catch( any e ) {
				signatureValid = false;
			}

			if ( !signatureValid ) {
				return "";
			}

			var renderedViewlet = cb.renderViewlet(
				  event         = eventName
				, args          = _parseArgs( Trim( encodedArgs ) )
				, delayed       = false
				, private       = IsBoolean( isPrivate ) && isPrivate
				, prePostExempt = IsBoolean( prePostExempt ) && prePostExempt
			);

			if ( !IsNull( local.renderedViewlet ) && IsSimpleValue( renderedViewlet ) ) {
				if ( $isFeatureEnabled( "cms" ) ) {
					return rendererSvc.render(
						  renderer = "richeditor"
						, data     = renderedViewlet
						, args     = { isDelayedViewlet=true }
					);
				}
				return renderedViewlet;
			}

			return "";
		} );

		$announceInterception( "postRenderDelayedViewlets", interceptData );

		return interceptData.renderedContent ?: "";
	}

	/**
	 * Takes event name and args that would be passed to renderViewlet()
	 * and returns the special tag that can be parsed later in the request
	 *
	 * @autodoc       true
	 * @event         The viewlet event name
	 * @args          Struct of args to be passed to the viewlet
	 * @private       Whether or not the viewlet action is a private method
	 * @prePostExempt Whether or not the viewlet should skip pre/post event handlers and interception points
	 */
	public string function renderDelayedViewletTag(
		  required string  event
		, required struct  args
		,          boolean private       = true
		,          boolean prePostExempt = true
	) {
		var encodedArgs   = _encodeArgs( arguments.args );
		var isPrivate     = arguments.private ? "true" : "false";
		var prePostExempt = arguments.prePostExempt ? "true" : "false";
		var payload       = _delayedViewletPayload( arguments.event, encodedArgs, isPrivate, prePostExempt );
		var signature     = cfsignatures.sign(
			  payload    = payload
			, signingKey = _getSigningKey()
			, algorithm  = variables.signingAlgorithm
		);

		return "<!--dv:#payload#(s=#signature#)-->";
	}

	/**
	 * Accepts a viewlet and returns whether or not it should be 'delayed rendered'
	 * by default
	 *
	 * @autodoc      true
	 * @viewlet      ID of the viewlet
	 * @defaultValue If the viewlet's handler does not specify any cacheable instruction, use this value
	 *
	 */
	public boolean function isViewletDelayedByDefault( required string viewlet, boolean defaultValue=false ) {
		if ( !$isFeatureEnabled( "delayedViewlets" ) ) {
			return false;
		}

		variables._viewletDelayedLookupCache = variables._viewletDelayedLookupCache ?: {};

		var cacheKey  = arguments.viewlet & ":default:" & arguments.defaultValue;
		var isDelayed = arguments.defaultValue;

		if ( StructKeyExists( _viewletDelayedLookupCache, cacheKey ) ) {
			return _viewletDelayedLookupCache[ cacheKey ];
		}

		var coldbox       = $getColdbox();
		var defaultAction = _getDefaultHandlerAction();
		var handlerName   = arguments.viewlet;
		var handlerExists = coldbox.handlerExists( handlerName );

		if ( !handlerExists ) {
			handlerName = ListAppend( handlerName, defaultAction, "." );
			handlerExists = coldbox.handlerExists( handlerName );
		}

		if ( handlerExists ) {
			var meta = _getHandlerMethodMeta( handlerName );

			if ( IsBoolean( meta.cacheable ?: "" ) ) {
				isDelayed = !meta.cacheable;
			}
		}

		_viewletDelayedLookupCache[ cacheKey ] = isDelayed;
		return isDelayed;
	}

	/**
	 * Returns whether or not the current context should allow delayed viewlets
	 *
	 * @autodoc true
	 *
	 */
	public boolean function isDelayableContext() {
		if ( !$isFeatureEnabled( "delayedViewlets" ) ) {
			return false;
		}

		var event = $getRequestContext();

		if ( event.isAdminRequest() || event.isEmailRenderingContext() || event.isBackgroundThread() || event.isApiRequest()  ) {
			return false;
		}

		return true;
	}

// PRIVATE HELPERS
	private string function _delayedViewletPayload(
		  required string eventName
		, required string encodedArgs
		, required string isPrivate
		, required string prePostExempt
	) {
		return arguments.eventName & "(" & arguments.encodedArgs & ")(private=" & arguments.isPrivate & ",prePostExempt=" & arguments.prePostExempt & ")";
	}

	private string function _encodeArgs( required struct args ) {
		var encoded = "";
		var delim   = "";

		for( var key in arguments.args ) {
			var value = IsSimpleValue( arguments.args[ key ] ) ? arguments.args[ key ] : SerializeJson( arguments.args[ key ] );

			encoded &= delim & key & "=" & ToBase64( ToString( value ) );
			delim = ",";
		}

		return encoded;
	}

	private string function _getSigningKey() {
		if ( Len( Trim( variables._signingKey ?: "" ) ) ) {
			return variables._signingKey;
		}

		var key        = $getPresideSetting( "system", "delayed_viewlet_signing_key" );
		var keyIsValid = false;

		if ( Len( Trim( key ) ) ) {
			try {
				keyIsValid = cfsignatures.validateSigningKey( key=key, algorithm=variables.signingAlgorithm );
			} catch( any e ) {
				keyIsValid = false;
			}
		}

		if ( !keyIsValid ) {
			key = cfsignatures.generateKeys( variables.signingAlgorithm );
			$getSystemConfigurationService().saveSetting(
				  category = "system"
				, setting  = "delayed_viewlet_signing_key"
				, value    = key
			);
		}

		variables._signingKey = key;

		return key;
	}

	private struct function _parseArgs( required string args ) {
		var parsed       = {};
		var keyValues    = ListToArray( args, "," );
		var jsonDetector = "^[\{\[]"; // string starts with "[" or "{"

		for( var keyValue in keyValues ) {
			var key   = Trim( ListFirst( keyValue, "=" ) );
			var value = Trim( ListRest(  keyValue, "=" ) );

			parsed[ key ] = ToString( ToBinary( value ) );

			if ( ReFind( jsonDetector, parsed[ key ] ) && IsJson( parsed[ key ] ) ) {
				parsed[ key ] = DeserializeJSON( parsed[ key ], false );
			}
		}

		return parsed;
	}

	private struct function _getHandlerMethodMeta( required string handlerName ) {
		var action            = ListLast( arguments.handlerName, "." );
		var coldbox           = $getColdbox();
		var handlerSvc        = coldbox.getHandlerService();
		var handlerDescriptor = handlerSvc.getHandlerBean( event=arguments.handlerName );
		var handlerObject     = handlerSvc.getHandler( handlerDescriptor, coldbox.getRequestService().getContext() );
		var handlerMeta       = GetMetaData( handlerObject );
		var functions         = handlerMeta.functions ?: [];

		for( var func in functions ) {
			if ( ( func.name ?: "" ) == action ) {
				return func;
			}
		}

		return {};
	}

// GETTERS AND SETTERS
	private string function _getDefaultHandlerAction() {
		return _defaultHandlerAction;
	}
	private void function _setDefaultHandlerAction( required string defaultHandlerAction ) {
		_defaultHandlerAction = arguments.defaultHandlerAction;
	}

	private any function _getContentRendererService() {
		return _contentRendererService;
	}
	private void function _setContentRendererService( required any contentRendererService ) {
		_contentRendererService = arguments.contentRendererService;
	}

	private any function _getDynamicFindAndReplaceService() {
	    return _dynamicFindAndReplaceService;
	}
	private void function _setDynamicFindAndReplaceService( required any dynamicFindAndReplaceService ) {
	    _dynamicFindAndReplaceService = arguments.dynamicFindAndReplaceService;
	}
}