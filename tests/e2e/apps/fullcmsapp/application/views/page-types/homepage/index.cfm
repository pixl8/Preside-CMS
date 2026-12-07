<cfparam name="args.title"        type="string" field="page.title"        editable="true" />
<cfparam name="args.main_content" type="string" field="page.main_content" editable="true" />

<cfoutput>
	<div class="jumbotron"><h1>#args.title#</h1></div>

	#args.main_content#

	<div id="e2e-delayed-viewlet-probe">
		#renderViewlet( event="e2eDelayedViewlet.marker", args={ token="PRESIDECMS-3437" }, delayed=true )#
		<!--dv:admin.login.index()(private=true,prePostExempt=true)-->
	</div>
</cfoutput>