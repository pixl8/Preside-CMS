/**
 * @feature presideForms and customFields
 */
component {

	property name="customFieldsService" inject="customFieldsService";

	public string function index( event, rc, prc, args={} ) {
		var savedData      = args.savedData ?: {};
		var targetObject   = Trim( savedData.target_object  ?: ( rc.target_object  ?: "" ) );
		var relatedObject  = Trim( savedData.related_object ?: ( rc.related_object ?: "" ) );
		var candidates     = ( Len( targetObject ) && Len( relatedObject ) )
			? customFieldsService.listOneToManyRelationshipKeys( hostObject=targetObject, relatedObject=relatedObject )
			: [];

		args.values = [ "" ];
		args.labels = [ "" ];
		for( var candidate in candidates ) {
			ArrayAppend( args.values, candidate.id );
			ArrayAppend( args.labels, candidate.label );
		}

		return renderView( view="formcontrols/select/index", args=args );
	}

}
