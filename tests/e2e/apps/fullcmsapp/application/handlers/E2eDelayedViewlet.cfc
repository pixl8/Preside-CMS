component {

	private string function marker( event, rc, prc, args={} ) {
		return '<p id="e2e-delayed-viewlet-marker">' & EncodeForHtml( args.token ?: "" ) & '</p>';
	}

}
