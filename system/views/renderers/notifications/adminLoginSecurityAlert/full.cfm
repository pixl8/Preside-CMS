<!---@feature admin--->
<cfscript>
	eventType = args.eventType ?: "default";
	message   = args.message   ?: "";
	loginId   = args.loginId   ?: "";
	ipAddress = args.ipAddress ?: "";
</cfscript>

<cfoutput>
	<p class="alert alert-danger">
		<i class="fa fa-fw #translateResource( uri="notifications.AdminLoginSecurityAlert:iconClass", defaultValue="fa-shield" )#"></i>
		#message#
	</p>

	<dl class="dl-horizontal">
		<dt>#translateResource( uri="notifications.AdminLoginSecurityAlert:detail.event_type" )#</dt>
		<dd>#HtmlEditFormat( eventType )#</dd>

		<cfif Len( loginId )>
			<dt>#translateResource( uri="notifications.AdminLoginSecurityAlert:detail.login_id" )#</dt>
			<dd>#HtmlEditFormat( loginId )#</dd>
		</cfif>

		<cfif Len( ipAddress )>
			<dt>#translateResource( uri="notifications.AdminLoginSecurityAlert:detail.ip_address" )#</dt>
			<dd>#HtmlEditFormat( ipAddress )#</dd>
		</cfif>
	</dl>
</cfoutput>
