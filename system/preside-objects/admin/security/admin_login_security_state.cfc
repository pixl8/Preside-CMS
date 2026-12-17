/**
 * Cluster-safe storage for admin login lockout and password-reset
 * rate limiting. Replaces in-memory CacheBox counters.
 *
 * @versioned          false
 * @noid               true
 * @nolabel            true
 * @nodatemodified     true
 * @datamanagerEnabled false
 * @tablePrefix        psys_
 * @feature            admin
 */
component extends="preside.system.base.SystemPresideObject" displayName="Admin login security state" {
	property name="state_type"    type="string"  dbtype="varchar" maxlength=40 required=true uniqueindexes="statetypekey|1";
	property name="state_key"     type="string"  dbtype="varchar" maxlength=64 required=true uniqueindexes="statetypekey|2";
	property name="attempt_count" type="numeric" dbtype="int"                  required=true default=0;
	property name="is_locked"     type="boolean" dbtype="boolean"              required=false default=false;
	property name="window_start"  type="date"    dbtype="datetime"             required=false;
	property name="expires"       type="date"    dbtype="datetime"             required=true indexes="expires";
}
