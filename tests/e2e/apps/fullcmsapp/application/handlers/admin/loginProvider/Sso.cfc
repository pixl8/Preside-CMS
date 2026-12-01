/**
 * Stub SSO admin login provider for e2e tests (checkbox allow-list only).
 *
 * @feature admin
 */
component {

	private string function prompt( event, rc, prc, args={} ) {
		return '<p class="text-center"><a class="btn btn-primary" href="##">SSO login (test stub)</a></p>';
	}

}
