/**
 * @feature presideForms
 */
component {

	property name="presideObjectService" inject="presideObjectService";

	private boolean function isEnabled() {
		return isFeatureEnabled( "presideForms" )
			&& presideObjectService.objectExists( "dynamic_form" )
			&& presideObjectService.objectExists( "system_config" );
	}

	private void function run() {
		var saved = _selectSavedDefinitions();
		var dao   = getPresideObject( "dynamic_form" );

		for ( var setting in saved ) {
			if ( dao.dataExists( filter={ form_name_hash=setting } ) ) {
				continue;
			}

			try {
				dao.insertData( data=_dynamicFormDataForSavedSetting( setting, saved[ setting ] ) );
			} catch ( database e ) {
				if ( !FindNoCase( "ux_dynamic_form_formnamehash", e.message ) ) {
					rethrow;
				}
			}
		}
	}

	private void function runAsync() {
		_assertSavedDefinitionsCopied();

		getPresideObject( "system_config" ).deleteData(
			filter = { category="dynamicform" }
		);

		_deleteDynamicFormVersions();
	}

	private void function _assertSavedDefinitionsCopied() {
		var saved = _selectSavedDefinitions();
		var dao   = getPresideObject( "dynamic_form" );

		if ( !dao.dataExists() ) {
			throw(
				  type    = "dbmigrations.dynamicFormDefinitions.notCopied"
				, message = "Dynamic form definitions have not been migrated to the dynamic_form object"
			);
		}
	}

	private struct function _selectSavedDefinitions() {
		var definitions = {};
		var records    = getPresideObject( "system_config" ).selectData(
			  filter       = { category="dynamicform" }
			, selectFields = [ "setting", "value" ]
		);

		for ( var record in records ) {
			if ( !Len( Trim( record.value ?: "" ) ) || !Len( Trim( record.setting ?: "" ) ) ) {
				continue;
			}

			definitions[ record.setting ] = ToString( record.value );
		}

		return definitions;
	}

	private struct function _dynamicFormDataForSavedSetting( required string setting, required string serializedDefinition ) {
		var generatedName = "dynamicform-" & LCase( Hash( arguments.serializedDefinition ) );
		var formName      = "";

		if ( !CompareNoCase( Hash( generatedName ), arguments.setting ) ) {
			formName = Left( generatedName, 255 );
		}

		return {
			  form_name      = formName
			, form_name_hash = arguments.setting
			, definition      = arguments.serializedDefinition
		};
	}

	private void function _deleteDynamicFormVersions() {
		var versionObjectName = presideObjectService.getVersionObjectName( "system_config" );

		if ( !Len( Trim( versionObjectName ) ) || !presideObjectService.objectExists( versionObjectName ) ) {
			return;
		}

		var versionNumbers = _nextDynamicFormVersionBatch( versionObjectName );

		while( ArrayLen( versionNumbers ) ) {
			var deleted = presideObjectService.deleteData(
				  objectName   = versionObjectName
				, filter       = { _version_number=versionNumbers }
			);

			if ( !deleted ) {
				throw(
					  type    = "dbmigrations.dynamicFormDefinitions.versionDeleteStalled"
					, message = "Deleting dynamic form versions from system config did not remove any rows"
				);
			}

			versionNumbers = _nextDynamicFormVersionBatch( versionObjectName );
		}
	}

	private array function _nextDynamicFormVersionBatch( required string versionObjectName ) {
		return presideObjectService.selectData(
			  objectName   = arguments.versionObjectName
			, selectFields = [ "_version_number" ]
			, filter       = { category="dynamicform" }
			, maxRows      = 500
			, orderBy      = "_version_number"
			, returntype   = "arrayOfValues"
			, columnKey    = "_version_number"
		);
	}

}
