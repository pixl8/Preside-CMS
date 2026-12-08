<!---@feature admin and emailCenter--->
<cfscript>
	ajaxUrl    = event.buildAdminLink( linkTo="emailCenter.activityLogs.getLogsForAjaxDataTables" );
	gridFields = [ "message", "activity_type", "datecreated", "classification", "link_summary", "user_ip" ];
</cfscript>
<cfoutput>
	#renderView( view=getObjectDataTableView(), args={
		  objectName      = "email_template_send_log_activity"
		, useMultiActions = false
		, datasourceUrl   = ajaxUrl
		, gridFields      = gridFields
		, allowDataExport = true
		, dataExportUrl   = event.buildAdminLink( linkTo="emailcenter.activityLogs.exportAction" )
	} )#
</cfoutput>
