component extends="tests.resources.HelperObjects.PresideBddTestCase" {

	function run() {
		describe( "buildFormula()", function(){
			it( "should generate an EAV subquery for static fields against the host value table", function(){
				var injector = _getInjector();
				var formula  = injector.buildFormula(
					  field      = { id=12, kind="static", data_type="text", key="nickname" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toInclude( "select shorttext_value from _cfv_pobj_elf_test_object" );
				expect( formula ).toInclude( "field = 12" );
				expect( formula ).toInclude( "record = ${prefix}id" );
			} );

			it( "should generate a count formula for aggregate fields", function(){
				var injector = _getInjector();
				var formula  = injector.buildFormula(
					  field      = { id="fld-2", kind="aggregate", aggregate_property="gallery", aggregate_function="count", key="gallery_count" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toBe( "count( distinct ${prefix}gallery.id )" );
			} );

			it( "should generate an agg formula for sum", function(){
				var injector = _getInjector();
				var formula  = injector.buildFormula(
					  field      = { id="fld-3", kind="aggregate", aggregate_property="orders", aggregate_function="sum", aggregate_value_property="amount", key="order_total" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toBe( "agg:sum{ ${prefix}orders.amount }" );
			} );

			it( "should generate a related-data formula for a many-to-one column", function(){
				var injector = _getInjector();

				variables.mockCustomFieldsService.$( "resolveRelatedDataPath" ).$args(
					  objectName       = "elf_test_object"
					, relationshipPath = "logo"
					, propertyName     = "title"
				).$results( { valid=true, formula="", type="string", renderer="", relatedTo="", relationship="none" } );

				var formula = injector.buildFormula(
					  field      = { id="fld-5", kind="related_data", related_data_relationship="logo", related_data_property="title", key="logo_title" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toBe( "${prefix}logo.title" );
			} );

			it( "should rewrite a related custom-field formula with the many-to-one prefix", function(){
				var injector = _getInjector();

				variables.mockCustomFieldsService.$( "resolveRelatedDataPath" ).$args(
					  objectName       = "elf_test_object"
					, relationshipPath = "logo"
					, propertyName     = "nickname"
				).$results( {
					  valid    = true
					, formula  = "( select shorttext_value from _cfv_pobj_asset where field = 12 and record = ${prefix}id )"
					, type     = "string"
					, renderer = ""
					, relatedTo = ""
					, relationship = "none"
				} );

				var formula = injector.buildFormula(
					  field      = { id="fld-6", kind="related_data", related_data_relationship="logo", related_data_property="nickname", key="logo_nickname" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toInclude( "record = ${prefix}logo.id" );
				expect( formula ).notToInclude( "record = ${prefix}id )" );
			} );

			it( "should generate a nested related-data formula through multiple many-to-one hops", function(){
				var injector = _getInjector();

				variables.mockCustomFieldsService.$( "resolveRelatedDataPath" ).$args(
					  objectName       = "elf_test_object"
					, relationshipPath = "logo.asset_folder"
					, propertyName     = "label"
				).$results( { valid=true, formula="", type="string", renderer="", relatedTo="", relationship="none" } );

				var formula = injector.buildFormula(
					  field      = { id="fld-7", kind="related_data", related_data_relationship="logo.asset_folder", related_data_property="label", key="logo_folder" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toBe( "${prefix}logo$asset_folder.label" );
			} );

			it( "should rewrite a nested custom-field formula using join-path syntax for multiple hops", function(){
				var injector = _getInjector();

				variables.mockCustomFieldsService.$( "resolveRelatedDataPath" ).$args(
					  objectName       = "elf_test_object"
					, relationshipPath = "logo.asset_folder"
					, propertyName     = "nickname"
				).$results( {
					  valid        = true
					, formula      = "( select shorttext_value from _cfv_pobj_asset_folder where field = 9 and record = ${prefix}id )"
					, type         = "string"
					, renderer     = ""
					, relatedTo    = ""
					, relationship = "none"
				} );

				var formula = injector.buildFormula(
					  field      = { id="fld-8", kind="related_data", related_data_relationship="logo.asset_folder", related_data_property="nickname", key="logo_folder_nickname" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toInclude( "record = ${prefix}logo$asset_folder.id" );
			} );

			it( "should bake a related-record filter into a one-to-many count formula", function(){
				var injector      = _getInjector();
				var mockFilterSvc = createStub();

				variables.mockPoService.$( "getObjectPropertyAttribute" ).$args(
					  objectName    = "elf_test_object"
					, propertyName  = "addresses"
					, attributeName = "relatedTo"
					, defaultValue  = ""
				).$results( "address" );
				variables.mockPoService.$( "getIdField" ).$args( "address" ).$results( "id" );
				variables.mockPoService.$( "objectExists" ).$args( "address" ).$results( true );
				variables.mockPoService.$( "getObjectPropertyAttribute" ).$args(
					  objectName    = "elf_test_object"
					, propertyName  = "addresses"
					, attributeName = "relationship"
					, defaultValue  = ""
				).$results( "one-to-many" );
				variables.mockPoService.$( "getObjectPropertyAttribute" ).$args(
					  objectName    = "elf_test_object"
					, propertyName  = "addresses"
					, attributeName = "relationshipKey"
					, defaultValue  = "elf_test_object"
				).$results( "contact" );
				mockFilterSvc.$( "prepareFilter" ).$results( { filter="address.city = :city" } );
				variables.mockPoService.$( "selectData" ).$results( {
					  sql    = "select count( address.id ) as agg_value from pobj_address address where address.city = :city and address.contact = '__cf_parent_id__'"
					, params = { city={ value="London", type="varchar" } }
				} );
				injector.$property( propertyName="rulesEngineFilterService", mock=mockFilterSvc );

				var formula = injector.buildFormula(
					  field      = { id="fld-4", kind="aggregate", aggregate_property="addresses", aggregate_function="count", aggregate_filter="flt-1", key="london_addresses" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toInclude( "ifnull(" );
				expect( formula ).toInclude( "${prefix}id" );
				expect( formula ).toInclude( "London" );
				expect( formula ).notToInclude( "__cf_parent_id__" );
				expect( formula ).notToInclude( ":city" );
			} );
		} );

		describe( "buildPropertyDefinition()", function(){
			it( "should mark static fields as batch editable and exportable by default", function(){
				var injector   = _getInjector();
				var definition = injector.buildPropertyDefinition(
					  field      = { id=12, kind="static", data_type="text", key="nickname", label="Nickname" }
					, objectName = "elf_test_object"
				);

				expect( definition.batchEditable        ).toBeTrue();
				expect( definition.excludeDataExport    ).toBeFalse();
				expect( definition.datamanagerUserColumn ).toBeTrue();
				expect( definition.autofilter           ).toBeTrue();
				expect( definition.control              ).toBe( "textinput" );
				expect( definition.customField          ).toBeTrue();
			} );

			it( "should honour data_exportable, batch_editable, listing and filter flags on static fields", function(){
				var injector   = _getInjector();
				var definition = injector.buildPropertyDefinition(
					  field      = { id=12, kind="static", data_type="text", key="nickname", label="Nickname", data_exportable=false, batch_editable=false, show_in_listing=false, filterable=false }
					, objectName = "elf_test_object"
				);

				expect( definition.batchEditable         ).toBeFalse();
				expect( definition.excludeDataExport     ).toBeTrue();
				expect( definition.datamanagerUserColumn ).toBeFalse();
				expect( definition.autofilter            ).toBeFalse();
			} );

			it( "should never mark aggregate fields as batch editable", function(){
				var injector   = _getInjector();
				var definition = injector.buildPropertyDefinition(
					  field      = { id=13, kind="aggregate", aggregate_property="gallery", aggregate_function="count", key="gallery_count", label="Gallery count", batch_editable=true }
					, objectName = "elf_test_object"
				);

				expect( definition.batchEditable     ).toBeFalse();
				expect( definition.control           ).toBe( "none" );
				expect( definition.excludeDataExport ).toBeFalse();
			} );

			it( "should inject a one-to-many relationship property without a formula", function(){
				var injector = _getInjector();

				var definition = injector.buildPropertyDefinition(
					  field      = {
						  id               = 30
						, kind             = "one_to_many"
						, key              = "related_contacts"
						, label            = "Related contacts"
						, related_object   = "crm_contact"
						, relationship_key = "organisation"
						, filterable       = true
					  }
					, objectName = "elf_test_object"
				);

				expect( definition.relationship     ).toBe( "one-to-many" );
				expect( definition.relatedto        ).toBe( "crm_contact" );
				expect( definition.relationshipKey  ).toBe( "organisation" );
				expect( StructKeyExists( definition, "formula" ) ).toBeFalse();
				expect( definition.control          ).toBe( "none" );
				expect( definition.adminRenderer    ).toBe( "customFieldOneToMany" );
				expect( definition.batchEditable    ).toBeFalse();
				expect( definition.autofilter       ).toBeTrue();
				expect( definition.datamanagerUserColumn ).toBeFalse();
				expect( definition.excludeDataExport     ).toBeTrue();
				expect( definition.customFieldKind  ).toBe( "one_to_many" );
				expect( StructKeyExists( definition, "relatedGridFields" ) ).toBeFalse();
			} );

			it( "should inject relatedGridFields from type_config for one-to-many fields", function(){
				var injector = _getInjector();

				variables.mockTypesService.$( "getKindDisplayConfig" ).$args(
					  kind       = "one_to_many"
					, typeConfig = '{"related_grid_fields":"label,datecreated"}'
				).$results( { related_grid_fields="label,datecreated" } );

				var definition = injector.buildPropertyDefinition(
					  field      = {
						  id               = 33
						, kind             = "one_to_many"
						, key              = "related_deals"
						, label            = "Related deals"
						, related_object   = "cobj_deal"
						, relationship_key = "organisation_ref"
						, type_config      = '{"related_grid_fields":"label,datecreated"}'
					  }
					, objectName = "elf_test_object"
				);

				expect( definition.adminRenderer     ).toBe( "customFieldOneToMany" );
				expect( definition.relatedGridFields ).toBe( "label,datecreated" );
			} );

			it( "should honour listing, export and filter flags on one-to-many fields", function(){
				var injector   = _getInjector();
				var definition = injector.buildPropertyDefinition(
					  field      = {
						  id               = 31
						, kind             = "one_to_many"
						, key              = "related_contacts"
						, label            = "Related contacts"
						, related_object   = "crm_contact"
						, relationship_key = "organisation"
						, show_in_listing  = true
						, data_exportable  = true
						, filterable       = false
					  }
					, objectName = "elf_test_object"
				);

				expect( definition.datamanagerUserColumn ).toBeTrue();
				expect( definition.excludeDataExport     ).toBeFalse();
				expect( definition.autofilter            ).toBeFalse();
			} );

			it( "should return an empty formula for one-to-many fields", function(){
				var injector = _getInjector();
				var formula  = injector.buildFormula(
					  field      = { id=32, kind="one_to_many", key="related_contacts", related_object="crm_contact", relationship_key="organisation" }
					, objectName = "elf_test_object"
				);

				expect( formula ).toBe( "" );
			} );

			it( "should never mark related-data fields as editable", function(){
				var injector = _getInjector();

				variables.mockCustomFieldsService.$( "resolveRelatedDataPath" ).$args(
					  objectName       = "elf_test_object"
					, relationshipPath = "logo"
					, propertyName     = "title"
				).$results( { valid=true, formula="", type="string", renderer="", relatedTo="", relationship="none" } );

				var definition = injector.buildPropertyDefinition(
					  field      = { id=14, kind="related_data", related_data_relationship="logo", related_data_property="title", key="logo_title", label="Logo title", batch_editable=true }
					, objectName = "elf_test_object"
				);

				expect( definition.batchEditable     ).toBeFalse();
				expect( definition.control           ).toBe( "none" );
				expect( definition.excludeDataExport ).toBeFalse();
				expect( definition.autofilter        ).toBeTrue();
			} );

			it( "should honour filterable=false on related-data fields", function(){
				var injector = _getInjector();

				variables.mockCustomFieldsService.$( "resolveRelatedDataPath" ).$args(
					  objectName       = "elf_test_object"
					, relationshipPath = "logo"
					, propertyName     = "title"
				).$results( { valid=true, formula="", type="string", renderer="", relatedTo="", relationship="none" } );

				var definition = injector.buildPropertyDefinition(
					  field      = { id=14, kind="related_data", related_data_relationship="logo", related_data_property="title", key="logo_title", label="Logo title", filterable=false }
					, objectName = "elf_test_object"
				);

				expect( definition.autofilter ).toBeFalse();
			} );

			it( "should make conditional labels filterable but not sortable", function(){
				var injector   = _getInjector();
				var definition = injector.buildPropertyDefinition(
					  field      = { id=15, kind="conditional_label", key="status_label", label="Status", filterable=true }
					, objectName = "elf_test_object"
				);

				expect( definition.autofilter          ).toBeTrue();
				expect( definition.datamanagerSortable ).toBeFalse();
				expect( definition.renderer             ).toBe( "customFieldConditionalLabel" );
			} );

			it( "should honour filterable=false on conditional labels", function(){
				var injector   = _getInjector();
				var definition = injector.buildPropertyDefinition(
					  field      = { id=15, kind="conditional_label", key="status_label", label="Status", filterable=false }
					, objectName = "elf_test_object"
				);

				expect( definition.autofilter ).toBeFalse();
			} );

			it( "should always use the custom field display renderer for types with display options", function(){
				var injector = _getInjector();

				_useRealTypesService( injector, "boolean" );

				var defaults = injector.buildPropertyDefinition(
					  field      = { id=16, kind="static", data_type="boolean", key="is_vip", label="VIP", type_config="" }
					, objectName = "elf_test_object"
				);
				var customised = injector.buildPropertyDefinition(
					  field      = { id=17, kind="static", data_type="boolean", key="is_vip", label="VIP", type_config='{"booleanDisplay":"yesNo"}' }
					, objectName = "elf_test_object"
				);

				expect( defaults.renderer ).toBe( "customFieldBoolean" );
				expect( defaults.customFieldDisplayConfig ).toInclude( "checkCross" );
				expect( customised.renderer ).toBe( "customFieldBoolean" );
			} );

			it( "should always use the custom field number renderer so display settings apply in listings", function(){
				var injector = _getInjector();

				_useRealTypesService( injector, "integer", {
					  type        = "numeric"
					, control     = "spinner"
					, typedColumn = "int_value"
					, renderer    = "integer"
				} );

				var defaults = injector.buildPropertyDefinition(
					  field      = { id=22, kind="static", data_type="integer", key="year_founded", label="Year", type_config="" }
					, objectName = "elf_test_object"
				);
				var noGrouping = injector.buildPropertyDefinition(
					  field      = { id=23, kind="static", data_type="integer", key="year_founded", label="Year", type_config='{"useGrouping":false}' }
					, objectName = "elf_test_object"
				);

				expect( defaults.renderer ).toBe( "customFieldNumber" );
				expect( defaults.customFieldDisplayConfig ).toInclude( "useGrouping" );
				expect( noGrouping.renderer ).toBe( "customFieldNumber" );
				expect( noGrouping.customFieldDisplayConfig ).toInclude( '"useGrouping":false' );
			} );

			it( "should place custom object fields in the default view group after the built-in fields", function(){
				var injector = _getInjector();

				variables.mockValueTables.$( "getValueObjectName" ).$args( "cobj_e2e_store_oct7" ).$results( "_cfv_custom_object_record" );
				variables.mockPoService.$( "getObjectAttribute" ).$args( "_cfv_custom_object_record", "tableName" ).$results( "_cfv_custom_object_record" );
				variables.mockPoService.$( "getIdField" ).$args( "cobj_e2e_store_oct7" ).$results( "id" );

				var definition = injector.buildPropertyDefinition(
					  field      = { id=18, kind="static", data_type="text", key="store_note", label="Store note", sort_order=5 }
					, objectName = "cobj_e2e_store_oct7"
				);

				expect( definition.adminViewGroup ).toBe( "default" );
				expect( definition.sortOrder ).toBe( 1000000005 );
			} );

			it( "should keep code-defined object fields in the custom fields view group", function(){
				var injector   = _getInjector();
				var definition = injector.buildPropertyDefinition(
					  field      = { id=19, kind="static", data_type="text", key="nickname", label="Nickname", sort_order=5 }
					, objectName = "elf_test_object"
				);

				expect( definition.adminViewGroup ).toBe( "customFields" );
				expect( definition.sortOrder ).toBe( 5 );
			} );

			it( "should render a multiple related record as a list and read the full value", function(){
				var injector = _getInjector();

				variables.mockTypesService.$( "getType" ).$args( "object_ref" ).$results( { type="string", control="objectPicker" } );
				variables.mockTypesService.$( "getControl" ).$args( "object_ref" ).$results( "objectPicker" );
				variables.mockTypesService.$( "getTypedColumn" ).$args( "object_ref" ).$results( "shorttext_value" );

				var multiple = injector.buildPropertyDefinition(
					  field      = { id=20, kind="static", data_type="object_ref", key="related_record", label="Related record", related_object="cobj_e2e_store_oct7", related_multiple=true }
					, objectName = "elf_test_object"
				);
				var single = injector.buildPropertyDefinition(
					  field      = { id=21, kind="static", data_type="object_ref", key="related_record", label="Related record", related_object="cobj_e2e_store_oct7", related_multiple=false }
					, objectName = "elf_test_object"
				);

				expect( multiple.renderer ).toBe( "customFieldObjectRef" );
				expect( multiple.multiple ).toBeTrue();
				expect( multiple.relatedto ).toBe( "cobj_e2e_store_oct7" );
				expect( multiple.formula ).toInclude( "field_value" );
				expect( multiple.formula ).notToInclude( "shorttext_value" );
				expect( single.renderer ).toBe( "manyToOne" );
				expect( single.formula ).toInclude( "shorttext_value" );
			} );
		} );
	}

	private void function _useRealTypesService( required any injector, required string dataType, struct typeMeta={} ) {
		var realTypes = new preside.system.services.customFields.CustomFieldTypesService( configuredTypes={} );
		var meta      = {
			  type        = arguments.typeMeta.type        ?: "boolean"
			, control     = arguments.typeMeta.control     ?: "yesNoSwitch"
			, typedColumn = arguments.typeMeta.typedColumn ?: "boolean_value"
			, renderer    = arguments.typeMeta.renderer    ?: "boolean"
		};

		variables.mockTypesService.$( "getType" ).$args( arguments.dataType ).$results( meta );
		variables.mockTypesService.$( "getControl" ).$args( arguments.dataType ).$results( meta.control );
		variables.mockTypesService.$( "getTypedColumn" ).$args( arguments.dataType ).$results( meta.typedColumn );
		variables.mockTypesService.$( "getRenderer" ).$args( arguments.dataType ).$results( meta.renderer );
		variables.mockTypesService.$( method="getDisplayConfig", callback=function( dataType, typeConfig ){
			return realTypes.getDisplayConfig( argumentCollection=arguments );
		} );
		variables.mockTypesService.$( method="isDefaultDisplayConfig", callback=function( dataType, config ){
			return realTypes.isDefaultDisplayConfig( argumentCollection=arguments );
		} );
		variables.mockTypesService.$( method="getDisplayRenderer", callback=function( dataType ){
			return realTypes.getDisplayRenderer( argumentCollection=arguments );
		} );
	}

	private any function _getInjector() {
		var injector = CreateMock( object=new preside.system.services.customFields.CustomFieldsPropertyInjector() );
		var helpers  = createStub();

		variables.mockPoService              = createStub();
		variables.mockCustomFieldsService    = createStub();
		variables.mockValueTables            = createStub();
		variables.mockTypesService           = createStub();
		variables.mockAdminDataViewsService  = createStub();
		variables.mockExpressionService      = createStub();

		helpers.$( method="isTrue", callback=function( val ){
			return IsBoolean( arguments.val ?: "" ) && arguments.val;
		} );

		variables.mockValueTables.$( "getValueObjectName" ).$args( "elf_test_object" ).$results( "_cfv_elf_test_object" );
		variables.mockPoService.$( "getObjectAttribute" ).$args( "_cfv_elf_test_object", "tableName" ).$results( "_cfv_pobj_elf_test_object" );
		variables.mockPoService.$( "getIdField" ).$args( "elf_test_object" ).$results( "id" );
		variables.mockPoService.$( "getIdField", "id" );
		variables.mockPoService.$( "getObjectPropertyAttribute" ).$args(
			  objectName    = "elf_test_object"
			, propertyName  = "gallery"
			, attributeName = "relatedTo"
			, defaultValue  = ""
		).$results( "asset" );
		variables.mockPoService.$( "getObjectPropertyAttribute" ).$args(
			  objectName    = "elf_test_object"
			, propertyName  = "orders"
			, attributeName = "relatedTo"
			, defaultValue  = ""
		).$results( "order" );
		variables.mockPoService.$( "getIdField" ).$args( "asset" ).$results( "id" );
		variables.mockPoService.$( "getIdField" ).$args( "order" ).$results( "id" );

		variables.mockTypesService.$( "getTypedColumn" ).$args( "text" ).$results( "shorttext_value" );
		variables.mockTypesService.$( "getType" ).$args( "text" ).$results( { type="string", control="textinput" } );
		variables.mockTypesService.$( "getControl" ).$args( "text" ).$results( "textinput" );
		variables.mockTypesService.$( "getRenderer", "plaintext" );
		variables.mockTypesService.$( "getDisplayConfig", {} );
		variables.mockTypesService.$( "getKindDisplayConfig", {} );
		variables.mockTypesService.$( "isDefaultDisplayConfig", true );
		variables.mockTypesService.$( "getDisplayRenderer", "" );

		variables.mockCustomFieldsService.$( "getFieldListingLabel", "Nickname" );
		variables.mockCustomFieldsService.$( "resolveRelatedDataPath", { valid=false, formula="", type="string", renderer="", relatedTo="", relationship="none" } );

		variables.mockCustomFieldsService.$( "isRealManyToOneRelationshipKey", false );
		variables.mockRelationshipGuidance = createStub();
		variables.mockRelationshipGuidance.$( "setOneToManyJoinAlias", true );

		injector.$property( propertyName="presideObjectService"            , mock=variables.mockPoService );
		injector.$property( propertyName="customFieldsService"             , mock=variables.mockCustomFieldsService );
		injector.$property( propertyName="customFieldsValueTableService"   , mock=variables.mockValueTables );
		injector.$property( propertyName="customFieldTypesService"         , mock=variables.mockTypesService );
		injector.$property( propertyName="adminDataViewsService"           , mock=variables.mockAdminDataViewsService );
		injector.$property( propertyName="relationshipGuidance"            , mock=variables.mockRelationshipGuidance );
		injector.$property( propertyName="rulesEngineExpressionService"    , mock=variables.mockExpressionService );
		injector.$property( propertyName="rulesEngineFilterService"        , mock=createStub() );
		injector.$property( propertyName="$helpers"                        , mock=helpers );
		injector.$( "$isFeatureEnabled", true );

		return injector;
	}

}
