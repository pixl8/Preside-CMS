/**
 * @feature admin
 */
component {

	private boolean function includeForUser( event, rc, prc, args={} ) {
		return _canViewScheduledTasks() || _canViewAdhocTasks();
	}

	private string function buildLink( event, rc, prc, args={} ) {
		return event.buildAdminLink( linkTo=( _canViewScheduledTasks() ? "taskmanager" : "adhocTaskManager" ) );
	}

	private boolean function _canViewScheduledTasks() {
		return isFeatureEnabled( "taskManager" ) && hasCmsPermission( "taskmanager.navigate" );
	}

	private boolean function _canViewAdhocTasks() {
		return isFeatureEnabled( "adhocTasks" ) && hasCmsPermission( "adhocTaskManager.navigate" );
	}

}
