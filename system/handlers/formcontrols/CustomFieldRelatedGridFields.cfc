/**
 * @feature presideForms and customFields
 */
component {

	property name="presideObjectService" inject="presideObjectService";

	public string function index( event, rc, prc, args={} ) {
		var objectName = Trim( args.relatedObject ?: ( args.object ?: ( prc.record.related_object ?: ( rc.related_object ?: "" ) ) ) );

		if ( !Len( objectName ) || !presideObjectService.objectExists( objectName ) ) {
			return "";
		}

		var propertyNames = presideObjectService.getObjectAttribute( objectName=objectName, attributeName="propertyNames" );
		var props         = presideObjectService.getObjectProperties( objectName=objectName );

		args.values   = [];
		args.labels   = [];
		args.multiple = true;
		args.sortable = true;

		for( var prop in propertyNames ) {
			var propRelationship = props[ prop ].relationship ?: "";

			if ( propRelationship == "select-data-view" ) {
				continue;
			}

			if ( !ReFindNoCase( "to\-many$", propRelationship ) && !IsTrue( props[ prop ].excludeDataExport ?: "" ) ) {
				ArrayAppend( args.values, prop );
			}
		}

		for( var prop in args.values ) {
			ArrayAppend( args.labels, translatePropertyName( objectName, prop ) );
		}

		return renderView( view="formcontrols/select/index", args=args );
	}

}
