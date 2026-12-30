component output="false" extends="tests.resources.HelperObjects.PresideTestCase" {

	function setup(){
		mockPresideObjectService = getMockbox().createEmptyMock( "preside.system.services.presideObjects.PresideObjectService" );
		mockLogger               = _getTestLogger();
		mockResourceBundleSvc    = getMockbox().createEmptyMock( "preside.system.services.i18n.ResourceBundleService" );
		mockAssetManagerSvc      = getMockbox().createEmptyMock( "preside.system.services.assetManager/AssetManagerService" );
		mockInterceptorSvc       = getMockbox().createStub();

		mockPresideObjectService.$( "getResourceBundleUriRoot", "preside-objects.test:" );
		mockResourceBundleSvc.$( "getResource", "somevalue" );
		mockInterceptorSvc.$( "processState" );

		generator = new preside.system.services.validation.PresideFieldRuleGenerator(
			  presideObjectService  = mockPresideObjectService
			, logger                = mockLogger
			, resourceBundleService = mockResourceBundleSvc
			, assetManagerService   = mockAssetManagerSvc
			, interceptorService    = mockInterceptorSvc
		);
	}

// TESTS
	function test01_getRulesForField_shouldReturnARequiredRule_whenFieldIsRequired(){
		var expected = [{ fieldName="aField", validator="required", message="preside-objects.test:validation.aField.required.message" }];
		var rules    = generator.getRulesForField( objectName="test", fieldName="aField", fieldAttributes={
			  required = true
		} );

		super.assertEquals( expected, rules );
	}

	function test02_getRulesForField_shouldNotReturnRequiredRule_whenFieldIsNotRequired(){
		var expected = [];
		var rules    = generator.getRulesForField( objectName="test", fieldName="aField", fieldAttributes={
			required = false
		} );

		super.assertEquals( expected, rules );
	}

	function test03_getRulesForField_shouldReturnMinLengthValidator_whenFieldHasMinLengthAttributeAndNoMaxLengthAttribute(){
		var expected  = [{ fieldName="test_field", validator="minLength", params={ length=30 }, message="preside-objects.test:validation.test_field.minLength.message" } ];
		var rules     = generator.getRulesForField( objectName="test", fieldName="test_field", fieldAttributes={
			minLength = "30"
		} );

		super.assertEquals( expected, rules );
	}

	function test04_getRulesForField_shouldReturnMaxLengthValidator_whenFieldHasMaxLengthAttributeAndNoMinLengthAttribute(){
		var expected  = [{ fieldName="another_test", validator="maxLength", params={ length=30 }, message="preside-objects.test:validation.another_test.maxLength.message" } ];
		var rules     = generator.getRulesForField( objectName="test", fieldName="another_test", fieldAttributes={
			maxLength = "30"
		} );

		super.assertEquals( expected, rules );
	}

	function test05_getRulesForField_shouldReturnRangeLengthValidator_whenFieldHasBothMaxAndMinLengthAttributes(){
		var expected  = [{ fieldName="another_test", validator="rangeLength", params={ minLength=5, maxLength=24 }, message="preside-objects.test:validation.another_test.rangeLength.message" } ];
		var rules     = generator.getRulesForField( objectName="test", fieldName="another_test", fieldAttributes={
			  minLength = "5"
			, maxLength = "24"
		} );

		super.assertEquals( expected, rules );
	}

	function test06_getRulesForField_shouldReturnMinValueValidator_whenFieldHasMinValueAttributeAndNoMaxValueAttribute(){
		var expected  = [{ fieldName="test_field", validator="min", params={ min=30 }, message="preside-objects.test:validation.test_field.min.message" } ];
		var rules     = generator.getRulesForField( objectName="test", fieldName="test_field", fieldAttributes={
			minValue = "30"
		} );

		super.assertEquals( expected, rules );
	}

	function test07_getRulesForField_shouldReturnMaxValueValidator_whenFieldHasMaxValueAttributeAndNoMinValueAttribute(){
		var expected  = [{ fieldName="another_test", validator="max", params={ max=30 }, message="preside-objects.test:validation.another_test.max.message" } ];
		var rules     = generator.getRulesForField( objectName="test", fieldName="another_test", fieldAttributes={
			maxValue = "30"
		} );

		super.assertEquals( expected, rules );
	}

	function test08_getRulesForField_shouldReturnRangeValidator_whenFieldHasBothMaxAndMinValueAttributes(){
		var expected  = [{ fieldName="another_test", validator="range", params={ min=5, max=24 }, message="preside-objects.test:validation.another_test.range.message" } ];
		var rules     = generator.getRulesForField( objectName="test", fieldName="another_test", fieldAttributes={
			  minValue = "5"
			, maxValue = "24"
		} );

		super.assertEquals( expected, rules );
	}

	function test09_getRulesForField_shouldReturnUniqueIndexValidators_whenFieldHasUniqueIndexesAttribute(){
		var expected  = [
			{ fieldName="somefield", validator="presideObjectUniqueIndex", params={ objectName="test", fields="field1,field2,someField" }, message="preside-objects.test:validation.somefield.presideObjectUniqueIndex.message" },
			{ fieldName="somefield", validator="presideObjectUniqueIndex", params={ objectName="test", fields="someField" }, message="preside-objects.test:validation.somefield.presideObjectUniqueIndex.message" },
		];
		var rules     = "";

		mockPresideObjectService.$( "getObjectProperties", {
			  field1    = { name="field1", uniqueIndexes="index1|2" }
			, field2    = { name="field2", uniqueIndexes="index1|2,index3|2" }
			, someField = { name="someField", uniqueIndexes="index1|3,index2,index3|1" }
		} );

		rules = generator.getRulesForField( objectName="test", fieldName="somefield", fieldAttributes={
			uniqueIndexes = "index1|3,index2,index3|1"
		} );

		super.assertEquals( expected, rules );
	}

	function test10_getRulesForField_shouldReturnNumberValidator_whenFieldIsNumericType_andFormatAttributeNotEqualToInteger(){
		var expected  = [{ fieldName="numeric_field", validator="number", message="preside-objects.test:validation.numeric_field.number.message" }];
		var rules     = generator.getRulesForField( objectName="test", fieldName="numeric_field", fieldAttributes={
			type = "numeric"
		} );

		super.assertEquals( expected, rules );
	}

	function test11_getRulesForField_shouldReturnDigitsValidator_whenFieldIsNumericType_andFormatEqualToInteger(){
		var expected  = [{ fieldName="numeric_field", validator="digits", message="preside-objects.test:validation.numeric_field.digits.message" }];
		var rules     = generator.getRulesForField( objectName="test", fieldName="numeric_field", fieldAttributes={
			  type   = "numeric"
			, format = "integer"
		} );

		super.assertEquals( expected, rules );
	}

	function test12_getRulesForField_shouldReturnDateValidator_whenFieldIsDateType(){
		var expected  = [{ fieldName="some_datefield", validator="date", message="preside-objects.test:validation.some_datefield.date.message" }];
		var rules     = generator.getRulesForField( objectName="test", fieldName="some_datefield", fieldAttributes={
			type = "date", dbtype="date"
		} );

		super.assertEquals( expected, rules );
	}

	function test13_getRulesForField_shouldReturnValidatorMatchingFormatValue_whenFieldIsStringTypeAndFormatIsNonEmpty(){
		var expected  = [{ fieldName="a_field", validator="whatever", message="preside-objects.test:validation.a_field.whatever.message" }];
		var rules     = generator.getRulesForField( objectName="test", fieldName="a_field", fieldAttributes={
			  type   = "string"
			, format = "whatever"
		} );

		super.assertEquals( expected, rules );
	}

	function test14_getRulesForField_shouldReturnRegexValidator_whenFieldIsStringAndFormatHasRegexPrefix(){
		var expected  = [{ fieldName="a_field", validator="match", params={ regex="^M[0-9]{8}$" }, message="preside-objects.test:validation.a_field.match.message" }];
		var rules     = generator.getRulesForField( objectName="test", fieldName="a_field", fieldAttributes={
			  type   = "string"
			, format = "regex:^M[0-9]{8}$"
		} );

		super.assertEquals( expected, rules );
	}

	function test15_getRulesForField_shouldnOTReturnMaxLengthValidator_whenFieldHasMaxLengthAttributEqualToZero(){
		var expected  = [];
		var rules     = generator.getRulesForField( objectName="test", fieldName="another_test", fieldAttributes={
			maxLength = "0"
		} );

		super.assertEquals( expected, rules );
	}

	function test16_getRulesForField_shouldNotReturnARequiredRule_whenFieldIsRequiredButHasAGeneratorNotEqualToNone(){
		var expected = [];
		var rules     = generator.getRulesForField( objectName="test", fieldName="aField", fieldAttributes={
			required = true, generator="UUID"
		} );

		super.assertEquals( expected, rules );
	}

	function test17_getRulesForField_shouldNotReturnRequiredRules_ForCoreDateFields(){
		var expected = [];
		var rules     = generator.getRulesForField( objectName="test", fieldName="datecreated", fieldAttributes={
			required = true
		} );

		super.assertEquals( expected, rules );

		rules = generator.getRulesForField( objectName="test", fieldName="datemodified", fieldAttributes={
			required = true
		} );
		super.assertEquals( expected, rules );
	}


	function test18_getRulesForField_shouldNotReturnMessage_whenConventionBasedResourceBundleKeyDoesNotExist(){
		var expected  = [{ fieldName="a_field", validator="match", params={ regex="^M[0-9]{8}$" } }];
		var rules     = "";

		mockResourceBundleSvc.$( "getResource", "" );

		rules = generator.getRulesForField( objectName="test", fieldName="a_field", fieldAttributes={
			  type   = "string"
			, format = "regex:^M[0-9]{8}$"
		} );

		super.assertEquals( expected, rules );
	}

	function test19_getRulesForField_shouldReturnIntegerAndDbTypeRangeValidators_whenFieldIsNumericWithIntDbType(){
		var expected  = [
			  { fieldName="numeric_field", validator="integer", message="preside-objects.test:validation.numeric_field.integer.message" }
			, { fieldName="numeric_field", validator="range", params={ min=-2147483648, max=2147483647 }, message="preside-objects.test:validation.numeric_field.range.message" }
		];
		var rules     = generator.getRulesForField( objectName="test", fieldName="numeric_field", fieldAttributes={
			  type   = "numeric"
			, dbtype = "int"
		} );

		super.assertEquals( expected, rules );
	}

	function test20_getRulesForField_shouldReturnDigitsAndDbTypeRangeValidators_whenFieldIsNumericWithIntDbType_andFormatEqualToInteger(){
		var expected  = [
			  { fieldName="numeric_field", validator="digits", message="preside-objects.test:validation.numeric_field.digits.message" }
			, { fieldName="numeric_field", validator="range", params={ min=-2147483648, max=2147483647 }, message="preside-objects.test:validation.numeric_field.range.message" }
		];
		var rules     = generator.getRulesForField( objectName="test", fieldName="numeric_field", fieldAttributes={
			  type   = "numeric"
			, dbtype = "int"
			, format = "integer"
		} );

		super.assertEquals( expected, rules );
	}

	function test21_getRulesForField_shouldNotAddDbTypeRange_whenIntDbTypeFieldHasBothMinValueAndMaxValue(){
		var expected  = [
			  { fieldName="numeric_field", validator="integer", message="preside-objects.test:validation.numeric_field.integer.message" }
			, { fieldName="numeric_field", validator="range", params={ min=1, max=100 }, message="preside-objects.test:validation.numeric_field.range.message" }
		];
		var rules     = generator.getRulesForField( objectName="test", fieldName="numeric_field", fieldAttributes={
			  type     = "numeric"
			, dbtype   = "int"
			, minValue = "1"
			, maxValue = "100"
		} );

		super.assertEquals( expected, rules );
	}

	function test22_getRulesForField_shouldKeepMinValueAndAddDbTypeRange_whenIntDbTypeFieldHasOnlyMinValue(){
		var expected  = [
			  { fieldName="numeric_field", validator="integer", message="preside-objects.test:validation.numeric_field.integer.message" }
			, { fieldName="numeric_field", validator="min", params={ min=0 }, message="preside-objects.test:validation.numeric_field.min.message" }
			, { fieldName="numeric_field", validator="range", params={ min=-2147483648, max=2147483647 }, message="preside-objects.test:validation.numeric_field.range.message" }
		];
		var rules     = generator.getRulesForField( objectName="test", fieldName="numeric_field", fieldAttributes={
			  type     = "numeric"
			, dbtype   = "int"
			, minValue = "0"
		} );

		super.assertEquals( expected, rules );
	}

	function test23_getRulesForField_shouldReturnOnlyNumberValidator_whenNumericFieldHasNonIntegerDbType(){
		var expected  = [{ fieldName="numeric_field", validator="number", message="preside-objects.test:validation.numeric_field.number.message" }];

		for( var dbtype in [ "decimal", "float", "double", "" ] ) {
			var rules = generator.getRulesForField( objectName="test", fieldName="numeric_field", fieldAttributes={
				  type   = "numeric"
				, dbtype = dbtype
			} );

			super.assertEquals( expected, rules, "Unexpected rules for dbtype [#dbtype#]" );
		}
	}

	function test24_getRulesForField_shouldUseTheDbTypeSpecificRange_forEachIntegerDbType(){
		var limits = {
			  "tinyint"            = { min=-128                , max=127                  }
			, "tinyint unsigned"   = { min=0                   , max=255                  }
			, "smallint"           = { min=-32768              , max=32767                }
			, "smallint unsigned"  = { min=0                   , max=65535                }
			, "mediumint"          = { min=-8388608            , max=8388607              }
			, "mediumint unsigned" = { min=0                   , max=16777215             }
			, "INT"                = { min=-2147483648         , max=2147483647           }
			, "integer"            = { min=-2147483648         , max=2147483647           }
			, "int  unsigned"      = { min=0                   , max=4294967295           }
			, "bigint"             = { min=-9223372036854775808, max=9223372036854775807  }
			, "bigint unsigned"    = { min=0                   , max=18446744073709551615 }
		};

		for( var dbtype in limits ) {
			var rules = generator.getRulesForField( objectName="test", fieldName="numeric_field", fieldAttributes={
				  type   = "numeric"
				, dbtype = dbtype
			} );

			super.assertEquals( 2, ArrayLen( rules ), "Unexpected rule count for dbtype [#dbtype#]" );
			super.assertEquals( "integer", rules[ 1 ].validator, "Unexpected type validator for dbtype [#dbtype#]" );
			super.assertEquals( "range", rules[ 2 ].validator, "Unexpected range validator for dbtype [#dbtype#]" );
			super.assertEquals( limits[ dbtype ].min, rules[ 2 ].params.min, "Unexpected min for dbtype [#dbtype#]" );
			super.assertEquals( limits[ dbtype ].max, rules[ 2 ].params.max, "Unexpected max for dbtype [#dbtype#]" );
		}
	}

	function test25_getRulesForField_shouldNotAddIntegerOrRangeValidators_whenNonNumericFieldHasIntDbType(){
		var rules = generator.getRulesForField( objectName="test", fieldName="some_field", fieldAttributes={
			  type   = "string"
			, dbtype = "int"
		} );

		super.assertEquals( [], rules );
	}

	function test26_getRulesForField_shouldNotReturnARequiredRule_whenRequiredFieldHasAnAlwaysGenerator(){
		var expected = [];
		var rules    = generator.getRulesForField( objectName="test", fieldName="aField", fieldAttributes={
			  required  = true
			, generator = "slug"
			, generate  = "always"
		} );

		super.assertEquals( expected, rules );
	}

	function test27_getRulesForField_shouldNotReturnARequiredRule_whenRequiredInsertGeneratorFieldIsNotAnUpdate(){
		var expected = [];
		var rules    = generator.getRulesForField( objectName="test", fieldName="aField", fieldAttributes={
			  required  = true
			, generator = "method:legalNameSameAsLabel"
			, generate  = "insert"
		} );

		super.assertEquals( expected, rules );
	}

	function test28_getRulesForField_shouldReturnARequiredRule_whenRequiredInsertGeneratorFieldIsAnUpdate(){
		var expected = [{ fieldName="aField", validator="required", message="preside-objects.test:validation.aField.required.message" }];
		var rules    = generator.getRulesForField(
			  objectName      = "test"
			, fieldName       = "aField"
			, fieldAttributes = { required=true, generator="method:legalNameSameAsLabel", generate="insert" }
			, isUpdate        = true
		);

		super.assertEquals( expected, rules );
	}

	function test29_getRulesForField_shouldNotReturnARequiredRule_whenAlwaysGeneratorFieldIsAnUpdate(){
		var expected = [];
		var rules    = generator.getRulesForField(
			  objectName      = "test"
			, fieldName       = "aField"
			, fieldAttributes = { required=true, generator="slug", generate="always" }
			, isUpdate        = true
		);

		super.assertEquals( expected, rules );
	}

	function test30_getRulesForField_shouldReturnARequiredRule_whenRequiredFieldHasAGeneratorThatNeverRuns(){
		var expected = [{ fieldName="aField", validator="required", message="preside-objects.test:validation.aField.required.message" }];
		var rules    = generator.getRulesForField( objectName="test", fieldName="aField", fieldAttributes={
			  required  = true
			, generator = "method:unused"
			, generate  = "never"
		} );

		super.assertEquals( expected, rules );
	}

	function test31_generateRulesFromPresideForm_shouldSkipRequiredForInsertGeneratorOnAddForm(){
		var formObject = {
			tabs = [{
				fieldsets = [{
					fields = [{
						  name         = "legal_name"
						, label        = "Legal name"
						, binding      = "crm_organisation.legal_name"
						, sourceObject = "crm_organisation"
						, required     = true
						, generator    = "method:legalNameSameAsLabel"
						, generate     = "insert"
					}]
				}]
			}]
		};
		var rules = generator.generateRulesFromPresideForm( formObject, "preside-objects.crm_organisation.admin.add" );

		super.assertEquals( [], rules );
	}

	function test32_generateRulesFromPresideForm_shouldRequireInsertGeneratorOnEditForm(){
		var formObject = {
			tabs = [{
				fieldsets = [{
					fields = [{
						  name         = "legal_name"
						, label        = "Legal name"
						, binding      = "crm_organisation.legal_name"
						, sourceObject = "crm_organisation"
						, required     = true
						, generator    = "method:legalNameSameAsLabel"
						, generate     = "insert"
					}]
				}]
			}]
		};
		var rules = generator.generateRulesFromPresideForm( formObject, "preside-objects.crm_organisation.admin.edit" );

		super.assertEquals( "required", rules[ 1 ].validator ?: "" );
		super.assertEquals( "legal_name", rules[ 1 ].fieldName ?: "" );
	}

	function test33_isUpdateForm_shouldDetectEditAndQuickEditFormNames(){
		super.assertTrue( generator.isUpdateForm( "preside-objects.crm_organisation.admin.edit" ) );
		super.assertTrue( generator.isUpdateForm( "preside-objects.crm_organisation.admin.edit.no.finance.contacts" ) );
		super.assertTrue( generator.isUpdateForm( "preside-objects.crm_organisation.admin.quickedit" ) );
		super.assertFalse( generator.isUpdateForm( "preside-objects.crm_organisation.admin.add" ) );
		super.assertFalse( generator.isInsertForm( "preside-objects.crm_organisation.admin.edit" ) );
		super.assertTrue( generator.isInsertForm( "preside-objects.crm_organisation.admin.add" ) );
		super.assertTrue( generator.isInsertForm( "preside-objects.crm_organisation.admin.quickadd" ) );
		super.assertTrue( generator.isInsertForm( "preside-objects.crm_organisation.admin.clone" ) );
	}
}