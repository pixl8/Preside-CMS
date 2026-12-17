/**
 * @feature admin
 */
component {

	private string function datatable( event, rc, prc, args={} ) {
		return translateResource(
			  uri          = "notifications.AdminLoginSecurityAlert:datatable.#_eventType( args )#"
			, defaultValue = translateResource( uri="notifications.AdminLoginSecurityAlert:datatable.default", data=[ _eventType( args ) ] )
			, data         = _messageData( args )
		);
	}

	private string function full( event, rc, prc, args={} ) {
		return renderView(
			  view = "/renderers/notifications/adminLoginSecurityAlert/full"
			, args = {
				  eventType = _eventType( args )
				, message   = translateResource(
					  uri          = "notifications.AdminLoginSecurityAlert:full.#_eventType( args )#"
					, defaultValue = translateResource( uri="notifications.AdminLoginSecurityAlert:full.default", data=[ _eventType( args ) ] )
					, data         = _messageData( args )
				  )
				, loginId   = Trim( args.login_id   ?: "" )
				, ipAddress = Trim( args.ip_address ?: "" )
			  }
		);
	}

	private string function _eventType( required struct args ) {
		var eventType = Trim( arguments.args.event_type ?: "" );

		return Len( eventType ) ? eventType : "default";
	}

	private array function _messageData( required struct args ) {
		return [
			  Len( Trim( arguments.args.login_id   ?: "" ) ) ? Trim( arguments.args.login_id   ) : "-"
			, Len( Trim( arguments.args.ip_address ?: "" ) ) ? Trim( arguments.args.ip_address ) : "-"
		];
	}

}
