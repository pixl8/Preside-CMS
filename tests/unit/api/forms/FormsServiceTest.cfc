component extends="tests.resources.HelperObjects.PresideBddTestCase" {

	function run(){
		describe( "init()", function(){

			it( "should throw informative error when form field binding is malforrmed", function(){
				var errorThrown = false;

				try {
					_getFormsService( "/tests/resources/formsService/malformedBinding" );
				} catch ( "FormsService.MalformedBinding" e ) {
					expect( e.message ).toBe( "The binding [malformed] was malformed. Bindings should take the form, [presideObjectName.fieldName]" );
					errorThrown = true;
				}

				expect( errorThrown ).toBeTrue();
			} );

			it( "should do nothing when object referred to in binding does not exist", function(){
				var formsService = _getFormsService( "/tests/resources/formsService/bindingWithMissingObject" );
				var theForm      = formsService.getForm( "missing" );

				expect( theForm.tabs[1].fieldsets[1].fields[2].name ?: "" ).toBe( "id" );
			} );

			it( "should do nothing when field referred to in binding does not exist", function(){
				var formsService = _getFormsService( "/tests/resources/formsService/bindingWithMissingField" );
				var theForm      = formsService.getForm( "missing.field" );

				expect( theForm.tabs[1].fieldsets[1].fields[2].name ?: "" ).toBe( "missingField" );
			} );

		} );

		describe( "formExists()", function(){

			it( "should return true when passed form ID that maps to the file name of a form in the configured directories", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1" );

				expect( formsSvc.formExists( "test.form" ) ).toBeTrue();
			} );

			it( "should return false when passed a form ID that does not map to any forms in the configured directories", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1" );

				expect( formsSvc.formExists( "test.form.that.does.not.exist" ) ).toBeFalse();
			} );

			it( "should return true when the form exists in one of many folders", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1,/tests/resources/formsService/forms2,/tests/resources/formsService/forms3,/tests/resources/formsService/forms4" );

				expect( formsSvc.formExists( "test.form.unique.to.set3" ) ).toBeTrue();
			} );

			it( "should return true when form exists in many of many folders", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1,/tests/resources/formsService/forms2,/tests/resources/formsService/forms3,/tests/resources/formsService/forms4" );

				expect( formsSvc.formExists( "test.form" ) ).toBeTrue();
			} );

			it( "should return false when form does not exst in any of many folders", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1,/tests/resources/formsService/forms2,/tests/resources/formsService/forms3,/tests/resources/formsService/forms4" );

				expect( formsSvc.formExists( "test.form.that.does.not.exist" ) ).toBeFalse();
			} );

		} );

		describe( "getForm()", function(){

			it( "should return structure of form definition as defined in XML", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1" );
				var result   = formsSvc.getForm( "test.form" );
				var expected = {
					tabs = [{
						title="{forms:tab1.title}",
						description="{forms:tab1.description}",
						id="",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[{
								name="somefield1", control="testcontrol", required="true", maxLength="50", label="{forms:some.field.label}", hint="{forms.some.field.hint}", rules=[]
							},{
								name="somefield2", control="spinner", step="2", minValue="0", maxValue="10", required="false", label="{forms:some.field2.label}", hint="{forms.some.field2.hint}", rules=[]
							}]
						}]

					},{
						title="{forms:tab2.title}",
						description="{forms:tab2.description}",
						id="",
						fieldsets=[{
							title="{test:test.fieldset.title}",
							description="",
							id="",
							fields=[{
								name="somefield3", control="spinner", step="3", minValue="0", maxValue="10", required="false", label="{forms:some.field3.label}", hint="{forms.some.field3.hint}", rules=[]
							}]
						},{
							title="{test:test.fieldset2.title}",
							description="{test:test.fieldset2.description}",
							id="",
							fields=[{
								name="somefield4", control="spinner", step="5", minValue="0", maxValue="100", required="false", default="10", rules=[
									  { validator="required", serverCondition="${somefield3} gt 10", clientCondition="${somefield3}.val() > 10", params={} }
									, { validator="sameAs", params={field="somefield1"} }
								]
							}]
						}]
					}]
				};

				expect( result ).toBe( expected );
			} );

			it( "should return default form for preside object when form does not exist and first part of form name is a valid preside object", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1" );
				var result   = formsSvc.getForm( "preside-objects.security_group.add.form" );
				var expected = {
					tabs = [{
						id="default",
						title="preside-objects.security_group:tab.default.title",
						description="preside-objects.security_group:tab.default.description",
						iconClass="preside-objects.security_group:tab.default.iconClass",
						autoGeneratedAttributes=["title","description","iconClass"],
						fieldsets=[{
							id="default",
							title="preside-objects.security_group:fieldset.default.title",
							description="preside-objects.security_group:fieldset.default.description",
							autoGeneratedAttributes=["title","description"],
							fields=[{
								name="label", control="textinput", type="string", dbtype="varchar", maxLength="250", uniqueindexes="role_name", relationship="none", relatedTo="none", generator="none", generate="never", required="true", sourceObject="security_group", label="preside-objects.security_group:field.label.title", help="preside-objects.security_group:field.label.help", placeholder="preside-objects.security_group:field.label.placeholder", sortorder=10
							},{
								name="description", control="default", type="string", dbtype="varchar", maxLength="200", required="false", relationship="none", relatedTo="none", generator="none", generate="never", sourceObject="security_group", label="preside-objects.security_group:field.description.title", help="preside-objects.security_group:field.description.help", placeholder="preside-objects.security_group:field.description.placeholder", sortorder=20
							},{
								name="users", adminrenderer="objectRelatedRecordsList", control="default", dbtype="none", generate="never", generator="none", help="preside-objects.security_group:field.users.help", label="preside-objects.security_group:field.users.title", maxlength="0", placeholder="preside-objects.security_group:field.users.placeholder", relatedto="security_user", relatedvia="security_group__join__security_user", relatedviasourcefk="security_group", relatedviatargetfk="security_user", relationship="many-to-many", relationshipissource=true , required=false , sortorder=30 , sourceobject="security_group", type="string"
							},{
								name="roles", control="rolepicker", multiple="true", type="string", dbtype="varchar", maxLength="1000", relationship="none", relatedTo="none", generator="none", generate="never", required="false", sourceObject="security_group", label="preside-objects.security_group:field.roles.title", help="preside-objects.security_group:field.roles.help", placeholder="preside-objects.security_group:field.roles.placeholder", sortorder=40, renderer="adminGroupRoles"
							}]
						}]
					}]
				};

				expect( result ).toBe( expected );
			} );

			it( "should throw informative error when form does not exist", function(){
				var formsSvc    = _getFormsService( "/tests/resources/formsService/forms1" );
				var errorThrown = false;

				try {
					formsSvc.getForm( "someform.that.does.not.exist" );
				} catch( "FormsService.MissingForm" e ) {
					expect( e.message, "The form, [someform.that.does.not.exist], could not be found" );
					errorThrown = true;
				} catch( any e ) {
					fail( "The wrong kind of error was thrown. Expected [FormsService.MissingForm], but received, [#e.type#]")
				}

				expect( errorThrown ).toBeTrue();
			} );

			it( "should return a merged form definition when the given form name is defined in two or more of the base source folders", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/automerging/folder1,/tests/resources/formsService/automerging/folder2" );
				var result   = formsSvc.getForm( "someForm" );
				var expected = {
					tabs = [{
						title="A new title",
						description="",
						id = "sometab",
						fieldsets=[{
							title="Another new title",
							description="A description",
							id="somefieldset",
							fields=[
								{ name="anotherfield", rules=[], sortorder=5 },
								{ name="somename", control="overridenControl", required="false", rules=[], sortorder=10 }
							]
						},{
							title="",
							description="",
							id="",
							fields=[
								{ name="meh", required=false, rules=[] }
							]
						},{
							title="",
							description="",
							id="",
							fields=[
								{ name="meh2", blah="blah", rules=[] }
							]
						}]

					},{
						title="",
						description="",
						id = "",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[
								{ name="mehsomemore", required="false", rules=[] }
							]
						}]
					},{
						title="",
						description="",
						id = "",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[
								{ name="intab3", required="false", rules=[] }
							]
						}]
					}]
				};

				expect( result ).toBe( expected );
			} );

			it( "should NOT return a merged form when the extra definition is defined in a site template that is not active for the request", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1,/tests/resources/formsService/site-templates/mysite/forms" );
				var result   = formsSvc.getForm( "test.form" );
				var expected = {
					tabs = [{
						title="{forms:tab1.title}",
						description="{forms:tab1.description}",
						id="",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[{
								name="somefield1", control="testcontrol", required="true", maxLength="50", label="{forms:some.field.label}", hint="{forms.some.field.hint}", rules=[]
							},{
								name="somefield2", control="spinner", step="2", minValue="0", maxValue="10", required="false", label="{forms:some.field2.label}", hint="{forms.some.field2.hint}", rules=[]
							}]
						}]

					},{
						title="{forms:tab2.title}",
						description="{forms:tab2.description}",
						id="",
						fieldsets=[{
							title="{test:test.fieldset.title}",
							description="",
							id="",
							fields=[{
								name="somefield3", control="spinner", step="3", minValue="0", maxValue="10", required="false", label="{forms:some.field3.label}", hint="{forms.some.field3.hint}", rules=[]
							}]
						},{
							title="{test:test.fieldset2.title}",
							description="{test:test.fieldset2.description}",
							id="",
							fields=[{
								name="somefield4", control="spinner", step="5", minValue="0", maxValue="100", required="false", default="10", rules=[
									  { validator="required", serverCondition="${somefield3} gt 10", clientCondition="${somefield3}.val() > 10", params={} }
									, { validator="sameAs", params={field="somefield1"} }
								]
							}]
						}]
					}]
				};

				expect( result ).toBe( expected );
			} );

			it( "should return a merged form when extra definition defined in a site template that is active for the request", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1,/tests/resources/formsService/site-templates/mysite/forms", "mysite" );
				var result   = formsSvc.getForm( "test.form" );
				var expected = {
					tabs = [{
						title="{forms:tab1.title}",
						description="{forms:tab1.description}",
						id="",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[{
								name="somefield1", control="testcontrol", required="true", maxLength="50", label="{forms:some.field.label}", hint="{forms.some.field.hint}", rules=[]
							},{
								name="somefield2", control="spinner", step="2", minValue="0", maxValue="10", required="false", label="{forms:some.field2.label}", hint="{forms.some.field2.hint}", rules=[]
							}]
						}]

					},{
						title="{forms:tab2.title}",
						description="{forms:tab2.description}",
						id="",
						fieldsets=[{
							title="{test:test.fieldset.title}",
							description="",
							id="",
							fields=[{
								name="somefield3", control="spinner", step="3", minValue="0", maxValue="10", required="false", label="{forms:some.field3.label}", hint="{forms.some.field3.hint}", rules=[]
							}]
						},{
							title="{test:test.fieldset2.title}",
							description="{test:test.fieldset2.description}",
							id="",
							fields=[{
								name="somefield4", control="spinner", step="5", minValue="0", maxValue="100", required="false", default="10", rules=[
									  { validator="required", serverCondition="${somefield3} gt 10", clientCondition="${somefield3}.val() > 10", params={} }
									, { validator="sameAs", params={field="somefield1"} }
								]
							}]
						}]
					},{
						title="",
						description="",
						id="",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[{ name="test", rules=[] }]
						}]

					}]
				};

				result = formsSvc.getForm( "test.form" );

				expect( result ).toBe( expected );
			} );

			it( "should return the struct _minus_ any fields, tabs or fieldsets that the currently logged in admin user does not have access to when 'stripPermissionedFields' is passed as true", function(){
				var formsSvc        = _getFormsService( "/tests/resources/formsService/forms1" );
				var stripped        = { tabs=[] };
				var permContext     = CreateUUId();
				var permContextKeys = [ CreateUUId() ];
				var formName        = "test.form";
				var realDefinition  = formsSvc.getForm( formName );

				formsSvc.$( "removePermissionedFieldsFromFormDefinition" ).$args(
					  formDefinition        = realDefinition
					, permissionContext     = permContext
					, permissionContextKeys = permContextKeys
				).$results( stripped );

				expect( formsSvc.getForm(
					  formName                = formName
					, stripPermissionedFields = true
					, permissionContext       = permContext
					, permissionContextKeys   = permContextKeys
				) ).toBe( stripped );
			} );

			it( "should return a merged form when requested form has an 'extends' definition for another valid form", function(){
				var formsSvc   = _getFormsService( "/tests/resources/formsService/extending" );
				var definition = formsSvc.getForm( "form2" );

				expect( definition ).toBe( {
					  extends = "form1"
					, tabs    = [{
						  id          = "tab1"
						, title       = ""
						, description = ""
						, fieldsets   = [{
							  id          = "fieldset1"
							, title       = ""
							, description = ""
							, fields      = [
								  { name="field1", rules=[] }
								, { name="testfield", rules=[] }
							  ]
						  },{
							  id          = "fieldset6"
							, title       = ""
							, description = ""
							, fields      = [
								{ name="testfield2", rules=[] }
							  ]
						  }]
					  },{
						  id          = "tab3"
						, title       = ""
						, description = ""
						, fieldsets   = [{
							  id          = "fieldset5"
							, title       = ""
							, description = ""
							, fields      = [
								{ name="anothertestfield", rules=[] }
							  ]
						  }]
					  }]
				} );
			} );

		} );

		describe( "readForm()", function(){

			it( "should throw informative error when form definition file contains malformed XML", function(){
				var errorThrown = false;

				try {
					_getFormsService( "/tests/resources/formsService/forms1,/tests/resources/formsService/forms3,/tests/resources/formsService/badForm" );
				} catch ( "FormsService.BadFormXml" e ) {
					errorThrown = true;
				}

				expect( errorThrown ).toBeTrue();
			} );


			it( "should merge field definitions from preside object fields when form fields specify object bindings, form field definitions taking precidence over imported attributes" , function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1,/tests/resources/formsService/forms2,/tests/resources/formsService/forms3,/tests/resources/formsService/forms4" );
				var result   = formsSvc.getForm( "event.cms.add" );
				var expected = {
					feature = "enabled-feature",
					tabs = [{
						title       = "",
						description = "",
						id="",
						fieldsets   = [{
							title       = "",
							description = "",
							id          = "",
							fields      = [ {
								  name         = "known_as"
								, type         = "string"
								, dbtype       = "varchar"
								, maxLength    = "50"
								, required     = "false"
								, control      = "overridenControl"
								, generator    = "none"
								, generate     = "never"
								, relatedto    = "none"
								, relationship = "none"
								, sourceObject = "security_user"
								, binding      = "security_user.known_as"
								, rules        = []
								, label        = "preside-objects.security_user:field.known_as.title"
								, placeholder  = "preside-objects.security_user:field.known_as.placeholder"
								, help         = "preside-objects.security_user:field.known_as.help"
								, sortorder    = 40
							} ]
						}]

					}]
				};

				expect( result ).toBe( expected );
			} );

		} );

		describe( "getDefaultFormForPresideObject()", function(){

			it( "should return a form with one tab and one fieldset containing all fields from the given preside object", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms4" );
				var result   = formsSvc.getDefaultFormForPresideObject( objectName="security_group" );
				var expected = {
					tabs = [{
						id="default",
						title="preside-objects.security_group:tab.default.title",
						description="preside-objects.security_group:tab.default.description",
						iconClass="preside-objects.security_group:tab.default.iconClass",
						autoGeneratedAttributes=["title","description","iconClass"],
						fieldsets=[{
							id="default",
							title="preside-objects.security_group:fieldset.default.title",
							description="preside-objects.security_group:fieldset.default.description",
							autoGeneratedAttributes=["title","description"],
							fields=[{
								name="label", control="textinput", type="string", dbtype="varchar", maxLength="250", uniqueindexes="role_name", relationship="none", relatedTo="none", generator="none", generate="never", required="true", sourceObject="security_group", label="preside-objects.security_group:field.label.title", help="preside-objects.security_group:field.label.help", placeholder="preside-objects.security_group:field.label.placeholder", sortorder=10
							},{
								name="description", control="default", type="string", dbtype="varchar", maxLength="200", required="false", relationship="none", relatedTo="none", generator="none", generate="never", sourceObject="security_group", label="preside-objects.security_group:field.description.title", help="preside-objects.security_group:field.description.help", placeholder="preside-objects.security_group:field.description.placeholder", sortorder=20
							},{
								name="users", adminrenderer="objectRelatedRecordsList", control="default", dbtype="none", generate="never", generator="none", help="preside-objects.security_group:field.users.help", label="preside-objects.security_group:field.users.title", maxlength="0", placeholder="preside-objects.security_group:field.users.placeholder", relatedto="security_user", relatedvia="security_group__join__security_user", relatedviasourcefk="security_group", relatedviatargetfk="security_user", relationship="many-to-many", relationshipissource=true , required=false , sortorder=30 , sourceobject="security_group", type="string"
							},{
								name="roles", control="rolepicker", multiple="true", type="string", dbtype="varchar", maxLength="1000", relationship="none", relatedTo="none", generator="none", generate="never", required="false", sourceObject="security_group", label="preside-objects.security_group:field.roles.title", help="preside-objects.security_group:field.roles.help", placeholder="preside-objects.security_group:field.roles.placeholder", sortorder=40, renderer="adminGroupRoles"
							}]
						}]
					}]
				};

				expect( result ).toBe( expected );
			} );

		} );

		describe( "listForms()", function(){

			it( "should return an empty array when no forms registered", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/idonotexist" );
				var result   = formsSvc.listForms();

				expect( result ).toBe( [] );
			} );

			it( "should return array of registered form names", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms4" );
				var expected = [ "event.cms.add", "event.cms.edit" ];
				var result   = formsSvc.listForms();

				expect( result ).toBe( expected );
			} );

		} );

		describe( "listFields()", function(){

			it( "should return an array of field names in the given form", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1" );
				var result   = formsSvc.listFields( "test.form" );
				var expected = [ "somefield1", "somefield2", "somefield3", "somefield4" ];

				expect( result ).toBe( expected );
			} );

		} );

		describe( "listAutoTrimFields()", function(){

			it( "should return a struct of autoTrim-enabled/disabled field names in the given form", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1" );
				var result   = formsSvc.listAutoTrimFields( "test.form.autotrim" );
				var expected = { enabled=[ "somefield4" ], disabled=[ "somefield1", "somefield3" ] };

				expect( result ).toBe( expected );
			} );

		} );

		describe( "getFormField()", function(){

			it( "should return specified field from form", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/forms1" );
				var result   = formsSvc.getFormField( formName="test.form", fieldName="somefield3" );
				var expected = { name="somefield3", control="spinner", step="3", minValue="0", maxValue="10", required="false", label="{forms:some.field3.label}", hint="{forms.some.field3.hint}", rules=[] };

				expect( result ).toBe( expected );
			} );

			it( "should throw informative error when field does not exist", function(){
				var formsSvc    = _getFormsService( "/tests/resources/formsService/forms1" );
				var errorThrown = false;

				try {
					formsSvc.getFormField( formName="test.form", fieldName="Does not exist" );
				} catch( "FormsService.MissingField" e ) {
					expect( e.message ).toBe( "The form field, [Does not exist], could not be found in the form, [test.form]" );
					errorThrown = true;
				} catch( any e ) {
					fail( "The wrong kind of error was thrown. Expected [FormsService.MissingField], but received, [#e.type#]" )
				}

				expect( errorThrown ).toBe( true );
			} );

		} );

		describe( "getMergedFormName()", function(){

			it( "should return a single form name combining two form names", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/merging" );
				var result   = formsSvc.getMergedFormName( "form1", "form2" );
				var expected = "form1.merged.with.form2";

				expect( result ).toBe( expected );
			} );

			it( "should return a single form name combining three form names", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/merging" );
				var result   = formsSvc.getMergedFormName( "form1", [ "form2", "form3" ] );
				var expected = "form1.merged.with.form2.merged.with.form3";

				expect( result ).toBe( expected );
			} );

		} );

		describe( "mergeForms()", function(){

			it( "should return a single form definition composed of two form definitions", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/merging" );
				var result   = formsSvc.mergeForms( "form1", "form2" );
				var expected = {
					tabs = [{
						title="A new title",
						description="",
						id = "sometab",
						fieldsets=[{
							title="Another new title",
							description="A description",
							id="somefieldset",
							fields=[
								{ name="anotherfield", rules=[], sortorder=5 },
								{ name="somename", control="overridenControl", required="false", rules=[], sortorder=10 }
							]
						},{
							title="",
							description="",
							id="",
							fields=[
								{ name="meh", required=false, rules=[] }
							]
						},{
							title="",
							description="",
							id="",
							fields=[
								{ name="meh2", blah="blah", rules=[] }
							]
						}]

					},{
						title="",
						description="",
						id = "",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[
								{ name="mehsomemore", required="false", rules=[] }
							]
						}]
					},{
						title="",
						description="",
						id = "",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[
								{ name="intab3", required="false", rules=[] }
							]
						}]
					}]
				};

				expect( result ).toBe( expected );
			} );

			it( "should return a single form definition composed of three form definitions", function(){
				var formsSvc = _getFormsService( "/tests/resources/formsService/merging" );
				var result   = formsSvc.mergeForms( "form1", [ "form2", "form3" ] );
				var expected = {
					tabs = [{
						title="A new title",
						description="",
						id = "sometab",
						fieldsets=[{
							title="Another new title",
							description="A description",
							id="somefieldset",
							fields=[
								{ name="anotherfield", rules=[], sortorder=5 },
								{ name="somename", control="overridenControl", required="false", rules=[], sortorder=10 },
								{ name="fieldfromform3", rules=[], sortorder=30 }
							]
						},{
							title="",
							description="",
							id="",
							fields=[
								{ name="meh", required=false, rules=[] }
							]
						},{
							title="",
							description="",
							id="",
							fields=[
								{ name="meh2", blah="blah", rules=[] }
							]
						}]

					},{
						title="",
						description="",
						id = "",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[
								{ name="mehsomemore", required="false", rules=[] }
							]
						}]
					},{
						title="",
						description="",
						id = "",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[
								{ name="intab3", required="false", rules=[] }
							]
						}]
					}]
				};

				expect( result ).toBe( expected );
			} );

		} );

		describe( "createForm()", function(){

			it( "should create an empty form and return the new form name if no arguments passed", function(){
				var service     = _getFormsService( "" );
				var newFormName = service.createForm();
				var theForm     = service.getForm( newFormName );

				expect( theForm ).toBe( { tabs=[] } );
			} );

			it( "should pass an empty form definition to the passed 'generator' argument (a closure) so that calling code can build the form definition", function(){
				var service     = _getFormsService( "" );
				var newFormName = service.createForm( generator=function( definition ){
					definition.addField( name="testfield", fieldset="default", tab="default" );
				} );

				expect( service.getForm( newFormName ) ).toBe( { tabs=[
					{ id="default", fieldsets=[
						{ id="default", fields=[
							{ name="testfield" }
						] }
					] }
				] } );
			} );

			it( "should create a new form definition based on the form matching the passed 'basedOn' argument (if supplied)", function(){
				var service     = _getFormsService( "/tests/resources/formsService/forms1" );
				var newFormName = service.createForm( basedOn="test.form", generator=function( formDefinition ){
					formDefinition.addField( name="myfield", fieldset="default", tab="default", control="mycontrol" );
				} );

				expect( service.getForm( newFormName ) ).toBe( {
					tabs = [{
						title="{forms:tab1.title}",
						description="{forms:tab1.description}",
						id="",
						fieldsets=[{
							title="",
							description="",
							id="",
							fields=[{
								name="somefield1", control="testcontrol", required="true", maxLength="50", label="{forms:some.field.label}", hint="{forms.some.field.hint}", rules=[]
							},{
								name="somefield2", control="spinner", step="2", minValue="0", maxValue="10", required="false", label="{forms:some.field2.label}", hint="{forms.some.field2.hint}", rules=[]
							}]
						}]

					},{
						title="{forms:tab2.title}",
						description="{forms:tab2.description}",
						id="",
						fieldsets=[{
							title="{test:test.fieldset.title}",
							description="",
							id="",
							fields=[{
								name="somefield3", control="spinner", step="3", minValue="0", maxValue="10", required="false", label="{forms:some.field3.label}", hint="{forms.some.field3.hint}", rules=[]
							}]
						},{
							title="{test:test.fieldset2.title}",
							description="{test:test.fieldset2.description}",
							id="",
							fields=[{
								name="somefield4", control="spinner", step="5", minValue="0", maxValue="100", required="false", default="10", rules=[
									  { validator="required", serverCondition="${somefield3} gt 10", clientCondition="${somefield3}.val() > 10", params={} }
									, { validator="sameAs", params={field="somefield1"} }
								]
							}]
						}]
					},{
						id="default",
						fieldsets=[{
							id="default",
							fields=[{
								name="myfield", control="mycontrol"
							}]
						}]
					}]
				} );
			} );

			it( "should use the supplied form name when non-empty", function(){
				var service     = _getFormsService( "" );
				var newFormName = service.createForm( formName="mynewform", generator=function( definition ){
					definition.addField( name="testfield", fieldset="default", tab="default" );
				} );

				expect( newFormName ).toBe( "mynewform" );
			} );

		} );

		describe( "removePermissionedFieldsFromFormDefinition()", function(){
			var service         = _getFormsService( "/tests/resources/formsService/forms1" );
			var permContext     = "testcontext";
			var permContextKeys = [ CreateUUId(), CreateUUId() ];

			service.$( "$hasAdminPermission" ).$args(
				  permissionKey = "yes.permission"
				, context       = permContext
				, contextKeys   = permContextKeys
			).$results( true );
			service.$( "$hasAdminPermission" ).$args(
				  permissionKey = "no.permission"
				, context       = permContext
				, contextKeys   = permContextKeys
			).$results( false );

			it( "should do nothing to a form that does not have any permissions defined", function(){
				var formDefinition  = {
					tabs = [
						  { id="one"  , fieldsets=[ { fields=[ { name="field1" } ] } ] }
						, { id="two"  , fieldsets=[ { fields=[ { name="field2" } ] } ] }
						, { id="three", fieldsets=[ { fields=[ { name="field3" } ] } ] }
					]
				};

				expect( service.removePermissionedFieldsFromFormDefinition( formDefinition ) ).toBe( formDefinition );
			} );


			it( "should remove fields that are tagged with permission keys that the user does not have access to", function(){
				var formDefinition  = {
					tabs = [
						  { id="one"  , fieldsets=[ { fields=[ { name="field1", permissionKey=""               } ] } ] }
						, { id="two"  , fieldsets=[ { fields=[ { name="field2", permissionKey="no.permission"  } ] } ] }
						, { id="three", fieldsets=[ { fields=[ { name="field3", permissionKey="yes.permission" } ] } ] }
					]
				};
				var expectedStrippedForm = Duplicate( formDefinition );

				expectedStrippedForm.tabs[2].fieldsets[1].fields.deleteAt( 1 );

				expect( service.removePermissionedFieldsFromFormDefinition(
					  formDefinition        = formDefinition
					, permissionContext     = permContext
					, permissionContextKeys = permContextKeys
				) ).toBe( expectedStrippedForm );
			} );

			it( "should remove entire fieldsets that are tagged with permission keys that the user does not have access to", function(){
				var formDefinition  = {
					tabs = [
						  { id="one"  , fieldsets=[ { permissionKey="no.permission" , fields=[ { name="field1" } ] } ] }
						, { id="two"  , fieldsets=[ { permissionKey="yes.permission", fields=[ { name="field2" } ] } ] }
						, { id="three", fieldsets=[ { permissionKey=""              , fields=[ { name="field3" } ] } ] }
					]
				};
				var expectedStrippedForm = Duplicate( formDefinition );

				expectedStrippedForm.tabs[1].fieldsets.deleteAt( 1 );

				expect( service.removePermissionedFieldsFromFormDefinition(
					  formDefinition        = formDefinition
					, permissionContext     = permContext
					, permissionContextKeys = permContextKeys
				) ).toBe( expectedStrippedForm );
			} );

			it( "should remove entire tabs that are tagged with permission keys that the user does not have access to", function(){
				var formDefinition  = {
					tabs = [
						  { id="one"  , permissionKey=""              , fieldsets=[ { fields=[ { name="field1" } ] } ] }
						, { id="two"  , permissionKey="yes.permission", fieldsets=[ { fields=[ { name="field2" } ] } ] }
						, { id="three", permissionKey="no.permission" , fieldsets=[ { fields=[ { name="field3" } ] } ] }
					]
				};
				var expectedStrippedForm = Duplicate( formDefinition );
				expectedStrippedForm.tabs.deleteAt( 3 );

				expect( service.removePermissionedFieldsFromFormDefinition(
					  formDefinition        = formDefinition
					, permissionContext     = permContext
					, permissionContextKeys = permContextKeys
				) ).toBe( expectedStrippedForm );
			} );
		} );

		describe( "clearDynamicFormsForObject()", function(){
			it( "should remove only dynamic forms tagged for that object", function(){
				var service      = _getFormsService( "/tests/resources/formsService/forms1" );
				var wasReloading = application._preside_reloading ?: false;

				application._preside_reloading = true;
				try {
					var taggedName = service.createForm( function( formDefinition ){}, "", "custom-object-tagged-form" );
					var otherName  = service.createForm( function( formDefinition ){}, "", "custom-object-other-form" );

					service.getForm( taggedName ).customFieldObject = "cobj_widget";
					service.getForm( otherName ).customFieldObject  = "cobj_other";

					service.clearDynamicFormsForObject( "cobj_widget" );

					expect( service.formExists( taggedName ) ).toBeFalse();
					expect( service.formExists( otherName ) ).toBeTrue();
				} finally {
					application._preside_reloading = wasReloading;
				}
			} );
		} );

		describe( "userCanAccessForm()", function(){
			it( "should return true when the form does not declare a root permissionKey", function(){
				var service = _getFormsService( "/tests/resources/formsService/permissionKey/folder1" );

				service.$( "$hasAdminPermission", false );

				expect( service.userCanAccessForm( formName="unkeyedForm" ) ).toBeTrue();
			} );

			it( "should return false when the form does not declare a root permissionKey and allowedIfNoPermissionKey is passed as false", function(){
				var service = _getFormsService( "/tests/resources/formsService/permissionKey/folder1" );

				expect( service.userCanAccessForm( formName="unkeyedForm", allowedIfNoPermissionKey=false ) ).toBeFalse();
			} );

			it( "should return true when the logged in user has the permission declared on the root form element", function(){
				var service = _getFormsService( "/tests/resources/formsService/permissionKey/folder1" );

				service.$( "$hasAdminPermission" ).$args(
					  permissionKey = "some.key"
					, context       = ""
					, contextKeys   = []
				).$results( true );

				expect( service.userCanAccessForm( formName="keyedForm" ) ).toBeTrue();
			} );

			it( "should return false when the logged in user does not have the permission declared on the root form element", function(){
				var service = _getFormsService( "/tests/resources/formsService/permissionKey/folder1" );

				service.$( "$hasAdminPermission" ).$args(
					  permissionKey = "some.key"
					, context       = ""
					, contextKeys   = []
				).$results( false );

				expect( service.userCanAccessForm( formName="keyedForm" ) ).toBeFalse();
			} );

			it( "should pass the given permission context and context keys through to the admin permission check", function(){
				var service     = _getFormsService( "/tests/resources/formsService/permissionKey/folder1" );
				var contextKeys = [ CreateUUId() ];

				service.$( "$hasAdminPermission", false );
				service.$( "$hasAdminPermission" ).$args(
					  permissionKey = "some.key"
					, context       = "somecontext"
					, contextKeys   = contextKeys
				).$results( true );

				expect( service.userCanAccessForm(
					  formName              = "keyedForm"
					, permissionContext     = "somecontext"
					, permissionContextKeys = contextKeys
				) ).toBeTrue();
			} );

			it( "should use a root permissionKey declared in an earlier form directory when a later directory's definition does not redeclare it", function(){
				var service = _getFormsService( "/tests/resources/formsService/permissionKey/folder1,/tests/resources/formsService/permissionKey/folder2" );

				service.$( "$hasAdminPermission" ).$args(
					  permissionKey = "folder1.key"
					, context       = ""
					, contextKeys   = []
				).$results( false );

				expect( service.userCanAccessForm( formName="inheritedKeyForm" ) ).toBeFalse();
			} );

			it( "should use the root permissionKey declared in the last form directory when redeclared there", function(){
				var service = _getFormsService( "/tests/resources/formsService/permissionKey/folder1,/tests/resources/formsService/permissionKey/folder2" );

				service.$( "$hasAdminPermission" ).$args(
					  permissionKey = "folder1.key"
					, context       = ""
					, contextKeys   = []
				).$results( true );
				service.$( "$hasAdminPermission" ).$args(
					  permissionKey = "folder2.key"
					, context       = ""
					, contextKeys   = []
				).$results( false );

				expect( service.userCanAccessForm( formName="overriddenKeyForm" ) ).toBeFalse();
			} );
		} );

		describe( "saved dynamic form definitions", function(){

			it( "should not record file based form definitions on the dynamic form object", function(){
				var dao     = _newDynamicFormDao();
				var service = _getFormsService(
					  formDirectories = "/tests/resources/formsService/forms1"
					, dynamicFormDao  = dao
				);

				expect( service.formExists( "test.form" ) ).toBeTrue();
				expect( ArrayLen( dao.$callLog().selectData ) ).toBe( 0 );
				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
			} );

			it( "should record a newly created form definition on the dynamic form object", function(){
				var dao      = _newDynamicFormDao();
				var service  = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName = service.createForm( generator=_populateTestForm );
				var recorded = dao.$callLog().insertData[ 1 ].data;

				expect( service.getForm( formName ) ).toBe( _testFormDefinition() );
				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 1 );
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
				expect( recorded ).toBe( {
					  form_name      = formName
					, form_name_hash = Hash( formName )
					, definition     = SerializeJson( _testFormDefinition() )
				} );
				expect( dao.$callLog().selectData[ 1 ].selectFields ).toBe( [ "id", "form_name", "definition" ] );
				expect( dao.$callLog().selectData[ 1 ].filter ).toBe( { form_name_hash = Hash( formName ) } );
				expect( dao.$callLog().selectData[ 1 ].maxRows ).toBe( 1 );
				expect( ArrayLen( mockConfigService.$callLog().saveSetting ) ).toBe( 0 );
				expect( ArrayLen( mockConfigService.$callLog().getSetting ) ).toBe( 0 );
				expect( ArrayLen( service.$callLog().$getPresideSetting ) ).toBe( 0 );
			} );

			it( "should store only the first 255 characters of the form name and hash the full name", function(){
				var dao      = _newDynamicFormDao();
				var service  = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName = RepeatString( "a", 300 );

				service.createForm( formName=formName, generator=_populateTestForm );

				expect( dao.$callLog().insertData[ 1 ].data ).toBe( {
					  form_name      = Left( formName, 255 )
					, form_name_hash = Hash( formName )
					, definition     = SerializeJson( _testFormDefinition() )
				} );
				expect( dao.$callLog().selectData[ 1 ].filter ).toBe( { form_name_hash = Hash( formName ) } );
				expect( service.getForm( formName ) ).toBe( _testFormDefinition() );
			} );

			it( "should leave a stored definition unchanged when the form name and definition already match", function(){
				var dao        = _newDynamicFormDao();
				var service    = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName   = "saved.form";
				var serialized = SerializeJson( _testFormDefinition() );

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "record-1"
					, formName   = formName
					, definition = serialized
				) );

				expect( service.createForm( formName=formName, generator=_populateTestForm ) ).toBe( formName );
				expect( service.getForm( formName ) ).toBe( _testFormDefinition() );
				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
			} );

			it( "should update a stored definition when the form has changed", function(){
				var dao      = _newDynamicFormDao();
				var service  = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName = "saved.form";

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "record-1"
					, formName   = formName
					, definition = SerializeJson( { tabs=[] } )
				) );

				service.createForm( formName=formName, generator=_populateTestForm );

				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
				expect( dao.$callLog().updateData[ 1 ] ).toBe( {
					  id   = "record-1"
					, data = {
						  form_name      = formName
						, form_name_hash = Hash( formName )
						, definition     = SerializeJson( _testFormDefinition() )
					}
				} );
			} );

			it( "should backfill an empty stored form name when the definition is unchanged", function(){
				var dao        = _newDynamicFormDao();
				var service    = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName   = "saved.form";
				var serialized = SerializeJson( _testFormDefinition() );

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "record-1"
					, formName   = ""
					, definition = serialized
				) );

				service.createForm( formName=formName, generator=_populateTestForm );

				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
				expect( dao.$callLog().updateData[ 1 ] ).toBe( {
					  id   = "record-1"
					, data = { form_name = formName }
				} );
			} );

			it( "should replace a stored form name when the definition matches but the name does not", function(){
				var dao        = _newDynamicFormDao();
				var service    = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName   = "saved.form";
				var serialized = SerializeJson( _testFormDefinition() );

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "record-1"
					, formName   = "legacy-name"
					, definition = serialized
				) );

				service.createForm( formName=formName, generator=_populateTestForm );

				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
				expect( dao.$callLog().updateData[ 1 ] ).toBe( {
					  id   = "record-1"
					, data = {
						  form_name      = formName
						, form_name_hash = Hash( formName )
						, definition     = serialized
					}
				} );
			} );

			it( "should update the raced record when inserting hits the form name hash unique index and the stored definition differs", function(){
				var dao      = _newDynamicFormDao();
				var service  = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName = "saved.form";
				var state    = { calls = 0 };

				dao.$( "selectData" ).$callback( function(){
					state.calls++;

					if ( state.calls == 1 ) {
						return QueryNew( "id,form_name,definition" );
					}

					return _dynamicFormQuery(
						  id         = "raced-id"
						, formName   = "other-name"
						, definition = SerializeJson( { tabs=[] } )
					);
				} );
				dao.$( "insertData" ).$throws(
					  type    = "database"
					, message = "Duplicate entry for UX_DYNAMIC_FORM_FORMNAMEHASH"
				);

				service.createForm( formName=formName, generator=_populateTestForm );

				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 1 );
				expect( dao.$callLog().updateData[ 1 ] ).toBe( {
					  id   = "raced-id"
					, data = {
						  form_name      = formName
						, form_name_hash = Hash( formName )
						, definition     = SerializeJson( _testFormDefinition() )
					}
				} );
			} );

			it( "should leave the raced record unchanged when it already matches the form being saved", function(){
				var dao        = _newDynamicFormDao();
				var service    = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName   = "saved.form";
				var serialized = SerializeJson( _testFormDefinition() );
				var state      = { calls = 0 };

				dao.$( "selectData" ).$callback( function(){
					state.calls++;

					if ( state.calls == 1 ) {
						return QueryNew( "id,form_name,definition" );
					}

					return _dynamicFormQuery(
						  id         = "raced-id"
						, formName   = formName
						, definition = serialized
					);
				} );
				dao.$( "insertData" ).$throws(
					  type    = "database"
					, message = "Duplicate entry for ux_dynamic_form_formnamehash"
				);

				service.createForm( formName=formName, generator=_populateTestForm );

				expect( service.getForm( formName ) ).toBe( _testFormDefinition() );
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
			} );

			it( "should not update when the unique index race finds no stored record", function(){
				var dao      = _newDynamicFormDao();
				var service  = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName = "saved.form";
				var state    = { calls = 0 };

				dao.$( "selectData" ).$callback( function(){
					state.calls++;
					return QueryNew( "id,form_name,definition" );
				} );
				dao.$( "insertData" ).$throws(
					  type    = "database"
					, message = "Duplicate entry for ux_dynamic_form_formnamehash"
				);

				service.createForm( formName=formName, generator=_populateTestForm );

				expect( service.formExists( formName ) ).toBeTrue();
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
			} );

			it( "should rethrow database errors that are not the form name hash unique index", function(){
				var dao          = _newDynamicFormDao();
				var service      = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var errorThrown  = false;

				dao.$( "insertData" ).$throws(
					  type    = "database"
					, message = "connection reset"
				);

				try {
					service.createForm( formName="saved.form", generator=_populateTestForm );
				} catch ( database e ) {
					expect( e.message ).toBe( "connection reset" );
					errorThrown = true;
				}

				expect( errorThrown ).toBeTrue();
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
			} );

			it( "should not record a form definition while the application is reloading", function(){
				var dao          = _newDynamicFormDao();
				var service      = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var wasReloading = application._preside_reloading ?: false;
				var formName     = "";

				application._preside_reloading = true;

				try {
					formName = service.createForm( generator=_populateTestForm );

					expect( service.getForm( formName ) ).toBe( _testFormDefinition() );
					expect( ArrayLen( dao.$callLog().selectData ) ).toBe( 0 );
					expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
					expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
				} finally {
					application._preside_reloading = wasReloading;
				}
			} );

			it( "should load a dynamic form definition from the dynamic form object", function(){
				var dao        = _newDynamicFormDao();
				var service    = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var definition = _testFormDefinition();
				var serialized = SerializeJson( definition );
				var formName   = "dynamicform-" & LCase( Hash( serialized ) );

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "loaded-id"
					, formName   = formName
					, definition = serialized
				) );

				expect( service.getForm( formName ) ).toBe( definition );
				expect( dao.$callLog().selectData[ 1 ].filter ).toBe( { form_name_hash = Hash( formName ) } );
				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
				expect( ArrayLen( service.$callLog().$getPresideSetting ) ).toBe( 0 );
			} );

			it( "should backfill an empty form name when loading a stored dynamic form", function(){
				var dao        = _newDynamicFormDao();
				var service    = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var definition = _testFormDefinition();
				var formName   = "dynamicform-" & LCase( Hash( "loaded-form" ) );

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "loaded-id"
					, formName   = "   "
					, definition = SerializeJson( definition )
				) );

				expect( service.formExists( formName ) ).toBeTrue();
				expect( service.getForm( formName ) ).toBe( definition );
				expect( dao.$callLog().updateData[ 1 ] ).toBe( {
					  id   = "loaded-id"
					, data = { form_name = formName }
				} );
			} );

			it( "should not write a form name when backfilling finds nothing to store", function(){
				var dao        = _newDynamicFormDao();
				var service    = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var serialized = SerializeJson( { tabs=[] } );

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "record-1"
					, formName   = "   "
					, definition = serialized
				) );
				makePublic( service, "_saveDynamicFormIfUpdated" );

				service._saveDynamicFormIfUpdated( "", { tabs=[] } );

				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
			} );

			it( "should return false when a dynamic form has no stored definition", function(){
				var dao     = _newDynamicFormDao();
				var service = _getFormsService( formDirectories="", dynamicFormDao=dao );

				expect( service.formExists( "dynamicform-missing" ) ).toBeFalse();
				expect( service.formExists( "not.a.dynamic.form" ) ).toBeFalse();
				expect( ArrayLen( dao.$callLog().selectData ) ).toBe( 1 );
			} );

			it( "should return false when a stored dynamic form definition is blank", function(){
				var dao      = _newDynamicFormDao();
				var service  = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName = "dynamicform-blank";

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "loaded-id"
					, formName   = formName
					, definition = "   "
				) );

				expect( service.formExists( formName ) ).toBeFalse();
				expect( ArrayLen( dao.$callLog().updateData ) ).toBe( 0 );
			} );

			it( "should return false when a stored dynamic form definition is not valid JSON", function(){
				var dao      = _newDynamicFormDao();
				var service  = _getFormsService( formDirectories="", dynamicFormDao=dao );
				var formName = "dynamicform-badjson";

				dao.$( "selectData" ).$results( _dynamicFormQuery(
					  id         = "loaded-id"
					, formName   = formName
					, definition = "not-json"
				) );

				expect( service.formExists( formName ) ).toBeFalse();
				expect( service.formExists( formName ) ).toBeFalse();
				expect( ArrayLen( dao.$callLog().insertData ) ).toBe( 0 );
			} );

		} );
	}

	private any function _getFormsService(
		  required string formDirectories
		,          string activeSiteTemplate = ""
		,          any    dynamicFormDao
	) {
		mockI18nPlugin              = createMock( "preside.system.services.i18n.i18n" );
		mockColdBox                 = createMock( "preside.system.coldboxModifications.Controller" );
		mockSiteService             = createMock( "preside.system.services.siteTree.SiteService" );
		mockValidationRuleGenerator = createEmptyMock( "preside.system.services.validation.PresideFieldRuleGenerator" );
		mockFeatureService          = createEmptyMock( "preside.system.services.features.FeatureService" );
		poService                   = _getPresideObjectService();
		mockConfigService           = createEmptyMock( "preside.system.services.configuration.SystemConfigurationService" );

		mockSiteService.$( "getActiveSiteTemplate", arguments.activeSiteTemplate );
		mockValidationRuleGenerator.$( "generateRulesFromPresideForm", [] );

		mockFeatureService.$( "isFeatureEnabled" ).$args( "enabled-feature" ).$results( true );
		mockFeatureService.$( "isFeatureEnabled" ).$args( "disabled-feature" ).$results( false );
		mockFeatureService.$( "isFeatureEnabled", true );

		mockConfigService.$( "saveSetting" );
		mockConfigService.$( "getSetting", "" );

		if ( StructKeyExists( arguments, "dynamicFormDao" ) ) {
			mockDynamicFormDao = arguments.dynamicFormDao;
		} else {
			mockDynamicFormDao = _newDynamicFormDao();
		}

		variables.mockConfigService  = mockConfigService;
		variables.mockDynamicFormDao = mockDynamicFormDao;

		var service = createMock( object=new preside.system.services.forms.FormsService(
			  presideObjectService = poService
			, siteService          = mockSiteService
			, logger               = _getTestLogger()
			, formDirectories      = ListToArray( arguments.formDirectories )
			, validationEngine     = new preside.system.services.validation.ValidationEngine()
			, i18n                 = mockI18nPlugin
			, coldbox              = mockColdBox
			, presideFieldRuleGenerator = mockValidationRuleGenerator
			, defaultContextName   = "index"
			, configuredControls   = {}
			, featureService       = mockFeatureService
			, ignoreFileService    = _getMockIgnoreFileService()
			, dynamicFormDao       = mockDynamicFormDao
		) );

		service.postInit();

		service.$( "$hasAdminPermission", true );
		service.$( "$getSystemConfigurationService", mockConfigService );
		service.$( "$getPresideSetting", "" );

		return service;
	}

	private any function _newDynamicFormDao() {
		var dao = createStub();

		dao.$( "selectData", QueryNew( "id,form_name,definition" ) );
		dao.$( "insertData", "" );
		dao.$( "updateData", 0 );

		return dao;
	}

	private query function _dynamicFormQuery(
		  required string id
		, required string formName
		, required string definition
	) {
		return QueryNew(
			  "id,form_name,definition"
			, "varchar,varchar,varchar"
			, [ [ arguments.id, arguments.formName, arguments.definition ] ]
		);
	}

	private struct function _testFormDefinition() {
		var formDefinition = new preside.system.services.forms.FormDefinition( { tabs=[] } );

		_populateTestForm( formDefinition );

		return formDefinition.getRawDefinition();
	}

	private any function _populateTestForm( required any definition ) {
		arguments.definition.addField(
			  name     = "testfield"
			, fieldset = "default"
			, tab      = "default"
		);

		return arguments.definition;
	}
}
