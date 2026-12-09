<!---@feature presideForms and rulesEngine--->
<cfscript>
	inputName     = args.name         ?: "";
	inputId       = args.id           ?: "";
	inputClass    = args.class        ?: "";
	placeholder   = args.placeholder  ?: "";
	placeholder   = EncodeForHtmlAttribute( translateResource( uri=placeholder, defaultValue=placeholder ) );
	defaultValue  = args.defaultValue ?: "";
	maxLength     = Val( args.maxLength ?: 0 );
	isFilter      = IsTrue( args.isFilter ?: "" ) ? "true" : "false"; // deliberate stringifying of booleans here
	showCount     = IsTrue( args.showCount ?: isFilter );
	externalCount = IsTrue( args.externalCount ?: "" );
	showPreview   = IsTrue( args.showPreview ?: "" );
	object        = args.object ?: "";
	compact       = IsTrue( args.compact ?: "" );

	value = event.getValue( name=inputName, defaultValue=defaultValue );
	if ( !IsSimpleValue( value ) ) {
		value = "";
	} else {
		try {
			value = IsJSON( value ) ? value : ToString( ToBinary( UrlDecode( value ) ) );
		} catch ( any e ) {
			// fallback when it's not valid base64
		}
	}

	value = EncodeForHtmlAttribute( value );

	if ( isFilter ) {
		conditionPaneTitle     = translateResource( "cms:rulesEngine.filter.builder.condition.pane.title" );
		expressionLibraryTitle = translateResource( "cms:rulesEngine.filter.builder.expressions.pane.title" );
	} else {
		conditionPaneTitle     = translateResource( "cms:rulesEngine.condition.builder.condition.pane.title" );
		expressionLibraryTitle = translateResource( "cms:rulesEngine.condition.builder.expressions.pane.title" );
	}
</cfscript>

<cfoutput>
	<textarea id="#inputId#" placeholder="#placeholder#" name="#inputName#" class="#inputClass# form-control rules-engine-condition-builder" tabindex="#getNextTabIndex()#" data-is-filter="#isFilter#"<cfif isFilter && object.len()> data-object-name="#object#"</cfif>>#value#</textarea>
	<div class="rules-engine-condition-builder hide<cfif compact> compact</cfif>">
		<div class="well">
			<div class="row">
				<div class="col-md-6">
					<h4 class="blue">#conditionPaneTitle#</h4>
					<div class="rules-engine-condition-builder-condition-pane form-control">
						<ul class="list-unstyled rules-engine-condition-builder-rule-list">

						</ul>
					</div>
				</div>
				<div class="col-md-6">
					<h4 class="blue">#expressionLibraryTitle#</h4>
					<div class="rules-engine-condition-builder-expressions-pane">
						<label class="block clearfix">
							<span class="block input-icon input-icon-right">
								<input class="rules-engine-condition-builder-expression-search form-control" placeholder="#EncodeForHtmlAttribute( translateResource( 'cms:rulesEngine.expression.search.placeholder' ) )#">
								<i class="fa fa-search fa-fw light-grey"></i>
							</span>
						</label>

						<ul class="list-unstyled rules-engine-condition-builder-expressions-list form-control">
						</ul>
					</div>
				</div>
			</div>
			<cfif showCount || showPreview>
				<div class="row">
					<div class="col-md-12">
						<p class="grey rules-engine-condition-builder-filter-count">
							<cfif showCount>
								#translateResource( uri="cms:rulesEngine.filter.builder.record.count.message", data=[ '<span class="rules-engine-condition-builder-filter-count-#( externalCount ? "external" : "count" )#">0</span>'] )#
							</cfif>

							<cfif showPreview>
								<a class="btn btn-link btn-link-info rules-engine-condition-builder-filter-preview" href="##" target="_blank">
									<i class="fa fa-fw fa-external-link-alt"></i>
									#translateResource( uri="cms:rulesEngine.filter.builder.record.preview.label" )#
								</a>
							</cfif>
						</p>
					</div>
				</div>
			</cfif>
		</div>
	</div>
</cfoutput>
