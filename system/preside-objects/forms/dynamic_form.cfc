/**
 * Persisted definitions for forms created at runtime.
 * Replaces storage of those definitions in system config.
 *
 * @nolabel            true
 * @versioned          false
 * @useCache           false
 * @datamanagerEnabled false
 * @feature            presideForms
 */
component extends="preside.system.base.SystemPresideObject" displayName="Dynamic form" {
	property name="form_name"      type="string" dbtype="varchar"    maxlength=255 required=false default="";
	property name="form_name_hash" type="string" dbtype="varchar"    maxlength=32  required=true  uniqueindexes="formnamehash";
	property name="definition"      type="string" dbtype="text"                     required=true;
}
