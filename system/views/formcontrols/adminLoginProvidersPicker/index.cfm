<!---@feature presideForms and admin--->
<cfscript>
	inputName    = args.name         ?: "";
	inputId      = args.id           ?: "";
	inputClass   = args.class        ?: "";
	defaultValue = args.defaultValue ?: "";
	providers    = args.providers    ?: [];

	value = event.getValue( name=inputName, defaultValue=defaultValue );
	if ( !IsSimpleValue( value ) ) {
		value = "";
	}
	if ( value == "none" ) {
		value = "";
	}

	htmlAttributes = renderHtmlAttributes(
		  attribs      = ( args.attribs      ?: {} )
		, attribNames  = ( args.attribNames  ?: "" )
		, attribValues = ( args.attribValues ?: "" )
		, attribPrefix = ( args.attribPrefix ?: "" )
	);
</cfscript>

<cfoutput>
	<cfif !ArrayLen( providers )>
		<p class="help-block">#translateResource( "formcontrols.adminLoginProvidersPicker:no.providers" )#</p>
	<cfelse>
		<cfloop array="#providers#" item="provider">
			<div class="checkbox">
				<label>
					<input class="#inputClass#" name="#inputName#" id="#inputId#-#EncodeForHtmlAttribute( provider.id )#" type="checkbox" value="#EncodeForHtmlAttribute( provider.id )#"<cfif ListFindNoCase( value, provider.id )> checked="checked"</cfif> tabindex="#getNextTabIndex()#" #htmlAttributes# />
					<span class="lbl">#EncodeForHtml( provider.title )#</span>
				</label>
			</div>
		</cfloop>
	</cfif>
	<label for="#inputName#" class="error"></label>
</cfoutput>
