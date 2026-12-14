/**
 * @feature presideForms
 */
component {
	property name="dataManagerService" inject="dataManagerService";

	public string function index( event, rc, prc, args={} ) {
		args.values = [ "" ]; // show the default values as empty
		args.labels = [ "" ]; // show the default labels as empty

		if ( IsTrue( args.includeAllEnabled ?: "" ) ) {
			var objects = dataManagerService.listAvailableDataManagerObjects();

			if ( !ArrayLen( objects ) ) {
				return "";
			}

			for( var object in objects ) {
				ArrayAppend( args.values, object.id );
				ArrayAppend( args.labels, object.title );
			}
		} else {
			var groupedObjects = dataManagerService.getGroupedObjects();

			if ( !ArrayLen( groupedObjects ) ) {
				return "";
			}

			for( var group in groupedObjects ) {
				for( var object in group.objects ) {
					ArrayAppend( args.values, object.id );
					ArrayAppend( args.labels, object.title );
				}
			}
		}

		return renderView( view="formcontrols/select/index", args=args );
	}
}
