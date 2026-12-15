/**
 * @feature admin and customFields
 */
component {

	property name="customFieldsService"  inject="customFieldsService";
	property name="presideObjectService" inject="presideObjectService";

	public string function adminView( event, rc, prc, args={} ) {
		var objectName      = args.objectName   ?: "";
		var propertyName    = args.propertyName ?: "";
		var relatedObject   = presideObjectService.getObjectPropertyAttribute( objectName=objectName, propertyName=propertyName, attributeName="relatedTo" );
		var relationshipKey = presideObjectService.getObjectPropertyAttribute( objectName=objectName, propertyName=propertyName, attributeName="relationshipKey" );

		if ( customFieldsService.isRealManyToOneRelationshipKey(
			  hostObject      = objectName
			, relatedObject   = relatedObject
			, relationshipKey = relationshipKey
		) ) {
			return renderViewlet( event="admin.dataHelpers.relatedRecordsDatatable", args=args );
		}

		return renderViewlet( event="admin.dataHelpers.customFieldOneToManyDatatable", args=args );
	}

}
