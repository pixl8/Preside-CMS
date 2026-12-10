/**
 * @feature admin and emailCenter
 */
component extends="preside.system.base.AdminHandler" {

	function prehandler( event, rc, prc ) {
		super.preHandler( argumentCollection = arguments );

		if ( !isFeatureEnabled( "emailcenter" ) ) {
			event.notFound();
		}

		if ( !hasCmsPermission( "emailCenter.logs.view" ) ) {
			event.adminAccessDenied();
		}

		event.addAdminBreadCrumb(
			  title = translateResource( uri="cms:emailcenter.activityLogs.page.breadcrumb" )
			, link  = event.buildAdminLink( linkTo="emailCenter.activityLogs" )
		);
		prc.pageIcon = "mouse-pointer";
	}

	public void function index( event, rc, prc ) {
		prc.pageTitle    = translateResource( uri="cms:emailcenter.activityLogs.page.title" );
		prc.pageSubtitle = translateResource( uri="cms:emailcenter.activityLogs.page.subtitle" );
	}

	public void function getLogsForAjaxDataTables( event, rc, prc ) {
		var useDistinct = len( rc.sFilterExpression ?: "" ) || len( rc.sSavedFilterExpression ?: "" );

		runEvent(
			  event          = "admin.DataManager._getObjectRecordsForAjaxDataTables"
			, prePostExempt  = true
			, private        = true
			, eventArguments = {
				  object     = "email_template_send_log_activity"
				, gridFields = "message,activity_type,datecreated,classification,link_summary,user_ip"
				, distinct   = useDistinct
			}
		);
	}

	public void function exportAction( event, rc, prc ) {
		if ( !isFeatureEnabled( "dataexport" ) ) {
			event.notFound();
		}

		runEvent(
			  event         = "admin.DataManager._exportDataAction"
			, prePostExempt = true
			, private       = true
		);
	}

}
