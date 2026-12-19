/**
 * @feature admin and emailCenter
 */
component {

	private string function buildListingLink( event, rc, prc, args={} ) {
		return event.buildAdminLink( linkTo="emailcenter.activityLogs" );
	}

}
